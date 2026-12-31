#include "ai.h"
#include <sstream>
#include "population.h"
#include "room.h"

#include "modules/Units.h"
#include "plan.h"
#include "stocks.h"
#include "df/workshop_type.h"
#include "df/inorganic_raw.h"
#include "df/material_flags.h"
#include "modules/Materials.h"
#include "df/item.h"
#include "df/item_barrelst.h"
#include "df/item_toolst.h"
#include "df/tool_uses.h"
#include "df/tiletype.h"
#include "df/general_ref_type.h"
#include "df/buildings_other_id.h"
#include "df/items_other_id.h"
#include "df/furniture_type.h"
#include "modules/Maps.h"
#include "modules/Items.h"
#include "modules/Buildings.h"

#include "df/abstract_building_inn_tavernst.h"
#include "df/building_stockpilest.h"
#include "df/stockpile_settings.h"
#include "df/abstract_building_flags.h"
#include "df/abstract_building_type.h"
#include "df/abstract_building.h"
#include "modules/World.h"
#include "df/abstract_building_libraryst.h"
#include "df/abstract_building_templest.h"
#include "df/abstract_building_guildhallst.h"
#include "df/building_civzonest.h"
#include "df/agreement.h"
#include "df/agreement_details.h"
#include "df/agreement_details_data_citizenship.h"
#include "df/agreement_details_data_location.h"
#include "df/agreement_details_data_parley.h"
#include "df/agreement_details_data_residency.h"
#include "df/agreement_party.h"
#include "df/entity_site_ab_profilest.h"
#include "df/entity_site_link.h"
#include "df/building.h"
#include "df/gamest.h"
#include "df/historical_entity.h"
#include "df/historical_figure.h"
#include "df/history_event_agreement_formedst.h"
#include "df/occupation.h"
#include "df/job_skill.h"
#include "df/entity_position_responsibility.h"
#include "df/entity_position.h"
#include "df/entity_position_assignment.h"
#include "df/abstract_building_hospitalst.h"
#include "df/plotinfost.h"
#include "df/religious_practice_type.h"
#include "df/world.h"
#include "df/world_site.h"

REQUIRE_GLOBAL(cur_year);
REQUIRE_GLOBAL(cur_year_tick);
REQUIRE_GLOBAL(game);
REQUIRE_GLOBAL(hist_event_next_id);
REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

// with a population of 200:
const static int32_t wanted_tavern_keeper = 4;
const static int32_t wanted_tavern_keeper_min = 1;
const static int32_t wanted_tavern_performer = 8;
const static int32_t wanted_tavern_performer_min = 0;
const static int32_t wanted_library_scholar = 16;
const static int32_t wanted_library_scholar_min = 0;
const static int32_t wanted_library_scribe = 2;
const static int32_t wanted_library_scribe_min = 0;
const static int32_t wanted_temple_performer = 4;
const static int32_t wanted_temple_performer_min = 0;

class AssignOccupationExclusive : public ExclusiveCallback
{
    AI & ai;
    int32_t location_id;
    df::occupation_type occupation;

    static df::abstract_building *get_location(int32_t location_id)
    {
        auto site = plotinfo->main.fortress_site;
        if (!site)
            return nullptr;

        return binsearch_in_vector(site->buildings, location_id);
    }
    static std::string get_location_name(int32_t location_id)
    {
        auto location = get_location(location_id);
        if (!location)
            return "(unknown location)";

        auto name = location->getName();
        if (!name)
            return "(unnamed " + enum_item_key(location->getType()) + ")";

        return AI::describe_name(*name, true);
    }

public:
    AssignOccupationExclusive(AI & ai, int32_t location_id, df::occupation_type occupation) :
        ExclusiveCallback("assign new " + enum_item_key(occupation) + " at " + get_location_name(location_id)),
        ai(ai),
        location_id(location_id),
        occupation(occupation)
    {
    }

    // In DF 0.47 this went through the locations screen. In v50+ the
    // location's occupation slots are df::occupation objects (also listed in
    // world->occupations.all); filling one means setting its holder and
    // linking it from the unit.
    void Run(color_ostream & out)
    {
        auto location = get_location(location_id);
        if (!location)
        {
            ai.debug(out, "[ERROR] could not find location " + get_location_name(location_id));
            return;
        }

        df::occupation *slot = nullptr;
        for (auto occ : location->occupations)
        {
            if (occ && occ->type == occupation && occ->unit_id == -1 && occ->histfig_id == -1)
            {
                slot = occ;
                break;
            }
        }

        if (!slot)
        {
            // Locations df-ai creates itself (and quickfort's) start with no
            // occupation slots at all; DF's own location screen adds them.
            // Add one the same way: a df::occupation owned by the fort group.
            int32_t next_id = 0;
            for (auto o : world->occupations.all)
            {
                next_id = std::max(next_id, o->id + 1);
            }
            slot = df::allocate<df::occupation>();
            slot->id = next_id;
            slot->type = occupation;
            slot->histfig_id = -1;
            slot->unit_id = -1;
            slot->location_id = location->id;
            slot->site_id = location->site_id;
            slot->group_id = plotinfo->group_id;
            world->occupations.all.push_back(slot);
            world->occupations.order_load.push_back(slot);
            location->occupations.push_back(slot);
            ai.debug(out, "[Population] created " + enum_item_key(occupation) + " slot at " + get_location_name(location_id));
        }

        df::unit *chosen = nullptr;
        int32_t best = std::numeric_limits<int32_t>::max();
        if (occupation == occupation_type::DOCTOR)
        {
            // The chief medical dwarf is the natural doctor; otherwise take
            // the best diagnostician who isn't already busy elsewhere.
            for (auto u : world->units.active)
            {
                if (!u || !Units::isCitizen(u) || !Units::isAlive(u) || !Units::isSane(u) || !u->occupations.empty())
                {
                    continue;
                }
                std::vector<Units::NoblePosition> positions;
                Units::getNoblePositions(&positions, u);
                for (auto & np : positions)
                {
                    if (np.position && np.position->responsibilities[entity_position_responsibility::HEALTH_MANAGEMENT])
                    {
                        chosen = u;
                    }
                }
                if (chosen)
                {
                    break;
                }
            }
            if (!chosen)
            {
                int32_t best_skill = -1;
                for (auto u : world->units.active)
                {
                    if (!u || !Units::isCitizen(u) || !Units::isAdult(u) || !Units::isAlive(u) || !Units::isSane(u) ||
                        u->military.squad_id != -1 || u->mood != mood_type::None || !u->occupations.empty())
                    {
                        continue;
                    }
                    int32_t skill = Units::getEffectiveSkill(u, job_skill::DIAGNOSE);
                    if (skill > best_skill)
                    {
                        best_skill = skill;
                        chosen = u;
                    }
                }
            }
        }
        // civilians first; with none free (a full militia puts nearly the
        // whole fort in squads: 3,351 "could not find unit for occupation
        // DOCTOR" at Polishring), soldiers too
        // (soldiers only for a doctor's post: taverns and libraries wait)
        for (int pass = 0; pass < (occupation == occupation_type::DOCTOR ? 2 : 1) && !chosen; pass++)
        for (auto u : world->units.active)
        {
            if (chosen && occupation == occupation_type::DOCTOR)
            {
                break;
            }
            if (!u || !Units::isCitizen(u) || !Units::isAdult(u) || !Units::isAlive(u) || !Units::isSane(u))
            {
                continue;
            }

            if ((pass == 0 && u->military.squad_id != -1) || u->mood != mood_type::None)
            {
                continue;
            }

            if (!df::historical_figure::find(u->hist_figure_id))
            {
                continue;
            }

            std::vector<Units::NoblePosition> positions;
            Units::getNoblePositions(&positions, u);
            if (!positions.empty())
            {
                continue;
            }

            if (!u->occupations.empty())
            {
                continue;
            }

            bool has_occupation = false;
            for (auto o : world->occupations.all)
            {
                if (o->unit_id == u->id)
                {
                    has_occupation = true;
                    break;
                }
            }

            if (has_occupation)
            {
                continue;
            }

            int32_t score = ai.pop.unit_totalxp(u);
            if (!chosen || score < best)
            {
                chosen = u;
                best = score;
            }
        }

        if (!chosen)
        {
            ai.debug(out, "[ERROR] could not find unit for occupation " + enum_item_key(occupation) + " at " + get_location_name(location_id));
            return;
        }

        ai.debug(out, "[Population] assigning occupation " + enum_item_key(occupation) + " at " + get_location_name(location_id) + " to " + AI::describe_unit(chosen));

        slot->unit_id = chosen->id;
        slot->histfig_id = chosen->hist_figure_id;
        chosen->occupations.push_back(slot);
    }
};

