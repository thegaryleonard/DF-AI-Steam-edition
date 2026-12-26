#include "ai.h"
#include "df/caste_raw.h"
#include "df/historical_figure.h"
#include "df/incident.h"
#include "df/squad_position.h"
#include <algorithm>
#include <map>
#include <set>
#include "population.h"
#include "plan.h"

REQUIRE_GLOBAL(cur_year);
REQUIRE_GLOBAL(cur_year_tick);

#include "df/activity_entry.h"
#include "df/activity_event_conflictst.h"
#include "df/conflict_sidest.h"
#include "df/conflict_statest.h"
#include "df/creature_raw.h"
#include "df/historical_entity.h"
#include "df/job.h"
#include "df/job_list_link.h"
#include "df/general_ref.h"
#include "modules/Job.h"
#include "df/map_block.h"
#include "df/squad.h"
#include "df/squad_order_kill_listst.h"
#include "df/plotinfost.h"
#include "df/world.h"

#include "modules/Maps.h"
#include "modules/Units.h"

REQUIRE_GLOBAL(plotinfo);
REQUIRE_GLOBAL(world);

// an invader still far from the fort (and from every citizen) is left alone:
// the squads muster at the gate in full kit first (Population::battle_stations)
// user: "once dudes are mustered you can just go attack, you don't have to
// wait for them" / "as soon as say 40% of the troops are mustered, go off and
// start killing in a murder ball, especially if dwarves are dying out there":
// when 40% of the soldiers at home stand at the gate the muster is over and
// every reachable invader is a target for every squad, however far off
// (army_gathered also ends it after GATHER_TICKS; the old "a dwarf died in
// the last two days" trigger is gone: owner Q31, gather first, then attack).
static bool army_mustered(AI & ai)
{
    static int32_t at_tick = -1;
    static bool cached = false;
    if (*cur_year_tick == at_tick)
        return cached;
    at_tick = *cur_year_tick;
    cached = false;
    df::coord e = ai.pop.muster_point();
    if (!e.isValid())
        return false;
    int32_t total = 0, there = 0;
    for (auto sqid : plotinfo->main.fortress_entity->squads)
    {
        auto sq = df::squad::find(sqid);
        if (!sq || sq->assigned_army_controller_id != -1 || !ai.pop.squad_kitted(sq))
            continue; // abroad, or still fetching its weapons (no muster)
        for (auto pos : sq->positions)
        {
            if (!pos || pos->occupant == -1)
                continue;
            auto hf = df::historical_figure::find(pos->occupant);
            auto m = hf ? df::unit::find(hf->unit_id) : nullptr;
            if (!m || !Units::isActive(m) || Units::isDead(m))
                continue;
            total++;
            df::coord q = Units::getPosition(m);
            if (std::abs(q.x - e.x) <= 8 && std::abs(q.y - e.y) <= 8 && std::abs(q.z - e.z) <= 2)
                there++;
        }
    }
    cached = total > 0 && there * 5 >= total * 2;
    return cached;
}

// a soldier of ours is already fighting this invader (standing within 3
// tiles on its level or next to it): calling the squad back then turns its
// back on the enemy. Wetpage (163, 70 soldiers vs 166 goblins) cancelled 471
// kill orders and re-gave 1812 in five days as goblins stepped in and out of
// the wall line, and 77 dwarves died.
static bool soldier_engaged(df::unit *u)
{
    df::coord p = Units::getPosition(u);
    for (auto m : world->units.active)
    {
        if (m->military.squad_id == -1 || Units::isDead(m) || !Units::isOwnCiv(m))
            continue;
        df::coord q = Units::getPosition(m);
        if (std::abs(q.z - p.z) <= 1 && std::abs(q.x - p.x) <= 3 && std::abs(q.y - p.y) <= 3)
            return true;
    }
    return false;
}

// Owner: "stop sending troops out just keep everyone at home". A target is
// the army's business only when it is AT HOME: indoors or underground (not
// an open-sky tile), inside the curtain wall's ring, or within 15 tiles / 3
// levels of the gate. Anything else - invaders on the map edge, a snatcher
// running off with loot, a beast in the hills - is left alone; it can come
// to the gate. No squad ever crosses the map to chase.
static bool target_at_home(AI & ai, df::unit *u)
{
    df::coord p = Units::getPosition(u);
    df::tile_designation *td = Maps::getTileDesignation(p);
    if (td && !td->bits.outside)
        return true;
    if (ai.pop.inside_defenses(u))
        return true;
    if (ai.plan.entrance())
    {
        df::coord e = ai.plan.entrance()->pos();
        if (std::abs(p.x - e.x) <= 15 && std::abs(p.y - e.y) <= 15 && std::abs(p.z - e.z) <= 3)
            return true;
    }
    return false;
}

static bool in_fort_dug(df::coord p);

// charge: the muster rule (40% at the gate, or dwarves dying) only counts
// when the squads clearly outnumber the invaders; otherwise only invaders
// that come close are fought. An invader inside the fort (fort-dug space)
// is always close (owner: "fight only what gets in"): with only the gate
// and citizen boxes, goblins that got deep into Chantedink (281-07-22 ..
// 08-09, gate z175, fighting at z168-172) were ordered while a soldier was
// within 10 tiles and cancelled "invader still far off: holding at the
// muster point" once they slipped 20 tiles from every citizen: 1521 cancels
// for 53 goblins, each re-ordered a day or two later, while 98 of the 137
// dwarves killed in that siege died indoors (ralph run 295).
static bool invader_close(AI & ai, df::unit *u, bool charge)
{
    if (charge)
        return true; // the army has gathered (army_gathered): every invader
    df::coord p = Units::getPosition(u);
    if (in_fort_dug(p))
        return true;
    if (ai.plan.entrance())
    {
        df::coord e = ai.plan.entrance()->pos();
        if (std::abs(p.x - e.x) <= 25 && std::abs(p.y - e.y) <= 25 && std::abs(p.z - e.z) <= 6)
            return true;
    }
    for (auto id : ai.pop.citizen)
    {
        auto c = df::unit::find(id);
        if (!c)
            continue;
        df::coord q = Units::getPosition(c);
        if (std::abs(p.x - q.x) <= 10 && std::abs(p.y - q.y) <= 10 && std::abs(p.z - q.z) <= 2)
            return true;
    }
    return false;
}

// Keep test for an invader a squad is already chasing: looser than
// invader_close's take test (25 tiles of the gate / 10 of a citizen), or
// the two flip each other. Chantedink 253-01-22 (132 soldiers vs 160
// goblins, no charge): goblins skirting those boxes - and the soldiers
// chasing them, who are citizens too - were ordered and cancelled "still far
// off" every pass, 29 of 130 invaders flipped 2-5 times in a game day,
// 558 cancels, and each cancel walked the squad back to the muster point.
// A target stays while a soldier is on it, or within 40 tiles / 10 levels of
// the gate, or 20 tiles / 4 levels of a citizen.
static bool invader_targeted(df::unit *u)
{
    for (auto sqid : plotinfo->main.fortress_entity->squads)
    {
        auto sq = df::squad::find(sqid);
        if (!sq)
            continue;
        for (auto o : sq->orders)
        {
            auto kl = strict_virtual_cast<df::squad_order_kill_listst>(o);
            if (kl && std::find(kl->units.begin(), kl->units.end(), u->id) != kl->units.end())
                return true;
        }
    }
    return false;
}

