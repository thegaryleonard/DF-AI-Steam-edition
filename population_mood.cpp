// Strange moods: help a moody dwarf get the items its artifact needs.
//
// A dwarf in a strange mood claims a workshop, then waits for specific items
// (job->job_items). Moody dwarves don't eat or drink, so if an item is never
// found they die (Searabbeys lost a possessed miner to thirst). DF only looks
// at usable items, so release matching items that are forbidden or marked for
// dumping, and log clearly when the fort has nothing that fits.

#include "ai.h"

#include <sstream>
#include <limits>
#include <algorithm>
#include "population.h"
#include "stocks.h"
#include "room.h"
#include "plan.h"
#include "df/buildings_other_id.h"
#include "df/workshop_type.h"
#include "df/building_workshopst.h"
#include "df/building_furnacest.h"
#include "df/furnace_type.h"
#include "df/manager_order.h"
#include "df/manager_order_condition_item.h"
#include "df/logic_condition_type.h"
#include "df/tool_uses.h"

#include "modules/Buildings.h"
#include "modules/Maps.h"
#include "df/tile_designation.h"
#include "df/tile_occupancy.h"
#include "df/material.h"
#include "modules/Items.h"
#include "df/map_block.h"
#include "df/inorganic_raw.h"
#include "df/creature_raw.h"
#include "df/reaction.h"
#include "df/reaction_product_itemst.h"
#include "df/reaction_reagent_itemst.h"
#include "df/item_barst.h"
#include "df/block_square_event_designation_priorityst.h"
#include "df/block_square_event_mineralst.h"
#include "df/manager_order_template.h"
#include "df/manager_order.h"
#include "df/material_flags.h"
#include "modules/Job.h"
#include "modules/Materials.h"
#include "modules/Units.h"

#include "df/item_body_component.h"
#include "df/item.h"
#include "df/items_other_id.h"
#include "df/building.h"
#include "df/job.h"
#include "df/job_item.h"
#include "df/job_item_vector_id.h"
#include "df/general_ref_building_holderst.h"
#include "df/job_item_ref.h"
#include "df/job_type.h"
#include "df/job_type_class.h"
#include "df/mood_type.h"
#include "df/unit.h"
#include "df/world.h"
#include "df/building_actual.h"
#include "df/building_item_role_type.h"
#include "df/job_role_type.h"

#include "df/plotinfost.h"
#include "df/building_civzonest.h"
#include "df/civzone_type.h"
#include <map>
REQUIRE_GLOBAL(standing_orders_auto_collect_webs);
REQUIRE_GLOBAL(world);
REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(cur_year);
REQUIRE_GLOBAL(cur_year_tick);

// Job::isSuitableItem checks material flags (silk/plant/yarn) against the job
// item's own (blank) material and fails every cloth; isSuitableMaterial does
// not know the item type. Check the item type with the item's real material.
static bool mood_item_matches(df::job_item *ji, df::item *item)
{
    MaterialInfo minfo(item);
    if (!minfo.isValid())
        return false;
    // Moods want whole pieces: a cloth requirement has min_dimension 10000,
    // and leftover 2000-8000 scraps (dressings, hospital cloth) never count.
    // Counting them hid that the fort had no usable silk cloth at all
    // (Tobul, a fey miner, died of thirst with 7 silk scraps "available").
    if (ji->min_dimension > 0 && item->getTotalDimension() < ji->min_dimension)
        return false;
    // DFHack's ItemTypeInfo::matches only accepts plant/silk/yarn for THREAD,
    // so "silk cloth" / "plant cloth" never matched anything. Check those
    // material flags ourselves.
    // isSuitableMaterial ignores the job item's mat_type: "BLOCKS of rock"
    // (mat_type 0) matched wooden blocks, so the rescue below picked them.
    if (ji->mat_type != -1 && minfo.type != ji->mat_type)
        return false;
    if (ji->mat_type != -1 && ji->mat_index != -1 && minfo.index != ji->mat_index)
        return false;
    auto itype = item->getType();
    // "any bones" (flags2 bone + body_part): the body_part bit lets hair and
    // wool corpse pieces through DFHack's matcher (Zon "Workedswelter"'s
    // rescue got stray cow hair and llama wool for her three bones).
    if (ji->flags2.bits.bone && (!minfo.material || !minfo.material->flags.is_set(material_flags::BONE)))
        return false;
    if ((itype == item_type::CLOTH || itype == item_type::THREAD) &&
        (ji->flags2.bits.plant || ji->flags2.bits.silk || ji->flags2.bits.yarn))
    {
        if (ji->mat_type != -1 && (ji->mat_type != minfo.type || ji->mat_index != minfo.index))
            return false;
        if (!minfo.material)
            return false;
        auto & mf = minfo.material->flags;
        if (ji->flags2.bits.plant && !mf.is_set(material_flags::THREAD_PLANT))
            return false;
        if (ji->flags2.bits.silk && !mf.is_set(material_flags::SILK))
            return false;
        if (ji->flags2.bits.yarn && !mf.is_set(material_flags::YARN))
            return false;
        return true;
    }
    ItemTypeInfo iinfo(itype, item->getSubtype());
    return iinfo.isValid() && iinfo.matches(*ji, &minfo, false, itype);
}

static bool is_strange_mood(df::mood_type m)
{
    return m == mood_type::Fey || m == mood_type::Secretive || m == mood_type::Possessed ||
        m == mood_type::Macabre || m == mood_type::Fell;
}

void mood_open_job_items(std::vector<df::job_item *> & open)
{
    open.clear();
    for (auto u : world->units.active)
    {
        if (!is_strange_mood(u->mood))
            continue;
        auto job = u->job.current_job;
        if (!job)
            continue;
        for (size_t idx = 0; idx < job->job_items.elements.size(); idx++)
        {
            auto ji = job->job_items.elements[idx];
            if (!ji)
                continue;
            int32_t have = 0;
            for (auto ref : job->items)
            {
                if (ref && ref->job_item_idx == int32_t(idx) && ref->item)
                {
                    df::item_type rt = ref->item->getType();
                    have += (rt == item_type::CLOTH || rt == item_type::THREAD) ?
                        ref->item->getTotalDimension() : ref->item->getStackSize();
                }
            }
            if (have < ji->quantity)
                open.push_back(ji);
        }
    }
}

bool mood_wants_item(const std::vector<df::job_item *> & open, df::item *item)
{
    if (open.empty() || !item)
        return false;
    df::item_type itype = item->getType();
    for (auto ji : open)
    {
        if ((ji->item_type != item_type::NONE && itype != ji->item_type) ||
            (ji->item_subtype != -1 && item->getSubtype() != ji->item_subtype))
            continue;
        if (mood_item_matches(ji, item))
            return true;
    }
    return false;
}

static std::string describe_job_item(df::job_item *ji)
{
    std::string s = ENUM_KEY_STR(item_type, ji->item_type);
    if (ji->mat_type != -1)
    {
        MaterialInfo mat(ji->mat_type, ji->mat_index);
        s += " of " + mat.toString();
    }
    std::vector<std::string> flags;
    bitfield_to_string(&flags, ji->flags1);
    bitfield_to_string(&flags, ji->flags2);
    bitfield_to_string(&flags, ji->flags3);
    for (auto & f : flags)
    {
        s += " [" + f + "]";
    }
    if (ji->quantity > 1)
    {
        s += " x" + std::to_string(ji->quantity);
    }
    return s;
}

// The workshop each strange mood claims (Brooding/Fell take any workshop;
// the glassmaker needs a glass furnace, which df-ai plans as a furnace).
static df::workshop_type mood_workshop(df::job_type t)
{
    switch (t)
    {
    case job_type::StrangeMoodCrafter: return workshop_type::Craftsdwarfs;
    case job_type::StrangeMoodJeweller: return workshop_type::Jewelers;
    case job_type::StrangeMoodForge: return workshop_type::MetalsmithsForge;
    case job_type::StrangeMoodMagmaForge: return workshop_type::MagmaForge;
    case job_type::StrangeMoodCarpenter: return workshop_type::Carpenters;
    case job_type::StrangeMoodMason: return workshop_type::Masons;
    case job_type::StrangeMoodBowyer: return workshop_type::Bowyers;
    case job_type::StrangeMoodTanner: return workshop_type::Leatherworks;
    case job_type::StrangeMoodWeaver: return workshop_type::Loom;
    case job_type::StrangeMoodMechanics: return workshop_type::Mechanics;
    default: return workshop_type::Custom;   // none needed / not handled
    }
}

// Put a workshop down right now on free floor near the moody dwarf. Digging
// the planned room took weeks: a possessed weaver died of thirst first.
static df::building *place_building_near(df::coord origin, df::building_type btype, int32_t subtype);
df::building *place_workshop_near(df::coord origin, df::workshop_type type)
{
    return place_building_near(origin, building_type::Workshop, int32_t(type));
}

// Same, for a 3x3 furnace (a glassmaker's mood needs a Glass Furnace).
static df::building *place_furnace_near(df::coord origin, df::furnace_type type)
{
    return place_building_near(origin, building_type::Furnace, int32_t(type));
}

static df::building *place_building_near(df::coord origin, df::building_type btype, int32_t subtype)
{
    // Indoor floor first; outdoor floor only when there is none (Bim
    // "Chaosseals": the whole fort below the surface was flooded, every
    // citizen stood on the surface, and an indoor-only search found nothing).
    bool allow_outside = false;
    auto free3x3 = [origin, &allow_outside](df::coord c) -> bool
    {
        for (int16_t dx = -1; dx <= 1; dx++)
        {
            for (int16_t dy = -1; dy <= 1; dy++)
            {
                df::coord t = c + df::coord(dx, dy, 0);
                df::tiletype *tt = Maps::getTileType(t);
                if (!tt || ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) != tiletype_shape_basic::Floor)
                    return false;
                auto des = Maps::getTileDesignation(t);
                auto occ = Maps::getTileOccupancy(t);
                if (!des || !occ || (des->bits.outside && !allow_outside) || des->bits.flow_size || occ->bits.building != tile_building_occ::None)
                    return false;
            }
        }
        return Maps::canWalkBetween(origin, c);
    };
    df::coord c = AI::spiral_search(origin, 30, 2, free3x3);
    if (!c.isValid())
    {
        allow_outside = true;
        c = AI::spiral_search(origin, 30, 2, free3x3);
    }
    if (!c.isValid())
        return nullptr;

    // any building material: blocks, then stone boulders, then logs
    df::item *mat = nullptr;
    for (auto id : {items_other_id::BLOCKS, items_other_id::BOULDER, items_other_id::WOOD})
    {
        for (auto item : world->items.other[id])
        {
            auto & f = item->flags.bits;
            if (f.forbid || f.dump || f.in_job || f.owned || f.trader || f.foreign || f.construction || f.in_building || f.removed || f.garbage_collect || f.hidden)
                continue;
            if (id == items_other_id::BOULDER)
            {
                MaterialInfo mi(item);
                if (!mi.isInorganic() || !mi.material->flags.is_set(material_flags::IS_STONE))
                    continue;
            }
            mat = item;
            break;
        }
        if (mat)
            break;
    }
    if (!mat)
        return nullptr;

    df::building *bld = Buildings::allocInstance(c - df::coord(1, 1, 0), btype, subtype);
    Buildings::setSize(bld, df::coord(3, 3, 1));
    std::vector<df::item *> items{mat};
    Buildings::constructWithItems(bld, items);
    return bld;
}

// thirst_timer at which a stalled mood gets its items carried in (dwarves
// die of thirst somewhere past ~75000 for a moody dwarf who won't drink)
static const int32_t MOOD_RESCUE_THIRST = 40000;
// thirst_timer past which a requirement the fort can't make in time is
// created outright (a small cheat the user approved over a dead dwarf)
static const int32_t MOOD_CHEAT_THIRST = 45000;

// a boulder material a mason can cut into rock blocks: real stone, not soil
static bool mood_block_stone(int32_t mi)
{
    auto raw = df::inorganic_raw::find(mi);
    return raw && raw->material.flags.is_set(material_flags::IS_STONE) && !raw->flags.is_set(inorganic_flags::SOIL);
}

// When every reachable stone is economic and none may be freed (ores, flux,
// fuel, plaster stone), a mason still works a job PINNED to an economic
// stone (economic only keeps stone out of jobs that name no material):
// pick the one with a clear surplus (20+ reachable boulders, not a metal
// ore) and pin the job/order to it without clearing its economic flag.
// Litast "Hotoars" (Sculpturebells 121-09) waited on rock blocks beside 221
// gypsum boulders with no plain stone loose; a hand job pinned to gypsum was
// cut within ~4000 ticks.
// How much a stone is worth keeping out of masonry: 0 = plain or plaster
// stone, 1 = flux (the steel chain), 2 = fuel or a reaction's named reagent
// (lignite and bituminous coal carry no COAL class, only CAN_GLAZE; their
// coke reactions name them by material).
static int mood_econ_tier(int32_t mi, const df::inorganic_raw *raw)
{
    int tier = 0;
    for (auto rc : raw->material.reaction_class)
    {
        if (rc && *rc == "COAL")
            return 2;
        if (rc && *rc == "FLUX")
            tier = 1;
    }
    for (auto r : world->raws.reactions.reactions)
    {
        for (auto rr : r->reagents)
        {
            auto rri = virtual_cast<df::reaction_reagent_itemst>(rr);
            if (rri && rri->mat_type == 0 && rri->mat_index == mi)
                return 2;
        }
    }
    return tier;
}

// Pick the least needed stone first (plain/plaster, then flux, fuel last),
// the commonest within a tier: a mood needs one or two boulders, but a fort
// with more lignite than gypsum would otherwise cut its fuel into blocks.
static int32_t mood_surplus_econ_stone(const std::map<int32_t, int32_t> & econ)
{
    int32_t best = -1, best_n = 0;
    int best_tier = 3;
    for (auto & kv : econ)
    {
        if (kv.second < 20)
            continue;
        auto raw = df::inorganic_raw::find(kv.first);
        if (!raw || !raw->metal_ore.mat_index.empty() || raw->material.flags.is_set(material_flags::IS_METAL))
            continue;
        int tier = mood_econ_tier(kv.first, raw);
        if (tier < best_tier || (tier == best_tier && kv.second > best_n))
        {
            best = kv.first;
            best_n = kv.second;
            best_tier = tier;
        }
    }
    return best;
}