class CheckPetitionsExclusive : public ExclusiveCallback
{
    AI & ai;

public:
    CheckPetitionsExclusive(AI & ai) :
        ExclusiveCallback("check petitions"),
        ai(ai)
    {
    }

    // In DF 0.47 the AI answered petitions through the petitions screen,
    // which no longer exists. In v50+ we apply the result directly:
    //
    // - Citizenship: the applicant unit is converted with DFHack's makeown
    //   script (the same conversion DFHack uses for "make this unit a
    //   citizen"), then the agreement is marked approved and concluded.
    // - Location (temple/guildhall): accepting is a promise. The agreement
    //   is marked approved, recorded as formed, and moved from
    //   plotinfo->petitions to plotinfo->continuing_agreement_id; the AI
    //   then plans the location as it did in 0.47.
    // - Rejection: the agreement keeps/gets flags.petition_not_accepted
    //   (bay12 NOT_APPROVED) and leaves plotinfo->petitions.
    //
    // Residency and parley petitions are left for the player: DF's own
    // changes to an accepted resident (and to invaders waiting for a parley)
    // are not documented well enough to reproduce safely.
    void Run(color_ostream & out)
    {
        // Agreements we have either reported as unsupported or failed to
        // answer: never retry them.
        static std::set<int32_t> given_up;

        // The petitions screen caches its own list of agreement ids; don't
        // change petitions underneath it while the player has it open.
        if (game->main_interface.petitions.open)
        {
            return;
        }

        std::vector<int32_t> pending(plotinfo->petitions.begin(), plotinfo->petitions.end());
        for (auto agreement_id : pending)
        {
            if (given_up.count(agreement_id))
            {
                continue;
            }

            auto petition = df::agreement::find(agreement_id);
            if (!petition || petition->details.empty())
            {
                continue;
            }

            auto details = petition->details.at(0);
            std::string what;
            bool done = false;

            switch (details->type)
            {
                case agreement_details_type::Residency:
                {
                    // DF's own residency conversion isn't documented well
                    // enough to copy, so a dwarf who asks to stay (the public
                    // tavern's bards and dancers) is welcomed as a citizen
                    // instead, the same conversion as a citizenship petition.
                    // Other races are left for the player.
                    auto ru = applicant_unit(petition, details->data.Residency->applicant);
                    what = "residency petition from " + describe_party(petition, details->data.Residency->applicant);
                    if (!ru || ru->race != plotinfo->race_id)
                    {
                        ai.debug(out, "[Population] leaving " + what + " for the player (not a dwarf)");
                        given_up.insert(agreement_id);
                        continue;
                    }
                    done = accept_as_citizen(out, petition, details->data.Residency->applicant, what + " (welcomed as a citizen)");
                    break;
                }
                case agreement_details_type::Parley:
                    ai.debug(out, "[v50] [Population] answering parley petitions is not supported yet; would reject petition for a parley from " + describe_party(petition, details->data.Parley->asker) + ".");
                    given_up.insert(agreement_id);
                    continue;
                case agreement_details_type::Citizenship:
                    what = "citizenship petition from " + describe_party(petition, details->data.Citizenship->applicant);
                    done = accept_citizenship(out, petition, details->data.Citizenship, what);
                    break;
                case agreement_details_type::Location:
                {
                    auto loc = details->data.Location;
                    what = "petition to construct a " + toLower_cp437(enum_item_key(loc->type)) + " from " + describe_party(petition, loc->applicant);
                    done = answer_location(out, petition, loc, what);
                    break;
                }
                default:
                    what = "petition of type " + enum_item_key(details->type);
                    ai.debug(out, "[Population] rejecting " + what);
                    reject(petition);
                    done = true;
                    break;
            }

            if (!done || std::find(plotinfo->petitions.begin(), plotinfo->petitions.end(), agreement_id) != plotinfo->petitions.end())
            {
                ai.debug(out, "[ERROR] [Population] failed to answer " + what + "; leaving it for the player.");
                given_up.insert(agreement_id);
            }
        }
    }

private:
    static std::string describe_party(df::agreement *petition, int32_t party_id)
    {
        auto party = find_party(petition, party_id);
        if (!party)
            return "(unknown)";

        if (!party->entity_ids.empty())
        {
            auto ent = df::historical_entity::find(party->entity_ids.at(0));
            auto name = ent ? &ent->name : nullptr;
            return name ? AI::describe_name(*name, true) + ", " + enum_item_key(ent->type) : "(unknown)";
        }

        if (!party->histfig_ids.empty())
        {
            auto fig = df::historical_figure::find(party->histfig_ids.at(0));
            if (auto u = fig ? df::unit::find(fig->unit_id) : nullptr)
            {
                return AI::describe_unit(u);
            }
            auto name = fig ? &fig->name : nullptr;
            return name ? AI::describe_name(*name, false) : "(unknown)";
        }

        return "(unknown)";
    }

    static df::agreement_party *find_party(df::agreement *petition, int32_t party_id)
    {
        auto party = binsearch_in_vector(petition->parties, &df::agreement_party::id, party_id);
        if (!party)
        {
            party = vector_get(petition->parties, size_t(party_id));
        }
        return party;
    }

    static void remove_petition(df::agreement *petition)
    {
        auto & p = plotinfo->petitions;
        p.erase(std::remove(p.begin(), p.end(), petition->id), p.end());
    }

    static void reject(df::agreement *petition)
    {
        petition->flags.bits.petition_not_accepted = 1;
        remove_petition(petition);
    }

    // Records the approval the way DF does for agreements it forms
    // (list-waves.lua finds accepted petitions through these events).
    static void approve(df::agreement *petition)
    {
        petition->flags.bits.petition_not_accepted = 0;
        remove_petition(petition);

        auto event = df::allocate<df::history_event_agreement_formedst>();
        event->year = *cur_year;
        event->seconds = *cur_year_tick;
        event->id = (*hist_event_next_id)++;
        event->agreement_id = petition->id;
        world->history.events.push_back(event);
    }

