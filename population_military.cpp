#include "ai.h"
#include <fstream>
#include <map>
#include <set>
#include "exclusive_callback.h"
#include "population.h"
#include "plan.h"
#include "debug.h"

#include "modules/Burrows.h"
#include "modules/Buildings.h"
#include "modules/Items.h"
#include "modules/Materials.h"
#include "df/inorganic_raw.h"
#include "df/items_other_id.h"
#include "modules/Military.h"
#include "modules/Maps.h"
#include "TileTypes.h"
#include "df/building_doorst.h"
#include "df/building_floodgatest.h"
#include "df/building_hatchst.h"
#include "modules/Units.h"
#include "modules/World.h"
#include <sstream>

#include "df/entity_material_category.h"
#include "df/entity_position.h"
#include "df/entity_position_assignment.h"
#include "df/entity_uniform.h"
#include "df/entity_uniform_item.h"
#include "df/equip_infost.h"
#include "df/historical_entity.h"
#include "df/historical_figure.h"
#include "df/histfig_entity_link_positionst.h"
#include "df/history_event_add_hf_entity_linkst.h"
#include "df/item_weaponst.h"
#include "df/itemdef_ammost.h"
#include "df/itemdef_weaponst.h"
#include "df/job.h"
#include "df/job_item.h"
#include "df/job_item_ref.h"
#include "df/mood_type.h"
#include "modules/Job.h"
#include "df/job_list_link.h"
#include "df/map_block.h"
#include "df/military_routinest.h"
#include "df/alert_state_infost.h"
#include "df/squad_routine_schedulest.h"
#include "df/occupation.h"
#include "df/squad.h"
#include "df/creature_raw.h"
#include "df/caste_raw.h"
#include "df/squad_ammo_spec.h"
#include "df/job_skill.h"
#include "df/job_skill_class.h"
#include "df/unit_soul.h"
#include "df/unit_preference.h"
#include "df/unit_personality.h"
#include "df/unit_skill.h"
#include "df/squad_order_kill_listst.h"
#include "df/unit_wound.h"
#include "df/squad_barracks_infost.h"
#include "df/squad_position_equipmentst.h"
#include "df/squad_order_movest.h"
#include "df/squad_position.h"
#include "df/squad_uniform_spec.h"
#include "df/plotinfost.h"
#include "df/uniform_category.h"
#include "df/unit_misc_trait.h"
#include "df/world.h"
#include "df/squad_barracks_infost.h"
#include "df/civzone_type.h"
#include "df/buildings_other_id.h"
#include "df/squad_use_flags.h"
#include "df/building_civzonest.h"
#include "df/general_ref.h"
#include "df/building_squad_infost.h"
#include "df/alert_statest.h"
#include "df/burrow.h"
#include "df/weapon_flags.h"
#include "df/squad_schedule_entry.h"
#include "df/squad_schedule_order.h"
#include "df/squad_schedulest.h"
#include "df/squad_order_trainst.h"
#include "df/squad_month_positionst.h"
#include "df/unit_relationship_type.h"
#include "df/unit_inventory_item.h"
#include "stocks.h"

REQUIRE_GLOBAL(cur_year);
REQUIRE_GLOBAL(cur_year_tick);
REQUIRE_GLOBAL(hist_event_next_id);
REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

// A squad's name for the log: DF 53 squads usually have no translated name,
// so the log read "Ordering squad  to kill": use the alias, else the name,
// else what the game shows ("Kivish's Squad", after the leader).
static std::string squad_label(df::squad *squad)
{
    if (!squad)
        return "a squad";
    if (!squad->alias.empty())
        return squad->alias;
    std::string nm = AI::describe_name(squad->name, true);
    if (!nm.empty())
        return nm;
    for (auto pos : squad->positions)
    {
        if (!pos || pos->occupant == -1)
            continue;
        auto hf = df::historical_figure::find(pos->occupant);
        if (hf && !hf->name.first_name.empty())
        {
            std::string first = hf->name.first_name;
            first[0] = toupper(first[0]);
            return first + "'s Squad";
        }
    }
    return "squad " + std::to_string(squad->id);
}

// How many soldiers the draft puts in one squad before it opens a new one
// (DF gives every squad 10 places; df-ai fills smaller squads in a small
// army). The draft (find_good_squad) and merge_small_squads must use the SAME
// cap: run 309 found merge counting DF's 10 places as room while the draft
// counted only up to this cap, so every game day merge disbanded a 1-3
// soldier squad "into squads with room" and the draft, seeing every squad
// full, created a new one (Furynet 100-104: 115 squads created, 111
// disbanded, the same captains made and unmade each day).
static int32_t draft_squad_size(int32_t num_soldiers)
{
    int32_t squad_size = 10;
    if (num_soldiers < 4 * 8)
        squad_size = 8;
    if (num_soldiers < 4 * 6)
        squad_size = 6;
    if (num_soldiers < 3 * 4)
        squad_size = 4;
    return squad_size;
}

// How many soldiers the draft can still put in this squad: empty places 1..n
// (the draft's own slot search), plus the leader's place 0 while its post is
// vacant (no holder, or a dead one), which Run fills through appoint_leader.
// find_good_squad and merge_small_squads both use it. Run 545: 3 squads had
// only place 0 empty (their captains released off the map); merge counted
// those 3 as room and disbanded a 3-soldier squad every game day, while the
// draft saw no room and made a new squad for the same 3 (Faintbridges
// 196-06-05..14, squads 189-199, one new captain a day).
static int32_t draft_room(df::squad *sq, int32_t cap)
{
    if (!sq || sq->positions.empty())
        return 0;
    int32_t members = 0, empty = 0;
    for (size_t i = 0; i < sq->positions.size(); i++)
    {
        auto p = sq->positions[i];
        if (p && p->occupant != -1)
            members++;
        else if (i > 0)
            empty++;
    }
    auto p0 = sq->positions[0];
    if (!p0 || p0->occupant == -1)
    {
        auto fe = plotinfo->main.fortress_entity;
        for (auto asn : fe->positions.assignments)
        {
            if (asn->id != sq->leader_assignment)
                continue;
            auto hf = df::historical_figure::find(asn->histfig);
            if (!hf || hf->died_year != -1)
                empty++;
            break;
        }
    }
    int32_t left = std::min(cap, int32_t(sq->positions.size())) - members;
    return std::max(0, std::min(left, empty));
}

// In DF 0.47 these exclusive callbacks drove the military screen with
// simulated keypresses. In v50+ they edit squads directly through DFHack's
// Military module and the underlying structures.
// A squad whose uniform names a ranged weapon (any position's weapon spec:
// an open "ranged" choice, or a weapon subtype that shoots). The game's own
// "Crossbows, metal armor" uniform names the crossbow subtype with
// indiv_choice 0, so a test on indiv_choice.ranged alone missed it and those
// squads were set up with NO ammunition (Furynet 105: 3 crossbow squads, 24
// crossbows carried, 0 bolts; a forgotten beast then got melee squads only,
// "no squad with ammunition at home", and killed 27 dwarves).
static bool squad_uniform_ranged(df::squad *sq)
{
    if (!sq)
        return false;
    for (auto pos : sq->positions)
    {
        if (!pos)
            continue;
        for (auto spec : pos->equipment.uniform[uniform_category::weapon])
        {
            if (!spec)
                continue;
            if (spec->indiv_choice.bits.ranged)
                return true;
            if (spec->item_type == item_type::WEAPON && spec->item_subtype >= 0)
                if (auto def = df::itemdef_weaponst::find(spec->item_subtype))
                    if (def->skill_ranged != job_skill::NONE)
                        return true;
        }
    }
    return false;
}

// Metal bolts are for killing, bone and wood bolts for training (user).
// Returns false when the civilization knows no bolt.
static bool add_bolt_specs(df::squad *squad)
{
    int16_t bolt_subtype = -1;
    for (auto subtype : plotinfo->main.fortress_entity->resources.ammo_type)
    {
        auto def = df::itemdef_ammost::find(subtype);
        if (def && def->ammo_class == "BOLT")
        {
            bolt_subtype = subtype;
            break;
        }
    }
    if (bolt_subtype == -1)
        return false;
    auto spec = [&](df::entity_material_category mat, int32_t amount, bool combat)
    {
        auto ammo = new df::squad_ammo_spec();
        ammo->item_type = item_type::AMMO;
        ammo->item_subtype = bolt_subtype;
        ammo->material_class = mat;
        // Any material: BOTH -1. A default-built spec has
        // matindex 0, and DF then only hands out inorganic 0
        // (iron) bolts, never copper, silver, bone or wood.
        ammo->mattype = -1;
        ammo->matindex = -1;
        ammo->amount = amount;
        ammo->flags.bits.use_combat = combat;
        ammo->flags.bits.use_training = !combat;
        squad->ammo.ammunition.push_back(ammo);
    };
    spec(entity_material_category::AmmoMetal, 300, true);
    spec(entity_material_category::Bone, 200, false);
    spec(entity_material_category::Wood, 200, false);
    squad->ammo.update.bits.ammo = 1;
    plotinfo->equipment.update.bits.ammo = 1;
    return true;
}

class MilitarySetupExclusive : public ExclusiveCallback
{
protected:
    AI & ai;
    std::list<int32_t> units;

    typedef typename std::vector<df::unit *>::const_iterator unit_iterator;
    MilitarySetupExclusive(AI & ai, const std::string & description, unit_iterator begin, unit_iterator end) : ExclusiveCallback(description, 2), ai(ai), units()
    {
        for (auto it = begin; it != end; it++)
        {
            units.push_back((*it)->id);
        }
    }
    virtual void Run(color_ostream & out)
    {
        if (!plotinfo->main.fortress_entity)
        {
            return;
        }

        while (!units.empty())
        {
            Run(out, units.front());

            units.pop_front();
        }
    }
    virtual void Run(color_ostream & out, int32_t unit_id) = 0;

    static df::unit *position_unit(df::squad_position *pos)
    {
        if (!pos)
        {
            return nullptr;
        }
        auto fig = df::historical_figure::find(pos->occupant);
        return fig ? df::unit::find(fig->unit_id) : nullptr;
    }

    static void flag_equipment_update(df::squad *squad)
    {
        df::equipment_update update;
        update.bits.weapon = 1;
        update.bits.armor = 1;
        update.bits.shoes = 1;
        update.bits.shield = 1;
        update.bits.helm = 1;
        update.bits.gloves = 1;
        update.bits.ammo = 1;
        update.bits.pants = 1;
        update.bits.backpack = 1;
        update.bits.quiver = 1;
        update.bits.flask = 1;
        if (squad)
        {
            squad->ammo.update.whole |= update.whole;
        }
        plotinfo->equipment.update.whole |= update.whole;
    }

public:
    class Draft;
    class Dismiss;
    class UnequipTool;
};

class MilitarySetupExclusive::Draft : public MilitarySetupExclusive
{
public:
    Draft(AI & ai, unit_iterator begin, unit_iterator end) : MilitarySetupExclusive(ai, "military - draft", begin, end)
    {
    }

    static int32_t count_members(df::squad *squad)
    {
        return int32_t(std::count_if(squad->positions.begin(), squad->positions.end(), [](df::squad_position *pos) -> bool { return pos && pos->occupant != -1; }));
    }

    df::squad *find_good_squad(int32_t squad_size)
    {
        for (auto sqid : plotinfo->main.fortress_entity->squads)
        {
            auto squad = df::squad::find(sqid);
            if (!squad || squad->entity_id != plotinfo->main.fortress_entity->id)
            {
                continue;
            }
            // Run fills places 1..n, and the leader's place 0 only through
            // appoint_leader while the post is vacant: a squad whose only
            // empty place is a post with a living holder is full for a
            // draftee. Run 320: captain-of-the-guard squad 143 (9 soldiers,
            // place 0 empty) was picked every ~250 ticks and logged "Failed
            // to recruit ... no free position" ~1500 times. draft_room holds
            // both rules.
            if (draft_room(squad, squad_size) > 0)
            {
                return squad;
            }
        }

        return nullptr;
    }

    // Find (or create) a squad-leading position assignment that has no squad
    // yet. Returns nullptr if nobody can appoint a new squad leader.
    df::entity_position_assignment *find_vacant_squad_assignment(color_ostream & out)
    {
        auto entity = plotinfo->main.fortress_entity;

        for (auto asn : entity->positions.assignments)
        {
            if (asn->squad_id != -1)
            {
                continue;
            }
            auto pos = binsearch_in_vector(entity->positions.own, asn->position_id);
            if (pos && pos->squad_size > 0)
            {
                return asn;
            }
        }

        // No vacant squad slot. Create a new assignment for a squad-leading
        // position that is filled "as needed" (eg. militia captain), provided
        // that whoever appoints that position is present.
        for (size_t i = 0; i < entity->positions.own.size(); i++)
        {
            auto pos = entity->positions.own.at(i);
            if (pos->squad_size <= 0 || pos->number != -1)
            {
                continue;
            }

            bool can_appoint = pos->appointed_by.empty();
            for (auto appointer_id : pos->appointed_by)
            {
                for (auto asn : entity->positions.assignments)
                {
                    if (asn->position_id == appointer_id && asn->histfig != -1)
                    {
                        can_appoint = true;
                        break;
                    }
                }
            }
            if (!can_appoint)
            {
                continue;
            }

            df::entity_position_assignment *model = nullptr;
            for (auto asn : entity->positions.assignments)
            {
                if (asn->position_id == pos->id)
                {
                    model = asn;
                    break;
                }
            }

            // Every id field starts at -1, as in the game's own assignments
            // (and population_nobles.cpp). A bare new left them at 0, and
            // assigned_army_controller_id 0 sent each new militia captain off
            // the map into worldgen army controller 0 for good: still counted
            // as fort population, so Faintbridges sat at the strict cap of
            // 200 with 185 dwarves home (15 ghost captains, 15 more at each
            // earlier fort of the world).
            auto asn = new df::entity_position_assignment();
            asn->id = entity->positions.next_assignment_id++;
            asn->histfig = -1;
            asn->histfig2 = -1;
            asn->position_id = pos->id;
            asn->position_vector_idx = int32_t(i);
            asn->squad_id = -1;
            asn->st_id = -1;
            asn->ab_id = -1;
            asn->vassal_of_entity_id = -1;
            asn->vassal_of_position_profile_id = -1;
            asn->assigned_army_controller_id = -1;
            asn->temp = 0;
            if (model)
            {
                asn->flags = model->flags;
            }
            else
            {
                asn->flags.set(entity_position_profile_flags::active);
            }
            entity->positions.assignments.push_back(asn);

            ai.debug(out, "Created new " + pos->name[0] + " position for a new squad.");
            return asn;
        }

        return nullptr;
    }

    // Make the unit the leader (position 0) of the squad by appointing it to
    // the squad's leading noble position, as the military screen would.
    bool appoint_leader(color_ostream & out, df::squad *squad, df::unit *u)
    {
        auto entity = plotinfo->main.fortress_entity;
        auto hf = df::historical_figure::find(u->hist_figure_id);
        if (!hf || u->military.squad_id != -1)
        {
            return false;
        }

        df::entity_position_assignment *asn = nullptr;
        size_t asn_idx = 0;
        for (size_t i = 0; i < entity->positions.assignments.size(); i++)
        {
            if (entity->positions.assignments.at(i)->id == squad->leader_assignment)
            {
                asn = entity->positions.assignments.at(i);
                asn_idx = i;
                break;
            }
        }
        if (!asn)
        {
            ai.debug(out, "[ERROR] Cannot find leader assignment for squad " + squad_label(squad));
            return false;
        }

        if (squad->positions.empty())
        {
            return false;
        }

        auto old_hf = df::historical_figure::find(asn->histfig);
        if (old_hf && old_hf->died_year == -1)
        {
            // The position already has a living holder (eg. an existing
            // militia commander): seat them instead of replacing them.
            auto holder = df::unit::find(old_hf->unit_id);
            if (holder && holder->military.squad_id == -1 && Units::isAlive(holder))
            {
                auto pos = squad->positions.at(0);
                if (!pos)
                {
                    pos = squad->positions.at(0) = df::allocate<df::squad_position>();
                }
                pos->occupant = old_hf->id;
                holder->military.squad_id = squad->id;
                holder->military.squad_position = 0;
                flag_equipment_update(squad);
                ai.debug(out, "Seating existing " + AI::describe_unit(holder) + " as leader of " + squad_label(squad));
            }
            return false;
        }

        if (old_hf)
        {
            for (size_t j = 0; j < old_hf->entity_links.size(); j++)
            {
                auto link = virtual_cast<df::histfig_entity_link_positionst>(old_hf->entity_links.at(j));
                if (link && link->assignment_id == asn->id && link->entity_id == entity->id)
                {
                    vector_erase_at(old_hf->entity_links, j);
                    // not freed: DFHack 53.14+ refuses to free pool-allocated game objects
                    break;
                }
            }
            asn->histfig2 = old_hf->id;
        }

        asn->histfig = hf->id;

        auto link = df::allocate<df::histfig_entity_link_positionst>();
        link->entity_id = entity->id;
        link->link_strength = 100;
        link->assignment_id = asn->id;
        link->assignment_vector_idx = int32_t(asn_idx);
        link->start_year = *cur_year;
        hf->entity_links.push_back(link);

        auto event = df::allocate<df::history_event_add_hf_entity_linkst>();
        event->year = *cur_year;
        event->seconds = *cur_year_tick;
        event->id = (*hist_event_next_id)++;
        event->civ = entity->id;
        event->histfig = hf->id;
        event->link_type = histfig_entity_link_type::POSITION;
        event->position_id = asn->position_id;
        event->appointer_hfid = -1;
        event->promise_to_hfid = -1;
        world->history.events.push_back(event);

        auto pos = squad->positions.at(0);
        if (!pos)
        {
            pos = squad->positions.at(0) = df::allocate<df::squad_position>();
        }
        pos->occupant = hf->id;

        u->military.squad_id = squad->id;
        u->military.squad_position = 0;

        flag_equipment_update(squad);

        return true;
    }

    virtual void Run(color_ostream & out, int32_t unit_id)
    {
        auto u = df::unit::find(unit_id);
        if (!u || u->military.squad_id != -1)
        {
            return;
        }

        int32_t num_soldiers = int32_t(units.size());
        int32_t num_squads = 0;
        for (auto sqid : plotinfo->main.fortress_entity->squads)
        {
            if (auto squad = df::squad::find(sqid))
            {
                num_soldiers += count_members(squad);
                num_squads++;
            }
        }

        int32_t squad_size = draft_squad_size(num_soldiers);

        df::squad *selected_squad = find_good_squad(squad_size);

        if (!selected_squad)
        {
            ai.debug(out, "Creating new squad...");

            auto asn = find_vacant_squad_assignment(out);
            if (!asn)
            {
                ai.debug(out, "[ERROR] We have no military commander and nobody is able to appoint one.");
                return;
            }

            selected_squad = Military::makeSquad(asn->id);
            if (!selected_squad)
            {
                ai.debug(out, "[ERROR] Failed to create a new squad.");
                return;
            }

            ApplyUniform(out, selected_squad, SelectOrCreateUniform(out, size_t(num_squads)));
        }

        ai.debug(out, "Selecting squad: " + AI::describe_name(selected_squad->name, true));

        bool has_leader = false;
        if (!selected_squad->positions.empty())
        {
            auto leader = position_unit(selected_squad->positions.at(0));
            has_leader = leader && Units::isAlive(leader);
        }

        if (!has_leader)
        {
            if (!ai.pop.resident.count(unit_id))
            {
                if (appoint_leader(out, selected_squad, u))
                {
                    ai.debug(out, "Recruiting new squad leader: " + AI::describe_unit(u));
                    return;
                }
            }
            else
            {
                // Mercenaries can't lead squads.
                // Move an existing citizen soldier into this squad as the leader.
                bool reassigned = false;
                for (auto sqid : plotinfo->main.fortress_entity->squads)
                {
                    auto squad = df::squad::find(sqid);
                    if (!squad || squad == selected_squad)
                    {
                        continue;
                    }

                    for (auto pos : squad->positions)
                    {
                        auto other = position_unit(pos);
                        if (!other || ai.pop.resident.count(other->id) || other->military.squad_position == 0)
                        {
                            continue;
                        }

                        ai.debug(out, "Reassigning " + AI::describe_unit(other) + " from " + squad_label(squad) + " to lead new squad " + AI::describe_name(selected_squad->name, true));
                        Military::removeFromSquad(other->id);
                        reassigned = appoint_leader(out, selected_squad, other);
                        break;
                    }

                    if (reassigned)
                    {
                        break;
                    }
                }

                if (!reassigned)
                {
                    ai.debug(out, "[WARNING] Could not find an existing soldier to lead squad: " + AI::describe_name(selected_squad->name, true));
                }
            }
        }

        // Military::addToSquad cannot fill the leader slot and does not
        // bounds-check its automatic slot search, so pick a slot ourselves.
        int32_t free_slot = -1;
        for (size_t i = 1; i < selected_squad->positions.size(); i++)
        {
            auto pos = selected_squad->positions.at(i);
            if (!pos || pos->occupant == -1)
            {
                free_slot = int32_t(i);
                break;
            }
        }

        if (free_slot != -1 && Military::addToSquad(unit_id, selected_squad->id, free_slot))
        {
            ai.debug(out, "Recruiting new squad member: " + AI::describe_unit(u));
        }
        else
        {
            ai.debug(out, "Failed to recruit " + AI::describe_unit(u) + ": no free position in " + AI::describe_name(selected_squad->name, true));
        }
    }

    df::entity_uniform *SelectOrCreateUniform(color_ostream & out, size_t existing_squad_count)
    {
        auto entity = plotinfo->main.fortress_entity;
        bool ranged = existing_squad_count % 3 == 1;

        df::uniform_indiv_choice indiv_choice;
        if (ranged)
        {
            indiv_choice.bits.ranged = 1;
        }
        else
        {
            indiv_choice.bits.melee = 1;
        }

        // The owner picks the game's built-in uniforms and leaves the
        // material open; dwarves wear the best in stock and move up to steel
        // by themselves.
        {
            const char *want = ranged ? "Crossbows, metal armor" : "Melee, metal armor";
            for (auto u : entity->uniforms)
            {
                if (u && u->name == want)
                {
                    ai.debug(out, std::string("Selected the game's uniform for squad: ") + want);
                    return u;
                }
            }
        }

        auto check_uniform_item = [](df::entity_uniform *u, df::uniform_category cat, df::item_type item_type, df::entity_material_category mat_class = entity_material_category::Armor, df::uniform_indiv_choice indiv_choice = df::uniform_indiv_choice()) -> bool
        {
            return u->uniform_item_types[cat].size() == 1 && u->uniform_item_types[cat].at(0) == item_type && u->uniform_item_info[cat].size() == 1 && u->uniform_item_info[cat].at(0)->material_class == mat_class && u->uniform_item_info[cat].at(0)->indiv_choice.whole == indiv_choice.whole;
        };

        auto selected = std::find_if(entity->uniforms.begin(), entity->uniforms.end(), [&](df::entity_uniform *u) -> bool
        {
            return u->flags.bits.exact_matches && !u->flags.bits.replace_clothing &&
                check_uniform_item(u, uniform_category::body, item_type::ARMOR) &&
                check_uniform_item(u, uniform_category::head, item_type::HELM) &&
                check_uniform_item(u, uniform_category::pants, item_type::PANTS) &&
                check_uniform_item(u, uniform_category::gloves, item_type::GLOVES) &&
                check_uniform_item(u, uniform_category::shoes, item_type::SHOES) &&
                check_uniform_item(u, uniform_category::shield, item_type::SHIELD) &&
                check_uniform_item(u, uniform_category::weapon, item_type::WEAPON, entity_material_category::None, indiv_choice);
        });

        if (selected != entity->uniforms.end())
        {
            ai.debug(out, "Selected uniform for squad: " + (*selected)->name);
            return *selected;
        }

        auto uniform = new df::entity_uniform();
        uniform->id = entity->next_uniform_id++;
        uniform->type = entity_uniform_type::None;
        uniform->name = ranged ? "Heavy ranged" : "Heavy melee";
        uniform->flags.bits.exact_matches = 1;
        uniform->flags.bits.replace_clothing = 0;

        auto add_uniform_part = [&](df::uniform_category cat, df::item_type type)
        {
            auto info = new df::entity_uniform_item();
            info->mattype = -1;
            info->matindex = -1; // default 0 = one specific material; nothing matched
            // The game's own templates hold -1 in all of these (probe run
            // 544); a bare new leaves 0 = colour AMBER, art image chunk 0,
            // and ApplyUniform copies item_color into every squad spec.
            info->item_color = -1;
            info->image_thread_color = -1;
            info->art_image_id = -1;
            info->art_image_subid = -1;
            if (type == item_type::WEAPON)
            {
                info->material_class = entity_material_category::None;
                info->indiv_choice = indiv_choice;
                if (ranged)
                {
                    // a crossbow, like the game's "Crossbows" uniforms: an
                    // open "any ranged" choice left marksdwarves with none
                    for (auto st : entity->resources.weapon_type)
                    {
                        auto def = df::itemdef_weaponst::find(st);
                        if (def && def->skill_ranged != job_skill::NONE && def->ranged_ammo == "BOLT")
                        {
                            uniform->uniform_item_types[cat].push_back(type);
                            uniform->uniform_item_subtypes[cat].push_back(st);
                            info->indiv_choice.whole = 0;
                            uniform->uniform_item_info[cat].push_back(info);
                            return;
                        }
                    }
                }
            }
            else
            {
                info->material_class = entity_material_category::Armor;
            }
            uniform->uniform_item_types[cat].push_back(type);
            uniform->uniform_item_subtypes[cat].push_back(-1);
            uniform->uniform_item_info[cat].push_back(info);
        };

        add_uniform_part(uniform_category::body, item_type::ARMOR);
        add_uniform_part(uniform_category::head, item_type::HELM);
        add_uniform_part(uniform_category::pants, item_type::PANTS);
        add_uniform_part(uniform_category::gloves, item_type::GLOVES);
        add_uniform_part(uniform_category::shoes, item_type::SHOES);
        add_uniform_part(uniform_category::shield, item_type::SHIELD);
        add_uniform_part(uniform_category::weapon, item_type::WEAPON);

        entity->uniforms.push_back(uniform);

        ai.debug(out, ranged ? "Created new uniform for ranged squad." : "Created new uniform for melee squad.");

        return uniform;
    }