// charge: the squads clearly outnumber the invaders. The murder ball's take
// test is "charge and 40% mustered at the gate", and the squads it sends
// leave the gate, so without this a far target flipped: ordered while the
// army stood at the gate, cancelled "still far off" once it had left, the
// army walked back, mustered, and was ordered again. Chantedink 278-10..12:
// one riderless elk bird 50 levels under the gate, ordered and cancelled 30
// times per squad in 2.5 game months (227 pairs), with a battle stations /
// stand down pair every ~2 game days (ralph run 285). Once the murder ball
// has a target it keeps it while the squads still outnumber.
static bool invader_keep(AI & ai, df::unit *u, bool charge)
{
    if (!invader_targeted(u))
        return false;
    if (charge || soldier_engaged(u))
        return true;
    df::coord p = Units::getPosition(u);
    if (ai.plan.entrance())
    {
        df::coord e = ai.plan.entrance()->pos();
        if (std::abs(p.x - e.x) <= 40 && std::abs(p.y - e.y) <= 40 && std::abs(p.z - e.z) <= 10)
            return true;
    }
    for (auto id : ai.pop.citizen)
    {
        auto c = df::unit::find(id);
        if (!c)
            continue;
        df::coord q = Units::getPosition(c);
        if (std::abs(p.x - q.x) <= 20 && std::abs(p.y - q.y) <= 20 && std::abs(p.z - q.z) <= 4)
            return true;
    }
    return false;
}

// Keep test for target_at_home's take test (ralph run 294): a target a squad
// already holds stays the army's business while it is within 20 tiles / 4
// levels of the gate, looser than the 15 / 3 box that gave the order, or the
// two flip each other. Chantedink 281-07-12..14 (123 goblins at the entrance
// slope): a siege milling around the 15-tile line was ordered to all 16
// squads ("murder ball"), cancelled "out past the fort: the army stays
// home" the next pass, and ordered again: 160 of 240 squad/target pairs
// flipped 2-3 times in two game days, 176 cancels, each walking the squads
// back from the fight while 14 dwarves died on that slope.
static bool target_kept_home(AI & ai, df::unit *u)
{
    if (!ai.plan.entrance() || !invader_targeted(u))
        return false;
    df::coord p = Units::getPosition(u);
    df::coord e = ai.plan.entrance()->pos();
    return std::abs(p.x - e.x) <= 20 && std::abs(p.y - e.y) <= 20 && std::abs(p.z - e.z) <= 4;
}

// A soldier already fighting a target out past home keeps the squads on it
// (calling them back turns their backs on the enemy), but only as a KEEP
// test and only on a leash: within 30 tiles / 6 levels of the gate. As a
// take test it re-ordered every squad onto any goblin a soldier stood next
// to, wherever it was. Sculpturebells 114-09-01..05 (60 soldiers vs 44
// goblins, "the army stays home"): goblins milling at the 20-tile keep
// line were cancelled "out past the fort" and re-ordered to all squads as
// soon as a soldier came within 3 tiles: 895 orders, 480 cancels, 163 of
// 498 squad/target pairs flipped 2-11 times; 27 of the 44 dead lay 18-22
// tiles out at the line, and 7 soldiers died at the map edge, 60 tiles
// out, still chasing (ralph run 322).
static bool engaged_on_leash(AI & ai, df::unit *u)
{
    if (!ai.plan.entrance() || !invader_targeted(u) || !soldier_engaged(u))
        return false;
    df::coord p = Units::getPosition(u);
    df::coord e = ai.plan.entrance()->pos();
    return std::abs(p.x - e.x) <= 30 && std::abs(p.y - e.y) <= 30 && std::abs(p.z - e.z) <= 6;
}

// Wildlife is only the army's business at home (user: "i issued some 'stay at
// home' orders but people are deployed" - squads of hungry wrestlers chased
// platybelodon herds across the whole surface because one had swiped at a
// woodcutter): inside the fort, or within 25 tiles / 6 levels of the gate.
// Agitated wildlife (user: "one agitated animal picking off dwarves"): an
// agitated quetzalcoatlus circled 25 levels above the gate, out of the
// wildlife range, swooping on the surface workers. Agitated creatures count
// as near the fort anywhere over its yard, at any height (fliers), and they
// are not "ordinary" targets: a hungry squad doesn't drop them.
static bool is_flier(df::unit *u)
{
    auto craw = df::creature_raw::find(u->race);
    return craw && size_t(u->caste) < craw->caste.size() && craw->caste[u->caste]->flags.is_set(caste_raw_flags::FLIER);
}

// A hostile shut in a small pocket it can't walk out of (a captive df-ai
// dropped into the pit pen, an invader trapped under a cave-in) is no threat:
// no muster at the gate, no kill orders. At Chantedink 237-238 a goblin thief
// pitted by update_caged stood in the 25-tile pen below the pit (walk group
// 190, the fort's 216) and counted as an invader "still far off": every squad
// went to the Ready routine and mustered at the gate 28 times in four game
// months, standing down each time after 8 quiet checks. A pocket = the unit's
// walk group is not the fort's and has fewer than 100 tiles within 15 tiles
// and 3 levels of it; a siege outside a raised gate stands in the huge surface
// group, so it still counts. Fliers, and units on an unwalkable tile (group 0,
// e.g. swimming), never count as shut in.
// Also used by Population::army_outnumbers (ralph run 276): the 67 pitted
// marauders at Chantedink's pit bottom counted as invaders there, so 93
// soldiers never "clearly outnumbered" a 6-goblin raid (needs 2:1), the
// murder ball never fired, and squads flipped order / "still far off" cancel
// for a week while 3 dwarves died. Cached per unit and walk group for 600
// ticks (the scan is up to 31x31x7 tiles and both callers run every pass).
bool AI::shut_in_pocket(df::unit *u)
{
    if (is_flier(u))
        return false;
    df::coord p = Units::getPosition(u);
    auto b = Maps::getTileBlock(p);
    if (!b)
        return false;
    uint32_t g = b->walkable[p.x & 0xf][p.y & 0xf];
    uint32_t fg = plan.fort_group();
    if (!g || !fg || g == fg)
        return false;
    struct pocket_seen { int64_t at; uint32_t group; bool result; };
    static std::map<int32_t, pocket_seen> seen;
    int64_t now = int64_t(*cur_year) * 403200 + *cur_year_tick;
    auto it = seen.find(u->id);
    if (it != seen.end() && it->second.group == g && now >= it->second.at && now - it->second.at < 600)
        return it->second.result;
    if (seen.size() > 2000)
        seen.clear();
    bool result = true;
    int n = 0;
    for (int16_t z = p.z - 3; z <= p.z + 3 && result; z++)
    {
        for (int16_t y = p.y - 15; y <= p.y + 15 && result; y++)
        {
            for (int16_t x = p.x - 15; x <= p.x + 15; x++)
            {
                auto tb = Maps::getTileBlock(x, y, z);
                if (tb && tb->walkable[x & 0xf][y & 0xf] == g && ++n >= 100)
                {
                    result = false;
                    break;
                }
            }
        }
    }
    seen[u->id] = pocket_seen{now, g, result};
    return result;
}

