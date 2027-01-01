#pragma once

#include "event_manager.h"

#include "df/entity_position.h"
#include "df/entity_position_responsibility.h"
#include "df/job_type.h"
#include "df/occupation_type.h"
#include "df/unit_labor.h"

namespace df
{
    struct abstract_building;
    struct item;
    struct job_item;
    struct building;
    struct building_civzonest;
    struct entity_position_assignment;
    struct squad;
    struct squad_position;
    struct squad_uniform_spec;
    struct unit;
    struct viewscreen_tradegoodsst;
}

class AI;

// Items a strange mood still waits for. Every pass that marks items for the
// dump (or otherwise takes them out of reach) asks this first, so it doesn't
// undo the mood pass's release: clear_build_sites re-dumped a boulder Endok's
// weaponsmith mood needed every game day while update_moods released it
// again (10 flips, thirst 40062 before a hand carry).
// mood_open_job_items lists the unfilled job items of every moody citizen's
// current job; mood_wants_item tells whether an item would fill one of them.
void mood_open_job_items(std::vector<df::job_item *> & out);
bool mood_wants_item(const std::vector<df::job_item *> & open, df::item *item);

class Population
{
    union pet_flags
    {
        uint32_t whole;
        struct
        {
            uint32_t milkable : 1;
            uint32_t shearable : 1;
            uint32_t hunts_vermin : 1;
            uint32_t trainable : 1;
            uint32_t grazer : 1;
            uint32_t lays_eggs : 1;
        } bits;
    };

    AI & ai;
public:
    std::set<int32_t> citizen;
    std::map<int32_t, int32_t> military;
    std::map<int32_t, pet_flags> pet;
    std::set<int32_t> pet_check;
    std::set<int32_t> visitor;
    std::set<int32_t> resident;
    // citizens off the map (a trip to another site, a raid): their bedroom
    // is kept for them; game tick (year*403200+tick) they were last seen leaving
    std::map<int32_t, int32_t> away_since;
    // unit id -> historical figure id of every citizen seen on the map: DF
    // unloads a unit that leaves the map (df::unit::find returns null), so
    // the figure is the only way to tell "away" from "dead" afterwards
    std::map<int32_t, int32_t> citizen_hf;
    int32_t military_min, military_max;
private:
    size_t update_counter;
    OnupdateCallback *onupdate_handle;
    size_t seen_death;
    OnupdateCallback *deathwatch_handle;
    std::set<int32_t> medic;
    std::vector<int32_t> workers;
    std::set<df::job_type> seen_badwork;
    int32_t last_checked_crime_year, last_checked_crime_tick;
    bool did_trade;
    // civs whose caravan this visit is already traded with (or refused);
    // cleared once no trader is on the map
    std::set<int32_t> traded_caravans;
    int32_t trade_start_x, trade_start_y, trade_start_z;

    struct squad_order_change
    {
        enum order_type
        {
            kill
        };

        order_type type;
        int32_t squad_id;
        int32_t unit_id;
        bool remove;
        std::string reason;
    };
    std::list<squad_order_change> squad_order_changes;
    friend class MilitarySquadAttackExclusive;

public:
    Population(AI & ai);
    ~Population();

    command_result startup(color_ostream & out);
    command_result onupdate_register(color_ostream & out);
    command_result onupdate_unregister(color_ostream & out);

    void update(color_ostream & out);
    void deathwatch(color_ostream & out);

    void new_citizen(color_ostream & out, int32_t id);
    void del_citizen(color_ostream & out, int32_t id);