    // Copy an entity uniform template into every position of a squad, which
    // is what selecting a uniform when creating a squad does in the game.
    void ApplyUniform(color_ostream & out, df::squad *squad, df::entity_uniform *uniform)
    {
        if (!uniform)
        {
            return;
        }

        bool ranged = false;

        for (auto pos : squad->positions)
        {
            if (!pos)
            {
                continue;
            }

            FOR_ENUM_ITEMS(uniform_category, cat)
            {
                // DF 53 added NONE = -1 to this enum; it is not a valid array index.
                if (cat < 0)
                    continue;
                auto & specs = pos->equipment.uniform[cat];
                if (!specs.empty())
                {
                    // don't touch a uniform that was already set up
                    continue;
                }

                for (size_t i = 0; i < uniform->uniform_item_types[cat].size(); i++)
                {
                    auto info = vector_get(uniform->uniform_item_info[cat], i);
                    auto spec = new df::squad_uniform_spec();
                    spec->item = -1;
                    spec->item_type = uniform->uniform_item_types[cat].at(i);
                    spec->item_subtype = vector_get(uniform->uniform_item_subtypes[cat], i, int16_t(-1));
                    if (info)
                    {
                        spec->material_class = info->material_class;
                        spec->mattype = info->mattype;
                        spec->matindex = info->mattype == -1 ? -1 : info->matindex;
                        spec->color = info->item_color;
                        spec->indiv_choice = info->indiv_choice;
                        if (info->indiv_choice.bits.ranged)
                        {
                            ranged = true;
                        }
                    }
                    specs.push_back(spec);
                }
            }

            pos->equipment.flags = uniform->flags;
        }

        ranged = ranged || squad_uniform_ranged(squad);

        // Metal bolts are for killing, bone and wood bolts for training (user).
        // Squads set up before that rule had one any-material spec for both:
        // swap it for the split ones.
        if (ranged && squad->ammo.ammunition.size() == 1 && squad->ammo.ammunition[0]->material_class == entity_material_category::None)
        {
            delete squad->ammo.ammunition[0];
            squad->ammo.ammunition.clear();
        }
        if (ranged && squad->ammo.ammunition.empty())
        {
            // Give marksdwarves some bolts: metal to fight with, bone and wood to train with.
            add_bolt_specs(squad);
        }

        flag_equipment_update(squad);

        ai.debug(out, "Assigned uniform " + uniform->name + " to squad " + squad_label(squad));
    }

    static bool compare(const df::unit *a, const df::unit *b)
    {
        return Population::unit_totalxp(a) < Population::unit_totalxp(b);
    }
};

class MilitarySetupExclusive::Dismiss : public MilitarySetupExclusive
{
public:
    Dismiss(AI & ai, unit_iterator begin, unit_iterator end) : MilitarySetupExclusive(ai, "military - dismiss", begin, end)
    {
    }

    virtual void Run(color_ostream & out, int32_t unit_id)
    {
        auto u = df::unit::find(unit_id);
        if (!u)
        {
            return;
        }

        auto squad = df::squad::find(u->military.squad_id);
        if (!squad)
        {
            ai.debug(out, "[ERROR] Cannot find squad for unit: " + AI::describe_unit(u));
            return;
        }

        if (!Military::removeFromSquad(unit_id) && u->military.squad_id != -1)
        {
            ai.debug(out, "[ERROR] Cannot remove unit from squad: " + AI::describe_unit(u));
            return;
        }

        flag_equipment_update(squad);

        ai.debug(out, "Dismissed " + AI::describe_unit(u) + " from " + squad_label(squad));
    }

    static bool compare(const df::unit *a, const df::unit *b)
    {
        return Population::unit_totalxp(a) > Population::unit_totalxp(b);
    }
};

class MilitarySetupExclusive::UnequipTool : public MilitarySetupExclusive
{
public:
    UnequipTool(AI & ai, unit_iterator begin, unit_iterator end) : MilitarySetupExclusive(ai, "military - unequip tool", begin, end)
    {
    }

    virtual void Run(color_ostream & out, int32_t unit_id)
    {
        auto u = df::unit::find(unit_id);
        if (!u)
        {
            return;
        }

        auto squad = df::squad::find(u->military.squad_id);
        if (!squad)
        {
            ai.debug(out, "[ERROR] Cannot find squad for unit: " + AI::describe_unit(u));
            return;
        }

        auto position = vector_get(squad->positions, size_t(u->military.squad_position));
        if (!position || position->occupant != u->hist_figure_id)
        {
            ai.debug(out, "[ERROR] Cannot find unit in squad: " + AI::describe_unit(u));
            return;
        }

        for (auto spec : position->equipment.uniform[uniform_category::weapon])
        {
            for (size_t i = 0; i < spec->assigned.size(); i++)
            {
                auto item_id = spec->assigned.at(i);
                auto weapon = virtual_cast<df::item_weaponst>(df::item::find(item_id));

                if (!weapon)
                {
                    continue;
                }
                if (weapon->subtype->flags.is_set(weapon_flags::TRAINING))
                {
                    continue;
                }
                if (weapon->subtype->skill_melee != job_skill::AXE && weapon->subtype->skill_melee != job_skill::MINING)
                {
                    continue;
                }

                int16_t replacement = SelectReplacementWeaponType(out);
                if (replacement == -1)
                {
                    ai.debug(out, "Cannot confiscate " + AI::describe_item(weapon) + " from " + AI::describe_unit(u) + ": no replacement weapon type.");
                    continue;
                }

                ai.debug(out, "Confiscating " + AI::describe_item(weapon) + " from " + AI::describe_unit(u) + ": item needed for civilian labor.");

                // Same steps as DFHack's gui/choose-weapons script.
                spec->item = -1;
                spec->item_type = item_type::WEAPON;
                spec->item_subtype = replacement;
                spec->indiv_choice.whole = 0;

                vector_erase_at(spec->assigned, i);
                i--;
                erase_from_vector(position->equipment.assigned_items, item_id);
                if (erase_from_vector(plotinfo->equipment.items_assigned[item_type::WEAPON], item_id))
                {
                    insert_into_vector(plotinfo->equipment.items_unassigned[item_type::WEAPON], item_id);
                }
                plotinfo->equipment.update.bits.weapon = 1;
                u->uniform.pickup_flags.bits.update = 1;
            }
        }
    }

    int16_t SelectReplacementWeaponType(color_ostream & out)
    {
        int16_t best = -1;
        int32_t best_score = 0;
        std::string name;

        // Weapon types our civilization can make, rather than the list from
        // the (removed) military equipment screen. These are never foreign.
        for (auto subtype : plotinfo->main.fortress_entity->resources.weapon_type)
        {
            auto def = df::itemdef_weaponst::find(subtype);
            if (!def)
            {
                continue;
            }
            if (def->skill_ranged != job_skill::NONE)
            {
                continue;
            }
            if (def->skill_melee == job_skill::AXE || def->skill_melee == job_skill::MINING)
            {
                continue;
            }
            if (def->flags.is_set(weapon_flags::TRAINING))
            {
                continue;
            }

            int32_t score = 0;
            auto & in_stock_map = ai.stocks.count_subtype[stock_item::weapon_melee];
            auto in_stock = in_stock_map.find(subtype);
            if (in_stock != in_stock_map.end())
            {
                score = in_stock->second.first;
            }
            score = (score + 1) * 2;
            if (best_score < score)
            {
                best = subtype;
                best_score = score;
                name = def->name;
            }
        }

        if (best != -1)
        {
            ai.debug(out, "Assigning weapon type " + name + " instead.");
        }

        return best;
    }
};

// DF 53 did not hand weapons to some df-ai squads (8 soldiers fought a
// forgotten beast barehanded with 8 free maces in the stockpile). Assign a
// free weapon directly, the way the squad equipment screen does.
// the soldier can fight with this weapon: it exists, is a real weapon (not
// a training one), and nobody else holds it (a dead soldier's hand, a goblin)
static bool weapon_usable_by(df::item *it, df::unit *u)
{
    auto w = virtual_cast<df::item_weaponst>(it);
    if (!w || !w->subtype || w->flags.bits.garbage_collect || w->flags.bits.removed)
        return false;
    if (w->subtype->flags.is_set(weapon_flags::TRAINING))
        return false;
    df::item *outer = w;
    df::unit *h = Items::getHolderUnit(w);
    if (!h)
        if (auto c = Items::getContainer(w))
            h = Items::getHolderUnit(c), outer = c;
    if (!h || h == u)
        return true;
    // a hauler carrying it (to the soldier or a stockpile) doesn't count
    for (auto inv : h->inventory)
        if (inv && inv->item == outer && inv->mode == df::inv_item_role_type::Hauled)
            return !Units::isDead(h);
    return false;
}

// a weapon in hand, or one assigned that the soldier can go and fetch
static bool soldier_armed(df::squad_position *pos, df::unit *u)
{
    for (auto inv : u->inventory)
        if (inv && inv->mode == df::inv_item_role_type::Weapon && weapon_usable_by(inv->item, u))
            return true;
    for (auto spec : pos->equipment.uniform[uniform_category::weapon])
        for (auto id : spec->assigned)
            if (weapon_usable_by(df::item::find(id), u))
                return true;
    return false;
}

static df::unit *position_unit_on_map(df::squad_position *pos)
{
    if (!pos || pos->occupant == -1)
        return nullptr;
    auto hf = df::historical_figure::find(pos->occupant);
    auto u = hf ? df::unit::find(hf->unit_id) : nullptr;
    if (!u || !Units::isActive(u) || Units::isDead(u) || u->flags1.bits.inactive)
        return nullptr;
    // Units::isActive is only !flags1.inactive, which stays false for a
    // soldier away on the world map (Chantedink: every squad's captain
    // commutes off the map and was counted as present, armed or not). On
    // the map means in world->units.active, as update_citizenlist uses.
    auto & act = world->units.active;
    if (std::find(act.begin(), act.end(), u) == act.end())
        return nullptr;
    return u;
}

// Divedfountain: 55 of the 95 dwarves killed by a goblin siege were Recruits
// and Wrestlers sent into the fight with no weapon at all. A squad goes into
// a fight only when half or more of its members on the map have a weapon
// (in hand or assigned); otherwise it shelters with the civilians until armed.
bool Population::squad_armed(df::squad *sq)
{
    if (!sq)
        return false;
    int32_t n = 0, armed = 0;
    for (auto pos : sq->positions)
    {
        auto u = position_unit_on_map(pos);
        if (!u)
            continue;
        n++;
        if (soldier_armed(pos, u))
            armed++;
    }
    return n == 0 || armed * 2 >= n;
}

// Chantedink 264-01-27: a goblin raid caught off-duty soldiers at farm and
// pasture work. Every one of the 18 squads had a weapon ASSIGNED to every
// member (squad_armed true), but only 24 of 132 soldiers held one: squads
// leave their uniform in storage in their off months. The murder ball gave
// all 18 squads kill orders at once, the off-duty farmers turned into
// "Wrestlers" and charged bare-handed; 12 soldiers died (10 Wrestlers and
// Recruits) against axes and halberds. A squad gets kill or muster orders
// only once half or more of its members on the map hold a usable weapon;
// until then battle stations keeps it on Ready, fetching its kit.
// A weapon STRAPPED on the body counts too: soldiers in uniform carry it
// strapped and draw it only once they have an order to fight. Chantedink
// 264-10-16 (raid of 12 goblins): counting only weapons in hand, 12 of 18
// squads (most of them fully kitted, weapons strapped) logged "fetching its
// weapons" and got no order for the whole six-day fight, since Ready alone
// never makes them draw; the 6 squads that happened to hold weapons went out
// alone and lost 19 soldiers.
static bool soldier_holds_weapon(df::unit *u)
{
    for (auto inv : u->inventory)
        if (inv && (inv->mode == df::inv_item_role_type::Weapon || inv->mode == df::inv_item_role_type::Strapped) && weapon_usable_by(inv->item, u))
            return true;
    return false;
}

bool Population::squad_kitted(df::squad *sq)
{
    if (!sq)
        return false;
    int32_t n = 0, held = 0;
    for (auto pos : sq->positions)
    {
        auto u = position_unit_on_map(pos);
        if (!u)
            continue;
        n++;
        if (soldier_holds_weapon(u))
            held++;
    }
    return n == 0 || held * 2 >= n;
}

// Bolts a marksdwarf can shoot (FIX_PLAN 27). Chantedink 226: 58 of 60
// marksdwarves had empty quivers while 50038 bolts lay in the fort, and a
// crossbow squad chased a cave crocodile for weeks fleeing it. DF pairs each
// marksdwarf with ammo stacks (unit uniform_pickup), but the stacks it paired
// lay loose on floors held by StoreSquadEquipmentItem jobs that no dwarf ever
// works (50 such jobs, 0 workers; removing one, DF made a new one within
// ~2500 ticks), so the soldiers can never pick them up. soldier_armed counts
// the crossbow alone. A soldier whose usable weapons are all ranged has bolts
// when the quiver holds some, or a stack DF paired with him is free (no job,
// not forbidden) in the fort's walk group, or - nothing paired yet - a stack
// assigned to the squad is (DF pairs from those when the squad goes on duty).
static bool ammo_usable(df::item *it, uint32_t group)
{
    if (!it || it->getType() != item_type::AMMO)
        return false;
    if (it->flags.bits.in_job || it->flags.bits.forbid || it->flags.bits.garbage_collect || it->flags.bits.removed)
        return false;
    df::coord p = Items::getPosition(it);
    return p.isValid() && (!group || Maps::getWalkableGroup(p) == group);
}

static bool weapon_is_ranged(df::item *it)
{
    auto w = virtual_cast<df::item_weaponst>(it);
    return w && w->subtype && w->subtype->skill_ranged != job_skill::NONE;
}

bool Population::squad_has_bolts(df::squad *sq)
{
    if (!sq || sq->ammo.ammunition.empty())
        return true;
    uint32_t group = ai.plan.fort_group();
    bool squad_stack = false;
    for (auto spec : sq->ammo.ammunition)
        if (spec && spec->flags.bits.use_combat)
            for (auto id : spec->assigned)
                if (ammo_usable(df::item::find(id), group))
                {
                    squad_stack = true;
                    break;
                }
    int32_t n = 0, ok = 0;
    for (auto pos : sq->positions)
    {
        auto u = position_unit_on_map(pos);
        if (!u)
            continue;
        n++;
        bool melee = false, ranged = false;
        for (auto inv : u->inventory)
            if (inv && inv->mode == df::inv_item_role_type::Weapon && weapon_usable_by(inv->item, u))
                (weapon_is_ranged(inv->item) ? ranged : melee) = true;
        for (auto spec : pos->equipment.uniform[uniform_category::weapon])
            for (auto id : spec->assigned)
            {
                auto it = df::item::find(id);
                if (weapon_usable_by(it, u))
                    (weapon_is_ranged(it) ? ranged : melee) = true;
            }
        if (melee || !ranged)
        {
            ok++; // fights hand to hand (or soldier_armed decides)
            continue;
        }
        int32_t quiver = 0;
        for (auto inv : u->inventory)
            if (inv && inv->item && inv->item->getType() == item_type::QUIVER)
            {
                std::vector<df::item *> in;
                Items::getContainedItems(inv->item, &in);
                for (auto b : in)
                    if (b && b->getType() == item_type::AMMO)
                        quiver += b->getStackSize();
            }
        if (quiver > 0)
        {
            ok++;
            continue;
        }
        bool paired = false, free_pair = false;
        for (auto id : u->uniform.uniform_pickup)
        {
            auto it = df::item::find(id);
            if (!it || it->getType() != item_type::AMMO)
                continue;
            paired = true;
            if (ammo_usable(it, group))
            {
                free_pair = true;
                break;
            }
        }
        if (free_pair || (!paired && squad_stack))
            ok++;
    }
    return n == 0 || ok * 2 >= n;
}

// soldiers on the map with no weapon to fight with (trade buys this many)
int32_t dfai_unarmed_soldiers()
{
    int32_t n = 0;
    auto fe = plotinfo->main.fortress_entity;
    if (!fe)
        return 0;
    for (auto sqid : fe->squads)
        if (auto sq = df::squad::find(sqid))
            for (auto pos : sq->positions)
                if (auto u = position_unit_on_map(pos))
                    if (!soldier_armed(pos, u))
                        n++;
    return n;
}

// is this weapon spec a melee one? (a crossbow slot is left to DF)
static bool spec_is_melee(df::squad_uniform_spec *spec)
{
    if (spec->indiv_choice.bits.ranged)
        return false;
    if (spec->indiv_choice.bits.melee)
        return true;
    if (spec->item_subtype >= 0)
    {
        auto def = df::itemdef_weaponst::find(spec->item_subtype);
        return def && def->skill_ranged == job_skill::NONE;
    }
    return true; // "any weapon": a melee one serves
}

// how much a soldier wants this weapon: a liked kind first, then his best
// melee skill with it, then the item's value (better metal)
static int64_t weapon_fondness(df::unit *u, df::item_weaponst *w)
{
    int64_t score = 0;
    if (u->status.current_soul)
        for (auto p : u->status.current_soul->preferences)
            if (p && p->type == df::unitpref_type::LikeItem && p->item_type == int32_t(item_type::WEAPON)
                && (p->item_subtype == -1 || p->item_subtype == w->subtype->subtype))
                score += 1000000000LL;
    score += int64_t(Units::getNominalSkill(u, w->subtype->skill_melee)) * 1000000LL;
    score += std::min<int64_t>(Items::getValue(w), 999999);
    return score;
}

// a loose melee weapon a soldier in walk group `group` may be given: no
// pick or axe (they stay with the miners and woodcutters), no training
// weapon, nothing forbidden, in a job, owned, held or out of reach
// Weapon minimum sizes in memory are the raw value / 10 (pike 62500 ->
// 6250), the same scale as creature_raw::adultsize (dwarf 6000). A weapon
// above the soldier's race size can't be equipped at all (wiki: dwarves
// can't use pikes, halberds, mauls, great axes, two-handed swords); DF
// then swaps an individual-choice slot back to something he can hold.
static bool race_can_wield(df::item_weaponst *w, df::unit *soldier)
{
    auto cr = soldier ? df::creature_raw::find(soldier->race) : nullptr;
    int32_t size = cr ? cr->adultsize : 6000;
    return w->subtype->minimum_size <= size;
}

static bool free_melee_weapon(df::item_weaponst *w, uint32_t group, df::unit *soldier)
{
    if (!w || !w->subtype || w->subtype->skill_ranged != job_skill::NONE || w->subtype->flags.is_set(weapon_flags::TRAINING))
        return false;
    if (w->subtype->skill_melee == job_skill::MINING || w->subtype->skill_melee == job_skill::AXE)
        return false;
    if (!race_can_wield(w, soldier))
        return false;
    if (w->flags.bits.forbid || w->flags.bits.in_job || w->flags.bits.trader || w->flags.bits.owned || w->flags.bits.dump
        || w->flags.bits.melt || w->flags.bits.construction || w->flags.bits.in_building || w->flags.bits.garbage_collect || w->flags.bits.removed
        || w->flags.bits.hidden)
        return false;
    if (Items::getHolderUnit(w))
        return false;
    if (auto c = Items::getContainer(w))
        if (Items::getHolderUnit(c))
            return false;
    df::coord p = Items::getPosition(w);
    return p.isValid() && Maps::getWalkableGroup(p) == group;
}

// does the soldier like this kind of weapon (a LikeItem preference)?
static bool likes_weapon_kind(df::unit *u, int16_t subtype)
{
    if (!u->status.current_soul)
        return false;
    for (auto p : u->status.current_soul->preferences)
        if (p && p->type == df::unitpref_type::LikeItem && p->item_type == int32_t(item_type::WEAPON)
            && (p->item_subtype == -1 || p->item_subtype == subtype))
            return true;
    return false;
}

// give a blank melee slot one free, reachable weapon the soldier likes best
bool Population::fill_blank_weapon(color_ostream & out, df::squad_position *pos, df::squad_uniform_spec *spec, df::unit *soldier)
{
    if (!spec_is_melee(spec))
        return false;
    // the soldier already holds a melee weapon (DF handed one out another way)
    for (auto inv : soldier->inventory)
        if (inv && inv->item && (inv->mode == df::inv_item_role_type::Weapon || inv->mode == df::inv_item_role_type::Strapped))
            if (auto w = virtual_cast<df::item_weaponst>(inv->item))
                if (w->subtype && w->subtype->skill_ranged == job_skill::NONE && !w->subtype->flags.is_set(weapon_flags::TRAINING))
                    return false;
    int32_t now = *cur_year * 403200 + *cur_year_tick;
    auto last = weapon_fill_tick.find(soldier->id);
    if (last != weapon_fill_tick.end() && now - last->second < 33600 && now >= last->second)
        return false;
    uint32_t group = Maps::getWalkableGroup(soldier->pos);
    if (!group)
        return false;
    auto & eq = plotinfo->equipment;
    auto & unassigned = eq.items_unassigned[item_type::WEAPON];
    df::item_weaponst *best = nullptr;
    int64_t best_score = 0;
    size_t looked = 0;
    for (auto id : unassigned)
    {
        if (++looked > 10000)
            break;
        auto w = virtual_cast<df::item_weaponst>(df::item::find(id));
        if (!free_melee_weapon(w, group, soldier))
            continue;
        if (spec->item_subtype >= 0 && !spec->indiv_choice.bits.melee && !spec->indiv_choice.bits.any && w->subtype->subtype != spec->item_subtype)
            continue;
        int64_t score = weapon_fondness(soldier, w);
        if (!best || score > best_score)
            best = w, best_score = score;
    }
    weapon_fill_tick[soldier->id] = now;
    if (!best)
    {
        ai.debug(out, "[MILITARY] blank weapon slot of " + AI::describe_unit(soldier) + ": no free melee weapon in reach");
        return false;
    }
    spec->assigned.push_back(best->id);
    insert_into_vector(pos->equipment.assigned_items, best->id);
    erase_from_vector(unassigned, best->id);
    insert_into_vector(eq.items_assigned[item_type::WEAPON], best->id);
    soldier->uniform.pickup_flags.bits.update = 1;
    ai.debug(out, stl_sprintf("[MILITARY] filled the blank weapon slot of ") + AI::describe_unit(soldier) + " with " + AI::describe_item(best)
        + (best_score >= 1000000000LL ? " (a weapon kind he likes)" : best_score >= 1000000LL ? " (his best weapon skill)" : ""));
    return true;
}