static bool agitated_over_fort(AI & ai, df::unit *u)
{
    if (!Units::isAgitated(u) || !ai.plan.entrance())
        return false;
    df::coord p = Units::getPosition(u);
    df::coord e = ai.plan.entrance()->pos();
    return std::abs(p.x - e.x) <= 40 && std::abs(p.y - e.y) <= 40 && p.z >= e.z - 6;
}

static bool near_fort(AI & ai, df::unit *u)
{
    df::coord p = Units::getPosition(u);
    auto d = Maps::getTileDesignation(p);
    if (d && !d->bits.outside)
        return true;
    if (ai.plan.entrance())
    {
        df::coord e = ai.plan.entrance()->pos();
        if (std::abs(p.x - e.x) <= 25 && std::abs(p.y - e.y) <= 25 && std::abs(p.z - e.z) <= 6)
            return true;
    }
    return false;
}

// A squad that's mostly hungry or thirsty is let off ordinary targets so it
// can eat (soldiers locked on a kill order don't; Hammerfaiths' squads went
// 40+ days on a war tiger and a platybelodon, and one died of thirst).
bool squad_needs_meal(df::squad *squad)
{
    int32_t n = 0, needy = 0;
    for (auto pos : squad->positions)
    {
        if (!pos || pos->occupant == -1)
            continue;
        auto hf = df::historical_figure::find(pos->occupant);
        auto u = hf ? df::unit::find(hf->unit_id) : nullptr;
        if (!u || Units::isDead(u))
            continue;
        n++;
        if (u->counters2.hunger_timer > 50000 || u->counters2.thirst_timer > 30000)
            needy++;
    }
    return n > 0 && needy * 2 >= n;
}

// One of our own citizens turned into a werebeast at the full moon (race
// differs from enemy.normal_race while the curse's body transformation runs).
// Chantedink 194: three cursed dwarves turned, df-ai skipped them as own civ,
// and bare-handed civilians brawled each one down, getting bitten (the bite
// spreads the curse) - every turned one bit the next. Treat a turned citizen
// like any night creature (all home squads), and let go of it the moment it
// turns back into a dwarf.
static bool own_were_transformed(df::unit *u)
{
    return u && Units::isOwnCiv(u) && u->enemy.normal_race != -1 && u->race != u->enemy.normal_race;
}

// A unit can stand on a valid position with no map block under it (a flier
// above the top level or one stepping past the map edge as it leaves), and
// Maps::getTileDesignation then returns null. tag_enemies read ->bits.hidden
// on it and crashed DF (Chantedink 239, 2026-12-11 21:45, military.cpp
// tag_enemies). Such a unit counts as hidden: not on the map for us.
static bool unit_tile_hidden(df::unit *u)
{
    auto des = Maps::getTileDesignation(Units::getPosition(u));
    return !des || des->bits.hidden;
}

static bool ordinary_target(df::unit *t)
{
    return !Units::isGreatDanger(t) && !Units::isAgitated(t) && !t->flags1.bits.active_invader && !t->flags1.bits.marauder &&
        !Units::isOpposedToLife(t) && !t->flags2.bits.underworld;
}

// Dangerous creatures loose in the fort. Cloisterbolt lost 17 dwarves in one
// game week (168-08) to a single giant cave spider down in the deep workings
// (z118, far from the gate): it was neither a "danger" nor agitated to DF, so
// df-ai only reacted once it was seen attacking someone, once a game day, and
// then with ONE squad. Now any creature that can hurt dwarves (agitated, a
// DF danger, a large/ambush predator or a webber, or one seen attacking a
// citizen) that is reachable and either in the fort's own dug space or within
// 15 tiles / 3 levels of a citizen gets EVERY home squad, and the civilians
// go to the Safety burrow until it's dead or gone (Population::update_military).
static bool harmless_guest(df::unit *u)
{
    return Units::isTame(u) || Units::isMerchant(u) || Units::isDiplomat(u) || Units::isVisitor(u) ||
        u->flags1.bits.caged || u->flags1.bits.chained || u->flags1.bits.inactive;
}

static bool dangerous_creature(df::unit *u)
{
    if (Units::isAgitated(u) || Units::isDanger(u))
        return true;
    auto craw = df::creature_raw::find(u->race);
    if (craw && u->caste >= 0 && size_t(u->caste) < craw->caste.size())
    {
        auto & f = craw->caste[u->caste]->flags;
        if (f.is_set(caste_raw_flags::LARGE_PREDATOR) || f.is_set(caste_raw_flags::AMBUSHPREDATOR) || f.is_set(caste_raw_flags::WEBBER))
            return true;
    }
    return AI::is_attacking_citizen(u) != nullptr;
}

// fort-dug space: underground, and not a cavern or the magma sea/underworld
static bool in_fort_dug(df::coord p)
{
    auto d = Maps::getTileDesignation(p);
    return d && !d->bits.outside && !d->bits.feature_local && !d->bits.feature_global;
}

static df::unit *citizen_near(AI & ai, df::coord p, int16_t r, int16_t rz)
{
    for (auto id : ai.pop.citizen)
    {
        auto c = df::unit::find(id);
        if (!c || Units::isDead(c) || !Units::isActive(c))
            continue;
        df::coord q = Units::getPosition(c);
        if (std::abs(p.x - q.x) <= r && std::abs(p.y - q.y) <= r && std::abs(p.z - q.z) <= rz)
            return c;
    }
    return nullptr;
}

// A sapient non-raider killing our dwarves where they work (a guard of a
// peaceful caravan turned on us, a lone bandit) is fought, not left alone
// for standing outside the 15-tile home box: the stay-home rule is about
// not chasing things across the map, not about watching dwarves die at the
// pasture. Faintbridges 146 (ralph run 414): a human swordsman of the
// Belrokdur caravan (civ at peace) killed the captain of the guard 25 tiles
// north of the gate and a miner 34 tiles west, and df-ai neither ordered a
// squad nor raised the alert (no log line at all), while the same caravan's
// guards in 145, 14 tiles from the gate, got every squad at once. Take test:
// in a lethal fight with a citizen within 50 tiles / 8 levels of the gate.
// Keep test: already on a kill list in that box with a citizen within 20.
// Wildlife keeps the old rule (owner: no squads chasing herds).
static bool defending_citizens(AI & ai, df::unit *u)
{
    if (u->flags1.bits.active_invader || u->flags1.bits.marauder || !ai.plan.entrance())
        return false;
    if (!Units::casteFlagSet(u->race, u->caste, caste_raw_flags::CAN_LEARN))
        return false;
    df::coord p = Units::getPosition(u);
    df::coord e = ai.plan.entrance()->pos();
    if (std::abs(p.x - e.x) > 50 || std::abs(p.y - e.y) > 50 || std::abs(p.z - e.z) > 8)
        return false;
    if (AI::is_attacking_citizen(u))
        return true;
    return invader_targeted(u) && citizen_near(ai, p, 20, 4) != nullptr;
}