    bool accept_citizenship(color_ostream & out, df::agreement *petition, df::agreement_details_data_citizenship *data, const std::string & what)
    {
        return accept_as_citizen(out, petition, data->applicant, what);
    }

    df::unit *applicant_unit(df::agreement *petition, int32_t applicant)
    {
        if (auto party = find_party(petition, applicant))
        {
            for (auto hfid : party->histfig_ids)
            {
                auto fig = df::historical_figure::find(hfid);
                if (auto u = fig ? df::unit::find(fig->unit_id) : nullptr)
                    return u;
            }
        }
        return nullptr;
    }

    bool accept_as_citizen(color_ostream & out, df::agreement *petition, int32_t applicant, const std::string & what)
    {
        df::unit *u = nullptr;
        if (auto party = find_party(petition, applicant))
        {
            for (auto hfid : party->histfig_ids)
            {
                auto fig = df::historical_figure::find(hfid);
                if (fig && (u = df::unit::find(fig->unit_id)))
                {
                    break;
                }
            }
        }

        if (!u || !Units::isActive(u) || Units::isDead(u))
        {
            ai.debug(out, "[Population] cannot accept " + what + ": applicant is not on the map");
            return false;
        }

        ai.debug(out, "[Population] accepting " + what);

        if (!Units::isCitizen(u, true))
        {
            // makeown.lua is a module; make_own(unit) is the same conversion
            // its command form applies to the selected unit.
            Core::getInstance().runCommand(out, stl_sprintf(":lua dfhack.reqscript('makeown').make_own(df.unit.find(%d))", u->id));
        }

        if (!Units::isCitizen(u, true))
        {
            ai.debug(out, "[ERROR] [Population] makeown did not make " + AI::describe_unit(u) + " a citizen");
            return false;
        }

        approve(petition);
        petition->flags.bits.convicted_accepted = 1;
        return true;
    }

    // The site's existing guildhall for the petition's profession, or temple
    // for its deity/religion; the highest tier one if there are several.
    static df::abstract_building *existing_location(df::agreement_details_data_location *loc)
    {
        auto site = df::world_site::find(World::GetCurrentSiteId());
        if (!site)
            return nullptr;
        df::abstract_building *best = nullptr;
        int32_t best_tier = -1;
        for (auto b : site->buildings)
        {
            bool match = false;
            if (loc->type == abstract_building_type::GUILDHALL)
            {
                auto hall = virtual_cast<df::abstract_building_guildhallst>(b);
                match = hall && hall->contents.profession == loc->profession;
            }
            else if (loc->type == abstract_building_type::TEMPLE)
            {
                auto temple = virtual_cast<df::abstract_building_templest>(b);
                match = temple && temple->deity_type == loc->deity_type && temple->deity_data.practice_id == loc->deity_data.practice_id;
            }
            if (!match)
                continue;
            auto contents = b->getContents();
            int32_t tier = contents ? contents->location_tier : 0;
            if (tier > best_tier)
            {
                best = b;
                best_tier = tier;
            }
        }
        return best;
    }

    // Ties the petitioning guild to the guildhall that already stands for
    // its profession, the way worldgen guilds are tied to their halls: an
    // ab_profile entry (residence + headquarters) on the guild's site link.
    // df-ai's Plan::create_location makes halls without that tie, so DF
    // never counts the hall as the guild's: the guild kept asking for a
    // tier-1 hall with a tier-1 hall standing. Tied, DF sees it (run 181:
    // guild 106 asked for tier 2 from the tick it was tied); the petition
    // RATE is DF's own and did not change (~9 per 100000 ticks either way).
    // Returns true when a tie was added.
    bool link_guild_to_hall(color_ostream & out, df::agreement *petition, df::agreement_details_data_location *loc, df::abstract_building *hall)
    {
        if (loc->type != abstract_building_type::GUILDHALL || !hall)
            return false;
        df::agreement_party *party = nullptr;
        for (auto p : petition->parties)
        {
            if (p && p->id == loc->applicant)
            {
                party = p;
                break;
            }
        }
        if (!party)
            return false;
        int32_t site_id = World::GetCurrentSiteId();
        bool added = false;
        for (auto eid : party->entity_ids)
        {
            auto ent = df::historical_entity::find(eid);
            if (!ent || ent->type != historical_entity_type::Guild)
                continue;
            for (auto link : ent->site_links)
            {
                if (!link || link->target != site_id)
                    continue;
                bool has = false;
                for (auto ab : link->ab_profile)
                {
                    if (ab && ab->id == hall->id)
                        has = true;
                }
                if (has)
                    continue;
                auto ab = df::allocate<df::entity_site_ab_profilest>();
                ab->id = hall->id;
                ab->purpose_flag.bits.residence = 1;
                ab->purpose_flag.bits.headquarters = 1;
                link->ab_profile.push_back(ab);
                added = true;
                ai.debug(out, stl_sprintf("[Population] tied guild #%d to its guildhall #%d (headquarters)", ent->id, hall->id));
            }
        }
        return added;
    }

    // True when the petitioning religion has a site link to our site whose
    // ab_profile names this temple (how DF ties a religion to its temple).
    static bool religion_tied(df::agreement *petition, df::agreement_details_data_location *loc, df::abstract_building *temple)
    {
        if (!temple)
            return false;
        int32_t site_id = World::GetCurrentSiteId();
        for (auto p : petition->parties)
        {
            if (!p || p->id != loc->applicant)
                continue;
            for (auto eid : p->entity_ids)
            {
                auto ent = df::historical_entity::find(eid);
                if (!ent)
                    continue;
                for (auto link : ent->site_links)
                {
                    if (!link || link->target != site_id)
                        continue;
                    for (auto ab : link->ab_profile)
                    {
                        if (ab && ab->id == temple->id)
                            return true;
                    }
                }
            }
        }
        return false;
    }

