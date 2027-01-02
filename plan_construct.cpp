#include "ai.h"
#include "df/buildingitemst.h"
#include "plan.h"
#include "debug.h"

#include "modules/Buildings.h"
#include "modules/Job.h"
#include "modules/Maps.h"
#include "modules/Materials.h"
#include "modules/Units.h"

#include "df/block_square_event_material_spatterst.h"
#include "df/building_archerytargetst.h"
#include "df/building_civzonest.h"
#include "df/building_coffinst.h"
#include "df/building_def_furnacest.h"
#include "df/building_def_item.h"
#include "df/building_def_workshopst.h"
#include "df/building_doorst.h"
#include "df/building_floodgatest.h"
#include "df/building_furnacest.h"
#include "df/building_hatchst.h"
#include "df/building_stockpilest.h"
#include "df/building_tablest.h"
#include "df/building_trapst.h"
#include "df/building_workshopst.h"
#include "df/builtin_mats.h"
#include "df/general_ref_building_holderst.h"
#include "df/general_ref_building_triggertargetst.h"
#include "df/item_boulderst.h"
#include "df/job.h"
#include "df/job_item.h"
#include "df/map_block.h"
#include "df/plant.h"
#include "df/plotinfost.h"
#include "df/viewscreen_dwarfmodest.h"
#include "df/inorganic_raw.h"
#include "df/item.h"
#include "df/world.h"
#include "stocks.h"

REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

static bool find_item(df::items_other_id idx, df::item *&item, bool fire_safe = false, bool non_economic = false)
{
    for (auto it = world->items.other[idx].begin(); it != world->items.other[idx].end(); it++)
    {
        df::item *i = *it;
        if (Stocks::is_item_free(i) &&
            (!fire_safe || i->isTemperatureSafe(1)) &&
            (!non_economic || virtual_cast<df::item_boulderst>(i)->mat_type != 0 || !plotinfo->economic_stone[virtual_cast<df::item_boulderst>(i)->mat_index]))
        {
            item = i;
            return true;
        }
    }
    return false;
}

static bool find_items(df::items_other_id idx, std::vector<df::item *> & items, size_t n, bool fire_safe = false, bool non_economic = false)
{
    size_t j = 0;
    for (auto it = world->items.other[idx].begin(); it != world->items.other[idx].end(); it++)
    {
        df::item *i = *it;
        if (Stocks::is_item_free(i) &&
            (!fire_safe || i->isTemperatureSafe(1)) &&
            (!non_economic || virtual_cast<df::item_boulderst>(i)->mat_type != 0 || !plotinfo->economic_stone[virtual_cast<df::item_boulderst>(i)->mat_index]))
        {
            items.push_back(i);
            j++;
            if (j == n)
                return true;
        }
    }
    return false;
}

// Not perfect, but it should at least cut down on cancellation spam.
static bool find_items(const std::vector<df::job_item *> & filters, std::vector<df::item *> & items, std::ostream & reason)
{
    bool found_all = true;

    for (auto filter : filters)
    {
        int32_t found = 0;

        for (auto i : world->items.other[items_other_id::IN_PLAY])
        {
            if (std::find(items.begin(), items.end(), i) != items.end())
            {
                continue;
            }

            ItemTypeInfo iinfo(i);
            MaterialInfo minfo(i);
            if (!iinfo.matches(*filter, &minfo, true) || (filter->item_type != item_type::NONE && i->getType() != filter->item_type))
            {
                continue;
            }

            if (!Stocks::is_item_free(i))
            {
                continue;
            }

            items.push_back(i);
            found++;

            if (filter->quantity <= found)
            {
                break;
            }
        }

        if (filter->quantity > found)
        {
            if (found_all)
            {
                reason << "could not find ";
                found_all = false;
            }
            else
            {
                reason << " or ";
            }

            reason << ItemTypeInfo(filter->item_type, filter->item_subtype).toString();
        }
    }
    return found_all;
}

template<typename T>
static df::job_item *make_job_item(T *t)
{
    df::job_item *item = new df::job_item();
    item->item_type = t->item_type;
    item->item_subtype = t->item_subtype;
    item->mat_type = t->mat_type;
    item->mat_index = t->mat_index;
    item->reaction_class = t->reaction_class;
    item->has_material_reaction_product = t->has_material_reaction_product;
    item->flags1.whole = t->flags1.whole;
    item->flags2.whole = t->flags2.whole;
    item->flags3.whole = t->flags3.whole;
    item->flags4 = t->flags4;
    item->flags5 = t->flags5;
    item->metal_ore = t->metal_ore;
    item->min_dimension = t->min_dimension;
    item->quantity = t->quantity;
    item->has_tool_use = t->has_tool_use;
    return item;
}

bool Plan::construct_room(color_ostream & out, room *r)
{
    ai.debug(out, "construct " + AI::describe_room(r));

    if (r->required_value > 0)
    {
        add_task(task_type::monitor_room_value, r);
    }

    if (r->type == room_type::corridor && r->corridor_type == corridor_type::pitshaft)
    {
        furnish_room(out, r);
        // channel the shaft open, then seal its access stair (try_digpitshaft)
        add_task(task_type::dig_garbage, r);
        return true;
    }

    if (r->type == room_type::corridor)
    {
        return furnish_room(out, r);
    }

    if (r->type == room_type::stockpile)
    {
        furnish_room(out, r);
        add_task(task_type::construct_stockpile, r);
        return true;
    }

    if (r->type == room_type::tradedepot)
    {
        add_task(task_type::construct_tradedepot, r);
        return true;
    }

    if (r->type == room_type::workshop)
    {
        add_task(task_type::construct_workshop, r);
        return true;
    }

    if (r->type == room_type::furnace)
    {
        add_task(task_type::construct_furnace, r);
        return true;
    }

    if (r->type == room_type::farmplot)
    {
        add_task(task_type::construct_farmplot, r);
        return true;
    }

    if (r->type == room_type::windmill)
    {
        add_task(task_type::construct_windmill, r);
        return true;
    }

    if (r->type == room_type::cistern)
    {
        return construct_cistern(out, r);
    }

    if (r->type == room_type::cemetery)
    {
        return furnish_room(out, r);
    }

    if (r->type == room_type::infirmary || r->type == room_type::pasture || r->type == room_type::pitcage || r->type == room_type::pond || r->type == room_type::location || r->type == room_type::garbagedump)
    {
        furnish_room(out, r);
        std::ostringstream discard;
        if (try_construct_activityzone(out, r, discard))
            return true;
        add_task(task_type::construct_activityzone, r);
        return true;
    }

    if (r->type == room_type::dininghall)
    {
        if (!r->temporary)
        {
            if (room *t = ai.find_room(room_type::dininghall, [](room *r) -> bool { return r->temporary; }))
            {
                move_dininghall_fromtemp(out, r, t);
            }
        }
        return furnish_room(out, r);
    }

    return furnish_room(out, r);
}

bool Plan::furnish_room(color_ostream &, room *r)
{
    for (auto it = r->layout.begin(); it != r->layout.end(); it++)
    {
        furniture *f = *it;
        add_task(task_type::furnish, r, f);
    }
    r->status = room_status::finished;
    return true;
}

const static struct traptypes
{
    std::map<std::string, df::trap_type> map;
    traptypes()
    {
        map["cage"] = trap_type::CageTrap;
        map["lever"] = trap_type::Lever;
        map["trackstop"] = trap_type::TrackStop;
    }
} traptypes;

