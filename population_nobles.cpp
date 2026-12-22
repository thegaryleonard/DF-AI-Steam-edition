#include "ai.h"

#include <set>
#include "population.h"
#include "plan.h"

#include "modules/Units.h"

#include "df/entity_position_assignment.h"
#include "df/entity_position_flags.h"
#include "df/job_skill.h"
#include "df/entity_position.h"
#include "df/historical_entity.h"
#include "df/historical_figure.h"
#include "df/histfig_entity_link_positionst.h"
#include "df/job.h"
#include "df/job_type.h"
#include "df/history_event_add_hf_entity_linkst.h"
#include "df/plotinfo_positionst.h"
#include "df/record_precision_level_type.h"
#include "df/squad_routine_schedulest.h"
#include "df/squad_schedule_entry.h"
#include "df/squad.h"
#include "df/squad_schedule_order.h"
#include "df/plotinfost.h"
#include "df/unit_skill.h"
#include "df/unit_soul.h"
#include "df/world.h"

REQUIRE_GLOBAL(cur_year);
REQUIRE_GLOBAL(cur_year_tick);
REQUIRE_GLOBAL(hist_event_next_id);
REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

bool Population::unit_hasmilitaryduty(df::unit *u)
{
    if (u->military.squad_id == -1)
    {
        return false;
    }
    df::squad *squad = df::squad::find(u->military.squad_id);
    if (!squad)
    {
        return false;
    }
    auto routine = vector_get(squad->schedule.routine, squad->cur_routine_idx);
    if (!routine)
    {
        return false;
    }
    std::vector<df::squad_schedule_order *> & curmonth = routine->month[*cur_year_tick / 28 / 1200].orders;
    return !curmonth.empty() && (curmonth.size() != 1 || curmonth[0]->min_count != 0);
}

int32_t Population::unit_totalxp(const df::unit *u)
{
    int32_t t = 0;
    for (auto sk : u->status.current_soul->skills)
    {
        int32_t rat = sk->rating;
        t += 400 * rat + 100 * rat * (rat + 1) / 2 + sk->experience;
    }
    return t;
}

// Laid up: lying down with wounds. update_nobles takes the bookkeeper's,
// manager's and broker's posts from a dwarf laid up for 3 days; the seat
// fillers must not hand the post straight back to a dwarf who is still down
// (Wetpage 165: "laid up: the post goes to someone fit" then "Appointing" the
// same dwarf in the same tick, every 3 days, for the broker and the manager).
static bool laid_up(df::unit *u)
{
    return u->flags1.bits.on_ground && !u->body.wounds.empty();
}

// A post holder DF keeps off the map: militia captains caught in DF's
// commute loop (RALPH Q7) sit in units.all on a map-edge tile but never in
// units.active, take jobs and cancel them. Chantedink 255: the sheriff was
// one, so every Release/Unchain job for convicts with their time served
// was cancelled "Invalid officer" and they stayed caged and chained.
static bool off_map(df::unit *u)
{
    return std::find(world->units.active.begin(), world->units.active.end(), u) == world->units.active.end();
}

static bool position_allows_unit(df::entity_position *position, df::unit *u)
{
    if (position->flags.is_set(entity_position_flags::GENDER_MALE) && !Units::isMale(u))
    {
        return false;
    }
    if (position->flags.is_set(entity_position_flags::GENDER_FEMALE) && !Units::isFemale(u))
    {
        return false;
    }
    if (!position->allowed_creature.empty() && std::find(position->allowed_creature.begin(), position->allowed_creature.end(), u->race) == position->allowed_creature.end())
    {
        return false;
    }
    if (std::find(position->rejected_creature.begin(), position->rejected_creature.end(), u->race) != position->rejected_creature.end())
    {
        return false;
    }
    return true;
}

