#include "ai.h"

#include <functional>
#include "stocks.h"
#include "plan.h"
#include "population.h"

#include "modules/Materials.h"

#include "df/buildings_other_id.h"
#include "df/builtin_mats.h"
#include "df/inorganic_raw.h"
#include "df/item_barst.h"
#include "df/item_clothst.h"
#include "df/item_barrelst.h"
#include "df/item_toolst.h"
#include "df/itemimprovement_threadst.h"
#include "df/manager_order.h"
#include "df/manager_order_condition_item.h"
#include "df/logic_condition_type.h"
#include "df/tool_uses.h"
#include "modules/Items.h"
#include "modules/Maps.h"
#include "modules/Buildings.h"
#include "df/building_civzonest.h"
#include "df/building_stockpilest.h"
#include "df/manager_order_template.h"
#include "df/reaction.h"
#include "df/reaction_flags.h"
#include "df/building_type.h"
#include "df/furnace_type.h"
#include "df/building.h"
#include "df/reaction_product_itemst.h"
#include "df/reaction_reagent_itemst.h"
#include "df/world.h"
#include "df/plotinfost.h"
#include "df/item_boulderst.h"
#include "df/item_body_component.h"
#include "df/historical_entity.h"
#include "df/entity_raw.h"
#include "df/ethic_response.h"
#include "df/ethic_type.h"
#include "df/creature_raw.h"
#include "df/caste_raw.h"
#include "df/workquota_frequency_type.h"
#include "df/items_other_id.h"
#include "df/job_item.h"
#include "df/item_actual.h"

REQUIRE_GLOBAL(cur_year);
REQUIRE_GLOBAL(cur_year_tick);
REQUIRE_GLOBAL(world);
REQUIRE_GLOBAL(plotinfo);

static bool select_most_abundant_metal(const std::map<int32_t, int32_t> & potential_bars, const std::map<int32_t, int32_t> & actual_bars, int32_t & chosen_type)
{
    // pick the metal we have the most of
    auto max = std::max_element(actual_bars.begin(), actual_bars.end(), [](std::pair<const int32_t, int32_t> a, std::pair<const int32_t, int32_t> b) -> bool
    {
        return a.second < b.second;
    });

    if (max != actual_bars.end() && max->second > 5)
    {
        chosen_type = max->first;
        return true;
    }

    // fine, then pick a simple metal we can get a lot of
    chosen_type = -1;
    int32_t count = -1;
    for (auto potential : potential_bars)
    {
        extern std::unique_ptr<AI> dwarfAI;
        if (!dwarfAI->stocks.simple_metal_ores.at(potential.first).empty())
        {
            if (count < potential.second)
            {
                chosen_type = potential.first;
                count = potential.second;
            }
        }
    }

    return chosen_type != -1;
}

void Stocks::queue_need_ammo(color_ostream & out, std::ostream & reason)
{
    queue_need_forge(out, material_flags::ITEMS_AMMO, 1, stock_item::ammo_combat, job_type::MakeAmmo, &select_most_abundant_metal, reason, item_type::NONE, min_subtype_for_item(stock_item::ammo_combat), 25);
}

void Stocks::queue_need_anvil(color_ostream & out, std::ostream & reason)
{
    queue_need_forge(out, material_flags::ITEMS_ANVIL, 3, stock_item::anvil, job_type::ForgeAnvil, &select_most_abundant_metal, reason);
}

void Stocks::queue_need_cage(color_ostream & out, std::ostream & reason)
{
    queue_need_forge(out, material_flags::ITEMS_METAL, 3, stock_item::cage_metal, job_type::MakeCage, &select_most_abundant_metal, reason);
}

static std::vector<int32_t> order_bar_metals(df::manager_order *mo);

// Bars kept for the player's REPEATING orders that wait until enough bars of
// a metal are on hand (owner's standing orders: pig iron waits for 5 iron
// bars, steel for 5 iron + 5 pig iron). df-ai's own forge needs (iron caps,
// gauntlets, bolts) took every iron bar as soon as it was smelted, so the
// gate never saw 5 at once and the steel chain never started (Chantedink
// 238-239: 0 iron bars, ~580 "Needs steel bars" cancels in ~100 game days; ralph
// run 136). Per metal: the highest AtLeast (or GreaterThan + 1) BAR condition
// of an open non-OneTime order whose own recipe uses that metal, skipped when
// one of the order's AtMost/LessThan BAR caps is already reached (it won't run
// then anyway). Only reactions (alloys, pig iron, steel) reserve: a forge
// order gated "more than 10 silver bars" spends a surplus and must not lock
// the first 10 away from df-ai. OneTime orders are left out: their AtLeast
// BAR conditions are df-ai's own holds (hold_bar_orders).
static std::map<int32_t, int32_t> repeating_bar_reserve()
{
    std::map<int32_t, int32_t> total, reserve;
    for (auto i : world->items.other[items_other_id::BAR])
    {
        if (i->getMaterial() == 0)
            total[i->getMaterialIndex()] += i->getStackSize();
    }
    for (auto mo : world->manager_orders.all)
    {
        if (!mo || mo->amount_left <= 0 || mo->frequency == workquota_frequency_type::OneTime ||
            mo->job_type != job_type::CustomReaction)
            continue;
        bool capped = false;
        for (auto c : mo->item_conditions)
        {
            if (c->item_type != item_type::BAR || c->mat_type != 0 || c->mat_index == -1)
                continue;
            int32_t have = total.count(c->mat_index) ? total.at(c->mat_index) : 0;
            if ((c->compare_type == logic_condition_type::AtMost && have > c->compare_val) ||
                (c->compare_type == logic_condition_type::LessThan && have >= c->compare_val))
                capped = true;
        }
        if (capped)
            continue;
        auto metals = order_bar_metals(mo);
        for (auto c : mo->item_conditions)
        {
            if (c->item_type != item_type::BAR || c->mat_type != 0 || c->mat_index == -1 || c->reaction_id != -1)
                continue;
            int32_t want = 0;
            if (c->compare_type == logic_condition_type::AtLeast)
                want = c->compare_val;
            else if (c->compare_type == logic_condition_type::GreaterThan)
                want = c->compare_val + 1;
            if (want <= 0 || std::find(metals.begin(), metals.end(), int32_t(c->mat_index)) == metals.end())
                continue;
            int32_t & r = reserve[c->mat_index];
            r = std::max(r, want);
        }
    }
    return reserve;
}

bool Stocks::queue_need_forge(color_ostream & out, df::material_flags preference, int32_t bars_per_item, stock_item::item item, df::job_type job, std::function<bool(const std::map<int32_t, int32_t> & potential_bars, const std::map<int32_t, int32_t> & current_bars, int32_t & chosen_type)> decide, std::ostream & reason, df::item_type item_type, int16_t item_subtype, int32_t items_created_per_job)
{
    int32_t coal_bars = count_free.at(stock_item::coal);
    if (!world->buildings.other[buildings_other_id::WORKSHOP_MAGMA_FORGE].empty())
    {
        coal_bars = 50000;
    }

    if (!metal_pref.count(preference))
    {
        auto & pref = metal_pref[preference];
        for (size_t mi = 0; mi < world->raws.inorganics.all.size(); mi++)
        {
            if (world->raws.inorganics.all[mi]->material.flags.is_set(preference))
            {
                pref.insert(int32_t(mi));
            }
        }
    }
    const auto & pref = metal_pref.at(preference);

    int32_t cnt = num_needed(item);
    cnt -= count_free.at(item);
    cnt = (cnt + items_created_per_job - 1) / items_created_per_job;

    // A repeating order that is NOT active (its own gate failed at DF's last
    // check: the owner's keep-10 gear, "silver bolts while > 10 silver bars")
    // neither makes the item nor uses bars today. Counting it held every bolt
    // order back: Sculpturebells 124-125, ammo_combat 0 / 507 with 14 free
    // copper bars, because the inactive Daily copper-chain order took 40 off
    // copper and ten inactive steel gear orders 264 off steel (ralph run 371).
    auto order_runs = [](df::manager_order *mo) -> bool
    {
        return mo->frequency == workquota_frequency_type::OneTime || mo->status.bits.active;
    };

    for (auto mo : world->manager_orders.all)
    {
        if (!order_runs(mo))
            continue;
        if (mo->job_type == job && mo->item_type == item_type && mo->item_subtype == item_subtype && mo->material_category.whole == 0)
        {
            cnt -= mo->amount_left;
        }
    }
    events.each_exclusive<ManagerOrderExclusive>([&cnt, job, item_type, item_subtype](const ManagerOrderExclusive *excl) -> bool
    {
        if (excl->tmpl.job_type == job && excl->tmpl.item_type == item_type && excl->tmpl.item_subtype == item_subtype && excl->tmpl.material_category.whole == 0)
        {
            cnt -= excl->amount;
        }
        return false;
    });

    std::map<int32_t, int32_t> bars = ingots;

    // rough account of already queued jobs consumption
    for (auto mo : world->manager_orders.all)
    {
        if (order_runs(mo) && mo->mat_type == 0 && bars.count(mo->mat_index))
        {
            bars[mo->mat_index] -= 4 * mo->amount_left;
            coal_bars -= mo->amount_left;
        }
    }
    events.each_exclusive<ManagerOrderExclusive>([&bars, &coal_bars](const ManagerOrderExclusive *excl) -> bool
    {
        if (excl->tmpl.mat_type == 0 && bars.count(excl->tmpl.mat_index))
        {
            bars[excl->tmpl.mat_index] -= excl->amount;
            coal_bars -= excl->amount;
        }
        return false;
    });

    for (auto & r : repeating_bar_reserve())
    {
        if (bars.count(r.first))
            bars[r.first] -= r.second;
    }

    std::map<int32_t, int32_t> potential_bars = bars;
    if (ai.plan.should_search_for_metal)
    {
        std::ofstream discard;
        for (auto mi : pref)
        {
            potential_bars[mi] += may_forge_bars(out, mi, discard, 1, true) / 150;
        }
    }

    std::map<int32_t, int32_t> to_queue;

    while (cnt > 0)
    {
        if (coal_bars < 1)
        {
            reason << "not enough coal\n";
        }

        for (auto it = bars.begin(); it != bars.end(); )
        {
            if (!pref.count(it->first))
            {
                it = bars.erase(it);
            }
            else
            {
                it++;
            }
        }

        for (auto it = potential_bars.begin(); it != potential_bars.end(); )
        {
            if (!pref.count(it->first) || it->second < bars_per_item)
            {
                it = potential_bars.erase(it);
            }
            else
            {
                it++;
            }
        }

        if (potential_bars.empty())
        {
            reason << (ai.plan.should_search_for_metal ? "no viable ores available\n" : "not ready to mine ores\n");
            return false;
        }

        int32_t mat_index;
        if (!decide(potential_bars, bars, mat_index))
        {
            reason << "not enough metal\n";
            break;
        }

        if (!bars.count(mat_index) || bars.at(mat_index) < bars_per_item)
        {
            reason << "not enough " << MaterialInfo(0, mat_index).toString() << ":\n";
            may_forge_bars(out, mat_index, reason, bars_per_item);
            break;
        }

        if (coal_bars < 1)
        {
            break;
        }

        to_queue[mat_index]++;
        potential_bars[mat_index] -= bars_per_item;
        bars[mat_index] -= bars_per_item;
        coal_bars--;
    }

    for (auto q : to_queue)
    {
        df::manager_order_template tmpl;
        tmpl.job_type = job;
        tmpl.item_type = item_type;
        tmpl.item_subtype = item_subtype;
        tmpl.mat_type = 0;
        tmpl.mat_index = q.first;
        reason << "\n";
        add_manager_order(out, tmpl, q.second, reason);
    }

    return true;
}