bool Plan::try_furnish(color_ostream & out, room *r, furniture *f, std::ostream & reason)
{
    if (f->bld_id != -1)
        return true;
    if (f->ignore)
        return true;

    df::coord tgtile = r->min + f->pos;
    DFAI_ASSERT_VALID_TILE(tgtile, " (furniture position for " << AI::describe_furniture(f) << " in room " << AI::describe_room(r) << ")");

    df::tiletype tt = *Maps::getTileType(tgtile);
    if (f->construction != construction_type::NONE)
    {
        if (try_furnish_construction(out, f->construction, tgtile, reason))
        {
            if (f->type == layout_type::none)
                return true;
        }
        else
        {
            return false; // don't try to furnish item before construction is done
        }
    }

    if (ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, tt)) == tiletype_shape_basic::Wall)
    {
        reason << "waiting for wall to be excavated";
        return false;
    }

    if (f->dig == tile_dig_designation::Channel && f->type != layout_type::none &&
        ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, tt)) != tiletype_shape_basic::Open)
    {
        // a hatch (or well) goes over the hole, not on the floor that is
        // still waiting to be channeled (underground pits dig their floors first)
        reason << "waiting for channel";
        return false;
    }

    df::building_type building_type = building_type::NONE;
    int building_subtype = -1;
    stock_item::item stocks_furniture_type;

    switch (f->type)
    {
    case layout_type::none:
        return true;

    case layout_type::archery_target:
        return try_furnish_archerytarget(out, r, f, tgtile, reason);
    case layout_type::armor_stand:
        building_type = building_type::Armorstand;
        stocks_furniture_type = stock_item::armor_stand;
        break;
    case layout_type::bed:
        building_type = building_type::Bed;
        stocks_furniture_type = stock_item::bed;
        break;
    case layout_type::bookcase:
        building_type = building_type::Bookcase;
        stocks_furniture_type = stock_item::bookcase;
        break;
    case layout_type::cabinet:
        building_type = building_type::Cabinet;
        stocks_furniture_type = stock_item::cabinet;
        break;
    case layout_type::cage:
        building_type = building_type::Cage;
        stocks_furniture_type = stock_item::cage_metal;
        break;
    case layout_type::cage_trap:
        if (ai.stocks.count_free[stock_item::cage] < 1)
        {
            // avoid too much spam
            reason << "no empty cages available";
            return false;
        }
        building_type = building_type::Trap;
        building_subtype = trap_type::CageTrap;
        stocks_furniture_type = stock_item::mechanism;
        break;
    case layout_type::chair:
        building_type = building_type::Chair;
        stocks_furniture_type = stock_item::chair;
        break;
    case layout_type::chest:
        building_type = building_type::Box;
        stocks_furniture_type = stock_item::chest;
        break;
    case layout_type::coffin:
        building_type = building_type::Coffin;
        stocks_furniture_type = stock_item::coffin;
        break;
    case layout_type::door:
    {
        auto check_wall = [&](int16_t dx, int16_t dy) -> bool
        {
            auto tt = *Maps::getTileType(tgtile.x + dx, tgtile.y + dy, tgtile.z);
            return ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, tt)) == tiletype_shape_basic::Wall;
        };
        if (!check_wall(-1, 0) && !check_wall(1, 0) && !check_wall(0, -1) && !check_wall(0, 1))
        {
            reason << "need adjacent wall";
            return false;
        }
        building_type = building_type::Door;
        stocks_furniture_type = stock_item::door;
        break;
    }
    case layout_type::floodgate:
        // require the floor to be smooth before we build a floodgate on it
        // because we can't smooth a floor under an open floodgate.
        if (!is_smooth(tgtile))
        {
            std::set<df::coord> tiles;
            tiles.insert(tgtile);
            smooth(tiles);
            reason << "floor under floodgate is not smooth";
            return false;
        }
        building_type = building_type::Floodgate;
        stocks_furniture_type = stock_item::floodgate;
        break;
    case layout_type::gear_assembly:
        building_type = building_type::GearAssembly;
        stocks_furniture_type = stock_item::mechanism;
        break;
    case layout_type::hatch:
        building_type = building_type::Hatch;
        stocks_furniture_type = stock_item::hatch_cover;
        break;
    case layout_type::hive:
        building_type = building_type::Hive;
        stocks_furniture_type = stock_item::hive;
        break;
    case layout_type::lever:
        building_type = building_type::Trap;
        building_subtype = trap_type::Lever;
        stocks_furniture_type = stock_item::mechanism;
        break;
    case layout_type::nest_box:
        building_type = building_type::NestBox;
        stocks_furniture_type = stock_item::nest_box;
        break;
    case layout_type::offering_place:
        building_type = building_type::OfferingPlace;
        stocks_furniture_type = stock_item::offering_place;
        break;
    case layout_type::pedestal:
        building_type = building_type::DisplayFurniture;
        stocks_furniture_type = stock_item::pedestal;
        break;
    case layout_type::restraint:
        building_type = building_type::Chain;
        stocks_furniture_type = stock_item::rope;
        break;
    case layout_type::roller:
        return try_furnish_roller(out, r, f, tgtile, reason);
    case layout_type::statue:
        building_type = building_type::Statue;
        stocks_furniture_type = stock_item::statue;
        break;
    case layout_type::table:
        building_type = building_type::Table;
        stocks_furniture_type = stock_item::table;
        break;
    case layout_type::track_stop:
        building_type = building_type::Trap;
        building_subtype = trap_type::TrackStop;
        stocks_furniture_type = stock_item::mechanism;
        break;
    case layout_type::traction_bench:
        building_type = building_type::TractionBench;
        stocks_furniture_type = stock_item::traction_bench;
        break;
    case layout_type::vertical_axle:
        building_type = building_type::AxleVertical;
        stocks_furniture_type = stock_item::wood;
        break;
    case layout_type::weapon_rack:
        building_type = building_type::Weaponrack;
        stocks_furniture_type = stock_item::weapon_rack;
        break;
    case layout_type::well:
        return try_furnish_well(out, r, f, tgtile, reason);

    case layout_type::_layout_type_count:
        return true;
    }

    if (cache_nofurnish.count(stocks_furniture_type))
    {
        furnish_waiting[stocks_furniture_type]++;
        reason << "no " << stocks_furniture_type << " available";
        return false;
    }

    if (Maps::getTileOccupancy(tgtile)->bits.building != tile_building_occ::None)
    {
        // TODO warn if this stays for too long?
        reason << "tile occupied by building";
        return false;
    }

    if (ENUM_ATTR(tiletype, shape, tt) == tiletype_shape::RAMP)
    {
        AI::dig_tile(tgtile, f->dig);
        reason << "tile occupied by ramp";
        return false;
    }
    auto tm = ENUM_ATTR(tiletype, material, tt);
    if (tm == tiletype_material::TREE || tm == tiletype_material::ROOT)
    {
        AI::dig_tile(tgtile, f->dig);
        reason << "tile occupied by " << enum_item_key(tm);
        return false;
    }

    if (f->type == layout_type::cage_trap)
    {
        for (auto t : tasks_generic)
        {
            if (t->type == task_type::rescue_caged)
            {
                reason << "reserving mechanisms for rescue_caged task";
                return false;
            }
        }
        for (auto t : tasks_furniture)
        {
            if (t->type == task_type::furnish && t->f->type == layout_type::lever)
            {
                reason << "reserving mechanisms for lever";
                return false;
            }
        }
        if (ai.find_room(room_type::cistern, [](room *r) -> bool
            {
                for (auto f : r->layout)
                {
                    if (f->type != layout_type::floodgate)
                    {
                        continue;
                    }
                    if (auto bld = virtual_cast<df::building_floodgatest>(df::building::find(f->bld_id)))
                    {
                        bool is_attached = false;
                        for (auto i : bld->contained_items)
                        {
                            for (auto ref : i->item->general_refs)
                            {
                                if (ref->getType() == general_ref_type::BUILDING_TRIGGER)
                                {
                                    is_attached = true;
                                    break;
                                }
                            }
                            if (is_attached)
                            {
                                break;
                            }
                        }

                        if (!is_attached)
                        {
                            return true;
                        }
                    }
                }
                return false;
            }))
        {
            reason << "reserving mechanisms for cistern";
            return false;
        }
    }

    if (df::item *itm = ai.stocks.find_free_item(stocks_furniture_type))
    {
        std::ostringstream str;
        str << "furnish " << AI::describe_furniture(f) << " in " << AI::describe_room(r);
        ai.debug(out, str.str());
        df::building *bld = Buildings::allocInstance(tgtile, building_type, building_subtype);
        Buildings::setSize(bld, df::coord(1, 1, 1));
        std::vector<df::item *> item;
        item.push_back(itm);
        Buildings::constructWithItems(bld, item);
        if (f->makeroom)
        {
            r->bld_id = bld->id;
        }
        f->bld_id = bld->id;
        add_task(task_type::check_furnish, r, f);
        return true;
    }

    cache_nofurnish.insert(stocks_furniture_type);
    furnish_waiting[stocks_furniture_type]++;
    reason << "no " << stocks_furniture_type << " available";
    return false;
}

// A well in a tavern over deep water is an open shaft in a room full of
// brawling, sparring, dodging patrons: at Chantedink (187-188) 30 dwarves
// drowned in the cistern straight under the tavern's well, deaths stopped
// while the tile was filled and resumed when df-ai rebuilt the well. No well
// in a tavern when any tile of the shaft below holds 4+ water.
bool Plan::tavern_well_hazard(room *r, df::coord t)
{
    if (!r || r->type != room_type::location || r->location_type != location_type::tavern)
        return false;
    for (int16_t z = t.z - 1; z > t.z - 12 && z >= 0; z--)
    {
        df::coord c(t.x, t.y, z);
        auto td = Maps::getTileDesignation(c);
        if (!td)
            break;
        if (!td->bits.liquid_type && td->bits.flow_size >= 4)
            return true;
        auto tt = Maps::getTileType(c);
        if (tt && ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) != tiletype_shape_basic::Open)
            break;
    }
    return false;
}

// Take an existing tavern well over deep water out (DestroyBuilding job, only
// while nobody stands on or beside it, checked in the same tick) and floor
// the shaft. The well furniture is ignored for good so "fix furniture" never
// rebuilds it (it did once: the emergency fill of the tile was undone in
// ~14000 ticks). Returns true once the tile is a floor.
bool Plan::remove_tavern_well(color_ostream & out, room *r, furniture *f, df::coord t, std::ostream & reason)
{
    if (!f->ignore)
    {
        f->ignore = true;
        ai.debug(out, "well skipped: deep water under a tavern, " + AI::describe_room(r));
    }
    df::building *b = f->bld_id != -1 ? df::building::find(f->bld_id) : nullptr;
    if (!b)
        b = Buildings::findAtTile(t);
    if (b && b->getType() == building_type::Well)
    {
        for (auto j : b->jobs)
        {
            if (j->job_type == job_type::DestroyBuilding)
            {
                reason << "tavern well over deep water: waiting for it to be taken down";
                return false;
            }
        }
        for (auto u : world->units.active)
        {
            if (Units::isDead(u) || u->pos.z != t.z)
                continue;
            if (std::abs(u->pos.x - t.x) <= 1 && std::abs(u->pos.y - t.y) <= 1)
            {
                reason << "tavern well over deep water: someone stands at it";
                return false;
            }
        }
        Buildings::deconstruct(b);
        ai.debug(out, stl_sprintf("well removed: tavern well over deep water at (%d, %d, %d)", t.x, t.y, t.z));
        reason << "tavern well over deep water: taking it down";
        return false;
    }
    f->bld_id = -1;
    std::ostringstream why;
    if (try_furnish_construction(out, construction_type::Floor, t, why))
        return true;
    reason << "tavern well over deep water: flooring the shaft: " << why.str();
    return false;
}

