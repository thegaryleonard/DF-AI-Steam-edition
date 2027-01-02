#include "ai.h"
#include "stocks.h"

#include "modules/Items.h"
#include "modules/Materials.h"
#include "df/general_ref.h"
#include "df/material.h"
#include "df/item_foodst.h"
#include "df/item_weaponst.h"
#include "df/itemdef_weaponst.h"
#include "df/weapon_flags.h"
#include "df/creature_raw.h"
#include "df/plotinfost.h"
#include "df/world.h"
#include <algorithm>
#include <map>

REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

// Surplus clothing and soldiers' kit that may leave with a caravan.
// Finished-goods piles keep their goods in bins (stockpile_containers), and
// DF files crafts and clothing in the same bins: at Faintbridges 197 every
// one of the 1011 filled bins mixed them, so the bin test below refused them
// all ("not willing to move Finished Goods Bin ... contains sheep wool shoe")
// and no craft had left by caravan since 186 (1990 skull totems and 1133
// scepters sat binned, the butchers held ~1500 skulls with the totem reserve
// full), while the fort held 13193 free shoes and 9543 free gloves. Non-metal
// wear beyond two per citizen, and quivers, backpacks, flasks and toys beyond
// one per two citizens, now count as trade goods, so such bins go whole.
static bool is_surplus_kind(df::item_type t, bool & wear)
{
    switch (t)
    {
    case item_type::ARMOR:
    case item_type::SHOES:
    case item_type::GLOVES:
    case item_type::HELM:
    case item_type::PANTS:
        wear = true;
        return true;
    case item_type::QUIVER:
    case item_type::BACKPACK:
    case item_type::FLASK:
    case item_type::TOY:
        wear = false;
        return true;
    default:
        return false;
    }
}

static bool is_metal_item(df::item *item)
{
    MaterialInfo mi(item);
    return mi.material && mi.material->flags.is_set(material_flags::IS_METAL);
}

static bool surplus_trade_good(AI & ai, df::item *item)
{
    bool wear = false;
    df::item_type t = item->getType();
    if (!is_surplus_kind(t, wear) || (wear && is_metal_item(item)))
        return false;

    // one count per item kind per game tick (a trade pass asks thousands)
    static int32_t counted_at = -1;
    static std::map<df::item_type, int32_t> free_count;
    if (counted_at != world->frame_counter)
    {
        counted_at = world->frame_counter;
        free_count.clear();
    }
    auto found = free_count.find(t);
    if (found == free_count.end())
    {
        int32_t n = 0;
        std::vector<df::item *> *items = nullptr;
        df::items_other_id oid = df::items_other_id::ANY;
        switch (t)
        {
        case item_type::ARMOR: oid = items_other_id::ARMOR; break;
        case item_type::SHOES: oid = items_other_id::SHOES; break;
        case item_type::GLOVES: oid = items_other_id::GLOVES; break;
        case item_type::HELM: oid = items_other_id::HELM; break;
        case item_type::PANTS: oid = items_other_id::PANTS; break;
        case item_type::QUIVER: oid = items_other_id::QUIVER; break;
        case item_type::BACKPACK: oid = items_other_id::BACKPACK; break;
        case item_type::FLASK: oid = items_other_id::FLASK; break;
        case item_type::TOY: oid = items_other_id::TOY; break;
        default: break;
        }
        if (oid != items_other_id::ANY)
            items = &world->items.other[oid];
        std::vector<int32_t> *assigned = nullptr;
        if (t >= 0 && size_t(t) < plotinfo->equipment.items_assigned.size())
            assigned = &plotinfo->equipment.items_assigned[t];
        if (items)
        {
            for (auto i : *items)
            {
                if (i->flags.bits.owned || i->flags.bits.in_job || !Stocks::is_item_free(i))
                    continue;
                if (Items::getHolderUnit(i))
                    continue;
                if (wear && is_metal_item(i))
                    continue;
                if (assigned && std::binary_search(assigned->begin(), assigned->end(), i->id))
                    continue;
                n++;
            }
        }
        found = free_count.insert(std::make_pair(t, n)).first;
    }

    int32_t citizens = int32_t(ai.pop.citizen.size());
    int32_t reserve = std::max(int32_t(20), wear ? 2 * citizens : citizens / 2);
    if (found->second <= reserve)
        return false;

    // never a piece someone owns, wears or a squad holds
    if (item->flags.bits.owned || Items::getHolderUnit(item))
        return false;
    if (t >= 0 && size_t(t) < plotinfo->equipment.items_assigned.size())
    {
        auto & a = plotinfo->equipment.items_assigned[t];
        if (std::binary_search(a.begin(), a.end(), item->id))
            return false;
    }
    return true;
}

