// a dwarf fortress autonomous artificial intelligence (more or less)

#include "ai.h"
#include "df/historical_entity.h"
#include "df/historical_figure.h"
#include "df/entity_position.h"
#include "df/entity_position_assignment.h"
#include "df/plotinfost.h"
#include "df/building_bridgest.h"
#include "df/building_hatchst.h"
#include "blueprint.h"
#include "embark.h"
#include "event_manager.h"

#include <fstream>

#include "git-describe.h"
#define NO_DFHACK_VERSION_MACROS
#include "DFHackVersion.h"
#include "df-ai-git-describe.h"

#include "LuaTools.h"
#include <sstream>
#include "PluginLua.h"
#include "modules/Gui.h"
#include "modules/Maps.h"
#include "modules/Screen.h"
#include "modules/World.h"

#include "df/viewscreen_titlest.h"

DFHACK_PLUGIN("df-ai");
DFHACK_PLUGIN_IS_ENABLED(enabled);

static bool plugin_unloading = false;

REQUIRE_GLOBAL(pause_state);
REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

// Protected by CoreSuspender
std::unique_ptr<AI> dwarfAI{ nullptr };
bool full_reset_requested = false;
bool df_ai_setup_failed = false;

command_result ai_command(color_ostream & out, std::vector<std::string> & args);

// For the supervisor's scripts (dfai-build and others), so a new room is never
// laid over one df-ai has planned but not dug yet (a music hall covered the
// hospital's ground and its well shaft): the first planned room that overlaps
// the box, as a description, or "" if none. Abandoned rooms don't count.
static std::string planned_room_at(int x1, int y1, int x2, int y2, int z)
{
    if (!dwarfAI)
        return "";
    for (auto r : dwarfAI->plan.all_rooms())
    {
        if (!r || r->abandoned)
            continue;
        if (r->min.z > z || r->max.z < z || r->max.x < x1 || r->min.x > x2 || r->max.y < y1 || r->min.y > y2)
            continue;
        return AI::describe_room(r);
    }
    return "";
}

// df-ai's planned well spots, "x,y,z,built;..." (built = 1 when the well
// building stands): dfai-hospital-water pours the winter reserve into the
// cistern through one of these holes
static std::string planned_wells()
{
    if (!dwarfAI)
        return "";
    std::string out;
    for (auto r : dwarfAI->plan.all_rooms())
    {
        if (!r || r->abandoned)
            continue;
        for (auto f : r->layout)
        {
            if (!f || f->type != layout_type::well)
                continue;
            df::coord t = r->min + f->pos;
            if (!out.empty())
                out += ";";
            out += stl_sprintf("%d,%d,%d,%d", t.x, t.y, t.z, f->bld_id != -1 ? 1 : 0);
        }
    }
    return out;
}

// "x,y,z;x,y,z;..." from dfai-guard: where squads stand guard in the months
// they don't train. Returns how many posts were taken.
static int set_guard_posts(std::string list)
{
    if (!dwarfAI)
        return -1;
    std::vector<df::coord> posts;
    std::istringstream in(list);
    std::string one;
    while (std::getline(in, one, ';'))
    {
        int x, y, z;
        if (sscanf(one.c_str(), "%d,%d,%d", &x, &y, &z) == 3)
            posts.push_back(df::coord(x, y, z));
    }
    dwarfAI->pop.guard_posts = posts;
    return int(posts.size());
}

// the curtain wall's ring, from dfai-guard: squads hold inside it
static bool set_defense_box(int x1, int y1, int x2, int y2, int z)
{
    if (!dwarfAI)
        return false;
    if (x1 < 0)
    {
        dwarfAI->pop.defense_min = df::coord();
        dwarfAI->pop.defense_max = df::coord();
        return true;
    }
    dwarfAI->pop.defense_min = df::coord(x1, y1, z);
    dwarfAI->pop.defense_max = df::coord(x2, y2, z);
    return true;
}

