// Direct creation of zones, locations and stockpiles for Dwarf Fortress v50+.
//
// In DF 0.47, df-ai created these through the (keyboard-driven) designation
// menus. DF v50+ replaced those menus with a mouse interface, so df-ai now
// builds the game objects directly, the same way DFHack's quickfort does.

#include "ai.h"

#include <algorithm>
#include <set>
#include "debug.h"
#include "plan.h"

#include "modules/Buildings.h"
#include "modules/Maps.h"
#include "modules/World.h"

#include "df/abstract_building_guildhallst.h"
#include "df/abstract_building_hospitalst.h"
#include "df/abstract_building_inn_tavernst.h"
#include "df/abstract_building_libraryst.h"
#include "df/abstract_building_templest.h"
#include "df/building_civzonest.h"
#include "df/world.h"
#include "df/construction.h"
#include "df/material.h"
#include "df/abstract_building.h"
#include "df/plotinfost.h"
#include "modules/Materials.h"
#include "stocks.h"
#include "df/construction_type.h"
#include "df/items_other_id.h"
#include "df/item.h"
#include <sstream>
#include "modules/Maps.h"
#include "df/buildings_other_id.h"
#include "df/tiletype.h"
#include "df/building_stockpilest.h"
#include "df/entity_site_link.h"
#include "df/historical_entity.h"
#include "df/language_handlerst.h"
#include "df/language_name.h"
#include "df/language_word_table.h"
#include "df/stockpile_settings.h"
#include "df/world_site.h"

REQUIRE_GLOBAL(world);
REQUIRE_GLOBAL(cur_year_tick);
REQUIRE_GLOBAL(cur_year);
REQUIRE_GLOBAL(plotinfo);

// A constructed wall tile of a material worth at least this much (platinum
// 40, gold 30, aluminum 40; steel 10, silver 10 don't qualify). A placed
// wall counts 9 x material value toward room value (DF wiki, Zone: Quality
// and value), so one platinum tile is 360: 7 make a Grand room (2500), 28 a
// Royal one or a temple complex / grand guildhall (10000).
static const int32_t VALUE_WALL_MIN_MAT = 30;

static bool is_value_wall(df::coord t)
{
    auto tt = Maps::getTileType(t);
    if (!tt || ENUM_ATTR(tiletype, material, *tt) != tiletype_material::CONSTRUCTION ||
        ENUM_ATTR(tiletype, shape, *tt) != tiletype_shape::WALL)
        return false;
    auto c = df::construction::find(t);
    if (!c)
        return false;
    MaterialInfo mi(c->mat_type, c->mat_index);
    return mi.isValid() && mi.material && mi.material->material_value >= VALUE_WALL_MIN_MAT;
}

// add tiles to a zone's tile mask (growing its bounds); returns how many
// were new
static int32_t zone_add_tiles(df::building_civzonest *z, const std::vector<df::coord> & tiles)
{
    if (!z->room.extents)
        return 0;
    auto inside = [z](df::coord t) -> bool
    {
        return t.x >= z->room.x && t.x < z->room.x + z->room.width && t.y >= z->room.y && t.y < z->room.y + z->room.height &&
            z->room.extents[(t.x - z->room.x) + z->room.width * (t.y - z->room.y)];
    };
    std::vector<df::coord> add;
    for (auto t : tiles)
        if (t.z == z->z && !inside(t))
            add.push_back(t);
    if (add.empty())
        return 0;
    int16_t x1 = z->room.x, y1 = z->room.y, x2 = z->room.x + z->room.width - 1, y2 = z->room.y + z->room.height - 1;
    for (auto t : add)
    {
        x1 = std::min(x1, t.x); y1 = std::min(y1, t.y);
        x2 = std::max(x2, t.x); y2 = std::max(y2, t.y);
    }
    int16_t w = x2 - x1 + 1, h = y2 - y1 + 1;
    auto ext = new df::building_extents_type[w * h]();
    for (int16_t dx = 0; dx < z->room.width; dx++)
        for (int16_t dy = 0; dy < z->room.height; dy++)
            ext[(z->room.x + dx - x1) + w * (z->room.y + dy - y1)] = z->room.extents[dx + z->room.width * dy];
    for (auto t : add)
        ext[(t.x - x1) + w * (t.y - y1)] = building_extents_type::Stockpile;
    delete[] z->room.extents;
    z->room.extents = ext;
    z->room.x = x1; z->room.y = y1; z->room.width = w; z->room.height = h;
    z->x1 = std::min<int32_t>(z->x1, x1); z->y1 = std::min<int32_t>(z->y1, y1);
    z->x2 = std::max<int32_t>(z->x2, x2); z->y2 = std::max<int32_t>(z->y2, y2);
    return int32_t(add.size());
}

void Plan::attach_value_walls(color_ostream & out, const std::set<int32_t> & noble_units)
{
    static int32_t last_day = -1;
    int32_t day = *cur_year * 336 + *cur_year_tick / 1200;
    if (day == last_day)
        return;
    last_day = day;

    auto site = df::world_site::find(plotinfo->site_id);
    std::map<int32_t, std::vector<df::building_civzonest *>> by_z;
    for (auto b : world->buildings.other.ANY_ZONE)
    {
        auto z = virtual_cast<df::building_civzonest>(b);
        if (!z || !z->room.extents)
            continue;
        bool want = false;
        if ((z->type == civzone_type::Bedroom || z->type == civzone_type::DiningHall || z->type == civzone_type::Office || z->type == civzone_type::Tomb) &&
            z->assigned_unit_id != -1 && noble_units.count(z->assigned_unit_id))
            want = true;
        if (!want && z->location_id != -1 && site)
        {
            for (auto loc : site->buildings)
            {
                if (loc->id != z->location_id)
                    continue;
                auto t = loc->getType();
                want = t == df::abstract_building_type::TEMPLE || t == df::abstract_building_type::GUILDHALL;
                break;
            }
        }
        if (want)
            by_z[z->z].push_back(z);
    }
    {
        std::ostringstream why;
        build_value_wall(out, why, noble_units, false);
    }
    int32_t xs = world->map.x_count, ys = world->map.y_count;
    for (auto & lvl : by_z)
    {
        std::vector<df::coord> wall;
        for (int16_t x = 0; x < xs; x++)
            for (int16_t y = 0; y < ys; y++)
            {
                df::coord t(x, y, lvl.first);
                if (is_value_wall(t))
                    wall.push_back(t);
            }
        if (wall.empty())
            continue;
        for (auto z : lvl.second)
        {
            int32_t added = zone_add_tiles(z, wall);
            if (added)
                ai.debug(out, stl_sprintf("[VALUE] zone %d (%s) on z%d: added %d tiles of the precious wall (%d tiles there, about %d room value)", z->id, enum_item_key(z->type).c_str(), z->z, added, int(wall.size()), int(wall.size()) * 360));
        }
    }
}

static const int32_t VALUE_WALL_TARGET = 40; // 14,400: Royal rooms with margin
bool value_wall_test = false; // "ai value-wall test": ignore the wall already there (dry run only)

