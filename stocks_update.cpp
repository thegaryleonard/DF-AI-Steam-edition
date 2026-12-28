#include "ai.h"
#include "stocks.h"
#include "population.h"

#include "modules/Buildings.h"
#include "modules/Maps.h"
#include "modules/Items.h"
#include "modules/Job.h"
#include "df/items_other_id.h"
#include "df/item.h"
#include "df/map_block.h"

#include "df/building_slabst.h"
#include "df/building_stockpilest.h"
#include "df/historical_figure.h"
#include "df/item_body_component.h"
#include "df/item_plant_growthst.h"
#include "df/item_plantst.h"
#include "df/item_slabst.h"
#include "df/manager_order.h"
#include "df/tile_occupancy.h"
#include "df/plotinfost.h"
#include "df/unit.h"
#include "df/world.h"
#include "df/workquota_frequency_type.h"
#include "df/job.h"
#include "df/job_list_link.h"
#include "df/job_item.h"
#include "df/job_item_ref.h"
#include "df/mood_type.h"

#include <deque>

REQUIRE_GLOBAL(cur_year);
REQUIRE_GLOBAL(cur_year_tick);
REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);
REQUIRE_GLOBAL(standing_orders_auto_collect_webs);

#include <set>

// own-civ bodies found dump-marked inside a cage (logged once each)
static std::set<int32_t> caged_body_logged;

// DF's "automatically collect webs" standing order posts a CollectWebs job
// at a loom for every web on the map, reachable or not, and each one is
// cancelled ("Collect webs: Needs 1 undisturbed thread"). df-ai turns the
// order on when it wants silk (Stocks cloth, strange moods) but nothing
// turned it off: Chantedink 220 cancelled ~13 per 16000 gamelog lines for
// 20 webs hanging over cavern 1, none of them in the fort's walk group.
// Switch it off once a game day while no web is in reach and no moody
// dwarf is waiting for silk; the cloth path turns it back on when a web in
// reach is wanted.
static void web_collection_off_when_unreachable(AI & ai, color_ostream & out)
{
    static int32_t last_day = -1;
    int32_t day = *cur_year * 336 + *cur_year_tick / 1200;
    if (day == last_day)
        return;
    last_day = day;
    if (!*standing_orders_auto_collect_webs)
        return;
    uint32_t fg = ai.plan.fort_group();
    if (!fg)
        return;
    int32_t webs = 0, far = 0;
    for (auto i : world->items.other[items_other_id::THREAD])
    {
        if (!i->flags.bits.spider_web || i->flags.bits.forbid || i->flags.bits.garbage_collect)
            continue;
        df::coord pos = Items::getPosition(i);
        if (pos.isValid() && Maps::getWalkableGroup(pos) == fg)
            webs++;
        else
            far++;
    }
    if (webs > 0)
        return;
    std::vector<df::job_item *> open;
    mood_open_job_items(open);
    for (auto ji : open)
    {
        if (ji->flags2.bits.silk)
            return;
    }
    *standing_orders_auto_collect_webs = 0;
    ai.debug(out, stl_sprintf("stocks: web collection turned off: no web in reach (%d out of reach)", far));
}