// Floor bars over a planned well's open shaft while the cistern under it is
// dry, so nobody falls into the tavern's or hospital's hole (owner). One free
// metal bar; try_furnish_well takes them off once water is under the well.
bool Plan::bar_well_hole(color_ostream & out, room *r, df::coord t, std::ostream & reason)
{
    auto tt = Maps::getTileType(t);
    auto occ = Maps::getTileOccupancy(t);
    if (!tt || !occ)
        return false;
    auto shape = ENUM_ATTR(tiletype, shape, *tt);
    if (shape != tiletype_shape::EMPTY && shape != tiletype_shape::RAMP_TOP)
        return false; // not dug through yet (or floored): no hole
    if (occ->bits.building != tile_building_occ::None)
        return Buildings::findAtTile(t) && Buildings::findAtTile(t)->getType() == building_type::BarsFloor;
    df::item *bar = nullptr;
    for (auto it : world->items.other[items_other_id::BAR])
    {
        MaterialInfo mi(it);
        if (mi.isInorganic() && mi.inorganic->material.flags.is_set(material_flags::IS_METAL) && Stocks::is_item_free(it))
        {
            bar = it;
            break;
        }
    }
    if (!bar)
    {
        reason << "no free metal bar for floor bars over the open well shaft; ";
        return false;
    }
    auto bld = Buildings::allocInstance(t, building_type::BarsFloor);
    if (!bld)
        return false;
    Buildings::setSize(bld, df::coord(1, 1, 1));
    std::vector<df::item *> items{bar};
    if (!Buildings::constructWithItems(bld, items))
        return false;
    ai.debug(out, stl_sprintf("well: floor bars over the dry well's shaft (%d, %d, %d) in ", t.x, t.y, t.z) + AI::describe_room(r));
    reason << "floor bars ordered over the open well shaft; ";
    return true;
}

bool Plan::try_furnish_well(color_ostream & out, room *r, furniture *f, df::coord t, std::ostream & reason)
{
    if (tavern_well_hazard(r, t))
    {
        remove_tavern_well(out, r, f, t, reason);
        return false;
    }
    // a well over a dry cistern is a bucket on a rope over nothing: build it
    // once there is water under it (user: "after the cistern has water in it")
    {
        bool water = false;
        for (int16_t z = t.z - 1; z > t.z - 12 && z >= 0 && !water; z--)
        {
            auto td = Maps::getTileDesignation(df::coord(t.x, t.y, z));
            if (!td)
                break;
            if (td->bits.flow_size > 0 && !td->bits.liquid_type)
                water = true;
            auto tt = Maps::getTileType(df::coord(t.x, t.y, z));
            if (tt && ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) != tiletype_shape_basic::Open)
                break;   // the shaft ends: floor or rock below
        }
        if (!water)
        {
            // the open shaft would stand in the room for as long as the
            // cistern stays dry (owner: "either a well or have bars
            // installed so it's safe"): floor bars over it until then
            bar_well_hole(out, r, t, reason);
            reason << "waiting for water under the well";
            return false;
        }
    }
    // water has come: the floor bars come off first, then the well goes on
    if (auto bars = Buildings::findAtTile(t))
    {
        if (bars->getType() == building_type::BarsFloor)
        {
            for (auto j : bars->jobs)
            {
                if (j->job_type == job_type::DestroyBuilding)
                {
                    reason << "water under the well: waiting for its floor bars to come off";
                    return false;
                }
            }
            Buildings::deconstruct(bars);
            ai.debug(out, stl_sprintf("well: water under it, taking the floor bars off (%d, %d, %d) in ", t.x, t.y, t.z) + AI::describe_room(r));
            reason << "water under the well: taking its floor bars off";
            return false;
        }
    }
    // a stockpile laid over the well's shaft (a music hall's instrument pile
    // covered the hospital's) gives the tile up: the well comes first
    if (auto pile = virtual_cast<df::building_stockpilest>(Buildings::findAtTile(t)))
    {
        auto & rm = pile->room;
        if (rm.extents && t.x >= rm.x && t.x < rm.x + rm.width && t.y >= rm.y && t.y < rm.y + rm.height)
        {
            rm.extents[(t.x - rm.x) + (t.y - rm.y) * rm.width] = df::building_extents_type::None;
            Maps::getTileOccupancy(t)->bits.building = tile_building_occ::None;
            reason << "took the well's tile out of a stockpile";
            return false;
        }
    }
    df::item *block = nullptr;
    df::item *mecha = nullptr;
    df::item *buckt = nullptr;
    df::item *chain = nullptr;
    if (find_item(items_other_id::BLOCKS, block) &&
        find_item(items_other_id::TRAPPARTS, mecha) &&
        find_item(items_other_id::BUCKET, buckt) &&
        find_item(items_other_id::CHAIN, chain))
    {
        df::building *bld = Buildings::allocInstance(t, building_type::Well);
        Buildings::setSize(bld, df::coord(1, 1, 1));
        std::vector<df::item *> items;
        items.push_back(block);
        items.push_back(mecha);
        items.push_back(buckt);
        items.push_back(chain);
        Buildings::constructWithItems(bld, items);
        f->bld_id = bld->id;
        add_task(task_type::check_furnish, r, f);
        return true;
    }
    reason << "missing: ";
    if (!block)
    {
        reason << "block";
    }
    if (!mecha)
    {
        if (!block)
        {
            reason << ", ";
        }
        reason << "mechanisms";
    }
    if (!buckt)
    {
        if (!block || !mecha)
        {
            reason << ", ";
        }
        reason << "bucket";
    }
    if (!chain)
    {
        if (!block || !mecha || !buckt)
        {
            reason << ", ";
        }
        reason << "rope/chain";
    }
    return false;
}

// a target for the owner's two-level range (Plan::update_archery_range)
df::building *Plan::place_archery_target(df::coord t)
{
    df::item *bould = nullptr;
    if (!find_item(items_other_id::BOULDER, bould, false, true))
        return nullptr;
    df::building *bld = Buildings::allocInstance(t, building_type::ArcheryTarget);
    Buildings::setSize(bld, df::coord(1, 1, 1));
    std::vector<df::item *> item;
    item.push_back(bould);
    Buildings::constructWithItems(bld, item);
    return bld;
}

// a piece of furniture from a free built item (weapon rack, armor stand,
// cabinet...), for rooms that aren't planned rooms (the owner's barracks
// over the archery range)
df::building *Plan::place_furniture_item(df::coord t, df::building_type type, df::items_other_id idx)
{
    df::item *it = nullptr;
    if (!find_item(idx, it))
        return nullptr;
    df::building *bld = Buildings::allocInstance(t, type);
    if (!bld)
        return nullptr;
    Buildings::setSize(bld, df::coord(1, 1, 1));
    std::vector<df::item *> item;
    item.push_back(it);
    Buildings::constructWithItems(bld, item);
    return bld;
}

bool Plan::try_furnish_archerytarget(color_ostream &, room *r, furniture *f, df::coord t, std::ostream & reason)
{
    df::item *bould = nullptr;
    if (!find_item(items_other_id::BOULDER, bould, false, true))
    {
        reason << "no boulder available";
        return false;
    }

    df::building *bld = Buildings::allocInstance(t, building_type::ArcheryTarget);
    Buildings::setSize(bld, df::coord(1, 1, 1));
    // DF v50+ stores the shooting direction on the archery range zone (see make_room_zone).
    std::vector<df::item *> item;
    item.push_back(bould);
    Buildings::constructWithItems(bld, item);
    f->bld_id = bld->id;
    add_task(task_type::check_furnish, r, f);
    return true;
}

