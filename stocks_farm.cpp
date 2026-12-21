#include "ai.h"
#include "stocks.h"

#include "modules/Items.h"
#include "modules/Maps.h"

#include "df/building_farmplotst.h"
#include "df/building.h"
#include "df/buildingitemst.h"
#include "df/item.h"
#include "df/item_seedsst.h"
#include "df/job.h"
#include "df/plant.h"
#include "df/tile_designation.h"
#include "df/world.h"

REQUIRE_GLOBAL(cur_season);
REQUIRE_GLOBAL(world);

// Farm tiles of this plot that still need a seed of crop `pid` in that
// season: the whole plot, minus the seeds OF THAT CROP already planted in it
// for the season under way. A tile still growing last season's crop (another
// plant) needs a seed of the new crop as soon as it is harvested: counting
// it as covered let a fully planted plot take a crop with 0 seeds in stock
// (Chantedink 247: 8 dimple cup plots, 16 tiles of older crops, 0 dimple
// spawn; a holiday over the season turn kept the old crops unharvested and
// ~40 "Plant seeds: Needs pig tail seeds" cancels came at its end, twice).
int32_t Stocks::farm_seed_need_of(df::building_farmplotst *bld, uint8_t season, int32_t pid)
{
    int32_t area = (bld->x2 - bld->x1 + 1) * (bld->y2 - bld->y1 + 1);
    if (season != uint8_t(*cur_season))
        return area;
    int32_t planted = 0;
    for (auto ci : bld->contained_items)
    {
        if (ci->item && ci->item->getType() == item_type::SEEDS && (pid < 0 || ci->item->getMaterialIndex() == pid))
            planted++;
    }
    return std::max(0, area - planted);
}

// A seed a farmer can take for planting right now. Stricter than
// is_item_free: a seed in ANY job (is_item_free lets hauling jobs through)
// or inside a bag that is itself in a job is not plantable. DF's
// StoreItemInBag jobs hold their seeds and block the bag's contents (wiki
// Farming#Bugs, DF bug 9004); counting those let the farm planner give
// plots tiles no farmer could seed ("Plant seeds: Needs plump helmet
// spawn" bursts at each season start, Chantedink 198: 20 plump spawn sat
// in 25 idle StoreItemInBag jobs).
// Seeds left inside a workshop (a quern's or still's by-product lying in
// the shop, or a bag of them in a kitchen or dyer's) are only usable by
// that shop's own jobs: a farmer never fetches them, and with every food
// pile full no store job takes them out. Chantedink 264-09: 30 of 56
// "free" plump helmet spawn in one kitchen bag; 265-06: 36 of 41 unplanted
// sweet pod seeds loose in querns and a still, 0 PlantSeeds jobs for the
// 28 empty sweet pod tiles; 703 seeds in all held by shops. A workshop's
// contents are NOT flagged in_building (that flag is for building parts
// and planted seeds; run 225's bag check on it never fired): ask for the
// holder building, of the seed and of its bag.
static bool seed_in_shop(df::item *s)
{
    if (Items::getHolderBuilding(s))
        return true;
    if (s->flags.bits.in_inventory)
    {
        if (auto bag = Items::getContainer(s))
        {
            if (Items::getHolderBuilding(bag))
                return true;
        }
    }
    return false;
}

static bool seed_plantable(df::item *s)
{
    if (s->flags.bits.in_job)
        return false;
    // already planted: a seed in a farm plot is in_building with no holder
    // ref, so is_item_free's building check lets it through (Chantedink 206:
    // 8 planted plump spawn counted as free)
    if (s->flags.bits.in_building)
        return false;
    if (s->flags.bits.in_inventory)
    {
        if (auto bag = Items::getContainer(s))
        {
            if (bag->flags.bits.in_job || bag->flags.bits.forbid || bag->flags.bits.dump)
                return false;
        }
    }
    if (seed_in_shop(s))
        return false;
    return true;
}