bool Plan::build_value_wall(color_ostream & out, std::ostream & why, const std::set<int32_t> & noble_units, bool dry)
{
    // 1. the value level: most noble rooms / temples / guildhalls
    auto site = df::world_site::find(plotinfo->site_id);
    std::map<int16_t, int32_t> count;
    std::map<int16_t, std::pair<int64_t, int64_t>> centre;
    for (auto b : world->buildings.other.ANY_ZONE)
    {
        auto z = virtual_cast<df::building_civzonest>(b);
        if (!z)
            continue;
        bool want = (z->type == civzone_type::Bedroom || z->type == civzone_type::DiningHall || z->type == civzone_type::Office || z->type == civzone_type::Tomb) &&
            z->assigned_unit_id != -1 && noble_units.count(z->assigned_unit_id);
        if (!want && z->location_id != -1 && site)
            for (auto loc : site->buildings)
                if (loc->id == z->location_id)
                    want = loc->getType() == df::abstract_building_type::TEMPLE || loc->getType() == df::abstract_building_type::GUILDHALL;
        if (!want)
            continue;
        count[z->z]++;
        centre[z->z].first += z->centerx;
        centre[z->z].second += z->centery;
    }
    if (count.empty())
    {
        why << "no noble rooms, temples or guildhalls yet";
        return false;
    }
    int16_t L = count.begin()->first;
    for (auto & c : count)
        if (c.second > count[L])
            L = c.first;
    int32_t cx = int32_t(centre[L].first / count[L]), cy = int32_t(centre[L].second / count[L]);

    // 2. how much is there, or on order
    int32_t xs = world->map.x_count, ys = world->map.y_count;
    int32_t have = 0, pending = 0;
    for (int16_t x = 0; x < xs; x++)
        for (int16_t y = 0; y < ys; y++)
            if (is_value_wall(df::coord(x, y, L)))
                have++;
    for (auto b : world->buildings.other.IN_PLAY)
    {
        if (b->z != L || b->getType() != building_type::Construction || b->getBuildStage() >= b->getMaxBuildStage())
            continue;
        MaterialInfo mi(b->mat_type, b->mat_index);
        if (mi.isValid() && mi.material && mi.material->material_value >= VALUE_WALL_MIN_MAT)
            pending++;
    }
    if (value_wall_test && dry)
        have = pending = 0;
    int32_t need = VALUE_WALL_TARGET - have - pending;
    if (need <= 0)
    {
        why << stl_sprintf("z%d has %d precious wall tiles (+%d being built): enough", L, have, pending);
        return true;
    }

    // 3. spare precious bars and blocks, one wall tile each
    std::vector<df::item *> mats;
    for (auto oid : { items_other_id::BLOCKS, items_other_id::BAR })
        for (auto it : world->items.other[oid])
        {
            if (int32_t(mats.size()) >= need)
                break;
            if (!Stocks::is_item_free(it))
                continue;
            MaterialInfo mi(it);
            if (mi.isValid() && mi.material && mi.material->material_value >= VALUE_WALL_MIN_MAT && mi.mode == MaterialInfo::Inorganic)
                mats.push_back(it);
        }
    // a block at a time, not a scatter of single tiles: wait for 10 (or all
    // that is still needed)
    if (!(value_wall_test && dry) && int32_t(mats.size()) < std::min<int32_t>(10, need))
    {
        why << stl_sprintf("z%d has %d precious wall tiles, wants %d: %d spare platinum/gold bars or blocks, waiting for %d", L, have, VALUE_WALL_TARGET, int(mats.size()), std::min<int32_t>(10, need));
        return false;
    }

    // 4. the spot: a block 2 thick and up to 20 long, with a walkway 2 tiles
    // wide of open, unbuilt floor round it (so it stands in a hall, never in
    // a corridor: a 3-wide corridor by the noble suites' doors was the first
    // pick with a 1-tile ring), nearest the rooms it serves
    std::vector<uint8_t> open(size_t(xs * ys), 0), zoned(size_t(xs * ys), 0);
    for (int16_t x = 0; x < xs; x++)
        for (int16_t y = 0; y < ys; y++)
        {
            df::coord t(x, y, L);
            auto tt = Maps::getTileType(t);
            auto des = Maps::getTileDesignation(t);
            if (!tt || !des || des->bits.hidden || des->bits.flow_size > 0 || des->bits.outside)
                continue;
            if (ENUM_ATTR(tiletype, shape, *tt) != tiletype_shape::FLOOR)
                continue;
            open[x + xs * y] = 1;
        }
    for (auto b : world->buildings.all)
    {
        if (b->z != L)
            continue;
        bool zone = b->getType() == building_type::Civzone;
        // halls (meeting areas, locations) may hold the block; rooms that
        // are someone's, or barracks, ranges and pens may not
        if (zone)
        {
            auto cz = virtual_cast<df::building_civzonest>(b);
            auto ct = df::civzone_type(b->getSubtype());
            if (cz && (ct == civzone_type::MeetingHall || ct == civzone_type::Dormitory))
            {
                // not in a tavern's or temple's dance floor
                bool dance = false;
                if (cz->location_id != -1 && site)
                    for (auto loc : site->buildings)
                        if (loc->id == cz->location_id)
                            dance = loc->getType() == df::abstract_building_type::INN_TAVERN || loc->getType() == df::abstract_building_type::TEMPLE;
                if (!dance)
                    continue;
            }
        }
        for (int32_t x = b->x1; x <= b->x2; x++)
            for (int32_t y = b->y1; y <= b->y2; y++)
            {
                if (x < 0 || y < 0 || x >= xs || y >= ys)
                    continue;
                if (b->room.extents && x >= b->room.x && x < b->room.x + b->room.width && y >= b->room.y && y < b->room.y + b->room.height &&
                    !b->room.extents[(x - b->room.x) + b->room.width * (y - b->room.y)])
                    continue;
                if (zone)
                    zoned[x + xs * y] = 1;
                else
                    open[x + xs * y] = 0; // furniture, workshop, stockpile, construction site
            }
    }
    int32_t len = std::min<int32_t>(20, (int32_t(mats.size()) + 1) / 2);
    if (value_wall_test && dry)
        len = 20; // test: as if the whole wall's metal were in stock
    int32_t best_d = INT32_MAX;
    df::coord best_at;
    bool best_vertical = false;
    int32_t best_len = len;
    for (; len >= 1 && !best_at.isValid(); len = len > 10 ? 10 : len - 5)
    for (int vert = 0; vert < 2; vert++)
    {
        int32_t w = vert ? 2 : len, h = vert ? len : 2;
        for (int32_t x0 = 2; x0 + w + 2 < xs; x0++)
            for (int32_t y0 = 2; y0 + h + 2 < ys; y0++)
            {
                int32_t d = std::abs(x0 + w / 2 - cx) + std::abs(y0 + h / 2 - cy);
                if (d >= best_d)
                    continue;
                bool ok = true;
                for (int32_t x = x0 - 2; ok && x <= x0 + w + 1; x++)
                    for (int32_t y = y0 - 2; ok && y <= y0 + h + 1; y++)
                    {
                        bool inner = x >= x0 && x < x0 + w && y >= y0 && y < y0 + h;
                        if (!open[x + xs * y] || (inner && zoned[x + xs * y]))
                            ok = false;
                    }
                if (ok)
                {
                    best_d = d;
                    best_at = df::coord(x0, y0, L);
                    best_vertical = vert;
                    best_len = len;
                }
            }
    }
    if (!best_at.isValid())
    {
        why << stl_sprintf("z%d: no open hall with room for a %dx2 block plus a 2-tile walkway round it", L, best_len);
        return false;
    }
    int32_t w = best_vertical ? 2 : best_len, h = best_vertical ? best_len : 2;
    std::string desc = stl_sprintf("z%d (%d rooms/locations there) has %d precious wall tiles (+%d being built), wants %d: %d spare bars/blocks; spot %dx%d at (%d, %d, %d), %d tiles from their centre",
        L, count[L], have, pending, VALUE_WALL_TARGET, int(mats.size()), w, h, best_at.x, best_at.y, L, best_d);
    why << desc;
    if (dry)
        return true;

    // 5. one wall per item, its material fixed by the item given
    int32_t placed = 0;
    for (int32_t dx = 0; dx < w && placed < int32_t(mats.size()); dx++)
        for (int32_t dy = 0; dy < h && placed < int32_t(mats.size()); dy++)
        {
            df::coord t = best_at + df::coord(dx, dy, 0);
            df::building *bld = Buildings::allocInstance(t, building_type::Construction, construction_type::Wall);
            if (!bld)
                continue;
            Buildings::setSize(bld, df::coord(1, 1, 1));
            std::vector<df::item *> item{ mats[size_t(placed)] };
            if (Buildings::constructWithItems(bld, item))
                placed++;
        }
    ai.debug(out, "[VALUE] building the precious wall: " + desc + stl_sprintf("; placed %d walls", placed));
    return placed > 0;
}

df::building_civzonest *Plan::create_zone(color_ostream & out, df::civzone_type type, df::coord min, df::coord max, const std::function<bool(df::coord)> & include)
{
    if (min.x > max.x)
        std::swap(min.x, max.x);
    if (min.y > max.y)
        std::swap(min.y, max.y);

    auto bld = virtual_cast<df::building_civzonest>(Buildings::allocInstance(min, building_type::Civzone, type));
    if (!bld)
    {
        ai.debug(out, "[ERROR] could not allocate " + enum_item_key(type) + " zone");
        return nullptr;
    }

    df::coord2d size(max.x - min.x + 1, max.y - min.y + 1);
    Buildings::setSize(bld, size);

    if (include)
    {
        delete[] bld->room.extents;
        bld->room.extents = new df::building_extents_type[size.x * size.y]();
        bld->room.x = min.x;
        bld->room.y = min.y;
        bld->room.width = size.x;
        bld->room.height = size.y;
        for (int16_t dx = 0; dx < size.x; dx++)
        {
            for (int16_t dy = 0; dy < size.y; dy++)
            {
                bool in = include(df::coord(min.x + dx, min.y + dy, min.z));
                bld->room.extents[dx + size.x * dy] = in ? building_extents_type::Stockpile : building_extents_type::None;
            }
        }
    }

    if (!Buildings::constructAbstract(bld))
    {
        ai.debug(out, "[ERROR] could not place " + enum_item_key(type) + " zone at " + stl_sprintf("(%d, %d, %d)", min.x, min.y, min.z));
        // not deleted: DFHack 53.14+ refuses to free pool-allocated game objects
        return nullptr;
    }

    bld->spec_sub_flag.bits.active = 1;

    switch (type)
    {
    case civzone_type::Pen:
        bld->zone_settings.pen.flags.bits.check_occupants = 1;
        break;
    case civzone_type::Pond:
        bld->zone_settings.pond.flag.bits.keep_filled = 1;
        break;
    case civzone_type::PlantGathering:
        // no tree climbing: pickers get stranded in tree crowns and die of
        // thirst up there (fallen fruit is still gathered)
        bld->zone_settings.gather.flags.bits.pick_trees = 0;
        bld->zone_settings.gather.flags.bits.pick_shrubs = 1;
        bld->zone_settings.gather.flags.bits.gather_fallen = 1;
        break;
    case civzone_type::ArcheryRange:
        bld->zone_settings.archery.dir_x = 1;
        bld->zone_settings.archery.dir_y = 0;
        break;
    case civzone_type::Tomb:
        bld->zone_settings.tomb.flags.bits.no_pets = 1;
        bld->zone_settings.tomb.flags.bits.no_citizens = 0;
        break;
    default:
        break;
    }

    Buildings::notifyCivzoneModified(bld);

    return bld;
}

static void generate_location_name(df::language_name & name, df::language_name_type type, std::mt19937 & rng)
{
    name.type = type;
    name.has_name = true;
    name.language = 0;
    for (auto & w : name.words)
    {
        w = -1;
    }
    for (auto & p : name.parts_of_speech)
    {
        p = part_of_speech::Noun;
    }

    // Same word table quickfort uses for location names.
    auto & table = world->raws.language.word_table[0][35];
    auto & adjectives = table.words[language_word_table_index::Adjectives];
    auto & thex = table.words[language_word_table_index::TheX];
    if (!adjectives.empty())
    {
        name.words[language_name_component::FirstAdjective] = adjectives.at(std::uniform_int_distribution<size_t>(0, adjectives.size() - 1)(rng));
        name.parts_of_speech[language_name_component::FirstAdjective] = part_of_speech::Adjective;
    }
    if (!thex.empty())
    {
        name.words[language_name_component::TheX] = thex.at(std::uniform_int_distribution<size_t>(0, thex.size() - 1)(rng));
    }
}

