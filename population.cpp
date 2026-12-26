#include "ai.h"
#include "df/building_stockpilest.h"
#include "df/building_civzonest.h"
#include "df/item_body_component.h"
#include <set>
#include <map>
#include "population.h"
#include "plan.h"

#include "modules/Buildings.h"
#include "modules/Filesystem.h"
#include "modules/Items.h"
#include "modules/Job.h"
#include "modules/Maps.h"
#include "modules/Materials.h"
#include "modules/Units.h"

#include "df/caste_raw.h"
#include "df/creature_raw.h"
#include "df/crime.h"
#include "df/general_ref_unit_infantst.h"
#include "df/general_ref_unit_workerst.h"
#include "df/historical_entity.h"
#include "df/historical_figure.h"
#include "df/history_event_hist_figure_diedst.h"
#include "df/incident.h"
#include "df/job.h"
#include "df/job_list_link.h"
#include "df/job_item.h"
#include "df/occupation.h"
#include "df/entity_position_responsibility.h"
#include "df/entity_position.h"
#include "df/unit_labor.h"
#include "df/occupation_type.h"
#include "df/reaction.h"
#include "df/reaction_reagent.h"
#include "df/squad.h"
#include "df/squad_order_kill_listst.h"
#include "df/squad_position.h"
#include "df/syndrome.h"
#include "df/body_part_raw.h"
#include "df/crime_type.h"
#include "df/unit_health_info.h"
#include "df/unit_patient_profile_completed_jobst.h"
#include "df/unit_wound_layerst.h"
#include "df/unit_relationship_type.h"
#include "df/unit_wound.h"
#include "df/plotinfost.h"
#include "df/world.h"
#include "df/items_other_id.h"
#include "df/item.h"
#include "df/workshop_type.h"
#include "df/buildings_other_id.h"
#include "df/building.h"
#include "df/workquota_frequency_type.h"
#include "df/manager_order.h"
#include "df/wound_curse_info.h"
#include "df/itemdef_weaponst.h"

df::building *place_workshop_near(df::coord origin, df::workshop_type type); // population_mood.cpp

REQUIRE_GLOBAL(cur_year);
REQUIRE_GLOBAL(cur_year_tick);
REQUIRE_GLOBAL(standing_orders_forbid_used_ammo);
REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

Population::Population(AI & ai) :
    ai(ai),
    citizen(),
    military(),
    pet(),
    pet_check(),
    visitor(),
    resident(),
    military_min(25),
    military_max(75),
    update_counter(0),
    onupdate_handle(nullptr),
    seen_death(size_t(-1)), // -1: first deathwatch pass skips history
    deathwatch_handle(nullptr),
    medic(),
    workers(),
    seen_badwork(),
    last_checked_crime_year(-1),
    last_checked_crime_tick(-1),
    did_trade(false)
{
}

Population::~Population()
{
}

int32_t Population::days_since(int32_t year, int32_t tick)
{
    return (*cur_year - year) * 12 * 28 + (*cur_year_tick - tick) / 1200;
}

command_result Population::startup(color_ostream &)
{
    *standing_orders_forbid_used_ammo = 0;
    // Do NOT turn on "gather refuse from outside": the garbage pit is an
    // open-air channel with a ramp into it, so dwarves fetched the dumped
    // refuse back out of the pit and the next load thrown in killed them
    // (8 dead in Quakefocus).
    return CR_OK;
}

command_result Population::onupdate_register(color_ostream &)
{
    onupdate_handle = events.onupdate_register("df-ai pop", 25, 10, [this](color_ostream & out) { update(out); });
    deathwatch_handle = events.onupdate_register("df-ai pop deathwatch", 1, 1, [this](color_ostream & out) { deathwatch(out); });
    return CR_OK;
}

command_result Population::onupdate_unregister(color_ostream &)
{
    events.onupdate_unregister(onupdate_handle);
    events.onupdate_unregister(deathwatch_handle);
    return CR_OK;
}

// Anything rotten goes to the dump (user rule): rotting meat, fish, plants and
// corpses left lying about spread miasma. Once a game day, loose rotten items
// are marked for dumping. Our own people's (and pets') remains stay where they
// are so they can still be buried; carried, in-use, built-in, forbidden and
// traders' items are left alone.
static int32_t dump_drain_zone = -1;
static int64_t dump_drain_until = -1;
static int64_t abs_game_tick()
{
    return int64_t(*cur_year) * 403200 + *cur_year_tick;
}
void hold_dump_drain(int32_t zone_id, int32_t ticks)
{
    dump_drain_zone = ticks > 0 ? zone_id : -1;
    dump_drain_until = ticks > 0 ? abs_game_tick() + ticks : -1;
}
bool fort_has_dump_zone()
{
    // a drained zone counts (Sculpturebells 131: drains cut to one game-day
    // window to dodge the unmark below were given up 14 times in 16 with
    // 60-88 trips still out, then the hatch opened on all of them)
    bool draining = dump_drain_zone >= 0 && abs_game_tick() < dump_drain_until;
    for (auto b : world->buildings.other[buildings_other_id::ZONE_DUMP])
    {
        auto z = virtual_cast<df::building_civzonest>(b);
        if (z && (z->spec_sub_flag.bits.active || (draining && z->id == dump_drain_zone)))
            return true;
    }
    return false;
}

// Our people's and pets' remains stay for burial. Stocks::update_corpses
// undumps a body whose historical figure is ours; this test must say yes
// to everything that one does, or a pass here dumps it and Stocks undumps
// it again the same day: a wild boar sow bone (unit civ -1 after it went
// feral, hf civ ours) lay on a building site at Faintbridges and was dumped
// by clear_build_sites and undumped by Stocks 172 game days running (run 421).
static bool own_remains(df::item *it)
{
    int16_t race = -1, caste = -1;
    df::historical_figure *hf = nullptr;
    df::unit *cu = nullptr;
    it->getCorpseInfo(&race, &caste, &hf, &cu);
    if (hf && hf->civ_id == plotinfo->civ_id)
        return true;
    if (cu && cu->civ_id == plotinfo->civ_id)
        return true;
    if (auto body = virtual_cast<df::item_body_component>(it))
    {
        auto u = df::unit::find(body->unit_id);
        if (u && u->civ_id == plotinfo->civ_id)
            return true;
        auto bhf = df::historical_figure::find(body->hist_figure_id);
        if (bhf && bhf->civ_id == plotinfo->civ_id)
            return true;
    }
    return false;
}

static void dump_rotten(AI & ai, color_ostream & out)
{
    static int32_t last_day = -1;
    int32_t day = *cur_year * 1000 + *cur_year_tick / 1200;
    if (day == last_day)
        return;
    last_day = day;

    // A dump mark only sends an item to a garbage dump zone, never to a
    // stockpile, so with no active dump zone a mark strands the item where
    // it lies, even when a refuse or corpse pile would take it (Furynet
    // 101: 0 dump zones, 12 corpses outside all dump-marked). Then mark
    // nothing, and take the marks off loose rotten items so piles can.
    // Stocks::update_corpses asks the same question, so the two passes
    // never mark and unmark the same corpse in turn.
    if (!fort_has_dump_zone())
    {
        int32_t freed = 0;
        for (auto it : world->items.other[items_other_id::IN_PLAY])
        {
            auto & f = it->flags.bits;
            if (f.dump && f.rotten && f.on_ground && !f.in_job && !f.in_inventory && !f.in_building)
            {
                f.dump = 0;
                freed++;
            }
        }
        if (freed)
            ai.debug(out, stl_sprintf("[REFUSE] no garbage dump zone: unmarked %d rotten items so refuse piles can take them", freed));
        return;
    }

    int32_t n = 0, unreachable = 0;
    // never mark what the fort can't walk to: DF hands out DumpItem jobs for
    // it that are cancelled at once ("Drop-off inaccessible"); an old mark
    // on such an item is taken off (see Stocks::update_corpses)
    uint32_t fg = ai.plan.fort_group();
    for (auto it : world->items.other[items_other_id::IN_PLAY])
    {
        auto & f = it->flags.bits;
        if (fg && f.rotten && f.on_ground && !f.in_job && !f.in_inventory && !f.in_building &&
            Maps::getWalkableGroup(it->pos) != fg)
        {
            if (f.dump)
            {
                f.dump = 0;
                unreachable++;
            }
            continue;
        }
        if (!f.rotten || f.dump || f.in_job || f.in_inventory || f.in_building || f.construction ||
            f.artifact || f.owned || f.trader || f.forbid || f.removed || f.garbage_collect || f.hidden)
            continue;
        if (own_remains(it))
            continue; // a citizen or pet: keep for burial
        f.dump = 1;
        n++;
    }
    if (n)
        ai.debug(out, stl_sprintf("[REFUSE] marked %d rotten items for the dump", n));
    if (unreachable)
        ai.debug(out, stl_sprintf("[REFUSE] unmarked %d rotten items the fort can't reach", unreachable));
}