void Stocks::update(color_ostream & out)
{
    if (!updating.empty() && lastupdating != updating.size() + updating_count.size())
    {
        // avoid stall if cb_bg crashed and was unregistered
        ai.debug(out, "not updating stocks");
        lastupdating = updating.size() + updating_count.size();
        return;
    }

    if (last_unforbidall_year != *cur_year)
    {
        last_unforbidall_year = *cur_year;
        int wet = 0, held_gear = 0;
        // Uniform pieces hold_outside_gear keeps forbidden on the battlefield
        // stay forbidden too: unforbidding them at the new year handed
        // soldiers a fetch trip into the danger until the military pass
        // forbade them again (the same churn clear_build_sites had, run 283).
        auto gear_held = outside_gear_held();
        for (auto i : world->items.all)
        {
            if (i->flags.bits.forbid && gear_held.count(i->id))
            {
                held_gear++;
                continue;
            }
            // Items lying in 4+ water stay forbidden: each one is bait for an
            // eat/haul/bury job, and the dwarf sent for it waits at the
            // water's edge until the level rises (Chantedink 203-204: 7
            // drowned in the aqueduct channel after "Eat: Dangerous terrain").
            // dfai-floodguard forbids them and lets them go once dry.
            if (i->flags.bits.forbid && i->flags.bits.on_ground)
            {
                auto d = Maps::getTileDesignation(i->pos);
                if (d && !d->bits.liquid_type && d->bits.flow_size >= 4)
                {
                    wet++;
                    continue;
                }
                // a helper holds this tile forbidden (dfai-pit's open shaft)
                if (!hold_forbidden_by.empty() && held_forbidden(i->pos))
                    continue;
            }
            // Items built into a construction stay forbidden:
            // dfai-standing-orders forbids them so manager-order conditions
            // (which count built-in items but skip forbidden ones) see only
            // usable stock. Deconstructing clears the flag, so a freed item
            // is unforbidden by the next yearly pass.
            if (i->flags.bits.forbid && i->flags.bits.construction)
                continue;
            i->flags.bits.forbid = 0;
        }
        if (wet)
        {
            ai.debug(out, stl_sprintf("stocks: yearly unforbid left %d item(s) in deep water forbidden", wet));
        }
        if (held_gear)
        {
            ai.debug(out, stl_sprintf("stocks: yearly unforbid left %d uniform piece(s) on the battlefield forbidden while danger lasts", held_gear));
        }
    }

    // Runaway one-time orders: in DF 53 an order whose count drops below
    // zero (several jobs finishing at once) is never retired and keeps
    // making jobs forever. Quakefocus had a "1 armor stand" order at -1981
    // and a "4 thrones" order at -148, burying a workshop in furniture.
    for (size_t i = world->manager_orders.all.size(); i-- > 0; )
    {
        auto mo = world->manager_orders.all[i];
        if (!mo || mo->frequency != workquota_frequency_type::OneTime || mo->amount_left > 0)
            continue;
        if (mo->amount_left == 0)
        {
            // finished but never retired: drop it once no job still uses it
            bool used = false;
            for (auto link = world->jobs.list.next; link; link = link->next)
            {
                if (link->item && link->item->order_id == mo->id)
                    used = true;
            }
            if (used)
                continue;
        }
        for (auto link = world->jobs.list.next; link; link = link->next)
        {
            if (link->item && link->item->order_id == mo->id)
                link->item->order_id = -1;
        }
        ai.debug(out, stl_sprintf("[Stocks] removed runaway order #%d %s (%d remaining, total %d)", mo->id, AI::describe_job(mo).c_str(), int32_t(mo->amount_left), int32_t(mo->amount_total)));
        vector_erase_at(world->manager_orders.all, i);
        delete mo;
    }

    hold_input_orders(out);
    web_collection_off_when_unreachable(ai, out);

    // trim stalled manager orders once per month
    if (last_managerstall != *cur_year_tick / 28 / 1200)
    {
        last_managerstall = *cur_year_tick / 28 / 1200;
        if (!world->manager_orders.all.empty())
        {
            auto m = world->manager_orders.all.front();
            if (m->amount_left <= 0)
            {
                // Already zeroed; DF retires finished orders on its own.
            }
            else if (m->status.bits.validated)
            {
                if (m->job_type == last_managerorder)
                {
                    if (m->amount_left > 3)
                    {
                        m->amount_left -= 3;
                        m->amount_total -= 3;
                    }
                    else
                    {
                        // Let DF retire the order itself rather than freeing
                        // game memory from the plugin.
                        m->amount_left = 0;
                    }
                }
                else
                {
                    last_managerorder = m->job_type;
                }
            }
        }
    }

    updating.clear();
    for (auto needed : Watch.Needed)
    {
        updating.push_back(needed.first);
    }
    for (auto watch : Watch.WatchStock)
    {
        updating.push_back(watch.first);
    }
    updating_count = updating;
    updating_count.insert(updating_count.end(), Watch.AlsoCount.begin(), Watch.AlsoCount.end());
    updating_seeds = true;
    updating_plants = true;
    updating_corpses = true;
    updating_slabs = true;
    updating_ingots = true;
    updating_farmplots.clear();

    ai.find_room(room_type::farmplot, [this](room *r) -> bool
    {
        if (r->dfbuilding())
        {
            updating_farmplots.push_back(r);
        }
        return false; // search all farm plots
    });

    if (ai.eventsJson.is_open())
    {
        // DF 0.47 needed the status screen to be opened to refresh these
        // values; in v50+ the game keeps plotinfo->tasks.wealth updated on
        // its own, so just read it.
        Json::Value payload(Json::objectValue);
        payload["total"] = Json::Int(plotinfo->tasks.wealth.total);
        payload["weapons"] = Json::Int(plotinfo->tasks.wealth.weapons);
        payload["armor"] = Json::Int(plotinfo->tasks.wealth.armor);
        payload["furniture"] = Json::Int(plotinfo->tasks.wealth.furniture);
        payload["other"] = Json::Int(plotinfo->tasks.wealth.other);
        payload["architecture"] = Json::Int(plotinfo->tasks.wealth.architecture);
        payload["displayed"] = Json::Int(plotinfo->tasks.wealth.displayed);
        payload["held"] = Json::Int(plotinfo->tasks.wealth.held);
        payload["imported"] = Json::Int(plotinfo->tasks.wealth.imported);
        payload["exported"] = Json::Int(plotinfo->tasks.wealth.exported);
        ai.event("wealth", payload);
    }

    // do stocks accounting 'in the background' (ie one bit at a time)
    events.onupdate_register_once("df-ai stocks bg", [this](color_ostream & out) -> bool
    {
        if (updating_seeds)
        {
            count_seeds(out);
            return false;
        }
        if (updating_plants)
        {
            count_plants(out);
            return false;
        }
        if (updating_corpses)
        {
            update_corpses(out);
            return false;
        }
        if (updating_slabs)
        {
            update_slabs(out);
            return false;
        }
        if (updating_ingots)
        {
            update_ingots(out);
            return false;
        }
        if (!updating_count.empty())
        {
            stock_item::item key = updating_count.back();
            updating_count.pop_back();
            count_stocks(out, key);
            return false;
        }
        if (!updating.empty())
        {
            for (auto key : updating)
            {
                act(out, key);
            }
            updating.clear();
            return false;
        }
        if (!updating_farmplots.empty())
        {
            room *r = updating_farmplots.back();
            updating_farmplots.pop_back();
            farmplot(out, r, false);
            return false;
        }
        for (auto job : world->jobs.list)
        {
            if (job->flags.bits.do_now)
            {
                continue;
            }

            if (need_more(stock_item::drink) && job->job_type == job_type::CustomReaction && (job->reaction_name == "BREW_DRINK_FROM_PLANT" || job->reaction_name == "BREW_DRINK_FROM_PLANT_GROWTH" || job->reaction_name == "MAKE_MEAD"))
            {
                // booze is vital
                job->flags.bits.do_now = true;
                continue;
            }

            if (need_more(stock_item::drink) && job->job_type == job_type::MakeBarrel)
            {
                // and brewing needs an empty barrel: Quakefocus sat at 15
                // drinks with 16 full barrels while the only carpenter made
                // doors and chests
                job->flags.bits.do_now = true;
                continue;
            }

            if (need_more(stock_item::meal) && job->job_type == job_type::PrepareMeal)
            {
                // food is pretty important too
                job->flags.bits.do_now = true;
                continue;
            }

            if (job->job_type == job_type::LinkBuildingToTrigger || job->job_type == job_type::PullLever)
            {
                // freeing people is high priority
                job->flags.bits.do_now = true;
                continue;
            }

            if (job->job_type == job_type::PenLargeAnimal || job->job_type == job_type::BringItemToDepot || job->job_type == job_type::StoreItemInLocation || job->job_type == job_type::DumpItem || job->job_type == job_type::FillPond)
            {
                // high priority hauling jobs
                job->flags.bits.do_now = true;
                continue;
            }

            if (job->job_type == job_type::ConstructBuilding)
            {
                // memorial slabs are left to the ghost watch, which marks
                // only GHOSTS' slabs do-now while any wait: with every one
                // do-now a murderous ghost's slab waited among 537 others
                // (Chantedink 282, 767 dead, 14 citizens) and its ghost
                // scared a dwarf to death
                df::building *holder = Job::getHolder(job);
                if (holder && holder->getType() == building_type::Slab)
                    continue;
                // otherwise dwarves sit in one place
                job->flags.bits.do_now = true;
                continue;
            }

            if (job->job_type == job_type::SmoothFloor || job->job_type == job_type::SmoothWall || job->job_type == job_type::DetailFloor || job->job_type == job_type::DetailWall || job->job_type == job_type::DigChannel)
            {
                // cistern is high priority, and helps avoid running out of time on location agreements
                job->flags.bits.do_now = true;
                continue;
            }

            if (job->job_type == job_type::ConstructMechanisms || job->job_type == job_type::ConstructFloodgate || job->job_type == job_type::MakeChain)
            {
                // very important building parts
                job->flags.bits.do_now = true;
                continue;
            }
        }
        if (ai.eventsJson.is_open())
        {
            std::ostringstream stringify;
            Json::Value payload(Json::objectValue);
            for (auto item : Watch.Needed)
            {
                Json::Value needed(Json::arrayValue);
                needed.append(count_free.at(item.first));
                needed.append(num_needed(item.first));
                needed.append(count_total.at(item.first));
                stringify.str(std::string());
                stringify.clear();
                stringify << item.first;
                payload[stringify.str()] = needed;
            }
            for (auto item : Watch.WatchStock)
            {
                Json::Value watch(Json::arrayValue);
                watch.append(count_free.at(item.first));
                watch.append(-item.second - 1);
                watch.append(count_total.at(item.first));
                stringify.str(std::string());
                stringify.clear();
                stringify << item.first;
                payload[stringify.str()] = watch;
            }
            for (auto item : Watch.AlsoCount)
            {
                Json::Value also(Json::arrayValue);
                also.append(count_free.at(item));
                also.append(0);
                also.append(count_total.at(item));
                stringify.str(std::string());
                stringify.clear();
                stringify << item;
                payload[stringify.str()] = also;
            }
            ai.event("stocks update", payload);
        }
        // finished, dismiss callback
        return true;
    });
}