int32_t Plan::create_location(color_ostream & out, df::building_civzonest *zone, location_type::type type, int32_t data1, int32_t data2)
{
    auto site = df::world_site::find(World::GetCurrentSiteId());
    if (!site || !zone)
    {
        ai.debug(out, "[ERROR] cannot create location: no current site or zone");
        return -1;
    }

    df::abstract_building *loc = nullptr;
    df::language_name *name = nullptr;
    df::abstract_building_contents *contents = nullptr;
    df::language_name_type name_type = language_name_type::Figure;

    switch (type)
    {
    case location_type::tavern:
    {
        auto tavern = df::allocate<df::abstract_building_inn_tavernst>();
        name = &tavern->name;
        contents = &tavern->contents;
        name_type = language_name_type::FoodStore;
        contents->desired_goblets = 10;
        contents->desired_instruments = 5;
        contents->need_more.bits.goblets = 1;
        contents->need_more.bits.instruments = 1;
        loc = tavern;
        break;
    }
    case location_type::library:
    {
        auto library = df::allocate<df::abstract_building_libraryst>();
        name = &library->name;
        contents = &library->contents;
        name_type = language_name_type::Library;
        contents->desired_paper = 10;
        contents->need_more.bits.paper = 1;
        loc = library;
        break;
    }
    case location_type::temple:
    {
        auto temple = df::allocate<df::abstract_building_templest>();
        name = &temple->name;
        contents = &temple->contents;
        name_type = language_name_type::Temple;
        contents->desired_instruments = 5;
        contents->need_more.bits.instruments = 1;
        if (data1 == -1)
        {
            // dedicated to no deity in particular
            temple->deity_type = religious_practice_type::NONE;
            temple->deity_data.Religion = -1;
        }
        else
        {
            temple->deity_type = df::religious_practice_type(data1);
            if (temple->deity_type == religious_practice_type::RELIGION_ENID)
            {
                temple->deity_data.Religion = data2;
            }
            else
            {
                temple->deity_data.Deity = data2;
            }
        }
        loc = temple;
        break;
    }
    case location_type::guildhall:
    {
        auto guildhall = df::allocate<df::abstract_building_guildhallst>();
        name = &guildhall->name;
        contents = &guildhall->contents;
        name_type = language_name_type::Guildhall;
        contents->profession = df::profession(data1);
        loc = guildhall;
        break;
    }
    case location_type::_location_type_count:
        break;
    }

    if (!loc)
    {
        return -1;
    }

    generate_location_name(*name, name_type, ai.rng);

    loc->id = site->next_building_id++;
    loc->site_id = site->id;
    loc->pos = site->pos;
    loc->site_owner_id = -1;
    for (auto link : site->entity_links)
    {
        auto ent = df::historical_entity::find(link->entity_id);
        if (ent && ent->type == historical_entity_type::SiteGovernment)
        {
            loc->site_owner_id = ent->id;
            break;
        }
    }
    // Citizens and long-term residents only by default: visitors drink the stock
    // and bring vampires, werecreatures and thieves (Blind's guide, docs/blind).
    // Population::update_locations then opens ONE tavern to visitors.
    loc->flags.set(abstract_building_flags::VISITORS_ALLOWED, false);
    loc->flags.set(abstract_building_flags::NON_CITIZENS_ALLOWED, true);
    loc->flags.set(abstract_building_flags::MEMBERS_ONLY, false);
    contents->building_ids.push_back(zone->id);

    site->buildings.push_back(loc);

    zone->site_id = site->id;
    zone->location_id = loc->id;
    // re-file the zone under its new location
    zone->uncategorize();
    zone->categorize(true);

    return loc->id;
}

int32_t Plan::create_hospital(color_ostream & out, df::building_civzonest *zone)
{
    auto site = df::world_site::find(World::GetCurrentSiteId());
    if (!site || !zone)
    {
        return -1;
    }

    auto hospital = df::allocate<df::abstract_building_hospitalst>();
    generate_location_name(hospital->name, language_name_type::Hospital, ai.rng);
    auto & c = hospital->contents;
    // the owner's hospital (watch session): splints 5, crutches 5, buckets 2,
    // thread 75000, cloth 50000, plaster 750, soap 750
    c.desired_splints = 5;
    c.desired_thread = 75000;
    c.desired_cloth = 50000;
    c.desired_crutches = 5;
    c.desired_powder = 750;
    c.desired_buckets = 2;
    c.desired_soap = 750;
    c.need_more.bits.splints = 1;
    c.need_more.bits.thread = 1;
    c.need_more.bits.cloth = 1;
    c.need_more.bits.crutches = 1;
    c.need_more.bits.powder = 1;
    c.need_more.bits.buckets = 1;
    c.need_more.bits.soap = 1;

    hospital->id = site->next_building_id++;
    hospital->site_id = site->id;
    hospital->pos = site->pos;
    hospital->site_owner_id = -1;
    for (auto link : site->entity_links)
    {
        auto ent = df::historical_entity::find(link->entity_id);
        if (ent && ent->type == historical_entity_type::SiteGovernment)
        {
            hospital->site_owner_id = ent->id;
            break;
        }
    }
    hospital->flags.set(abstract_building_flags::VISITORS_ALLOWED, false);
    hospital->flags.set(abstract_building_flags::NON_CITIZENS_ALLOWED, true);
    c.building_ids.push_back(zone->id);
    site->buildings.push_back(hospital);

    zone->site_id = site->id;
    zone->location_id = hospital->id;
    zone->uncategorize();
    zone->categorize(true);

    return hospital->id;
}

// Map df-ai stockpile types onto DFHack's library of stockpile presets
// (hack/data/stockpiles/*.dfstock), which the "stockpiles" plugin applies.
static const char *stockpile_preset(stockpile_type::type type)
{
    switch (type)
    {
    case stockpile_type::food: return "cat_food";
    case stockpile_type::furniture: return "cat_furniture";
    case stockpile_type::wood: return "cat_wood";
    case stockpile_type::stone: return "cat_stone";
    case stockpile_type::refuse: return "cat_refuse";
    case stockpile_type::animals: return "cat_animals";
    case stockpile_type::corpses: return "cat_corpses";
    case stockpile_type::gems: return "cat_gems";
    case stockpile_type::finished_goods: return "cat_finished_goods";
    case stockpile_type::cloth: return "cat_cloth";
    case stockpile_type::bars_blocks: return "cat_bars_blocks";
    case stockpile_type::leather: return "cat_leather";
    case stockpile_type::ammo: return "cat_ammo";
    case stockpile_type::armor: return "cat_armor";
    case stockpile_type::weapons: return "cat_weapons";
    case stockpile_type::coins: return "cat_coins";
    case stockpile_type::sheets: return "cat_sheets";
    case stockpile_type::fresh_raw_hide: return "cat_refuse";
    case stockpile_type::_stockpile_type_count: break;
    }
    return "cat_food";
}

template<typename T>
static void clear_list(std::vector<T> & v)
{
    std::fill(v.begin(), v.end(), T());
}

static void apply_stockpile_disable(df::stockpile_settings & s, df::stockpile_list list)
{
    switch (list)
    {
    case stockpile_list::FoodMeat: clear_list(s.food.meat); break;
    case stockpile_list::FoodFish: clear_list(s.food.fish); break;
    case stockpile_list::FoodUnpreparedFish: clear_list(s.food.unprepared_fish); break;
    case stockpile_list::FoodEgg: clear_list(s.food.egg); break;
    case stockpile_list::FoodPlants: clear_list(s.food.plants); break;
    case stockpile_list::FoodDrinkPlant: clear_list(s.food.drink_plant); break;
    case stockpile_list::FoodDrinkAnimal: clear_list(s.food.drink_animal); break;
    case stockpile_list::FoodCheesePlant: clear_list(s.food.cheese_plant); break;
    case stockpile_list::FoodCheeseAnimal: clear_list(s.food.cheese_animal); break;
    case stockpile_list::FoodSeeds: clear_list(s.food.seeds); break;
    case stockpile_list::FoodLeaves: clear_list(s.food.leaves); break;
    case stockpile_list::FoodMilledPlant: clear_list(s.food.powder_plant); break;
    case stockpile_list::FoodBoneMeal: clear_list(s.food.powder_creature); break;
    case stockpile_list::FoodFat: clear_list(s.food.glob); break;
    case stockpile_list::FoodPaste: clear_list(s.food.glob_paste); break;
    case stockpile_list::FoodPressedMaterial: clear_list(s.food.glob_pressed); break;
    case stockpile_list::FoodExtractPlant: clear_list(s.food.liquid_plant); break;
    case stockpile_list::FoodExtractAnimal: clear_list(s.food.liquid_animal); break;
    case stockpile_list::FoodMiscLiquid: clear_list(s.food.liquid_misc); break;
    case stockpile_list::RefuseItems: clear_list(s.refuse.type); break;
    case stockpile_list::RefuseCorpses: clear_list(s.refuse.corpses); break;
    case stockpile_list::RefuseParts: clear_list(s.refuse.body_parts); break;
    case stockpile_list::RefuseSkulls: clear_list(s.refuse.skulls); break;
    case stockpile_list::RefuseBones: clear_list(s.refuse.bones); break;
    case stockpile_list::RefuseShells: clear_list(s.refuse.shells); break;
    case stockpile_list::RefuseTeeth: clear_list(s.refuse.teeth); break;
    case stockpile_list::RefuseHorns: clear_list(s.refuse.horns); break;
    case stockpile_list::RefuseHair: clear_list(s.refuse.hair); break;
    case stockpile_list::StoneOres: clear_list(s.ore.mats); break;
    case stockpile_list::StoneEconomic:
    case stockpile_list::StoneOther:
    case stockpile_list::StoneClay:
        // v50 merged these into a single material list; leave enabled.
        break;
    default:
        break;
    }
}