void Stocks::count_seeds(color_ostream &)
{
    farmplots.clear();
    farm_seed_need.clear();
    ai.find_room(room_type::farmplot, [this](room *r) -> bool
    {
        df::building_farmplotst *bld = virtual_cast<df::building_farmplotst>(r->dfbuilding());
        if (!bld)
            return false;

        for (uint8_t season = 0; season < 4; season++)
        {
            farmplots[std::make_pair(season, bld->plant_id[season])]++;
            if (bld->plant_id[season] >= 0)
                farm_seed_need[std::make_pair(season, int32_t(bld->plant_id[season]))] += farm_seed_need_of(bld, season, bld->plant_id[season]);
        }

        return false; // search all farm plots
    });
    seeds.clear();
    seeds_held.clear();
    uint32_t fg = ai.plan.fort_group();
    for (auto i : world->items.other[items_other_id::SEEDS])
    {
        df::item_seedsst *s = virtual_cast<df::item_seedsst>(i);
        if (!s)
            continue;
        // seeds no farmer can walk to don't cover a plot
        if (fg && !s->flags.bits.in_building && Maps::getWalkableGroup(Items::getPosition(s)) != fg)
            continue;
        if (is_item_free(s) && seed_plantable(s))
        {
            seeds[s->mat_index] += s->stack_size;
        }
        else if (!s->flags.bits.forbid && !s->flags.bits.dump && !s->flags.bits.trader &&
            (s->flags.bits.in_job || s->flags.bits.in_inventory) &&
            !(s->flags.bits.in_inventory && seed_in_shop(s)))
        {
            // in a PlantSeeds job (its tile still counts as needing a seed)
            // or in a bag being hauled: 18-29 seeds swung in and out of
            // PlantSeeds jobs every few seconds at Chantedink 201, enough
            // to flip marginal plots to fallow and back
            seeds_held[s->mat_index] += s->stack_size;
        }
    }
    updating_seeds = false;
}

// A food crop is overstocked when its free plants pass 150 per citizen
// (at least 2000); it counts as wanted again below 3/4 of that, so the
// verdict doesn't flip as plants are eaten and brewed. Food plots other
// than the first stop taking an overstocked crop (the first keeps it, so
// some always grows). Chantedink 279, after the fort fell to 1 and grew
// back to 47: 17226 free plump helmets, 11416 meals, 4603 drinks, and
// 17-18 of 33 civilians on PlantSeeds jobs (56 posted) while every
// farmer's workshop job, the querns' milling and the kitchens sat
// unworked: replanting a crop the fort can't use took half the hands,
// and pig tail seeds (made only by processing) stayed at 2.
bool Stocks::crop_overstocked(color_ostream & out, int32_t pid)
{
    auto p = plants.find(pid);
    int64_t have = p == plants.end() ? 0 : int64_t(p->second);
    int64_t cap = std::max<int64_t>(2000, 150 * int64_t(ai.pop.citizen.size()));
    bool was = overstocked_crops.count(pid) != 0;
    bool now = was ? have >= cap * 3 / 4 : have > cap;
    if (now != was)
    {
        if (now)
            overstocked_crops.insert(pid);
        else
            overstocked_crops.erase(pid);
        ai.debug(out, stl_sprintf("[FARM] %s: %lld free plants vs %lld wanted: %s", world->raws.plants.all[pid]->id.c_str(), (long long)have, (long long)cap, now ? "only the first food plot keeps growing it" : "grown on every food plot again"));
    }
    return now;
}