// Loose items on a tile where a building or construction is planned stop it
// being built ("Construct building: Item blocking site" 6000+ times at
// Divedfountain, and the work orders waiting on those buildings stuck).
// Once a game day, clear them: rubble and refuse (stones, corpses, plant and
// animal leftovers) go to the dump; invaders' metal gear is marked for
// melting (bars for the forge), their other gear dumped; forbidden
// leftovers are unforbidden so haulers take them. Our own gear goes to its
// stockpile; our people's remains, artifacts and anything in use stay put.
static void clear_build_sites(AI & ai, color_ostream & out)
{
    static int32_t last_day = -1;
    int32_t day = *cur_year * 1000 + *cur_year_tick / 1200;
    if (day == last_day)
        return;
    last_day = day;

    std::vector<df::building *> sites;
    for (auto b : world->buildings.all)
    {
        if (!b || b->getBuildStage() >= b->getMaxBuildStage())
            continue;
        auto t = b->getType();
        if (t == building_type::Civzone || t == building_type::Stockpile)
            continue;
        sites.push_back(b);
    }
    if (sites.empty())
        return;
    std::map<int16_t, std::vector<df::building *>> by_z;
    for (auto b : sites)
        by_z[b->z].push_back(b);

    int32_t dumped = 0, melted = 0, unforbidden = 0, kept = 0, held_gear = 0, held_tile = 0;
    // Chantedink 278: ghost-watch slabs by the gate stood unbuilt on the
    // siege battlefield, where 77 uniform pieces lay that hold_outside_gear
    // keeps forbidden; this pass unforbade 30 of them every day and the
    // military pass forbade them again ~200 ticks later (forbid churn, and a
    // fetch window into the danger each day). Leave the held pieces alone.
    auto held = outside_gear_held();
    std::vector<df::job_item *> mood_open;
    mood_open_job_items(mood_open);
    for (auto it : world->items.other[items_other_id::IN_PLAY])
    {
        auto & f = it->flags.bits;
        if (!f.on_ground || f.dump || f.melt || f.in_job || f.in_inventory || f.in_building || f.construction ||
            f.artifact || f.owned || f.trader || f.removed || f.garbage_collect || f.hidden)
            continue;
        auto zs = by_z.find(it->pos.z);
        if (zs == by_z.end())
            continue;
        bool on_site = false;
        for (auto b : zs->second)
        {
            if (it->pos.x >= b->x1 && it->pos.x <= b->x2 && it->pos.y >= b->y1 && it->pos.y <= b->y2 &&
                Buildings::containsTile(b, df::coord2d(it->pos.x, it->pos.y)))
            {
                on_site = true;
                break;
            }
        }
        if (!on_site)
            continue;
        if (held.count(it->id))
        {
            held_gear++;
            continue;
        }
        // a tile a helper script owns (set_hold_forbidden): dfai-pit's
        // crusher bridge stands at the refuse chute's foot, and dumping the
        // refuse lying there sent haulers down the pit shaft to carry it up
        // to the dump on the chute hatch, from where the next drop brings it
        // straight back (Faintbridges 149, run 417). The owner clears it.
        if (!ai.stocks.hold_forbidden_by.empty() && ai.stocks.held_forbidden(it->pos))
        {
            held_tile++;
            continue;
        }
        // a strange mood needs it: the mood pass released it from the dump,
        // and dumping it again every day kept it out of the mood's reach
        if (mood_wants_item(mood_open, it))
        {
            kept++;
            continue;
        }
        if (own_remains(it))
            continue; // a citizen or pet: keep for burial
        // most blockers were FORBIDDEN (the leftovers of a removed workshop:
        // blocks, stone, buckets, old bones), which nobody ever hauls
        if (f.forbid)
        {
            f.forbid = 0;
            unforbidden++;
        }
        switch (it->getType())
        {
        case item_type::WEAPON: case item_type::ARMOR: case item_type::HELM: case item_type::SHOES:
        case item_type::PANTS: case item_type::GLOVES: case item_type::SHIELD: case item_type::AMMO:
            if (!f.foreign)
                continue; // our own gear: a stockpile takes it
            if (Items::canMelt(it) && Items::markForMelting(it))
            {
                melted++;
            }
            else
            {
                f.dump = 1;
                dumped++;
            }
            break;
        case item_type::BOULDER: case item_type::ROCK: case item_type::CORPSE: case item_type::CORPSEPIECE:
        case item_type::REMAINS: case item_type::PLANT: case item_type::PLANT_GROWTH: case item_type::SEEDS:
        case item_type::MEAT: case item_type::FISH: case item_type::FISH_RAW: case item_type::VERMIN:
        case item_type::GLOB: case item_type::EGG: case item_type::SHEET: case item_type::THREAD:
            f.dump = 1;
            dumped++;
            break;
        default:
            break;
        }
    }
    if (dumped || melted || unforbidden)
        ai.debug(out, stl_sprintf("[REFUSE] cleared planned building sites: %d items to the dump, %d invaders' metal items to melt, %d unforbidden for hauling", dumped, melted, unforbidden));
    if (kept)
        ai.debug(out, stl_sprintf("[REFUSE] left %d item(s) on planned building sites: a strange mood needs them", kept));
    static int32_t last_held_gear = -1;
    if (held_gear && held_gear != last_held_gear)
        ai.debug(out, stl_sprintf("[REFUSE] left %d uniform piece(s) on planned building sites: held forbidden while danger lasts", held_gear));
    last_held_gear = held_gear;
    static int32_t last_held_tile = -1;
    if (held_tile && held_tile != last_held_tile)
        ai.debug(out, stl_sprintf("[REFUSE] left %d item(s) on planned building sites on tiles a helper script holds (it clears them)", held_tile));
    last_held_tile = held_tile;
}

// One-time orders for rope, bags and clothes in a kind of cloth the fort
// has none of fail over and over ("Make cloth rope: Needs 1 unused plant
// cloth" 4363, yarn clothes ~2000 at Divedfountain, from df-ai and from
// DFHack's tailor). Once a game day, delete those that no job is working
// on; df-ai orders weaving first and re-orders them once cloth exists.
static void drop_clothless_orders(AI & ai, color_ostream & out)
{
    static int32_t last_day = -1;
    int32_t day = *cur_year * 1000 + *cur_year_tick / 1200;
    if (day == last_day)
        return;
    last_day = day;

    df::job_material_category kind;
    int32_t have[3] = {0, 0, 0};
    ai.stocks.free_cloth(kind, have);
    std::set<int32_t> busy;
    for (auto l = world->jobs.list.next; l; l = l->next)
        if (l->item && l->item->order_id != -1)
            busy.insert(l->item->order_id);

    int32_t dropped = 0;
    auto & orders = world->manager_orders.all;
    for (size_t i = 0; i < orders.size(); i++)
    {
        auto mo = orders[i];
        if (!mo || mo->frequency != workquota_frequency_type::OneTime || busy.count(mo->id) ||
            !mo->item_conditions.empty() || !mo->order_conditions.empty() || mo->items)
            continue;
        switch (mo->job_type)
        {
        case job_type::MakeChain: case job_type::ConstructBag: case job_type::MakeArmor: case job_type::MakeHelm:
        case job_type::MakePants: case job_type::MakeGloves: case job_type::MakeShoes:
            break;
        default:
            continue;
        }
        auto & mc = mo->material_category.bits;
        bool none = (mc.cloth && have[0] == 0) || (mc.silk && have[1] == 0) || (mc.yarn && have[2] == 0);
        if (!none)
            continue;
        ai.debug(out, "[Stocks] no cloth for " + AI::describe_job(mo) + stl_sprintf(" (%d left): order dropped until cloth is woven", mo->amount_left));
        vector_erase_at(orders, i);
        i--;
        delete mo;
        dropped++;
    }
}

// Containers (user request): the FIRST stockpile of each kind stays
// container-free so viewers can see what's in the room; every later pile of
// that kind gets a bin per tile (small goods) or a barrel per tile (food), so
// fewer storerooms fill up. No pile had a single bin before (358 piles, 0 bin
// slots) and every stack took its own tile. Barrels are never reduced on a
// pile that takes drinks: drinks only come in barrels. Once a game day.
//
// Drink first (run 411): DF keeps one EMPTY barrel claimed ahead as the next
// container of every pile that allows barrels (`item.stockpile.id`), and a
// claimed barrel is never given to a still. Faintbridges 143 (no water on the
// map, migrants 15 -> 38): 20 of its 29 empty barrels sat claimed by 24 food
// piles while brewing found 1-3 ("held ... only 2 in reach (50 on the
// map)"), drink fell 199 -> 0 and 24 healthy dwarves died of thirst in one
// game season. So while drinks are under 3 per dwarf, food piles that take
// no drinks keep no barrels (DF frees the claim within ~50 ticks, tested
// live), and they get their barrels back at 5 per dwarf.
static void stockpile_containers(AI & ai, color_ostream & out)
{
    static int32_t last_day = -1;
    int32_t day = *cur_year * 1000 + *cur_year_tick / 1200;
    if (day == last_day)
        return;
    last_day = day;

    enum kind_t { K_NONE, K_BIN, K_BARREL };
    auto kind_of = [](df::building_stockpilest *sp, int & cat) -> kind_t
    {
        auto & f = sp->settings.flags.bits;
        if (f.food) { cat = 1; return K_BARREL; }
        if (f.finished_goods) { cat = 2; return K_BIN; }
        if (f.gems) { cat = 3; return K_BIN; }
        if (f.bars_blocks) { cat = 4; return K_BIN; }
        if (f.cloth) { cat = 5; return K_BIN; }
        if (f.leather) { cat = 6; return K_BIN; }
        if (f.weapons) { cat = 7; return K_BIN; }
        if (f.armor) { cat = 8; return K_BIN; }
        if (f.ammo) { cat = 9; return K_BIN; }
        if (f.coins) { cat = 10; return K_BIN; }
        if (f.sheet) { cat = 11; return K_BIN; }
        cat = 0;
        return K_NONE; // stone, wood, furniture, refuse, corpses, animals: no containers
    };

    std::map<int, int32_t> first; // category -> lowest stockpile id (the showcase)
    for (auto bld : world->buildings.other[buildings_other_id::STOCKPILE])
    {
        auto sp = virtual_cast<df::building_stockpilest>(bld);
        int cat;
        if (!sp || kind_of(sp, cat) == K_NONE)
            continue;
        if (!first.count(cat) || sp->id < first.at(cat))
            first[cat] = sp->id;
    }

    static bool drink_lean = false;
    int32_t drinks = 0;
    for (auto item : world->items.other[items_other_id::DRINK])
        drinks += item->getStackSize();
    int32_t pop = int32_t(ai.pop.citizen.size());
    bool was_lean = drink_lean;
    if (pop > 0 && drinks < 3 * pop)
        drink_lean = true;
    else if (pop == 0 || drinks >= 5 * pop)
        drink_lean = false;
    auto takes_drinks = [](df::building_stockpilest *sp) -> bool
    {
        for (bool b : sp->settings.food.drink_plant)
            if (b)
                return true;
        for (bool b : sp->settings.food.drink_animal)
            if (b)
                return true;
        return false;
    };

    int32_t changed = 0, unpicked = 0, leaned = 0;
    for (auto bld : world->buildings.other[buildings_other_id::STOCKPILE])
    {
        auto sp = virtual_cast<df::building_stockpilest>(bld);
        int cat;
        kind_t k = sp ? kind_of(sp, cat) : K_NONE;
        if (k == K_NONE || sp->id == first.at(cat))
            continue;
        int32_t tiles = (sp->x2 - sp->x1 + 1) * (sp->y2 - sp->y1 + 1);
        if (k == K_BIN && sp->storage.max_bins < tiles)
        {
            sp->storage.max_bins = tiles;
            changed++;
        }
        // Picks never come back out of a bin for a miner (DF fetches tools
        // only from the ground; owner Q20: nothing moves them for him), so a
        // binned weapons pile holding picks starves digging: Chantedink
        // 272, 48 of 67 picks sat in bins on one pile while 14 of 24 miners
        // had none and ordered digs waited weeks. Binned weapons piles take
        // no picks; the showcase pile (no bins) keeps them on the floor, and
        // DF hauls the binned ones over once the pile stops accepting them.
        if (k == K_BIN && cat == 7)
        {
            auto show = virtual_cast<df::building_stockpilest>(df::building::find(first.at(cat)));
            auto & wt = sp->settings.weapons.weapon_type;
            for (size_t st = 0; show && st < wt.size() && st < world->raws.itemdefs.weapons.size(); st++)
            {
                auto def = world->raws.itemdefs.weapons[st];
                bool show_ok = st < show->settings.weapons.weapon_type.size() && show->settings.weapons.weapon_type[st];
                if (def && def->skill_melee == job_skill::MINING && wt[st] && show_ok)
                {
                    wt[st] = 0;
                    unpicked++;
                }
            }
        }
        if (k == K_BARREL && drink_lean && !takes_drinks(sp))
        {
            if (sp->storage.max_barrels > 0)
            {
                sp->storage.max_barrels = 0;
                leaned++;
            }
            continue;
        }
        if (k == K_BARREL && sp->storage.max_barrels < tiles)
        {
            sp->storage.max_barrels = tiles;
            changed++;
        }
    }
    if (leaned)
        ai.debug(out, stl_sprintf("[STOCKS] drinks low (%d for %d dwarves): %d food stockpile(s) that take no drinks keep no barrels, so their empty barrels go to the stills", drinks, pop, leaned));
    if (was_lean && !drink_lean)
        ai.debug(out, stl_sprintf("[STOCKS] drinks back up (%d for %d dwarves): food stockpiles take barrels again", drinks, pop));
    if (changed)
        ai.debug(out, stl_sprintf("[STOCKS] containers allowed on %d stockpiles (the first of each kind stays open for viewing)", changed));
    if (unpicked)
        ai.debug(out, stl_sprintf("[STOCKS] %d pick type(s) taken off binned weapons stockpiles: picks stay on the floor where miners fetch them", unpicked));
}

