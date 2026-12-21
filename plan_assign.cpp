#include "ai.h"
#include "plan.h"

#include "modules/Buildings.h"
#include "modules/Maps.h"
#include "df/tiletype.h"
#include "df/building_extents_type.h"
#include "df/building_squad_infost.h"
#include "Core.h"
#include "PluginManager.h"
#include "LuaTools.h"
#include <fstream>
#include "df/entity_position.h"
#include "modules/Units.h"

#include "df/building_civzonest.h"
#include "df/general_ref.h"
#include "df/squad.h"
#include "df/world.h"
#include "df/buildings_other_id.h"

REQUIRE_GLOBAL(world);
#include "df/squad_use_flags.h"
#include "modules/Military.h"
#include "df/caste_raw.h"
#include "df/creature_raw.h"
#include "df/squad.h"

void Plan::new_citizen(color_ostream & out, int32_t uid)
{
    add_task(task_type::check_idle);
    getdiningroom(out, uid);
    getbedroom(out, uid);

    size_t required_jail_cells = ai.pop.citizen.size() / 10;
    ai.find_room(room_type::jail, [this, &out, &required_jail_cells](room *r) -> bool
    {
        if (required_jail_cells == 0)
        {
            return true;
        }

        if (r->status == room_status::plan)
        {
            return false;
        }

        for (auto f : r->layout)
        {
            if (f->type == layout_type::cage || f->type == layout_type::restraint)
            {
                if (!f->ignore)
                {
                    required_jail_cells--;
                    if (required_jail_cells == 0)
                    {
                        return true;
                    }
                }
                else
                {
                    f->ignore = false;
                    required_jail_cells--;
                    if (r->status == room_status::finished)
                    {
                        furnish_room(out, r);
                    }
                    if (required_jail_cells == 0)
                    {
                        return true;
                    }
                }
            }
        }
        return false;
    });
}

void Plan::del_citizen(color_ostream & out, int32_t uid)
{
    freecommonrooms(out, uid);
    freebedroom(out, uid);
}

void Plan::getbedroom(color_ostream & out, int32_t id)
{
    room *r = ai.find_room(room_type::bedroom, [id](room *r) -> bool { return r->owner == id; });
    if (!r || r->status == room_status::plan)
    {
        // a fort df-ai took over: the dwarf already sleeps in a bedroom the
        // player zoned (owner's fort: 86 bedrooms from his rooms.csv stamps).
        // Don't dig and hand out a second one (76 "can't getbedroom" and 54
        // new bedroom digs in the first game month of the takeover test).
        if (df::unit *u = df::unit::find(id))
        {
            for (auto b : u->owned_buildings)
            {
                if (!b || b->type != civzone_type::Bedroom)
                    continue;
                bool ours = false;
                for (auto pr : rooms_and_corridors)
                {
                    if (pr->zone_id == b->id)
                    {
                        ours = true;
                        break;
                    }
                }
                if (!ours)
                {
                    // a df-ai bedroom still only planned for them goes back
                    if (r)
                        set_owner(out, r, -1);
                    return;
                }
            }
        }
    }
    if (!r)
        r = ai.find_room(room_type::bedroom, [](room *r) -> bool { return r->status != room_status::plan && r->owner == -1; });
    if (!r)
        r = ai.find_room(room_type::bedroom, [](room *r) -> bool { return r->status == room_status::plan && !r->queue_dig; });
    if (r)
    {
        wantdig(out, r, -1);
        set_owner(out, r, id);
        ai.debug(out, "assign " + AI::describe_room(r));
        if (r->status == room_status::finished)
            furnish_room(out, r);
    }
    else
    {
        ai.debug(out, stl_sprintf("[ERROR] AI can't getbedroom(%d)", id));
    }
}

void Plan::getdiningroom(color_ostream & out, int32_t id)
{
    // skip allocating space if there's already a dining room for this dwarf.
    auto is_user = [id](furniture *f) -> bool
    {
        return f->users.count(id);
    };
    if (ai.find_room(room_type::dininghall, [is_user](room *r) -> bool
    {
        return std::find_if(r->layout.begin(), r->layout.end(), is_user) != r->layout.end();
    }))
        return;

    if (room *r = ai.find_room(room_type::farmplot, [](room *r_) -> bool
    {
        return r_->farm_type == farm_type::food &&
            !r_->outdoor &&
            r_->users.size() < r_->has_users;
    }))
    {
        wantdig(out, r, -3);
        r->users.insert(id);
    }

    if (room *r = ai.find_room(room_type::farmplot, [](room *r_) -> bool
    {
        return r_->farm_type == farm_type::cloth &&
            !r_->outdoor &&
            r_->users.size() < r_->has_users;
    }))
    {
        wantdig(out, r, -3);
        r->users.insert(id);
    }

    if (room *r = ai.find_room(room_type::farmplot, [](room *r_) -> bool
    {
        return r_->farm_type == farm_type::food &&
            r_->outdoor &&
            r_->users.size() < r_->has_users;
    }))
    {
        wantdig(out, r, -3);
        r->users.insert(id);
    }

    if (room *r = ai.find_room(room_type::farmplot, [](room *r_) -> bool
    {
        return r_->farm_type == farm_type::cloth &&
            r_->outdoor &&
            r_->users.size() < r_->has_users;
    }))
    {
        wantdig(out, r, -3);
        r->users.insert(id);
    }

    if (room *r = ai.find_room(room_type::dininghall, [](room *r_) -> bool
    {
        for (auto it = r_->layout.begin(); it != r_->layout.end(); it++)
        {
            furniture *f = *it;
            if (f->has_users && f->users.size() < f->has_users)
                return true;
        }
        return false;
    }))
    {
        wantdig(out, r, -2);
        for (auto it = r->layout.begin(); it != r->layout.end(); it++)
        {
            furniture *f = *it;
            if (f->type == layout_type::table && f->users.size() < f->has_users)
            {
                f->ignore = false;
                f->users.insert(id);
                break;
            }
        }
        for (auto it = r->layout.begin(); it != r->layout.end(); it++)
        {
            furniture *f = *it;
            if (f->type == layout_type::chair && f->users.size() < f->has_users)
            {
                f->ignore = false;
                f->users.insert(id);
                break;
            }
        }
        if (r->status == room_status::finished)
        {
            furnish_room(out, r);
        }
    }
}