df::building_stockpilest *Plan::create_stockpile(color_ostream & out, room *r)
{
    auto bld = virtual_cast<df::building_stockpilest>(Buildings::allocInstance(r->min, building_type::Stockpile));
    if (!bld)
    {
        return nullptr;
    }
    df::coord size = r->size();
    Buildings::setSize(bld, df::coord2d(size.x, size.y));
    if (!Buildings::constructAbstract(bld))
    {
        // not deleted: DFHack 53.14+ refuses to free pool-allocated game objects
        return nullptr;
    }

    // Start from DFHack's preset for the whole category...
    std::string cmd = stl_sprintf("stockpiles import %s --stockpile %d --mode set", stockpile_preset(r->stockpile_type), bld->id);
    if (Core::getInstance().runCommand(out, cmd) != CR_OK)
    {
        ai.debug(out, "[ERROR] failed to apply stockpile settings: " + cmd);
    }

    // ...then apply the room's restrictions directly.
    auto & s = bld->settings;
    if (r->stockpile_type == stockpile_type::fresh_raw_hide)
    {
        for (auto list : { stockpile_list::RefuseItems, stockpile_list::RefuseCorpses, stockpile_list::RefuseParts, stockpile_list::RefuseSkulls, stockpile_list::RefuseBones, stockpile_list::RefuseShells, stockpile_list::RefuseTeeth, stockpile_list::RefuseHorns, stockpile_list::RefuseHair })
        {
            apply_stockpile_disable(s, list);
        }
        s.refuse.fresh_raw_hide = true;
        s.refuse.rotten_raw_hide = false;
    }
    else
    {
        for (auto disable : r->stock_disable)
        {
            apply_stockpile_disable(s, disable);
        }

        // The old "specific" toggles flipped a category-specific option
        // that "permit all" had turned on.
        switch (r->stockpile_type)
        {
        case stockpile_type::food:
            if (r->stock_specific1)
                s.food.prepared_meals = false;
            break;
        case stockpile_type::refuse:
            if (r->stock_specific1)
                s.refuse.fresh_raw_hide = false;
            if (r->stock_specific2)
                s.refuse.rotten_raw_hide = false;
            break;
        case stockpile_type::animals:
            if (r->stock_specific1)
                s.animals.empty_cages = false;
            if (r->stock_specific2)
                s.animals.empty_traps = false;
            break;
        default:
            break;
        }
    }

    return bld;
}

df::civzone_type Plan::room_zone_type(room *r, furniture *f)
{
    switch (r->type)
    {
    case room_type::bedroom:
        return civzone_type::Bedroom;
    case room_type::nobleroom:
        switch (r->nobleroom_type)
        {
        case nobleroom_type::tomb:
            return civzone_type::Tomb;
        case nobleroom_type::dining:
            return civzone_type::DiningHall;
        case nobleroom_type::office:
            return civzone_type::Office;
        case nobleroom_type::bedroom:
        case nobleroom_type::_nobleroom_type_count:
            break;
        }
        return civzone_type::Bedroom;
    case room_type::dininghall:
        return civzone_type::DiningHall;
    case room_type::barracks:
        if (f && f->type == layout_type::archery_target)
            return civzone_type::ArcheryRange;
        return civzone_type::Barracks;
    case room_type::jail:
        return civzone_type::Dungeon;
    case room_type::cemetery:
        return civzone_type::Tomb;
    default:
        return civzone_type::MeetingHall;
    }
}

df::building_civzonest *Plan::make_room_zone(color_ostream & out, room *r, furniture *f)
{
    df::civzone_type type = room_zone_type(r, f);
    auto existing = virtual_cast<df::building_civzonest>(df::building::find(r->zone_id));
    // A barracks room holds TWO zones on the same tiles: a Barracks (beds,
    // gear, training) for its weapon rack and an ArcheryRange for its target.
    // With one zone per room, whichever piece of furniture was built first
    // won: 3 of Chantedink's 6 barracks were only archery ranges, so their
    // squads had 7 beds each they could not sleep in (and the other 3 had
    // no range). r->zone_id names the Barracks once it exists.
    if (existing && (r->type != room_type::barracks || existing->type == type))
    {
        return existing;
    }
    if (existing)
    {
        std::vector<df::building_civzonest *> zones;
        df::coord t = f ? r->min + f->pos : r->min;
        Buildings::findCivzonesAt(&zones, t);
        for (auto z : zones)
        {
            if (z && z->type == type)
            {
                if (type == civzone_type::Barracks)
                    r->zone_id = z->id;
                return z;
            }
        }
    }
    df::building_civzonest *zone;
    if (type == civzone_type::Tomb && f)
    {
        // each coffin gets its own tomb
        df::coord t = r->min + f->pos;
        zone = create_zone(out, type, t, t);
    }
    else
    {
        zone = create_zone(out, type, r->min, r->max, [r](df::coord t) -> bool { return r->include(t); });
    }

    if (zone && type == civzone_type::ArcheryRange && f)
    {
        // archers stand on the far side of the room from the target
        zone->zone_settings.archery.dir_x = 0;
        zone->zone_settings.archery.dir_y = f->pos.y > 2 ? 1 : -1;
    }

    if (zone)
    {
        // the second zone of a barracks room: keep zone_id on the Barracks
        if (!existing || type == civzone_type::Barracks)
            r->zone_id = zone->id;
        ai.debug(out, "created " + enum_item_key(type) + " zone for " + AI::describe_room(r));
    }
    return zone;
}

void Plan::remove_room_zone(color_ostream & out, room *r)
{
    if (auto zone = df::building::find(r->zone_id))
    {
        Buildings::deconstruct(zone);
    }
    r->zone_id = -1;
}

// ---------------------------------------------------------------------------
// Indoor pasture (user request): as soon as the caverns are open, dig a big
// pasture into underground SOIL near the entrance. Cave grass grows on fresh
// subterranean soil within days, and the herd lives indoors, safe from
// ambushes and weather. Population::update_pets moves the animals in and
// keeps nest boxes there.

df::building_civzonest *Plan::indoor_pasture_zone()
{
    if (indoor_pasture.size() < 6 || indoor_pasture[5] == -1)
        return nullptr;
    auto zone = virtual_cast<df::building_civzonest>(df::building::find(indoor_pasture[5]));
    if (!zone || zone->type != civzone_type::Pen)
    {
        indoor_pasture[5] = -1;
        return nullptr;
    }
    return zone;
}

static bool ip_wall(df::coord t, bool soil_only)
{
    auto tt = Maps::getTileType(t);
    auto des = Maps::getTileDesignation(t);
    if (!tt || !des || des->bits.outside || des->bits.water_table || des->bits.flow_size)
        return false;
    auto m = ENUM_ATTR(tiletype, material, *tt);
    if (ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) != tiletype_shape_basic::Wall)
        return false;
    return soil_only ? m == tiletype_material::SOIL : (m == tiletype_material::SOIL || m == tiletype_material::STONE || m == tiletype_material::MINERAL);
}

static std::set<df::coord> ip_bad_tunnels;

static bool ip_mask_at(const std::vector<int32_t> & ip, const std::string & mask, int16_t x, int16_t y)
{
    int32_t w = ip[2] - ip[0] + 1;
    size_t i = size_t((y - ip[1]) * w + (x - ip[0]));
    return x >= ip[0] && x <= ip[2] && y >= ip[1] && y <= ip[3] && i < mask.size() && mask[i] == '1';
}

// no miner can stand next to any tile still to dig (tunnel or pasture)
static bool ip_dig_unreachable(const std::vector<int32_t> & ip, uint32_t group)
{
    if (!group || ip.size() < 5)
        return false;
    auto near_walkable = [group](df::coord t) -> bool
    {
        for (int16_t dx = -1; dx <= 1; dx++)
            for (int16_t dy = -1; dy <= 1; dy++)
                if (Maps::getWalkableGroup(t + df::coord(dx, dy, 0)) == group)
                    return true;
        return false;
    };
    auto open_work = [&](df::coord t) -> bool
    {
        auto tt = Maps::getTileType(t);
        return tt && ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) == tiletype_shape_basic::Wall && near_walkable(t);
    };
    for (int16_t x = ip[0]; x <= ip[2]; x++)
        for (int16_t y = ip[1]; y <= ip[3]; y++)
            if (open_work(df::coord(x, y, ip[4])))
                return false;
    if (ip.size() == 10)
    {
        df::coord a(ip[6], ip[7], ip[4]), b(ip[8], ip[9], ip[4]);
        for (df::coord t = a;; )
        {
            if (open_work(t))
                return false;
            if (t == b)
                break;
            t.x += (b.x > t.x) - (b.x < t.x);
            t.y += (b.y > t.y) - (b.y < t.y);
        }
    }
    return true;
}