// In DF 0.47 this went through the nobles screen. In v50+ we assign the
// position directly, the same way DFHack's make-monarch script does: set the
// assignment's histfig and give the historical figure a position link.
class AssignNoblesExclusive : public ExclusiveCallback
{
    AI & ai;
    df::entity_position_responsibility responsibility;

public:
    AssignNoblesExclusive(AI & ai, df::entity_position_responsibility responsibility) :
        ExclusiveCallback("assign noble position with responsibility " + enum_item_key(responsibility)),
        ai(ai),
        responsibility(responsibility)
    {
    }
    ~AssignNoblesExclusive() {}

    void Run(color_ostream & out)
    {
        auto entity = plotinfo->main.fortress_entity;
        if (!entity)
        {
            return;
        }

        if (!entity->assignments_by_type[responsibility].empty())
        {
            // someone else filled it in the meantime
            return;
        }

        bool bookkeeper = responsibility == entity_position_responsibility::ACCOUNTING;
        // Chief medical dwarf: whoever is best at medicine, soldiers, nobles
        // and the wounded included (Wetpage under the full militia: 1,274
        // "no candidates" in a day while 71 of 76 were wounded and 19 had
        // medical skills). A soldier who gets it leaves his squad
        // (update_military dismisses the holder).
        bool medic = responsibility == entity_position_responsibility::HEALTH_MANAGEMENT;
        auto med_skill = [](df::unit *u) -> int32_t
        {
            int32_t s = 0;
            for (auto sk : {job_skill::DIAGNOSE, job_skill::SURGERY, job_skill::SET_BONE, job_skill::SUTURE, job_skill::DRESS_WOUNDS})
                s += Units::getEffectiveSkill(u, sk) * (sk == job_skill::DIAGNOSE ? 2 : 1);
            return s;
        };

        std::vector<df::unit *> candidates;
        for (auto u : world->units.active)
        {
            if (!Units::isCitizen(u) || Units::isChild(u) || Units::isBaby(u) || !Units::isAlive(u) || !Units::isSane(u))
            {
                continue;
            }

            if (bookkeeper && u->status.labors[unit_labor::MINE])
            {
                continue;
            }

            if (!df::historical_figure::find(u->hist_figure_id))
            {
                continue;
            }

            std::vector<Units::NoblePosition> positions;
            if (medic)
            {
                // never a commander or a squad leader (they'd be dismissed
                // from the army to take it)
                bool leader = false;
                if (Units::getNoblePositions(&positions, u))
                    for (auto & np : positions)
                        if (np.position && (np.position->responsibilities[entity_position_responsibility::MILITARY_STRATEGY] || np.position->squad_size > 0))
                            leader = true;
                if (u->mood == mood_type::None && !leader)
                    candidates.push_back(u);
            }
            else if (u->mood == mood_type::None && u->military.squad_id == -1 && !laid_up(u) && !Units::getNoblePositions(&positions, u))
            {
                candidates.push_back(u);
            }
        }
        if (candidates.empty())
        {
            ai.debug(out, "Cannot assign noble position for " + enum_item_key(responsibility) + ": no candidates");
            return;
        }
        if (medic)
        {
            // the back of the list is chosen first: best medic last; among
            // equals, a civilian with no other post before a soldier or noble
            auto busy = [](df::unit *u) -> int
            {
                std::vector<Units::NoblePosition> positions;
                return (u->military.squad_id != -1 ? 1 : 0) + (Units::getNoblePositions(&positions, u) ? 2 : 0);
            };
            std::sort(candidates.begin(), candidates.end(), [&](df::unit *a, df::unit *b) -> bool
            {
                int32_t ma = med_skill(a), mb = med_skill(b);
                if (ma != mb)
                    return ma < mb;
                return busy(a) > busy(b);
            });
        }
        else
        std::sort(candidates.begin(), candidates.end(), [this](df::unit *a, df::unit *b) -> bool
        {
            return ai.pop.unit_totalxp(a) > ai.pop.unit_totalxp(b);
        });

        bool found = false;

        for (size_t i = 0; i < entity->positions.assignments.size(); i++)
        {
            auto assignment = entity->positions.assignments.at(i);
            if (!assignment)
            {
                continue;
            }

            auto position = binsearch_in_vector(entity->positions.own, assignment->position_id);
            if (!position || !position->responsibilities[responsibility])
            {
                continue;
            }

            found = true;

            auto old_hf = df::historical_figure::find(assignment->histfig);
            if (old_hf && old_hf->died_year == -1)
            {
                continue;
            }

            df::unit *chosen = nullptr;
            while (!candidates.empty() && !chosen)
            {
                auto candidate_unit = candidates.back();
                if (position_allows_unit(position, candidate_unit))
                {
                    chosen = candidate_unit;
                }
                else
                {
                    ai.debug(out, "Discarding candidate " + AI::describe_unit(candidate_unit) + " for position " + position->name[0] + ": not eligible");
                    candidates.pop_back();
                }
            }
            if (!chosen)
            {
                ai.debug(out, "Ran out of candidates for " + position->name[0] + "!");
                return;
            }

            auto hf = df::historical_figure::find(chosen->hist_figure_id);

            ai.debug(out, "Appointing " + AI::describe_unit(chosen) + " as position " + position->name[0]);

            if (old_hf)
            {
                // dead previous holder: drop their active position link
                for (size_t j = 0; j < old_hf->entity_links.size(); j++)
                {
                    auto link = virtual_cast<df::histfig_entity_link_positionst>(old_hf->entity_links.at(j));
                    if (link && link->assignment_id == assignment->id && link->entity_id == entity->id)
                    {
                        vector_erase_at(old_hf->entity_links, j);
                        // not freed: DFHack 53.14+ refuses to free pool-allocated game objects
                        break;
                    }
                }
                assignment->histfig2 = old_hf->id;
            }

            assignment->histfig = hf->id;

            auto link = df::allocate<df::histfig_entity_link_positionst>();
            link->entity_id = entity->id;
            link->link_strength = 100;
            link->assignment_id = assignment->id;
            link->assignment_vector_idx = int32_t(i);
            link->start_year = *cur_year;
            hf->entity_links.push_back(link);

            auto event = df::allocate<df::history_event_add_hf_entity_linkst>();
            event->year = *cur_year;
            event->seconds = *cur_year_tick;
            event->id = (*hist_event_next_id)++;
            event->civ = entity->id;
            event->histfig = hf->id;
            event->link_type = histfig_entity_link_type::POSITION;
            event->position_id = position->id;
            event->appointer_hfid = -1;
            event->promise_to_hfid = -1;
            world->history.events.push_back(event);

            // The game rebuilds this cache, but update it now so we don't
            // try to fill the same position again before it does.
            FOR_ENUM_ITEMS(entity_position_responsibility, r)
            {
                // DF 53 added NONE = -1 to this enum; it is not a valid array index.
                if (r < 0)
                    continue;
                if (position->responsibilities[r])
                {
                    auto & vec = entity->assignments_by_type[r];
                    if (std::find(vec.begin(), vec.end(), assignment) == vec.end())
                    {
                        vec.push_back(assignment);
                    }
                }
            }

            if (bookkeeper && plotinfo->nobles.bookkeeper_settings != record_precision_level_type::all_accurate)
            {
                plotinfo->nobles.bookkeeper_settings = record_precision_level_type::all_accurate;
            }

            return;
        }

        if (found)
        {
            ai.debug(out, "Found position for " + enum_item_key(responsibility) + ", but it was already occupied.");
        }
        else
        {
            ai.debug(out, "Could not find position for " + enum_item_key(responsibility));
        }
    }
};