    bool answer_location(color_ostream & out, df::agreement *petition, df::agreement_details_data_location *loc, const std::string & what)
    {
        auto & difficulty = plotinfo->main.custom_difficulty;
        int32_t data1 = -1;
        int32_t data2 = -1;
        int32_t required_value;
        location_type::type type;
        switch (loc->type)
        {
            case abstract_building_type::TEMPLE:
                required_value = loc->tier >= 2 ? difficulty.temple_complex_value : difficulty.temple_value;
                type = location_type::temple;
                data1 = int32_t(loc->deity_type);
                data2 = loc->deity_type == religious_practice_type::RELIGION_ENID ? loc->deity_data.Religion : loc->deity_data.Deity;
                break;
            case abstract_building_type::GUILDHALL:
                required_value = loc->tier >= 2 ? difficulty.grand_guildhall_value : difficulty.guildhall_value;
                type = location_type::guildhall;
                data1 = int32_t(loc->profession);
                break;
            default:
                ai.debug(out, "[Population] rejecting " + what + ": don't know how to construct this location for a petition");
                reject(petition);
                return true;
        }

        // The hall or temple asked for may already stand: DF drops an
        // agreement that is not met within a year, and the guild or
        // religion then petitions again for as long as it has no open
        // agreement, even after the hall reaches the tier it wants.
        // Rejecting those ("no remaining space") kept 3 guilds and 2
        // religions petitioning ~6 times a game month for 80 years at
        // Chantedink. Accepting one against an existing location that meets
        // the tier is fulfilled by DF at once (agreement 16570: left
        // continuing_agreement_id with convicted_accepted ~1850 ticks after
        // a hand accept); one that is still under value gets its df-ai room
        // a value goal, and is accepted only if df-ai can raise it.
        if (auto existing = existing_location(loc))
        {
            auto contents = existing->getContents();
            int32_t tier = contents ? contents->location_tier : 0;
            link_guild_to_hall(out, petition, loc, existing);
            // A temple counts for a religion only when the religion is tied
            // to it (worldgen religions: a site link with an ab_profile
            // {TEMPLE, place_of_worship}). df-ai's temples carry no tie and
            // the petitioning religions had no link to our site at all, so
            // DF never fulfilled an accepted tier-1 agreement against a
            // tier-1 temple: Chantedink agreements 17840/17843 (270-02/03,
            // temples #0/#6 at tier 1) stayed unmet and were abandoned a
            // year later, 37 AbandonedTemplePetition thoughts in 271-272.
            // Rejecting is the quiet answer (0 Rejected*Petition thoughts
            // over years of guild rejections); DF just asks again later.
            if (loc->type == abstract_building_type::TEMPLE && !religion_tied(petition, loc, existing))
            {
                ai.debug(out, stl_sprintf("[Population] rejecting %s: temple #%d stands at tier %d but is not tied to this religion, so DF would leave the agreement unmet and abandon it with an unhappy thought", what.c_str(), existing->id, tier));
                reject(petition);
                return true;
            }
            if (tier >= loc->tier)
            {
                ai.debug(out, stl_sprintf("[Population] accepting %s: location #%d already stands at tier %d", what.c_str(), existing->id, tier));
                approve(petition);
                insert_into_vector(plotinfo->continuing_agreement_id, petition->id);
                return true;
            }
            int32_t loc_id = existing->id;
            room *own = ai.find_room(room_type::location, [loc_id](room *r) -> bool
            {
                if (r->status != room_status::finished || r->zone_id == -1)
                    return false;
                auto zone = virtual_cast<df::building_civzonest>(df::building::find(r->zone_id));
                return zone && zone->location_id == loc_id;
            });
            // df-ai raises a room's value only by smoothing and engraving
            // (monitor_room_value: statues etc. are a TODO). That reaches
            // tier 1 (2000; all 7 Chantedink halls/temples got 2570-7056 from
            // engraving alone) but never tier 2 (10000). Once a guild is
            // tied to its hall, DF has it petition for the grand hall
            // (run 181: FARMER asked tier 2 from the tick it was tied); an
            // accepted agreement left unmet for a year is abandoned with an
            // unhappy thought for the guild, worse than the flag-only
            // reject (0 rejection thoughts seen). Reject what we can't build,
            // and never fall through to planning a second hall for it.
            if (loc->tier >= 2)
            {
                ai.debug(out, stl_sprintf("[Population] rejecting %s: location #%d stands at tier %d and df-ai cannot raise a room to tier %d", what.c_str(), loc_id, tier, int32_t(loc->tier)));
                reject(petition);
                return true;
            }
            if (own)
            {
                ai.debug(out, stl_sprintf("[Population] accepting %s: location #%d stands at tier %d; raising it to value %d", what.c_str(), loc_id, tier, required_value));
                approve(petition);
                insert_into_vector(plotinfo->continuing_agreement_id, petition->id);
                if (own->required_value < required_value)
                    own->required_value = required_value;
                ai.plan.add_task(task_type::monitor_room_value, own);
                return true;
            }
        }

        // A finished guildhall room no guild was given yet is free space too:
        // the plan digs and furnishes it with its level, and its zone waits
        // for a profession (try_construct_activityzone: "no profession
        // assigned"). Looking only at planned rooms answered "no remaining
        // space" while two such 11x11 halls stood finished and empty at
        // Faintbridges (rooms 506/650), and the asking guilds had to get new
        // halls dug elsewhere (FIX_PLAN 172/173). Use the idle hall first.
        if (type == location_type::guildhall)
        {
            room *idle_hall = ai.find_room(room_type::location, [](room *r) -> bool
            {
                return r->status == room_status::finished && r->location_type == location_type::guildhall && r->data1 == profession::NONE && r->zone_id == -1;
            });
            if (idle_hall)
            {
                ai.debug(out, "[Population] accepting " + what + ": giving it the finished, unassigned " + AI::describe_room(idle_hall));
                approve(petition);
                insert_into_vector(plotinfo->continuing_agreement_id, petition->id);
                idle_hall->data1 = data1;
                idle_hall->data2 = data2;
                idle_hall->required_value = required_value;
                // the room's waiting construct_activityzone task now passes
                // (add_task skips a duplicate)
                ai.plan.add_task(task_type::construct_activityzone, idle_hall);
                return true;
            }
        }

        auto found_room = ai.find_room(room_type::location, [type](room *r) -> bool { return r->status == room_status::plan && !r->queue_dig && r->location_type == type; });
        if (!found_room)
        {
            ai.debug(out, "[Population] rejecting " + what + ": no remaining space for buildings of this type");
            reject(petition);
            return true;
        }

        ai.debug(out, "[Population] accepting " + what);

        approve(petition);
        insert_into_vector(plotinfo->continuing_agreement_id, petition->id);

        found_room->data1 = data1;
        found_room->data2 = data2;
        found_room->required_value = required_value;
        ai.plan.wantdig(out, found_room, -2);
        return true;
    }
};


// Empty barrels have nowhere to go: drinks are drunk straight from barrels in
// the tavern's booze stockpile, the emptied barrel stays put, and with the
// fort's only barrel stockpile full they pile up until the booze stockpile has
// no room left for drink (Showerwheels: 56 empty barrels on 5 tiles, 3 drinks).
// When 10+ empty barrels lie loose (not in a stockpile that wants them), give
// them a barrels-only stockpile near the still, where brewers need them anyway.
// Hospital supply shortfall across the fort's hospitals, for the stocks
// code: kind 0 = thread (in whole 15000-long threads), 1 = plaster powder
// (in bags, 150 a bag). The owner's hospital sat at thread 0 and plaster 0:
// the loom wove every thread and only one bag of plaster was ever kept.
int32_t dfai_hospital_short(int kind)
{
    auto site = plotinfo->main.fortress_site;
    if (!site)
        return 0;
    int32_t n = 0;
    for (auto ab : site->buildings)
    {
        auto loc = virtual_cast<df::abstract_building_hospitalst>(ab);
        if (!loc || loc->flags.is_set(abstract_building_flags::DOES_NOT_EXIST) || loc->contents.building_ids.empty())
            continue;
        auto & c = loc->contents;
        if (kind == 0 && c.desired_thread > c.count_thread)
            n += (c.desired_thread - c.count_thread + 14999) / 15000;
        else if (kind == 1 && c.desired_powder > c.count_powder)
            n += (c.desired_powder - c.count_powder + 149) / 150;
    }
    return n;
}

static bool barrel_ok_tile(df::coord t)
{
    auto tt = Maps::getTileType(t);
    auto des = Maps::getTileDesignation(t);
    auto occ = Maps::getTileOccupancy(t);
    if (!tt || !des || !occ || des->bits.outside || des->bits.flow_size || occ->bits.building != tile_building_occ::None)
        return false;
    return ENUM_ATTR(tiletype_shape, basic_shape, ENUM_ATTR(tiletype, shape, *tt)) == tiletype_shape_basic::Floor;
}