// the tile just inside the curtain wall's gate, from dfai-guard: the squads
// muster and hold there in a siege (x < 0 clears it: muster at the entrance)
static bool set_defense_gate(int x, int y, int z)
{
    if (!dwarfAI)
        return false;
    df::coord g = x < 0 ? df::coord() : df::coord(x, y, z);
    auto & old = dwarfAI->pop.old_gates;
    if (dwarfAI->pop.defense_gate.isValid() && !(dwarfAI->pop.defense_gate == g) &&
        std::find(old.begin(), old.end(), dwarfAI->pop.defense_gate) == old.end())
    {
        old.push_back(dwarfAI->pop.defense_gate);
        if (old.size() > 8)
            old.erase(old.begin());
    }
    dwarfAI->pop.defense_gate = g;
    return true;
}

// "x,y,z;x,y,z;..." from a helper (dfai-wellshaft): tiles df-ai must not
// floor, wall or stair over, because the helper is digging them open on
// purpose. Each owner's list replaces its previous one; "" clears it.
// Returns how many tiles that owner keeps open.
static int set_keep_open(std::string owner, std::string list)
{
    if (!dwarfAI)
        return -1;
    std::set<df::coord> tiles;
    std::istringstream in(list);
    std::string one;
    while (std::getline(in, one, ';'))
    {
        int x, y, z;
        if (sscanf(one.c_str(), "%d,%d,%d", &x, &y, &z) == 3)
            tiles.insert(df::coord(x, y, z));
    }
    if (tiles.empty())
        dwarfAI->plan.keep_open_by.erase(owner);
    else
        dwarfAI->plan.keep_open_by[owner] = tiles;
    return int(tiles.size());
}

// "x,y,z;..." from a helper (dfai-pit): tiles whose loose items df-ai must
// not unforbid (its dump-foot pass and the yearly unforbid), because the
// helper keeps them forbidden on purpose. Same per-owner rules as
// set_keep_open; "" clears the owner's list.
static int set_hold_forbidden(std::string owner, std::string list)
{
    if (!dwarfAI)
        return -1;
    std::set<df::coord> tiles;
    std::istringstream in(list);
    std::string one;
    while (std::getline(in, one, ';'))
    {
        int x, y, z;
        if (sscanf(one.c_str(), "%d,%d,%d", &x, &y, &z) == 3)
            tiles.insert(df::coord(x, y, z));
    }
    if (tiles.empty())
        dwarfAI->stocks.hold_forbidden_by.erase(owner);
    else
        dwarfAI->stocks.hold_forbidden_by[owner] = tiles;
    return int(tiles.size());
}

// "x1,y1,z1,x2,y2,z2;..." from a helper (dfai-farmhouse, dfai-bunker): boxes
// df-ai puts in the Safety burrow in the same update as each alert's
// re-flood, so gun crews there never see their post outside the shelter.
// Same per-owner rules as set_keep_open; "" clears the owner's list.
// Returns how many boxes that owner keeps.
static int set_shelter_keep(std::string owner, std::string list)
{
    if (!dwarfAI)
        return -1;
    std::vector<std::pair<df::coord, df::coord>> boxes;
    std::istringstream in(list);
    std::string one;
    while (std::getline(in, one, ';'))
    {
        int x1, y1, z1, x2, y2, z2;
        if (sscanf(one.c_str(), "%d,%d,%d,%d,%d,%d", &x1, &y1, &z1, &x2, &y2, &z2) == 6)
            boxes.push_back(std::make_pair(df::coord(std::min(x1, x2), std::min(y1, y2), std::min(z1, z2)),
                df::coord(std::max(x1, x2), std::max(y1, y2), std::max(z1, z2))));
    }
    if (boxes.empty())
        dwarfAI->pop.shelter_keep_by.erase(owner);
    else
        dwarfAI->pop.shelter_keep_by[owner] = boxes;
    return int(boxes.size());
}

// a helper (dfai-pit) drains its chute's Dump zone (switched off so trips in
// flight land before the hatch opens): df-ai keeps counting that zone as an
// active dump for `ticks` ticks (0 ends it), so dump_rotten doesn't unmark
// the fort's rotten items meanwhile. Returns the ticks set.
static int set_dump_drain(int zone_id, int ticks)
{
    if (!dwarfAI)
        return -1;
    hold_dump_drain(int32_t(zone_id), int32_t(ticks));
    return ticks;
}