// determine if we may be able to generate metal bars for this metal
// may queue manager_jobs to do so
// recursive (eg steel need pig_iron)
// return the potential number of bars available (in dimensions, eg 1 bar => 150)
int32_t Stocks::may_forge_bars(color_ostream & out, int32_t mat_index, std::ostream & reason, int32_t div, bool dry_run)
{
    std::set<int32_t> waiting_for_smelting;

    int32_t can_melt = 0;
    for (auto i : world->items.other[items_other_id::BOULDER])
    {
        if (is_metal_ore(i) && simple_metal_ores.at(mat_index).count(i->getMaterialIndex()) && is_item_free(i))
        {
            waiting_for_smelting.insert(i->getMaterialIndex());
            can_melt++;
        }
    }

    if ((can_melt <= Watch.WatchStock.at(stock_item::metal_ore) && ai.plan.should_search_for_metal) || dry_run)
    {
        for (auto & k : ai.plan.map_veins)
        {
            if (simple_metal_ores.at(mat_index).count(k.first))
            {
                can_melt += dry_run ? ai.plan.can_dig_vein(k.first) : ai.plan.dig_vein(out, k.first);

                reason << "mining more " << MaterialInfo(0, k.first).toString() << "\n";
            }
        }
    }

    if (can_melt > Watch.WatchStock.at(stock_item::metal_ore) && !dry_run)
    {
        for (auto mat : waiting_for_smelting)
        {
            reason << "waiting for " << MaterialInfo(0, mat).toString() << " to be smelted\n";
        }
        return 4 * 150 * (can_melt - Watch.WatchStock.at(stock_item::metal_ore));
    }

    std::string best_reaction;
    int32_t best_reaction_count = -1;
    int32_t best_reaction_output = -1;

    // "make <mi> bars" customreaction
    for (auto r : world->raws.reactions.reactions)
    {
        // XXX choose best reaction from all reactions
        int32_t prod_mult = -1;
        for (auto rp : r->products)
        {
            df::reaction_product_itemst *rpi = virtual_cast<df::reaction_product_itemst>(rp);
            if (rpi && rpi->item_type == item_type::BAR && rpi->mat_type == 0 && rpi->mat_index == mat_index)
            {
                prod_mult = rpi->product_dimension;
                break;
            }
        }

        if (prod_mult == -1)
        {
            continue;
        }

        bool all = true;
        uint32_t fg = ai.plan.fort_group();
        int32_t can_reaction = dry_run ? std::numeric_limits<int32_t>::max() : 30;
        bool future = false;
        for (auto rr : r->reagents)
        {
            // XXX may queue forge reagents[1] even if we dont handle reagents[2]
            df::reaction_reagent_itemst *rri = virtual_cast<df::reaction_reagent_itemst>(rr);
            if (!rri || (rri->item_type != item_type::BAR && rri->item_type != item_type::BOULDER))
            {
                all = false;
                break;
            }

            int32_t has = 0;
            df::items_other_id oidx;
            if (!find_enum_item(&oidx, ENUM_KEY_STR(item_type, rri->item_type)))
            {
                ai.debug(out, "[ERROR] missing items_other_id::" + ENUM_KEY_STR(item_type, rri->item_type));
                all = false;
                break;
            }

            for (auto i : world->items.other[oidx])
            {
                if (rri->mat_type != -1 && i->getMaterial() != rri->mat_type)
                    continue;
                if (rri->mat_index != -1 && i->getMaterialIndex() != rri->mat_index)
                    continue;
                if (!is_item_free(i))
                    continue;
                // a boulder outside the fort's walk group is never fetched
                // (trim_ore_reaction_orders cuts orders with the same rule)
                if (rri->item_type == item_type::BOULDER && fg && Maps::getWalkableGroup(Items::getPosition(i)) != fg)
                    continue;

                if (!rri->reaction_class.empty())
                {
                    MaterialInfo mi(i);
                    bool found = false;
                    for (auto c : mi.material->reaction_class)
                    {
                        if (*c == rri->reaction_class)
                        {
                            found = true;
                            break;
                        }
                    }
                    if (!found)
                        continue;
                }

                if (rri->metal_ore != -1)
                {
                    if (i->getMaterial() != 0)
                        continue;
                    bool found = false;
                    auto & mis = world->raws.inorganics.all[i->getMaterialIndex()]->metal_ore.mat_index;
                    for (auto mi : mis)
                    {
                        if (mi == rri->metal_ore)
                        {
                            found = true;
                            break;
                        }
                    }
                    if (!found)
                        continue;
                }

                if (rri->item_type == item_type::BAR)
                {
                    has += virtual_cast<df::item_barst>(i)->dimension;
                }
                else
                {
                    has++;
                }
            }

            if (((has <= 0 && ai.plan.should_search_for_metal) || dry_run) && rri->item_type == item_type::BOULDER)
            {
                if (rri->mat_type == 0 && rri->mat_index != -1)
                {
                    has += dry_run ? ai.plan.can_dig_vein(rri->mat_index) : ai.plan.dig_vein(out, rri->mat_index);
                }
                else if (rri->metal_ore != -1)
                {
                    for (auto mat : simple_metal_ores.at(rri->metal_ore))
                    {
                        has += dry_run ? ai.plan.can_dig_vein(mat) : ai.plan.dig_vein(out, mat);
                    }
                }
                if (has > 0)
                    future = true;
            }

            if ((has < rri->quantity || dry_run) && rri->item_type == item_type::BAR && rri->mat_type == 0 && rri->mat_index != -1)
            {
                future = true;
                // 'div' tries to ensure that eg making pig iron wont consume all available iron
                // and leave some to make steel
                reason << "preparing to smelt " << MaterialInfo(0, mat_index).toString() << ":\n";
                has += may_forge_bars(out, rri->mat_index, reason, div + 1, dry_run);
                if (has < rri->quantity)
                {
                    all = false;
                    break;
                }
            }

            has /= rri->quantity;

            if (can_reaction > has / div)
            {
                can_reaction = has / div;
            }
        }

        if (all)
        {
            if (can_reaction <= 0)
            {
                continue;
            }

            if (!future && !dry_run)
            {
                bool already_making = false;
                for (auto mo : world->manager_orders.all)
                {
                    if (mo->job_type == job_type::CustomReaction && mo->reaction_name == r->code)
                    {
                        reason << "already smelting " << MaterialInfo(0, mat_index).toString() << ": " << AI::describe_job(mo) << " (" << mo->amount_left << " remaining)\n";
                        already_making = true;
                        break;
                    }
                }

                if (!already_making)
                {
                    already_making = events.each_exclusive<ManagerOrderExclusive>([&reason, r, mat_index](const ManagerOrderExclusive *excl) -> bool
                    {
                        if (excl->tmpl.job_type == job_type::CustomReaction && excl->tmpl.reaction_name == r->code)
                        {
                            reason << "already smelting " << MaterialInfo(0, mat_index).toString() << ": " << AI::describe_job(&excl->tmpl) << " (" << excl->amount << " remaining)\n";
                            return true;
                        }

                        return false;
                    });
                }

                if (already_making)
                {
                    return prod_mult * can_reaction;
                }
            }

            if (!future || dry_run)
            {
                if (prod_mult * can_reaction > best_reaction_output)
                {
                    best_reaction = r->code;
                    best_reaction_count = can_reaction;
                    best_reaction_output = prod_mult * can_reaction;
                }
            }
        }
    }

    if (dry_run)
    {
        int32_t result = std::max(4 * 150 * can_melt, 0) + std::max(best_reaction_output, 0);
        return result ? result : -1;
    }

    if (!best_reaction.empty())
    {
        df::manager_order_template tmpl;
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = best_reaction;
        tmpl.item_type = item_type::NONE;
        tmpl.item_subtype = -1;
        tmpl.mat_type = -1;
        tmpl.mat_index = -1;
        reason << "smelting " << MaterialInfo(0, mat_index).toString() << ": ";
        add_manager_order(out, tmpl, best_reaction_count, reason);
        reason << "\n";

        return best_reaction_output;
    }

    reason << "cannot produce " << MaterialInfo(0, mat_index).toString() << "\n";
    return -1;
}

// Orders whose input the fort has none of in reach wait instead of posting a
// doomed job every game day (each one a dwarf walking to the workshop and a
// gamelog cancel):
// - logs: charcoal, ash, and every wood-category order (bolts, barrels,
//   bins, beds). Chantedink 216-217 had 0 reachable logs (no tree in reach;
//   its 47 other logs lie forbidden in deep water) and 8 open charcoal / ash
//   / wooden bolt orders cancelled "Needs logs" ~80 times per 20000 lines.
// - fuel: smelting, melting, every metal order at a forge and every [FUEL]
//   reaction (coke, alloys), while there is no magma smelter / magma forge
//   (magma kiln / glass furnace for those reactions). Chantedink 217: 0 free fuel (both coal
//   bars built into vertical bars), charcoal held for want of logs, and a
//   platinum smelt and an iron breastplate order cancelled "Needs refined
//   coal" 56 times per 20000 lines for months.
// - ash: potash and lye, while there is no ash (ash comes from logs).
// - cloth: dyeing, while no undyed whole bolt is free in reach. Chantedink
//   218: two DyeCloth orders (28 left) posted jobs while the only undyed
//   whole bolts sat in citizens' chests or fresh on a loom; DF cancelled
//   them "Needs 1 unused dyeable cloth" ~80 times per 20000 lines. The
//   condition counts EVERY cloth (DF can't test "undyed"), so it stays
//   unmet until we drop it.
// - food storage: brewing (and any reaction wanting an empty barrel or pot),
//   while no empty barrel or large pot is free in reach. A stockpile that
//   keeps barrels claims an empty one ahead of time (`stockpile.id`, in the
//   pile's `storage.container_item_id`), and DF never hands a claimed one
//   to a job: Chantedink 219 had 74 empty barrels and 10 empty pots, every
//   one claimed by one of 145 food piles, and the stills cancelled "Needs
//   empty food storage item" ~136 times per 20000 lines. The condition
//   counts every barrel (DF can't test "empty and unclaimed"), with
//   headroom.
// Same hold as the smelt orders below: an AtLeast condition it can't meet
// (all of that input + 1), the order sent back to "checking", and the
// condition dropped once a usable input exists. Only one-time orders (df-ai's
// and the Desk's), never the player's repeating ones.
namespace
{
    struct input_hold
    {
        const char *what;
        df::item_type item_type;
        int16_t mat_type;
        std::function<bool(df::manager_order *)> needs;
        std::function<bool(df::item *)> matches;
        // the condition DF checks counts every item of item_type/mat_type,
        // which for cloth is far more than the ones the hold is about
        bool count_all;
    };
}

static bool undyed_whole_bolt(df::item *i)
{
    auto c = virtual_cast<df::item_clothst>(i);
    if (!c || c->dimension < 10000)
        return false;
    // a bolt still lying in the loom (or any other building) is not taken by
    // another workshop's job: Chantedink 218 kept cancelling with 4 fresh
    // bolts on the looms and the rest in citizens' chests
    if (!i->flags.bits.in_job && Items::getHolderBuilding(i))
        return false;
    for (auto imp : c->improvements)
    {
        if (auto thread = virtual_cast<df::itemimprovement_threadst>(imp))
        {
            if (thread->dye.mat_type >= 0)
                return false;
        }
    }
    return true;
}

// Dye a dyer's job can take: powder of an IS_DYE material, unrotten, with no
// container on the way out held by a job. Dye is milled into bags, and the
// bags go into the food pile's barrels; while a hauler carries a new bag to
// that barrel (StoreItemInBarrel), the barrel is in a job and DF takes nothing
// out of it. Sculpturebells 131: 23 of the 24 free dyes sat in ONE barrel
// with 56 bags, that barrel was in a job in 20 of 24 samples (one bag's haul
// held it 900+ ticks), and two one-time DyeCloth orders (28 left) cancelled
// "Dye cloth: Needs unrotten dye item" ~16 times per 1000 gamelog lines.
static bool takeable_dye(df::item *i)
{
    if (i->getType() != item_type::POWDER_MISC || i->flags.bits.rotten || i->flags.bits.forbid || i->flags.bits.trader)
        return false;
    MaterialInfo mi(i);
    if (!mi.isValid() || !mi.material || !mi.material->flags.is_set(material_flags::IS_DYE))
        return false;
    if (!i->flags.bits.in_job && Items::getHolderBuilding(i))
        return false;
    // nor out of a bag still lying on the quern that milled it (Sculpturebells
    // 133: the hold read the 3-5 dyes in such bags as "in reach again" and
    // released, and the jobs cancelled ~7 per 1000 gamelog lines as before)
    for (auto c = Items::getContainer(i); c; c = Items::getContainer(c))
    {
        if (c->flags.bits.in_job || c->flags.bits.forbid || c->flags.bits.trader || Items::getHolderBuilding(c))
            return false;
    }
    return true;
}

static bool free_food_storage(df::item *i)
{
    if (auto b = virtual_cast<df::item_barrelst>(i))
    {
        if (b->stockpile.id != -1)
            return false;
    }
    else if (auto t = virtual_cast<df::item_toolst>(i))
    {
        if (t->stockpile.id != -1 || !t->isFoodStorage() || t->vehicle_id != -1)
            return false;
    }
    else
    {
        return false;
    }
    // empty, not forbidden, not a trader's, not in a chest or at the depot
    // (is_item_free); one on a workshop (a fresh barrel) is not taken either
    if (!i->flags.bits.in_job && Items::getHolderBuilding(i))
        return false;
    // one lying loose inside a tavern/temple/hospital zone is not taken for
    // brewing either: at Chantedink one empty barrel on a tavern floor lay
    // unused for a game year through hundreds of these cancels (cause in DF
    // not confirmed; observed). One on a STOCKPILE in such a zone IS taken:
    // the empties of the taverns' booze piles (drinks are drunk from the
    // barrel) were all skipped here, so Chantedink 258 counted 4-19 free in
    // reach with 145 empty barrels and pots on three tavern booze piles,
    // held and trimmed every brew order to that, and drink fell from ~8300
    // to ~1250 for 166 dwarves; a live brew job took its barrel from one of
    // those piles (run 203).
    auto pos = Items::getPosition(i);
    if (!i->flags.bits.in_job && !virtual_cast<df::building_stockpilest>(Buildings::findAtTile(pos)))
    {
        std::vector<df::building_civzonest *> zones;
        if (Buildings::findCivzonesAt(&zones, pos))
        {
            for (auto z : zones)
            {
                if (z->location_id != -1)
                    return false;
            }
        }
    }
    return Stocks::is_item_free(i);
}

