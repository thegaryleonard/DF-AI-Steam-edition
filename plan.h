#pragma once

#include "event_manager.h"
#include "room.h"

#include "df/civzone_type.h"
#include "stocks.h"
#include "plan_priorities.h"

#include <functional>
#include <list>

#include "df/coord.h"
#include "df/furnace_type.h"
#include "df/tile_dig_designation.h"
#include "df/tiletype.h"
#include "df/workshop_type.h"

namespace df
{
    struct building_civzonest;
    struct building_stockpilest;
    struct building;
    struct building_stockpilest;
    struct item;
    struct plant;
    struct stockpile_settings;
    struct unit;
}

class AI;

struct task
{
    task_type::type type;
    room *r;
    furniture *f;
    std::string last_status;
    int32_t item_id;
    int32_t stalled_since; // game time (year * 403200 + tick) it stopped making progress, or -1

    task(task_type::type type, room *r = nullptr, furniture *f = nullptr, int32_t item_id = -1) :
        type(type), r(r), f(f), last_status(), item_id(item_id), stalled_since(-1)
    {
    }
};

class Plan
{
    AI & ai;
    OnupdateCallback *onupdate_handle;
    std::map<int32_t, size_t> nrdig;
    std::list<task *> tasks_generic;
    std::list<task *> tasks_furniture;
    std::list<task *>::iterator bg_idx_generic;
    std::list<task *>::iterator bg_idx_furniture;
    std::vector<room *> rooms_and_corridors;
    std::vector<plan_priority_t> priorities;
    std::map<room_type::type, std::vector<room *>> room_category;
    std::map<int32_t, std::set<room *>> room_by_z;
    std::set<stock_item::item> cache_nofurnish;
    // furniture tasks waiting for each kind of item, counted over one pass of
    // the furniture tasks (furnish_waiting) and the last full pass (furnish_demand)
    std::map<stock_item::item, int32_t> furnish_waiting, furnish_demand_last;
public:
    int32_t furnish_demand(stock_item::item k) const
    {
        auto it = furnish_demand_last.find(k);
        return it == furnish_demand_last.end() ? 0 : it->second;
    }
private:
    room *fort_entrance;
public:
    room *entrance() const { return fort_entrance; }
    const std::vector<room *> & all_rooms() const { return rooms_and_corridors; }
    std::map<int32_t, std::vector<std::pair<df::coord, int32_t>>> map_veins;
private:
    std::vector<df::workshop_type> important_workshops;
    std::vector<df::furnace_type> important_workshops2;
    std::vector<df::workshop_type> important_workshops3;
    furniture *m_c_lever_in;
    furniture *m_c_lever_out;
    room *m_c_cistern;
    room *m_c_reserve;
    int32_t m_c_testgate_delay;
    int32_t m_c_tap_wait;
    size_t checkroom_idx;
    size_t trycistern_count;
    std::map<int32_t, std::vector<std::pair<df::coord, df::tile_dig_designation>>> map_vein_queue;
    std::set<df::coord> dug_veins;
public:
    bool vein_queued(int32_t mat) const
    {
        auto it = map_vein_queue.find(mat);
        return it != map_vein_queue.end() && !it->second.empty();
    }
    // drop dug tiles from a vein's queue, and the whole queue when no queued
    // tile can ever get a dig job (hidden in rock, no face, no vein shaft
    // being dug); returns the tiles still queued
    size_t prune_vein_queue(color_ostream & out, int32_t mat);
private:
    int32_t noblesuite;
    int16_t cavern_max_level;
    int32_t last_idle_year;
    bool allow_ice;
public:
    bool should_search_for_metal;
    bool past_initial_phase;
private:
    bool cistern_channel_requested;
    bool deconstructed_wagons;
    int32_t last_update_year;
    int32_t last_update_tick;

public:
    Plan(AI & ai);
    ~Plan();

    command_result startup(color_ostream & out);
    command_result onupdate_register(color_ostream & out);
    command_result onupdate_unregister(color_ostream & out);

    static std::string save_path(bool for_game_save = false);
    command_result persist(color_ostream & out, bool for_game_save = false);
    command_result unpersist(color_ostream & out);

    void update(color_ostream & out);

    void save(std::ostream & out);
    void load(std::istream & in);

    task *is_digging();
    bool is_idle();

    void new_citizen(color_ostream & out, int32_t uid);
    void del_citizen(color_ostream & out, int32_t uid);

    bool checkidle(color_ostream & out, std::ostream & reason);

    void checkrooms(color_ostream & out);
    void checkroom(color_ostream & out, room *r);