// Owner Q44: "build a variety of weapons and let them choose their
// favorite". A soldier whose one melee weapon is not a kind he likes trades
// it for a free, reachable METAL weapon of a kind he does like (bone and
// wood are not worth a master's skill). His slot becomes DF's "individual
// choice, melee", the old weapon goes back on the free list, and he walks
// to fetch the new one himself. Never in battle, once per soldier per game
// month (shares fill_blank_weapon's clock), at most 3 trades a pass.
bool Population::swap_to_favourite_weapon(color_ostream & out, df::squad_position *pos, df::squad_uniform_spec *spec, df::unit *soldier)
{
    if (battle_mode || spec->assigned.size() != 1 || !spec_is_melee(spec))
        return false;
    // only FIXED slots: a trade turns the slot into individual choice, and
    // what DF picks for an individual-choice slot is the soldier's own
    // choice. Trading those again would fight DF every month (run 494: DF
    // gave a traded soldier his spear back when the liked pike was too big).
    if (spec->indiv_choice.bits.melee || spec->indiv_choice.bits.any)
        return false;
    auto old = virtual_cast<df::item_weaponst>(df::item::find(spec->assigned[0]));
    if (!old || !old->subtype || likes_weapon_kind(soldier, old->subtype->subtype))
        return false;
    // only soldiers who like some melee kind a soldier may carry
    bool any_kind = false;
    if (soldier->status.current_soul)
        for (auto p : soldier->status.current_soul->preferences)
            if (p && p->type == df::unitpref_type::LikeItem && p->item_type == int32_t(item_type::WEAPON) && p->item_subtype >= 0)
                if (auto d = df::itemdef_weaponst::find(p->item_subtype))
                    if (d->skill_ranged == job_skill::NONE && d->skill_melee != job_skill::AXE && d->skill_melee != job_skill::MINING && !d->flags.is_set(weapon_flags::TRAINING))
                        if (auto cr = df::creature_raw::find(soldier->race))
                            if (d->minimum_size <= cr->adultsize)
                                any_kind = true;
    if (!any_kind)
        return false;
    int32_t now = *cur_year * 403200 + *cur_year_tick;
    auto last = weapon_fill_tick.find(soldier->id);
    if (last != weapon_fill_tick.end() && now - last->second < 33600 && now >= last->second)
        return false;
    uint32_t group = Maps::getWalkableGroup(soldier->pos);
    if (!group)
        return false;
    weapon_fill_tick[soldier->id] = now;
    auto & eq = plotinfo->equipment;
    auto & unassigned = eq.items_unassigned[item_type::WEAPON];
    df::item_weaponst *best = nullptr;
    int32_t best_value = 0;
    size_t looked = 0;
    for (auto id : unassigned)
    {
        if (++looked > 10000)
            break;
        auto w = virtual_cast<df::item_weaponst>(df::item::find(id));
        if (!free_melee_weapon(w, group, soldier) || !likes_weapon_kind(soldier, w->subtype->subtype))
            continue;
        MaterialInfo mat(w);
        if (!mat.isInorganic() || !mat.inorganic->material.flags.is_set(material_flags::IS_METAL))
            continue;
        int32_t v = Items::getValue(w);
        if (!best || v > best_value)
            best = w, best_value = v;
    }
    if (!best)
        return false;
    spec->item_subtype = -1;
    spec->indiv_choice.whole = 0;
    spec->indiv_choice.bits.melee = 1;
    spec->assigned.clear();
    erase_from_vector(pos->equipment.assigned_items, old->id);
    if (erase_from_vector(eq.items_assigned[item_type::WEAPON], old->id))
        insert_into_vector(unassigned, old->id);
    spec->assigned.push_back(best->id);
    insert_into_vector(pos->equipment.assigned_items, best->id);
    erase_from_vector(unassigned, best->id);
    insert_into_vector(eq.items_assigned[item_type::WEAPON], best->id);
    soldier->uniform.pickup_flags.bits.update = 1;
    ai.debug(out, "[MILITARY] " + AI::describe_unit(soldier) + " trades " + AI::describe_item(old) + " for " + AI::describe_item(best) + ", a weapon kind he likes");
    return true;
}

// does h's OWN squad position (not `pos`) also claim item `id`? DF never
// sorts out an item assigned to two soldiers: the one without it goes
// without for good (run 481 weapons, run 535 armor)
static bool other_position_claims(df::unit *h, df::squad_position *pos, int32_t id)
{
    if (!h || h->military.squad_id == -1)
        return false;
    auto hs = df::squad::find(h->military.squad_id);
    if (!hs || h->military.squad_position < 0 || size_t(h->military.squad_position) >= hs->positions.size())
        return false;
    auto hp = hs->positions[h->military.squad_position];
    return hp && hp != pos && std::find(hp->equipment.assigned_items.begin(), hp->equipment.assigned_items.end(), id) != hp->equipment.assigned_items.end();
}

void Population::arm_soldiers(color_ostream & out)
{
    auto & eq = plotinfo->equipment;
    auto & unassigned = eq.items_unassigned[item_type::WEAPON];
    bool changed = false;
    int swaps = 0; // favourite-weapon trades this pass (FIX_PLAN 165)
    df::equipment_update armor_update; // categories whose double claims were dropped (run 535)
    armor_update.whole = 0;
    // A weapon in a DEAD unit's inventory (a fallen recruit's body) can't be
    // fetched, but DF hands out whatever is in items_unassigned: putting it
    // there made DF give the same steel war hammer to the next soldier and
    // df-ai drop it again every pass (run 264: every 250 ticks for months).
    // Such a weapon stays off both lists while the dead hold it and goes back
    // on the free list once it is loose (the body hauled off, the item dropped).
    for (auto it_id = dead_held_weapons.begin(); it_id != dead_held_weapons.end(); )
    {
        df::item *it = df::item::find(*it_id);
        df::unit *h = it ? Items::getHolderUnit(it) : nullptr;
        if (it && h && Units::isDead(h))
        {
            ++it_id;
            continue;
        }
        if (it && std::find(eq.items_assigned[item_type::WEAPON].begin(), eq.items_assigned[item_type::WEAPON].end(), *it_id) == eq.items_assigned[item_type::WEAPON].end())
        {
            insert_into_vector(unassigned, *it_id);
            changed = true;
        }
        it_id = dead_held_weapons.erase(it_id);
    }
    for (auto squad : world->squads.all)
    {
        if (!squad || squad->entity_id != plotinfo->group_id)
            continue;
        for (auto pos : squad->positions)
        {
            if (!pos || pos->occupant == -1)
                continue;
            df::unit *soldier = position_unit_on_map(pos);
            bool shield = !pos->equipment.uniform[uniform_category::shield].empty();
            // Armor, helms, gloves, boots, leggings and shields assigned to
            // two soldiers: the same deadlock as the weapons below. Run 535:
            // 22 pieces claimed by two squad positions, 11 soldiers without
            // that piece (6 helms, 4 shields) beside ~1900 free helms and
            // ~1000 free shields, and their Pickup equipment jobs cancelled
            // "Equipment mismatch" ~15 times per 10000 gamelog lines. Drop
            // the claim of the soldier who does NOT wear it and flag that
            // category for DF's upgrade check: DF fills the slot from stock
            // (hand test: 3 of 3 slots refilled within ~1300 ticks once the
            // squad's flag was set; with no flag they stayed empty). A piece
            // worn by a citizen in no squad is dropped the same way (run 536).
            if (soldier)
            {
                static const df::uniform_category armor_cats[] = {
                    uniform_category::body, uniform_category::head, uniform_category::pants,
                    uniform_category::gloves, uniform_category::shoes, uniform_category::shield };
                for (auto cat : armor_cats)
                {
                    for (auto aspec : pos->equipment.uniform[cat])
                    {
                        for (size_t i = 0; i < aspec->assigned.size(); i++)
                        {
                            int32_t id = aspec->assigned[i];
                            df::item *it = df::item::find(id);
                            if (!it)
                                continue;
                            df::unit *h = Items::getHolderUnit(it);
                            if (!h)
                                if (auto c = Items::getContainer(it))
                                    h = Items::getHolderUnit(c);
                            if (!h || h == soldier || Units::isDead(h) || !Units::isCitizen(h, true))
                                continue;
                            // Run 536: a piece worn by a citizen in NO squad
                            // (a dismissed soldier, a civilian who can't put it
                            // away) keeps its soldier bare too; DF never takes
                            // it back. Same lever: hand test on a helm worn by
                            // a Geographer, DF gave the soldier another helm
                            // from stock within ~200 ticks, not the same one.
                            bool outsider = h->military.squad_id == -1;
                            if (!outsider && !other_position_claims(h, pos, id))
                                continue;
                            vector_erase_at(aspec->assigned, i);
                            i--;
                            erase_from_vector(pos->equipment.assigned_items, id);
                            df::equipment_update upd;
                            upd.whole = 0;
                            switch (cat)
                            {
                            case uniform_category::body: upd.bits.armor = 1; break;
                            case uniform_category::head: upd.bits.helm = 1; break;
                            case uniform_category::pants: upd.bits.pants = 1; break;
                            case uniform_category::gloves: upd.bits.gloves = 1; break;
                            case uniform_category::shoes: upd.bits.shoes = 1; break;
                            default: upd.bits.shield = 1; break;
                            }
                            squad->ammo.update.whole |= upd.whole;
                            armor_update.whole |= upd.whole;
                            soldier->uniform.pickup_flags.bits.update = 1;
                            ai.debug(out, stl_sprintf("[MILITARY] dropped %s %d from the uniform of ", ENUM_KEY_STR(item_type, it->getType()).c_str(), id) + AI::describe_unit(soldier) + ": " + AI::describe_item(it) + (outsider ? " is worn by " + AI::describe_unit(h) + ", who is in no squad" : " is also in the uniform of " + AI::describe_unit(h) + ", who has it"));
                        }
                    }
                }
                // Run 537: the quiver, backpack and flask slots are single
                // ids beside the uniform lists, with the same deadlock: a
                // flask and a backpack worn by the handless miner (no squad)
                // kept two soldiers without one. Hand test: clearing the
                // backpack slot + the squad's backpack bit made DF assign a
                // stock backpack in ~180 ticks, worn ~750 ticks later.
                struct supply_slot { int32_t *slot; bool quiver, backpack, flask; };
                supply_slot supplies[] = {
                    { &pos->equipment.quiver, true, false, false },
                    { &pos->equipment.backpack, false, true, false },
                    { &pos->equipment.flask, false, false, true } };
                for (auto & sup : supplies)
                {
                    int32_t id = *sup.slot;
                    if (id == -1)
                        continue;
                    df::item *it = df::item::find(id);
                    if (!it)
                        continue;
                    df::unit *h = Items::getHolderUnit(it);
                    if (!h || h == soldier || Units::isDead(h) || !Units::isCitizen(h, true))
                        continue;
                    bool outsider = h->military.squad_id == -1;
                    if (!outsider && !other_position_claims(h, pos, id))
                        continue;
                    *sup.slot = -1;
                    erase_from_vector(pos->equipment.assigned_items, id);
                    df::equipment_update upd;
                    upd.whole = 0;
                    upd.bits.quiver = sup.quiver;
                    upd.bits.backpack = sup.backpack;
                    upd.bits.flask = sup.flask;
                    squad->ammo.update.whole |= upd.whole;
                    armor_update.whole |= upd.whole;
                    soldier->uniform.pickup_flags.bits.update = 1;
                    ai.debug(out, stl_sprintf("[MILITARY] dropped %s %d from the uniform of ", ENUM_KEY_STR(item_type, it->getType()).c_str(), id) + AI::describe_unit(soldier) + ": " + AI::describe_item(it) + (outsider ? " is worn by " + AI::describe_unit(h) + ", who is in no squad" : " is also in the uniform of " + AI::describe_unit(h) + ", who has it"));
                }
            }
            for (auto spec : pos->equipment.uniform[uniform_category::weapon])
            {
                // a weapon that is gone or in someone else's hands (a dead
                // soldier's, a goblin's) is no weapon: drop it so a free one
                // can be given
                if (soldier)
                {
                    for (size_t i = 0; i < spec->assigned.size(); i++)
                    {
                        int32_t id = spec->assigned[i];
                        df::item *it = df::item::find(id);
                        if (it && weapon_usable_by(it, soldier))
                            continue;
                        // DF hands out and swaps uniform items itself since
                        // v50. Only a weapon that is gone, or held by the
                        // dead or by an outsider (a goblin's loot), is
                        // dropped; one in a fellow dwarf's hands is DF's to
                        // sort out (dropping those made 300+ log lines a day
                        // and kept soldiers' weapons churning). An INSANE
                        // dwarf (melancholy, raving, berserk) is a fellow
                        // dwarf too: isCitizen() without include_insane
                        // says no, and dropping the weapon it clutches made
                        // DF hand the same weapon straight back every pass
                        // (111 drops of one crossbow in 25 game days, until
                        // the melancholy holder died of thirst)
                        if (it)
                        {
                            df::unit *h = Items::getHolderUnit(it);
                            if (!h)
                                if (auto c = Items::getContainer(it))
                                    h = Items::getHolderUnit(c);
                            if (h && !Units::isDead(h) && Units::isCitizen(h, true))
                            {
                                // ...unless the holder's OWN uniform claims
                                // it too: DF never sorts out a weapon assigned
                                // to two soldiers, and the one without it
                                // fights bare-handed for good (run 481: two
                                // Spearmasters and two more of 60 soldiers,
                                // each assigned the spear or sword a squadmate
                                // carries, beside 185 free spears). Drop the
                                // claim of the soldier who does NOT hold it;
                                // the holder keeps it, so it stays off the
                                // free list, and DF fills the empty slot.
                                bool holder_claims = h != soldier && other_position_claims(h, pos, id);
                                if (!holder_claims)
                                    continue; // DF's to sort out
                                vector_erase_at(spec->assigned, i);
                                i--;
                                erase_from_vector(pos->equipment.assigned_items, id);
                                ai.debug(out, stl_sprintf("[MILITARY] dropped weapon %d from the uniform of ", id) + AI::describe_unit(soldier) + ": " + AI::describe_item(it) + " is also in the uniform of " + AI::describe_unit(h) + ", who carries it");
                                changed = true;
                                continue;
                            }
                            // unheld but unusable (destroyed, a training
                            // weapon, not a weapon): dropped below
                        }
                        vector_erase_at(spec->assigned, i);
                        i--;
                        erase_from_vector(pos->equipment.assigned_items, id);
                        df::unit *dead_holder = it ? Items::getHolderUnit(it) : nullptr;
                        if (dead_holder && !Units::isDead(dead_holder))
                            dead_holder = nullptr;
                        if (erase_from_vector(eq.items_assigned[item_type::WEAPON], id) && it && !dead_holder)
                            insert_into_vector(unassigned, id);
                        if (dead_holder)
                        {
                            erase_from_vector(unassigned, id);
                            if (dead_held_weapons.insert(id).second)
                                ai.debug(out, stl_sprintf("[MILITARY] weapon %d is held by the dead ", id) + AI::describe_unit(dead_holder) + ": kept off the free list until it is loose");
                        }
                        ai.debug(out, stl_sprintf("[MILITARY] dropped weapon %d from the uniform of ", id) + AI::describe_unit(soldier) + (it ? ": " + AI::describe_item(it) + " is in someone else's hands" : std::string(": it is gone")));
                        changed = true;
                    }
                }
                // An empty MELEE slot gets one free weapon (owner Q44: "fill
                // it once", and "build a variety of weapons and let them
                // choose their favorite"). DF does not refill a slot emptied
                // by the drops above: run 481 found 2 soldiers blank for 4
                // game months beside 199 free spears. Once per soldier per
                // game month at most, so a slot DF keeps clearing never churns.
                if (soldier && spec->assigned.empty() && fill_blank_weapon(out, pos, spec, soldier))
                    changed = true;
                else if (soldier && swaps < 3 && swap_to_favourite_weapon(out, pos, spec, soldier))
                {
                    changed = true;
                    swaps++;
                }
            }
        }
    }
    if (changed)
        eq.update.bits.weapon = 1;
    eq.update.whole |= armor_update.whole;
}

// Megabeasts, forgotten beasts and invaders: send civilians indoors with a
// civilian alert (a "Safety" burrow flood-filled over the indoor fort), and
// lift it once nothing dangerous has been reachable for a while. A forgotten
// beast killed ~24 civilians caught outdoors in Quakefocus.
// Invaders or a great danger on the map: every squad goes on the "Ready"
// routine (on duty, in uniform: off-duty soldiers had been fighting goblins
// bare-handed while 60 weapons sat in the stockpiles), equipment is
// re-assigned, and squads with no one to kill yet muster at the fort entrance.
// When the map has been quiet for a while, everyone goes back to training.
// where the squads muster: just inside the curtain wall's gate when there is
// one (they hold it), else the fort entrance
df::coord Population::muster_point()
{
    // the gate only against invaders on the surface; for a beast in the
    // caverns the squads gather at the fort entrance as before
    int32_t s = 0, i = 0;
    army_outnumbers(s, i);
    if (defense_gate.isValid() && i > 0)
        return defense_gate;
    if (ai.plan.entrance())
        return ai.plan.entrance()->pos();
    return df::coord();
}

// our "muster" orders: a plain move order to the gate or the fort entrance
static bool is_muster(AI & ai, df::squad_order_movest *mv)
{
    if (!mv)
        return false;
    if (ai.pop.defense_gate.isValid() && mv->pos == ai.pop.defense_gate)
        return true;
    if (std::find(ai.pop.old_gates.begin(), ai.pop.old_gates.end(), mv->pos) != ai.pop.old_gates.end())
        return true;
    return ai.plan.entrance() && mv->pos == ai.plan.entrance()->pos();
}

static int32_t routine_named(const char *name)
{
    auto & rs = plotinfo->alerts.routines;
    for (size_t i = 0; i < rs.size(); i++)
        if (rs[i] && rs[i]->name == name)
            return int32_t(i);
    return -1;
}

static void request_equipment(df::squad *squad)
{
    df::equipment_update update;
    update.whole = 0;
    update.bits.weapon = update.bits.armor = update.bits.shoes = update.bits.shield = 1;
    update.bits.helm = update.bits.gloves = update.bits.ammo = update.bits.pants = 1;
    update.bits.backpack = update.bits.quiver = update.bits.flask = 1;
    if (squad)
        squad->ammo.update.whole |= update.whole;
    plotinfo->equipment.update.whole |= update.whole;
}

// Archery ranges go to the squads that shoot (user request: an archery range
// for the marksdwarves). df-ai gave each range to whichever squad got the
// barracks it belongs to: squad 95 (no crossbows) had one while the two
// crossbow squads (9 each) had none, and nobody practised. Once a game day,
// every squad with 3+ ranged weapons assigned also gets training rights on
// the range nearest its barracks (DF lets squads share a zone).
// the walkable area most of the fort's citizens are in. Asking only the first
// citizen gave the wrong answer whenever that one dwarf stood somewhere cut
// off (Topcloister: squads spent days on kill orders for agitated animals on
// a hillside no dwarf could reach)
static uint32_t fort_walk_group(const std::set<int32_t> & citizen)
{
    static int32_t cached_tick = -1, cached_year = -1;
    static uint32_t cached = 0;
    if (cached_tick == *cur_year_tick && cached_year == *cur_year)
        return cached;
    std::map<uint32_t, int32_t> counts;
    int32_t seen = 0;
    for (auto id : citizen)
    {
        auto c = df::unit::find(id);
        if (!c || !Units::isActive(c) || Units::isDead(c))
            continue;
        uint32_t g = Maps::getWalkableGroup(Units::getPosition(c));
        if (g)
            counts[g]++;
        if (++seen >= 40)
            break;
    }
    uint32_t best = 0;
    int32_t bn = 0;
    for (auto & kv : counts)
        if (kv.second > bn)
            best = kv.first, bn = kv.second;
    cached_tick = *cur_year_tick;
    cached_year = *cur_year;
    cached = best;
    return best;
}

// on open ground outside the curtain wall's ring (underground counts as in:
// something that got under the fort is the army's business)
bool Population::outside_defenses(df::unit *u)
{
    if (!defense_min.isValid() || !defense_max.isValid())
        return false;
    df::coord p = Units::getPosition(u);
    df::tile_designation *td = Maps::getTileDesignation(p);
    if (!td || !td->bits.outside)
        return false;
    if (std::abs(p.z - defense_min.z) > 8)
        return false;
    return p.x <= defense_min.x || p.x >= defense_max.x || p.y <= defense_min.y || p.y >= defense_max.y;
}

// one line about a counted invader for the lone-invader log (ralph run 518)
static std::string lone_invader_state(df::unit *u, uint32_t fg)
{
    df::coord p = Units::getPosition(u);
    std::string s = AI::describe_unit(u) + stl_sprintf(" at %d,%d,%d group %u (fort %u)", p.x, p.y, p.z,
        unsigned(Maps::getWalkableGroup(p)), unsigned(fg));
    int32_t pit_zone = -1;
    for (auto r : u->general_refs)
        if (r && r->getType() == general_ref_type::BUILDING_CIVZONE_ASSIGNED)
            if (auto z = virtual_cast<df::building_civzonest>(r->getBuilding()))
                if (z->type == civzone_type::Pond)
                    pit_zone = z->id;
    s += stl_sprintf(", pit/pond zone %d", int(pit_zone));
    int jobs = 0;
    for (auto l = world->jobs.list.next; l; l = l->next)
    {
        auto j = l->item;
        if (!j || (j->job_type != job_type::PitLargeAnimal && j->job_type != job_type::PitSmallAnimal))
            continue;
        bool names = false;
        for (auto r : j->general_refs)
            if (r && r->getUnit() == u)
                names = true;
        if (!names)
            continue;
        jobs++;
        auto w = Job::getWorker(j);
        s += stl_sprintf(", pit job %d worker %d", j->id, w ? int(w->id) : -1);
    }
    if (!jobs)
        s += ", no pit job";
    s += stl_sprintf(", following %d", u->following ? int(u->following->id) : -1);
    if (u->job.current_job)
        s += ", own job " + ENUM_KEY_STR(job_type, u->job.current_job->job_type);
    return s;
}