// Storage relays (run 248): plan_construct used to link every df-ai stockpile
// to every LOWER level of the same kind, so an item stored on a level-3 pile
// was hauled to level 2, then level 1, before a workshop pile took it.
// Chantedink 270: 57-108 StoreItemInBarrel jobs at any time (~1/3 of the
// citizens, whole squads in their uniform month), ~210 food items in flight,
// 567 of 583 sampled moves along these links, mostly level 3 -> 2 -> 1. New
// rooms no longer get them; this drops the old ones once a game day: a
// give/take link between two plain storage piles (df-ai rooms of one kind,
// no workshop, level >= 0, no comment). Links into workshop piles, location
// piles (tavern booze piles are level -1), piles with a purpose (the pitting
// queue is a level-0 animals pile fed by the cage storerooms) and links to
// other kinds (the empty barrel storeroom) stay.
static void unlink_storage_relays(AI & ai, color_ostream & out)
{
    static int32_t last_day = -1;
    int32_t day = *cur_year * 1000 + *cur_year_tick / 1200;
    if (day == last_day)
        return;
    last_day = day;

    std::map<int32_t, room *> plain; // stockpile building id -> room
    ai.find_room(room_type::stockpile, [&](room *r) -> bool
    {
        if (r->bld_id != -1 && !r->workshop && r->level >= 0 && r->comment.empty())
            plain[r->bld_id] = r;
        return false; // all rooms
    });

    int32_t removed = 0;
    for (auto & e : plain)
    {
        auto sp = virtual_cast<df::building_stockpilest>(df::building::find(e.first));
        if (!sp)
            continue;
        for (size_t i = 0; i < sp->links.give_to_pile.size(); i++)
        {
            auto to = sp->links.give_to_pile[i];
            auto it = to ? plain.find(to->id) : plain.end();
            if (it == plain.end() || it->second->stockpile_type != e.second->stockpile_type)
                continue;
            auto & tk = to->links.take_from_pile;
            tk.erase(std::remove(tk.begin(), tk.end(), sp), tk.end());
            vector_erase_at(sp->links.give_to_pile, i);
            i--;
            removed++;
        }
    }
    if (removed)
        ai.debug(out, stl_sprintf("[STOCKS] removed %d link(s) between plain storage piles: items stay where they were stored until a workshop or tavern pile takes them", removed));
}

// Migrants stop coming when the fort's unit list gets long: from 1000 units
// waves are capped at 10, smaller at each step to 2900, none at 3000 (DF
// wiki, Immigration). Every dead goblin, animal and visitor stays on that
// list; the stream fort Salvesneaked had 5842 (5523 dead) at year 281 and
// got no migrants. Once a season, past 800, DFHack's fix/dead-units scrubs
// the dead non-dwarves (it keeps the last month's dead, and every dwarf).
static void scrub_dead_units(AI & ai, color_ostream & out)
{
    static int32_t last_season = -1;
    int32_t season = *cur_year * 4 + *cur_year_tick / (1200 * 28 * 3);
    if (season == last_season)
        return;
    last_season = season;
    size_t before = world->units.active.size();
    if (before < 800)
        return;
    std::ostringstream discard_s;
    color_ostream_wrapper discard(discard_s);
    Core::getInstance().runCommand(discard, "fix/dead-units --active --burrows -q");
    size_t after = world->units.active.size();
    ai.debug(out, stl_sprintf("[POP] unit list at %d (migrant waves shrink from 1000 and stop at 3000): fix/dead-units scrubbed it to %d", int(before), int(after)));
}

void Population::update(color_ostream & out)
{
    update_counter++;
    if (update_counter % 10 == 1)
        scrub_dead_units(ai, out);
    switch (update_counter % 10)
    {
    case 0:
        update_trading(out);
        break;
    case 1:
        update_citizenlist(out);
        break;
    case 2:
        update_nobles(out);
        break;
    case 3:
        update_jobs(out);
        unfit_labors(out);
        break;
    case 4:
        update_military(out);
        update_crimes(out);
        break;
    case 5:
        update_pets(out);
        break;
    case 6:
        update_deads(out);
        update_moods(out);
        dump_rotten(ai, out);
        clear_build_sites(ai, out);
        drop_clothless_orders(ai, out);
        break;
    case 7:
        update_caged(out);
        break;
    case 8:
        update_locations(out);
        stockpile_containers(ai, out);
        unlink_storage_relays(ai, out);
        break;
    case 9:
        if (ai.eventsJson.is_open())
        {
            Json::Value payload(Json::objectValue);
            payload["citizen"] = Json::UInt(citizen.size());
            payload["military"] = Json::UInt(military.size());
            payload["pet"] = Json::UInt(pet.size());
            payload["visitor"] = Json::UInt(visitor.size());
            payload["resident"] = Json::UInt(resident.size());
            ai.event("population", payload);
        }
        break;
    }
}

void Population::new_citizen(color_ostream & out, int32_t id)
{
    citizen.insert(id);
    away_since.erase(id);
    ai.plan.new_citizen(out, id);
}

void Population::del_citizen(color_ostream & out, int32_t id)
{
    citizen.erase(id);
    military.erase(id);
    citizen_hf.erase(id);
    ai.plan.del_citizen(out, id);
}