// invaders and marauders keep their own rules (muster, hold inside the wall)
static bool close_threat(AI & ai, df::unit *u)
{
    if (u->flags1.bits.active_invader || u->flags1.bits.marauder || harmless_guest(u) || Units::isOwnCiv(u))
        return false;
    if (!dangerous_creature(u) || !ai.pop.military_target_reachable(u))
        return false;
    df::coord p = Units::getPosition(u);
    return in_fort_dug(p) || citizen_near(ai, p, 15, 3) != nullptr;
}

// a great beast in fort-dug space or within 15 tiles / 3 levels of a dwarf
// (not one swimming in its cavern lake far from everyone)
static bool beast_in_fort(AI & ai, df::unit *u)
{
    df::coord p = Units::getPosition(u);
    return in_fort_dug(p) || citizen_near(ai, p, 15, 3) != nullptr;
}

// a hostile flier over the yard (or diving at a dwarf): every crossbow squad
// goes after it, and the civilians go indoors (22 dwarves killed by giant
// wrens, sparrows, butterflies, eagles and ospreys at Cloisterbolt, 166-169).
// `keep` is the looser test for a flier a crossbow squad already holds: 55
// tiles from the gate and 15 levels up instead of 40 and 10. With one test
// for both, an agitated giant bluejay circling on the 40-tile edge (and
// climbing to 16 levels) was ordered whenever it landed and let go within 200
// ticks when it rose: 6 squads x 135 orders in three game months, never long
// enough to shoot it, while it interrupted planters and haulers (Chantedink
// 211, ralph run 72).
static bool hostile_flier_over_fort(AI & ai, df::unit *u, bool keep = false)
{
    if (!is_flier(u) || u->flags1.bits.active_invader || u->flags1.bits.marauder || harmless_guest(u) || Units::isOwnCiv(u))
        return false;
    if (!Units::isAgitated(u) && !Units::isDanger(u) && !AI::is_attacking_citizen(u))
        return false;
    if (!ai.pop.military_target_reachable(u) && !ai.pop.military_target_shootable(u, keep ? 15 : 10))
        return false;
    df::coord p = Units::getPosition(u);
    int16_t box = keep ? 55 : 40;
    if (ai.plan.entrance())
    {
        df::coord e = ai.plan.entrance()->pos();
        if (std::abs(p.x - e.x) <= box && std::abs(p.y - e.y) <= box && p.z >= e.z - 6)
            return true;
    }
    return citizen_near(ai, p, keep ? 25 : 15, keep ? 10 : 6) != nullptr;
}

static int64_t abs_tick()
{
    return int64_t(*cur_year) * 403200 + *cur_year_tick;
}

// Owner (Q31, Q33, run 376): "summon all squads to the fort entrance and
// give them time to gather, then attack everything". Battle stations puts
// every squad on a muster order at the entrance; once 40% of the soldiers
// at home stand there (army_mustered), or the squads have had GATHER_TICKS
// to get there, the muster is over for the rest of this battle (latched
// until the squads stand down, so soldiers leaving the gate to fight don't
// flip it back) and every reachable invader, wherever it is, and a great
// beast in the fort or by a dwarf, is every squad's target. Before: "the
// army stays home" cancelled anything 15+ tiles out, so raids at the
// animal pen 20-23 tiles north of Sculpturebells' gate killed 31 dwarves
// (118-127) while the army waited at the gate, and melee squads held off a
// forgotten beast inside Sculpturebells' fort while it killed 5.
static const int64_t GATHER_TICKS = 600; // half a game day
static bool army_gathered(AI & ai, color_ostream & out)
{
    auto & pop = ai.pop;
    if (!pop.battle_mode)
        return false;
    if (pop.battle_gathered)
        return true;
    int64_t now = abs_tick();
    if (pop.battle_since < 0 || now < pop.battle_since)
        pop.battle_since = now; // a reload went back in time
    bool mustered = army_mustered(ai);
    if (mustered || now - pop.battle_since >= GATHER_TICKS)
    {
        pop.battle_gathered = true;
        ai.debug(out, mustered ? "[MILITARY] the army has gathered at the muster point: every squad attacks every invader it can reach" :
            stl_sprintf("[MILITARY] the squads had %d ticks to gather: every squad attacks every invader it can reach", int(GATHER_TICKS)));
    }
    return pop.battle_gathered;
}

// Ordinary fliers (no CAN_LEARN, not a great danger) a crossbow squad let go
// of as out of range, by unit id -> tick. Such a flier is not re-ordered as a
// "hostile flier over the fort" for FLIER_COOLDOWN ticks unless it attacks a
// dwarf: an agitated raven roaming the whole map 6-17 levels above the
// surface came over the yard and left again every two game days, and was
// ordered and let go ~20 times a game month for 7 months by one crossbow
// squad that never shot it (Chantedink 260, ralph run 211).
static std::map<int32_t, int64_t> flier_let_go;
static const int64_t FLIER_COOLDOWN = 7 * 1200;

static bool flier_cooling(df::unit *u)
{
    auto it = flier_let_go.find(u->id);
    if (it == flier_let_go.end())
        return false;
    if (abs_tick() - it->second > FLIER_COOLDOWN || abs_tick() < it->second)
    {
        flier_let_go.erase(it);
        return false;
    }
    if (Units::isGreatDanger(u) || Units::casteFlagSet(u->race, u->caste, caste_raw_flags::CAN_LEARN))
        return false;
    return !AI::is_attacking_citizen(u);
}

// over the fort's yard: within 55 tiles of the entrance and no more than 6
// levels below it (any height above: fliers), or near a citizen
static bool over_fort_yard(AI & ai, df::coord p)
{
    if (ai.plan.entrance())
    {
        df::coord e = ai.plan.entrance()->pos();
        if (std::abs(p.x - e.x) <= 55 && std::abs(p.y - e.y) <= 55 && p.z >= e.z - 6)
            return true;
    }
    return citizen_near(ai, p, 25, 20) != nullptr;
}

// An invader's or marauder's flying ANIMAL (no CAN_LEARN, not a great
// danger): a mount, ridden or not. Its rider, if any, counts on its own. Such
// a creature never musters the army or counts toward an invasion: it circles,
// sinks, drifts to the map edge and back for months. Giant cave swallows at
// Chantedink 253 (after the goblin ambush) called the army out to the gate as
// "2 / 7 / 1 invaders approach" three times in one game month once they
// sank low enough to be shootable, after the r183 fix had covered them only
// while no squad could reach or shoot them (ralph run 186).
bool AI::is_invader_mount_flier(df::unit *u)
{
    if (!u || !(u->flags1.bits.active_invader || u->flags1.bits.marauder) || !is_flier(u) || Units::isGreatDanger(u))
        return false;
    return !Units::casteFlagSet(u->race, u->caste, caste_raw_flags::CAN_LEARN);
}