// ---------------------------------------------------------------------------
// Appointments (user request): besides the core jobs above, fill every empty
// seat the fort's own leader can appoint (dungeon master, messengers, a
// sheriff when there is no captain of the guard...), each with the citizen
// best suited by skill. Messengers have no seats until someone adds one, so
// we keep MESSENGERS_WANTED of them.
static const int MESSENGERS_WANTED = 2;

static int32_t skill_score(df::unit *u, std::initializer_list<df::job_skill> skills)
{
    int32_t t = 0;
    for (auto sk : skills)
        t += Units::getEffectiveSkill(u, sk) * 100 + 1;
    return t;
}

static int32_t position_fit(df::unit *u, const std::string & code)
{
    if (code == "MESSENGER")
        return skill_score(u, {job_skill::NEGOTIATION, job_skill::PERSUASION, job_skill::JUDGING_INTENT, job_skill::CONVERSATION, job_skill::FLATTERY, job_skill::LYING});
    if (code == "DUNGEON_MASTER")
        return skill_score(u, {job_skill::ANIMALTRAIN, job_skill::ANIMALCARE, job_skill::TRAPPING});
    if (code == "SHERIFF")
        return skill_score(u, {job_skill::DISCIPLINE, job_skill::JUDGING_INTENT, job_skill::WRESTLING, job_skill::SITUATIONAL_AWARENESS});
    return 1;
}