void Stocks::farmplot(color_ostream & out, room *r, bool initial)
{
    df::building_farmplotst *bld = virtual_cast<df::building_farmplotst>(r->dfbuilding());
    if (!bld)
        return;

    bool subterranean = Maps::getTileDesignation(r->pos())->bits.subterranean;
    df::coord2d region(Maps::getTileBiomeRgn(r->pos()));
    df::biome_type biome = subterranean ? biome_type::SUBTERRANEAN_WATER : Maps::getBiomeType(region.x, region.y);
    df::plant_raw_flags plant_biome;
    if (!find_enum_item(&plant_biome, "BIOME_" + enum_item_key(biome)))
    {
        ai.debug(out, "[ERROR] stocks: could not find plant raw flag for biome: " + enum_item_key(biome));
        return;
    }

    std::vector<int32_t> may;
    for (int32_t i = 0; i < int32_t(world->raws.plants.all.size()); i++)
    {
        df::plant_raw *p = world->raws.plants.all[i];
        if (!p->flags.is_set(plant_biome))
            continue;
        if (p->flags.is_set(plant_raw_flags::TREE) || !p->flags.is_set(plant_raw_flags::SEED))
            continue;
        may.push_back(i);
    }

    // fertilize only with potash in stock: without it each tile posts a job
    // that's cancelled at once (Hammerfaiths had 177 of them clogging the
    // job list). Only switch it OFF here: dfai-fort-health owns switching
    // it on, plot by plot, as far as the free potash covers each plot's
    // missing units. Switching every plot on at 5 potash made 75 of 76
    // plots cancel "Needs potash" (ralph run 55).
    {
        auto pot = count_free.find(stock_item::potash);
        if (pot == count_free.end() || pot->second < 5)
            bld->farm_flags.bits.seasonal_fertilize = false;
    }

    bool isfirst = ai.find_room(room_type::farmplot, [&](room *other) -> bool { return r->farm_type == other->farm_type && r->outdoor == other->outdoor; }) == r;
    for (int8_t season = 0; season < 4; season++)
    {
        std::vector<int32_t> pids;
        bool skipped_overstock = false;
        // A cloth plot with no seed of anything it may grow as cloth this
        // season (thread crops; dye plants only while dye is short) grows
        // food instead of lying fallow, and goes back to cloth once a
        // thread seed turns up (trade, gathering). Sculpturebells 111
        // (temperate shrubland: hemp and rope reed, 0 seeds of either): 3
        // of its 5 built plots, 39 of 57 farm tiles, were cloth plots left
        // fallow for two years while 11 dwarves died of thirst, with 59
        // potato and 52 bilberry seeds in stock (ralph run 317).
        bool cloth_as_food = false;
        if (r->farm_type == farm_type::cloth)
        {
            bool dye_wanted = need_more(stock_item::dye);
            if (dye_wanted)
            {
                auto dp = count_free.find(stock_item::dye_plant);
                dye_wanted = dp == count_free.end() || dp->second < 20;
            }
            cloth_as_food = true;
            for (auto i : may)
            {
                df::plant_raw *p = world->raws.plants.all[i];
                if (!p->flags.is_set(df::plant_raw_flags(season)))
                    continue;
                if (!thread_plants.count(i) && !(dye_wanted && dye_plants.count(i)))
                    continue;
                auto sf = seeds.find(i);
                auto sh = seeds_held.find(i);
                if ((sf != seeds.end() && sf->second > 0) || (sh != seeds_held.end() && sh->second > 0))
                {
                    cloth_as_food = false;
                    break;
                }
            }
        }
        if (r->farm_type == farm_type::food || cloth_as_food)
        {
            for (auto i = may.begin(); i != may.end(); i++)
            {
                df::plant_raw *p = world->raws.plants.all[*i];

                // season numbers are also the 1st 4 flags
                if (!p->flags.is_set(df::plant_raw_flags(season)))
                {
                    continue;
                }

                MaterialInfo pm(p->material_defs.type[plant_material_def::basic_mat], p->material_defs.idx[plant_material_def::basic_mat]);
                if (isfirst && !cloth_as_food)
                {
                    if (pm.material->flags.is_set(material_flags::EDIBLE_RAW) && p->flags.is_set(plant_raw_flags::DRINK))
                    {
                        pids.push_back(*i);
                    }
                    continue;
                }
                if (!initial && crop_overstocked(out, *i))
                {
                    skipped_overstock = true;
                    continue;
                }
                if (pm.material->flags.is_set(material_flags::EDIBLE_RAW) || pm.material->flags.is_set(material_flags::EDIBLE_COOKED) || p->flags.is_set(plant_raw_flags::DRINK))
                {
                    pids.push_back(*i);
                    continue;
                }
                if (p->flags.is_set(plant_raw_flags::MILL))
                {
                    MaterialInfo mm(p->material_defs.type[plant_material_def::mill], p->material_defs.idx[plant_material_def::mill]);
                    if (mm.material->flags.is_set(material_flags::EDIBLE_RAW) || mm.material->flags.is_set(material_flags::EDIBLE_COOKED))
                    {
                        pids.push_back(*i);
                        continue;
                    }
                }
                for (size_t bi = 0; bi < pm.material->reaction_product.id.size(); bi++)
                {
                    if (*pm.material->reaction_product.id[bi] == "BAG_ITEM")
                    {
                        MaterialInfo bm(pm.material->reaction_product.material.mat_type[bi], pm.material->reaction_product.material.mat_index[bi]);
                        if (bm.material->flags.is_set(material_flags::EDIBLE_RAW) || bm.material->flags.is_set(material_flags::EDIBLE_COOKED))
                        {
                            pids.push_back(*i);
                            break;
                        }
                    }
                }
            }
        }
        else if (r->farm_type == farm_type::cloth)
        {
            if (isfirst)
            {
                for (auto i = may.begin(); i != may.end(); i++)
                {
                    df::plant_raw *p = world->raws.plants.all[*i];
                    if (p->flags.is_set(df::plant_raw_flags(season)) && thread_plants.count(*i))
                    {
                        pids.push_back(*i);
                    }
                }
            }
            // only grow dyes the first field if there is no cloth crop available
            // Dye plants (dimple cups) are neither food nor drink and only
            // make dye: grow them only while dye is short and few are on
            // hand to mill. Chantedink 250 had 34194 dye (need 10) and 23994
            // dimple cups in 761 food-pile containers, every food pile tile
            // full (1182 tiles), so butchers' fat had nowhere to go.
            bool grow_dye = need_more(stock_item::dye);
            if (grow_dye)
            {
                auto dp = count_free.find(stock_item::dye_plant);
                grow_dye = dp == count_free.end() || dp->second < 20;
            }
            if (pids.empty())
            {
                for (auto i = may.begin(); i != may.end(); i++)
                {
                    df::plant_raw *p = world->raws.plants.all[*i];
                    if (p->flags.is_set(df::plant_raw_flags(season)) && (thread_plants.count(*i) || (grow_dye && dye_plants.count(*i))))
                    {
                        pids.push_back(*i);
                    }
                }
            }
        }
        static std::set<std::pair<int32_t, uint8_t>> cloth_food_logged;
        if (cloth_as_food && !pids.empty() && cloth_food_logged.insert(std::make_pair(bld->id, uint8_t(season))).second)
        {
            ai.debug(out, stl_sprintf("[FARM] cloth farm plot %d grows food in season %d: no seeds of a thread or wanted dye crop", bld->id, season));
        }
        std::sort(pids.begin(), pids.end(), [this, season](int32_t a, int32_t b) -> bool
        {
            if (seeds.count(a) && !seeds.count(b))
                return true;
            if (!seeds.count(a) && seeds.count(b))
                return false;
            int32_t ascore = plants.count(a) ? int32_t(plants.at(a)) : 0;
            int32_t bscore = plants.count(b) ? int32_t(plants.at(b)) : 0;
            if (seeds.count(a))
            {
                ascore -= int32_t(seeds.at(a));
                bscore -= int32_t(seeds.at(b));
            }
            ascore += farmplots.count(std::make_pair(season, a)) ? 3 * 3 * 2 * int32_t(farmplots.at(std::make_pair(season, a))) : 0;
            bscore += farmplots.count(std::make_pair(season, b)) ? 3 * 3 * 2 * int32_t(farmplots.at(std::make_pair(season, b))) : 0;
            return ascore < bscore;
        });

        if (pids.empty())
        {
            std::ostringstream str;
            str << r->farm_type;
            if (!isfirst && !skipped_overstock && r->farm_type != farm_type::cloth && complained_about_no_plants.insert(std::make_tuple(r->farm_type, biome, season)).second)
            {
                ai.debug(out, stl_sprintf("[ERROR] stocks: no legal plants for %s farm plot (%s) for season %d", str.str().c_str(), enum_item_key_str(biome), season));
            }
            // nothing it may grow is wanted (a cloth plot with no thread crop
            // this season and no dye need): leave it fallow rather than keep
            // the old crop (it kept planting dimple cups for years). Only
            // this season and the next, like the crop choice below.
            int32_t old_pid = bld->plant_id[season];
            if (!initial && old_pid >= 0 && (season - int8_t(*cur_season) + 4) % 4 < 2)
            {
                farm_seed_need[std::make_pair(season, old_pid)] -= farm_seed_need_of(bld, season, old_pid);
                farmplots[std::make_pair(season, old_pid)]--;
                farmplots[std::make_pair(season, int32_t(-1))]++;
                bld->plant_id[season] = -1;
                if (fallow_plots.insert(std::make_pair(bld->id, uint8_t(season))).second)
                {
                    ai.debug(out, stl_sprintf("[FARM] farm plot %d left fallow for season %d: nothing it may grow is needed (was %s)", bld->id, season, world->raws.plants.all[old_pid]->id.c_str()));
                }
            }
        }
        else if (initial)
        {
            bld->plant_id[season] = pids[0];
        }
        else if ((season - int8_t(*cur_season) + 4) % 4 >= 2)
        {
            // seasons two or more ahead: DF only plants the current season,
            // and the seeds they'd use don't exist yet (this season's harvest).
            // Re-deciding them against today's stock flipped them crop <->
            // fallow as the current season planted (44% of 369 "left
            // fallow" lines at Chantedink 201). They're decided once they
            // are next season.
        }
        else
        {
            // Never give plots more tiles of a crop than there are free
            // seeds of it: every tile with no seed posts a PlantSeeds job
            // that is cancelled at once ("Needs plump helmet spawn": 1669
            // cancels in one winter at Chantedink, 38 plots of plump helmet
            // = 342 tiles for ~170 spawn). Take this plot's own claim out,
            // then pick the best-ranked crop whose seeds cover the plot,
            // else the one with the most seeds left, else leave it fallow.
            int32_t old_pid = bld->plant_id[season];
            int32_t need = farm_seed_need_of(bld, season, old_pid);
            if (old_pid >= 0)
                farm_seed_need[std::make_pair(season, old_pid)] -= need;
            auto need_of = [bld, season](int32_t pid) -> int32_t
            {
                return farm_seed_need_of(bld, uint8_t(season), pid);
            };
            auto left = [this, season](int32_t pid) -> int32_t
            {
                auto s = seeds.find(pid);
                int32_t have = s == seeds.end() ? 0 : int32_t(s->second);
                auto n = farm_seed_need.find(std::make_pair(season, pid));
                return have - (n == farm_seed_need.end() ? 0 : n->second);
            };
            int32_t pick = -1;
            auto held = [this](int32_t pid) -> int32_t
            {
                auto h = seeds_held.find(pid);
                return h == seeds_held.end() ? 0 : int32_t(h->second);
            };
            bool planted_now = season == uint8_t(*cur_season) && need < (bld->x2 - bld->x1 + 1) * (bld->y2 - bld->y1 + 1);
            if (planted_now && old_pid >= 0 && std::find(pids.begin(), pids.end(), old_pid) != pids.end() &&
                (need == 0 || left(old_pid) + held(old_pid) > 0))
            {
                // crops are growing in it: don't switch mid-season, as long
                // as seeds are left for the tiles harvested since. Plump
                // helmets ripen in 25 days and are replanted within the
                // season; keeping the crop with no seed left made every
                // harvested tile post a PlantSeeds job that was cancelled
                // until the season ended ("Needs plump helmet spawn": 923
                // in the last ~2600 gamelog lines of winter 205, Chantedink).
                // Fallow only stops new planting; what grows keeps growing.
                pick = old_pid;
            }
            if (pick < 0)
            {
                for (auto pid : pids)
                {
                    if (left(pid) >= need_of(pid))
                    {
                        pick = pid;
                        break;
                    }
                }
            }
            if (pick < 0 && old_pid >= 0 && left(old_pid) + held(old_pid) > 0 && std::find(pids.begin(), pids.end(), old_pid) != pids.end())
            {
                // a partly covered crop keeps its plot while any seed of it
                // is left: re-deciding from 0 every pass flipped plots
                // between a crop and fallow as seeds went in and out of
                // hauling jobs (2196 of 8000 df-ai.log lines at Chantedink
                // 198-200 were the same plots going fallow again)
                pick = old_pid;
            }
            if (pick < 0)
            {
                // a plot with no crop takes a partly covered one only when a
                // few seeds are left over (hysteresis against the flip above)
                int32_t best = old_pid >= 0 ? 0 : std::min(need_of(-1), 5) - 1;
                for (auto pid : pids)
                {
                    if (left(pid) > best)
                    {
                        best = left(pid);
                        pick = pid;
                    }
                }
            }
            if (pick >= 0)
            {
                farm_seed_need[std::make_pair(season, pick)] += need_of(pick);
                fallow_plots.erase(std::make_pair(bld->id, uint8_t(season)));
            }
            else if (fallow_plots.insert(std::make_pair(bld->id, uint8_t(season))).second)
            {
                ai.debug(out, stl_sprintf("[FARM] farm plot %d left fallow for season %d: no free seeds of any crop it may grow", bld->id, season));
            }
            farmplots[std::make_pair(season, bld->plant_id[season])]--;
            farmplots[std::make_pair(season, pick)]++;
            bld->plant_id[season] = int16_t(pick);
        }
    }
}