bool Population::army_outnumbers(int32_t & soldiers, int32_t & invaders)
{
    static int32_t at_tick = -1, at_year = -1, c_soldiers = 0, c_invaders = 0;
    if (*cur_year_tick != at_tick || *cur_year != at_year)
    {
        at_tick = *cur_year_tick;
        at_year = *cur_year;
        c_soldiers = c_invaders = 0;
        auto fe = plotinfo->main.fortress_entity;
        for (auto sqid : fe ? fe->squads : std::vector<int32_t>())
        {
            auto sq = df::squad::find(sqid);
            // count only the squads that will actually go (squad_kitted gates
            // every kill order): 264-10-16 logged "135 soldiers against 12
            // invaders" while 6 squads went out
            if (!sq || sq->assigned_army_controller_id != -1 || !squad_armed(sq) || !squad_kitted(sq))
                continue;
            for (auto pos : sq->positions)
            {
                if (!pos || pos->occupant == -1)
                    continue;
                auto hf = df::historical_figure::find(pos->occupant);
                auto m = hf ? df::unit::find(hf->unit_id) : nullptr;
                if (m && Units::isActive(m) && !Units::isDead(m) && !m->flags1.bits.on_ground)
                    c_soldiers++;
            }
        }
        std::vector<df::unit *> counted;
        for (auto u : world->units.active)
        {
            if ((u->flags1.bits.active_invader || u->flags1.bits.marauder) && !Units::isDead(u) && !u->flags1.bits.inactive &&
                !u->flags1.bits.caged && !u->flags1.bits.chained && !Units::isOwnCiv(u) && !AI::is_invader_mount_flier(u) && !AI::being_pitted(u) &&
                !u->flags1.bits.projectile && // in flight, e.g. thrown down the pit (ralph run 247)
                !ai.shut_in_pocket(u)) // pitted prisoners at the pit bottom (ralph run 276)
            {
                c_invaders++;
                counted.push_back(u);
            }
        }
        // owner: "stop sending troops out just keep everyone at home" - the
        // army never charges out, however many it outnumbers
        charging = false;
        int stance = c_invaders == 0 ? -1 : (charging ? 1 : 0);
        if (stance != last_stance && stance >= 0)
            ai.debug(Core::getInstance().getConsole(), stl_sprintf("[MILITARY] %d soldiers against %d invaders: %s", int(c_soldiers), int(c_invaders),
                "the squads gather at the entrance first, then attack every invader they can reach"));
        // a lone "invader" is often a prisoner on its way to the pit: two
        // war jabberers marked for pitting each raised a full muster and were
        // killed by the army (Faintbridges 190-01-10 / 02-03, ralph run 518)
        // while goblins went down quietly. Say what the game had it doing so
        // the next one shows the mechanism (pit job, worker, leader).
        if (stance != last_stance && stance >= 0 && c_invaders <= 3)
            for (auto u : counted)
                ai.debug(Core::getInstance().getConsole(), "[MILITARY] lone invader: " + lone_invader_state(u, fort_walk_group(citizen)));
        last_stance = stance;
    }
    soldiers = c_soldiers;
    invaders = c_invaders;
    return c_invaders > 0 && charging;
}

bool Population::inside_defenses(df::unit *u)
{
    if (!defense_min.isValid() || !defense_max.isValid())
        return false;
    df::coord p = Units::getPosition(u);
    return std::abs(p.z - defense_min.z) <= 8 && p.x > defense_min.x && p.x < defense_max.x && p.y > defense_min.y && p.y < defense_max.y;
}

bool Population::military_target_reachable(df::unit *u)
{
    uint32_t fg = fort_walk_group(citizen);
    if (!fg)
        return true;
    return Maps::getWalkableGroup(Units::getPosition(u)) == fg;
}

// Take the fort's doorways out of the Safety burrow. The flood fills every
// indoor tile up to the inside/outside boundary, so the shelter began right
// at the entrance: in Chantedink's second siege (261-10) three civilians
// sheltering under the alert were cut down 1-3 levels below an entrance
// ramp, the first rooms the goblins walked into. An entrance is an indoor
// walkable tile next to a walkable outdoor tile on its own level, or a
// stair/ramp leading up to an outdoor stair/ramp top. Everything within
// `r` tiles across, `zd` levels below and 1 above such a tile leaves the
// burrow; the caller adds the drink rooms back afterwards.
// A stair entrance counts down to the bottom of its straight stair column
// (up to 10 levels): Chantedink's main entrance stair (27,33,175) runs
// straight down to 169, so the old 3-level drop kept the landings at 169-170
// in the burrow, and in the 274-08 siege (142 invaders) five sheltering
// civilians were cut down on them by goblins walking down that stair.
static size_t safety_drop_entrances(df::burrow *safety, int r, int zd, size_t &entrances)
{
    entrances = 0;
    auto outside = [](int x, int y, int z) -> bool
    {
        auto d = Maps::getTileDesignation(df::coord(x, y, z));
        return d && d->bits.outside;
    };
    auto shape_at = [](int x, int y, int z, df::tiletype_shape &s) -> bool
    {
        df::tiletype *tt = Maps::getTileType(df::coord(x, y, z));
        if (!tt)
            return false;
        s = tileShape(*tt);
        return true;
    };
    std::vector<df::coord> edges;
    std::vector<df::map_block *> blocks;
    Burrows::listBlocks(&blocks, safety);
    for (auto blk : blocks)
    {
        for (int lx = 0; lx < 16; lx++)
        {
            for (int ly = 0; ly < 16; ly++)
            {
                if (!Burrows::isAssignedBlockTile(safety, blk, df::coord2d(lx, ly)))
                    continue;
                int x = blk->map_pos.x + lx, y = blk->map_pos.y + ly, z = blk->map_pos.z;
                df::tiletype_shape s;
                if (!shape_at(x, y, z, s) || !ENUM_ATTR(tiletype_shape, walkable, s) || outside(x, y, z))
                    continue;
                bool edge = false;
                for (int dx = -1; dx <= 1 && !edge; dx++)
                {
                    for (int dy = -1; dy <= 1 && !edge; dy++)
                    {
                        df::tiletype_shape o;
                        if ((dx || dy) && outside(x + dx, y + dy, z) && shape_at(x + dx, y + dy, z, o) && ENUM_ATTR(tiletype_shape, walkable, o))
                            edge = true;
                    }
                }
                df::tiletype_shape up;
                if (!edge && (s == tiletype_shape::STAIR_UP || s == tiletype_shape::STAIR_UPDOWN || s == tiletype_shape::RAMP) &&
                    outside(x, y, z + 1) && shape_at(x, y, z + 1, up) &&
                    (up == tiletype_shape::STAIR_DOWN || up == tiletype_shape::STAIR_UPDOWN || up == tiletype_shape::RAMP_TOP))
                    edge = true;
                if (edge)
                    edges.push_back(df::coord(x, y, z));
            }
        }
    }
    entrances = edges.size();
    size_t removed = 0;
    for (auto &e : edges)
    {
        // follow a stair entrance down its straight column
        int bottom = e.z;
        for (int k = 0; k < 10; k++)
        {
            df::tiletype_shape cur, below;
            if (!shape_at(e.x, e.y, bottom, cur) || !shape_at(e.x, e.y, bottom - 1, below))
                break;
            if (!(cur == tiletype_shape::STAIR_DOWN || cur == tiletype_shape::STAIR_UPDOWN))
                break;
            if (!(below == tiletype_shape::STAIR_UP || below == tiletype_shape::STAIR_UPDOWN))
                break;
            bottom--;
        }
        for (int z = bottom - zd; z <= e.z + 1; z++)
        {
            for (int x = e.x - r; x <= e.x + r; x++)
            {
                for (int y = e.y - r; y <= e.y + r; y++)
                {
                    df::coord p(x, y, z);
                    if (Maps::isValidTilePos(p) && Burrows::isAssignedTile(safety, p))
                    {
                        Burrows::setAssignedTile(safety, p, false);
                        removed++;
                    }
                }
            }
        }
    }
    return removed;
}

// Can a bolt pass this tile? `vertical`: the shot enters or leaves the tile
// through its floor (the tile is the upper one of a level change).
static bool shot_blocked_at(df::coord p, bool vertical)
{
    df::tiletype *tt = Maps::getTileType(p);
    if (!tt)
        return true;
    df::tiletype_shape shape = tileShape(*tt);
    df::tiletype_shape_basic basic = ENUM_ATTR(tiletype_shape, basic_shape, shape);
    if (vertical)
    {
        if (basic != tiletype_shape_basic::Open && shape != tiletype_shape::STAIR_DOWN && shape != tiletype_shape::STAIR_UPDOWN)
            return true;
    }
    else if (basic == tiletype_shape_basic::Wall && shape != tiletype_shape::FORTIFICATION)
        return true;
    df::building *b = Buildings::findAtTile(p);
    if (!b)
        return false;
    switch (b->getType())
    {
    case building_type::Bridge:
        return true;
    case building_type::Hatch:
        if (auto h = virtual_cast<df::building_hatchst>(b))
            return vertical && h->door_flags.bits.closed;
        return vertical;
    case building_type::GrateFloor:
    case building_type::BarsFloor:
        return vertical;
    case building_type::Door:
        if (auto d = virtual_cast<df::building_doorst>(b))
            return !vertical && d->door_flags.bits.closed;
        return !vertical;
    case building_type::Floodgate:
        if (auto g = virtual_cast<df::building_floodgatest>(b))
            return !vertical && g->gate_flags.bits.closed;
        return !vertical;
    case building_type::GrateWall:
    case building_type::BarsVertical:
        return !vertical;
    default:
        return false;
    }
}

// A straight line from `a` to `b` with no wall, floor, closed door/hatch or
// bridge in the way (endpoints themselves not tested).
static bool shot_line_clear(df::coord a, df::coord b)
{
    int dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z;
    int n = std::max(std::abs(dx), std::max(std::abs(dy), std::abs(dz)));
    df::coord prev = a;
    for (int i = 1; i <= n; i++)
    {
        df::coord cur(int16_t(a.x + std::lround(double(dx) * i / n)), int16_t(a.y + std::lround(double(dy) * i / n)), int16_t(a.z + std::lround(double(dz) * i / n)));
        if (cur.z != prev.z && shot_blocked_at(cur.z > prev.z ? cur : prev, true))
            return false;
        if (cur != b && shot_blocked_at(cur, false))
            return false;
        prev = cur;
    }
    return true;
}

// A flier no soldier can walk to still counts as a target when a soldier
// standing in the fort's walk group can shoot it. The test used to be only
// "a fort tile in a 9x9 box up to N levels below", walls ignored: an
// agitated bushtit man dropped into the sealed execution pit (11 levels of
// shaft under a closed hatch) had a fort stair 2 tiles away behind rock, so
// it counted as a hostile flier over the fort, held 6 crossbow squads and
// kept the civilian alert on for most of a game year (Chantedink 214, ralph
// run 80: 311 "Slaughter: Animal inaccessible" cancels). Now the fort tile
// also needs a clear line of fire to it.
// (a flier the marksdwarves can shoot: over (or near) ground the fort walks
// on, at most `levels` levels above it; 10 to take a flier, more to keep one)
bool Population::military_target_shootable(df::unit *u, int16_t levels)
{
    uint32_t fg = fort_walk_group(citizen);
    if (!fg)
        return true;
    df::coord p = Units::getPosition(u);
    for (int16_t dz = 0; dz <= levels; dz++)
        for (int16_t dx = -4; dx <= 4; dx++)
            for (int16_t dy = -4; dy <= 4; dy++)
            {
                df::coord q(p.x + dx, p.y + dy, p.z - dz);
                if (q.z >= 0 && Maps::getWalkableGroup(q) == fg && shot_line_clear(q, p))
                    return true;
            }
    return false;
}

static void ranged_squads_to_ranges(AI & ai, color_ostream & out)
{
    static int32_t last_day = -1;
    int32_t day = *cur_year * 1000 + *cur_year_tick / 1200;
    if (day == last_day)
        return;
    last_day = day;

    // Ammo specs made before the fix carry "any material" as mattype -1
    // with matindex 0, which DF reads as inorganic 0 (iron) only: no
    // squad ever got copper, silver, bone or wood bolts. Repair them.
    if (auto fe0 = plotinfo->main.fortress_entity)
    {
        for (auto sqid : fe0->squads)
        {
            auto sq = df::squad::find(sqid);
            if (!sq)
                continue;
            // a crossbow squad set up with no bolts at all (see
            // squad_uniform_ranged) gets the usual three specs
            if (sq->ammo.ammunition.empty() && squad_uniform_ranged(sq) && add_bolt_specs(sq))
                ai.debug(out, "[MILITARY] squad " + squad_label(sq) + ": crossbow uniform had no bolts: added metal bolts for combat, bone and wood for training");
            bool fixed = false;
            for (auto spec : sq->ammo.ammunition)
            {
                if (spec && spec->mattype == -1 && spec->matindex != -1)
                {
                    spec->matindex = -1;
                    fixed = true;
                }
            }
            if (fixed)
            {
                sq->ammo.update.bits.ammo = 1;
                plotinfo->equipment.update.bits.ammo = 1;
                ai.debug(out, "[MILITARY] squad " + squad_label(sq) + ": bolt specs set to any material");
            }
        }
    }

    std::vector<df::building_civzonest *> ranges;
    for (auto b : world->buildings.other[buildings_other_id::ACTIVITY_ZONE])
    {
        auto z = virtual_cast<df::building_civzonest>(b);
        if (z && z->type == civzone_type::ArcheryRange && z->spec_sub_flag.bits.active)
            ranges.push_back(z);
    }
    auto fe = plotinfo->main.fortress_entity;
    if (ranges.empty() || !fe)
        return;

    for (auto sqid : fe->squads)
    {
        auto sq = df::squad::find(sqid);
        if (!sq)
            continue;
        int32_t ranged = 0;
        for (auto pos : sq->positions)
        {
            if (!pos)
                continue;
            for (auto iid : pos->equipment.assigned_items)
            {
                auto w = virtual_cast<df::item_weaponst>(df::item::find(iid));
                if (w && w->subtype && w->subtype->skill_ranged != job_skill::NONE)
                {
                    ranged++;
                    break;
                }
            }
        }
        if (ranged < 3)
            continue;
        // already training on a range?
        bool has = false;
        df::coord home;
        for (auto rm : sq->rooms)
        {
            auto z = virtual_cast<df::building_civzonest>(df::building::find(rm->building_id));
            if (!z)
                continue;
            if (z->type == civzone_type::ArcheryRange && rm->mode.bits.train)
                has = true;
            if (z->type == civzone_type::Barracks && !home.isValid())
                home = df::coord(z->centerx, z->centery, z->z);
        }
        if (has)
            continue;
        df::building_civzonest *best = nullptr;
        int32_t best_d = 0;
        for (auto z : ranges)
        {
            int32_t d = home.isValid() ? std::abs(z->centerx - home.x) + std::abs(z->centery - home.y) + 4 * std::abs(z->z - home.z) : 0;
            if (!best || d < best_d)
            {
                best = z;
                best_d = d;
            }
        }
        df::squad_use_flags flags;
        flags.whole = 0;
        flags.bits.train = 1;
        Military::updateRoomAssignments(sq->id, best->id, flags);
        std::string nm = !sq->alias.empty() ? sq->alias : AI::describe_name(sq->name, true);
        if (nm.empty())
            nm = stl_sprintf("squad %d", sq->id);
        ai.debug(out, stl_sprintf("[MILITARY] %s (%d crossbows/bows) trains on the archery range %d", nm.c_str(), ranged, best->id));
    }
}

// Chantedink 265-03-15: Atir, drafted again minutes earlier, was killed by an
// agitated pygmy mammoth at 26,79,175 right after "cancels Pickup equipment:
// Interrupted by a agitated pygmy mammoth"; 67 assigned uniform pieces lay
// loose outside (the 264-10 raid's battlefield and the map edges), and every
// kill order sends their owners out to fetch them, into the danger (gamelog:
// ~210 pickup trips interrupted by birds, mammoths and goblins in one stretch).
// While danger lasts those pieces are forbidden: forbidden items are never
// fetched, and they stay assigned, so DF hands them to nobody else (a hand
// test that only unassigned one saw it given to another soldier in ~1300
// ticks). Their ids live in site data so the stand-down after a reload still
// gives back exactly ours (DF's own dead-dwarf forbids are left alone).
static const char *GEAR_HELD_KEY = "df-ai/gear-held-outside";

std::set<int32_t> outside_gear_held()
{
    std::set<int32_t> held;
    auto pd = World::GetPersistentSiteData(GEAR_HELD_KEY, false);
    if (!pd.isValid())
        return held;
    std::istringstream in(pd.val());
    std::string tok;
    while (std::getline(in, tok, ','))
        if (!tok.empty())
            held.insert(std::atoi(tok.c_str()));
    return held;
}

void Population::hold_outside_gear(color_ostream & out, bool hold)
{
    auto pd = World::GetPersistentSiteData(GEAR_HELD_KEY, hold);
    if (!pd.isValid())
        return; // nothing held and nothing to hold
    std::set<int32_t> held;
    {
        std::istringstream in(pd.val());
        std::string tok;
        while (std::getline(in, tok, ','))
            if (!tok.empty())
                held.insert(std::atoi(tok.c_str()));
    }
    if (!hold)
    {
        size_t back = 0;
        for (auto id : held)
        {
            auto it = df::item::find(id);
            if (it && it->flags.bits.forbid)
            {
                it->flags.bits.forbid = 0;
                back++;
            }
        }
        World::DeletePersistentData(pd);
        if (back)
            ai.debug(out, stl_sprintf("[MILITARY] stand down: %d uniform piece(s) lying outside may be fetched again", int(back)));
        return;
    }
    auto fe = plotinfo->main.fortress_entity;
    if (!fe)
        return;
    size_t added = 0;
    for (auto sqid : fe->squads)
    {
        auto sq = df::squad::find(sqid);
        if (!sq)
            continue;
        for (auto pos : sq->positions)
        {
            if (!pos)
                continue;
            FOR_ENUM_ITEMS(uniform_category, cat)
            {
                if (cat < 0)
                    continue;
                for (auto spec : pos->equipment.uniform[cat])
                {
                    for (auto id : spec->assigned)
                    {
                        auto it = df::item::find(id);
                        if (!it || !it->flags.bits.on_ground || it->flags.bits.in_inventory || it->flags.bits.in_building ||
                            it->flags.bits.in_job || it->flags.bits.forbid || it->flags.bits.construction)
                            continue;
                        auto des = Maps::getTileDesignation(it->pos);
                        if (!des || !des->bits.outside)
                            continue;
                        it->flags.bits.forbid = 1;
                        held.insert(id);
                        added++;
                    }
                }
            }
        }
    }
    if (!added)
        return;
    std::ostringstream s;
    for (auto id : held)
        s << id << ",";
    pd.val() = s.str();
    ai.debug(out, stl_sprintf("[MILITARY] danger: %d uniform piece(s) lying outside forbidden so nobody walks out for them (%d held)", int(added), int(held.size())));
}

void Population::battle_stations(color_ostream & out, bool danger, size_t cap)
{
    auto fe = plotinfo->main.fortress_entity;
    if (!fe)
        return;
    int32_t ready = routine_named("Ready"), train = routine_named("Staggered training");
    if (danger)
    {
        battle_quiet = 0;
        hold_outside_gear(out, true);
        int32_t off = routine_named("Off duty");
        size_t called = 0; // soldiers called out so far (cap: 0 = every squad)
        for (auto sqid : fe->squads)
        {
            auto sq = df::squad::find(sqid);
            if (!sq || sq->assigned_army_controller_id != -1)
                continue; // away on a mission
            if (cap && called >= cap)
                continue; // enough squads for one creature: the rest keep working
            if (!squad_armed(sq))
            {
                // no weapons: off duty, so the civilian alert takes them into
                // the Safety burrow, and no kill or muster orders
                if (off >= 0)
                    sq->cur_routine_idx = off;
                for (size_t i = 0; i < sq->orders.size(); i++)
                {
                    auto o = sq->orders[i];
                    if (strict_virtual_cast<df::squad_order_kill_listst>(o) || is_muster(ai, strict_virtual_cast<df::squad_order_movest>(o)))
                    {
                        vector_erase_at(sq->orders, i);
                        i--;
                    }
                }
                request_equipment(sq);
                if (sheltering.insert(sq->id).second)
                    ai.debug(out, "[MILITARY] " + squad_label(sq) + " has no weapons: off duty, sheltering with the civilians until armed");
                continue;
            }
            if (sheltering.erase(sq->id))
                ai.debug(out, "[MILITARY] " + squad_label(sq) + " is armed again: back to the fight");
            called += size_t(std::count_if(sq->positions.begin(), sq->positions.end(), [](df::squad_position *p) { return p && p->occupant != -1; }));
            if (ready >= 0 && sq->cur_routine_idx != ready)
            {
                sq->cur_routine_idx = ready;
                request_equipment(sq);
            }
            bool kill_held = std::any_of(sq->orders.begin(), sq->orders.end(), [](df::squad_order *o) { return strict_virtual_cast<df::squad_order_kill_listst>(o) != nullptr; });
            if (!kill_held && !squad_kitted(sq))
            {
                // weapons assigned but still in storage: fetch them first,
                // no muster at the gate bare-handed
                for (size_t i = 0; i < sq->orders.size(); i++)
                {
                    if (is_muster(ai, strict_virtual_cast<df::squad_order_movest>(sq->orders[i])))
                    {
                        vector_erase_at(sq->orders, i);
                        i--;
                    }
                }
                if (kitting.insert(sq->id).second)
                    ai.debug(out, "[MILITARY] " + squad_label(sq) + " is fetching its weapons: no orders until half of it is armed");
                continue;
            }
            if (kitting.erase(sq->id))
                ai.debug(out, "[MILITARY] " + squad_label(sq) + " has its weapons: joins the fight");
            bool has_kill = false;
            df::squad_order_movest *muster = nullptr;
            size_t muster_i = 0;
            for (size_t i = 0; i < sq->orders.size(); i++)
            {
                if (strict_virtual_cast<df::squad_order_kill_listst>(sq->orders[i]))
                    has_kill = true;
                else if (auto mv = strict_virtual_cast<df::squad_order_movest>(sq->orders[i]))
                    if (is_muster(ai, mv)) { muster = mv; muster_i = i; }
            }
            if (muster && !has_kill && muster->pos != muster_point())
            {
                vector_erase_at(sq->orders, muster_i); // the gate moved: muster anew
                muster = nullptr;
            }
            if (!has_kill && !muster && muster_point().isValid())
            {
                auto mv = df::allocate<df::squad_order_movest>();
                mv->year = *cur_year;
                mv->year_tick = *cur_year_tick;
                mv->pos = muster_point();
                mv->point_id = -1;
                sq->orders.push_back(mv);
            }
            else if (has_kill && muster)
            {
                vector_erase_at(sq->orders, muster_i); // engage: the muster is over
            }
        }
        if (!battle_mode)
        {
            battle_mode = true;
            battle_since = int64_t(*cur_year) * 403200 + *cur_year_tick;
            battle_gathered = false;
            ai.debug(out, stl_sprintf("[MILITARY] battle stations: %s on the Ready routine in full uniform%s", cap ? stl_sprintf("squads with about %d soldiers", int(cap)).c_str() : "every squad", invaders_far ? stl_sprintf(", mustering at the gate while %d invaders approach", invaders_far).c_str() : ""));
        }
        return;
    }
    if (++battle_quiet < 8)
        return;
    hold_outside_gear(out, false);
    // quiet: back to training (also catches a battle interrupted by a reload)
    bool any = false;
    for (auto sqid : fe->squads)
    {
        auto sq = df::squad::find(sqid);
        if (!sq)
            continue;
        if (ready >= 0 && train >= 0 && (sq->cur_routine_idx == ready || (sheltering.count(sq->id) && sq->cur_routine_idx == 0)))
        {
            sq->cur_routine_idx = train;
            any = true;
        }
        for (size_t i = 0; i < sq->orders.size(); i++)
        {
            auto mv = strict_virtual_cast<df::squad_order_movest>(sq->orders[i]);
            if (is_muster(ai, mv))
            {
                vector_erase_at(sq->orders, i);
                i--;
                any = true;
            }
        }
    }
    if (battle_mode || any)
        ai.debug(out, "[MILITARY] stand down: squads back to staggered training");
    battle_mode = false;
    battle_since = -1;
    battle_gathered = false;
    sheltering.clear();
    kitting.clear();
}