static df::entity_position_assignment *add_position_slot(df::historical_entity *entity, df::entity_position *position)
{
    df::entity_position_assignment *like = nullptr;
    for (auto a : entity->positions.assignments)
    {
        auto p = binsearch_in_vector(entity->positions.own, a->position_id);
        if (p && p->squad_size == 0 && !p->flags.is_set(entity_position_flags::ELECTED))
        {
            like = a;
            break;
        }
    }
    auto asn = df::allocate<df::entity_position_assignment>();
    asn->id = entity->positions.next_assignment_id++;
    asn->histfig = -1;
    asn->histfig2 = -1;
    asn->position_id = position->id;
    asn->position_vector_idx = -1;
    for (size_t i = 0; i < entity->positions.own.size(); i++)
        if (entity->positions.own[i] == position)
            asn->position_vector_idx = int32_t(i);
    if (like)
        asn->flags = like->flags;
    asn->squad_id = -1;
    asn->st_id = -1;
    asn->ab_id = -1;
    asn->vassal_of_entity_id = -1;
    asn->vassal_of_position_profile_id = -1;
    asn->assigned_army_controller_id = -1;
    asn->temp = 0;
    entity->positions.assignments.push_back(asn);
    return asn;
}

static void appoint(AI & ai, color_ostream & out, df::historical_entity *entity, df::entity_position *position, df::entity_position_assignment *assignment, df::unit *chosen)
{
    auto hf = df::historical_figure::find(chosen->hist_figure_id);
    int32_t idx = -1;
    for (size_t i = 0; i < entity->positions.assignments.size(); i++)
        if (entity->positions.assignments[i] == assignment)
            idx = int32_t(i);
    assignment->histfig = hf->id;
    auto link = df::allocate<df::histfig_entity_link_positionst>();
    link->entity_id = entity->id;
    link->link_strength = 100;
    link->assignment_id = assignment->id;
    link->assignment_vector_idx = idx;
    link->start_year = *cur_year;
    hf->entity_links.push_back(link);

    auto event = df::allocate<df::history_event_add_hf_entity_linkst>();
    event->year = *cur_year;
    event->seconds = *cur_year_tick;
    event->id = (*hist_event_next_id)++;
    event->civ = entity->id;
    event->histfig = hf->id;
    event->link_type = histfig_entity_link_type::POSITION;
    event->position_id = position->id;
    event->appointer_hfid = -1;
    event->promise_to_hfid = -1;
    world->history.events.push_back(event);

    FOR_ENUM_ITEMS(entity_position_responsibility, r)
    {
        if (r < 0)
            continue;
        if (position->responsibilities[r])
        {
            auto & vec = entity->assignments_by_type[r];
            if (std::find(vec.begin(), vec.end(), assignment) == vec.end())
                vec.push_back(assignment);
        }
    }
    ai.debug(out, "[APPOINT] " + AI::describe_unit(chosen) + " appointed " + position->name[0]);
}