DFHACK_PLUGIN_LUA_FUNCTIONS {
    DFHACK_LUA_FUNCTION(set_keep_open),
    DFHACK_LUA_FUNCTION(set_hold_forbidden),
    DFHACK_LUA_FUNCTION(set_shelter_keep),
    DFHACK_LUA_FUNCTION(set_dump_drain),
    DFHACK_LUA_FUNCTION(planned_room_at),
    DFHACK_LUA_FUNCTION(planned_wells),
    DFHACK_LUA_FUNCTION(set_defense_box),
    DFHACK_LUA_FUNCTION(set_defense_gate),
    DFHACK_LUA_FUNCTION(set_guard_posts),
    DFHACK_LUA_END
};

// Check whether we are enabled and make sure the AI data exists iff we are.
bool check_enabled(color_ostream & out)
{
    if (enabled)
    {
        if (full_reset_requested && strict_virtual_cast<df::viewscreen_titlest>(Gui::getCurViewscreen(true)))
        {
            dwarfAI = nullptr;
            full_reset_requested = false;
        }
        if (!dwarfAI)
        {
            dwarfAI = std::make_unique<AI>();

            events.onupdate_register_once("df-ai start", [](color_ostream & out) -> bool
            {
                if (embark::is_busy())
                {
                    return false;
                }
                if (World::isFortressMode() && Maps::IsValid())
                {
                    command_result res = dwarfAI->onupdate_register(out);
                    if (res == CR_OK)
                        res = dwarfAI->startup(out);
                    if (res == CR_OK)
                    {
                        *pause_state = false;
                        return true;
                    }
                    dwarfAI->onupdate_unregister(out);
                    full_reset_requested = true;
                    return true;
                }
                return false;
            });
        }
        // Automatic world generation / embark (config random_embark, off by
        // default). Only starts from the title screen; no-op otherwise.
        embark::start(out);
        return true;
    }
    if (dwarfAI)
    {
        // Save the plan before dropping it. Otherwise disabling (or swapping
        // in a new build) mid-fort loses every room made since the last game
        // save, and re-enabling plans the fort again on top of itself.
        if (World::isFortressMode() && Maps::IsValid())
        {
            dwarfAI->persist(out);
        }
        dwarfAI->onupdate_unregister(out);
        out << "AI: removed onupdate" << std::endl;
        dwarfAI = nullptr;
    }
    return false;
}

// Mandatory init function. If you have some global state, create it here.
DFhackCExport command_result plugin_init(color_ostream & out, std::vector<PluginCommand> & commands)
{
    config.load(out);
    config.save(out);

    commands.push_back(PluginCommand(
        "ai",
        "Dwarf Fortress + Artificial Intelligence",
        ai_command,
        false,
        "ai\n"
        "  Shows the status of the AI. Use enable df-ai to enable the AI.\n"
        "ai version\n"
        "  Shows information that uniquely identifies this build of df-ai.\n"
        "ai report\n"
        "  Writes a more detailed status report to df-ai-report.log\n"
        "ai enable events\n"
        "  Write events in JSON format to df-ai-events.json\n"
        "ai disable events\n"
        "  Stop writing events to df-ai-events.json\n"
        "ai enable camera\n"
        "  Lets the AI move the map view to follow interesting units.\n"
        "ai disable camera\n"
        "  Undoes \"ai enable camera\".\n"
        "ai validate\n"
        "  Verifies that df-ai-blueprints is set up correctly.\n"
    ));

    return CR_OK;
}

// This is called right before the plugin library is removed from memory.
DFhackCExport command_result plugin_shutdown(color_ostream & out)
{
    CoreSuspender suspend;

    enabled = false;
    check_enabled(out); // delete the AI if it was enabled.
    return CR_OK;
}

DFhackCExport command_result plugin_enable(color_ostream & out, bool enable)
{
    if (enable && !enabled)
    {
        embark::reset_failure();
    }
    enabled = enable;
    check_enabled(out);
    return CR_OK;
}