void Plan::update_indoor_pasture(color_ostream & out)
{
    // a pen the player (or an earlier hand fix) already dug indoors counts
    if (indoor_pasture.empty())
    {
        for (auto bld : world->buildings.other[buildings_other_id::ACTIVITY_ZONE])
        {
            auto zone = virtual_cast<df::building_civzonest>(bld);
            if (!zone || zone->type != civzone_type::Pen)
                continue;
            auto des = Maps::getTileDesignation(df::coord((zone->x1 + zone->x2) / 2, (zone->y1 + zone->y2) / 2, zone->z));
            if (des && !des->bits.outside)
            {
                indoor_pasture = {zone->x1, zone->y1, zone->x2, zone->y2, zone->z, zone->id};
                indoor_pasture_mask.clear();
                ai.debug(out, stl_sprintf("[PASTURE] adopted the existing indoor pasture zone %d", zone->id));
                return;
            }
        }
    }

    if (indoor_pasture.empty())
    {
        if (!fort_entrance)
            return;
        // only once the caverns are open
        if (!ai.find_room(room_type::outpost, [](room *r) -> bool { return r->outpost_type == outpost_type::cavern && r->status != room_status::plan; }))
            return;
        // a 225-tile dig is a big mining job: food first
        if (!food_secure())
            return;

        static int32_t last_try = -1;
        if (last_try != -1 && *cur_year_tick >= last_try && *cur_year_tick - last_try < 12000)
            return; // about every ten days
        last_try = *cur_year_tick;

        // Cave grass only grows on soil, and soil underground is often a thin,
        // ragged layer, so the pasture is whatever connected patch of soil is
        // there (up to 225 tiles, at least 60), not a rectangle. Every tile must
        // be soil with solid wall all round, so digging opens nothing to the
        // sky, water or df-ai's planned rooms (kept 2 tiles away).
        const int16_t R = 45;
        const int16_t W = 2 * R + 1;
        df::coord ent = fort_entrance->min;
        df::coord ref = fort_entrance->max;
        df::coord org(ent.x - R, ent.y - R, 0);
        for (int16_t z = ent.z - 1; z >= ent.z - 10 && z >= 0; z--)
        {
            std::vector<uint8_t> good(size_t(W) * W, 0);
            std::vector<uint8_t> reserved(size_t(W) * W, 0);
            // df-ai keeps its rooms' walls standing (it cancels digging there),
            // so the tunnel may only break into a corridor, never a room
            std::vector<uint8_t> roomring(size_t(W) * W, 0);
            for (auto r : rooms_and_corridors)
            {
                if (r->min.z > z || r->max.z < z)
                    continue;
                if (r->type != room_type::corridor)
                    for (int16_t x = std::max<int16_t>(r->min.x - 1, org.x); x <= std::min<int16_t>(r->max.x + 1, org.x + W - 1); x++)
                        for (int16_t y = std::max<int16_t>(r->min.y - 1, org.y); y <= std::min<int16_t>(r->max.y + 1, org.y + W - 1); y++)
                            roomring[size_t(y - org.y) * W + (x - org.x)] = 1;
                for (int16_t x = std::max<int16_t>(r->min.x - 2, org.x); x <= std::min<int16_t>(r->max.x + 2, org.x + W - 1); x++)
                    for (int16_t y = std::max<int16_t>(r->min.y - 2, org.y); y <= std::min<int16_t>(r->max.y + 2, org.y + W - 1); y++)
                        reserved[size_t(y - org.y) * W + (x - org.x)] = 1;
            }
            for (int16_t y = 1; y < W - 1; y++)
                for (int16_t x = 1; x < W - 1; x++)
                {
                    if (reserved[size_t(y) * W + x])
                        continue;
                    df::coord t(org.x + x, org.y + y, z);
                    if (!ip_wall(t, true))
                        continue;
                    // solid all round, and a solid roof over it and its edge:
                    // the roof is then one slab resting on undug ground.
                    // Machinegems' pastures were dug under a hillside with
                    // nothing checked above; lumps of the hill fell in (12
                    // cave-ins) and down the stair shaft, 9 dwarves crushed
                    bool shell = true;
                    for (int16_t dx = -1; dx <= 1 && shell; dx++)
                        for (int16_t dy = -1; dy <= 1 && shell; dy++)
                            shell = ip_wall(t + df::coord(dx, dy, 0), false) && ip_wall(t + df::coord(dx, dy, 1), false);
                    if (shell)
                        good[size_t(y) * W + x] = 1;
                }

            // keep it blocky: only tiles within one step of a full 3x3 of good
            // soil (no one-tile ribbons along the hillside)
            {
                std::vector<uint8_t> core(good.size(), 0), keep(good.size(), 0);
                for (int16_t y = 1; y < W - 1; y++)
                    for (int16_t x = 1; x < W - 1; x++)
                    {
                        bool all = true;
                        for (int16_t dx = -1; dx <= 1 && all; dx++)
                            for (int16_t dy = -1; dy <= 1 && all; dy++)
                                all = good[size_t(y + dy) * W + (x + dx)] != 0;
                        core[size_t(y) * W + x] = all;
                    }
                for (int16_t y = 1; y < W - 1; y++)
                    for (int16_t x = 1; x < W - 1; x++)
                        if (core[size_t(y) * W + x])
                            for (int16_t dx = -1; dx <= 1; dx++)
                                for (int16_t dy = -1; dy <= 1; dy++)
                                    keep[size_t(y + dy) * W + (x + dx)] = 1;
                good.swap(keep);
            }

            // components; prefer big ones near the fort
            std::vector<uint8_t> seen(size_t(W) * W, 0);
            struct cand { int32_t dist; df::coord seed, tun_a, tun_b; };
            std::vector<cand> cands;
            for (int16_t y = 1; y < W - 1; y++)
                for (int16_t x = 1; x < W - 1; x++)
                {
                    if (!good[size_t(y) * W + x] || seen[size_t(y) * W + x])
                        continue;
                    std::vector<std::pair<int16_t, int16_t>> comp{{x, y}}, stack{{x, y}};
                    seen[size_t(y) * W + x] = 1;
                    while (!stack.empty())
                    {
                        auto c = stack.back();
                        stack.pop_back();
                        static const int16_t D4[4][2] = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}};
                        for (auto & d : D4)
                        {
                            int16_t nx = c.first + d[0], ny = c.second + d[1];
                            if (nx < 1 || ny < 1 || nx >= W - 1 || ny >= W - 1)
                                continue;
                            size_t ni = size_t(ny) * W + nx;
                            if (good[ni] && !seen[ni])
                            {
                                seen[ni] = 1;
                                comp.push_back({nx, ny});
                                stack.push_back({nx, ny});
                            }
                        }
                    }
                    if (comp.size() < 60)
                        continue;
                    // a straight tunnel (up to 12 tiles of solid rock or soil) from an
                    // edge tile of the patch to a fort floor tile walkable from the entrance
                    bool found = false;
                    cand best{-1, df::coord(), df::coord(), df::coord()};
                    for (auto & c : comp)
                    {
                        static const int16_t D4[4][2] = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}};
                        for (auto & d : D4)
                        {
                            int16_t nx = c.first + d[0], ny = c.second + d[1];
                            if (good[size_t(ny) * W + nx])
                                continue; // not an edge in this direction
                            df::coord start(org.x + nx, org.y + ny, z), t = start;
                            for (int step = 0; step < 12; step++)
                            {
                                if (t.x < org.x || t.y < org.y || t.x >= org.x + W || t.y >= org.y + W ||
                                    roomring[size_t(t.y - org.y) * W + (t.x - org.x)] || ip_bad_tunnels.count(t))
                                    break;
                                if (ip_wall(t, false))
                                {
                                    // the tunnel must not run alongside open sky,
                                    // and needs solid ground over it
                                    bool exposed = !ip_wall(t + df::coord(0, 0, 1), false);
                                    for (auto & e : D4)
                                    {
                                        auto nd = Maps::getTileDesignation(t + df::coord(e[0], e[1], 0));
                                        exposed = exposed || !nd || nd->bits.outside || !ip_wall(t + df::coord(e[0], e[1], 1), false);
                                    }
                                    if (exposed)
                                        break;
                                    t = t + df::coord(d[0], d[1], 0);
                                    continue;
                                }
                                auto tt = Maps::getTileType(t);
                                auto des = Maps::getTileDesignation(t);
                                if (step > 0 && tt && des && !des->bits.outside && !des->bits.water_table)
                                {
                                    auto bs = ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt));
                                    if ((bs == tiletype_shape_basic::Floor || bs == tiletype_shape_basic::Stair) && Maps::canWalkBetween(t, ref))
                                    {
                                        int32_t dist = std::abs(t.x - ent.x) + std::abs(t.y - ent.y) + 3 * (ent.z - z) + step * 2;
                                        if (!found || dist < best.dist)
                                        {
                                            best = cand{dist, df::coord(org.x + c.first, org.y + c.second, z), start, t - df::coord(d[0], d[1], 0)};
                                            found = true;
                                        }
                                    }
                                }
                                break;
                            }
                        }
                    }
                    if (found)
                    {
                        best.dist -= int32_t(std::min<size_t>(comp.size(), 225) / 2);
                        cands.push_back(best);
                    }
                }
            if (cands.empty())
                continue;
            std::sort(cands.begin(), cands.end(), [](const cand & a, const cand & b) { return a.dist < b.dist; });
            auto & c = cands.front();

            // grow the pasture from the tunnel mouth, up to 225 tiles (nearest first)
            std::vector<std::pair<int16_t, int16_t>> tiles;
            std::vector<uint8_t> take(size_t(W) * W, 0);
            std::vector<std::pair<int16_t, int16_t>> queue{{int16_t(c.seed.x - org.x), int16_t(c.seed.y - org.y)}};
            take[size_t(queue[0].second) * W + queue[0].first] = 1;
            for (size_t qi = 0; qi < queue.size() && tiles.size() < 225; qi++)
            {
                auto q = queue[qi];
                tiles.push_back(q);
                static const int16_t D4[4][2] = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}};
                for (auto & d : D4)
                {
                    int16_t nx = q.first + d[0], ny = q.second + d[1];
                    size_t ni = size_t(ny) * W + nx;
                    if (nx >= 1 && ny >= 1 && nx < W - 1 && ny < W - 1 && good[ni] && !take[ni])
                    {
                        take[ni] = 1;
                        queue.push_back({nx, ny});
                    }
                }
            }
            int16_t x1 = W, y1 = W, x2 = -1, y2 = -1;
            for (auto & t : tiles)
            {
                x1 = std::min(x1, t.first); x2 = std::max(x2, t.first);
                y1 = std::min(y1, t.second); y2 = std::max(y2, t.second);
            }
            indoor_pasture = {org.x + x1, org.y + y1, org.x + x2, org.y + y2, z, -1, c.tun_a.x, c.tun_a.y, c.tun_b.x, c.tun_b.y};
            indoor_pasture_mask.assign(size_t(x2 - x1 + 1) * (y2 - y1 + 1), '0');
            for (auto & t : tiles)
            {
                indoor_pasture_mask[size_t(t.second - y1) * (x2 - x1 + 1) + (t.first - x1)] = '1';
                AI::dig_tile(df::coord(org.x + t.first, org.y + t.second, z), tile_dig_designation::Default);
            }
            for (df::coord t = c.tun_a;; )
            {
                AI::dig_tile(t, tile_dig_designation::Default);
                if (t == c.tun_b)
                    break;
                t.x += (c.tun_b.x > t.x) - (c.tun_b.x < t.x);
                t.y += (c.tun_b.y > t.y) - (c.tun_b.y < t.y);
            }
            ai.debug(out, stl_sprintf("[PASTURE] caverns are open: digging a %d-tile indoor pasture in the soil at (%d, %d, %d)-(%d, %d), tunnel from (%d, %d)",
                int(tiles.size()), indoor_pasture[0], indoor_pasture[1], z, indoor_pasture[2], indoor_pasture[3], c.tun_b.x, c.tun_b.y));
            return;
        }
        ai.debug(out, "[PASTURE] no underground soil patch for an indoor pasture near the entrance yet");
        return;
    }

    if (indoor_pasture[5] != -1)
    {
        indoor_pasture_zone();
        return;
    }

    // dug yet? re-designate anything still solid (a reload can drop designations)
    auto ip = indoor_pasture;
    auto & mask = indoor_pasture_mask;
    bool any_mask = mask.find('1') != std::string::npos;
    int solid = 0;
    for (int16_t x = ip[0]; x <= ip[2]; x++)
        for (int16_t y = ip[1]; y <= ip[3]; y++)
        {
            if (any_mask && !ip_mask_at(ip, mask, x, y))
                continue;
            df::coord t(x, y, ip[4]);
            auto tt = Maps::getTileType(t);
            if (tt && ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) == tiletype_shape_basic::Wall)
            {
                solid++;
                auto des = Maps::getTileDesignation(t);
                if (des && des->bits.dig == tile_dig_designation::No)
                    AI::dig_tile(t, tile_dig_designation::Default);
            }
        }
    // and the access tunnel
    if (ip.size() == 10)
    {
        df::coord a(ip[6], ip[7], ip[4]), b(ip[8], ip[9], ip[4]);
        for (df::coord t = a;; )
        {
            auto tt = Maps::getTileType(t);
            if (tt && ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) == tiletype_shape_basic::Wall)
            {
                solid++;
                auto des = Maps::getTileDesignation(t);
                if (des && des->bits.dig == tile_dig_designation::No)
                    AI::dig_tile(t, tile_dig_designation::Default);
            }
            if (t == b)
                break;
            t.x += (b.x > t.x) - (b.x < t.x);
            t.y += (b.y > t.y) - (b.y < t.y);
        }
    }
    // stalled (nobody can reach it, or df-ai keeps cancelling the tunnel)?
    // after ~3 days with no progress, undo it and pick another spot
    static int32_t last_solid = -1, stall_since = -1;
    if (solid && solid != last_solid)
    {
        last_solid = solid;
        stall_since = *cur_year_tick;
    }
    else if (solid && stall_since != -1 && *cur_year_tick < stall_since)
    {
        stall_since = *cur_year_tick; // new year
    }
    else if (solid && stall_since != -1 && *cur_year_tick - stall_since > 3600 && ip_dig_unreachable(ip, fort_group()))
    {
        // a slow dig is not a stuck one: with few miners a 225-tile pasture
        // takes weeks, and dropping it every 3 days left Machinegems with
        // eight half-dug pastures. Only a dig no miner can get to is undone.
        // (the tunnel mouth b is the fort side: reachable means workable)
        for (int16_t x = ip[0]; x <= ip[2]; x++)
            for (int16_t y = ip[1]; y <= ip[3]; y++)
                if (!any_mask || ip_mask_at(ip, mask, x, y))
                    if (auto des = Maps::getTileDesignation(df::coord(x, y, ip[4])))
                        des->bits.dig = tile_dig_designation::No;
        if (ip.size() == 10)
        {
            df::coord a(ip[6], ip[7], ip[4]), b(ip[8], ip[9], ip[4]);
            for (df::coord t = a;; )
            {
                if (auto des = Maps::getTileDesignation(t))
                    des->bits.dig = tile_dig_designation::No;
                ip_bad_tunnels.insert(t);
                if (t == b)
                    break;
                t.x += (b.x > t.x) - (b.x < t.x);
                t.y += (b.y > t.y) - (b.y < t.y);
            }
        }
        ai.debug(out, stl_sprintf("[PASTURE] no miner can reach the indoor pasture dig at (%d, %d, %d); choosing another spot", ip[0], ip[1], ip[4]));
        indoor_pasture.clear();
        indoor_pasture_mask.clear();
        last_solid = stall_since = -1;
        return;
    }
    if (solid)
        return;

    df::coord mn(ip[0], ip[1], ip[4]), mx(ip[2], ip[3], ip[4]);
    std::function<bool(df::coord)> include = nullptr;
    if (any_mask)
        include = [ip, mask](df::coord t) -> bool { return ip_mask_at(ip, mask, t.x, t.y); };
    if (auto zone = create_zone(out, civzone_type::Pen, mn, mx, include))
    {
        indoor_pasture[5] = zone->id;
        ai.debug(out, stl_sprintf("[PASTURE] indoor pasture dug; pen zone %d is open for the herd", zone->id));
    }
}