// A caged prisoner on its way into the pit: DF lets it out of its cage and
// a dwarf leads it to the hole (a PitLargeAnimal job with a worker). For that
// walk it is an uncaged marauder like any other, and df-ai called battle
// stations on it: "every squad on the Ready routine ... while 1 invaders
// approach" for the goblin Skunkstole, then "shut in a pocket" once it fell
// (Chantedink 269-06-13/14, ralph run 243): the whole army on Ready and its
// outside gear forbidden for two days, kill orders possible on a leashed
// prisoner. Not a danger while the job has a worker; if the job ends with it
// loose, it counts again at once. Cached per game tick (callers loop over
// every unit).
bool AI::being_pitted(df::unit *u)
{
    static int64_t cached_at = -1;
    static std::set<int32_t> led;
    int64_t now = abs_tick();
    if (now != cached_at)
    {
        cached_at = now;
        led.clear();
        for (auto l = world->jobs.list.next; l; l = l->next)
        {
            auto j = l->item;
            if (!j || j->job_type != job_type::PitLargeAnimal)
                continue;
            auto w = Job::getWorker(j);
            if (!w)
                continue;
            for (auto r : j->general_refs)
            {
                auto c = r ? r->getUnit() : nullptr;
                if (c && c != w)
                    led.insert(c->id);
            }
        }
    }
    return u && led.count(u->id);
}

// an invader or marauder that flies and that no squad can walk to or shoot
// (a riderless mount circling above the yard)
static bool invader_flier_out_of_reach(AI & ai, df::unit *u)
{
    if (!is_flier(u) || Units::isGreatDanger(u))
        return false;
    return !ai.pop.military_target_reachable(u) && !ai.pop.military_target_shootable(u, 15);
}