// Boatsbrands (183 dwarves) died of thirst with ~7,800 drinks in stock and
// 929 "Drink: forbidden area" cancellations: civilian alerts for an adder, a
// giant snail and a giant butterfly ran 22 and 20 days, and the Safety burrow
// was flooded from whichever citizen happened to be indoors, which can be a
// walled-off building with nothing to drink. Now the burrow is grown from
// the dining hall and always holds the dining hall, the food (drink)
// stockpiles and the wells, and a thirsty or hungry fort gets a drink break
// unless the danger is a siege or a great beast.
// Faintbridges (148, ralph run 416): the fort's only working wells were the
// four low wells a helper script sank in a sealed shaft 30+ levels down, and
// the Safety burrow (cut to 4 levels below the lowest bedroom, plus df-ai's
// own cistern rooms) held none of them. Through a three-month alert every
// carer cancelled "Give water / Clean patient: No water source" (119 of 3000
// gamelog lines) and 17 wounded died of thirst in their hospital beds. Every
// well with real water under it (first water 3/7+, or 7/7 further down the
// same column, as DF wants) goes into the shelter with its ring of tiles,
// unless a danger stands within 20 tiles / 8 levels of it. Burrows limit
// where civilians work, not where they walk, so the well is enough.
static size_t safety_add_wells(df::burrow *safety)
{
    std::vector<df::coord> foes;
    for (auto u : world->units.active)
    {
        if (!u || !Units::isAlive(u) || u->flags1.bits.caged || u->flags1.bits.chained || u->flags1.bits.inactive)
            continue;
        if (Units::isDanger(u) || u->flags1.bits.active_invader || u->flags1.bits.marauder)
            foes.push_back(Units::getPosition(u));
    }
    size_t added = 0;
    for (auto b : world->buildings.other[buildings_other_id::WELL])
    {
        if (!b || b->getType() != building_type::Well)
            continue;
        df::coord w(b->centerx, b->centery, b->z);
        bool wet = false;
        bool first_seen = false;
        for (int z = w.z - 1; z >= 0 && z >= w.z - 40; z--)
        {
            df::coord t(w.x, w.y, z);
            auto d = Maps::getTileDesignation(t);
            if (!d)
                break;
            if (d->bits.flow_size > 0 && d->bits.liquid_type == tile_liquid::Water)
            {
                if (!first_seen && d->bits.flow_size >= 3)
                {
                    wet = true;
                    break;
                }
                first_seen = true;
                if (d->bits.flow_size == 7)
                {
                    wet = true;
                    break;
                }
                continue;
            }
            if (first_seen)
                break;
            df::tiletype *tt = Maps::getTileType(t);
            if (!tt || ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) == tiletype_shape_basic::Wall)
                break;
        }
        if (!wet)
            continue;
        bool near_foe = false;
        for (auto &f : foes)
        {
            if (std::abs(f.x - w.x) <= 20 && std::abs(f.y - w.y) <= 20 && std::abs(f.z - w.z) <= 8)
            {
                near_foe = true;
                break;
            }
        }
        if (near_foe)
            continue;
        for (int dx = -1; dx <= 1; dx++)
            for (int dy = -1; dy <= 1; dy++)
            {
                df::coord t(w.x + dx, w.y + dy, w.z);
                if (Maps::isValidTilePos(t) && !Burrows::isAssignedTile(safety, t))
                    Burrows::setAssignedTile(safety, t, true);
            }
        added++;
    }
    return added;
}

// free drink units on the Safety burrow's tiles (0 if there is no burrow)
static size_t safety_drink()
{
    df::burrow *safety = nullptr;
    for (auto b : plotinfo->burrows.list)
        if (b && b->name == "Safety")
            safety = b;
    if (!safety)
        return 0;
    size_t n = 0;
    for (auto it : world->items.other[items_other_id::DRINK])
    {
        if (!it || it->flags.bits.forbid || it->flags.bits.in_job || it->flags.bits.dump || it->flags.bits.trader)
            continue;
        df::coord p = Items::getPosition(it);
        if (p.isValid() && Burrows::isAssignedTile(safety, p))
            n += it->getStackSize();
    }
    return n;
}

void Population::civilian_alert(color_ostream & out, bool danger, bool great_danger, size_t raiders_left)
{
    static int quiet_checks = 0;
    static int break_checks = 0;
    auto & alerts = plotinfo->alerts;
    if (break_checks > 0)
    {
        // a drink break: no alert until it's over (sieges and great beasts
        // end it at once: they are worth a dry throat)
        if (!great_danger)
        {
            break_checks--;
            return;
        }
        break_checks = 0;
    }
    // Checked before the quiet-wait below: Thikut "Merchantbrushed" (229)
    // went moody inside an alert whose danger had already gone; the alert
    // waits 8 quiet checks (days at a slow update), the mood block never
    // ran, and she stood at her station unable to claim a workshop.
    // A strange mood still gathering items must be free to walk the fort:
    // Olin "Cloistercanyon" (Showerwheels, 220) waited 16 days for raw glass
    // inside a civilian alert for a harmless danger, and when the glass was
    // made outside the Safety burrow he cancelled "Strange mood: Forbidden
    // area" and went stark raving mad. No alert while a mood is gathering,
    // unless the danger is great (siege, raid party, megabeast) and no moody
    // dwarf is close to dying of thirst or hunger.
    {
        size_t gathering = 0, urgent = 0;
        for (auto id : citizen)
        {
            auto u = df::unit::find(id);
            if (!u || u->mood < mood_type::Fey || u->mood > mood_type::Fell || !u->job.current_job)
                continue;
            auto job = u->job.current_job;
            if (job->items.size() >= job->job_items.elements.size() && Job::getHolder(job))
            {
                // every requirement has at least as many attachments; check
                // each index really has one
                bool all = true;
                for (size_t idx = 0; idx < job->job_items.elements.size() && all; idx++)
                {
                    bool has = false;
                    for (auto r : job->items)
                        if (r && r->job_item_idx == int32_t(idx))
                            has = true;
                    all = has;
                }
                if (all)
                    continue;
            }
            gathering++;
            // Near death only: a moody dwarf neither eats nor drinks (wiki
            // Strange mood), and dies of thirst at 75000 / starves past
            // 100000 (wiki Thirst, Food). The old 30000 / 50000 marks were
            // passed by nearly every mood a few days in (dwarves eat at
            // ~45000), so one possessed planter gathering wood held the
            // alert off through "The Squeezing Siege" (Chantedink 239-07-09:
            // battle stations for every squad, no alert, 3 civilians killed
            // outside). Above 60000 thirst the dwarf has ~12 game days left.
            if (u->counters2.thirst_timer > 60000 || u->counters2.hunger_timer > 90000)
                urgent++;
        }
        if (gathering && (!great_danger || urgent))
        {
            // never silent: a siege once came with no alert line at all
            static bool mood_hold_logged = false;
            if (danger && alerts.civ_alert_idx <= 0 && !mood_hold_logged)
                ai.debug(out, stl_sprintf("[MILITARY] danger on the map, but %zu strange mood(s) still gathering items (%zu near death of thirst or hunger, great danger: %s): no civilian alert yet", gathering, urgent, great_danger ? "yes" : "no"));
            mood_hold_logged = danger;
            if (alerts.civ_alert_idx > 0)
            {
                alerts.civ_alert_idx = 0;
                ai.debug(out, stl_sprintf("[MILITARY] civilian alert lifted: %zu strange mood(s) still gathering items (a moody dwarf sent out of the burrow goes insane)", gathering));
            }
            break_checks = great_danger ? 0 : 10;
            return;
        }
    }

    if (!danger)
    {
        // Keep an alert that is up while any raider it was raised for is
        // still about (reachable, revealed), even when fewer than the 3 that
        // count as an invasion are left and they stand out past home: the
        // raise test is 3+, the keep test 1+. Sculpturebells 118-03-23 (ralph
        // run 329): an ambush of 4 raised the alert, 2 were taken out, and
        // the alert was lifted 8 checks later while the other 2 goblin
        // spearmen were killing dwarves at the farm house 28 tiles out (the
        // stay-home rule counts them as far invaders, which never fed the
        // alert's danger test).
        static bool keep_logged = false;
        if (alerts.civ_alert_idx > 0 && raiders_left > 0)
        {
            quiet_checks = 0;
            if (!keep_logged)
                ai.debug(out, stl_sprintf("[MILITARY] civilian alert kept: %zu raider(s) still about", raiders_left));
            keep_logged = true;
            return;
        }
        keep_logged = false;
        if (alerts.civ_alert_idx > 0 && ++quiet_checks >= 8)
        {
            alerts.civ_alert_idx = 0;
            ai.debug(out, "[MILITARY] danger gone: civilian alert lifted");
        }
        return;
    }
    quiet_checks = 0;

    if (alerts.civ_alert_idx > 0)
    {
        if (great_danger)
            return;
        size_t dry = 0;
        for (auto id : citizen)
        {
            auto u = df::unit::find(id);
            if (u && (u->counters2.thirst_timer > 30000 || u->counters2.hunger_timer > 50000))
                dry++;
        }
        // No break when the shelter itself holds drink for everyone: the
        // break sends the fort back out to whatever made them thirsty. At
        // Chantedink (253) riderless invader fliers over the yard interrupted
        // every Drink job outside, while the Safety burrow held 4700 drinks.
        if (dry >= 3 && dry * 20 >= citizen.size() && safety_drink() >= citizen.size())
        {
            static int64_t logged_at = -1;
            int64_t now = int64_t(*cur_year) * 403200 + *cur_year_tick;
            if (logged_at < 0 || now - logged_at > 12000 || now < logged_at)
            {
                logged_at = now;
                ai.debug(out, stl_sprintf("[MILITARY] %zu of %zu citizens thirsty or hungry, but the Safety burrow holds drink for all: no drink break", dry, citizen.size()));
            }
            return;
        }
        if (dry >= 3 && dry * 20 >= citizen.size()) // 3+ and 5%+ of the fort
        {
            alerts.civ_alert_idx = 0;
            break_checks = 40;
            ai.debug(out, stl_sprintf("[MILITARY] civilian alert lifted for a drink break: %zu of %zu citizens thirsty or hungry", dry, citizen.size()));
        }
        return;
    }

    // find or create the Safety burrow
    df::burrow *safety = nullptr;
    for (auto b : plotinfo->burrows.list)
    {
        if (b && b->name == "Safety")
            safety = b;
    }
    if (!safety)
    {
        safety = df::allocate<df::burrow>();
        safety->id = plotinfo->burrows.next_id++;
        safety->name = "Safety";
        safety->tile = 8;
        safety->fg_color = 7;
        safety->bg_color = 0;
        plotinfo->burrows.list.push_back(safety);
    }

    // (re)flood the indoor fort, so the burrow keeps up with new digging:
    // from the dining hall (the heart of the fort, by the drinks), else from
    // a citizen standing inside
    df::coord seed_pos;
    bool have_seed = false;
    if (room *hall = ai.find_room(room_type::dininghall, [](room *r) -> bool { return r->status == room_status::finished; }))
    {
        seed_pos = (hall->min + hall->max) / 2;
        have_seed = true;
    }
    for (auto id : citizen)
    {
        if (have_seed)
            break;
        auto u = df::unit::find(id);
        auto d = u ? Maps::getTileDesignation(u->pos) : nullptr;
        if (d && !d->bits.outside && !d->bits.flow_size)
        {
            seed_pos = u->pos;
            have_seed = true;
        }
    }
    if (have_seed)
    {
        std::ofstream discard;
        color_ostream_wrapper discard_wrapper(discard);
        // DFHack's flood-add stops at tiles already in the burrow, and the
        // seed is in it from the last alert, so a re-flood added nothing:
        // Chantedink's Safety burrow stayed the size of the 16-dwarf fort of
        // its first alert (148 of 248 stockpiles outside it at 119 dwarves),
        // and two 3-day alerts logged 10680 "Store item in bin: Drop-off
        // inaccessible" cancels. Clear it first so the flood really grows.
        Burrows::clearTiles(safety);
        Core::getInstance().runCommand(discard_wrapper, stl_sprintf("burrow tiles flood-add Safety -c %d,%d,%d", seed_pos.x, seed_pos.y, seed_pos.z));

        // The 3D flood follows stairs down to the mines and caverns, which is
        // exactly where forgotten beasts come from: 15 dwarves died inside
        // the "Safety" burrow 30 levels below the living quarters. Keep only
        // the levels from 4 below the lowest bedroom up.
        int16_t lowest = 0x7fff;
        ai.find_room(room_type::bedroom, [&lowest](room *r) -> bool
        {
            if (r->min.z < lowest)
                lowest = r->min.z;
            return false; // visit them all
        });
        if (lowest != 0x7fff && lowest > 4)
        {
            Core::getInstance().runCommand(discard_wrapper, stl_sprintf("burrow tiles box-remove Safety 0,0,0 %d,%d,%d",
                world->map.x_count - 1, world->map.y_count - 1, lowest - 5));
        }

        // no sheltering in the doorway (see safety_drop_entrances)
        size_t entrances = 0;
        size_t dropped = safety_drop_entrances(safety, 5, 3, entrances);
        if (dropped)
            ai.debug(out, stl_sprintf("[MILITARY] Safety burrow: %zu tiles near %zu entrance tile(s) left out", dropped, entrances));

        // whatever the flood reached, the drinks and the water are inside
        for (auto t : {room_type::dininghall, room_type::cistern, room_type::stockpile})
        {
            ai.find_room(t, [&](room *r) -> bool
            {
                if (r->status != room_status::finished && r->status != room_status::dug)
                    return false;
                if (r->type == room_type::stockpile && r->stockpile_type != stockpile_type::food)
                    return false;
                Core::getInstance().runCommand(discard_wrapper, stl_sprintf("burrow tiles box-add Safety %d,%d,%d %d,%d,%d",
                    r->min.x, r->min.y, r->min.z, r->max.x, r->max.y, r->max.z));
                return false; // visit them all
            });
        }
        // Helpers' gun posts (run 542, FIX_PLAN 189): the clearTiles above
        // took the farm house and the bunkers out of the burrow, and DF
        // checked the gun crews before the helpers' 5-tick watchers put them
        // back: at the 195-07-13 raise 9 operators cancelled "Fire bolt
        // thrower: Forbidden area", walked out of the house door toward the
        // fort, and 5 of them died in the yard within 700 ticks; 0 of 11 guns
        // were manned in the whole siege. Add them in this same update.
        size_t kept = 0;
        for (auto & o : shelter_keep_by)
        {
            for (auto & b : o.second)
            {
                Core::getInstance().runCommand(discard_wrapper, stl_sprintf("burrow tiles box-add Safety %d,%d,%d %d,%d,%d",
                    b.first.x, b.first.y, b.first.z, b.second.x, b.second.y, b.second.z));
                kept++;
            }
        }
        if (kept)
            ai.debug(out, stl_sprintf("[MILITARY] Safety burrow: %zu gun post box(es) kept inside from the start", kept));
        size_t wells = safety_add_wells(safety);
        ai.debug(out, stl_sprintf("[MILITARY] Safety burrow: %zu well(s) with water inside", wells));
    }

    // find or create the alert that uses it
    int32_t idx = -1;
    for (size_t i = 0; i < alerts.list.size(); i++)
    {
        auto a = alerts.list[i];
        if (a && a->name == "Civilian alert")
            idx = int32_t(i);
    }
    if (idx == -1)
    {
        auto a = df::allocate<df::alert_statest>();
        a->id = alerts.next_id++;
        a->name = "Civilian alert";
        alerts.list.push_back(a);
        idx = int32_t(alerts.list.size() - 1);
    }
    auto a = alerts.list[idx];
    if (std::find(a->burrows.begin(), a->burrows.end(), safety->id) == a->burrows.end())
        a->burrows.push_back(safety->id);

    alerts.civ_alert_idx = idx;
    ai.debug(out, "[MILITARY] danger on the map: civilian alert, everyone into the Safety burrow");
}

bool Population::is_doctor(df::unit *u)
{
    for (auto occ : u->occupations)
    {
        if (occ && occ->type == occupation_type::DOCTOR)
            return true;
    }
    return false;
}

// A parent carries their baby into battle (and babies die there).
bool Population::carries_baby(df::unit *u)
{
    for (auto other : world->units.active)
    {
        if (other && Units::isBaby(other) && Units::isAlive(other) &&
            (other->relationship_ids[unit_relationship_type::Mother] == u->id || other->relationship_ids[unit_relationship_type::Father] == u->id))
            return true;
    }
    return false;
}

// Training rotates through every squad over the year (or, with
// config.train_all_year, the owner's Q40 default, every squad trains every
// month and only its guard-post months are spent on guard). Squads are split into
// G groups (G = number of squads, at least 2, at most 4); group k trains in
// the months m with m % G == k, so each squad trains 12/G months spread over
// the year and only about 1/G of the army trains at a time while the rest
// works. Squads sharing a barracks get different groups where possible, so a
// barracks holds one training squad at a time. This rewrites each fort
// squad's "Staggered training" routine and puts off-duty squads with a
// barracks on it.
void Population::schedule_training(color_ostream & out)
{
    auto entity = plotinfo->main.fortress_entity;
    if (!entity)
        return;

    int32_t routine_idx = -1;
    auto & routines = plotinfo->alerts.routines;
    for (size_t i = 0; i < routines.size(); i++)
    {
        if (routines.at(i)->name == "Staggered training")
            routine_idx = int32_t(i);
    }
    if (routine_idx == -1 && routines.size() > 1)
        routine_idx = 1;
    if (routine_idx == -1)
        return;

    std::vector<df::squad *> squads;
    for (auto sqid : entity->squads)
    {
        auto squad = df::squad::find(sqid);
        if (!squad || size_t(routine_idx) >= squad->schedule.routine.size())
            continue;
        if (std::none_of(squad->positions.begin(), squad->positions.end(), [](df::squad_position *p) { return p && p->occupant != -1; }))
            continue;
        squads.push_back(squad);
    }
    if (squads.empty())
        return;
    std::sort(squads.begin(), squads.end(), [](df::squad *a, df::squad *b) { return a->id < b->id; });

    int32_t groups = std::min(std::max(int32_t(squads.size()), int32_t(2)), int32_t(4));

    auto barracks_of = [](df::squad *squad) -> int32_t
    {
        for (auto r : squad->rooms)
        {
            auto z = virtual_cast<df::building_civzonest>(df::building::find(r->building_id));
            if (z && z->type == civzone_type::Barracks)
                return z->id;
        }
        return -1;
    };

    std::map<int32_t, std::vector<int32_t>> taken_by_barracks; // barracks -> groups already training there
    std::vector<int32_t> group_load(groups, 0);
    for (size_t k = 0; k < squads.size(); k++)
    {
        auto squad = squads.at(k);
        int32_t bar = barracks_of(squad);

        // least-loaded group that no other squad in this barracks uses
        int32_t group = -1;
        auto & taken = taken_by_barracks[bar];
        if (int32_t(taken.size()) >= groups)
            taken.clear();
        for (int32_t g = 0; g < groups; g++)
        {
            if (bar != -1 && std::find(taken.begin(), taken.end(), g) != taken.end())
                continue;
            if (group == -1 || group_load.at(g) < group_load.at(group))
                group = g;
        }
        if (group == -1)
            group = int32_t(k % groups);
        taken.push_back(group);
        group_load.at(group)++;

        auto rt = squad->schedule.routine.at(routine_idx);
        int32_t members = int32_t(squad->positions.size());

        // guard duty: in a month it doesn't train, a squad may stand guard at
        // one of the posts. Each month the posts go to different squads in
        // turn, so every post has a guard most months and the duty rotates.
        int32_t N = int32_t(squads.size()), G = int32_t(guard_posts.size());
        auto guard_post = [&](int32_t m) -> int32_t
        {
            if (G == 0 || (!config.train_all_year && m % groups == group))
                return -1;
            // the year moves it on, so with more squads than months every
            // squad takes its turn over the years
            int32_t slot = int32_t((k + size_t(m) + size_t(12 * std::max(*cur_year, int32_t(0)))) % size_t(N));
            return slot < G ? slot : -1;
        };
        // a training month: all year (except guard months) or this group's
        auto trains = [&](int32_t m) -> bool
        {
            return config.train_all_year ? guard_post(m) == -1 : m % groups == group;
        };

        bool already = true;
        for (int32_t m = 0; m < 12; m++)
        {
            bool want = trains(m);
            int32_t post = guard_post(m);
            auto & orders = rt->month[m].orders;
            bool has = orders.size() == 1 && orders.at(0) && strict_virtual_cast<df::squad_order_trainst>(orders.at(0)->order);
            df::squad_order_movest *mv = orders.size() == 1 && orders.at(0) ? strict_virtual_cast<df::squad_order_movest>(orders.at(0)->order) : nullptr;
            if (want)
            {
                if (!has)
                    already = false;
            }
            else if (post != -1)
            {
                if (!mv || mv->pos != guard_posts.at(post))
                    already = false;
            }
            else if (!orders.empty())
                already = false;
        }

        if (!already)
        {
            std::vector<df::squad_schedule_order *> spare;
            for (int32_t m = 0; m < 12; m++)
            {
                auto & orders = rt->month[m].orders;
                for (auto o : orders)
                {
                    if (o && strict_virtual_cast<df::squad_order_trainst>(o->order))
                        spare.push_back(o);
                }
                orders.clear(); // other orders are dropped (not freed: pool-allocated)
                for (auto a : rt->month[m].order_assignments)
                {
                    if (a)
                        a->assigned_order_idx = -1;
                }
            }
            for (int32_t m = 0; m < 12; m++)
            {
                int32_t post = guard_post(m);
                if (post != -1)
                {
                    auto o = df::allocate<df::squad_schedule_order>();
                    auto mv = df::allocate<df::squad_order_movest>();
                    mv->year = *cur_year;
                    mv->year_tick = *cur_year_tick;
                    mv->pos = guard_posts.at(post);
                    mv->point_id = -1;
                    o->order = mv;
                    o->positions.resize(squad->positions.size(), false);
                    rt->month[m].orders.push_back(o);
                    continue;
                }
                if (!trains(m))
                    continue;
                df::squad_schedule_order *o = nullptr;
                if (!spare.empty())
                {
                    o = spare.back();
                    spare.pop_back();
                }
                else
                {
                    o = df::allocate<df::squad_schedule_order>();
                    auto train = df::allocate<df::squad_order_trainst>();
                    train->year = *cur_year;
                    train->year_tick = *cur_year_tick;
                    o->order = train;
                    o->positions.resize(squad->positions.size(), false);
                }
                rt->month[m].orders.push_back(o);
            }
            std::string months;
            for (int32_t m = 0; m < 12; m++)
                months += trains(m) ? 'T' : guard_post(m) != -1 ? 'G' : '.';
            ai.debug(out, stl_sprintf("[MILITARY] training rotation: squad %d %s: group %d of %d, months %s", squad->id, squad_label(squad).c_str(), group + 1, groups, months.c_str()));
        }
        // A training month must be a uniform month. DF's "Staggered training"
        // routine has its own on/off pattern (3 months in uniform, 3 out) that
        // doesn't line up with the rotation above, so one of every squad's
        // three training months fell in an off month (Chantedink 262: all 6
        // crossbow squads): soldiers out of uniform train with no crossbow,
        // quiver or bolts, and DF hands a squad no ammo at all then. The
        // rotation owns the training months, so it owns their uniform too.
        int32_t dressed = 0;
        for (int32_t m = 0; m < 12; m++)
        {
            if (trains(m) && rt->month[m].uniform_mode != df::squad_civilian_uniform_type::Regular)
            {
                rt->month[m].uniform_mode = df::squad_civilian_uniform_type::Regular;
                dressed++;
            }
        }
        if (dressed)
            ai.debug(out, stl_sprintf("[MILITARY] squad %d %s: %d training month(s) set to wear the uniform (were off duty)", squad->id, squad_label(squad).c_str(), dressed));
        // DF's default "Staggered training" leaves its off months at sleep
        // None, and soldiers then sleep wherever they stand: Chantedink 210,
        // ~70 rough-floor/mud/grass thoughts in None months vs 3 in
        // AnywhereAtWill months (the Off duty routine's value), with beds free.
        int32_t slept_fixed = 0;
        for (int32_t m = 0; m < 12; m++)
        {
            if (rt->month[m].sleep_mode == squad_sleep_option_type::None)
            {
                rt->month[m].sleep_mode = squad_sleep_option_type::AnywhereAtWill;
                slept_fixed++;
            }
        }
        if (slept_fixed)
            ai.debug(out, stl_sprintf("[MILITARY] squad %d %s: %d month(s) set to sleep in bed at will (were None)", squad->id, squad_label(squad).c_str(), slept_fixed));
        // owner Q41: with train_all_year only train_share percent of the
        // squad's soldiers (at least 2, for sparring) follow the training
        // order; DF leaves the rest with no order, free for civilian work.
        // Count only soldiers ON THE MAP. DF re-picks the current month's
        // trainers at each day start: a position whose soldier is away (the
        // militia captains stuck in DF's "has returned" loop) goes to -1 and
        // a present member is put on the order to keep min_count, so a
        // rotation that counted the absent captain undid DF every day and DF
        // undid it back (Faintbridges 166, run 442: all 17 squads logged
        // "1 set to train" every game day). Absent soldiers' places are
        // left to DF.
        int32_t occupied = int32_t(std::count_if(squad->positions.begin(), squad->positions.end(), [](df::squad_position *p) { return position_unit_on_map(p) != nullptr; }));
        int32_t trainers = members;
        if (config.train_all_year && config.train_share < 100)
            trainers = std::min(members, std::max(int32_t(2), (occupied * config.train_share + 99) / 100));
        int32_t retuned = 0;
        for (int32_t m = 0; m < 12; m++)
        {
            for (auto o : rt->month[m].orders)
            {
                // the training share trains; four stand guard (the rest work)
                if (!o)
                    continue;
                int32_t want = strict_virtual_cast<df::squad_order_movest>(o->order) ? std::min(members, int32_t(4)) : trainers;
                if (o->min_count != want)
                {
                    o->min_count = want;
                    retuned++;
                }
            }
        }
        if (retuned)
            ai.debug(out, stl_sprintf("[MILITARY] squad %d %s: %d of %d soldiers train each month, the rest work (%d order(s) set)", squad->id, squad_label(squad).c_str(), trainers == members ? occupied : std::min(trainers, occupied), occupied, retuned));
        // min_count alone frees nobody: DF assigns EVERY position to the
        // month's order (order_assignments[pos].assigned_order_idx = 0), so
        // all 10 stood waiting with no job (Faintbridges 163, run 436: 50 of
        // 60 soldiers jobless after min_count 5). A position set to -1 has no
        // order and takes civilian jobs at once (live test: 5 of 5 freed
        // soldiers working within ~4000 ticks, the other 5 started training).
        // Which soldiers train turns with the month, so everyone trains about
        // train_share percent of the year. Guard months are left to DF.
        int32_t freed = 0, reassigned = 0;
        std::vector<int32_t> filled;
        for (int32_t i = 0; i < int32_t(squad->positions.size()); i++)
        {
            if (position_unit_on_map(squad->positions.at(i)))
                filled.push_back(i);
        }
        int32_t nfilled = int32_t(filled.size());
        // The CURRENT month is DF's once it holds the right number of
        // trainers: at each day start DF takes a soldier it can't train (a
        // wounded one resting in hospital) off the order and puts a free
        // squadmate on in his place, keeping min_count. Writing the formula
        // back undid that every game day and DF undid it again (Faintbridges
        // 168 after the siege, run 447: squads 171/173 logged "1 freed, 1 set
        // to train" every day for 47 days, each time the patient's place).
        // So the current month is only corrected when it holds MORE trainers
        // than wanted (new recruits join on the order), freeing as few places
        // as possible and the formula's free places first. Fewer is left
        // alone: DF tops the order up itself at each day start, and a short
        // order means DF found nobody able (adding the patient back was the
        // fight). Later months follow the formula, which keeps it fair.
        int32_t cur_m = int32_t(*cur_year_tick / 33600);
        for (int32_t m = 0; m < 12 && nfilled > 0; m++)
        {
            auto & orders = rt->month[m].orders;
            if (orders.size() != 1 || !orders.at(0) || !strict_virtual_cast<df::squad_order_trainst>(orders.at(0)->order))
                continue;
            auto & oa = rt->month[m].order_assignments;
            if (m == cur_m)
            {
                int32_t want_n = std::min(trainers, nfilled);
                int32_t have = 0;
                for (int32_t k2 = 0; k2 < nfilled; k2++)
                {
                    int32_t pos = filled.at(k2);
                    if (pos < int32_t(oa.size()) && oa.at(pos) && oa.at(pos)->assigned_order_idx == 0)
                        have++;
                }
                // two passes: first the places the formula frees, then any
                for (int32_t pass = 0; pass < 2 && have > want_n; pass++)
                {
                    for (int32_t k2 = 0; k2 < nfilled && have > want_n; k2++)
                    {
                        int32_t pos = filled.at(k2);
                        if (pos >= int32_t(oa.size()) || !oa.at(pos))
                            continue;
                        bool formula_trains = trainers >= nfilled || (k2 + m) % nfilled < trainers;
                        if (oa.at(pos)->assigned_order_idx == 0 && (pass == 1 || !formula_trains))
                        {
                            oa.at(pos)->assigned_order_idx = -1;
                            have--;
                            freed++;
                        }
                    }
                }
                continue;
            }
            for (int32_t k2 = 0; k2 < nfilled; k2++)
            {
                int32_t pos = filled.at(k2);
                if (pos >= int32_t(oa.size()) || !oa.at(pos))
                    continue;
                bool trains_now = trainers >= nfilled || (k2 + m) % nfilled < trainers;
                int32_t want = trains_now ? 0 : -1;
                if (oa.at(pos)->assigned_order_idx != want)
                {
                    oa.at(pos)->assigned_order_idx = want;
                    if (want == -1)
                        freed++;
                    else
                        reassigned++;
                }
            }
        }
        if (freed || reassigned)
            ai.debug(out, stl_sprintf("[MILITARY] squad %d %s: %d month place(s) freed for work, %d set to train", squad->id, squad_label(squad).c_str(), freed, reassigned));

        if (squad->cur_routine_idx == 0 && bar != -1 && !sheltering.count(squad->id))
        {
            squad->cur_routine_idx = routine_idx;
            ai.debug(out, stl_sprintf("[MILITARY] squad %d put on the training rotation", squad->id));
        }
    }
}

