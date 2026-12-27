#include "dfhack_shared.h"
#include "config.h"
#include "debug.h"

#include <algorithm>
#include <fstream>

#include "json/json.h"

Config config;
DebugCategoryConfig debug_category_config;

static std::string config_name()
{
    return (Core::getInstance().getConfigPath() / "df-ai.json").string();
}

Config::Config() :
    write_console(true),
    write_log(true),
    camera(true),
    manage_labors("game"),
    manage_nobles(true),
    manage_squads(true),
    cancel_announce(0),
    allow_pause(true),
    direct_trade(true),
    manage_justice(true),
    dfhack_handoff(true),
    tavern_keepers(false),
    army_cap(60),
    train_all_year(true),
    train_share(50),
    random_embark(false),
    random_embark_world(""),
    world_size(1),
    embark_width(4),
    embark_height(4)
{
}

void Config::load(color_ostream & out)
{
    std::ifstream f(config_name());
    if (f.good())
    {
        try
        {
            Json::Value v(Json::objectValue);
            f >> v;

            if (v.isMember("write_console"))
            {
                write_console = v["write_console"].asBool();
            }
            else if (v.isMember("debug"))
            {
                write_console = v["debug"].asBool();
            }
            if (v.isMember("write_log"))
            {
                write_log = v["write_log"].asBool();
            }
            if (v.isMember("camera"))
            {
                camera = v["camera"].asBool();
            }
            if (v.isMember("manage_labors"))
            {
                if (v["manage_labors"].isBool())
                {
                    if (v["manage_labors"].asBool())
                    {
                        manage_labors = "autolabor";
                    }
                    else
                    {
                        manage_labors = "";
                    }
                }
                else
                {
                    manage_labors = v["manage_labors"].asString();
                }
            }
            if (v.isMember("manage_nobles"))
            {
                manage_nobles = v["manage_nobles"].asBool();
            }
            if (v.isMember("manage_squads"))
            {
                manage_squads = v["manage_squads"].asBool();
            }
            if (v.isMember("cancel_announce"))
            {
                cancel_announce = v["cancel_announce"].asInt();
            }
            if (v.isMember("allow_pause"))
            {
                allow_pause = v["allow_pause"].asBool();
            }
            if (v.isMember("direct_trade"))
            {
                direct_trade = v["direct_trade"].asBool();
            }
            if (v.isMember("manage_justice"))
            {
                manage_justice = v["manage_justice"].asBool();
            }
            if (v.isMember("dfhack_handoff"))
            {
                dfhack_handoff = v["dfhack_handoff"].asBool();
            }
            if (v.isMember("army_cap"))
            {
                army_cap = v["army_cap"].asInt();
            }
            if (v.isMember("train_all_year"))
            {
                train_all_year = v["train_all_year"].asBool();
            }
            if (v.isMember("train_share"))
            {
                train_share = std::min(100, std::max(0, v["train_share"].asInt()));
            }
            if (v.isMember("tavern_keepers"))
            {
                tavern_keepers = v["tavern_keepers"].asBool();
            }
            if (v.isMember("random_embark"))
            {
                random_embark = v["random_embark"].asBool();
            }
            if (v.isMember("random_embark_world"))
            {
                random_embark_world = v["random_embark_world"].asString();
            }
            if (v.isMember("world_size"))
            {
                world_size = std::min(std::max(int32_t(v["world_size"].asInt()), 0), 4);
            }
            if (v.isMember("embark_width"))
            {
                embark_width = int16_t(std::min(std::max(v["embark_width"].asInt(), 1), 16));
            }
            if (v.isMember("embark_height"))
            {
                embark_height = int16_t(std::min(std::max(v["embark_height"].asInt(), 1), 16));
            }
            if (v.isMember("plan_verbosity"))
            {
                debug_category_config.blueprint = v["plan_verbosity"].asInt();
                if (debug_category_config.blueprint < 0)
                {
                    debug_category_config.blueprint = 0;
                }
            }
#define DFAI_DEBUG_CATEGORY(x) \
            if (v.isMember(#x "_debug")) \
            { \
                debug_category_config.x = v[#x "_debug"].isBool() ? \
                    (v[#x "_debug"].asBool() ? 1 : 0) : \
                    v[#x "_debug"].asInt(); \
                if (debug_category_config.x < 0) \
                { \
                    out << "AI warning: debug levels cannot be negative (" #x << " level was set to " << debug_category_config.x << ")" << std::endl; \
                    debug_category_config.x = 0; \
                } \
                if (DFAI_IS_RELEASE && debug_category_config.x > 3) \
                { \
                    out << "AI warning: debug levels higher than 3 are not supported in release builds (" #x << " level is set to " << debug_category_config.x << ")" << std::endl; \
                } \
            } \
            else \
            { \
                debug_category_config.x = 0; \
            }
DFAI_DEBUG_CATEGORIES
#undef DFAI_DEBUG_CATEGORY
        }
        catch (Json::Exception & ex)
        {
            out << "AI: loading config failed: " << ex.what() << std::endl;
        }
    }
}

template<typename T>
inline void setComment(Json::Value & value, const T & t, const std::string & comment, Json::CommentPlacement placement = Json::commentBefore)
{
    value = t;
    value.setComment(comment, placement);
}

void Config::save(color_ostream & out)
{
    Json::Value v(Json::objectValue);
    setComment(v["write_console"], write_console, "// true or false: should the AI say what it's thinking in the DFHack console?");
    setComment(v["write_log"], write_log, "// true or false: should the AI say what it's thinking in df-ai.log?");
    setComment(v["camera"], camera, "// true or false: should the AI automatically follow dwarves it thinks are interesting?");
    setComment(v["manage_labors"], manage_labors, "// \"game\" (default): the game's own labor system, with df-ai keeping the Miners, Woodcutters and Hunters work details staffed; \"autolabor\" for DFHack's autolabor; \"\" to leave labors alone.");
    setComment(v["manage_nobles"], manage_nobles, "// true or false: should the AI assign administrators in the fortress?");
    setComment(v["manage_squads"], manage_squads, "// true or false: should the AI create squads and draft, merge or dismiss soldiers? false leaves squad membership to the player (the AI still arms, trains and commands the squads).");
    setComment(v["cancel_announce"], Json::Int(cancel_announce), "// how many job cancellation notices to show. 0: none, 1: some, 2: most, 3: all");
    setComment(v["allow_pause"], allow_pause, "// true or false: should df-ai allow the game to be paused?");
    setComment(v["direct_trade"], direct_trade, "// true or false: (experimental) should df-ai complete caravan trades itself? if false, goods are moved to the depot and you trade by hand.");
    setComment(v["manage_justice"], manage_justice, "// true or false: (experimental) should df-ai convict criminals through the Justice menu? a conviction cannot be undone (but DFHack's \"justice pardon\" ends a sentence).");
    setComment(v["dfhack_handoff"], dfhack_handoff, "// true or false: leave the jobs DFHack's own tools do to them (suspendmanager unsuspends jobs, autochop fells trees, autobutcher culls livestock, tailor orders clothes, autoslab engraves ghosts' slabs; autofarm and autoclothing are switched off because df-ai plans the crops and tailor does the clothes).");
    setComment(v["tavern_keepers"], tavern_keepers, "// true or false: should df-ai staff taverns with tavern keepers? false (default) takes every keeper off duty: dwarves still drink from barrels, but nobody serves extra mugs.");
    setComment(v["army_cap"], Json::Int(army_cap), "// most citizens the AI keeps in squads (0: no cap). Default 60.");
    setComment(v["train_all_year"], train_all_year, "// true or false: should every squad train all year (true, default) instead of taking turns, 3 months each?");
    setComment(v["train_share"], Json::Int(train_share), "// with train_all_year: percent of each squad (at least 2) that trains each month; the rest work civilian jobs. Default 50; 100 = the whole squad trains.");
    setComment(v["random_embark"], random_embark, "// true or false: (experimental) should df-ai create or pick a world and embark automatically from the title screen, and start a new fort after one falls?");
    setComment(v["random_embark_world"], random_embark_world, "// save folder name (e.g. \"region1\") of an existing world to embark in, or \"\" to generate a new world.");
    setComment(v["world_size"], Json::Int(world_size), "// size of generated worlds: 0: pocket, 1: smaller, 2: small, 3: medium, 4: large");
    setComment(v["embark_width"], Json::Int(embark_width), "// width of the embark area in local tiles (1-16)");
    setComment(v["embark_height"], Json::Int(embark_height), "// height of the embark area in local tiles (1-16)");

#define DFAI_DEBUG_CATEGORY(x) \
    if (!DFAI_IS_RELEASE || debug_category_config.x) \
        setComment(v[#x "_debug"], debug_category_config.x, "// hidden option; writes a LOT of information to df-ai-debug.log");
DFAI_DEBUG_CATEGORIES
#undef DFAI_DEBUG_CATEGORY

    std::ofstream f(config_name(), std::ofstream::trunc);
    f << v;
    if (f.fail())
    {
        out << "failed to write " << config_name() << std::endl;
    }
}
