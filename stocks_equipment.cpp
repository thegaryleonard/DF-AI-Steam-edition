#include "ai.h"
#include "df/squad.h"
#include "df/squad_position.h"
#include "df/squad_uniform_spec.h"
#include "df/historical_entity.h"
#include "stocks.h"
#include "event_manager.h"

#include "modules/Materials.h"

#include "df/entity_raw.h"
#include "df/historical_entity.h"
#include "df/inorganic_raw.h"
#include "df/item_armorst.h"
#include "df/item_glovesst.h"
#include "df/item_helmst.h"
#include "df/item_pantsst.h"
#include "df/item_shieldst.h"
#include "df/item_shoesst.h"
#include "df/item_weaponst.h"
#include "df/itemdef_armorst.h"
#include "df/itemdef_glovesst.h"
#include "df/itemdef_helmst.h"
#include "df/itemdef_pantsst.h"
#include "df/itemdef_shieldst.h"
#include "df/itemdef_shoesst.h"
#include "df/itemdef_weaponst.h"
#include "df/manager_order.h"
#include "df/manager_order_template.h"
#include "df/strain_type.h"
#include "df/plotinfost.h"
#include "df/world.h"

REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

// forge weapons
void Stocks::queue_need_weapon(color_ostream & out, stock_item::item stock_item, int32_t needed, std::ostream & reason, df::job_skill skill, bool training, bool ranged, bool digger)
{
    // tools before weapons while fewer than 2 spare (it waited for none at
    // all, and 2 axes for 183 dwarves never looked short)
    bool few_picks = count_free.at(stock_item::pick) < 2 && !cant_pickaxe;
    bool few_axes = count_free.at(stock_item::axe) < 2;
    bool need_picks_or_axes = few_picks || few_axes;
    if (skill == job_skill::NONE && !training && need_picks_or_axes && !ranged)
    {
        reason << "need more ";
        if (few_picks)
        {
            reason << "picks";
        }
        if (few_axes)
        {
            if (few_picks)
            {
                reason << " and ";
            }
            reason << "axes";
        }
        return;
    }

    auto search = [&](const std::vector<int16_t> & idefs, df::material_flags pref)
    {
        for (auto id : idefs)
        {
            df::itemdef_weaponst *idef = df::itemdef_weaponst::find(id);
            if (skill != job_skill::NONE && (ranged ? idef->skill_ranged : idef->skill_melee) != skill)
                continue;
            if (ranged == (idef->skill_ranged == job_skill::NONE))
                continue;
            if (idef->flags.is_set(weapon_flags::TRAINING) != training)
                continue;

            int32_t cnt = needed;

            for (auto item : world->items.other[items_other_id::WEAPON])
            {
                df::item_weaponst *i = virtual_cast<df::item_weaponst>(item);
                if (i->subtype->subtype == idef->subtype && is_item_free(i))
                {
                    cnt--;
                }
            }
            if (cnt <= 0)
            {
                continue;
            }

            for (auto mo : world->manager_orders.all)
            {
                if (mo->job_type == job_type::MakeWeapon && mo->item_subtype == idef->subtype)
                {
                    cnt -= mo->amount_left;
                }
            }
            events.each_exclusive<ManagerOrderExclusive>([&cnt, idef](const ManagerOrderExclusive *excl) -> bool
            {
                if (excl->tmpl.job_type == job_type::MakeWeapon && excl->tmpl.item_subtype == idef->subtype)
                {
                    cnt -= excl->amount;
                }
                return false;
            });

            if (cnt <= 0)
            {
                reason << "already have manager order for " << idef->name << "\n";
                continue;
            }

            if (training || ranged)
            {
                df::manager_order_template tmpl;
                tmpl.job_type = job_type::MakeWeapon;
                tmpl.item_type = item_type::NONE;
                tmpl.item_subtype = idef->subtype;
                tmpl.mat_index = -1;
                tmpl.material_category.bits.wood = true;
                add_manager_order(out, tmpl, cnt, reason);

                if (training || (ranged && need_picks_or_axes))
                {
                    continue;
                }
            }

            int32_t need_bars = idef->material_size / 3; // need this many bars to forge one idef item
            if (need_bars < 1)
                need_bars = 1;

            bool able = queue_need_forge(out, pref, need_bars, stock_item, job_type::MakeWeapon, [&](const std::map<int32_t, int32_t> & potential_bars, const std::map<int32_t, int32_t> & cur_bars, int32_t & chosen_type) -> bool
            {
                std::vector<int32_t> best;
                best.insert(best.end(), metal_pref.at(pref).begin(), metal_pref.at(pref).end());
                if (ranged)
                {
                    best.erase(std::remove_if(best.begin(), best.end(), [](int32_t mat) -> bool
                    {
                        // Safety feature: don't waste candy on ranged weapons.
                        return world->raws.inorganics.all[mat]->flags.is_set(inorganic_flags::SPECIAL);
                    }), best.end());

                    std::sort(best.begin(), best.end(), [](int32_t a, int32_t b) -> bool
                    {
                        // Sort ranged weapons based on the lightest metal.
                        return world->raws.inorganics.all[a]->material.solid_density < world->raws.inorganics.all[b]->material.solid_density;
                    });
                }
                else if (idef->flags.is_set(weapon_flags::HAS_EDGE_ATTACK))
                {
                    std::sort(best.begin(), best.end(), [](int32_t a, int32_t b) -> bool
                    {
                        // All weapons grade metals except adamantine will skip this if statement.
                        if (world->raws.inorganics.all[a]->material.strength.max_edge != world->raws.inorganics.all[b]->material.strength.max_edge)
                        {
                            return world->raws.inorganics.all[a]->material.strength.max_edge > world->raws.inorganics.all[b]->material.strength.max_edge;
                        }

                        // Sort edged weapons based on the blade strength.
                        return world->raws.inorganics.all[a]->material.strength.fracture[strain_type::SHEAR] > world->raws.inorganics.all[a]->material.strength.fracture[strain_type::SHEAR];
                    });
                }
                else
                {
                    std::sort(best.begin(), best.end(), [](int32_t a, int32_t b) -> bool
                    {
                        // Sort blunt weapons based on the heaviest metal.
                        return world->raws.inorganics.all[a]->material.solid_density > world->raws.inorganics.all[b]->material.solid_density;
                    });
                }

                // soldiers in copper today beat soldiers in iron "some day": take the
                // best metal with bars in hand (potential_bars also counts unsmelted
                // ore), and only wait (below) when none is
                for (auto mi : best)
                {
                    if (potential_bars.count(mi) && cur_bars.count(mi) && cur_bars.at(mi) >= need_bars)
                    {
                        chosen_type = mi;
                        return true;
                    }
                }
                for (auto mi : best)
                {

                    std::ostringstream may_forge_reason;
                    if (may_forge_bars(out, mi, may_forge_reason, need_bars) >= 150)
                    {
                        reason << may_forge_reason.str();
                        return false;
                    }
                }
                return false;
            }, reason, item_type::NONE, idef->subtype);

            if (digger && !able && ai.plan.should_search_for_metal)
            {
                cant_pickaxe = true;
            }
        }
    };

    auto & ue = plotinfo->main.fortress_entity->entity_raw->equipment;
    if (digger)
    {
        cant_pickaxe = false;
        search(ue.digger_id, material_flags::ITEMS_DIGGER);
    }
    else
    {
        search(ue.weapon_id, material_flags::ITEMS_WEAPON);
    }
}

