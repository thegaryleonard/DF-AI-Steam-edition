#include "ai.h"
#include "stocks.h"

#include <algorithm>

#include "Error.h"

#include "MiscUtils.h"
#include "modules/Items.h"
#include "modules/Maps.h"
#include "modules/Materials.h"
#include "modules/Units.h"

#include "df/building_trapst.h"
#include "df/builtin_mats.h"
#include "df/caste_raw.h"
#include "df/creature_raw.h"
#include "df/entity_raw.h"
#include "df/general_ref_building_holderst.h"
#include "df/general_ref_contains_itemst.h"
#include "df/general_ref_contains_unitst.h"
#include "df/historical_entity.h"
#include "df/item_ammost.h"
#include "df/item_animaltrapst.h"
#include "df/item_armorst.h"
#include "df/item_barrelst.h"
#include "df/item_bagst.h"
#include "df/item_binst.h"
#include "df/item_boxst.h"
#include "df/item_bucketst.h"
#include "df/item_cagest.h"
#include "df/item_clothst.h"
#include "df/item_corpsepiecest.h"
#include "df/item_flaskst.h"
#include "df/item_foodst.h"
#include "df/item_globst.h"
#include "df/item_glovesst.h"
#include "df/item_helmst.h"
#include "df/item_pantsst.h"
#include "df/item_shieldst.h"
#include "df/item_shoesst.h"
#include "df/item_threadst.h"
#include "df/item_toolst.h"
#include "df/item_weaponst.h"
#include "df/itemimprovement_threadst.h"
#include "df/itemdef_ammost.h"
#include "df/itemdef_armorst.h"
#include "df/itemdef_glovesst.h"
#include "df/itemdef_helmst.h"
#include "df/itemdef_pantsst.h"
#include "df/itemdef_shieldst.h"
#include "df/itemdef_shoesst.h"
#include "df/itemdef_toolst.h"
#include "df/itemdef_trapcompst.h"
#include "df/itemdef_weaponst.h"
#include "df/itemimprovement.h"
#include "df/kitchen_exc_type.h"
#include "df/plotinfost.h"
#include "df/vehicle.h"
#include "df/world.h"

REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

int32_t Stocks::find_item_info::default_count(int32_t &, df::item *i)
{
    return virtual_cast<df::item_actual>(i)->stack_size;
}

df::item *Stocks::find_free_item(stock_item::item k)
{
    auto helper = find_item_helper(k);

    for (auto item : world->items.other[helper.oidx])
    {
        if (helper.pred(item) && helper.free(item))
        {
            return item;
        }
    }

    return nullptr;
}

static int32_t count_stacks(int32_t &, df::item *)
{
    return 1;
}

// Squad supply items (quivers, flasks, backpacks) that DF has assigned to a
// squad position are that soldier's, even while they lie in a stockpile
// because his squad is off duty this month. Counting them as spare hid a
// shortage: Chantedink 228 had 42 quivers, every loose one assigned, and
// 21 crossbow positions with no quiver at all (so no bolts carried), while
// the stock read "quiver: 10 / 2" and nothing was ordered.
static bool is_free_unassigned(df::item *i)
{
    if (!Stocks::is_item_free(i))
        return false;
    auto t = i->getType();
    if (t < 0 || size_t(t) >= plotinfo->equipment.items_assigned.size())
        return true;
    auto & assigned = plotinfo->equipment.items_assigned[t];
    return !std::binary_search(assigned.begin(), assigned.end(), i->id);
}

static bool is_cage_free(df::item *i)
{
    if (!Stocks::is_item_free(i))
    {
        return false;
    }

    if (Items::getGeneralRef(i, general_ref_type::CONTAINS_UNIT))
    {
        return false;
    }

    if (Items::getGeneralRef(i, general_ref_type::CONTAINS_ITEM))
    {
        return false;
    }

    if (auto bh = Items::getGeneralRef(i, general_ref_type::BUILDING_HOLDER))
    {
        if (virtual_cast<df::building_trapst>(bh->getBuilding()))
        {
            return false;
        }
    }

    return true;
}

static std::set<std::string> find_ammo_classes(df::job_skill skill = job_skill::NONE, bool training = false)
{
    std::set<std::string> classes;
    for (int16_t id : plotinfo->main.fortress_entity->entity_raw->equipment.weapon_id)
    {
        auto def = df::itemdef_weaponst::find(id);

        if (skill != job_skill::NONE && def->skill_ranged != skill)
        {
            continue;
        }

        if (def->skill_ranged == job_skill::NONE)
        {
            continue;
        }

        if (def->flags.is_set(weapon_flags::TRAINING) != training)
        {
            continue;
        }

        classes.insert(def->ranged_ammo);
    }

    return classes;
}

