#include "ai.h"
#include "stocks.h"

#include "modules/Materials.h"
#include "df/general_ref.h"
#include "df/material.h"
#include "df/item_foodst.h"
#include "df/item_weaponst.h"
#include "df/itemdef_weaponst.h"
#include "df/weapon_flags.h"
#include "df/creature_raw.h"
#include "df/plotinfost.h"
#include <algorithm>

REQUIRE_GLOBAL(plotinfo);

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