template<typename D>
static bool is_armordef_metal(D *d) { return d->props.flags.is_set(armor_general_flags::METAL); }

// Soldiers still waiting for a piece of uniform in this slot: the spare-stock
// target (a few per 100 dwarves) never covered an army of 114, and with 222
// iron bars in hand 60 soldiers went without body armor.
static int32_t unfilled_uniform_slots(df::uniform_category cat)
{
    int32_t n = 0;
    for (auto sqid : plotinfo->main.fortress_entity->squads)
    {
        auto sq = df::squad::find(sqid);
        if (!sq)
            continue;
        for (auto pos : sq->positions)
        {
            if (!pos || pos->occupant == -1)
                continue;
            for (auto spec : pos->equipment.uniform[cat])
            {
                if (spec && spec->assigned.empty())
                    n++;
            }
        }
    }
    return n;
}

static df::uniform_category slot_of(stock_item::item what)
{
    switch (what)
    {
    case stock_item::armor_torso: return uniform_category::body;
    case stock_item::armor_head: return uniform_category::head;
    case stock_item::armor_legs: return uniform_category::pants;
    case stock_item::armor_hands: return uniform_category::gloves;
    case stock_item::armor_feet: return uniform_category::shoes;
    case stock_item::armor_shield: return uniform_category::shield;
    default: return uniform_category::body;
    }
}