// ---------------------------------------------------------------------------
// The owner's archery range (Salvesneaked, z148 over z147), built for any
// fort once it has a barracks. Local frame: u across (0..AR_W-1), v along
// (0..AR_L-1); v=0 is the target ledge, v=1 the channel, v>=2 the shooting
// floor. The level below has a recovery corridor under the channel (v=1)
// reached by a stair at (0,2): bolts that miss or bounce off a target fall
// into the channel and are picked up there, so the range eats far less ammo,
// and the channel keeps everyone off the target ledge. Targets are built
// before the channel is opened (nobody could reach the ledge after).
// Every squad trains here (Train only), the way all five of the owner's
// squads used his one range.

static const int16_t AR_W = 10, AR_L = 14, AR_TARGETS_FROM = 1, AR_TARGETS_TO = AR_W - 2;
static std::set<df::coord> ar_bad_origins;

static df::coord ar_at(int32_t x0, int32_t y0, int32_t z, int32_t dir, int16_t u, int16_t v, int16_t dz = 0)
{
    switch (dir)
    {
    case 0: return df::coord(x0 + u, y0 + v, z + dz);   // targets north
    case 1: return df::coord(x0 + u, y0 - v, z + dz);   // targets south
    case 2: return df::coord(x0 + v, y0 + u, z + dz);   // targets west
    default: return df::coord(x0 - v, y0 + u, z + dz);  // targets east
    }
}

// rock, soil or ore wall, indoors, dry
static bool ar_wall(df::coord t)
{
    auto tt = Maps::getTileType(t);
    auto des = Maps::getTileDesignation(t);
    if (!tt || !des || des->bits.outside || des->bits.water_table || des->bits.flow_size)
        return false;
    auto m = ENUM_ATTR(tiletype, material, *tt);
    if (ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) != tiletype_shape_basic::Wall)
        return false;
    return m == tiletype_material::SOIL || m == tiletype_material::STONE || m == tiletype_material::MINERAL;
}

// untouched: a wall nobody has marked for digging (a dig already designated
// next to the range would merge it into someone else's room: the first
// stream test sat flush against a df-ai dig)
static bool ar_virgin(df::coord t)
{
    if (!ar_wall(t))
        return false;
    auto des = Maps::getTileDesignation(t);
    return des && des->bits.dig == tile_dig_designation::No;
}

static bool ar_open(df::coord t)
{
    auto tt = Maps::getTileType(t);
    if (!tt)
        return false;
    auto bs = ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt));
    return bs != tiletype_shape_basic::Wall;
}

struct ar_dig { df::coord t; df::tile_dig_designation d; };

static std::vector<ar_dig> ar_digs(const std::vector<int32_t> & a)
{
    std::vector<ar_dig> r;
    for (int16_t u = 0; u < AR_W; u++)
        for (int16_t v = 0; v < AR_L; v++)
            r.push_back({ar_at(a[0], a[1], a[2], a[3], u, v), (u == 0 && v == 2) ? tile_dig_designation::DownStair : tile_dig_designation::Default});
    for (int16_t u = 0; u < AR_W; u++)
        r.push_back({ar_at(a[0], a[1], a[2], a[3], u, 1, -1), tile_dig_designation::Default});
    r.push_back({ar_at(a[0], a[1], a[2], a[3], 0, 2, -1), tile_dig_designation::UpStair});
    df::coord ta(a[6], a[7], a[2]), tb(a[8], a[9], a[2]);
    for (df::coord t = ta;; )
    {
        r.push_back({t, tile_dig_designation::Default});
        if (t == tb)
            break;
        t.x += (tb.x > t.x) - (tb.x < t.x);
        t.y += (tb.y > t.y) - (tb.y < t.y);
    }
    return r;
}

df::building_civzonest *Plan::main_range()
{
    if (archery_range.size() < 10 || archery_range[4] < 4)
        return nullptr;
    auto z = virtual_cast<df::building_civzonest>(df::building::find(archery_range[5]));
    if (!z || z->type != civzone_type::ArcheryRange)
    {
        archery_range[4] = 3; // zone gone: paint it again
        archery_range[5] = -1;
        return nullptr;
    }
    return z;
}