static bool food_storage_reaction(df::manager_order *mo)
{
    if (mo->job_type != job_type::CustomReaction || mo->reaction_name.empty())
        return false;
    for (auto r : world->raws.reactions.reactions)
    {
        if (r->code != mo->reaction_name)
            continue;
        for (auto rr : r->reagents)
        {
            auto ri = virtual_cast<df::reaction_reagent_itemst>(rr);
            if (ri && ri->flags3.bits.food_storage)
                return true;
        }
        return false;
    }
    return false;
}

static bool has_furnace(df::furnace_type t)
{
    for (auto b : world->buildings.other[buildings_other_id::FURNACE_ANY])
    {
        if (b->getSubtype() == int32_t(t) && b->getBuildStage() == b->getMaxBuildStage())
            return true;
    }
    return false;
}

// A [FUEL] reaction (coke from lignite or bituminous coal, the alloys) needs
// fuel unless the magma version of a furnace it may use stands. Chantedink
// 218: with no coal left, the lignite-to-coke order cancelled "Needs refined
// coal" 28 times in ~8000 gamelog lines until a bituminous batch got fuel.
static bool fuel_reaction(df::manager_order *mo)
{
    if (mo->job_type != job_type::CustomReaction || mo->reaction_name.empty())
        return false;
    for (auto r : world->raws.reactions.reactions)
    {
        if (r->code != mo->reaction_name)
            continue;
        if (!r->flags.is_set(reaction_flags::FUEL))
            return false;
        for (size_t k = 0; k < r->building.type.size() && k < r->building.subtype.size(); k++)
        {
            if (r->building.type[k] != building_type::Furnace)
                continue;
            auto sub = df::furnace_type(r->building.subtype[k]);
            if ((sub == furnace_type::Smelter && has_furnace(furnace_type::MagmaSmelter)) ||
                (sub == furnace_type::GlassFurnace && has_furnace(furnace_type::MagmaGlassFurnace)) ||
                (sub == furnace_type::Kiln && has_furnace(furnace_type::MagmaKiln)))
                return false;
        }
        return true;
    }
    return false;
}

static bool forge_order(df::manager_order *mo)
{
    if (mo->job_type == job_type::SmeltOre || mo->job_type == job_type::MeltMetalObject)
        return world->buildings.other[buildings_other_id::FURNACE_SMELTER_MAGMA].empty();
    if (mo->job_type == job_type::CustomReaction)
        return fuel_reaction(mo);
    if (mo->mat_type != 0 || mo->mat_index < 0)
        return false;
    MaterialInfo mi(mo->mat_type, mo->mat_index);
    if (!mi.isInorganic() || !mi.inorganic->material.flags.is_set(material_flags::IS_METAL))
        return false;
    return world->buildings.other[buildings_other_id::WORKSHOP_MAGMA_FORGE].empty();
}

// Mason and mechanic orders with no stone named take plain ("non-economic")
// stone only. A grown fort that digs nothing runs out of it, and a one-time
// order placed while stone was there stays active: Chantedink 257, after a
// siege, 0 dig jobs and 0 free plain boulders in reach while df-ai's slab
// order (#13715, 8 left) and others posted jobs that cancelled "Make rock
// slab: Needs non-economic hard stone boulders" 98 times in 20000 gamelog
// lines (the owner's keep-10 Daily orders are gated and stay inactive).
bool Stocks::plain_stone_job(df::job_type job, int16_t mat_type, int32_t mat_index)
{
    if (mat_type != 0 || mat_index != -1)
        return false;
    switch (job)
    {
    case job_type::ConstructSlab:
    case job_type::ConstructCoffin:
    case job_type::ConstructTable:
    case job_type::ConstructThrone:
    case job_type::ConstructDoor:
    case job_type::ConstructFloodgate:
    case job_type::ConstructHatchCover:
    case job_type::ConstructGrate:
    case job_type::ConstructChest:
    case job_type::ConstructCabinet:
    case job_type::ConstructArmorStand:
    case job_type::ConstructWeaponRack:
    case job_type::ConstructStatue:
    case job_type::ConstructBlocks:
    case job_type::ConstructQuern:
    case job_type::ConstructMillstone:
    case job_type::ConstructMechanisms:
    // rock mugs and pots: df-ai's one-time "Make three rock mugs" order
    // cancelled with the slabs after each stone release (Chantedink 258,
    // run 203: 6 of ~30 in one burst)
    case job_type::MakeGoblet:
    case job_type::MakeTool:
        return true;
    default:
        return false;
    }
}

static bool plain_stone_order(df::manager_order *mo)
{
    return Stocks::plain_stone_job(mo->job_type, mo->mat_type, mo->mat_index);
}

static bool plain_stone_boulder(df::item *i)
{
    auto b = virtual_cast<df::item_boulderst>(i);
    if (!b || b->mat_type != 0 || b->mat_index < 0)
        return false;
    if (size_t(b->mat_index) < plotinfo->economic_stone.size() && plotinfo->economic_stone[b->mat_index])
        return false;
    auto raw = df::inorganic_raw::find(b->mat_index);
    return raw && raw->material.flags.is_set(material_flags::IS_STONE) &&
        raw->material.flags.is_set(material_flags::ITEMS_HARD);
}

// Tanning reagents (TAN_A_HIDE and any modded reaction like it: a reagent
// with HAS_MATERIAL_REACTION_PRODUCT:TAN_MAT). Cached per raws vector, which
// changes only when another world is loaded.
static const std::vector<std::pair<df::reaction_reagent_itemst *, int32_t>> & tan_reagents()
{
    static std::vector<std::pair<df::reaction_reagent_itemst *, int32_t>> list;
    static const void *seen_data = nullptr;
    static size_t seen_size = 0;
    auto & rx = world->raws.reactions.reactions;
    if (seen_data != (rx.empty() ? nullptr : (const void *)&rx[0]) || seen_size != rx.size())
    {
        list.clear();
        seen_data = rx.empty() ? nullptr : (const void *)&rx[0];
        seen_size = rx.size();
        for (auto r : rx)
        {
            for (auto rr : r->reagents)
            {
                auto ri = virtual_cast<df::reaction_reagent_itemst>(rr);
                if (ri && ri->has_material_reaction_product == "TAN_MAT")
                    list.push_back(std::make_pair(ri, r->index));
            }
        }
    }
    return list;
}

// A one-time tanning order with no hide to tan: df-ai's strange-mood leather
// path (population_mood.cpp) orders hides tanned before the slaughtered
// animal is butchered, and an animal that gives no hide leaves the order
// active for good. Sculpturebells 117-121: four such orders (#3741, #4075,
// #4238, #4393), and DF posted a job that cancelled "Tan a hide: Needs
// unrotten tannable body part" ~1040 times in 44000 gamelog lines.
static bool hide_order(df::manager_order *mo)
{
    if (mo->job_type != job_type::CustomReaction || mo->reaction_name.empty())
        return false;
    for (auto r : world->raws.reactions.reactions)
    {
        if (r->code != mo->reaction_name)
            continue;
        for (auto rr : r->reagents)
        {
            auto ri = virtual_cast<df::reaction_reagent_itemst>(rr);
            if (ri && ri->has_material_reaction_product == "TAN_MAT")
                return true;
        }
        return false;
    }
    return false;
}

// DF's own reagent test (unrotten, body component, TAN_MAT), so no guess
// about which corpse pieces are hides
static bool tannable_hide(df::item *i)
{
    if (i->flags.bits.rotten)
        return false;
    for (auto & t : tan_reagents())
    {
        if (t.first->matchesRoot(i, t.second))
            return true;
    }
    return false;
}

// Plant reagents keyed on a material reaction product (PROCESS_PLANT_TO_BAG
// wants a BAG_ITEM plant, MAKE_SLURRY_FROM_PLANT a PRESS_PAPER_MAT one).
// Stocks' surplus path orders them while such plants are free (queue_use
// bag_plant, slurry_plant), and the plants come and go: quarry bushes are
// gathered a few at a time and processed within days. A one-time order left
// with jobs to do after the last one went stayed active: Sculpturebells
// 125-11..126-11, #5356 (25 ordered, 2 left) with 0 quarry bush plants on
// the map and DF posting a job that cancelled "Process plant to bag: Needs
// unrotten bag-processable plant" 201 times in ~3900 gamelog lines (the
// fort's top cancel). Cached per product and raws vector, like tan_reagents.
static const std::vector<std::pair<df::reaction_reagent_itemst *, int32_t>> & plant_product_reagents(const std::string & product)
{
    struct cache_t
    {
        std::vector<std::pair<df::reaction_reagent_itemst *, int32_t>> list;
        const void *seen_data = nullptr;
        size_t seen_size = 0;
        bool filled = false;
    };
    static std::map<std::string, cache_t> caches;
    auto & c = caches[product];
    auto & rx = world->raws.reactions.reactions;
    const void *data = rx.empty() ? nullptr : (const void *)&rx[0];
    if (!c.filled || c.seen_data != data || c.seen_size != rx.size())
    {
        c.list.clear();
        c.seen_data = data;
        c.seen_size = rx.size();
        c.filled = true;
        for (auto r : rx)
        {
            for (auto rr : r->reagents)
            {
                auto ri = virtual_cast<df::reaction_reagent_itemst>(rr);
                if (ri && ri->item_type == item_type::PLANT && ri->has_material_reaction_product == product)
                    c.list.push_back(std::make_pair(ri, r->index));
            }
        }
    }
    return c.list;
}

static bool plant_product_order(df::manager_order *mo, const std::string & product)
{
    if (mo->job_type != job_type::CustomReaction || mo->reaction_name.empty())
        return false;
    for (auto & t : plant_product_reagents(product))
    {
        auto r = vector_get(world->raws.reactions.reactions, t.second);
        if (r && r->code == mo->reaction_name)
            return true;
    }
    return false;
}

// DF's own reagent test, as for hides
static bool plant_with_product(df::item *i, const std::string & product)
{
    if (i->flags.bits.rotten)
        return false;
    for (auto & t : plant_product_reagents(product))
    {
        if (t.first->matchesRoot(i, t.second))
            return true;
    }
    return false;
}

// One-time orders for leather goods (df-ai's backpacks, quivers, waterskins,
// bags): DF picks any tanned hide for them.
static bool leather_order(df::manager_order *mo)
{
    return mo->material_category.bits.leather && mo->mat_type == -1;
}

// Tanned hides a strange mood still waits on. The leather goods orders took
// every hide tanned during a strange mood: Sculpturebells 121-01, a hide was
// tanned while Zan "Craftfleshy"'s mood waited on leather, then a backpack,
// three waterskins and a quiver finished within ~100 gamelog lines, and the
// mood waited a month until the cow-leather cheat (thirst 42975). The
// leather hold keeps that many out of the orders' budget.
static int32_t mood_leather_wanted()
{
    std::vector<df::job_item *> open;
    mood_open_job_items(open);
    int32_t n = 0;
    for (auto ji : open)
    {
        if (ji->item_type == item_type::SKIN_TANNED)
            n += std::max(int32_t(1), int32_t(ji->quantity));
    }
    return n;
}

// One-time orders carved from bone (df-ai's bone bolts, Stocks queue_use).
// Sculpturebells 138 (run 399): #7312 "Make five bone bolts", 3 of 4 left,
// active with 0 free bones in the fort's reach, cancelled "Needs unrotten
// bone body part" 101 times in 3000 gamelog lines (the fort's third cancel).
// Bones the crafters refuse don't count: sapient ones when the civ shuns
// sapient trophies, its own race's when it shuns those (same test as
// dfai-standing-orders' Daily bone hold).
static bool bone_order(df::manager_order *mo)
{
    return mo->material_category.bits.bone && mo->mat_type == -1;
}

static bool civ_refuses(df::ethic_type e)
{
    auto ent = df::historical_entity::find(plotinfo->civ_id);
    if (!ent || !ent->entity_raw)
        return false;
    auto r = ent->entity_raw->ethic[e];
    return r >= ethic_response::MISGUIDED && r <= ethic_response::UNTHINKABLE;
}