Stocks::find_item_info Stocks::find_item_helper(stock_item::item k)
{
    switch (k)
    {
    case stock_item::ammo_combat:
    {
        return find_item_helper_ammo(job_skill::NONE, false, true);
    }
    case stock_item::ammo_training:
    {
        return find_item_helper_ammo(job_skill::NONE, false, false);
    }
    case stock_item::anvil:
    {
        return find_item_info(items_other_id::ANVIL);
    }
    case stock_item::armor_feet:
    {
        return find_item_helper_armor(items_other_id::SHOES);
    }
    case stock_item::armor_hands:
    {
        return find_item_helper_armor(items_other_id::GLOVES);
    }
    case stock_item::armor_head:
    {
        return find_item_helper_armor(items_other_id::HELM);
    }
    case stock_item::armor_legs:
    {
        return find_item_helper_armor(items_other_id::PANTS);
    }
    case stock_item::armor_shield:
    {
        return find_item_helper_armor(items_other_id::SHIELD);
    }
    case stock_item::armor_stand:
    {
        return find_item_info(items_other_id::ARMORSTAND);
    }
    case stock_item::armor_torso:
    {
        return find_item_helper_armor(items_other_id::ARMOR);
    }
    case stock_item::ash:
    {
        return find_item_info(items_other_id::BAR, [](df::item *i) -> bool
        {
            return i->getMaterial() == builtin_mats::ASH;
        });
    }
    case stock_item::axe:
    {
        return find_item_helper_weapon(job_skill::AXE);
    }
    case stock_item::backpack:
    {
        return find_item_info(items_other_id::BACKPACK, [](df::item *) -> bool { return true; }, &find_item_info::default_count, &is_free_unassigned);
    }
    case stock_item::bag:
    {
        // v50+: bags are their own item type instead of cloth/leather boxes.
        return find_item_info(items_other_id::BAG);
    }
    case stock_item::bag_plant:
    {
        return find_item_info(items_other_id::PLANT, [this](df::item *i) -> bool
        {
            return bag_plants.count(i->getMaterialIndex()) && bag_plants.at(i->getMaterialIndex()) == i->getMaterial();
        });
    }
    case stock_item::barrel:
    {
        return find_item_info(items_other_id::BARREL, [](df::item *) -> bool { return true; }, &find_item_info::default_count, [](df::item *i) -> bool
        {
            return is_item_free(i) && virtual_cast<df::item_barrelst>(i)->stockpile.id == -1;
        });
    }
    case stock_item::bed:
    {
        return find_item_info(items_other_id::BED);
    }
    case stock_item::bin:
    {
        return find_item_info(items_other_id::BIN, [](df::item *) -> bool { return true; }, &find_item_info::default_count, [](df::item *i) -> bool
        {
            return is_item_free(i) && virtual_cast<df::item_binst>(i)->stockpile.id == -1;
        });
    }
    case stock_item::block:
    {
        return find_item_info(items_other_id::BLOCKS);
    }
    case stock_item::bone:
    {
        return find_item_info(items_other_id::CORPSEPIECE, [](df::item *item) -> bool
        {
            df::item_corpsepiecest *i = virtual_cast<df::item_corpsepiecest>(item);
            return i->corpse_flags.bits.bone && !i->corpse_flags.bits.unbutchered;
        });
    }
    case stock_item::book_binding:
    {
        return find_item_helper_tool(tool_uses::PROTECT_FOLDED_SHEETS);
    }
    case stock_item::bookcase:
    {
        return find_item_helper_tool(tool_uses::BOOKCASE);
    }
    case stock_item::bucket:
    {
        return find_item_info(items_other_id::BUCKET);
    }
    case stock_item::cabinet:
    {
        return find_item_info(items_other_id::CABINET);
    }
    case stock_item::cage:
    {
        return find_item_info(items_other_id::CAGE, [](df::item *i) -> bool
        {
            MaterialInfo mat(i);
            return mat.material && !mat.material->flags.is_set(material_flags::IS_METAL);
        }, &find_item_info::default_count, &is_cage_free);
    }
    case stock_item::cage_metal:
    {
        return find_item_info(items_other_id::CAGE, [](df::item *i) -> bool
        {
            MaterialInfo mat(i);
            return mat.material && mat.material->flags.is_set(material_flags::IS_METAL);
        }, &find_item_info::default_count, &is_cage_free);
    }
    case stock_item::chair:
    {
        return find_item_info(items_other_id::CHAIR);
    }
    case stock_item::chest:
    {
        // v50+: bags are no longer boxes, so every box is a chest/coffer.
        return find_item_info(items_other_id::BOX);
    }
    case stock_item::clay:
    {
        return find_item_info(items_other_id::BOULDER, [this](df::item *i) -> bool
        {
            return clay_stones.count(i->getMaterialIndex());
        });
    }
    case stock_item::cloth:
    {
        return find_item_info(items_other_id::CLOTH);
    }
    case stock_item::cloth_nodye:
    {
        return find_item_info(items_other_id::CLOTH, [this](df::item *i) -> bool
        {
            df::item_clothst *c = virtual_cast<df::item_clothst>(i);
            // DyeCloth takes a whole bolt (job item quantity 10000):
            // leftover pieces from tailoring can't be dyed.
            if (c->dimension < 10000)
            {
                return false;
            }
            // A bolt lying in a building (fresh on a loom, in a citizen's
            // chest) is not taken by another workshop's job: the same rule
            // as the dye hold (stocks_forge.cpp undyed_whole_bolt). Counting
            // them made this surplus path place a Dye cloth order of 5-10
            // nearly every game day that the hold trimmed back to 1 the
            // same day (Chantedink 247: 171 undyed bolts on looms, 35
            // usable in bins; 16 open orders, 59 new orders and ~240
            // hold/release/trim lines in 10 game months).
            if (!i->flags.bits.in_job && Items::getHolderBuilding(i))
            {
                return false;
            }
            for (auto imp : c->improvements)
            {
                // Woven cloth carries a THREAD improvement of its own fibre
                // (llama hair, cave spider silk); the dye sits in that
                // improvement's dye field. Comparing the improvement's own
                // material with the dye plants counted every dyed bolt as
                // undyed (Chantedink 218: 1285 of 1591 "undyed", really 18),
                // so Stocks kept a DyeCloth order open that DF cancelled
                // "Needs unused dyeable cloth" (38 per 20000 gamelog lines).
                if (auto thread = virtual_cast<df::itemimprovement_threadst>(imp))
                {
                    if (thread->dye.mat_type >= 0)
                    {
                        return false;
                    }
                }
                if (dye_plants.count(imp->mat_index) && dye_plants.at(imp->mat_index) == imp->mat_type)
                {
                    return false;
                }
            }
            return true;
        });
    }
    case stock_item::clothes_feet:
    {
        return find_item_helper_clothes(items_other_id::SHOES);
    }
    case stock_item::clothes_hands:
    {
        return find_item_helper_clothes(items_other_id::GLOVES);
    }
    case stock_item::clothes_head:
    {
        return find_item_helper_clothes(items_other_id::HELM);
    }
    case stock_item::clothes_legs:
    {
        return find_item_helper_clothes(items_other_id::PANTS);
    }
    case stock_item::clothes_torso:
    {
        return find_item_helper_clothes(items_other_id::ARMOR);
    }
    case stock_item::coal:
    {
        return find_item_info(items_other_id::BAR, [](df::item *i) -> bool
        {
            return i->getMaterial() == builtin_mats::COAL;
        });
    }
    case stock_item::coffin:
    {
        return find_item_info(items_other_id::COFFIN);
    }
    case stock_item::crafts:
    {
        return find_item_info(items_other_id::IN_PLAY, [](df::item *i) -> bool
        {
            switch (i->getType())
            {
            case item_type::AMULET:
            case item_type::BRACELET:
            case item_type::CROWN:
            case item_type::EARRING:
            case item_type::FIGURINE:
            case item_type::RING:
            case item_type::SCEPTER:
                return true;
            default:
                return false;
            }
        });
    }
    case stock_item::crutch:
    {
        return find_item_info(items_other_id::CRUTCH);
    }
    case stock_item::die:
    {
        return find_item_helper_tool(tool_uses::GAMES_OF_CHANCE);
    }
    case stock_item::door:
    {
        return find_item_info(items_other_id::DOOR);
    }
    case stock_item::drink:
    {
        return find_item_info(items_other_id::DRINK);
    }
    case stock_item::drink_fruit:
    {
        return find_item_info(items_other_id::PLANT_GROWTH, [this](df::item *i) -> bool
        {
            return drink_fruits.count(i->getMaterialIndex()) && drink_fruits.at(i->getMaterialIndex()) == i->getMaterial();
        }, &count_stacks);
    }
    case stock_item::drink_plant:
    {
        return find_item_info(items_other_id::PLANT, [this](df::item *i) -> bool
        {
            return drink_plants.count(i->getMaterialIndex()) && drink_plants.at(i->getMaterialIndex()) == i->getMaterial();
        }, &count_stacks);
    }
    case stock_item::dye:
    {
        return find_item_info(items_other_id::POWDER_MISC, [this](df::item *i) -> bool
        {
            return dye_plants.count(i->getMaterialIndex()) && dye_plants.at(i->getMaterialIndex()) == i->getMaterial();
        });
    }
    case stock_item::dye_plant:
    {
        return find_item_info(items_other_id::PLANT, [this](df::item *i) -> bool
        {
            return mill_plants.count(i->getMaterialIndex()) && mill_plants.at(i->getMaterialIndex()) == i->getMaterial() && dye_plants.count(i->getMaterialIndex());
        }, &count_stacks);
    }
    case stock_item::dye_seeds:
    {
        return find_item_info(items_other_id::SEEDS, [this](df::item *i) -> bool
        {
            return dye_plants.count(i->getMaterialIndex()) && grow_plants.count(i->getMaterialIndex());
        });
    }
    case stock_item::flask:
    {
        return find_item_info(items_other_id::FLASK, [](df::item *) -> bool { return true; }, &find_item_info::default_count, &is_free_unassigned);
    }
    case stock_item::floodgate:
    {
        return find_item_info(items_other_id::FLOODGATE);
    }
    case stock_item::food_ingredients:
    {
        std::set<std::tuple<df::item_type, int16_t, int16_t, int32_t>> forbidden;
        for (size_t i = 0; i < plotinfo->kitchen.item_types.size(); i++)
        {
            if (plotinfo->kitchen.exc_types[i].bits.Cook)
            {
                forbidden.insert(std::make_tuple(plotinfo->kitchen.item_types[i], plotinfo->kitchen.item_subtypes[i], plotinfo->kitchen.mat_types[i], plotinfo->kitchen.mat_indices[i]));
            }
        }

        return find_item_info(items_other_id::ANY_COOKABLE, [forbidden](df::item *i) -> bool
        {
            if (virtual_cast<df::item_flaskst>(i))
                return false;
            if (virtual_cast<df::item_cagest>(i))
                return false;
            if (virtual_cast<df::item_barrelst>(i))
                return false;
            if (virtual_cast<df::item_bucketst>(i))
                return false;
            if (virtual_cast<df::item_animaltrapst>(i))
                return false;
            if (virtual_cast<df::item_boxst>(i))
                return false;
            if (virtual_cast<df::item_toolst>(i))
                return false;
            return !forbidden.count(std::make_tuple(i->getType(), i->getSubtype(), i->getMaterial(), i->getMaterialIndex()));
        }, &count_stacks);
    }
    case stock_item::food_storage:
    {
        return find_item_helper_tool(tool_uses::FOOD_STORAGE);
    }
    case stock_item::goblet:
    {
        return find_item_info(items_other_id::GOBLET);
    }
    case stock_item::goblinite:
    {
        auto ammo_classes = find_ammo_classes();
        return find_item_info(items_other_id::IN_PLAY, [this, ammo_classes](df::item *i) -> bool
        {
            if (i->flags.bits.melt)
            {
                // DF's melt jobs look for items ONLY in
                // items.other.ANY_MELT_DESIGNATED, never by the flag: a
                // flagged item missing from that list is never melted, and
                // every MeltMetalObject job cancels "Needs melt-designated
                // item" (19 goblin arrows and bows for 4 game months at
                // Chantedink 238). Repair the list for any such item.
                insert_into_vector(world->items.other[items_other_id::ANY_MELT_DESIGNATED], &df::item::id, i);
                // only what the furnaces can reach is worth a melt order
                // (Stocks::trim_melt_orders cuts orders to the same count)
                uint32_t fg = ai.plan.fort_group();
                return !fg || Maps::getWalkableGroup(Items::getPosition(i)) == fg;
            }

            if (!i->flags.bits.foreign || i->flags.bits.artifact || i->flags.bits.artifact_mood)
            {
                return false;
            }

            if (!is_item_free(i))
            {
                // Don't count raw goblinite.
                return false;
            }

            if (MaterialInfo(i).getCraftClass() != craft_material_class::Metal)
            {
                return false;
            }

            if (i->isRangedWeapon())
            {
                // Keep ranged weapons we can make.
                if (find_item_helper(stock_item::weapon_ranged).pred(i))
                {
                    return false;
                }
            }
            else if (i->isWeapon())
            {
                // Keep all weapons for now.
                return false;
            }
            else if (i->isArmor())
            {
                auto maker = df::creature_raw::find(i->getMakerRace());
                auto own_race = df::creature_raw::find(plotinfo->race_id);
                if (maker && own_race && maker->adultsize == own_race->adultsize)
                {
                    // Keep armor if we can wear it.
                    return false;
                }
            }
            else if (auto ammo = virtual_cast<df::item_ammost>(i))
            {
                // Keep ammo we can use.
                if (ammo_classes.count(ammo->subtype->ammo_class))
                {
                    return false;
                }
            }
            else if (i->getType() != item_type::COIN)
            {
                // Keep misc. items like anvils and cages.
                return false;
            }

            // markForMelting sets the flag AND adds the item to
            // ANY_MELT_DESIGNATED; categorize() does not add it to that list.
            return Items::markForMelting(i);
        }, [](int32_t &, df::item *) -> int32_t
        {
            // One melt job takes one ITEM, a whole stack of bolts at once,
            // and trim_melt_orders counts items. Counting stack units here
            // (the default) made queue_use place a 22-24 melt order for 2-5
            // designated bolt stacks, the trim cut it back the same day, and
            // the pair repeated twice a game day for 5 game months
            // (Chantedink 250-01..05: 262 trims, run 175).
            return 1;
        });
    }
    case stock_item::gypsum:
    {
        return find_item_info(items_other_id::BOULDER, [this](df::item *i) -> bool
        {
            return is_gypsum(i);
        });
    }
    case stock_item::hatch_cover:
    {
        return find_item_info(items_other_id::HATCH_COVER);
    }
    case stock_item::hive:
    {
        return find_item_helper_tool(tool_uses::HIVE);
    }
    case stock_item::honey:
    {
        MaterialInfo honey;
        honey.findCreature("HONEY_BEE", "HONEY");

        return find_item_info(items_other_id::LIQUID_MISC, [honey](df::item *i) -> bool
        {
            return i->getMaterialIndex() == honey.index && i->getMaterial() == honey.type;
        });
    }
    case stock_item::honeycomb:
    {
        return find_item_info(items_other_id::TOOL, [](df::item *i) -> bool
        {
            auto def = virtual_cast<df::item_toolst>(i)->subtype;
            return def->id == "ITEM_TOOL_HONEYCOMB";
        });
    }
    case stock_item::jug:
    {
        return find_item_helper_tool(tool_uses::LIQUID_CONTAINER);
    }
    case stock_item::leather:
    {
        return find_item_info(items_other_id::SKIN_TANNED);
    }
    case stock_item::lye:
    {
        return find_item_info(items_other_id::LIQUID_MISC, [](df::item *i) -> bool
        {
            return i->getMaterial() == builtin_mats::LYE;
        });
    }
    case stock_item::meal:
    {
        return find_item_info(items_other_id::ANY_GOOD_FOOD, [](df::item *i) -> bool
        {
            return virtual_cast<df::item_foodst>(i);
        });
    }
    case stock_item::mechanism:
    {
        return find_item_info(items_other_id::TRAPPARTS);
    }
    case stock_item::metal_ore:
    {
        return find_item_info(items_other_id::BOULDER, [this](df::item *i) -> bool
        {
            return is_metal_ore(i);
        });
    }
    case stock_item::metal_strand:
    {
        return find_item_info(items_other_id::BOULDER, [](df::item *i) -> bool
        {
            MaterialInfo mat(i);
            return mat.inorganic && !mat.inorganic->thread_metal.mat_index.empty();
        });
    }
    case stock_item::milk:
    {
        // one Make cheese job per milk item (it takes the whole
        // container), and only milk in a free container can be used
        return find_item_info(items_other_id::LIQUID_MISC, [this](df::item *i) -> bool
        {
            return milk_creatures.count(i->getMaterialIndex()) && milk_creatures.at(i->getMaterialIndex()) == i->getMaterial() &&
                is_usable_milk(i);
        }, &count_stacks);
    }
    case stock_item::mill_plant:
    {
        return find_item_info(items_other_id::PLANT, [this](df::item *i) -> bool
        {
            return mill_plants.count(i->getMaterialIndex()) && mill_plants.at(i->getMaterialIndex()) == i->getMaterial();
        }, &count_stacks);
    }
    case stock_item::minecart:
    {
        return find_item_helper_tool(tool_uses::TRACK_CART);
    }
    case stock_item::nest_box:
    {
        return find_item_helper_tool(tool_uses::NEST_BOX);
    }
    case stock_item::offering_place:
    {
        return find_item_helper_tool(tool_uses::PLACE_OFFERING);
    }
    case stock_item::paper:
    {
        return find_item_info(items_other_id::SHEET);
    }
    case stock_item::pedestal:
    {
        return find_item_helper_tool(tool_uses::DISPLAY_OBJECT);
    }
    case stock_item::pick:
    {
        return find_item_helper_digger(job_skill::MINING);
    }
    case stock_item::pipe_section:
    {
        return find_item_info(items_other_id::PIPE_SECTION);
    }
    case stock_item::plaster_powder:
    {
        return find_item_info(items_other_id::POWDER_MISC, [](df::item *i) -> bool
        {
            MaterialInfo mat(i);
            return mat.material && mat.material->hardens_with_water.mat_type != -1;
        });
    }
    case stock_item::potash:
    {
        return find_item_info(items_other_id::BAR, [](df::item *i) -> bool
        {
            return i->getMaterial() == builtin_mats::POTASH;
        });
    }
    case stock_item::quern:
    {
        return find_item_info(items_other_id::QUERN);
    }
    case stock_item::quire:
    {
        return find_item_info(items_other_id::TOOL, [this](df::item *i) -> bool
        {
            auto def = virtual_cast<df::item_toolst>(i)->subtype;
            return std::find(def->tool_use.begin(), def->tool_use.end(), tool_uses::CONTAIN_WRITING) != def->tool_use.end() &&
                def->flags.is_set(tool_flags::INCOMPLETE_ITEM) && !i->hasSpecificImprovements(improvement_type::WRITING);
        });
    }
    case stock_item::quiver:
    {
        return find_item_info(items_other_id::QUIVER, [](df::item *) -> bool { return true; }, &find_item_info::default_count, &is_free_unassigned);
    }
    case stock_item::raw_coke:
    {
        return find_item_info(items_other_id::BOULDER, [this](df::item *i) -> bool
        {
            return !is_raw_coke(i).empty();
        });
    }
    case stock_item::raw_fish:
    {
        return find_item_info(items_other_id::FISH_RAW, [](df::item *i) -> bool
        {
            return !i->flags.bits.rotten;
        });
    }
    case stock_item::rope:
    {
        return find_item_info(items_other_id::CHAIN);
    }
    case stock_item::rough_gem:
    {
        return find_item_info(items_other_id::ROUGH, [](df::item *i) -> bool
        {
            return i->getMaterial() == 0;
        });
    }
    case stock_item::screw:
    {
        std::set<int16_t> idefs;
        for (auto id : plotinfo->main.fortress_entity->entity_raw->equipment.trapcomp_id)
        {
            auto def = df::itemdef_trapcompst::find(id);

            if (def->flags.is_set(trapcomp_flags::IS_SCREW))
            {
                idefs.insert(id);
            }
        }

        return find_item_info(items_other_id::TRAPCOMP, [idefs](df::item *item) -> bool
        {
            return idefs.count(item->getSubtype());
        }, &find_item_info::default_count, [this](df::item *i) -> bool {
            return is_item_free(i);
        }, idefs, false);
    }
    case stock_item::shell:
    {
        return find_item_info(items_other_id::CORPSEPIECE, [](df::item *item) -> bool
        {
            df::item_corpsepiecest *i = virtual_cast<df::item_corpsepiecest>(item);
            return i->corpse_flags.bits.shell && !i->corpse_flags.bits.unbutchered;
        });
    }
    case stock_item::skull:
    {
        return find_item_info(items_other_id::CORPSEPIECE, [](df::item *item) -> bool
        {
            df::item_corpsepiecest *i = virtual_cast<df::item_corpsepiecest>(item);
            auto race = df::creature_raw::find(i->race);
            auto caste = race ? race->caste.at(i->caste) : nullptr;
            return i->corpse_flags.bits.skull && !i->corpse_flags.bits.unbutchered && (!caste || !caste->flags.is_set(caste_raw_flags::CAN_LEARN));
        });
    }
    case stock_item::slab:
    {
        return find_item_info(items_other_id::SLAB, [](df::item *i) -> bool
        {
            return i->getSlabEngravingType() == slab_engraving_type::Slab;
        });
    }
    case stock_item::slurry:
    {
        return find_item_info(items_other_id::GLOB, [](df::item *i) -> bool
        {
            if (!virtual_cast<df::item_globst>(i)->glob_flags.bits.paste)
            {
                return false;
            }

            MaterialInfo mat(i);
            for (auto it : mat.material->reaction_class)
            {
                if (*it == "PAPER_SLURRY")
                {
                    return true;
                }
            }

            return false;
        });
    }
    case stock_item::slurry_plant:
    {
        return find_item_info(items_other_id::PLANT, [this](df::item *i) -> bool
        {
            return slurry_plants.count(i->getMaterialIndex()) && slurry_plants.at(i->getMaterialIndex()) == i->getMaterial();
        });
    }
    case stock_item::soap:
    {
        return find_item_info(items_other_id::BAR, [](df::item *i) -> bool
        {
            MaterialInfo mat(i);
            return mat.material && mat.material->flags.is_set(material_flags::SOAP);
        });
    }
    case stock_item::splint:
    {
        return find_item_info(items_other_id::SPLINT);
    }
    case stock_item::statue:
    {
        return find_item_info(items_other_id::STATUE);
    }
    case stock_item::stepladder:
    {
        return find_item_helper_tool(tool_uses::STAND_AND_WORK_ABOVE);
    }
    case stock_item::stone:
    {
        return find_item_info(items_other_id::BOULDER, [](df::item *i) -> bool
        {
            return !plotinfo->economic_stone[i->getMaterialIndex()];
        });
    }
    case stock_item::table:
    {
        return find_item_info(items_other_id::TABLE);
    }
    case stock_item::tallow:
    {
        return find_item_info(items_other_id::GLOB, [](df::item *i) -> bool
        {
            MaterialInfo mat(i);
            return mat.material && mat.material->id == "TALLOW";
        });
    }
    case stock_item::thread:
    {
        return find_item_info(items_other_id::THREAD, [](df::item *i) -> bool
        {
            return !i->flags.bits.spider_web && virtual_cast<df::item_threadst>(i)->dimension == 15000;
        });
    }
    case stock_item::thread_plant:
    {
        return find_item_info(items_other_id::PLANT, [this](df::item *i) -> bool
        {
            return thread_plants.count(i->getMaterialIndex()) && thread_plants.at(i->getMaterialIndex()) == i->getMaterial();
        }, &count_stacks);
    }
    case stock_item::thread_seeds:
    {
        return find_item_info(items_other_id::SEEDS, [this](df::item *i) -> bool
        {
            return thread_plants.count(i->getMaterialIndex()) && grow_plants.count(i->getMaterialIndex());
        });
    }
    case stock_item::toy:
    {
        return find_item_info(items_other_id::TOY);
    }
    case stock_item::traction_bench:
    {
        return find_item_info(items_other_id::TRACTION_BENCH);
    }
    case stock_item::weapon_melee:
    {
        return find_item_helper_weapon();
    }
    case stock_item::weapon_rack:
    {
        return find_item_info(items_other_id::WEAPONRACK);
    }
    case stock_item::weapon_ranged:
    {
        return find_item_helper_weapon(job_skill::NONE, false, true);
    }
    case stock_item::weapon_training:
    {
        return find_item_helper_weapon(job_skill::NONE, true);
    }
    case stock_item::wheelbarrow:
    {
        return find_item_helper_tool(tool_uses::HEAVY_OBJECT_HAULING);
    }
    case stock_item::wood:
    {
        return find_item_info(items_other_id::WOOD);
    }
    case stock_item::wool:
    {
        // used for SpinThread which currently ignores the material_amount
        // note: if it didn't, use either HairWool or Yarn but not both
        // Only true wool (a [YARN] material: sheep, llama, alpaca...) counts.
        // Hair (yak, reindeer, cow) spins into thread that can't be woven
        // and that no stockpile takes: Chantedink 219 had 126 hair threads
        // piled on its four farmer's workshops and 3 woven-able yarn threads.
        return find_item_info(items_other_id::CORPSEPIECE, [](df::item *item) -> bool
        {
            df::item_corpsepiecest *i = virtual_cast<df::item_corpsepiecest>(item);
            if (!i->corpse_flags.bits.hair_wool && !i->corpse_flags.bits.yarn)
                return false;
            MaterialInfo mi(item);
            return mi.material && mi.material->flags.is_set(material_flags::YARN);
        });
    }
    case stock_item::written_on_quire:
    {
        return find_item_info(items_other_id::TOOL, [this](df::item *i) -> bool
        {
            auto def = virtual_cast<df::item_toolst>(i)->subtype;
            return std::find(def->tool_use.begin(), def->tool_use.end(), tool_uses::CONTAIN_WRITING) != def->tool_use.end() &&
                def->flags.is_set(tool_flags::INCOMPLETE_ITEM) && i->hasSpecificImprovements(improvement_type::WRITING);
        });
    }
    case stock_item::_stock_item_count:
    {
        break;
    }
    }

    throw DFHack::Error::InvalidArgument();
}