// The player (or DFHack preserve-rooms) already housed this noble: they own an
// office, dining hall or tomb zone that isn't one of df-ai's rooms. That is a
// hand-built fort df-ai took over (owner's watch session: noble suites stamped
// by hand and reserved per ROLE with preserve-rooms, so the suite passes to the
// next holder). Leave those nobles alone instead of digging and assigning a
// second suite that preserve-rooms and df-ai would then fight over.
static bool noble_housed_by_player(const std::set<int32_t> & ai_zones, df::unit *u)
{
    for (auto b : u->owned_buildings)
    {
        if (!b || ai_zones.count(b->id))
            continue;
        switch (b->type)
        {
        case civzone_type::Office:
        case civzone_type::DiningHall:
        case civzone_type::Tomb:
            return true;
        default:
            break;
        }
    }
    return false;
}

// Hand a df-ai noble suite to DFHack preserve-rooms, reserved for the ROLE
// (not the person), so a new mayor/baron inherits it like in the owner's fort.
// Only when preserve-rooms is enabled; idempotent (skips zones already reserved).
static void reserve_suite_for_role(color_ostream & out, AI & ai, room *base, const std::string & code)
{
    auto plugin = Core::getInstance().getPluginManager()->getPluginByName("preserve-rooms");
    if (!plugin || !plugin->is_enabled() || code.empty())
        return;
    // Runs in DFHack's core Lua state and RETURNS whether the zone is
    // reserved now (a stale global from an earlier call once read as success
    // when nothing was reserved). preserve-rooms fills its role table on map
    // load only if its module was loaded by then: fill it here if empty.
    // A promotion chain with two posts held at once (sheriff and captain of
    // the guard) is skipped: the reservation would give the sheriff's office
    // to the captain and df-ai and preserve-rooms would fight over it; those
    // keep df-ai's own per-person assignment.
    static const char *chunk =
        "local zone_id, code = ...\n"
        "local pr = require('plugins.preserve-rooms')\n"
        "if next(pr.code_lookup) == nil and dfhack.onStateChange['preserve-rooms'] then dfhack.onStateChange['preserve-rooms'](SC_MAP_LOADED) end\n"
        "local b = df.building.find(zone_id)\n"
        "local f = pr.preserve_rooms_getRoleAssignmentForZone\n"
        "if not b or not f then return false end\n"
        "if f(b) ~= '' then return true end\n"
        "local g = pr.code_lookup[code:lower()]\n"
        "if not g then return false end\n"
        "local n = 0\n"
        "for _, c in ipairs(g) do n = n + #dfhack.units.getUnitsByNobleRole(c) end\n"
        "if n > 1 then return false end\n"
        "pr.assignToRole(code, b)\n"
        "return f(b) ~= ''\n";
    for (auto r : ai.plan.all_rooms())
    {
        if (r->type != room_type::nobleroom || r->noblesuite != base->noblesuite || r->zone_id == -1)
            continue;
        bool ok = false;
        {
            auto L = DFHack::Core::getInstance().getLuaState();
            Lua::StackUnwinder top(L);
            if (luaL_loadbuffer(L, chunk, strlen(chunk), "dfai-preserve-rooms") == 0)
            {
                lua_pushinteger(L, r->zone_id);
                lua_pushstring(L, code.c_str());
                if (Lua::SafeCall(out, L, 2, 1, false))
                    ok = lua_toboolean(L, -1);
            }
        }
        if (ok && !r->role_reserved)
            ai.debug(out, stl_sprintf("[nobles] reserved %s for role %s with preserve-rooms", AI::describe_room(r).c_str(), code.c_str()));
        else if (!ok)
        {
            static std::set<int32_t> warned;
            if (warned.insert(r->zone_id).second)
                ai.debug(out, stl_sprintf("[nobles] %s stays df-ai's (preserve-rooms not used for role %s)", AI::describe_room(r).c_str(), code.c_str()));
        }
        r->role_reserved = ok;
    }
}