static bool carvable_bone(df::item *i)
{
    auto c = virtual_cast<df::item_body_component>(i);
    if (!c || i->getType() != item_type::CORPSEPIECE || i->flags.bits.rotten ||
        !c->corpse_flags.bits.bone || c->corpse_flags.bits.unbutchered)
        return false;
    if (c->race == plotinfo->race_id)
        return !civ_refuses(ethic_type::MAKE_TROPHY_SAME_RACE);
    auto cr = vector_get(world->raws.creatures.all, c->race);
    if (!cr || cr->caste.empty())
        return true;
    auto ca = vector_get(cr->caste, c->caste);
    if (!ca)
        ca = cr->caste[0];
    bool sapient = ca->flags.is_set(caste_raw_flags::CAN_LEARN) || ca->flags.is_set(caste_raw_flags::CAN_SPEAK);
    return !(sapient && civ_refuses(ethic_type::MAKE_TROPHY_SAPIENT));
}

// One-time reaction orders that take lye (df-ai's soap from tallow, Stocks
// queue_use): placed while lye was in stock, they outlive it. Faintbridges
// 161 (run 433): #4378 "Make soap from tallow", 3 of 5 left, active with 0
// lye on the map (the asheries made none all year) cancelled "Needs
// lye-containing item" 39 times in 20000 gamelog lines. Keyed on the
// reaction's own reagent (a LIQUID_MISC of the LYE material), not its name.
template<typename T>
static bool lye_order(const T *mo)
{
    if (mo->job_type != job_type::CustomReaction || mo->reaction_name.empty())
        return false;
    for (auto r : world->raws.reactions.reactions)
    {
        if (!r || r->code != mo->reaction_name)
            continue;
        for (auto rr : r->reagents)
        {
            auto ri = virtual_cast<df::reaction_reagent_itemst>(rr);
            if (ri && ri->item_type == item_type::LIQUID_MISC && ri->mat_type == builtin_mats::LYE)
                return true;
        }
        return false;
    }
    return false;
}

// Lye a soap job can take: in a container no building holds, not frozen
// (lye freezes at 10000, the wiki: "wait until it thaws to make soap"),
// same container rules as milk (Stocks::is_usable_milk)
static bool usable_lye(df::item *i)
{
    if (i->getType() != item_type::LIQUID_MISC || i->getMaterial() != builtin_mats::LYE || i->flags.bits.rotten)
        return false;
    MaterialInfo mi(i);
    auto ia = virtual_cast<df::item_actual>(i);
    if (mi.material && ia && mi.material->heat.melting_point != 60001 &&
        int32_t(ia->temperature.whole) < int32_t(mi.material->heat.melting_point))
        return false;
    auto c = Items::getContainer(i);
    if (!c)
        return false;
    return c->flags.bits.in_job || !Items::getHolderBuilding(c);
}

// Orders that take logs: charcoal, ash, and wood-material orders left to
// pick their own wood. Shared by the logs hold (on placed orders) and
// clamp_to_hold (on a new order's template), so both agree.
template<typename T>
static bool log_input_order(const T *mo)
{
    if (mo->job_type == job_type::MakeCharcoal || mo->job_type == job_type::MakeAsh)
        return true;
    return mo->material_category.bits.wood && mo->mat_type == -1;
}

static const std::vector<input_hold> & input_holds()
{
    static const std::vector<input_hold> holds
    {
        { "logs", item_type::WOOD, -1,
            [](df::manager_order *mo) -> bool { return log_input_order(mo); },
            [](df::item *) -> bool { return true; }, false },
        { "fuel", item_type::BAR, int16_t(builtin_mats::COAL),
            forge_order,
            [](df::item *i) -> bool { return i->getMaterial() == builtin_mats::COAL; }, false },
        { "ash", item_type::BAR, int16_t(builtin_mats::ASH),
            [](df::manager_order *mo) -> bool
            {
                return mo->job_type == job_type::MakePotashFromAsh || mo->job_type == job_type::MakeLye;
            },
            [](df::item *i) -> bool { return i->getMaterial() == builtin_mats::ASH; }, false },
        { "undyed cloth", item_type::CLOTH, -1,
            [](df::manager_order *mo) -> bool { return mo->job_type == job_type::DyeCloth; },
            undyed_whole_bolt, true },
        // DF's condition counts every powder (flour, sugar too), so the hold
        // counts them all, with headroom like cloth
        { "dye out of a busy barrel", item_type::POWDER_MISC, -1,
            [](df::manager_order *mo) -> bool { return mo->job_type == job_type::DyeCloth; },
            takeable_dye, true },
        { "an empty barrel or pot", item_type::BARREL, -1,
            food_storage_reaction, free_food_storage, true },
        // DF's condition counts every stone boulder (economic ones too), so
        // the hold counts them all, with headroom like cloth
        { "plain stone", item_type::BOULDER, -1,
            plain_stone_order, plain_stone_boulder, true },
        // DF's condition counts every corpse piece (bones, skulls), so the
        // hold counts them all, with headroom like cloth
        { "a tannable hide", item_type::CORPSEPIECE, -1,
            hide_order, tannable_hide, true },
        { "a bone the crafters will carve", item_type::CORPSEPIECE, -1,
            bone_order, carvable_bone, true },
        { "tanned leather", item_type::SKIN_TANNED, -1,
            leather_order, [](df::item *) -> bool { return true; }, false },
        // DF's condition counts every plant (food and brewing crops too), so
        // the hold counts them all, with headroom like cloth
        { "a bag-processable plant", item_type::PLANT, -1,
            [](df::manager_order *mo) -> bool { return plant_product_order(mo, "BAG_ITEM"); },
            [](df::item *i) -> bool { return plant_with_product(i, "BAG_ITEM"); }, true },
        { "a slurry plant", item_type::PLANT, -1,
            [](df::manager_order *mo) -> bool { return plant_product_order(mo, "PRESS_PAPER_MAT"); },
            [](df::item *i) -> bool { return plant_with_product(i, "PRESS_PAPER_MAT"); }, true },
        // one cheese job per milk container (Stocks::is_usable_milk); DF's
        // condition counts every misc liquid, so count them all
        { "milk in a container", item_type::LIQUID_MISC, -1,
            [](df::manager_order *mo) -> bool { return mo->job_type == job_type::MakeCheese; },
            Stocks::is_usable_milk, true },
        // the condition is keyed on the LYE material (milk's is mat -1), so
        // the two holds never take each other's marker; DF counts frozen lye
        // too, so count every misc liquid
        { "lye that isn't frozen", item_type::LIQUID_MISC, int16_t(builtin_mats::LYE),
            [](df::manager_order *mo) -> bool { return lye_order(mo); }, usable_lye, true },
    };
    return holds;
}

// Inputs already owed to open orders. queue_need clamped a new order to the
// FREE count of its input only, so with 22 ash in reach and 21 one-time
// lye/potash orders still owing it, Stocks placed another 10 every game day
// and hold_input_orders trimmed each to 1 the same pass (Chantedink 259-09..10,
// run 207: 60 potash + 56 lye orders and ~560 held/released/trimmed lines in
// 30000 df-ai.log lines; the ashery finished ~0.75 a day). Counts every
// one-time order of the hold's kind (held or not) and every active repeating
// one, one input per job left.
int32_t Stocks::input_owed(stock_item::item what)
{
    const char *kind = what == stock_item::ash ? "ash" :
        what == stock_item::wood ? "logs" :
        what == stock_item::coal ? "fuel" : nullptr;
    if (!kind)
        return 0;
    for (auto & h : input_holds())
    {
        if (std::string(h.what) != kind)
            continue;
        int32_t owed = 0;
        for (auto mo : world->manager_orders.all)
        {
            if (!mo || mo->amount_left <= 0 || !h.needs(mo))
                continue;
            if (mo->frequency != workquota_frequency_type::OneTime && !mo->status.bits.active)
                continue;
            owed += mo->amount_left;
        }
        return owed;
    }
    return 0;
}

// The items a hold looks at: the list of its item type (large pots join
// the barrels: they hold food too, though the condition counts barrels only)
static std::vector<df::item *> hold_items(const input_hold & h)
{
    auto list = h.item_type == item_type::WOOD ? items_other_id::WOOD :
        h.item_type == item_type::CLOTH ? items_other_id::CLOTH :
        h.item_type == item_type::BARREL ? items_other_id::BARREL :
        h.item_type == item_type::BOULDER ? items_other_id::BOULDER :
        h.item_type == item_type::CORPSEPIECE ? items_other_id::CORPSEPIECE :
        h.item_type == item_type::SKIN_TANNED ? items_other_id::SKIN_TANNED :
        h.item_type == item_type::PLANT ? items_other_id::PLANT :
        h.item_type == item_type::LIQUID_MISC ? items_other_id::LIQUID_MISC :
        h.item_type == item_type::POWDER_MISC ? items_other_id::POWDER_MISC : items_other_id::BAR;
    std::vector<df::item *> items(world->items.other[list].begin(), world->items.other[list].end());
    if (h.item_type == item_type::BARREL)
    {
        for (auto i : world->items.other[items_other_id::TOOL])
        {
            if (free_food_storage(i))
                items.push_back(i);
        }
    }
    return items;
}

// Inputs a NEW order of a hold's kind may still count on: the hold's own
// rule (free, matching, in the fort's walk group), less what the active
// repeating orders on the same input are promised (hold_input_orders gives
// those first). A placer that sized its order by its stock count instead
// placed orders the hold trimmed back the same pass: Faintbridges 168-169
// (run 449) counted 39 dye ("dye: 39 / 10") while 0-15 dyes were out of a
// busy barrel, so every few game days a Dye cloth order of 16-19 was added
// and cut to 1-2 the next pass (31 orders and 39 trims in 8000 df-ai.log
// lines, ten one-time Dye cloth orders open). add_manager_order then takes
// what is already queued off this.
int32_t Stocks::input_free_in_reach(const char *what)
{
    uint32_t fg = ai.plan.fort_group();
    for (auto & h : input_holds())
    {
        if (std::string(h.what) != what)
            continue;
        int32_t free_usable = 0;
        for (auto i : hold_items(h))
        {
            if (!h.matches(i) || !is_item_free(i))
                continue;
            if (fg && Maps::getWalkableGroup(Items::getPosition(i)) != fg)
                continue;
            free_usable++;
        }
        int32_t promised = 0;
        for (auto mo : world->manager_orders.all)
        {
            if (!mo || mo->amount_left <= 0 || mo->frequency == workquota_frequency_type::OneTime ||
                !mo->status.bits.active || !h.needs(mo))
                continue;
            promised += mo->amount_left;
        }
        return std::max(int32_t(0), free_usable - promised);
    }
    return 0;
}

// What a NEW order of a hold's kind will get once hold_input_orders has
// served every open one-time order ahead of it (oldest first): the free
// inputs in reach less the active repeating orders' share
// (input_free_in_reach) and less every open one-time order's jobs left.
// Brewing sized its orders by the fort-wide free barrel count with no look
// at the other brew orders, so a fresh "Brew drink from plant" of 5-6
// was trimmed to 2-3 the same game day, because a plant order of 21 and a
// fruit order of 3 already owed 24 of the 26 empty barrels in reach
// (Faintbridges 168-09..169-04, run 450: 26 barrel trims in 8000 df-ai.log
// lines, 14 brew orders placed). Same rule as the trim, so a new order fits.
int32_t Stocks::hold_budget(const char *what)
{
    int32_t budget = input_free_in_reach(what);
    for (auto & h : input_holds())
    {
        if (std::string(h.what) != what)
            continue;
        for (auto mo : world->manager_orders.all)
        {
            if (!mo || mo->amount_left <= 0 || mo->frequency != workquota_frequency_type::OneTime || !h.needs(mo))
                continue;
            budget -= mo->amount_left;
        }
        break;
    }
    return budget;
}