// A mood also ends in insanity when unit.job.mood_timeout (counts down
// while the dwarf has not started working) runs out, whatever the thirst:
// Rovod "Dangercopper" went melancholy at thirst 35000, before any
// thirst-based rescue fired. Treat a nearly expired timer like high thirst.
// Gem vein tile last marked per mood slot. A slot may mine again once
// that tile is dug and its gem went elsewhere (a jeweler, another slot):
// a one-shot mark left Criedpaint two gems short at thirst 33000.
static std::map<std::string, df::coord> rough_tile;
static bool rough_retry(const std::string & key)
{
    auto it = rough_tile.find(key);
    if (it == rough_tile.end())
        return true;
    df::tiletype *tt = Maps::getTileType(it->second);
    if (tt && ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) == tiletype_shape_basic::Wall)
        return false; // still waiting for the miner
    rough_tile.erase(it);
    return true;
}

// A specific-metal bar is still coming if a SmeltOre order or job for an
// ore that yields it is pending, or a free bar of it exists. Sarvesh
// "Singlequake"'s platinum mood got 5 platinum ores ordered, the bars went
// to other jobs, and the "already ordered" key then hid the empty stock
// until thirst 53000 (no re-order, and the re-order at urgency counted the
// slot as handled, so the bar cheat never ran either).
static bool metal_bar_coming(int32_t metal)
{
    auto yields = [metal](int32_t ore) -> bool
    {
        auto inorg = df::inorganic_raw::find(ore);
        if (!inorg)
            return false;
        for (auto m : inorg->metal_ore.mat_index)
            if (m == metal)
                return true;
        return false;
    };
    // A smelt order Stocks holds because its ore is out of reach (an
    // AtLeast BOULDER condition on its own ore, inactive) brings no bar.
    auto held = [](df::manager_order *mo) -> bool
    {
        if (mo->status.bits.active)
            return false;
        for (auto c : mo->item_conditions)
            if (c->item_type == item_type::BOULDER && c->mat_type == 0 && c->mat_index == mo->mat_index &&
                c->compare_type == logic_condition_type::AtLeast)
                return true;
        return false;
    };
    for (auto mo : world->manager_orders.all)
        if (mo->job_type == job_type::SmeltOre && mo->mat_type == 0 && mo->amount_left > 0 && yields(mo->mat_index) && !held(mo))
            return true;
    for (auto jl = world->jobs.list.next; jl; jl = jl->next)
        if (jl->item && jl->item->job_type == job_type::SmeltOre && jl->item->mat_type == 0 && yields(jl->item->mat_index))
            return true;
    for (auto i : world->items.other[items_other_id::BAR])
    {
        auto & f = i->flags.bits;
        if (i->getMaterial() == 0 && i->getMaterialIndex() == metal &&
            !(f.forbid || f.in_job || f.trader || f.dump || f.garbage_collect || f.construction || f.in_building || f.owned))
            return true;
    }
    return false;
}

static bool mood_urgent(df::unit *u, int32_t thirst)
{
    if (u->counters2.thirst_timer > thirst)
        return true;
    // Hunger runs about twice as fast as thirst: Tun "Dikecrosses" (a
    // leatherworker mood waiting on raw green glass in a fort with no sand)
    // was at hunger 59700 with thirst only 28000, so a thirst-only gate let
    // him head for starvation (75000) before any cheat fired.
    if (u->counters2.hunger_timer > thirst + 15000)
        return true;
    // No thirst gate here: Fath "Secttheaters" (a possessed child) went
    // stark raving mad at thirst 16900 with the timer at 8952 about 7000
    // ticks earlier; a 'thirst > 15000' guard kept the cheat from firing.
    // The timer is the real clock, and it can drop faster than 1 per tick.
    int32_t left = u->job.mood_timeout;
    int32_t margin = thirst <= MOOD_RESCUE_THIRST ? 15000 : 12000;
    return left > 0 && left < margin;
}

// unit id -> abs tick its mood was first seen with no workshop claimed
static std::map<int32_t, int32_t> mood_unclaimed_since;

// Raw glass needs a sand-bearing item at a glass furnace. With no sand in
// the fort a MakeRawGlass order can never run, yet DF keeps posting its job
// and a dwarf walks to the furnace and cancels it ("Needs sand-bearing item")
// every day: Chantedink's leftover order from Erush's glassmaker mood logged
// 10-40 cancels per 2000 gamelog lines for months. Hold such orders with a
// manager-order item condition (at least N sand), so DF only posts the job
// once sand exists. Never erases an order.
static bool fort_has_sand()
{
    for (auto i : world->items.other[items_other_id::POWDER_MISC])
    {
        MaterialInfo pm(i);
        if (pm.inorganic && pm.inorganic->flags.is_set(inorganic_flags::SOIL_SAND))
            return true;
    }
    return false;
}

static int hold_rawglass_orders()
{
    if (fort_has_sand())
        return 0;
    int n = 0;
    for (auto o : world->manager_orders.all)
    {
        if (o->job_type != job_type::MakeRawGlass || o->amount_left <= 0)
            continue;
        bool held = false;
        for (auto c : o->item_conditions)
            if (c->flags1.bits.sand_bearing)
                held = true;
        // DF checks conditions only while an order is "checking": an order
        // already active keeps posting its job (seen live: condition added,
        // jobs kept coming). Send it back to checking like DFHack's
        // `orders recheck`; DF then re-validates and leaves it inactive.
        if (held)
        {
            if (o->status.bits.active)
            {
                o->status.bits.active = false;
                o->status.bits.validated = false;
                n++;
            }
            continue;
        }
        auto c = df::allocate<df::manager_order_condition_item>();
        c->compare_type = logic_condition_type::AtLeast;
        c->compare_val = 1;
        c->item_type = item_type::POWDER_MISC;
        c->item_subtype = -1;
        c->mat_type = -1;
        c->mat_index = -1;
        c->flags1.bits.sand_bearing = 1;
        c->metal_ore = -1;
        c->min_dimension = -1;
        c->reaction_id = -1;
        c->has_tool_use = tool_uses::NONE;
        c->dye_color = -1;
        o->item_conditions.push_back(c);
        o->status.bits.active = false;
        o->status.bits.validated = false;
        n++;
    }
    return n;
}

