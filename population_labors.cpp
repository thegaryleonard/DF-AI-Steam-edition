#include "ai.h"
#include "population.h"
#include "config.h"

#include "modules/Units.h"

#include "df/plotinfost.h"
#include "df/labor_infost.h"
#include "df/work_detail.h"
#include "df/unit.h"
#include "df/world.h"
#include "df/unit_labor.h"
#include "df/job_skill.h"

REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

// manage_labors "game" (the default): DFHack's autolabor is worse than the
// game's own labor system (user, 2026-11-14), which already has everybody do
// every job that needs no tool. The jobs that need a role and a tool
// (mining, woodcutting, hunting) are handed out by the dfai-toollabor script:
// civilians only, matched to the picks, axes and crossbows the fort has, and
// kept in the game's Miners, Woodcutters and Hunters work details.
//
// Turning autolabor off doesn't give the labors back: every dwarf keeps the
// set it last chose (at Boatsbrands half the fort could not haul stone), so
// on startup each citizen's labors are reset to what the work details say.

namespace
{
    bool assigned(df::work_detail *wd, int32_t id)
    {
        return std::find(wd->assigned_units.begin(), wd->assigned_units.end(), id) != wd->assigned_units.end();
    }
}

// a citizen's labors as the work details say: a labor in an "everybody"
// detail or in no detail at all is on, one in an "only selected" detail only
// for its members, one in a "nobody" detail off
void Population::apply_work_details(df::unit *u)
{
    if (!u || Units::isChild(u) || Units::isBaby(u))
        return;
    FOR_ENUM_ITEMS(unit_labor, l)
    {
        if (l == unit_labor::NONE)
            continue;
        bool covered = false, on = false;
        for (auto wd : plotinfo->labor_info.work_details)
        {
            if (!wd || !wd->allowed_labors[l])
                continue;
            covered = true;
            switch (wd->flags.bits.mode)
            {
            case work_detail_mode::EverybodyDoesThis:
                on = true;
                break;
            case work_detail_mode::OnlySelectedDoesThis:
                if (assigned(wd, u->id))
                    on = true;
                break;
            default:
                break;
            }
        }
        u->status.labors[l] = covered ? on : true;
    }
}

// A citizen who can't grasp (both hands lost or their nerves cut) or can't
// stand still holds every labor the work details give everybody, and DF
// keeps handing them jobs they cancel at once. Sculpturebells 139 (ralph run
// 403): "Train <animal>: Too injured" was the top cancel, 781 of 3000
// gamelog lines, nearly all from two dwarves (one with no working hand, one
// who can't stand), so the five animals that need training upkeep waited on
// them. Labors no work detail covers are df-ai's to set (apply_work_details
// turns them on), so while a citizen is unfit those labors go off, and back
// on once healed. (Military service is handled apart: cannot_fight in
// population_military.cpp.)
void Population::unfit_labors(color_ostream & out)
{
    if (config.manage_labors != "game")
        return;
    // CLEAN too (run 412): with training off, the same three walking-dead
    // migrants at Faintbridges cancelled "Clean: Too injured" 215 times in
    // 5169 gamelog lines; no work detail covers cleaning, so it is ours.
    static const df::unit_labor hands_and_feet[] = { unit_labor::ANIMALTRAIN, unit_labor::CLEAN };
    auto covered = [](df::unit_labor l) -> bool
    {
        for (auto wd : plotinfo->labor_info.work_details)
            if (wd && wd->allowed_labors[l])
                return true;
        return false;
    };
    // Who: every citizen, plus "walking dead" units of our civ and race:
    // DF can bring a dwarf whose unit still carries flags2.killed (a raider
    // struck down at an older fort whose figure never got a death date)
    // back as a migrant. Units::isDead() is true for it, so it is no
    // citizen to df-ai, yet DF hands it jobs; at Faintbridges one such
    // miner (no hands or feet) cancelled "Train <animal>: Too injured"
    // ~6000 times per 40000 gamelog lines.
    auto walking_dead = [](df::unit *u) -> bool
    {
        return u->flags2.bits.killed && !u->flags1.bits.inactive && !u->flags3.bits.ghostly &&
            u->civ_id == plotinfo->civ_id && Units::isOwnRace(u);
    };
    std::set<int32_t> workers(citizen.begin(), citizen.end());
    for (auto u : world->units.active)
        if (u && walking_dead(u))
            workers.insert(u->id);
    size_t off = 0, on = 0;
    for (auto id : workers)
    {
        auto u = df::unit::find(id);
        if (!u || (Units::isDead(u) && !walking_dead(u)) || Units::isChild(u) || Units::isBaby(u))
            continue;
        bool unfit = (u->status2.limbs_grasp_max > 0 && u->status2.limbs_grasp_count == 0) ||
            (u->status2.limbs_stand_max > 0 && u->status2.limbs_stand_count == 0);
        bool ours = unfit_labors_off.count(id) != 0;
        if (unfit)
        {
            for (auto l : hands_and_feet)
            {
                if (!covered(l) && u->status.labors[l])
                {
                    u->status.labors[l] = false;
                    if (!ours)
                        off++;
                    ours = true;
                }
            }
            if (ours)
                unfit_labors_off.insert(id);
        }
        else if (ours)
        {
            for (auto l : hands_and_feet)
                if (!covered(l))
                    u->status.labors[l] = true;
            unfit_labors_off.erase(id);
            on++;
        }
    }
    for (auto it = unfit_labors_off.begin(); it != unfit_labors_off.end(); )
    {
        if (!workers.count(*it))
            it = unfit_labors_off.erase(it);
        else
            ++it;
    }
    if (off || on)
        ai.debug(out, stl_sprintf("[LABOR] unfit to work with their hands or feet: animal training and cleaning off for %zu citizen(s), back on for %zu healed (%zu off now)", off, on, unfit_labors_off.size()));
}

void Population::game_labors_startup(color_ostream & out)
{
    Core::getInstance().runCommand(out, "disable autolabor");
    size_t n = 0;
    for (auto id : citizen)
    {
        if (auto u = df::unit::find(id))
        {
            apply_work_details(u);
            n++;
        }
    }
    ai.debug(out, stl_sprintf("[LABOR] the game's labor system runs the fort (autolabor off); labors of %zu citizens reset to the work details", n));
}