bool Stocks::willing_to_trade_item(color_ostream & out, df::item *item, bool checkContainer)
{
    for (auto ref : item->general_refs)
    {
        if (ref->getType() == general_ref_type::IS_ARTIFACT)
        {
            return false;
        }
        if (checkContainer && ref->getType() == general_ref_type::CONTAINED_IN_ITEM && willing_to_trade_item(out, ref->getItem()))
        {
            return false;
        }
    }

    switch (item->getType())
    {
    case item_type::FOOD:
        // sell meals, buy meal ingredients
        return true;
    case item_type::GOBLET:
    case item_type::AMULET:
    case item_type::BRACELET:
    case item_type::CROWN:
    case item_type::EARRING:
    case item_type::FIGURINE:
    case item_type::RING:
    case item_type::SCEPTER:
    case item_type::TOTEM:
        // crafts are high-value and easily replaceable
        return true;
    case item_type::GEM:
        // large gems are useless
        return true;
    default:
        break;
    }

    if (surplus_trade_good(ai, item))
    {
        return true;
    }

    if (item->isFoodStorage() || item->getType() == item_type::BIN)
    {
        bool can_trade_any = false;
        df::item *not_trading = nullptr;

        for (auto ref : item->general_refs)
        {
            if (ref->getType() == general_ref_type::CONTAINS_ITEM)
            {
                if (willing_to_trade_item(out, ref->getItem(), false))
                {
                    can_trade_any = true;
                }
                else if (!not_trading)
                {
                    not_trading = ref->getItem();
                }
            }
        }

        if (can_trade_any && not_trading)
        {
            ai.debug(out, "not willing to move " + AI::describe_item(item) + " to trade depot: contains " + AI::describe_item(not_trading));
            return false;
        }

        return can_trade_any;
    }

    return false;
}

int32_t dfai_unarmed_soldiers();

// a melee weapon a dwarf soldier can use (not a training weapon, pick or axe)
static bool soldier_weapon(df::item *item)
{
    auto w = virtual_cast<df::item_weaponst>(item);
    return w && w->subtype && !w->subtype->flags.is_set(weapon_flags::TRAINING) &&
        w->subtype->skill_ranged == job_skill::NONE &&
        w->subtype->skill_melee != job_skill::MINING && w->subtype->skill_melee != job_skill::AXE &&
        // memory sizes are raw / 10, like adultsize (dwarf 6000; pike 6250)
        w->subtype->minimum_size <= (df::creature_raw::find(plotinfo->race_id) ? df::creature_raw::find(plotinfo->race_id)->adultsize : 6000);
}