void Population::update_citizenlist(color_ostream & out)
{
    std::set<int32_t> old = citizen;

    visitor.clear();
    resident.clear();

    // add new fort citizen to our list
    for (auto u : world->units.active)
    {
        if (Units::isCitizen(u) && !Units::isBaby(u))
        {
            if (u->hist_figure_id != -1)
                citizen_hf[u->id] = u->hist_figure_id;
            if (old.count(u->id))
            {
                old.erase(u->id);
            }
            else
            {
                new_citizen(out, u->id);

                if (ai.eventsJson.is_open())
                {
                    Json::Value payload(Json::objectValue);
                    payload["id"] = Json::Int(u->id);
                    payload["name"] = DF2UTF(AI::describe_name(u->name, false));
                    payload["name_english"] = DF2UTF(AI::describe_name(u->name, true));
                    payload["birth_year"] = Json::Int(u->birth_year);
                    payload["birth_time"] = Json::Int(u->birth_time);
                    if (auto race = df::creature_raw::find(u->race))
                    {
                        payload["race"] = race->creature_id;
                        payload["caste"] = race->caste.at(u->caste)->caste_id;
                    }
                    payload["sex"] = u->sex == 0 ? "female" : u->sex == 1 ? "male" : "unknown";
                    ai.event("new citizen", payload);
                }
            }
        }
        else if (Units::isCitizen(u) && Units::isBaby(u))
        {
            auto mother = df::unit::find(u->relationship_ids[unit_relationship_type::Mother]);
            if (mother && Units::isAlive(mother) && Units::isSane(mother) && u->relationship_ids[unit_relationship_type::RiderMount] == -1 && mother->job.current_job == nullptr)
            {
                // http://www.bay12games.com/dwarves/mantisbt/view.php?id=5551
                ai.debug(out, "[DF Bug 5551] reuniting mother (" + AI::describe_unit(mother) + ") with infant (" + AI::describe_unit(u) + ")");
                auto seek_infant = df::allocate<df::job>();
                seek_infant->job_type = job_type::SeekInfant;
                seek_infant->flags.bits.special = 1;
                auto unit_infant = df::allocate<df::general_ref_unit_infantst>();
                unit_infant->unit_id = u->id;
                seek_infant->general_refs.push_back(unit_infant);
                auto unit_worker = df::allocate<df::general_ref_unit_workerst>();
                unit_worker->unit_id = mother->id;
                seek_infant->general_refs.push_back(unit_worker);
                Job::linkIntoWorld(seek_infant);
                mother->job.current_job = seek_infant;
            }
        }
        else if (u->flags1.bits.inactive || u->flags1.bits.merchant || u->flags1.bits.diplomat || u->flags1.bits.forest || u->flags2.bits.slaughter)
        {
            // ignore
        }
        else if (u->flags2.bits.visitor)
        {
            visitor.insert(u->id);
        }
        else if (!Units::isOwnGroup(u) && std::find_if(u->occupations.begin(), u->occupations.end(), [](df::occupation *occ) -> bool { return occ->group_id == plotinfo->group_id; }) != u->occupations.end())
        {
            resident.insert(u->id);
        }
    }

    // del those who are no longer here
    for (auto it : old)
    {
        // A citizen who has only left the map (a trip to another site, a
        // raid) is still ours: keep the bedroom and its furniture for the
        // return. Chantedink's militia captains went out and back every few
        // game days, and each trip deconstructed and re-furnished their
        // bedroom (~200 free/assign pairs and 270 "can't getbedroom" in a
        // game year). Dining seats, farm plots and barracks are freed as
        // before; the bedroom goes when they die, stop being citizens or
        // stay away a whole game year.
        // (Units::isActive is only !flags1.inactive: it stays true for a
        // unit off on the world map, so being in 'old' is the off-map test)
        // DF unloads a unit soon after it leaves the map (Chantedink's
        // captains: df::unit::find null within a game month), so a missing
        // unit is judged by its historical figure: alive = away.
        df::unit *away = df::unit::find(it);
        auto hf_it = citizen_hf.find(it);
        df::historical_figure *away_hf = hf_it == citizen_hf.end() ? nullptr : df::historical_figure::find(hf_it->second);
        bool away_alive = away ? (!Units::isDead(away) && Units::isCitizen(away))
            : (away_hf && away_hf->died_year == -1);
        if (away_alive)
        {
            citizen.erase(it);
            military.erase(it);
            ai.plan.freecommonrooms(out, it);
            if (!away_since.count(it))
                away_since[it] = *cur_year * 403200 + *cur_year_tick;
        }
        else
        {
            // u.counters.death_tg.flags.discovered dead/missing
            del_citizen(out, it);
        }

        if (ai.eventsJson.is_open())
        {
            Json::Value payload(Json::objectValue);
            payload["id"] = Json::Int(it);
            if (df::unit *u = df::unit::find(it))
            {
                payload["name"] = DF2UTF(AI::describe_name(u->name, false));
                payload["name_english"] = DF2UTF(AI::describe_name(u->name, true));
                payload["birth_year"] = Json::Int(u->birth_year);
                payload["birth_time"] = Json::Int(u->birth_time);
                if (df::incident *i = df::incident::find(u->counters.death_id))
                {
                    payload["death_year"] = Json::Int(i->event_year);
                    payload["death_time"] = Json::Int(i->event_time);
                    payload["death_cause"] = ENUM_KEY_STR(death_type, i->death_cause);
                }
                if (df::creature_raw *race = df::creature_raw::find(u->race))
                {
                    payload["race"] = race->creature_id;
                    payload["caste"] = race->caste[u->caste]->caste_id;
                }
                payload["sex"] = u->sex == 0 ? "female" : u->sex == 1 ? "male" : "unknown";
            }
            ai.event("del citizen", payload);
        }
    }

    // citizens away for good (dead, no longer ours, gone a game year):
    // now their bedroom is freed
    {
        int32_t now = *cur_year * 403200 + *cur_year_tick;
        for (auto it = away_since.begin(); it != away_since.end(); )
        {
            df::unit *au = df::unit::find(it->first);
            if (citizen.count(it->first))
            {
                it = away_since.erase(it);
                continue;
            }
            bool gone;
            if (au)
            {
                gone = Units::isDead(au) || !Units::isCitizen(au);
            }
            else
            {
                // unloaded while away: ask the historical figure
                auto hf_it = citizen_hf.find(it->first);
                df::historical_figure *hf = hf_it == citizen_hf.end() ? nullptr : df::historical_figure::find(hf_it->second);
                gone = !hf || hf->died_year != -1;
            }
            if (gone || now - it->second > 403200 || now < it->second)
            {
                citizen_hf.erase(it->first);
                ai.debug(out, stl_sprintf("[Population] citizen %d is away for good: freeing the bedroom kept for them", it->first));
                ai.plan.freebedroom(out, it->first);
                it = away_since.erase(it);
                continue;
            }
            ++it;
        }
    }

    // Dwarves stranded in tree crowns (fruit picking, felled neighbours)
    // starve there: Creaturemirrored lost a miner who sat on a branch until
    // he died of thirst. After 3 days up a tree, put them on the ground below.
    {
        static std::map<int32_t, int32_t> up_tree_since;
        int32_t now = *cur_year * 403200 + *cur_year_tick;
        std::map<int32_t, int32_t> still;
        for (auto id : citizen)
        {
            df::unit *u = df::unit::find(id);
            if (!u || Units::isDead(u))
                continue;
            df::tiletype *tt = Maps::getTileType(u->pos);
            if (!tt || ENUM_ATTR(tiletype, material, *tt) != tiletype_material::TREE)
                continue;
            auto it = up_tree_since.find(id);
            int32_t since = it == up_tree_since.end() ? now : it->second;
            if (now - since < 3 * 1200)
            {
                still[id] = since;
                continue;
            }
            // first open floor below that isn't part of the tree
            for (df::coord t = u->pos - df::coord(0, 0, 1); t.z >= 0; t.z--)
            {
                df::tiletype *bt = Maps::getTileType(t);
                if (!bt)
                    break;
                auto bshape = ENUM_ATTR(tiletype, shape, *bt);
                if (ENUM_ATTR(tiletype, material, *bt) == tiletype_material::TREE && bshape != tiletype_shape::FLOOR)
                    continue;
                if (bshape == tiletype_shape::EMPTY)
                    continue;
                if (ENUM_ATTR(tiletype_shape, basic_shape, bshape) == tiletype_shape_basic::Wall)
                {
                    t.z++; // standing on top of solid ground
                }
                if (Units::teleport(u, t))
                {
                    ai.debug(out, "[Population] rescued " + AI::describe_unit(u) + " stuck in a tree for 3 days: moved to the ground below");
                }
                break;
            }
        }
        up_tree_since.swap(still);
    }

    // Drink production must grow with the fort: the plan's later stills come
    // long after the migrants (Creaturemirrored reached 67 dwarves on one
    // still and dwarves died of thirst). Below 3 drinks per dwarf, add a still
    // next to an existing one, up to one per 25 dwarves.
    {
        int32_t drinks = 0;
        for (auto item : world->items.other[items_other_id::DRINK])
            drinks += item->getStackSize();
        int32_t stills = 0, building = 0;
        df::building *first = nullptr;
        for (auto bld : world->buildings.other[buildings_other_id::WORKSHOP_STILL])
        {
            if (bld->getBuildStage() < bld->getMaxBuildStage())
                building++;
            else
                stills++;
            if (!first)
                first = bld;
        }
        int32_t pop = int32_t(citizen.size());
        if (first && !building && drinks < 3 * pop && stills < pop / 25 + 1)
        {
            df::coord near(first->centerx, first->centery + 2, first->z);
            if (df::building *bld = place_workshop_near(near, workshop_type::Still))
                ai.debug(out, stl_sprintf("[Population] drinks low (%d for %d dwarves, %d stills): placed another still (building %d)", drinks, pop, stills, bld->id));
        }
    }

    std::ofstream discard;
    color_ostream_wrapper discard_wrapper(discard);
    if (config.manage_labors == "autolabor")
    {
        Core::getInstance().runCommand(discard_wrapper, stl_sprintf("autolabor HERBALIST 1 %d", int(citizen.size() / 4)));
        // autolabor caps fishing and hunting at one dwarf and keeps a single
        // carpenter; a growing fort starves for fish, meat and barrels.
        int pop = int(citizen.size());
        // Food first (10 starved at Divedfountain while migrants poured in):
        // while meals or drinks are under target, more fishers, farmers,
        // cooks and brewers.
        bool food_short = ai.stocks.need_more(stock_item::meal) || ai.stocks.need_more(stock_item::drink);
        Core::getInstance().runCommand(discard_wrapper, stl_sprintf("autolabor FISH %d %d", std::max(food_short ? 2 : 1, pop / (food_short ? 5 : 8)), std::max(food_short ? 3 : 2, pop / (food_short ? 3 : 5))));
        Core::getInstance().runCommand(discard_wrapper, stl_sprintf("autolabor PLANT %d 200", std::max(5, pop / (food_short ? 4 : 8))));
        Core::getInstance().runCommand(discard_wrapper, stl_sprintf("autolabor COOK %d 200", std::max(1, pop / (food_short ? 10 : 20))));
        Core::getInstance().runCommand(discard_wrapper, stl_sprintf("autolabor BREWER %d 200", std::max(1, pop / (food_short ? 10 : 20))));
        Core::getInstance().runCommand(discard_wrapper, stl_sprintf("autolabor HUNT 1 %d", std::max(1, pop / 12)));
        Core::getInstance().runCommand(discard_wrapper, stl_sprintf("autolabor CARPENTER %d 200", std::max(1, pop / 12)));
        // autolabor keeps one weaver, and when that one is the clothier in a
        // strange mood needing cloth, nobody weaves it (Urdim waited at
        // hunger 51000 on a WeaveCloth job no one took).
        Core::getInstance().runCommand(discard_wrapper, stl_sprintf("autolabor WEAVER %d 200", std::max(1, std::min(4, pop / 20))));

        // The user's standing work orders (dfhack-config/orders/start.json:
        // daily keep-10 beds, empty barrels, empty bins and gems, plus a
        // batch of stone furniture). Import once the fort is past the food
        // rush (20 dwarves), and never twice: a daily "bin < 10" order means
        // they are already in (reloads must not duplicate them).
        static bool standing_orders_checked = false;
        if (!standing_orders_checked && pop >= 20)
        {
            standing_orders_checked = true;
            bool have = false;
            for (auto o : world->manager_orders.all)
            {
                if (o && o->job_type == job_type::ConstructBin && o->frequency == df::workquota_frequency_type::Daily)
                    have = true;
            }
            if (!have && Filesystem::isfile("dfhack-config/orders/start.json"))
            {
                Core::getInstance().runCommand(discard_wrapper, "orders import start");
                ai.debug(out, "[Population] imported the standing work orders (orders import start)");
            }
        }

        // DF 53 only lets a hospital's DOCTOR occupation holders treat its
        // patients, and they need the medical labors on. autolabor handed
        // those labors to random dwarves and stripped them from the doctors,
        // so 14 patients waited with nobody diagnosing them. Once the fort
        // has doctors, take the medical labors away from autolabor and give
        // them to the doctors only.
        std::set<int32_t> doctors;
        int32_t site = plotinfo->site_id;
        for (auto o : world->occupations.all)
        {
            if (o && o->type == occupation_type::DOCTOR && o->site_id == site && o->unit_id != -1)
            {
                doctors.insert(o->unit_id);
            }
        }
        // suturing stays with everyone (owner's fort: wound dressing,
        // suturing, feeding patients and carrying the wounded for all)
        static const df::unit_labor medical[] = { unit_labor::DIAGNOSE, unit_labor::SURGERY, unit_labor::BONE_SETTING };
        static const char *const medical_names[] = { "DIAGNOSE", "SURGERY", "BONE_SETTING" };
        static bool medical_disabled = false;
        if (doctors.empty())
        {
            if (medical_disabled)
            {
                for (auto n : medical_names)
                    Core::getInstance().runCommand(discard_wrapper, stl_sprintf("autolabor %s reset", n));
                medical_disabled = false;
            }
        }
        else
        {
            if (!medical_disabled)
            {
                for (auto n : medical_names)
                    Core::getInstance().runCommand(discard_wrapper, stl_sprintf("autolabor %s disable", n));
                medical_disabled = true;
            }
            for (auto u : world->units.active)
            {
                if (!u || !Units::isCitizen(u) || !Units::isAlive(u))
                    continue;
                bool doc = doctors.count(u->id) != 0;
                if (!doc)
                {
                    // the chief medical dwarf treats patients too (DF gives
                    // that noble the medical labors on its own)
                    std::vector<Units::NoblePosition> positions;
                    Units::getNoblePositions(&positions, u);
                    for (auto & np : positions)
                    {
                        if (np.position && np.position->responsibilities[entity_position_responsibility::HEALTH_MANAGEMENT])
                            doc = true;
                    }
                }
                for (auto l : medical)
                    u->status.labors[l] = doc;
            }
        }
    }
    else if (config.manage_labors == "labormanager")
    {
        Core::getInstance().runCommand(discard_wrapper, stl_sprintf("labormanager max HERBALIST %d", int(citizen.size() / 4)));
    }
}