bool Plan::try_furnish_construction(color_ostream &, df::construction_type ctype, df::coord t, std::ostream & reason)
{
    if (kept_open(t))
    {
        // a helper keeps this tile open (see keep_open_by): the floor or
        // wall a room wanted here is not built, and counts as done
        reason << "kept open by a helper (well shaft)";
        return true;
    }
    df::tiletype tt = *Maps::getTileType(t);
    if (ENUM_ATTR(tiletype, material, tt) == tiletype_material::TREE)
    {
        df::plant *tree = nullptr;
        AI::dig_tile(find_tree_base(t, &tree));
        if (auto plant = tree ? df::plant_raw::find(tree->material) : nullptr)
        {
            reason << plant->name << " ";
        }
        reason << "tree in the way";
        return false;
    }

    auto ts = ENUM_ATTR(tiletype, shape, tt);
    auto tsb = ENUM_ATTR(tiletype_shape, basic_shape, ts);

    switch (ctype)
    {
    case construction_type::NONE:
        break;
    case construction_type::Fortification:
        if (ts == tiletype_shape::FORTIFICATION)
        {
            return true;
        }
        break;
    case construction_type::Wall:
        if (tsb == tiletype_shape_basic::Wall)
        {
            return true;
        }
        break;
    case construction_type::Ramp:
        if (tsb == tiletype_shape_basic::Ramp)
        {
            return true;
        }
        break;
    case construction_type::UpStair:
    case construction_type::DownStair:
    case construction_type::UpDownStair:
        if (tsb == tiletype_shape_basic::Stair)
        {
            return true;
        }
        break;
    case construction_type::Floor:
        if (tsb == tiletype_shape_basic::Floor && ts != tiletype_shape::SAPLING)
        {
            return true;
        }
        if (tsb == tiletype_shape_basic::Ramp || tsb == tiletype_shape_basic::Wall)
        {
            AI::dig_tile(t);
            return true;
        }
        break;
    case construction_type::TrackN:
        if (tt == tiletype::ConstructedFloorTrackN)
            return true;
        break;
    case construction_type::TrackS:
        if (tt == tiletype::ConstructedFloorTrackS)
            return true;
        break;
    case construction_type::TrackE:
        if (tt == tiletype::ConstructedFloorTrackE)
            return true;
        break;
    case construction_type::TrackW:
        if (tt == tiletype::ConstructedFloorTrackW)
            return true;
        break;
    case construction_type::TrackNS:
        if (tt == tiletype::ConstructedFloorTrackNS)
            return true;
        break;
    case construction_type::TrackNE:
        if (tt == tiletype::ConstructedFloorTrackNE)
            return true;
        break;
    case construction_type::TrackNW:
        if (tt == tiletype::ConstructedFloorTrackNW)
            return true;
        break;
    case construction_type::TrackSE:
        if (tt == tiletype::ConstructedFloorTrackSE)
            return true;
        break;
    case construction_type::TrackSW:
        if (tt == tiletype::ConstructedFloorTrackSW)
            return true;
        break;
    case construction_type::TrackEW:
        if (tt == tiletype::ConstructedFloorTrackEW)
            return true;
        break;
    case construction_type::TrackNSE:
        if (tt == tiletype::ConstructedFloorTrackNSE)
            return true;
        break;
    case construction_type::TrackNSW:
        if (tt == tiletype::ConstructedFloorTrackNSW)
            return true;
        break;
    case construction_type::TrackNEW:
        if (tt == tiletype::ConstructedFloorTrackNEW)
            return true;
        break;
    case construction_type::TrackSEW:
        if (tt == tiletype::ConstructedFloorTrackSEW)
            return true;
        break;
    case construction_type::TrackNSEW:
        if (tt == tiletype::ConstructedFloorTrackNSEW)
            return true;
        break;
    case construction_type::TrackRampN:
        if (tt == tiletype::ConstructedRampTrackN)
            return true;
        break;
    case construction_type::TrackRampS:
        if (tt == tiletype::ConstructedRampTrackS)
            return true;
        break;
    case construction_type::TrackRampE:
        if (tt == tiletype::ConstructedRampTrackE)
            return true;
        break;
    case construction_type::TrackRampW:
        if (tt == tiletype::ConstructedRampTrackW)
            return true;
        break;
    case construction_type::TrackRampNS:
        if (tt == tiletype::ConstructedRampTrackNS)
            return true;
        break;
    case construction_type::TrackRampNE:
        if (tt == tiletype::ConstructedRampTrackNE)
            return true;
        break;
    case construction_type::TrackRampNW:
        if (tt == tiletype::ConstructedRampTrackNW)
            return true;
        break;
    case construction_type::TrackRampSE:
        if (tt == tiletype::ConstructedRampTrackSE)
            return true;
        break;
    case construction_type::TrackRampSW:
        if (tt == tiletype::ConstructedRampTrackSW)
            return true;
        break;
    case construction_type::TrackRampEW:
        if (tt == tiletype::ConstructedRampTrackEW)
            return true;
        break;
    case construction_type::TrackRampNSE:
        if (tt == tiletype::ConstructedRampTrackNSE)
            return true;
        break;
    case construction_type::TrackRampNSW:
        if (tt == tiletype::ConstructedRampTrackNSW)
            return true;
        break;
    case construction_type::TrackRampNEW:
        if (tt == tiletype::ConstructedRampTrackNEW)
            return true;
        break;
    case construction_type::TrackRampSEW:
        if (tt == tiletype::ConstructedRampTrackSEW)
            return true;
        break;
    case construction_type::TrackRampNSEW:
        if (tt == tiletype::ConstructedRampTrackNSEW)
            return true;
        break;
    default:
        break;
    }

    // fall through = must build actual construction

    if (ENUM_ATTR(tiletype, material, tt) == tiletype_material::CONSTRUCTION)
    {
        // remove existing invalid construction
        AI::dig_tile(t);
        reason << "have " << enum_item_key(tt) << " but want " << enum_item_key(ctype) << " construction";
        return false;
    }

    for (auto it = world->buildings.all.begin(); it != world->buildings.all.end(); it++)
    {
        df::building *b = *it;
        if (b->z == t.z && !b->room.extents &&
            b->x1 <= t.x && b->x2 >= t.x &&
            b->y1 <= t.y && b->y2 >= t.y)
        {
            reason << "building in the way: " << enum_item_key(b->getType());
            return false;
        }
    }

    df::item *mat = nullptr;
    if (!find_item(items_other_id::BLOCKS, mat))
    {
        if (ai.find_room(room_type::workshop, [](room *r) -> bool { return r->workshop_type == workshop_type::Masons && r->status == room_status::finished && r->dfbuilding() != nullptr; }) != nullptr)
        {
            // we don't have blocks but we can make them.
            reason << "waiting for blocks to become available";
            return false;
        }
        if (!find_item(items_other_id::BOULDER, mat, false, true))
        {
            reason << "no building materials available";
            return false;
        }
    }

    df::building *bld = Buildings::allocInstance(t, building_type::Construction, ctype);
    Buildings::setSize(bld, df::coord(1, 1, 1));
    std::vector<df::item *> item;
    item.push_back(mat);
    Buildings::constructWithItems(bld, item);
    return true;
}

bool Plan::try_construct_windmill(color_ostream &, room *r, std::ostream & reason)
{
    df::coord t = r->pos();
    auto sb = ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *Maps::getTileType(t)));
    if (sb != tiletype_shape_basic::Open)
    {
        reason << "need channel (tile is currently " << enum_item_key(sb) << ")";
        return false;
    }

    std::vector<df::item *> mat;
    if (!find_items(items_other_id::WOOD, mat, 4))
    {
        reason << "have " << mat.size() << "/4 logs";
        return false;
    }

    df::building *bld = Buildings::allocInstance(t - df::coord(1, 1, 0), building_type::Windmill);
    Buildings::setSize(bld, df::coord(3, 3, 1));
    Buildings::constructWithItems(bld, mat);
    r->bld_id = bld->id;
    add_task(task_type::check_construct, r);
    return true;
}

bool Plan::try_furnish_roller(color_ostream &, room *r, furniture *f, df::coord t, std::ostream & reason)
{
    df::item *mecha = nullptr;
    df::item *chain = nullptr;
    if (find_item(items_other_id::TRAPPARTS, mecha) &&
        find_item(items_other_id::CHAIN, chain))
    {
        df::building *bld = Buildings::allocInstance(t, building_type::Rollers);
        Buildings::setSize(bld, df::coord(1, 1, 1));
        std::vector<df::item *> items;
        items.push_back(mecha);
        items.push_back(chain);
        Buildings::constructWithItems(bld, items);
        r->bld_id = bld->id;
        f->bld_id = bld->id;
        add_task(task_type::check_furnish, r, f);
        return true;
    }
    if (mecha)
    {
        reason << "need rope or chain";
    }
    else if (chain)
    {
        reason << "need mechanisms";
    }
    else
    {
        reason << "need mechanisms and rope or chain";
    }
    return false;
}

static void init_managed_workshop(color_ostream &, room *, df::building *bld)
{
    if (auto w = virtual_cast<df::building_workshopst>(bld))
    {
        w->profile.max_general_orders = 10;
    }
    else if (auto f = virtual_cast<df::building_furnacest>(bld))
    {
        f->profile.max_general_orders = 10;
    }
    else if (auto t = virtual_cast<df::building_trapst>(bld))
    {
        t->profile.max_general_orders = 10;
    }
}

bool Plan::try_construct_tradedepot(color_ostream &, room *r, std::ostream & reason)
{
    std::vector<df::item *> blocks;
    if (find_items(items_other_id::BLOCKS, blocks, 3))
    {
        df::building *bld = Buildings::allocInstance(r->min, building_type::TradeDepot);
        Buildings::setSize(bld, r->size());
        Buildings::constructWithItems(bld, blocks);
        r->bld_id = bld->id;
        add_task(task_type::check_construct, r);
        return true;
    }
    reason << "have " << blocks.size() << "/3 blocks";
    return false;
}