template<typename I>
static Stocks::find_item_info find_item_helper_equip_helper(df::items_other_id oidx, std::set<int16_t> idefs, std::function<bool(I *)> pred = [](I *) -> bool { return true; }, std::function<bool(I *)> free = [](I *) -> bool { return true; }, bool count_min = true)
{
    auto match = [idefs, pred](df::item *item) -> bool
    {
        if (auto u = Items::getHolderUnit(item))
        {
            if (!Units::isCitizen(u))
            {
                return false;
            }
        }

        I *i = virtual_cast<I>(item);

        return i && idefs.count(i->subtype->subtype) && pred(i);
    };

    return Stocks::find_item_info(oidx, match, &Stocks::find_item_info::default_count, [free](df::item *i) -> bool
    {
        // gear marked for melting is going into the smelter, not to anyone:
        // two such axes had counted as the fort's whole supply
        return Stocks::is_item_free(i) && !i->flags.bits.melt && free(virtual_cast<I>(i));
    }, idefs, count_min);
};

static Stocks::find_item_info find_item_helper_weapon_helper(const std::vector<int16_t> & defs, df::job_skill skill, bool training, bool ranged = false, bool count_min = true)
{
    std::set<int16_t> idefs;
    for (int16_t id : defs)
    {
        auto def = df::itemdef_weaponst::find(id);

        if (skill != job_skill::NONE && (ranged ? def->skill_ranged : def->skill_melee) != skill)
        {
            continue;
        }

        if (ranged == (def->skill_ranged == job_skill::NONE))
        {
            continue;
        }

        if (def->flags.is_set(weapon_flags::TRAINING) != training)
        {
            continue;
        }

        idefs.insert(id);
    }

    return find_item_helper_equip_helper<df::item_weaponst>(items_other_id::WEAPON, idefs, [](df::item_weaponst *) -> bool { return true; }, [](df::item_weaponst *) -> bool { return true; }, count_min);
}