// A straight tunnel (up to 12 tiles) from the range room's back or side wall
// to a fort floor tile in the fort's walk group. Never onto an underground
// pit shaft or its access stair: try_digpitshaft seals that stair on
// purpose, which cut Sculpturebells' range (tunnel to the pit stair at
// 25,62) off from the fort for 23 game years with every squad assigned to
// it. built: the room is already dug (repair), so only doors whose inside
// tile is free to walk count. tun = start x, y, last x, y; cost adds the
// room's distance to home.
bool Plan::ar_find_tunnel(df::coord home, int32_t ox, int32_t oy, int16_t z, int32_t dir, uint32_t group, bool built, int32_t & cost, std::vector<int32_t> & tun)
{
    auto reserved = [this](df::coord t, int16_t ring) -> bool
    {
        for (auto r : rooms_and_corridors)
        {
            if (r->type == room_type::corridor)
                continue;
            if (t.z >= r->min.z && t.z <= r->max.z && t.x >= r->min.x - ring && t.x <= r->max.x + ring && t.y >= r->min.y - ring && t.y <= r->max.y + ring)
                return true;
        }
        return false;
    };
    auto near_pit = [this](df::coord t) -> bool
    {
        for (auto r : rooms_and_corridors)
        {
            if (r->type != room_type::corridor || r->corridor_type != corridor_type::pitshaft)
                continue;
            if (t.z >= r->min.z && t.z <= r->max.z + 1 && t.x >= r->min.x - 1 && t.x <= r->max.x + 1 && t.y >= r->min.y - 1 && t.y <= r->max.y + 1)
                return true;
        }
        return false;
    };
    struct door { int16_t u, v, du, dv; };
    static const door doors[] = {
        {AR_W / 2, AR_L, 0, 1}, {1, AR_L, 0, 1}, {AR_W - 2, AR_L, 0, 1},
        {-1, AR_L - 1, -1, 0}, {AR_W, AR_L - 1, 1, 0}, {-1, AR_L - 4, -1, 0}, {AR_W, AR_L - 4, 1, 0},
    };
    bool found = false;
    for (auto & d : doors)
    {
        if (built)
        {
            // the room tile just inside this door must be walkable floor
            df::coord in = ar_at(ox, oy, z, dir, d.u - d.du, d.v - d.dv);
            auto occ = Maps::getTileOccupancy(in);
            auto itt = Maps::getTileType(in);
            if (!occ || !itt || ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *itt)) != tiletype_shape_basic::Floor)
                continue;
            auto bo = occ->bits.building;
            if (bo != tile_building_occ::None && bo != tile_building_occ::Passable && bo != tile_building_occ::Floored)
                continue;
        }
        df::coord start = ar_at(ox, oy, z, dir, d.u, d.v);
        for (int16_t step = 0; step < 12; step++)
        {
            df::coord t = ar_at(ox, oy, z, dir, d.u + d.du * step, d.v + d.dv * step);
            if (ar_wall(t))
            {
                // df-ai cancels digs in its rooms' walls
                if (reserved(t, 1) || !ar_virgin(t))
                    break;
                continue;
            }
            if (reserved(t, 0))
                break; // breaks into a room, not a corridor
            auto tt = Maps::getTileType(t);
            auto des = Maps::getTileDesignation(t);
            if (step == 0 || !tt || !des || des->bits.outside || near_pit(t))
                break;
            auto bs = ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt));
            if ((bs == tiletype_shape_basic::Floor || bs == tiletype_shape_basic::Stair) && (!group || Maps::getWalkableGroup(t) == group))
            {
                df::coord mid = ar_at(ox, oy, z, dir, AR_W / 2, AR_L / 2);
                int32_t c = std::abs(mid.x - home.x) + std::abs(mid.y - home.y) + 6 * std::abs(z - home.z) + 2 * step;
                if (c < cost)
                {
                    df::coord last = ar_at(ox, oy, z, dir, d.u + d.du * (step - 1), d.v + d.dv * (step - 1));
                    cost = c;
                    tun = {start.x, start.y, last.x, last.y};
                    found = true;
                }
            }
            break;
        }
    }
    return found;
}

// A dug range whose shooting floor is no longer in the fort's walk group
// (its tunnel ran onto a stair or corridor that was sealed later) gets a new
// tunnel, checked once a game day; the marks are re-made until it is open.
void Plan::repair_range_tunnel(color_ostream & out)
{
    auto & a = archery_range;
    if (a.size() < 11 || a[4] < 1)
        return;
    static int32_t last = -1;
    if (last != -1 && *cur_year_tick >= last && *cur_year_tick - last < 1200)
        return;
    last = *cur_year_tick;
    uint32_t group = fort_group();
    df::coord mid = ar_at(a[0], a[1], a[2], a[3], AR_W / 2, AR_L / 2);
    uint32_t g = Maps::getWalkableGroup(mid);
    if (!group || !g || g == group)
        return;
    // the current tunnel, if it was a repair still being dug: re-mark it
    df::coord ta(a[6], a[7], a[2]), tb(a[8], a[9], a[2]);
    int marked = 0;
    bool open = true;
    for (df::coord t = ta;; )
    {
        if (ar_wall(t))
        {
            open = false;
            auto des = Maps::getTileDesignation(t);
            if (des && des->bits.dig == tile_dig_designation::Default)
                marked++;
        }
        if (t == tb)
            break;
        t.x += (tb.x > t.x) - (tb.x < t.x);
        t.y += (tb.y > t.y) - (tb.y < t.y);
    }
    if (!open && marked)
        return; // the new tunnel is still being dug
    int32_t cost = INT32_MAX;
    std::vector<int32_t> tun;
    if (!ar_find_tunnel(mid, a[0], a[1], int16_t(a[2]), a[3], group, true, cost, tun))
    {
        ai.debug(out, stl_sprintf("[MILITARY] archery range at (%d, %d, %d) is cut off from the fort (walk group %u, fort %u) and no straight tunnel of up to 12 tiles reaches a fort floor", a[0], a[1], a[2], g, group));
        return;
    }
    a[6] = tun[0];
    a[7] = tun[1];
    a[8] = tun[2];
    a[9] = tun[3];
    df::coord na(a[6], a[7], a[2]), nb(a[8], a[9], a[2]);
    for (df::coord t = na;; )
    {
        if (ar_wall(t))
            AI::dig_tile(t, tile_dig_designation::Default);
        if (t == nb)
            break;
        t.x += (nb.x > t.x) - (nb.x < t.x);
        t.y += (nb.y > t.y) - (nb.y < t.y);
    }
    ai.debug(out, stl_sprintf("[MILITARY] archery range at (%d, %d, %d) is cut off from the fort (walk group %u, fort %u): digging a new tunnel (%d, %d)-(%d, %d)", a[0], a[1], a[2], g, group, a[6], a[7], a[8], a[9]));
}

