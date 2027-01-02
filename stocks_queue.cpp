#include "ai.h"
#include "stocks.h"
int32_t dfai_hospital_short(int kind);
#include "plan.h"

#include "Error.h"

#include <algorithm>

#include "modules/Units.h"

#include "df/building_furnacest.h"
#include "df/building_workshopst.h"
#include "df/buildings_other_id.h"
#include "df/caste_raw.h"
#include "df/creature_raw.h"
#include "df/itemdef_trapcompst.h"
#include "df/manager_order.h"
#include "df/manager_order_template.h"
#include "df/item_threadst.h"
#include "modules/Materials.h"
#include "modules/Items.h"
#include "modules/Maps.h"

#include "df/item_corpsepiecest.h"
#include "df/unit_relationship_type.h"
#include "df/workquota_frequency_type.h"
#include "df/world.h"

REQUIRE_GLOBAL(cur_year);
REQUIRE_GLOBAL(standing_orders_auto_collect_webs);
REQUIRE_GLOBAL(world);

// whole pieces of free cloth, by kind; `kind` is set to the kind with most
// (plant, silk or yarn), which is what a cloth rope/bag order must ask for
int32_t Stocks::free_cloth(df::job_material_category & kind, int32_t *counts)
{
    int32_t plant = 0, silk = 0, yarn = 0;
    for (auto i : world->items.other[items_other_id::CLOTH])
    {
        if (i->getTotalDimension() < 10000 || !is_item_free(i))
            continue;
        MaterialInfo mi(i);
        if (!mi.material)
            continue;
        if (mi.material->flags.is_set(material_flags::THREAD_PLANT))
            plant++;
        else if (mi.material->flags.is_set(material_flags::SILK))
            silk++;
        else if (mi.material->flags.is_set(material_flags::YARN))
            yarn++;
    }
    if (counts)
    {
        counts[0] = plant;
        counts[1] = silk;
        counts[2] = yarn;
    }
    kind.whole = 0;
    int32_t best = std::max(plant, std::max(silk, yarn));
    if (best == 0)
        return 0;
    if (best == plant)
        kind.bits.cloth = 1;
    else if (best == silk)
        kind.bits.silk = 1;
    else
        kind.bits.yarn = 1;
    return best;
}

// In DF 0.47 this queued chair jobs directly at a mason's workshop through
// the workshop UI. That UI is gone in v50+, so instead create a one-time
// manager order restricted to that workshop (manager_order::workshop_id).
class MasonChairJobExclusive : public ExclusiveCallback
{
    AI & ai;
    int32_t wanted_amount;

public:
    MasonChairJobExclusive(AI& ai, int32_t amount) :
        ExclusiveCallback("assign chair construction at mason's workshop", 2),
        ai(ai),
        wanted_amount(amount)
    {
    }

    void Run(color_ostream & out)
    {
        auto workshop = ai.find_room(room_type::workshop, [](room* r) -> bool
            {
                if (r->workshop_type != workshop_type::Masons)
                {
                    return false;
                }

                auto bld = r->dfbuilding();
                return bld && bld->getBuildStage() == bld->getMaxBuildStage();
            });
        if (!workshop)
        {
            ai.debug(out, "could not find mason's workshop");
            return;
        }

        auto bld = virtual_cast<df::building_workshopst>(workshop->dfbuilding());
        if (!bld)
        {
            ai.debug(out, "could not find mason's workshop");
            return;
        }

        int32_t wanted = std::min(wanted_amount, 10);
        for (auto mo : world->manager_orders.all)
        {
            if (mo->job_type == job_type::ConstructThrone && mo->workshop_id == bld->id)
            {
                wanted -= mo->amount_left;
            }
        }

        if (wanted <= 0)
        {
            return;
        }

        auto order = new df::manager_order();
        order->id = world->manager_orders.manager_order_next_id++;
        order->job_type = job_type::ConstructThrone;
        order->mat_type = 0;
        order->mat_index = -1;
        order->amount_left = int16_t(wanted);
        order->amount_total = int16_t(wanted);
        order->frequency = workquota_frequency_type::OneTime;
        order->workshop_id = bld->id;
        world->manager_orders.all.push_back(order);

        ai.debug(out, stl_sprintf("queueing %d chairs directly at ", wanted) + ai.describe_room(workshop));
    }
};

// The most plentiful free millable plant whose mill product is a dye (dye =
// true) or isn't (dye = false). Returns its plant index (-1 if none), with
// its basic material type in 'type' and the free units in 'count'. A
// MillPlants order pinned to (type, index) mills only that plant (tested at
// Chantedink 232: an order pinned to cave wheat made dwarven wheat flour); an
// unpinned one mills whatever DF finds first.
static int32_t best_mill_plant(const std::map<int32_t, int16_t> & mill_plants, const std::map<int32_t, int16_t> & dye_plants, bool dye, int16_t & type, int32_t & count)
{
    std::map<int32_t, int32_t> have;
    for (auto i : world->items.other[items_other_id::PLANT])
    {
        int32_t idx = i->getMaterialIndex();
        auto m = mill_plants.find(idx);
        if (m == mill_plants.end() || m->second != i->getMaterial())
            continue;
        if ((dye_plants.count(idx) != 0) != dye)
            continue;
        if (!Stocks::is_item_free(i))
            continue;
        have[idx] += i->getStackSize();
    }
    int32_t best = -1;
    count = 0;
    for (auto & h : have)
    {
        if (h.second > count)
        {
            best = h.first;
            count = h.second;
        }
    }
    type = best >= 0 ? mill_plants.at(best) : -1;
    return best;
}