class FillSeatsExclusive : public ExclusiveCallback
{
    AI & ai;
public:
    FillSeatsExclusive(AI & ai) : ExclusiveCallback("fill empty appointed seats"), ai(ai) {}
    void Run(color_ostream & out)
    {
        auto entity = plotinfo->main.fortress_entity;
        if (!entity)
            return;

        auto pos_by_code = [entity](const char *code) -> df::entity_position *
        {
            for (auto p : entity->positions.own)
                if (p->code == code)
                    return p;
            return nullptr;
        };
        auto filled = [entity](df::entity_position *p) -> int
        {
            int n = 0;
            for (auto a : entity->positions.assignments)
                if (a->position_id == p->id && df::historical_figure::find(a->histfig) && df::historical_figure::find(a->histfig)->died_year == -1)
                    n++;
            return n;
        };

        // who can appoint: positions currently held by a living dwarf
        std::set<int32_t> appointers;
        for (auto a : entity->positions.assignments)
        {
            auto hf = df::historical_figure::find(a->histfig);
            if (hf && hf->died_year == -1)
                appointers.insert(a->position_id);
        }

        auto captain = pos_by_code("CAPTAIN_OF_THE_GUARD");
        for (auto position : entity->positions.own)
        {
            if (position->flags.is_set(entity_position_flags::ELECTED) || position->squad_size > 0 || position->code == "EXPEDITION_LEADER")
                continue;
            if (position->code == "SHERIFF" && captain && filled(captain))
                continue; // the captain of the guard already does the sheriff's job
            if (position->responsibilities[entity_position_responsibility::EXECUTIONS])
                continue; // no hammerer (see update_nobles)
            bool can_appoint = false;
            for (auto by : position->appointed_by)
                if (appointers.count(by))
                    can_appoint = true;
            if (!can_appoint)
                continue;

            // a free seat (dead or empty holder), or a new messenger seat
            df::entity_position_assignment *seat = nullptr;
            for (auto a : entity->positions.assignments)
            {
                if (a->position_id != position->id)
                    continue;
                auto hf = df::historical_figure::find(a->histfig);
                if (!hf || hf->died_year != -1)
                {
                    seat = a;
                    break;
                }
            }
            if (!seat && position->code == "MESSENGER" && filled(position) < MESSENGERS_WANTED)
                seat = add_position_slot(entity, position);
            if (!seat)
                continue;

            df::unit *best = nullptr;
            int32_t best_fit = -1;
            for (auto u : world->units.active)
            {
                if (!Units::isCitizen(u) || Units::isChild(u) || Units::isBaby(u) || !Units::isAlive(u) || !Units::isSane(u))
                    continue;
                if (!df::historical_figure::find(u->hist_figure_id) || u->mood != mood_type::None || laid_up(u))
                    continue;
                std::vector<Units::NoblePosition> held;
                if (Units::getNoblePositions(&held, u))
                    continue;
                if (!position_allows_unit(position, u))
                    continue;
                // most adults serve in a squad (everyone fights): prefer
                // civilians, but a soldier can carry a message too
                // and dwarves with no location post (a scholar broker spent
                // the caravans' stays researching); update_locations frees
                // an administrator's post anyway, this just keeps the
                // scholars at their books
                int32_t fit = position_fit(u, position->code) + (u->military.squad_id == -1 ? 1000000 : 0) + (u->occupations.empty() ? 500000 : 0);
                if (fit > best_fit)
                {
                    best_fit = fit;
                    best = u;
                }
            }
            if (!best)
                continue;
            appoint(ai, out, entity, position, seat, best);
            return; // one per run; the rest next time
        }
    }
};