// designate some trees for woodcutting
df::coord Stocks::cuttrees(color_ostream &, int32_t amount, std::ostream & reason)
{
    std::set<df::coord> jobs;

    for (auto job = world->jobs.list.next; job; job = job->next)
    {
        if (job->item->job_type == job_type::FellTree)
        {
            jobs.insert(job->item->pos);
        }
    }

    if (last_cutpos.isValid() && (Maps::getTileDesignation(last_cutpos)->bits.dig != tile_dig_designation::No || jobs.count(last_cutpos)) && cut_wait_counter < amount * 10)
    {
        // skip designating if we haven't cut the last tree yet
        reason << "waiting for trees to be cut: " << jobs.size() << " remaining";
        cut_wait_counter++;
        return last_cutpos;
    }
    cut_wait_counter = 0;

    // return the bottom-rightest designated tree
    df::coord br;
    br.clear();

    size_t designated_count = 0;

    auto list = tree_list();

    for (auto tree : list)
    {
        if (ENUM_ATTR(tiletype, material, *Maps::getTileType(tree)) != tiletype_material::TREE)
        {
            continue;
        }

        if (!br.isValid() || (br.x & -16) < (tree.x & -16) || ((br.x & -16) == (tree.x & -16) && (br.y & -16) < (tree.y & -16)))
        {
            br = tree;
        }

        if (Maps::getTileDesignation(tree)->bits.dig == tile_dig_designation::No && !jobs.count(tree))
        {
            designated_count++;
            AI::dig_tile(tree, tile_dig_designation::Default);
        }

        amount--;
        if (amount <= 0)
        {
            break;
        }
    }

    reason << "marked " << designated_count << " trees for cutting";
    if (!jobs.empty())
    {
        reason << "; " << jobs.size() << " trees already marked";
    }

    return br;
}

