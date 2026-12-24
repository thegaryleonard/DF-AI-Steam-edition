#include "ai.h"
#include "stocks.h"

#include "modules/Items.h"
#include "modules/Maps.h"
#include "modules/Materials.h"
#include "df/material.h"
#include "df/item_actual.h"

#include "df/building_actual.h"
#include "df/buildingitemst.h"
#include "df/general_ref_building_holderst.h"
#include "df/general_ref_contained_in_itemst.h"
#include "df/general_ref_contains_itemst.h"
#include "df/general_ref_entity_itemownerst.h"
#include "df/plotinfost.h"
#include "df/general_ref_unit_holderst.h"
#include "df/item_boulderst.h"
#include "df/job.h"
#include "df/reaction.h"
#include "df/reaction_reagent_itemst.h"
#include "df/reaction_product_itemst.h"
#include "df/unit.h"
#include "df/inv_item_role_type.h"
#include "df/unit_inventory_item.h"
#include "df/world.h"

REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

// check if an item is free to use
bool Stocks::is_item_free(df::item *i, bool allow_nonempty)
{
    if (!i ||
        i->flags.bits.trader || // merchant's item
        i->flags.bits.construction ||
        i->flags.bits.encased ||
        i->flags.bits.removed || // deleted object
        i->flags.bits.forbid || // user forbidden (or dumped)
        i->flags.bits.dump)
    {
        return false;
    }

    // A caravan's goods (not bought), anything waiting at the trade depot,
    // and what sits in placed chests and cabinets (hospital supplies,
    // citizens' things) are not stock: at Divedfountain 122 of the 150
    // cloth were the merchants' or at the depot, so
    // df-ai kept ordering rope, bags and clothes that failed ~9000 times
    // with "Needs 1 unused plant cloth".
    for (auto ref : i->general_refs)
    {
        if (auto own = virtual_cast<df::general_ref_entity_itemownerst>(ref))
        {
            if (own->entity_id != plotinfo->group_id && own->entity_id != plotinfo->civ_id)
                return false;
        }
        else if (virtual_cast<df::general_ref_building_holderst>(ref))
        {
            auto bld = ref->getBuilding();
            if (bld && (bld->getType() == building_type::Box || bld->getType() == building_type::Cabinet ||
                bld->getType() == building_type::TradeDepot)) // goods waiting at the depot are for trade
                return false;
        }
    }

    if (i->flags.bits.in_job)
    {
        for (auto ref : i->specific_refs)
        {
            if (ref->type == specific_ref_type::JOB)
            {
                if (ENUM_ATTR(job_type, type, ref->data.job->job_type) != job_type_class::Hauling)
                {
                    return false;
                }
            }
        }
    }

    if (i->flags.bits.container && !allow_nonempty)
    {
        // is empty
        for (auto ir = i->general_refs.begin(); ir != i->general_refs.end(); ir++)
        {
            if (virtual_cast<df::general_ref_contains_itemst>(*ir))
            {
                return false;
            }
        }
    }

    if (i->flags.bits.in_inventory)
    {
        // is not in a unit's inventory (ignore if it is simply hauled)
        for (auto ir : i->general_refs)
        {
            if (auto u = virtual_cast<df::general_ref_unit_holderst>(ir) ? ir->getUnit() : nullptr)
            {
                auto & inv = u->inventory;
                for (auto ii : inv)
                {
                    if (ii->item == i && ii->mode != df::inv_item_role_type::Hauled)
                    {
                        return false;
                    }
                }
            }
            if (virtual_cast<df::general_ref_contained_in_itemst>(ir) && !is_item_free((ir)->getItem(), true))
            {
                return false;
            }
        }
    }

    if (i->flags.bits.in_building)
    {
        // is not part of a building construction materials
        for (auto ir = i->general_refs.begin(); ir != i->general_refs.end(); ir++)
        {
            if (auto bld = virtual_cast<df::general_ref_building_holderst>(*ir) ? virtual_cast<df::building_actual>((*ir)->getBuilding()) : nullptr)
            {
                auto & inv = bld->contained_items;
                for (auto bi = inv.begin(); bi != inv.end(); bi++)
                {
                    if ((*bi)->use_mode == 2 && (*bi)->item == i)
                    {
                        return false;
                    }
                }
            }
        }
    }

    df::coord pos = Items::getPosition(i);
    if (!pos.isValid())
    {
        return false;
    }

    extern std::unique_ptr<AI> dwarfAI; // XXX

    // If no dwarf can walk to it from the fort entrance, it's probably up in
    // a tree or down in the caverns.
    if (Maps::getTileWalkable(dwarfAI->fort_entrance_pos()) != Maps::getTileWalkable(pos))
    {
        return false;
    }

    df::tile_designation *td = Maps::getTileDesignation(pos);
    return td && !td->bits.hidden && td->bits.flow_size < 4;
}