void Population::update_nobles(color_ostream & out)
{
    check_noble_apartments(out);

    if (!config.manage_nobles)
    {
        return;
    }

    for (auto & asn : plotinfo->main.fortress_entity->assignments_by_type[entity_position_responsibility::HEALTH_MANAGEMENT])
    {
        auto hf = df::historical_figure::find(asn->histfig);
        auto doctor = hf ? df::unit::find(hf->unit_id) : nullptr;
        if (!doctor)
        {
            continue;
        }

        // Enable healthcare labors on chief medical officer.
        doctor->status.labors[unit_labor::DIAGNOSE] = true;
        doctor->status.labors[unit_labor::SURGERY] = true;
        doctor->status.labors[unit_labor::BONE_SETTING] = true;
        doctor->status.labors[unit_labor::SUTURING] = true;
        doctor->status.labors[unit_labor::DRESSING_WOUNDS] = true;
    }

    // A bookkeeper, manager or broker laid up in bed keeps the post and does
    // nothing (Polishring's bookkeeper lay wounded for days and the stock
    // records went unkept): after 3 game days down the post goes to someone
    // fit. The old holder can be appointed again once healed. The same goes
    // for these posts and the law officers (sheriff, captain of the guard)
    // when the holder is off the map for 3 days (off_map): DF hands the
    // open sentences to the new officer, who then frees the convicts
    // (tested live at Chantedink 255: both prisoners out within ~15000
    // ticks of the sheriff's post being freed).
    {
        static std::map<int32_t, int32_t> down_since; // hf id -> tick
        int32_t now = *cur_year * 403200 + *cur_year_tick;
        auto fe = plotinfo->main.fortress_entity;
        for (auto resp : {entity_position_responsibility::ACCOUNTING, entity_position_responsibility::MANAGE_PRODUCTION, entity_position_responsibility::TRADE, entity_position_responsibility::LAW_ENFORCEMENT})
        {
            auto & list = fe->assignments_by_type[resp];
            for (size_t i = 0; i < list.size(); i++)
            {
                auto asn = list[i];
                auto hf = asn ? df::historical_figure::find(asn->histfig) : nullptr;
                auto u = hf ? df::unit::find(hf->unit_id) : nullptr;
                if (!hf || hf->died_year != -1 || (u && Units::isDead(u)))
                    continue;
                // no unit at all (offloaded by DF's commute) counts as away
                bool away = !u || off_map(u);
                bool down = away || laid_up(u);
                if (!down)
                {
                    down_since.erase(hf->id);
                    continue;
                }
                auto it = down_since.find(hf->id);
                if (it == down_since.end() || it->second > now)
                {
                    down_since[hf->id] = now;
                    continue;
                }
                if (now - it->second < 3 * 1200)
                    continue;
                down_since.erase(hf->id);
                for (size_t j = 0; j < hf->entity_links.size(); j++)
                {
                    auto link = virtual_cast<df::histfig_entity_link_positionst>(hf->entity_links.at(j));
                    if (link && link->assignment_id == asn->id && link->entity_id == fe->id)
                    {
                        vector_erase_at(hf->entity_links, j);
                        // not freed: DFHack 53.14+ refuses to free pool-allocated game objects
                        break;
                    }
                }
                asn->histfig2 = asn->histfig;
                asn->histfig = -1;
                // the assignment leaves the filled-post lists of all its duties
                auto position = binsearch_in_vector(fe->positions.own, asn->position_id);
                FOR_ENUM_ITEMS(entity_position_responsibility, r)
                {
                    if (r < 0 || !position || !position->responsibilities[r])
                        continue;
                    auto & v = fe->assignments_by_type[r];
                    for (size_t k = 0; k < v.size(); k++)
                        if (v[k] == asn)
                        {
                            vector_erase_at(v, k);
                            break;
                        }
                }
                ai.debug(out, "[NOBLES] " + (u ? AI::describe_unit(u) : AI::describe_name(hf->name)) + (away ? " has been off the map for 3 days" : " has been laid up for 3 days") + ": the post of " + (position ? position->name[0] : std::string("?")) + " goes to someone fit");
                i--;
            }
        }
    }

    // No hammerer (owner's rule after Wetpage 165): df-ai used to appoint
    // one as soon as a jail existed, and DF then punishes small crimes such
    // as a mandate (production order) violation with hammer strikes - the
    // hammerer Sodel beat the scholar Cilob to death with an iron maul four
    // weeks after being appointed. Without a hammerer DF falls back to jail
    // and beatings by the guard. Any holder of an EXECUTIONS post is
    // released, unless they are in the middle of a punishment job.
    {
        auto fe = plotinfo->main.fortress_entity;
        auto & list = fe->assignments_by_type[entity_position_responsibility::EXECUTIONS];
        for (size_t i = 0; i < list.size(); i++)
        {
            auto asn = list[i];
            auto hf = asn ? df::historical_figure::find(asn->histfig) : nullptr;
            if (!hf)
                continue;
            auto u = df::unit::find(hf->unit_id);
            if (u && u->job.current_job && (u->job.current_job->job_type == job_type::ExecuteCriminal || u->job.current_job->job_type == job_type::BeatCriminal))
                continue; // let a punishment under way finish; next pass
            for (size_t j = 0; j < hf->entity_links.size(); j++)
            {
                auto link = virtual_cast<df::histfig_entity_link_positionst>(hf->entity_links.at(j));
                if (link && link->assignment_id == asn->id && link->entity_id == fe->id)
                {
                    vector_erase_at(hf->entity_links, j);
                    // not freed: DFHack 53.14+ refuses to free pool-allocated game objects
                    break;
                }
            }
            asn->histfig2 = asn->histfig;
            asn->histfig = -1;
            auto position = binsearch_in_vector(fe->positions.own, asn->position_id);
            FOR_ENUM_ITEMS(entity_position_responsibility, r)
            {
                if (r < 0 || !position || !position->responsibilities[r])
                    continue;
                auto & v = fe->assignments_by_type[r];
                for (size_t k = 0; k < v.size(); k++)
                    if (v[k] == asn)
                    {
                        vector_erase_at(v, k);
                        break;
                    }
            }
            ai.debug(out, "[NOBLES] " + (u ? AI::describe_unit(u) : std::string("?")) + " is no longer " + (position ? position->name[0] : std::string("hammerer")) + ": df-ai keeps no executioner (small crimes were punished by death)");
            i--;
        }
    }

#define WANT_POS(pos) \
    if (plotinfo->main.fortress_entity->assignments_by_type[entity_position_responsibility::pos].empty()) \
    { \
        events.queue_exclusive(std::make_unique<AssignNoblesExclusive>(ai, entity_position_responsibility::pos)); \
    }

    WANT_POS(MANAGE_PRODUCTION);
    WANT_POS(ACCOUNTING);
    if (ai.find_room(room_type::infirmary, [](room *r) -> bool { return r->status != room_status::plan; }))
    {
        WANT_POS(HEALTH_MANAGEMENT);
    }
    WANT_POS(TRADE);
    if (ai.find_room(room_type::jail, [](room *r) -> bool { return r->status == room_status::finished; }))
    {
        WANT_POS(LAW_ENFORCEMENT);
        // No WANT_POS(EXECUTIONS): see "No hammerer" below.
    }

    events.queue_exclusive(std::make_unique<FillSeatsExclusive>(ai));
}

void Population::check_noble_apartments(color_ostream & out)
{
    std::set<int32_t> noble_ids;

    for (auto asn : plotinfo->main.fortress_entity->positions.assignments)
    {
        df::entity_position *pos = binsearch_in_vector(plotinfo->main.fortress_entity->positions.own, asn->position_id);
        if (pos && (pos->required_office > 0 || pos->required_dining > 0 || pos->required_tomb > 0))
        {
            if (df::historical_figure *hf = df::historical_figure::find(asn->histfig))
            {
                noble_ids.insert(hf->unit_id);
            }
        }
    }

    ai.plan.attribute_noblerooms(out, noble_ids);
    ai.plan.attach_value_walls(out, noble_ids);
}