void Stocks::count_plants(color_ostream &)
{
    plants.clear();
    for (auto i : world->items.other[items_other_id::PLANT])
    {
        auto p = virtual_cast<df::item_plantst>(i);
        if (p && is_item_free(p))
        {
            plants[p->mat_index] += p->stack_size;
        }
    }
    for (auto i : world->items.other[items_other_id::PLANT_GROWTH])
    {
        auto p = virtual_cast<df::item_plant_growthst>(i);
        if (p && is_item_free(p))
        {
            plants[p->mat_index] += p->stack_size;
        }
    }
    updating_plants = false;
}

void Stocks::update_ingots(color_ostream & out)
{
    std::ofstream discard;
    for (int32_t mat_index = 0; mat_index < int32_t(world->raws.inorganics.all.size()); mat_index++)
    {
        if (may_forge_bars(out, mat_index, discard, 1, true) >= 150)
        {
            ingots[mat_index] = 0;
        }
    }

    // Set to 0 instead of clearing so metals stay in
    // the report after we use them all up.
    for (auto & i : ingots)
    {
        i.second = 0;
    }
    for (auto i : world->items.other[items_other_id::BAR])
    {
        if (i->getMaterial() == 0 && is_item_free(i))
        {
            ingots[i->getMaterialIndex()] += i->getStackSize();
        }
    }
    updating_ingots = false;
}