// Squad positions whose weapon is a ranged one (a crossbow subtype, or
// "individual choice: ranged") and still has nothing assigned
int32_t dfai_unfilled_ranged()
{
    int32_t n = 0;
    for (auto sqid : plotinfo->main.fortress_entity->squads)
    {
        auto sq = df::squad::find(sqid);
        if (!sq)
            continue;
        for (auto pos : sq->positions)
        {
            if (!pos || pos->occupant == -1)
                continue;
            for (auto spec : pos->equipment.uniform[uniform_category::weapon])
            {
                if (!spec || !spec->assigned.empty())
                    continue;
                bool ranged = spec->indiv_choice.bits.ranged;
                if (spec->item_subtype != -1)
                {
                    auto def = df::itemdef_weaponst::find(spec->item_subtype);
                    ranged = def && def->skill_ranged != job_skill::NONE;
                }
                if (ranged)
                    n++;
            }
        }
    }
    return n;
}

// soldiers short of uniform pieces for an armor stock item (used by num_needed)
int32_t dfai_unfilled_armor(stock_item::item what)
{
    return unfilled_uniform_slots(slot_of(what));
}

// Soldiers with no quiver (squad has ammunition), backpack (squad carries
// food) or flask (squad carries water) assigned, for num_needed. A flat
// "keep 2 spare" filled these two at a time: Chantedink 229 had 150 of 177
// positions with no backpack, 95 with no flask, 21 crossbowmen with no
// quiver (so no bolts), while 2446 tanned hides lay in stock.
int32_t dfai_unfilled_supply(stock_item::item what)
{
    int32_t n = 0;
    for (auto sqid : plotinfo->main.fortress_entity->squads)
    {
        auto sq = df::squad::find(sqid);
        if (!sq)
            continue;
        bool wants = false;
        switch (what)
        {
        case stock_item::quiver: wants = !sq->ammo.ammunition.empty(); break;
        case stock_item::backpack: wants = sq->supplies.carry_food > 0; break;
        case stock_item::flask: wants = sq->supplies.carry_water > squad_water_level_type::NoWater; break;
        default: break;
        }
        if (!wants)
            continue;
        for (auto pos : sq->positions)
        {
            if (!pos || pos->occupant == -1)
                continue;
            int32_t have = what == stock_item::quiver ? pos->equipment.quiver :
                what == stock_item::backpack ? pos->equipment.backpack : pos->equipment.flask;
            if (have == -1)
                n++;
        }
    }
    return n;
}