    void getbedroom(color_ostream & out, int32_t id);
    void getdiningroom(color_ostream & out, int32_t id);
    void attribute_noblerooms(color_ostream & out, const std::set<int32_t> & id_list);

    void getsoldierbarrack(color_ostream & out, int32_t id);
    void assign_barrack_squad(color_ostream & out, df::building *bld, int32_t squad_id);

    void getcoffin(color_ostream & out);

    void freebedroom(color_ostream & out, int32_t id);
    void freecommonrooms(color_ostream & out, int32_t id, room_type::type subtype);
    void freecommonrooms(color_ostream & out, int32_t id);
    void freesoldierbarrack(color_ostream & out, int32_t id);

    df::building *getpasture(color_ostream & out, int32_t pet_id, bool keep_if_full = true);
    // Owner: "one big pasture that expands and gets every animal assigned
    // routinely". The main pasture is the largest Pen zone on the map
    // (player's or df-ai's, not the indoor one); every tame animal goes
    // there and it grows in place over nearby grass when it is grazed down.
    df::building_civzonest *main_pasture();
    // Owner: "i make one barracks too on purpose so the soldiers comingle".
    // The main barracks is the Barracks zone most squads use (ties: the
    // biggest); every squad is assigned to it with all four uses (sleep,
    // train, individual and squad equipment) and to no other barracks.
    df::building_civzonest *main_barracks();
    // Owner's value wall: constructed walls of a precious material (platinum
    // and the like) are added to every noble room, temple and guildhall zone
    // on their z-level (wall tiles can be shared by any number of zones;
    // floor tiles can't). noble_units: units whose posts demand rooms.
    void attach_value_walls(color_ostream & out, const std::set<int32_t> & noble_units);
    // build the value wall on the level with the most noble rooms, temples
    // and guildhalls, out of precious bars/blocks the fort has spare: a
    // block 2 tiles thick with a ring of open floor round it (every tile
    // reachable, no path cut). dry: only report the spot.
    bool build_value_wall(color_ostream & out, std::ostream & why, const std::set<int32_t> & noble_units, bool dry);
    void grow_main_pasture(color_ostream & out);
    void freepasture(color_ostream & out, int32_t pet_id);
    bool pastures_ready(color_ostream & out);
    // grass a pen zone can still feed and what one animal needs, by the same
    // measure getpasture uses to move animals off a crowded pen
    int32_t pasture_zone_free(df::building_civzonest *z);
    int32_t pasture_grass_need(df::unit *u);

    void set_owner(color_ostream & out, room *r, int32_t uid);

    // plan_zones.cpp: direct creation of zones, locations and stockpiles (DF v50+)
    df::building_civzonest *create_zone(color_ostream & out, df::civzone_type type, df::coord min, df::coord max, const std::function<bool(df::coord)> & include = nullptr);
    // indoor pasture (user request): dug in underground soil once the caverns
    // are open; {x1, y1, x2, y2, z, zone id or -1[, tunnel x1, y1, x2, y2]}, empty until a site is chosen
    // Owner's two-level archery range (Salvesneaked z148/z147): one range for
    // every squad, targets on a ledge, a channel in front of them so missed
    // and spent bolts drop to a recovery corridor on the level below (its own
    // stair), and the shooting floor behind. State:
    // {x0, y0, z, dir, stage, zone_id, tun_ax, tun_ay, tun_bx, tun_by}
    std::vector<int32_t> archery_range;
    void update_archery_range(color_ostream & out, bool dry = false, std::ostream *why = nullptr);
    df::building_civzonest *main_range();
    df::building *place_archery_target(df::coord t);
    df::building *place_furniture_item(df::coord t, df::building_type type, df::items_other_id idx);
    void furnish_range_barracks(color_ostream & out);
    // a straight tunnel (up to 12 tiles) from the range room to a fort floor:
    // the finder uses it, and the repair when the room gets cut off later
    bool ar_find_tunnel(df::coord home, int32_t ox, int32_t oy, int16_t z, int32_t dir, uint32_t group, bool built, int32_t & cost, std::vector<int32_t> & tun);
    void repair_range_tunnel(color_ostream & out);
    std::vector<int32_t> indoor_pasture;
    std::string indoor_pasture_mask; // row-major over the box, '1' = pasture tile
    void update_indoor_pasture(color_ostream & out);
    df::building_civzonest *indoor_pasture_zone();
    int32_t create_location(color_ostream & out, df::building_civzonest *zone, location_type::type type, int32_t data1, int32_t data2);
    int32_t create_hospital(color_ostream & out, df::building_civzonest *zone);
    df::building_stockpilest *create_stockpile(color_ostream & out, room *r);
    static df::civzone_type room_zone_type(room *r, furniture *f);
    df::building_civzonest *make_room_zone(color_ostream & out, room *r, furniture *f);
    void remove_room_zone(color_ostream & out, room *r);