// A strange mood waiting on a bone/shell/horn-type body part (item type NONE
// or CORPSEPIECE with a body_part flag): Minkot's possessed carpenter mood sat
// a week at thirst 37000 while this pass re-dumped ~520 animal bones every
// half day and the mood pass released them again, so none stayed fetchable.
static bool mood_wants_body_part(std::vector<df::job_item *> & open)
{
    // Count by quantity (mood_open_job_items): Ablel's bone carver wanted
    // "[bone] [body_part] x3", and once ONE bone was attached the old
    // any-item-attached check switched this guard off, so the pass re-dumped
    // 7-8 skeletons twice a game day and the mood pass released them again.
    mood_open_job_items(open);
    for (auto ji : open)
    {
        if (ji->item_type != item_type::NONE && ji->item_type != item_type::CORPSEPIECE && ji->item_type != item_type::CORPSE)
            continue;
        if (ji->flags2.bits.body_part || ji->flags2.bits.bone || ji->flags2.bits.shell || ji->flags2.bits.horn || ji->flags2.bits.pearl || ji->flags2.bits.ivory_tooth)
            return true;
    }
    return false;
}

void Stocks::update_corpses(color_ostream & out)
{
    auto r = ai.find_room(room_type::garbagedump);
    // a planned dump room whose zone isn't there (yet) can't take marked
    // corpses; dump_rotten then unmarks rotten ones, and marking them here
    // would undo that every pass
    if (!r || !fort_has_dump_zone())
    {
        updating_corpses = false;
        return;
    }
    // where dumped things end up: the floor under the dump tile when the dump
    // is a hole (underground pit), else the old surface pit's floor
    df::coord t = r->min;
    while (t.z > 0 && ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *Maps::getTileType(t))) == tiletype_shape_basic::Open)
    {
        t.z--;
    }
    if (t == r->min)
    {
        t = r->min + df::coord(1, 0, -1);
    }

    std::vector<df::job_item *> mood_open;
    bool keep_parts = mood_wants_body_part(mood_open);
    // A helper may hold the dump's foot forbidden: dfai-pit forbids every
    // loose item in the refuse chute's shaft while it is open for work, so
    // haulers aren't lured down a shaft that gets sealed behind them (7
    // starved at Chantedink 213). This pass unforbade the same items once a
    // game day (1296 lines a day for 5 days, 213-11-08..12) and the pit
    // forbade them again up to 300 ticks later.
    bool foot_held = held_forbidden(t);
    int32_t unforbade = 0;
    // Only corpses the fort can walk to: at Chantedink 194, 50 corpses lay
    // dump-marked where no dwarf can go (the sealed pit pen and the floor
    // under the refuse chute, cavern pockets), and DF kept handing out
    // DumpItem jobs for them that dwarves cancelled at once ("Dump item:
    // Drop-off inaccessible", ~750 per 38000 gamelog lines). Unreachable
    // ones are left unmarked (and lose an old mark); they are re-marked if
    // the fort ever reaches them.
    uint32_t fg = ai.plan.fort_group();
    int32_t unreachable = 0;
    for (auto i : world->items.other[items_other_id::ANY_CORPSE])
    {
        if (fg && i->flags.bits.on_ground && !i->flags.bits.in_inventory && !i->flags.bits.in_building &&
            Maps::getWalkableGroup(i->pos) != fg)
        {
            if (i->flags.bits.dump)
            {
                i->flags.bits.dump = false;
                unreachable++;
            }
            continue;
        }
        // A whole skeleton is a CORPSE, not a CORPSEPIECE: Id's possessed
        // potter wanted "[bone] [body_part]" while this pass re-dumped a
        // rhesus macaque skeleton and the mood pass released it again, 79
        // times in 40 days, until thirst 33033 forced a hand carry. Keep any
        // corpse or part made of a hard material a mood can use.
        if (keep_parts && !i->flags.bits.dump)
        {
            if (i->getType() == item_type::CORPSEPIECE)
                continue;
            if (auto bc = virtual_cast<df::item_body_component>(i))
            {
                auto & cf = bc->corpse_flags.bits;
                if (cf.bone || cf.shell || cf.horn || cf.pearl || cf.tooth || cf.skull)
                    continue;
            }
            // "Mangled skeleton" corpses carry NO corpse_flags at all (bone
            // material, bone flag unset), yet the mood pass matches them by
            // material: a great horned owl's skeleton was re-dumped twice a
            // game day and released again ~30 times during Zefon's scribe
            // mood (Faintbridges 171-05/06). Ask the mood's own test too.
            if (mood_wants_item(mood_open, i))
                continue;
        }
        int16_t race = -1;
        int16_t caste = -1;
        df::historical_figure *hf = nullptr;
        df::unit *u = nullptr;
        i->getCorpseInfo(&race, &caste, &hf, &u);
        // Never send a fort member's body to the dump: DF 53 doesn't bury
        // dump-flagged corpses, so the dead stayed out and came back as ghosts.
        if (hf && hf->civ_id == plotinfo->civ_id)
        {
            if (i->flags.bits.dump)
            {
                // A body inside a cage (the creature died in it) only leaves
                // the cage as a dump haul. The caged-prisoner pass marks cage
                // contents for the dump; undumping here undid it twice a game
                // day, so Astesh's and Rith's bodies sat in cages 4-10 months
                // unburied (run 262: 725 undump lines vs "dumped N items from
                // cages" in lock-step). Keep the mark until the body is out;
                // at the dump it is undumped and buried as below.
                auto c = Items::getContainer(i);
                if (c && c->getType() == item_type::CAGE)
                {
                    if (caged_body_logged.insert(i->id).second)
                    {
                        ai.debug(out, "stocks: leaving " + AI::describe_item(i) + " marked for the dump until it is carried out of its cage; it is buried after that");
                    }
                    continue;
                }
                ai.debug(out, "stocks: undump " + AI::describe_item(i) + " so it can be buried");
                i->flags.bits.dump = false;
            }
            continue;
        }
        if (is_item_free(i) &&
            i->flags.bits.on_ground && // ignore corpses that are not on the ground
            !i->flags.bits.in_inventory && // ignore corpses in inventories even if they're being hauled
            !i->flags.bits.in_building && // ignore corpses in buildings even if they're not construction materials
            i->pos != t &&
            !(Maps::getTileOccupancy(i->pos)->bits.building == tile_building_occ::Passable && virtual_cast<df::building_stockpilest>(Buildings::findAtTile(i->pos))))
        {
            if (!i->flags.bits.dump && u)
            {
                ai.debug(out, "stocks: dump " + enum_item_key(i->getType()) + " of " + AI::describe_unit(u) + " (" + AI::describe_item(i) + ")");
            }
            // dump corpses that aren't in a stockpile, a grave, or the dump.
            i->flags.bits.dump = true;
        }
        else if (i->pos == t && !foot_held)
        {
            if (i->flags.bits.forbid)
            {
                unforbade++;
            }
            // unforbid corpses in the dump so dwarves get buried before the next year.
            i->flags.bits.forbid = false;
        }
    }
    if (unforbade)
    {
        ai.debug(out, stl_sprintf("stocks: unforbade %d corpse(s) at the dump's foot", unforbade));
    }
    if (unreachable)
    {
        ai.debug(out, stl_sprintf("stocks: unmarked %d corpse(s) the fort can't reach for the dump", unreachable));
    }
    for (auto i : world->items.other[items_other_id::IN_PLAY])
    {
        if (i->pos == t && i->flags.bits.forbid && !foot_held)
        {
            // unforbid all dumped garbage
            i->flags.bits.forbid = false;
        }
    }
    updating_corpses = false;
}