void Plan::attribute_noblerooms(color_ostream & out, const std::set<int32_t> & id_list_in)
{
    std::set<int32_t> ai_zones;
    for (auto r : rooms_and_corridors)
    {
        if (r->zone_id != -1)
            ai_zones.insert(r->zone_id);
    }
    std::set<int32_t> id_list;
    for (auto id : id_list_in)
    {
        df::unit *u = df::unit::find(id);
        if (u && noble_housed_by_player(ai_zones, u))
        {
            // drop any df-ai suite they hold too; the player's suite wins
            continue;
        }
        id_list.insert(id);
    }

    // XXX tomb may be populated...
    while (room *old = ai.find_room(room_type::nobleroom, [id_list](room *r) -> bool { return r->owner != -1 && !id_list.count(r->owner); }))
    {
        old->required_value = 0;
        set_owner(out, old, -1);
    }

    for (auto it = id_list.begin(); it != id_list.end(); it++)
    {
        // the noble may be off the map (on a raid or mission): DF removes the
        // unit, and getNoblePositions(nullptr) throws, which crashed the game
        // in a loop. Keep their rooms and look again when they're back.
        df::unit *noble = df::unit::find(*it);
        if (!noble)
            continue;
        std::vector<Units::NoblePosition> entpos;
        Units::getNoblePositions(&entpos, noble);
        // DF's own owner first: preserve-rooms may have handed a reserved
        // suite to this noble when the role changed hands
        int32_t uid = *it;
        room *base = ai.find_room(room_type::nobleroom, [uid](room *r) -> bool {
            auto z = virtual_cast<df::building_civzonest>(df::building::find(r->zone_id));
            return z && z->assigned_unit_id == uid;
        });
        if (!base)
            base = ai.find_room(room_type::nobleroom, [it](room *r) -> bool { return r->owner == *it; });
        if (!base)
            base = ai.find_room(room_type::nobleroom, [](room *r) -> bool { return r->owner == -1 && !r->role_reserved; });
        if (!base)
            continue;
        std::set<nobleroom_type::type> seen;
        while (room *r = ai.find_room(room_type::nobleroom, [base, seen](room *r_) -> bool { return r_->noblesuite == base->noblesuite && !seen.count(r_->nobleroom_type); }))
        {
            seen.insert(r->nobleroom_type);
            set_owner(out, r, *it);
#define DIG_ROOM_IF(type, req) \
            if (r->nobleroom_type == nobleroom_type::type && std::find_if(entpos.begin(), entpos.end(), [](Units::NoblePosition np) -> bool { return np.position->required_ ## req > 0; }) != entpos.end()) \
            { \
                for (auto & np : entpos) \
                { \
                    r->required_value = r->required_value > np.position->required_ ## req ? r->required_value : np.position->required_ ## req; \
                } \
                wantdig(out, r, -2); \
            }
            DIG_ROOM_IF(tomb, tomb);
            DIG_ROOM_IF(dining, dining);
            DIG_ROOM_IF(bedroom, bedroom);
            DIG_ROOM_IF(office, office);
#undef DIG_ROOM_IF
        }
        if (!entpos.empty() && entpos.front().position)
            reserve_suite_for_role(out, ai, base, entpos.front().position->code);
    }
}

void Plan::getsoldierbarrack(color_ostream & out, int32_t id)
{
    df::unit *u = df::unit::find(id);
    if (!u)
        return;
    int32_t squad_id = u->military.squad_id;
    if (squad_id == -1)
        return;

    room *r = ai.find_room(room_type::barracks, [squad_id](room *r) -> bool { return r->squad_id == squad_id; });
    if (!r && main_barracks())
    {
        // Owner's rule: ONE barracks for every squad (one_shared_barracks
        // puts this squad there). Digging a planned 7x8 barracks room per
        // squad, each with its own one-target range, was the old style.
        return;
    }
    if (!r)
    {
        r = ai.find_room(room_type::barracks, [](room *r) -> bool { return r->squad_id == -1; });
        if (!r)
        {
            ai.debug(out, "[ERROR] no free barracks");
            return;
        }
        r->squad_id = squad_id;
        ai.debug(out, stl_sprintf("squad %d assign %s", squad_id, AI::describe_room(r).c_str()));
        wantdig(out, r, -2);
        if (df::building *bld = r->dfbuilding())
        {
            assign_barrack_squad(out, bld, squad_id);
        }
    }

    auto find_furniture = [id, r](layout_type::type type)
    {
        for (auto f : r->layout)
        {
            if (f->type == type && f->users.count(id))
            {
                f->ignore = false;
                return;
            }
        }
        for (auto f : r->layout)
        {
            if (f->type == type && f->users.size() < f->has_users)
            {
                f->users.insert(id);
                f->ignore = false;
                return;
            }
        }
    };
    find_furniture(layout_type::weapon_rack);
    find_furniture(layout_type::armor_stand);
    find_furniture(layout_type::bed);
    find_furniture(layout_type::cabinet);
    find_furniture(layout_type::chest);
    find_furniture(layout_type::archery_target);

    if (r->status == room_status::finished)
    {
        furnish_room(out, r);
    }
}

void Plan::assign_barrack_squad(color_ostream &, df::building *bld, int32_t squad_id)
{
    // In DF v50+, squads are assigned to barracks/archery zones, not furniture.
    auto zone = virtual_cast<df::building_civzonest>(bld);
    if (!zone && bld)
    {
        std::vector<df::building_civzonest *> zones;
        Buildings::findCivzonesAt(&zones, df::coord(bld->centerx, bld->centery, bld->z));
        for (auto z : zones)
        {
            if (z->type == civzone_type::Barracks || z->type == civzone_type::ArcheryRange)
            {
                zone = z;
                break;
            }
        }
    }
    if (!zone || !df::squad::find(squad_id))
    {
        return;
    }

    if (zone->type == civzone_type::Barracks)
        if (auto mb = main_barracks())
            if (mb != zone)
                return; // one barracks for everyone (owner): see one_shared_barracks

    df::squad_use_flags flags;
    flags.bits.sleep = 1;
    flags.bits.train = 1;
    flags.bits.indiv_eq = 1;
    flags.bits.squad_eq = 1; // owner's barracks: all four uses
    Military::updateRoomAssignments(squad_id, zone->id, flags);

    // A squad whose room is only an archery range never got a training
    // activity or its weapons (squad 67 stood idle, unarmed). Give it a
    // barracks too; DF lets squads share one.
    if (zone->type != civzone_type::Barracks)
    {
        // the least crowded one (Population::least_loaded_barracks), not
        // the first: every range-only squad used to pile into one barracks
        if (auto z = ai.pop.least_loaded_barracks())
        {
            // a shared barracks has beds for its own squad only
            df::squad_use_flags shared = flags;
            shared.bits.sleep = 0;
            Military::updateRoomAssignments(squad_id, z->id, shared);
        }
    }
}

void Plan::getcoffin(color_ostream & out)
{
    if (room *r = ai.find_room(room_type::cemetery, [](room *r_) -> bool { return std::find_if(r_->layout.begin(), r_->layout.end(), [](furniture *f) -> bool { return f->has_users && f->users.empty(); }) != r_->layout.end(); }))
    {
        wantdig(out, r, -1);
        for (auto it = r->layout.begin(); it != r->layout.end(); it++)
        {
            furniture *f = *it;
            if (f->type == layout_type::coffin && f->users.empty())
            {
                f->users.insert(-1);
                f->ignore = false;
                break;
            }
        }
        if (r->status == room_status::finished)
        {
            furnish_room(out, r);
        }
    }
}

// free the bedroom assigned to this dwarf. The furniture and the bedroom
// zone stay: the next dwarf getbedroom() hands the room to moves into a
// furnished room (try_furnish skips furniture that still stands). It used to
// deconstruct the bed, chest, cabinet and statue and drop the zone, then
// build them all again for the next owner: after Chantedink's 277-09 siege
// (70 dead in five days) 156 DestroyBuilding jobs (47 beds, 34 boxes, 38
// cabinets, 37 statues) sat queued, soldiers worked them mid-siege, and
// every one would be rebuilt at the next assignment (ralph run 279).
void Plan::freebedroom(color_ostream & out, int32_t id)
{
    if (room *r = ai.find_room(room_type::bedroom, [id](room *r_) -> bool { return r_->owner == id; }))
    {
        ai.debug(out, "free " + AI::describe_room(r));
        set_owner(out, r, -1);
        // furniture that is gone (destroyed, or taken down by an older
        // build) is built again when the room is next assigned
        for (auto f : r->layout)
        {
            if (f->bld_id != -1 && !df::building::find(f->bld_id))
                f->bld_id = -1;
        }
    }
}

// free / deconstruct the common facilities assigned to this dwarf
// optionnaly restricted to a single subtype among:
//  [dininghall, farmplots, barracks]
void Plan::freecommonrooms(color_ostream & out, int32_t id)
{
    freecommonrooms(out, id, room_type::dininghall);
    freecommonrooms(out, id, room_type::farmplot);
    freecommonrooms(out, id, room_type::barracks);
}

void Plan::freecommonrooms(color_ostream & out, int32_t id, room_type::type subtype)
{
    if (subtype == room_type::farmplot)
    {
        ai.find_room(subtype, [id](room *r) -> bool
        {
            r->users.erase(id);
            return false;
        });
    }
    else
    {
        ai.find_room(subtype, [this, &out, id](room *r) -> bool
        {
            for (auto it = r->layout.begin(); it != r->layout.end(); it++)
            {
                furniture *f = *it;
                if (!f->has_users)
                    continue;
                if (f->ignore)
                    continue;
                if (f->users.erase(id) && f->users.empty() && !past_initial_phase)
                {
                    // delete the specific table/chair/bed/etc for the dwarf
                    if (f->bld_id != -1 && f->bld_id != r->bld_id)
                    {
                        if (df::building *bld = df::building::find(f->bld_id))
                        {
                            Buildings::deconstruct(bld);
                        }
                        f->bld_id = -1;
                        f->ignore = true;
                    }

                    // clear the whole room if it is entirely unused
                    if (r->bld_id != -1 && std::find_if(r->layout.begin(), r->layout.end(), [](furniture *f) -> bool { return f->has_users && !f->users.empty(); }) == r->layout.end())
                    {
                        if (df::building *bld = r->dfbuilding())
                        {
                            Buildings::deconstruct(bld);
                        }
                        r->bld_id = -1;
                        remove_room_zone(out, r);

                        if (r->squad_id != -1)
                        {
                            ai.debug(out, stl_sprintf("squad %d free %s", r->squad_id, AI::describe_room(r).c_str()));
                            r->squad_id = -1;
                        }
                    }
                }
            }
            return false;
        });
    }
}

void Plan::freesoldierbarrack(color_ostream & out, int32_t id)
{
    freecommonrooms(out, id, room_type::barracks);
}

// the grazing value of an animal's caste (0 when there is none to read)
static int32_t pasture_grazer(df::unit *u)
{
    if (!u)
        return 0;
    auto race = df::creature_raw::find(u->race);
    if (!race || u->caste < 0 || size_t(u->caste) >= race->caste.size() || !race->caste[u->caste])
        return 0;
    return race->caste[u->caste]->misc.grazer;
}

// Grass an animal needs, in pasture tiles. df-ai's old rule fitted animals
// as if every pasture were 11x11 (121 tiles): an animal with grazer value g
// took 121/g of one, i.e. 14641/g tiles (a cow 28, a horse 24, a goat 4).
// Pastures are now often smaller (5x5, 7x7): Boatsbrands packed 18 grazers
// into a 5x5 and 45 animals starved while three pastures stood empty.
static int32_t grass_need(df::unit *u)
{
    int32_t g = pasture_grazer(u);
    return g > 0 ? std::max<int32_t>(1, 14641 / g) : 0;
}
static int32_t pasture_area(room *r)
{
    df::coord sz = r->size();
    return std::max<int32_t>(1, int32_t(sz.x) * int32_t(sz.y));
}
// grass the animals already in a pasture need (drops dead or vanished ones)
static int32_t pasture_load(room *r, int32_t except = -1)
{
    int32_t sum = 0;
    for (auto it = r->users.begin(); it != r->users.end(); )
    {
        // an animal butchered or gone from the map leaves its id here:
        // df::unit::find returned null and df-ai crashed on load
        df::unit *u = df::unit::find(*it);
        if (!u || Units::isDead(u))
        {
            it = r->users.erase(it);
            continue;
        }
        if (*it != except)
            sum += grass_need(u);
        it++;
    }
    return sum;
}

// The same sums on the game's own pasture zones, whoever made them: at
// Boatsbrands five of the six pens weren't linked to a df-ai room, so a
// room-only check never saw the crowding
static int32_t zone_area(df::building_civzonest *z)
{
    return std::max<int32_t>(1, (z->x2 - z->x1 + 1) * (z->y2 - z->y1 + 1));
}
static int32_t zone_grass(df::building_civzonest *z)
{
    int32_t g = 0;
    for (int32_t x = z->x1; x <= z->x2; x++)
        for (int32_t y = z->y1; y <= z->y2; y++)
        {
            if (z->room.extents && !z->room.extents[(y - z->room.y) * z->room.width + (x - z->room.x)])
                continue;
            if (auto tt = Maps::getTileType(x, y, z->z))
            {
                auto tm = ENUM_ATTR(tiletype, material, *tt);
                if (tm == tiletype_material::GRASS_LIGHT || tm == tiletype_material::GRASS_DARK)
                    g++;
            }
        }
    return g;
}
static int32_t zone_load(df::building_civzonest *z, int32_t except = -1)
{
    int32_t sum = 0;
    for (auto id : z->assigned_units)
    {
        if (id == except)
            continue;
        df::unit *u = df::unit::find(id);
        if (u && !Units::isDead(u))
            sum += grass_need(u);
    }
    return sum;
}
// grass a zone can still feed: its grass tiles (all of its tiles count while
// the grass is at least a fifth, as it grows back) minus what's eating there
static int32_t zone_free(df::building_civzonest *z, int32_t except = -1)
{
    int32_t area = zone_area(z), grass = zone_grass(z);
    if (grass < area / 5)
        return -1;
    return area - zone_load(z, except);
}

int32_t Plan::pasture_zone_free(df::building_civzonest *z)
{
    return z ? zone_free(z) : -1;
}
int32_t Plan::pasture_grass_need(df::unit *u)
{
    return grass_need(u);
}

static int32_t zone_tiles(df::building_civzonest *z)
{
    if (!z->room.extents)
        return zone_area(z);
    int32_t n = 0;
    for (int32_t i = 0; i < z->room.width * z->room.height; i++)
        if (z->room.extents[i])
            n++;
    return n;
}

df::building_civzonest *Plan::main_barracks()
{
    // the owner's barracks over the archery range, once it stands
    if (archery_range.size() >= 11 && archery_range[4] >= 4)
        if (auto z = virtual_cast<df::building_civzonest>(df::building::find(archery_range[10])))
            if (z->type == civzone_type::Barracks && z->spec_sub_flag.bits.active)
                return z;
    df::building_civzonest *best = nullptr;
    size_t best_sq = 0;
    int32_t best_area = 0;
    for (auto b : world->buildings.other.ZONE_BARRACKS)
    {
        auto z = virtual_cast<df::building_civzonest>(b);
        if (!z || z->type != civzone_type::Barracks || !z->spec_sub_flag.bits.active)
            continue;
        size_t sq = 0;
        for (auto i : z->squad_room_info)
            if (i && df::squad::find(i->squad_id))
                sq++;
        int32_t area = zone_tiles(z);
        if (!best || sq > best_sq || (sq == best_sq && area > best_area))
        {
            best = z;
            best_sq = sq;
            best_area = area;
        }
    }
    return best;
}

df::building_civzonest *Plan::main_pasture()
{
    auto indoor = indoor_pasture_zone();
    df::building_civzonest *best = nullptr;
    int32_t best_n = 0;
    for (auto b : world->buildings.other.ZONE_PEN)
    {
        auto z = virtual_cast<df::building_civzonest>(b);
        if (!z || z == indoor || z->type != civzone_type::Pen || !z->spec_sub_flag.bits.active)
            continue;
        int32_t n = zone_tiles(z);
        if (n > best_n)
        {
            best = z;
            best_n = n;
        }
    }
    return best;
}

// 0: not pasture, 1: open floor the pasture may take in (patchy surface:
// shrubs, pebbles and bare soil break the grass up, and growth that only
// crossed grass stopped at the first gap), 2: grass
static int pasture_tile_ok(df::coord t)
{
    auto tt = Maps::getTileType(t);
    if (!tt)
        return 0;
    auto tm = ENUM_ATTR(tiletype, material, *tt);
    auto ts = ENUM_ATTR(tiletype, shape, *tt);
    if (ts != tiletype_shape::FLOOR && ts != tiletype_shape::SHRUB && ts != tiletype_shape::SAPLING && ts != tiletype_shape::PEBBLES && ts != tiletype_shape::BOULDER)
        return 0;
    bool grass = tm == tiletype_material::GRASS_LIGHT || tm == tiletype_material::GRASS_DARK;
    if (!grass && tm != tiletype_material::SOIL && tm != tiletype_material::PLANT && tm != tiletype_material::STONE && tm != tiletype_material::MINERAL && tm != tiletype_material::GRASS_DRY && tm != tiletype_material::GRASS_DEAD)
        return 0;
    auto des = Maps::getTileDesignation(t);
    if (!des || des->bits.hidden || des->bits.flow_size > 0)
        return 0;
    // only open ground under the sky (never into the fort)
    if (!grass && !des->bits.outside)
        return 0;
    // no real building on it, and no other zone (no overlap with farms,
    // meeting areas or another pen)
    if (auto b = Buildings::findAtTile(t))
        if (b->getType() != building_type::Civzone)
            return 0;
    // overlapping a fruit-gathering zone or an EMPTY pen is harmless (the
    // stream fort's pasture sat boxed in by two 31x31 gathering zones and an
    // emptied old pen while its herd needed twice the grass)
    std::vector<df::building_civzonest *> zs;
    if (Buildings::findCivzonesAt(&zs, t))
        for (auto z : zs)
        {
            if (z->type == civzone_type::PlantGathering)
                continue;
            if (z->type == civzone_type::Pen && z->assigned_units.empty())
                continue;
            return 0;
        }
    return grass ? 2 : 1;
}

// Grow the main pasture in place, one ring of neighbouring grass at a time,
// when its own grass is grazed down below a third of its tiles. The zone's
// tile mask (room.extents) is rebuilt over the new bounds, the same way the
// game's own "paint into zone" does it.
void Plan::grow_main_pasture(color_ostream & out)
{
    auto z = main_pasture();
    if (!z || !z->room.extents)
        return;
    int32_t tiles = zone_tiles(z);
    int32_t grass = zone_grass(z);
    // the herd's grazing need: a small pen chosen as the one pasture for
    // every animal (stream fort: a 9x9 with 50 grass for 27 grazers) has to
    // grow to fit the herd at once, not 20 tiles at a time as it starves
    int32_t need = 0;
    for (auto uid : z->assigned_units)
        need += grass_need(df::unit::find(uid));
    bool short_of_need = grass < need + need / 4;
    if (tiles >= 4000 || (grass * 3 >= tiles && !short_of_need))
        return;
    int32_t want = std::max<int32_t>(20, tiles / 10);
    if (short_of_need)
        want = std::max<int32_t>(want, std::min<int32_t>(400, need + need / 4 - grass + 10));

    std::set<df::coord> in, add;
    int32_t added_grass = 0;
    for (int16_t dx = 0; dx < z->room.width; dx++)
        for (int16_t dy = 0; dy < z->room.height; dy++)
            if (z->room.extents[dx + z->room.width * dy])
                in.insert(df::coord(z->room.x + dx, z->room.y + dy, z->z));
    std::vector<df::coord> frontier(in.begin(), in.end());
    for (int ring = 0; ring < 30 && added_grass < want && int32_t(add.size()) < 3 * want && !frontier.empty(); ring++)
    {
        std::vector<df::coord> next;
        for (auto c : frontier)
        {
            for (auto d : { df::coord(1, 0, 0), df::coord(-1, 0, 0), df::coord(0, 1, 0), df::coord(0, -1, 0) })
            {
                df::coord n = c + d;
                if (added_grass >= want || int32_t(add.size()) >= 3 * want)
                    break;
                if (in.count(n) || add.count(n))
                    continue;
                int ok = pasture_tile_ok(n);
                if (!ok)
                    continue;
                if (ok == 2)
                    added_grass++;
                add.insert(n);
                next.push_back(n);
            }
        }
        frontier = next;
    }
    if (added_grass == 0)
    {
        static int32_t warned = -1;
        if (warned != z->id)
        {
            warned = z->id;
            ai.debug(out, stl_sprintf("[PASTURE] main pasture %d is grazed down or too small (%d grass of %d tiles, herd needs %d) and has no free grass next to it to grow into", z->id, grass, tiles, need));
        }
        return;
    }
    int16_t x1 = z->x1, y1 = z->y1, x2 = z->x2, y2 = z->y2;
    for (auto c : add)
    {
        x1 = std::min(x1, c.x); y1 = std::min(y1, c.y);
        x2 = std::max(x2, c.x); y2 = std::max(y2, c.y);
    }
    int16_t w = x2 - x1 + 1, h = y2 - y1 + 1;
    auto ext = new df::building_extents_type[w * h]();
    for (auto c : in)
        ext[(c.x - x1) + w * (c.y - y1)] = building_extents_type::Stockpile;
    for (auto c : add)
        ext[(c.x - x1) + w * (c.y - y1)] = building_extents_type::Stockpile;
    delete[] z->room.extents;
    z->room.extents = ext;
    z->room.x = x1;
    z->room.y = y1;
    z->room.width = w;
    z->room.height = h;
    z->x1 = x1; z->y1 = y1; z->x2 = x2; z->y2 = y2;
    z->centerx = (x1 + x2) / 2;
    z->centery = (y1 + y2) / 2;
    ai.debug(out, stl_sprintf("[PASTURE] main pasture %d short of grass (%d grass of %d tiles, herd needs %d): grew by %d tiles (%d grass) to %d (bounds %d,%d-%d,%d z%d)", z->id, grass, tiles, need, int(add.size()), added_grass, tiles + int(add.size()), x1, y1, x2, y2, z->z));
}

// keep_if_full: an animal already in an overgrazed or overcrowded pasture
// stays there when no other has room (false: it is let go, and the caller
// decides, e.g. to slaughter it)
df::building *Plan::getpasture(color_ostream & out, int32_t pet_id, bool keep_if_full)
{
    df::unit *pet = df::unit::find(pet_id);
    if (!pet)
        return nullptr;

    // one big pasture (owner): every animal goes to the main pasture, which
    // grows instead of turning animals away
    if (auto mp = main_pasture())
    {
        ai.find_room(room_type::pasture, [&](room *r_) -> bool
        {
            if (r_->dfbuilding() == mp)
                r_->users.insert(pet_id);
            else
                r_->users.erase(pet_id);
            return false;
        });
        return mp;
    }

    int32_t own = grass_need(pet);
    room *was = nullptr;
    // an animal already in a pasture zone: stay unless it's overgrazed or
    // has more mouths than grass, then go to the pen with the most to spare
    if (auto ref = Units::getGeneralRef(pet, general_ref_type::BUILDING_CIVZONE_ASSIGNED))
    {
        auto cz = virtual_cast<df::building_civzonest>(ref->getBuilding());
        if (cz && cz->type == civzone_type::Pen && own > 0 && zone_free(cz) < 0)
        {
            df::building_civzonest *best = nullptr;
            int32_t best_free = 0;
            for (auto b : world->buildings.other.ZONE_PEN)
            {
                auto z = virtual_cast<df::building_civzonest>(b);
                if (!z || z == cz)
                    continue;
                int32_t f = zone_free(z);
                if (f >= own && f > best_free)
                {
                    best = z;
                    best_free = f;
                }
            }
            if (best || !keep_if_full)
            {
                ai.find_room(room_type::pasture, [&](room *r_) -> bool { r_->users.erase(pet_id); return false; });
                if (best)
                    if (room *r = ai.find_room(room_type::pasture, [best](room *r_) -> bool { return r_->bld_id == best->id; }))
                        r->users.insert(pet_id);
                return best;
            }
            return cz;
        }
    }
    // don't assign multiple pastures
    if (auto ref = Units::getGeneralRef(pet, general_ref_type::BUILDING_CIVZONE_ASSIGNED))
    {
        auto bld = ref->getBuilding();
        if (auto r = ai.find_room(room_type::pasture, [bld](room *r_) -> bool { return r_->dfbuilding() == bld; }))
        {
            r->users.insert(pet->id);
            // overgrazed, or more mouths than it has grass for: try another.
            // A game Pen zone was already judged above by its own grass and
            // assigned_units. Judging it again by the room's users list (a
            // different count: Chantedink's 11x11 pen had 14 users but 48
            // assigned) moved sheep out of a pen the zone test kept them in
            // and back 555 ticks later, ~1000 moves a year (run 81). The room
            // search below still uses the room count, so a newborn with no pen
            // is never culled for want of one (0 such culls ever logged).
            auto rz = virtual_cast<df::building_civzonest>(bld);
            bool judged = rz && rz->type == civzone_type::Pen;
            if (!judged && (r->low_grass() || pasture_load(r) > pasture_area(r)))
            {
                r->users.erase(pet->id);
                was = r;
                bld = nullptr;
            }
        }

        if (bld)
        {
            return bld;
        }
    }

    if (own <= 0)
        return nullptr;
    // the pasture with the most grass to spare that has room for this one
    room *best = nullptr;
    int32_t best_free = 0;
    ai.find_room(room_type::pasture, [&](room *r_) -> bool
    {
        if (r_ == was || r_->low_grass())
            return false;
        int32_t free_ = pasture_area(r_) - pasture_load(r_);
        // A room whose game Pen zone exists is judged by that zone (its
        // grass and assigned_units), as above: the room's users list only
        // holds what df-ai put there. Chantedink's 11x11 pen read 2 users
        // while 36 cattle were assigned to it (load 1099 of 121), so an
        // alpaca with no pen was sent there and moved straight back out by
        // the zone test (~45 moves a year, each a "Rest: In Custody"
        // cancel and a hauling job; run 113).
        if (auto rz = virtual_cast<df::building_civzonest>(r_->dfbuilding()))
            if (rz->type == civzone_type::Pen)
                free_ = zone_free(rz);
        if (free_ >= own && free_ > best_free)
        {
            best = r_;
            best_free = free_;
        }
        return false;
    });
    if (!best && was && keep_if_full)
    {
        was->users.insert(pet_id);
        return was->dfbuilding();
    }
    if (room *r = best)
    {
        r->users.insert(pet_id);
        if (r->bld_id == -1)
            construct_room(out, r);
        return r->dfbuilding();
    }
    return nullptr;
}

void Plan::freepasture(color_ostream &, int32_t pet_id)
{
    if (room *r = ai.find_room(room_type::pasture, [pet_id](room *r_) -> bool { return r_->users.count(pet_id); }))
    {
        r->users.erase(pet_id);
    }
}

bool Plan::pastures_ready(color_ostream & out)
{
    return !ai.find_room(room_type::pasture, [](room *r) -> bool
    {
        return r->status != room_status::plan && !r->dfbuilding();
    }) && !ai.find_room(room_type::pasture, [&](room *r) -> bool
    {
        if (r->status == room_status::plan)
        {
            r->queue = -4;
            digroom(out, r);
            return true;
        }

        return false;
    });
}

void Plan::set_owner(color_ostream &, room *r, int32_t uid)
{
    r->owner = uid;
    // DF v50+: ownership belongs to the zone that defines the room.
    if (auto zone = virtual_cast<df::building_civzonest>(df::building::find(r->zone_id)))
    {
        Buildings::setOwner(zone, df::unit::find(uid));
    }
}

void Plan::move_dininghall_fromtemp(color_ostream &, room *r, room *t)
{
    // if we dug a real hall, get rid of the temporary one
    for (auto f : t->layout)
    {
        if (f->type == layout_type::none || !f->has_users)
        {
            continue;
        }
        for (auto of : r->layout)
        {
            if (of->type == f->type && of->has_users && of->users.empty())
            {
                of->users = f->users;
                if (!f->ignore)
                {
                    of->ignore = false;
                }
                if (df::building *bld = df::building::find(f->bld_id))
                {
                    Buildings::deconstruct(bld);
                }
                break;
            }
        }
    }
    rooms_and_corridors.erase(std::remove(rooms_and_corridors.begin(), rooms_and_corridors.end(), t), rooms_and_corridors.end());
    for (auto it = tasks_generic.begin(); it != tasks_generic.end(); )
    {
        if ((*it)->r == t)
        {
            delete *it;
            if (bg_idx_generic == it)
            {
                bg_idx_generic++;
            }
            tasks_generic.erase(it++);
        }
        else
        {
            it++;
        }
    }
    for (auto it = tasks_furniture.begin(); it != tasks_furniture.end(); )
    {
        if ((*it)->r == t)
        {
            delete *it;
            if (bg_idx_furniture == it)
            {
                bg_idx_furniture++;
            }
            tasks_furniture.erase(it++);
        }
        else
        {
            it++;
        }
    }
    delete t;
    categorize_all();
}