template<typename D, typename I>
static void queue_need_armor_helper(AI & ai, color_ostream & out, stock_item::item what, const std::vector<int16_t> & idefs, df::job_type job, std::ostream & reason, int32_t div = 1, std::function<bool(D *)> pred = is_armordef_metal<D>)
{
    for (auto id : idefs)
    {
        auto idef = D::find(id);

        if (!pred(idef))
        {
            continue;
        }

        int32_t cnt = ai.stocks.num_needed(what);
        cnt -= ai.stocks.count_subtype[what][id].first;
        {
            // the soldiers' shortfall, split over the metal kinds of this slot
            int32_t kinds = 0;
            for (auto id2 : idefs)
                if (pred(D::find(id2)))
                    kinds++;
            int32_t short_by = unfilled_uniform_slots(slot_of(what)) * div;
            if (kinds > 0)
                short_by = (short_by + kinds - 1) / kinds;
            cnt = std::max(cnt, std::min(short_by, 10 * div));   // at most 10 per order round
        }

        for (auto mo : world->manager_orders.all)
        {
            if (mo->job_type == job && mo->item_subtype == idef->subtype)
            {
                cnt -= mo->amount_total * div;
            }
        }
        events.each_exclusive<ManagerOrderExclusive>([&cnt, job, idef, div](const ManagerOrderExclusive *excl) -> bool
        {
            if (excl->tmpl.job_type == job && excl->tmpl.item_subtype == idef->subtype)
            {
                cnt -= excl->amount * div;
            }
            return false;
        });

        if (cnt <= 0)
        {
            reason << "already have manager order for " << idef->name << "\n";
            continue;
        }

        int32_t need_bars = idef->material_size / 3; // need this many bars to forge one idef item
        if (need_bars < 1)
            need_bars = 1;

        ai.stocks.queue_need_forge(out, material_flags::ITEMS_ARMOR, need_bars, what, job, [&ai, &out, &reason, need_bars](const std::map<int32_t, int32_t> & potential_bars, const std::map<int32_t, int32_t> & cur_bars, int32_t & chosen_type) -> bool
        {
            std::vector<int32_t> best;
            const auto & pref = ai.stocks.metal_pref.at(material_flags::ITEMS_ARMOR);
            best.insert(best.end(), pref.begin(), pref.end());
            std::sort(best.begin(), best.end(), [](int32_t a, int32_t b) -> bool
            {
                // should roughly order metals by effectiveness
                return world->raws.inorganics.all[a]->material.strength.yield[strain_type::IMPACT] > world->raws.inorganics.all[b]->material.strength.yield[strain_type::IMPACT];
            });

            // soldiers in copper today beat soldiers in iron "some day": take the
            // best metal with bars in hand (potential_bars also counts unsmelted
            // ore), and only wait (below) when none is
            for (auto mi : best)
            {
                if (potential_bars.count(mi) && cur_bars.count(mi) && cur_bars.at(mi) >= need_bars)
                {
                    chosen_type = mi;
                    return true;
                }
            }
            for (auto mi : best)
            {

                std::ostringstream may_forge_reason;
                if (ai.stocks.may_forge_bars(out, mi, may_forge_reason, need_bars) >= 150)
                {
                    reason << may_forge_reason.str();
                    return false;
                }
            }
            return false;
        }, reason, item_type::NONE, idef->subtype, div);
    }
}

// forge armor pieces
void Stocks::queue_need_armor(color_ostream & out, stock_item::item what, std::ostream & reason)
{
    auto & ue = plotinfo->main.fortress_entity->entity_raw->equipment;

    switch (what)
    {
    case stock_item::armor_torso:
        queue_need_armor_helper<df::itemdef_armorst, df::item_armorst>(ai, out, what, ue.armor_id, job_type::MakeArmor, reason);
        return;
    case stock_item::armor_shield:
        queue_need_armor_helper<df::itemdef_shieldst, df::item_shieldst>(ai, out, what, ue.shield_id, job_type::MakeShield, reason, 1, [](df::itemdef_shieldst *) -> bool { return true; });
        return;
    case stock_item::armor_head:
        queue_need_armor_helper<df::itemdef_helmst, df::item_helmst>(ai, out, what, ue.helm_id, job_type::MakeHelm, reason);
        return;
    case stock_item::armor_legs:
        queue_need_armor_helper<df::itemdef_pantsst, df::item_pantsst>(ai, out, what, ue.pants_id, job_type::MakePants, reason);
        return;
    case stock_item::armor_hands:
        queue_need_armor_helper<df::itemdef_glovesst, df::item_glovesst>(ai, out, what, ue.gloves_id, job_type::MakeGloves, reason, 2);
        return;
    case stock_item::armor_feet:
        queue_need_armor_helper<df::itemdef_shoesst, df::item_shoesst>(ai, out, what, ue.shoes_id, job_type::MakeShoes, reason, 2);
        return;
    default:
        return;
    }
}