// return a list of trees on the map
// lists only visible trees, sorted by distance from the fort entrance
// expensive method, dont call often
std::set<df::coord, std::function<bool(df::coord, df::coord)>> Stocks::tree_list()
{
    uint32_t walkable = Maps::getTileWalkable(ai.fort_entrance_pos());

    auto is_walkable = [walkable](df::coord t) -> bool
    {
        return walkable == Maps::getTileWalkable(t);
    };

    auto add_from_vector = [this, is_walkable](std::vector<df::plant *> & trees)
    {
        for (auto it = trees.begin(); it != trees.end(); it++)
        {
            df::plant *p = *it;
            df::tiletype tt = *Maps::getTileType(p->pos);
            if (ENUM_ATTR(tiletype, material, tt) == tiletype_material::TREE &&
                ENUM_ATTR(tiletype, shape, tt) == tiletype_shape::WALL &&
                !Maps::getTileDesignation(p->pos)->bits.hidden &&
                !AI::spiral_search(p->pos, 1, [](df::coord t) -> bool
            {
                df::tile_designation *td = Maps::getTileDesignation(t);
                return td && td->bits.flow_size > 0;
            }).isValid() &&
                AI::spiral_search(p->pos, 1, is_walkable).isValid())
            {
                last_treelist.insert(p->pos);
            }
        }
    };

    last_treelist.clear();
    add_from_vector(world->plants.tree_dry);
    add_from_vector(world->plants.tree_wet);

    return last_treelist;
}