// make it so the stocks of 'what' rises by 'amount'
void Stocks::queue_need(color_ostream & out, stock_item::item what, int32_t amount, std::ostream & reason)
{
    if (amount <= 0)
    {
        reason << "have enough " << what;
        return;
    }

    df::manager_order_template tmpl;
    tmpl.mat_index = -1;
    std::vector<stock_item::item> input;

    switch (what)
    {
    case stock_item::ammo_combat:
    {
        queue_need_ammo(out, reason);
        return;
    }
    case stock_item::ammo_training:
    {
        amount = (amount + 24) / 25;
        tmpl.job_type = job_type::MakeAmmo;
        tmpl.item_subtype = min_subtype_for_item(stock_item::ammo_training);
        tmpl.material_category.bits.wood = true;
        break;
    }
    case stock_item::anvil:
    {
        queue_need_anvil(out, reason);
        return;
    }
    case stock_item::armor_feet:
    case stock_item::armor_hands:
    case stock_item::armor_head:
    case stock_item::armor_legs:
    case stock_item::armor_shield:
    case stock_item::armor_torso:
    {
        queue_need_armor(out, what, reason);
        return;
    }
    case stock_item::armor_stand:
    {
        tmpl.job_type = job_type::ConstructArmorStand;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::ash:
    {
        tmpl.job_type = job_type::MakeAsh;
        input.push_back(stock_item::wood);
        break;
    }
    case stock_item::axe:
    {
        queue_need_weapon(out, what, num_needed(what), reason, job_skill::AXE);
        return;
    }
    case stock_item::backpack:
    {
        tmpl.job_type = job_type::MakeBackpack;
        tmpl.material_category.bits.leather = 1;
        break;
    }
    case stock_item::bag:
    {
        // v50+: bags are a separate item type with their own job.
        tmpl.job_type = job_type::ConstructBag;
        // Only from cloth that exists, of the kind there is (5358 "Make
        // cloth bag: Needs 1 unused plant cloth" at Divedfountain); leather
        // bags when there is no cloth.
        df::job_material_category kind;
        int32_t cloth = free_cloth(kind);
        if (cloth > 0)
        {
            if (kind.bits.cloth)
                tmpl.material_category.bits.cloth = 1;
            else if (kind.bits.silk)
                tmpl.material_category.bits.silk = 1;
            else
                tmpl.material_category.bits.yarn = 1;
            amount = std::min(amount, cloth);
        }
        else if (count_free.count(stock_item::leather) && count_free.at(stock_item::leather) > 0)
        {
            tmpl.material_category.bits.leather = 1;
            amount = std::min(amount, count_free.at(stock_item::leather));
        }
        else
        {
            reason << "no free cloth or leather for bags: ";
            queue_need(out, stock_item::cloth, amount, reason);
            return;
        }
        break;
    }
    case stock_item::barrel:
    {
        tmpl.job_type = job_type::MakeBarrel;
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::bed:
    {
        tmpl.job_type = job_type::ConstructBed;
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::bin:
    {
        tmpl.job_type = job_type::ConstructBin;
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::block:
    {
        tmpl.job_type = job_type::ConstructBlocks;
        amount = (amount + 3) / 4;

        // no stone => make wooden blocks (needed for pumps for aquifer handling)
        if (!count_free.count(stock_item::stone) || !count_free.at(stock_item::stone))
        {
            if (amount > 2)
            {
                amount = 2;
            }
            tmpl.material_category.bits.wood = 1;
        }
        else
        {
            tmpl.mat_type = 0;
        }
        break;
    }
    case stock_item::bone:
    {
        for (auto u : world->units.active)
        {
            if (u->flags2.bits.slaughter)
            {
                reason << "marked for slaughter: " << AI::describe_unit(u);
                return;
            }
        }

        df::unit *biggest_pet = nullptr;
        int32_t biggest_pet_size = 0;
        bool biggest_pet_useful = true;
        for (auto & pet : ai.pop.pet)
        {
            if (auto u = df::unit::find(pet.first))
            {
                if (u->relationship_ids[unit_relationship_type::PetOwner] != -1) // owned pet (Pet = 51 is past the 9-slot array)
                {
                    continue;
                }

                int32_t pet_size = u->body.size_info.size_cur;
                if (pet.second.bits.hunts_vermin || pet.second.bits.trainable || pet.second.bits.lays_eggs || pet.second.bits.milkable || pet.second.bits.shearable)
                {
                    if (!biggest_pet_useful)
                    {
                        continue;
                    }

                    if (biggest_pet_size < pet_size)
                    {
                        biggest_pet = u;
                        biggest_pet_size = pet_size;
                    }
                }
                else
                {
                    if (biggest_pet_size < pet_size || biggest_pet_useful)
                    {
                        biggest_pet = u;
                        biggest_pet_size = pet_size;
                        biggest_pet_useful = false;
                    }
                }
            }
        }
        if (biggest_pet)
        {
            biggest_pet->flags2.bits.slaughter = true;
            reason << "marked for slaughter: " << AI::describe_unit(biggest_pet);
            int32_t age = ai.pop.days_since(biggest_pet->birth_year, biggest_pet->birth_time);
            auto race = df::creature_raw::find(biggest_pet->race);
            auto cst = race->caste.at(biggest_pet->caste);
            ai.debug(out, stl_sprintf("marked %dy%dm%dd old %s:%s for slaughter (need bones)", age / 12 / 28, (age / 28) % 12, age % 28, race->creature_id.c_str(), cst->caste_id.c_str()));
        }
        return;
    }
    case stock_item::book_binding:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::book_binding);
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::bookcase:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::bookcase);
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::bucket:
    {
        tmpl.job_type = job_type::MakeBucket;
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::cabinet:
    {
        tmpl.job_type = job_type::ConstructCabinet;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::cage:
    {
        tmpl.job_type = job_type::MakeCage;
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::cage_metal:
    {
        queue_need_cage(out, reason);
        return;
    }
    case stock_item::chair:
    {
        tmpl.job_type = job_type::ConstructThrone;
        tmpl.mat_type = 0;
        if (ai.find_room(room_type::nobleroom, [](room* r) -> bool
            {
                if (r->nobleroom_type != nobleroom_type::office || r->dfbuilding())
                {
                    return false;
                }

                if (auto owner = df::unit::find(r->owner))
                {
                    std::vector<Units::NoblePosition> positions;
                    if (Units::getNoblePositions(&positions, owner))
                    {
                        for (auto pos : positions)
                        {
                            if (pos.position->responsibilities[entity_position_responsibility::MANAGE_PRODUCTION])
                            {
                                return true;
                            }
                        }
                    }
                }

                return false;
            }))
        {
            // the manager doesn't have an office, which requires a chair.
            // assign the job directly at the workshop.

            if (ai.find_room(room_type::workshop, [](room* r) -> bool
                {
                    if (r->workshop_type != workshop_type::Masons)
                    {
                        return false;
                    }

                    auto bld = r->dfbuilding();
                    return bld && bld->getBuildStage() == bld->getMaxBuildStage();
                }))
            {
                reason << "assigning job directly at mason's workshop as the manager has no office";
                events.queue_exclusive(std::make_unique<MasonChairJobExclusive>(ai, amount));
                return;
            }

            // we're screwed. for now, at least.
            reason << "manager does not have an office and no mason workshop available";
            return;
        }
        break;
    }
    case stock_item::chest:
    {
        tmpl.job_type = job_type::ConstructChest;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::statue:
    {
        // temples, offices, noble rooms and taverns want them; df-ai never
        // ordered one (73 waited at Channelevened)
        tmpl.job_type = job_type::ConstructStatue;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::clothes_feet:
    case stock_item::clothes_hands:
    case stock_item::clothes_head:
    case stock_item::clothes_legs:
    case stock_item::clothes_torso:
    {
        if (config.dfhack_handoff)
        {
            reason << "left to DFHack tailor";
            return;
        }
        queue_need_clothes(out, what, reason);
        return;
    }
    case stock_item::coal:
    {
        // fuel two ways (user): mine coal (bituminous coal / lignite, turned
        // into coke at the smelter) when the map has a vein and little raw
        // coke is stocked, and burn wood into charcoal at the wood furnace
        if (count_free.at(stock_item::raw_coke) < 10)
        {
            for (auto & vein : ai.plan.map_veins)
            {
                if (!is_raw_coke(vein.first).empty() && ai.plan.dig_vein(out, vein.first, 20))
                {
                    reason << "marked " << MaterialInfo(0, vein.first).toString() << " vein for excavation (fuel); ";
                    break;
                }
            }
        }
        tmpl.job_type = job_type::MakeCharcoal;
        // dont use wood -> charcoal if we have bituminous coal
        // (except for bootstraping)
        if (amount > 2 - count_free.at(stock_item::coal) && count_free.at(stock_item::raw_coke) > Watch.WatchStock.at(stock_item::raw_coke))
        {
            amount = 2 - count_free.at(stock_item::coal);
            if (amount <= 0)
            {
                reason << "using raw coke instead of making charcoal";
            }
        }
        break;
    }
    case stock_item::coffin:
    {
        tmpl.job_type = job_type::ConstructCoffin;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::crafts:
    {
        tmpl.job_type = job_type::MakeCrafts;
        if (count_free.at(stock_item::stone) > count_free.at(stock_item::wood))
        {
            tmpl.mat_type = 0;
        }
        else
        {
            tmpl.material_category.bits.wood = 1;
        }
        break;
    }
    case stock_item::crutch:
    {
        tmpl.job_type = job_type::ConstructCrutch;
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::die:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::die);
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::door:
    {
        tmpl.job_type = job_type::ConstructDoor;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::drink:
    {
        std::map<stock_item::item, std::string> reactions;
        reactions[stock_item::drink_plant] = "BREW_DRINK_FROM_PLANT";
        reactions[stock_item::drink_fruit] = "BREW_DRINK_FROM_PLANT_GROWTH";
        reactions[stock_item::honey] = "MAKE_MEAD";
        auto score = [this, &out](std::pair<const stock_item::item, std::string> i) -> int32_t
        {
            int32_t c = count_free.at(i.first);
            df::manager_order_template count_tmpl;
            count_tmpl.job_type = job_type::CustomReaction;
            count_tmpl.reaction_name = i.second;
            c -= count_manager_orders(out, count_tmpl);
            return c;
        };
        auto max = std::max_element(reactions.begin(), reactions.end(), [score](std::pair<const stock_item::item, std::string> a, std::pair<const stock_item::item, std::string> b) -> bool { return score(a) < score(b); });
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = max->second;
        input.push_back(max->first);
        if (count_free[stock_item::barrel] > count_free[stock_item::food_storage])
        {
            input.push_back(stock_item::barrel);
        }
        else
        {
            input.push_back(stock_item::food_storage);
        }
        amount = (amount + 4) / 5; // accounts for brewer yield, but not for input stack size
        break;
    }
    case stock_item::dye:
    case stock_item::dye_seeds:
    {
        tmpl.job_type = job_type::MillPlants;
        input.push_back(stock_item::dye_plant);
        input.push_back(stock_item::bag);
        // mill a DYE plant: unpinned, DF may grind the fort's wheat instead
        int16_t mt = -1;
        int32_t have = 0;
        int32_t pid = best_mill_plant(mill_plants, dye_plants, true, mt, have);
        if (pid >= 0)
        {
            tmpl.mat_type = mt;
            tmpl.mat_index = pid;
            // a pinned order larger than the plants on hand left jobs that
            // only cancel once they were milled (hold_mill_orders)
            amount = std::min(amount, have);
        }
        break;
    }
    case stock_item::flask:
    {
        tmpl.job_type = job_type::MakeFlask;
        tmpl.material_category.bits.leather = 1;
        break;
    }
    case stock_item::floodgate:
    {
        tmpl.job_type = job_type::ConstructFloodgate;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::food_storage:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::food_storage);
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::goblet:
    {
        tmpl.job_type = job_type::MakeGoblet;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::gypsum:
    {
        if (ai.plan.should_search_for_metal || dfai_hospital_short(1) > 0)
        {
            for (auto & vein : ai.plan.map_veins)
            {
                if (is_gypsum(vein.first))
                {
                    if (ai.plan.dig_vein(out, vein.first, amount))
                    {
                        reason << "marked " << MaterialInfo(0, vein.first).toString() << " vein for excavation";
                        return;
                    }
                }
            }
        }
        reason << "could not find gypsum vein";
        return;
    }
    case stock_item::hatch_cover:
    {
        tmpl.job_type = job_type::ConstructHatchCover;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::honey:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "PRESS_HONEYCOMB";
        input.push_back(stock_item::honeycomb);
        input.push_back(stock_item::jug);
        break;
    }
    case stock_item::hive:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::hive);
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::jug:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::jug);
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::lye:
    {
        tmpl.job_type = job_type::MakeLye;
        input.push_back(stock_item::ash);
        input.push_back(stock_item::bucket);
        break;
    }
    case stock_item::meal:
    {
        // XXX fish/hunt/cook ?
        if (last_warn_food_year != *cur_year)
        {
            ai.debug(out, stl_sprintf("need %d more food", amount));
            last_warn_food_year = *cur_year;
        }
        reason << "waiting for ingredients and cooks";
        return;
    }
    case stock_item::mechanism:
    {
        tmpl.job_type = job_type::ConstructMechanisms;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::minecart:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::minecart);
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::nest_box:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::nest_box);
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::offering_place:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::offering_place);
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::paper:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "PRESS_PLANT_PAPER";
        input.push_back(stock_item::slurry);
        break;
    }
    case stock_item::pedestal:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::pedestal);
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::pick:
    {
        queue_need_weapon(out, what, num_needed(what), reason, job_skill::MINING, false, false, true);
        return;
    }
    case stock_item::pipe_section:
    {
        tmpl.job_type = job_type::MakePipeSection;
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::plaster_powder:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "MAKE_PLASTER_POWDER";
        input.push_back(stock_item::gypsum);
        input.push_back(stock_item::bag);
        break;
    }
    case stock_item::potash:
    {
        tmpl.job_type = job_type::MakePotashFromAsh;
        input.push_back(stock_item::ash);
        break;
    }
    case stock_item::quern:
    {
        tmpl.job_type = job_type::ConstructQuern;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::quire:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "MAKE_QUIRE";
        input.push_back(stock_item::paper);
        break;
    }
    case stock_item::quiver:
    {
        tmpl.job_type = job_type::MakeQuiver;
        tmpl.material_category.bits.leather = 1;
        break;
    }
    case stock_item::raw_coke:
    {
        if (ai.plan.should_search_for_metal)
        {
            for (auto vein : ai.plan.map_veins)
            {
                if (!is_raw_coke(vein.first).empty())
                {
                    if (ai.plan.dig_vein(out, vein.first, amount))
                    {
                        reason << "marked " << MaterialInfo(0, vein.first).toString() << " vein for excavation";
                        return;
                    }
                }
            }
        }
        reason << "could not find raw coke vein";
        return;
    }
    case stock_item::rope:
    {
        tmpl.job_type = job_type::MakeChain;
        // only from cloth that exists ("Make cloth rope: Needs 1 unused
        // plant cloth" 4363 times at Divedfountain), of the kind there is
        df::job_material_category kind;
        int32_t cloth = free_cloth(kind);
        if (cloth <= 0)
        {
            reason << "no free cloth for rope: ";
            queue_need(out, stock_item::cloth, amount, reason);
            return;
        }
        if (kind.bits.cloth)
            tmpl.material_category.bits.cloth = 1;
        else if (kind.bits.silk)
            tmpl.material_category.bits.silk = 1;
        else
            tmpl.material_category.bits.yarn = 1;
        amount = std::min(amount, cloth);
        break;
    }
    case stock_item::cloth:
    {
        // Weave the thread there is (nothing ever ordered weaving except
        // strange moods, so rope, bags and clothes failed by the thousand).
        // A weave takes 15000 of thread; webs must be collected first.
        int32_t plant = 0, silk = 0, yarn = 0, webs = 0;
        uint32_t fg = ai.plan.fort_group();
        for (auto i : world->items.other[items_other_id::THREAD])
        {
            if (!is_item_free(i))
                continue;
            // thread in a citizen's chest or still on the workshop that spun
            // it is not taken by a loom: Chantedink 219 cancelled "Weave
            // yarn/thread into cloth: Needs 1 unused collected ... thread"
            // ~30 times per 20000 gamelog lines on exactly those
            if (!i->flags.bits.in_job && Items::getHolderBuilding(i))
                continue;
            if (fg && Maps::getWalkableGroup(Items::getPosition(i)) != fg)
                continue;
            if (i->flags.bits.spider_web)
            {
                webs++;
                continue;
            }
            if (i->getTotalDimension() < 15000)
                continue;
            MaterialInfo mi(i);
            if (!mi.material)
                continue;
            if (mi.material->flags.is_set(material_flags::THREAD_PLANT))
                plant++;
            else if (mi.material->flags.is_set(material_flags::SILK))
                silk++;
            else if (mi.material->flags.is_set(material_flags::YARN))
                yarn++;
        }
        // the hospitals' thread comes first (sutures): keep that many
        // threads back from the loom, and make more thread when that's all
        int32_t reserve = dfai_hospital_short(0);
        if (reserve > 0)
        {
            int32_t total = plant + silk + yarn;
            int32_t keep = std::min(reserve, total);
            for (int32_t * k : {&yarn, &silk, &plant})
            {
                int32_t take = std::min(*k, keep);
                *k -= take;
                keep -= take;
            }
            reason << "keeping " << std::min(reserve, total) << " thread for the hospital; ";
        }
        int32_t best = std::max(plant, std::max(silk, yarn));
        if (best == 0)
        {
            reason << "no thread to weave";
            if (webs > 0 && !*standing_orders_auto_collect_webs)
            {
                *standing_orders_auto_collect_webs = 1;
                reason << "; web collection turned on (" << webs << " webs in reach)";
            }
            // plant fibre (pig tails, flax...) into thread
            if (count_free.count(stock_item::thread_plant) && count_free.at(stock_item::thread_plant) > 0)
            {
                df::manager_order_template proc;
                proc.job_type = job_type::ProcessPlants;
                reason << "; ";
                add_manager_order(out, proc, std::min(5, count_free.at(stock_item::thread_plant)), reason);
            }
            return;
        }
        tmpl.job_type = job_type::WeaveCloth;
        if (best == plant)
            tmpl.material_category.bits.plant = 1;
        else if (best == silk)
            tmpl.material_category.bits.silk = 1;
        else
            tmpl.material_category.bits.yarn = 1;
        amount = std::min(amount, best);
        break;
    }
    case stock_item::screw:
    {
        tmpl.job_type = job_type::MakeTrapComponent;
        tmpl.item_subtype = min_subtype_for_item(stock_item::screw);
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::slab:
    {
        tmpl.job_type = job_type::ConstructSlab;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::slurry:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "MAKE_SLURRY_FROM_PLANT";
        input.push_back(stock_item::slurry_plant);
        break;
    }
    case stock_item::soap:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "MAKE_SOAP_FROM_TALLOW";
        input.push_back(stock_item::lye);
        input.push_back(stock_item::tallow);
        break;
    }
    case stock_item::splint:
    {
        tmpl.job_type = job_type::ConstructSplint;
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::stepladder:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::stepladder);
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::table:
    {
        tmpl.job_type = job_type::ConstructTable;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::thread_seeds:
    {
        // only useful at game start, with low seeds stocks
        tmpl.job_type = job_type::ProcessPlants;
        input.push_back(stock_item::thread_plant);
        break;
    }
    case stock_item::toy:
    {
        tmpl.job_type = job_type::MakeToy;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::traction_bench:
    {
        tmpl.job_type = job_type::ConstructTractionBench;
        input.push_back(stock_item::table);
        input.push_back(stock_item::rope);
        input.push_back(stock_item::mechanism);
        break;
    }
    case stock_item::weapon_melee:
    {
        queue_need_weapon(out, what, num_needed(what), reason);
        return;
    }
    case stock_item::weapon_rack:
    {
        tmpl.job_type = job_type::ConstructWeaponRack;
        tmpl.mat_type = 0;
        break;
    }
    case stock_item::weapon_ranged:
    {
        queue_need_weapon(out, what, num_needed(what), reason, job_skill::NONE, false, true);
        return;
    }
    case stock_item::weapon_training:
    {
        queue_need_weapon(out, what, num_needed(what), reason, job_skill::NONE, true);
        return;
    }
    case stock_item::wheelbarrow:
    {
        tmpl.job_type = job_type::MakeTool;
        tmpl.item_subtype = min_subtype_for_item(stock_item::wheelbarrow);
        tmpl.material_category.bits.wood = 1;
        break;
    }
    case stock_item::wood:
    {
        amount *= 2;
        if (amount > 30)
            amount = 30;

        if (config.dfhack_handoff)
        {
            reason << "left to DFHack autochop";   // it keeps 160-200 logs
            return;
        }
        last_cutpos = cuttrees(out, amount / 6 + 1, reason);

        return;
    }
    default:
    {
        throw DFHack::Error::InvalidArgument();
    }
    }

    if (amount > 30)
        amount = 30;

    int32_t i_amount = amount;
    if (!input.empty())
    {
        for (auto i : input)
        {
            auto found = count_free.find(i);
            int32_t free_c = found == count_free.end() ? 0 : found->second;
            // what open orders already owe of a held input (ash, logs,
            // fuel) is not free for a new order (input_owed)
            int32_t owed = input_owed(i);
            int32_t c = std::max(int32_t(0), free_c - owed);
            if (c < amount)
            {
                reason << "not enough " << i;
                if (owed)
                    reason << " (" << owed << " owed to open orders)";
                i_amount = std::min(i_amount, c);
                if (Watch.Needed.count(i))
                {
                    reason << ": ";
                    queue_need(out, i, amount - c, reason);
                }
                reason << "\n";
            }
        }
    }

    if (tmpl.material_category.whole != 0)
    {
        stock_item::item matcat_item;
        if (tmpl.material_category.bits.wood)
        {
            matcat_item = stock_item::wood;
            if (what != stock_item::bed && need_more(stock_item::bed))
            {
                reason << "need more beds";
                return;
            }
        }
        else if (tmpl.material_category.bits.cloth)
        {
            matcat_item = stock_item::cloth;
        }
        else if (tmpl.material_category.bits.leather)
        {
            matcat_item = stock_item::leather;
        }
        else if (tmpl.material_category.bits.bone)
        {
            matcat_item = stock_item::bone;
        }
        else if (tmpl.material_category.bits.shell)
        {
            matcat_item = stock_item::shell;
        }
        else if (tmpl.job_type == job_type::WeaveCloth)
        {
            matcat_item = stock_item::thread; // the weave's own count of thread is in its case above
        }
        else if (tmpl.material_category.bits.silk || tmpl.material_category.bits.yarn || tmpl.material_category.bits.plant)
        {
            matcat_item = stock_item::cloth; // silk/yarn rope and bags (free_cloth counted the kind)
        }
        else
        {
            // an unknown category must never take the game down (an uncaught
            // throw here aborted DF twice)
            reason << "no stock count for this material category";
            return;
        }

        int32_t mat_amount = count_free.at(matcat_item) - count_manager_orders_matcat(tmpl.material_category, tmpl.job_type);
        if (mat_amount < amount)
        {
            reason << "not enough " << matcat_item;
            if (Watch.Needed.count(matcat_item))
            {
                reason << ": ";
                queue_need(out, matcat_item, amount - mat_amount, reason);
            }
            reason << "\n";
            i_amount = std::min(i_amount, mat_amount);
        }
    }

    amount = i_amount;

    // mason orders on plain stone: no more than the stone not already owed
    // (plain_stone_budget), so hold_input_orders never has to trim a fresh
    // order the pass it is placed
    if (amount > 0 && plain_stone_job(tmpl.job_type, tmpl.mat_type, tmpl.mat_index))
    {
        int32_t queued = count_manager_orders(out, tmpl);
        int32_t budget = plain_stone_budget();
        if (amount - queued > budget)
        {
            reason << "not enough plain stone in reach (" << budget << " left after open orders)\n";
            amount = queued + std::max(int32_t(0), budget);
        }
    }

    // brewing and other orders on empty barrels/pots: the barrel hold's
    // budget, so it never trims a fresh order (clamp_to_hold)
    clamp_to_hold(out, tmpl, input, amount, reason);

    add_manager_order(out, tmpl, amount, reason);
}

int16_t Stocks::min_subtype_for_item(stock_item::item what)
{
    // not counted yet right after a load (population runs before stocks):
    // that threw std::out_of_range from the nest-box code and crashed DF
    auto found = count_subtype.find(what);
    if (found == count_subtype.end())
        return -1;
    const auto & count = found->second;
    auto min = std::min_element(count.begin(), count.end(), [](std::pair<const int16_t, std::pair<int32_t, int32_t>> a, std::pair<const int16_t, std::pair<int32_t, int32_t>> b) -> bool
    {
        return a.second.first < b.second.first;
    });

    return min == count.end() ? -1 : min->first;
}

// make it so the stocks of 'what' decrease by 'amount'
void Stocks::queue_use(color_ostream & out, stock_item::item what, int32_t amount, std::ostream & reason)
{
    if (amount <= 0)
    {
        reason << "amount not above threshold";
        return;
    }

    // Reserves: brewing and cooking only to use up surplus plants stop once
    // the fort holds about two years of drink (40 a dwarf) or meals (25 a
    // dwarf), and the stores get drunk and eaten down (user: "at a certain
    // point, you gotta start draining those reserves" - 63,000 drinks and
    // 17,000 meals for 64 dwarves, and the brewers and cooks never stopped).
    // Real shortages still order through the stock goals.
    {
        int32_t pop = std::max(int32_t(ai.pop.citizen.size()), int32_t(10));
        if ((what == stock_item::drink_plant || what == stock_item::drink_fruit) && count_free.at(stock_item::drink) > 40 * pop)
        {
            reason << "drink reserve full (" << count_free.at(stock_item::drink) << " for " << pop << " dwarves): drinking it down";
            return;
        }
        if (what == stock_item::food_ingredients && count_free.at(stock_item::meal) > 25 * pop)
        {
            reason << "meal reserve full (" << count_free.at(stock_item::meal) << " for " << pop << " dwarves): eating it down";
            return;
        }
    }

    df::manager_order_template tmpl;
    tmpl.mat_index = -1;
    std::vector<stock_item::item> input;

    // stuff may rot/be brewed before we can process it
    auto may_rot = [&amount]()
    {
        if (amount > 10)
            amount /= 2;
        if (amount > 4)
            amount /= 2;
    };

    switch (what)
    {
    case stock_item::bag_plant:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "PROCESS_PLANT_TO_BAG";
        may_rot();
        input.push_back(stock_item::bag);
        break;
    }
    case stock_item::bone:
    {
        if (need_more(stock_item::weapon_ranged))
        {
            int32_t need_crossbow = num_needed(stock_item::weapon_ranged) - count_free.at(stock_item::weapon_ranged);
            tmpl.job_type = job_type::MakeWeapon;
            tmpl.item_subtype = min_subtype_for_item(stock_item::weapon_ranged);
            tmpl.material_category.bits.bone = 1;
            if (amount > need_crossbow)
            {
                amount = need_crossbow;
            }
        }
        else
        {
            // Bones are surplus here, not a bolt shortage: turning them into
            // training bolts with thousands already free only feeds the pile
            // (Chantedink 227-228: a bone bolt order every game week with
            // ~117000 training bolts free). Let the bones wait instead.
            auto train = count_free.find(stock_item::ammo_training);
            int32_t train_free = train == count_free.end() ? 0 : train->second;
            int32_t train_cap = 4 * num_needed(stock_item::ammo_training);
            if (train_free > train_cap)
            {
                reason << "training ammo reserve full (" << train_free << " free, cap " << train_cap << "): leaving the bones";
                return;
            }
            tmpl.job_type = job_type::MakeAmmo;
            tmpl.item_subtype = min_subtype_for_item(stock_item::ammo_training);
            tmpl.material_category.bits.bone = 1;
            may_rot();
        }
        break;
    }
    case stock_item::clay:
    {
        bool magma_kiln = false;
        for (auto kiln : world->buildings.other[buildings_other_id::FURNACE_KILN_ANY])
        {
            if (virtual_cast<df::building_furnacest>(kiln)->type == furnace_type::MagmaKiln)
            {
                magma_kiln = true;
                break;
            }
        }
        // Clay statues are surplus-only goods, and each firing in a plain
        // kiln burns a coal bar the smelt orders wait for (Faintbridges 176:
        // 467 fired statues on the map, 394 statues free, while df-ai mined
        // coal veins for fuel-gated orders). Leave the clay once the fort
        // holds one free statue per dwarf (at least 20), or while coal is
        // under the smelting gate.
        {
            int32_t pop = std::max(int32_t(ai.pop.citizen.size()), int32_t(20));
            auto st = count_free.find(stock_item::statue);
            int32_t statues = st == count_free.end() ? 0 : st->second;
            if (statues >= pop)
            {
                reason << "statue reserve full (" << statues << " free, cap " << pop << "): leaving the clay";
                return;
            }
            auto cl = count_free.find(stock_item::coal);
            int32_t coal = cl == count_free.end() ? 0 : cl->second;
            if (!magma_kiln && coal < 100)
            {
                reason << "coal kept for smelting (" << coal << " bars): leaving the clay";
                return;
            }
        }
        if (!magma_kiln)
        {
            input.push_back(stock_item::coal);
        }
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "MAKE_CLAY_STATUE";
        break;
    }
    case stock_item::cloth_nodye:
    {
        tmpl.job_type = job_type::DyeCloth;
        input.push_back(stock_item::dye);
        may_rot();
        // sized to the dye hold's budget in clamp_to_hold (a dye in a barrel
        // a hauler is filling is counted in stock but can't be taken, and
        // older Dye cloth orders are served first)
        break;
    }
    case stock_item::drink_fruit:
    case stock_item::drink_plant:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = what == stock_item::drink_plant ? "BREW_DRINK_FROM_PLANT" : "BREW_DRINK_FROM_PLANT_GROWTH";
        may_rot();

        if (count_free[stock_item::barrel] > count_free[stock_item::food_storage])
        {
            input.push_back(stock_item::barrel);
        }
        else
        {
            input.push_back(stock_item::food_storage);
        }

        if (!need_more(stock_item::drink) && (need_more(stock_item::meal) || (need_more(stock_item::barrel) && need_more(stock_item::food_storage))))
        {
            reason << "have enough drinks";
            return;
        }
        break;
    }
    case stock_item::food_ingredients:
    {
        tmpl.job_type = job_type::PrepareMeal;
        tmpl.mat_type = 4; // roasts
        amount = (amount + 4) / 5;
        if (!need_more(stock_item::meal) && (need_more(stock_item::drink) || (need_more(stock_item::barrel) && need_more(stock_item::food_storage))))
        {
            reason << "have enough meals";
            return;
        }
        break;
    }
    case stock_item::goblinite:
    {
        // make coke from bituminous coal has priority if there isn't a magma smelter
        if (world->buildings.other[buildings_other_id::FURNACE_SMELTER_MAGMA].empty() &&
            count_free.at(stock_item::raw_coke) > Watch.WatchStock.at(stock_item::raw_coke) &&
            count_free.at(stock_item::coal) < 100)
        {
            reason << "making coal instead";
            return;
        }

        tmpl.job_type = job_type::MeltMetalObject;
        if (world->buildings.other[buildings_other_id::FURNACE_SMELTER_MAGMA].empty())
        {
            input.push_back(stock_item::coal);
        }
        break;
    }
    case stock_item::honey:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "MAKE_MEAD";
        if (count_free[stock_item::barrel] > count_free[stock_item::food_storage])
        {
            input.push_back(stock_item::barrel);
        }
        else
        {
            input.push_back(stock_item::food_storage);
        }
        break;
    }
    case stock_item::honeycomb:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "PRESS_HONEYCOMB";
        input.push_back(stock_item::jug);
        break;
    }
    case stock_item::metal_ore:
    {
        queue_use_metal_ore(out, amount, reason);
        return;
    }
    case stock_item::metal_strand:
    {
        auto candy = find_free_item(stock_item::metal_strand);
        if (!candy)
        {
            reason << "could not find metal";
            return;
        }
        tmpl.job_type = job_type::ExtractMetalStrands;
        tmpl.mat_type = 0;
        tmpl.mat_index = candy->getMaterialIndex();
        break;
    }
    case stock_item::milk:
    {
        tmpl.job_type = job_type::MakeCheese;
        break;
    }
    case stock_item::mill_plant:
    {
        tmpl.job_type = job_type::MillPlants;
        may_rot();
        input.push_back(stock_item::bag);
        // Dye plants (dimple cups, redroots) mill only into dye, and an
        // unpinned order mills whatever DF finds first. With dye plants
        // most of the surplus, this buried Chantedink in dye: 6472 bags
        // held 31427 dye (need 10), every new bag went straight into the
        // mill ("Mill plants: Needs empty bag"), and the bag shortage made
        // df-ai weave cloth bags to feed it. Once dye is stocked, the
        // surplus path mills only a plant whose flour/sugar isn't a dye,
        // pinned to the most plentiful one, and pins older unpinned
        // one-time mill orders to it too.
        if (!need_more(stock_item::dye))
        {
            int16_t mt = -1;
            int32_t have = 0;
            int32_t pid = best_mill_plant(mill_plants, dye_plants, false, mt, have);
            if (pid < 0)
            {
                reason << "have enough dye (" << count_free.at(stock_item::dye) << "): no other millable plant";
                return;
            }
            tmpl.mat_type = mt;
            tmpl.mat_index = pid;
            amount = std::min(amount, have);
            for (auto mo : world->manager_orders.all)
            {
                if (mo->job_type == job_type::MillPlants && mo->frequency == workquota_frequency_type::OneTime &&
                    mo->amount_left > 0 && mo->mat_type == -1)
                {
                    mo->mat_type = mt;
                    mo->mat_index = pid;
                    mo->status.bits.validated = false;
                    mo->status.bits.active = false;
                    reason << "pinned mill order " << mo->id << " to " << world->raws.plants.all[pid]->id << " (enough dye); ";
                    ai.debug(out, stl_sprintf("stocks: mill order #%d pinned to %s: %d dye on hand", mo->id, world->raws.plants.all[pid]->id.c_str(), count_free.at(stock_item::dye)));
                }
            }
        }
        // The querns share ONE queue, so the surplus counts every one-time
        // mill order, whatever plant it is pinned to. add_manager_order only
        // subtracts orders with the same material: while dye was short this
        // path queued an UNPINNED 30, the next pass (dye enough) pinned it to
        // sweet pods, and the next dye dip queued another unpinned 30 beside
        // them. Faintbridges 198: 101 sweet pod mills queued in five orders
        // (#10056/10069/10099/10103/10105) behind the one being worked, ~4
        // milled a month (FIX_PLAN 201).
        {
            int32_t queued_other = 0;
            for (auto mo : world->manager_orders.all)
            {
                if (mo->job_type == job_type::MillPlants && mo->frequency == workquota_frequency_type::OneTime &&
                    mo->amount_left > 0 && !(mo->mat_type == tmpl.mat_type && mo->mat_index == tmpl.mat_index))
                    queued_other += mo->amount_left;
            }
            if (queued_other > 0)
            {
                amount -= queued_other;
                if (amount <= 0)
                {
                    reason << "the querns already have " << queued_other << " plants to mill in other mill orders";
                    return;
                }
            }
        }
        break;
    }
    case stock_item::raw_coke:
    {
        queue_use_raw_coke(out, amount, reason);
        return;
    }
    case stock_item::raw_fish:
    {
        tmpl.job_type = job_type::PrepareRawFish;
        may_rot();
        break;
    }
    case stock_item::rough_gem:
    {
        queue_use_gems(out, amount, reason);
        return;
    }
    case stock_item::shell:
    {
        tmpl.job_type = job_type::DecorateWith;
        tmpl.material_category.bits.shell = 1;
        may_rot();
        break;
    }
    case stock_item::skull:
    {
        // Totems are surplus-only goods (nothing in the fort uses them), so
        // like training bolts they need a cap: Faintbridges 175 held 1980
        // totems with a 15-totem order every game week (crundle skulls from
        // the pastures). Leave the skulls once the fort holds one totem per
        // dwarf (at least 20); they keep for moods and later carving.
        {
            int32_t totems = 0;
            for (auto it : world->items.other[items_other_id::TOTEM])
            {
                if (!it->flags.bits.dump && !it->flags.bits.garbage_collect)
                    totems++;
            }
            int32_t totem_cap = std::max(int32_t(ai.pop.citizen.size()), int32_t(20));
            if (totems >= totem_cap)
            {
                reason << "totem reserve full (" << totems << " on the map, cap " << totem_cap << "): leaving the skulls";
                return;
            }
        }
        tmpl.job_type = job_type::MakeTotem;
        may_rot();
        break;
    }
    case stock_item::tallow:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "MAKE_SOAP_FROM_TALLOW";
        input.push_back(stock_item::lye);
        if (!need_more(stock_item::soap))
        {
            reason << "have enough soap";
            return;
        }
        break;
    }
    case stock_item::thread_plant:
    {
        tmpl.job_type = job_type::ProcessPlants;
        may_rot();
        break;
    }
    case stock_item::wool:
    {
        tmpl.job_type = job_type::SpinThread;
        tmpl.material_category.bits.strand = 1;
        // A strand order spins hair as readily as wool, and hair thread
        // can't be woven and no stockpile takes it (it stays on the farmer's
        // workshop). Only order spinning while there is free true wool (the
        // wool count above takes [YARN] materials only), and never pin the
        // order to one wool: DF matches a SpinThread job's material against
        // the corpse piece's own material (none), so a pinned job is never
        // started (Chantedink 219-220: four pinned jobs sat unworked for half
        // a game year beside 77 free llama wool; unpinned, one was taken and
        // spun within a few game days).
        int32_t best = 0;
        for (auto i : world->items.other[items_other_id::CORPSEPIECE])
        {
            auto c = virtual_cast<df::item_corpsepiecest>(i);
            if (!c || !c->corpse_flags.bits.yarn || !is_item_free(i))
                continue;
            if (!i->flags.bits.in_job && Items::getHolderBuilding(i))
                continue;
            MaterialInfo mi(i);
            if (mi.material && mi.material->flags.is_set(material_flags::YARN))
                best++;
        }
        if (best == 0)
        {
            reason << "no wool to spin";
            return;
        }
        // orders pinned to a material (by hand, or by the run-92 build) never
        // start: unpin them
        for (auto mo : world->manager_orders.all)
        {
            if (mo->job_type == job_type::SpinThread && mo->frequency == workquota_frequency_type::OneTime &&
                mo->amount_left > 0 && mo->mat_type != -1)
            {
                mo->mat_type = -1;
                mo->mat_index = -1;
                mo->status.bits.validated = false;
                reason << "unpinned order " << mo->id << "; ";
            }
        }
        amount = std::min(amount, best);
        break;
    }
    case stock_item::written_on_quire:
    {
        tmpl.job_type = job_type::CustomReaction;
        tmpl.reaction_name = "BIND_BOOK";
        input.push_back(stock_item::book_binding);
        input.push_back(stock_item::thread);
        break;
    }
    default:
    {
        throw DFHack::Error::InvalidArgument();
    }
    }

    if (amount > 30)
        amount = 30;

    if (!input.empty())
    {
        int32_t i_amount = amount;
        for (auto i : input)
        {
            int32_t c = count_free.at(i);
            if (i_amount > c)
                i_amount = c;

            if (c < amount)
            {
                reason << "not enough " << i;
                if (Watch.Needed.count(i))
                {
                    reason << ": ";
                    queue_need(out, i, amount - c, reason);
                }
                reason << "\n";
            }
        }

        amount = i_amount;
    }

    clamp_to_hold(out, tmpl, input, amount, reason);

    add_manager_order(out, tmpl, amount, reason);
}

// cut gems
void Stocks::queue_use_gems(color_ostream & out, int32_t amount, std::ostream & reason)
{
    for (auto mo : world->manager_orders.all)
    {
        // finished (0 left) and repeating user orders don't count
        if (mo->job_type == job_type::CutGems && mo->amount_left > 0 && mo->frequency == workquota_frequency_type::OneTime)
        {
            reason << "there is already a manager order to cut gems: " << AI::describe_job(mo) << " (" << mo->amount_left << " remaining)";
            return;
        }
    }
    if (events.each_exclusive<ManagerOrderExclusive>([&reason](const ManagerOrderExclusive *excl) -> bool
    {
        if (excl->tmpl.job_type == job_type::CutGems)
        {
            reason << "there is already a manager order to cut gems: " << AI::describe_job(&excl->tmpl) << " (" << excl->amount << " remaining)";
            return true;
        }
        return false;
    }))
    {
        return;
    }

    // Keep a few rough gems uncut: strange moods ask for "rough gem" and a
    // possessed dwarf needed one after every rough gem had been cut.
    const int32_t KEEP_ROUGH = 5;
    int32_t free_rough = 0;
    for (auto i : world->items.other[items_other_id::ROUGH])
    {
        if (i->getMaterial() == 0 && is_item_free(i))
            free_rough++;
    }
    if (free_rough <= KEEP_ROUGH)
    {
        reason << "keeping the last " << free_rough << " rough gems for strange moods";
        return;
    }
    amount = std::min(amount, free_rough - KEEP_ROUGH);

    df::item *base = nullptr;
    for (auto i : world->items.other[items_other_id::ROUGH])
    {
        if (i->getMaterial() == 0 && is_item_free(i))
        {
            base = i;
            break;
        }
    }
    if (!base)
    {
        reason << "could not find rough gems to cut";
        return;
    }

    int32_t this_amount = 0;
    for (auto i : world->items.other[items_other_id::ROUGH])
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

    df::manager_order_template tmpl;
    tmpl.job_type = job_type::CutGems;
    tmpl.item_type = item_type::NONE;
    tmpl.item_subtype = -1;
    tmpl.mat_type = base->getMaterial();
    tmpl.mat_index = base->getMaterialIndex();

    add_manager_order(out, tmpl, amount, reason);
}