    void update_trading(color_ostream & out);
    void update_citizenlist(color_ostream & out);
    void update_jobs(color_ostream & out);
    void apply_work_details(df::unit *u);
    void game_labors_startup(color_ostream & out);
    void unfit_labors(color_ostream & out);
    std::set<int32_t> unfit_labors_off; // citizens df-ai took the hands-and-feet labors from while unfit
    void update_deads(color_ostream & out);
    void update_moods(color_ostream & out);
    std::set<std::string> mood_warned;
    void update_caged(color_ostream & out);
    void update_military(color_ostream & out);
    void arm_soldiers(color_ostream & out);
    bool fill_blank_weapon(color_ostream & out, df::squad_position *pos, df::squad_uniform_spec *spec, df::unit *soldier);
    bool swap_to_favourite_weapon(color_ostream & out, df::squad_position *pos, df::squad_uniform_spec *spec, df::unit *soldier);
    std::map<int32_t, int32_t> weapon_fill_tick; // soldier id -> absolute tick df-ai last filled a blank melee slot (FIX_PLAN 162)
    std::set<int32_t> dead_held_weapons; // dropped from uniforms while a dead unit holds them; kept out of DF's free list until they are loose
    void schedule_training(color_ostream & out);
    static bool is_doctor(df::unit *u);
    static bool carries_baby(df::unit *u);
    void civilian_alert(color_ostream & out, bool danger, bool great_danger = false, size_t raiders_left = 0);
    void battle_stations(color_ostream & out, bool danger, size_t cap = 0);
    // uniform pieces lying loose outside: forbidden while danger lasts so no
    // soldier walks out to fetch them, given back at the stand-down
    void hold_outside_gear(color_ostream & out, bool hold);
    // half or more of the squad's members on the map have a weapon to fight with
    bool squad_armed(df::squad *sq);
    bool squad_has_bolts(df::squad *sq);
    bool squad_kitted(df::squad *sq);
    std::set<int32_t> kitting; // armed squads fetching their weapons during a danger
    // the active Barracks zone the fewest squads train in (shared barracks)
    df::building_civzonest *least_loaded_barracks(int32_t except_id = -1);
    std::set<int32_t> sheltering; // unarmed squads kept off duty during a danger
    // where squads stand guard in the months they don't train (bolt-thrower
    // bunkers, gate turrets): set by the dfai-guard script
    std::vector<df::coord> guard_posts;
    // the curtain wall's ring (set by dfai-guard from dfai-walls): squads
    // don't chase invaders out past it; the bunkers and turrets shoot them
    df::coord defense_min, defense_max;
    // a walkable tile just inside the curtain wall's gate (dfai-guard): the
    // squads muster and hold there in a siege
    df::coord defense_gate;
    // walled gun posts outside the fort (dfai-farmhouse's house + roof,
    // dfai-bunker's bunkers) that must be inside the Safety burrow from the
    // very tick an alert re-floods it, boxes min/max per helper (set from
    // Lua by set_shelter_keep; in memory only, helpers re-send every pass)
    std::map<std::string, std::vector<std::pair<df::coord, df::coord>>> shelter_keep_by;
    df::coord muster_point();
    bool outside_defenses(df::unit *u);
    // the squads at home clearly outnumber the invaders on the map (2 to 1):
    // only then do they go out past the wall (Wetpage: 105 soldiers fought a
    // siege in the open and 23 came back)
    bool army_outnumbers(int32_t & soldiers, int32_t & invaders);
    // the stance, with hysteresis: charge at 2:1, fall back under 1.5:1 (so a
    // sortie taking a few wounded doesn't flip back and forth at the gate)
    bool charging = false;
    int last_stance = -1;
    // gates squads mustered at before (a muster order to an old gate is still ours)
    std::vector<df::coord> old_gates;
    // inside the curtain wall's ring (not merely 'not outside it')
    bool inside_defenses(df::unit *u);
    bool military_target_reachable(df::unit *u);
    bool military_target_shootable(df::unit *u, int16_t levels = 10);
    int32_t invaders_far = 0; // invaders seen far from the fort this pass (military.cpp)
    int32_t invaders_fought = 0; // invaders given to the murder ball this pass (military.cpp)
    // last game tick (year*403200+tick) tag_enemies saw a dangerous creature in
    // the fort or by a dwarf / a hostile flier over the fort (military.cpp)
    int64_t close_threat_at = -1, flier_threat_at = -1, wildlife_threat_at = -1;
    bool battle_mode = false;
    int32_t battle_quiet = 0;
    // the muster of this battle is over (military.cpp army_gathered): set
    // once 40% of the soldiers stand at the muster point or the squads had
    // GATHER_TICKS to get there; cleared when the squads stand down
    int64_t battle_since = -1;
    bool battle_gathered = false;
    void update_crimes(color_ostream & out);
    void update_locations(color_ostream & out);

    void assign_occupation(color_ostream & out, df::building *bld, df::abstract_building *loc, df::occupation_type occ);

    bool military_random_squad_attack_unit(color_ostream & out, df::unit *u, const std::string & reason);
    bool military_all_squads_attack_unit(color_ostream & out, df::unit *u, const std::string & reason);
    // forgotten beasts, titans, megabeasts, unique demons: the crossbow
    // squads shoot it, the melee squads stay home until it is badly wounded
    // (or nobody can shoot); military.cpp tag_enemies
    bool military_great_beast(color_ostream & out, df::unit *u, const std::string & reason, bool melee_now = false);
    static bool beast_badly_wounded(df::unit *u);
    std::map<int32_t, int> beast_melee; // beast id -> 1 melee holding, 2 melee sent (log once per change)
    bool military_squad_attack_unit(color_ostream & out, df::squad *squad, df::unit *u, const std::string & reason);
    bool military_cancel_attack_order(color_ostream & out, df::unit *u, const std::string & reason);
    bool military_cancel_attack_order(color_ostream & out, df::squad *squad, df::unit *u, const std::string & reason);

    bool set_up_trading(color_ostream & out, bool should_be_trading, bool allow_any_dwarf = false);
    bool perform_trade(color_ostream & out);
    friend class PerformTradeExclusive;

    bool unit_hasmilitaryduty(df::unit *u);
    static int32_t unit_totalxp(const df::unit *u);

    void update_nobles(color_ostream & out);
    void check_noble_apartments(color_ostream & out);

    void update_pets(color_ostream & out);

    void assign_unit_to_zone(df::unit *u, df::building_civzonest *bld);

    std::string status();
    void report(std::ostream & out, bool html);

    static int32_t days_since(int32_t year, int32_t tick);
};

// ids of the uniform pieces hold_outside_gear keeps forbidden while danger
// lasts (site data, survives reloads); other passes that unforbid or dump
// loose items must leave these alone
std::set<int32_t> outside_gear_held();

// true while the fort has an active garbage dump zone: a dump mark only
// sends an item to one (never to a stockpile), so without it marks strand
// items; dump_rotten and Stocks::update_corpses both mark only then
bool fort_has_dump_zone();
// a helper (dfai-pit) switches its chute's Dump zone off for a while so the
// dump trips in flight land before the hatch opens; that zone still counts
// as active for fort_has_dump_zone until `ticks` from now (-1 zone clears)
void hold_dump_drain(int32_t zone_id, int32_t ticks);

// vim: et:sw=4:ts=4