bool AI::tag_enemies(color_ostream & out)
{
    bool found = false;
    std::set<int32_t> claimed; // ordinary kill targets already held by a squad
    bool gathered = army_gathered(*this, out);
    for (auto id : plotinfo->main.fortress_entity->squads)
    {
        auto squad = df::squad::find(id);
        if (!squad)
        {
            continue;
        }
        Population *pop_ref = &pop;
        AI *ai_ref = this;
        bool hungry = squad_needs_meal(squad);
        std::vector<int32_t> fliers_dropped;
        // drop targets that are gone, dead or out of reach (they piled up after a battle and
        // flooded the log with "Cannot find unit for squad kill order")
        for (size_t i = 0; i < squad->orders.size(); i++)
        {
            auto kill = virtual_cast<df::squad_order_kill_listst>(squad->orders.at(i));
            if (!kill)
                continue;
            auto & ids = kill->units;
            bool ranged = !squad->ammo.ammunition.empty();
            ids.erase(std::remove_if(ids.begin(), ids.end(), [pop_ref, ai_ref, hungry, ranged, &claimed, &fliers_dropped](int32_t uid) -> bool
            {
                auto t = df::unit::find(uid);
                bool keep = t && !Units::isDead(t) && is_flier(t) && ranged && !hungry && hostile_flier_over_fort(*ai_ref, t, true);
                if (keep)
                    return false;
                if (t && !Units::isDead(t) && is_flier(t) && ranged && !t->flags1.bits.caged && !t->flags1.bits.chained)
                    fliers_dropped.push_back(uid);
                // marksdwarves keep a flier they can't walk to: they shoot it
                // a caged animal can't be killed: squads stood guard over the
                // cage-trapped beasts by the execution pit for days (Topcloister)
                if (t && (t->flags1.bits.caged || t->flags1.bits.chained || AI::being_pitted(t)))
                    return true;
                // a werebeast citizen who turned back is a dwarf again: never keep a kill order on it
                if (t && Units::isOwnCiv(t) && !own_were_transformed(t))
                    return true;
                // wildlife attacking a citizen near home keeps its squads even
                // out of reach: the order loop below re-orders it on the same
                // pass ("attacking citizen"), so dropping it here only churned
                // (Chantedink 220-224: giant bats diving at soldiers in cavern
                // 1, 5 crossbow squads let go and re-ordered 1 tick later, 156
                // let-go lines; ralph run 97)
                if (t && !Units::isDead(t) && !hungry && t->flags2.bits.roaming_wilderness_population_source &&
                    near_fort(*ai_ref, t) && AI::is_attacking_citizen(t))
                    return false;
                if (!t || Units::isDead(t) || t->flags1.bits.inactive || (!pop_ref->military_target_reachable(t) && !(ranged && is_flier(t) && pop_ref->military_target_shootable(t, 15))))
                    return true;
                // a hungry or thirsty squad lets go of a flier (not a great
                // beast or an invader) and eats; the fed squads keep it, and
                // it gets it back once fed. Boatsbrands: one giant sparrow
                // circling out of reach above the fort held 6 squads, and 26
                // soldiers went hungry and thirsty
                if (hungry && is_flier(t) && !Units::isGreatDanger(t) && !t->flags1.bits.active_invader && !t->flags1.bits.marauder)
                    return true;
                // every squad keeps a dangerous creature in the fort or by a
                // dwarf, and every crossbow squad a hostile flier over the
                // fort: the one-squad rule below is for harmless wildlife
                if (close_threat(*ai_ref, t) || (ranged && hostile_flier_over_fort(*ai_ref, t)))
                    return false;
                // ordinary wildlife: only near home, and not while the squad starves
                if (ordinary_target(t) && (hungry || !near_fort(*ai_ref, t)))
                    return true;
                if (Units::isAgitated(t) && !near_fort(*ai_ref, t) && !agitated_over_fort(*ai_ref, t))
                    return true;
                // one squad per ordinary target: orders handed out before
                // that rule left 17 squads chasing 3 monkeys
                if (!Units::isGreatDanger(t) && !t->flags1.bits.active_invader && !t->flags1.bits.marauder && !claimed.insert(uid).second)
                    return true;
                return false;
            }), ids.end());
            if (ids.empty())
            {
                vector_erase_at(squad->orders, i);
                i--;
                found = true;
            }
        }
        // fliers let go of are logged (they were dropped silently, so the
        // order/drop churn above only showed as repeated "Ordering" lines)
        for (auto uid : fliers_dropped)
        {
            bool held = false;
            for (auto o : squad->orders)
                if (auto k = virtual_cast<df::squad_order_kill_listst>(o))
                    if (std::find(k->units.begin(), k->units.end(), uid) != k->units.end())
                        held = true;
            auto t = df::unit::find(uid);
            if (held || !t)
                continue;
            df::coord p = Units::getPosition(t);
            if (!hungry)
                flier_let_go[uid] = abs_tick();
            debug(out, stl_sprintf("[MILITARY] crossbow squad %d lets go of ", squad->id) + AI::describe_unit(t) +
                stl_sprintf(" at %d,%d,%d: ", p.x, p.y, p.z) + (hungry ? "the squad must eat" : "out of range"));
        }
        for (auto order : squad->orders)
        {
            if (auto kill = virtual_cast<df::squad_order_kill_listst>(order))
            {
                for (auto unit_id : kill->units)
                {
                    auto unit = df::unit::find(unit_id);
                    if (unit && std::find(world->units.active.begin(), world->units.active.end(), unit) == world->units.active.end())
                    {
                        found = pop.military_cancel_attack_order(out, unit, "unit no longer active on map") || found;
                    }
                }
            }
        }
    }
    for (auto it = world->units.active.rbegin(); it != world->units.active.rend(); it++)
    {
        df::unit *u = *it;
        df::creature_raw *race = df::creature_raw::find(u->race);
        // an inactive unit has left the map (a retreating siege's 30 goblins
        // and trolls kept flags1.inactive at the map edge for days): DF
        // empties every kill list naming it, and re-ordering it re-gave 540
        // kill orders every pass (Chantedink 257-01, ralph run 197)
        if (!Units::isDead(u) && !u->flags1.bits.inactive && Units::getPosition(u).isValid() &&
            (!Units::isOwnCiv(u) || own_were_transformed(u)) && Units::getContainer(u) == nullptr && !u->flags1.bits.caged && !u->flags1.bits.chained &&
            !unit_tile_hidden(u) && !AI::being_pitted(u))
        {
            bool raider = u->flags1.bits.active_invader || u->flags1.bits.marauder;
            if (!(gathered && raider) && !target_at_home(*this, u) && !target_kept_home(*this, u) && !engaged_on_leash(*this, u) && !defending_citizens(*this, u) && !Units::isOwnCiv(u))
            {
                // out past home: no squad goes after it (owner: keep
                // everyone at home); it still counts as a far invader for
                // the alert, so civilians are called in
                if (u->flags1.bits.active_invader || u->flags1.bits.marauder)
                    pop.invaders_far++;
                found = pop.military_cancel_attack_order(out, u, "out past the fort: the army stays home") || found;
            }
            else if (u->profession == df::profession::THIEF && !Units::isOwnCiv(u))
            {
                // a goblin thief / child snatcher, now seen: the owner put
                // every squad on it at once (they run for the map edge with
                // a child or loot, so one squad is too slow)
                found = pop.military_all_squads_attack_unit(out, u, "thief or child snatcher") || found;
            }
            else if (race && race->flags.is_set(creature_raw_flags::HAS_ANY_MEGABEAST))
            {
                found = pop.military_great_beast(out, u, "primary antagonist: megabeast", gathered && beast_in_fort(*this, u)) || found;
            }
            else if (race && race->flags.is_set(creature_raw_flags::HAS_ANY_SEMIMEGABEAST))
            {
                found = pop.military_great_beast(out, u, "primary antagonist: semi-megabeast", gathered && beast_in_fort(*this, u)) || found;
            }
            else if (race && race->flags.is_set(creature_raw_flags::HAS_ANY_FEATURE_BEAST))
            {
                found = pop.military_great_beast(out, u, "primary antagonist: forgotten beast", gathered && beast_in_fort(*this, u)) || found;
            }
            else if (race && race->flags.is_set(creature_raw_flags::HAS_ANY_TITAN))
            {
                found = pop.military_great_beast(out, u, "primary antagonist: titan", gathered && beast_in_fort(*this, u)) || found;
            }
            else if (race && race->flags.is_set(creature_raw_flags::HAS_ANY_UNIQUE_DEMON))
            {
                found = pop.military_great_beast(out, u, "primary antagonist: demon", gathered && beast_in_fort(*this, u)) || found;
            }
            else if (race && race->flags.is_set(creature_raw_flags::HAS_ANY_DEMON))
            {
                found = pop.military_all_squads_attack_unit(out, u, "antagonist: demon") || found;
            }
            else if (race && race->flags.is_set(creature_raw_flags::HAS_ANY_NIGHT_CREATURE))
            {
                found = pop.military_all_squads_attack_unit(out, u, "antagonist: night creature") || found;
            }
            else if (hostile_flier_over_fort(*this, u) && !flier_cooling(u))
            {
                // every crossbow squad (military_random_squad_attack_unit),
                // civilians indoors while it lasts -- unless it's an ordinary
                // animal (an agitated bird): the swap that stopped snake
                // lockdowns at Laudedmetal came back up to one for a bird
                if (Units::isGreatDanger(u) || Units::casteFlagSet(u->race, u->caste, caste_raw_flags::CAN_LEARN))
                    pop.flier_threat_at = abs_tick();
                found = pop.military_random_squad_attack_unit(out, u, "hostile flier over the fort") || found;
            }
            else if (close_threat(*this, u))
            {
                df::coord p = Units::getPosition(u);
                auto c = citizen_near(*this, p, 15, 3);
                std::string why = in_fort_dug(p) ? "dangerous creature inside the fort" : "dangerous creature close to " + AI::describe_unit(c);
                // An ordinary animal (no CAN_LEARN, not a great danger) gets a
                // squad, not a lockdown. Laudedmetal (314) spent most of the
                // summer under civilian alerts chained from agitated skinks,
                // adders, rattlesnakes and jumping spiders: 20 of 47 idle
                // beside 140 dig jobs, 160 dead without a slab, 44 unhappy.
                if (!Units::isGreatDanger(u) && !Units::casteFlagSet(u->race, u->caste, caste_raw_flags::CAN_LEARN))
                {
                    if (pop.wildlife_threat_at < 0 || abs_tick() - pop.wildlife_threat_at > 1200)
                        debug(out, "[MILITARY] " + why + ": " + AI::describe_unit(u) + stl_sprintf(" at %d,%d,%d: a squad goes, civilians keep working", p.x, p.y, p.z));
                    pop.wildlife_threat_at = abs_tick();
                    found = pop.military_random_squad_attack_unit(out, u, why) || found;
                    continue;
                }
                if (pop.close_threat_at < 0 || abs_tick() - pop.close_threat_at > 1200)
                    debug(out, "[MILITARY] " + why + ": " + AI::describe_unit(u) + stl_sprintf(" at %d,%d,%d: every squad at home, civilians to safety", p.x, p.y, p.z));
                pop.close_threat_at = abs_tick();
                found = pop.military_all_squads_attack_unit(out, u, why) || found;
            }
            else if (Units::isOpposedToLife(u))
            {
                found = pop.military_random_squad_attack_unit(out, u, "undead") || found;
            }
            else if (is_invader_mount_flier(u))
            {
                // An invader's flying mount (see is_invader_mount_flier),
                // wherever it is on the map: civilians stay indoors from the
                // moment one is over the yard until the last one is gone (no
                // alert flip-flop as they drift out past the yard and back),
                // the army never musters for it, and a squad goes only when
                // it comes down to fight: in the fort, inside the defenses
                // or at a dwarf. Otherwise any kill order on it is dropped.
                df::coord p = Units::getPosition(u);
                static std::set<int32_t> mount_logged;
                if (mount_logged.insert(u->id).second)
                    debug(out, "[MILITARY] " + AI::describe_unit(u) + stl_sprintf(" at %d,%d,%d is an invader's flying mount: civilians indoors while it is about, no muster", p.x, p.y, p.z));
                int64_t now = abs_tick();
                bool alert_up = pop.flier_threat_at >= 0 && now >= pop.flier_threat_at && now - pop.flier_threat_at <= 600;
                if (alert_up || over_fort_yard(*this, p))
                    pop.flier_threat_at = now;
                bool down = in_fort_dug(p) || pop.inside_defenses(u) || AI::is_attacking_citizen(u) != nullptr;
                if (down && (pop.military_target_reachable(u) || pop.military_target_shootable(u, 15)))
                    found = pop.military_random_squad_attack_unit(out, u, "invader's flying mount came down to fight") || found;
                else
                    found = pop.military_cancel_attack_order(out, u, "invader's flying mount: no muster, no chase") || found;
            }
            else if (u->flags1.bits.active_invader || u->flags1.bits.marauder)
            {
                if (invader_flier_out_of_reach(*this, u))
                {
                    // An invader's flying mount that lost its rider (giant
                    // cave swallows after a goblin ambush, Chantedink 253)
                    // circles high over the yard for months: no soldier can
                    // walk to it or shoot it, so it never counted as a
                    // hostile flier (that test skips invaders) and raised no
                    // civilian alert, while it counted as an invader "still
                    // far off" and kept every squad mustered outside at the
                    // gate (battle stations / stand down 12 times in three
                    // game months). Every dwarf outside who saw it dropped
                    // its job ("Drink: Interrupted by a giant cave swallow",
                    // 302 in one gamelog slice, 1036 pickup-equipment
                    // cancels): 33 citizens died of thirst beside 5800
                    // drinks. Now: civilians indoors while it is over the
                    // fort (the Safety burrow holds the drink), no muster,
                    // no kill orders.
                    static std::set<int32_t> flier_logged;
                    df::coord p = Units::getPosition(u);
                    if (flier_logged.insert(u->id).second)
                        debug(out, "[MILITARY] " + AI::describe_unit(u) + stl_sprintf(" at %d,%d,%d is an invader flier no squad can reach or shoot: civilians indoors, no muster", p.x, p.y, p.z));
                    if (over_fort_yard(*this, p))
                        pop.flier_threat_at = abs_tick();
                    found = pop.military_cancel_attack_order(out, u, "invader flier out of reach") || found;
                    continue;
                }
                // In flight (flags1.projectile): a prisoner thrown down the
                // execution pit, or anyone falling. While it falls its tile
                // is open air (walk group 0), so shut_in_pocket said no and
                // it counted as an invader still far off: Chantedink
                // 270-06-14 two prisoners went down the pit ~20 ticks apart
                // and the second one, mid-fall, raised "battle stations ...
                // while 1 invaders approach" (the whole army on Ready, 38
                // outside uniform pieces forbidden for two days) 115 ticks
                // before it was logged "shut in a pocket" at the bottom
                // (ralph run 247). Judge it when it lands; keep its orders
                // as they are meanwhile (no cancel, so no churn).
                if (u->flags1.bits.projectile)
                    continue;
                if (shut_in_pocket(u))
                {
                    static std::set<int32_t> pocket_logged;
                    if (pocket_logged.insert(u->id).second)
                    {
                        df::coord p = Units::getPosition(u);
                        debug(out, "[MILITARY] " + AI::describe_unit(u) + stl_sprintf(" at %d,%d,%d is shut in a pocket it can't leave: no muster, no kill orders", p.x, p.y, p.z));
                    }
                    found = pop.military_cancel_attack_order(out, u, "shut in a pocket it can't leave") || found;
                    continue;
                }
                // Siege doctrine: hold the gate. Out past the curtain wall
                // the squads only go when they clearly outnumber the invaders
                // (2 to 1); otherwise they stand just inside the gate and
                // fight whatever comes through, and the bolt throwers shoot
                // the rest. 111 of 149 goblin kills at Channelevened were
                // outside the wall; at Wetpage 105 soldiers chased a siege
                // back and forth through the gate and 23 came back.
                int32_t soldiers = 0, invaders = 0;
                pop.army_outnumbers(soldiers, invaders);
                const bool charge = gathered; // owner Q31: gather at the entrance, then attack everything
                if (pop.outside_defenses(u) && !charge && !soldier_engaged(u))
                {
                    pop.invaders_far++;
                    found = pop.military_cancel_attack_order(out, u, stl_sprintf("invader outside the curtain wall: holding the gate (%d soldiers, %d invaders)", int(soldiers), int(invaders))) || found;
                }
                else if (invader_close(*this, u, charge) || pop.inside_defenses(u))
                {
                    // still a battle: battle_stations must not stand the
                    // squads down while they chase it (they did, after 8
                    // passes with invaders_far 0, and the next pass's
                    // "still far off" cancel called them back)
                    pop.invaders_fought++;
                    found = pop.military_all_squads_attack_unit(out, u, u->flags1.bits.marauder ? "marauder (murder ball)" : "active invader (murder ball)") || found;
                }
                else if (invader_keep(*this, u, charge))
                {
                    // already being chased and still near: keep the orders
                    // as they are (no new squads, no cancel); it still counts
                    // for the alert and the muster like a far invader
                    pop.invaders_far++;
                }
                else
                {
                    pop.invaders_far++;
                    found = pop.military_cancel_attack_order(out, u, "invader still far off: holding at the muster point") || found;
                }
            }
            else if (u->flags2.bits.underworld)
            {
                found = pop.military_random_squad_attack_unit(out, u, "underworld creature") || found;
            }
            else if (u->flags2.bits.visitor_uninvited)
            {
                found = pop.military_random_squad_attack_unit(out, u, "uninvited visitor") || found;
            }
            else if (agitated_over_fort(*this, u) && !(is_flier(u) && flier_cooling(u)))
            {
                found = pop.military_random_squad_attack_unit(out, u, "agitated creature over the fort") || found;
            }
            else if (auto hunter = is_hunting_target(u))
            {
                found = pop.military_cancel_attack_order(out, u, "hunting target of " + AI::describe_unit(hunter)) || found;
            }
            else if (auto citizen = u->flags2.bits.roaming_wilderness_population_source && near_fort(*this, u) ? is_attacking_citizen(u) : nullptr)
            {
                found = pop.military_random_squad_attack_unit(out, u, "attacking citizen: " + AI::describe_unit(citizen)) || found;
            }
        }
    }
    return found;
}