    bool wantdig(color_ostream & out, room *r, int32_t queue = 0);
    bool digroom(color_ostream & out, room *r, bool immediate = false);
    bool construct_room(color_ostream & out, room *r);
    bool furnish_room(color_ostream & out, room *r);
    bool try_furnish(color_ostream & out, room *r, furniture *f, std::ostream & reason);
    bool try_furnish_well(color_ostream & out, room *r, furniture *f, df::coord t, std::ostream & reason);
    bool bar_well_hole(color_ostream & out, room *r, df::coord t, std::ostream & reason);
    bool tavern_well_hazard(room *r, df::coord t);
    bool remove_tavern_well(color_ostream & out, room *r, furniture *f, df::coord t, std::ostream & reason);
    bool try_furnish_archerytarget(color_ostream & out, room *r, furniture *f, df::coord t, std::ostream & reason);
    bool try_furnish_construction(color_ostream & out, df::construction_type ctype, df::coord t, std::ostream & reason);
    bool try_furnish_roller(color_ostream & out, room *r, furniture *f, df::coord t, std::ostream & reason);

    bool try_construct_tradedepot(color_ostream & out, room *r, std::ostream & reason);
    bool try_construct_workshop(color_ostream & out, room *r, std::ostream & reason);
    bool try_construct_furnace(color_ostream & out, room *r, std::ostream & reason);
    bool try_construct_stockpile(color_ostream & out, room *r, std::ostream & reason);
    bool try_construct_activityzone(color_ostream & out, room *r, std::ostream & reason);
    bool try_construct_windmill(color_ostream & out, room *r, std::ostream & reason);

    bool monitor_farm_irrigation(color_ostream & out, room *r, std::ostream & reason);
    bool bucket_water_available();
    bool irrigation_beast_watched(color_ostream & out);
    int32_t irrigation_beast_tick = -1;
    int32_t irrigation_beast_check = -1;
    bool irrigation_beast_logged = false;
    std::set<int32_t> irrigating;
    int32_t water_check_tick = -1;
    bool water_check_ok = false;
    bool water_check_deep = false; // bucket water a well has to spare for irrigation
    int32_t water_deep_count = 0; // how many wells/zones have it (irrigation shares them)
    std::string water_check_src; // what made the last check deep (for the irrigation log)
    std::map<int32_t, int32_t> water_zone_streak; // water source zone id -> checks in a row with deep water
    bool can_place_farm(color_ostream & out, room *r, bool cheat, std::ostream & reason);
    bool try_construct_farmplot(color_ostream & out, room *r, std::ostream & reason);

    void move_dininghall_fromtemp(color_ostream & out, room *r, room *t);
    bool monitor_room_value(color_ostream & out, room *r, std::ostream & reason);
    bool rescue_caged(color_ostream & out, room *r, furniture *f, int32_t item_id, std::ostream & reason);

    bool smooth_room(color_ostream & out, room *r, bool engrave = false);
    bool food_secure();
    // surface farm plots only inside the curtain wall (user rule): inside
    // its box once the wall is planned, before that within 9 tiles of the
    // fort entrance (inside the smallest ring dfai-walls ever picks)
    bool surface_farm_ok(room *r);
    // tiles a helper script keeps open on purpose (a well shaft and its
    // stair): df-ai never floors, walls or stairs over them. Set per owner
    // from Lua (set_keep_open), so each helper replaces only its own list.
    std::map<std::string, std::set<df::coord>> keep_open_by;
    bool kept_open(df::coord t) const
    {
        for (auto & o : keep_open_by)
            if (o.second.count(t))
                return true;
        return false;
    }
    bool opens_into_aqueduct(room *r, df::coord & where);
    bool keep_off_aqueduct(color_ostream & out, room *r);
    bool revive_cistern_tap(color_ostream & out, std::ostream & reason);
    void link_aqueduct_chain();
    // the walkable area most citizens are in (cached for a game day)
    uint32_t fort_group();
    // digging a room that no miner can reach makes no progress: park it
    bool dig_reachable(room *r);
    void check_parked(color_ostream & out);
    void smooth_room_access(color_ostream & out, room *r);
    void smooth_cistern(color_ostream & out, room *r);
    void smooth_cistern_access(color_ostream & out, room *r);
    bool construct_cistern(color_ostream & out, room *r);
    bool dump_items_access(color_ostream & out, room *r);
    void room_items(color_ostream & out, room *r, std::function<void(df::item *)> f);
    bool smooth_xyz(df::coord min, df::coord max, bool engrave = false);
    bool smooth(std::set<df::coord> tiles, bool engrave = false);
    bool is_smooth(df::coord t, bool engrave = false);