Stocks::find_item_info Stocks::find_item_helper_weapon(df::job_skill skill, bool training, bool ranged)
{
    return find_item_helper_weapon_helper(plotinfo->main.fortress_entity->entity_raw->equipment.weapon_id, skill, training, ranged, skill == job_skill::NONE);
}

Stocks::find_item_info Stocks::find_item_helper_digger(df::job_skill skill, bool training)
{
    return find_item_helper_weapon_helper(plotinfo->main.fortress_entity->entity_raw->equipment.digger_id, skill, training, false, skill == job_skill::NONE);
}

Stocks::find_item_info Stocks::find_item_helper_ammo(df::job_skill skill, bool training, bool metal)
{
    auto classes = find_ammo_classes(skill, training);

    std::set<int16_t> idefs;
    for (int16_t id : plotinfo->main.fortress_entity->entity_raw->equipment.ammo_id)
    {
        auto def = df::itemdef_ammost::find(id);

        if (!classes.count(def->ammo_class))
        {
            continue;
        }

        idefs.insert(id);
    }

    // capture `metal` BY VALUE: the lambda is stored in the returned
    // find_item_info and called after this function returns, so a [&]
    // capture read a dead stack slot. Chantedink 227: ammo_combat and
    // ammo_training both read 25 free with ~12000 metal and ~115000 other
    // bolts in reach, and df-ai queued bolt orders every game week.
    return find_item_helper_equip_helper<df::item_ammost>(items_other_id::AMMO, idefs, [metal](df::item_ammost *i) -> bool
        {
            bool is_metal = i->mat_type == 0;
            return metal == is_metal;
        });
}