// A new order whose input list asks for an empty barrel or pot is cut to
// the barrel hold's budget (on top of what the same order already has
// queued, since add_manager_order takes that off), so the hold never has
// to trim it the pass after it is placed.
void Stocks::clamp_to_hold(color_ostream & out, const df::manager_order_template & tmpl, const std::vector<stock_item::item> & input, int32_t & amount, std::ostream & reason)
{
    if (amount <= 0)
        return;
    bool barrels = std::find(input.begin(), input.end(), stock_item::barrel) != input.end() ||
        std::find(input.begin(), input.end(), stock_item::food_storage) != input.end();
    // Log orders were sized by the fort-wide free log count (charcoal by the
    // fuel need alone), while the logs hold trims to the logs in REACH, so
    // each new one was cut the pass after it was placed (Faintbridges
    // 187-08..09, run 509: charcoal orders of 17, 11, 11, 6, 17 trimmed to
    // 1-6 with 12-32 of 293 logs in reach; ~250 held/released/trimmed lines
    // in 8000 df-ai.log lines).
    bool logs = log_input_order(&tmpl);
    // Dye cloth was capped by input_free_in_reach alone (no look at the
    // one-time Dye cloth orders still owed dye), so each fresh order of 5
    // was trimmed to 4 the next pass (Faintbridges 187-11..12, run 510:
    // #8426, #8428, #8439 5 -> 4). Same budget as the dye hold's trim.
    bool dye = tmpl.job_type == job_type::DyeCloth;
    // Soap from tallow was capped by the lye stock count (frozen lye and lye
    // in a building's barrel too), while the lye hold trims to the free,
    // thawed lye in reach after the open orders, so each fresh soap order
    // was cut to 1-2 the pass it was released (Faintbridges 190-11..12, run
    // 522: #8883 11 -> 1, #8894 14 -> 1, #8896 13 -> 1 ... 13 orders placed
    // and 13 trims in ~2 game months, 145 lye on the map, 1-11 usable).
    bool lye = lye_order(&tmpl);
    if (!barrels && !logs && !dye && !lye)
        return;
    int32_t queued = count_manager_orders(out, tmpl);
    if (barrels)
    {
        int32_t budget = hold_budget("an empty barrel or pot");
        if (amount - queued > budget)
        {
            reason << "not enough empty barrels or pots in reach (" << budget << " left after open orders)\n";
            amount = queued + std::max(int32_t(0), budget);
        }
    }
    if (logs && amount > queued)
    {
        int32_t budget = hold_budget("logs");
        if (amount - queued > budget)
        {
            reason << "not enough logs in reach (" << budget << " left after open orders)\n";
            amount = queued + std::max(int32_t(0), budget);
        }
    }
    if (dye && amount > queued)
    {
        int32_t budget = hold_budget("dye out of a busy barrel");
        if (amount - queued > budget)
        {
            reason << "not enough dye out of a busy barrel in reach (" << budget << " left after open orders)\n";
            amount = queued + std::max(int32_t(0), budget);
        }
    }
    if (lye && amount > queued)
    {
        int32_t budget = hold_budget("lye that isn't frozen");
        if (amount - queued > budget)
        {
            reason << "not enough lye that isn't frozen in reach (" << budget << " left after open orders)\n";
            amount = queued + std::max(int32_t(0), budget);
        }
    }
}

// Plain stone a NEW mason order may still take: free plain boulders in the
// fort's walk group, less what every open plain-stone order owes (one-time
// orders held or not, active repeating ones). hold_input_orders trims a
// one-time order to the free boulders left after the orders ahead of it,
// but queue_need placed its orders with no look at stone, so the slab need
// came back as a fresh order every game day and was trimmed the same pass
// (Chantedink 267-07: orders of 15, 13, 10, 9, 9, 6, 5 slabs each cut to
// 1-3, 12 one-time slab orders open, ~4 held/released/trimmed lines a day).
// Counting the same way as the trim (free only, fort group, all owed
// subtracted) keeps a new order inside what the trim allows.
int32_t Stocks::plain_stone_budget()
{
    uint32_t fg = ai.plan.fort_group();
    int32_t free_c = 0;
    for (auto i : world->items.other[items_other_id::BOULDER])
    {
        if (!plain_stone_boulder(i) || !is_item_free(i))
            continue;
        if (fg && Maps::getWalkableGroup(Items::getPosition(i)) != fg)
            continue;
        free_c++;
    }
    int32_t owed = 0;
    for (auto mo : world->manager_orders.all)
    {
        if (!mo || mo->amount_left <= 0 || !plain_stone_order(mo))
            continue;
        if (mo->frequency != workquota_frequency_type::OneTime && !mo->status.bits.active)
            continue;
        owed += mo->amount_left;
    }
    return free_c - owed;
}

void Stocks::hold_input_orders(color_ostream & out)
{
    uint32_t fg = ai.plan.fort_group();
    for (auto & h : input_holds())
    {
        int32_t total = 0, usable = 0, free_usable = 0;
        for (auto i : hold_items(h))
        {
            if (h.count_all && i->getType() == h.item_type)
                total += i->getStackSize();
            if (!h.matches(i))
                continue;
            if (!h.count_all)
                total++;
            bool free_i = is_item_free(i);
            if ((free_i || i->flags.bits.in_job) &&
                (!fg || Maps::getWalkableGroup(Items::getPosition(i)) == fg))
            {
                usable++;
                if (free_i)
                    free_usable++;
            }
        }
        auto is_hold = [&h](df::manager_order_condition_item *c) -> bool
        {
            return c->item_type == h.item_type && c->compare_type == logic_condition_type::AtLeast &&
                c->mat_type == h.mat_type && c->mat_index == -1 && c->reaction_id == -1;
        };
        int32_t held = 0, released = 0;
        std::ostringstream trimmed;
        // inputs left for orders further down the list (oldest first). Only
        // FREE inputs can start a new job: an input already in a job (the
        // ash order's own job holding the fort's last log) was counted
        // here too, so a 5-left order was released for that one log and DF
        // posted its other jobs, which cancelled "Needs logs" (Onshenlikot
        // 244: one-time ash #11596, 5 left, 1 log in reach and in its job;
        // 11 "Make ash: Needs logs" + 9 "Make wooden bin" in 23000
        // gamelog lines).
        int32_t budget = free_usable;
        // recurring orders already running on the same input come first:
        // dfai-standing-orders releases the owner's Daily stone orders
        // against the same free boulders, and both spent them in full
        // (Chantedink 259-07-14/15: released here for 9 in reach, then the
        // owner's Daily coffins for the same 9; coffin cancels followed)
        int32_t promised = 0;
        for (auto mo : world->manager_orders.all)
        {
            if (!mo || mo->amount_left <= 0 || mo->frequency == workquota_frequency_type::OneTime ||
                !mo->status.bits.active || !h.needs(mo))
                continue;
            if (std::find_if(mo->item_conditions.begin(), mo->item_conditions.end(), is_hold) != mo->item_conditions.end())
                continue;
            promised += mo->amount_left;
        }
        budget = std::max(int32_t(0), budget - promised);
        // leather a strange mood waits on is not for the leather goods orders
        int32_t for_mood = 0;
        if (h.item_type == item_type::SKIN_TANNED)
        {
            for_mood = mood_leather_wanted();
            budget = std::max(int32_t(0), budget - for_mood);
        }
        for (auto mo : world->manager_orders.all)
        {
            if (!mo || mo->amount_left <= 0 || mo->frequency != workquota_frequency_type::OneTime)
                continue;
            bool needs = h.needs(mo);
            // only fuel needs change for the same order (a magma forge was
            // built); any other order's matching condition is someone
            // else's (a player's "if cloth at least N") and is left alone
            if (!needs && std::string(h.what) != "fuel")
                continue;
            auto cond_it = std::find_if(mo->item_conditions.begin(), mo->item_conditions.end(), is_hold);
            // an order that no longer needs the input (a magma forge was
            // built) or whose input is back loses the hold, but only as many
            // orders as there are inputs in reach: releasing every held
            // order for 1-3 logs let all but one post a job that cancelled
            // "Needs logs" (Chantedink 223-224: ~240 per 230000 gamelog
            // lines from charcoal, ash and bolts), and the next dry pass held
            // them all again. The oldest orders go first, so the same ones
            // stay out from pass to pass.
            bool release = !needs;
            if (needs && budget > 0)
            {
                release = true;
                // an order larger than the inputs in reach is cut to them,
                // so it posts no job that can only cancel; Stocks places a
                // new order when more inputs (and the need) come back
                if (int32_t(mo->amount_left) > budget)
                {
                    trimmed << " #" << mo->id << " " << mo->amount_left << " -> " << budget;
                    mo->amount_left = budget;
                }
                budget -= std::max(int32_t(1), int32_t(mo->amount_left));
            }
            if (release)
            {
                if (cond_it != mo->item_conditions.end())
                {
                    delete *cond_it;
                    mo->item_conditions.erase(cond_it);
                    mo->status.bits.active = false;
                    mo->status.bits.validated = false;
                    released++;
                }
                continue;
            }
            // an order already held (condition in place, not active) whose
            // count is only re-stamped is not a new hold: counting it logged
            // "held 1 order(s)" again on every pass where the map's boulder
            // total moved (Chantedink 263-08: 8 "held" lines in 20 days), so
            // log reviews could not tell new holds from re-stamps
            bool had_hold = cond_it != mo->item_conditions.end();
            df::manager_order_condition_item *c;
            if (had_hold)
            {
                c = *cond_it;
            }
            else
            {
                c = df::allocate<df::manager_order_condition_item>();
                c->compare_type = logic_condition_type::AtLeast;
                c->item_type = h.item_type;
                c->item_subtype = -1;
                c->mat_type = h.mat_type;
                c->mat_index = -1;
                c->metal_ore = -1;
                c->min_dimension = -1;
                c->reaction_id = -1;
                c->has_tool_use = tool_uses::NONE;
                c->dye_color = -1;
                c->compare_val = 0;
                mo->item_conditions.push_back(c);
            }
            // DF checks conditions only while an order is "checking". Cloth
            // is woven all the time, so its count gets headroom (a bolt
            // finished between two passes must not meet the condition); it
            // is only raised again once the fort has caught up with it.
            int32_t want = h.count_all ? total + 100 : total + 1;
            bool stale = h.count_all ? (c->compare_val <= total || c->compare_val > total + 200) : c->compare_val != want;
            if (stale || mo->status.bits.active)
            {
                if (!had_hold || mo->status.bits.active)
                    held++;
                if (stale)
                    c->compare_val = want;
                mo->status.bits.active = false;
                mo->status.bits.validated = false;
            }
        }
        if (held && for_mood > 0)
            ai.debug(out, stl_sprintf("stocks: held %d order(s) that need %s: a strange mood waits on %d (%d in reach)", held, h.what, for_mood, usable));
        else if (held && usable > 0)
            ai.debug(out, stl_sprintf("stocks: held %d order(s) that need %s: only %d in reach, kept for the orders ahead (%d on the map)", held, h.what, usable, total));
        else if (held)
            ai.debug(out, stl_sprintf("stocks: held %d order(s) that need %s: none in reach (%d on the map)", held, h.what, total));
        if (released)
            ai.debug(out, stl_sprintf("stocks: released %d held order(s) that need %s: %d in reach again", released, h.what, usable));
        if (!trimmed.str().empty())
            ai.debug(out, stl_sprintf("stocks: trimmed order(s) that need %s to the %d free in reach:%s", h.what, free_usable, trimmed.str().c_str()));
    }

    hold_bar_orders(out, fg);
    hold_mill_orders(out, fg);
    mine_for_bar_orders(out, fg);
    mine_for_fuel_orders(out, fg);
    mine_for_flux_orders(out, fg);
    trim_melt_orders(out, fg);
    trim_ore_reaction_orders(out, fg);
    trim_gem_orders(out, fg);
}

// Melt orders are sized by the melt-designated items counted when they were
// placed (queue_use goblinite, merged into the open order), and nothing
// shrank them when those items went another way: melted by an older melt
// order, traded, carried off, unmarked. Chantedink 240-242: one-time orders
// #10924 (3 left) and #11422 (13 left) with 0 items in ANY_MELT_DESIGNATED;
// DF posted a melt job every game day that cancelled "Melt a metal object:
// Needs melt-designated item" (~50 per 41000 gamelog lines, rising). Trim
// one-time melt orders, newest first, down to the designated items in the
// fort's reach (the same items the goblinite count takes); an order left at
// 0 is retired by the runaway-order pass once no job uses it.
void Stocks::trim_melt_orders(color_ostream & out, uint32_t fg)
{
    int32_t usable = 0;
    for (auto i : world->items.other[items_other_id::ANY_MELT_DESIGNATED])
    {
        if (!i || !i->flags.bits.melt || i->flags.bits.forbid || i->flags.bits.garbage_collect || i->flags.bits.removed)
            continue;
        if (fg && Maps::getWalkableGroup(Items::getPosition(i)) != fg)
            continue;
        usable++;
    }
    std::vector<df::manager_order *> melt;
    int32_t queued = 0;
    for (auto mo : world->manager_orders.all)
    {
        if (!mo || mo->job_type != job_type::MeltMetalObject || mo->frequency != workquota_frequency_type::OneTime || mo->amount_left <= 0)
            continue;
        melt.push_back(mo);
        queued += mo->amount_left;
    }
    if (queued <= usable)
        return;
    int32_t excess = queued - usable;
    std::ostringstream trimmed;
    for (auto it = melt.rbegin(); it != melt.rend() && excess > 0; ++it)
    {
        auto mo = *it;
        int32_t cut = std::min(excess, int32_t(mo->amount_left));
        trimmed << " #" << mo->id << " " << mo->amount_left << " -> " << (mo->amount_left - cut);
        mo->amount_left -= cut;
        excess -= cut;
    }
    ai.debug(out, stl_sprintf("stocks: trimmed melt orders to the %d melt-designated item(s) in reach:%s", usable, trimmed.str().c_str()));
}