// "ai threats": what tag_enemies would do about each creature in view right
// now (read-only)
void AI::describe_threats(std::ostream & os)
{
    int64_t now = abs_tick();
    os << "civilian alert: " << (plotinfo->alerts.civ_alert_idx > 0 ? "ON" : "off")
       << "; close threat last seen " << (pop.close_threat_at < 0 ? std::string("never") : stl_sprintf("%lld ticks ago", (long long)(now - pop.close_threat_at)))
       << "; hostile flier last seen " << (pop.flier_threat_at < 0 ? std::string("never") : stl_sprintf("%lld ticks ago", (long long)(now - pop.flier_threat_at))) << "\n";
    int32_t ranged = 0, home = 0;
    for (auto sqid : plotinfo->main.fortress_entity->squads)
        if (auto sq = df::squad::find(sqid))
            if (sq->assigned_army_controller_id == -1)
            {
                home++;
                if (!sq->ammo.ammunition.empty())
                    ranged++;
            }
    os << stl_sprintf("squads at home: %d (with ammo: %d)\n", home, ranged);
    // great beasts (hidden ones too: a dry run of what happens when it shows)
    int32_t armed_ranged = 0;
    for (auto sqid : plotinfo->main.fortress_entity->squads)
        if (auto sq = df::squad::find(sqid))
            if (sq->assigned_army_controller_id == -1 && !sq->ammo.ammunition.empty() && pop.squad_armed(sq) && pop.squad_has_bolts(sq))
                armed_ranged++;
    for (auto u : world->units.active)
    {
        if (Units::isDead(u) || Units::isOwnCiv(u) || u->flags1.bits.caged || u->flags1.bits.chained)
            continue;
        auto race = df::creature_raw::find(u->race);
        if (!race || !(race->flags.is_set(creature_raw_flags::HAS_ANY_MEGABEAST) || race->flags.is_set(creature_raw_flags::HAS_ANY_SEMIMEGABEAST) ||
            race->flags.is_set(creature_raw_flags::HAS_ANY_FEATURE_BEAST) || race->flags.is_set(creature_raw_flags::HAS_ANY_TITAN) ||
            race->flags.is_set(creature_raw_flags::HAS_ANY_UNIQUE_DEMON)))
            continue;
        df::coord p = Units::getPosition(u);
        bool hidden = Maps::getTileDesignation(p) && Maps::getTileDesignation(p)->bits.hidden;
        bool wounded = Population::beast_badly_wounded(u);
        bool reach = pop.military_target_reachable(u);
        os << "GREAT BEAST " << AI::describe_unit(u) << stl_sprintf(" at %d,%d,%d%s: blood %d/%d, %d wounds; ", p.x, p.y, p.z, hidden ? " (hidden)" : "",
            u->body.blood_count, u->body.blood_max, int32_t(u->body.wounds.size()))
           << (!reach ? "not reachable: no orders" :
               stl_sprintf("%d crossbow squads shoot it; melee squads ", armed_ranged) + std::string((wounded || armed_ranged == 0) ? (wounded ? "go in (badly wounded)" : "go in (no archers)") : "hold at home until it is badly wounded"))
           << "\n";
    }
    int32_t n = 0;
    for (auto u : world->units.active)
    {
        if (Units::isDead(u) || Units::isOwnCiv(u) || !Units::getPosition(u).isValid() || unit_tile_hidden(u))
            continue;
        bool fl = hostile_flier_over_fort(*this, u), ct = !fl && close_threat(*this, u);
        bool danger = !harmless_guest(u) && dangerous_creature(u);
        if (!fl && !ct && !danger)
            continue;
        df::coord p = Units::getPosition(u);
        int32_t holders = 0;
        for (auto sqid : plotinfo->main.fortress_entity->squads)
            if (auto sq = df::squad::find(sqid))
                for (auto o : sq->orders)
                    if (auto k = strict_virtual_cast<df::squad_order_kill_listst>(o))
                        if (std::find(k->units.begin(), k->units.end(), u->id) != k->units.end())
                            holders++;
        auto c = citizen_near(*this, p, 15, 3);
        os << AI::describe_unit(u) << stl_sprintf(" at %d,%d,%d", p.x, p.y, p.z)
           << ": " << (fl ? "HOSTILE FLIER over the fort -> every crossbow squad + civilian alert" :
                       ct ? "CLOSE THREAT -> every home squad + civilian alert" : "dangerous, not close (normal rules)")
           << (in_fort_dug(p) ? "; in fort-dug space" : "") << (c ? "; a citizen within 15 tiles" : "")
           << (defending_citizens(*this, u) ? "; attacking our dwarves (fought past the home box)" : "")
           << (pop.military_target_reachable(u) ? "; reachable" : "; not reachable") << stl_sprintf("; held by %d squads", holders) << "\n";
        n++;
    }
    if (!n)
        os << "no dangerous creature in view\n";
}