void Population::update_moods(color_ostream & out)
{
    if (int held = hold_rawglass_orders())
        ai.debug(out, stl_sprintf("[MOOD] held %d raw glass order(s) until the fort has sand", held));

    for (auto u : world->units.active)
    {
        if (!Units::isCitizen(u) || !is_strange_mood(u->mood))
        {
            continue;
        }
        df::job *job = u->job.current_job;
        if (!job || ENUM_ATTR(job_type, type, job->job_type) != job_type_class::StrangeMood)
        {
            continue;
        }

        // No workshop claimed yet: the fort may not have the kind this mood
        // needs (a possessed weaver and no loom). Build the planned one now.
        df::workshop_type need_ws = mood_workshop(job->job_type);
        if (!Job::getHolder(job) && need_ws != workshop_type::Custom)
        {
            bool have = false;
            for (auto b : world->buildings.other[buildings_other_id::WORKSHOP_ANY])
            {
                auto ws = virtual_cast<df::building_workshopst>(b);
                // count unfinished ones too: a workshop placed for this mood
                // stays unbuilt until someone brings the material, and treating
                // it as missing placed a new one every tick (12 jewelers' at once)
                // ...but only one the dwarf can walk to: Bim "Chaosseals" had
                // four Tanner's and two Leather Works, all under 7/7 water in
                // a flooded fort, so the mood never claimed one and none was
                // placed. (Unfinished tiles are walkable, so a workshop placed
                // for this mood still counts while it waits for its builder.)
                if (ws && ws->type == need_ws &&
                    Maps::canWalkBetween(u->pos, df::coord(ws->centerx, ws->centery, ws->z)))
                {
                    have = true;
                    break;
                }
            }
            // A mood only claims a workshop nobody is working in. Edem
            // "Lettercradled" (possessed weaver) never claimed the fort's only
            // loom while repeat WeaveCloth orders kept a weaver at it, and
            // went melancholy with every item still missing. After ~2 game
            // hours unclaimed, clear the ordinary jobs out of the reachable
            // workshops of that kind so the mood can take one.
            if (have)
            {
                int32_t now = *cur_year * 403200 + *cur_year_tick;
                auto seen = mood_unclaimed_since.find(u->id);
                if (seen == mood_unclaimed_since.end())
                {
                    mood_unclaimed_since[u->id] = now;
                }
                else if (now - seen->second > 2400)
                {
                    int32_t cleared = 0;
                    for (auto b : world->buildings.other[buildings_other_id::WORKSHOP_ANY])
                    {
                        auto ws = virtual_cast<df::building_workshopst>(b);
                        if (!ws || ws->type != need_ws || ws->getBuildStage() < ws->getMaxBuildStage() ||
                            !Maps::canWalkBetween(u->pos, df::coord(ws->centerx, ws->centery, ws->z)))
                        {
                            continue;
                        }
                        std::vector<df::job *> jobs(ws->jobs.begin(), ws->jobs.end());
                        for (auto wj : jobs)
                        {
                            if (wj && ENUM_ATTR(job_type, type, wj->job_type) != job_type_class::StrangeMood &&
                                Job::removeJob(wj))
                            {
                                cleared++;
                            }
                        }
                    }
                    if (cleared)
                    {
                        ai.debug(out, stl_sprintf("[MOOD] %s had not claimed a %s for %d ticks: cleared %d job(s) out of the busy workshop(s)", AI::describe_unit(u).c_str(), enum_item_key(need_ws).c_str(), now - seen->second, cleared));
                    }
                    // The only reachable workshop of the kind may be the one
                    // placed for this mood, still unbuilt. Likot "Wadeships"
                    // (fey gem cutter) waited 20 game days beside a Jeweler's
                    // whose ConstructBuilding job nobody took (blocks attached,
                    // no worker), to hunger 75000: nothing above fires for an
                    // unfinished workshop. Hurry its build job, and once the
                    // dwarf is getting thirsty finish it outright (a cheat).
                    df::building_workshopst *unbuilt = nullptr;
                    bool any_finished = false;
                    for (auto b : world->buildings.other[buildings_other_id::WORKSHOP_ANY])
                    {
                        auto ws = virtual_cast<df::building_workshopst>(b);
                        if (!ws || ws->type != need_ws ||
                            !Maps::canWalkBetween(u->pos, df::coord(ws->centerx, ws->centery, ws->z)))
                        {
                            continue;
                        }
                        if (ws->getBuildStage() >= ws->getMaxBuildStage())
                        {
                            any_finished = true;
                        }
                        else if (!unbuilt)
                        {
                            unbuilt = ws;
                        }
                    }
                    if (!any_finished && unbuilt)
                    {
                        for (auto wj : unbuilt->jobs)
                        {
                            if (wj && wj->job_type == job_type::ConstructBuilding && !wj->flags.bits.do_now)
                            {
                                wj->flags.bits.do_now = true;
                                ai.debug(out, stl_sprintf("[MOOD] %s is waiting on an unbuilt %s at (%d, %d, %d): marked its build job do-now", AI::describe_unit(u).c_str(), enum_item_key(need_ws).c_str(), unbuilt->centerx, unbuilt->centery, unbuilt->z));
                            }
                        }
                        if (mood_urgent(u, 25000))
                        {
                            std::string cmd = stl_sprintf("build-now %d,%d,%d", unbuilt->centerx, unbuilt->centery, unbuilt->z);
                            std::ostringstream discard_s;
                            color_ostream_wrapper discard(discard_s);
                            if (Core::getInstance().runCommand(discard, cmd) == CR_OK)
                            {
                                ai.debug(out, stl_sprintf("[MOOD] CHEAT: %s still had no %s (thirst %d, hunger %d): finished the unbuilt one at (%d, %d, %d) with build-now", AI::describe_unit(u).c_str(), enum_item_key(need_ws).c_str(), u->counters2.thirst_timer, u->counters2.hunger_timer, unbuilt->centerx, unbuilt->centery, unbuilt->z));
                            }
                        }
                    }
                    seen->second = now;
                }
            }
            // already being dug or built for this mood (or anything else)?
            if (!have && ai.find_room(room_type::workshop, [need_ws, u](room *r) -> bool { return r->workshop_type == need_ws && r->status != room_status::plan && r->status != room_status::finished && Maps::canWalkBetween(u->pos, r->pos()); }))
            {
                have = true;
            }
            // Stranded: the dwarf stands in a pocket cut off from most of the
            // fort. Mûthkat "Boatsskins" (fey weaponsmith) and three others
            // were stuck at z62 below a broken stair, the fort's forges out of
            // reach; a forge placed beside him could never be built (its
            // blocks lay in the fort) and every item rescue below waits for a
            // claimed workshop, so he sat at thirst 67000. Placing more
            // workshops there is useless; at the rescue line put him beside an
            // idle finished workshop of the kind in the main fort instead.
            bool stranded = false;
            if (!have)
            {
                int32_t reach = 0, total = 0;
                for (auto c : world->units.active)
                {
                    if (c == u || !Units::isCitizen(c) || !Units::isAlive(c))
                    {
                        continue;
                    }
                    total++;
                    if (Maps::canWalkBetween(u->pos, c->pos))
                    {
                        reach++;
                    }
                }
                stranded = total >= 4 && reach * 2 < total;
            }
            if (stranded)
            {
                if (mood_urgent(u, MOOD_RESCUE_THIRST))
                {
                    // a citizen of the main fort to test reachability against
                    df::unit *anchor = nullptr;
                    for (auto c : world->units.active)
                    {
                        if (c != u && Units::isCitizen(c) && Units::isAlive(c) && !Maps::canWalkBetween(u->pos, c->pos))
                        {
                            anchor = c;
                            break;
                        }
                    }
                    df::coord dest;
                    size_t best_jobs = std::numeric_limits<size_t>::max();
                    for (auto b : world->buildings.other[buildings_other_id::WORKSHOP_ANY])
                    {
                        auto ws = virtual_cast<df::building_workshopst>(b);
                        if (!anchor || !ws || ws->type != need_ws || ws->getBuildStage() < ws->getMaxBuildStage() ||
                            ws->jobs.size() >= best_jobs)
                        {
                            continue;
                        }
                        for (int32_t x = ws->x1; x <= ws->x2; x++)
                        {
                            bool found = false;
                            for (int32_t y = ws->y1; y <= ws->y2; y++)
                            {
                                df::coord t(x, y, ws->z);
                                if (Maps::canWalkBetween(anchor->pos, t))
                                {
                                    dest = t;
                                    best_jobs = ws->jobs.size();
                                    found = true;
                                    break;
                                }
                            }
                            if (found)
                            {
                                break;
                            }
                        }
                    }
                    if (dest.isValid() && Units::teleport(u, dest))
                    {
                        ai.debug(out, stl_sprintf("[MOOD] CHEAT: %s is cut off from the fort with no reachable %s (thirst %d): moved to (%d, %d, %d)", AI::describe_unit(u).c_str(), enum_item_key(need_ws).c_str(), u->counters2.thirst_timer, dest.x, dest.y, dest.z));
                        continue;
                    }
                }
                if (mood_warned.insert(AI::describe_unit(u) + "|stranded").second)
                {
                    ai.debug(out, "[MOOD] " + AI::describe_unit(u) + " is cut off from the fort and has no reachable " + enum_item_key(need_ws) + "; not placing one in the pocket");
                }
            }
            else if (!have)
            {
                if (df::building *bld = place_workshop_near(u->pos, need_ws))
                {
                    ai.debug(out, stl_sprintf("[MOOD] %s needs a %s workshop; placed one at (%d, %d, %d)", AI::describe_unit(u).c_str(), enum_item_key(need_ws).c_str(), bld->centerx, bld->centery, bld->z));
                }
                else if (mood_warned.insert(AI::describe_unit(u) + "|ws").second)
                {
                    ai.debug(out, "[MOOD] " + AI::describe_unit(u) + " needs a " + enum_item_key(need_ws) + " workshop, and there is no free floor or building material for one");
                }
            }
        }

        // A glassmaker claims a Glass Furnace, a furnace rather than a
        // workshop, so mood_workshop() has none for it. Mörul "Goldletter"
        // sat unclaimed to thirst 47800 in a fort with no glass furnace.
        // Count unfinished ones (same rule as workshops above).
        if (!Job::getHolder(job) && job->job_type == job_type::StrangeMoodGlassmaker)
        {
            bool have = false;
            for (auto b : world->buildings.other[buildings_other_id::FURNACE_ANY])
            {
                auto f = virtual_cast<df::building_furnacest>(b);
                if (f && f->type == furnace_type::GlassFurnace &&
                    Maps::canWalkBetween(u->pos, df::coord(f->centerx, f->centery, f->z)))
                {
                    have = true;
                    break;
                }
            }
            if (!have)
            {
                if (df::building *bld = place_furnace_near(u->pos, furnace_type::GlassFurnace))
                {
                    ai.debug(out, stl_sprintf("[MOOD] %s needs a Glass Furnace; placed one at (%d, %d, %d)", AI::describe_unit(u).c_str(), bld->centerx, bld->centery, bld->z));
                }
                else if (mood_warned.insert(AI::describe_unit(u) + "|ws").second)
                {
                    ai.debug(out, "[MOOD] " + AI::describe_unit(u) + " needs a Glass Furnace, and there is no free floor or building material for one");
                }
            }
        }

        // Every item is in but the dwarf still hasn't started (seen after we
        // carried items in): start the work.
        if (Job::getHolder(job) && !job->flags.bits.working && mood_urgent(u, MOOD_RESCUE_THIRST))
        {
            bool complete = true;
            for (size_t idx = 0; idx < job->job_items.elements.size() && complete; idx++)
            {
                auto ji = job->job_items.elements.at(idx);
                int32_t have = 0;
                for (auto ref : job->items)
                {
                    if (ref && ref->job_item_idx == int32_t(idx) && ref->item)
                        have += ref->item->getStackSize();
                }
                if (ji && have < ji->quantity)
                    complete = false;
            }
            if (complete)
            {
                job->flags.bits.working = true;
                ai.debug(out, "[MOOD] " + AI::describe_unit(u) + " has every item but had not started; starting the work");
            }
        }

        for (size_t idx = 0; idx < job->job_items.elements.size(); idx++)
        {
            df::job_item *ji = job->job_items.elements.at(idx);
            if (!ji)
            {
                continue;
            }

            // already collected?
            int32_t have = 0;
            for (auto ref : job->items)
            {
                if (ref && ref->job_item_idx == int32_t(idx) && ref->item)
                {
                    // Cloth/thread quantity is in dimension units (10000 =
                    // one whole piece): counting the stack size (1) never
                    // reached it, so the cloth cheat re-created a cloth every
                    // pass while Tobul's mood waited on a log (8 extra).
                    df::item_type rt = ref->item->getType();
                    have += (rt == item_type::CLOTH || rt == item_type::THREAD) ?
                        ref->item->getTotalDimension() : ref->item->getStackSize();
                }
            }
            if (have >= ji->quantity)
            {
                continue;
            }

            // reachable: usable items the moody dwarf can walk to. Logs that
            // fell into murky pools (walkable group 0) counted as usable, so
            // Likot "Pagewater"'s mason mood never had trees felled and sat
            // at thirst 42000 beside 55 unreachable logs.
            int32_t usable = 0, released = 0, reachable = 0;
            std::vector<std::pair<int32_t, df::item *>> flagged;
            // garbage-dump zone test, cached per tile for this pass (a dump
            // tile can hold hundreds of items)
            std::map<df::coord, bool> dump_tile;
            auto on_dump_zone = [&dump_tile](df::coord t) -> bool
            {
                auto c = dump_tile.find(t);
                if (c != dump_tile.end())
                {
                    return c->second;
                }
                bool dump = false;
                std::vector<df::building_civzonest *> zs;
                if (Buildings::findCivzonesAt(&zs, t))
                {
                    for (auto z : zs)
                    {
                        if (z->type == civzone_type::Dump)
                        {
                            dump = true;
                            break;
                        }
                    }
                }
                dump_tile[t] = dump;
                return dump;
            };
            for (auto item : world->items.other[items_other_id::IN_PLAY])
            {
                df::item_type itype = item->getType();
                // isSuitableItem only checks the job item's flags, not its type
                if ((ji->item_type != item_type::NONE && itype != ji->item_type) ||
                    (ji->item_subtype != -1 && item->getSubtype() != ji->item_subtype) ||
                    !mood_item_matches(ji, item))
                {
                    continue;
                }
                auto & f = item->flags.bits;
                // in_building: built into a workshop or depot. Counting those
                // as usable hid that the fort had no free rock blocks at all,
                // so the blocks handler never fired (a fey carpenter waited
                // past thirst 30000 for 2 BLOCKS while 6 sat in buildings).
                // encased: sealed in ice/obsidian, unreachable (two encased
                // rough gems hid Ast "Archbolted"'s missing gem, so no vein
                // was mined and thirst passed 49000).
                if (f.in_job || f.owned || f.trader || f.foreign || f.artifact || f.removed ||
                    f.garbage_collect || f.on_fire || f.rotten || f.construction || f.spider_web || f.hidden || f.encased ||
                    f.in_building)
                {
                    continue;
                }
                // Carried by a unit (not in a bin): the mood can't fetch it.
                // 14 serpentine blocks in a caged goblin's pack counted as
                // usable for Udib's leather mood and lost their dump mark
                // every pass, while update_caged put it back for stripping
                // (412 marks in 7 game days, Faintbridges 153-12).
                if (f.in_inventory && Items::getHolderUnit(item))
                {
                    continue;
                }
                // Items in a chest (the hospital's cloth, thread, splints)
                // are not fetched by the mood even when not flagged foreign:
                // Monom waited a month beside two whole yarn cloths there.
                if (auto hb = Items::getHolderBuilding(item))
                {
                    if (hb->getType() == building_type::Box)
                    {
                        continue;
                    }
                }
                df::coord ipos = Items::getPosition(item);
                bool can_reach = ipos.isValid() && Maps::canWalkBetween(u->pos, ipos);
                if (f.forbid || f.dump)
                {
                    // A tile a helper holds forbidden (dfai-pit's sealed pen,
                    // shaft and chute foot): those items are bait that shut
                    // haulers in below, and the helper forbids them again
                    // every pass. Never release them.
                    if (ipos.isValid() && !ai.stocks.hold_forbidden_by.empty() && ai.stocks.held_forbidden(ipos))
                    {
                        continue;
                    }
                    // Released later, only as many as the mood needs: freeing
                    // every match (300-660 dumped bones and skeletons per
                    // bone mood at Faintbridges) left them for the corpse
                    // dumper to re-mark in one ~580-line burst after each
                    // mood (171-06-15, 171-12-13, 172-03-20).
                    int32_t d = ipos.isValid() ? std::abs(ipos.x - u->pos.x) + std::abs(ipos.y - u->pos.y) + 10 * std::abs(ipos.z - u->pos.z) : std::numeric_limits<int32_t>::max() / 2;
                    int32_t tier = can_reach ? 0 : std::numeric_limits<int32_t>::max() / 2;
                    // On a garbage dump: DF forbids every item dumped there,
                    // and the pit's dump sits on its drop hatch, so a released
                    // bone falls down the chute with the next drop and the
                    // next arrival is released again (Faintbridges 173-05:
                    // 1-7 per mood pass for a week, 437 items on the hatch).
                    // Reachable ones there are the last choice.
                    if (can_reach && on_dump_zone(ipos))
                    {
                        tier = std::numeric_limits<int32_t>::max() / 4;
                    }
                    flagged.push_back(std::make_pair(tier + d, item));
                    continue;
                }
                usable++;
                if (can_reach)
                {
                    reachable++;
                }
            }
            {
                // Want a few spares per missing item (3x, at least 3) so the
                // dwarf can pick the nearest; count cloth/thread in whole
                // pieces (quantity is in dimension units, 10000 a piece).
                int32_t need = ji->quantity - have;
                if (ji->item_type == item_type::CLOTH || ji->item_type == item_type::THREAD)
                {
                    need = std::max(1, (need + 9999) / 10000);
                }
                int32_t want = std::max(3, 3 * need);
                if (reachable < want && !flagged.empty())
                {
                    std::sort(flagged.begin(), flagged.end(), [](const std::pair<int32_t, df::item *> & a, const std::pair<int32_t, df::item *> & b) { return a.first < b.first; });
                    for (auto & fi : flagged)
                    {
                        if (reachable >= want)
                        {
                            break;
                        }
                        fi.second->flags.bits.forbid = false;
                        fi.second->flags.bits.dump = false;
                        released++;
                        usable++;
                        if (fi.first < std::numeric_limits<int32_t>::max() / 2)
                        {
                            reachable++;
                        }
                        else if (released >= want)
                        {
                            // nothing reachable is flagged: a few far ones
                            // keep the rescue's far-item path fed
                            break;
                        }
                    }
                }
                flagged.clear();
            }

            std::string who = AI::describe_unit(u);
            if (!usable)
            {
                // Last resort: supplies a location holds (hospital cloth,
                // thread, splints in the hospital chest) are flagged foreign
                // and invisible to the mood. A dying dwarf beats a full chest.
                int32_t need = ji->quantity - have, got = 0;
                for (auto item : world->items.other[items_other_id::IN_PLAY])
                {
                    if (got >= need)
                    {
                        break;
                    }
                    df::item_type itype = item->getType();
                    auto & f = item->flags.bits;
                    if (f.trader || f.in_job || f.owned || f.artifact || f.removed || f.garbage_collect)
                    {
                        continue;
                    }
                    if ((ji->item_type != item_type::NONE && itype != ji->item_type) ||
                        (ji->item_subtype != -1 && item->getSubtype() != ji->item_subtype) ||
                        !mood_item_matches(ji, item))
                    {
                        continue;
                    }
                    // in a location chest: take it out; loose (hospital cloth
                    // hauled to a stockpile keeps the flag): just claim it.
                    // Chest items need not be flagged foreign to be hidden.
                    df::building *holder = Items::getHolderBuilding(item);
                    if (!f.foreign && !(holder && holder->getType() == building_type::Box))
                    {
                        continue;
                    }
                    if (holder && holder->getType() != building_type::Box)
                    {
                        continue;
                    }
                    if (holder)
                    {
                        df::coord pos = Items::getPosition(item);
                        if (!Items::moveToGround(item, pos))
                        {
                            continue;
                        }
                    }
                    f.foreign = false;
                    got += ji->quantity > 100 ? item->getTotalDimension() : item->getStackSize();
                    usable++;
                    // Carry it straight into the mood's workshop: left loose,
                    // a StoreItemInLocation job hauled it back into the chest
                    // and this ran again every pass (Iteb's plant cloth went
                    // round eight times while thirst climbed past 44000 and
                    // the count kept the cloth cheat from ever firing).
                    auto mood_ws = virtual_cast<df::building_actual>(Job::getHolder(job));
                    if (mood_ws && Items::moveToBuilding(item, mood_ws, df::building_item_role_type::TEMP) &&
                        Job::attachJobItem(job, item, df::job_role_type::Reagent, int32_t(idx), -1))
                    {
                        ai.debug(out, stl_sprintf("[MOOD] carried %s from a location chest into %s's workshop", AI::describe_item(item).c_str(), who.c_str()));
                    }
                }
                if (got)
                {
                    ai.debug(out, stl_sprintf("[MOOD] took %s from a location chest for %s", describe_job_item(ji).c_str(), who.c_str()));
                }
            }
            // Stalled: the items are free and reachable but the dwarf never
            // fetches them (a fey weaponsmith sat thirsty beside free plant
            // cloth and leather). Once thirst is high, carry one to the
            // workshop and attach it to the job ourselves.
            auto holder = virtual_cast<df::building_actual>(Job::getHolder(job));
            if (usable && holder && mood_urgent(u, MOOD_RESCUE_THIRST))
            {
                df::coord wpos(holder->centerx, holder->centery, holder->z);
                // The workshop itself cut off from every other citizen (Kivish
                // "Standardsculptures" claimed a craftsdwarf's shop in a flooded
                // wing, standing in 5/7 water: no item in the fort was
                // reachable and nobody could haul one in). Waiting for the
                // cheat line there only burns thirst, so carry items in at
                // the rescue line.
                bool ws_cut_off = true;
                for (auto c : world->units.active)
                {
                    if (c != u && Units::isCitizen(c) && Units::isAlive(c) &&
                        Maps::canWalkBetween(c->pos, wpos))
                    {
                        ws_cut_off = false;
                        break;
                    }
                }
                // Nothing reachable at all (Reg's mason mood: all 70 logs lay
                // where the workshop couldn't walk, so the log was "usable"
                // and no felling was ordered): past the cheat line, carry the
                // nearest unreachable one in anyway.
                df::item *far_item = nullptr;
                int32_t far_d = std::numeric_limits<int32_t>::max();
                bool attached = false;
                int32_t move_failed = 0;
                df::item *failed_item = nullptr;
                for (auto item : world->items.other[items_other_id::IN_PLAY])
                {
                    df::item_type itype = item->getType();
                    if ((ji->item_type != item_type::NONE && itype != ji->item_type) ||
                        (ji->item_subtype != -1 && item->getSubtype() != ji->item_subtype) ||
                        !mood_item_matches(ji, item))
                    {
                        continue;
                    }
                    auto & f = item->flags.bits;
                    // items in a bin count (in_inventory is set for them too:
                    // all 183 of Reg's cut gems sat in bins and were skipped);
                    // items a unit carries do not
                    if (f.in_job || f.owned || f.trader || f.foreign || f.artifact || f.removed || f.forbid || f.dump ||
                        f.garbage_collect || f.on_fire || f.rotten || f.construction || f.spider_web || f.hidden || f.encased ||
                        (f.in_inventory && Items::getHolderUnit(item)) || f.in_building)
                    {
                        continue;
                    }
                    df::coord ipos = Items::getPosition(item);
                    if (!ipos.isValid())
                    {
                        continue;
                    }
                    if (!Maps::canWalkBetween(wpos, ipos))
                    {
                        int32_t d = std::abs(ipos.x - wpos.x) + std::abs(ipos.y - wpos.y) + 10 * std::abs(ipos.z - wpos.z);
                        if (d < far_d)
                        {
                            far_d = d;
                            far_item = item;
                        }
                        continue;
                    }
                    // An item in a bin: tip it out first. Tulon "Sabrefed"'s
                    // mason mood had the fort's only two rough gems counted
                    // usable, the rescue carried his bone, log and bars but
                    // never the gems, and hunger passed 63000 with no log line.
                    if (Items::getContainer(item))
                    {
                        Items::moveToGround(item, ipos);
                    }
                    if (Items::moveToBuilding(item, holder, df::building_item_role_type::TEMP) &&
                        Job::attachJobItem(job, item, df::job_role_type::Reagent, int32_t(idx), -1))
                    {
                        ai.debug(out, stl_sprintf("[MOOD] %s was not fetching %s (thirst %d): carried %s to the workshop", who.c_str(), describe_job_item(ji).c_str(), u->counters2.thirst_timer, AI::describe_item(item).c_str()));
                        have = ji->quantity;
                        attached = true;
                        break;
                    }
                    // a failed move (item held by a building, container) must
                    // not end the search: Rakust waited on BLOCKS this way
                    move_failed++;
                    if (!failed_item)
                        failed_item = item;
                }
                if (!attached && !far_item && failed_item && mood_warned.insert(who + "|movefail|" + std::to_string(idx)).second)
                {
                    ai.debug(out, stl_sprintf("[MOOD] %s was not fetching %s (thirst %d): could not carry any of %d reachable item(s) in, e.g. %s",
                        who.c_str(), describe_job_item(ji).c_str(), u->counters2.thirst_timer, move_failed, AI::describe_item(failed_item).c_str()));
                }
                // Every reachable item failed to move in and the dwarf is past
                // the cheat line: create one at the workshop (rough gems/logs
                // are handled below only when nothing is usable).
                if (!attached && !far_item && failed_item && mood_urgent(u, MOOD_CHEAT_THIRST) &&
                    (ji->item_type == item_type::ROUGH || ji->item_type == item_type::WOOD) && ji->mat_type >= 0)
                {
                    int32_t mi = failed_item->getMaterialIndex();
                    std::vector<df::item *> made;
                    if (Items::createItem(made, u, ji->item_type, -1, failed_item->getMaterial(), mi) && !made.empty() &&
                        Items::moveToBuilding(made[0], holder, df::building_item_role_type::TEMP) &&
                        Job::attachJobItem(job, made[0], df::job_role_type::Reagent, int32_t(idx), -1))
                    {
                        ai.debug(out, stl_sprintf("[MOOD] CHEAT: no %s could be carried in for %s (thirst %d): created %s at the workshop",
                            describe_job_item(ji).c_str(), who.c_str(), u->counters2.thirst_timer, AI::describe_item(made[0]).c_str()));
                        have = ji->quantity;
                        attached = true;
                    }
                }
                if (!attached && far_item && (ws_cut_off || mood_urgent(u, MOOD_CHEAT_THIRST)) &&
                    Items::moveToBuilding(far_item, holder, df::building_item_role_type::TEMP) &&
                    Job::attachJobItem(job, far_item, df::job_role_type::Reagent, int32_t(idx), -1))
                {
                    ai.debug(out, stl_sprintf("[MOOD] CHEAT: no reachable %s for %s (thirst %d%s): moved unreachable %s to the workshop", describe_job_item(ji).c_str(), who.c_str(), u->counters2.thirst_timer, ws_cut_off ? ", workshop cut off" : "", AI::describe_item(far_item).c_str()));
                    have = ji->quantity;
                }
            }
            if (released)
            {
                ai.debug(out, stl_sprintf("[MOOD] released %d forbidden/dumped item(s) for %s: %s", released, who.c_str(), describe_job_item(ji).c_str()));
            }
            // Set when silk is needed and the fort has no silk thread and no
            // web a dwarf can walk to: waiting for thirst then only stresses
            // the dwarf (Lor "Equaledwire" waited on 5981 webs, none
            // reachable, in sealed caverns).
            bool no_silk_source = false;
            if (!usable && ji->item_type == item_type::CLOTH && (ji->flags2.bits.plant || ji->flags2.bits.silk || ji->flags2.bits.yarn))
            {
                // The weave ordered below can vanish (Imush's silk weave was
                // cancelled for "unused collected silk thread" once the thread
                // taken out of the hospital chest went back in), and the
                // one-shot key then blocked any new order for a month while
                // the mood waited. With no weave of that kind queued or
                // ordered, run the block again.
                bool weave_pending = false;
                auto weave_kind = [&](const df::job_material_category & mc) -> bool
                {
                    return ji->flags2.bits.silk ? bool(mc.bits.silk) : ji->flags2.bits.yarn ? bool(mc.bits.yarn) : bool(mc.bits.plant);
                };
                for (auto l = world->jobs.list.next; l && !weave_pending; l = l->next)
                    weave_pending = l->item && l->item->job_type == job_type::WeaveCloth && weave_kind(l->item->material_category);
                for (auto o : world->manager_orders.all)
                {
                    if (weave_pending)
                        break;
                    weave_pending = o && o->job_type == job_type::WeaveCloth && o->amount_left > 0 && weave_kind(o->material_category);
                }
                if (!weave_pending)
                    mood_warned.erase(who + "|cloth|" + std::to_string(idx));
            }
            if (!usable && ji->item_type == item_type::CLOTH && (ji->flags2.bits.plant || ji->flags2.bits.silk || ji->flags2.bits.yarn) &&
                mood_warned.insert(who + "|cloth|" + std::to_string(idx)).second)
            {
                // Weave it: a moody butcher died of thirst needing silk and
                // plant cloth while 2000 silk threads sat in the stockpile
                // (nothing ever ordered weaving).
                auto flag = ji->flags2.bits.plant ? material_flags::THREAD_PLANT : ji->flags2.bits.silk ? material_flags::SILK : material_flags::YARN;
                int32_t thread = 0, webs = 0;
                std::vector<df::item *> chest_thread;
                for (auto item : world->items.other[items_other_id::THREAD])
                {
                    auto & f = item->flags.bits;
                    if (f.forbid || f.in_job || f.dump || f.removed || f.trader || f.owned)
                        continue;
                    MaterialInfo mi(item);
                    if (!mi.material || !mi.material->flags.is_set(flag))
                        continue;
                    // A weave takes 15000 of thread: Sibrek's yarn weave
                    // waited on one 14985 llama wool scrap counted here as
                    // "1 thread available", so nobody ever wove it.
                    if (item->getTotalDimension() < 15000)
                        continue;
                    // Webs still hanging in the caverns count as THREAD but
                    // nobody weaves them until collected: Rakust's silk weave
                    // order sat two months on 662 uncollected webs.
                    if (f.spider_web)
                    {
                        if (Maps::canWalkBetween(u->pos, Items::getPosition(item)))
                            webs++;
                    }
                    // Thread in a chest (the hospital's supplies) is never
                    // woven: Avuz's silk weave order sat a month on "4 thread
                    // available", all four in hospital chests.
                    else if (auto hb = Items::getHolderBuilding(item))
                    {
                        if (hb->getType() == building_type::Box)
                            chest_thread.push_back(item);
                    }
                    else if (!f.foreign)
                        thread++;
                }
                // No loose thread: take enough out of the chests for the weave.
                int32_t want_pieces = std::max(1, (ji->quantity + 9999) / 10000);
                int32_t taken = 0;
                for (auto item : chest_thread)
                {
                    if (thread >= want_pieces)
                        break;
                    df::coord pos = Items::getPosition(item);
                    if (pos.isValid() && Items::moveToGround(item, pos))
                    {
                        item->flags.bits.foreign = false;
                        thread++;
                        taken++;
                    }
                }
                if (taken)
                    ai.debug(out, stl_sprintf("[MOOD] took %d thread out of a chest to weave %s for %s", taken, describe_job_item(ji).c_str(), who.c_str()));
                std::ostringstream why;
                df::manager_order_template tmpl;
                if (thread > 0)
                {
                    tmpl.job_type = job_type::WeaveCloth;
                    if (ji->flags2.bits.plant)
                        tmpl.material_category.bits.plant = 1;
                    else if (ji->flags2.bits.silk)
                        tmpl.material_category.bits.silk = 1;
                    else
                        tmpl.material_category.bits.yarn = 1;
                    // quantity is in dimension units: 30000 = three whole
                    // pieces, and one weave makes one piece.
                    int32_t pieces = std::max(1, (ji->quantity + 9999) / 10000);
                    ai.stocks.add_manager_order(out, tmpl, pieces, why);
                    ai.debug(out, "[MOOD] ordered " + describe_job_item(ji) + " woven for " + who + " (" + std::to_string(thread) + " thread available) " + why.str());
                    usable++;
                }
                else if (ji->flags2.bits.plant)
                {
                    tmpl.job_type = job_type::ProcessPlants; // pig tails etc. into thread
                    ai.stocks.add_manager_order(out, tmpl, 2, why);
                    ai.debug(out, "[MOOD] no plant thread for " + who + ": ordered plant processing " + why.str());
                    usable++;
                }
                else if (ji->flags2.bits.yarn)
                {
                    // No long yarn: shear the flock and spin it (the weave is
                    // ordered on the next pass, once thread exists).
                    tmpl.job_type = job_type::ShearCreature;
                    ai.stocks.add_manager_order(out, tmpl, 2, why);
                    df::manager_order_template spin;
                    spin.job_type = job_type::SpinThread;
                    std::ostringstream why2;
                    ai.stocks.add_manager_order(out, spin, 2, why2);
                    if (mood_warned.insert(who + "|yarnmsg|" + std::to_string(idx)).second)
                        ai.debug(out, "[MOOD] no yarn thread for " + who + ": ordered shearing and spinning " + why.str() + " " + why2.str());
                    mood_warned.erase(who + "|cloth|" + std::to_string(idx));
                }
                else if (ji->flags2.bits.silk)
                {
                    *standing_orders_auto_collect_webs = 1;
                    if (webs == 0)
                        no_silk_source = true;
                    if (mood_warned.insert(who + "|silkmsg|" + std::to_string(idx)).second)
                        ai.debug(out, "[MOOD] no silk for " + who + ": web collection turned on (" + std::to_string(webs) + " reachable webs to collect)");
                    // Check again next pass: once webs are collected into
                    // thread the weave order above must still be placed
                    // (Bomrek's mood waited on 245 webs with no silk weave
                    // ever ordered, because this key blocked the retry).
                    mood_warned.erase(who + "|cloth|" + std::to_string(idx));
                }
            }
            if (!usable && ji->item_type == item_type::CLOTH && (ji->flags2.bits.plant || ji->flags2.bits.silk || ji->flags2.bits.yarn) &&
                holder && (no_silk_source || mood_urgent(u, MOOD_CHEAT_THIRST)))
            {
                // Last resort: Monom needed silk cloth with no silk thread in
                // the fort and 545 webs, none reachable. Rather than lose the
                // dwarf, create one whole piece at the workshop (a cheat).
                auto flag = ji->flags2.bits.plant ? material_flags::THREAD_PLANT : ji->flags2.bits.silk ? material_flags::SILK : material_flags::YARN;
                df::item *src = nullptr;
                for (auto item : world->items.other[items_other_id::THREAD])
                {
                    MaterialInfo mi(item);
                    if (mi.material && mi.material->flags.is_set(flag))
                    {
                        src = item;
                        break;
                    }
                }
                // quantity is in dimension units (30000 = three whole pieces):
                // Urdim's weaver mood needed three, one would not do.
                int16_t cmt = src ? src->getMaterial() : -1;
                int32_t cmi = src ? src->getMaterialIndex() : -1;
                if (!src)
                {
                    // No thread of that kind in the fort at all (Zulban's
                    // woodcrafter mood needed yarn cloth with zero wool):
                    // fall back to a stock raw material carrying the flag.
                    const char *tok = ji->flags2.bits.plant ? "PLANT:GRASS_TAIL_PIG:THREAD" : ji->flags2.bits.silk ? "CREATURE:SPIDER_CAVE_GIANT:SILK" : "CREATURE:SHEEP:HAIR";
                    MaterialInfo fm;
                    if (fm.find(tok) && fm.material && fm.material->flags.is_set(flag))
                    {
                        cmt = fm.type;
                        cmi = fm.index;
                    }
                }
                int32_t pieces = std::max(1, (ji->quantity + 9999) / 10000);
                for (int32_t p = 0; cmt >= 0 && p < pieces; p++)
                {
                    std::vector<df::item *> made;
                    if (!Items::createItem(made, u, item_type::CLOTH, -1, cmt, cmi) || made.empty())
                        break;
                    df::item *c = made[0];
                    if (Items::moveToBuilding(c, holder, df::building_item_role_type::TEMP) &&
                        Job::attachJobItem(job, c, df::job_role_type::Reagent, int32_t(idx), -1))
                    {
                        ai.debug(out, stl_sprintf("[MOOD] CHEAT: nothing could supply %s for %s (thirst %d): created %s at the workshop",
                            describe_job_item(ji).c_str(), who.c_str(), u->counters2.thirst_timer, AI::describe_item(c).c_str()));
                        usable++;
                    }
                }
            }
            // Plant and yarn weaves idle the same way: Kel's yarn weave sat
            // unclaimed 40 days behind 8 other weaves while 4 weavers worked.
            if (!usable && ((ji->item_type == item_type::CLOTH && (ji->flags2.bits.silk || ji->flags2.bits.yarn || ji->flags2.bits.plant)) ||
                (ji->item_type == item_type::BLOCKS && (ji->mat_type == 0 || ji->mat_type == -1))))
            {
                // The supply jobs exist but sit idle behind every worker's
                // own queue (Bomrek's silk-and-blocks mood: 3 block cuts, a
                // web collection and 3 weaves all unclaimed at thirst 30000).
                // Jump them ahead of normal work.
                bool cloth = ji->item_type == item_type::CLOTH;
                for (auto l = world->jobs.list.next; l; l = l->next)
                {
                    df::job *sj = l->item;
                    if (!sj)
                        continue;
                    bool weave = sj->job_type == job_type::WeaveCloth &&
                        (ji->flags2.bits.silk ? sj->material_category.bits.silk :
                         ji->flags2.bits.yarn ? sj->material_category.bits.yarn : sj->material_category.bits.plant);
                    bool supply = ji->flags2.bits.silk ? sj->job_type == job_type::CollectWebs :
                        ji->flags2.bits.yarn ? (sj->job_type == job_type::SpinThread || sj->job_type == job_type::ShearCreature) :
                        sj->job_type == job_type::ProcessPlants;
                    if (!(cloth ? (weave || supply)
                             : (sj->job_type == job_type::ConstructBlocks && sj->mat_type == 0)))
                        continue;
                    sj->flags.bits.do_now = true;
                    // do_now alone is not enough: a workshop posts only its
                    // FIRST job, so Sibrek's plant weave sat second at the
                    // loom behind an unclaimed generic weave (thirst 28000)
                    // and was woven within a minute once moved to the front.
                    if (sj->flags.bits.working || Job::getWorker(sj))
                        continue;
                    if (auto sh = Job::getHolder(sj))
                    {
                        auto it = std::find(sh->jobs.begin(), sh->jobs.end(), sj);
                        if (it != sh->jobs.end() && it != sh->jobs.begin() &&
                            !(*sh->jobs.begin())->flags.bits.working && !Job::getWorker(*sh->jobs.begin()))
                        {
                            sh->jobs.erase(it);
                            sh->jobs.insert(sh->jobs.begin(), sj);
                            ai.debug(out, "[MOOD] moved " + AI::describe_job(sj) + " to the front of its workshop queue for " + who);
                        }
                    }
                }
            }
            if ((!usable || !reachable) && ji->item_type == item_type::WOOD)
            {
                // No free logs at all (Unib's glassmaker mood sat at thirst
                // 48000 needing one log in a fort with zero logs): fell trees.
                // Re-mark whenever no FellTree job is left: felled logs get
                // eaten by other jobs (charcoal, carpentry) before the moody
                // dwarf fetches one (Tobul's weaver mood: 57 trees felled,
                // 1 log left in a building, nothing marked, thirst 31000).
                bool felling = false;
                for (auto l = world->jobs.list.next; l && !felling; l = l->next)
                    felling = l->item && l->item->job_type == job_type::FellTree;
                bool first = mood_warned.insert(who + "|wood|" + std::to_string(idx)).second;
                if (!felling || first)
                {
                    std::ostringstream why;
                    df::coord tree = ai.stocks.cuttrees(out, 3, why);
                    if (first || !felling)
                        ai.debug(out, "[MOOD] no logs for " + who + ": marked trees for felling " + why.str());
                    // No tree left to fell and no log the dwarf can reach
                    // (Lor "Quakeclams"' crafter mood: 52 logs stuck in built
                    // walls and a murky pool, "marked 0 trees" every pass while
                    // thirst passed 30000 with every other item free): waiting
                    // for the 45000 cheat line only burns thirst. Carry the
                    // nearest free log to the workshop now.
                    if (!tree.isValid() && !felling && !reachable && holder)
                    {
                        df::coord wpos(holder->centerx, holder->centery, holder->z);
                        df::item *best = nullptr;
                        int32_t best_d = std::numeric_limits<int32_t>::max();
                        for (auto item : world->items.other[items_other_id::WOOD])
                        {
                            auto & f = item->flags.bits;
                            if (f.in_job || f.owned || f.trader || f.foreign || f.artifact || f.removed || f.forbid || f.dump ||
                                f.garbage_collect || f.on_fire || f.rotten || f.construction || f.spider_web || f.hidden || f.encased ||
                                f.in_inventory || f.in_building || !mood_item_matches(ji, item))
                            {
                                continue;
                            }
                            df::coord ipos = Items::getPosition(item);
                            if (!ipos.isValid())
                                continue;
                            int32_t d = std::abs(ipos.x - wpos.x) + std::abs(ipos.y - wpos.y) + 10 * std::abs(ipos.z - wpos.z);
                            if (d < best_d)
                            {
                                best_d = d;
                                best = item;
                            }
                        }
                        if (best && Items::moveToBuilding(best, holder, df::building_item_role_type::TEMP) &&
                            Job::attachJobItem(job, best, df::job_role_type::Reagent, int32_t(idx), -1))
                        {
                            ai.debug(out, stl_sprintf("[MOOD] CHEAT: no trees to fell and no reachable log for %s (thirst %d): moved unreachable %s to the workshop",
                                who.c_str(), u->counters2.thirst_timer, AI::describe_item(best).c_str()));
                            usable++;
                            reachable++;
                        }
                    }
                }
            }
            if (!usable && ji->item_type == item_type::ROUGH && ji->mat_type >= 3 && ji->mat_type <= 5 &&
                fort_has_sand() &&
                mood_warned.insert(who + "|rawglass|" + std::to_string(idx)).second)
            {
                // Raw glass (green/clear/crystal), not a gem: mining gem veins
                // never supplies it. Order it made at a glass furnace.
                std::ostringstream why;
                df::manager_order_template tmpl;
                tmpl.job_type = job_type::MakeRawGlass;
                tmpl.mat_type = ji->mat_type;
                tmpl.mat_index = -1;
                ai.stocks.add_manager_order(out, tmpl, std::max<int32_t>(1, ji->quantity), why);
                ai.debug(out, "[MOOD] no raw glass for " + who + ": ordered " + describe_job_item(ji) + " " + why.str());
            }
            bool rawglass_hopeless = false;
            if (!usable && ji->item_type == item_type::ROUGH && ji->mat_type >= 3 && ji->mat_type <= 5)
            {
                // Raw glass needs sand bags at a glass furnace. With no sand
                // in the fort the MakeRawGlass order can never run, so waiting
                // for the thirst cheat only starves the dwarf: Oddom
                // "Blockadegorge" (crafter mood) sat a month at hunger 57800
                // behind an unfillable green glass order. Cheat at once.
                rawglass_hopeless = !fort_has_sand();
            }
            if (!usable && holder && (mood_urgent(u, MOOD_CHEAT_THIRST) || rawglass_hopeless) &&
                (ji->item_type == item_type::ROUGH || ji->item_type == item_type::WOOD))
            {
                // Last resort (a cheat): create the raw glass / rough gem / log
                // at the workshop rather than let the dwarf die of thirst.
                // Rough gems too: Zon's woodcrafter mood waited 40 days for
                // two gems with no gem vein mined, nothing else could supply them.
                int16_t mt = ji->mat_type;
                int32_t mi = ji->mat_index;
                if (ji->item_type == item_type::ROUGH && !(ji->mat_type >= 3 && ji->mat_type <= 5) && mi < 0)
                {
                    mt = 0;
                    for (size_t i = 0; i < world->raws.inorganics.all.size(); i++)
                    {
                        auto raw = world->raws.inorganics.all[i];
                        if (raw->material.flags.is_set(material_flags::IS_GEM) &&
                            Job::isSuitableMaterial(ji, 0, int32_t(i), item_type::ROUGH))
                        {
                            mi = int32_t(i);
                            break;
                        }
                    }
                    if (mi < 0)
                        mt = -1;
                }
                else if (ji->item_type == item_type::ROUGH && ji->mat_type >= 3 && ji->mat_type <= 5)
                {
                    mi = -1;
                }
                if (ji->item_type == item_type::WOOD)
                {
                    for (auto plant : world->raws.plants.trees)
                    {
                        MaterialInfo wm;
                        if (wm.find("PLANT:" + plant->id + ":WOOD"))
                        {
                            mt = wm.type;
                            mi = wm.index;
                            break;
                        }
                    }
                }
                int32_t want = ji->item_type == item_type::ROUGH ? std::max<int32_t>(1, ji->quantity) : 1;
                for (int32_t n = 0; n < want && mt >= 0; n++)
                {
                    std::vector<df::item *> made;
                    if (!Items::createItem(made, u, ji->item_type, -1, mt, mi) || made.empty())
                        break;
                    df::item *c = made[0];
                    if (Items::moveToBuilding(c, holder, df::building_item_role_type::TEMP) &&
                        Job::attachJobItem(job, c, df::job_role_type::Reagent, int32_t(idx), -1))
                    {
                        ai.debug(out, stl_sprintf("[MOOD] CHEAT: nothing could supply %s for %s (thirst %d): created %s at the workshop",
                            describe_job_item(ji).c_str(), who.c_str(), u->counters2.thirst_timer, AI::describe_item(c).c_str()));
                        usable++;
                    }
                }
            }
            if (!usable && ji->item_type == item_type::REMAINS && holder && mood_urgent(u, MOOD_CHEAT_THIRST))
            {
                // Vermin remains only appear when cats or traps kill vermin,
                // nothing can be ordered (Dodok's macabre mood waited at
                // thirst 34000 with zero remains in the fort). Last resort, a
                // cheat: create one at the workshop, of the same race as any
                // remains already seen, else a rat or lizard.
                int32_t race = -1;
                for (auto item : world->items.other[items_other_id::REMAINS])
                {
                    race = item->getMaterial();
                    if (race >= 0)
                        break;
                }
                for (size_t r = 0; race < 0 && r < world->raws.creatures.all.size(); r++)
                {
                    auto & id = world->raws.creatures.all[r]->creature_id;
                    if (id == "RAT" || id == "LIZARD")
                        race = int32_t(r);
                }
                std::vector<df::item *> made;
                if (race >= 0 && Items::createItem(made, u, item_type::REMAINS, -1, int16_t(race), 0) && !made.empty())
                {
                    df::item *c = made[0];
                    if (Items::moveToBuilding(c, holder, df::building_item_role_type::TEMP) &&
                        Job::attachJobItem(job, c, df::job_role_type::Reagent, int32_t(idx), -1))
                    {
                        ai.debug(out, stl_sprintf("[MOOD] CHEAT: nothing could supply %s for %s (thirst %d): created %s at the workshop",
                            describe_job_item(ji).c_str(), who.c_str(), u->counters2.thirst_timer, AI::describe_item(c).c_str()));
                        usable++;
                    }
                }
            }
            if (!usable && ji->item_type == item_type::ROUGH && !(ji->mat_type >= 3 && ji->mat_type <= 5) && rough_retry(who + "|rough|" + std::to_string(idx)))
            {
                // No rough gem anywhere: mine one. Look for a gem vein tile
                // next to a walkable tile the dwarf can reach, near its level.
                // Bounded (z +-12, a few thousand tiles) so it can't stall DF.
                df::coord best;
                int32_t best_d = std::numeric_limits<int32_t>::max();
                int32_t checked = 0;
                std::set<df::coord> dig_jobs;
                for (auto l = world->jobs.list.next; l; l = l->next)
                {
                    if (l->item && l->item->job_type == job_type::Dig)
                        dig_jobs.insert(l->item->pos);
                }
                for (auto block : world->map.map_blocks)
                {
                    if (checked > 4000)
                        break;
                    if (std::abs(block->map_pos.z - u->pos.z) > 12)
                        continue;
                    for (auto ev : block->block_events)
                    {
                        auto min = virtual_cast<df::block_square_event_mineralst>(ev);
                        if (!min)
                            continue;
                        auto raw = df::inorganic_raw::find(min->inorganic_mat);
                        if (!raw || !raw->material.flags.is_set(material_flags::IS_GEM))
                            continue;
                        for (int16_t x = 0; x < 16; x++)
                        {
                            for (int16_t y = 0; y < 16; y++)
                            {
                                if (!min->getassignment(x, y))
                                    continue;
                                if (++checked > 4000)
                                    break;
                                df::coord t = block->map_pos + df::coord(x, y, 0);
                                df::tiletype *tt = Maps::getTileType(t);
                                if (!tt || ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) != tiletype_shape_basic::Wall)
                                    continue;
                                // Skip tiles already marked or already a Dig job:
                                // Criedpaint's mood needed 3 gems and every slot
                                // picked the same tile, so one gem was mined.
                                df::tile_designation *des = Maps::getTileDesignation(t);
                                if (!des || des->bits.dig != tile_dig_designation::No || dig_jobs.count(t))
                                    continue;
                                int32_t d = std::abs(t.x - u->pos.x) + std::abs(t.y - u->pos.y) + 4 * std::abs(t.z - u->pos.z);
                                if (d >= best_d)
                                    continue;
                                for (auto off : {df::coord(1, 0, 0), df::coord(-1, 0, 0), df::coord(0, 1, 0), df::coord(0, -1, 0)})
                                {
                                    df::coord n = t + off;
                                    if (Maps::isValidTilePos(n) && Maps::canWalkBetween(u->pos, n))
                                    {
                                        best = t;
                                        best_d = d;
                                        break;
                                    }
                                }
                            }
                        }
                    }
                }
                if (best.isValid())
                {
                    AI::dig_tile(best, tile_dig_designation::Default);
                    // Dig priority 1: at the default 4 the vein sat 10 game
                    // days unclaimed behind 119 other dig jobs while
                    // Mirroredreined's thirst climbed past 25000.
                    if (df::map_block *block = Maps::getTileBlock(best))
                    {
                        df::block_square_event_designation_priorityst *pri = nullptr;
                        for (auto e : block->block_events)
                        {
                            if ((pri = virtual_cast<df::block_square_event_designation_priorityst>(e)))
                                break;
                        }
                        if (!pri)
                        {
                            pri = df::allocate<df::block_square_event_designation_priorityst>();
                            for (int i = 0; i < 16; i++)
                                for (int j = 0; j < 16; j++)
                                    pri->priority[i][j] = 4000;
                            block->block_events.push_back(pri);
                        }
                        pri->priority[best.x & 0xf][best.y & 0xf] = 1000;
                        block->flags.bits.designated = 1;
                    }
                    rough_tile[who + "|rough|" + std::to_string(idx)] = best;
                    ai.debug(out, stl_sprintf("[MOOD] no rough gems for %s: mining a gem vein at (%d, %d, %d)", who.c_str(), best.x, best.y, best.z));
                    usable++;
                }
                else
                {
                    ai.debug(out, "[MOOD] no rough gems for " + who + " and no reachable gem vein near the fort");
                }
            }
            if (!usable && ji->item_type == item_type::BLOCKS && (ji->mat_type == 0 || ji->mat_type == -1) &&
                mood_warned.insert(who + "|blocks|" + std::to_string(idx)).second)
            {
                // Rock blocks: the fort's free blocks were all built into
                // walls, and nothing ever ordered more (a fey broker sat at
                // thirst 62000 waiting for 2 BLOCKS beside 1900 boulders).
                // Order blocks cut at a mason's from the commonest free
                // non-economic stone (economic stone never starts a job).
                bool have_mason = false;
                for (auto bld : world->buildings.other[buildings_other_id::WORKSHOP_MASON])
                {
                    if (bld->getBuildStage() == bld->getMaxBuildStage())
                        have_mason = true;
                }
                if (!have_mason && mood_warned.insert(who + "|mason").second)
                {
                    if (df::building *bld = place_workshop_near(u->pos, workshop_type::Masons))
                        ai.debug(out, stl_sprintf("[MOOD] no Mason's workshop for %s's blocks: placed one (building %d)", who.c_str(), bld->id));
                }
                // Only boulders the moody dwarf can walk to: a pass that picked
                // microcline sitting on an unreachable ledge just cancelled.
                std::map<int32_t, int32_t> stone, econ;
                for (auto i : world->items.other[items_other_id::BOULDER])
                {
                    auto & f = i->flags.bits;
                    if (i->getMaterial() != 0 || f.forbid || f.in_job || f.trader || f.dump || f.garbage_collect ||
                        f.construction || f.in_building || f.owned || f.removed)
                        continue;
                    int32_t mi = i->getMaterialIndex();
                    if (ji->mat_index >= 0 && mi != ji->mat_index)
                        continue;
                    if (mi < 0 || size_t(mi) >= plotinfo->economic_stone.size())
                        continue;
                    if (!mood_block_stone(mi))
                        continue;
                    df::coord ipos = Items::getPosition(i);
                    if (!ipos.isValid() || !Maps::canWalkBetween(u->pos, ipos))
                        continue;
                    if (plotinfo->economic_stone[mi])
                        econ[mi]++;
                    else
                        stone[mi]++;
                }
                int32_t best = -1, best_n = 0;
                for (auto & kv : stone)
                {
                    if (kv.second > best_n)
                    {
                        best = kv.first;
                        best_n = kv.second;
                    }
                }
                if (best < 0)
                {
                    // Every reachable boulder is flagged economic (Ral Athamlogem
                    // had only ore, coal, gypsum and kaolinite loose, so every
                    // mason job cancelled). Free the commonest stone that is not
                    // an ore, flux, fuel or plaster.
                    for (auto & kv : econ)
                    {
                        auto raw = df::inorganic_raw::find(kv.first);
                        if (!raw || !raw->metal_ore.mat_index.empty())
                            continue;
                        bool keep = false;
                        for (auto rc : raw->material.reaction_class)
                        {
                            if (rc && (*rc == "FLUX" || *rc == "COAL" || *rc == "GYPSUM"))
                                keep = true;
                        }
                        // a stone some reaction names as its reagent is a
                        // feedstock, not masonry: lignite and bituminous coal
                        // carry no COAL class (only CAN_GLAZE), their coke
                        // reactions name them by material, and freeing lignite
                        // for a carpenter's blocks turned fuel into blocks and
                        // left a lignite block order cancelling "Needs lignite"
                        // (Sculpturebells 117-10-09, Astesh Walldriven)
                        for (auto r : world->raws.reactions.reactions)
                        {
                            for (auto rr : r->reagents)
                            {
                                auto rri = virtual_cast<df::reaction_reagent_itemst>(rr);
                                if (rri && rri->mat_type == 0 && rri->mat_index == kv.first)
                                    keep = true;
                            }
                            if (keep)
                                break;
                        }
                        if (keep || raw->material.flags.is_set(material_flags::IS_METAL))
                            continue;
                        if (kv.second > best_n)
                        {
                            best = kv.first;
                            best_n = kv.second;
                        }
                    }
                    if (best >= 0)
                    {
                        plotinfo->economic_stone[best] = 0;
                        ai.debug(out, stl_sprintf("[MOOD] %s needs rock blocks and all reachable stone is economic: freed %s (%d boulders)", who.c_str(), MaterialInfo(0, best).toString().c_str(), best_n));
                    }
                    else if ((best = mood_surplus_econ_stone(econ)) >= 0)
                    {
                        ai.debug(out, stl_sprintf("[MOOD] %s needs rock blocks and no stone may be freed: pinning the blocks to economic %s (%d boulders, flag kept)", who.c_str(), MaterialInfo(0, best).toString().c_str(), econ[best]));
                    }
                }
                bool pending = false;
                for (auto mo : world->manager_orders.all)
                {
                    if (mo->job_type == job_type::ConstructBlocks && mo->amount_left > 0 && mo->mat_index >= 0)
                        pending = true;
                }
                if (best >= 0 && !pending)
                {
                    df::manager_order_template tmpl;
                    tmpl.job_type = job_type::ConstructBlocks;
                    tmpl.mat_type = 0;
                    tmpl.mat_index = best;
                    std::ostringstream why;
                    // one boulder gives four blocks
                    ai.stocks.add_manager_order(out, tmpl, (ji->quantity + 3) / 4 + 1, why);
                    ai.debug(out, stl_sprintf("[MOOD] %s needs rock blocks: ordered %s blocks cut ", who.c_str(), MaterialInfo(0, best).toString().c_str()) + why.str());
                }
                else if (best < 0)
                {
                    ai.debug(out, "[MOOD] " + who + " needs rock blocks and no free non-economic boulder exists");
                }
                if (best >= 0 || pending)
                    usable++;
            }
            if (!usable && ji->item_type == item_type::BLOCKS && (ji->mat_type == 0 || ji->mat_type == -1) &&
                mood_warned.count(who + "|blocks|" + std::to_string(idx)))
            {
                // Every pass after the order went in: the order's jobs can sit
                // at the back of masons' queues behind slabs, coffins and
                // chests nobody works (Udib waited three weeks at hunger 54000
                // with three unworked ConstructBlocks jobs). Move them to the
                // front; masons took them within two minutes.
                int moved = 0;
                for (auto jl = world->jobs.list.next; jl; jl = jl->next)
                {
                    df::job *bj = jl->item;
                    if (!bj || bj->job_type != job_type::ConstructBlocks || Job::getWorker(bj))
                        continue;
                    bj->flags.bits.do_now = 1;
                    bj->flags.bits.suspend = 0;
                    df::building *ws = Job::getHolder(bj);
                    if (!ws || ws->jobs.empty() || ws->jobs[0] == bj)
                        continue;
                    auto it = std::find(ws->jobs.begin(), ws->jobs.end(), bj);
                    if (it == ws->jobs.end())
                        continue;
                    ws->jobs.erase(it);
                    ws->jobs.insert(ws->jobs.begin(), bj);
                    moved++;
                }
                if (moved)
                    ai.debug(out, stl_sprintf("[MOOD] %s needs rock blocks: moved %d ConstructBlocks job(s) to the front of their mason's queue", who.c_str(), moved));
                // No ConstructBlocks job at all: the manager order is stuck
                // unvalidated (Litast waited a month at thirst 35000 behind
                // a 2-block order while 127 of 133 orders sat unvalidated).
                // Put the job straight into the nearest mason's workshop the
                // dwarf can walk to, from the commonest free non-economic stone.
                bool any_job = false;
                for (auto jl = world->jobs.list.next; jl; jl = jl->next)
                {
                    if (jl->item && jl->item->job_type == job_type::ConstructBlocks)
                        any_job = true;
                }
                if (!any_job)
                {
                    df::building *ws = nullptr;
                    int32_t ws_d = std::numeric_limits<int32_t>::max();
                    for (auto bld : world->buildings.other[buildings_other_id::WORKSHOP_MASON])
                    {
                        if (bld->getBuildStage() != bld->getMaxBuildStage() || bld->jobs.size() >= 10)
                            continue;
                        df::coord c(bld->centerx, bld->centery, bld->z);
                        if (!Maps::canWalkBetween(u->pos, c))
                            continue;
                        int32_t d = std::abs(c.x - u->pos.x) + std::abs(c.y - u->pos.y) + 4 * std::abs(c.z - u->pos.z);
                        if (d < ws_d)
                        {
                            ws = bld;
                            ws_d = d;
                        }
                    }
                    std::map<int32_t, int32_t> stone, econ_stone;
                    for (auto i : world->items.other[items_other_id::BOULDER])
                    {
                        auto & f = i->flags.bits;
                        if (i->getMaterial() != 0 || f.forbid || f.in_job || f.trader || f.dump || f.garbage_collect ||
                            f.construction || f.in_building || f.owned || f.removed)
                            continue;
                        int32_t mi = i->getMaterialIndex();
                        if (ji->mat_index >= 0 && mi != ji->mat_index)
                            continue;
                        if (mi < 0 || size_t(mi) >= plotinfo->economic_stone.size())
                            continue;
                        bool is_econ = plotinfo->economic_stone[mi] != 0;
                        // soil boulders (sandy clay) can't be cut into blocks:
                        // the job vanished at once and was re-placed every
                        // pass while Kikrost "Dunesmirror" reached thirst 46000
                        if (!mood_block_stone(mi))
                            continue;
                        // only stone the mason can fetch: an unreachable
                        // claystone boulder got this job placed and cancelled
                        // "Needs claystone" 15 times in 3 game days
                        // (Sculpturebells 117-10-10..13)
                        df::coord ipos = Items::getPosition(i);
                        if (!ipos.isValid() || !ws || !Maps::canWalkBetween(df::coord(ws->centerx, ws->centery, ws->z), ipos))
                            continue;
                        if (is_econ)
                            econ_stone[mi]++;
                        else
                            stone[mi]++;
                    }
                    int32_t best = -1, best_n = 0;
                    for (auto & kv : stone)
                    {
                        if (kv.second > best_n)
                        {
                            best = kv.first;
                            best_n = kv.second;
                        }
                    }
                    if (best < 0)
                        best = mood_surplus_econ_stone(econ_stone);
                    if (ws && best >= 0)
                    {
                        auto ref = df::allocate<df::general_ref_building_holderst>();
                        ref->building_id = ws->id;
                        auto bj = df::allocate<df::job>();
                        bj->job_type = job_type::ConstructBlocks;
                        bj->mat_type = 0;
                        bj->mat_index = best;
                        bj->pos = df::coord(ws->centerx, ws->centery, ws->z);
                        bj->flags.bits.do_now = 1;
                        auto bji = df::allocate<df::job_item>();
                        bji->item_type = item_type::BOULDER;
                        bji->item_subtype = -1;
                        bji->mat_type = 0;
                        bji->mat_index = best;
                        bji->quantity = 1;
                        bji->vector_id = job_item_vector_id::BOULDER;
                        bji->flags3.bits.hard = 1;
                        bj->job_items.elements.push_back(bji);
                        bj->general_refs.push_back(ref);
                        ws->jobs.insert(ws->jobs.begin(), bj);
                        Job::linkIntoWorld(bj);
                        ai.debug(out, stl_sprintf("[MOOD] %s needs rock blocks and no ConstructBlocks job exists (order stuck): put a %s blocks job in mason's workshop %d",
                            who.c_str(), MaterialInfo(0, best).toString().c_str(), ws->id));
                    }
                }
            }
            if (!usable && ji->item_type == item_type::BLOCKS && (ji->mat_type == 0 || ji->mat_type == -1) &&
                holder && mood_urgent(u, MOOD_CHEAT_THIRST))
            {
                // Last resort: the mason's order never turned into a job and
                // the mood is running out. Create rock blocks from a free
                // boulder's stone at the workshop (a cheat).
                df::item *src = nullptr;
                for (auto i : world->items.other[items_other_id::BOULDER])
                {
                    auto & f = i->flags.bits;
                    if (i->getMaterial() == 0 && !f.forbid && !f.in_job && !f.trader && !f.construction && !f.in_building && !f.removed &&
                        (ji->mat_index < 0 || i->getMaterialIndex() == ji->mat_index) && mood_block_stone(i->getMaterialIndex()))
                    {
                        src = i;
                        break;
                    }
                }
                std::vector<df::item *> made;
                if (src && Items::createItem(made, u, item_type::BLOCKS, -1, 0, src->getMaterialIndex()) && !made.empty())
                {
                    df::item *c = made[0];
                    if (Items::moveToBuilding(c, holder, df::building_item_role_type::TEMP) &&
                        Job::attachJobItem(job, c, df::job_role_type::Reagent, int32_t(idx), -1))
                    {
                        ai.debug(out, stl_sprintf("[MOOD] CHEAT: no rock blocks reached %s in time (thirst %d, mood timeout %d): created %s at the workshop",
                            who.c_str(), u->counters2.thirst_timer, u->job.mood_timeout, AI::describe_item(c).c_str()));
                        usable++;
                    }
                }
            }
            if (!usable && ji->item_type == item_type::SMALLGEM && holder && mood_urgent(u, MOOD_CHEAT_THIRST))
            {
                // Last resort: Iteb's mason mood logged "queued gem cutting"
                // for eight game days beside 284 rough gems and an idle gem
                // cutter, and reached thirst 44000 with no cut gem. Create
                // one from the commonest free rough gem's stone (a cheat).
                std::map<int32_t, int32_t> gems;
                for (auto i : world->items.other[items_other_id::ROUGH])
                {
                    auto & f = i->flags.bits;
                    if (i->getMaterial() != 0 || f.forbid || f.trader || f.removed || f.artifact)
                        continue;
                    if (ji->mat_type == 0 && ji->mat_index >= 0 && i->getMaterialIndex() != ji->mat_index)
                        continue;
                    gems[i->getMaterialIndex()]++;
                }
                int32_t best = ji->mat_type == 0 ? ji->mat_index : -1, best_n = 0;
                for (auto & kv : gems)
                {
                    if (kv.second > best_n)
                    {
                        best = kv.first;
                        best_n = kv.second;
                    }
                }
                MaterialInfo gm;
                if (best < 0 && gm.find("INORGANIC:CITRINE"))
                    best = gm.index;
                std::vector<df::item *> made;
                if (best >= 0 && Items::createItem(made, u, item_type::SMALLGEM, -1, 0, best) && !made.empty())
                {
                    df::item *c = made[0];
                    if (Items::moveToBuilding(c, holder, df::building_item_role_type::TEMP) &&
                        Job::attachJobItem(job, c, df::job_role_type::Reagent, int32_t(idx), -1))
                    {
                        ai.debug(out, stl_sprintf("[MOOD] CHEAT: no cut gem reached %s in time (thirst %d): created %s at the workshop",
                            who.c_str(), u->counters2.thirst_timer, AI::describe_item(c).c_str()));
                        usable++;
                    }
                }
            }
            if (!usable && ji->item_type == item_type::SMALLGEM)
            {
                // cut one from the rough gems the miners bring up; that needs
                // a Jeweler's workshop, which the plan may not have built yet
                // (a fey carpenter died of thirst next to 150 rough gems)
                bool have_jeweler = false;
                for (auto bld : world->buildings.other[buildings_other_id::WORKSHOP_JEWELER])
                {
                    if (bld->getBuildStage() == bld->getMaxBuildStage())
                        have_jeweler = true;
                }
                if (!have_jeweler && mood_warned.insert(who + "|jeweler").second)
                {
                    if (df::building *bld = place_workshop_near(u->pos, workshop_type::Jewelers))
                        ai.debug(out, stl_sprintf("[MOOD] no Jeweler's workshop for %s's gem: placed one (building %d)", who.c_str(), bld->id));
                }
                std::ostringstream why;
                ai.stocks.queue_use_gems(out, 1, why);
                ai.debug(out, "[MOOD] queued gem cutting for " + who + (why.str().empty() ? std::string() : " (" + why.str() + ")"));
                usable++;
                // The CutGems order can sit unvalidated for days behind a
                // manager backlog (Fikod's mood logged "already a manager
                // order to cut gems" for four game days at thirst 33000 while
                // 141 of 147 orders sat unvalidated). With no CutGems job in
                // the world, put one straight into the nearest reachable
                // Jeweler's workshop, from the commonest free rough gem.
                bool any_cut = false;
                for (auto jl = world->jobs.list.next; jl; jl = jl->next)
                {
                    if (jl->item && jl->item->job_type == job_type::CutGems)
                        any_cut = true;
                }
                if (!any_cut)
                {
                    df::building *ws = nullptr;
                    int32_t ws_d = std::numeric_limits<int32_t>::max();
                    for (auto bld : world->buildings.other[buildings_other_id::WORKSHOP_JEWELER])
                    {
                        if (bld->getBuildStage() != bld->getMaxBuildStage() || bld->jobs.size() >= 10)
                            continue;
                        df::coord c(bld->centerx, bld->centery, bld->z);
                        if (!Maps::canWalkBetween(u->pos, c))
                            continue;
                        int32_t d = std::abs(c.x - u->pos.x) + std::abs(c.y - u->pos.y) + 4 * std::abs(c.z - u->pos.z);
                        if (d < ws_d)
                        {
                            ws = bld;
                            ws_d = d;
                        }
                    }
                    std::map<int32_t, int32_t> gems;
                    for (auto i : world->items.other[items_other_id::ROUGH])
                    {
                        auto & f = i->flags.bits;
                        if (i->getMaterial() != 0 || f.forbid || f.in_job || f.trader || f.dump || f.garbage_collect ||
                            f.construction || f.in_building || f.owned || f.removed || f.artifact)
                            continue;
                        if (ji->mat_type == 0 && ji->mat_index >= 0 && i->getMaterialIndex() != ji->mat_index)
                            continue;
                        gems[i->getMaterialIndex()]++;
                    }
                    int32_t best = -1, best_n = 0;
                    for (auto & kv : gems)
                    {
                        if (kv.second > best_n)
                        {
                            best = kv.first;
                            best_n = kv.second;
                        }
                    }
                    if (ws && best >= 0)
                    {
                        auto ref = df::allocate<df::general_ref_building_holderst>();
                        ref->building_id = ws->id;
                        auto gj = df::allocate<df::job>();
                        gj->job_type = job_type::CutGems;
                        gj->mat_type = 0;
                        gj->mat_index = best;
                        gj->pos = df::coord(ws->centerx, ws->centery, ws->z);
                        gj->flags.bits.do_now = 1;
                        auto gji = df::allocate<df::job_item>();
                        gji->item_type = item_type::ROUGH;
                        gji->item_subtype = -1;
                        gji->mat_type = 0;
                        gji->mat_index = best;
                        gji->quantity = 1;
                        gji->vector_id = job_item_vector_id::ROUGH;
                        gj->job_items.elements.push_back(gji);
                        gj->general_refs.push_back(ref);
                        ws->jobs.insert(ws->jobs.begin(), gj);
                        Job::linkIntoWorld(gj);
                        ai.debug(out, stl_sprintf("[MOOD] %s needs a cut gem and no CutGems job exists (order stuck): put a cut %s job in jeweler's workshop %d",
                            who.c_str(), MaterialInfo(0, best).toString().c_str(), ws->id));
                    }
                }
            }
            if (!usable && ji->item_type == item_type::BAR && ji->mat_type == 0 && ji->mat_index >= 0 &&
                !(holder && mood_urgent(u, MOOD_CHEAT_THIRST)) &&
                !mood_warned.insert(who + "|barmat|" + std::to_string(idx)).second &&
                metal_bar_coming(ji->mat_index))
            {
                // (once urgent, skip this so the cheat below can run: Onul's
                // lead mood found no galena or alloy, yet this key marked the
                // bar usable on every later pass and the mood timer ran down)
                // already ordered the specific metal: don't fall through to the
                // generic any-ore order (wrong metal, and it ran before stocks
                // had counted and crashed DF)
                usable++;
            }
            else if (!usable && ji->item_type == item_type::BAR && ji->mat_type == 0 && ji->mat_index >= 0)
            {
                // The mood wants one SPECIFIC metal (a metalcrafter asked for
                // silver while the smelters only ran magnetite, and the generic
                // ore order below bails out whenever any SmeltOre order exists).
                // Smelt an ore that yields that metal, best yield first.
                int32_t metal = ji->mat_index;
                int32_t best_ore = -1, best_prob = 0, free_boulders = 0;
                std::map<int32_t, int32_t> ore_count;
                for (auto i : world->items.other[items_other_id::BOULDER])
                {
                    if (i->getMaterial() != 0 || i->flags.bits.forbid || i->flags.bits.in_job || i->flags.bits.trader ||
                        i->flags.bits.dump || i->flags.bits.garbage_collect || i->flags.bits.construction || i->flags.bits.in_building)
                        continue;
                    auto inorg = df::inorganic_raw::find(i->getMaterialIndex());
                    if (!inorg)
                        continue;
                    for (size_t k = 0; k < inorg->metal_ore.mat_index.size(); k++)
                    {
                        if (inorg->metal_ore.mat_index[k] != metal)
                            continue;
                        int32_t prob = k < inorg->metal_ore.probability.size() ? inorg->metal_ore.probability[k] : 100;
                        ore_count[i->getMaterialIndex()]++;
                        if (prob > best_prob)
                        {
                            best_prob = prob;
                            best_ore = i->getMaterialIndex();
                        }
                    }
                }
                if (best_ore >= 0)
                {
                    free_boulders = ore_count[best_ore];
                    bool pending = false;
                    for (auto mo : world->manager_orders.all)
                    {
                        if (mo->job_type == job_type::SmeltOre && mo->mat_type == 0 && mo->mat_index == best_ore && mo->amount_left > 0)
                            pending = true;
                    }
                    if (!pending)
                    {
                        // each smelt gives the metal with probability prob%
                        int32_t want = (ji->quantity * 100 + best_prob - 1) / std::max<int32_t>(best_prob, 1) + 2;
                        want = std::min(std::min(want, free_boulders), int32_t(30));
                        df::manager_order_template tmpl;
                        tmpl.job_type = job_type::SmeltOre;
                        tmpl.mat_type = 0;
                        tmpl.mat_index = best_ore;
                        std::ostringstream why;
                        ai.stocks.add_manager_order(out, tmpl, want, why);
                        ai.debug(out, stl_sprintf("[MOOD] %s needs %s bars: ordered %d %s smelted (%d%% yield) ", who.c_str(),
                            MaterialInfo(0, metal).toString().c_str(), want, MaterialInfo(0, best_ore).toString().c_str(), best_prob) + why.str());
                    }
                    // once urgent, leave the slot open so the bar cheat below runs
                    if (!(holder && mood_urgent(u, MOOD_CHEAT_THIRST)))
                        usable++;
                }
                else
                {
                    // No ore yields it: an alloy (a fey armorsmith wanted
                    // bronze, the fort had neither copper nor tin bars and
                    // reached thirst 65000). Queue the alloy reaction at the
                    // smelter and smelt ore for each missing ingredient metal.
                    auto smelt_for = [&](int32_t m, int32_t bars) -> bool
                    {
                        int32_t ore = -1, prob = 0, n = 0;
                        std::map<int32_t, int32_t> cnt;
                        for (auto i : world->items.other[items_other_id::BOULDER])
                        {
                            auto & f = i->flags.bits;
                            if (i->getMaterial() != 0 || f.forbid || f.in_job || f.trader || f.dump || f.garbage_collect || f.construction || f.in_building)
                                continue;
                            auto inorg = df::inorganic_raw::find(i->getMaterialIndex());
                            if (!inorg)
                                continue;
                            for (size_t k = 0; k < inorg->metal_ore.mat_index.size(); k++)
                            {
                                if (inorg->metal_ore.mat_index[k] != m)
                                    continue;
                                int32_t pr = k < inorg->metal_ore.probability.size() ? inorg->metal_ore.probability[k] : 100;
                                cnt[i->getMaterialIndex()]++;
                                if (pr > prob)
                                {
                                    prob = pr;
                                    ore = i->getMaterialIndex();
                                }
                            }
                        }
                        if (ore < 0)
                            return false;
                        n = cnt[ore];
                        for (auto mo : world->manager_orders.all)
                        {
                            if (mo->job_type == job_type::SmeltOre && mo->mat_type == 0 && mo->mat_index == ore && mo->amount_left > 0)
                                return true;
                        }
                        int32_t want = std::min(std::min((bars * 100 + prob - 1) / std::max<int32_t>(prob, 1) + 1, n), int32_t(30));
                        df::manager_order_template tmpl;
                        tmpl.job_type = job_type::SmeltOre;
                        tmpl.mat_type = 0;
                        tmpl.mat_index = ore;
                        std::ostringstream why;
                        ai.stocks.add_manager_order(out, tmpl, want, why);
                        ai.debug(out, stl_sprintf("[MOOD] %s's alloy needs %s: ordered %d %s smelted ", who.c_str(),
                            MaterialInfo(0, m).toString().c_str(), want, MaterialInfo(0, ore).toString().c_str()) + why.str());
                        return true;
                    };
                    bool alloy = false;
                    for (auto r : world->raws.reactions.reactions)
                    {
                        bool makes = false;
                        for (auto rp : r->products)
                        {
                            auto rpi = virtual_cast<df::reaction_product_itemst>(rp);
                            if (rpi && rpi->item_type == item_type::BAR && rpi->mat_type == 0 && rpi->mat_index == metal)
                                makes = true;
                        }
                        if (!makes)
                            continue;
                        bool ok = true;
                        std::vector<std::pair<int32_t, int32_t>> need;
                        for (auto rr : r->reagents)
                        {
                            auto rri = virtual_cast<df::reaction_reagent_itemst>(rr);
                            if (!rri || rri->item_type != item_type::BAR || rri->mat_type != 0 || rri->mat_index < 0)
                            {
                                // fuel/flux reagents (coal, boulders) are left to the smelter
                                if (rri && rri->item_type == item_type::BAR && rri->mat_type != 0)
                                    continue;
                                ok = false;
                                break;
                            }
                            int32_t have = 0;
                            for (auto i : world->items.other[items_other_id::BAR])
                            {
                                auto & f = i->flags.bits;
                                if (i->getMaterial() == 0 && i->getMaterialIndex() == rri->mat_index &&
                                    !(f.forbid || f.in_job || f.trader || f.dump || f.garbage_collect || f.construction || f.in_building || f.owned))
                                    have += virtual_cast<df::item_barst>(i)->dimension;
                            }
                            if (have < rri->quantity)
                                need.push_back(std::make_pair(rri->mat_index, (rri->quantity - have + 149) / 150));
                        }
                        if (!ok)
                            continue;
                        bool reachable = true;
                        for (auto & nb : need)
                        {
                            if (!smelt_for(nb.first, nb.second))
                                reachable = false;
                        }
                        if (!reachable)
                            continue;
                        bool pending = false;
                        for (auto mo : world->manager_orders.all)
                        {
                            if (mo->job_type == job_type::CustomReaction && mo->reaction_name == r->code && mo->amount_left > 0)
                                pending = true;
                        }
                        if (!pending)
                        {
                            df::manager_order_template tmpl;
                            tmpl.job_type = job_type::CustomReaction;
                            tmpl.reaction_name = r->code;
                            tmpl.item_type = item_type::NONE;
                            tmpl.item_subtype = -1;
                            tmpl.mat_type = -1;
                            tmpl.mat_index = -1;
                            std::ostringstream why;
                            ai.stocks.add_manager_order(out, tmpl, 1, why);
                            ai.debug(out, "[MOOD] " + who + " needs " + MaterialInfo(0, metal).toString() + " bars: ordered alloy reaction " + r->code + " " + why.str());
                        }
                        alloy = true;
                        break;
                    }
                    if (alloy)
                        usable++;
                    else
                        ai.debug(out, "[MOOD] " + who + " needs " + MaterialInfo(0, metal).toString() + " bars and no free ore or alloy ingredients yield it");
                }
            }
            if (!usable && ji->item_type == item_type::BAR && (ji->mat_type == 0 || ji->mat_type == -1))
            {
                // Smelting needs a smelter and fuel. Urdim "Helmslabors"' weaponsmith
                // mood wanted 3 metal bars in a fort with 72 ore boulders and 196
                // logs but no furnace of any kind: the ore order ("making coal
                // instead") could never run and the mood starved toward the cheat.
                // Place a smelter, and a wood furnace for charcoal when there is
                // no magma smelter. Count unfinished furnaces too (one per kind).
                bool have_smelter = false, have_wood = false, have_magma = false;
                for (auto b : world->buildings.other[buildings_other_id::FURNACE_ANY])
                {
                    auto f = virtual_cast<df::building_furnacest>(b);
                    if (!f)
                        continue;
                    if (f->type == furnace_type::Smelter)
                        have_smelter = true;
                    else if (f->type == furnace_type::MagmaSmelter)
                        have_smelter = have_magma = true;
                    else if (f->type == furnace_type::WoodFurnace)
                        have_wood = true;
                }
                if (!have_smelter)
                {
                    if (df::building *bld = place_furnace_near(u->pos, furnace_type::Smelter))
                        ai.debug(out, stl_sprintf("[MOOD] %s needs metal bars and the fort has no smelter; placed one at (%d, %d, %d)", who.c_str(), bld->centerx, bld->centery, bld->z));
                    else if (mood_warned.insert(who + "|smelter").second)
                        ai.debug(out, "[MOOD] " + who + " needs metal bars and the fort has no smelter, and there is no free floor or building material for one");
                }
                if (!have_wood && !have_magma)
                {
                    if (df::building *bld = place_furnace_near(u->pos, furnace_type::WoodFurnace))
                        ai.debug(out, stl_sprintf("[MOOD] %s needs metal bars and the fort has no wood furnace for charcoal; placed one at (%d, %d, %d)", who.c_str(), bld->centerx, bld->centery, bld->z));
                    else if (mood_warned.insert(who + "|woodfurnace").second)
                        ai.debug(out, "[MOOD] " + who + " needs metal bars and the fort has no wood furnace, and there is no free floor or building material for one");
                }
            }
            if (!usable && ji->item_type == item_type::BAR && !(ji->mat_type == 0 && ji->mat_index >= 0) &&
                mood_warned.insert(who + "|bar|" + std::to_string(idx)).second)
            {
                // (only when any metal will do: generic ore can't give a
                // specific metal and counted the slot as handled)
                // No metal bar: smelt some ore (the moody dwarf takes any metal
                // unless the mood asks for a specific one)
                std::ostringstream why;
                ai.stocks.queue_use_metal_ore(out, 2, why);
                ai.debug(out, "[MOOD] no metal bars for " + who + ": queued ore smelting (" + why.str() + ")");
                if (why.str().find("could not") == std::string::npos && why.str().find("not enough") == std::string::npos)
                    usable++;
            }
            if (!usable && ji->item_type == item_type::BAR && (ji->mat_type == 0 || ji->mat_type == -1) &&
                holder && mood_urgent(u, MOOD_CHEAT_THIRST))
            {
                // Last resort (a cheat): Dishmab's mason mood sat at thirst
                // 40000+ needing any metal bar in a fort with zero bars, 364
                // ores, but no fuel (4 logs, charcoal and 48 tree fellings
                // unclaimed), so smelting never started. Create one bar of
                // the asked metal (copper when any metal will do).
                bool done = false;
                for (auto l = job->items.begin(); l != job->items.end(); l++)
                    if ((*l)->job_item_idx == int32_t(idx))
                        done = true;
                int32_t mi = ji->mat_index;
                if (mi < 0)
                {
                    MaterialInfo cm;
                    if (cm.find("INORGANIC:COPPER"))
                        mi = cm.index;
                }
                int32_t want = std::min<int32_t>(5, std::max<int32_t>(1, ji->quantity >= 150 ? (ji->quantity + 149) / 150 : ji->quantity));
                for (int32_t n = 0; !done && mi >= 0 && n < want; n++)
                {
                    std::vector<df::item *> made;
                    if (!Items::createItem(made, u, item_type::BAR, -1, 0, mi) || made.empty())
                        break;
                    df::item *c = made[0];
                    if (Items::moveToBuilding(c, holder, df::building_item_role_type::TEMP) &&
                        Job::attachJobItem(job, c, df::job_role_type::Reagent, int32_t(idx), -1))
                    {
                        ai.debug(out, stl_sprintf("[MOOD] CHEAT: nothing could supply %s for %s (thirst %d): created %s at the workshop",
                            describe_job_item(ji).c_str(), who.c_str(), u->counters2.thirst_timer, AI::describe_item(c).c_str()));
                        usable++;
                    }
                }
            }
            if (!usable && ji->item_type == item_type::SKIN_TANNED && mood_warned.insert(who + "|leather|" + std::to_string(idx)).second)
            {
                // No leather: nothing in df-ai ever tanned hides, so a moody
                // scholar starved waiting for SKIN_TANNED next to 5 yaks.
                // Slaughter one animal (most numerous species, keep at least
                // one of each, never pets), make sure a Tanner's exists, and
                // order the hide tanned.
                // A mood can want several hides (Litast's crafter mood wanted
                // two): count the job's unfilled leather slots so the tanning
                // order and the slaughter cover all of them, not just one.
                int32_t need_hides = 0;
                for (size_t k = 0; k < job->job_items.elements.size(); k++)
                {
                    if (job->job_items.elements[k]->item_type != item_type::SKIN_TANNED)
                        continue;
                    bool attached = false;
                    for (auto ref : job->items)
                        if (ref->job_item_idx == int32_t(k))
                            attached = true;
                    if (!attached)
                        need_hides += std::max(1, int32_t(job->job_items.elements[k]->quantity));
                }
                need_hides = std::max(1, need_hides);
                bool pending = false;
                int32_t pending_count = 0;
                std::map<int32_t, std::vector<df::unit *>> herd;
                for (auto a : world->units.active)
                {
                    // units.active keeps slaughtered/dead animals (flags1.inactive)
                    // with the slaughter flag still set: 32 such carcasses read as
                    // "slaughter pending" and no new animal was ever marked.
                    if (!Units::isActive(a) || !Units::isAlive(a) || !Units::isTame(a) || !Units::isOwnCiv(a) || Units::isCitizen(a))
                        continue;
                    if (a->flags2.bits.slaughter)
                    {
                        pending = true;
                        pending_count++;
                        continue;
                    }
                    if (Units::isPet(a) || !Units::isAdult(a) || Units::isMarkedForWarTraining(a) || Units::isMarkedForHuntTraining(a))
                        continue;
                    herd[a->race].push_back(a);
                }
                df::unit *pick = nullptr;
                while (pending_count < need_hides)
                {
                    df::unit *p = nullptr;
                    size_t best = 1; // never the last of a species
                    std::vector<df::unit *> *from = nullptr;
                    for (auto & h : herd)
                    {
                        if (h.second.size() > best)
                        {
                            best = h.second.size();
                            p = h.second.back();
                            from = &h.second;
                        }
                    }
                    if (!p)
                        break;
                    from->pop_back();
                    p->flags2.bits.slaughter = 1;
                    pick = p;
                    pending_count++;
                    ai.debug(out, "[MOOD] no leather for " + who + ": marked " + AI::describe_unit(p) + " for slaughter");
                }
                bool have_tanner = false;
                for (auto bld : world->buildings.other[buildings_other_id::WORKSHOP_ANY])
                {
                    auto ws = virtual_cast<df::building_workshopst>(bld);
                    if (ws && ws->type == workshop_type::Tanners)
                        have_tanner = true;
                }
                if (!have_tanner)
                {
                    if (df::building *bld = place_workshop_near(u->pos, workshop_type::Tanners))
                        ai.debug(out, stl_sprintf("[MOOD] no Tanner's workshop for %s's leather: placed one (building %d)", who.c_str(), bld->id));
                }
                std::ostringstream why;
                df::manager_order_template tmpl;
                tmpl.job_type = job_type::CustomReaction;
                tmpl.reaction_name = "TAN_A_HIDE";
                ai.stocks.add_manager_order(out, tmpl, need_hides, why, 1);
                ai.debug(out, stl_sprintf("[MOOD] ordered %d hide(s) tanned for ", need_hides) + who + " " + why.str());
                if (pending || pick)
                    usable++;
            }
            if (!usable && ji->item_type == item_type::SKIN_TANNED && holder && mood_urgent(u, MOOD_CHEAT_THIRST))
            {
                // Last resort (a cheat): Solon's glassmaker mood reached thirst
                // 62000 waiting on leather (nothing slaughtered or tanned in
                // time). Create one tanned hide at the workshop.
                MaterialInfo lm;
                bool found = lm.find("CREATURE:COW:LEATHER");
                for (size_t c = 0; !found && c < world->raws.creatures.all.size(); c++)
                    found = lm.find("CREATURE:" + world->raws.creatures.all[c]->creature_id + ":LEATHER");
                std::vector<df::item *> made;
                if (found && Items::createItem(made, u, item_type::SKIN_TANNED, -1, lm.type, lm.index) && !made.empty())
                {
                    df::item *c = made[0];
                    if (Items::moveToBuilding(c, holder, df::building_item_role_type::TEMP) &&
                        Job::attachJobItem(job, c, df::job_role_type::Reagent, int32_t(idx), -1))
                    {
                        ai.debug(out, stl_sprintf("[MOOD] CHEAT: nothing could supply %s for %s (thirst %d): created %s at the workshop",
                            describe_job_item(ji).c_str(), who.c_str(), u->counters2.thirst_timer, AI::describe_item(c).c_str()));
                        usable++;
                    }
                }
            }
            if (!usable && (ji->flags2.bits.shell || ji->flags2.bits.pearl || ji->flags2.bits.horn || ji->flags2.bits.ivory_tooth) &&
                mood_urgent(u, MOOD_CHEAT_THIRST - 15000))
            {
                // Rare body-part materials: Ushat, a moody bone carver, wanted
                // "any shells" in a fort with no shelled creature at all and
                // nearly died of thirst. Nothing in the fort can make a shell,
                // and a hand-made corpse piece crashed DF (empty body data), so
                // relax the requirement to bone when free bone exists (a cheat).
                auto saved = ji->flags2.whole;
                ji->flags2.bits.shell = 0;
                ji->flags2.bits.pearl = 0;
                ji->flags2.bits.horn = 0;
                ji->flags2.bits.ivory_tooth = 0;
                ji->flags2.bits.bone = 1;
                int32_t bones = 0;
                for (auto item : world->items.other[items_other_id::IN_PLAY])
                {
                    df::item_type itype = item->getType();
                    if ((ji->item_type != item_type::NONE && itype != ji->item_type) ||
                        (ji->item_subtype != -1 && item->getSubtype() != ji->item_subtype) ||
                        !mood_item_matches(ji, item))
                        continue;
                    auto & f = item->flags.bits;
                    if (f.in_job || f.owned || f.trader || f.foreign || f.artifact || f.removed ||
                        f.garbage_collect || f.on_fire || f.rotten || f.construction || f.hidden)
                        continue;
                    if (auto c = virtual_cast<df::item_body_component>(item))
                        if (c->hist_figure_id != -1)
                            continue; // named remains stay buryable
                    f.forbid = false;
                    f.dump = false;
                    bones++;
                }
                if (bones)
                {
                    ai.debug(out, stl_sprintf("[MOOD] CHEAT: nothing in the fort supplies %s's rare body-part item (thirst %d): requirement relaxed to bone (%d free)",
                        who.c_str(), u->counters2.thirst_timer, bones));
                    usable++;
                }
                else
                {
                    ji->flags2.whole = saved;
                }
            }
            if (!usable)
            {
                std::string key = who + "|" + std::to_string(idx);
                if (mood_warned.insert(key).second)
                {
                    ai.debug(out, "[MOOD] " + who + " needs " + describe_job_item(ji) + ", and the fortress has none. They will starve unless it is made or bought.");
                }
            }
        }
    }
}