// DF houses every member of a squad with the Sleep right in that barracks and
// needs one bed per member there (wiki Barracks). Squads that got a SHARED
// barracks (the "had no barracks" fallbacks) also got Sleep, so ~150 soldiers
// held sleep rights to 8 beds: soldiers who own a bedroom slept on the floor
// (Chantedink 206: 48 soldiers with SleptRoughFloor, 1 civilian). Keep Sleep
// for the barracks' own planned squad, and for others only while they fit
// the built beds left; the others keep train and gear rights
// and sleep in their bedrooms or a dormitory. Never adds Sleep back.
// Squads with no barracks of their own train in a shared one. Both share
// paths (this file's "had no barracks" loop and Plan::assign_barrack_squad
// for a squad whose room is only an archery range) used to take the FIRST
// active barracks, so at Chantedink 15 of 18 squads trained and kept gear in
// one 7x8 barracks while three others held one squad each. One owner for the
// shares: balance_shared_barracks (one change per game day, logged).
static int32_t barracks_load(df::building_civzonest *z)
{
    int32_t n = 0;
    for (auto sq : world->squads.all)
    {
        if (!sq || sq->entity_id != plotinfo->group_id)
            continue;
        for (auto r : sq->rooms)
        {
            if (r->building_id == z->id && r->mode.bits.train)
                n++;
        }
    }
    return n;
}

df::building_civzonest *Population::least_loaded_barracks(int32_t except_id)
{
    df::building_civzonest *best = nullptr;
    int32_t best_load = 0;
    for (auto b : world->buildings.other[buildings_other_id::ACTIVITY_ZONE])
    {
        auto z = virtual_cast<df::building_civzonest>(b);
        if (!z || z->id == except_id || z->type != civzone_type::Barracks || !z->spec_sub_flag.bits.active)
            continue;
        int32_t load = barracks_load(z);
        if (!best || load < best_load)
        {
            best = z;
            best_load = load;
        }
    }
    return best;
}

static void balance_shared_barracks(AI & ai, color_ostream & out)
{
    static int32_t last_year = -1, last_tick = -1;
    if (last_year == *cur_year && *cur_year_tick - last_tick < 1200 && *cur_year_tick >= last_tick)
        return;

    for (auto sq : world->squads.all)
    {
        if (!sq || sq->entity_id != plotinfo->group_id || !sq->orders.empty())
            continue;
        bool own = false;
        std::vector<std::pair<df::building_civzonest *, df::squad_barracks_infost *>> shares;
        for (auto r : sq->rooms)
        {
            auto z = virtual_cast<df::building_civzonest>(df::building::find(r->building_id));
            if (!z || z->type != civzone_type::Barracks)
                continue;
            if (r->mode.bits.sleep)
                own = true;
            else if (r->mode.bits.train)
                shares.push_back(std::make_pair(z, r));
        }
        if (shares.empty())
            continue;

        if (own)
        {
            // it sleeps and trains in its own barracks now: the share it got
            // while it had only an archery range just crowds another squad's
            auto z = shares.front().first;
            df::squad_use_flags none;
            none.whole = 0;
            Military::updateRoomAssignments(sq->id, z->id, none);
            ai.debug(out, stl_sprintf("[MILITARY] squad %d has its own barracks; dropped its share of barracks zone %d (%d squads train there now)", sq->id, z->id, barracks_load(z)));
            last_year = *cur_year;
            last_tick = *cur_year_tick;
            return;
        }

        if (shares.size() != 1)
            continue;
        auto cur = shares.front().first;
        int32_t cur_load = barracks_load(cur);
        auto best = ai.pop.least_loaded_barracks(cur->id);
        if (!best)
            continue;
        int32_t best_load = barracks_load(best);
        // hysteresis: move only when it leaves both sides more even
        if (cur_load <= best_load + 1)
            continue;
        df::squad_use_flags flags = shares.front().second->mode;
        flags.bits.sleep = 0;
        df::squad_use_flags none;
        none.whole = 0;
        Military::updateRoomAssignments(sq->id, cur->id, none);
        Military::updateRoomAssignments(sq->id, best->id, flags);
        ai.debug(out, stl_sprintf("[MILITARY] squad %d moved from shared barracks zone %d (%d squads) to zone %d (%d squads)", sq->id, cur->id, cur_load, best->id, best_load));
        last_year = *cur_year;
        last_tick = *cur_year_tick;
        return;
    }
}

// Barracks "squad equipment" storage off for every squad of the fort. DF
// never stores squad equipment in a barracks (wiki Barracks, bug 1445): it
// posts a StoreSquadEquipmentItem job for each loose assigned bolt stack,
// nobody ever works it, and a stack held by a job can't be picked up, so
// the marksdwarves stand with empty quivers (Chantedink 272: 196 such jobs,
// 14 of 55 quivers with bolts; dfai-ammo-unlock freed 2228 stacks and DF
// locked the new ones again). With the flag off, DF posts no store job and
// the soldiers take their bolts from the stockpiles (run 257 live test on
// one squad). Older forts got the flag from assign_barrack_squad; clear it.
static void no_squad_eq_storage(AI & ai, color_ostream & out)
{
    for (auto sq : world->squads.all)
    {
        if (!sq || sq->entity_id != plotinfo->group_id)
            continue;
        for (auto r : sq->rooms)
        {
            if (!r || !r->mode.bits.squad_eq)
                continue;
            int32_t zone_id = r->building_id;
            df::squad_use_flags flags = r->mode;
            flags.bits.squad_eq = 0;
            // updateRoomAssignments may erase or re-sort sq->rooms: stop here
            // and take the next room on the next pass
            Military::updateRoomAssignments(sq->id, zone_id, flags);
            ai.debug(out, stl_sprintf("[MILITARY] squad %d: barracks zone %d squad-equipment storage off (DF never stores it; its store jobs lock the squad's bolts)", sq->id, zone_id));
            break;
        }
    }
}

// Owner's barracks (Salvesneaked 105): ONE barracks zone, every squad
// assigned with Sleep, Train, Individual and Squad equipment, so the
// soldiers mingle. df-ai had spread the squads over six barracks of its own
// and stripped Sleep and squad equipment from the owner's. Each pass: every
// squad of the fort gets all four uses in the main barracks and loses its
// other Barracks assignments (archery ranges are left alone).
static void one_shared_barracks(AI & ai, color_ostream & out)
{
    auto mb = ai.plan.main_barracks();
    if (!mb)
        return;
    df::squad_use_flags all;
    all.whole = 0;
    all.bits.sleep = 1;
    all.bits.train = 1;
    all.bits.indiv_eq = 1;
    all.bits.squad_eq = 1;
    auto fe = plotinfo->main.fortress_entity;
    std::set<int32_t> live(fe ? fe->squads.begin() : std::vector<int32_t>::iterator(), fe ? fe->squads.end() : std::vector<int32_t>::iterator());
    for (auto sqid : live)
    {
        auto sq = df::squad::find(sqid);
        if (!sq)
            continue;
        bool ok = false;
        std::vector<int32_t> other;
        for (auto r : sq->rooms)
        {
            if (!r)
                continue;
            if (r->building_id == mb->id)
                ok = r->mode.whole == all.whole;
            else if (auto z = virtual_cast<df::building_civzonest>(df::building::find(r->building_id)))
                if (z->type == civzone_type::Barracks)
                    other.push_back(z->id);
        }
        if (!ok)
        {
            Military::updateRoomAssignments(sq->id, mb->id, all);
            ai.debug(out, stl_sprintf("[MILITARY] squad %d: sleeps, trains and keeps its gear in the shared barracks zone %d", sq->id, mb->id));
        }
        for (auto zid : other)
        {
            df::squad_use_flags none;
            none.whole = 0;
            Military::updateRoomAssignments(sq->id, zid, none);
            ai.debug(out, stl_sprintf("[MILITARY] squad %d: off barracks zone %d (one shared barracks)", sq->id, zid));
        }
    }
    // the owner's range: every squad trains there, and on no other range
    if (auto mr = ai.plan.main_range())
    {
        df::squad_use_flags train;
        train.whole = 0;
        train.bits.train = 1;
        for (auto sqid : live)
        {
            auto sq = df::squad::find(sqid);
            if (!sq)
                continue;
            bool on = false;
            std::vector<int32_t> other;
            for (auto r : sq->rooms)
            {
                if (!r)
                    continue;
                if (r->building_id == mr->id)
                    on = r->mode.bits.train;
                else if (auto z = virtual_cast<df::building_civzonest>(df::building::find(r->building_id)))
                    if (z->type == civzone_type::ArcheryRange)
                        other.push_back(z->id);
            }
            if (!on)
            {
                Military::updateRoomAssignments(sq->id, mr->id, train);
                ai.debug(out, stl_sprintf("[MILITARY] squad %d: trains on the shared archery range zone %d", sq->id, mr->id));
            }
            for (auto zid : other)
            {
                df::squad_use_flags none;
                none.whole = 0;
                Military::updateRoomAssignments(sq->id, zid, none);
            }
        }
    }
    // links to squads that no longer exist, and empty (no-use) links, on
    // every barracks and archery range: they read as "N squads assigned"
    for (auto b : world->buildings.other.ANY_ZONE)
    {
        auto z = virtual_cast<df::building_civzonest>(b);
        if (!z || (z->type != civzone_type::Barracks && z->type != civzone_type::ArcheryRange))
            continue;
        for (size_t i = z->squad_room_info.size(); i-- > 0; )
        {
            auto info = z->squad_room_info[i];
            if (!info)
                continue;
            bool gone = !live.count(info->squad_id);
            if (!gone && info->mode.whole != 0)
                continue;
            ai.debug(out, stl_sprintf("[MILITARY] zone %d: dropped the %s link to squad %d", z->id, gone ? "disbanded" : "unused", info->squad_id));
            if (auto sq = df::squad::find(info->squad_id))
                for (size_t j = sq->rooms.size(); j-- > 0; )
                    if (sq->rooms[j] && sq->rooms[j]->building_id == z->id)
                    {
                        delete sq->rooms[j];
                        sq->rooms.erase(sq->rooms.begin() + j);
                    }
            delete info;
            z->squad_room_info.erase(z->squad_room_info.begin() + i);
        }
    }
}

static void fit_barracks_sleep(AI & ai, color_ostream & out)
{
    for (auto b : world->buildings.other[buildings_other_id::ACTIVITY_ZONE])
    {
        auto z = virtual_cast<df::building_civzonest>(b);
        // archery ranges got Sleep from assign_barrack_squad too; they hold
        // no beds, so nobody sleeps there (own stays empty below)
        if (!z || (z->type != civzone_type::Barracks && z->type != civzone_type::ArcheryRange))
            continue;
        bool range = z->type == civzone_type::ArcheryRange;

        int32_t beds = 0;
        for (auto c : z->contained_buildings)
        {
            if (c && c->getType() == building_type::Bed && c->getBuildStage() >= c->getMaxBuildStage())
                beds++;
        }

        std::set<int32_t> own;
        ai.find_room(room_type::barracks, [z, range, &own](room *r) -> bool
        {
            if (range || r->squad_id == -1)
                return false;
            df::coord c((r->min.x + r->max.x) / 2, (r->min.y + r->max.y) / 2, r->min.z);
            if (c.z == z->z && c.x >= z->x1 && c.x <= z->x2 && c.y >= z->y1 && c.y <= z->y2)
                own.insert(r->squad_id);
            return false;
        });

        std::vector<std::pair<df::squad *, df::squad_barracks_infost *>> sleepers;
        for (auto sq : world->squads.all)
        {
            if (!sq || sq->entity_id != plotinfo->group_id)
                continue;
            for (auto room : sq->rooms)
            {
                if (room->building_id == z->id && room->mode.bits.sleep)
                    sleepers.push_back(std::make_pair(sq, room));
            }
        }
        if (sleepers.empty())
            continue;
        std::stable_sort(sleepers.begin(), sleepers.end(), [&own](const std::pair<df::squad *, df::squad_barracks_infost *> & a, const std::pair<df::squad *, df::squad_barracks_infost *> & b) -> bool
        {
            return own.count(a.first->id) > own.count(b.first->id);
        });

        int32_t used = 0;
        for (auto & sr : sleepers)
        {
            int32_t members = 0;
            for (auto pos : sr.first->positions)
            {
                if (pos && pos->occupant != -1)
                    members++;
            }
            // the barracks' own squad keeps it even when the plan gave it
            // fewer beds than members (8 beds for 10): else the beds stand empty
            if (own.count(sr.first->id) || used + members <= beds)
            {
                used += members;
                continue;
            }
            df::squad_use_flags flags = sr.second->mode;
            flags.bits.sleep = 0;
            Military::updateRoomAssignments(sr.first->id, z->id, flags);
            ai.debug(out, stl_sprintf("[MILITARY] squad %d sleeps at home, not in barracks zone %d (%d members, %d of %d beds taken)", sr.first->id, z->id, members, used, beds));
        }
    }
}

// Squads thinned out by deaths are folded into the others (owner's siege at
// Salvesneaked 104: df-ai's squads of 1, 3, 3 and 3 went in as tiny groups
// and were killed one by one). Once a game day, with no fight on: a squad of
// 3 or fewer whose soldiers fit in the other squads' empty places is
// disbanded; its soldiers leave and the draft (everyone fights) puts them
// back into the squads with room. Squads led by a fixed post (militia
// commander, captain of the guard) and squads abroad are left alone.
static void merge_small_squads(AI & ai, color_ostream & out)
{
    static int32_t last_day = -1;
    int32_t day = *cur_year * 336 + *cur_year_tick / 1200;
    if (day == last_day)
        return;
    last_day = day;

    auto fe = plotinfo->main.fortress_entity;
    if (!fe)
        return;
    auto members = [](df::squad *sq) -> int32_t
    {
        int32_t n = 0;
        for (auto p : sq->positions)
            if (p && p->occupant != -1)
                n++;
        return n;
    };
    for (auto sqid : fe->squads)
    {
        auto sq = df::squad::find(sqid);
        if (!sq || sq->assigned_army_controller_id != -1 || !sq->orders.empty())
            continue;
        int32_t n = members(sq);
        if (n > 3)
            continue;
        // the leader's post: only "as needed" ones (militia captain)
        df::entity_position_assignment *lead = nullptr;
        bool fixed = false;
        for (auto asn : fe->positions.assignments)
        {
            if (asn->squad_id != sq->id)
                continue;
            lead = asn;
            auto pos = binsearch_in_vector(fe->positions.own, asn->position_id);
            if (!pos || pos->number != -1)
                fixed = true;
        }
        if (fixed)
            continue;
        // room the draft will really use: up to its squad-size cap, not
        // DF's 10 places (draft_squad_size; else disband/recreate daily)
        int32_t soldiers = 0;
        for (auto oid : fe->squads)
            if (auto o = df::squad::find(oid))
                soldiers += members(o);
        int32_t cap = draft_squad_size(soldiers);
        int32_t room_elsewhere = 0;
        for (auto oid : fe->squads)
        {
            auto o = df::squad::find(oid);
            if (o && o != sq && o->assigned_army_controller_id == -1 && o->entity_id == fe->id)
                room_elsewhere += draft_room(o, cap);
        }
        if (room_elsewhere < n)
            continue;
        // Only disband what can be emptied: a soldier with no unit on the map
        // (a militia captain commuting off the map, RALPH Q7) can't be
        // removed, so the squad stays. Run 320: the old code removed the
        // others first, then kept the squad, and the draft put a soldier
        // straight back: one civilian stripped and one drafted EVERY game day
        // (Sculpturebells 113: Kel/Bomrek in squad 147, 84 recruit lines each;
        // 10 of 12 squads led by an off-map captain).
        bool removable = true;
        for (auto p : sq->positions)
        {
            if (!p || p->occupant == -1)
                continue;
            auto hf = df::historical_figure::find(p->occupant);
            auto u = hf ? df::unit::find(hf->unit_id) : nullptr;
            if (!u || !Units::isActive(u))
                removable = false;
        }
        if (!removable)
            continue;

        std::string label = AI::describe_name(sq->name, true);
        int32_t moved = 0;
        for (auto p : sq->positions)
        {
            if (!p || p->occupant == -1)
                continue;
            auto hf = df::historical_figure::find(p->occupant);
            auto u = hf ? df::unit::find(hf->unit_id) : nullptr;
            if (u && Military::removeFromSquad(u->id))
                moved++;
        }
        if (members(sq) != 0)
            continue; // someone couldn't be removed: keep the squad
        // disband the empty squad: off the fort's list, its leader's post
        // freed, and its barracks/archery assignments cleared
        for (size_t i = 0; i < fe->squads.size(); i++)
        {
            if (fe->squads[i] == sq->id)
            {
                fe->squads.erase(fe->squads.begin() + i);
                break;
            }
        }
        if (lead)
        {
            lead->squad_id = -1;
            // The captain steps down too (an "as needed" post, checked
            // above): otherwise the draft seats him as leader of another
            // squad's vacant post and he holds two captain posts.
            if (auto hf = df::historical_figure::find(lead->histfig))
            {
                for (size_t j = 0; j < hf->entity_links.size(); j++)
                {
                    auto link = virtual_cast<df::histfig_entity_link_positionst>(hf->entity_links.at(j));
                    if (link && link->assignment_id == lead->id && link->entity_id == fe->id)
                    {
                        vector_erase_at(hf->entity_links, j);
                        break;
                    }
                }
            }
            lead->histfig = -1;
        }
        for (auto b : world->buildings.other.ANY_ZONE)
        {
            auto z = virtual_cast<df::building_civzonest>(b);
            if (!z)
                continue;
            for (size_t i = z->squad_room_info.size(); i-- > 0; )
                if (z->squad_room_info[i] && z->squad_room_info[i]->squad_id == sq->id)
                    z->squad_room_info.erase(z->squad_room_info.begin() + i);
        }
        ai.find_room(room_type::barracks, [sq](room *r) -> bool
        {
            if (r->squad_id == sq->id)
                r->squad_id = -1;
            return false;
        });
        ai.debug(out, stl_sprintf("[MILITARY] squad %d %s had only %d soldier(s): disbanded, its soldiers go to squads with room (%d places free)", sq->id, label.c_str(), moved, room_elsewhere));
        return; // one a day: the draft refills before the next
    }
}