template<typename D>
static bool is_armor_metal(D *def) { return def->props.flags.is_set(armor_general_flags::METAL); }

template<typename I>
static Stocks::find_item_info find_item_helper_armor_helper(df::items_other_id oidx, const std::vector<int16_t> & ids, std::function<bool(decltype(I::subtype))> pred = &is_armor_metal<typename std::remove_pointer<decltype(I::subtype)>::type>)
{
    typedef typename std::remove_pointer<decltype(I::subtype)>::type D;
    std::set<int16_t> idefs;
    for (auto id : ids)
    {
        if (pred(D::find(id)))
        {
            idefs.insert(id);
        }
    }
    return find_item_helper_equip_helper<I>(oidx, idefs, [](I *i) -> bool
    {
        return i->mat_type == 0; // XXX
    });
}

Stocks::find_item_info Stocks::find_item_helper_armor(df::items_other_id oidx)
{
    auto & ue = plotinfo->main.fortress_entity->entity_raw->equipment;
    switch (oidx)
    {
    case items_other_id::ARMOR:
        return find_item_helper_armor_helper<df::item_armorst>(oidx, ue.armor_id);
    case items_other_id::SHIELD:
        return find_item_helper_armor_helper<df::item_shieldst>(oidx, ue.shield_id, [](df::itemdef_shieldst *) -> bool { return true; });
    case items_other_id::HELM:
        return find_item_helper_armor_helper<df::item_helmst>(oidx, ue.helm_id);
    case items_other_id::PANTS:
        return find_item_helper_armor_helper<df::item_pantsst>(oidx, ue.pants_id);
    case items_other_id::GLOVES:
        return find_item_helper_armor_helper<df::item_glovesst>(oidx, ue.gloves_id);
    case items_other_id::SHOES:
        return find_item_helper_armor_helper<df::item_shoesst>(oidx, ue.shoes_id);
    default:
        throw DFHack::Error::InvalidArgument();
    }
}