// an item lying loose on the tile (not carried, not built in)
static bool slab_tile_cluttered(df::coord t)
{
    auto block = Maps::getTileBlock(t);
    if (!block)
        return true;
    for (auto id : block->items)
    {
        auto it = df::item::find(id);
        if (!it || it->pos != t)
            continue;
        auto & f = it->flags.bits;
        if (f.in_inventory || f.in_building || f.construction || f.removed)
            continue;
        return true;
    }
    return false;
}

void Stocks::update_slabs(color_ostream & out)
{
    for (auto i : world->items.other[items_other_id::SLAB])
    {
        auto slab = virtual_cast<df::item_slabst>(i);
        if (slab && is_item_free(slab) && slab->engraving_type == slab_engraving_type::Memorial)
        {
            df::coord pos;
            pos.clear();

            ai.find_room(room_type::cemetery, [&pos](room *r) -> bool
            {
                if (r->status == room_status::plan)
                    return false;
                for (int16_t x = r->min.x; x <= r->max.x; x++)
                {
                    for (int16_t y = r->min.y; y <= r->max.y; y++)
                    {
                        if (ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *Maps::getTileType(x, y, r->min.z))) == tiletype_shape_basic::Floor && Maps::getTileOccupancy(x, y, r->min.z)->bits.building == tile_building_occ::None)
                        {
                            df::coord t(x, y, r->min.z);
                            bool any = false;
                            for (auto f : r->layout)
                            {
                                if (r->min + f->pos == t)
                                {
                                    any = true;
                                    break;
                                }
                            }
                            // never on a tile where something lies: a slab set
                            // there is never built ("Item blocking site"), and
                            // after a siege toppled slabs each fallen stone
                            // (already re-set elsewhere, so in a job) sat on a
                            // tile this loop gave the next slab: Chantedink 282,
                            // 49 slab sites suspended for good, one a ghost's
                            if (!any && !slab_tile_cluttered(t))
                            {
                                pos = t;
                                return true;
                            }
                        }
                    }
                }
                return false;
            });

            if (pos.isValid())
            {
                df::building_slabst *bld = virtual_cast<df::building_slabst>(Buildings::allocInstance(pos, building_type::Slab));
                Buildings::setSize(bld, df::coord(1, 1, 1));
                std::vector<df::item *> item;
                item.push_back(i);
                Buildings::constructWithItems(bld, item);
                ai.debug(out, "slabbing " + AI::describe_unit(df::unit::find(df::historical_figure::find(slab->topic)->unit_id)) + ": " + slab->description);
            }
        }
    }
    updating_slabs = false;
}