bool Plan::try_construct_workshop(color_ostream & out, room *r, std::ostream & reason)
{
    if (!r->constructions_done(reason))
        return false;

    if (r->workshop_type == workshop_type::Dyers)
    {
        df::item *barrel = nullptr, *bucket = nullptr;
        if (find_item(items_other_id::BARREL, barrel) &&
            find_item(items_other_id::BUCKET, bucket))
        {
            df::building *bld = Buildings::allocInstance(r->min, building_type::Workshop, workshop_type::Dyers);
            Buildings::setSize(bld, r->size());
            std::vector<df::item *> items;
            items.push_back(barrel);
            items.push_back(bucket);
            Buildings::constructWithItems(bld, items);
            r->bld_id = bld->id;
            init_managed_workshop(out, r, bld);
            add_task(task_type::check_construct, r);
            return true;
        }
        reason << "could not find ";
        if (!barrel)
        {
            reason << "barrel";
        }
        if (!bucket)
        {
            if (!barrel)
            {
                reason << " or ";
            }
            reason << "bucket";
        }
    }
    else if (r->workshop_type == workshop_type::Ashery)
    {
        df::item *block = nullptr, *barrel = nullptr, *bucket = nullptr;
        if (find_item(items_other_id::BLOCKS, block) &&
            find_item(items_other_id::BARREL, barrel) &&
            find_item(items_other_id::BUCKET, bucket))
        {
            df::building *bld = Buildings::allocInstance(r->min, building_type::Workshop, workshop_type::Ashery);
            Buildings::setSize(bld, r->size());
            std::vector<df::item *> items;
            items.push_back(block);
            items.push_back(barrel);
            items.push_back(bucket);
            Buildings::constructWithItems(bld, items);
            r->bld_id = bld->id;
            init_managed_workshop(out, r, bld);
            add_task(task_type::check_construct, r);
            return true;
        }
        reason << "could not find ";
        if (!block)
        {
            reason << "blocks";
        }
        if (!barrel)
        {
            if (!block)
            {
                if (!bucket)
                {
                    reason << ", ";
                }
                else
                {
                    reason << " or ";
                }
            }
            reason << "barrel";
        }
        if (!bucket)
        {
            if (!block || !barrel)
            {
                if (!block && !barrel)
                {
                    reason << ", ";
                }
                reason << " or ";
            }
            reason << "bucket";
        }
    }
    else if (r->workshop_type == workshop_type::MetalsmithsForge)
    {
        df::item *anvil = nullptr, *bould = nullptr;
        if (find_item(items_other_id::ANVIL, anvil, true) &&
            find_item(items_other_id::BOULDER, bould, true, true))
        {
            df::building *bld = Buildings::allocInstance(r->min, building_type::Workshop, workshop_type::MetalsmithsForge);
            Buildings::setSize(bld, r->size());
            std::vector<df::item *> items;
            items.push_back(anvil);
            items.push_back(bould);
            Buildings::constructWithItems(bld, items);
            r->bld_id = bld->id;
            init_managed_workshop(out, r, bld);
            add_task(task_type::check_construct, r);
            return true;
        }
        reason << "could not find ";
        if (!anvil)
        {
            reason << "anvil";
        }
        if (!bould)
        {
            if (!anvil)
            {
                reason << " or ";
            }
            reason << "fire-safe boulder";
        }
    }
    else if (r->workshop_type == workshop_type::Quern)
    {
        df::item *quern = nullptr;
        if (find_item(items_other_id::QUERN, quern))
        {
            df::building *bld = Buildings::allocInstance(r->min, building_type::Workshop, workshop_type::Quern);
            Buildings::setSize(bld, r->size());
            std::vector<df::item *> item;
            item.push_back(quern);
            Buildings::constructWithItems(bld, item);
            r->bld_id = bld->id;
            init_managed_workshop(out, r, bld);
            add_task(task_type::check_construct, r);
            return true;
        }
        reason << "could not find quern";
    }
    else if (r->workshop_type == workshop_type::Custom)
    {
        auto cursor = std::find_if(world->raws.buildings.all.begin(), world->raws.buildings.all.end(), [r](df::building_def *def) -> bool { return def->code == r->raw_type; });
        df::building_def_workshopst *def = cursor == world->raws.buildings.all.end() ? nullptr : virtual_cast<df::building_def_workshopst>(*cursor);
        if (!def)
        {
            ai.debug(out, "Cannot find workshop type: " + r->raw_type);
            return true;
        }
        std::vector<df::job_item *> filters;
        for (auto it = def->build_items.begin(); it != def->build_items.end(); it++)
        {
            filters.push_back(make_job_item(*it));
        }
        std::vector<df::item *> items;
        if (!find_items(filters, items, reason))
        {
            for (auto it = filters.begin(); it != filters.end(); it++)
            {
                delete *it;
            }
            return false;
        }
        df::building *bld = Buildings::allocInstance(r->min, building_type::Workshop, workshop_type::Custom, def->id);
        Buildings::setSize(bld, r->size());
        Buildings::constructWithFilters(bld, filters);
        r->bld_id = bld->id;
        init_managed_workshop(out, r, bld);
        add_task(task_type::check_construct, r);
        return true;
    }
    else
    {
        df::item *bould;
        if (find_item(items_other_id::BLOCKS, bould) ||
            // use boulder if we can't find blocks
            find_item(items_other_id::BOULDER, bould, false, true) ||
            // use wood if we can't find stone
            find_item(items_other_id::WOOD, bould))
        {
            df::building *bld = Buildings::allocInstance(r->min, building_type::Workshop, r->workshop_type);
            Buildings::setSize(bld, r->size());
            std::vector<df::item *> item;
            item.push_back(bould);
            Buildings::constructWithItems(bld, item);
            r->bld_id = bld->id;
            init_managed_workshop(out, r, bld);
            add_task(task_type::check_construct, r);
            return true;
            // XXX else quarry?
        }
        reason << "could not find building material";
    }
    return false;
}

bool Plan::try_construct_furnace(color_ostream & out, room *r, std::ostream & reason)
{
    if (!r->constructions_done(reason))
        return false;

    if (r->furnace_type == furnace_type::Custom)
    {
        auto cursor = std::find_if(world->raws.buildings.all.begin(), world->raws.buildings.all.end(), [r](df::building_def *def) -> bool { return def->code == r->raw_type; });
        df::building_def_furnacest *def = cursor == world->raws.buildings.all.end() ? nullptr : virtual_cast<df::building_def_furnacest>(*cursor);
        if (!def)
        {
            ai.debug(out, "Cannot find furnace type: " + r->raw_type);
            return true;
        }
        std::vector<df::job_item *> filters;
        for (auto it = def->build_items.begin(); it != def->build_items.end(); it++)
        {
            filters.push_back(make_job_item(*it));
        }
        std::vector<df::item *> items;
        if (!find_items(filters, items, reason))
        {
            for (auto it = filters.begin(); it != filters.end(); it++)
            {
                delete *it;
            }
            return false;
        }
        df::building *bld = Buildings::allocInstance(r->min, building_type::Furnace, furnace_type::Custom, def->id);
        Buildings::setSize(bld, r->size());
        Buildings::constructWithFilters(bld, filters);
        r->bld_id = bld->id;
        init_managed_workshop(out, r, bld);
        add_task(task_type::check_construct, r);
        return true;
    }
    else
    {
        df::item *bould = nullptr;
        if (find_item(items_other_id::BOULDER, bould, true, true))
        {
            df::building *bld = Buildings::allocInstance(r->min, building_type::Furnace, r->furnace_type);
            Buildings::setSize(bld, r->size());
            std::vector<df::item *> item;
            item.push_back(bould);
            Buildings::constructWithItems(bld, item);
            r->bld_id = bld->id;
            init_managed_workshop(out, r, bld);
            add_task(task_type::check_construct, r);
            return true;
        }
        reason << "could not find fire-safe boulder";
        return false;
    }
}

const static struct stockpile_keys
{
    std::map<stockpile_type::type, df::stockpile_list> map;

    stockpile_keys()
    {
        map[stockpile_type::animals] = stockpile_list::Animals;
        map[stockpile_type::food] = stockpile_list::Food;
        map[stockpile_type::weapons] = stockpile_list::Weapons;
        map[stockpile_type::armor] = stockpile_list::Armor;
        map[stockpile_type::furniture] = stockpile_list::Furniture;
        map[stockpile_type::corpses] = stockpile_list::Corpses;
        map[stockpile_type::refuse] = stockpile_list::Refuse;
        map[stockpile_type::wood] = stockpile_list::Wood;
        map[stockpile_type::stone] = stockpile_list::Stone;
        map[stockpile_type::gems] = stockpile_list::Gems;
        map[stockpile_type::bars_blocks] = stockpile_list::BarsBlocks;
        map[stockpile_type::cloth] = stockpile_list::Cloth;
        map[stockpile_type::leather] = stockpile_list::Leather;
        map[stockpile_type::ammo] = stockpile_list::Ammo;
        map[stockpile_type::coins] = stockpile_list::Coins;
        map[stockpile_type::finished_goods] = stockpile_list::Goods;
        map[stockpile_type::sheets] = stockpile_list::Sheet;
        map[stockpile_type::fresh_raw_hide] = stockpile_list::Refuse;
    }
} stockpile_keys;