// Empty barrels left on a food stockpile that allows barrels (a tavern's
// booze pile: drinks are drunk straight from the barrel) count as stored
// there, so no hauler ever moves them and the pile fills with empties
// (Chantedink: 82 empty, 1 full on a 5-tile tavern booze pile, while 149
// furniture tiles that take barrels stood free). Fix: a furniture stockpile
// that takes barrels is linked to TAKE FROM such a pile. A furniture pile
// accepts only empty barrels (a full one counts as food), so it pulls the
// empties and leaves the drink; checked live (40 empty, 0 full hauled).
// Large pots do the same: once the empty barrels left Chantedink's tavern
// booze pile (run 157), 29 empty large pots took their place on its 5 tiles
// (run 158), so both kinds of drink container count, each against the
// furniture type a pile must take for it (BARREL / FOOD_STORAGE).
// Returns the empties that will now move, so the caller doesn't count them.
static int empty_food_container(df::item *item)
{
    auto & f = item->flags.bits;
    if (f.in_building || f.trader || f.forbid || f.in_job || f.removed || f.garbage_collect || f.construction || f.in_inventory || f.foreign)
        return -1;
    if (Items::getGeneralRef(item, general_ref_type::CONTAINS_ITEM))
        return -1; // holds something
    // a container claimed as some pile's next one moves by itself
    if (auto barrel = virtual_cast<df::item_barrelst>(item))
        return barrel->stockpile.id == -1 ? int(furniture_type::BARREL) : -1;
    if (auto tool = virtual_cast<df::item_toolst>(item))
    {
        if (tool->hasToolUse(tool_uses::FOOD_STORAGE))
            return tool->stockpile.id == -1 ? int(furniture_type::FOOD_STORAGE) : -1;
    }
    return -1;
}

static bool pile_takes(df::building_stockpilest *sp, int ft)
{
    return sp && ft >= 0 && sp->settings.flags.bits.furniture && size_t(ft) < sp->settings.furniture.type.size() && sp->settings.furniture.type[ft];
}

// unoccupied tiles of a stockpile (no item on them)
static int pile_free_tiles(df::building_stockpilest *sp)
{
    int space = 0;
    for (int16_t x = sp->x1; x <= sp->x2; x++)
        for (int16_t y = sp->y1; y <= sp->y2; y++)
        {
            auto occ = Maps::getTileOccupancy(df::coord(x, y, sp->z));
            if (occ && !occ->bits.item && Buildings::containsTile(sp, df::coord2d(x, y)))
                space++;
        }
    return space;
}

template<typename F>
static void each_food_container(F f)
{
    for (auto item : world->items.other[items_other_id::BARREL])
        f(item);
    for (auto item : world->items.other[items_other_id::TOOL])
        f(item);
}

static int link_barrel_clutter(AI & ai, color_ostream & out)
{
    // (food pile id, furniture type) -> unclaimed empty containers on it
    std::map<std::pair<int32_t, int>, int> clutter;
    each_food_container([&clutter](df::item *item)
    {
        int ft = empty_food_container(item);
        if (ft < 0)
            return;
        auto sp = virtual_cast<df::building_stockpilest>(Buildings::findAtTile(Items::getPosition(item)));
        if (!sp || !sp->settings.flags.bits.food || sp->storage.max_barrels <= 0)
            return;
        clutter[std::make_pair(sp->id, ft)]++;
    });

    int moving = 0;
    for (auto & c : clutter)
    {
        int ft = c.first.second;
        auto food = virtual_cast<df::building_stockpilest>(df::building::find(c.first.first));
        if (!food)
            continue;
        // A link only counts while its target still has room: run 159 found
        // the tavern pile linked to a storeroom with 5 free tiles that other
        // barrels were filling, so 29 empty pots sat there ~100000 ticks
        // (0 moved) while a second, empty storeroom had no link at all.
        bool linked = false;
        for (auto to : food->links.give_to_pile)
        {
            if (pile_takes(to, ft) && pile_free_tiles(to) >= 3)
                linked = true;
        }
        if (linked)
        {
            moving += c.second;
            continue;
        }
        if (c.second < 3)
            continue;

        // nearest furniture pile that takes barrels, takes from anywhere, and
        // has room for them
        df::building_stockpilest *best = nullptr;
        int32_t best_d = 0;
        for (auto bld : world->buildings.other[buildings_other_id::STOCKPILE])
        {
            auto sp = virtual_cast<df::building_stockpilest>(bld);
            if (!sp || sp == food || sp->stockpile_flag.bits.use_links_only || !pile_takes(sp, ft))
                continue;
            bool loop = false;
            for (auto from : food->links.take_from_pile)
            {
                if (from == sp)
                    loop = true; // DF refuses two piles feeding each other
            }
            for (auto to : food->links.give_to_pile)
            {
                if (to == sp)
                    loop = true; // already linked (and full, see above)
            }
            if (loop)
                continue;
            int space = pile_free_tiles(sp);
            if (space < std::min(c.second, 10))
                continue;
            int32_t d = std::abs(sp->centerx - food->centerx) + std::abs(sp->centery - food->centery) + 10 * std::abs(sp->z - food->z);
            if (!best || d < best_d)
            {
                best = sp;
                best_d = d;
            }
        }
        if (!best)
            continue;
        best->links.take_from_pile.push_back(food);
        food->links.give_to_pile.push_back(best);
        moving += c.second;
        ai.debug(out, stl_sprintf("[LOCATIONS] %d empty %s clutter food stockpile #%d at (%d, %d, %d): furniture stockpile #%d now takes them", c.second, ft == int(furniture_type::BARREL) ? "barrels" : "large pots", food->id, food->centerx, food->centery, food->z, best->id));
    }
    return moving;
}