template<typename I>
static Stocks::find_item_info find_item_helper_clothes_helper(df::items_other_id oidx, const std::vector<int16_t> & ids)
{
    typedef typename std::remove_pointer<decltype(I::subtype)>::type D;
    std::set<int16_t> idefs;
    for (auto id : ids)
    {
        D *def = D::find(id);
        if (def->props.flags.is_set(armor_general_flags::SOFT)) // XXX
        {
            idefs.insert(id);
        }
    }
    return find_item_helper_equip_helper<I>(oidx, idefs, [](I *i) -> bool
    {
        return i->mat_type != 0; // XXX
    }, [](I *i) -> bool
    {
        return i->wear == 0;
    });
}

Stocks::find_item_info Stocks::find_item_helper_clothes(df::items_other_id oidx)
{
    auto & ue = plotinfo->main.fortress_entity->entity_raw->equipment;
    switch (oidx)
    {
    case items_other_id::ARMOR:
        return find_item_helper_clothes_helper<df::item_armorst>(oidx, ue.armor_id);
    case items_other_id::HELM:
        return find_item_helper_clothes_helper<df::item_helmst>(oidx, ue.helm_id);
    case items_other_id::PANTS:
        return find_item_helper_clothes_helper<df::item_pantsst>(oidx, ue.pants_id);
    case items_other_id::GLOVES:
        return find_item_helper_clothes_helper<df::item_glovesst>(oidx, ue.gloves_id);
    case items_other_id::SHOES:
        return find_item_helper_clothes_helper<df::item_shoesst>(oidx, ue.shoes_id);
    default:
        throw DFHack::Error::InvalidArgument();
    }
}