class ConstructStockpile : public ExclusiveCallback
{
    AI & ai;
    room *r;

public:
    ConstructStockpile(AI & ai, room *r) :
        ExclusiveCallback("construct stockpile for " + AI::describe_room(r)),
        ai(ai),
        r(r)
    {
    }

protected:
    void Run(color_ostream & out)
    {
        if (r->dfbuilding())
        {
            // we already have a stockpile. don't double up.
            return;
        }

        df::building_stockpilest *bld = ai.plan.create_stockpile(out, r);
        if (!bld)
        {
            ai.debug(out, "Failed to create stockpile: " + AI::describe_room(r));
            return;
        }

        r->bld_id = bld->id;
        ai.plan.furnish_room(out, r);

        if (r->workshop && r->stockpile_type == stockpile_type::stone)
        {
            ai.plan.room_items(out, r, [](df::item *i) { i->flags.bits.dump = 1; });
        }

        if (r->level == 0 &&
            r->stockpile_type != stockpile_type::stone && r->stockpile_type != stockpile_type::wood)
        {
            if (room *rr = ai.find_room(room_type::stockpile, [&](room *o) -> bool { return o->stockpile_type == r->stockpile_type && o->level == 1; }))
            {
                ai.plan.wantdig(out, rr);
            }
        }

        // setup stockpile links with adjacent level
        ai.find_room(room_type::stockpile, [&](room *o) -> bool
        {
            int32_t diff = o->level - r->level;
            if (o->workshop && r->workshop)
            {
                return false;
            }
            if (!o->workshop && !r->workshop && o->level >= 0 && r->level >= 0 && o->comment.empty() && r->comment.empty())
            {
                // two plain storage levels: no link. Linking every level to
                // every lower one carried each stored item level 3 -> 2 -> 1
                // before a workshop pile took it (run 248: ~210 food items
                // always in flight at Chantedink). Workshop piles, location
                // piles (taverns, level -1) and piles with a purpose (the
                // pitting queue, level 0) still take from all.
                return false;
            }
            if (o->workshop)
            {
                diff = -1;
            }
            else if (r->workshop)
            {
                diff = 1;
            }
            if (o->stockpile_type == r->stockpile_type && diff != 0)
            {
                if (df::building_stockpilest *obld = virtual_cast<df::building_stockpilest>(o->dfbuilding()))
                {
                    df::building_stockpilest *b_from, *b_to;
                    if (diff > 0)
                    {
                        b_from = obld;
                        b_to = bld;
                    }
                    else
                    {
                        b_from = bld;
                        b_to = obld;
                    }
                    for (auto btf : b_to->links.take_from_pile)
                    {
                        if (btf->id == b_from->id)
                        {
                            return false;
                        }
                    }
                    b_to->links.take_from_pile.push_back(b_from);
                    b_from->links.give_to_pile.push_back(b_to);
                }
            }
            return false; // loop on all stockpiles
        });
    }
};

bool Plan::try_construct_stockpile(color_ostream &, room *r, std::ostream & reason)
{
    if (!r->constructions_done(reason))
    {
        return false;
    }

    events.queue_exclusive(std::make_unique<ConstructStockpile>(ai, r));

    return true;
}

class ConstructActivityZone : public ExclusiveCallback
{
    AI & ai;
    room *r;

public:
    ConstructActivityZone(AI & ai, room *r) :
        ExclusiveCallback("construct activity zone for " + AI::describe_room(r), 2),
        ai(ai),
        r(r)
    {
    }

protected:
    void Run(color_ostream & out)
    {
        if (r->dfbuilding())
        {
            // we already have a zone. don't double up.
            return;
        }

        df::civzone_type type = civzone_type::MeetingHall;
        switch (r->type)
        {
        case room_type::infirmary:
            // In DF v50+, a hospital is a location attached to a zone.
            type = civzone_type::MeetingHall;
            break;
        case room_type::garbagedump:
            type = civzone_type::Dump;
            break;
        case room_type::pasture:
            type = civzone_type::Pen;
            break;
        case room_type::pitcage:
        case room_type::pond:
            type = civzone_type::Pond;
            break;
        case room_type::location:
            type = civzone_type::MeetingHall;
            break;
        default:
            break;
        }

        auto bld = ai.plan.create_zone(out, type, r->min, r->max, [this](df::coord t) -> bool { return r->include(t); });
        if (!bld)
        {
            ai.debug(out, "Failed to create activity zone: " + AI::describe_room(r));
            return;
        }
        r->bld_id = bld->id;

        if (r->type == room_type::infirmary)
        {
            ai.plan.create_hospital(out, bld);
        }
        else if (r->type == room_type::pitcage)
        {
            // a pit, not a pond: don't fill it with water
            bld->zone_settings.pond.flag.bits.keep_filled = 0;
        }
        else if (r->type == room_type::pond)
        {
            bld->zone_settings.pond.flag.bits.keep_filled = 1;
            if (r->temporary && r->workshop && r->workshop->type == room_type::farmplot)
            {
                ai.plan.add_task(task_type::monitor_farm_irrigation, r);
            }
        }
        else if (r->type == room_type::location)
        {
            for (auto f : r->layout)
            {
                if (f->type == layout_type::well)
                {
                    // also let dwarves drink from the well here
                    ai.plan.create_zone(out, civzone_type::WaterSource, r->min, r->max, [this](df::coord t) -> bool { return r->include(t); });
                    break;
                }
            }
            if (ai.plan.create_location(out, bld, r->location_type, r->data1, r->data2) == -1)
            {
                ai.debug(out, "[ERROR] could not create location for " + AI::describe_room(r));
            }
        }
    }
};

bool Plan::try_construct_activityzone(color_ostream &, room *r, std::ostream & reason)
{
    if (!r->constructions_done(reason))
    {
        return false;
    }

    if (r->type == room_type::pond && r->workshop && !r->workshop->is_dug())
    {
        reason << "waiting for pond target to be dug";
        return false;
    }

    if (r->type == room_type::location && r->location_type == location_type::guildhall && r->data1 == profession::NONE)
    {
        reason << "no profession assigned";
        return false;
    }

    events.queue_exclusive(std::make_unique<ConstructActivityZone>(ai, r));

    return true;
}

bool Plan::monitor_farm_irrigation(color_ostream & out, room *r, std::ostream & reason)
{
    if (can_place_farm(out, r->workshop, false, reason))
    {
        if (auto zone = virtual_cast<df::building_civzonest>(r->dfbuilding()))
        {
            zone->zone_settings.pond.flag.bits.keep_filled = 0;
        }
        return true;
    }

    // Irrigation ponds are filled by the bucket. With no water to fill a
    // bucket from, every fill fails and starts again, forever: Topcloister
    // had ~75 irrigation ponds cycling "Fill pond" tens of thousands of
    // times while 21 dwarves died of thirst in bed (the wounded are given
    // water by the bucket too). And "do now" on every fill put irrigation
    // ahead of carrying water to them. So: only with water about, at most
    // a few ponds at a time, and never ahead of anything else.
    if (auto pond = virtual_cast<df::building_civzonest>(r->dfbuilding()))
    {
        // a few at a time, more for a big fort (49 farm plots waited 3 at a
        // time at 183 dwarves), but never more than 1 per well (or zone)
        // with water to spare: a well serves one bucket at a time.
        // Sculpturebells 135 (run 394): one deep well (the sealed tank's, 12
        // levels of rope) was busy 60% of the time with 4-5 irrigation fills
        // at once, and "Fill pond / Give water / Clean patient: No water
        // source" stayed the top cancels (patients wait on the same well).
        bool water = bucket_water_available();
        if (!water && setup_natural_water_source(out))
            water = bucket_water_available();
        // Faintbridges 163-164 (run 437): ONE pond per deep water point.
        // A bucket job walks to its bucket first and only then looks for
        // a well (probe r437t); with too many fills per well it cancels
        // "No water source" where the bucket lay (likely: no free well).
        // Summer, 7 wells, 10 ponds: 0 such cancels
        // in 62626 gamelog lines; autumn/winter, the 3 surface wells
        // frozen, 4 left, 8 ponds: 35, then 111 (54 Fill pond, 26 Give
        // water, 22 Clean patient), so the wounded lost their turn.
        const size_t MAX_IRRIGATING = std::min<size_t>(std::min<size_t>(12, 3 + ai.pop.citizen.size() / 20), std::max<size_t>(1, size_t(std::max<int32_t>(0, water_deep_count))));
        bool shallow = water && !water_check_deep;
        static bool shallow_logged = false;
        if (shallow != shallow_logged)
        {
            ai.debug(out, shallow ? "[WATER] irrigation held: the well water is too shallow to share (under 5/7)" : "[WATER] irrigation: the well water is deep enough again (" + water_check_src + ")");
            shallow_logged = shallow;
        }
        bool beast = water && !shallow && irrigation_beast_watched(out);
        bool mine = irrigating.count(pond->id) != 0;
        if (beast)
        {
            irrigating.erase(pond->id);
            pond->zone_settings.pond.flag.bits.keep_filled = 0;
            reason << "; irrigation held: a great beast is near the well water";
        }
        else if (shallow)
        {
            irrigating.erase(pond->id);
            pond->zone_settings.pond.flag.bits.keep_filled = 0;
            reason << "; irrigation held: the well water is too shallow to share (under 5/7)";
        }
        else if (water && ((mine && irrigating.size() <= MAX_IRRIGATING) || irrigating.size() < MAX_IRRIGATING))
        {
            irrigating.insert(pond->id);
            pond->zone_settings.pond.flag.bits.keep_filled = 1;
            reason << "; irrigating";
        }
        else
        {
            irrigating.erase(pond->id);
            pond->zone_settings.pond.flag.bits.keep_filled = 0;
            reason << (water ? "; waiting its turn to be irrigated" : "; no water a bucket can be filled from yet");
        }
        for (auto j : pond->jobs)
        {
            j->flags.bits.do_now = 0;
        }
    }

    return false;
}