void ai_version(std::ostream & out, bool html)
{
#ifdef DFHACK64
    constexpr int bits = 64;
#else
    constexpr int bits = 32;
#endif
#if defined(WIN32)
    constexpr const char *os = "Windows";
#elif defined(_LINUX)
    constexpr const char *os = "Linux";
#elif defined(_DARWIN)
    constexpr const char *os = "Mac";
#else
#error Unknown operating system.
#endif
    const char *br = html ? "<br/>" : "\n";
    auto commit = [&out, br, html](const std::string & name, const std::string & repo, const std::string & commit)
    {
        out << "  " << name << " ";
        if (html)
        {
            out << "<a href=\"https://github.com/" << repo << "/commit/" << commit << "\">" << commit << "</a>";
        }
        else
        {
            out << commit;
        }
        out << br;
    };
    out << "Dwarf Fortress " << DFHack::Version::df_version() << br;
    out << "  " << os << " " << bits << "-bit" << br;
    out << "df-ai " << DF_AI_GIT_DESCRIPTION;
    if (*DFHACK_BUILD_ID)
        out << " (Build ID: " << DFHACK_BUILD_ID << ")";
    out << br;
    commit("code", "BenLubar/df-ai", DF_AI_GIT_COMMIT);
    out << "DFHack " << DFHack::Version::git_description();
    if (*DFHack::Version::dfhack_build_id())
        out << " (Build ID: " << DFHack::Version::dfhack_build_id() << ")";
    out << br;
    commit("library", "DFHack/dfhack", DFHack::Version::git_commit());
    commit("structures", "DFHack/df-structures", DFHack::Version::git_xml_commit());
    out << std::flush;
}