int32_t dfai_unfilled_armor(stock_item::item what);
int32_t dfai_unfilled_supply(stock_item::item what);
int32_t dfai_unfilled_ranged();
int32_t dfai_hospital_short(int kind);

// Citizens now, plus the growth of the last three game months: migrant
// waves come in runs (Divedfountain: 15 waves, 7 -> 77 citizens in about a
// year, and 10 dwarves starved), so food and drink are stocked for the
// next wave too, not just for who is here.
int32_t Stocks::food_headcount()
{
    static std::deque<std::pair<int64_t, int32_t>> seen;
    int32_t pop = int32_t(ai.pop.citizen.size());
    int64_t now = int64_t(*cur_year) * 403200 + *cur_year_tick;
    if (!seen.empty() && (now < seen.back().first || now - seen.back().first > 403200))
        seen.clear(); // a reload or a new fort
    if (seen.empty() || now - seen.back().first >= 1200)
        seen.push_back(std::make_pair(now, pop));
    while (!seen.empty() && now - seen.front().first > 3 * 33600)
        seen.pop_front();
    int32_t low = pop;
    for (auto & s : seen)
        low = std::min(low, s.second);
    return pop + (pop - low);
}

int32_t Stocks::num_needed(stock_item::item key)
{
    int32_t amount = Watch.Needed.at(key);
    if (Watch.NeededPerDwarf.count(key))
    {
        int32_t heads = int32_t(ai.pop.citizen.size());
        if (key == stock_item::drink || key == stock_item::meal)
            heads = food_headcount();
        amount += heads * Watch.NeededPerDwarf.at(key) / 100;
    }
    // whatever the plan's furniture is waiting for, up to 20 at a time
    amount = std::max(amount, std::min(ai.plan.furnish_demand(key), 20));
    switch (key)
    {
    case stock_item::armor_torso: case stock_item::armor_head: case stock_item::armor_legs:
    case stock_item::armor_hands: case stock_item::armor_feet: case stock_item::armor_shield:
        // the army's own shortfall: soldiers waiting for this piece of uniform
        amount = std::max(amount, std::min(dfai_unfilled_armor(key), 40));
        break;
    case stock_item::quiver: case stock_item::backpack: case stock_item::flask:
        // soldiers DF has no quiver/backpack/flask for; 10 per round, as
        // assigned items stop counting free (is_free_unassigned)
        amount = std::max(amount, std::min(dfai_unfilled_supply(key), 10));
        break;
    case stock_item::plaster_powder: case stock_item::gypsum:
        // what the hospitals still ask for, a few bags at a time
        amount = std::max(amount, std::min(dfai_hospital_short(1), 5));
        break;
    case stock_item::weapon_ranged:
        // crossbowmen with no crossbow: the owner's crossbow squad fought
        // goblin snatchers with their fists
        amount = std::max(amount, std::min(dfai_unfilled_ranged(), 20));
        break;
    default:
        break;
    }
    return amount;
}