static void barrel_overflow(AI & ai, color_ostream & out)
{
    static int32_t last = -1;
    if (last != -1 && *cur_year_tick >= last && *cur_year_tick - last < 1200)
        return; // daily
    last = *cur_year_tick;

    // On again (run 155). Run 145 saw a link move nothing, but its target
    // had 1 free tile; run 154 judged a link to a fresh 45-tile barrels-only
    // storeroom after only 15500 ticks (0 hauls). Over ~100000 ticks that
    // same link moved the tavern pile 32 -> 19 empties and the storeroom
    // 0 -> 17: DF hauls them slowly (about one per 6000-8000 ticks), and
    // only while the target has room, which link_barrel_clutter checks.
    static const bool link_clutter = true;
    int loose = link_clutter ? -link_barrel_clutter(ai, out) : 0;
    each_food_container([&loose](df::item *item)
    {
        int ft = empty_food_container(item);
        if (ft < 0)
            return;
        auto sp = virtual_cast<df::building_stockpilest>(Buildings::findAtTile(Items::getPosition(item)));
        if (pile_takes(sp, ft))
            return; // already stored where it belongs
        loose++;
    });
    if (loose < 10)
        return;

    // free space in existing barrel stockpiles?
    int space = 0;
    for (auto bld : world->buildings.other[buildings_other_id::STOCKPILE])
    {
        auto sp = virtual_cast<df::building_stockpilest>(bld);
        if (!pile_takes(sp, int(furniture_type::BARREL)) && !pile_takes(sp, int(furniture_type::FOOD_STORAGE)))
            continue;
        space += pile_free_tiles(sp);
    }
    if (space >= loose)
        return;

    // the fort's own plan has more furniture stockpile levels waiting: dig the
    // next one (tidy rooms next to the first, not loose piles by the still)
    room *next = nullptr;
    bool busy = false; // one furniture stockpile at a time
    ai.find_room(room_type::stockpile, [&busy](room *r) -> bool
    {
        if (r->stockpile_type == stockpile_type::furniture && (r->queue_dig || r->status == room_status::dig || r->status == room_status::dug))
            busy = true;
        return busy;
    });
    if (busy)
        return;
    ai.find_room(room_type::stockpile, [&next](room *r) -> bool
    {
        if (r->stockpile_type == stockpile_type::furniture && r->status == room_status::plan && !r->queue_dig
                && (!next || r->level < next->level))
            next = r;
        return false;
    });
    if (!next)
    {
        // Owner (RALPH Q15): "make a stockpile for empty barrels and it will
        // take care of itself". With the plan's furniture storerooms all dug
        // and full, ask dfai-build (the supervisor's room builder) for a
        // barrels-only storeroom; `ensure` orders one only when none is on
        // order or being built and fewer than 4 stand, so a daily call is
        // safe. Forts without the supervisor scripts just log as before.
        std::ostringstream discard;
        color_ostream_wrapper discard_wrapper(discard);
        bool asked = Core::getInstance().runCommand(discard_wrapper, "dfai-build ensure barrels") == CR_OK;
        discard_wrapper.flush();
        std::string reply = discard.str();
        while (!reply.empty() && (reply.back() == '\n' || reply.back() == '\r'))
            reply.pop_back();
        static std::string last_reply;
        if (!asked)
            ai.debug(out, stl_sprintf("[LOCATIONS] %d empty barrels lying loose and no furniture stockpile left to dig", loose));
        else if (reply != last_reply)
            ai.debug(out, stl_sprintf("[LOCATIONS] %d empty barrels lying loose and no furniture stockpile left to dig: ", loose) + reply);
        last_reply = reply;
        return;
    }
    ai.debug(out, stl_sprintf("[LOCATIONS] %d empty barrels had nowhere to go: digging the next furniture stockpile", loose));
    ai.plan.wantdig(out, next);
}


// Fish and meat rot in a fishery or butcher's shop unless the tile above the
// workshop's center is open to the sky (user tip). For any such workshop
// whose center-above tile is the natural surface: channel it open, then cover
// the hole with floor bars so nothing climbs in.
static void vent_workshops(AI & ai, color_ostream & out)
{
    static int32_t last = -1;
    if (last != -1 && *cur_year_tick >= last && *cur_year_tick - last < 1200)
        return; // daily
    last = *cur_year_tick;
    // workshops already told "no free metal bar": the wait is logged once,
    // not every game day (919 identical daily lines in one wait, run 12)
    static std::set<int32_t> told_no_bar;

    ai.find_room(room_type::workshop, [&ai, &out](room *r) -> bool
    {
        if (r->status != room_status::finished || (r->workshop_type != workshop_type::Fishery && r->workshop_type != workshop_type::Butchers))
            return false;
        df::coord c((r->min.x + r->max.x) / 2, (r->min.y + r->max.y) / 2, r->max.z + 1);
        // only over a workshop that really stands there (a reload can leave the
        // plan ahead of the map: channelling over rock makes a ramp, not a vent)
        auto ws = df::building::find(r->bld_id);
        if (!ws || ws->z != r->max.z || ws->centerx != c.x || ws->centery != c.y || ws->getBuildStage() < ws->getMaxBuildStage())
            return false;
        auto tt = Maps::getTileType(c);
        auto des = Maps::getTileDesignation(c);
        auto occ = Maps::getTileOccupancy(c);
        if (!tt || !des || !occ || !des->bits.outside)
            return false; // not under the sky: needs a move, not a vent
        auto shape = ENUM_ATTR(tiletype, shape, *tt);
        if (occ->bits.building != tile_building_occ::None)
            return false; // bars (or something) already there
        if (shape == tiletype_shape::FLOOR || shape == tiletype_shape::RAMP)
        {
            if (des->bits.dig != tile_dig_designation::Channel)
            {
                AI::dig_tile(c, tile_dig_designation::Channel);
                ai.debug(out, "[VENT] channel the roof over " + AI::describe_room(r));
            }
            return false;
        }
        if (shape != tiletype_shape::EMPTY && shape != tiletype_shape::RAMP_TOP)
            return false;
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
            if (told_no_bar.insert(r->bld_id).second)
                ai.debug(out, "[VENT] no free metal bar for the floor bars over " + AI::describe_room(r) + " (waiting for one)");
            return false;
        }
        told_no_bar.erase(r->bld_id);
        auto bld = Buildings::allocInstance(c, building_type::BarsFloor);
        if (!bld)
            return false;
        Buildings::setSize(bld, df::coord(1, 1, 1));
        std::vector<df::item *> items{bar};
        Buildings::constructWithItems(bld, items);
        ai.debug(out, "[VENT] floor bars over the vent of " + AI::describe_room(r));
        return false;
    });
}