    bool try_digcistern(color_ostream & out, room *r);
    bool try_digpitshaft(color_ostream & out, room *r, std::ostream & reason);
    bool try_setup_farmplot(color_ostream & out, room *r, std::ostream & reason);
    bool try_endfurnish(color_ostream & out, room *r, furniture *f, std::ostream & reason);

    bool setup_lever(color_ostream & out, room *r, furniture *f, std::ostream & reason);
    bool link_lever(color_ostream & out, furniture *src, furniture *dst, std::ostream & reason);
    bool pull_lever(color_ostream & out, furniture *f, std::ostream & reason);

    void monitor_cistern(color_ostream & out, std::ostream & reason);
    // attach: branch from this open tile instead of the inlet gate (origin =
    // test_origin, the rock next to it); commit: dig it (else a dry run)
    bool plan_cistern_tap(color_ostream & out, df::building *gate, std::ostream & reason, df::coord test_origin = df::coord(), df::coord attach = df::coord(), bool commit = false, int32_t *path_len = nullptr);
    bool reroute_cistern_aqueduct(color_ostream & out, std::ostream & reason, bool commit);
    bool seal_tap_stair(color_ostream & out, std::ostream & reason);
    bool bar_tap_tunnel(color_ostream & out, std::ostream & reason);
    bool seals_done(std::ostream & reason);
    void build_dry_wells(color_ostream & out, std::ostream & os);

    bool try_endconstruct(color_ostream & out, room *r, std::ostream & reason);

    df::coord scan_river(color_ostream & out);

    command_result make_map_walkable(color_ostream & out);
    command_result list_map_veins(color_ostream & out);
    void sort_map_veins();

    int32_t can_dig_vein(int32_t mat);
    int32_t dig_vein(color_ostream & out, int32_t mat, int32_t want_boulders = 1);
    int32_t do_dig_vein(color_ostream & out, int32_t mat, df::coord b, bool plan_only = false);

    command_result setup_blueprint(color_ostream & out);
    command_result setup_blueprint_caverns(color_ostream & out);
    // plan an outpost into the next cavern now (no water on the surface: the
    // caverns often have some); false + why if one is already planned or none is left
    bool dig_next_cavern_now(color_ostream & out, std::string & why);
    command_result setup_outdoor_gathering_zones(color_ostream & out);
    bool setup_fishing_zone(color_ostream & out);
    bool setup_natural_water_source(color_ostream & out);
    void describe_cistern(std::ostream & os);

    std::vector<room *> find_corridor_tosurface(color_ostream & out, corridor_type::type type, df::coord origin);
    room *find_typed_corridor(color_ostream & out, corridor_type::type type, df::coord origin, const std::set<room *> & no_attach_corridors = std::set<room *>());

    bool map_tile_in_rock(df::coord tile);
    bool map_tile_nocavern(df::coord tile);
    bool map_tile_cavernfloor(df::coord tile);
    bool map_tile_undiscovered_cavern(df::coord tile);

    static df::coord surface_tile_at(int16_t tx, int16_t ty, bool allow_trees = false);

    std::string status();
    void report_helper(std::ostream & out, bool html, const std::string & title, const std::list<task *> & tasks, const std::list<task *>::iterator & bg_idx, const std::set<task *> & seen_tasks);
    void report(std::ostream & out, bool html);

    void categorize_all();

    friend class AI;

    void weblegends_write_svg(std::ostream & out);
    bool find_building(df::building *bld, room * & r, furniture * & f);
    void add_task(task_type::type type, room* r = nullptr, furniture* f = nullptr, int32_t item_id = -1);

    static df::coord find_tree_base(df::coord t, df::plant **ptree = nullptr);

private:
    void fixup_open(color_ostream & out, room *r);
    void fixup_open_tile(color_ostream & out, room *r, df::coord t, df::tile_dig_designation d, furniture *f = nullptr);
    void fixup_open_helper(color_ostream & out, room *r, df::coord t, df::construction_type c, furniture *f, df::tiletype tt);

    bool corridor_include_hack(const room *r, df::coord t1, df::coord t2);
    friend struct room;
    friend struct plan_priority_t;
    friend class PlanSetup;
    friend class ConstructActivityZone;
};

struct farm_allowed_materials_t
{
    std::set<df::tiletype_material> set;
    farm_allowed_materials_t();
};
extern farm_allowed_materials_t farm_allowed_materials;

// vim: et:sw=4:ts=4