void Population::update_military(color_ostream & out)
{
    bool need_pick = false, need_axe = false;
    for (auto job : world->jobs.list)
    {
        if (!ENUM_ATTR(job_type, is_designation, job->job_type))
        {
            continue;
        }

        if (ENUM_ATTR(job_type, skill, job->job_type) == job_skill::MINING)
        {
            need_pick = true;
        }
        else if (ENUM_ATTR(job_type, skill, job->job_type) == job_skill::WOODCUTTING)
        {
            need_axe = true;
        }

        if (need_pick && need_axe)
        {
            break;
        }
    }

    if (need_pick && ai.stocks.count_free.count(stock_item::pick) && ai.stocks.count_free.at(stock_item::pick) != 0)
    {
        need_pick = false;
    }
    if (need_axe && ai.stocks.count_free.count(stock_item::axe) && ai.stocks.count_free.at(stock_item::axe) != 0)
    {
        need_axe = false;
    }

    if (need_pick || need_axe)
    {
        for (auto u : world->units.active)
        {
            if (!Units::isCitizen(u) || !Units::isAdult(u) || !Units::isAlive(u) || !Units::isSane(u))
            {
                continue;
            }

            if (u->military.squad_id != -1)
            {
                continue;
            }

            if (u->status.labors[unit_labor::MINE] && std::any_of(u->inventory.begin(), u->inventory.end(), [](df::unit_inventory_item *item) -> bool { return item->item->isWeapon() && item->item->getMeleeSkill() == job_skill::MINING && virtual_cast<df::item_weaponst>(item->item)->subtype->flags.is_set(weapon_flags::TRAINING); }))
            {
                need_pick = false;
            }

            if (u->status.labors[unit_labor::CUTWOOD] && std::any_of(u->inventory.begin(), u->inventory.end(), [](df::unit_inventory_item *item) -> bool { return item->item->isWeapon() && item->item->getMeleeSkill() == job_skill::AXE && virtual_cast<df::item_weaponst>(item->item)->subtype->flags.is_set(weapon_flags::TRAINING); }))
            {
                need_axe = false;
            }

            if (!need_pick && !need_axe)
            {
                break;
            }
        }
    }

    if (need_pick || need_axe)
    {
        std::vector<df::unit *> confiscate_weapons_from;

        for (auto m : military)
        {
            auto u = df::unit::find(m.first);
            if (!u || !Units::isCitizen(u) || AI::is_in_conflict(u))
            {
                continue;
            }

            if (std::any_of(u->inventory.begin(), u->inventory.end(), [&](df::unit_inventory_item *item) -> bool { return item->item->isWeapon() && ((need_axe && item->item->getMeleeSkill() == job_skill::AXE) || (need_pick && item->item->getMeleeSkill() == job_skill::MINING)) && !virtual_cast<df::item_weaponst>(item->item)->subtype->flags.is_set(weapon_flags::TRAINING); }))
            {
                confiscate_weapons_from.push_back(u);
            }
        }

        if (!confiscate_weapons_from.empty())
        {
            events.queue_exclusive(std::make_unique<MilitarySetupExclusive::UnequipTool>(ai, confiscate_weapons_from.begin(), confiscate_weapons_from.end()));
        }
    }

    std::vector<df::unit *> soldiers;
    std::vector<df::unit *> want_draft;
    std::vector<df::unit *> draft_pool;

    // New arrivals (migrants, and every returning militia captain: DF gives
    // them the Migrant trait for a while) hold the draft and dismiss work
    // below until they settle, but NEVER the danger scan, the civilian alert
    // and battle stations: this used to be a plain `return`, and at
    // Chantedink 242-04-06 a 120-goblin siege fought for a game day with no
    // alert and no battle stations (4 dwarves dead) because 9 citizens,
    // mostly returning captains, still carried the trait.
    // A citizen holds it only for its first 7 game days with the trait, and
    // never while it stands at the map edge (flags1.incoming): at Chantedink
    // 273-11-08 a militia captain stuck in DF's return loop (RALPH Q7) sat at
    // the map edge with the trait for 5+ game months, and the whole draft,
    // weapon hand-out and training rotation below waited on him.
    bool arrivals_pending = false;
    // A soldier who can't grasp (both hands lost or their nerves cut) can
    // never hold a weapon, and one who can't stand crawls to every fight.
    // Sculpturebells 127 (ralph run 375): 3 of 185 citizens were like that
    // and all 3 were in squads (Etur, right arm motor nerve severed, grasp
    // 0/2; Litast and Doren, stand 0/2). They are kept out of the draft
    // while it lasts, and a serving one goes back to civilian life after
    // 14 game days of it (a short hospital stay doesn't dismiss anyone);
    // once healed they can be drafted again.
    auto cannot_fight = [](df::unit *u) -> bool
    {
        return (u->status2.limbs_grasp_max > 0 && u->status2.limbs_grasp_count == 0) ||
            (u->status2.limbs_stand_max > 0 && u->status2.limbs_stand_count == 0);
    };
    static std::map<int32_t, int64_t> unfit_since;
    static std::set<int32_t> unfit_logged;
    std::vector<df::unit *> unfit_soldiers;
    static std::map<int32_t, int64_t> migrant_since;
    static std::set<int32_t> migrant_logged;
    const int64_t migrant_now = int64_t(*cur_year) * 403200 + *cur_year_tick;

    for (auto u : world->units.active)
    {
        if (Units::isCitizen(u))
        {
            for (auto trait : u->status.misc_traits)
            {
                if (trait->id == misc_trait_type::Migrant)
                {
                    auto seen = migrant_since.find(u->id);
                    if (seen == migrant_since.end() || seen->second > migrant_now)
                        seen = migrant_since.insert_or_assign(u->id, migrant_now).first;
                    if (!u->flags1.bits.incoming && migrant_now - seen->second <= 7 * 1200)
                        arrivals_pending = true;
                    else if (migrant_logged.insert(u->id).second)
                        ai.debug(out, "[MILITARY] " + AI::describe_unit(u) + (u->flags1.bits.incoming ? " carries the new-arrival mark at the map edge" : " has carried the new-arrival mark for 7 days") + ": drafting does not wait for them");
                    break;
                }
            }
            if (arrivals_pending)
            {
                break;
            }
            if (u->military.squad_id == -1)
            {
                if (military.erase(u->id))
                {
                    ai.plan.freesoldierbarrack(out, u->id);
                }
                std::vector<Units::NoblePosition> positions;
                // nobles fight too (their duties fit the off-duty months),
                // except the ones whose job takes them away from a fight:
                // the chief medical dwarf, messengers, the broker
                bool noble_stays_out = false;
                if (Units::getNoblePositions(&positions, u))
                {
                    for (auto & pos : positions)
                    {
                        const std::string & code = pos.position->code;
                        if (code == "CHIEF_MEDICAL_DWARF" || code == "MESSENGER" ||
                            code == "MONARCH" || code == "BARON" || code == "COUNT" || code == "DUKE" ||
                            // the ones dismissed further down (manager, bookkeeper, broker):
                            // drafting them would only loop draft/dismiss
                            pos.position->responsibilities[entity_position_responsibility::ACCOUNTING] ||
                            pos.position->responsibilities[entity_position_responsibility::MANAGE_PRODUCTION] ||
                            pos.position->responsibilities[entity_position_responsibility::TRADE])
                            noble_stays_out = true;
                    }
                }
                // nobody in a breakdown: a tantrum, rage, despair or stupor
                // (dfai-tantrum-guard takes such soldiers OUT of their squads;
                // this keeps them from being drafted back until they calm down)
                auto sm = u->counters.soldier_mood;
                bool breakdown = sm == soldier_mood_type::Tantrum || sm == soldier_mood_type::Enraged ||
                    sm == soldier_mood_type::Depressed || sm == soldier_mood_type::Oblivious;
                // ...nor anyone close to one: DF breaks a dwarf down only when
                // both short-term (>= 25000, unhappy) and long-term stress
                // (>= 50000, haggard) are high (wiki Stress). Chantedink
                // 265-12: Oddom (stress 56240, long-term 85928) threw a
                // tantrum, the tantrum guard took him off duty at t372670 and
                // he was drafted back at t375311 still raging: 467 "Pickup
                // equipment: Throwing tantrum" cancels. Draft-only gate:
                // soldiers already serving stay (no dismiss churn).
                if (!breakdown && u->status.current_soul)
                {
                    auto & per = u->status.current_soul->personality;
                    if (per.stress >= 25000 && per.longterm_stress >= 50000)
                        breakdown = true;
                }
                if (!Units::isChild(u) && !Units::isBaby(u) && u->mood == mood_type::None && !noble_stays_out && !breakdown &&
                    !u->status.labors[unit_labor::MINE] && !u->status.labors[unit_labor::CUTWOOD] && !u->status.labors[unit_labor::HUNT] &&
                    Units::isSane(u) && !is_doctor(u) && !carries_baby(u) && !cannot_fight(u))
                {
                    draft_pool.push_back(u);
                }
            }
            else
            {
                if (!military.count(u->id))
                {
                    military[u->id] = u->military.squad_id;
                    ai.plan.getsoldierbarrack(out, u->id);
                }

                std::vector<Units::NoblePosition> positions;
                if (Units::getNoblePositions(&positions, u))
                {
                    for (auto & pos : positions)
                    {
                        if (pos.position->responsibilities[entity_position_responsibility::ACCOUNTING] ||
                            pos.position->responsibilities[entity_position_responsibility::MANAGE_PRODUCTION] ||
                            pos.position->responsibilities[entity_position_responsibility::TRADE] ||
                            // the chief medical dwarf treats the wounded, and
                            // stays out of the draft pool (CHIEF_MEDICAL_DWARF above)
                            pos.position->responsibilities[entity_position_responsibility::HEALTH_MANAGEMENT])
                        {
                            std::vector<df::unit *> dismiss;
                            dismiss.push_back(u);
                            if (config.manage_squads) events.queue_exclusive(std::make_unique<MilitarySetupExclusive::Dismiss>(ai, dismiss.begin(), dismiss.end()));
                            break;
                        }
                    }
                }

                bool unfit_long = false;
                if (cannot_fight(u))
                {
                    auto since = unfit_since.find(u->id);
                    if (since == unfit_since.end() || since->second > migrant_now)
                        since = unfit_since.insert_or_assign(u->id, migrant_now).first;
                    unfit_long = migrant_now - since->second >= 14 * 1200;
                }
                else
                {
                    unfit_since.erase(u->id);
                    unfit_logged.erase(u->id);
                }

                auto squad = df::squad::find(u->military.squad_id);
                if (squad && (u->military.squad_position != 0 || std::find_if(squad->positions.begin(), squad->positions.end(), [u](df::squad_position *pos) -> bool
                {
                    if (!pos || pos->occupant == u->hist_figure_id)
                    {
                        return false;
                    }
                    auto occupant = df::historical_figure::find(pos->occupant);
                    if (!occupant)
                    {
                        return false;
                    }
                    auto occupant_unit = df::unit::find(occupant->unit_id);
                    return occupant_unit && Units::isAlive(occupant_unit);
                }) == squad->positions.end()))
                {
                    // Only allow removing squad leaders if they are the only one in the squad.
                    if (unfit_long)
                        unfit_soldiers.push_back(u);
                    else
                        soldiers.push_back(u);
                }
            }
        }
        else if (resident.count(u->id))
        {
            if (u->military.squad_id == -1)
            {
                if (military.erase(u->id))
                {
                    ai.plan.freesoldierbarrack(out, u->id);
                }

                // Soldier residents should be recruited into the military.
                if (Units::isSane(u) && std::find_if(u->occupations.begin(), u->occupations.end(), [](df::occupation *occ) -> bool { return occ->type == occupation_type::MERCENARY; }) != u->occupations.end())
                {
                    want_draft.push_back(u);
                }
            }
            else if (!military.count(u->id))
            {
                military[u->id] = u->military.squad_id;
                ai.plan.getsoldierbarrack(out, u->id);
            }
        }
    }

    size_t max_military = citizen.size() * military_min / 100;
    size_t min_military = citizen.size() * military_max / 100;
    // A grown fort (20+ citizens, the point where the standing orders start)
    // drafts everyone who can and should fight: adults who aren't nobles,
    // doctors, miners/woodcutters/hunters (their tools are their weapons),
    // parents of babies, moody or insane. Training rotates (schedule_training),
    // so most soldiers work on any given month.
    bool everyone_fights = citizen.size() >= 20;
    size_t citizen_military = std::count_if(military.begin(), military.end(), [this](const std::pair<const int32_t, int32_t> & member) -> bool
    {
        return citizen.count(member.first);
    });

    // Never thin the army while something hostile that can reach the fort
    // is on the map: each death lowers the quota, and df-ai dismissed three
    // soldiers in the middle of a forgotten beast attack. (Underworld demons
    // behind solid rock are unreachable and don't count.)
    bool under_attack = false;
    bool great_danger = false;
    // DF 53 raids, ambushes and sieges arrive as marauders: Chantedink's
    // 235-239 attackers (152 dead goblins) all carried flags1.marauder and
    // none active_invader, so 78 of them fought in the fort at 239-07-08
    // with no civilian alert and no battle stations for a game day, and 4
    // dwarves died (3 civilians caught outside). A party of 3+ reachable,
    // revealed marauders is an invasion too; a lone thief is not (the
    // murder ball still hunts it).
    size_t raiders = 0;
    // every reachable, revealed raider (marauder or active invader): keeps
    // an alert that is already up (civilian_alert)
    size_t raiders_left = 0;
    // Reach is tested against the walkable area most citizens are in, the
    // same test tag_enemies uses for kill orders (military_target_reachable).
    // Asking only the lowest-id citizen made the two disagree: at Furynet
    // (105-11-25..27 and 12-09..15, ralph run 312) squads were still ordered
    // onto forgotten beasts Oggez and Tob while this check found no danger,
    // so the alert was lifted, the army stood down to training and 20
    // soldiers were sent back to their trades mid-fight.
    uint32_t fg = fort_walk_group(citizen);
    df::unit *anchor = nullptr;
    if (!fg)
    {
        for (auto id : citizen)
        {
            anchor = df::unit::find(id);
            if (anchor)
                break;
        }
    }
    if (fg || anchor)
    {
        for (auto u : world->units.active)
        {
            // an invader's flying mount that lands walkable is not an
            // invasion (tag_enemies handles it; ralph run 186)
            if (u && Units::isAlive(u) && Units::isDanger(u) && !u->flags1.bits.caged && !u->flags1.bits.inactive &&
                !AI::is_invader_mount_flier(u) && !AI::being_pitted(u) &&
                (fg ? Maps::getWalkableGroup(Units::getPosition(u)) == fg : Maps::canWalkBetween(Units::getPosition(anchor), Units::getPosition(u))))
            {
                under_attack = true;
                if ((u->flags1.bits.marauder || u->flags1.bits.active_invader) && !u->flags1.bits.hidden_in_ambush)
                    raiders_left++;
                if (u->flags1.bits.marauder && !u->flags1.bits.hidden_in_ambush && ++raiders >= 3)
                {
                    great_danger = true;
                    break;
                }
                if (Units::isGreatDanger(u) || u->flags1.bits.active_invader)
                {
                    great_danger = true;
                    break;
                }
            }
        }
    }
    // a dangerous creature in the fort or by a dwarf, or a hostile flier
    // over it (tag_enemies, every 200 ticks): civilians to the Safety burrow
    // while it lasts; a close threat also puts the squads on Ready
    int64_t now_tick = int64_t(*cur_year) * 403200 + *cur_year_tick;
    if (now_tick < close_threat_at || now_tick < flier_threat_at)
        close_threat_at = flier_threat_at = -1; // a reload went back in time
    bool close_threat = close_threat_at >= 0 && now_tick - close_threat_at <= 600;
    bool flier_threat = flier_threat_at >= 0 && now_tick - flier_threat_at <= 600;
    // the whole fort under arms from 100 citizens (see below); then a lone
    // creature by a dwarf calls out only the first squads, about 30% of the
    // fort, so the rest keep farming and brewing. Sieges, megabeasts and
    // forgotten beasts still call every squad.
    size_t best_fighters = std::max<size_t>(10, citizen.size() * 30 / 100);
    bool full_militia = everyone_fights && (citizen.size() >= 100 ||
        (citizen.size() >= 90 && citizen_military > best_fighters + 5));
    // invaders_fought: the murder ball is chasing someone (military.cpp);
    // the squads stay on Ready until it's over (no civilian alert change)
    bool all_hands = great_danger || invaders_far > 0 || invaders_fought > 0;
    civilian_alert(out, great_danger || close_threat || flier_threat, great_danger || invaders_far > 0, raiders_left);
    battle_stations(out, all_hands || close_threat, full_militia && !all_hands ? best_fighters : 0);
    ranged_squads_to_ranges(ai, out);
    invaders_far = 0;
    invaders_fought = 0;

    // wait until new arrival status is cleared to draft or dismiss
    static bool arrivals_logged = false;
    if (arrivals_pending)
    {
        if (!arrivals_logged)
            ai.debug(out, "[MILITARY] new arrivals still settling in: drafting waits (danger checks still run)");
        arrivals_logged = true;
        return;
    }
    arrivals_logged = false;

    if (!unfit_soldiers.empty() && !under_attack && !all_hands && !close_threat && !battle_mode)
    {
        for (auto u : unfit_soldiers)
            if (unfit_logged.insert(u->id).second)
                ai.debug(out, "[MILITARY] " + AI::describe_unit(u) + (u->status2.limbs_grasp_count == 0 ?
                    " has not been able to grasp for 14 days (can't hold a weapon)" :
                    " has not been able to stand for 14 days") + ": back to civilian life until healed");
        if (config.manage_squads)
            events.queue_exclusive(std::make_unique<MilitarySetupExclusive::Dismiss>(ai, unfit_soldiers.begin(), unfit_soldiers.end()));
    }
    else if (!unfit_soldiers.empty())
        soldiers.insert(soldiers.end(), unfit_soldiers.begin(), unfit_soldiers.end());

    if (config.manage_squads && !under_attack && !all_hands && !close_threat)
        merge_small_squads(ai, out);

    // A grown fort is a militia (user: "ensure everyone is in a squad and
    // gets rotated through training regularly" - Divedfountain was about to
    // fall to waves of invaders with 11 of 26 under arms). Everyone the draft
    // pool allows joins; schedule_training spreads the squads over up to 4
    // groups, so at most about a quarter of them train in a month and the
    // rest work. (It used to be 40%: Hammerfaiths drafted 49 of 58 with no
    // rotation and had nobody free for its mason jobs.)
    // ...but not everyone (user: "only draft fighters (not everyone)": at
    // Channelevened the whole militia mustered for every siege and 149 died
    // to goblins). The army is the fort's best fighters, about 30% of it
    // (at least 10): the most combat skill joins first, and the least
    // skilled go back to their trades when it's quiet, a few at a time.
    if (everyone_fights)
    {
        auto combat = [](df::unit *u) -> int32_t
        {
            int32_t s = 0;
            if (auto soul = u->status.current_soul)
                for (auto sk : soul->skills)
                {
                    auto cls = ENUM_ATTR(job_skill, type, sk->id);
                    if (cls == job_skill_class::MilitaryWeapon || cls == job_skill_class::MilitaryAttack ||
                        cls == job_skill_class::MilitaryUnarmed || cls == job_skill_class::MilitaryDefense)
                        s += sk->rating;
                }
            return s;
        };
        size_t target = best_fighters;
        // From 100 citizens the whole fort is under arms (user: "once
        // population hits 100 everyone should be in a squad and rotated for
        // training and armor"): everyone the draft pool allows, still
        // rotated by schedule_training (about a quarter trains in a month)
        // and armed by arm_soldiers. The pool keeps out who must not fight.
        // It stays a full militia down to 90 citizens, so a few deaths
        // around 100 don't dismiss and redraft half the fort.
        // ...except a civilian crew for the tool jobs: squad members won't
        // pick up a pick, axe or crossbow for work, and dfai-toollabor gives
        // mining, woodcutting and hunting to civilians only. Boatsbrands
        // drafted 170 of 183: 13 civilians left (mostly children and
        // nobles), no wood, so no charcoal, ash, lye, soap or metal armor,
        // and the well shaft never dug. About 8% (at least 8) of the
        // fort's able adults stay civilians; the least skilled soldiers go
        // back first.
        // The crew counts the civilians who already hold a tool labor (they
        // are outside the draft pool), so a dismissed dwarf who takes up a
        // pick doesn't shrink the pool and set off another round of
        // dismissals.
        if (full_militia)
        {
            size_t crew = std::max<size_t>(8, citizen.size() * 8 / 100);
            size_t tool_civilians = 0;
            for (auto id : citizen)
            {
                auto u = df::unit::find(id);
                if (u && u->military.squad_id == -1 && Units::isAdult(u) &&
                    (u->status.labors[unit_labor::MINE] || u->status.labors[unit_labor::CUTWOOD] || u->status.labors[unit_labor::HUNT]))
                    tool_civilians++;
            }
            size_t short_by = crew > tool_civilians ? crew - tool_civilians : 0;
            size_t eligible = citizen_military + draft_pool.size();
            target = std::max(best_fighters, eligible > short_by ? eligible - short_by : size_t(0));
        }
        // owner Q40: the army is capped (army_cap, default 60) and trains
        // all year, so fewer, better-trained soldiers and the rest work
        size_t cap = config.army_cap > 0 ? size_t(config.army_cap) : SIZE_MAX;
        if (target > cap)
            target = cap;
        if (citizen_military < target && !draft_pool.empty())
        {
            std::sort(draft_pool.begin(), draft_pool.end(), [&](df::unit *a, df::unit *b) { return combat(a) > combat(b); });
            auto mid = draft_pool.begin() + std::min(target - citizen_military, draft_pool.size());
            want_draft.insert(want_draft.end(), draft_pool.begin(), mid);
        }
        // Hysteresis: the target moves by a few every pass (draft pool and
        // tool crew shift with alerts, holidays and labor changes), and
        // drafting up to it then dismissing down to it flipped the same
        // least-skilled dwarves in and out of squads every few game days
        // (Chantedink 234: Minkot recruited and dismissed 6 times in a game
        // month), each time handing out and dropping a weapon. Draft up to
        // the target, but dismiss only when the army is over it by a band.
        else if ((citizen_military > target + std::max<size_t>(6, citizen.size() * 4 / 100) || citizen_military > cap) && !under_attack && !battle_mode && !soldiers.empty())
        {
            std::sort(soldiers.begin(), soldiers.end(), [&](df::unit *a, df::unit *b) { return combat(a) < combat(b); });
            auto mid = soldiers.begin() + std::min(std::min(citizen_military - target, soldiers.size()), size_t(4));
            ai.debug(out, stl_sprintf("[MILITARY] army of %d is over its %d best fighters: %d of the least skilled go back to their trades",
                int(citizen_military), int(target), int(mid - soldiers.begin())));
            if (config.manage_squads) events.queue_exclusive(std::make_unique<MilitarySetupExclusive::Dismiss>(ai, soldiers.begin(), mid));
        }
    }
    else if (citizen_military > max_military && !under_attack)
    {
        auto mid = soldiers.begin() + std::min(citizen_military - max_military, soldiers.size());
        std::partial_sort(soldiers.begin(), mid, soldiers.end(), &MilitarySetupExclusive::Dismiss::compare);
        if (config.manage_squads) events.queue_exclusive(std::make_unique<MilitarySetupExclusive::Dismiss>(ai, soldiers.begin(), mid));
    }
    else if (citizen_military < min_military)
    {
        auto mid = draft_pool.begin() + std::min(max_military - citizen_military, draft_pool.size());
        std::partial_sort(draft_pool.begin(), mid, draft_pool.end(), &MilitarySetupExclusive::Draft::compare);
        want_draft.insert(want_draft.end(), draft_pool.begin(), mid);
    }

    // No drafting in the middle of a battle (ralph run 517): a civilian
    // drafted while battle stations hold leaves the Safety burrow at once,
    // joins a squad that is on kill orders and walks into the melee before
    // any uniform reaches him. Faintbridges 189-11-16/17: four civilians
    // (thresher, miner, bone carver, fishery worker) recruited mid-siege, the
    // fishery worker seen within 2 tiles of a goblin with nothing in hand,
    // his armour still on another dwarf. The fight's gaps are refilled at the
    // stand-down. A battle that runs on for over a game month (a beast that
    // never leaves) drafts again so the army can't wither.
    static int64_t draft_held_logged = -2;
    bool draft_held = battle_mode && battle_since >= 0 && now_tick - battle_since < 33600;
    if (!want_draft.empty() && config.manage_squads && draft_held)
    {
        if (draft_held_logged != battle_since)
            ai.debug(out, stl_sprintf("[MILITARY] battle on: drafting waits until the stand-down (%d would join)", int(want_draft.size())));
        draft_held_logged = battle_since;
    }
    else if (!want_draft.empty() && config.manage_squads)
    {
        events.queue_exclusive(std::make_unique<MilitarySetupExclusive::Draft>(ai, want_draft.begin(), want_draft.end()));
    }
    else if (!want_draft.empty())
    {
        static bool logged = false;
        if (!logged)
            ai.debug(out, "[MILITARY] squad making is off (manage_squads false): the player makes and fills squads");
        logged = true;
    }

    arm_soldiers(out);
    schedule_training(out);

    // Every squad needs a Barracks zone to train in: squads whose only room
    // was an archery range never trained (most soldiers had combat skill 0-4
    // and 6 raw recruits died to one forgotten beast). Share a barracks.
    {
        std::vector<df::building_civzonest *> barracks;
        for (auto b : world->buildings.other[buildings_other_id::ACTIVITY_ZONE])
        {
            auto z = virtual_cast<df::building_civzonest>(b);
            if (z && z->type == civzone_type::Barracks && z->spec_sub_flag.bits.active)
                barracks.push_back(z);
        }
        for (auto squad : world->squads.all)
        {
            if (barracks.empty())
                break;
            if (!squad || squad->entity_id != plotinfo->group_id)
                continue;
            bool has = false;
            for (auto r : squad->rooms)
            {
                auto z = virtual_cast<df::building_civzonest>(df::building::find(r->building_id));
                if (z && z->type == civzone_type::Barracks)
                    has = true;
            }
            if (has || ai.plan.main_barracks())
                continue; // one_shared_barracks places it
            auto z = least_loaded_barracks();
            if (!z)
                break;
            // Train and keep gear here, but sleep at home: a shared barracks
            // has beds for its own squad only (fit_barracks_sleep).
            df::squad_use_flags flags;
            flags.whole = 0;
            flags.bits.train = 1;
            flags.bits.indiv_eq = 1;
            flags.bits.squad_eq = 0; // see no_squad_eq_storage
            Military::updateRoomAssignments(squad->id, z->id, flags);
            ai.debug(out, stl_sprintf("[MILITARY] squad %d had no barracks; assigned barracks zone %d", squad->id, z->id));
        }
    }

    // Barracks rooms that got only one of their two zones (the first piece of
    // furniture built decided it; see Plan::make_room_zone): add the missing
    // one for every built makeroom furniture, then give the room's own squad
    // its barracks (sleep) again. Once per room: make_room_zone finds the
    // zone on the next pass.
    ai.find_room(room_type::barracks, [this, &out](room *r) -> bool
    {
        if (r->status != room_status::finished)
            return false;
        auto cur = virtual_cast<df::building_civzonest>(df::building::find(r->zone_id));
        if (!cur)
            return false;
        for (auto f : r->layout)
        {
            if (!f->makeroom || (f->type != layout_type::weapon_rack && f->type != layout_type::archery_target))
                continue;
            auto b = df::building::find(f->bld_id);
            if (!b || b->getBuildStage() < b->getMaxBuildStage())
                continue;
            df::civzone_type want = Plan::room_zone_type(r, f);
            bool have = false;
            std::vector<df::building_civzonest *> zones;
            Buildings::findCivzonesAt(&zones, r->min + f->pos);
            for (auto z : zones)
            {
                if (z && z->type == want)
                    have = true;
            }
            if (have)
                continue;
            if (!ai.plan.make_room_zone(out, r, f))
                continue;
            ai.debug(out, stl_sprintf("[MILITARY] barracks room had no %s zone; added it (room zone now %d)", enum_item_key(want).c_str(), r->zone_id));
            if (want == civzone_type::Barracks && r->squad_id != -1)
            {
                if (auto zone = df::building::find(r->zone_id))
                    ai.plan.assign_barrack_squad(out, zone, r->squad_id);
            }
        }
        return false;
    });

    ai.plan.update_archery_range(out);
    if (ai.plan.main_barracks())
    {
        one_shared_barracks(ai, out);
    }
    else
    {
        balance_shared_barracks(ai, out);
        fit_barracks_sleep(ai, out);
        no_squad_eq_storage(ai, out);
    }

    // Check barracks construction status.
    ai.find_room(room_type::barracks, [](room *r) -> bool
    {
        if (r->status < room_status::dug)
        {
            return false;
        }

        auto squad = df::squad::find(r->squad_id);
        if (!squad)
        {
            return false;
        }

        auto training_equipment = df::building::find(r->bld_id);
        if (!training_equipment)
        {
            return false;
        }

        if (training_equipment->getBuildStage() < training_equipment->getMaxBuildStage())
        {
            return false;
        }

        // Barracks is ready to train soldiers. Send the squad to training.
        // In v50+ squads follow a routine (plotinfo->alerts.routines, mirrored
        // by squad->schedule.routine); routine 0 is "Off duty".
        if (squad->cur_routine_idx == 0)
        {
            int32_t training_idx = -1;
            auto & routines = plotinfo->alerts.routines;
            for (size_t i = 0; i < routines.size() && i < squad->schedule.routine.size(); i++)
            {
                if (routines.at(i)->name == "Staggered training" || (training_idx == -1 && routines.at(i)->name.find("training") != std::string::npos))
                {
                    training_idx = int32_t(i);
                }
            }
            if (training_idx == -1 && squad->schedule.routine.size() > 1)
            {
                training_idx = 1;
            }
            if (training_idx != -1)
            {
                squad->cur_routine_idx = training_idx;
            }
        }

        return false;
    });
}