// Irrigation is a bucket trip to a well. Where the well's water is a lake
// a great beast swims in (a cavern lake under the fort), each trip walks a
// dwarf to the beast: Sculpturebells lost three (122: Etur, Tholtig; 120:
// Tekkud) the same way - "Fill pond: Interrupted by a forgotten beast",
// fled into the cavern by the lake, cut off, died of thirst. Irrigation
// only grows new farm plots, so it waits: held while any living great
// danger is within 25 tiles and from 5 levels under the first water up to
// the well itself, and for 7 game days after the last sighting.
bool Plan::irrigation_beast_watched(color_ostream & out)
{
    int32_t now = int32_t(world->frame_counter);
    if (irrigation_beast_check == -1 || now < irrigation_beast_check || now - irrigation_beast_check >= 600)
    {
        irrigation_beast_check = now;
        for (auto bld : world->buildings.other[buildings_other_id::WELL])
        {
            if (bld->getBuildStage() < bld->getMaxBuildStage())
                continue;
            int16_t wz = -1;
            for (int16_t z = bld->z - 1; z >= 0 && z > bld->z - 80; z--)
            {
                df::coord t(bld->x1, bld->y1, z);
                auto td = Maps::getTileDesignation(t);
                auto tt = Maps::getTileType(t);
                if (!td || !tt)
                    break;
                if (td->bits.flow_size > 0 && !td->bits.liquid_type)
                {
                    wz = z;
                    break;
                }
                if (ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) != tiletype_shape_basic::Open)
                    break;
            }
            if (wz == -1)
                continue;
            for (auto u : world->units.active)
            {
                if (!u || Units::isDead(u) || u->flags1.bits.caged || u->flags1.bits.inactive || !Units::isGreatDanger(u))
                    continue;
                if (std::abs(u->pos.x - bld->x1) > 25 || std::abs(u->pos.y - bld->y1) > 25 || u->pos.z < wz - 5 || u->pos.z > bld->z)
                    continue;
                if (!irrigation_beast_logged)
                {
                    ai.debug(out, stl_sprintf("[WATER] irrigation held: %s is near the water of the well at (%d, %d, %d)", AI::describe_unit(u).c_str(), bld->x1, bld->y1, bld->z));
                    irrigation_beast_logged = true;
                }
                irrigation_beast_tick = now;
                break;
            }
        }
    }
    bool held = irrigation_beast_tick != -1 && now >= irrigation_beast_tick && now - irrigation_beast_tick < 7 * 1200;
    if (!held && irrigation_beast_logged)
    {
        ai.debug(out, "[WATER] irrigation resumed: no great beast near the well water for 7 days");
        irrigation_beast_logged = false;
        irrigation_beast_tick = -1;
    }
    return held;
}

// Does the water at t belong to a body of at least `want` wet tiles (a lake
// or river), rather than a small closed tank? Bounded flood fill over water
// tiles (8 ways on a level, straight up/down), stops as soon as it has seen
// `want`. Sculpturebells 139 (run 402): the sealed sump under the fort's one
// well held 11 wet tiles (60 units, 7/7 on its lower level, 1/7 on top) with
// no inflow; the "7/7 further down" rule below counted it as water to spare,
// so two irrigation ponds bucketed the wounded's only reserve away (63 -> 52
// in ~3 game months, "Fill pond: No water source" back to 4 per 1000 lines).
static bool water_body_at_least(df::coord t, size_t want)
{
    std::set<df::coord> seen;
    std::vector<df::coord> todo;
    seen.insert(t);
    todo.push_back(t);
    size_t wet = 0;
    while (!todo.empty() && seen.size() < want * 12)
    {
        df::coord c = todo.back();
        todo.pop_back();
        auto td = Maps::getTileDesignation(c);
        if (!td || td->bits.flow_size == 0 || td->bits.liquid_type)
            continue;
        if (++wet >= want)
            return true;
        for (int16_t dz = -1; dz <= 1; dz++)
            for (int16_t dy = -1; dy <= 1; dy++)
                for (int16_t dx = -1; dx <= 1; dx++)
                {
                    if ((dx == 0 && dy == 0 && dz == 0) || (dz != 0 && (dx != 0 || dy != 0)))
                        continue;
                    df::coord n(c.x + dx, c.y + dy, c.z + dz);
                    if (seen.insert(n).second)
                        todo.push_back(n);
                }
    }
    return false;
}

// is there water a dwarf can fill a bucket from: a water source zone, or a
// finished well whose shaft reaches water. Also sets water_check_deep: the
// same, but a well counts only with a margin over the dry line (see below).
bool Plan::bucket_water_available()
{
    int32_t now = int32_t(world->frame_counter);
    if (water_check_tick != -1 && now >= water_check_tick && now - water_check_tick < 1200)
        return water_check_ok;
    water_check_tick = now;
    // A well is dry below 3/7 (wiki Well; every 10 draws take 1/7 off the
    // tile under it), and irrigation is the one optional bucket use: at
    // Sculpturebells 12 irrigation ponds drew four stacked wells over a
    // cavern lake tile that sloshes 2-3/7 (2/7 in 11 of 61 samples), and
    // "Fill pond: No water source" (191) and "Give water: No water source"
    // (41, two thirsty patients) topped the cancels. So for irrigation a
    // well counts only with 5/7 under it to start and 4/7 to keep going
    // (or 7/7 further down its column). The plain answer (any water) stays
    // as it was: it also decides whether to zone natural water, and a fort
    // whose wells are only shallow must not get a water source zone on a
    // cavern lake.
    const int32_t well_need = water_check_deep ? 4 : 5;
    water_check_ok = false;
    water_check_deep = false;
    water_deep_count = 0;
    water_check_src.clear();
    for (auto bld : world->buildings.other[buildings_other_id::ACTIVITY_ZONE])
    {
        auto zone = virtual_cast<df::building_civzonest>(bld);
        // a zone only counts with water actually in it (or just below):
        // df-ai's well room over a dry cistern is a water source zone too
        if (!zone || zone->type != civzone_type::WaterSource || !zone->spec_sub_flag.bits.active)
            continue;
        // For irrigation a zone counts as deep only with water at the well
        // bar (5/7 to start, 4/7 to keep) that LASTS: seen at 5 checks in a
        // row (~5 game days). Any splash used to count. At Sculpturebells
        // 132 a 1-tile water source zone under the surface mist pumps held
        // sprayed water (up to 7/7) in 8 of 38 samples 100 ticks apart, so
        // irrigation was released 8 times in 6 game months while the only
        // wells read 2-3/7 (wet ~1 moment in 4) and five bedridden dwarves
        // died of thirst; "Fill pond: No water source" 131 in 2398 gamelog
        // lines of one release window.
        bool zone_deep = false;
        std::string zone_src;
        for (int16_t x = zone->x1; x <= zone->x2; x++)
            for (int16_t y = zone->y1; y <= zone->y2; y++)
                for (int16_t dz = 0; dz <= 1; dz++)
                {
                    auto td = Maps::getTileDesignation(df::coord(x, y, zone->z - dz));
                    if (td && td->bits.flow_size > 0 && !td->bits.liquid_type)
                    {
                        water_check_ok = true;
                        if (!zone_deep && int32_t(td->bits.flow_size) >= well_need)
                        {
                            zone_deep = true;
                            zone_src = stl_sprintf("water source zone %d: %d/7 at (%d, %d, %d)", zone->id, int(td->bits.flow_size), x, y, zone->z - dz);
                        }
                    }
                }
        if (!zone_deep)
        {
            water_zone_streak.erase(zone->id);
            continue;
        }
        int32_t & streak = water_zone_streak[zone->id];
        streak++;
        if (streak >= 5)
            water_deep_count++;
        if (streak >= 5 && !water_check_deep)
        {
            water_check_deep = true;
            water_check_src = zone_src + stl_sprintf(", %d checks in a row", streak);
        }
    }
    for (auto bld : world->buildings.other[buildings_other_id::WELL])
    {
        if (bld->getBuildStage() < bld->getMaxBuildStage())
            continue;
        for (int16_t z = bld->z; z >= 0 && z > bld->z - 80; z--)
        {
            df::coord t(bld->x1, bld->y1, z);
            auto td = Maps::getTileDesignation(t);
            auto tt = Maps::getTileType(t);
            if (!td || !tt)
                break;
            if (td->bits.flow_size > 0 && !td->bits.liquid_type)
            {
                water_check_ok = true;
                bool deep = int32_t(td->bits.flow_size) >= well_need;
                for (int16_t z2 = z - 1; !deep && z2 >= 0 && z2 > z - 20; z2--)
                {
                    auto td2 = Maps::getTileDesignation(df::coord(bld->x1, bld->y1, z2));
                    if (!td2 || td2->bits.flow_size == 0 || td2->bits.liquid_type)
                        break;
                    deep = td2->bits.flow_size >= 7;
                }
                // 7/7 further down is water to spare only in a lake or
                // river: a small closed tank shallow on top is a reserve
                // that irrigation would bucket dry (first water at the well
                // bar still counts: that is a tank's real surplus)
                if (deep && int32_t(td->bits.flow_size) < well_need && !water_body_at_least(t, 150))
                    deep = false;
                if (deep)
                {
                    water_deep_count++;
                    if (!water_check_deep)
                        water_check_src = stl_sprintf("well %d: %d/7 at (%d, %d, %d)", bld->id, int(td->bits.flow_size), t.x, t.y, t.z);
                    water_check_deep = true;
                }
                break; // this well's water is found (deep or shallow): next well
            }
            if (z < bld->z && ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) != tiletype_shape_basic::Open)
                break;
        }
    }
    return water_check_ok;
}