// Milk a "Make cheese" job can take: cheese-making milk (CHEESE_MAT),
// not rotten or frozen, in a container (barrel, bucket, pot) that no
// building holds. One job takes one milk item (the whole container), so
// callers count items, not units. Sculpturebells 129: df-ai counted a loose
// 10-unit goat's milk lying in a farmer's workshop for 83000 ticks (no
// container) as 10 milk, ordered 26 cheese jobs (#6036; the 10-job #5936
// before it ran to -1 left), and DF's jobs cancelled "Make cheese: Needs
// unrotten milk item" 236 times in 6000 gamelog lines, the second top
// cancel; the fort's 10 other milk barrels were a caravan's, at the depot.
bool Stocks::is_usable_milk(df::item *i)
{
    if (!i || i->getType() != item_type::LIQUID_MISC || i->flags.bits.rotten)
        return false;
    MaterialInfo mi(i);
    if (!mi.material)
        return false;
    bool cheese = false;
    for (auto id : mi.material->reaction_product.id)
    {
        if (id && *id == "CHEESE_MAT")
        {
            cheese = true;
            break;
        }
    }
    if (!cheese)
        return false;
    int32_t melt = mi.material->heat.melting_point;
    auto ia = virtual_cast<df::item_actual>(i);
    if (ia && melt != 60001 && int32_t(ia->temperature.whole) < melt)
        return false; // frozen milk is never made into cheese
    auto c = Items::getContainer(i);
    if (!c)
        return false;
    if (!c->flags.bits.in_job && Items::getHolderBuilding(c))
        return false;
    return true;
}

bool Stocks::is_metal_ore(int32_t mi)
{
    return world->raws.inorganics.all[mi]->flags.is_set(inorganic_flags::METAL_ORE);
}

bool Stocks::is_metal_ore(df::item *i)
{
    if (virtual_cast<df::item_boulderst>(i) && i->getMaterial() == 0)
    {
        return is_metal_ore(i->getMaterialIndex());
    }
    return false;
}

std::string Stocks::is_raw_coke(int32_t mi)
{
    // mat_index => custom reaction name
    if (raw_coke.empty())
    {
        for (auto r : world->raws.reactions.reactions)
        {
            if (r->reagents.size() != 1)
                continue;

            int32_t mat;

            bool found = false;
            for (auto rr : r->reagents)
            {
                df::reaction_reagent_itemst *rri = virtual_cast<df::reaction_reagent_itemst>(rr);
                if (rri && rri->item_type == item_type::BOULDER && rri->mat_type == 0)
                {
                    mat = rri->mat_index;
                    found = true;
                    break;
                }
            }
            if (!found)
                continue;

            found = false;
            for (auto rp : r->products)
            {
                df::reaction_product_itemst *rpi = virtual_cast<df::reaction_product_itemst>(rp);
                if (rpi && rpi->item_type == item_type::BAR && MaterialInfo(rpi).material->id == "COAL")
                {
                    found = true;
                    break;
                }
            }
            if (!found)
                continue;

            // XXX check input size vs output size ?
            raw_coke[mat] = r->code;
            raw_coke_inv[r->code] = mat;
        }
    }
    return raw_coke.count(mi) ? raw_coke.at(mi) : "";
}

std::string Stocks::is_raw_coke(df::item *i)
{
    if (virtual_cast<df::item_boulderst>(i) && i->getMaterial() == 0)
    {
        return is_raw_coke(i->getMaterialIndex());
    }
    return "";
}

bool Stocks::is_gypsum(int32_t mi)
{
    for (auto c = world->raws.inorganics.all[mi]->material.reaction_class.begin(); c != world->raws.inorganics.all[mi]->material.reaction_class.end(); c++)
    {
        if (**c == "GYPSUM") // XXX
        {
            return true;
        }
    }
    return false;
}

bool Stocks::is_gypsum(df::item *i)
{
    if (virtual_cast<df::item_boulderst>(i) && i->getMaterial() == 0)
    {
        return is_gypsum(i->getMaterialIndex());
    }
    return false;
}