void Population::update_jobs(color_ostream &)
{
    // DFHack suspendmanager does this with sense: it keeps suspended the
    // jobs that would wall a builder in or are waiting on materials, which
    // this blanket unsuspend kept undoing
    if (config.dfhack_handoff)
        return;
    for (auto j = world->jobs.list.next; j; j = j->next)
    {
        if (j->item->flags.bits.suspend && !j->item->flags.bits.repeat)
        {
            j->item->flags.bits.suspend = 0;
        }
    }
}

std::string Population::status()
{
    return stl_sprintf("%zu citizen, %zu military, %zu pet, %zu visitor, %zu resident", citizen.size(), military.size(), pet.size(), visitor.size(), resident.size());
}

void Population::report(std::ostream & out, bool html)
{
    // Single Unit lookup
    auto do_unit = [this, &out, html](int32_t id, bool skip_end = false)
    {
        auto u = df::unit::find(id);

        if (html)
        {
            out << "<li>";
        }
        else
        {
            out << "- ";
        }

        // Name & Profession
        out << "<b>" << AI::describe_unit(u, html) << "</b>";

        if (u == nullptr)
        {
            if (html)
            {
                out << "</li>";
            }
            else
            {
                out << "\n";
            }
            return;
        }

        // Occupation
        if (resident.count(u->id))
        {
            for (auto occ : u->occupations)
            {
                if (occ->site_id == plotinfo->site_id)
                {
                    switch (occ->type)
                    {
                    case occupation_type::TAVERN_KEEPER:
                        out << " (tavern keeper)";
                        break;
                    case occupation_type::PERFORMER:
                        out << " (performer)";
                        break;
                    case occupation_type::SCHOLAR:
                        out << " (scholar)";
                        break;
                    case occupation_type::MERCENARY:
                        out << " (mercenary)";
                        break;
                    case occupation_type::MONSTER_SLAYER:
                        out << " (monster slayer)";
                        break;
                    case occupation_type::SCRIBE:
                        out << " (scribe)";
                        break;
                    default:
                        out << " (" << toLower_cp437(enum_item_key(occ->type)) << ")";
                        break;
                    }
                }
            }
        }

        // Age
        int32_t age = days_since(u->birth_year, u->birth_time);
        out << " (age " << (age / 12 / 28) << "y" << ((age / 28) % 12) << "m" << (age % 28) << "d)";

        if (room *r = ai.find_room_at(Units::getPosition(u)))
        {
            if (html)
            {
                out << "<br/>";
            }
            else
            {
                out << "\n  ";
            }
            out << AI::describe_room(r, html);
        }

        // Current Job
        std::string job = AI::describe_job(u);
        if (!job.empty())
        {
            if (html)
            {
                out << "<br/>" << html_escape(job);
            }
            else
            {
                out << "\n  " << job;
            }
        }
        if (!skip_end)
        {
            if (html)
            {
                out << "</li>";
            }
            else
            {
                out << "\n";
            }
        }
    };

    // Citizens
    if (html)
    {
        out << "<h2 id=\"Population_Citizens\">Citizens</h2><ul>";
    }
    else
    {
        out << "## Citizens\n";
    }
    // Output all citizens
    for (auto u : citizen)
    {
        do_unit(u);
    }

    // Military
    if (html)
    {
        out << "</ul><h2 id=\"Population_Military\">Military</h2>";
    }
    else
    {
        out << "\n## Military\n";
    }

    // Output all Miltary Squads, their Members, and their target
    for (auto sqid : plotinfo->main.fortress_entity->squads)
    {
        df::squad *sq = df::squad::find(sqid);
        if (!sq)
        {
            continue;
        }

        if (html)
        {
            out << "<h3>" << html_escape(AI::describe_name(sq->name, false)) << ", " << html_escape(AI::describe_name(sq->name, true)) << "</h3>";
        }
        else
        {
            out << "### " << AI::describe_name(sq->name, false) << ", " << AI::describe_name(sq->name, true) << "\n";
        }

        // Members
        if (html)
        {
            out << "<h4>Members</h4><ul>";
        }
        else
        {
            out << "#### Members\n";
        }
        for (auto sp : sq->positions)
        {
            if (!sp || sp->occupant == -1)
            {
                if (html)
                {
                    out << "<li><i>(vacant)</i></li>";
                }
                else
                {
                    out << "- (vacant)\n";
                }
            }
            else
            {
                auto hf = df::historical_figure::find(sp->occupant);
                do_unit(hf ? hf->unit_id : -1);
            }
        }

        // Target
        if (html)
        {
            out << "</ul><h4>Targets</h4><ul>";
        }
        else
        {
            out << "\n#### Targets\n";
        }
        for (auto o : sq->orders)
        {
            if (auto kill = virtual_cast<df::squad_order_kill_listst>(o))
            {
                for (auto unit_id : kill->units)
                {
                    auto target = df::unit::find(unit_id);
                    if (!target || Units::isDead(target))
                    {
                        continue;
                    }
                    out << (html ? "<li>" : "- ");
                    out << AI::describe_unit(target, html);
                    out << (html ? "</li>" : "\n");
                }
            }
            else
            {
                std::string description;
                o->getDescription(&description);
                if (html)
                {
                    out << "<li>" << html_escape(description) << "</li>";
                }
                else
                {
                    out << "- " << description << "\n";
                }
            }
        }
        if (sq->orders.empty())
        {
            if (html)
            {
                out << "<li><i>(none)</i></li>";
            }
            else
            {
                out << "(none)\n";
            }
        }
        if (html)
        {
            out << "</ul>";
        }
        else
        {
            out << "\n";
        }
    }

    // Pets
    if (html)
    {
        out << "<h2 id=\"Population_Pets\">Pets</h2><ul>";

        if (pet.empty())
        {
            out << "<li><i>(none)</i></li>";
        }
    }
    else
    {
        out << "\n## Pets\n";
    }
    // Output all pets
    for (auto it : pet)
    {
        do_unit(it.first, true);

        bool first = true;
        auto trait = [&first, &out, html](const std::string & name)
        {
            if (first)
            {
                if (html)
                {
                    out << "<br/>";
                }
                else
                {
                    out << "\n  ";
                }
                first = false;
            }
            else
            {
                out << ", ";
            }
            out << maybe_escape(name, html);
        };

        if (it.second.bits.milkable)
        {
            trait("milkable");
        }

        if (it.second.bits.shearable)
        {
            trait("shearable");
        }

        if (it.second.bits.hunts_vermin)
        {
            trait("hunts vermin");
        }

        if (it.second.bits.trainable)
        {
            trait("trainable");
        }

        if (it.second.bits.grazer)
        {
            trait("grazer");
        }

        if (it.second.bits.lays_eggs)
        {
            trait("lays eggs");
        }

        if (!first)
        {
            if (html)
            {
                out << "</li>";
            }
            else
            {
                out << "\n";
            }
        }
    }

    // Visitors
    if (html)
    {
        out << "</ul><h2 id=\"Population_Visitors\">Visitors</h2><ul>";

        if (visitor.empty())
        {
            out << "<li><i>(none)</i></li>";
        }
    }
    else
    {
        out << "\n## Visitors\n";
    }
    for (auto it : visitor)
    {
        do_unit(it);
    }

    // Residents
    if (html)
    {
        out << "</ul><h2 id=\"Population_Residents\">Residents</h2><ul>";

        if (resident.empty())
        {
            out << "<li><i>(none)</i></li>";
        }
    }
    else
    {
        out << "\n## Residents\n";
    }
    for (auto it : resident)
    {
        do_unit(it);
    }

    // Crimes
    if (html)
    {
        out << "</ul><h2 id=\"Population_Crimes\">Crimes</h2><ul>";
    }
    else
    {
        out << "\n## Crimes\n";
    }
    // Output all Crimes
    bool any_crimes = false;
    for (auto crime : world->crimes.all)
    {
        if (crime->site != plotinfo->site_id)
        {
            continue;
        }

        any_crimes = true;

        auto convicted = df::unit::find(crime->accused);
        auto criminal = df::unit::find(crime->criminal);
        auto victim = df::unit::find(crime->victim);

        out << (html ? "<li>" : "- ");
        out << "[" << AI::timestamp(crime->event_year, crime->event_time) << "] ";
        out << (html ? "<b>" : "");
        using df::crime_type;
        switch (crime->mode)
        {
        case crime_type::ProductionOrderViolation:
            out << AI::describe_unit(criminal, html) << " violated a production mandate set by " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::ExportViolation:
            out << AI::describe_unit(criminal, html) << " violated an export ban set by " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::JobOrderViolation:
            out << AI::describe_unit(criminal, html) << " violated a job order set by " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::ConspiracyToSlowLabor:
            out << AI::describe_unit(criminal, html) << " committed conspiracy to slow labor";
            if (victim)
            {
                out << " against " << AI::describe_unit(victim, html);
            }
            out << ".";
            break;
        case crime_type::Murder:
            out << AI::describe_unit(criminal, html) << " murdered " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::DisorderlyBehavior:
            out << AI::describe_unit(criminal, html) << " assaulted " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::BuildingDestruction:
            out << AI::describe_unit(criminal, html) << " destroyed a building";
            if (victim)
            {
                out << " owned by " << AI::describe_unit(victim, html);
            }
            out << ".";
            break;
        case crime_type::Vandalism:
            out << AI::describe_unit(criminal, html) << " vandalized furniture";
            if (victim)
            {
                out << " owned by " << AI::describe_unit(victim, html);
            }
            out << ".";
            break;
        case crime_type::Theft:
            out << AI::describe_unit(criminal, html) << " stole an item from " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::Robbery:
            out << AI::describe_unit(criminal, html) << " robbed " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::BloodDrinking:
            out << AI::describe_unit(criminal, html) << " is a vampire who drank the blood of " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::Embezzlement:
            out << AI::describe_unit(criminal, html) << " [FIXME:PLACEHOLDER:" << enum_item_key_str(crime->mode) << "] " << AI::describe_unit(victim, html);
            break;
        case crime_type::AttemptedMurder:
            out << AI::describe_unit(criminal, html) << " attempted to murder " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::Kidnapping:
            out << AI::describe_unit(criminal, html) << " abducted " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::AttemptedKidnapping:
            out << AI::describe_unit(criminal, html) << " attempted to abduct " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::AttemptedTheft:
            out << AI::describe_unit(criminal, html) << " attempted to steal an item from " << AI::describe_unit(victim, html) << ".";
            break;
        case crime_type::Treason:
        case crime_type::Espionage:
        case crime_type::Bribery:
            out << AI::describe_unit(criminal, html) << " [FIXME:PLACEHOLDER:" << enum_item_key_str(crime->mode) << "] " << AI::describe_unit(victim, html);
            break;
        default:
            break;
        }

        out << (html ? "</b><br/>" : "\n  ");

        if (crime->flags.bits.discovered)
        {
            out << "Crime discovered: " << AI::timestamp(crime->discovered_year, crime->discovered_time);
        }
        else
        {
            out << (html ? "<i>Crime undiscovered</i>" : "Crime undiscovered");
        }

        if (convicted)
        {
            out << (html ? "<br/>" : "\n  ");
            out << "Convicted: " << AI::describe_unit(convicted, html);
            if (crime->flags.bits.sentenced)
            {
                if (crime->punishment.flags.bits.beating || crime->punishment.hammerstrikes || crime->punishment.prison_time)
                {
                    out << (html ? "<br/>" : "\n  ");
                    out << "Sentenced to";
                    if (crime->punishment.flags.bits.beating)
                    {
                        out << " a beating";
                    }
                    if (crime->punishment.hammerstrikes)
                    {
                        if (crime->punishment.flags.bits.beating)
                        {
                            if (crime->punishment.prison_time)
                            {
                                out << ", ";
                            }
                            else
                            {
                                out << " and";
                            }
                        }
                        out << " hammer strikes";
                    }
                    if (crime->punishment.prison_time)
                    {
                        if (crime->punishment.flags.bits.beating && crime->punishment.hammerstrikes)
                        {
                            out << ",";
                        }
                        if (crime->punishment.flags.bits.beating || crime->punishment.hammerstrikes)
                        {
                            out << " and";
                        }
                        out << " prison time";
                    }
                    out << ".";

                    if (html)
                    {
                        out << "<!--" << crime->punishment.flags.bits.beating << "," << crime->punishment.hammerstrikes << "," << crime->punishment.prison_time << "-->";
                    }
                }
            }
            else
            {
                out << (html ? "<br/>" : "\n  ");
                out << (html ? "<i>Awaiting sentencing</i>" : "Awaiting sentencing");
            }
        }
        else if (crime->flags.bits.needs_trial && crime->flags.bits.discovered)
        {
            out << (html ? "<br/>" : "\n  ");
            out << (html ? "<i>Awaiting trial</i>" : "Awaiting trial");
        }
        out << (html ? "</li>" : "\n");
    }

    if (html && !any_crimes)
    {
        out << "<li><i>(none)</i></li>";
    }

    // Health
    if (html)
    {
        out << "</ul><h2 id=\"Population_Health\">Health</h2><ul>";
    }
    else
    {
        out << "\n## Health\n";
    }
    auto is_interesting_wound = [](df::unit_wound *wound) -> bool
    {
        auto syn = df::syndrome::find(wound->syndrome_id);
        if (syn && syn->syn_name == "inebriation")
        {
            return false;
        }

        return (wound->flags.whole &~df::unit_wound_flag::mask_diagnosed) || syn || wound->dizziness || wound->fever || wound->nausea || wound->numbness || wound->pain || wound->paralysis || !wound->parts.empty();
    };
    bool any_interesting_wounds = false;
    for (auto u : world->units.active)
    {
        bool is_dead = Units::isDead(u);
        bool any_wounds = std::find_if(u->body.wounds.begin(), u->body.wounds.end(), is_interesting_wound) != u->body.wounds.end();

        if (!u || !u->health || (u->health->op_history.empty() && (!any_wounds || is_dead)))
        {
            continue;
        }

        // skip unimportant units like wild animals
        if (u->hist_figure_id == -1 && u->civ_id == -1)
        {
            continue;
        }

        auto race = df::creature_raw::find(u->race);
        auto caste = race ? race->caste.at(u->caste) : nullptr;
        if (!caste)
        {
            continue;
        }

        any_interesting_wounds = true;

        out << (html ? "<li><b>" : "- ");
        out << AI::describe_unit(u, html);
        out << (html ? "</b>" : "");
        if (is_dead)
        {
            out << " (deceased)";
        }
        else
        {
            if (u->health->flags.whole)
            {
                std::string before = html ? "<br/>" : "\n  ";
                before += "Needs healthcare: ";
                if (u->health->flags.bits.should_not_move)
                {
                    out << before;
                    before = ", ";
                    out << "unable to walk to hospital";
                }
                if (u->job.current_job && u->job.current_job->job_type == job_type::Rest)
                {
                    out << before;
                    before = ", ";
                    out << "resting";
                }
                if (u->health->flags.bits.needs_healthcare)
                {
                    out << before;
                    before = ", ";
                    out << "waiting for doctor";
                }
                if (u->health->flags.bits.rq_cleaning)
                {
                    out << before;
                    before = ", ";
                    out << "needs cleaning";
                }
                if (u->health->flags.bits.rq_crutch)
                {
                    out << before;
                    before = ", ";
                    out << "needs crutch";
                }
                if (u->health->flags.bits.rq_diagnosis)
                {
                    out << before;
                    before = ", ";
                    out << "needs diagnosis";
                }
                if (u->health->flags.bits.rq_immobilize)
                {
                    out << before;
                    before = ", ";
                    out << "needs cast or splint";
                }
                if (u->health->flags.bits.rq_surgery)
                {
                    out << before;
                    before = ", ";
                    out << "needs surgery";
                }
                if (u->health->flags.bits.rq_suture)
                {
                    out << before;
                    before = ", ";
                    out << "needs sutures";
                }
                if (u->health->flags.bits.rq_traction)
                {
                    out << before;
                    before = ", ";
                    out << "needs immobilization in traction bench";
                }
            }
            for (size_t i = 0; i < u->health->body_part_flags.size(); i++)
            {
                auto & flags = u->health->body_part_flags.at(i);
                auto & status = u->body.components.body_part_status.at(i);
                if (!flags.whole && !(status.whole &~df::body_part_status::mask_grime))
                {
                    continue;
                }

                auto part = caste->body_info.body_parts.at(i);
                std::string before = html ? "<br/>" : "\n  ";
                before += *part->name_singular.at(0) + ": ";

                if (status.bits.missing)
                {
                    if (part->con_part_id == -1 || !u->body.components.body_part_status.at(part->con_part_id).bits.missing)
                    {
                        out << before << "missing";
                    }
                    continue;
                }
                if (flags.bits.inoperable_rot)
                {
                    out << before;
                    before = ", ";
                    out << "inoperable rot";
                }
                if (status.bits.has_bandage || (!flags.bits.rq_dressing && flags.bits.needs_bandage))
                {
                    out << before;
                    before = ", ";
                    out << "has bandage";
                }
                if (status.bits.has_splint)
                {
                    out << before;
                    before = ", ";
                    out << "splint applied";
                }
                else if (status.bits.has_plaster_cast)
                {
                    out << before;
                    before = ", ";
                    out << "plaster cast applied";
                }
                else if (!flags.bits.rq_immobilize && flags.bits.needs_cast)
                {
                    out << before;
                    before = ", ";
                    out << "cast or splint applied";
                }
                if (flags.bits.rq_cleaning)
                {
                    out << before;
                    before = ", ";
                    out << "needs cleaning";
                }
                if (flags.bits.rq_dressing)
                {
                    out << before;
                    before = ", ";
                    out << "needs dressing";
                }
                if (flags.bits.rq_immobilize)
                {
                    out << before;
                    before = ", ";
                    out << "needs splint or cast";
                }
                if (flags.bits.rq_setting)
                {
                    out << before;
                    before = ", ";
                    out << "bone needs setting";
                }
                if (flags.bits.rq_surgery)
                {
                    out << before;
                    before = ", ";
                    out << "needs surgery";
                }
                if (flags.bits.rq_suture)
                {
                    out << before;
                    before = ", ";
                    out << "needs sutures";
                }
                if (flags.bits.rq_traction)
                {
                    out << before;
                    before = ", ";
                    out << "needs immobilization in traction bench";
                }
                if (status.bits.on_fire)
                {
                    out << before;
                    before = ", ";
                    out << "on fire";
                }
                if (status.bits.organ_loss)
                {
                    out << before;
                    before = ", ";
                    out << "organ lost";
                }
                else if (status.bits.organ_damage)
                {
                    out << before;
                    before = ", ";
                    out << "organ damaged";
                }
                if (status.bits.muscle_loss)
                {
                    out << before;
                    before = ", ";
                    out << "muscle lost";
                }
                else if (status.bits.muscle_damage)
                {
                    out << before;
                    before = ", ";
                    out << "muscle damaged";
                }
                if (status.bits.bone_loss)
                {
                    out << before;
                    before = ", ";
                    out << "bone lost";
                }
                else if (status.bits.bone_damage)
                {
                    out << before;
                    before = ", ";
                    out << "bone damaged";
                }
                if (status.bits.skin_damage)
                {
                    out << before;
                    before = ", ";
                    out << "skin damaged";
                }
                if (status.bits.motor_nerve_severed)
                {
                    out << before;
                    before = ", ";
                    out << "motor nerve severed";
                }
                if (status.bits.sensory_nerve_severed)
                {
                    out << before;
                    before = ", ";
                    out << "sensory nerve severed";
                }
                if (status.bits.spilled_guts)
                {
                    out << before;
                    before = ", ";
                    out << "guts spilled";
                }
                if (status.bits.grime)
                {
                    out << before;
                    before = ", ";
                    switch (status.bits.grime)
                    {
                    case 1:
                        out << "a little dirty";
                        break;
                    case 2:
                        out << "somewhat dirty";
                        break;
                    case 3:
                        out << "dirty";
                        break;
                    case 4:
                        out << "very dirty";
                        break;
                    case 5:
                        out << "extremely dirty";
                        break;
                    case 6:
                        out << "grimy";
                        break;
                    case 7:
                        out << "filthy";
                        break;
                    }
                }
            }
            if (any_wounds)
            {
                out << (html ? "<br/>Wounds:<ul>" : "\n  Wounds:");
                for (auto wound : u->body.wounds)
                {
                    if (!is_interesting_wound(wound))
                    {
                        continue;
                    }

                    out << (html ? "<li>" : "\n  - ");
                    if (!wound->flags.bits.diagnosed)
                    {
                        out << "[undiagnosed] ";
                    }

                    out << (wound->flags.whole ? "[" : "");
                    out << bitfield_to_string(wound->flags, ",");
                    out << (wound->flags.whole ? "] " : "");
                    /* TODO:
                    wound->flags.bits.infection;
                    wound->flags.bits.mortal_wound;
                    wound->flags.bits.severed_part;
                    wound->flags.bits.stuck_weapon;
                    wound->flags.bits.sutured;
                    */

                    if (auto syndrome = df::syndrome::find(wound->syndrome_id))
                    {
                        out << syndrome->syn_name;
                    }

                    if (auto attacker = df::unit::find(wound->attacker_unit_id))
                    {
                        out << " (inflicted by " << AI::describe_unit(attacker, html) << ")";
                    }
                    else if (auto attacker = df::historical_figure::find(wound->attacker_hist_figure_id))
                    {
                        if (html)
                        {
                            out << " (inflicted by <a href=\"fig-" << attacker->id << "\">" << html_escape(AI::describe_name(attacker->name)) << "</a>)";
                        }
                        else
                        {
                            out << " (inflicted by " << AI::describe_name(attacker->name) << ")";
                        }
                    }

#define FIELD(base, name) \
                    if (base->name) \
                    { \
                        out << " [" #name ":" << (base->name) << "]"; \
                    }

                    int32_t age_year = *cur_year;
                    int32_t age_tick = *cur_year_tick;
                    age_tick -= wound->age;
                    while (age_tick < 0)
                    {
                        age_year--;
                        age_tick += 12 * 28 * 1200;
                    }
                    out << " [age:" << wound->age << ":" << AI::timestamp(age_year, age_tick) << "]";

                    FIELD(wound, dizziness);
                    FIELD(wound, fever);
                    FIELD(wound, nausea);
                    FIELD(wound, numbness);
                    FIELD(wound, pain);
                    FIELD(wound, paralysis);

                    /* TODO:
                    if (wound->curse)
                    {
                        int debug = 1;
                    }
                    */

                    if (!wound->parts.empty())
                    {
                        out << (html ? "<ul>" : "");
                        for (auto part : wound->parts)
                        {
                            out << (html ? "<li>" : "\n    - ");
                            auto bp = vector_get(caste->body_info.body_parts, static_cast<unsigned int>(part->body_part_id));
                            out << *bp->name_singular.at(0);

                            for (size_t i = 0; i < part->effect_type.size(); i++)
                            {
                                auto effect = part->effect_type.at(i);
                                auto perc1 = part->effect_perc1.at(i);
                                auto perc2 = part->effect_perc2.at(i);
                                out << "[effect:" << enum_item_key(effect) << ":" << perc1 << ":" << perc2 << "]";
                            }

                            out << (part->flags1.whole || part->flags2.whole ? " [" : "");
                            out << bitfield_to_string(part->flags1, ",");
                            out << (part->flags1.whole && part->flags2.whole ? "," : "");
                            out << bitfield_to_string(part->flags2, ",");
                            out << (part->flags1.whole || part->flags2.whole ? "]" : "");
                            /* TODO:
                            part->flags1.bits.cut;
                            part->flags1.bits.smashed;
                            part->flags1.bits.scar_cut; // straight scar
                            part->flags1.bits.scar_smashed; // huge dent
                            part->flags1.bits.tendon_bruised;
                            part->flags1.bits.tendon_strained;
                            part->flags1.bits.tendon_torn;
                            part->flags1.bits.ligament_bruised;
                            part->flags1.bits.ligament_sprained;
                            part->flags1.bits.ligament_torn;
                            part->flags1.bits.motor_nerve_severed;
                            part->flags1.bits.sensory_nerve_severed;
                            part->flags1.bits.edged_damage;
                            part->flags1.bits.smashed_apart; // ?
                            part->flags1.bits.major_artery;
                            part->flags1.bits.guts_spilled;
                            part->flags1.bits.edged_shake1;
                            part->flags1.bits.scar_edged_shake1; // jagged scar
                            part->flags1.bits.edged_shake2;
                            part->flags1.bits.broken;
                            part->flags1.bits.scar_broken; // huge dent
                            part->flags1.bits.gouged;
                            part->flags1.bits.blunt_shake1;
                            part->flags1.bits.scar_blunt_shake1; // jagged scar
                            part->flags1.bits.blunt_shake2;
                            part->flags1.bits.joint_bend1;
                            part->flags1.bits.scar_joint_bend1; // jagged scar
                            part->flags1.bits.joint_bend2;
                            part->flags1.bits.compound_fracture;
                            part->flags1.bits.diagnosed;
                            part->flags1.bits.artery;
                            part->flags1.bits.overlapping_fracture;
                            part->flags2.bits.needs_setting;
                            part->flags2.bits.entire_surface;
                            part->flags2.bits.gelded;
                            */

                            FIELD(part, bleeding);
                            FIELD(part, pain);
                            FIELD(part, nausea);
                            FIELD(part, dizziness);
                            FIELD(part, paralysis);
                            FIELD(part, numbness);
                            FIELD(part, swelling);
                            FIELD(part, impaired);

                            FIELD(part, cur_penetration_perc);
                            FIELD(part, max_penetration_perc);
                            FIELD(part, contact_area);
                            FIELD(part, edged_curve_perc);
                            FIELD(part, surface_perc);
#undef FIELD

                            out << (html ? "</li>" : "");
                        }
                        out << (html ? "</ul>" : "");
                    }
                }
                out << (html ? "</ul>" : "");
            }
        }
        if (!u->health->op_history.empty())
        {
            out << (html ? (any_wounds && !is_dead ? "Operation history:<ul>" : "<br/>Operation history:<ul>") : "\n  Operation history:");
            for (auto op : u->health->op_history)
            {
                out << (html ? "<li>" : "\n  - ");
                out << "[" << AI::timestamp(op->year, op->year_time) << "] ";
                out << AI::describe_unit(df::unit::find(op->doctor_id), html) << ": ";
                switch (op->job_type)
                {
                case job_type::RecoverWounded:
                {
                    room *r = nullptr;
                    furniture *f = nullptr;
                    if (ai.plan.find_building(df::building::find(op->info.bed_id), r, f))
                    {
                        out << "Brought to rest in " << AI::describe_furniture(f, html) << " in " << AI::describe_room(r, html) << ".";
                    }
                    else
                    {
                        out << "Brought to rest in bed.";
                    }
                    break;
                }
                case job_type::DiagnosePatient:
                {
                    out << "Diagnosed injuries.";
                    break;
                }
                case job_type::ImmobilizeBreak:
                {
                    auto part = vector_get(caste->body_info.body_parts, static_cast<unsigned int>(op->info.bandage.body_part_id));
                    out << "Immobilized broken " << (part ? *part->name_singular.at(0) : "") << " bone with ";
                    if (auto item = df::item::find(op->info.bandage.item_id))
                    {
                        auto desc = AI::describe_item(item);
                        out << maybe_escape(desc, html);
                    }
                    else
                    {
                        out << MaterialInfo(&op->info.bandage).toString() << " splint";
                    }
                    out << ".";
                    break;
                }
                case job_type::DressWound:
                {
                    auto part = vector_get(caste->body_info.body_parts, static_cast<unsigned int>(op->info.bandage.body_part_id));
                    out << "Dressed " << (part ? *part->name_singular.at(0) : "") << " wound with ";
                    if (auto item = df::item::find(op->info.bandage.item_id))
                    {
                        auto desc = AI::describe_item(item);
                        out << maybe_escape(desc, html);
                    }
                    else
                    {
                        out << MaterialInfo(&op->info.bandage).toString() << " cloth";
                    }
                    out << ".";
                    break;
                }
                case job_type::CleanPatient:
                {
                    auto part = vector_get(caste->body_info.body_parts, static_cast<unsigned int>(op->info.bandage.body_part_id));
                    out << "Cleaned";
                    if (part)
                    {
                        out << " " << *part->name_singular.at(0);
                    }
                    if (auto item = df::item::find(op->info.bandage.item_id))
                    {
                        auto desc = AI::describe_item(item);
                        out << " with " << maybe_escape(desc, html);
                    }
                    else
                    {
                        MaterialInfo soap(&op->info.bandage);
                        if (soap.material)
                        {
                            out << " with " << soap.toString();
                        }
                    }
                    out << ".";
                    break;
                }
                case job_type::Surgery:
                {
                    auto part = vector_get(caste->body_info.body_parts, static_cast<unsigned int>(op->info.surgery.body_part_id));
                    switch (op->info.surgery.subtype)
                    {
                    case job_subtype_surgery::Surgery:
                        out << "Performed surgery.";
                        break;
                    case job_subtype_surgery::StopBleeding:
                        out << "Stopped bleeding.";
                        break;
                    case job_subtype_surgery::RepairCompoundFracture:
                        out << "Repaired compound fracture";
                        if (part)
                        {
                            out << " of " << *part->name_singular.at(0);
                        }
                        out << ".";
                        break;
                    case job_subtype_surgery::RemoveRottenTissue:
                        out << (op->info.surgery.amputated_part_id == -1 ? "Excised rotten tissue from " : "Amputated ");
                        out << (part ? *part->name_singular.at(0) : "unknown part");
                        out << ".";
                        break;
                    default:
                        break;
                    }
                    break;
                }
                case job_type::Suture:
                {
                    auto part = vector_get(caste->body_info.body_parts, static_cast<unsigned int>(op->info.bandage.body_part_id));
                    out << "Applied ";
                    if (auto item = df::item::find(op->info.bandage.item_id))
                    {
                        auto desc = AI::describe_item(item);
                        out << maybe_escape(desc, html);
                    }
                    else
                    {
                        out << MaterialInfo(&op->info.bandage).toString();
                    }
                    out << " sutures";
                    if (part)
                    {
                        out << " to " << *part->name_singular.at(0);
                    }
                    out << ".";
                    break;
                }
                case job_type::SetBone:
                {
                    auto part = vector_get(caste->body_info.body_parts, static_cast<unsigned int>(op->info.bed_id));
                    out << "Set bone";
                    if (part)
                    {
                        out << " in " << *part->name_singular.at(0);
                    }
                    out << ".";
                    break;
                }
                case job_type::PlaceInTraction:
                {
                    room *r = nullptr;
                    furniture *f = nullptr;
                    if (ai.plan.find_building(df::building::find(op->info.bed_id), r, f))
                    {
                        out << "Immobilized in " << AI::describe_furniture(f, html) << " in " << AI::describe_room(r, html) << ".";
                    }
                    else
                    {
                        out << "Immobilized in traction bench.";
                    }
                    break;
                }
                case job_type::BringCrutch:
                {
                    out << "Brought ";
                    if (auto item = df::item::find(op->info.crutch.item_id))
                    {
                        auto desc = AI::describe_item(item);
                        out << maybe_escape(desc, html);
                    }
                    else
                    {
                        out << MaterialInfo(&op->info.crutch).toString() << " " << ItemTypeInfo(df::item_type(op->info.crutch.item_type), int16_t(op->info.crutch.item_subtype)).toString();
                    }
                    out << ".";
                    break;
                }
                case job_type::ApplyCast:
                {
                    auto part = vector_get(caste->body_info.body_parts, static_cast<unsigned int>(op->info.bandage.body_part_id));
                    out << "Applied ";
                    if (auto item = df::item::find(op->info.bandage.item_id))
                    {
                        auto desc = AI::describe_item(item);
                        out << maybe_escape(desc, html);
                    }
                    else
                    {
                        out << MaterialInfo(&op->info.bandage).toString() << " cast";
                    }
                    if (part)
                    {
                        out << " to " << *part->name_singular.at(0);
                    }
                    out << ".";
                    break;
                }
                default:
                {
                    out << enum_item_key(op->job_type);
                    break;
                }
                }
                if (html)
                {
                    out << "</li>";
                }
            }
            out << (html ? "</ul>" : "");
        }
        out << (html ? "</li>" : "\n");
    }

    if (html && !any_interesting_wounds)
    {
        out << "<li><i>(no injuries)</i></li>";
    }

    // Deaths
    if (html)
    {
        out << "</ul><h2 id=\"Population_Deaths\">Deaths</h2><ul>";
    }
    else
    {
        out << "\n## Deaths\n";
    }
    bool any_deaths = false;
    for (auto e : world->history.events_death)
    {
        auto d = virtual_cast<df::history_event_hist_figure_diedst>(e);

        if (!d || d->site != plotinfo->site_id)
        {
            continue;
        }

        any_deaths = true;

        if (html)
        {
            out << "<li>" << html_escape(AI::describe_event(d)) << "</li>";
        }
        else
        {
            out << "- " << AI::describe_event(d) << "\n";
        }
    }
    if (html && !any_deaths)
    {
        out << "<li><i>(no deaths&mdash;yet)</i></li>";
    }

    auto write_job = [&](df::job_list_link *j)
    {
        if (html)
        {
            out << "<li><b>" << html_escape(AI::describe_job(j->item)) << "</b>";
        }
        else
        {
            out << "- " << AI::describe_job(j->item) << "\n";
        }
        if (ENUM_ATTR(job_type, type, j->item->job_type) == job_type_class::Digging)
        {
            out << (html ? "<br/>" : "  ");
            out << enum_item_key(*Maps::getTileType(j->item->pos));
            if (auto r = ai.find_room_at(j->item->pos))
            {
                out << " in " << AI::describe_room(r, html);
            }
            out << (html ? "" : "\n");
        }
        std::set<size_t> handled_items;
        for (auto & item : j->item->items)
        {
            handled_items.insert(size_t(item->job_item_idx));
            if (html)
            {
                out << "<br/>";
            }
            else
            {
                out << "  ";
            }
            out << "item";
            if (item->role == df::job_role_type::Reagent)
            {
                auto ji = vector_get(j->item->job_items.elements, item->job_item_idx);
                auto reaction = ji != nullptr ? df::reaction::find(ji->reaction_id) : nullptr;
                auto reagent = reaction != nullptr ? vector_get(reaction->reagents, ji->reagent_index) : nullptr;
                if (reagent)
                {
                    out << " (" << reagent->code << ")";
                }
                else
                {
                    out << " (" << enum_item_key(item->role) << ")";
                }
            }
            else if (item->role != 0)
            {
                out << " (" << enum_item_key(item->role) << ")";
            }
            out << ": " << maybe_escape(AI::describe_item(item->item), html);
            if (item->flags.bits.is_fetching)
            {
                out << " (fetching)";
            }
            if (!html)
            {
                out << "\n";
            }
        }
        for (size_t i = 0; i < j->item->job_items.elements.size(); i++)
        {
            if (handled_items.count(i))
            {
                continue;
            }
            auto & item = j->item->job_items.elements.at(i);
            if (html)
            {
                out << "<br/>";
            }
            else
            {
                out << "  ";
            }
            out << "item (not yet selected): ";
            MaterialInfo mat(item);
            ItemTypeInfo typ(item);
            if (mat.isValid())
            {
                out << maybe_escape(mat.toString(), html) << " ";
            }
            if (typ.isValid())
            {
                out << maybe_escape(typ.toString(), html) << " ";
            }
            if (!item->has_material_reaction_product.empty())
            {
                out << "(has product: " << maybe_escape(item->has_material_reaction_product, html) << ") ";
            }
            if (item->has_tool_use != tool_uses::NONE)
            {
                out << "(has tool use: " << enum_item_key(item->has_tool_use) << ") ";
            }
            if (auto ore = df::inorganic_raw::find(item->metal_ore))
            {
                out << "(ore of " << maybe_escape(ore->material.state_name[matter_state::Solid], html) << ") ";
            }
            std::vector<std::string> flags;
            bitfield_to_string(&flags, item->flags1);
            bitfield_to_string(&flags, item->flags2);
            bitfield_to_string(&flags, item->flags3);
            //bitfield_to_string(&flags, item->flags4);
            //bitfield_to_string(&flags, item->flags5);
            if (!flags.empty())
            {
                out << "(";
                bool first = true;
                for (auto & flag : flags)
                {
                    if (first)
                    {
                        first = false;
                    }
                    else
                    {
                        out << ", ";
                    }
                    out << flag;
                }
                out << ") ";
            }
            int32_t base_quantity;
            switch (item->item_type)
            {
            case item_type::BAR:
            case item_type::POWDER_MISC:
            case item_type::LIQUID_MISC:
            case item_type::DRINK:
                base_quantity = 150;
                break;
            case item_type::THREAD:
                base_quantity = 15000;
                break;
            case item_type::CLOTH:
                base_quantity = 10000;
                break;
            default:
                base_quantity = 1;
                break;
            }
            int32_t remainder = item->quantity % base_quantity;
            if (item->quantity / base_quantity != 1 || remainder != 0)
            {
                out << "(quantity: " << (item->quantity / base_quantity);
                if (remainder != 0)
                {
                    out << " and " << remainder << "/" << base_quantity;
                }
                out << ") ";
            }
            if (!html)
            {
                out << "\n";
            }
        }
        for (auto & ref : j->item->general_refs)
        {
            if (html)
            {
                out << "<br/>";
            }
            else
            {
                out << "  ";
            }
            switch (ref->getType())
            {
            case general_ref_type::UNIT_WORKER:
                out << "Worker: ";
                break;
            case general_ref_type::BUILDING_HOLDER:
                if (j->item->job_type == job_type::StoreItemInStockpile)
                {
                    out << "Stockpile: ";
                }
                else
                {
                    out << "Building: ";
                }
                break;
            case general_ref_type::BUILDING_USE_TARGET_1:
                if (ref->getBuilding()->getType() == building_type::Bed)
                {
                    out << "Bedroom: ";
                }
                else
                {
                    out << "Building: ";
                }
                break;
            default:
                out << toLower_cp437(enum_item_key(ref->getType())) << ": ";
                break;
            }
            if (auto item = ref->getItem())
            {
                out << maybe_escape(AI::describe_item(item), html);
            }
            if (auto unit = ref->getUnit())
            {
                out << AI::describe_unit(unit, html);
            }
            if (auto building = ref->getBuilding())
            {
                room *r = nullptr;
                furniture *f = nullptr;
                if (ai.plan.find_building(building, r, f))
                {
                    if (f)
                    {
                        out << AI::describe_furniture(f, html);
                        out << " in ";
                    }
                    out << AI::describe_room(r, html);
                }
                else
                {
                    out << toLower_cp437(enum_item_key(building->getType()));
                }
            }
            if (!html)
            {
                out << "\n";
            }
        }
        if (html)
        {
            out << "</li>";
        }
    };

    // Jobs - Active
    if (html)
    {
        out << "</ul><h2 id=\"Population_Jobs\">Jobs</h2><h3 id=\"Population_Jobs_Active\">Active</h3><ul>";
    }
    else
    {
        out << "\n## Jobs\n### Active\n";
    }

    for (auto j = world->jobs.list.next; j; j = j->next)
    {
        if (Job::getWorker(j->item))
        {
            write_job(j);
        }
    }

    // Jobs - Waiting
    if (html)
    {
        out << "</ul><h3 id=\"Population_Jobs_Waiting\">Waiting</h3><ul>";
    }
    else
    {
        out << "\n### Waiting\n";
    }

    std::map<std::string, size_t> boring_job_count;
    for (auto j = world->jobs.list.next; j; j = j->next)
    {
        if (j->item->items.empty() && j->item->job_items.elements.empty() && j->item->general_refs.empty())
        {
            boring_job_count[AI::describe_job(j->item)]++;
            continue;
        }

        if (!Job::getWorker(j->item))
        {
            write_job(j);
        }
    }

    for (auto & boring : boring_job_count)
    {
        if (html)
        {
            out << "<li><b>" << html_escape(boring.first) << "</b> &times;" << boring.second << "</li>";
        }
        else
        {
            out << "- " << boring.first << " x" << boring.second << "\n";
        }
    }

    if (html)
    {
        out << "</ul>";
    }
    else
    {
        out << "\n";
    }
}