void Plan::update_archery_range(color_ostream & out, bool dry, std::ostream *why)
{
    auto say = [&](const std::string & s)
    {
        if (why)
            *why << s;
    };
    if (archery_range.empty() || dry)
    {
        auto mb = main_barracks();
        if (!mb)
        {
            say("no barracks yet");
            return;
        }
        // the player's own range counts when it is a real one (4+ targets)
        for (auto b : world->buildings.other[buildings_other_id::ACTIVITY_ZONE])
        {
            auto z = virtual_cast<df::building_civzonest>(b);
            if (!z || z->type != civzone_type::ArcheryRange || !z->spec_sub_flag.bits.active)
                continue;
            int targets = 0;
            for (auto t : world->buildings.other[buildings_other_id::ARCHERY_TARGET])
                if (t->z == z->z && Buildings::containsTile(z, df::coord(t->centerx, t->centery, t->z)))
                    targets++;
            if (targets >= 4)
            {
                if (!dry)
                {
                    archery_range = {z->x1, z->y1, z->z, 0, 4, z->id, z->x1, z->y1, z->x1, z->y1, -1};
                    ai.debug(out, stl_sprintf("[MILITARY] adopted archery range zone %d (%d targets) as the one range for every squad", z->id, targets));
                }
                say(stl_sprintf("zone %d already has %d targets: adopted", z->id, targets));
                return;
            }
        }
        if (!dry)
        {
            static int32_t last_try = -1;
            if (last_try != -1 && *cur_year_tick >= last_try && *cur_year_tick - last_try < 12000)
                return; // about every ten days
            last_try = *cur_year_tick;
        }

        df::coord home(mb->centerx, mb->centery, mb->z);
        uint32_t group = fort_group();
        // planned (maybe not yet dug) df-ai rooms keep 2 tiles clear; a
        // tunnel may break into a corridor but never into a room
        auto reserved = [this](df::coord t, int16_t ring, bool corridors) -> bool
        {
            for (auto r : rooms_and_corridors)
            {
                if (!corridors && r->type == room_type::corridor)
                    continue;
                if (t.z >= r->min.z && t.z <= r->max.z && t.x >= r->min.x - ring && t.x <= r->max.x + ring && t.y >= r->min.y - ring && t.y <= r->max.y + ring)
                    return true;
            }
            return false;
        };
        const int16_t R = 40;
        int32_t best_cost = INT32_MAX;
        std::vector<int32_t> best;
        for (int16_t z = home.z; z >= home.z - 3 && z > 1; z--)
            for (int dir = 0; dir < 4; dir++)
                for (int16_t ox = home.x - R; ox <= home.x + R; ox++)
                    for (int16_t oy = home.y - R; oy <= home.y + R; oy++)
                    {
                        if (ar_bad_origins.count(df::coord(ox, oy, z)))
                            continue;
                        // cheap rejects first: the four corners and the middle
                        if (!ar_virgin(ar_at(ox, oy, z, dir, 0, 0)) || !ar_virgin(ar_at(ox, oy, z, dir, AR_W - 1, AR_L - 1)) ||
                            !ar_virgin(ar_at(ox, oy, z, dir, AR_W / 2, AR_L / 2)) || !ar_virgin(ar_at(ox, oy, z, dir, AR_W - 1, 0)) ||
                            !ar_virgin(ar_at(ox, oy, z, dir, 0, AR_L - 1)))
                            continue;
                        bool ok = true;
                        // the room and its wall ring; solid rock over it
                        for (int16_t u = -1; ok && u <= AR_W; u++)
                            for (int16_t v = -1; ok && v <= AR_L; v++)
                            {
                                df::coord t = ar_at(ox, oy, z, dir, u, v);
                                ok = ar_virgin(t) && ar_wall(t + df::coord(0, 0, 1)) && !reserved(t, 2, true);
                            }
                        // the recovery level: the corridor, the stair and their ring
                        for (int16_t u = -1; ok && u <= AR_W; u++)
                            for (int16_t v = 0; ok && v <= 3; v++)
                            {
                                df::coord t = ar_at(ox, oy, z, dir, u, v, -1);
                                ok = ar_virgin(t) && !reserved(t, 2, true);
                            }
                        if (!ok)
                            continue;
                        // a straight tunnel (up to 12 tiles) from the back or a
                        // side wall to a fort floor tile walkable from home
                        int32_t cost = INT32_MAX;
                        std::vector<int32_t> tun;
                        if (ar_find_tunnel(home, ox, oy, z, dir, group, false, cost, tun) && cost < best_cost)
                        {
                            best_cost = cost;
                            best = {ox, oy, z, dir, 0, -1, tun[0], tun[1], tun[2], tun[3]};
                        }
                    }
        if (best.empty())
        {
            say(stl_sprintf("no %dx%d block of solid rock (with the level below) and a short tunnel to the fort within %d tiles of barracks zone %d", AR_W, AR_L, R, mb->id));
            if (!dry)
                ai.debug(out, "[MILITARY] archery range: no spot yet (" + std::string(why ? "" : "") + "solid rock for a 10x14 range over a recovery corridor, near the barracks)");
            return;
        }
        static const char *dirs[] = {"north", "south", "west", "east"};
        std::string desc = stl_sprintf("a %dx%d two-level archery range at (%d, %d, %d), targets to the %s, recovery corridor on z%d, tunnel (%d, %d)-(%d, %d), cost %d",
            AR_W, AR_L, best[0], best[1], best[2], dirs[best[3]], best[2] - 1, best[6], best[7], best[8], best[9], best_cost);
        say(desc);
        if (dry)
            return;
        archery_range = best;
        archery_range.push_back(-1); // [10]: the barracks zone over the range
        for (auto & d : ar_digs(archery_range))
            if (ar_wall(d.t))
                AI::dig_tile(d.t, d.d);
        ai.debug(out, "[MILITARY] digging " + desc);
        return;
    }

    auto & a = archery_range;
    if (a.size() < 10)
    {
        a.clear();
        return;
    }
    if (a.size() == 10)
        a.push_back(-1); // [10]: the barracks zone over the range
    int32_t stage = a[4];
    if (stage == 0)
    {
        int solid = 0;
        for (auto & d : ar_digs(a))
        {
            if (!ar_open(d.t))
            {
                solid++;
                auto des = Maps::getTileDesignation(d.t);
                if (des && des->bits.dig == tile_dig_designation::No)
                    AI::dig_tile(d.t, d.d);
            }
        }
        static int32_t last_solid = -1, stall_since = -1;
        if (solid && solid != last_solid)
        {
            last_solid = solid;
            stall_since = *cur_year_tick;
        }
        else if (solid && stall_since != -1 && *cur_year_tick < stall_since)
        {
            stall_since = *cur_year_tick;
        }
        else if (solid && stall_since != -1 && *cur_year_tick - stall_since > 1200 * 28 * 2)
        {
            // two months without a single tile dug: give the spot up
            for (auto & d : ar_digs(a))
                if (auto des = Maps::getTileDesignation(d.t))
                    if (!ar_open(d.t))
                        des->bits.dig = tile_dig_designation::No;
            ar_bad_origins.insert(df::coord(a[0], a[1], a[2]));
            ai.debug(out, stl_sprintf("[MILITARY] archery range dig at (%d, %d, %d) made no progress in two months: choosing another spot", a[0], a[1], a[2]));
            a.clear();
            last_solid = stall_since = -1;
            return;
        }
        if (solid)
            return;
        a[4] = stage = 1;
        ai.debug(out, stl_sprintf("[MILITARY] archery range at (%d, %d, %d) dug: building the targets", a[0], a[1], a[2]));
    }
    repair_range_tunnel(out);
    if (stage == 1)
    {
        int done = 0;
        for (int16_t u = AR_TARGETS_FROM; u <= AR_TARGETS_TO; u++)
        {
            df::coord t = ar_at(a[0], a[1], a[2], a[3], u, 0);
            auto b = Buildings::findAtTile(t);
            if (b && b->getType() == building_type::ArcheryTarget)
            {
                if (b->getBuildStage() >= b->getMaxBuildStage())
                    done++;
                continue;
            }
            if (b)
                continue; // something else is there
            place_archery_target(t);
        }
        if (done < AR_TARGETS_TO - AR_TARGETS_FROM + 1)
            return;
        a[4] = stage = 2;
        ai.debug(out, stl_sprintf("[MILITARY] archery range at (%d, %d, %d): %d targets up, opening the channel in front of them", a[0], a[1], a[2], done));
    }
    if (stage == 2)
    {
        int left = 0;
        for (int16_t u = 0; u < AR_W; u++)
        {
            df::coord t = ar_at(a[0], a[1], a[2], a[3], u, 1);
            auto tt = Maps::getTileType(t);
            if (!tt)
                continue;
            auto bs = ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt));
            if (bs == tiletype_shape_basic::Open || bs == tiletype_shape_basic::Ramp)
                continue;
            left++;
            auto des = Maps::getTileDesignation(t);
            if (des && des->bits.dig == tile_dig_designation::No)
                AI::dig_tile(t, tile_dig_designation::Channel);
        }
        if (left)
            return;
        a[4] = stage = 3;
    }
    if (stage == 3)
    {
        df::coord c1 = ar_at(a[0], a[1], a[2], a[3], 0, 0), c2 = ar_at(a[0], a[1], a[2], a[3], AR_W - 1, AR_L - 1);
        df::coord mn(std::min(c1.x, c2.x), std::min(c1.y, c2.y), a[2]), mx(std::max(c1.x, c2.x), std::max(c1.y, c2.y), a[2]);
        auto zone = create_zone(out, civzone_type::ArcheryRange, mn, mx);
        if (!zone)
            return;
        // archers stand at the far end and shoot toward the target ledge
        static const int8_t DX[4] = {0, 0, -1, 1}, DY[4] = {-1, 1, 0, 0};
        zone->zone_settings.archery.dir_x = DX[a[3]];
        zone->zone_settings.archery.dir_y = DY[a[3]];
        a[5] = zone->id;
        a[4] = 4;
        ai.debug(out, stl_sprintf("[MILITARY] archery range zone %d ready: %d targets, bolts drop to the recovery corridor on z%d", zone->id, AR_TARGETS_TO - AR_TARGETS_FROM + 1, a[2] - 1));
    }
    if (main_range())
        furnish_range_barracks(out);
}

// Owner's barracks (Salvesneaked, region18): the barracks zone lies over the
// range itself, "so the soldiers comingle": one room does both. Cabinets
// down one side wall, armor stands and weapon racks along the back wall
// (opposite the targets), no beds (soldiers sleep in their own rooms).
// The squads move here by themselves: main_barracks() prefers this zone,
// and one_shared_barracks gives every squad all four uses in it.
// (Only for a range df-ai dug: an adopted player range is left as it is.)
void Plan::furnish_range_barracks(color_ostream & out)
{
    auto & a = archery_range;
    if (a.size() < 11 || a[4] < 4 || (a[6] == a[0] && a[7] == a[1] && a[8] == a[0] && a[9] == a[1]))
        return;
    df::coord c1 = ar_at(a[0], a[1], a[2], a[3], 0, 0), c2 = ar_at(a[0], a[1], a[2], a[3], AR_W - 1, AR_L - 1);
    df::coord mn(std::min(c1.x, c2.x), std::min(c1.y, c2.y), a[2]), mx(std::max(c1.x, c2.x), std::max(c1.y, c2.y), a[2]);
    auto bz = virtual_cast<df::building_civzonest>(df::building::find(a[10]));
    if (!bz || bz->type != civzone_type::Barracks)
    {
        auto zone = create_zone(out, civzone_type::Barracks, mn, mx);
        if (!zone)
            return;
        a[10] = zone->id;
        ai.debug(out, stl_sprintf("[MILITARY] barracks zone %d painted over the archery range (owner's design: one room for training, gear and the range)", zone->id));
        return;
    }
    // the doorway: keep the tiles next to the tunnel's mouth clear
    df::coord door(a[6], a[7], a[2]);
    struct spot { int16_t u, v; df::building_type t; df::items_other_id i; };
    std::vector<spot> spots;
    for (int16_t u = 0; u < AR_W; u++)
        spots.push_back({u, int16_t(AR_L - 1), u < AR_W / 2 ? building_type::Armorstand : building_type::Weaponrack,
            u < AR_W / 2 ? items_other_id::ARMORSTAND : items_other_id::WEAPONRACK});
    for (int16_t v = 4; v <= 8; v++)
        spots.push_back({0, v, building_type::Cabinet, items_other_id::CABINET});
    static int32_t last = -1;
    if (last != -1 && *cur_year_tick >= last && *cur_year_tick - last < 1200)
        return; // a try a day
    last = *cur_year_tick;
    int placed = 0, have = 0;
    for (auto & s : spots)
    {
        df::coord t = ar_at(a[0], a[1], a[2], a[3], s.u, s.v);
        if (std::abs(t.x - door.x) <= 1 && std::abs(t.y - door.y) <= 1)
            continue;
        auto tt = Maps::getTileType(t);
        if (!tt || ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) != tiletype_shape_basic::Floor)
            continue;
        if (auto b = Buildings::findAtTile(t))
        {
            if (b->getType() != building_type::Civzone)
            {
                have++;
                continue;
            }
        }
        auto occ = Maps::getTileOccupancy(t);
        if (occ && occ->bits.building != tile_building_occ::None)
            continue;
        if (place_furniture_item(t, s.t, s.i))
            placed++;
    }
    if (placed)
        ai.debug(out, stl_sprintf("[MILITARY] range barracks zone %d: placing %d racks/stands/cabinets (%d already there)", bz->id, placed, have));
}