// One-time gem orders name one gem ("Cut rose quartz") and were sized by
// the rough gems of it counted when they were placed; nothing shrank them
// when those gems went to a mood, a trade or the Daily cut-any order. Such
// an order with 1 left and no rough gem of its kind on the map posted a job
// every game day that cancelled "Needs gem rough rose quartzes", and
// queue_use_gems places no new gem order while any one-time one is open, so
// it also stopped every other cut (Faintbridges 146: order #730, 0 rough rose
// quartz, 27 cancels per 3000 gamelog lines, ~200 other rough gems uncut;
// 143-08-21 a mood's gem cutting waited on a stale "Cut green jade (1
// remaining)"). Cut one-time single-gem orders, oldest first, to the rough
// gems of that kind in the fort's walk group (free or already in a job); an
// order left at 0 is retired by the runaway-order pass.
void Stocks::trim_gem_orders(color_ostream & out, uint32_t fg)
{
    std::map<int32_t, int32_t> budget;
    bool any_order = false;
    for (auto mo : world->manager_orders.all)
    {
        if (mo && mo->job_type == job_type::CutGems && mo->frequency == workquota_frequency_type::OneTime &&
            mo->amount_left > 0 && mo->mat_type == 0 && mo->mat_index >= 0)
        {
            any_order = true;
            budget[mo->mat_index] = 0;
        }
    }
    if (!any_order)
        return;
    for (auto i : world->items.other[items_other_id::ROUGH])
    {
        if (!i || i->getMaterial() != 0 || !(is_item_free(i) || i->flags.bits.in_job))
            continue;
        auto b = budget.find(i->getMaterialIndex());
        if (b == budget.end())
            continue;
        if (fg && Maps::getWalkableGroup(Items::getPosition(i)) != fg)
            continue;
        b->second++;
    }
    std::ostringstream trimmed;
    for (auto mo : world->manager_orders.all)
    {
        if (!mo || mo->job_type != job_type::CutGems || mo->frequency != workquota_frequency_type::OneTime ||
            mo->amount_left <= 0 || mo->mat_type != 0 || mo->mat_index < 0)
            continue;
        int32_t & left = budget[mo->mat_index];
        if (int32_t(mo->amount_left) > left)
        {
            int32_t to = std::max(int32_t(0), left);
            trimmed << " #" << mo->id << " " << AI::describe_job(mo) << " " << mo->amount_left << " -> " << to;
            mo->amount_left = to;
        }
        left -= mo->amount_left;
    }
    if (!trimmed.str().empty())
        ai.debug(out, "stocks: trimmed gem orders to the rough gems of their kind in reach:" + trimmed.str());
}

// One-time smelter reactions that take boulders ("make bronze bars (use
// ore)": a tin-bearing and a copper-bearing boulder; flux for pig iron and
// steel) are sized by the boulders may_forge_bars counted when it placed
// them, and nothing shrank them when the boulders went to other jobs.
// Chantedink 238-242: order #10666 "Make bronze bars (use ore)" x8, 1 left,
// with 0 tin-bearing boulders on the map; DF posted its job every game day
// and it cancelled "Needs tin-bearing boulders" (2-4 per 3.3 MB of gamelog,
// 52 in the newest slice). Cut one-time boulder reactions, oldest order
// first, to the matching boulders in the fort's walk group (free or already
// in a job); an order left at 0 is retired by the runaway-order pass, and
// may_forge_bars places a new one (or marks a vein) once the ore is back.
static bool reagent_boulder_matches(df::reaction_reagent_itemst *rri, df::item *i)
{
    if (rri->mat_type != -1 && i->getMaterial() != rri->mat_type)
        return false;
    if (rri->mat_index != -1 && i->getMaterialIndex() != rri->mat_index)
        return false;
    if (!rri->reaction_class.empty())
    {
        MaterialInfo mi(i);
        if (!mi.material)
            return false;
        bool found = false;
        for (auto c : mi.material->reaction_class)
        {
            if (*c == rri->reaction_class)
            {
                found = true;
                break;
            }
        }
        if (!found)
            return false;
    }
    if (rri->metal_ore != -1)
    {
        if (i->getMaterial() != 0)
            return false;
        auto & mis = world->raws.inorganics.all[i->getMaterialIndex()]->metal_ore.mat_index;
        if (std::find(mis.begin(), mis.end(), rri->metal_ore) == mis.end())
            return false;
    }
    return true;
}

void Stocks::trim_ore_reaction_orders(color_ostream & out, uint32_t fg)
{
    std::vector<df::item *> boulders;
    bool any_order = false;
    for (auto mo : world->manager_orders.all)
    {
        if (mo && mo->job_type == job_type::CustomReaction && mo->frequency == workquota_frequency_type::OneTime && mo->amount_left > 0)
        {
            any_order = true;
            break;
        }
    }
    if (!any_order)
        return;
    for (auto i : world->items.other[items_other_id::BOULDER])
    {
        if (!i || !(is_item_free(i) || i->flags.bits.in_job))
            continue;
        if (fg && Maps::getWalkableGroup(Items::getPosition(i)) != fg)
            continue;
        boulders.push_back(i);
    }
    // boulders left per reagent for the orders further down the list
    std::map<df::reaction_reagent_itemst *, int32_t> budget;
    std::ostringstream trimmed;
    for (auto mo : world->manager_orders.all)
    {
        if (!mo || mo->job_type != job_type::CustomReaction || mo->frequency != workquota_frequency_type::OneTime || mo->amount_left <= 0)
            continue;
        df::reaction *r = nullptr;
        for (auto rx : world->raws.reactions.reactions)
        {
            if (rx->code == mo->reaction_name)
            {
                r = rx;
                break;
            }
        }
        if (!r)
            continue;
        int32_t can = mo->amount_left;
        std::vector<df::reaction_reagent_itemst *> used;
        for (auto rr : r->reagents)
        {
            auto rri = virtual_cast<df::reaction_reagent_itemst>(rr);
            if (!rri || rri->item_type != item_type::BOULDER)
                continue;
            auto b = budget.find(rri);
            if (b == budget.end())
            {
                int32_t n = 0;
                for (auto i : boulders)
                {
                    if (reagent_boulder_matches(rri, i))
                        n++;
                }
                b = budget.emplace(rri, n).first;
            }
            can = std::min(can, std::max(int32_t(0), b->second) / std::max(int32_t(1), int32_t(rri->quantity)));
            used.push_back(rri);
        }
        if (used.empty())
            continue;
        for (auto rri : used)
            budget[rri] -= can * std::max(int32_t(1), int32_t(rri->quantity));
        if (can < mo->amount_left)
        {
            trimmed << " #" << mo->id << " " << mo->reaction_name << " " << mo->amount_left << " -> " << can;
            mo->amount_left = can;
        }
    }
    if (!trimmed.str().empty())
        ai.debug(out, "stocks: trimmed boulder reaction orders to the boulders in reach:" + trimmed.str());
}

// The metal bars an order's own recipe names: each BAR reagent of a
// CustomReaction with a fixed metal (steel: iron + pig iron; the alloys),
// or one bar of the order's metal for an item forged from bars (mat_type 0,
// an IS_METAL inorganic; smelting and melting make bars, they don't use them).
static std::vector<int32_t> order_bar_metals(df::manager_order *mo)
{
    std::vector<int32_t> metals;
    if (mo->job_type == job_type::CustomReaction)
    {
        for (auto r : world->raws.reactions.reactions)
        {
            if (r->code != mo->reaction_name)
                continue;
            for (auto rr : r->reagents)
            {
                auto ri = virtual_cast<df::reaction_reagent_itemst>(rr);
                if (ri && ri->item_type == item_type::BAR && ri->mat_type == 0 && ri->mat_index != -1)
                    metals.push_back(ri->mat_index);
            }
            break;
        }
        return metals;
    }
    if (mo->job_type == job_type::SmeltOre || mo->job_type == job_type::MeltMetalObject)
        return metals;
    if (mo->mat_type != 0 || mo->mat_index < 0)
        return metals;
    MaterialInfo mi(mo->mat_type, mo->mat_index);
    if (mi.isInorganic() && mi.inorganic->material.flags.is_set(material_flags::IS_METAL))
        metals.push_back(mo->mat_index);
    return metals;
}

// Orders whose metal bars are all gone wait like the orders above. A bar
// that was free when the order was placed is often taken by another forge
// or reaction job first: Chantedink 230-231 kept a one-time steel order
// (placed 230-06-08 with an iron bar on hand) whose iron went elsewhere, and
// DF posted its job for a game year: "Make steel bars: Needs 1 iron bars"
// 96 times in ~72000 gamelog lines, the fort's top cancel, with 0 iron bars
// on the map. Same AtLeast hold (all bars of that metal + 1, back to
// checking), per metal, released oldest order first while free bars of
// that metal in reach last. may_forge_bars still sees the held order as
// "already smelting", so it is not placed twice.
void Stocks::hold_bar_orders(color_ostream & out, uint32_t fg)
{
    std::map<int32_t, int32_t> total, usable;
    for (auto i : world->items.other[items_other_id::BAR])
    {
        if (i->getMaterial() != 0)
            continue;
        int32_t m = i->getMaterialIndex();
        total[m] += i->getStackSize();
        if (is_item_free(i) && (!fg || Maps::getWalkableGroup(Items::getPosition(i)) == fg))
            usable[m]++;
    }
    std::map<int32_t, int32_t> budget = usable;
    auto reserve = repeating_bar_reserve();
    for (auto & r : reserve)
        budget[r.first] -= r.second;
    static std::map<int32_t, int32_t> last_reserve;
    if (reserve != last_reserve)
    {
        std::string names;
        for (auto & r : reserve)
            names += stl_sprintf("%s%d %s", names.empty() ? "" : ", ", r.second, MaterialInfo(0, r.first).toString().c_str());
        ai.debug(out, "stocks: keeping bars for repeating orders that wait on them: " + (names.empty() ? std::string("none") : names));
        last_reserve = reserve;
    }
    int32_t held = 0, released = 0;
    std::set<std::string> held_names;
    for (auto mo : world->manager_orders.all)
    {
        if (!mo || mo->amount_left <= 0 || mo->frequency != workquota_frequency_type::OneTime)
            continue;
        auto metals = order_bar_metals(mo);
        if (metals.empty())
            continue;
        // the first metal this order can't have (the oldest orders take
        // the free bars first)
        int32_t short_of = -1;
        for (auto m : metals)
        {
            if (budget[m] <= 0)
            {
                short_of = m;
                break;
            }
        }
        if (short_of == -1)
        {
            for (auto m : metals)
                budget[m] -= std::max(int32_t(1), int32_t(mo->amount_left));
        }
        auto is_hold = [](df::manager_order_condition_item *c) -> bool
        {
            return c->item_type == item_type::BAR && c->compare_type == logic_condition_type::AtLeast &&
                c->mat_type == 0 && c->mat_index != -1 && c->reaction_id == -1;
        };
        auto cond_it = std::find_if(mo->item_conditions.begin(), mo->item_conditions.end(), is_hold);
        if (short_of == -1)
        {
            if (cond_it != mo->item_conditions.end())
            {
                delete *cond_it;
                mo->item_conditions.erase(cond_it);
                mo->status.bits.active = false;
                mo->status.bits.validated = false;
                released++;
            }
            continue;
        }
        df::manager_order_condition_item *c;
        if (cond_it != mo->item_conditions.end())
        {
            c = *cond_it;
        }
        else
        {
            c = df::allocate<df::manager_order_condition_item>();
            c->compare_type = logic_condition_type::AtLeast;
            c->item_type = item_type::BAR;
            c->item_subtype = -1;
            c->metal_ore = -1;
            c->min_dimension = -1;
            c->reaction_id = -1;
            c->has_tool_use = tool_uses::NONE;
            c->dye_color = -1;
            c->compare_val = 0;
            mo->item_conditions.push_back(c);
        }
        int32_t want = total[short_of] + 1;
        bool stale = c->mat_type != 0 || c->mat_index != short_of || c->compare_val != want;
        if (stale || mo->status.bits.active)
        {
            c->mat_type = 0;
            c->mat_index = short_of;
            c->compare_val = want;
            mo->status.bits.active = false;
            mo->status.bits.validated = false;
            held++;
            held_names.insert(MaterialInfo(0, short_of).toString());
        }
    }
    if (held)
    {
        std::string names;
        for (auto & n : held_names)
            names += (names.empty() ? "" : ", ") + n;
        ai.debug(out, stl_sprintf("stocks: held %d order(s) that need metal bars: none free in reach (%s)", held, names.c_str()));
    }
    if (released)
        ai.debug(out, stl_sprintf("stocks: released %d held order(s) that need metal bars: free bars in reach again", released));
}