class MilitarySquadAttackExclusive : public ExclusiveCallback
{
    AI & ai;
    std::map<int32_t, std::set<int32_t>> kill_orders;
public:
    MilitarySquadAttackExclusive(AI & ai) : ExclusiveCallback("squad attack updater", 2), ai(ai)
    {
    }

    virtual void Run(color_ostream & out)
    {
        using change_type = Population::squad_order_change;

        kill_orders.clear();

        for (const auto & change : ai.pop.squad_order_changes)
        {
            auto squad = df::squad::find(change.squad_id);
            auto unit = df::unit::find(change.unit_id);
            if (!squad || !unit)
            {
                continue;
            }

            switch (change.type)
            {
            case change_type::kill:
                if (!kill_orders.count(squad->id))
                {
                    std::set<int32_t> units;

                    for (auto order : squad->orders)
                    {
                        if (auto kill = strict_virtual_cast<df::squad_order_kill_listst>(order))
                        {
                            units.insert(kill->units.begin(), kill->units.end());
                        }
                    }

                    if (change.remove == (units.count(unit->id) == 0))
                    {
                        // This won't cause anything to change, so don't set the squad's orders.
                        continue;
                    }

                    kill_orders[squad->id] = units;
                }

                if (change.remove)
                {
                    if (kill_orders.at(squad->id).erase(unit->id))
                    {
                        ai.debug(out, "Cancelling squad order for " + squad_label(squad) + " to kill " + AI::describe_unit(unit) + ": " + change.reason);
                    }
                }
                else
                {
                    if (kill_orders.at(squad->id).insert(unit->id).second)
                    {
                        ai.debug(out, "Ordering squad " + squad_label(squad) + " to kill " + AI::describe_unit(unit) + ": " + change.reason);
                    }
                }
                break;
            }
        }

        ai.pop.squad_order_changes.clear();

        // In DF 0.47 this went through the squads sidebar. In v50+ we edit
        // squad->orders directly: one kill list order per squad holding all
        // of its targets.
        for (auto & kill_orders_squad : kill_orders)
        {
            auto squad = df::squad::find(kill_orders_squad.first);
            if (!squad)
            {
                continue;
            }

            std::vector<int32_t> targets;
            for (auto unit_id : kill_orders_squad.second)
            {
                if (df::unit::find(unit_id))
                {
                    targets.push_back(unit_id);
                }
                else
                {
                    ai.debug(out, "[ERROR] Cannot find unit for squad kill order: " + AI::describe_unit(df::unit::find(unit_id)));
                }
            }

            df::squad_order_kill_listst *kill = nullptr;
            for (size_t i = 0; i < squad->orders.size(); i++)
            {
                auto existing = strict_virtual_cast<df::squad_order_kill_listst>(squad->orders.at(i));
                if (!existing)
                {
                    continue;
                }

                if (!kill && !targets.empty())
                {
                    // reuse the first kill order
                    kill = existing;
                    continue;
                }

                // merge/cancel: remove any other kill order
                vector_erase_at(squad->orders, i);
                // not freed: DFHack 53.14+ refuses to free pool-allocated game objects
                i--;
            }

            if (targets.empty())
            {
                continue;
            }

            if (!kill)
            {
                kill = df::allocate<df::squad_order_kill_listst>();
                kill->year = *cur_year;
                kill->year_tick = *cur_year_tick;
                squad->orders.push_back(kill);
            }

            kill->units = targets;
            kill->histfigs.clear();
            if (targets.size() == 1)
            {
                kill->title = "Kill " + AI::describe_unit(df::unit::find(targets.front()));
            }
            else
            {
                kill->title = stl_sprintf("Kill %zu targets", targets.size());
            }
        }
    }
};

bool squad_needs_meal(df::squad *squad); // military.cpp

bool Population::military_random_squad_attack_unit(color_ostream & out, df::unit *u, const std::string & reason)
{
    // A flier gets every crossbow squad at home, not one (user: "bolt thrower
    // + archers should be the response for flying things"). Cloisterbolt lost
    // 7 dwarves to giant sparrows, wrens and buzzards while a single squad
    // went after each bird. Squads abroad keep their orders; with no crossbow
    // squad the usual one-squad choice below still applies.
    {
        auto craw = df::creature_raw::find(u->race);
        bool flier = craw && u->caste >= 0 && size_t(u->caste) < craw->caste.size() && craw->caste[u->caste]->flags.is_set(caste_raw_flags::FLIER);
        if (flier && !Units::isOwnCiv(u) && (military_target_reachable(u) || military_target_shootable(u)))
        {
            bool any = false;
            for (auto sqid : plotinfo->main.fortress_entity->squads)
            {
                auto sq = df::squad::find(sqid);
                if (!sq || sq->assigned_army_controller_id != -1 || sq->ammo.ammunition.empty() || !squad_armed(sq) || !squad_has_bolts(sq))
                    continue;
                // a squad that needs to eat and drink is left out (fliers
                // that aren't great beasts or invaders)
                if (squad_needs_meal(sq) && !Units::isGreatDanger(u) && !u->flags1.bits.active_invader && !u->flags1.bits.marauder)
                    continue;
                bool already = false;
                for (auto it : sq->orders)
                    if (auto so = strict_virtual_cast<df::squad_order_kill_listst>(it))
                        if (std::find(so->units.begin(), so->units.end(), u->id) != so->units.end())
                            already = true;
                for (auto & oc : squad_order_changes)
                    if (oc.squad_id == sqid && oc.unit_id == u->id && !oc.remove)
                        already = true;
                if (already)
                {
                    any = true;
                    continue;
                }
                if (military_squad_attack_unit(out, sq, u, reason))
                    any = true;
            }
            if (any)
                return true;
        }
    }
    // One squad per ordinary target (a monkey that bit a dancer): each new
    // attack used to hand the same animal to the next squad, and all 17
    // squads ended up chasing 3 gray langurs. Great dangers still get more.
    if (!Units::isGreatDanger(u))
    {
        for (auto sqid : plotinfo->main.fortress_entity->squads)
        {
            auto sq = df::squad::find(sqid);
            if (!sq)
                continue;
            for (auto it : sq->orders)
                if (auto so = strict_virtual_cast<df::squad_order_kill_listst>(it))
                    if (std::find(so->units.begin(), so->units.end(), u->id) != so->units.end())
                        return false;
        }
        for (auto & oc : squad_order_changes)
            if (oc.unit_id == u->id && !oc.remove)
                return false;
    }
    // never send a squad after something nobody can walk to: the order never
    // clears and the squad stands at the nearest spot forever (a wild boar on
    // a ledge held one)
    // fliers (an agitated quetzalcoatlus circling the fort) are for the
    // marksdwarves: they can shoot what nobody can walk to
    auto craw = df::creature_raw::find(u->race);
    bool flier = craw && size_t(u->caste) < craw->caste.size() && craw->caste[u->caste]->flags.is_set(caste_raw_flags::FLIER);
    bool have_ranged = false;
    if (flier)
    {
        for (auto sqid : plotinfo->main.fortress_entity->squads)
            if (auto sq = df::squad::find(sqid))
                if (!sq->ammo.ammunition.empty())
                    have_ranged = true;
    }
    if (!military_target_reachable(u) && !(flier && have_ranged && military_target_shootable(u)))
        return false;

    // Pick the NEAREST free squad at home. The score used to be members minus
    // orders only, so every tie went to the first squad in the list: at
    // Chantedink 215-216 "Sazir's Squad" got every wildlife order (draltha,
    // helmet snakes, cave crocodiles, giant olms, a giant cave toad) wherever
    // it stood, and squads away on a mission could be picked too (the
    // one-squad rule then kept every squad at home off the target). Distance
    // only breaks ties between equally loaded squads (kill targets still
    // weigh 10000 each); it is also put in the order's reason so the log
    // shows how far the squad had to walk (ralph run 85, item 18).
    df::coord tpos = Units::getPosition(u);
    auto squad_distance = [tpos](df::squad *sq) -> int32_t
    {
        int32_t d = -1;
        for (auto sp : sq->positions)
        {
            if (!sp || sp->occupant == -1)
                continue;
            auto hf = df::historical_figure::find(sp->occupant);
            auto m = hf ? df::unit::find(hf->unit_id) : nullptr;
            if (!m || Units::isDead(m) || !Units::isActive(m))
                continue;
            df::coord q = Units::getPosition(m);
            if (!q.isValid())
                continue;
            int32_t dd = std::max(std::abs(q.x - tpos.x), std::abs(q.y - tpos.y)) + 3 * std::abs(q.z - tpos.z);
            if (d < 0 || dd < d)
                d = dd;
        }
        return d;
    };
    df::squad *squad = nullptr;
    int32_t best = std::numeric_limits<int32_t>::min();
    int32_t best_dist = -1;
    for (auto sqid : plotinfo->main.fortress_entity->squads)
    {
        df::squad *sq = df::squad::find(sqid);
        if (!sq || !squad_armed(sq) || !squad_kitted(sq) || !squad_has_bolts(sq) || sq->assigned_army_controller_id != -1)
        {
            continue;
        }
        int32_t dist = squad_distance(sq);
        if (dist < 0)
        {
            continue; // nobody of this squad on the map
        }

        int32_t score = 0;
        for (auto sp : sq->positions)
        {
            if (sp && sp->occupant != -1)
            {
                score++;
            }
        }
        score -= int32_t(sq->orders.size());
        score -= std::min(dist, int32_t(9999)) / 4;
        if (flier)
        {
            // only marksdwarves for a flier
            if (sq->ammo.ammunition.empty())
                continue;
            score += 1000;
        }

        std::set<int32_t> units_to_kill;
        for (auto it : sq->orders)
        {
            if (auto so = strict_virtual_cast<df::squad_order_kill_listst>(it))
            {
                units_to_kill.insert(so->units.begin(), so->units.end());

                for (auto to_kill : so->units)
                {
                    if (u->id == to_kill)
                    {
                        score -= 100000;
                    }
                }
            }
        }

        for (auto oc : squad_order_changes)
        {
            if (oc.squad_id != sqid)
            {
                continue;
            }

            if (oc.type != squad_order_change::kill)
            {
                continue;
            }

            if (oc.unit_id == u->id)
            {
                if (oc.remove)
                {
                    score += 100000;
                }
                else
                {
                    score -= 100000;
                }
            }

            if (oc.remove)
            {
                units_to_kill.erase(oc.unit_id);
            }
            else
            {
                units_to_kill.insert(oc.unit_id);
            }
        }

        score -= 10000 * int32_t(units_to_kill.size());

        if (!squad || best < score)
        {
            squad = sq;
            best = score;
            best_dist = dist;
        }
    }
    if (!squad)
    {
        return false;
    }

    return military_squad_attack_unit(out, squad, u, reason + stl_sprintf(" (nearest member %d tiles off)", int(best_dist)));
}

bool Population::military_all_squads_attack_unit(color_ostream & out, df::unit *u, const std::string & reason)
{
    bool any = false;
    if (!military_target_reachable(u))
        return false;
    for (auto sqid : plotinfo->main.fortress_entity->squads)
    {
        auto sq = df::squad::find(sqid);
        // squads abroad on a mission keep their own orders
        if (sq && sq->assigned_army_controller_id == -1 && military_squad_attack_unit(out, sq, u, reason))
            any = true;
    }
    return any;
}

// A beast is "badly wounded" once it has lost 40% of its blood or 3+ body
// parts, or lies unconscious or webbed. The wound count only counts for
// beasts with no blood (stone, metal, ash...): Cloisterbolt's Dush Ostra
// carried 9 old scratches from the caverns at full blood.
bool Population::beast_badly_wounded(df::unit *u)
{
    if (!u)
        return false;
    if (u->counters.unconscious > 0 || u->counters.webbed > 0)
        return true;
    int32_t severed = 0;
    for (auto w : u->body.wounds)
        if (w && w->flags.bits.severed_part)
            severed++;
    if (severed >= 3)
        return true;
    if (u->body.blood_max > 0)
        return int64_t(u->body.blood_count) * 100 < int64_t(u->body.blood_max) * 60;
    return u->body.wounds.size() >= 8;
}

// Forgotten beasts at Cloisterbolt killed ~24 dwarves (one killed 13
// soldiers in 5 game days): every squad, melee first, walked into it one at
// a time (webs, dust, flinging). User: the archers shoot it from safety, the
// melee squads stay behind closed doors until it's badly wounded. So the
// squads with ammunition get the kill order (dfai-archer-posts puts them on
// a post with a clear line of fire when it's near the fort); melee squads
// get it only once the beast is badly wounded, or when no armed squad with
// ammunition is at home (then nobody else can fight it), and any kill order
// they already hold on it is withdrawn while they wait.
// Owner (Q33): "summon all squads to a safe area near the battle and give
// them time to gather, then attack everything": melee_now (the army has
// gathered and the beast is in the fort or by a dwarf) sends every squad.
bool Population::military_great_beast(color_ostream & out, df::unit *u, const std::string & reason, bool melee_now)
{
    if (!military_target_reachable(u))
        return false;
    bool any = false, shooters = false;
    for (auto sqid : plotinfo->main.fortress_entity->squads)
    {
        auto sq = df::squad::find(sqid);
        if (sq && sq->assigned_army_controller_id == -1 && !sq->ammo.ammunition.empty() && squad_armed(sq) && squad_has_bolts(sq))
        {
            shooters = true;
            if (military_squad_attack_unit(out, sq, u, reason + " (archers shoot it)"))
                any = true;
        }
    }
    bool wounded = beast_badly_wounded(u);
    bool send_melee = wounded || !shooters || melee_now;
    int & st = beast_melee[u->id];
    if (send_melee && st != 2)
    {
        ai.debug(out, "[MILITARY] " + AI::describe_unit(u) + (wounded ? " is badly wounded: melee squads go in" : melee_now ? " is in the fort and the army has gathered: every squad goes in" : ": no squad with ammunition at home, melee squads go in"));
        st = 2;
    }
    else if (!send_melee && st != 1)
    {
        ai.debug(out, "[MILITARY] " + AI::describe_unit(u) + ": crossbow squads shoot it; melee squads hold at home until it is badly wounded");
        st = 1;
    }
    for (auto sqid : plotinfo->main.fortress_entity->squads)
    {
        auto sq = df::squad::find(sqid);
        if (!sq || sq->assigned_army_controller_id != -1 || !sq->ammo.ammunition.empty())
            continue;
        if (send_melee)
        {
            if (military_squad_attack_unit(out, sq, u, reason + (wounded ? " (badly wounded: melee in)" : melee_now ? " (army gathered: melee in)" : " (no archers: melee in)")))
                any = true;
        }
        else
        {
            bool holds = false;
            for (auto o : sq->orders)
                if (auto k = strict_virtual_cast<df::squad_order_kill_listst>(o))
                    if (std::find(k->units.begin(), k->units.end(), u->id) != k->units.end())
                        holds = true;
            if (holds && military_cancel_attack_order(out, sq, u, "great beast: melee holds until it is badly wounded"))
                any = true;
        }
    }
    return any;
}

bool Population::military_squad_attack_unit(color_ostream &, df::squad *squad, df::unit *u, const std::string & reason)
{
    if (Units::isOwnCiv(u))
    {
        return false;
    }
    // squads with no weapons don't get sent to fight (they shelter), and a
    // squad still fetching its weapons waits until half hold one (a squad
    // already on a kill order keeps fighting)
    if (!squad_armed(squad))
    {
        return false;
    }
    if (!squad_kitted(squad) && std::none_of(squad->orders.begin(), squad->orders.end(), [](df::squad_order *o) { return strict_virtual_cast<df::squad_order_kill_listst>(o) != nullptr; }))
    {
        return false;
    }

    auto order_change = std::find_if(squad_order_changes.begin(), squad_order_changes.end(), [squad, u](const squad_order_change & change) -> bool
    {
        return change.type == squad_order_change::kill &&
            change.squad_id == squad->id &&
            change.unit_id == u->id;
    });

    if (order_change != squad_order_changes.end())
    {
        if (order_change->remove)
        {
            squad_order_changes.erase(order_change);
        }
        else
        {
            return false;
        }
    }

    for (auto it : squad->orders)
    {
        if (auto so = strict_virtual_cast<df::squad_order_kill_listst>(it))
        {
            if (std::find(so->units.begin(), so->units.end(), u->id) != so->units.end())
            {
                return false;
            }
        }
    }

    squad_order_change change;
    change.type = squad_order_change::kill;
    change.squad_id = squad->id;
    change.unit_id = u->id;
    change.remove = false;
    change.reason = reason;

    squad_order_changes.push_back(change);

    if (!events.has_exclusive<MilitarySquadAttackExclusive>(true))
    {
        events.queue_exclusive(std::make_unique<MilitarySquadAttackExclusive>(ai));
    }

    return true;
}

bool Population::military_cancel_attack_order(color_ostream & out, df::unit *u, const std::string & reason)
{
    bool any = false;
    for (auto sqid : plotinfo->main.fortress_entity->squads)
    {
        auto sq = df::squad::find(sqid);
        if (sq && military_cancel_attack_order(out, sq, u, reason))
            any = true;
    }
    return any;
}

bool Population::military_cancel_attack_order(color_ostream &, df::squad *squad, df::unit *u, const std::string & reason)
{
    auto order_change = std::find_if(squad_order_changes.begin(), squad_order_changes.end(), [squad, u](const squad_order_change & change) -> bool
    {
        return change.type == squad_order_change::kill &&
            change.squad_id == squad->id &&
            change.unit_id == u->id;
    });

    if (order_change != squad_order_changes.end())
    {
        if (order_change->remove)
        {
            return false;
        }
        else
        {
            squad_order_changes.erase(order_change);
        }
    }

    for (auto it : squad->orders)
    {
        if (auto so = strict_virtual_cast<df::squad_order_kill_listst>(it))
        {
            if (std::find(so->units.begin(), so->units.end(), u->id) == so->units.end())
            {
                return false;
            }
        }
    }

    squad_order_change change;
    change.type = squad_order_change::kill;
    change.squad_id = squad->id;
    change.unit_id = u->id;
    change.remove = true;
    change.reason = reason;

    squad_order_changes.push_back(change);

    if (!events.has_exclusive<MilitarySquadAttackExclusive>(true))
    {
        events.queue_exclusive(std::make_unique<MilitarySquadAttackExclusive>(ai));
    }

    return true;
}