bool Stocks::want_trader_item(color_ostream &, df::item *item, const std::vector<df::item *> & already_want)
{
    // soldiers without weapons (user: "make more weapons, spears and such";
    // also buy them): as many as there are unarmed soldiers
    if (soldier_weapon(item))
    {
        int32_t want = dfai_unarmed_soldiers();
        want -= int32_t(std::count_if(already_want.begin(), already_want.end(), [](df::item *i) -> bool { return soldier_weapon(i); }));
        return want > 0;
    }

    if (item->hasSpecificImprovements(improvement_type::WRITING) || item->getType() == item_type::BOOK)
    {
        return true;
    }

    switch (item->getType())
    {
    case item_type::CAGE:
        for (auto ref : item->general_refs)
        {
            if (ref->getType() == general_ref_type::CONTAINS_UNIT)
            {
                return true;
            }
        }
        return false;
    case item_type::WOOD:
    case item_type::BOULDER:
    case item_type::BAR:
    case item_type::CLOTH:
    case item_type::SKIN_TANNED:
    case item_type::THREAD:
        // materials are always useful
        return true;
    case item_type::CHEESE:
    case item_type::EGG:
    case item_type::FISH:
    case item_type::FISH_RAW:
    case item_type::MEAT:
    case item_type::PLANT:
    case item_type::PLANT_GROWTH:
        // food only while the fort is short of it: a grown fort with full
        // food stockpiles bought ~250 food stacks from caravans in 5 years
        // (plump helmets with 20000 in stock) while dfai-declutter dumped
        // surplus off the same full piles (run 176). Short = meals below
        // need, or fewer than 10 cookable ingredients per dwarf.
        return need_more(stock_item::meal) ||
            (count_free.count(stock_item::food_ingredients) ? count_free.at(stock_item::food_ingredients) : 0) < 10 * food_headcount();
    case item_type::ARMOR:
    case item_type::SHOES:
    case item_type::GLOVES:
    case item_type::HELM:
    case item_type::PANTS:
    {
        // clothing (cloth, leather, the elves' wooden boots), not metal
        // armor: the owner bought 144 cloaks, dresses, robes and shoes from
        // one elf caravan. Only while the fort is short of that piece.
        MaterialInfo mi(item);
        if (!mi.material || mi.material->flags.is_set(material_flags::IS_METAL))
            return false;
        stock_item::item key = item->getType() == item_type::ARMOR ? stock_item::clothes_torso :
            item->getType() == item_type::SHOES ? stock_item::clothes_feet :
            item->getType() == item_type::GLOVES ? stock_item::clothes_hands :
            item->getType() == item_type::HELM ? stock_item::clothes_head : stock_item::clothes_legs;
        df::item_type t = item->getType();
        int32_t have = count_free.count(key) ? count_free.at(key) : 0;
        have += int32_t(std::count_if(already_want.begin(), already_want.end(), [t](df::item *i) -> bool { return i->getType() == t; }));
        return have < num_needed(key);
    }
    case item_type::CHAIN:
    case item_type::BOX:
    {
        // ropes and bags (cloth or leather): chests and metal chains we make
        MaterialInfo mi(item);
        if (!mi.material || !(mi.material->flags.is_set(material_flags::LEATHER) ||
            mi.material->flags.is_set(material_flags::THREAD_PLANT) || mi.material->flags.is_set(material_flags::SILK) ||
            mi.material->flags.is_set(material_flags::YARN)))
            return false;
        stock_item::item key = item->getType() == item_type::CHAIN ? stock_item::rope : stock_item::bag;
        df::item_type t = item->getType();
        int32_t have = count_free.count(key) ? count_free.at(key) : 0;
        have += int32_t(std::count_if(already_want.begin(), already_want.end(), [t](df::item *i) -> bool { return i->getType() == t; }));
        return have < num_needed(key) + 5;
    }
    case item_type::DRINK:
        return need_more(stock_item::drink);
    case item_type::INSTRUMENT:
        // let the dwarves have some fun
        return true;
    case item_type::ANVIL:
    {
        int32_t anvils_wanted = -int32_t(std::count_if(already_want.begin(), already_want.end(), [](df::item* i) -> bool { return i->getType() == item_type::ANVIL; }));
        anvils_wanted -= count_free[stock_item::anvil];
        ai.find_room(room_type::workshop, [&anvils_wanted](room *r) -> bool
            {
                if (r->workshop_type == workshop_type::MetalsmithsForge && !r->dfbuilding())
                {
                    anvils_wanted++;
                }
                return false;
            });

        return anvils_wanted >= 0;
    }
    default:
        return false;
    }
}

bool Stocks::want_trader_item_more(df::item *a, df::item *b)
{
    // weapons for unarmed soldiers first
    if (soldier_weapon(a) && !soldier_weapon(b))
    {
        return true;
    }
    else if (soldier_weapon(b) && !soldier_weapon(a))
    {
        return false;
    }

    if (a->getType() == item_type::CAGE && b->getType() != item_type::CAGE)
    {
        return true;
    }
    else if (b->getType() == item_type::CAGE && a->getType() != item_type::CAGE)
    {
        return false;
    }

    if (a->getType() == item_type::WOOD && b->getType() != item_type::WOOD)
    {
        return true;
    }
    else if (b->getType() == item_type::WOOD && a->getType() != item_type::WOOD)
    {
        return false;
    }

    if (a->getType() == item_type::ANVIL && b->getType() != item_type::ANVIL)
    {
        return true;
    }
    else if (b->getType() == item_type::ANVIL && a->getType() != item_type::ANVIL)
    {
        return false;
    }

    if ((a->hasSpecificImprovements(improvement_type::WRITING) || a->getType() == item_type::BOOK) && !(b->hasSpecificImprovements(improvement_type::WRITING) || b->getType() == item_type::BOOK))
    {
        return true;
    }
    else if ((b->hasSpecificImprovements(improvement_type::WRITING) || b->getType() == item_type::BOOK) && !(a->hasSpecificImprovements(improvement_type::WRITING) || a->getType() == item_type::BOOK))
    {
        return false;
    }

    if (a->getType() == item_type::INSTRUMENT && b->getType() != item_type::INSTRUMENT)
    {
        return true;
    }
    else if (b->getType() == item_type::INSTRUMENT && a->getType() != item_type::INSTRUMENT)
    {
        return false;
    }

    return false;
}