// One-time MillPlants orders pinned to one plant (the dye need pins to the
// most plentiful dye plant, the surplus path to the most plentiful other one)
// stay active after the last plant of that kind is milled, and DF posts a
// job that can only cancel: Sculpturebells 128-07, #5896 (9 dimple cup
// mills, 4 left) with 0 dimple cup plants on the map, "Mill dimple cups:
// Needs millable unrotten dimple cup" 98 of 1681 gamelog lines, the fort's
// top cancel (hide root #5958 the same way). input_holds() keys a hold on
// one predicate for every order, so the per-plant case is held here, like
// hold_bar_orders per metal: per (plant type, index), free unrotten plants
// in the fort's walk group, oldest order first; an order larger than what
// is left is cut to it, an order with none left gets an AtLeast condition
// on that plant it can't meet (every plant of it + 1) until plants come
// back. Unpinned mill orders and the player's repeating ones are left alone.
void Stocks::hold_mill_orders(color_ostream & out, uint32_t fg)
{
    typedef std::pair<int16_t, int32_t> mat_t;
    std::map<mat_t, int32_t> total, budget;
    for (auto i : world->items.other[items_other_id::PLANT])
    {
        mat_t m(i->getMaterial(), i->getMaterialIndex());
        total[m] += i->getStackSize();
        if (i->flags.bits.rotten || !is_item_free(i))
            continue;
        if (fg && Maps::getWalkableGroup(Items::getPosition(i)) != fg)
            continue;
        budget[m] += i->getStackSize();
    }
    auto is_hold = [](df::manager_order_condition_item *c) -> bool
    {
        return c->item_type == item_type::PLANT && c->compare_type == logic_condition_type::AtLeast &&
            c->mat_index != -1 && c->reaction_id == -1;
    };
    int32_t held = 0, released = 0;
    std::set<std::string> held_names;
    std::ostringstream trimmed;
    for (auto mo : world->manager_orders.all)
    {
        if (!mo || mo->amount_left <= 0 || mo->frequency != workquota_frequency_type::OneTime ||
            mo->job_type != job_type::MillPlants || mo->mat_index < 0)
            continue;
        mat_t m(mo->mat_type, mo->mat_index);
        int32_t & left = budget[m];
        auto cond_it = std::find_if(mo->item_conditions.begin(), mo->item_conditions.end(), is_hold);
        if (left > 0)
        {
            if (int32_t(mo->amount_left) > left)
            {
                trimmed << " #" << mo->id << " " << mo->amount_left << " -> " << left;
                mo->amount_left = left;
            }
            left -= std::max(int32_t(1), int32_t(mo->amount_left));
            if (cond_it != mo->item_conditions.end())
            {
                delete *cond_it;
                mo->item_conditions.erase(cond_it);
                mo->status.bits.active = false;
                mo->status.bits.validated = false;
                released++;
            }
            continue;
        }
        df::manager_order_condition_item *c;
        if (cond_it != mo->item_conditions.end())
        {
            c = *cond_it;
        }
        else
        {
            c = df::allocate<df::manager_order_condition_item>();
            c->compare_type = logic_condition_type::AtLeast;
            c->item_type = item_type::PLANT;
            c->item_subtype = -1;
            c->metal_ore = -1;
            c->min_dimension = -1;
            c->reaction_id = -1;
            c->has_tool_use = tool_uses::NONE;
            c->dye_color = -1;
            c->compare_val = 0;
            mo->item_conditions.push_back(c);
        }
        int32_t want = total[m] + 1;
        bool stale = c->mat_type != m.first || c->mat_index != m.second || c->compare_val != want;
        if (stale || mo->status.bits.active)
        {
            c->mat_type = m.first;
            c->mat_index = m.second;
            c->compare_val = want;
            mo->status.bits.active = false;
            mo->status.bits.validated = false;
            held++;
            held_names.insert(MaterialInfo(m.first, m.second).toString());
        }
    }
    if (held)
    {
        std::string names;
        for (auto & n : held_names)
            names += (names.empty() ? "" : ", ") + n;
        ai.debug(out, stl_sprintf("stocks: held %d mill order(s): none of their plant free in reach (%s)", held, names.c_str()));
    }
    if (released)
        ai.debug(out, stl_sprintf("stocks: released %d held mill order(s): their plant is in reach again", released));
    if (!trimmed.str().empty())
        ai.debug(out, "stocks: trimmed mill order(s) to the plants free in reach:" + trimmed.str());
}

// Ore for the bars open orders wait on (owner, RALPH Q11: "mine and smelt
// bars if that is needed. via manager orders is best"). df-ai mines a vein
// only when one of its OWN stock needs reaches may_forge_bars; the player's
// standing orders (keep-10 steel armour, copper chain) never do, so at
// Chantedink 233-234 eleven steel/iron/copper orders waited on 0 bars with
// 2 iron ore and 0 copper ore boulders in reach while thousands of vein tiles
// sat in the rock, and no vein was dug for a game year after the vein list
// came back on load. Once a game day: every open order (one-time or
// repeating) whose recipe needs bars of a metal with none free in reach asks
// for that metal's ore (an alloy or steel: the bar reagents of a reaction
// that makes it, up to 3 steps down); while fewer than 10 boulders of those
// ores are free in reach and no vein of them is still being dug, the nearest
// vein of the first ore the map has is marked. Smelting stays with the
// orders (they smelt from the boulders).
static void ores_for_metal(Stocks & st, int32_t metal, int depth, std::set<int32_t> & seen, std::vector<int32_t> & ores)
{
    if (depth > 3 || !seen.insert(metal).second)
        return;
    if (metal >= 0 && size_t(metal) < st.simple_metal_ores.size() && !st.simple_metal_ores.at(metal).empty())
    {
        for (auto o : st.simple_metal_ores.at(metal))
            ores.push_back(o);
        return;
    }
    for (auto r : world->raws.reactions.reactions)
    {
        bool makes = false;
        for (auto rp : r->products)
        {
            auto rpi = virtual_cast<df::reaction_product_itemst>(rp);
            if (rpi && rpi->item_type == item_type::BAR && rpi->mat_type == 0 && rpi->mat_index == metal)
            {
                makes = true;
                break;
            }
        }
        if (!makes)
            continue;
        for (auto rr : r->reagents)
        {
            auto ri = virtual_cast<df::reaction_reagent_itemst>(rr);
            if (ri && ri->item_type == item_type::BAR && ri->mat_type == 0 && ri->mat_index != -1)
                ores_for_metal(st, ri->mat_index, depth + 1, seen, ores);
        }
    }
}

void Stocks::mine_for_bar_orders(color_ostream & out, uint32_t fg)
{
    if (!ai.plan.should_search_for_metal || ai.plan.map_veins.empty())
        return;
    int32_t day = *cur_year * 336 + *cur_year_tick / 1200;
    if (day == last_mine_for_orders)
        return;
    last_mine_for_orders = day;

    auto in_reach = [fg](df::item *i) -> bool
    {
        return !fg || Maps::getWalkableGroup(Items::getPosition(i)) == fg;
    };
    std::map<int32_t, int32_t> usable;
    for (auto i : world->items.other[items_other_id::BAR])
    {
        if (i->getMaterial() == 0 && is_item_free(i) && in_reach(i))
            usable[i->getMaterialIndex()] += i->getStackSize();
    }
    std::map<int32_t, int32_t> short_metals; // metal -> orders waiting on it
    for (auto mo : world->manager_orders.all)
    {
        if (!mo || (mo->frequency == workquota_frequency_type::OneTime && mo->amount_left <= 0))
            continue;
        for (auto m : order_bar_metals(mo))
        {
            if (usable[m] <= 0)
                short_metals[m]++;
        }
    }
    if (short_metals.empty())
        return;

    std::map<int32_t, int32_t> boulders;
    for (auto i : world->items.other[items_other_id::BOULDER])
    {
        if (i->getMaterial() == 0 && is_metal_ore(i) && is_item_free(i) && in_reach(i))
            boulders[i->getMaterialIndex()]++;
    }

    for (auto & sm : short_metals)
    {
        std::set<int32_t> seen;
        std::vector<int32_t> ores;
        ores_for_metal(*this, sm.first, 0, seen, ores);
        if (ores.empty())
            continue;
        int32_t have = 0;
        bool digging = false;
        for (auto o : ores)
        {
            have += boulders[o];
            if (ai.plan.prune_vein_queue(out, o) > 0)
                digging = true;
        }
        if (digging || have >= 10)
            continue;
        for (auto o : ores)
        {
            if (!ai.plan.map_veins.count(o))
                continue;
            size_t before = ai.plan.map_veins.at(o).size();
            int32_t got = ai.plan.dig_vein(out, o, 10 - have);
            size_t after = ai.plan.map_veins.count(o) ? ai.plan.map_veins.at(o).size() : 0;
            if (after < before)
            {
                ai.debug(out, stl_sprintf("stocks: mining %s for %d order(s) that need %s bars: %d boulder(s) of its ores in reach, ~%d expected from the vein", MaterialInfo(0, o).toString().c_str(), sm.second, MaterialInfo(0, sm.first).toString().c_str(), have, got));
                break;
            }
        }
    }
}

// Fuel for the orders that wait on it (owner, RALPH Q12: "mine up some coal
// and such. keep digging. its there somewhere"). The owner's smelt orders
// (and df-ai's own fuel holds) wait on an "at least N coal bars" condition,
// but df-ai mined bituminous coal / lignite only from its OWN small coal
// need, so once the charcoal ran low the smelters stopped for good while
// Chantedink had ~9600 coal vein tiles at the fort's own levels (z152-173).
// Once a game day: if any open order's AtLeast/GreaterThan BAR COAL condition
// is above the free coal bars in reach, fewer than 10 raw coke boulders are
// free in reach and no raw coke vein is still queued, mark the nearest raw
// coke vein. queue_use_raw_coke turns the boulders into coke.
void Stocks::mine_for_fuel_orders(color_ostream & out, uint32_t fg)
{
    if (ai.plan.map_veins.empty())
        return;
    int32_t day = *cur_year * 336 + *cur_year_tick / 1200;
    if (day == last_mine_for_fuel)
        return;
    last_mine_for_fuel = day;

    auto in_reach = [fg](df::item *i) -> bool
    {
        return !fg || Maps::getWalkableGroup(Items::getPosition(i)) == fg;
    };
    int32_t coal = 0;
    for (auto i : world->items.other[items_other_id::BAR])
    {
        if (i->getMaterial() == builtin_mats::COAL && is_item_free(i) && in_reach(i))
            coal += i->getStackSize();
    }
    int32_t need = 0, orders = 0;
    for (auto mo : world->manager_orders.all)
    {
        if (!mo || (mo->frequency == workquota_frequency_type::OneTime && mo->amount_left <= 0))
            continue;
        for (auto c : mo->item_conditions)
        {
            if (c->item_type != item_type::BAR || c->mat_type != builtin_mats::COAL)
                continue;
            int32_t v;
            if (c->compare_type == logic_condition_type::AtLeast)
                v = c->compare_val;
            else if (c->compare_type == logic_condition_type::GreaterThan)
                v = c->compare_val + 1;
            else
                continue;
            if (coal < v)
            {
                need = std::max(need, v);
                orders++;
                break;
            }
        }
    }
    if (!orders)
        return;

    is_raw_coke(0); // populate raw_coke / raw_coke_inv
    for (auto & rc : raw_coke)
    {
        if (ai.plan.prune_vein_queue(out, rc.first) > 0)
            return; // still digging one
    }
    int32_t have = 0;
    for (auto i : world->items.other[items_other_id::BOULDER])
    {
        if (i->getMaterial() == 0 && !is_raw_coke(i).empty() && is_item_free(i) && in_reach(i))
            have++;
    }
    if (have >= 10)
        return;
    for (auto & rc : raw_coke)
    {
        if (!ai.plan.map_veins.count(rc.first))
            continue;
        size_t before = ai.plan.map_veins.at(rc.first).size();
        int32_t got = ai.plan.dig_vein(out, rc.first, 10 - have);
        size_t after = ai.plan.map_veins.count(rc.first) ? ai.plan.map_veins.at(rc.first).size() : 0;
        if (after < before)
        {
            ai.debug(out, stl_sprintf("stocks: mining %s for %d order(s) waiting on fuel: %d coal bar(s) in reach, they want %d; %d raw coke boulder(s) in reach, ~%d expected from the vein", MaterialInfo(0, rc.first).toString().c_str(), orders, coal, need, have, got));
            return;
        }
    }
    static int32_t last_none_day = -1000;
    if (day - last_none_day >= 28)
    {
        last_none_day = day;
        ai.debug(out, stl_sprintf("stocks: %d order(s) wait on fuel (%d coal bar(s) in reach, they want %d) and no raw coke vein is left to mine", orders, coal, need));
    }
}

// Flux for the orders that wait on it (owner, RALPH Q11/Q12: "mine and
// smelt bars if that is needed ... keep digging"). Pig iron and steel (the
// owner's standing orders, df-ai's own alloy orders) gate on "at least N
// FLUX boulders", and nothing ever mined flux: once the loose limestone /
// dolomite from early digging was used or lay out of reach, the steel chain
// stopped for good (Faintbridges 194: 2 flux boulders free in reach, 219
// iron and 12 pig iron bars, 268 coal, both orders held on flux alone; 59
// calcite vein tiles still in the rock by the fort). Once a game day: if an
// open order's AtLeast/GreaterThan BOULDER FLUX condition is above the free
// flux boulders in reach and no flux vein is still queued, mark the nearest
// flux mineral vein (calcite, marble or any FLUX-class vein).
static bool inorganic_is_flux(int32_t idx)
{
    auto ino = df::inorganic_raw::find(idx);
    if (!ino)
        return false;
    for (auto rc : ino->material.reaction_class)
    {
        if (rc && *rc == "FLUX")
            return true;
    }
    return false;
}