void Population::update_locations(color_ostream & out)
{
    vent_workshops(ai, out);
    barrel_overflow(ai, out);

    // Tavern booze stockpiles hold drinks only (user request). The template
    // left prepared meals on, and 5 tiles of meals kept every barrel out, so
    // the tavern keeper walked to the main stores for each mug.
    ai.find_room(room_type::stockpile, [&](room *r) -> bool
    {
        if (r->comment.find("booze stockpile") == std::string::npos)
            return false;
        if (auto sp = virtual_cast<df::building_stockpilest>(r->dfbuilding()))
        {
            if (sp->settings.food.prepared_meals || sp->storage.max_barrels < 5)
            {
                sp->settings.food.prepared_meals = false;
                if (sp->storage.max_barrels < 5)
                    sp->storage.max_barrels = 5;
                ai.debug(out, stl_sprintf("[LOCATIONS] tavern stockpile %d set to drinks only", sp->id));
            }
        }
        return false;
    });

    // One public tavern: the site's biggest tavern lets visitors in (bards,
    // mercenaries, monster hunters and the odd animal person make the fort
    // livelier, and some ask to stay), every other location stays closed so
    // visitors have one place to go instead of wandering the whole fort.
    // Biggest = most zone tiles (the owner's grand tavern once it stands;
    // ties: the oldest, the well's tavern in a young fort). Only DRY tiles
    // count (water or magma under 4/7): a flooded tavern is lost (owner, RALPH
    // Q5: "let df-ai build a new tavern elsewhere"). Chantedink 190's tavern
    // stood at 7/7 for years and still counted, so nothing replaced it, and a
    // flooded biggest tavern would stay the public one with nobody able to
    // walk in. With no dry tavern of 300+ tiles the grand tavern is ordered
    // (dfai-build's `ensure` does not count a flooded one as built).
    if (auto site = df::world_site::find(World::GetCurrentSiteId()))
    {
        df::abstract_building *pub = nullptr;
        int32_t pub_tiles = -1;
        df::abstract_building *cur = nullptr;
        int32_t cur_tiles = 0;
        int32_t biggest_tavern = 0;
        for (auto loc : site->buildings)
        {
            if (!loc || loc->getType() != abstract_building_type::INN_TAVERN || loc->flags.is_set(abstract_building_flags::DOES_NOT_EXIST))
                continue;
            int32_t tiles = 0, wet = 0;
            if (auto c = loc->getContents())
                for (auto id : c->building_ids)
                    if (auto z = virtual_cast<df::building_civzonest>(df::building::find(id)))
                        if (z->type == civzone_type::MeetingHall && z->room.extents)
                            for (int32_t i = 0; i < z->room.width * z->room.height; i++)
                                if (z->room.extents[i])
                                {
                                    auto td = Maps::getTileDesignation(df::coord(z->room.x + i % z->room.width, z->room.y + i / z->room.width, z->z));
                                    if (!td || td->bits.flow_size < 4)
                                        tiles++;
                                    else
                                        wet++;
                                }
            biggest_tavern = std::max(biggest_tavern, tiles);
            // wholly flooded: nobody can walk in, so it is never the public one
            if (tiles == 0 && wet > 0)
                continue;
            if (loc->flags.is_set(abstract_building_flags::VISITORS_ALLOWED) && tiles > cur_tiles)
            {
                cur = loc;
                cur_tiles = tiles;
            }
            if (tiles > pub_tiles || (tiles == pub_tiles && loc->id < pub->id))
            {
                pub = loc;
                pub_tiles = tiles;
            }
        }
        // the open tavern stays open unless another has 10%+ more dry floor:
        // water rising and falling around 4/7 in a tavern would otherwise
        // swap the public tavern back and forth (and the rented rooms'
        // attach target with it)
        if (cur && pub && cur != pub && int64_t(cur_tiles) * 10 >= int64_t(pub_tiles) * 9)
            pub = cur;
        // Owner's tavern (Salvesneaked, region18): one big open room (28x16:
        // a dance floor, no tables), instruments along a wall, a chest of
        // goblets, booze and meal piles in the corners, and a wing of 14
        // rented rooms zoned into the tavern. dfai-build digs and furnishes
        // both; `ensure` orders one only when none stands or is on order.
        static int32_t grand_last = -1;
        if (int32_t(citizen.size()) >= 30 && (grand_last == -1 || *cur_year_tick < grand_last || *cur_year_tick - grand_last >= 1200))
        {
            grand_last = *cur_year_tick;
            const char *want = biggest_tavern < 300 ? "dfai-build ensure grand_tavern" : "dfai-build ensure rented_rooms";
            std::ostringstream reply;
            color_ostream_wrapper reply_wrapper(reply);
            Core::getInstance().runCommand(reply_wrapper, want);
            reply_wrapper.flush();
            std::string r = reply.str();
            while (!r.empty() && (r.back() == '\n' || r.back() == '\r'))
                r.pop_back();
            static std::string last_reply;
            if (r != last_reply && r.find("ordered") != std::string::npos)
                ai.debug(out, "[LOCATIONS] owner's tavern: " + r);
            last_reply = r;
        }
        for (auto loc : site->buildings)
        {
            if (!loc)
                continue;
            auto t = loc->getType();
            if (t != abstract_building_type::INN_TAVERN && t != abstract_building_type::TEMPLE && t != abstract_building_type::LIBRARY &&
                t != abstract_building_type::GUILDHALL && t != abstract_building_type::HOSPITAL)
                continue;
            bool want = loc == pub;
            if (loc->flags.is_set(abstract_building_flags::VISITORS_ALLOWED) != want)
            {
                loc->flags.set(abstract_building_flags::VISITORS_ALLOWED, want);
                if (want)
                    ai.debug(out, "[LOCATIONS] opened " + AI::describe_name(*loc->getName(), true) + " to visitors (the one public tavern)");
            }
        }
    }

    if (!plotinfo->petitions.empty())
    {
        events.queue_exclusive(std::make_unique<CheckPetitionsExclusive>(ai));
    }

#define INIT_NEED(name) int32_t need_##name = std::max(wanted_##name * int32_t(citizen.size()) / 200, wanted_##name##_min)
    INIT_NEED(tavern_keeper);
    INIT_NEED(tavern_performer);
    INIT_NEED(library_scholar);
    INIT_NEED(library_scribe);
    INIT_NEED(temple_performer);
#undef INIT_NEED

    // Owner rule (RALPH Q13): no tavern keepers. Chantedink lost 11 dwarves in
    // 233 and 22 in 234 to drunk brawls in its taverns and meeting halls
    // (two in three citizens drunk, nearly all trained soldiers). Take every
    // keeper at this site off duty, in every tavern (helper scripts' and
    // hand-made ones too), and fill no slot. Re-checked each pass so a keeper
    // assigned by hand or by an older save comes off again.
    if (!config.tavern_keepers)
    {
        need_tavern_keeper = 0;
        int32_t vacated = 0;
        for (auto occ : world->occupations.all)
        {
            if (!occ || occ->type != occupation_type::TAVERN_KEEPER || occ->site_id != plotinfo->site_id || occ->unit_id == -1)
                continue;
            if (auto u = df::unit::find(occ->unit_id))
            {
                auto it = std::find(u->occupations.begin(), u->occupations.end(), occ);
                if (it != u->occupations.end())
                    u->occupations.erase(it);
            }
            occ->unit_id = -1;
            occ->histfig_id = -1;
            vacated++;
        }
        if (vacated)
            ai.debug(out, "[LOCATIONS] took " + stl_sprintf("%d", vacated) + " tavern keeper(s) off duty (no tavern keepers: drunk brawls)");
    }

    // The broker, bookkeeper and manager hold no location post (scholar,
    // scribe, performer...). AssignOccupationExclusive already skips nobles,
    // but a dwarf given a post first and appointed later kept both:
    // Sculpturebells' broker had been made a library scholar half a year
    // before FillSeats appointed her, and spent the spring caravans' stays
    // researching in the library (119-01-13..28: 15 game days of "Waiting
    // for the broker"; 117: "Broker took too long"); the bookkeeper and the
    // manager were scholars too. The post goes back to the location, which
    // fills it with someone free. Doctors stay (the chief medical dwarf is
    // the natural doctor).
    {
        int32_t freed = 0;
        auto fe = plotinfo->main.fortress_entity;
        for (auto resp : {entity_position_responsibility::TRADE, entity_position_responsibility::ACCOUNTING, entity_position_responsibility::MANAGE_PRODUCTION})
        {
            if (!fe)
                break;
            for (auto asn : fe->assignments_by_type[resp])
            {
                auto hf = asn ? df::historical_figure::find(asn->histfig) : nullptr;
                auto u = hf ? df::unit::find(hf->unit_id) : nullptr;
                if (!u || Units::isDead(u))
                    continue;
                for (size_t i = u->occupations.size(); i-- > 0; )
                {
                    auto occ = u->occupations[i];
                    if (!occ || occ->type == occupation_type::DOCTOR)
                        continue;
                    ai.debug(out, "[LOCATIONS] took " + AI::describe_unit(u) + " off the " + enum_item_key(occ->type) + " post: an administrator's post comes first");
                    occ->unit_id = -1;
                    occ->histfig_id = -1;
                    u->occupations.erase(u->occupations.begin() + i);
                    freed++;
                }
            }
        }
        (void)freed;
    }

    if (room *tavern = ai.find_room(room_type::location, [](room *r) -> bool { return r->location_type == location_type::tavern && r->dfbuilding(); }))
    {
        df::building *bld = tavern->dfbuilding();
        if (auto loc = virtual_cast<df::abstract_building_inn_tavernst>((df::world_site::find(bld->site_id) ? binsearch_in_vector(df::world_site::find(bld->site_id)->buildings, bld->location_id) : nullptr)))
        {
            for (auto occ : loc->occupations)
            {
                if (occ->unit_id != -1)
                {
                    if (occ->type == occupation_type::TAVERN_KEEPER)
                    {
                        need_tavern_keeper--;
                    }
                    else if (occ->type == occupation_type::PERFORMER)
                    {
                        need_tavern_performer--;
                    }
                }
            }
            if (need_tavern_keeper > 0)
            {
                events.queue_exclusive(std::make_unique<AssignOccupationExclusive>(ai, loc->id, occupation_type::TAVERN_KEEPER));
            }
            if (need_tavern_performer > 0)
            {
                events.queue_exclusive(std::make_unique<AssignOccupationExclusive>(ai, loc->id, occupation_type::PERFORMER));
            }
        }
    }

    if (room *library = ai.find_room(room_type::location, [](room *r) -> bool { return r->location_type == location_type::library && r->dfbuilding(); }))
    {
        df::building *bld = library->dfbuilding();
        if (auto loc = virtual_cast<df::abstract_building_libraryst>((df::world_site::find(bld->site_id) ? binsearch_in_vector(df::world_site::find(bld->site_id)->buildings, bld->location_id) : nullptr)))
        {
            for (auto occ : loc->occupations)
            {
                if (occ->unit_id != -1)
                {
                    if (occ->type == occupation_type::SCHOLAR)
                    {
                        need_library_scholar--;
                    }
                    else if (occ->type == occupation_type::SCRIBE)
                    {
                        need_library_scribe--;
                    }
                }
            }
            if (need_library_scholar > 0)
            {
                events.queue_exclusive(std::make_unique<AssignOccupationExclusive>(ai, loc->id, occupation_type::SCHOLAR));
            }
            if (need_library_scribe > 0)
            {
                events.queue_exclusive(std::make_unique<AssignOccupationExclusive>(ai, loc->id, occupation_type::SCRIBE));
            }
        }
    }

    // A hospital only works with a doctor on staff (DF's "no functional
    // hospital"). One doctor per hospital zone df-ai created.
    // Every infirmary: tlg01 digs "Additional Infirmaries", and only the
    // first one used to get a doctor (Quakefocus had 2 of 4 hospitals with
    // no DOCTOR slot, so patients taken there were never treated).
    std::vector<room *> infirmaries;
    ai.find_room(room_type::infirmary, [&infirmaries](room *r) -> bool
    {
        if (r->dfbuilding() != nullptr)
            infirmaries.push_back(r);
        return false;
    });
    // Hospitals df-ai didn't plan count too: the helper scripts' hospitals
    // (dfai-build, the deep fort) and hand-made ones start with no DOCTOR
    // slot, so nobody ever treated their patients. Chantedink 212: the deep
    // fort's hospital (the only one beside lasting water) took a wounded
    // planter, who lay there undiagnosed for 9 days and suffocated.
    std::set<int32_t> hospital_locs;
    for (room *infirmary : infirmaries)
    {
        df::building *bld = infirmary->dfbuilding();
        auto site = df::world_site::find(bld->site_id);
        auto loc = virtual_cast<df::abstract_building_hospitalst>(site ? binsearch_in_vector(site->buildings, bld->location_id) : nullptr);
        if (loc)
        {
            hospital_locs.insert(loc->id);
        }
    }
    if (auto fsite = plotinfo->main.fortress_site)
    {
        for (auto ab : fsite->buildings)
        {
            auto loc = virtual_cast<df::abstract_building_hospitalst>(ab);
            // only a hospital with a zone in use (a retired or deleted one
            // keeps its location with no zones)
            if (loc && !loc->flags.is_set(abstract_building_flags::DOES_NOT_EXIST) && !loc->contents.building_ids.empty())
            {
                hospital_locs.insert(loc->id);
            }
        }
    }
    bool main_hospital = true;
    for (int32_t loc_id : hospital_locs)
    {
        auto loc = virtual_cast<df::abstract_building_hospitalst>(plotinfo->main.fortress_site ? binsearch_in_vector(plotinfo->main.fortress_site->buildings, loc_id) : nullptr);
        if (!loc)
        {
            continue;
        }
        // Hospitals df-ai didn't create (quickfort, helper scripts, a hand-
        // built fort it took over) may request no supplies at all, and then
        // nothing is ever brought: give them the owner's list. A hospital
        // whose player set any supply is left exactly as it is.
        auto & c = loc->contents;
        if (!c.desired_splints && !c.desired_thread && !c.desired_cloth && !c.desired_crutches &&
            !c.desired_powder && !c.desired_buckets && !c.desired_soap)
        {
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
            ai.debug(out, "[Population] hospital " + AI::describe_name(loc->name, true) + " requested no supplies: set splints/crutches 5, buckets 2, thread, cloth, plaster and soap");
        }
        int32_t staffed = 0;
        for (auto occ : loc->occupations)
        {
            if (occ && occ->unit_id != -1 && occ->type == occupation_type::DOCTOR)
            {
                auto doc = df::unit::find(occ->unit_id);
                if (doc && !Units::isDead(doc))
                {
                    staffed++;
                }
            }
        }
        // the owner keeps two doctors at the main hospital once the fort is
        // past ~30 dwarves; every other hospital one
        int32_t want = main_hospital && citizen.size() >= 30 ? 2 : 1;
        main_hospital = false;
        if (staffed < want)
        {
            events.queue_exclusive(std::make_unique<AssignOccupationExclusive>(ai, loc->id, occupation_type::DOCTOR));
        }
    }

    // A doctor's post doesn't switch on the medical labors: Tomemoral's
    // doctors hauled bins while 20 diagnosis jobs waited and the wounded,
    // never diagnosed, were never treated. Every doctor gets them.
    for (auto o : world->occupations.all)
    {
        if (!o || o->type != occupation_type::DOCTOR || o->unit_id == -1 || o->site_id != plotinfo->site_id)
            continue;
        auto u = df::unit::find(o->unit_id);
        if (!u || Units::isDead(u))
            continue;
        for (auto l : {unit_labor::DIAGNOSE, unit_labor::SURGERY, unit_labor::BONE_SETTING, unit_labor::SUTURING, unit_labor::DRESSING_WOUNDS})
            u->status.labors[l] = true;
    }

    if (room *temple = ai.find_room(room_type::location, [](room *r) -> bool { return r->location_type == location_type::temple && r->dfbuilding(); }))
    {
        df::building *bld = temple->dfbuilding();
        if (auto loc = virtual_cast<df::abstract_building_templest>((df::world_site::find(bld->site_id) ? binsearch_in_vector(df::world_site::find(bld->site_id)->buildings, bld->location_id) : nullptr)))
        {
            for (auto occ : loc->occupations)
            {
                if (occ->unit_id != -1)
                {
                    if (occ->type == occupation_type::PERFORMER)
                    {
                        need_temple_performer--;
                    }
                }
            }
            if (need_temple_performer > 0)
            {
                events.queue_exclusive(std::make_unique<AssignOccupationExclusive>(ai, loc->id, occupation_type::PERFORMER));
            }
        }
    }
}