Stocks::find_item_info Stocks::find_item_helper_tool(df::tool_uses use, std::function<bool(df::itemdef_toolst *)> pred)
{
    const auto & tool_id = plotinfo->main.fortress_entity->entity_raw->equipment.tool_id;
    std::set<int16_t> idefs;
    for (auto def : world->raws.itemdefs.tools_by_type[use])
    {
        if (std::find(tool_id.begin(), tool_id.end(), def->subtype) != tool_id.end() && pred(def))
        {
            idefs.insert(def->subtype);
        }
    }

    return find_item_info(items_other_id::TOOL, [this, idefs](df::item *item) -> bool
    {
        auto i = virtual_cast<df::item_toolst>(item);
        return i && idefs.count(i->subtype->subtype);
    }, &find_item_info::default_count, [](df::item *item) -> bool
    {
        // is_item_free too (it was missing here): the free test replaces
        // the default one, so traders' pots at the depot, full pots and
        // pots in jobs all counted as free food storage. At Chantedink
        // 65 "free" pots were 48 caravan pots, 9 full ones at the depot
        // and 8 others, with 2 really empty, while every empty barrel
        // and pot sat claimed as a stockpile's container: brewing
        // cancelled "Needs empty food storage item" ~136 times per 20000
        // gamelog lines and no pot was ever ordered.
        auto i = virtual_cast<df::item_toolst>(item);
        return i && is_item_free(item) && i->stockpile.id == -1 && (i->vehicle_id == -1 || df::vehicle::find(i->vehicle_id)->route_id == -1);
    }, idefs, false);
}