bool Plan::can_place_farm(color_ostream & out, room *r, bool cheat, std::ostream & reason)
{
    size_t need = (r->max.x - r->min.x + 1) * (r->max.y - r->min.y + 1) * (r->max.z - r->min.z + 1);
    size_t have = 0;
    for (int16_t x = r->min.x; x <= r->max.x; x++)
    {
        for (int16_t y = r->min.y; y <= r->max.y; y++)
        {
            for (int16_t z = r->min.z; z <= r->max.z; z++)
            {
                if (farm_allowed_materials.set.count(ENUM_ATTR(tiletype, material, *Maps::getTileType(x, y, z))))
                {
                    have++;
                    continue;
                }

                df::map_block *block = Maps::getTileBlock(x, y, z);
                auto e = std::find_if(block->block_events.begin(), block->block_events.end(), [](df::block_square_event *e) -> bool
                {
                    df::block_square_event_material_spatterst *spatter = virtual_cast<df::block_square_event_material_spatterst>(e);
                    return spatter &&
                        spatter->mat_type == builtin_mats::MUD &&
                        spatter->mat_index == -1;
                });
                if (cheat)
                {
                    if (e == block->block_events.end())
                    {
                        df::block_square_event_material_spatterst *spatter = df::allocate<df::block_square_event_material_spatterst>();
                        spatter->mat_type = builtin_mats::MUD;
                        spatter->mat_index = -1;
                        spatter->min_temperature = 60001;
                        spatter->max_temperature = 60001;
                        e = block->block_events.insert(e, spatter);
                    }
                    df::block_square_event_material_spatterst *spatter = virtual_cast<df::block_square_event_material_spatterst>(*e);
                    if (spatter->amount[x & 0xf][y & 0xf] == 0)
                    {
                        ai.debug(out, stl_sprintf("cheat: mud invocation (%d, %d, %d)", x, y, z));
                        spatter->amount[x & 0xf][y & 0xf] = 50; // small pile of mud
                    }
                    have++;
                }
                else
                {
                    if (e == block->block_events.end())
                    {
                        continue;
                    }

                    df::block_square_event_material_spatterst *spatter = virtual_cast<df::block_square_event_material_spatterst>(*e);
                    if (spatter->amount[x & 0xf][y & 0xf] == 0)
                    {
                        continue;
                    }
                    have++;
                }
            }
        }
    }

    if (have == need)
    {
        return true;
    }

    reason << "waiting for irrigation (" << have << "/" << need << ")";
    return false;
}

bool Plan::try_construct_farmplot(color_ostream & out, room *r, std::ostream & reason)
{
    auto pond = ai.find_room(room_type::pond, [r](room *p) -> bool
    {
        return p->temporary && p->workshop == r;
    });
    if (!can_place_farm(out, r, !pond, reason))
    {
        return false;
    }

    df::building *bld = Buildings::allocInstance(r->min, building_type::FarmPlot);
    Buildings::setSize(bld, r->size());
    Buildings::constructWithItems(bld, std::vector<df::item *>());
    r->bld_id = bld->id;
    furnish_room(out, r);
    if (room *st = ai.find_room(room_type::stockpile, [r](room *o) -> bool { return o->workshop == r; }))
    {
        digroom(out, st);
    }
    add_task(task_type::setup_farmplot, r);
    return true;
}

bool Plan::try_setup_farmplot(color_ostream & out, room *r, std::ostream & reason)
{
    df::building *bld = r->dfbuilding();
    if (!bld)
        return true;
    if (bld->getBuildStage() < bld->getMaxBuildStage())
    {
        reason << "waiting for field to be tilled (" << bld->getBuildStage() << "/" << bld->getMaxBuildStage() << ")";
        return false;
    }

    ai.stocks.farmplot(out, r);

    return true;
}

bool Plan::try_endfurnish(color_ostream & out, room *r, furniture *f, std::ostream & reason)
{
    df::building *bld = df::building::find(f->bld_id);
    if (!bld)
    {
        // destroyed building?
        return true;
    }
    if (bld->getBuildStage() < bld->getMaxBuildStage())
    {
        reason << "waiting for construction (" << bld->getBuildStage() << "/" << bld->getMaxBuildStage() << ")";
        return false;
    }

    if (f->type == layout_type::archery_target)
    {
        f->makeroom = true;
    }
    else if (f->type == layout_type::coffin)
    {
        // In DF v50+ a coffin is only used for burial inside a tomb zone.
        if (!f->makeroom)
        {
            df::coord t = r->min + f->pos;
            std::vector<df::building_civzonest *> zones;
            if (!Buildings::findCivzonesAt(&zones, t))
            {
                create_zone(out, civzone_type::Tomb, t, t);
            }
        }
    }
    else if (f->type == layout_type::door)
    {
        // DF v50+ removed the pet-passable and internal door settings.
    }
    else if (f->type == layout_type::floodgate)
    {
        for (auto rr : rooms_and_corridors)
        {
            if (rr->status == room_status::plan)
                continue;
            for (auto ff : rr->layout)
            {
                if (ff->type == layout_type::lever && ff->target == f)
                {
                    link_lever(out, ff, f, reason);
                }
            }
        }
    }
    else if (f->type == layout_type::hatch)
    {
        df::building_hatchst *hatch = virtual_cast<df::building_hatchst>(bld);
        if (r->type == room_type::pitcage)
        {
            hatch->door_flags.bits.forbidden = 1;
        }
    }
    else if (f->type == layout_type::lever)
    {
        return setup_lever(out, r, f, reason);
    }

    if (r->type == room_type::jail && (f->type == layout_type::cage || f->type == layout_type::restraint))
    {
        if (!f->makeroom)
        {
            // the whole jail is one dungeon zone in DF v50+
            make_room_zone(out, r, f);
        }
    }

    if (!f->makeroom)
    {
        return true;
    }
    if (!r->is_dug(reason))
    {
        reason << " (waiting to make room)";
        return false;
    }

    ai.debug(out, "makeroom " + AI::describe_room(r));

    if (!make_room_zone(out, r, f))
    {
        reason << " (could not create zone)";
        return false;
    }

    set_owner(out, r, r->owner);
    furnish_room(out, r);

    if (r->type == room_type::barracks)
    {
        if (r->squad_id != -1)
        {
            if (auto zone = df::building::find(r->zone_id))
            {
                assign_barrack_squad(out, zone, r->squad_id);
            }
        }
    }

    return true;
}

bool Plan::try_endconstruct(color_ostream & out, room *r, std::ostream & reason)
{
    df::building *bld = r->dfbuilding();
    if (bld && bld->getBuildStage() < bld->getMaxBuildStage())
    {
        reason << "waiting for construction (" << bld->getBuildStage() << "/" << bld->getMaxBuildStage() << ")";
        return false;
    }
    furnish_room(out, r);
    return true;
}

bool Plan::link_lever(color_ostream &, furniture *src, furniture *dst, std::ostream & reason)
{
    auto bld = virtual_cast<df::building_trapst>(df::building::find(src->bld_id));
    if (!bld || bld->getBuildStage() != bld->getMaxBuildStage())
    {
        reason << "lever not constructed";
        return false;
    }

    auto tbld = df::building::find(dst->bld_id);
    if (!tbld || tbld->getBuildStage() != tbld->getMaxBuildStage())
    {
        reason << "lever target not constructed";
        return false;
    }

    for (auto item : bld->contained_items)
    {
        for (auto ref : item->item->general_refs)
        {
            if (ref->getType() == general_ref_type::BUILDING_TRIGGERTARGET && ref->getBuilding() == tbld)
            {
                return true;
            }
        }
    }

    for (auto job : bld->jobs)
    {
        if (job->job_type != job_type::LinkBuildingToTrigger)
        {
            continue;
        }

        for (auto ref : job->general_refs)
        {
            if (ref->getType() == general_ref_type::BUILDING_TRIGGERTARGET && ref->getBuilding() == tbld)
            {
                reason << "waiting for lever to be linked to target";
                return false;
            }
        }
    }

    if (bld->jobs.size() >= 10)
    {
        reason << "lever job list is full";
        return false;
    }

    std::vector<df::item *> mechas;
    if (!find_items(items_other_id::TRAPPARTS, mechas, 2))
    {
        reason << "need 2 mechanisms, but have " << mechas.size();
        return false;
    }

    auto reflink = df::allocate<df::general_ref_building_triggertargetst>();
    reflink->building_id = tbld->id;
    auto refhold = df::allocate<df::general_ref_building_holderst>();
    refhold->building_id = bld->id;

    auto job = df::allocate<df::job>();
    job->job_type = job_type::LinkBuildingToTrigger;
    job->general_refs.push_back(reflink);
    job->general_refs.push_back(refhold);
    bld->jobs.push_back(job);
    Job::linkIntoWorld(job);

    Job::attachJobItem(job, mechas[0], df::job_role_type::LinkToTarget);
    Job::attachJobItem(job, mechas[1], df::job_role_type::LinkToTrigger);

    reason << "waiting for lever to be linked to target";
    return false;
}