command_result ai_command(color_ostream & out, std::vector<std::string> & args)
{
    CoreSuspender suspend;

    if (args.size() == 1 && args[0] == "version")
    {
        ai_version(out);
        return CR_OK;
    }

    if (args.size() == 1 && args[0] == "validate")
    {
        blueprints_t blueprints(out);
        return blueprints.is_valid ? CR_OK : CR_FAILURE;
    }

    if (args.size() == 2 && args[0] == "validate")
    {
        blueprints_t blueprints(out);
        std::ofstream f(args[1]);
        blueprints.write_rooms(f);
        return blueprints.is_valid ? CR_OK : CR_FAILURE;
    }

    if (!check_enabled(out))
    {
        out << "The AI is currently not running. Use enable df-ai to enable the AI." << std::endl;
        return CR_OK;
    }

    if (args.empty())
    {
        // Run log.cpp - AI::status()
        AI::write_df(out, dwarfAI->status(), "\n", "\n", [](const std::string & s) -> std::string { return DF2CONSOLE(s); });
        return CR_OK;
    }

    if (args.size() == 3 && (args[0] == "bridge" || args[0] == "trigger"))
    {
        // "ai trigger <building id> <0|1>": work a drawbridge or hatch as a
        // linked lever would (the atom smasher at the execution pit:
        // dfai-atom-smasher.lua). Only bridges and hatches, nothing else.
        auto bld = df::building::find(atoi(args[1].c_str()));
        bool ok = bld && (virtual_cast<df::building_bridgest>(bld) || virtual_cast<df::building_hatchst>(bld));
        if (!ok || bld->getBuildStage() < bld->getMaxBuildStage())
        {
            out << "no finished bridge or hatch with that id" << std::endl;
            return CR_WRONG_USAGE;
        }
        bld->setTriggerState(atoi(args[2].c_str()) ? 1 : 0);
        out << "building " << bld->id << " triggered " << (atoi(args[2].c_str()) ? 1 : 0) << std::endl;
        return CR_OK;
    }

    if ((args.size() == 1 || args.size() == 2) && args[0] == "archery-range")
    {
        // "ai archery-range": the state of the owner's two-level range;
        // "ai archery-range test": where df-ai would dig one now (digs nothing)
        if (!dwarfAI)
        {
            out << "df-ai is not running" << std::endl;
            return CR_OK;
        }
        auto & a = dwarfAI->plan.archery_range;
        if (args.size() == 2 && args[1] == "test")
        {
            std::ostringstream why;
            dwarfAI->plan.update_archery_range(out, true, &why);
            out << why.str() << std::endl;
            return CR_OK;
        }
        if (args.size() == 2 && args[1] == "reset")
        {
            // forget the planned range (the dig marks stay: clear them by hand)
            a.clear();
            out << "archery range plan cleared" << std::endl;
            return CR_OK;
        }
        if (a.size() >= 10)
            out << stl_sprintf("range at (%d, %d, %d) dir %d stage %d (0 dig, 1 targets, 2 channel, 3 zone, 4 ready) zone %d, tunnel (%d, %d)-(%d, %d), barracks zone %d", a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a.size() > 10 ? a[10] : -1) << std::endl;
        else
            out << "no range planned yet" << std::endl;
        return CR_OK;
    }

    if ((args.size() == 1 || args.size() == 2) && args[0] == "value-wall")
    {
        // "ai value-wall": where df-ai would build the precious wall (and how
        // much of it); "ai value-wall now" places it
        if (!dwarfAI)
        {
            out << "df-ai is not running" << std::endl;
            return CR_OK;
        }
        std::ostringstream why;
        std::set<int32_t> nobles;
        if (auto fe = plotinfo->main.fortress_entity)
            for (auto asn : fe->positions.assignments)
                if (auto pos = binsearch_in_vector(fe->positions.own, asn->position_id))
                    if (pos->required_office > 0 || pos->required_dining > 0 || pos->required_tomb > 0 || pos->required_bedroom > 0)
                        if (auto hf = df::historical_figure::find(asn->histfig))
                            nobles.insert(hf->unit_id);
        extern bool value_wall_test;
        value_wall_test = args.size() == 2 && args[1] == "test";
        bool ok = dwarfAI->plan.build_value_wall(out, why, nobles, !(args.size() == 2 && args[1] == "now"));
        value_wall_test = false;
        out << (ok ? "" : "no value wall: ") << why.str() << std::endl;
        return CR_OK;
    }

    if ((args.size() == 4 || args.size() == 5) && args[0] == "cistern-tap")
    {
        // "ai cistern-tap X Y Z": plan a tunnel to water from that rock tile
        // the way the cistern's inlet does, and print it. Digs nothing.
        if (!dwarfAI)
        {
            out << "df-ai is not running" << std::endl;
            return CR_OK;
        }
        std::ostringstream why;
        extern bool cistern_tap_test_small;
        cistern_tap_test_small = args.size() == 5 && args[4] == "small";
        bool ok = dwarfAI->plan.plan_cistern_tap(out, nullptr, why, df::coord(atoi(args[1].c_str()), atoi(args[2].c_str()), atoi(args[3].c_str())));
        out << (ok ? "" : "no tunnel: ") << why.str() << std::endl;
        return CR_OK;
    }

    if ((args.size() == 1 || args.size() == 2) && args[0] == "cistern-reroute")
    {
        // "ai cistern-reroute": would a tap from the dug end of the aqueduct
        // beat the planned one? ("now" to do it)
        if (!dwarfAI)
        {
            out << "df-ai is not running" << std::endl;
            return CR_OK;
        }
        std::ostringstream why;
        bool ok = dwarfAI->plan.reroute_cistern_aqueduct(out, why, args.size() == 2 && args[1] == "now");
        out << (ok ? "" : "no reroute: ") << why.str() << std::endl;
        return CR_OK;
    }

    if (args.size() == 1 && args[0] == "cistern-wells")
    {
        // build the wells that were never built (if there is water under them)
        if (!dwarfAI)
        {
            out << "df-ai is not running" << std::endl;
            return CR_OK;
        }
        std::ostringstream os;
        dwarfAI->plan.build_dry_wells(out, os);
        out << os.str();
        return CR_OK;
    }

    if (args.size() == 1 && args[0] == "threats")
    {
        // what the army would do about each dangerous creature in view (read-only)
        if (!dwarfAI)
        {
            out << "df-ai is not running" << std::endl;
            return CR_OK;
        }
        std::ostringstream os;
        dwarfAI->describe_threats(os);
        // line by line: DF2CONSOLE turns a newline into a CP437 glyph
        std::istringstream lines(os.str());
        for (std::string line; std::getline(lines, line); )
            out << DF2CONSOLE(line) << std::endl;
        return CR_OK;
    }

    if (args.size() == 1 && args[0] == "cistern")
    {
        if (!dwarfAI)
        {
            out << "df-ai is not running" << std::endl;
            return CR_OK;
        }
        std::ostringstream os;
        dwarfAI->plan.describe_cistern(os);
        // line by line with endl: a bare out << os.str() never reached
        // dfhack.run_command_silent, so scripts read an empty report
        std::istringstream lines(os.str());
        for (std::string line; std::getline(lines, line); )
            out << line << std::endl;
        return CR_OK;
    }

    if (args.size() == 1 && args[0] == "cavern")
    {
        if (!dwarfAI)
        {
            out << "df-ai is not running" << std::endl;
            return CR_OK;
        }
        std::string why;
        dwarfAI->plan.dig_next_cavern_now(out, why);
        out << why << std::endl;
        return CR_OK;
    }
    if (args.size() == 1 && args[0] == "report")
    {
        std::string str = dwarfAI->report();
        if (str.empty())
        {
            out << "cannot write report during embark" << std::endl;
            return CR_OK;
        }

        std::ofstream f("df-ai-report.log", std::ofstream::trunc);
        AI::write_df(f, str);
        out << "report written to df-ai-report.log" << std::endl;
        return CR_OK;
    }
    if (args.size() == 2 && (args[0] == "enable" || args[0] == "disable"))
    {
        bool enable = args[0] == "enable";

        if (args[1] == "events")
        {
            if (enable == dwarfAI->eventsJson.is_open())
            {
                out << "df-ai-events.json is already " << (enable ? "enabled" : "disabled") << std::endl;
                return CR_OK;
            }

            if (enable)
            {
                dwarfAI->eventsJson.open("df-ai-events.json", std::ofstream::out | std::ofstream::app);
            }
            else
            {
                dwarfAI->eventsJson.close();
            }
            return CR_OK;
        }
#define MODE(name) \
        else if (args[1] == #name) \
        { \
            if (enable == config.name) \
            { \
                out << #name " mode is already " << (enable ? "enabled" : "disabled") << std::endl; \
                return CR_OK; \
            } \
\
            config.set(out, config.name, enable); \
            return CR_OK; \
        }
        MODE(camera)
    }
    return CR_WRONG_USAGE;
}

DFhackCExport command_result plugin_onstatechange(color_ostream & out, state_change_event event)
{
    if (!check_enabled(out))
        return CR_OK;

    // SC_BEGIN_UNLOAD means the PLUGIN is being unloaded (DFHack 53 sends it
    // from Plugin::unload only, never when the game saves or quits). Keep the
    // plan in the loaded save's folder so loading df-ai again picks it up.
    if (event == SC_BEGIN_UNLOAD)
    {
        plugin_unloading = true;
        command_result res = dwarfAI->persist(out);
        if (res != CR_OK)
            return res;
    }

    events.onstatechange(out, event);

    // A world unload (fort lost, abandoned, retired, or quit to the title)
    // drops the AI and its plan; the next fort gets a fresh one. Before, the
    // old fort's AI stayed in memory unless auto-embark was on - and was saved
    // into the next fort's world folder as that fort's plan. (With auto-embark
    // the reset waits for the title screen, which starts the next embark.)
    if (event == SC_WORLD_UNLOADED)
    {
        full_reset_requested = true; // done once the title screen is up (check_enabled)
    }
    return CR_OK;
}

DFhackCExport command_result plugin_onupdate(color_ostream & out)
{
    if (df_ai_setup_failed)
    {
        df_ai_setup_failed = false;
        enabled = false;
        check_enabled(out); // deletes the AI
        return CR_OK;
    }

    if (!check_enabled(out))
        return CR_OK;

    events.onupdate(out);
    return CR_OK;
}

// DFHack calls this every time the game saves: the menu's Save, save and
// quit, autosaves and quicksave. df-ai used to save its plan only on autosave
// and on SC_BEGIN_UNLOAD (which DFHack 53 sends only when the plugin itself
// unloads), so a fort saved from the menu kept the plan of its last autosave,
// or none at all, and the next `enable df-ai` planned the fort from scratch on
// top of everything already built.
DFhackCExport command_result plugin_save_site_data(color_ostream & out)
{
    if (plugin_unloading || !enabled || !dwarfAI)
        return CR_OK;
    if (!World::isFortressMode() || !Maps::IsValid())
        return CR_OK;
    return dwarfAI->persist(out, true);
}