df::unit *AI::is_attacking_citizen(df::unit *u)
{
    // Plain loops instead of nested lambdas: MSVC 19.44 fails on the
    // lambda-in-lambda form here with C2011 (lambda class redefinition).
    for (auto act_id : u->activities)
    {
        auto act = df::activity_entry::find(act_id);
        if (!act)
            continue;
        for (auto event : act->events)
        {
            auto conflict = virtual_cast<df::activity_event_conflictst>(event);
            if (!conflict)
                continue;

            df::conflict_sidest *unit_side = nullptr;
            for (auto side : conflict->sides)
            {
                if (std::find(side->unit_ids.begin(), side->unit_ids.end(), u->id) != side->unit_ids.end())
                {
                    unit_side = side;
                    break;
                }
            }
            if (!unit_side)
                continue; // Not in their own fight?

            for (auto enemy_side : unit_side->enemies)
            {
                if (enemy_side->conflict_level < df::conflict_level::Lethal)
                    continue;
                df::conflict_sidest *side = nullptr;
                for (auto s2 : conflict->sides)
                {
                    if (s2->id == enemy_side->id)
                    {
                        side = s2;
                        break;
                    }
                }
                if (!side)
                    continue;
                for (auto enemy_id : side->unit_ids)
                {
                    auto enemy = df::unit::find(enemy_id);
                    if (enemy && Units::isSane(enemy) && Units::isCitizen(enemy))
                        return enemy;
                }
            }
        }
    }
    return nullptr;
}

df::unit *AI::is_hunting_target(df::unit *u)
{
    for (auto c : world->units.active)
    {
        if (Units::isSane(c) && Units::isCitizen(c) && u->job.current_job && u->job.current_job->job_type == job_type::Hunt && c->job.hunt_target == u)
        {
            return c;
        }
    }

    return nullptr;
}

bool AI::is_in_conflict(df::unit *u, std::function<bool(df::activity_event_conflictst *)> filter)
{
    for (auto id : u->activities)
    {
        if (auto act = df::activity_entry::find(id))
        {
            for (auto event : act->events)
            {
                if (auto conflict = virtual_cast<df::activity_event_conflictst>(event))
                {
                    if (!filter || filter(conflict))
                    {
                        return true;
                    }
                }
            }
        }
    }

    return false;
}