void Stocks::mine_for_flux_orders(color_ostream & out, uint32_t fg)
{
    int32_t day = *cur_year * 336 + *cur_year_tick / 1200;
    if (day == last_mine_for_flux)
        return;
    last_mine_for_flux = day;

    auto in_reach = [fg](df::item *i) -> bool
    {
        return !fg || Maps::getWalkableGroup(Items::getPosition(i)) == fg;
    };
    int32_t flux = 0;
    for (auto i : world->items.other[items_other_id::BOULDER])
    {
        if (i->getMaterial() == 0 && inorganic_is_flux(i->getMaterialIndex()) && is_item_free(i) && in_reach(i))
            flux++;
    }
    int32_t need = 0, orders = 0;
    for (auto mo : world->manager_orders.all)
    {
        if (!mo || (mo->frequency == workquota_frequency_type::OneTime && mo->amount_left <= 0))
            continue;
        for (auto c : mo->item_conditions)
        {
            if (c->item_type != item_type::BOULDER || c->reaction_class != "FLUX")
                continue;
            int32_t v;
            if (c->compare_type == logic_condition_type::AtLeast)
                v = c->compare_val;
            else if (c->compare_type == logic_condition_type::GreaterThan)
                v = c->compare_val + 1;
            else
                continue;
            if (flux < v)
            {
                need = std::max(need, v);
                orders++;
                break;
            }
        }
    }
    if (!orders)
        return;

    std::vector<int32_t> mats;
    for (size_t m = 0; m < world->raws.inorganics.all.size(); m++)
    {
        if (inorganic_is_flux(int32_t(m)))
            mats.push_back(int32_t(m));
    }
    for (auto m : mats)
    {
        if (ai.plan.prune_vein_queue(out, m) > 0)
            return; // still digging one
    }
    int32_t want = std::max(need, 10) - flux;
    for (auto m : mats)
    {
        if (!ai.plan.map_veins.count(m))
            continue;
        size_t before = ai.plan.map_veins.at(m).size();
        int32_t got = ai.plan.dig_vein(out, m, want);
        size_t after = ai.plan.map_veins.count(m) ? ai.plan.map_veins.at(m).size() : 0;
        if (after < before)
        {
            ai.debug(out, stl_sprintf("stocks: mining %s for %d order(s) waiting on flux: %d flux boulder(s) in reach, they want %d; ~%d expected from the vein", MaterialInfo(0, m).toString().c_str(), orders, flux, need, got));
            return;
        }
    }
    static int32_t last_none_day = -1000;
    if (day - last_none_day >= 28)
    {
        last_none_day = day;
        ai.debug(out, stl_sprintf("stocks: %d order(s) wait on flux (%d flux boulder(s) in reach, they want %d) and no flux vein is left to mine", orders, flux, need));
    }
}

// smelt metal ores
void Stocks::queue_use_metal_ore(color_ostream & out, int32_t amount, std::ostream & reason)
{
    // make coke from bituminous coal has priority if there isn't a magma smelter
    // find(), not at(): the mood handler can call this before the stocks pass
    // has counted (right after a load or hot-install), and at() aborted DF
    auto free_of = [this](stock_item::item k) -> int32_t
    {
        auto it = count_free.find(k);
        return it == count_free.end() ? 0 : it->second;
    };
    auto watch_raw_coke = Watch.WatchStock.find(stock_item::raw_coke);
    if (world->buildings.other[buildings_other_id::FURNACE_SMELTER_MAGMA].empty() &&
        watch_raw_coke != Watch.WatchStock.end() &&
        free_of(stock_item::raw_coke) > watch_raw_coke->second &&
        free_of(stock_item::coal) < 100)
    {
        reason << "making coal instead";
        return;
    }

    // Only ore the fort can walk to. At Chantedink 207 the last unit of
    // SmeltOre order 4310 wanted the one magnetite boulder, which lay on an
    // unwalkable cavern tile (group 0): its job was cancelled "Needs
    // magnetite" ~130 times per 60000 gamelog lines, and because any
    // SmeltOre order counted as "already smelting", 108 tetrahedrite, 31
    // malachite, 30 galena, 13 limonite and 12 hematite boulders sat
    // unsmelted for years. A smelt order whose ore is all out of reach is
    // now held (an item condition it can't meet until more of that ore
    // turns up, as hold_rawglass_orders does) and no longer blocks the rest;
    // the hold is lifted as soon as a reachable boulder of its ore exists.
    uint32_t fg = ai.plan.fort_group();
    auto in_reach = [fg](df::item *i) -> bool
    {
        return !fg || Maps::getWalkableGroup(Items::getPosition(i)) == fg;
    };
    int32_t held = 0, released = 0;
    bool smelting = false;
    for (auto mo : world->manager_orders.all)
    {
        if (mo->job_type != job_type::SmeltOre || mo->amount_left <= 0)
            continue;
        // A repeating smelt order is the player's (or dfai-standing-orders'
        // copy of the player's library): it carries its own ore gate
        // ("at least 5 hematite boulders") and DF re-checks it every day.
        // The hold below finds that gate as "its" AtLeast BOULDER condition
        // and deleted it whenever a boulder was in reach (or rewrote it to
        // all + 1): at Chantedink 240 all 16 of the owner's Daily smelt
        // orders had lost their 5-boulder gate (4 had none, 12 read
        // "at least 1"). Like hold_bar_orders and hold_input_orders, hold
        // only one-time orders; a repeating one still counts as smelting so
        // df-ai doesn't queue a second smelt beside the player's.
        if (mo->frequency != workquota_frequency_type::OneTime)
        {
            if (!smelting)
                reason << "already smelting ore: " << AI::describe_job(mo) << " (repeating order)";
            smelting = true;
            continue;
        }
        if (mo->mat_type != 0 || mo->mat_index < 0)
        {
            if (!smelting)
                reason << "already smelting ore: " << AI::describe_job(mo) << " (" << mo->amount_left << " remaining)";
            smelting = true;
            continue;
        }
        int32_t total = 0, usable = 0;
        for (auto i : world->items.other[items_other_id::BOULDER])
        {
            if (i->getMaterial() != 0 || i->getMaterialIndex() != mo->mat_index)
                continue;
            total++;
            if ((is_item_free(i) || i->flags.bits.in_job) && in_reach(i))
                usable++;
        }
        auto cond_it = std::find_if(mo->item_conditions.begin(), mo->item_conditions.end(), [mo](df::manager_order_condition_item *c) -> bool
        {
            return c->item_type == item_type::BOULDER && c->mat_type == 0 && c->mat_index == mo->mat_index &&
                c->compare_type == logic_condition_type::AtLeast;
        });
        if (usable > 0)
        {
            if (cond_it != mo->item_conditions.end())
            {
                delete *cond_it;
                mo->item_conditions.erase(cond_it);
                mo->status.bits.active = false;
                mo->status.bits.validated = false;
                released++;
            }
            if (!smelting)
                reason << "already smelting ore: " << AI::describe_job(mo) << " (" << mo->amount_left << " remaining)";
            smelting = true;
            continue;
        }
        df::manager_order_condition_item *c;
        if (cond_it != mo->item_conditions.end())
        {
            c = *cond_it;
        }
        else
        {
            c = df::allocate<df::manager_order_condition_item>();
            c->compare_type = logic_condition_type::AtLeast;
            c->item_type = item_type::BOULDER;
            c->item_subtype = -1;
            c->mat_type = 0;
            c->mat_index = mo->mat_index;
            c->metal_ore = -1;
            c->min_dimension = -1;
            c->reaction_id = -1;
            c->has_tool_use = tool_uses::NONE;
            c->dye_color = -1;
            c->compare_val = 0;
            mo->item_conditions.push_back(c);
        }
        // DF checks conditions only while an order is "checking": send it
        // back there or an active order keeps posting its job.
        if (c->compare_val != total + 1 || mo->status.bits.active)
        {
            c->compare_val = total + 1;
            mo->status.bits.active = false;
            mo->status.bits.validated = false;
            held++;
        }
    }
    if (held)
        ai.debug(out, stl_sprintf("stocks: held %d smelt order(s): their ore lies where no dwarf can reach", held));
    if (released)
        ai.debug(out, stl_sprintf("stocks: released %d held smelt order(s): their ore is in reach again", released));
    if (smelting)
        return;
    if (events.each_exclusive<ManagerOrderExclusive>([&reason](const ManagerOrderExclusive *excl) -> bool
    {
        if (excl->tmpl.job_type == job_type::SmeltOre)
        {
            reason << "already smelting ore: " << AI::describe_job(&excl->tmpl) << " (" << excl->amount << " remaining)";
            return true;
        }
        return false;
    }))
    {
        return;
    }

    df::item *base = nullptr;
    for (auto i : world->items.other[items_other_id::BOULDER])
    {
        if (is_metal_ore(i) && is_item_free(i) && in_reach(i))
        {
            base = i;
            break;
        }
    }
    if (!base)
    {
        reason << "could not find metal ore";
        return;
    }

    int32_t this_amount = 0;
    for (auto i : world->items.other[items_other_id::BOULDER])
    {
        if (i->getMaterial() == base->getMaterial() && i->getMaterialIndex() == base->getMaterialIndex() && is_item_free(i) && in_reach(i))
        {
            this_amount++;
        }
    }

    if (amount > this_amount)
        amount = this_amount;
    if (amount >= 10)
        amount = amount * 3 / 4;
    if (amount > 30)
        amount = 30;

    if (world->buildings.other[buildings_other_id::FURNACE_SMELTER_MAGMA].empty())
    {
        // count_free has no coal entry until the stocks pass has counted it
        // (the mood handler can get here first): .at() threw and crashed DF
        auto coal = count_free.find(stock_item::coal);
        amount = std::min(amount, coal == count_free.end() ? 0 : coal->second);
        if (amount <= 0)
        {
            reason << "not enough coal";
            return;
        }
    }

    df::manager_order_template tmpl;
    tmpl.job_type = job_type::SmeltOre;
    tmpl.item_type = item_type::NONE;
    tmpl.item_subtype = -1;
    tmpl.mat_type = base->getMaterial();
    tmpl.mat_index = base->getMaterialIndex();
    add_manager_order(out, tmpl, amount, reason);
}

// bituminous_coal -> coke
void Stocks::queue_use_raw_coke(color_ostream & out, int32_t amount, std::ostream & reason)
{
    is_raw_coke(0); // populate raw_coke_inv
    for (auto mo : world->manager_orders.all)
    {
        if (mo->job_type == job_type::CustomReaction && raw_coke_inv.count(mo->reaction_name))
        {
            reason << "already using raw coke: " << AI::describe_job(mo) << " (" << mo->amount_left << " remaining)";
            return;
        }
    }
    if (events.each_exclusive<ManagerOrderExclusive>([this, &reason](const ManagerOrderExclusive *excl) -> bool
    {
        if (excl->tmpl.job_type == job_type::CustomReaction && raw_coke_inv.count(excl->tmpl.reaction_name))
        {
            reason << "already using raw coke: " << AI::describe_job(&excl->tmpl) << " (" << excl->amount << " remaining)";
            return true;
        }
        return false;
    }))
    {
        return;
    }

    std::string reaction;
    df::item *base = nullptr;
    for (auto i : world->items.other[items_other_id::BOULDER])
    {
        reaction = is_raw_coke(i);
        if (!reaction.empty() && is_item_free(i))
        {
            base = i;
            break;
        }
    }
    if (!base)
    {
        reason << "could not find raw coke";
        return;
    }

    int32_t this_amount = 0;
    for (auto i : world->items.other[items_other_id::BOULDER])
    {
        if (i->getMaterial() == base->getMaterial() && i->getMaterialIndex() == base->getMaterialIndex() && is_item_free(i))
        {
            this_amount++;
        }
    }

    if (amount > this_amount)
        amount = this_amount;
    if (amount >= 10)
        amount = amount * 3 / 4;
    if (amount > 30)
        amount = 30;

    if (world->buildings.other[buildings_other_id::FURNACE_SMELTER_MAGMA].empty())
    {
        // need at least 1 unit of fuel to bootstrap
        if (!count_free.count(stock_item::coal) || count_free.at(stock_item::coal) <= 0)
        {
            reason << "need coal or charcoal";
            return;
        }
    }

    df::manager_order_template tmpl;
    tmpl.job_type = job_type::CustomReaction;
    tmpl.reaction_name = reaction;
    tmpl.item_type = item_type::NONE;
    tmpl.item_subtype = -1;
    tmpl.mat_type = -1;
    tmpl.mat_index = -1;
    add_manager_order(out, tmpl, amount, reason);
}