template<typename D, typename I>
static void queue_need_clothes_helper(AI & ai, color_ostream & out, stock_item::item what, const std::vector<int16_t> & idefs, int32_t & available_cloth, df::job_type job, std::ostream & reason, int32_t div = 1)
{
    int32_t thread = 0, yarn = 0, silk = 0;

    for (auto & item : world->items.other[items_other_id::CLOTH])
    {
        if (!Stocks::is_item_free(item))
        {
            continue;
        }

        MaterialInfo mat(item);
        if (mat.material)
        {
            if (mat.material->flags.is_set(material_flags::THREAD_PLANT))
            {
                thread++;
            }
            else if (mat.material->flags.is_set(material_flags::SILK))
            {
                silk++;
            }
            else if (mat.material->flags.is_set(material_flags::YARN))
            {
                yarn++;
            }
        }
    }

    int32_t needed = ai.stocks.num_needed(what);

    bool first = true;
    for (auto id : idefs)
    {
        auto idef = D::find(id);
        if (!idef->props.flags.is_set(armor_general_flags::SOFT)) // XXX
        {
            continue;
        }

        int32_t cnt = needed;
        cnt -= ai.stocks.count_subtype[what][id].first;

        bool first_def = true;
        for (auto mo : world->manager_orders.all)
        {
            if (mo->job_type == job && mo->item_subtype == idef->subtype)
            {
                cnt -= mo->amount_left;

                if (first_def)
                {
                    first_def = false;

                    if (first)
                    {
                        first = false;
                    }

                    reason << "already have manager order for " << idef->name << "\n";
                }
            }
        }
        events.each_exclusive<ManagerOrderExclusive>([&](const ManagerOrderExclusive *excl) -> bool
        {
            if (excl->tmpl.job_type == job && excl->tmpl.item_subtype == idef->subtype)
            {
                cnt -= excl->amount;

                if (first_def)
                {
                    first_def = false;

                    if (first)
                    {
                        first = false;
                    }

                    reason << "already have manager order for " << idef->name << "\n";
                }
            }

            return false;
        });
        // TODO subtract available_cloth too

        cnt /= div;

        if (cnt > available_cloth)
            cnt = available_cloth;
        if (cnt <= 0)
            continue;

        df::manager_order_template tmpl;
        tmpl.job_type = job;
        tmpl.item_type = item_type::NONE;
        tmpl.item_subtype = idef->subtype;
        tmpl.mat_type = -1;
        tmpl.mat_index = -1;

        if (thread >= yarn && thread >= silk)
        {
            tmpl.material_category.bits.cloth = 1;
            thread -= cnt;
        }
        else if (yarn >= thread && yarn >= silk)
        {
            tmpl.material_category.bits.yarn = 1;
            yarn -= cnt;
        }
        else if (silk >= thread && silk >= yarn)
        {
            tmpl.material_category.bits.silk = 1;
            silk -= cnt;
        }

        if (first)
        {
            first = false;
        }
        ai.stocks.add_manager_order(out, tmpl, cnt, reason);
        reason << "\n";

        available_cloth -= cnt;
    }

    if (first)
    {
        reason << "not enough cloth";
    }
}

void Stocks::queue_need_clothes(color_ostream & out, stock_item::item what, std::ostream & reason)
{
    // try to avoid cancel spam
    int32_t available_cloth = count_free.at(stock_item::cloth) - 20;

    auto & ue = plotinfo->main.fortress_entity->entity_raw->equipment;

    switch (what)
    {
    case stock_item::clothes_torso:
        queue_need_clothes_helper<df::itemdef_armorst, df::item_armorst>(ai, out, what, ue.armor_id, available_cloth, job_type::MakeArmor, reason);
        return;
    case stock_item::clothes_head:
        queue_need_clothes_helper<df::itemdef_helmst, df::item_helmst>(ai, out, what, ue.helm_id, available_cloth, job_type::MakeHelm, reason);
        return;
    case stock_item::clothes_legs:
        queue_need_clothes_helper<df::itemdef_pantsst, df::item_pantsst>(ai, out, what, ue.pants_id, available_cloth, job_type::MakePants, reason);
        return;
    case stock_item::clothes_hands:
        queue_need_clothes_helper<df::itemdef_glovesst, df::item_glovesst>(ai, out, what, ue.gloves_id, available_cloth, job_type::MakeGloves, reason, 2);
        return;
    case stock_item::clothes_feet:
        queue_need_clothes_helper<df::itemdef_shoesst, df::item_shoesst>(ai, out, what, ue.shoes_id, available_cloth, job_type::MakeShoes, reason, 2);
        return;
    default:
        return;
    }
}