void Stocks::act(color_ostream & out, stock_item::item key)
{
    if (Watch.Needed.count(key))
    {
        act_reason[key].str(std::string());
        if (need_more(key))
        {
            queue_need(out, key, num_needed(key) * 3 / 2 - count_free.at(key), act_reason[key]);
        }
    }

    if (Watch.WatchStock.count(key))
    {
        act_reason[key].str(std::string());

        int32_t amount = Watch.WatchStock.at(key);
        if (count_free.at(key) > amount)
        {
            queue_use(out, key, count_free.at(key) - amount, act_reason[key]);
        }
    }
}

// count unused stocks of one type of item
void Stocks::count_stocks(color_ostream & out, stock_item::item k)
{
    auto helper = find_item_helper(k);

    if (helper.count_min_subtype || !helper.subtypes.empty())
    {
        count_stocks_subtype(out, k, helper);
        return;
    }

    int32_t total = 0;
    int32_t free = 0;
    for (auto i : world->items.other[helper.oidx])
    {
        if (helper.pred(i))
        {
            int32_t c = helper.count(i);
            total += c;
            if (helper.free(i))
            {
                free += c;
            }
        }
    }

    count_free[k] = free;
    count_total[k] = total;
}

void Stocks::count_stocks_subtype(color_ostream &, stock_item::item k, find_item_info & helper)
{
    std::map<int16_t, std::pair<int32_t, int32_t>> subtype;
    for (auto i : helper.subtypes)
    {
        subtype[i] = std::pair<int32_t, int32_t>();
    }

    for (auto i : world->items.other[helper.oidx])
    {
        if (helper.pred(i))
        {
            int16_t st = i->getSubtype();
            int32_t c = helper.count(i);
            subtype[st].second += c;
            if (helper.free(i))
            {
                subtype[st].first += c;
            }
        }
    }

    count_subtype[k] = subtype;

    if (helper.count_min_subtype)
    {
        auto min = std::min_element(subtype.begin(), subtype.end(), [](std::pair<const int16_t, std::pair<int32_t, int32_t>> a, std::pair<const int16_t, std::pair<int32_t, int32_t>> b) -> bool
        {
            return a.second.first < b.second.first;
        });

        count_free[k] = min == subtype.end() ? 0 : min->second.first;
        count_total[k] = min == subtype.end() ? 0 : min->second.second;
    }
    else
    {
        count_free[k] = 0;
        count_total[k] = 0;
        for (auto st : subtype)
        {
            count_free[k] += st.second.first;
            count_total[k] += st.second.second;
        }
    }
}
