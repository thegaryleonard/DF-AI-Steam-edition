# Fix plan (the hourly loop's backlog, see docs/RALPH.md)

Rank: system conflicts first, then systems not doing their job, then fort
harm with no system cause found yet (owner's rule: fort health is the
system-health indicator; see docs/RALPH.md step 3). One item per run. Each item: what's wrong (with a number), the
probe that shows it, and what "fixed" looks like.

## Open

87. **"Make bone crafts: Needs unrotten bone body part" is the top live
  cancel (run 335 found it, not probed).** Sculpturebells, last 44000 gamelog
  lines: 2701 (steady, ~110 per 1000 lines), 41 of the 219 lines after
  121-120850. Next: which order posts them (`manager_orders.all` MakeCrafts
  with material_category bone: one-time df-ai queue_use(bone) vs a Daily
  standing order, and its conditions), free bones in the fort group (DF's
  reagent: `matchesRoot`), then hold it like 86 if it is ours.
  Run 338 (offline, laptop down): the poster is the OWNER'S Daily
  "bone crafts" entry in supervisor/standing-orders.json (gate GreaterThan
  10 [unrotten bone body_part]); df-ai's C++ queues bone only as crossbows or
  training bolts (stocks_queue.cpp), and C++ hold_input_orders only touches
  one-time orders, so a fix belongs in dfai-standing-orders.lua beside its
  plain-stone hold (stone_hold/plan_release): hold while free reachable
  bones < 10. Hypothesis (unproven): the gate counts bones DF can't use
  (sealed pit landing, dump-marked, forbidden, outside the walk group).
  Ready probe (read-only, 3 s budget): scratch r338/r338bone.lua - per-flag
  bone counts, walk-group histogram, the order's state, posted jobs.

83. **Safe water for a beast-lake fort: sealed sump beside the lake (owner
  Q30 answer, run 332; design done, build waits for Q32).** Owner: "need a
  well improvement design or a water pump stack ... this well business is
  eating cycles". Design in docs/water-sump.md: (A, recommended) a 3x3, 2-level
  cistern dug in solid rock at the lake's level, filled by gravity through a
  1-tile inlet with a lever floodgate that is CLOSED while any great danger,
  hostile or wild creature is within 15 tiles / 3 z of the inlet (closed by
  default; same-tick check before opening), wells over it in a new closed
  shaft, a stair out of the tank; old low wells come down and their column is
  floored. (B) a ~28-pump stack (~300 power, 8-15 windmills). Sculpturebells
  survey (r332s.lua, read-only): solid rock x63-67 y12-14 (+x63-65 y15)
  z121-128 beside lake water at 65,17 / 67-69,16 (z122, 4-5/7); cistern
  63-65,13-15 z121-122, inlet 65,16, shaft 64,13. Next step (allowed before
  the answer): `dfai-wellshaft sump find` dry run that prints site, inlet,
  shaft and gate tiles for any fort (rock-only footprint and wall ring, no
  feature_local tile, no aquifer). Generic rule: no new well over a cavern
  lake; build the sump there. Done = the 4 low wells over the open column
  are gone, wells over the sealed tank serve, and 0 shaft sightings /
  falls over a game year. Supersedes the remaining well half of 77.
  Run 333: the dry-run finder is in (Lua, deployed md5 99d831f5):
  `dfai-wellshaft sump [X Y Z]` (default: the water under our shaft)
  searches 12 tiles round the lake point for a 3x3 cistern whose 5x5x4 box
  (ring, roof, floor) is natural rock with no cavern/aquifer tile and no
  planned room, an inlet ring tile with 6+ cavern-lake tiles beside it, and
  a well + escape-stair column pair sealed in rock up to a fort floor (no
  planned column), cost = shaft height + distance; bounded at 3 s. Live
  (0.44 s): cistern 63-65,12-14 z121-122, inlet 63,11,122 (7/7 lake water at
  63,10), well 64,12 level 161 + stair 64,13, sealed shaft 37 levels
  (124-160), 13 candidate sites, Echocankers 75 tiles off. Map slice r333s
  confirms rock all round x62-66 y11-15 z120-123. Builder still waits for
  Q32.

78. **The farm-house roof guns never fire in a raid: siege operators are
  civilians, and df-ai's civilian alert keeps them in the Safety burrow,
  which holds only the indoor fort (run 325, system conflict: dfai-farmhouse
  guns vs Population::civilian_alert; needs the owner, Q31).**
  Sculpturebells: 5 of 5 bolt throwers stand on the farm-house roof at
  70-74,57-65,169, 28 tiles from the gate 42,62,168 across open yard, and
  outside the planned curtain-wall box (21,41..63,83). Two ambushes since
  they were built (gamelog lines 533337 and 552297 of the last 40 MB): 44
  "Fire bolt thrower: Forbidden area" cancels by civilians (siege operator,
  milker, bowyer ...), 0 shots by a roof gun (the only 2 bolt-thrower kills
  in that slice came from dfai-bunker's guns). The roof IS reachable (gate,
  yard, door, stair and roof all in walk group 383 with every citizen), and
  0 of 180 house+roof tiles are in Safety (the flood covers indoor tiles and
  leaves the doorways out). No code can fix this without a choice: putting
  the house and its path in the shelter sends civilians across ~28 tiles of
  open yard during a raid. Run 325 (Lua, deployed md5 3a7e7b42): status now
  says "(N unmanned: the civilian alert keeps the operators indoors)" while
  an alert is up (check verified on the live burrow: 5 of 5 guns outside
  Safety; the line itself shows only at the next alert). Probe: r325f.lua
  (engines, groups, Safety), r325b.sh (gamelog bolt-thrower lines).

77. **A miner fell down a low well into the forgotten-beast lake and was
  killed (run 323, harm from runs 318-319's low wells; needs the owner, Q30).**
  Sculpturebells 115-29640: Mafol (Miner) on the shaft stair 66,17,131,
  "Clean self: Interrupted by a forgotten beast" (Kivish on 133 the same
  tick); 180 ticks later "The miner's lower body takes the full force of the
  impact" at 65,17,122 = the bottom of the well column, in the lake; struck
  down there by Strikesinks (itself killed later by Submergedcoast; Holeevil
  and Submergedcoast still live in that lake). So run 319's GUARD (3 closed
  rock levels between the wells and the cavern) does not help: the well
  column itself is the fall path, straight into the lake. Reports
  112-387k..115-177k: 10 "Interrupted by a forgotten beast" on the shaft
  stair (z130-145), i.e. the beasts are seen down the column every few game
  weeks. The stair tile beside each low well has NO other open side tile
  (walls round 66,17 and 65,17), so a startled dwarf's only side step is the
  hole. No cover keeps the well working: hatches, floor bars and grates
  between a well and its water block it (wiki Well). dfai-hospital-water has
  also ordered a hospital at 66,17,130, beside the same column (the only
  water on the map). Options in Q30. Probe: r323i.lua (shaft interruptions
  from reports), r323r.lua (one dwarf's report trail with positions).

  Run 327: 3 MORE dead the same way in 117 (Sodel, chief medical dwarf,
  03-28; Adil, Farmer, drowned 04-23; Rovod, Recruit, 06-09): each was
  interrupted at the shaft (two on "Fill pond" = df-ai's farm irrigation
  fetching buckets from the low wells, Rovod on "Clean self" at 66,17,148
  when a troll got in) and was next found at z122-125 in the lake.
  Shaft reports 114-304k..117-176k: beast interruptions Fill pond 12,
  Clean self 10, Store item 3, Give water 2; 9 "impact" landings at the
  bottom. Map column: 65,17 was OPEN AIR from the top (164) down past the
  four wells (129-132) to the lake (122), beside every step of the stair
  66,17: dfai-wellshaft took the top well down and floored only its hole,
  so 31 dead levels (133-163) of hole stood beside the stair. Fix (Lua,
  not the Q30 tradeoff: those levels serve no well): low_wells step 5
  floors the column from the highest low well +1 to the top -1, 4 at a
  time, once every low well stands; the column under the wells stays open
  for buckets. DEPLOYED md5 d96f24f3: "4 floor(s) ordered, 27 level(s)
  still open". Verify: all 31 levels floored (status line back to "the
  fort drinks from 4 low wells"), no more falls from above 132. The
  well levels themselves and irrigation drawing from beast water stay
  with Q30 (updated).
  Run 328: flooring DONE: column 65,17 open only at 123-132 (lake and the
  four wells) and 168-170 (above ground); status back to "the fort drinks
  from 4 low wells"; no citizen death since 117-06-16 (date 118-25510).
  The "no falls from above 132" half waits a few game months.
73. **A forgotten beast inside the fort killed 5 dwarves in 20 days while
  the melee squads held back for the archers (run 321, fort harm, cause not
  proven).** Sculpturebells 113-10-13: Ibruk Gnarledmine reached z158;
  df-ai "crossbow squads shoot it; melee squads hold at home until it is
  badly wounded", 4 crossbow squads ordered. Dead 113-10-19..10-27 at
  17-43,66-79,158: Vucar (Wrestler), Kadol (Scholar), Avuz (Doctor), Tosid
  (Miner), Udil (Siege Operator); no "badly wounded: melee in" line; the
  beast was killed 11-02 by Ablel Windygolds with a bone scepter. Open
  questions: did the archers ever shoot (bolts in quivers then: run 315 saw
  0), and should melee go in when the beast is INSIDE the fort among
  civilians (owner's rule was written for beasts kept out). Probe at the
  next one: per crossbow squad quiver bolts, members' path.dest vs the
  beast, gamelog "bolt strikes" lines. Owner's call if the rule changes.

67. **A riverless fort can't farm past its first soil plots: every planned
  stone farm plot waits "for irrigation (0/9)" (run 316, system not doing
  its job; needs a bigger Lua change).** Sculpturebells 110-237k, 111
  citizens: 5 FARM_PLOT buildings (18 food tiles a season), `ai report`
  "Remaining Farm Plots" 24 construct_farmplot tasks all "waiting for
  irrigation (0/9)"; bucket_water_available() is false (no water source,
  no well over water). It turns true once dfai-wellshaft's 65,17 well is
  built (20 of 39 levels to go at 00:02; the check counts any finished well
  over water). Root for the next riverless fort: dfai-wellshaft's
  find_site needs an EXISTING fort floor straight over the water, so a fort
  whose floors don't lie over the lake gets no shaft for years (here it
  started only in 109, three years in). Design (not built): a fallback pass
  that lets the well tile be rock at the end of a straight tunnel of up to
  12 rock tiles from a fort floor (stair off the tunnel axis so walling it
  keeps the well reachable; tunnel + well tile dug as a 'tunnel' phase
  before 'dig'); keep the scan cheap (fort floors with a rock neighbour
  only). Probe now: `dfai-wellshaft status`; after the well: irrigation
  ponds filling and FARM_PLOT count rising.
  Run 317 (111-148k): the 65,17 well is finished ("the fort has a well
  over water that lasts (65,17 level 164)") and `ai report` now shows 18
  "; irrigating" lines in pond reasons (the rest "waiting its turn"); FARM_PLOT still 5.
  This fort unblocks itself; the tunnel fallback for the NEXT riverless
  fort stays open. Half the planned plots are cloth: see 68.

(65 moved to Waiting to verify, run 312.)

66. (DONE run 324: both generic01_dininghall templates now list furniture
  23-38 in the hall's layout, a 20-table hall; `tools/bpcheck.py` reports 0
  errors, generic01 and tlg01 3/3 sims; untested in game, no generic01 fort)
  (low, noise) **bpcheck reports 2 load errors in generic01 (run 313):**
  "generic01_dininghall/north|south + generic: furniture 23: not included
  in any room layout". generic01 is not installed on the game host (only
  tlg01), so no fort is hit; fix the template (or its generator) when a
  run has time, then re-run `tools/bpcheck.py`.

65-old. **Mid-beast stand-downs: "stand down: squads back to staggered
  training" x5 and "army of N is over its N best fighters: N go back to
  their trades" x5 between 105-11-25 and 12-03 while forgotten beast Oggez
  was killing dwarves inside the fort (run 311, likely system conflict).**
  battle_stations passes best_fighters only when !all_hands, so
  great_danger must have read false at those passes: the beast probably
  flips in and out of the great-danger/close test (hidden, or
  close_to_fort). Probe first: the 10 lines' timestamps vs the beast's
  position/hidden flag; `ai threats` every ~8 s for a few minutes while a
  beast is in. Fix with a looser keep test (once a great beast is fought,
  keep all hands until it is dead or off the map). A second beast (Tob
  Deepmine the Pulpy) arrived 12-03.

64. (DONE run 321: confirmed after the 06:22 swap, see Done)
  **The same civilian is recruited into a squad every game day with no
  dismiss line (run 309, system conflict, writer not found).** Furynet
  df-ai.log: "Recruiting new squad member: Ustuth Lolormubun, Clothier" 58
  times (daily through 102-11..12, no "Creating new squad" or "disbanded"
  then), Kikrost/Dishmab/Zutthan (Miners) 29-37 each; gamelog "X has become
  a Recruit." then "X has become a Clothier/Peasant." on the next lines (~900
  Recruit lines in the last 80000). Not dfai-tantrum-guard (0 benched in
  its Furynet log), not a disband (none 102-10..12). Next: on the next
  repeat, watch one such dwarf every 10 ticks (military.squad_id, squad
  position occupant) to see who clears it; candidates: DF refusing the
  add (Military::addToSquad on a position DF then drops), dfai-holiday's
  squad_position code, the tool-crew rule (miners).
  Also seen at 104-06 (not churn yet, just noted): "[STOCKS] containers
  allowed on 1 stockpiles" every game day.
  Run 310: not seen since the run-309 swap: 104-04-13..105-04, every one
  of ~59 recruit lines names a different dwarf (pop 73 -> 104, 80
  soldiers). Likely the same create/disband loop (a disbanded squad's
  members re-drafted into the new one). Kept open one more day as a
  watch; close if a recruit name repeats 0 times by run ~320.

61. (watch) **Squad-equipment store jobs are back with the owner's shared
  barracks: 62 StoreSquadEquipmentItem jobs, all AMMO, 0 worked (run 304;
  owner rule, not a bug yet).** one_shared_barracks (watch-lessons, owner
  rule) gives every squad squad_eq in the main barracks 13282 (mode 15)
  and skips no_squad_eq_storage. DF never works those jobs (wiki Barracks,
  bug 1445; run 257 A/B), and a stack held by one can't be picked up.
  Chantedink 284-263k..272k: 11-45 such jobs in six samples, 0 worked;
  at 272k 62, all AMMO. Harm now: none seen, 10 of 10 soldiers with a
  ranged weapon have bolts in the quiver (squads 35/38 hold 76/74
  assigned stacks). Probe (r304s): quivers with bolts / ranged soldiers
  and the job count. Reopen (ask the owner, Q&A) if quivers drop below
  ~3/4 or the job count passes ~150: the lever is squad_eq off in the
  shared barracks (no_squad_eq_storage) while Sleep/Train/Indiv stay.

62. (FIXED run 330, waiting to verify: restart() now tests the
  planned-restart file BEFORE the load-crash check and books no load crash
  for a planned stop; offline mock test: planned stop 5 min after a load ->
  0 crashes booked + relaunch, unplanned -> 1 booked. Deployed to the
  laptop md5 4dc185ba, supervisor restarted 17:22 (one process). The other
  session's launch_via_steam hunks stay uncommitted, untouched; only this
  hunk committed. Verify at the next swap that comes < 10 min after a load:
  no "load crash" line before "planned restart".)
  (low) **A plugin swap within 10 minutes of the last load counts as a
  load crash (run 304, our supervisor).** 2026-12-20 the owner session
  swapped at 08:26 and again at 08:36; the second stop came 9.5 min after
  the 08:27 load, so restart() ran note_load_crash before its
  planned-restart check: "load crash 1 on autosave 3", load_crashes.json
  n=1. Harmless at load_crash_limit 2 (the swap's fresh save was loaded,
  no time lost), but two quick swaps on one save would skip it for an
  older one. Fix: test the planned-restart file before note_load_crash.
  Not done this run: dfai_supervisor.py holds another session's
  uncommitted launch_via_steam hunks (deployed on the laptop already).

56. **Siege 277-09: the surviving squads fight unarmed (run 279, fort harm,
  cause not found).** 70 own dead in 5 days (62 squad-linked, 32 on
  outside tiles, most at 20-29,30-39,169-175 = the entrance stair), 20
  goblins killed; 59 citizens left (33 soldiers), 29 goblins INSIDE the
  fort group and 13 outside at 277-294k. Squads 35 (9 alive, 2 with a
  weapon) and 37 (8 alive, 1 with a weapon) hold no kill order
  (military_squad_attack_unit skips unarmed squads by design); only the
  1-3-member squads 38/39/47 hold kill lists. Melee weapons (r279w):
  1525 in inventories/containers, 111 forbidden (51 outside, our
  battlefield forbid), 0 loose in the fort's walk group, 608 loose
  unforbidden OUTSIDE it. Next: where those 608 lie (battlefield on
  goblin-held ground? a drained pocket?) and whether the 1525 include
  binned free stock the squads could equip (uniform assignment vs stock);
  references/military-equipment.md first. Owner's Q24 (a) stance stays.
  Run 280 (277-354k): the fort is falling (2 citizens left, 130 own dwarf
  deaths this year, squads 35/37 now empty), so this can't be probed live
  any more. Correction to run 279: re-counted with a citizen's walk group
  (r280w), 1239 unassigned melee weapons sat in BINS inside the fort group
  and 427 loose on its floors (run 279's "0 loose in the fort group" used
  another reference); only 79 loose unforbidden outside (52 at the pit
  bottom z158). So stock was there: the open question is why squads
  35/37 had so few weapons ASSIGNED (squad_armed counts assigned too, and
  Zon's Squad logged "has no weapons: off duty" 09-17). Probe at the
  first "has no weapons" line in the next fort: per member, weapon-spec
  assigned ids, weapon_usable_by on them, free binned weapons of that
  spec. Lua: the spec list is `pos.equipment.uniform[cat]` (no
  `pos.uniform`), and squad_uniform_spec has no `item_filter`: read
  `df.squad_uniform_spec._fields` first. Run 282: also run DFHack's
  read-only `uniform-unstick --all` then (no options = report only): it
  lists items claimed by two soldiers and wrong worn items, which would
  show whether DF dropped the weapon assignments itself.

55. **Pig tail / cave wheat seeds down again: free pig tail 0, cave wheat
  21 (run 278; run 277 had 141 / 139 "free" by seedwatch).** Seed items
  of pig tail: only 2 left (planted); no seeds in recent meals (39 seed
  ingredients in the newest 400 meals, none pig tail; kitchen excludes
  all five underground crops), none at the depot. But 4211 pig tail and
  1154 cave wheat PLANTS lie free: seeds come back only when plants are
  processed / milled / brewed, and during this caravan almost nobody
  works a workshop (caravan haul item under Waiting). ProcessPlants order 16520 29/30 left.
  (Run 278's job counts for these were taken with `ipairs` over the
  linked job list and read 0: void; re-count with utils.listpairs.)
  Probe after the caravan leaves: ProcessPlants/MillPlants jobs worked,
  free pig tail seeds rising; if not, why df-ai's process-plants
  orders don't cover 4000 pig tails.
  Run 279: the caravan has left (plotinfo.caravans empty), but a siege
  holds the civilian alert since 277-09-16, so labor probes are void again;
  free pig tail 5, cave wheat 21 (plants 4161 / 1179). Re-probe after the
  stand-down.
  Run 287 (279-06, alert 0, no holiday): pig tail seeds 2 free / 2
  planted, plants 4146; cave wheat 11 / 21, plants 1160. Cause found: the
  4 farmer's workshops each hold PROCESS_PLANT_TO_BAG first and nobody
  works it (half the civilians are replanting 144 tiles of plump helmet
  with 17226 on hand), so ProcessPlants is never posted. Fix built (see
  Waiting: food plots replant a crop the fort can't use); re-probe after
  that swap.
  Run 303 (284-181k, at work, 15 min after a reload): ProcessPlants 4 /
  PROCESS_PLANT_TO_BAG 4 / MillPlants 8 jobs, 0-1 worked; 71 of 72
  citizens hold PROCESS_PLANT and MILLER, no workshop profile limits,
  but 44 of them were on StoreItemInBarrel at that moment (DFHack
  prioritize defaults: do_now for food hauls). Pig tail cancels 0 since
  spring 284 (sweet pod 17, rock nuts 13). Re-sample over ~10 minutes
  before blaming the barrel hauls.
  Run 304 (284-263k..272k, six samples ~75 s apart, at work): barrel
  hauls 9-14 (was 44); MillPlants 0-3 of 8 worked, PROCESS_PLANT_TO_BAG
  0-2 of 4, ProcessPlants 0-1 of 4: worked now and then, not never. Free
  pig tail seeds 14-16 (2 in run 287), cave wheat 9. The hauling backlog
  (StoreItemInStockpile 88-168, ~10 worked) is the bigger queue now.
  Keep open; re-probe free seeds next season.
  Run 305: Chantedink retired (owner, new world region4, fort Furynet):
  this probe is void until Furynet grows pig tail / cave wheat.

51. **Agitated wildlife never stops: surface irritation 95400 (run 218,
   fort harm; cause found, owner's call RALPH Q23).** Chantedink 262:
   savagery 66, `plotinfo.outdoor_irritation` 95400 vs
   `main.custom_difficulty` wild_irritate_min 2000 / wild_sens 10000 (=100%
   of wildlife groups agitated) / decay 500 a year; autochop 1893 trees
   felled (df-ai's dfhack_handoff), 3 accessible trees left. 5 agitated
   giant bluejays alive, 26 dead; 3 citizens killed by agitated wildlife in
   262 (2 pygmy mammoths, 1 bluejay inside barracks 13282 at 32,75,174,
   t265541); "Interrupted by" top cancels in the last 15 MB of gamelog:
   bluejay 556, raven 394, pygmy mammoth 64, giant firefly 61. Bluejay
   orders 262-08/09: 142 "hostile flier" orders + 128 let-gos, a flock
   (per-bird cooldown working, not churn). DFHack `agitation-rebalance`
   (not enabled; status read-only) resets the counter to the minimum when
   an agitated group arrives (RESEARCH 2026-12-15). Options in Q23: (a)
   enable its surface part for every fort (onMapLoad, `disable cavern`,
   `disable cap_invaders` (it removes units), check `auto_preset` first:
   it rewrites difficulty settings), (b) df-ai budgets surface felling in
   savage biomes (autochop max logs / burrow), (c) both, (d) leave. Probe:
   r218a.lua (savagery, counter, settings) and gamelog interrupts per slice.

49. **Second siege in a game season: 73 own dwarves dead, 63 to goblins,
   vs 32 goblins killed and 118 caged (run 215, review).** Chantedink
   261-10-08..10-12 (df-ai.log slice after the last Planning complete):
   "155 soldiers against 42 invaders: clearly outnumbered, the squads go
   out" (10-08:0999), civilian alert + battle stations (10-08:1035),
   119 invaders by 10-09; ~2200 "Ordering squad X to kill Y: marauder
   (murder ball)" lines on 10-08/09 (each target logged 4-6 times for the
   same squad name: re-ordering churn or two squads named alike - "Tun's
   Squad" appears twice; check before calling it churn); alert lifted
   10-17. Dead (r215v, hf SQUAD/FORMER_SQUAD links): 59 soldiers, 14
   without a squad link (Recruits/Wrestlers/Marksdwarves likely fresh
   draftees, plus a Presser, Doctor, Furnace Operator, Planter and Pump
   Operator: 5 real civilians under the alert at 26-29,31-40,171-175 and
   one at the map edge 1,38,175). 40+ deaths lie at the WEST MAP EDGE
   (x 0-2, y 32-38, z175) and at 25-29,31-36,172-174. Gamelog: 53
   "Pickup equipment: Interrupted by a goblin ..." cancels (soldiers
   fetching uniform with goblins in reach), dwarf strikes on goblins 1047
   with a weapon, 177 unarmed, 3 bolts (Open 50). Leads, none proven:
   (a) the murder ball sends squads to the map edge where the army spawns
   (owner's rule says "however far off"; ask before changing), (b) the
   civilians' deaths: where is the Safety burrow vs 26-29,31-40,171-175,
   (c) gear pickup under fire. War losses are accepted by the owner; this
   item is about whether our systems fought each other.
   Run 220 (df-ai.log 261-10-08/09, 2484 murder-ball lines; probes r220s,
   r220b): NO re-order churn: 2112 distinct squad/target pairs, each
   ordered once (180 pairs twice and 3 four times = the two squads both
   named "Tun's Squad"); each squad got ~138 targets as new invaders came.
   The 14 "no squad link" dead are 11 squad leaders (their names are the
   squads' names: Ustuth, Ilral, Oddom, Sarvesh, Reg, Kubuk, Id, Tun,
   Stukos, Catten, Dobar; mostly x0-2 y32-38 z175, the west edge, outside)
   plus 3 real civilians who died INSIDE the Safety burrow under an
   entrance ramp: fixed as Waiting "Civilians sheltered in the fort's
   doorway". Left: lead (a) (squads sent to the map edge; owner's
   "however far off" rule) and (c) (gear pickup under fire).
   Run 222 (lead c, 263-378k..388k; probes r222g/r222b/r222t/r222f): of
   the 18 squads' assigned gear not worn (1726 items: 1154 worn), 47 items
   lie loose on OUTSIDE tiles, most on the siege-2 battlefield (x18-36,
   y17-36, z175) and the map edges, nearly all owned by militia captains
   (the Q7 off-map commuters) plus a few squad members; not forbidden.
   Gamelog: "cancels Pickup equipment: Interrupted by" 10902 lines in all,
   92 by goblins in the 343 newest (Wrestler 22, Recruit 21: soldiers still
   kitting up; 12 recruited 261-10-01, none mid-siege per df-ai.log), and
   since siege 2 only ~30 more, by agitated birds. Hand tests on one pair
   of outside pants (captain Cog, squad 37): unassigned (spec + position +
   items_assigned -> unassigned, update.pants) -> DF gave the SAME outside
   item to another soldier (squad 34 pos 4) within ~1300 ticks, so
   unassigning alone only moves the trip to someone else; unassigned AND
   forbidden -> not reassigned in 2959 ticks; restored (unforbidden).
   Fix design (C++, not built): in battle_stations while danger, uniform
   items lying loose on outside tiles are dropped from uniforms (as
   arm_soldiers drops weapons) and forbidden, ids kept so stand-down
   unforbids only those; needs reload safety (df-ai has no persistent
   store: a per-site file, or unforbid every forbidden loose outside
   uniform-type item at the first quiet stand-down after load). Harm is
   soft (no death tied to an outside fetch yet), so build only with the
   reload part; probe at the next siege: "Pickup equipment: Interrupted by
   a goblin" lines vs 92.
   Run 227: lead (c) BUILT (forbid-only, ids in DFHack site data for reload
   safety), see Waiting "Soldiers called out walk onto the battlefield".
   Run 251 (raid 271-05-05..08, 6 goblins + thief): 13 own dead, all
   soldiers (9 struck down at 18-22,46-54,174-175 on 05-06; 4 died of
   wounds 05-08/09 at 4-20,71-91,175, SW surface, credited to goblins
   already dead/caged; likely soldiers: their profession read as civilian because the
   stand-down batch changed it before "found dead"). Alert 05-05:0770 ->
   05-08:1170, battle stations, 124 outside pieces held: all as built;
   owner Q24 (a) stance. Note: hf FORMER_SQUAD entity_id 104 is the fort's
   entity, not a squad (runs 248/251 misread it as "squad 104").
   Left: lead (a), owner's call.

45. (CLOSED run 276: superseded, the game runs DFHack 53.18-r1 since run 269.) **DFHack 53.17-r2 (final) is out (2026-12-14; run 193 daily sweep).**
   We run 53.17-r2rc1. r2 adds (release notes) a second Textures fix:
   `deleteHandle` no longer frees a texture while the render thread may draw
   it (PR #6059, merged 2026-12-14), on top of rc1's #6045. Our item 41
   load crash (DF+0x7D690A under overlay_plug render, on rc1) is a Textures-
   under-render crash, so r2 may end it (unproven). Also: tailor counts
   pending orders, caravan tool speed-up. Updating is the OWNER's call
   (RALPH Q21). If yes: same path as run 142 (new build tree for tag
   53.17-r2, rebuild df-ai + dfai_missions + dfai_portrait, DFHACK_ZIP
   swap at a 6 h window with no invaders), then watch item 41.

42. **Six citizens strangled by other citizens in 5 game days, five of them
   lying in HOSPITAL beds (run 178, fort harm, no system cause found yet).**
   Chantedink 251-09-28..10-03 (ticks 301470-305725), all SUFFOCATE, each
   killer a different citizen (df-ai.log [RIP] + incident.criminal): Tobul
   (Planter) by Izum "Inkflanks" (Planter, "is throwing a tantrum!" at
   gamelog line 27429, the only tantrum in a 3 MB slice); Inkflanks by Iden
   "Knightrazors" (Bard); Zan (Furnace Operator) by Cerol "Fondledrocks";
   Shem (Planter) by Kosoth "Plaitwhipped" (Hammerdwarf); Rigoth (Doctor) by
   Morul "Wanehandle"; Izum "Paintomens" by Lor "Hammerquick". Victims'
   tiles: Beds in hospital zones 13176, 14903 (x2), 14906, 15097 and one
   plain floor (38,42,169). 4 of the 5 living killers are soldiers (squads
   45/46/47/51, ex-soldier planters); 3 were on Rest jobs (patients) at
   251-343k. Gamelog: a long wrestling brawl among civilians (planters,
   performers, clothier, baron, duke, captain of the guard; "having trouble
   breathing" x8, many vomiting = drunk) right before. Same shape as the
   233/234 drunk brawls (Q13, tavern keepers removed; 0-2 a year since 235),
   new twist: the fight carried into the hospitals. Lead to check (not
   proven): brawl participants wounded and carried into the SAME hospital
   keep their conflict and strangle the helpless patient in the next bed;
   our hospital steering (dry ones closed, wounded sent to the staffed one)
   would concentrate them. Next: read world.activities conflict events for
   the hospital tiles at the next brawl; count patients per hospital zone;
   check whether the [Crime] disorderly-conduct path (sheriff/captain) ran.
   Wiki Mental breakdown: a tantrum starts fist fights, and getting hurt adds
   stress (spiral). Fort stress now: Plaitwhipped 54652, others <21000.

41. (watch) **The swap's own quicksave crashed DF on every load again, now
   on DFHack 53.17-r2rc1 (run 167).** 10:22 swap (r167 build md5 88d99558):
   swap-plugin's quicksave "autosave 1" (128 files, whole) crashed DF twice
   ~25 s into loading (crash_2026-12-13-10-23-48 / 10-24-51: SIGABRT,
   MSVCP140 std::_Xlength_error <- DF+0x71F41 <- DF+0x1105F9D <- DF+0x7A4B9F
   <- DF+0x7D690A <- dfhack (getTexposByHandle+0xCA2, nearest export) <-
   overlay_plug+0x1B7EE render; no df-ai frame). The supervisor's load-crash
   fallback (run 128) worked: it loaded autosave 3 (10:16 quicksave) at
   10:26 with the NEW dll, which runs fine, so the plugin is not the cause.
   Lost ~8000 ticks (248-266344 -> 258434) and ~4 min of stream. Same
   shape as 2026-12-10 23:12 (also a swap quicksave, DF+0x7D690A under
   overlay render, then on r1); RESEARCH/remote-host said r2rc1's #6045 fix
   might end it: it did not. 2 of ~8 swap saves so far, 0 known periodic
   saves (but those are rarely loaded). Ideas, none tested: the swap stops
   DF ~15 s after the save settles - something written later (art images,
   region snapshot)? Compare the crashing save's files with the next good
   one (sizes per file) on the next repeat; try disabling the overlay
   plugin's render during load. Keep watching; report to DFHack only with
   the owner's OK (never post ourselves).
   Run 178: the 00:23 swap's save (taken right after the 00:22 supervisor
   quicksave) loaded fine first time: 2 crashing of ~9 swap saves.
  Run 310: a third time, on DF 53.18 / DFHack 53.18-r1: the run-309 swap
  (15:19) save crashed twice on load (crash_2026-12-20-15-20-28 and
  15-21-35, same SIGABRT _Xlength_error <- DF+0x7D930A <- overlay_plug
  +0x1B7EE render, no df-ai frame); the fallback loaded autosave 2 at
  15:22 with the new dll (run 309 missed these files and reported none).

39. **The owner's steel chain waits on flux (run 148, system not doing its
   job?).** Free bars 242-373930: iron 14, pig iron 7, steel 1; pig iron
   #9829 and steel #9830 (Daily) inactive, 0 jobs; gamelog "Make pig iron
   bars: Needs flux boulders" 16 in one 3.3 MB slice. The orders' third
   condition prints as "AtLeast 5 BOULDER" with no material (likely a
   FLUX reaction class), so DF judged 5 flux boulders on hand while the job
   found none it could use (reach? forbidden? in a bin?). Next: count
   limestone/dolomite/calcite/chalk/marble boulders by state and walk group;
   if none usable, df-ai mines a flux vein like mine_for_fuel_orders does
   coal (owner Q11/Q12: "mine and smelt bars ... keep digging").
   Also: "Forge steel X: Needs 1 steel bars" 32 in the newest slice (was
   848 at the top of the window): the 1 free steel bar lies outside the
   fort's walk group (run 141), so AtLeast 1 BAR STEEL gates still pass;
   a reach-aware gate needs a different lever (the condition counts the map).
   Run 149 (243-~97000): 26 free limestone boulders in reach (53 total: 10
   built in, 17 unreachable), so flux itself is there; 0 "Needs flux
   boulders" in the last 1 MB of gamelog (16 were in one older slice only).
   Pig iron #9829 / steel #9830 are inactive on their own gates (AtLeast 100
   coal bars is the likely one: fuel, Q12/item 34). Downgraded to watch.
   Run 156: the "Forge steel X: Needs 1 steel bars" part is explained: the
   1 steel bar is built into a pillar (flags.construction), see Waiting
   "Order gates counted items built into walls".


29. (watch, low) **Soldiers' clothing lists hold 150-195 shoes (run 103;
   triaged run 105: DF's lists, low harm).** Chantedink 227-248k: soldiers'
   `uniform.uniforms[CLOTHING]` (index 0) 13994 ids over 186 citizens, 57
   soldiers with 100+ (e.g. unit 8974: 195 SHOES, 20 gone); pickup lists
   1885 ids (one soldier 183: 117 owned, 85 worn by OTHER units, 33 in
   buildings such as others' cabinets). Nothing of ours writes these lists
   (grep: only dfai-ammo-unlock erases ammo ids; population_military.cpp
   only sets pickup_flags.update); the uniforms are "over clothing"
   (equipment.flags 2 = exact_matches, no replace_clothing) and df-ai's
   monthly uniform rotation swaps soldiers in and out of uniform, so DF
   keeps adding the shoes they took off and never prunes. Harm measured:
   2 PickupEquipment jobs live; "Pickup equipment: Equipment mismatch"
   1-2 per ~60000 gamelog lines before 226-autumn (the newer rise is
   dfai-ammo-unlock's, see Waiting). Reopen if pickup jobs or mismatch
   cancels from OFF-duty soldiers grow, or FPS points at unit clothing.
   Run 232 (266-212834, probes r232q/r232j/r232p): lists grew to 14248
   ids over 146 soldiers (one list 476): 2369 ids of items that no longer
   exist, 1997 worn by OTHER units, 4360 in buildings, 3718 loose, 1804
   worn by the owner. The lists are `unit.uniform.uniforms[0..3]` (93
   soldiers cur_uniform 1, 53 at 0) plus `uniform_pickup` (366 ids on the
   same unit); DFHack `uniform-unstick` only fixes squad-position lists
   (`squad_position.equipment.assigned_items` / `.uniform`), not these,
   and its `--free` puts items from containers on the ground (owner Q20:
   no). Live PickupEquipment jobs swing 2 -> 31 within a minute (month
   rotation), targets about half squad gear, half old clothing-list ids,
   none worn by another unit, none forbidden. "Equipment mismatch" 110
   in 87250 gamelog lines. Still watch: no measured harm beyond walking.
   A prune of the 2369 dead ids would be harmless but changes nothing the
   dwarves do; pruning "worn by other" ids is the only lever with an
   effect and is untested (crash risk unknown): owner's call if it grows.

26. (watch, low) **The deep-dig shaft is flooded 7/7 from level 119 down to
   its Deep Hall at 72 (run 66).** Found: water entry unknown (no wet or
   aquifer tile beside the shaft at 73-119 now; a past fort-level flood
   draining down it is the guess, unproven). The stairhead 13,26,120 is a
   dry cavern-1 stair in the fort's walk group straight above 7/7 water;
   0 dead near it ever, 0 jobs or citizens below 125, level steady (119
   = 7, 120 = 0 on two reads). The reporting part is fixed (see Done).
   Reopen if the level moves or anyone dies there: then hatch + forbid the
   stairhead (plan_cistern seal pattern); floodguard's shaft sweep only
   covers citizens' z range -20/+10 (z144-187 now) and would miss it.

24. **The main cistern never refills while its inlet is jammed (run 53,
   system conflict, C++).** plan_cistern monitor_cistern returns at the
   jammed-inlet check ("keeping the outlet shut", logged 192-10-04,
   195-07-17, 198-04-28, 200-12-21) every pass, for years: right for flood
   safety (river pressure through the cistern flooded the tavern level in
   190), but the cistern (18..30,30..32,163..165) has drained to 2/7 by well
   use, so both wells on it are dry (a well needs 3/7) and nothing reports
   it. Wells drying is what sent squads to open water (Waiting "Soldiers
   drowned fetching water"). Ideas, none safe without a survey: (a) report
   "wells dry" (status/Herald) and stop counting them as the hospital's
   water; (b) a metered refill: open the outlet only while the cistern's
   top level is below its max z and close it at once (the lever pull takes
   a dwarf minutes: too slow under river pressure, likely unsafe); (c) clear
   the jam (the reserve stands 7 deep over it). Needs the owner before
   (b)/(c) on a live fort.
   Run 70: (a) DONE -> Waiting "Dry wells counted as hospital water"
   (cistern still 2/7 at z163). (b)/(c) still need the owner.

23. **Three farmers drowned through the cistern tap (run 51; NOT fixed: the
   tile to bar is under water).**
   Chantedink 201-11-01 Doren (Farmer), 201-12-12 Sibrek (Farmer), 201-12-21
   Zas (Planter), all DROWN, all ex-soldiers made farmers; bodies at 15,27 /
   15,15 / 15,16 z167, inside the walled 7-deep aqueduct channel (x15
   y10-31), with a 4th soldier's gear at 15,21. Sibrek and Zas cancelled
   "Plant seeds: Dangerous terrain" days before. 3D scan of every aqueduct
   tile's neighbours (`ai cistern` boxes): the ONLY dry fort-group way into
   that water is the tap: brook bed (2-3 deep, walkable) -> breach ramp
   79,10,176 -> tunnel 77,10,176 -> stair shaft 76,10,171-176 (dry, group =
   fort) straight above 7-deep water at z170 whose level moves. The stairhead
   hatch 16541 (78,10,177) is closed+forbidden, but the breach is channelled
   from above (plan_cistern), which leaves a ramp from the brook into the
   tunnel, so the hatch never shut the walkway. Bodies swept downstream to
   x15. Fix (Lua, generic): dfai-floodguard now sweeps one z per pass
   (citizens' z range -20/+10, ~18 ms a level) for a dry stair in the fort's
   walk group straight above 4+ water; walks the stair column up (stops at a
   building, e.g. a hatch); if the column opens sideways at only 1-2 plain
   floor tiles (a dead-end shaft, not a staircase) it orders vertical bars
   there (water passes, walkers don't). `dfai-floodguard shafts` = dry run:
   "1 would be barred: 77,10,176 (shaft 76,10,171-176)". Probe: bars
   built at 77,10,176, then 76,10,171 no longer in the fort's walk group,
   and 0 own-civ DROWN deaths in the aqueduct for a game year. Also: `ai
   cistern` output is empty through dfhack.run_command_silent (df-ai.cpp
   writes `out << os.str()` with no endl), so scripts can't read the
   aqueduct boxes; batch a one-line fix for the next swap. Also C++ root:
   plan_cistern's breach should leave no walkable way into the tap (bars in
   the tunnel before the breach) - for the next swap batch.
   Run 51 result: bars ordered (building 19864) at 77,10,176; the job got
   its bar, then "Construct building: Building site submerged" and DF
   suspended it (the tunnel tile carries brook water, 1-2 deep). Removed our
   order; floodguard now skips wet entries and reports "entry 77,10,176 is
   under water, bars cannot be built" (status line). The shaft is still
   open: the hazard stands in Chantedink. Next: (1) C++ root fix for new
   forts: plan_cistern orders the tunnel's bars (or plans the tunnel so the
   only dry way in is the hatched stair) BEFORE it channels the breach,
   while the tunnel is dry; (2) live fort: owner Q8 (leave it, or close
   the tap for good). Probe for any fix: `dfai-floodguard shafts` shows no
   open shaft, `getWalkableGroup(76,10,171)` != the fort's group.
   Run 52 (202-224k): 3 MORE DROWN at the same channel (Udil 202-t621 at
   15,21; Irith 202-t35196 and Zuntir 202-t59621 at 15,13), 6 in 202 game
   months. Owner (Q8): ignore this fort, plan bars before the tap. Built
   (C++ plan_cistern.cpp bar_tap_tunnel, md5 in runs.md, NOT swapped;
   window after ~21:14): the pre-breach step now also needs finished
   vertical bars on the tap tunnel's FLOOR tile nearest the breach (not a
   stair, not the breach), from a free metal bar, before it channels;
   a wet tile or a tunnel with no plain floor doesn't hold the tap. Checked
   against Chantedink's map: it picks 77,10,176 (same as floodguard).
   Probe after the swap: only at a NEW tap (next fort or a reroute):
   df-ai.log "vertical bars ordered across the tap tunnel", the bars built
   before "cistern: do channel", and getWalkableGroup on the shaft side
   != the fort's after the breach. Live fort stays as is (owner).
  Run 54: C++ SWAPPED (md5 264c8332, 21:31, with runs 50/51). 1 more
  planter drowned this way (203-t107251, 15,24,167): 9 in 202-203.
  Run 55 (203-352k): 3 more own-civ DROWN in the same channel (Atir
  Gakizast 203-t197490 15,20; Unib Noramcatten 203-t246226 15,19; Kogsak
  Mengaran 203-t348800 15,15; z167): 12 in 202-203. 0 "Fill waterskin"
  cancels in 40000 gamelog lines, so not the flask route.

22. (run 51: the next DROWN came - three farmers via the cistern tap, see
   Waiting "Three farmers drowned"; this older case stays unexplained)
   **Doctor drowned in the cistern with every door unlocked (run 39,
   Chantedink 195-06-24).** Tholtig Konosugosh (Doctor, ex-mayor, unit
   8505), DROWN, body at 20,31,163 = bottom of the 7-deep cistern
   (x17-30, y30-32, z163-165). Last gamelog lines: "cancels Fell tree:
   Dangerous terrain" (17751019) and "cancels Store item in stockpile:
   Dangerous terrain" (17751042), then "missing for a week" (17752543).
   Probed: cistern stair hatch 13154 (17,31,166) closed AND forbidden;
   no hole over 20,31 (statues on floor; the z166 tavern room x18-24 has
   1-deep water); floodguard status "0 door(s) locked; last: unlocked door
   13142 (water down)" while the west room x7-15 z166 and the z167 inlet
   channel (x7-15,y31 and x15,y26-31) still stand 7 deep, and z165 x15
   is a RAMP beside outlet floodgate 16,31,165. Next: find the walkable
   way from dry floor into 4+ water here (ramp x15 z165/166, z167
   channel, pump room z167 x17-25) and whether floodguard's "water down"
   unlock judges only one side of each door (the 1-deep tavern room)
   while the deep west room stays open behind it. Same class as 0e.
   Run 43 (197-323k, read-only): NO route from dry floor into 4+ water
   now. Bounded scan x0-40 y15-45 z160-172, every dry walkable tile with a
   4+ water tile beside it (8 ways) or straight above/below: only 2 hits,
   the cistern stair under hatch 13154 (17,31,165; hatch closed+forbidden,
   nothing in df-ai or our scripts unforbids it) and a floor over a
   water-filled open column (12,33,170, sealed by a constructed pillar at
   11,33,170). The west room, the z167 inlet channel and the x11-12,y33
   column (z166-169, 7 deep) are walled in. Floodguard has 0 doors locked
   because no door touches deep water. Only 2 "Dangerous terrain" cancels
   in the whole gamelog after 17700000, both his, 1 game hour before he
   went missing, and 0 own-civ drownings in the 2 game years since. His
   route can't be rebuilt from today's map (the water/sealing changed);
   demoted to WATCH: reopen on the next own-civ DROWN with the same scan
   (skill scripts/drown-edges.lua) run at once, while the water is as it was.

21. **Werebeast curse spreading through the fort (run 37, Chantedink 194).**
   Three citizens turned into werewombats at full moons and were struck
   down by fellow dwarves: Shem (Tavern Keeper, 194-01-01), Litast and Oton
   (Planters, 194-03-21/22). Each one bit the next (gamelog: Shem bit the
   planters; a turned planter bit Lolor Rodumlikot, Farmer, unit 9481,
   cursed at 194 t91985: syndrome 173, class WERECURSE, BODY_TRANSFORMATION
   start 16800, moon_phase_min 27 / max 0). df-ai.log shows NO military
   response: military.cpp's threat loop skips every `Units::isOwnCiv` unit,
   so a turned citizen never reached the existing night-creature branch
   (NIGHT_CREATURE_35 has HAS_ANY_NIGHT_CREATURE) and bare-handed civilians
   brawled it down, getting bitten. Turned = `race != enemy.normal_race`
   (the dead ones read race 1034 NIGHT_CREATURE_35, normal 572 DWARF).
   Full moons: 03-22 -> 04-20 seen (phase 0 at 04-20, 26-day cycle); Lolor
   turns at the next one (~05-18). Fix (C++ built, NOT swapped; window after
   ~03:03): own_were_transformed(u); the threat loop takes own-civ units
   that are turned (-> all home squads, "antagonist: night creature"), and
   tag_enemies drops any own-civ kill target that is not turned (a dwarf
   who turned back is never hunted). Probe after the swap at the next turn:
   df-ai.log "antagonist: night creature" for the turned citizen, its kill
   orders gone within a pass after it turns back, and fewer bites by it
   (gamelog "The were<x> ... bites the <dwarf>" lines) than 194's chain.
   Not built: confinement before the moon (owner Q6), a Herald item.
   Run 38 (194-10-16, still the old plugin): two more died. Lolor turned
   at the 05-18 moon, bit a scholar (Astesh Rithid) in the head and was cut
   down by a planter and the chief medical dwarf (civilians with weapons).
   Astesh, drafted as a Wrestler, turned at the 09-08 moon among soldiers
   and was killed in seconds without biting anyone. No living citizen
   carries syndrome 173 (WERECURSE) now, so the chain looks over; the C++
   fix still waits for the swap (after ~03:03) and for a next were event.
   Run 39: SWAPPED (~03:20, md5 f7022fc6, Planning complete stayed 8,
   clock running). No turned or cursed citizen now; waits for a real were
   event.

0f. **A flooded location is never replaced (owner Q5, run 32).** Owner:
   leave Chantedink's flooded tavern/infirmary as they are and "let df-ai
   build a new tavern elsewhere"; "your job is to keep the code running,
   not keep the fort running ... make sure the code works to avoid things
   and not step on its own feet". Check (read-only first): does df-ai or
   dfai-build notice a tavern/hospital whose zone floor stands 4+ deep, and
   does anything plan a replacement? If not, generic rule: a location room
   under deep water for N game days counts as lost (its occupations and
   furniture tasks stop), and the planner sites the next one of that kind.
   Also make sure no system keeps queueing work inside it (the well's
   DestroyBuilding job has waited since 189-08).
   Run 36 (read-only): not needed at Chantedink. The flooded tavern room is
   one of two zones of tavern "The Tenebrous Blizzard" (the other, 20x20 at
   32..51,21..40,166, is dry), and the fort has two more dry taverns (loc
   11, 12) and three dry hospitals (loc 9, 10, 13) besides the reopened
   infirmary. Jobs inside the flooded rooms: 1 (CleanSelf in the infirmary);
   the old well DestroyBuilding job is gone and "well removed" was logged
   once (189-08-27), so nothing churns. Kept LOW for a fort whose ONLY
   tavern floods: generic replacement rule still unbuilt.

0d. **Owner (Q4): move the mist to a hallway, not over a well.** This
   fort's ring stays off (owner's option). Generic follow-up: when
   dfai-mist reports a built ring "stopped, a drain on the tavern floor",
   find a new drain-free site (corridor/hallway, find_drains clear) and
   re-site the pumps there, re-using the windmill power line. Big build:
   survey first, Lua only.

19. **(CLOSED run 36: by design) 176 of 184 citizens are in squads (run 34, Chantedink 192-10).**
   Run 36: population_military.cpp full_militia: from 100 citizens the
   owner wants everyone the draft pool allows under arms, minus a crew of
   ~8% for tool jobs; the "40%" line in SKILL.md is stale (item 99). Live:
   160 soldiers on the map, 24 civilians (22 adults: nobles, doctors,
   farmers, poets...). Small side conflict, low: dfai-holiday parks every
   labor, so the crew count (civilians holding MINE/CUTWOOD/HUNT) reads 0
   during a holiday and df-ai dismisses 2 soldiers at each holiday start
   ("army of 159 is over its 157" at 190-04-01, 190-10-01, 191-04-01,
   191-10-01) and redrafts after. Fix only if it grows.
   Original note: The
   military rule says a grown fort keeps 40% under arms (everyone_fights
   drafts up to and dismisses down to that). Live: 176 living squad
   members (160 on the map + 16 travelling captains) of 184 citizens.
   Find who drafts past 40% (everyone_fights target math, battle_stations,
   dfai-war-office, the Desk's army orders) before touching it; workshops
   and hauling starve when nearly all are soldiers. Probe: squad members /
   citizens, and Drafting/Dismiss lines in df-ai.log after Planning
   complete 3121477.
18. **Militia captains commute off the map (run 32, DF or ours?).** All 16
   squads have exactly one member off the map: the captain. They come back
   and leave again every few game days ("has returned" 763 and "has
   become a militia captain" ~100 in the ~12000 gamelog lines after
   17600000; army ids rising 287534 -> 287558 within a minute). War office
   says "raids only when asked". Find out what sends them (DF world sim
   filling a position at another site of our civ? a mission?) before
   touching anything; df-ai's side (their bedrooms) is fixed in Waiting.
   Run 47 (199-336k, read-only): mechanism found, a DF loop, not ours.
   16 squad leaders (all but 2) are units in units.all but NOT in
   units.active, parked on map-edge tiles (e.g. unit 8567 at 0,32,175,
   open grass), every flags1 bit false (so fix/retrieve-units, which only
   takes inactive+incoming units, skips them). Every ~3600 ticks DF settles
   each one at our site (history CHANGE_HF_STATE state=1 site=48; gamelog
   "<name>, militia captain has returned."), the unit never enters the
   map, and 5 ticks later a NEW army (controller goal MOVE_TO_SITE, site
   48, entity -1) carries the hf back from somewhere else. Captain hf 4012:
   2589 such events, ~100 a game year since 172-12 (none 168-172). The
   gamelog shows the same loop starting at the load at line 16037357 (the
   previous fort) and in every load segment of Chantedink since its first
   captains (returns begin 1-475 lines after each load). Not ours: no
   war-office raid ever logged here (dfai-war.json log empty), no script or
   C++ of ours writes units.active or flags1.inactive. fix/stuck-squad only
   handles armies with a missing controller (ours are valid). Harm: 16
   squads lead by absent captains, ~17 gamelog lines every 3 game days,
   their bedrooms/beds counted as owed. A fix means flipping unit state
   (activate the edge units like retrieve-units does) = owner's call (Q7).
   Next (read-only): watch the two leaders still on the map (hf 3997,
   4400) to catch the moment one enters the loop and what it was doing.
   Run 82 (215-243k): the loop has changed: 12 of 17 squad leaders are now
   ACTIVE on the map (whereabouts state 1), 5 still parked off-map
   (state 3, edge tiles x0 / x95). Returning captains walk in from any
   map edge in the fort's walk group, cavern 1 included (z120: 118 edge
   tiles in group 1). Captain Catten Roberathel (hf 4127, last settled
   215-t223701) was bled to death by a giant cave toad at 85,73,120 on
   215-08-03 (t238490); df-ai sent Sazir's Squad the same minute ("dangerous
   creature close to ...") but from ~50 levels up; the toad died the next
   day. Mistem (captain) was attacked by a toad there on 215-01-03 too.
   Nothing of ours sends them through the cavern (DF picks the edge);
   watch: reopen if a second arrival dies in a cavern.
   Run 84 (216-139k): a second captain died there: Mebzuth Kelilrom
   (militia captain, hf 5348, made captain 214) killed by a giant olm at
   18,39,121 on 216-t8301 (BLEED; grass floor in the fort's walk group,
   just above cavern 1), fighting bare-handed ("punches"); an axedwarf
   killed the olm minutes later; df-ai.log has no order line for any olm.
   Whether he was arriving is not proven (no CHANGE_HF_STATE found in a
   bounded event scan). `ai threats` now lists a Helmet Snake at
   76,40,120, reachable, held by 0 (near_fort rule: not near home).
   near_fort already counts that tile (not `outside`), so tag_enemies'
   "attacking citizen" branch should have ordered a squad; df-ai.log
   has none. Next (read-only): does is_attacking_citizen see a biting /
   latched cavern animal, and is the olm roaming_wilderness_population_
   source? (the fight may also be shorter than one military pass).
   Run 85: CORRECTION, df-ai did act: 216-01-05:0535 "dangerous creature
   close to Minkot (Swordsmaster): Giant Olm at 21,27,121" -> "Ordering
   squad Sazir's Squad to kill Giant Olm", and 01-07:0535 "dangerous
   creature close to Mebzuth ... at 17,40,121" with no new order because
   Sazir's Squad still held it (one squad per ordinary target). The squad
   did not reach it in 2 game days; an Axe Lord killed it after Mebzuth
   fell. (Run 84 grepped for "olm" in the wrong slice.) Cavern tiles here
   are NOT `outside` (6 tiles checked), so near_fort keeps such orders; no
   silent drop. Found: EVERY wildlife order in 215-216 went to Sazir's
   Squad (draltha, helmet snakes x4, cave crocodiles x3, olms x2, toad):
   military_random_squad_attack_unit scored squads by members minus orders
   only, so ties went to the first squad wherever it stood, and squads on
   a mission could be picked. Fix built (C++, NOT swapped): nearest squad
   at home with members on the map breaks ties (distance/4 off the score;
   kill load still dominates); the order line ends "(nearest member N tiles
   off)". Replica on the live map: cavern target 18,39,121 old pick squad
   35 -> new squad 51 (61 tiles off); gate target -> squad 43 (22 off).
   All squads live 45-55 levels above cavern 1, so this alone would not
   have saved Mebzuth; next: time from order to kill per event with the new
   log text, and whether the held squad moved at all (path.dest of members).
99. (DONE run 82: Overseer console section moved to references/overseer-console.md, SKILL.md 102.3k -> ~77k; the stale "40%" military line now names full_militia) **Skill SKILL.md is over its 100,000-character limit (run 22: 101.8k)**,
   so no skill_manage patch on it works; lessons go to references/ until
   someone moves sections (e.g. Overseer console, Event focus) out into
   reference files. Low, but it blocks fixing stale lines (the "40%"
   military rule, see silent-failures.md).

00. **System conflicts (standing top item, owner's priority).** Our
   systems pull the same levers: the Desk flow chart (Systems audit -> Flow
   chart, data in `supervisor/audit_catalog.json` `graph`, "touches" edges)
   shows ~14 systems changing labors, ~20 changing jobs, ~28 buildings, ~30
   dig marks. Method, one conflict per run: (1) find churn in df-ai.log and
   the scripts' logs - the same unit/job/tile/zone flipped by two writers
   within minutes (kill order/cancel, labor on/off, squad assign/unassign,
   dig mark/clear, pasture move/back, suspend/unsuspend); count it per day.
   (2) Name both writers from the flow chart and the code. (3) Fix with one
   owner per resource or an explicit hand-off (a shared claim/lock, or one
   system asking the other), documented in both module headers. (4) Verify
   the churn count drops. Known so far: the siege order churn (item 0,
   "hold inside the wall" vs kill orders: 471 cancels of 1812), the dig mark
   cleared within 30 s at the deep fort (dfai-cavern-ore / plan_task stall
   clearing suspected), dfai-holiday clearing labors others set (orderlies,
   156a08a). Candidates: dfai-toollabor vs dfai-holiday vs population_labors;
   dfai-guard vs military.cpp; dfai-build vs plan_* for the same ground.
   Keep a "Conflicts found" list at the bottom of this file.
   Run 120 sweep (df-ai.log last 8000 lines = 229-11..233-01; gamelog last
   30 MB in 6 slices): top cancels now the owner's keep-10 standing orders
   (Forge steel breastplate/mail/greaves/helm/gauntlets/leggings/spear/
   hammer/shield "Needs N steel bars" ~690 + "Forge copper chain: Needs 1
   copper bars" 127 in the last slice of ~60000 lines; 0 in the first two
   slices): Daily orders with no input gate (Q11 asked; the owner wants the
   bars made, so they stay; ore digging comes with the vein fix at the
   swap, fuel is Q12). df-ai.log: "left fallow" 1596 lines / 76 plots / 3
   years (<= 17 per plot, change-only log, no burst), "assign bedroom" ~100
   per militia captain = the Q7 off-map loop re-adding them (DF's, low harm),
   guild/temple petitions rejected for no planned space ~100 each (noise).
   No new conflict of ours found.
   Run 221 sweep (df-ai.log last 12000 lines = 261-10-09..263-08-27,
   digit-normalised): top buckets outpost search 384 (2 yearly whole-map
   passes, 192 each, "could not find a cavern wall tile"), farm fallow 328
   (max 7 per plot/season over 2 years: change-only, no flip), bluejay
   order/let-go 224/214 (birds dead by 263-05, flock), siege dump marks
   (261-10-09..12 only), "no free barracks" 71 in ONE pass after the
   263-02-10 load (all 18 squads hold DF barracks with sleep/train/equipment
   modes, 6 zones shared by 3 each), plain-stone held/released ~1 a day:
   the code logs "held" again for an already-held order whenever the map's
   boulder total moves, so the daily lines can't tell new holds from
   re-stamps (log fixed, Waiting). No new conflict.
   Run 249 sweep (df-ai.log last 15000 lines = 267-11..271-01; gamelog last
   4 MB): "for dumping" 430 = prisoner stripping after the 267-11 siege
   (one burst), plain-stone hold/release ~0.1 a day, "Dump item: Drop-off
   inaccessible" 307 of which ~270 in the 270-08 raid's alert window
   (item 12 shape). No new conflict.
   Run 262 sweep (df-ai.log last 15000 lines = 272-03..274-01; gamelog last
   6 MB): (1) undump/cage-dump tug of war on 2 fallen soldiers' bodies
   (725 lines) -> Waiting "bodies inside cages". (2) NEXT CANDIDATE:
   "[MILITARY] dropped weapon N from the uniform of <civilian>: steel war
   hammer is in someone else's hands" 259 (Hermitrag, Beekeeper), 183
   (Metalswam, Scholar), 83 (Whiskeredboard, Gem Cutter), 33 (a militia
   captain): the SAME weapon id dropped every few hundred ticks, i.e.
   something re-adds it to the uniform (DF's uniform re-pick vs
   arm_soldiers' drop?) - count per weapon id and find the re-adder.
   (3) "[ERROR] no free barracks" 164, "Selecting squad:" 49, "[ERROR]
   Cannot find unit for squad kill order" 28: look later.
   Run 275 (raid 276-11-16..23, 3 own dead, Q24 (a)): murder-ball orders
   vs "invader still far off" cancels on the same far invaders, day-scale:
   4 of ~12 targets flipped (Menacedstalked ordered 16:0935, cancelled
   17:0735, re-ordered 18:0335; 5 cancel bursts of ~6 squads each in 7
   days). The order side is invader_close's charge && (army_mustered ||
   dwarves_dying); either input can drop as soldiers leave the gate box or
   army_outnumbers changes, and invader_keep then cancels a far target.
   Which input flipped is not logged: next, log the charge/mustered/dying
   triple once per flip before latching anything.
   Run 263 on (2): 679 drop lines in the last 40000 df-ai.log lines, ~5 a
   game day, stopped at 273-11-08 ONLY because the draft gate froze
   arm_soldiers (Waiting "Drafting ... frozen"). Weapon 1462701 (steel war
   hammer) sits in the inventory of a DEAD recruit (unit 23235
   "Orbclinched") at 26,41,175 and is still in Hermitrag's uniform
   (squad 42 pos 5): arm_soldiers drops it (holder dead), puts it in
   items_unassigned, DF hands the same best-quality hammer to the next
   soldier. 469395 (iron crossbow, 111 drops) is now in its own soldier's
   hands (fine). Next: after the r263 swap count drops per id; lever ideas
   (untested): keep a dead-held weapon OUT of items_unassigned, or let a
   dwarf fetch it off the body.
0. **Siege massacre, Wetpage 163 late spring (fort-killing).** OWNER'S
   ORDER for the siege work (Q2, 2026-12-04): (1) the lever pull linked to
   the bridge gate (done as built, keep), (2) then conflict hunting (item
   00), (3) then civilians sheltering deeper (d), (4) then the turret
   archers (c). Chantedink (run 22): no curtain wall planned yet, so
   dfai-gate is idle there (no drawbridge, no lever).
   70 soldiers
   vs 166 goblins (+trolls), days 03-13..03-17: 77 dwarves struck down/shot,
   pop 94 -> 19 (3 soldiers left); 102 goblins now caged. Deaths split
   between the west gate (x16-23, y48-55, z174-175, OUTSIDE the ring
   18,30..46,58) and inside the fort (z171-173). Order churn: 1812 kill
   orders and 471 cancels in five days ("holding the gate" cancels on
   goblins stepping across the wall line mid-melee, then murder ball
   re-orders). Fix part 1 SWAPPED run 7 (2026-12-04 03:35):
   military.cpp `soldier_engaged()` - never cancel a kill order on an
   invader a soldier stands within 3 tiles of. Swap it at the next window
   with no invaders on the map; probe: Cancelling-vs-Ordering counts per day
   in the next siege. Part 2 - THE OWNER DECIDED (2026-12-03), build it next:
   a. **Close the gate when badly outnumbered.** When invaders on the map
      outnumber armed soldiers about 1.5:1, close the gate (raise the
      drawbridge or lock the gate door) and fight only what gets in.
      Generic for every fort's curtain wall (dfai-walls/dfai-guard gate),
      for any entrance the wall has.
      BUILT 2026-12-03 (run 2), with b's hysteresis/call-in: `dfai-gate`
      (onMapLoad) placed drawbridge 12500 across Wetpage's W gate
      (18,45..47,175); run 3: BUILT (stage 3/3, lowered, `dfai-gate`
      status "open"), trigger/lever test still to do (see e).
      Decision table unit-tested live (13 cases). NEXT: once built, test
      the trigger directions on the EMPTY gateway (`ai trigger 12500 0`
      then 1, poll gate_flags.raised every 10 ticks, nobody within 3
      tiles) - not yet done; then `canWalkBetween` outside->inside_gate is
      false while raised (the wall still shows 108/109 segments: a gap
      would defeat it). Real proof: next siege's `dfai-gate` log. Still to
      do: a Desk status entry for the gate; mild cheat = no lever (ai
      trigger), tell the owner.
   b. **"Don't go too far"** (owner's words): enemies can break gates at
      some point, so closing is a delay, not a fortress. Soldiers stay
      positioned inside the gate ready for a breach (a broken door,
      building destroyers, diggers, fliers); reopen when the odds swing
      back (stance hysteresis) or invaders leave; never seal for good or
      shut dwarves out for long (call people in before closing, reopen
      when it's safe); don't lean on the gate as the only defense.
   c. **Archers on the above-ground turrets** (dfai-gateturret,
      dfai-archer-posts, dfai-turretwatch): research and test whether
      marksdwarves on the turrets can shoot over the curtain wall at
      attackers outside. If yes, man them during a closed-gate siege with
      the best marksdwarves and keep bolts stocked; if line of sight is
      blocked, fix the turret height/placement or fortifications for
      every fort.
   d. Civilians shelter deeper than z173 in a siege (some died there).
   e. DONE run 7 (lever built + linked by real Mechanic jobs in ~2.5 min,
      lever 12767 at 21,45,175; a real PullLever raised the bridge, the
      loop pulled once more to lower it, then it stayed lowered 11000
      ticks). Pull with lever state 0 RAISES, state 1 LOWERS. `ai trigger`
      only as a logged fallback (close: no pull done in 600 ticks; open:
      no linked lever). Still untested: `canWalkBetween` outside->inside
      while raised (sealing), and the 5-tick guard under a real siege.
      Original note: **dfai-gate must use a lever, not `ai trigger`** (decided while
      reviewing run 2): moving the bridge with no dwarf pulling anything is
      a cheat, and RALPH.md's rules forbid cheats. Build a lever inside the
      wall linked to the gate bridge (DFHack `lever` tool / df-ai's existing
      lever code) and pull it with a real job, with the lever placed where a
      dwarf can reach it during a siege. Keep `ai trigger` only as a
      fallback if the lever job can't be worked, and log every use of it.
   **New fort when this one falls:** already automatic (supervisor
   `auto_new_fort` true on the game PC). The owner wants the new fort to
   start WITH these fixes: get part 1 swapped and a/b/c built before
   Wetpage falls if possible; if it falls first, make sure the plugin and
   scripts on the game PC are current before the new embark finishes (the
   new fort uses whatever is installed).
0b. (moved to Waiting to verify: dig stall, run 4)
0c. **Thirst death with "Give water: No water source".** Olon Nônubiden
   (Planter) died of THIRST at 164 tick 227277, at 58,50,168; the last 3000
   reports hold 15 "Give water: No water source" cancels. Ties to items 2/3
   (hospital water). Probe: what is at 58,50,168 (hospital bed?), which
   water a bucket can reach from it, free buckets. Fixed: no "No water
   source" Give water cancels and no thirst deaths.
   Also run 4: Tun Cattenuleng (Papermaker) died SCARE (a ghost) at 164
   tick 326104, 35,38,172; 41 ghosts, 321 unburied, 0 empty coffins
   (dfai-fort-health). Pop 18 -> 16 since run 3.
   Run 6 (165-12, winter): pop 13 -> 9. Udil Loloksholid (the new
   hammerer, wounded) died THIRST at 83,61,167, beside the dry reserve well
   (81,58,167, cistern empty to z164) and dry pond zone 6868. The fort's
   only wet water is WaterSource 6442, a 1-tile surface pond at 58,4,173,
   reachable (group 1): GiveWater buckets were seen carrying water from it
   to beds at 31,17-19,171 (~30 tiles), slowly; 4 Give water cancels were
   "Interrupted by an agitated giant cardinal". Udil Godenibesh reached
   thirst 72005 and got up to drink himself. Also: Dumat killed by an
   agitated giant cardinal (3 still on the map edge), Sodel by a goblin;
   0 armed soldiers left.
   Not yet looked at (from run 5): Lorbam (Scholar) shot by a goblin
   crossbowman at 69,43,168, INSIDE the fort, 165-03-08 - loose goblin?
1. **Soldiers lose their weapons to other dwarves.** 317 df-ai.log entries
   in a day (Wetpage). Probe: count "dropped weapon" / weapon-taken lines per
   hour in df-ai.log, and soldiers with no weapon in hand vs squad size.
   Fixed: fewer than ~10 a day and every squad member armed.
   Run 14: 0 "dropped weapon" lines in Chantedink (170-01..172-10); Wetpage
   only. Leave until it shows again.
2. **Winter reserve cistern stays dry.** Pond zone at the hospital well
   (dfai-hospital-water reserve) cancels with "Fill pond: No water source"
   (10 in one month); water depth 0. Probe: `dfai-hospital-water status`,
   cancellations in gamelog. Fixed: the reserve holds water before winter, or
   the script stops ordering an unfillable reserve and uses a working source.
3. (moved to Waiting, run 252: pinned build orders dropped after 8 failed
   searches) **Hospital order with no site.** `hospital@59,3,174` (beside a frozen
   pool) keeps failing site search; dfai-build now rotates it to the back,
   but it never resolves. Probe: `dfai-build status`. Fixed: hospital-water
   drops/moves an order whose site can't be found (or picks lasting water).
4. **Caged goblins waiting for the pit.** 59 caged; the pit's stair was
   unstuck (0eb98c0) and on its last tile. Probe: `dfai-pit status`, cage
   count. Fixed: captives move into the pit and the count falls.
5. **Loops started on map load but not running:** dfai-cavern-ore and
   dfai-camera-lock (Desk audit: "2 to look at"). Probe: Desk Systems audit
   summary or each script's status. Fixed: running, or removed from
   onMapLoad if retired.
   Run 14: camera-lock status fine ("unlocked; yearly: autumn trees ...
   (done this year)"); cavern-ore reports "off" (opt-in). Close next run
   if the Desk audit no longer flags them.
6. (merged into item 00, system conflicts)
7. **Old df-ai features DFHack now covers.** Owner suspects per-soldier
   weapon hand-outs and manual role-giving aren't needed in v53. Compare each
   original module with the DFHack built-ins (`dfhack-run ls`): autolabor,
   uniform handling, tailor, autoclothing, burial, autoslab, autobutcher,
   suspendmanager. One module per run: write the verdict here (keep / hand
   to DFHack / trim) and only change code when the DFHack tool is verified
   doing the job on the live fort.
   Run 282 (verdicts so far, read from the code + DFHack 53.17 docs):
   suspendmanager, autochop, autobutcher, tailor, autoslab = ALREADY HANDED
   OFF (ai.cpp enables them under df-ai.json `dfhack_handoff`); labors =
   handed to DF work details (`manage_labors` "game"). Uniform / weapon
   hand-outs (population_military.cpp: uniform specs, pick/axe
   confiscation with SelectReplacementWeaponType) = KEEP: DFHack has no
   automatic equivalent, only the manual gui/choose-weapons and
   gui/clone-uniform, plus bugfix tools: `uniform-unstick` (report-only
   without options; `--free` takes items out of bins onto the floor, so
   not for automation under the Q20 answer), fix/stuck-squad,
   fix/archery-practice (DF fixed that bug in 53.01: not needed).
   Run 288 (last two): autotraining = KEEP df-ai's rotation: DFHack's
   `autotraining` adds and removes squad members by itself, and ai.cpp
   already runs `disable autotraining` at start (one owner for squads).
   burial = ALREADY HANDED OFF where it overlaps: DFHack `burial` (1x1
   tomb zone per unzoned coffin) is run by dfai-catacomb and
   dfai-ghost-watch; df-ai keeps what DFHack has no tool for (coffin
   demand in update_deads, tomb flags no_citizens/no_pets, cemetery dig
   when a member lies unburied). Item closed: every module has a verdict.
8. **DFHack command during a screen change can crash DF** (race). Probe:
   crashlogs with a dfhack-run in flight. Fixed: our callers check the
   screen is the fort map first.
9. **Embark half-layout untested.** Next new fort only.
10. (run 12: the wait resolved itself at 171-01-27 once the smelter made
   bronze: "[VENT] floor bars over the vent of workshop (Fishery)". 919
   daily wait lines before that. Left: log the wait once, not daily; low.)
   **Fishery vent waits forever for a metal bar.** `[VENT] no free metal
   bar for the floor bars over workshop (Fishery)` logged daily for 11
   months at Chantedink (275 lines; 600 by run 11, 170-02): no bars, nothing notices. Probe: count
   of those lines, free METAL bars. Fixed: the vent gets covered another
   way (grate/bars of any buildable material, or the smelter chain asked
   for one bar), or the wait is reported once.
11. **Manager orders cancel daily for missing input (run 14, Chantedink
   172).** Last 5000 gamelog lines (172 summer..winter): "Forge bronze
   battle axe/spear: Needs 3 bronze bars" 168, "Dye cloth: amber cloth"
   83, "Tan a hide: unrotten tannable body part" 81, "Weave yarn into
   cloth: yarn thread" 71, "Weave thread into silk" 50, "Plant seeds:
   dimple cup spawn" 47, "Process plant to bag: empty bag" 35 - about one
   cancel per order per game day in autumn (a dwarf walks to the workshop
   each time). Live 172-10: 5+ bronze MakeWeapon orders (mat 0/6) of 1 each,
   validated and active, with 2 free bronze bars; DyeCloth order 627 (old);
   WeaveCloth order 1077 = the MOOD order for Amost's yarn, still open
   after the mood finished (leftover, our system). Next: (a) mood orders
   are cancelled/closed when the mood ends (population_mood.cpp); (b) find
   who queues the bronze weapon orders (dfai-armory vs Stocks) and gate
   them on free bars >= the job's need x amount. Probe: the same gamelog
   cancel counts per 5000 lines.
   Run 15: (b) DONE, waiting to verify: the 7 bronze orders were
   dfai-armory's (5 spears, 2 battle axes for the woodcutters). Its bar count
   took the Fishery vent's built-in floor bars and a bar on an unreachable
   level as the 2 "free" bronze bars, and never subtracted bars already
   promised to open orders. Now: only bars in the forge's walkable group,
   minus every open metal order; unstarted weapon orders on an
   over-promised metal move to another metal of their kind (7 moved:
   3 copper, 4 silver, gamelog baseline line 17317466, 9 bronze cancels in
   the last 3000 lines before). Still open: (a) the mood's leftover orders:
   Make raw green glass order 1253 (no sand in the fort; Libash's glass was
   cheated 173-09-23) cancelled 104 times per 5000 lines; mood code should
   cheat raw glass at once when no sand-bearing item exists (skill rule)
   and close its own orders once the item is attached or the mood ends.
   Run 16: (b) DONE (see Done). Gamelog 17317466..+11200 (174) top cancels:
   Cut sardonyx (needs rough sardonyx) 179, Dye cloth amber 175, Plant seeds
   cave wheat 172 (+ rock nuts 64, sweet pod 52, dimple cup 24, plump helmet
   21), Make raw green glass 169 (Ingiz's mason mood 174-07 again waited a
   day before the cheat, thirst 28085), Forge copper gauntlets "Needs N
   copper bars" 95 (not dfai-armory's: it orders weapons; find the C++
   armor queue - same over-promised-bars bug as 11b?). Next: the gauntlets
   (system), then the mood glass orders (a).
   Run 17: the copper gauntlets cancels (41 per 6000 lines) were "Needs 1
   copper bars" until fresh copper bars arrived (11 free, all reachable,
   ids within the last ~1000 items) and the order completed; Stocks'
   queue_need_forge counts free bars minus 4 x open same-metal orders, so
   likely bars taken by other orders before the forge got them; not fixed.
   The lashed-case cancels (68) were dfai-instruments (see Waiting).
14. **Nest boxes and hives in df-ai's rooms vanish (run 23, cause unknown).**
   df-ai.log 180: 10 "fix furniture nest_box" + 5 "fix furniture hive" (the
   furniture's building id no longer exists), each re-furnished at once;
   building ids 16417/16431/16439/16445 gone within one real hour, no
   DestroyBuilding job, no gamelog line, no Lua script of ours deconstructs
   NestBox/Hive. A 25-tick watcher (51000 ticks) saw 0 vanish of the 8 built
   ones, so it likely hits fresh (unbuilt?) ones. Also: 4 nest-box corridor
   rooms (38,33,172 / 28,47,170 / 39,32,169 / 22,45,172) sit at bld -1 with
   NO furnish task, while 7 nest boxes wait in bins. gamelog has 15
   "[DFHack autonestbox] Not enough free nestbox zones" lines: check whether
   DFHack autonestbox is enabled and what it does to boxes outside pens
   (one owner for nest boxes). Probe: watcher logging NEW (with stage) and
   GONE per id from placement on.
15. **New top gamelog cancels (run 23, last ~43000 lines):** "Fertilize
   field: Needs potash" 388, "Cut morion: Needs gem rough morions" 250,
   "Collect webs" 275, "Weave thread into silk" 269, "Weave yarn" 239 (plus
   the dye/plant ones waiting for the swap). Each is an order placed with no
   input: find the placer and gate it like 11b.
   Run 27 (last ~32500 gamelog lines, 187 autumn..188 spring): "Plant
   seeds: Needs plump helmet spawn" 470, "Dump item: Drop-off inaccessible"
   276 (run 38: fixed, see Waiting "Dump marks on corpses"; steady; 32 dump-marked corpses lie outside the fort's walkable group:
   pit pen 10, cavern pockets 15+3+3, cistern floor 1; not rotten, so not
   dump_rotten - find the marker, likely Stocks::update_corpses, and give it
   the same fort_group check as trade), "Smelt magnetite ore: Needs
   magnetite" 171, "Fertilize field: Needs potash" 168.
   Run 63: "Smelt magnetite ore" -> Waiting (stale order blocked all
   smelting). Still open from the last 60000 gamelog lines: "Brew drink
   from plant: Needs empty food storage item" 110, "Make ash: Needs logs"
   47, "bolts: Needs logs" 32, weaving/webs ~100.
   Run 86: the "Needs logs" part -> Waiting "Log orders kept posting
   jobs with no log in reach".
   Run 88: "Dye cloth" part -> Waiting "Dye-cloth order kept open" (a
   counting bug, not missing input). "Brew drink: Needs empty food storage
   item" (57/20000) came in one late-winter burst; live 73 empty barrels in
   reach, so not open now.
   Run 87: fuel + ash part -> Waiting "Fuel and ash orders kept posting
   jobs". Next top cancels (last 20000 lines): "Dye cloth: Needs N unused
   dyeable cloth" 39, "Brew drink from plant: Needs empty food storage
   item" 27 (barrels need logs), "Weave yarn" 11. Left: "Make soap: Needs lye" 26 (lye comes
   from ash, so it may fade with the hold), "Weave yarn" 36, "Dye cloth:
   Needs dyeable cloth" 26 per 20000 lines.
  Run 90: "Make coke: Needs refined coal" -> Waiting "Coke and alloy
  orders". "Brew drink from plant: Needs empty food storage item" came
  back as a burst: 54 in gamelog 19012561..19018297 (218 early winter, run
  88 saw one in late winter); live after it: 82 free empty barrels + 10
  pots in the fort group, 5 stills each with a brew job. Guess: harvest
  fills the food piles' barrel-per-tile (stockpile_containers) and takes
  every empty barrel for a while. Next: a 50-tick sampler of free empty
  barrels + StoreItemInBarrel jobs across the next season turn.
  Run 91: brew "Needs empty food storage item" -> Waiting "Brewing posted
  jobs with no empty barrel or pot" (claimed containers, not a burst).
  Still open: "Needs logs" back at 18 per 20000 (charcoal 8, ash 6, bolts
  4) after run 89's release; check the log hold re-holds when reach goes.
  Run 92: it does (held/released lines every few game weeks in 218-219);
  the rest is release-all: 1-3 reachable logs release 5 orders and all but
  one cancel (12 per 20000 lines). Low; idea: release only as many orders as
  usable inputs. Weaving/spinning -> Waiting "Hair spun into useless
  thread".
  Run 98 (gamelog 19403428..19428428, 224 summer..225-01): top cancels
  "Slaughter Stray Doe Rabbit: Animal inaccessible" 225 in one winter
  burst (lines ~17000-18500 of the slice) that ended with the rabbits
  slaughtered; all 6 pens are in the fort's walk group now, cause not
  found. "Make charcoal: Needs logs" 21: the budget releases the oldest
  order (#8674, 5 left) while ANY log is in reach, even 1-3, so a few jobs
  still cancel; low. "Give water: No water source" 7 in one burst
  (~line 17914-18436), alert off now.
  Run 96: "Needs logs/ash" release-all -> Waiting "Held input orders
  were all released". Top cancels left (gamelog 19148119..19378943):
  "Weave yarn/thread into cloth: Needs 1 unused collected ..." 260: all 4
  live WeaveCloth jobs are DF's auto_loom standing order (value 2, order_id
  -1); 3 of them are being worked on plant thread (useful), the cancels
  come from the 1 yarn + 1 plant thread lying in chests (Box). Switching
  auto_loom off would stop the useful weaving too (df-ai weaves only when
  cloth is short; 1590 cloth), so not done; idea: find why thread sits in
  citizens' chests (owned? hauled there?) and get it to a pile. Next: "Dump
  item: Drop-off inaccessible" 43, stray duckling slaughter 42, "Carve
  downward staircase: Inappropriate dig square" 38 (item 16's mark?).
   Run 157 (25574 gamelog lines after byte 1630009702): top cancel "Plant
   seeds: Needs pig tail seeds" 71, 70 of them in ONE burst of 2000 lines
   right after "Spring Break! is over" (holiday labors back), 1 since; seed-
   check: pig tail 72 summer / 27 autumn tiles with 0 free seeds. Likely the
   known after-harvest replant burst (daily-review.md); check at the next
   holiday end whether plots with 0 seeds go fallow first.
   Run 213 (gamelog 6820 lines after byte 1706830000): AGAIN after Spring
   Break 261 ("is over" at line 4652): "Plant seeds: Needs pig tail seeds"
   146 (122 in lines 5500-6000, then 10-14 per 500, still going), plump
   helmet 23, cave wheat 10. Third holiday end in a row (runs 157, 206, 213).
   Live at 261-171..181k it had settled: pig tail 21 plots / 189 tiles, 20-22
   empty, 20-27 free + 5-12 in jobs = covered; one plot went fallow between
   probes. Ruled out: seeds stuck in idle bag jobs (StoreItemInBag jobs with
   seeds turn over within ~500 ticks, 3 samples); DFHack `combine` (#3307,
   plants whole stacks) is not run by us. Mechanism (likely, unproven): the
   holiday parks PLANT for 28 days, so ~190 pig tail tiles ripen and are
   harvested together at its end while seedwatch keeps only ~30 seeds (seeds
   come back only as the harvest is processed); Stocks::farmplot drops plots
   one by one every 600-tick pass, and each harvested tile with no seed
   cancels meanwhile. Sampler running in-game (r213farm.lua, every 300 ticks
   to 261-~256k, log C:/Users/thega/r213farm.log: per crop empty tiles,
   free, in PlantSeeds jobs, held, jobs, PLANT holders, gamelog byte) across
   Harvest Fest 261 (~07-01 + 28 days). Next run: read it around the
   holiday end; if empty tiles jump far past free+held in one go, fix in
   dfai-holiday (keep a planting crew like the slab crew, or end the
   holiday's PLANT park a few days early) or let the planner fallow plots
   whose ripe tiles exceed the seeds they'll get.
   Run 214: the run-213 window MISSED the holiday: Harvest Fest is the 1st
   Moonstone (tick 302400, `dfai-holiday status` at 284k: "in 15 days"),
   not ~07-01; the sampler ended at 256k. Its 63 samples (181k-256k, no
   holiday) show pig tail calm (empty 4-32, the 32 while 19 seeds sat in a
   bag job) and PLANT holders 181-182 throughout; 0 pig tail cancels in the
   3754 gamelog lines. Sampler restarted at 284699 (ends ~359k, covers
   Harvest Fest and its end; it dies on any reload). Next run after ~336k:
   read r213farm.log lines with tick > 284699 and check whether PLANT
   holders drop during the holiday at all.
   Run 215: read it (to 361k). PLANT holders 181 -> 0-1 from 306041 to
   ~331730 (Harvest Fest; the 261-10-08 siege alert overlaps 311945..),
   then 117 (73 dead). No seed burst: during the park every crop kept free
   seeds >= empty tiles (pig tail e0/f32, mushroom e60-90/f65-94), and the
   whole 20033-line gamelog slice after byte 1707341239 holds 13 "Needs
   plump helmet spawn" and no pig tail cancels. Holiday-end burst not
   reproduced this time: keep as watch, re-check at Spring Break 262's end.
   Run 55: potash part -> Waiting "Fertilize every plot at 5 potash". Next
   top cancels (40000 lines to 18166380): "Brew drink from plant: Needs
   empty food storage item" 135, "Smelt magnetite ore" 55, "Make ash: Needs
   logs" 48 (+ bolts 27, bins 15, barrels 11 needing logs: wood short).
    Run 232 (last 87250 gamelog lines, 266): plant-seed cancels come in
    bursts at holiday/season ends (38 right after Spring Break 266 + autumn,
    64 sweet pod mid-season), steady rate otherwise low: watch.
    Pickup equipment "Forbidden area" 58 (23 in one burst at the newest
    month rotation, ~25 "has become" lines before it, no civilian alert in
    df-ai.log, alert 0 and 0 citizens in burrows when probed). Older ones sit
    beside thieves/ambushes (the alert). Cause of the alert-free burst not
    found (none of our scripts assigns burrows except df-ai's Safety alert);
    low harm, watch.
16. **Leftover impossible stair mark + pit status text (run 24).**
   25 "Carve downward staircase: Inappropriate dig square" cancels after
   the pit fix (gamelog 17416710..17513722): find the writer of the
   CarveDownwardStaircase at 17,27,175 (surface grass, designation priority
   4000). `dfai-pit status` prints "not crushing, the remains of  lie
   there" with an empty name.
   Run 38: still "not crushing, the remains of  lie there" (2536 dropped
   down the chute): the crusher is held by an own-civ hf corpse with an
   empty name, so it may never crush again. Find that item at the crush
   tile (hf with no name: a pet? a were?) before touching the rule.
   Run 99: stair mark part -> Waiting "Stair mark under a hatch" (the
   writer is checkroom's room::dig on df-ai's surface outpost; C++ built).
   Run 230: pit status text is fine now ("pit: running: 2 in the pen
   alive, 31166 items crushed ...", no empty name); nothing left open here
   but the Waiting stair item. Close at the next FIX_PLAN tidy.
12. (run 18: cause found, see Waiting "Safety burrow never grew")
   **Civilian alert vs hauling (run 14).** During the 172-06-02..04
   civilian alert (Safety burrow), civilians cancelled "Store item in bin:
   Drop-off inaccessible" 2535 times (half of 5000 gamelog lines; gem
   cutter 710, a child 652, woodcutter 582, surgeon 389) plus "Forbidden
   area" store/harvest/build cancels. Stopped when the alert lifted. Low
   harm (log spam, wasted ticks); idea: during the alert, suspend
   StoreItemInBin/StoreItemInStockpile jobs whose destination lies outside
   the Safety burrow, release on lift.

## Waiting to verify

- **Run 337 (01:56): the game laptop is OFF the network since ~01:33**
  (army-watch cron's first ssh timeout 01:35; no SSH banner anywhere on the
  /24, no mDNS). Nothing below was re-checked; owner pinged once. Next run:
  if it is back, check for a crashlog / lost game time (df-ai.log date going
  backwards) and that the supervisor relaunched DF, then carry on with 87.
  Run 338 (03:04): still off (ping and the /24 SSH sweep find only this PC
  and the Debian box). No second ping (one sent at 01:56).
  Run 339 (04:07): still off (same /24 sweep, no mDNS name). Third blocked
  run in a row: run 340 reviews the approach per RALPH.md.

- **Swap run 336 (00:39-00:43):** dll-keep/r335 md5 28c2bb5a installed
  (laptop md5 match, loaded the swap's autosave 3, no new crashlog), carrying
  82, 84, 85 and 86. Verify those at their next real event.
- **85. The broker was also a library scholar and researched while the
  caravans waited (run 334, system conflict: AssignOccupationExclusive vs
  FillSeatsExclusive; C++ BUILT md5 591c8df1 dll-keep/r334 with b8f1adc
  (item 84), NOT swapped: 6 h rule to ~00:31).** Sculpturebells df-ai.log:
  Ingish "Martyrlance" made SCHOLAR at the library 116-02-09 (a Peasant),
  appointed broker 116-09-12 (FillSeats checks noble posts, not location
  posts; the occupation assigner skips nobles, but only at assignment).
  Spring visits: 117-02 "Broker took too long" fallback; 119-01-13..28
  ~60 "Waiting for the broker ... Research / Ponder" lines (15 game days)
  before the 119-02-01 trade; 120-01-15..22 7 days. The bookkeeper
  (Windygolds) and manager (Alliedwind) were scholars too. Fix C++:
  update_locations takes every holder of a TRADE / ACCOUNTING /
  MANAGE_PRODUCTION position off any location post except DOCTOR ("[LOCATIONS]
  took X off the SCHOLAR post: an administrator's post comes first");
  FillSeats prefers candidates with no occupation (+500000). Live (Lua tick,
  same lever): all 3 taken off SCHOLAR at 120-321729; 2 min later 0
  occupations each (broker StoreItemInBin, bookkeeper PenLargeAnimal,
  manager FellTree) and the old plugin refilled the 3 scholar slots with
  civilians (Bookbrains, Caverncities, Figurelance; 14 of 14 filled).
  Verify at the next spring caravan (121-01): the broker reaches the depot
  within ~2 game days of the first "Waiting for the broker" line and no
  Research job in those lines; after the swap no "[LOCATIONS] took" line
  repeats for the same dwarf.
  Run 335 (121-01 caravan, old plugin, hand fix only): research part
  CONFIRMED (0 Research/Ponder in the 14 broker lines 01-15:0635..01-18:0785,
  was ~60 in 119-01), trade began 01-19:0585, i.e. 4 game days from the
  first wait line (119: 15, 120: 7), so the 2-day mark is missed: she
  spent 01-15..01-17 on one "Drink" job (2 game days, cause not probed) and
  01-17..01-18 on "Store item in bin". Still waits for the swap (no
  "[LOCATIONS] took" repeats); the drink trip is a new lead if it repeats.

- **86. Strange-mood leather lost to leather-goods orders, and the mood's
  tanning orders cancel for good (run 335, system conflict: population_mood
  leather path vs Stocks supply orders; C++ BUILT, NOT swapped: 6 h rule to
  ~00:31).** Sculpturebells: every leather mood since 117 ordered "Tan a
  hide" before any hide existed (#3741 117-10, #4075 119-05, #4238 120-02/06,
  #4393 121-01); #4393 was still active 2/2 at 121-03 and DF posted a job
  that cancelled "Tan a hide: Needs unrotten tannable body part" ~1040 times
  in the last 44000 gamelog lines (0 hides on the map: DF's reagent test
  `matchesRoot` over 632 corpse pieces). Zan "Craftfleshy" (mood 121-01-05,
  SKIN_TANNED): a hide WAS tanned (gamelog "Tan a hide (1) has been
  completed" after the guinea slaughters), then "Make leather backpack",
  "Make three leather waterskins" and "Make leather quiver" finished within
  ~100 lines; the mood waited until the cheat at 02-06 (thirst 42975), as
  Kadol's 120-06 mood did (cheat 07-08). Fix (stocks_forge.cpp
  input_holds): "a tannable hide" hold for one-time TAN_MAT reaction orders
  (DF's own `reaction_reagent::matchesRoot`, verified in Lua: brew reagent
  282 of 401 plants), "tanned leather" hold for one-time leather-goods
  orders whose budget leaves out what strange moods wait on (log "a strange
  mood waits on N"). Live: #4393 held by hand at 121-120850 with the same
  condition (AtLeast 748 corpse pieces, inactive). Hand hold CONFIRMED:
  0 Tan cancels in the next 219 gamelog lines (~21600 ticks; ~5% of lines
  before, i.e. ~10 expected) while bone-craft cancels went on (41). Verify: the next leather mood
  gets its hide without the cheat, and no "Make leather" order finishes
  while it waits.

- **88. Rock-block mood with ONLY economic stone loose (run 336, system
  not doing its job; C++ BUILT md5 0b425be6 dll-keep/r336, NOT swapped: 6 h
  rule to ~06:40).** Right after the r335 swap, Litast "Hotoars" (Planter,
  StrangeMoodWeaver, needs 2 rock blocks + a boulder) logged "no free
  non-economic boulder exists" / "fortress has none" every pass: every
  reachable free boulder was economic (221 gypsum, 83 tetrahedrite, a few of
  each ore and gypsum-class stone; 0 plain stone in reach, 47 free stone
  unreachable), and the freer may not free ores, flux, fuel or plaster
  stone. Live test: a hand ConstructBlocks job in mason's 4379 PINNED to
  GYPSUM (economic flag left on) was cut within ~4000 ticks and the mood
  attached the gypsum blocks. Fix: `mood_surplus_econ_stone` (economic stone
  with 20+ reachable boulders, not a metal ore) is the fallback in both the
  order path and the direct-job path; the job/order is pinned, the flag is
  kept. Verify after the swap at the next rock-block mood: "pinning the
  blocks to economic" line and the blocks attached with no cheat.

- **84. CONFIRMED run 336 (soil part).** After the r335 swap (00:43) the same
  kind of mood (Litast, rock blocks) logged no "sandy clay blocks job" line
  (old plugin: 4-7 per pass right up to the swap); the new code found no
  usable stone and said so (that gap is item 88). The post-mood
  never-drank question stays open in item 84's text below.
- **84. Mood rock-block help put "sandy clay" (soil) block jobs in the
  mason's 229 times (run 333 found it; fixed by the mood watchdog's commit
  b8f1adc 20:42, C++ `mood_block_stone` skips soil boulders; NOT built into
  a kept dll by this run, NOT swapped: 6 h rule to ~00:31).** Sculpturebells
  120-02-14..04-08, Kikrost "Dunesmirror" (Fishery Worker, needs rock
  blocks): item 80's direct-job path picked the commonest free non-economic
  boulder material, which was sandy clay (collected clay, not stone); each
  job vanished at once (gamelog 231 "Make sandy clay blocks: Needs sandy
  clay") and was re-placed every pass (229 "[MOOD] ... put a sandy clay
  blocks job" lines). The mood ran ~8 weeks (thirst 40067 at 04-03); he
  made his artifact, was drafted Recruit at the 04-23 ambush, stood down
  04-26 and died of thirst 05-06 (thirst 75001, hunger 78921, sleep 82192 at
  10,74,162, a stockpile in the fort group): he never drank, ate or slept in
  the ~4 weeks after the mood. Why not after the stand-down is NOT known
  (job lost at death). Verify after the next swap: no "Needs <soil>" block
  cancels at the next rock-block mood. Next post-mood dwarf with thirst
  > 50000: log job + path.dest every ~200 ticks until he drinks.

- **82. Caravans that arrive together are never traded with (run 331,
  system not doing its job; C++ BUILT md5 ddda09db dll-keep/r331, NOT
  swapped: 6 h rule to ~00:35).** Sculpturebells df-ai.log 115-119: one
  trade a year (spring, çomosalore/Belrokdur alone); every summer (116-07,
  117-07, 118-07) 2-3 caravans (Zarsolon, Lòr Rafum, Sodel Ngotûn) stood
  at the depot together and perform_trade logged "More than one caravan is
  at the depot; leaving the trade to the player" and latched did_trade, so
  none of them traded (owner process: trade with every caravan). The old
  comment said items carry no link to their caravan, but trader goods hold
  an ENTITY_ITEMOWNER ref (set_item_owner_entity, DFHack #6051). Fix:
  perform_trade takes the first AtDepot caravan not yet traded this visit
  (Population::traded_caravans, cleared when no trader is on the map), Run
  counts only trader goods owned by that civ (unowned goods only when one
  caravan is there), and after a deal with another caravan still pending
  the broker stays and the depot is topped up ("Another caravan is still to
  trade with; the broker stays at the depot (N more goods marked)").
  Verify after the swap at the next multi-caravan visit (summer): one
  "Traded ..." line per caravan, no "More than one caravan" line, no
  "did not apply cleanly". Probe: r331v.sh (trade lines per visit from the
  df-ai.log tail). Also seen, not fixed: the broker spent 119-01-13..02-01
  researching in the library before the spring trade (18 days).

- **80. A mood's rock-block help freed a FUEL stone and placed jobs on
  unreachable stone (run 328, system not doing its job; C++ BUILT md5
  23a17f4e dll-keep/r328, NOT swapped: 6 h rule to ~18:31; swap dll-keep/r329
  instead, which carries this fix too).** Sculpturebells
  117-10-09..13, Astesh "Walldriven" (Carpenter, needs rock blocks): the
  mood handler set lignite non-economic (its keep list knew FLUX/COAL/GYPSUM
  classes, but lignite and bituminous coal carry only CAN_GLAZE; the coke
  reactions name them by material), ordered "Make four lignite blocks" (2),
  which used the 2 lignite and then sat at 1 left cancelling "Needs lignite"
  daily; then the "order stuck" path put a claystone ConstructBlocks job
  into mason's shops 15 times in 3 game days, each cancelled "Needs
  claystone": all 18 free claystone boulders lie in walk groups 2/126/127,
  every mason shop in group 1 (that path counted boulders with no reach
  test). The mood itself finished (alder bin artifact). Fix C++
  population_mood.cpp: never free a stone any reaction names as a reagent;
  the direct block job counts only boulders reachable from the chosen
  workshop. Live cleanup (Lua, on a tick): lignite economic 0 -> 1, order
  3742 held with "at least 1 lignite boulder" (inactive now). Verify after
  the swap: no "[MOOD] ... freed lignite/bituminous" line, and at the next
  rock-block mood no "Needs <stone>" cancel run after an "order stuck" line.
  Probe: r328l.lua / r328c.lua (boulders by group, block orders).

- **79. Archer posts sent a crossbow squad out past the fort to a cyclops
  (run 326, system conflict; Lua DEPLOYED md5 fd6603cb).** Sculpturebells
  116-11-05..08: the cyclops Deler Agesglows came onto the surface pens
  (~30 tiles SE of the gate 42,62,168), killed a peacock, then Recruit Ilral
  Glowmirrored in the Pen at 64,83,168 (116-11-07), and died 11-08 to
  Oddom Siegeabbeys. df-ai's own kill orders came only 11-08:0931, once it
  reached the home box (stay-home rule, as the owner wants), but
  dfai-archer-posts had already posted the ranged squads ("is in the fort!
  The archers take up a post 8 tiles off"): its `close` test is "within 15
  tiles / 3 z of ANY citizen", and citizens in the outdoor pen made it
  close. Ilral's hf FORMER_SQUAD link = squad 156, one of the 3 ranged
  squads. df-ai's stay-home cancel strips only KILL orders, never the
  script's MOVE orders. Fix: posts only for a beast that is at home by
  military.cpp target_at_home's rule (not outside, or inside the dfai-walls
  box, or within 15/15/3 of the entrance), and every post tile must pass
  the same test; an away beast gets the status "X is out past the fort:
  the archers stay home". Dry run live: at_home(64,83,168) false,
  (42,34,167, run 325's death spot) false, entrance and 8 tiles off it true;
  a pretend beast at the cyclops spot gets no post, one at 48,66,168 gets
  40,62,168. Verify at the next great beast on the surface: no "Archers
  posted" announcement while it is out past the home box, the status line
  says so, and a post once it comes within 15 tiles of the gate. Also
  Nish Shotcopper (Wrestler, civilian) died to forgotten beast Mevena
  Holeswam at 21,82,111 (indoors, 116-11-02) during the alert; not looked
  at this run.


- **76. Owner's floor bars and farm-house roof guns (region18; Lua only, no
  swap).** New `dfai-grates` (onMapLoad line 76 on the host) finds every
  open hole in the ground that drops onto roofed fort floor and puts floor
  bars over it, using a free metal bar. If no bar turns up within 2 days it
  builds a plain floor instead. It skips mist-generator holes (screw pumps
  nearby), wells, hatches, dumps, pits, water, trees and gaps beside built
  roofs. It also opens the owner's vents over the still, kitchen, tanner,
  butcher and fishery, but only while a metal bar is free.
  - Live on Sculpturebells 115: 6 holes found (into bedroom zones, 4
    stockpiles, a tomb) and all 6 bars are built. The next `find` reports
    0 holes.
  - The owner's save scans clean: his bars count as plugged.
  - No stream workshop is under open sky, so no vents were opened there.
  - `dfai-farmhouse` now adds the owner's 5 bolt throwers on the farm-house
    roof (3 on the back wall, 2 on the side walls, facing out, FireAtWill).
    They order parts for the ones still missing. 2 of 5 were built within
    minutes.
  - To verify: all 5 guns get built and fire at a real invader; the bars
    stay put.
  - Run 323 (115-177k): roof guns 5 of 5 built; still 6 bars, 0 floors.
    Left: the guns firing at a real invader.
  - Run 325 (116-222k): 10 holes barred, 0 floors. The guns FAILED their
    test: two ambushes, 0 shots, 44 "Forbidden area" cancels (civilian
    alert), see Open 78 / Q31.

- **75. Owner's farm house and river hospital complex (read from his manual
  save region18; Lua only, no swap).** `dfai-farmhouse` puts up a walled,
  roofed 10x9 surface farm house with two 3x3 plots; it was built on
  Sculpturebells at 65,57,168 and is planting potatoes. `dfai-hospital-complex`
  is the owner's three-level river hospital. On the stream it says "no river
  or brook near the fort" and does nothing. It was tested on a local copy of
  region18 from start to finish: 568 tiles dug, cistern 341/343, hall and
  service room dry, hall and wing zones both on location 18, fishing and
  water-source zones set. Both are in onMapLoad.init lines 74-75. To verify:
  the farm house plots get harvested and stay roofed; on the next fort with
  a river, the complex is built and stays dry. Known gap: the hospital
  location's `contents.building_ids` lists only the hall zone, though the
  wing zone has location_id 18.

- **71. Owner's barracks and tavern (main session, 2026-12-21, commit
  35693f7; SWAPPED 2026-12-21 ~06:40 md5 7f807650, which also carries runs
  317-320 incl. items 64 and 68 below: they are LIVE now, verify them too).**
  Read from the owner's manual save region18 (lessons.md "Tavern and
  barracks, read from the owner's manual save"). Barracks: a Barracks zone
  over the two-level range (plan archery_range[10]), main_barracks() prefers
  it, armor stands + weapon racks on the back row, cabinets on a side wall,
  no beds; no new per-squad barracks rooms (assign_barrack_squad returns,
  priorities skip planned barracks). Seen at once on Sculpturebells 114-03:
  zone 7632 painted, 12 squads moved off 3772, 12 pieces placed (5 stands,
  5 cabinets, 2 racks: weapon racks short). Tavern: at 30+ citizens
  update_locations runs `dfai-build ensure grand_tavern` (28x16 open floor,
  goblet chest, booze + meals piles in the far corners, zone
  m{location=tavern}), then `ensure rented_rooms` (owner's rooms.csv: 14
  rooms off a 2-wide hall, Dormitory zone joined to the public tavern); the
  public tavern is now the BIGGEST tavern by MeetingHall tiles; plan
  second/third taverns removed and gated. Ordered on Sculpturebells
  114-03-03, queued behind a hospital and the music hall. Verify: the grand
  tavern dug, zoned and opened to visitors ("opened <name> to visitors"),
  dfai-instruments placing instruments in it, rented rooms built and in the
  tavern's building_ids, no tables in it; squads training on 4229/7632.

- **Holidays drank the fort dry (run 316, system conflict: dfai-holiday's
  calendar vs drink supply; Lua DEPLOYED md5 7cd1fab5).** Sculpturebells
  (riverless, no water at all): Harvest Fest 109 began at 109-302k with
  215 drinks for 89 dwarves and ended at 336k with 109 (history.json); with
  brewers and farmers parked and only 18 food tiles planted, brewing then
  failed ("Brew drink from plant/fruit: Needs unrotten fermentable ..."
  814 cancels after it), drinks hit 22-30 at 110-0..33k, and 4 healthy,
  unwounded civilians died of thirst 110-02-19..03-19 (Såkzul, Deler, Thob,
  Logem; all in the fort walk group, 0 wounds). Fix: a calendar holiday
  waits inside its 7-day window until drinks >= 3 per citizen ("is put
  off: only N drinks in the barrels"), and any holiday ends early under 1
  per citizen ("the barrels are running dry"); status prints the drink
  line. Live at deploy: 352 drinks for 110 (needs 330), Harvest Fest 110 in
  22 days, drinks falling ~100 per 20k ticks. Verify: the put-off line (or
  the fest starting with >= 3 per dwarf), and no thirst deaths after it.
  Run 316, 110-302k+: FIRED: gamelog "Harvest Fest! is put off: only 314
  drinks in the barrels for 110 dwarves", holiday not active at 110-308869
  (294 drinks). Left: the early-end path (untested) and no thirst deaths
  through winter 110-111.

- **Deep fort corridor dug away from the lake, so its well was never
  possible (run 315, system not doing its job; Lua DEPLOYED 22:55).**
  Sculpturebells 109-05-14: pump operator Atîs (hf of unit 2521) died of
  thirst in the deep fort's hospital bed (zone 4169, 77,61,132) after a
  gray langur fight; gamelog shows ~40 "Give water / Clean patient: No
  water source" cancels and "1 wounded dwarves are dangerously thirsty"
  first. The map has NO surface water (freezing, riverless site); the only
  water is a cavern lake at z121-122 (960 tiles, x5-95, y1-44). The deep
  fort (corridor 89,65 -> 65,65 at z132, dir -1,0) took the longest sealed
  run west; the lake lies 20 tiles north, so dfai-wellshaft ('no well site
  by the deep fort') never found a floor above water; 5 hospitals "served
  by none". A shaft from the main fort (65,17 z164, 39 levels, water 42
  down) started only now. Fix: `plan_corridor` ranks corridors that pass
  over lake water first, then nearest the lake, then longest; new dry run
  `dfai-deepfort corridor X Y Z CAVERN`. Live dry run from the real stair
  89,65,132: new pick heads 0,-1 (north), over the lake; columns 89,41-44
  read rock 131-129, air 128-123, water 7/7 at 122 = a 10-level well
  instead of 42. Live fort unaffected (its deep fort is past planning).
  Verify at the next fort that builds a deep fort over a lake: "deep fort
  ... has its well" in dfai-wellshaft status and a hospital served.
  Watch meanwhile: the 65,17 shaft's "N of 39 levels to go" falling.

- **A new site thrown away because df-ai's plan "didn't fit" (run 313,
  system not doing its job; blueprint data DEPLOYED 20:15).** Furynet fell
  18:13; the next site, Mortaldyes (region tile 12,23), failed all 50
  planning attempts (25 full + 25 half-scale, "Failed to build blueprint"),
  the supervisor abandoned it after 5 min and burned a site (~7 min of
  menus on stream); Sculpturebells then passed only at attempt 24 of 25.
  Per-attempt unmet sets (df-ai.log 3967343..3968040): the mining shaft
  segment (`tlg01_mineshaft_segment`, min 1) was missing in 43 of 50
  attempts, and 4 half-scale attempts (the first one included) failed on
  it ALONE; the half-scale retry keeps a min of 1 at 1. Fix: min 0 for the
  segment in plans/tlg01.json (via tools/gen_tlg01.py) and generic01.json
  (the surface mining shaft is optional; nothing in the C++ needs it);
  the well stays at 1. bpcheck: tlg01 5/5, generic01 3/3 sims meet all
  minimums. Installed on the game host (df-ai-blueprints/plans/tlg01.json
  md5 4a930f8a); plans are read only at a new embark. Verify at the next
  embark: "Planning complete" with no "rejected after embark", and the
  attempt number it took.

- **Crossbow squads set up with NO bolts (run 311, system not doing its
  job; C++ BUILT md5 cc5fe901, kept in C:/dfbuild/dll-keep/r311, NOT
  swapped: 6 h window opens 21:22 and two great beasts are on the map).**
  Run 312: Furynet fell (106-02); r311 superseded by dll-keep/r312 (same
  fix + run 312). LIVE since the run-314 swap (21:34). Run 314 before-probe:
  Sculpturebells has 3 squads (14 members), 0 crossbows held, 0 ammo
  specs, so nothing to repair yet.  Run 315: the repair FIRED: df-ai.log 108-11-24 "[MILITARY] squad Tun's
  Squad: crossbow uniform had no bolts: added metal bolts for combat, bone
  and wood for training"; squad 146 now 8 crossbows, 3 ammo specs, 8
  stacks assigned. But 0 bolts in quivers (Harvest Fest on) and only 2 of
  8 positions have a quiver: `ai report` quiver 0 / 6, no MakeQuiver order
  open, 8 free tanned skins, gamelog "A gray langur has stolen a (badger
  leather quiver)!" x2; ammo_combat 0 / 270 (no metal bolts; 332 training
  bolts). Next: after the holiday, quivers per position and bolts in them;
  if quivers stay short with skins free, why no quiver order.
  Verify in Sculpturebells once it has a crossbow squad:
  its ammo.ammunition holds bolt specs and quivers fill.
  Furynet 105-11-15..12-03: forgotten beast Oggez (fire, 1420) killed 48
  dwarves (pop 104 -> 55). df-ai logged "no squad with ammunition at home,
  melee squads go in" for 13 game days while squads 7/133/136 carried 24
  crossbows with 0 bolts: their ammo.ammunition was EMPTY. ApplyUniform
  set the bolt specs only when a weapon spec had indiv_choice.ranged, but
  the game's "Crossbows, metal armor" uniform (and our own fallback) names
  the crossbow subtype with indiv_choice 0. Same at the brush titan 104-04.
  Fix (population_military.cpp): squad_uniform_ranged() (weapon spec
  subtype with skill_ranged, or indiv ranged) + shared add_bolt_specs();
  ApplyUniform uses both, and the daily pass in ranged_squads_to_ranges
  repairs any crossbow squad with no ammo ("[MILITARY] squad X: crossbow
  uniform had no bolts"). Live hand fix (same three specs, Lua on a tick,
  scratch r311fix.lua) at 105-11-28: within ~3 real min squad 7 had 22
  stacks assigned and 23-25 bolts per quiver (73 in quivers, was 0), and
  df-ai switched to "crossbow squads shoot it; melee squads hold" and
  "Ordering squad Avuz's Squad ... (archers shoot it)". Deaths went on
  (14 more by 12-03, incl. crossbowman Kumil), so the fight isn't won.
  Verify after the swap: the repair line for any new crossbow squad,
  quivers > 0 in every crossbow squad, no "no squad with ammunition"
  line while one exists.

- **Dump marks stranded with no garbage dump zone (run 310, was Open 63;
  C++ BUILT md5 7c8f9851, kept in C:/dfbuild/dll-keep/r310; LIVE since the
  run-314 swap of dll-keep/r312 (21:34; Sculpturebells before: 1 active
  dump zone, 3 loose dump-marked, 0 rotten, 2 DumpItem jobs).** New `fort_has_dump_zone()` (population.cpp,
  any active ZONE_DUMP civzone). Without one, dump_rotten marks nothing
  and takes the dump mark off loose rotten items not in a job (log
  "[REFUSE] no garbage dump zone: unmarked N rotten items ..."), and
  Stocks::update_corpses skips marking too (else the two passes would
  mark/unmark the same corpse every pass: it only checked df-ai's
  PLANNED dump room). Furynet has dump zone 317, so no change expected
  there (probe r310d: 1 active dump zone, 4 loose dump-marked, 1
  rotten). Verify after the swap: in Furynet no new
  "no garbage dump zone" lines; in the next fort before its dump zone
  exists, rotten corpses outside unmarked and carried to the refuse
  yard pile (dfai-refuse-yard).
  Old text: (C++, next swap batch) **dump_rotten marks rotten refuse for a dump
  zone the fort may not have (run 306, system not doing its job).** Furynet
  101-04 (20 citizens): 0 Dump zones, 12 loose CORPSE outside all
  dump-marked, 2 of 9 corpse pieces dump-marked. A dump-marked item only
  goes to a garbage dump, never to a stockpile, so with no dump zone those
  marks strand it even though the run-306 refuse yard would take it. Fix
  idea: Population::dump_rotten (population.cpp) marks only while a Dump
  civzone exists in the fort group, and clears its own marks on items
  that a refuse/corpse pile accepts when none does. Probe: dump zones,
  dump-marked loose refuse by outside/inside, DumpItem jobs.
  Run 307: Furynet now has a dump zone (317 at 2,52,168) and, with the
  outdoor order on, its 12 stranded marks were dumped (0 left); the bug
  stays for any fort without a dump zone.

- **Outdoor refuse order stays off while a garbage dump is open-air (run
  308, system conflict found in our own code: run 307's dfai-refuse-yard
  turns on standing_orders_gather_refuse_outside, which population.cpp
  never sets because at Quakefocus haulers fetched dumped refuse back out
  of an open-air pit and the next load killed 8; Lua DEPLOYED).** danger()
  now first asks outdoor_dump(): any active Dump zone tile that is outside,
  or whose refuse lands on an outside tile (walk down through EMPTY /
  RAMP_TOP, or a Hatch on the zone tile, up to 40 z), keeps the order off
  ("garbage dump N drops refuse under the open sky at x,y,z"); cached 1200
  ticks. New `dumpcheck X Y Z` dry run. Furynet 103-120k: its one dump
  (317, 1 tile at 2,52,168, constructed floor over an 11-level shaft to
  z157, all inside) -> no block, order stays on; dumpcheck on a refuse-yard
  tile (67,22,171, open air) -> "order would stay off". Verify: in a fort
  with an outdoor dump (an owner fort df-ai takes over), status shows
  "off (garbage dump ...)".

- **Refuse and corpse pile like the owner's fort (run 306, owner Q27
  answer; Lua DEPLOYED, new loop `dfai-refuse-yard`, onMapLoad).** Owner's
  watch-session fort (events.jsonl): pile 8 at 100-02-17, corpses+refuse
  (sp_flags 24), 4x3 on open ground by the entrance, grown to 8x9 at
  104-11-25. Now once a game day: if no pile taking both corpses and refuse
  stands on an open-air tile, place one (8x6 / 6x5 / 5x4 / 4x3) via
  quickfort `yr{name="refuse yard"}` with dfai-surface.find_near_gate
  (open-air, walkable, no zone, not a df-ai planned room, off project
  boxes). Furynet 101: placed pile 220 (8x6 at 67,22,171, entrance
  72,48,171), every refuse/corpse sub-list on (1061/1061), next pass
  adopted it (no second pile). Right after Spring Break ended (tick
  ~145.9k): 8 CORPSEPIECE on it, 8 StoreItemInStockpile jobs to it (2
  worked). Verify: next run, items on pile 220 rising, no second pile, no
  miasma complaint; if the pile fills (48 tiles), grow or add a second.
  Outdoor rubbish needs the standing order (Q28); stranded dump marks are
  Open 63. Run 307: still pile 220 only, 1-2 refuse items on it (was 10
  at run 306; not checked where they went). Old item 58 (owner chose this): 58. **Dump-marked items outside are never dumped: "Workers gather outdoor

- **Calendar holidays on a brand-new fort (run 305, system conflict:
  dfai-holiday's calendar vs df-ai's food-first embark).** The owner's
  session retired Chantedink for a new world (09:36-10:14; region4, fort
  Furynet, 7 dwarves, year 100). Spring Break (Hematite 1, 28 days) fired
  in its first summer and parked all 637 labors of the 7 founders (8
  drinks, no farm yet); calendar_check had no size test. Fix Lua: a
  calendar holiday is skipped for the year (announced) while citizens <
  20 (`MIN_CAL_POP`); the Desk's `start` is unchanged. DEPLOYED 10:33
  (parse ok). That holiday ended by itself at ~100 FPS (labors 637 back,
  tick 135k). Verify: Harvest Fest (Moonstone 1, tick 302400) in Furynet
  logs "[holiday] Harvest Fest! is skipped this year" while pop < 20 and
  `dfai-holiday status` stays "at work".
  Run 306 (101-145k): Furynet reached exactly 20 citizens before the next
  calendar date, so Spring Break 101 ran (allowed at 20; 28 days, labors
  back at its end) and no skip line exists. Can't verify here any more:
  waits for the next new fort's first holiday date.

- **Siege kill orders flip at the stay-home line: "murder ball" order /
  "out past the fort: the army stays home" cancel / order again (run 294,
  system conflict: target_at_home's 15-tile box was both the take and the
  keep test; C++ BUILT md5 4802503a (C:/dfbuild/dll-keep/r294, base = the
  owner session's 20:45 swap b937a73d), NOT SWAPPED: siege on the map, and
  the owner session swapped at 20:47).** Chantedink 281-07-11.. goblin siege
  (123 goblins, 3 trolls, 30 giant cave swallows at 281-216k; alert on,
  battle stations): in the timeline since the 281-07-06 load, 240
  squad/target pairs, 160 of them flipped 2-3 times (O-C-O / O-C-O-C) in two
  game days; 176 "out past the fort" cancels in 3 bursts (07-12:0528 32,
  07-13:0328 128, 07-14:0128 16), each followed by the same targets ordered
  to all 16 squads again ~200-400 ticks later. 14 own dwarves struck down on
  the entrance slope 32-39,20-31,175-176 at 281-215.7k..216.4k (Recruits,
  Wrestlers, Speardwarves). Fix (military.cpp target_kept_home): a target a
  squad already holds stays at home while within 20 tiles / 4 levels of the
  gate (take stays 15 / 3). Probe after a swap, at the next siege: per
  squad/target O/C state changes in the df-ai.log slice (r294n.sh's awk),
  expect max 1 (O then a final C when it leaves or dies), and "out past the
  fort" cancels only for targets that really walk off. NOTE: the owner
  session builds from test-build-wd4062 too; if it swaps first, this rides
  along (check the dll md5 / pdb for target_kept_home).
  Run 295 (281-304k): the siege ran to 08-13 on the old dll and the fort
  fell from 117 to 7 citizens: 137 own dwarves killed after 281-07
  (122 in 07, 15 in 08; 98 INSIDE, 39 outside; 89 squad-linked, 48 not;
  r295p.lua). Over 07-11..08-11: 6026 murder-ball orders vs 2551 "out
  past the fort" cancels (the run-294 flip, all siege long, 972 on 08-08)
  AND a second flip: 1521 "invader still far off: holding at the muster
  point" cancels for 53 goblins from 07-22 (each O/C 4-5 times, a day or
  two apart; e.g. "Blisterhate" killed a dwarf 07-22:0280, cancelled
  07-22:1130). Those targets were at home (no out-past cancel) but not
  close, which with b937a73d's tests can only be an indoor tile >25 tiles
  / 6 z from the gate and >10 / 2 z from every citizen: goblins inside the
  fort, dropped by the army. Fix 2 (military.cpp invader_close): an
  invader in fort-dug space is always close. BUILT md5 d812f95d
  (C:/dfbuild/dll-keep/r295 = both fixes; SUPERSEDED by dll-keep/r297 (run 297, adds the slab do-now fix): swap r297; stage the two helper dlls from
  the laptop before swapping), NOT SWAPPED: 6 h rule (owner session swap
  20:47, window after 02:47). The one invader left above the pit is a
  riderless? giant cave swallow at the map edge (95,0,190; rider not
  checked; Q18/Q26 allowed swaps with a lone out-of-reach flier/mount). Probe after the swap, at
  the next siege: "still far off" cancels for targets on indoor tiles = 0;
  O/C flips per pair <= 1 for both reasons.
  Run 299: SWAPPED 03:06 (r298 carries runs 294+295, md5 aa53b092);
  waits for the next siege.

- **Food plots replant a crop the fort can't use (run 287, system
  conflict: Stocks::farmplot vs every workshop queue; C++ BUILT md5
  a96f1ce6 with runs 284/285/286, NOT SWAPPED: 6 h rule, window after
  13:27).** Chantedink 279-06 (47 citizens, 14 soldiers): 17226 free
  plump helmets, 24686 plants in all, 11416 meals, 4603 drinks; 684 farm
  tiles (432 fallow for lack of seeds, 144 plump helmet); 17-18 of 33
  civilians on PlantSeeds (56 jobs) in two snapshots 8 s apart, while all
  4 farmer's workshops (PROCESS_PLANT_TO_BAG first, ProcessPlants order
  16520 at 29/30 since run 278 never posted behind it), the 4 querns (8
  MillPlants) and the kitchens sat unworked. Not a holiday (`at work`).
  farmplot had no stock cap for food crops. Fix (stocks_farm.cpp
  crop_overstocked): a food crop whose free plants pass max(2000, 150 per
  citizen) is dropped from every food plot but the first; wanted again
  below 3/4 of that; log "[FARM] <crop>: N free plants vs M wanted".
  Probe after the swap: that log line for MUSHROOM_HELMET_PLUMP, plump
  tiles in the current season down from 144 to ~9 (r287f), PlantSeeds
  workers down, ProcessPlants/MillPlants jobs worked, free pig tail seeds
  above 2 (r287h). Item 55 rides on this.
  Run 288: Harvest Fest 279 began right before 279-310k (28 days, every
  labor parked): judge the planting/workshop probes only after it ends.
  Run 289: SWAPPED 13:33 (md5 a96f1ce6 on the laptop, Planning complete
  still 8, no tick lost). The new code acts: "[FARM]
  MUSHROOM_HELMET_PLUMP: 17460 free plants vs 8100 wanted: only the first
  food plot keeps growing it" at 280-01-19. PlantSeeds jobs 53 (15
  worked) at 280-1.9k before the swap -> 24 (1 worked) ~5 game days
  after. ProcessPlants 0/4 and MillPlants 0/8 still unworked. Next: plump
  tiles in season 1 (summer), ProcessPlants/MillPlants worked, free pig
  tail seeds.
  Run 290 (280-125k, summer): plump helmet tiles this season 144 -> 9
  (r290b: cave wheat 27, pig tail 9, quarry 9, 630 fallow of 684); the
  crop part works. Spring Break holiday on (7.6 days left), so
  ProcessPlants 0/4, MillPlants 0/8, PlantSeeds 0/35 are void: re-probe
  the workshop part after the holiday, then close (item 55 rides on it).
  Run 291 (280-270k, at work): free pig tail seeds 2 -> 28, cave wheat
  63, PlantSeeds no longer in the top 25 job types. ProcessPlants 0/4,
  MillPlants 0/8, PROCESS_PLANT_TO_BAG 0/4 still unworked in two
  snapshots, but 24 of 68 adult civilians were building furniture for
  ~9 migrants' bedrooms and 9 filling barrels, then ~45 went dumping
  (the backlog above): re-probe once those waves settle.

- **Dead dwarves' bedrooms were torn down and rebuilt: freebedroom
  deconstructed the bed, chest, cabinet and statue and dropped the zone
  (run 279, system conflict: take-down / re-furnish churn; C++ SWAPPED run 284 07:27, md5 49a0d1c3).** Chantedink 277-09-16..21 siege:
  70 own dead (62 squad-linked), 66 "free bedroom" lines, and 156
  DestroyBuilding jobs queued (Bed 47, Box 34, Cabinet 38, Statue 37; 2
  worked; squad 37 soldiers on 3 of them mid-siege). getbedroom gives the
  next dwarf the same room and furnish_room builds it all again. Fix
  (plan_assign.cpp Plan::freebedroom): clear the owner only; furniture and
  the Bedroom zone stay, and only furniture whose building is gone gets
  bld_id -1 so it's rebuilt at the next assignment. The 156 queued jobs
  are left alone (the old plugin already set their bld_id -1; cancelling
  them would leave df-ai placing a second bed on the same tile). Probe
  after the swap, at the next deaths: "free bedroom" lines vs
  DestroyBuilding jobs on Bed/Box/Cabinet/Statue (expect 0 new), and a
  later "assign bedroom" for such a room posts no ConstructBuilding.

- **Catacomb wings dug for dead livestock: 41 wings of 18 stone coffins
  in a stone-short fort (run 277, system not doing its job; Lua DEPLOYED
  dfai-catacomb md5 75fd89bc, dfai-fort-health md5 cea25eca).**
  Chantedink 277-152k (probes r277c/d/e/f): `dfai-catacomb status` "113
  unburied, 49 of them can be carried in, 0 tombs free" with a new wing
  furnishing 0 of 18 coffins; census() took every dead unit of our CIV
  with an hf id, and 36 of the 49 reachable were livestock (27 goats on
  surface floor, hens, sheep, a llama), 13 pets (PetOwner set), 0 fort
  members (all 44 members' bodies are out of reach: 38 forbidden in g0
  water, 5 at the pit bottom, 3 on ledges). Site data: 41 finished wings;
  857 tomb zones. fort-health check_coffins counted those 46 out-of-reach
  members as unburied and 27 UNBUILT coffin sites as empty (30 "empty",
  3 real). Changed: census counts hf linked to plotinfo.group_id or
  `relationship_ids.PetOwner ~= -1`; check_coffins counts unburied only in
  the fort walk group (prints "(N out of reach)") and empty only built
  coffins. Live: census 116/49 -> 59 unburied, 13 reachable (pets);
  fort-health "0 fort dwarves unburied in reach (46 out of reach) ... 3
  empty coffins". Probe: no new wing ordered while the current one (18
  tombs) covers the 13 pets (site data `#wings` stays 41 + this one,
  `queued` 0), coffin orders don't grow. Side, not fixed: 17 tomb zones on
  unbuilt coffins are assigned to dwarves already buried in another
  coffin (stuck_tombs treats in_building remains as "not in reach";
  415 tombs handed on in all): look whether release_stuck_tombs churns.

- **Messengers aimed at sites their civ doesn't govern: the foreign
  office was refused every game month, and its fallback would have sent
  an envoy to goblins at war (run 270, system not doing its job; Lua
  DEPLOYED md5 b3519b58).** dfai-foreign-office's nearest_site took any
  residence/capital site from the CIV's site_links, but dfai_missions
  sends the envoy to whoever GOVERNS the site (site_government: first
  residence entity link of type 0, start -1, walked up to a civ) and
  refuses when there is none. Chantedink 275 (probes r270n/q): The
  Cradled Empires' only listed capital Loverstrengths has no residence
  government (refused, -1, monthly); the elves' only site Tressclinched is
  governed by goblin site government 67 of civ 19 (at war with us), so had
  the humans been skipped the "open trade with the elves" envoy would
  have met the goblins (owner rule: no messengers near hostiles before
  200). site_links/contact/sent/log were all empty: no messenger has ever
  left this fort. Changed: a site counts only if its governing civ IS the
  civ we write to (site_civ mirrors the plugin); a refused choice falls
  through to the next; new read-only `dfai-foreign-office dry` lists the
  choices. Live after deploy: status "nothing to do" (no peaceful
  trading civ governs any site in this small world), 0 refusals. Probe:
  `dfai-foreign-office status` never "mission refused"; at the next fort
  or world with a peaceful governed site, a "sent: open trade with" line
  and the messenger's return report in `list`.

- **Every farm plot fallow in every season since ~274-07: all underground
  seeds sat in a Dyer's workshop that could hand items only to one full
  cloth pile (run 267, system not doing its job; cause = OUR OWN run-166
  hand test left in place).** Chantedink 275-03 (probes r267f/g/x/w/d/k/m):
  76 of 76 plots fallow for seasons 0-3; df-ai.log "[FARM] ... left fallow
  ... no free seeds of any crop it may grow" 116 (274-07-01) + 40 (274-10)
  + 76 (275-01-01); `ai report` Plants: plump helmets 16390 / 0 seeds, pig
  tails, cave wheat, sweet pods, quarry bushes all 0 seeds. Replica of
  is_item_free + seed_plantable: 1190 seeds (pig tail 200, quarry 200,
  cave wheat 199, sweet pod 199, plump 179, rock nuts 200...) in 13 bags
  inside Dyer's 13445 (plus 949 dyed bolts), 0 haul jobs out of it, while
  100 seed-taking piles had 538 free tiles. The Dyer's had a give-to link
  to cloth pile 13743 (14 tiles, 0 free): run 166 set "13743 takes from
  13445" as a hand test at 248-131174 and left it; a workshop with any
  give-to link sends its contents ONLY to linked piles, so non-cloth items
  could never leave and cloth stopped once 13743 filled. No code of ours
  writes workshop links (grep). Undone at 275-80020 (both sides, on a game
  tick, as the link menu does). Within ~3000 ticks: haul jobs out of the
  shop 0 -> 7 (StoreItemInBarrel of a pig tail seed bag and a dye bag with
  workers, StoreItemInBin of cloth). Probe r267v.lua: seed bags left in the
  Dyer's (14 -> 0), `ai report` seeds > 0 for the underground crops, plots
  fallow this season 76 -> < 76, df-ai.log no new "no free seeds" lines.
  Food is not short (13402 meals, 16390 plump helmets, 7172 drinks).
  Run 268 (275-168k): "no free seeds" lines per game month 76 (275-01) ->
  11 (05) -> 10 (06): falling, not gone; re-probe bags and `ai report`.
  Run 270: per month 07 10, 08 26, 09 103 (the 53.18 swap reload: every
  plot logs once after a load), 10 18, 11 10. Steady ~10-20 a month, not
  0: next run re-probe which crops/plots and whether seeds of THOSE crops
  exist (scripts/seed-check.lua) before keeping this Waiting.
  Run 271 (276-02, probes r271s/w/k): the Dyer's cause is gone (0 seed
  bags in it). What's left is a REAL shortage of underground seeds: 74 of
  76 plots underground (666 tiles), free plump 29 / pig tail 6 / sweet pod
  30 / cave wheat 0 / quarry 0 (plus ~120 in quern/farmer's/still shops and
  busy bags, normal clutter: no links, store jobs posted), so 47-67 plots
  fallow per season is correct for df-ai. Root: DFHack seedwatch (enabled,
  every target 30) lets the kitchen cook a crop's seeds once it holds 50,
  and the newest 803 meals held 68 underground seeds (sweet pod 15, pig
  tail 10, plump 14, cave wheat 6, quarry 3). Fix Lua dfai-fort-health
  check_seeds (daily, sole owner of seedwatch targets): each underground
  crop gets its share of the underground plot tiles (here 666/5 = 134,
  clamp 30..200), surface crops in use their tile count, dye-only plants
  (dimple cup) stay 30, all 30 while meals < 3 per citizen (12838 for
  125 now). Deployed md5 d2db8165 match; seedwatch shows 134 for the five
  crops; kitchen now excludes sweet pod and quarry seeds (were cookable).
  Probe: free underground seeds per crop (r271s) rising past ~100 and
  "no free seeds" lines per game month falling below ~5 over the next
  game seasons; meals stay > 3 per citizen.
  Run 272 (276-04-25, r272s): free plump 29 -> 104, cave wheat 0 -> 56,
  pig tail 6 -> 12, quarry 0 -> 5, sweet pod 30 -> 4 (plus ~320
  underground seeds inside querns/farmer's shops from milling/processing);
  "no free seeds" 18 lines over 276-03..04 (~9 a month). Rising, keep
  waiting.
  Run 273 (276-07, autumn, r273s): free plump 104 -> 62, cave wheat
  56 -> 0 free but 84 planted (in_shop 18), pig tail 12 -> 0 free (8
  planted, 83 in shops), sweet pod 4 -> 1 (42 in shops); season fallow
  63/42/55/67 of 76. Seeds are going INTO plots now (planted 208), so
  the free pool falls while sowing; judge at the next season start.
  Run 274 (276-10, winter, Harvest Fest holiday until ~337k): 500+
  underground seeds sat in querns/stills/farmer's/a dyer's (pig tail 156,
  sweet pod 173, cave wheat 109, quarry 63; free pool 1-2 each) with 0
  seed store jobs. Ruled out live: bags (915 empty free), piles (74
  seeds-only 3x3 farm piles, 540 of 624 tiles free, same walk group, no
  workshop links; the 26 general food storerooms are full, 1 free tile),
  take-from links (hand test r274t: pile 13383's 26 links dropped ~3600
  ticks, 0 jobs; re-added r274u), barrels (r274y: pile 13169 held at 0
  barrels 4000 ticks, 0 jobs; back to 9). Cause: the HOLIDAY (hauling
  parked; ~10 store jobs fort-wide). Within ~100 ticks of its end: 68 seed
  store jobs (15 worked), StoreItemInBag out of workshops worked, quern
  loose seeds 102 -> 93. No change. Side to watch: a pig tail seed bag
  (144) inside Dyer's 14644 since before the holiday.
  Run 275 (277-5k..13k, ~70k ticks after the holiday; probes r275w/c/j/k,
  watcher r275s): the holiday was only part of it. Free pig tail 1, but
  bag 808002 "pig tail seeds Bag" inside Dyer's 14644 (use_mode 0, not
  in_job, not forbidden, no links) holds 192 pig tail seeds, ALL recent
  ids (1806131..1819483 of item_next_id 1820236), up from 144 in run 274:
  seeds keep going IN. A StoreItemInBag job had that bag as its role-2
  destination in 2 of 8 watcher samples. So DF picks a seed bag lying in
  a WORKSHOP as a store destination, and seeds in a shop are unplantable
  (run 225's seed_in_shop: PlantSeeds never fetches them). Same in Dyer's
  13445 (59 plump in a bag, in_job) and Kitchen 12884 (18 plump, plus ~40
  EMPTY bags left by cooking). Likely entry: dye/flour bags emptied by a
  workshop job stay in the shop, a StoreItemInBag turns one into a seed
  bag, and it is never hauled out (run 267 saw StoreItemInBarrel carry a
  seed bag out of a Dyer's once the link was gone, so it CAN leave; why
  this one doesn't is open). Other workshops: querns/stills/farmer's hold
  loose seeds with store jobs (normal clutter). No code change. Next:
  (1) watch whether 808002 ever gets a StoreItemInBarrel/InStockpile job
  (r275s); (2) candidate lever, untested: df-ai forbids EMPTY bags lying
  in workshops (use_mode 0) so StoreItemInBag can't pick them, and frees
  them once hauled; check Stocks' yearly unforbid first; (3) for a seed
  bag already in a shop, find a non-teleport way out (it is not dumpable:
  that wastes the seeds).
  Run 276 (277-80k, r276b/q): bag 808002 LEFT the Dyer's by itself (now in
  barrel 479730 on pile 13108, 192 seeds): DF does haul them, slowly; no
  lever needed. Free seeds: pig tail 1 -> 196, cave wheat 135, plump 78
  (122 in shops), quarry 5 (111 in shops), sweet pod 0 (38 in shops).
  Season 1 (summer) plan: 29 of 76 fallow (was 47-67 a season); spring
  55 (only plump/quarry/sweet pod grow then). "no free seeds" lines
  17/17/8 for 277-01..03, not < 5 yet. Keep waiting a season; the
  remaining gap is spring crops whose seeds sit in shops.
  Run 277 (277-152k, summer, r277seed/p/q): VERIFIED, moved to Done.
  Free/usable seeds per crop (seedwatch): pig tail 141, cave wheat 139,
  plump 92-101, quarry 96 (all ~30 or less in run 271); fallow plots per
  season now spring 60 / summer 27 / autumn 37 / winter 70 (summer was
  47-67); the autumn plan (351 tiles) uses what the free seeds cover.
  "no free seeds" 17/17/69 (03 = swap reload)/51 (04 = the autumn plan,
  once per plot)/6 a month: they now report the real supply, which grows
  each harvest; the "< 5 a month" target was the wrong probe. The
  spring-start burst (111 "Needs plump helmet spawn" in 500 gamelog lines
  at Spring 277, 126 plump tiles vs 101 seeds) is the known season-start
  shape; 34 plump seeds lie on dining chairs (eaten at table).

- **Civilians sheltering at the foot of the entrance stairs were cut down
  in the 274-08 siege (run 265, fort harm -> system not doing its job: the
  Safety burrow's entrance drop stopped 3 levels below a stair entrance
  whose straight column runs 5 levels down; C++ built md5 6536c7a2
  (dll-keep/r265, carries r264b), NOT swapped: window after ~13:16).**
  Chantedink 274-08-08..09-04 (probes r265r/c/e/d): goblin siege of 142
  (war jabberers, giant cave swallows), 83 soldiers, "holding the gate"
  (owner Q24 (a), no wall); 137 own dead (113 soldiers, 24 civilians incl.
  5 children; 46 soldiers within 2400 ticks of battle stations), pop 178
  -> 75, soldiers 27; alert lifted 09-03, stand-down 09-04 (362 outside
  pieces freed). Of the 24 civilians 12 died ON Safety tiles, 5 of them on
  the landings at 26-30,32-34,169-170: the main entrance is a 5-wide stair
  well (25-29,31-35,174 under outdoor stairs at 175) running straight down
  to 169, and safety_drop_entrances removed only z171-175 around it. The
  rest died 25-40 tiles in, at z169 farm/food piles (goblins roaming the
  fort: only a sealed shelter helps there, item 0 (d)). Changed
  (population_military.cpp safety_drop_entrances): a stair entrance is
  followed down its straight stair column (up to 10 levels) and the 5-tile
  box is dropped from 3 below its bottom. Dry run r265d on the live map:
  43 stair edges, 6 with a deeper column (5 at the entrance -> 169, one at
  11,12 -> 164), 1462 more tiles out of 34857, all 5 landing death tiles
  dropped. Drink rooms are still added back afterwards. Probe after the
  swap: at the next alert "Safety burrow: N tiles near M entrance tile(s)
  left out" with N ~1400+ higher than the old line's (6003 here), and 0
  civilian deaths on entrance-stair landings. Side (low, no change): a War
  Jabberer was ordered/cancelled "still far off" ~13 times per squad over
  3 weeks as it wandered in and out of the 10-tile citizen box (take 10 /
  keep 20 hysteresis works per pass; these are day-scale re-approaches).

- **Drafting, weapon hand-out and training rotation frozen since
  273-11-08 by one militia captain at the map edge (run 263, system not
  doing its job; C++ built md5 72ec1ea6 (dll-keep/r263, carries r262),
  NOT swapped: window after ~07:05).** update_military returns before the
  draft / arm_soldiers / schedule_training part while ANY citizen carries
  the Migrant misc trait. Chantedink 274-119k (probe r263m): 1 of 170
  citizens has it, captain Kubuk "Rampartevens" (unit 21981, squad 51),
  `flags1.incoming`, standing at 29,0,176 (map edge), value 2500: the Q7
  off-map return loop. df-ai.log (r263s): last "settling in" line
  273-11-08:1060; "Recruiting new squad member" 14 in 273-10, 0 since
  (1 unrelated trade "Dismissed"); [MILITARY] lines 135 in 273-10 -> 2-4
  a month since; citizens 149 -> 170 with soldiers stuck at 121 (owner's
  full militia from 100). Changed (population_military.cpp): a citizen
  holds the gate only for its first 7 game days with the trait and never
  while `flags1.incoming`; log once per unit "[MILITARY] <name> carries the
  new-arrival mark at the map edge: drafting does not wait for them".
  Dry run = r263m (only holder is incoming, so the gate opens). Probe after
  the swap: that line once for Rampartevens, "Recruiting new squad member"
  lines within a game day, soldiers > 121. Expect the "dropped weapon
  1462701" churn to come back with arm_soldiers (see item 00, run 263).
  Run 264: SWAPPED 07:16-07:18 (rebuilt md5 9b58c662 = laptop dll,
  dll-keep/r264, carries r262; Planning complete 8, no new crashlog,
  clock running). At 274-07-01:0085 "Torchmurder, militia captain
  carries the new-arrival mark at the map edge: drafting does not wait"
  and 9 "Recruiting new squad member" lines at 07-01:0090; soldiers 121
  -> 130 within minutes. VERIFIED -> Done. The weapon churn came back
  (new Waiting item above). r262 (bodies in cages) is installed with it:
  waits for the next caged body.

- **Fallen dwarves' bodies inside cages flipped dump / undump twice a game
  day for months (run 262, item 00 system conflict: population_justice
  update_caged cage-content dump vs stocks_update undump of own-civ
  remains; C++ built md5 7c6c9890 (dll-keep/r262), SWAPPED run 264 07:16
  in build 9b58c662).** df-ai.log tail (15000 lines, 272-03..274-01): "stocks:
  undump Astesh Uthmikoddom's mutilated corpse" 499x (272-10-22 ..
  273-08-13) and Rith Mesirstakud's 226x (.. 273-03-02), in lock-step with
  "pop: dumped 2 items from cages" (2 -> 1 the day Rith's stopped; no
  "marked item" line, so the cage-CONTENTS branch, not a prisoner's
  inventory). Both bodies are in tomb coffins now (5,46,165 / 63,10,174),
  so no live case. Wiki Cage: a creature that dies caged leaves its corpse
  inside and only a dump haul empties it. Changed: stocks keeps the dump
  mark on an own-civ body whose container is a CAGE (log once "stocks:
  leaving X marked for the dump until it is carried out of its cage").
  Probe after the swap: 0 repeating undump lines for one body; at the next
  caged body the leaving line, then the body at the dump, undumped, buried.
  Open question (not ours yet): 2 GOBLIN corpses (items 1778781,
  1778587) sit dump-marked in loose cages at 60,34,168 / 61,46,168 with
  no DumpItem job since ~272-10; if bodies never leave cages by dump, the
  cage needs another way out (check those cages' stockpile, reach, and
  whether a dump job ever posts).

- **A crossbow squad stays at 0 bolts: DF never re-assigns ammo after
  dfai-ammo-unlock freed its stacks (run 260, system not doing its job;
  run 261: cause found, Lua refill DEPLOYED, md5 44bbba44).** Chantedink 273-221k..230k (probes r260a/b/p/u/w,
  r258q): squad 44 (9 members, all with a crossbow Strapped and a quiver,
  in uniform months 4-9) has 2 of 700 wanted bolts assigned (1 forbidden
  metal stack, 1 loose wood) and 0 in quivers. dfai-ammo-unlock freed its
  39 store-job stacks at 273-154289; in the ~75000 ticks since DF assigned
  nothing back. Supply is not the limit: 5989 usable stacks (118334 bolts)
  in plotinfo.equipment.items_unassigned[AMMO] (bone 29k and wood 69k in
  bins, metal ~6k). Other squads did refill after their unlocks (sq35 63
  freed 131584 -> 78 assigned now; sq38 37 -> 79; sq50 35 -> only 7).
  RULED OUT live: update flags (every squad's ammo.update already 64 =
  ammo bit, never cleared; set plotinfo.equipment.update.ammo, DF cleared
  it within ~2000 ticks, no assignment), a menu-like nudge (all 3 ammo
  line amounts +10 with both flags, ~2000 ticks, nothing; reverted to
  300/200/200), weapons/quivers (all 9 armed). Uniform-mode transition as
  the trigger: inconsistent across squads (sq41 refilled with no
  transition). Side find: 23 orphan ids in items_assigned[AMMO] on no
  squad (the unlock erases squad lists but not plotinfo's
  items_assigned/unassigned; arm_soldiers moves weapons between them, the
  unlock should do the same for ammo). Also sq38: 79 assigned stacks but
  2/9 quivers filled, its stacks scattered (21 loose, 15 in bins, 7 on
  beds, doors, a windmill): pickup lag or another block. Wiki Ammunition/
  Crossbowman bug 0012008 (no bolts at squad creation) does not fit (sq44
  had 39). Next: watch sq44 at its month-10 change (tick 336000); compare
  ammo_items/ammo_units pairing for a squad that refilled; try the
  plotinfo-list fix in the unlock. Fixed looks like: sq44 >= 7/9 quivers.
  Run 261 (273-311k..342k, probes r261s/o/d/a/w, sampler r261samp):
  CAUSE: DF stops assigning ammo to the youngest crossbow squads. Older
  squads 35/38/41/47 sat full on all three lines (300 metal / 200 bone /
  200 wood), 44 at 1/0/1 and 50 at 131/0/1, with 2788 free metal and
  ~100k bone/wood bolts unassigned (DFHack issue #4915: older squads get
  first pick; RESEARCH 2026-12-18). Ruled out: the 23 orphan ids in
  plotinfo items_assigned[AMMO] (all loose fired metal bolts on the
  surface/cavern, none sq44's; every squad id IS in items_assigned).
  HAND TEST r261g at 318029: 30 free stacks (13 metal, 9 bone, 8 wood;
  newest first, unforbidden, loose or in a free bin, fort walk group 348)
  put on sq44's lines with plotinfo lists kept sorted and in step -> DF
  kept metal+bone, dropped the 8 wood stacks at once, paired 10-13
  stacks, quivers 0/9 -> 8/9 by 321890 and 9/9 by 327226.
  BUILT (Lua dfai-ammo-unlock, deployed md5 44bbba44): refill_pass - a
  squad under half its wanted bolts for 2400 frames gets free stacks on
  its lines (combat line first, each up to its amount); if DF drops half
  or more of a refill within 1200 frames the squad is left a game month
  (no tug of war). Status/log show "refill". LIVE: fired for sq50 at
  273-334999 (24 stacks, 131/0/1 -> 306/200/201, DF kept all incl. wood);
  sq50 went on duty at 336000, quivers 1/7 -> 3/7 by 342500.
  Waiting: sq50 >= 5/7 quivers in its on-duty month, no refill dropped /
  repeated for the same squad, in-uniform quivers fort-wide >= 80%.
  Run 262 (274-22k, probes r262a/b + r258q): REFILL VERIFIED: sq50 1/7 ->
  7/7 quivers (184 bolts), unlock "refilled 1 time(s), 0 dropped by DF",
  no repeat. sq44 now holds 24 stacks / 551 of 700 bolts (DF-assigned, no
  refill needed) but 0/9 quivers: month 0 is "in uniform" with no orders,
  so its members work civilian jobs and 8 of 9 are on BringItemToDepot
  (caravan, 213 such jobs) with uniform_pickup lists of 4-19 unfetched
  items (sq47/50 in the same mode wear theirs). Pickup lag, not ammo.
  In-uniform quivers 21/31 (68%). Last check: sq44 >= 7/9 after the
  caravan leaves; then move to Done and retire the "80%" line.
  Run 267 (275-72k, after the 274-08 siege; squads now 1-10 members):
  uniform-mode-0 crossbow squads 38/41/44/47 quivers 10/11 (91%), sq44
  1/1; 0 store jobs on every crossbow squad. Meets the 80% line; move to
  Done at the next FIX_PLAN tidy (squads are refilling from recruits).

- **In-uniform marksdwarves back to empty quivers: 196 workerless
  StoreSquadEquipmentItem jobs hold their bolts (run 257, item 00 system
  conflict: df-ai's barracks "squad equipment" flag vs DF bug 1445 vs
  dfai-ammo-unlock; C++ built md5 c018e8ee (dll-keep/r257, carries r256),
  NOT swapped: window after ~01:04).** Chantedink 272-315k (probes
  r257a/b/q): 14 of 55 quiver-holders carry bolts (in-uniform 35/41/47:
  2/10, 2/10, 1/9; run 220 had 84%); 196 store jobs, 0 worked, all AMMO,
  job ids all from the last ~12000 jobs; squads 35/47 had 51 of 67 and 53
  of 68 assigned stacks inside store jobs (bolts lying on workshops,
  stockpiles, doors, armor stands). dfai-ammo-unlock: 2228 stacks freed in
  107 passes and DF locks the re-assigned (newest) stacks again in new
  store jobs, so the unlock only churns. Wiki Barracks (v53.17) bug list:
  "Barracks will not store equipment" (bug 1445), so the store jobs are
  doomed. df-ai gives every barracks/range share `squad_eq`
  (plan_assign.cpp assign_barrack_squad, population_military.cpp
  no-barracks share). Changed: squad_eq is never set, and
  `no_squad_eq_storage` (Population military pass, after
  fit_barracks_sleep) clears it on every room of every fort squad, one room
  per squad per pass, log "[MILITARY] squad N: barracks zone Z
  squad-equipment storage off". LIVE A/B (hand write, r257s.lua, 272-320829,
  squad_eq cleared on squad 47's barracks 20097 only; undo = same script
  with `47 undo`): ~4200 ticks later squad 47 store jobs 54 -> 1 (the unlock
  freed 53 at 322459, DF re-assigned 68 and posted 1 store job) and quivers
  1/9 -> 4/9; control squads still on the flag re-locked: 35 storejob 0 ->
  10 after its unlock, 41 0 -> 7. Probe r257q.lua: per squad eqrooms,
  storejob, quiver n/m. Verify before the swap: squad 47 storejob stays
  ~0 and quivers >= half over a game week while 35/41 re-lock; then swap
  and expect the log line once per squad room, store jobs fort-wide
  196 -> near 0, in-uniform quivers >= 80%. Then dfai-ammo-unlock should
  find nothing to do ("0 idle store jobs"); retire it only after a game
  season of 0.
  Run 258 (272-398k -> 273-4.7k): A/B HELD ~80000 ticks (2+ game months):
  squad 47 (flag off) storejob 0, quivers 6/6 (128 bolts) throughout,
  while flagged in-uniform squads re-locked (sq38 15 -> 23, sq50 13 store
  jobs at 273-4.7k; off-duty 35/41 22-32). A goblin ambush in between
  (272-10-18..11-09, 73 own dead) put every squad on Ready, so 35/50 also
  filled. Ready to swap at the next window (after 01:04 by last_swap); the
  same swap carries r256 picks. Also found: engine-held assigned stacks
  (new Waiting item above).
  Run 259: SWAPPED 01:05-01:07 (rebuilt md5 aab18332 = laptop dll,
  dll-keep/r259; Planning complete still 8; game back at 273-119k, no
  new crashlog). The log line came once per squad at 273-04-16 (17
  squads), eqrooms 1 -> 0 on every crossbow squad. ~10000 ticks later
  (273-130k): store jobs fort-wide 221 -> 137 (sq38 37 -> 0, sq50 35 ->
  0; sq35 63 and off-duty sq44 39 left), in-uniform quivers 33 of 42
  (sq35 0/10 -> 5/10, sq41 4/8 -> 6/9). Spring Break holiday on (all
  labors parked) during the check. Waiting: store jobs near 0 and
  in-uniform quivers >= 80% after the holiday; then dfai-ammo-unlock
  finds nothing for a game season before retiring it.
  Run 260 (273-221k, holiday over): STORE JOBS VERIFIED: 0 assigned stacks
  in store jobs on all 6 crossbow squads (was 196/221), eqrooms 0, unlock
  "0 idle store jobs watched". Quivers NOT at 80%: in-uniform 19 of 39
  (sq41 8/8, sq47 6/6, sq50 3/7, sq38 2/9, sq44 0/9). That part is a
  different cause (DF not re-assigning ammo after the unlock): new Open 55.
  Keep dfai-ammo-unlock running until 55 is understood.
  Run 267 (275-72k): store jobs still 0 on all 6 crossbow squads.

- **48 of 67 picks sat in bins: 14 of 24 miners had none, ordered digs
  starved (run 256, item 00 system conflict: df-ai's stockpile_containers
  bins vs DF never fetching tools from bins; C++ built md5 a12af3dc
  (dll-keep/r256), NOT swapped: window after ~01:04).** Chantedink
  272-232k: the stone storeroom (dfai-build, quarry fix of run 255) sat 0 of
  45 dug; its door dig 34,64,165 (smoothed wall beside fort-group floor,
  priority 2) was boosted by dfai-digboost, untaken 2 days, then left
  alone (38 of 61 dig jobs "never taken"). Picks: 10 held by miners, 48 in
  BINS on binned weapons pile #14326, 4 in buildings, 5 out of reach.
  Sampler (11 x 50 ticks): pick holders dig boosted jobs ~half the time, so
  boosting works; picks are the cap. Owner Q20: nothing moves tools out of
  bins for dwarves. Changed (population.cpp stockpile_containers): binned
  weapons piles take no MINING-skill weapon types when the showcase
  (bin-free) weapons pile accepts them; log "[STOCKS] N pick type(s) taken
  off binned weapons stockpiles". Same settings write done live (as from
  the stockpile menu) at 272-237k on #14326 and 240k on #20979-20982: DF
  started hauling picks out of #14326's bins (StoreItemInBin to #20982
  before the second write, i.e. into the next binned pile; now all binned
  piles refuse picks). Probe (skill-free scratch r256k/r256w): picks "in
  container BIN" falling from 48, picks loose on showcase #14026, miners
  holding a pick rising from 10/24, the storeroom door dug. After the swap:
  the log line once (0 if the hand write held).
  Run 257 (272-315k): picks in bins 48 -> 44; 11 picks now loose on the
  showcase pile #14026 (pickable), 5 forbidden out of reach at x12-15
  z167. Miners can't be judged now: Harvest Fest holiday (16.8 days left)
  parks every labor (0 MINE labor, 0 dig jobs worked of 21). Recheck after
  the holiday: miners with a pick > 10.
  Run 259 (273-99k): SWAPPED with r257 (md5 aab18332). Picks: bins
  44 -> 37, loose 15, held 11 (6 of them by squad 37 soldiers). No
  "pick type(s) taken off" line after the swap: the run-256 hand write
  already matched (expected). Miners still unjudgeable: Spring Break
  holiday started 273-~99k (0 citizens with MINE; the Miners work
  detail keeps its 24, labors come back after). Recheck after it.

- **Accepted temple petitions were abandoned a year later: 37 unhappy
  thoughts (run 253, system not doing its job; C++ built md5 d7f8e2d2,
  dll-keep/r253, NOT swapped: window after ~18:37).** Chantedink 272-3k:
  37 AbandonedTemplePetition emotions in living citizens (31 dated 271, 6
  dated 272; 0 Rejected/Ignored ones). df-ai.log: "accepting petition to
  construct a temple from The Russet Denomination / The Fair Fellowship:
  location #0 / #6 already stands at tier 1" at 270-02-19 / 270-03-07.
  Their agreements 17840/17843 carry no flags (no convicted_accepted =
  never fulfilled) and continuing_agreement_id is empty now: DF dropped
  them unmet after a year. Cause: religions 36/37 have NO site link to our
  site (run 180 found the same), so DF never counts df-ai's temples as
  theirs; run 179's "an existing location at the tier is fulfilled at
  once" only holds for a TIED guild. Run 181 skipped the religion tie as
  "same outcome expected"; the data says otherwise. Changed
  (population_occupations.cpp answer_location + religion_tied): a temple
  petition against an existing temple whose religion has no site link
  with an ab_profile on it is rejected (log "temple #N stands at tier N
  but is not tied to this religion"); guilds unchanged (tied first).
  Dry run = live data: both petitioning religions untied, so both would be
  rejected. Probe after the swap: the new reject line at the next temple
  petition, 0 "accepting petition to construct a temple" for untied
  religions, and no new AbandonedTemplePetition emotions dated after the
  swap. Open idea (not done, untested, touches world data): tie the
  religion like guilds (new entity_site_link with ab_profile {temple,
  place_of_worship}) so DF counts the temple; DF would then likely ask a
  tier-2 complex we reject anyway.
  Run 254 (19:00-19:04): SWAPPED. Laptop dll md5 d7f8e2d2 = build,
  Planning complete still 8, game back at 272-88558 unpaused, no new
  crashlog. 0 petitions pending now, so the reject line waits for the
  next temple petition. Emotions: 37 AbandonedTemplePetition (1 dated
  after 272-88000, with no petition outstanding: likely a recalled
  memory, not a new abandonment; recheck the count stays 37-ish and that
  no new "accepting petition to construct a temple" line appears).
  Run 255 (272-163k): no temple petition since the swap (only guild ones,
  rejected as before), 0 pending. AbandonedTemplePetition 44, ALL dated
  272 (t60k-169k, flags 2+5/4/6): the dwarves re-feel the old memory and the
  emotion takes the recall date, so the date can't tell a new abandonment.
  Probe instead: a temple agreement accepted after the swap (none) and the
  reject line at the next temple petition.
  Run 260 (273-221k): VERIFIED. The reject line fired 4 times (273-05-19,
  07-09, 07-12, 07-19: Russet Denomination x3, Fair Fellowship x1); 0
  "accepting petition to construct a temple" since 270-03-07. Side note:
  the same religion re-petitions every few game days once rejected; if a
  Rejected*Petition emotion count ever climbs, revisit (tie the religion).
  -> Done.

- **A build order pinned to one spot waited forever: a hospital ordered
  beside a surface brook in year 168 still "on order" in 271 (run 252,
  system not doing its job; Lua dfai-build DEPLOYED).** Chantedink
  271-307k: dfai-build queue `memorial | stockpile-s | hospital@37,62,175`;
  dfai-hospital-water `ordered 36,62,174 = 168` (its water point: open
  grass and ramps by the brook at z175, outside, so no 5x9 rock site);
  the pinned search covers only that one area and failed every ~12000
  ticks for 103 game years, and hospital-water orders no new hospital
  while any `hospital@` is queued (`building = true`), so no other water
  point was ever tried (same shape as item 3 at Wetpage). Changed:
  dfai-build counts failed searches per order (`s.fails`, site data) and
  drops a pinned (`kind@x,y,z`) order after PINNED_MAX_FAILS 8 (~1/3 game
  year), log "[dfai-build] dropped the hospital order at ..."; cleared on
  success. Unpinned orders keep rotating as before. Live: deployed 16:4x,
  the old order's count seeded to 7 (it has failed 100+ years). Probe:
  the dropped line / status, queue without `hospital@`; then
  hospital-water orders beside another lasting water point only when it
  needs one (served 0 or wounded > beds; now 1 wounded, 9 beds by water).
  Run 252 later (271-~320k): DROPPED as built: queue now `memorial |
  stockpile-s`, no `hospital@`; hospital-water ordered nothing new (it
  doesn't need one now). The print line did not show in stderr.log (timer
  prints go to the console only); judge by the queue/status. Left: check
  next run that no pinned order is re-ordered and dropped in a loop.
  Run 253 (272-3k): DONE. dfai-build queue `stockpile-s` only, `fails`
  empty, no `hospital@` re-ordered (hospital-water needs none: 1 wounded,
  9 beds by water). No pinned order looping.

- **The stone quarry stalled: no site for a stone storeroom for 3+ game
  months, 16 stone orders held (run 250, system not doing its job; Lua
  dfai-build DEPLOYED 13:5x).** Chantedink 271-101k: `dfai-standing-orders
  status` "0 plain stone boulder(s) free in reach ... 16 stone order(s)
  waiting for stone; a dug room on order will bring stone"; its quarry
  ordered stone storeroom #40 at game day 91046 (99 days before) and
  `dfai-build` said "no site yet for a stone storeroom" every retry.
  Plain stone boulders (r250ps): 0 free in the fort group, 79 built in,
  25 in buildings, 12 at the pit bottom, a few in other groups. Cause:
  site_anchors searched only the 6 zone levels with the most zones (168,
  171, 173, 174, 166, 169), and 39 stone storerooms + 24 memorial halls
  had filled them. Changed: storeroom kinds search up to 16 zone levels,
  those within 12 z of the busiest (deep outposts at z77/z120 left out),
  still one area per check. Live: retry timer cleared at 13:58 (queue
  stone storeroom first). Probe: `dfai-build status` "digging a new stone
  storeroom at level N" (N one of 170/167/172/165/175/176/164), then free
  plain stone in reach > 0 and the 16 held orders released
  ("released ... plain stone" in df-ai.log / standing-orders status).
  Run 250 later: the widened search (13 areas) found a site: 14:20 "digging a new stone storeroom at level 167" (271-140194),
  0 of 45 dug. Still waiting on the outcome (stone in reach, orders
  released).
  Run 251 (271-220k): storeroom #40 at z167 was dug and built (dfai-build
  built #77, box 48-52,17-25) but brought almost nothing: 42 stone tiles
  dug, 2 boulders (hematite) near it, plain free in reach 0-2, 16 orders
  still held (status d187/d191). Cause: a dug stone tile leaves a boulder
  1 time in 4 (wiki Mining, v53), so a 5x9 room yields ~11, and df-ai's
  own C++ stone orders ("released 1 held order(s) that need plain stone"
  07-10/07-11) took those first. Changed (Lua, deployed, md5 bfeda98f
  match): one quarry order now buys ceil(2 x short orders / 11) rooms
  (1-3; 3 for 16 short), QUARRY_EVERY 28 -> 14 days. The memorial hall now
  digging at z172 counts as the pending room, so the next quarry order
  comes after it. Probe: "[dfai-standing-orders] no plain stone for N
  short stone order(s) ... 3 stone storeroom(s)" then free plain stone in
  reach >= 5 and "released" for the held orders.
  Run 253 (272-3k): still waiting. The memorial hall is done; queue is
  the pre-fix 1-room order #41 alone ("looking for a site, 3 of 13
  areas"), so the 3-room quarry order has not fired. Standing-orders: 3
  plain free in reach, 20 owed, 16 held; C++ stocks sees 11-17 in reach
  at the new year. Side effect seen: the slab chain waits on this stone
  (3 ConstructSlab jobs worked, 6 EngraveSlab waiting for blanks); ghost
  Deerlens (died 271-05-06 in a raid, body loose) rose and scared Macedwarf
  Udib to death 271-11-09 before its slab came; slab came right after.
  Run 255 (272-163k): still 0 plain free in reach, 16 held, and the quarry
  never fired: queue `memorial` alone, searching the same 6 tomb levels
  (failed once, 24 memorial halls already there), and quarry_check took ANY
  queued memorial as "a dug room on order will bring stone". Changed (Lua,
  deployed, md5 match): dfai-build `digging(kind)` (has a site) and the
  quarry waits only on a memorial being DUG; memorial halls get the wide
  16-level search (`wide = true`). Live at once: "no plain stone for 3 short
  stone order(s) (doors, slabs, coffins): 1 stone storeroom(s)", queue
  `stockpile-s | memorial`, storeroom search 13 areas. Probe: storeroom
  dug, free plain stone in reach > 0, held orders released; memorial search
  list > 6 areas.
  Run 257 (272-315k): DONE. Plain stone free in reach 0-4 -> 60 (34 owed
  to running orders/jobs); `dfai-standing-orders stone`: 0 short orders
  (every held order's keep-10 gate is met, so holding them is correct),
  queue has no stone storeroom left, memorial hall digging 39 of 45.
  Move to Done next cleanup.

- **Storerooms relayed their stock level to level: a third of the fort
  hauled food between barrels (run 248, item 00 system conflict: df-ai's
  stockpile links vs its own storerooms; C++ built md5 8ec3f804
  (dll-keep/r248, carries r244/r245/r247), NOT swapped; same write done by
  hand live).** Chantedink 270-289k..303k: StoreItemInBarrel 57 -> 108
  jobs (all worked; 8 of 9 members of in-uniform squad 47 on them while 6
  of their crossbows sat in bins), ~210 items in them per snapshot (6
  snapshots 298973..302879), 148 of 212 items taken from a barrel or pot
  already on a pile; 567 of 583 tracked moves followed a give_to_pile
  link, mostly level 3 -> 2 -> 1 (e.g. 15668 -> 15544, 15393 -> 14501,
  14501 -> 14042), items hopping twice in ~4000 ticks. Cause:
  plan_construct.cpp linked every df-ai stockpile to every LOWER level of
  the same kind (comment said "adjacent level"; code took any diff), so
  each level-1 food pile took from 16 and each level-3 pile gave to 137.
  Changed: no link between two plain storage piles (no workshop, level >=
  0, no comment); population.cpp unlink_storage_relays drops old ones once
  a game day ("[STOCKS] removed N link(s) between plain storage piles").
  Kept: links into workshop piles, location piles (tavern booze piles,
  level -1, take from 26) and purpose piles (pitting queue 13061, level 0,
  takes from the 6 cage storerooms - checked live after the write), and
  cross-kind links (empty-barrel storeroom). Live hand write (r248u.lua,
  mirror rule via planned_room_at, on a game tick) at 270-310584: 631
  links dropped over 147 plain piles (food 208, stone 106, finished goods
  75, bars 75, leather 48, furniture 48, refuse 27, ...). Probe:
  StoreItemInBarrel jobs and items in them falling from 57-108 / ~210,
  in-uniform squads' binned weapons fetched within their month, kitchens /
  stills / taverns still stocked (drink on the tavern piles, meals count),
  pitting queue refilled from the cage storerooms. After the swap: the log
  line appears once with 0 left to remove (the hand write took them).
  Run 249: SWAPPED 12:35 (md5 98fcae7e, dll-keep/r249, carries r244/r245/
  r247). First pass 271-01-09: "[STOCKS] removed 64 link(s) between plain
  storage piles" (not 0: the old plugin re-linked storerooms it finished
  after the hand write). VERIFIED: post-swap store jobs by source (r249x,
  271-17549): 2 of ~240 along a link (was 567 of 583), the rest from loose
  items (raw totals jump after any load: StoreItemInBarrel 44-64,
  StoreItemInStockpile 120-140). Tavern booze piles 271-14829: 13 drink
  barrels, 287 drinks on the tiles (+54 empties). Move to Done at the next
  tidy.

- **A prisoner led to the pit called battle stations (run 243, item 00
  system conflict: df-ai's pitting vs df-ai's military).** Skunkstole's
  pit job (item 53) WAS worked at last on 269-06-13: at 06-13:1185 df-ai
  logged "battle stations: every squad on the Ready routine ... while 1
  invaders approach" and forbade 31 outside uniform pieces, at 06-14:0099
  "Skunkstole ... at 19,17,157 is shut in a pocket" (the pit bottom; died
  BLEED at 269-183925), stand-down 06-15:0785. The released prisoner is an
  uncaged marauder while a dwarf leads it, so tag_enemies, under_attack and
  the charge count all saw an invader. Fix C++ (military.cpp
  AI::being_pitted: a unit named by a PitLargeAnimal job that has a worker,
  cached per tick; skipped in tag_enemies' unit loop and kill-list prune,
  population_military under_attack and c_invaders). Loose again the moment
  the job ends. Built md5 026b8b79 (dll-keep/r243), NOT swapped (window
  ~06:11, after last_swap 1797495065). Probe after the swap: the next
  "marked ... for pitting" prisoner (now Gozru the blind cave bear, job
  9383900) is dropped with NO "battle stations ... 1 invaders approach"
  and no "danger: N uniform piece(s)" line in the same game hour; the
  run-243 sampler r243bear (in-game, read-only) also logs the bear's
  refs/flags while it is led.
  Run 244: SWAPPED 06:12-06:14 (laptop md5 026b8b79, Planning complete
  still 8, unpaused, clock 293124 -> 298776, no crashlog). Before the swap
  the same alarm fired twice more (08-14 after Gozru, 08-24 after Badkindle;
  27/29 outside pieces forbidden each time). Next probe: Verminhates
  (marked 09-20) dropped with no "battle stations ... 1 invaders" line.
  Run 245 (269-400k): no pit drop since the swap (Verminhates still caged,
  job unworked); the one battle stations since (10-17, "2 invaders") was a
  real 7-goblin raid (3 own dead), not a pit release. Still waiting.
  Run 246: VERIFIED. Verminhates (the first prisoner pitted on the new
  dll) went down between 269-393829 and 270-31039 (dead at 19,17,157) and
  df-ai.log has NO battle stations / civilian alert / "uniform piece(s)
  lying outside forbidden" line from the 10-20 stand-down to 270-03 (the
  three earlier pit drops each raised one).
  Run 247: FAILED again, other shape. 270-06-14 two prisoners went down
  ~20 ticks apart: Greenwraiths hit the bottom at 270-184190 (COLLISION),
  and at 184210 df-ai logged "battle stations ... while 1 invaders
  approach" (38 outside pieces forbidden, Ready routine until the 06-16
  stand-down); Noiselesshate was logged "shut in a pocket" at 19,17,157
  only at 184325 and was shot dead from 48,48,169 at 184530 by a squad-35
  marksdwarf on Ready. The r246pit sampler saw Greenwraiths' pit job go
  from no worker to gone inside one 300-tick sample, so the job's worker
  window is short and the counted moment was the FALL: a unit in flight
  stands on open air (walk group 0), shut_in_pocket returns false for
  group 0, and being_pitted no longer applies (job done). Fix C++:
  tag_enemies skips a marauder/invader with flags1.projectile (no count,
  no cancel; judged when it lands), and army_outnumbers' c_invaders skips
  it too. Built md5 32d81264 (dll-keep/r247, carries r244 + r245), NOT
  swapped (window after 1797538579, ~12:16). Probe after the swap: the
  next pit drops (queue now: troll Tode with the held pick, a tame Coati in
  a cage on 20,18; both need the r244/r245 code) raise no battle stations
  "1 invaders" line in the same game hour.
  Run 248 (270-284k): 2 more drops on the r243 dll, Scorpionsnarls (marked
  06-27) and Thiefbewitched (07-22), both at the pit bottom, with NO
  battle stations / alert line between the 06-19 kobold-thief alarm and
  the 08-23 real raid: the fall-moment alarm is a timing race, not every
  drop. r247 projectile fix still waits for the swap (now in md5 8ec3f804,
  dll-keep/r248).
  Run 249: SWAPPED 12:35 (md5 98fcae7e). Before it, Vicesyrups (marked
  10-03) went down (dead at the bottom 11-09) with no alarm line. Probe: the
  next drop (Sinjackals, marked 271-01-09) with no battle stations line.
  Run 250: VERIFIED on the r249 dll. Drops landed 271-02-01 (Royalghouls,
  Tode), 03-03, 03-07, 03-17, 03-24, 03-25 ("shut in a pocket" / died
  colliding at the bottom): the only battle stations line in 271 is
  03-05:0970 "1 invaders approach", two kobold thieves struck down at
  03-05:1052 and 03-06 (a real danger), stand-down 03-07. Move to Done at
  the next tidy.

- **One crossbow dropped from a uniform 111 times in 25 game days: an
  insane dwarf held it (run 235, item 00 system conflict, df-ai vs DF's
  uniform assignment; C++ built md5 e1f2de13 (dll-keep/r235); SWAPPED
  run 239 00:08-00:10 in md5 1b07c621).** Chantedink 267-04-01..04-26: df-ai.log
  "[MILITARY] dropped weapon 469395 from the uniform of Atir Flashhame
  ...: iron crossbow is in someone else's hands" every pass (111 lines, 1
  more for recruit Litast). The holder was Oddom Covenrazors (Planter, the
  run-230 tantrum dwarf), "stricken by melancholy" (gamelog): the crossbow
  lay at his death tile 29,61,166 and the drops stopped the pass after he
  died of thirst (04-27:0220); live now Atir holds it (Weapon mode). Cause:
  arm_soldiers skips weapons held by a living citizen as "DF's to sort
  out", but `Units::isCitizen(h)` is false for insane units (no
  include_insane), so it dropped it and put it back in items_unassigned,
  and DF re-assigned the same crossbow every pass. Changed: isCitizen(h,
  true). Probe after the swap: "dropped weapon" lines per item id (no id
  more than ~3 times) at the next melancholy/raving/berserk dwarf holding
  gear.

- **Tombs locked by dead whose body can't be brought in (run 233, from
  the Waiting "holiday slab crew" probe; system not doing its job; Lua
  dfai-catacomb DEPLOYED 17:0x).** Chantedink 266: all 407 tomb zones
  assigned, 58 coffins empty (38 owners' bodies out of reach, 18 with no
  remains, 2 living nobles') while 144 fort dwarves' corpses lay loose,
  unforbidden and in reach with no tomb; dfai-catacomb kept digging wings
  and dfai-fort-health kept ordering coffins ("188 unburied") for them. DF
  fills free tombs OLDEST DEATH FIRST and ignores reach: a first version
  that only unassigned the 56 stuck tombs saw DF hand all 56 straight to
  other out-of-reach dead (owners died 201-264, reachable dead 253-266).
  Now: a tomb whose dead owner has no remains in the fort's walk group and
  an empty coffin for 3 game days is assigned (setOwner, the zone menu's
  assign) to the longest-dead fort dwarf with a free corpse in reach and
  no tomb; none left = left alone. Live: 56 handed on at 266-357389, stuck
  0, candidates 144 -> 88. Probe: `dfai-catacomb tombs`, coffins holding a
  body (baseline 349 of 407 at 266-330k) should rise toward 405 now that
  the Harvest Fest ended; and no repeat hand-on lines for the same tombs.
  Also deploy.sh now restarts `resume` loops (it only restarted `start`
  ones, so the first deploy left the old watch running).

- **Soldiers called out walk onto the battlefield to fetch uniform pieces
  lying outside (item 49 lead c; run 227; C++ built md5 4388deca
  (dll-keep/r227, carries r225 + r226; superseded by the run-228 build
  e0c27f89, which carries it); SWAPPED run 229 11:42 as md5 37ee7387 (dll-keep/r229);
  none while invaders are on the map).** Chantedink 265-03-15: Atir
  Legonzulban, re-drafted (gamelog Scholar -> Wrestler) minutes before,
  "cancels Pickup equipment: Interrupted by a agitated pygmy mammoth" and
  was struck down at 26,79,175 (outside) while 4 squads hunted the herd.
  Live (r227o): 1193 assigned uniform items, 67 loose OUTSIDE (was 47 at run
  222), mostly x20-39 y50-69 z175 (the 264-10 raid field) and map edges,
  owned by off-duty soldiers and captains, none forbidden; gamelog last 86k
  lines: 210 "Pickup equipment: Interrupted by" cancels (bluejay 149,
  raven 98, mammoth, goblins). Wiki Forbid: forbidden items are never
  handled. Changed (population_military.cpp hold_outside_gear): while
  battle_stations has danger, every assigned uniform piece lying loose on an
  outside tile (not in a job, not already forbidden) is forbidden and its id
  kept in DFHack site data "df-ai/gear-held-outside"; at the quiet
  stand-down (8 quiet passes, also after a reload) exactly those ids are
  unforbidden and the record deleted. Log lines "[MILITARY] danger: N uniform
  piece(s) lying outside forbidden ..." / "stand down: N uniform piece(s)
  ... may be fetched again". Probe after the swap at the next danger: the
  two log lines with N near the live count, "Pickup equipment: Interrupted
  by" cancels per 10000 gamelog lines during dangers (was ~25), no forbidden
  uniform pieces left outside a game day after the stand-down. Untested:
  whether DF then gives the soldier a substitute piece ("Equipment mismatch"
  cancels, 78 per 86k lines now, are the watch).
  Run 231: VERIFIED at two dangers after the r229 swap. Kobolds 266-02-11:
  "52 uniform piece(s) lying outside forbidden", stand-down 02-14 "52 ...
  may be fetched again". Goblin raid 266-04-05 (15 invaders): 40 + 9 + 11
  forbidden as they fell, stand-down 04-09 "103 ... may be fetched again";
  live after it (r231g2): 119 assigned pieces loose outside, 0 forbidden,
  site record gone. "Pickup equipment: Interrupted by" an enemy: 1 per
  danger (kobold thief; goblin axeman) vs 92 by goblins at siege 2.
  "Equipment mismatch" 14 in 8403 gamelog lines, spread evenly, not in the
  danger windows: not caused by the forbid. Move to Done at the next tidy.

- **Two-thirds of the army sat out a raid "fetching weapons" they carried
  strapped: 23 dead to 12 goblins (run 226, raid review; C++ built md5
  1f601fd7 (dll-keep/r226, carries r225 seeds); SWAPPED run 229 11:42 as md5 37ee7387; was: window after
  ~11:38, and none while invaders are on the map).** Chantedink 264-10-16
  ("12 invaders", marauders) to 10-22: df-ai.log 10-16:0825 alert raised,
  "135 soldiers against 12 invaders: clearly outnumbered, the squads go
  out", and 12 of 18 squads "is fetching its weapons: no orders until half
  of it is armed"; only Rakust's ever logged "has its weapons" (10-18). The
  other 6 squads (the ones holding weapons in hand that day, incl. 39, 45,
  46, 51) got every murder-ball order and lost 19 soldiers (Wrestlers,
  Recruits, Speardwarves) at x13-34 y52-74 z175, outside; squad 51 is gone,
  39/45 kept 2 each. 4 civilians died too: Engraver 45,87,173 and Poet
  23,74,175 outside, Scholar 30,64,174 indoors but not in Safety,
  Administrator (ex-squad 39) outside. Cause: run 223's squad_kitted
  counted only weapons in hand (mode Weapon); run 224 had found in-uniform
  soldiers carry them Strapped and left it "conservative" pending this
  probe: Ready alone never makes them draw (11 squads stayed "fetching" for
  6 days). And army_outnumbers counted all armed squads (135) while only
  kitted ones act. Changed (population_military.cpp): a Strapped usable
  weapon counts in soldier_holds_weapon; army_outnumbers counts only
  kitted squads. Live count now (r226s, all weapons, no usability check):
  9 of 18 squads would be kitted (strapped: 35 10/10, 37 9/9, 41 8/9, 43
  8/9, 47 7/7...), the others in their off months hold none (stay out, as
  run 223 meant). Probe after the swap at the next raid: "fetching its
  weapons" lines only for squads with no weapon on the body, kill orders
  spread over the in-uniform squads, the "N soldiers against M" count close
  to the soldiers that go, and Wrestler/Recruit deaths vs this raid's 19.
  Not covered: the 2 civilians caught outside under the alert (check where
  they were working at the next alert).
  Run 229: the same shape again before the swap (old r224 code): 9-goblin
  lasher raid 265-08-27: alert + battle stations at 0875, 12 of 18 squads
  "fetching its weapons" and none ever logged "has its weapons"; 98
  murder-ball orders (08-27/28) went to the other 6; 4 own dead: Recruit
  Eshtan (struck down 74,8,177, outside, mid "Pickup equipment"),
  Speardwarf Solon (51,21,176), and 2 re-drafted Wrestlers (Sakzul, Domas)
  wounded in the melee who were dismissed back to Planter/Farmer and died
  of their wounds (SUFFOCATE) on 09-04 at 29,31,170 / 37,48,168, a day
  after the 09-03 stand-down; all 6 raiders dead. SWAPPED this run (see
  runs.md 229).
  Run 231: VERIFIED at two dangers on the new code. Kobolds 266-02-11: 6
  of 18 squads "fetching" (was 12). Goblin raid 266-04-05 (15 invaders):
  6 squads fetching (Fath's logged twice: squads 39 and 50 share the name),
  2 of them "has its weapons: joins the fight" within a day; the 230
  murder-ball orders went to every other squad (incl. in-uniform 37/43/45:
  Tholtig/Litast/Rakust, a first cut of r231r tallied them wrong with a
  `[^t]*` name regex). 9 soldiers dead (3 Wrestlers, 3 Recruits, 2
  Marksdwarves, 1 Axedwarf; squads 34/37/41/43/44/45/46 by hf FORMER_SQUAD,
  all in ordered squads, none in a fetching one) at x13-33 y39-47 z175-176,
  vs 19 in the 12-goblin raid of 264-10; 0 civilians dead. Wrestler/Recruit
  lines in the gamelog show weapon blows ("hacks", "with ... mace"), so the
  label is skill, not bare hands. Move to Done at the next tidy.

- **Seeds stuck in a workshop counted as plantable (run 225, from the
  top-cancels sweep; C++ rebuilt run 228 md5 e0c27f89 (dll-keep/r228,
  carries r225-r227); SWAPPED run 229 11:42 as md5 37ee7387 (dll-keep/r229)).**
  Chantedink 264-307k: gamelog last 45093 lines (263-264) "Plant seeds:
  Needs plump helmet spawn" 232 + sweet pod 90 + pig tail 48, spread over
  the whole slice (~15 per 1000 lines, not only holiday ends). Live
  (r225s/r225b): plump helmet 9 plots, ~53 empty tiles, 44 PlantSeeds jobs
  (Harvest Fest on, 0 worked); 56 "free" spawn of which 30 sit in ONE bag
  inside kitchen 14702 (153 products; 68 food piles full, so no store job
  takes it out), 3 out of the fort's walk group, the rest loose on dining
  chairs. stocks_farm.cpp seed_plantable() now refuses seeds in a bag
  with in_building, count_seeds() skips seeds outside the fort group, and
  such seeds don't count as "held" either. Unproven part: that DF's
  PlantSeeds never takes from a workshop bag (consistent with run 210's ash
  in furnaces never reaching the asheries). Probe after the swap: "Plant
  seeds: Needs ... " cancels per 1000 gamelog lines (was ~15), more
  "[FARM] ... left fallow" / crop-switch lines for plump plots while the
  kitchen bag stays, and no new fallow flip-flop (max lines per plot per
  season as in run 221).
  Run 228 (265-184798): run 225's check was a NO-OP: a workshop's contents
  are not flagged in_building (bag 1012442 in dyer's 13445: in_building
  false, holder 13445; loose seeds in querns/stills/farmer's: same). 703
  seeds lie held by shops; 41 of 76 plots fallow (underground; 23392 plump
  helmets in stock, so not hunger). Fixed: seed_in_shop() = holder
  building of the seed or of its bag (Items::getHolderBuilding), used by
  seed_plantable and the held count. Dry run r228d on live seeds,
  plantable old -> new: sweet pod 31 -> 0 (36 sit in querns + a still; its
  4 plots have 28 empty tiles and 0 PlantSeeds jobs), pig tail 11 -> 0,
  plump 12 -> 8, quarry bush 5 -> 1, cave wheat 2 -> 0, dimple 49 -> 40.
  Built md5 e0c27f89 (dll-keep/r228, carries r225-r227), NOT swapped.
  Baseline: gamelog last 87050 lines (byte ~1712420185 end) "cancels Plant
  seeds: Needs ..." 727 (plump 362, pig tail 208, sweet pod 117, cave
  wheat 28, rock nuts 12) = ~8.4 per 1000 lines. Supply side not built:
  nothing takes seeds out of shops while food piles are full (next lead if
  plots stay fallow: hurry seed store jobs in dfai-declutter).
  Run 229: swapped 11:42 (gamelog byte 1712883897 at the swap, df-ai.log
  line 3826658). First pass after load: 8 "[FARM] ... left fallow ... no
  free seeds" lines (expected once per plot after a load; judge from the
  second game day). Probe: "Plant seeds: Needs" cancels per 1000 gamelog
  lines after that byte (was ~8.4).
  Run 230 (266-00-6020): 1431 gamelog lines since the swap byte (265-10-05
  .. 266-01-01): 4 "Plant seeds: Needs plump helmet spawn" = 2.8 per 1000
  (4.5 per 1000 without one dwarf's 509 tantrum lines) vs 8.4; "Spring has
  arrived" is at line 1355, so the season-start window is still to come.
  92 "left fallow" lines, 63 the first pass after the load, then max 5 per
  plot per season (19386, winter): seed-starved crops planting their few
  seeds and going fallow again, not a count flip. Re-check after ~1000
  more lines.
  Run 231 (266-117444, 8403 lines since the swap byte): "Plant seeds:
  Needs" 73 = 8.7 per 1000, but the mix changed: plump helmet 4 (0.5 per
  1000, was 4.2), pig tail 0 (was 2.4), sweet pod 69 (was 1.3), 64 of them
  in ONE burst at 266-t33935..36235 (start of spring's second month,
  reports' year/time). That is mid-season REPLANTING (daily-review.md):
  3 sweet pod plots (27 tiles) planted at spring start ripen within the
  season; the harvested pods give seeds back only when milled/brewed, and
  those land in the quern/still (27 of 31 loose sweet pod seeds are in
  shops now), so the replant waits on seed hauling; 24 of 27 tiles are
  planted again now. Shop-held seeds are no longer counted (the fix's
  target: VERIFIED by plump/pig tail). Residual sweet pod burst: low
  harm (one ~2300-tick burst a season), left as is. Move to Done.

- **Murder ball sent off-duty soldiers bare-handed: 12 soldiers dead in a
  small raid (run 223, from item 49 lead c; C++ built md5 ec7d8a6f
  (dll-keep/r223, carries r220 + r221); SWAPPED run 224 at 05:38 as the
  rebuilt md5 443180ff (dll-keep/r224)).**
  Chantedink 264-01-27/28: goblin raid ("4 invaders approach", ~12 goblins
  incl. Axe/Hammer Lords) caught citizens at pasture/farm work outside;
  df-ai.log 01-27:0700 "Ordering squad X to kill Y: marauder (murder ball)"
  for ALL 18 squads, 85 time units BEFORE battle stations/alert (0785). 14
  own dead (r223h/r223a): 12 soldiers (8 Wrestlers, 2 Recruits, a Mace Lord,
  a Hammerdwarf), 10 at x18-21,y41-46,z174-175 outside + 3 at x6-8,y55-58;
  gamelog shows them as Thresher/Trapper/Planter/Furnace Operator
  ("cancels Pen/pasture: Interrupted by a goblin Hammer Lord") minutes
  before "Wrestler has been found dead"; Fath cancelled "Pickup equipment:
  Interrupted by a goblin axeman". 2 civilians (Planter 29,45,174, Scholar
  28,34,173, inside) died of wounds 02-03. Live 264-73k: every soldier has a
  weapon ASSIGNED (squad_armed true for all 18) but only 24 of 132 hold one;
  so the "no weapons -> shelter" rule never fired. Changed:
  Population::squad_kitted (half+ of members on the map hold a usable
  weapon in hand); military_squad_attack_unit refuses kill orders to a
  squad that is not kitted and holds no kill order yet; the random pick
  skips such squads; battle_stations keeps them on Ready with no muster
  move (log "is fetching its weapons: no orders until half of it is
  armed" / "has its weapons: joins the fight"); army_mustered counts only
  kitted squads. Dry run on the live squads (r223e): 4 kitted (36/40/43/47,
  30 soldiers), 14 fetching (102). Side find: 7 squads in an IN-uniform
  month (34/38/42/44/46/48/50) hold 0 weapons ~6000 ticks into month 2:
  re-check later in the month (kit fetch lag, or weapons never fetched?).
  Probe after the swap at the next raid: "is fetching its weapons" then
  "has its weapons" lines, no Wrestler/Recruit deaths, kill-order squads
  vs kitted; and that hunting of wildlife still gets a squad (random pick
  now needs a kitted squad: "Ordering squad" lines for wildlife continue).
  Run 224 (264-182k, month 5 +14000 ticks; r224e/r224w): side find
  explained, not a fetch lag: 6 in-uniform squads (37/41/43/45/47/49) on
  civilian jobs hold 0 weapons in hand but carry them STRAPPED (44 of 46
  assigned weapons in the owner's own inventory, mode Strapped; 1 strapped
  on another unit, 1 in a bin); kitted squads (35/39/44/46/51) are the ones
  on duty. squad_kitted counts mode Weapon only (kept: conservative, a
  strapped squad waits on Ready until it draws). Open question for the
  probe: does a Ready order make them draw within a few hundred ticks?
  Watch "is fetching its weapons" -> "has its weapons" delay per squad.
  Run 226: answered by the 264-10-16 raid: they never draw on Ready (11
  squads "fetching" for 6 days, only the 6 wielding squads fought, 19
  soldiers dead). Followed up by the run 226 entry above (strapped counts).

- **Civilians sheltered in the fort's doorway: the Safety burrow started
  at the entrance (run 220, from item 49; C++ built md5 7d01f416,
  dll-keep/r220; SWAPPED run 224 05:38, md5 443180ff).** Siege 2 (261-10):
  3 real civilians (Furnace Operator, Planter, Pump Operator) died INSIDE
  the Safety burrow at 27,40,173 / 31,34,173 / 26,34,171, struck down by
  goblins, 2-3 levels under an entrance ramp to the surface (nearest
  walkable sky tile 27,40,175 and 31,34,175). The alert's flood fills
  every indoor tile up to the inside/outside line, so the shelter began at
  the door. Changed (population_military.cpp, safety_drop_entrances): on
  each alert raise, after the flood, every burrow tile within 5 across,
  3 below and 1 above an entrance tile (indoor walkable next to a
  walkable outdoor tile on its level, or a stair/ramp up to an outdoor
  stair/ramp top) is left out; the dining hall, cistern and food piles
  are added back after it as before. Log: "[MILITARY] Safety burrow: N
  tiles near M entrance tile(s) left out". Lua dry run on the live
  burrow (r220d): 292 entrance tiles (284 on z174, the hillside top
  level), 5790 of 34168 tiles out, all 3 death tiles out, 0.36 s in Lua.
  Verify after the swap at the next alert: the log line, Safety holds
  none of those 3 tiles, safety_drink() still >= citizens (no "drink
  break" lines caused by it), and no civilian deaths inside the burrow.
  Run 226: VERIFIED at the 264-10-16 raid: log "Safety burrow: 5789 tiles
  near 292 entrance tile(s) left out" at the alert, 0 of the 23 dead on a
  Safety tile (r226s), 0 "drink break" lines in the current fort's 264-10/11
  slice. (Move to Done at the next tidy.)

- (watch) **Mason orders with no stone named cancelled for good once no
  plain stone was in reach (run 199; run 200: the owner's Daily stone
  orders were the main source, Lua hold DEPLOYED; C++ built
  md5 7dde8545 (dll-keep/r199b), NOT swapped: window after ~05:18;
  hand hold applied live).** Chantedink 257-07 after the memorial-hall
  quarry: 0 free non-economic boulders in reach (240 boulders, all free
  ones ores/clay/coal), 0 dig jobs; df-ai's own count-sized slab orders
  (#13711 4 left, #13715 8, #13731 5; Stocks queue_need slab, merged) and
  coffin #13606 stayed active: "Make rock slab: Needs non-economic hard
  stone boulders" 98 + coffin 2 of the top cancels in the last 20000
  gamelog lines. The owner's Daily keep-10 orders are gated and stayed
  inactive. Changed (stocks_forge.cpp): input hold "plain stone" -
  one-time mason/mechanic orders with no stone named (slab, coffin,
  table, throne, door, floodgate, hatch, grate, chest, cabinet, stands,
  racks, statue, blocks, quern, millstone, mechanisms) are held with
  AtLeast (all boulders + 100) BOULDER while no plain hard stone boulder is
  free in reach, and released/trimmed to the free count like the log
  hold. Live: the same hold set by hand on the 4 orders at 257-~203k
  (gamelog byte 1697678329), all 4 inactive. Probe: "Needs non-economic
  hard stone" cancels after that byte stop once the ~10 already posted
  jobs are gone; after the swap df-ai.log "held N order(s) that need
  plain stone" and, when stone comes back, "released".
  Run 200 (257-311809, Harvest Fest on): the hand hold did NOT cut the
  cancels: 127 "Needs non-economic hard stone" in the 11497 gamelog lines
  after byte 1697678329 (was 98 per 20000). All 18 posted slab/coffin jobs
  belonged to the OWNER'S Daily keep-10 orders #9782 slabs / #9783 coffins
  (gate "LessThan 10 SLAB/COFFIN" passes with 5 free slabs), not df-ai's;
  mugs (#9785 goblets, gate "AtLeast 20 BOULDER" counts economic stone too)
  12 more. Last 53370 gamelog lines: slab 227, coffin 57, mugs 12. Map:
  0 free plain boulders in reach; the 25 plain ones in reach (jet,
  limestone) are all workshop/furnace/archery-target materials
  (in_building). Changed (Lua dfai-standing-orders, DEPLOYED 00:3x): kept
  orders whose entry is "any stone" (16: rock furniture, slabs, coffins,
  blocks, mechanisms, goblets, pots, book bindings, scroll rollers) get a
  last condition AtLeast 1000000 BOULDER while no plain boulder is free in
  reach and lose it at 5+; drift() ignores it; `stone` dry run, status
  "stone:" line. Live: all 16 held, inactive, drift 0. r199b's C++ hold
  (one-time orders only) still rides the next swap. Probe: "Needs
  non-economic hard stone" cancels after gamelog byte 1698681283 fall to
  the ~18 already-posted jobs (the holiday holds them now; ~20 days), then
  ~0; when ghost-watch's next quarry brings 5+ plain boulders, a
  "released" line and slab/coffin completions.
  Run 201 (258-30175..~45000): Lua hold CONFIRMED for the cancels: 49
  "Needs non-economic hard stone" in the 8804 gamelog lines after byte
  1698681283 = 9 slab + 9 coffin (the 18 posted jobs, once each after
  Harvest Fest ended at line 1546) + 31 rock mugs, the last at line 3007,
  then 0 in the ~5800 lines since (was 127 per 11497). New gap found: no
  system brings plain stone back. ghost-watch's quarry only runs for
  unslabbed dead (all slabbed now), 0 dig jobs, so the 16 kept orders would
  stay held for good while slabs sit at 5 loose (325 set as memorials).
  Changed (Lua dfai-standing-orders, DEPLOYED 01:5x): cond_holds() judges
  each held order's own gates from an item count (forbidden and set-in-place
  furniture skipped, as DF does: the slab order ran with 5 loose of 330);
  when a held order is short (slabs now) with 0 plain stone for 7 game days,
  it orders a stone storeroom from dfai-build (one on order at a time, one
  per 28 days; a memorial hall on order counts). Survey: ~80% of wall tiles
  round the 6 busiest levels are plain stone (limestone, gypsum, bauxite,
  rock salt, jet), so any dug room yields it. Status "stone:" line says
  when. Probe: dfai-build "digging a new stone storeroom", then plain
  boulders in reach >= 5, a "released" line and slab completions.
  Run 202 (258-171779): supply side CONFIRMED. The storeroom was dug
  (dfai-build built #17, stockpile-s 26..30,83..91 z168), its stone was
  released and used: owner's slab order #9782 left 3 of 10 (7 cut), df-ai
  #13715 8 -> 7 left, loose slabs 5 -> 8; then 0 plain in reach again and
  all 16 held. But the release woke every short order at once: 31 "Needs
  non-economic hard stone" cancels (11 slab, 10 coffin, 10 mugs) in one
  burst at gamelog lines 12000-14000 after byte 1698681283, then 0 in the
  ~11800 lines since (siege included). Changed (Lua dfai-standing-orders,
  DEPLOYED 03:3x): plan_release() releases only short held orders the
  free plain boulders can feed (cost = the order's amount, one boulder per
  job), slabs then coffins first, the first always; the rest wait for the
  next daily pass; `stone N` dry-runs it, status "last release:" line.
  Offline test (fake orders): 5 -> slabs; 12 -> slabs, goblets(2);
  20 -> slabs, coffins; 45 -> all 5. Next stone: ghost-watch's memorial
  hall on order (21 siege dead). Probe: the next release's "last release:"
  line and the stone cancels right after it (expect a few, not ~30).
  Run 203 (258-291k): the next release (d219, 6 boulders: slabs) still
  ended in a burst: ~30 stone cancels in ~1500 gamelog lines right after
  "Make rock slab (10) has been completed" x2 (slab ~22, rock mugs 6),
  then 0. Part is the owner's Daily slab order (amount 10 for 6 stone,
  can't be trimmed), part df-ai's own one-time slab/mug orders, which only
  the C++ hold covers (r199b, not swapped yet); mugs (#13754 MakeGoblet,
  active, no hold) added to that hold in r203's build. Judge again after
  the swap. Run 204: C++ hold installed (05:2x); df-ai.log after load
  "held 1 order(s) that need plain stone: only 9 in reach", released,
  "trimmed ... to the 10 free in reach: #14020 8 -> 2", "#14023 6 -> 1"
  (259-01-07..10). Probe next: stone cancels after gamelog byte 1701597984.
  Run 205 (259-114924): C++ hold acts (df-ai.log held/released/trimmed to
  the 5-8 in reach, #14027 6 -> 2, #14036 5 -> 1). Still 20 stone cancels in
  5999 gamelog lines after that byte, all in one burst (lines 5648-5663):
  9 door + 9 coffin + 2 slab, from the OWNER'S Daily #9774 doors (9 of 10
  left) and #9783 coffins (released d73 for 5 boulders by plan_release's
  "first always goes"; now active, 8 left, 8 jobs posted, 2 plain boulders
  in reach). A released order posts amount_left jobs at once, and DF
  refills a Daily order to 10 each period while the Lua hold only applied
  at 0 plain stone. Changed (Lua dfai-standing-orders, DEPLOYED 07:0x):
  plan_release gives each order a stone share (min(amount_left, budget))
  and the release lowers amount_left to it; an idle (not active) order with
  amount_left above the plain stone in reach is re-held so it goes through
  that release (not within 2 days of its last release); the stone
  storeroom wait starts below RELEASE_AT (5) instead of at 0. Offline test
  in-game with fake orders: 5 -> coffins x5; 5 -> slabs x3, coffins x2;
  20 -> slabs x3, coffins x10, doors x7. Step ran clean (d99). Probe at the
  next release: "last release: ... coffins (8 -> 5)", posted jobs per
  order = share, stone cancels after gamelog byte 1702085407 ~0; and
  whether DF keeps a lowered amount_left on a Daily order (unknown).
  Run 206 (259-223190): stone cancels after byte 1702085407: 16 in 6860
  lines (12 coffin, 4 slab), most in one burst right after Spring Break
  ended (lines 1037-1059), 3 later. Cause found, a SYSTEM CONFLICT: the
  C++ hold and the Lua hold each budget ALL free plain boulders. df-ai.log
  07-14 "released ... 9 in reach again", Lua d183 "9 plain boulder(s):
  released coffins" (d190 again for 10): the same stone spent twice. Live
  at 259-~224k: 9 plain in reach, 14 already owed (7 unheld df-ai one-time
  stone orders + 6 posted jobs). Changed: Lua (DEPLOYED 08:1x)
  `stone_promised()`: releases, re-holds and the quarry wait use stone
  minus what other unheld stone orders and posted stone jobs will take;
  live dry run "9 ... 14 owed ... nothing released". C++ (stocks_forge.cpp
  hold_input_orders): budget minus active recurring orders' amount_left
  that need the input; built md5 1a266b70 (dll-keep/r206, carries r203),
  NOT swapped (window after ~11:26). Probe: release lines from both sides
  never spend the same boulders (Lua "N plain boulder(s) not owed to other
  orders"), stone cancels after gamelog byte 1702605031 ~0 outside
  holiday-end bursts.
  Run 207 (259-335729): Lua half CONFIRMED: 0 "non-economic hard stone"
  cancels in the 10129 gamelog lines after byte 1702605031 (was 16 per 6860;
  Harvest Fest started inside the slice); status "10 plain boulders free,
  17 owed ... nothing released". C++ half (r206 in the r207 build) still
  waits for the swap.
  Run 209: C++ half SWAPPED 11:26 (md5 0e9f0cb3, carries r206). Probe:
  df-ai.log stone "released" lines never spend boulders the Lua side
  already owes (Lua status "N plain boulder(s) not owed"), stone cancels
  ~0 outside holiday-end bursts.

- **No plain stone, no digging: memorial slabs and the stone standing
  orders cancelled for good (run 198, system not doing its job; Lua
  dfai-ghost-watch DEPLOYED 22:1x).** Chantedink 257-84379 after the siege:
  0 dig jobs, 239 boulders on the map and 0 free non-economic stone boulders
  in reach (all free ones are ores, coal, clay, alabaster); 25 ConstructSlab
  + 1 coffin one-time orders and the Daily keep-10 slab order waiting;
  gamelog "Make rock slab: Needs non-economic hard stone boulders" 88 in the
  last 75000 lines, steady since the siege. ghost-watch could only free a
  reserved (economic) stone with >20 boulders, and only counted slabs "on
  order": with every dead dwarf's row "being carved" (engrave jobs held
  for blanks) it never even looked. Changed: need_stone = slabs on order +
  engrave jobs with no blank; when it is >0, plain < 5 and nothing can be
  freed, it orders a memorial hall from dfai-build (front of the queue) to
  be dug for its stone, one on order at a time, at most every 28 game days
  (site data dfai-ghost-watch-quarry). Live: ordered at once; dfai-build
  "digging a new memorial hall at level 168", box 16..20,74..82 all GYPSUM
  (non-economic, hard). Probe in a few game days: free plain boulders in
  reach > 0 (r198b.lua), "Make rock slab ... completed" lines, the slab
  cancels stop; ghost-watch status shows the quarry note.
  Run 199 (257-192k): the hall is DUG (45 tiles, dfai-build built #16)
  and its stone went into slabs: slab orders #13711 9 -> 4 left and #13715
  16 -> 8; ghost-watch "2 dead without a memorial slab set yet; 3 blank
  slabs; 0 slab jobs waiting" (both waiting only to be set), so its own
  need is met and it orders no more halls. Free plain boulders in reach
  back to 0. The slab cancels that remain come from df-ai's own Stocks
  slab orders with no stone: new Open 47.

- **Kill orders re-given every pass on invaders that had left the map (run
  197, system conflict df-ai tag_enemies vs DF; C++ built md5 54b0d7e9
  (dll-keep/r197, also carries r193's crime fix), NOT swapped: the 30
  leavers still sit in units.active).** Siege "146 invaders" 257-01-09..14
  at Chantedink: alert, holding the gate, battle stations and murder ball all
  fired at 01-09:0460/0576; 40 own dwarves and 16 goblins/trolls died by
  name (df-ai.log [RIP], current-fort slice); alert lifted 01-14:0710. After
  it, 30 goblins/trolls/giant rats stood at 33-39,0,176 with
  flags1.inactive = true (gone from play). DF empties kill lists naming
  inactive units, and tag_enemies (no inactive check) re-ordered all 18
  squads x 30 every ~200 ticks: 3240 "Ordering squad" lines a game day
  (25112 in the fort slice), live 540 entries at tick 23784, 0 at 23920.
  Changed: military.cpp threat loop and kill-list prune skip/drop
  flags1.inactive; army_outnumbers doesn't count them. Probe after the
  swap: 0 "Ordering squad" lines for an inactive unit (r197k.lua shows
  inactive leavers held 0 and no order churn per day after a siege).
  Run 198 (257-84379): the 30 inactive leavers still stand at 33/35,0,176;
  churn continues (193523 "Ordering squad" lines in the fort slice,
  ~3200/day through 257-03). Not swapped: RALPH Q22 asks the owner whether
  inactive units count as invaders on the map.
  Run 199: the leavers left units.active on their own (last "Ordering
  squad" line 257-03-28; 0 inactive invaders at 257-192k), so Q22 is moot.
  SWAPPED 23:18 in md5 7ae3331d (dll-keep/r199, HEAD 100ee05+dbc2d46 C++):
  laptop md5 equal, Planning complete 8, loaded the swap's autosave 2
  fine, clock moving. Probe at the next siege's retreat: 0 "Ordering
  squad" lines for inactive units (r197k.lua).
  Run 202: a second siege came 258-05-05 ("vile force ... seeking a
  parley", troll commander, 110 invaders; alert, battle stations, hold the
  gate, murder ball all fired; 24 own dwarves and 15 named goblins/trolls
  died, stand down 05-13, alert lifted 05-17). After the retreat (61 left
  at 05-08): 0 "Ordering squad" lines from 05-10 to 06 (all 3367 were
  05-01..05-09; 257's siege churned ~3200/day for months), and 30 alive
  inactive invader-flagged units sit in units.all but none in units.active.
  Consistent with the fix; not proof that leavers stood in units.active
  this time. Keep watching one more siege.

- **Holiday slab crew cut nothing: its seats went to soldiers on duty
  (was Open 46, runs 194-195; Lua dfai-holiday DEPLOYED 18:4x).** Both
  holidays of 255-256 (Harvest Fest, gamelog line 56542; Spring Break,
  67207) announced "3 dwarves leave the party" and 0 slab/coffin
  completions followed until each holiday ended; right after Spring Break
  the masons made coffins (10)+(1)x7 and slabs (16), all CLAYSTONE (run
  195), so the stone was never the block. Cause: run 194's ranking (skill
  first) seated mason 8930 (skill 8, the fort's only skilled mason) and
  skill-0 soldiers; 8930's squad 37 has a whole-squad TRAIN order in month
  3, Spring Break's month, and on-duty soldiers never take jobs (live 256-
  229k: 31 of 34 idle soldiers on duty). Changed: `on_duty(u)` (squad has
  direct orders, or this month's routine order needs every filled position
  or names the soldier's position); mood, slab and care crews skip on-duty
  soldiers. Live check of the classifier: 36 of 152 soldiers on duty, the
  only on-duty one in a job was on PickupEquipment. Probe at Harvest Fest
  (~256-07-01, in ~57 game days): crew members' current jobs include
  ConstructSlab/ConstructCoffin/EngraveSlab, and "Make rock slab/coffin ...
  completed" lines appear between the holiday's start and end lines.
  Note: outside holidays the 12 slab/coffin jobs still wait long (0 of 12
  worked in 3 samples at 256-229k) because only 1 citizen has masonry skill
  and most idle citizens are soldiers on duty; low, not ours.
  Run 196 (Harvest Fest 256, ~256-310k..336k): first completion inside a
  holiday: "Make rock coffin (1) has been completed" between the start and
  end lines (0 in both earlier holidays), and crew member Tosid (Scholar,
  civilian) was seen working a coffin. New flaw found and fixed: mason 8930
  (squad 37, uniform month, no orders, so not on_duty) kept his seat all
  holiday on soldier chores (PickupEquipment, FillWaterskinItem) because ANY
  job reset the crew idle clock. Changed (Lua dfai-holiday crew_working(u),
  DEPLOYED 19:3x + resume): only real work resets it (not job classes
  LifeSupport/Leisure/TidyUp unless the job has a labor, so GiveWater
  counts); live, 8930 was benched within ~1400 ticks. Still: seated
  civilian crew mostly stood with no job while 12 slab/coffin jobs waited
  (0 worked in 6 samples over 3300 ticks at the holiday's end), and right
  after it 0-1 of 12 were worked with 20-32 idle MASON holders. The old
  "Needs non-economic hard stone boulders" cancels (56) were one burst in
  255 before Harvest Fest 255, 0 since. Probe at Spring Break 257 (~139 game
  days): completions between the holiday's start and end lines (>1), and
  per seated civilian whether they hold a job at all (if not: check
  social_activities/party membership before anything else).
  Run 233 (Harvest Fest 266, ~266-329k..357k): no verdict possible: 0
  crew seats because 0 slab jobs were open (17 EngraveSlab held by
  ghost-watch for want of blank slabs; the 26-slab order held by df-ai's
  plain-stone hold with 8 plain boulders in reach - why it stayed held
  not checked; dfai-build's stone storeroom 4 of 45 waits on digging). 2 coffins
  completed inside the holiday. Wait for the next holiday with blank slabs.

- **More miners while digging waits; no more tools put into hands (owner
  Q19, run 192, Lua DEPLOYED 14:4x).** Owner: "designate more miners. do
  not teleport things into dwarf inventories." dfai-toollabor's hand_tools
  (moveToInventory of a free pick/axe into an idle worker's hand after a
  game day) is gone. New dig_demand: once a game day, unworked unsuspended
  dig-type jobs (Dig, DigChannel, Carve*) >= 3 raise MINE to base + one per
  4 waiting jobs (MINE demand_max 24, still capped by free picks), held via
  the existing `want` entry for 2 game days so the labor doesn't flip; the
  status line shows "N dig jobs waiting". Live at deploy: 0-1 dig jobs
  waiting, MINE 12 (12 of 151 citizens hold it, 8 carry a pick, 52 free
  picks), so nothing raised yet. Probe at the next dig burst (a new
  df-ai room, memorial hall, deep dig): status "wanted" above 12, MINE
  count up, pick carriers up within a few game days, and the dig queue
  emptying faster than run 188's memorial hall (~20 game days for 45
  tiles). Still left in the script (asked as RALPH Q20): unbinning picks
  and axes onto the floor (moveToGround from a bin, no dwarf).
  Run 193 (256-3799): status "MINE 17 (tools 52, wanted 17, 0 dig jobs
  waiting)" (was 12 at deploy); 0 jobs waiting now, so not proven to be
  dig_demand (base may have grown with 151 citizens). Still waiting.
  Run 194: Spring Break 256 (28 days) is on, so toollabor stands down; next
  look after it ends (~256-150k).
  Run 195 (256-225k, holiday over): "MINE 17 (wanted 17, 0 dig jobs
  waiting)": no dig burst yet, still waiting.
  Run 197: owner Q20 = (b): the bin-unbinning (moveToGround) is removed
  from dfai-toollabor too (DEPLOYED); 257-23k still 0 dig jobs waiting.

- **Convicts stayed locked after serving their time: the sheriff was an
  off-map commuter (run 191, system not doing its job; C++ built md5
  a3f3c290 (dll-keep/r191, carries r189), NOT swapped: window after
  ~14:13).** Chantedink 255-132734: 2 citizens locked with prison_counter 0
  (Ingiz chained, thirst 51515; Onol caged, a Recruit), both punishments'
  officer = sheriff Mebzuth (unit 8803, also a militia captain in DF's Q7
  commute: not in units.active, hf whereabouts state 3, hopping 88,0 /
  10,95 / 0,32 edge tiles, thirst/hunger frozen at 1). Gamelog last 4 MB:
  "Release/Unchain <convict>: Invalid officer" 35 cancels, all his.
  dfai-prison-watch's pardon (prison_counter 0) frees nobody in this case.
  Water was NOT the danger: GiveWater jobs reached both (thirst 55211 ->
  9031). Live hand test, same writes as the C++ path: freed his SHERIFF
  post at 255-148498; df-ai appointed Solon (civilian, on the map) and DF
  moved the open sentences to him; Onol free by 151074, Ingiz by 164024,
  the third (Thob, chained) handed to Solon. (A hand repoint of Onol's
  officer to the captain of the guard at 141699 showed nothing in 5000
  ticks before that; not used.) Changed (population_nobles.cpp): the
  laid-up release also covers LAW_ENFORCEMENT posts and any of these posts
  whose holder is off the map (not in units.active, or no unit) for 3 game
  days; down_since keyed by hf id. Probe after the swap: df-ai.log
  "[NOBLES] ... has been off the map for 3 days" when it happens, 0
  "Invalid officer" cancels in the gamelog, punishments with
  prison_counter 0 cleared within a game month (r191j.lua).
  Run 192: SWAPPED 14:52 in md5 23b0e926 (dll-keep/r192, also carries
  r189): laptop md5 equal, Planning complete still 8, clock moving, no
  crashlog. Waits for the next off-map officer.
  Run 194 (256-107580): 0 "Invalid officer" cancels in the gamelog since the
  r192 load (the last 4 were before it); 0 open punishments; the SHERIFF
  post is empty now (captain of the guard Urdim, on the map). Still waits
  for an officer to go off the map to see the [NOBLES] line.

- **Descending invader fliers re-muster the army outside (run 185, found
  after the r183 swap; C++; swapped run 186 on the owner's order).** Chantedink 253-09-13 and
  09-18: battle stations "mustering at the gate while 2 / 7 invaders
  approach" with only riderless giant cave swallows (and one caged-area
  bushtit) left hostile; 18 squad MOVE orders back, 32-55 soldiers
  outside. invader_flier_out_of_reach `continue`s before invaders_far, so
  these swallows must have failed it: likely shootable (within 15) or
  reachable once they sank to z181-187 near the edge on their way out.
  Probe next time: `ai threats` + per-swallow military_target_reachable /
  shootable while a muster is up. Fix idea (unproven): an invader flier
  that is not over_fort_yard and not inside the defenses never counts as
  invaders_far (it is leaving or circling, not approaching).
  Run 186 (owner on Discord: "Update now", overriding the 6-hour swap
  rule once): changed (military.cpp AI::is_invader_mount_flier = an
  invader/marauder FLIER without CAN_LEARN, not a great danger, wherever it
  is: own tag_enemies branch before the invader branch; never invaders_far;
  flier_threat_at set when over the yard and kept while one stays anywhere
  on the map (no alert flip-flop); one squad only when it comes down (fort,
  inside the defenses, attacking a dwarf) and is reachable/shootable, else
  orders dropped; population_military.cpp: not counted by army_outnumbers
  or the reachable-raiders great_danger scan). Built md5 31c3ffad
  (dll-keep/r186), swapped 08:07-08:09 (laptop md5 equal, Planning complete
  count unchanged, clock running, Herald/feed/Desk 200, OBS up, no new
  crashlog). The swallows had left the map by 253-10-01 (alert lifted then),
  so the branch has not run live yet; the 12 swallow records match the
  classifier by caste (FLIER, no CAN_LEARN, not great danger; their invader
  flags are cleared once gone). Probe at the next flying mount: df-ai.log
  "is an invader's flying mount" once each; no "mustering at the gate while
  N invaders approach" with only mounts left; civ_alert_idx steady 1 until
  the last one leaves; squad MOVE orders 0.

- **Cluttered workshops: haul jobs out of them posted but never worked
  (was Open 40; run 171 fix, Lua DEPLOYED: dfai-declutter).** Run 166 (248-122k..140k):
   every workshop's `contained_items` with use_mode 0 and not in_job:
   13756 items in 29 workshops (tanner's 14624: 3121 tanned skins;
   butcher's 14559/14630/14445/12868: 1116/1392/907/556 corpse pieces and
   fat; craftsdwarf's 13064/14674/14469/14682: 817/949/503/411; querns
   ~300 each; dyers 449/312 dyed bolts; looms 83/77/20 undyed). By type:
   CORPSEPIECE 3413, SKIN_TANNED 3151, AMMO 1436, GLOB 1172, BAG 988, CLOTH
   942, SEEDS 752, crafts ~1300. Ruled out for cloth: pile settings (all
   21 cloth piles take every material, dyed+undyed, all colours), links-only
   (`stockpile_flag.use_links_only` false on all), reach (piles and shops in
   walk group 1), permitted workers (0 on every workshop), idle haulers (24-113
   citizens with no job). DF DOES post the hauls: 5-9 StoreItemInBin jobs
   from these shops (to workshop piles 13343/13347, whose single bins hold
   ~330 bolts each, and to main pile 13743) in 7 samples over ~2500 ticks,
   every one with NO worker, re-posted and dropped; held counts unchanged
   for ~128000 ticks (loom 13339 83 -> 83). Same shape as run 102's
   workerless StoreSquadEquipmentItem jobs. Hand test (left in place, live):
   main cloth pile 13743 (14 tiles, 13 free, 1 empty bin) set to take from
   dyer's 13445 at 248-131174: StoreItemInBin jobs to it appeared, 0 worked,
   0 bolts moved in 9500 ticks. Next: (1) is it bins? compare a pile with
   max_bins 0 (the showcase pile of a kind) vs bin piles: do StoreItemInStockpile
   jobs (no bin) get workers where StoreItemInBin don't? Test: set 13743's
   max_bins 0 for a few thousand ticks and count bolts arriving; (2) read
   one idle job's flags (`j.flags`, `j.items[*].role`, the bin's in_job /
   `item.flags`), whether the bin is already in another job; (3) research
   DF 53 "store item in bin" never taken. If bins are the lever, df-ai's
   stockpile_containers (population.cpp, bins on every non-first pile) is
   the suspect system. Probes: scratch r166g.lua (held by type), r166e.lua
   (haul jobs from/to, worked/idle), r166f.lua (bins + held cloth). Was:
   ~1000 cloth bolts on 5 workshops (run 165).
   Run 167 (248-245k..249k): NOT a DF stall, the haulers are saturated.
   Run 166's "24-113 idle haulers" counted soldiers: adults 188 = 27
   civilians + 126 off-duty soldiers + 35 on-duty (on-duty soldiers never
   haul); only 3 civilians and 8 off-duty soldiers had no job. Working:
   37 of 37 DumpItem jobs (rotten plants 24, animal corpses/pieces 13; 195
   more dump-marked items waiting: 92 corpses, 31 plants, 31 pieces), ~38
   on Store* jobs. Waiting with no worker: StoreItemInBin 56 from shops +
   61 others, StoreItemInBag 25, StoreItemInStockpile 24. Every adult has
   every HAUL_* labor. 1 wheelbarrow, 0 of 362 piles use one. So the item
   is haul DEMAND vs SUPPLY: candidates (a) surplus production nobody
   uses (3121 tanned skins, ~4000 butcher pieces/fat: which Stocks paths
   order tanning/rendering?), (b) harvested plants rotting before hauling
   (24 rotten-plant dumps at farm levels z165-170), (c) haul supply: full
   militia leaves 27 civilians. Next: count where held items came from
   (newest item ids per shop vs item_next_id = still being produced?) and
   which df-ai orders feed the tanner/butchers (df-ai.log add_manager_order
   Tan/Butcher per game month). Probes: scratch r167j.lua (haul jobs
   worked/idle by source), r167d.lua (who hauls), r167u.lua (dump jobs).
   Run 170 (249-234759): no df-ai order feeds the tanner or butchers: the
   df-ai.log add_manager_order lines for 248-249 hold no tan, butcher or
   leather order (top: Dye cloth 37, lavish meals 33, ash 31, totems 31,
   potash 26, cloth bags 24). DF's own standing orders do it
   (standing_orders_auto_tan 1, auto_butcher 1, auto_slaughter 1), fed
   by autobutcher culls. SKIN_TANNED 3921: 3229 inside buildings, 618 in
   bins, 74 loose; only 81 have ids in the last 20000 items (next id
   1510315), so the pile is an old backlog growing slowly, not a live
   flood. Nothing in df-ai uses surplus leather (Stocks counts it, only
   bags may take it). Next: is it worth a leather consumer (queue_use
   leather -> leather goods for trade, the owner's "give traders
   surplus" rule), or only haul supply? Probe r170t.lua (scratch).
   Run 171 (249-345k..381k): FOUND THE LEVER. Wiki Clutter: a workshop
   holding 75+ items works 2x slower, 275+ 10x (12 shops here are at 10x).
   Products piling up: CORPSEPIECE 3521, SKIN_TANNED 3165, AMMO 1433, GLOB
   1249, BAG 1062, CLOTH 1027, SEEDS 718 (430 recent: querns/stills), bone
   crafts ~1600 (the owner's Daily "bone crafts" order #9812 - his, left
   alone). Leather piles: 13936/15811 have 13 free tiles each, 69 empty
   bins in the fort, all in walk group 1. StoreItemInBin jobs from shops
   (items[0] = the BIN, role 6; goods role 7): 47 posted, 3 worked; one
   bin is named by up to 8 jobs. Hand test 1 (do_now on jobs whose
   items[0] sat in a shop, i.e. the wrong item for bin jobs): tanner's
   original 3247 skins: 0 left in ~6400 ticks. Hand test 2 (do_now on
   StoreItemIn* jobs whose GOODS sit in a shop with 75+): worked 4 ->
   15-40 per sample, tanner original items 3249 -> 2995 and crafts 14469
   681 -> 616 in ~7100 ticks; butcher 14630 (corpse pieces/fat, refuse) 0
   moved: no store jobs posted for it. Changed: new loop
   `dfai-declutter` (every 600 ticks; marks do_now on store jobs whose
   goods come out of a workshop/furnace holding 75+ products, at most 25
   marked at once, fullest first; status line with the clutter census),
   in dfai-helpers + onMapLoad (live file edited, .bak-r171). First pass
   249-381344: 27 cluttered workshops, 13432 products. Probe: `dfai-
   declutter status` total falling over game weeks (tanner #14624 2980
   at start), DumpItem jobs still worked (side effect watch), no rotten
   food pile-up. Not covered: butcher refuse (corpse pieces, fat) gets no
   store job at all - check refuse piles next if the census stalls there.
   Run 172 (250-77052..86279): store part HOLDS: census 13432 -> 11841
   products (25 shops), tanner #14624 2980 -> 2601, DumpItem jobs worked
   15-34 of 17-37 (no dump starvation). Butcher refuse cause FOUND: every
   pile taking bones or hair is full (17 piles, 423 tiles, 0 free: 257
   hair + 166 bones), so DF posts no store job; 4 butchers hold ~1760 bones,
   ~1290 hair, ~970 fat globs. 1230 of 2030 hair pieces are wool (yarn:
   keep). Plain hair only makes suture/book thread (wiki Hair). Changed
   (Lua, DEPLOYED): dfai-declutter's hair pass - while bone/hair piles have
   < 5 free tiles and an active dump zone exists, plain animal hair beyond
   a 50 reserve is marked for the dump, max 40 outstanding, workshop hair
   first (never wool, bones, hf/intelligent-race remains, forbidden/owned/
   in-job); `dfai-declutter hair` = dry run. Live: 37 marked at 250-83000;
   plain hair in butchers 718 -> 713 by 86279, 2-3 hair DumpItem jobs at a
   time. Probe: plain hair in butchers falling to ~0 (r172w.lua), then
   bone/hair piles' free tiles > 0 and bones leaving the butchers; dfai-pit
   drops still steady. Still open: fat globs (970) - no fat-taking food
   pile tile free by the crude count; check render-fat jobs / food piles
   next.
  Run 173 (250-185170): products 11841 -> 10994 (23 shops, tanner 2607),
  plain hair in butchers 704 -> 503 (256 marked in all, 4 of 5 DumpItem
  jobs hair, all worked); bone/hair piles still 0 free (shop hair goes
  first). Fat: 982 globs in butchers get no store job because every food
  pile is full (see Waiting "Every food pile is full").

- **Wet hospital with wildlife in view: the wounded walked to it and died
  on the way (run 168, fort harm -> dfai-hospital-water steering; Lua
  DEPLOYED ~12:00).** Kel Amostvathsith (Planter, ex-Swordmaster) died of
  THIRST 248-337185 on the stair 16,20,84 (shaft z77-118, fort walk group),
  the only way down to the deep hospital (zone 20157 at level 77, the one
  hospital beside lasting water: well 28,20,77 over a cavern lake at 69).
  Gamelog: ~60 "Kel ... cancels Rest: Interrupted by a crundle" after he
  was wounded (kobold thief fight), then "found dead, dehydrated" with
  8089 drinks in stock. 7 wild crundles at z70-75 under that hospital, one
  in its well shaft. dfai-hospital-water closed the dry upper hospitals
  (owner Q10) and so steered the wounded down 90 levels to a hospital whose
  patients could not rest. Changed: `wild_near`/`mark_wild` - a wet hospital
  with a wild creature (civ -1, not tame/caged/chained, revealed tile) or
  any DF danger within 15 tiles / 8 levels counts as unsafe for 8400 ticks
  after the last sighting: not counted as a wet bed, closed while empty,
  kept closed by unpark_all; the dry hospitals reopen through the existing
  "no free bed beside lasting water" path. Live at 248-~371000: status
  "1 wet hospital unsafe, wildlife near (Crundle)", zone 20157 Active
  false, the 4 upper zones Active true, gamelog "1 hospital closed for now:
  wild creatures about (Crundle)" then "the dry hospitals take patients
  again". Probe: no wounded citizen on the z77-118 stair (`r168b.lua`), 0
  THIRST deaths of patients, and when the crundles leave/die the zone comes
  back (status loses the wildlife note within 7 game days). Carriers' water
  trips were item 43 (merged here, run 170).
  Run 170 (249-234759): holds. Deep hospital still closed for crundles,
  5 wounded down, 0 thirsty, 0 citizen deaths in 249. Item 43 merged
  here: gamelog (last 6 MB, 77356 lines) "Interrupted by a crundle" 105
  (Give water 14, Store item in location 16, Clean self 11, stockpile 3)
  in lines 5000-40000 and 0 in the ~37000 lines since (Give water: last at
  31749): with no patients down there, no carrier walks to the deep well.
  The 6 crundles now stand at z70-72 in walk group 0 (the cavern lake
  under the well, none in the shaft), so a squad could not reach them
  anyway: hunting is no lever. Reopen if crundle interruptions come back
  while the hospital is closed.

- **One steel bar woke all ten steel gear orders: full-kit gate (run 161,
  system not doing its job, Lua DEPLOYED).** Gamelog (last 6 MB, 74823
  lines): ~190 "Forge steel X: Needs N steel bars" cancels, ~170 of them in
  one spring burst (lines 22500-30000) and 0 in the ~37000 lines since;
  11 steel items were made over the same stretch (2 armor, 2 pants, 2
  shields, 2 shoes, 3 weapons). The owner's ten keep-10 steel gear orders each
  gated on their OWN bars (AtLeast 1-3 steel bars), and DF checks every
  Daily order's gate on its own, so each fresh bar or two activated all ten
  at once and every forge but the first cancelled until the next day's
  check. Wiki "Work orders" (Make Full Suits of Armor): gate on a full kit
  to avoid the spam. Changed: standing-orders.json entries carry
  `bar_need` (bars per item); gen_standing_orders.py sets every gear
  order's bar gate to the metal's kit sum (steel 14) and raises any
  producer's cap of that metal to the kit (steel making AtMost 10 -> 14, or
  it would stop below the gate for good). Deployed 246-d258: 11 orders
  re-imported (#12167-#12177), drift 0. Steel bars now 0 free (1 built in,
  forbidden); steel making waits on its coal gate. Probe: "Needs N steel
  bars" cancels after gamelog byte 1640114145 ~0, and when the kit gate
  next passes, items made vs cancels in that burst (was ~11 items to ~190
  cancels). If steel never reaches 14 because something else eats it, list
  what new steel items became (r161i-style probe).
  Run 162 (247-10360): 0 steel cancels in the 29672 gamelog lines after
  byte 1640114145 (top cancel now "Weave yarn" 19); the 10 gear orders and
  steel making read inactive, steel 0 free (1 built in, still forbidden
  after the 247 new year), iron 16 free, pig iron 6. The burst comparison
  waits for 14 steel bars.
  Run 163 (247-161189): still 0 steel cancels in 54634 gamelog lines after
  byte 1640114145; top cancels now pig tail seeds 50 (one burst right after
  Spring Break ended, item 15) and auto_loom yarn 46.

- **Empty barrels clog a tavern's booze pile: an empty-barrel storeroom
  (was Open 38; owner Q15 "make a stockpile for empty barrels and it will
  take care of itself"; run 153, Lua DEPLOYED + C++ built md5 a1d419e6
  (dll-keep/r153, carries run 152), NOT swapped: window ~22:16).** Run 153
  probe (244-185889): tavern pile 14920 holds 33 empty (1 claimed) + 1 full
  barrel; every adult has HAUL_FURNITURE; the 12 barrel-taking furniture
  piles have 23 free tiles in all (0-5 each, 17656 has 12): the empties have
  nowhere to go, which is also why run 145's link moved nothing (its target
  17434 has 1 free tile). Run 144's "149 free tiles" was wrong. df-ai.log
  still logs "[LOCATIONS] 26-35 empty barrels lying loose and no furniture
  stockpile left to dig" daily (619 lines this fort; run 147's "stopped"
  was temporary). Changed: dfai-build kind `barrels` ("Empty barrel
  storeroom", 5x9 furniture pile, type BARREL only, all materials and
  qualities, no bins/barrels/wheelbarrows of its own; max 4 built) and
  `dfai-build ensure <kind>` (orders one only if none is on order or being
  built); barrel_overflow (C++, population_occupations.cpp) calls
  `dfai-build ensure barrels` where it used to only log "no furniture
  stockpile left to dig" (logs the reply on change). Live, through the same
  command: ordered at 244-~186000, site 59,76..63,84 z168 (door 58,80, ~28
  tiles from the tavern pile, same level), digging 0 of 45 at run end; a
  second `ensure` answered "already on order". Probe: `dfai-build status`
  ready; pile settings = furniture, BARREL on, BED off; then empties on
  14920 33 -> falling and full drink barrels there rising over a few game
  weeks; after the swap the daily line carries dfai-build's reply instead of
  repeating. If the empties don't leave once the room has space, the next
  lever is the take-from link (link_barrel_clutter) toward THIS pile.
  Run 154 (244-297549..315569): the storeroom is DONE (pile 21038, 45 tiles
  dug, furniture/BARREL only, every wood and stone and quality on, 0 bins or
  barrels of its own, walk group = fort's) and holds 0 barrels (7 dig
  boulders only). Tavern pile 14920: 32 empty (31 unclaimed: no refs, not
  in a job, not forbidden) + 1 full barrel + 3 full large pots; the fort has
  8437 drink units. Link test (21038 takes from 14920, at 244-300059,
  gamelog byte 1626850121): 0 haul jobs into 21038 over 15500 ticks. So DF
  never moves an empty barrel off a pile that accepts barrels, with or
  without a link; the storeroom only catches barrels that land elsewhere.
  The link is left in place (harmless; remove it if the owner picks (c)).
  Blocked on the owner: RALPH Q16 (brief "no barrels" toggle on a booze
  pile that holds no full drink). The C++ ensure call still rides the
  ~22:16 swap (harmless: space 45 > 32 loose, so no 2nd room).
  Run 155 (245-14149, ~117000 ticks after the link): tavern pile 14920
  32 -> 19 empty (+1 full), storeroom 21038 0 -> 17 empty, 0 full: the
  link DOES haul, about one barrel per 6000-8000 ticks (run 145 saw ~one
  link job per 6000 ticks too, but its target had 1 free tile; run 154's
  15500-tick window was too short). Q16 dropped. Changed: C++
  barrel_overflow turns link_barrel_clutter back on (link_clutter =
  true; it links a booze pile with 3+ unclaimed empties to the nearest
  barrel-taking furniture pile that has room, skips piles already linked),
  built md5 fe818547 (dll-keep/r155, carries 152+153), NOT swapped
  (window ~22:16). Probe: tavern empties keep falling toward 0-3 and
  full drink barrels there rising; after the swap a "[LOCATIONS] ...
  furniture stockpile #N now takes them" line only for OTHER clutter
  piles (14920 is already linked by hand).
  Run 156 (245-123159): tavern pile 14920 19 -> 16 empty, 0 full (was 1);
  storeroom 21038 17 -> 19 empty. Still falling; full drink barrels there
  not up yet. C++ link still waits for the ~22:16 swap.
  Run 157: C++ (ensure barrels + link_clutter) SWAPPED 22:17 in md5
  408adeb8 (dll-keep/r157); 0 "[LOCATIONS]" lines in the last 2000
  df-ai.log lines after the load. Probe next: tavern 14920 empties/full.
  Run 158 (245-371030): barrels CONFIRMED gone from the tavern pile (16 ->
  2 empty), storeroom 21038 19 -> 38 empty barrels (5 of 45 tiles free).
  But 0 full drink barrels there: its 5 tiles now hold 29 EMPTY LARGE POTS
  (unclaimed, not in jobs) + 3 pots with 34 drink units; fort 7918 drink
  units. Pots clog the pile the same way and nothing of ours counted them
  (barrel_overflow/link_barrel_clutter read items.other.BARREL only; the
  storeroom took furniture type BARREL only). Changed: dfai-build's barrel
  storeroom also takes FOOD_STORAGE (empty large pots; a full one is food),
  and `ensure barrels` upgrades built ones (21038 now BARREL,FOOD_STORAGE,
  DEPLOYED); live `ensure barrels` ordered a 2nd storeroom (digging, level
  168). C++ (population_occupations.cpp): empty_food_container/pile_takes:
  link and overflow count empty pots against FOOD_STORAGE piles; built md5
  9cb4d819 (dll-keep/r158), NOT swapped (window after ~04:17). Probe: empty
  pots on 14920 29 -> falling, pots in 21038 0 -> rising, then drink
  containers on 14920 rising; the 2nd storeroom ready.
  Run 159 (246-75820, ~97000 ticks later): tavern 14920 empty pots 31 ->
  30 (29 unclaimed), full drink containers 1 barrel + 3 pots (65 units),
  storeroom 21038 39 barrels, 0 pots, 5 of 45 tiles free; the 2nd storeroom
  21044 is DONE (45 tiles, BARREL+FOOD_STORAGE, 39 free, 2 pots + 1 barrel
  arrived unlinked, 2 more barrel hauls posted). Cause: link_barrel_clutter
  counted 14920 as "linked" to 21038 although 21038 was nearly full (other
  barrels fill its last tiles), so the empty 21044 never got a link. Changed
  (C++): a link counts only while its target has 3+ free tiles; otherwise
  the next storeroom with room gets an extra link (pile_free_tiles helper);
  built md5 d8af4c8a (dll-keep/r159, carries r158), NOT swapped (window
  after ~04:17). Live, same rule by hand: 21044 takes from 14920 since
  246-81215. Probe: empty pots on 14920 30 -> falling and pots in 21044
  2 -> rising over ~100000 ticks; then full drink containers on 14920 up.
  Run 160 (246-193226, ~112000 ticks after the hand link): POTS PART
  FAILED. Tavern pile 14920: 33 empty pots (all unclaimed but 1, not
  forbidden, not in jobs) + 4 empty barrels + 3 full barrels (31 drink
  units; was 1 barrel + 3 pots, 65), 0 free tiles; storeroom 21044 37 of 45
  free, 3 barrels (+2 since run 159), 2 pots (+0); 21038 39 barrels, 5 free.
  Both storerooms: furniture types BARREL(26)+FOOD_STORAGE(29), 311/311
  mats, 15/15 other, 7 qualities; 17434 (all types) holds 33 pots, so piles
  do store pots. 0 jobs of any kind touch the 45 items on 14920; HAUL_ITEM
  183/184 citizens. So the link moves barrels, never pots. Barrel part
  stands (32 -> 4 empties). Needs the owner: RALPH Q17 (df-ai haul jobs
  for pots / brief no-containers toggle / leave). r158/r159 C++ (pots in
  the count, link only to a target with room) still rides the next swap:
  harmless, and right for barrels. Fort drink 8238 units.
  Run 162 (247-10360, ~220000 ticks after run 159's hand link): run 160's
  "FAILED" was too early (the run-154 mistake again): tavern pile 14920
  33 -> 24 empty pots (0 full) + 1 empty / 3 full barrels; storeroom 21044
  2 -> 6 pots and 3 -> 13 barrels, 26 of 45 tiles free; 21038 39 barrels,
  6 free; 0 brew jobs. So pots DO leave by the link, just slower than
  barrels. r158/r159 C++ (pots counted, link only to a target with room)
  SWAPPED 04:19 (md5 71e29751, dll-keep/r162,
  Planning complete 8, clock moving). Probe next: pots on 14920 24 -> falling
  and full drink containers there rising.
  Run 163 (247-161189): pots keep leaving: tavern pile 14920 24 -> 18 empty
  pots (+2 full pots, 6 empty barrels, 0 free tiles), storeroom 21044 6 -> 12
  pots and 13 -> 21 barrels (12 free tiles), 21038 39 barrels (6 free).
  RALPH Q17 dropped ((c): the link does it). Next: full drink containers on
  14920 rising once the empties are under ~5.
  Run 164 (247-282569): tavern pile 14920 18 -> 17 empty pots, 5 empty
  barrels, and FULL drink barrels 0 -> 4 (first rise since run 154).

- **A siege got no civilian alert and no battle stations because migrants
  were still settling in (run 146, fort-killing, system not doing its job;
  C++ md5 da51669d (dll-keep/r146), SWAPPED run 147 at 10:10 with runs 143/145,
  no invaders on the map).** "A vile force of darkness"
  (Chantedink 242-04-06, 106 goblins + 9 trolls + 5 cave swallows): df-ai.log
  logged "151 soldiers against 120 invaders: holding the gate" (tag_enemies)
  and murder-ball kill orders from 04-07, but NO "battle stations" and NO
  "civilian alert" line in the whole fight; 8 dwarves died (2 shot, 6
  struck down), 18 attackers killed by name; by 242-115794 3 hostiles were
  left. Run 138's marauder rule was live (swapped run 142) and a Lua replica
  of its scan read great danger (37 revealed marauders, 30 reachable from
  the anchor citizen, the queen, in fort group 1). Cause: update_military
  `return`ed at the top whenever ANY citizen carried the Migrant misc trait
  ("wait until new arrival status is cleared"), before the danger scan,
  civilian_alert and battle_stations; 9 citizens carried it (e.g. a militia
  captain just back from the RALPH Q7 off-map loop, value 2500). Changed
  (population_military.cpp): the trait only sets `arrivals_pending`; the
  danger scan, alert and battle stations always run, and only the draft /
  dismiss part after them waits (logged once: "[MILITARY] new arrivals
  still settling in: drafting waits (danger checks still run)"). Probe after
  the swap: at the next raid/siege, "battle stations" and "danger on the
  map: civilian alert" lines within a game hour of the first murder-ball
  order, even with a Migrant-trait citizen on the map (r146m.lua count).
  Also watch: how often the settling line shows - returning captains get
  the trait every few game days, so drafting may be held much of the time
  (open a new item if Recruiting/Dismissed lines stop for game months).
  Run 147 (after the swap, 242-08-09..15): the new path runs: "new
  arrivals still settling in: drafting waits (danger checks still run)"
  logged once at 08-09:0385, and the danger scan now reaches the pitted
  goblin thief ("shut in a pocket it can't leave: no muster, no kill
  orders"). The alert/battle-stations part still waits for a real raid.
  Run 153: CONFIRMED by a real ambush (8 goblins, marauders, 244-03-12)
  with "new arrivals still settling in" logged the same week: "danger on
  the map: civilian alert", "160 soldiers against 8 invaders" and
  "battle stations" all at 03-12:1025, the first murder-ball order at
  03-12:1045 (20 ticks later); alert lifted 03-15:0175. Deaths: 2 Axe
  Lords (soldiers) killed by a goblin crossbowman (one SHOT at 46,10,176
  on the surface, one SUFFOCATE at 44,38,169), 0 civilians. Also confirms
  run 138's marauder rule.

- **DFHack 53.17-r2rc1 installed with every df-ai fix since run 137 (was
  Open 37; owner Q14 "ya update please"; run 142, SWAPPED 04:10-04:17).**
  df-ai, dfai_missions and dfai_portrait built in C:/dfbuild/dfhack-5317r2rc1
  (md5 f65439ce / bfcc1670 / 5e6ee0da, all read "53.17-r2rc1"; kept in
  dll-keep/r142-r2rc1), DFHack unzipped from the official release zip by
  swap-plugin.sh's new DFHACK_ZIP step (old hack/ + dfhooks* kept on the
  laptop in C:/Users/thega/dfhack-backup-20261212-041050 for a rollback).
  Carries runs 138-141 (marauder alert, mood threshold, smelt hold, vein box).
  Hiccup: the supervisor relaunched DF 5 s after the stop, during the
  backup/unzip, so DF came up with the new DFHack and the OLD r1 df-ai and
  hung at "loading plugin df-ai" (DFHack port never opened); a second stop
  + copy fixed it and the supervisor's own retry loaded autosave 2 (the
  swap's save) at 04:17 with everything new. Fixed for next time: the
  supervisor holds relaunches while logs/swap-hold exists (< 10 min old),
  swap-plugin.sh holds around stop + copy (offline test: 0 relaunches with
  the hold, relaunch right after). Live at 04:24: dfhack.dll 53.17-r2rc1
  (md5 fec15763), `plug` df-ai enabled + missions + portrait loaded,
  portrait status ok, missions status ok, Planning complete 8 (no re-plan),
  clock 241-12604 -> 13974, no new crashlog, first pass logged "keeping
  bars ... 5 iron, 5 pig iron" and the pitted thief's pocket line. Probe:
  no crashlog for ~24 h; the next reload (crash recovery or swap) loads
  with no Textures crash (the run-127 signature); `dfai-foreign-office`
  still sends messengers; getWalkableGroup ids above 65535 now come back
  whole (scripts that compare groups: no change expected).
  Old notes:
  37. **DFHack 53.17-r2rc1 is out (2026-12-11, a PRE-release; run 130 daily
     sweep).** Fixes a use-after-free in DFHack's Textures module when DF
     clears dynamic textures during world load (issue #6045): very likely the
     run-127 load crash (3/3 loads of one save died ~17 s in, DF+0x110809D
     under overlay_plug render, symbolized Textures::getTexposByHandle). Also:
     getWalkableGroup now returns 32-bit group ids (ids > 65535 were cut to 16
     bits; our scripts compare groups a lot), `dead-noble` (a dead baron's
     successor is brought to the fort), `fix/repause`, a stuck-invasion
     notifier. Updating is the OWNER's call (and it is an rc): when the owner
     updates, rebuild df-ai, dfai_missions and dfai_portrait against the new
     tag (remote-host.md Steam-update checklist; DF itself is unchanged, so the
     hard-coded DF addresses stay valid) and swap. Asked in RALPH Q14.
     Run 132: the owner said yes (Q14, "ya update please"). Staged, nothing
     installed yet: build tree C:/dfbuild/dfhack-5317r2rc1 (tag 53.17-r2rc1,
     submodules; DFHack core built with ninja target `dfhack` only, no df-ai
     junction yet) and the official release zip
     (dfhack-53.17-r2rc1-Windows-64bit.zip, md5 8f1bc9f2..., 1834 files:
     hack/ + dfhooks.dll + dfhooks_dfhack.ini at the DF root, nothing of ours)
     copied to the game PC at C:/Users/thega/dfhack-r2rc1/. Not done this run
     because another session (branch fix-plan-save, uncommitted plan-save
     C++ in the main clone) built the plugin at 15:37 and may swap: never two
     swaps at once. Next (one game stop, at a swap window, no other session
     building): (1) worktree of test-build-wd4062 (the main clone may hold
     another session's files), junction plugins/external/df-ai in the new
     tree to it, build df-ai dfai_portrait dfai_missions with
     DFHACK=C:/dfbuild/dfhack-5317r2rc1; (2) back up the laptop's hack/ folder
     and dfhooks*; (3) quicksave + wait for the finished save, stop DF,
     unzip the release over the DF folder, copy the 3 plugins+pdbs, write
     logs/dfai_plugin.json (else guard_plugin restores the old dll); (4) check
     `plug df-ai` on, the clock moving, portrait status ok, no crashlog, and
     the new version string in hack/dfhack.dll. Steam stays closed (a later
     Steam DFHack update may overwrite this; the final r2 is wanted anyway).
     Run 133: not done: the other session swapped its plan-save build (md5
     2ba07539, built from this clone's HEAD, so it also carries runs 130-131)
     at 16:11, so the next swap window opens ~22:11 (state.json last_swap).
     Run 137: NOT done at the 22:11 window on purpose: a df-ai crash
     (21:45, tag_enemies null tile) came first, and its fix plus runs
     133/134/136 were swapped on the known DFHack r1 so a new crash can be
     told apart from the rc. Next window ~04:09 (state.json): needs a
     `DFHACK_ZIP` step in swap-plugin.sh (unzip between Stop-Process and the
     plugin copy, while `logs/planned-restart` holds the supervisor) and the
     3 plugins built in the r2rc1 tree (`DFHACK=C:/dfbuild/dfhack-5317r2rc1
     bash supervisor/build-local.sh`, which junctions the main clone).
     Run 138: the r2rc1 df-ai build will also carry run 138's alert fix
     (HEAD); if crash-isolation matters more, swap r138 on r1 first
     (dll-keep/r138) and do r2rc1 at the following window.
     Run 139: HEAD now also carries run 139's mood/alert threshold (r1 build
     md5 a4463bc6 in dll-keep/r139).
     Run 140: HEAD also carries run 140's smelt-hold fix (r1 build md5
     eb3248be in dll-keep/r140).
     Run 141: HEAD also carries run 141's vein-box fix (r1 build md5
     60f34d9a in dll-keep/r141).

- **df-ai's smelt hold ate the owner's ore gates; steel gear orders posted
  jobs with no steel (run 140, system conflict: Stocks queue_use_metal_ore vs
  dfai-standing-orders; C++ built md5 eb3248be (dll-keep/r140), NOT swapped:
  window ~04:09; Lua DEPLOYED 02:05) SWAPPED run 142 04:17 in md5 f65439ce
  (DFHack r2rc1 build).** All 16 of the owner's Daily smelt
  orders had lost their "AtLeast 5 <ore> boulders" gate (4 had no boulder
  condition, 12 read "AtLeast 1"): the smelt hold (held one-time orders
  whose ore is out of reach since run 63) had no frequency check, took the
  owner's gate as its own condition and deleted it whenever a boulder was in
  reach, or rewrote it to all + 1. Separately the 10 keep-10 steel gear
  orders + copper chains had no bar gate: ~1000 "Forge steel X: Needs N steel
  bars" cancels per 40000 gamelog lines (top 9 cancels). Changed: (C++
  stocks_forge.cpp) the smelt hold skips repeating orders (they still count
  as "already smelting"); (library) each metal gear/chain entry gets AtLeast
  N BAR <metal>, N = max(1, material_size // 3); (Lua dfai-standing-orders)
  kept orders whose conditions differ from the library are retired (OneTime,
  0 left) and re-imported, backing off 28 game days after 2 drifts in 7;
  `drift` = dry run; the library cache is keyed on its text (a redeploy kept
  the old entries in _G). Live: dry run listed exactly 27 (16 smelt + 11
  gated), deploy re-imported all 27 (e.g. #10954 smelt hematite AtLeast 5
  BOULDER again, #10966 steel breastplates AtLeast 3 BAR STEEL), old ids
  gone or at 0 left. Until the swap the OLD plugin will strip the smelt gates
  again (expect one more re-import, then "left alone" in `status` for 28
  days). Probe: "Forge steel" cancels after gamelog byte 1598645944 (was
  ~25 per 1000 lines) near 0 while steel bars < 3; after the swap
  `dfai-standing-orders drift` reads 0 and stays 0.
  Run 144 (241-249k): SMELT PART CONFIRMED after the swap: `drift` reads 0
  kept orders differing (last restore y241 d10, before the swap took).
  Run 141 (240-256k): GEAR PART CONFIRMED: 88 steel forge cancels in the
  11590 gamelog lines after byte 1598645944, all in the first ~4700 lines
  (before the 02:05 re-import), 0 in the ~6900 since; the 10 gear orders
  read AtLeast 1-3 BAR STEEL, inactive (1 free steel bar, in walk group 0).
  Smelt part as expected: the old plugin stripped all 16 smelt gates again
  (12 "AtLeast 1", 4 none) and the script now leaves them alone for 28
  days ("another system keeps editing it"); after the swap they come back
  once the back-off ends. Bars: iron 15, pig iron 2, steel 1.

- **A strange mood held the civilian alert off through a siege (run 139,
  system not doing its job; the unexplained half of run 138; C++ built md5
  a4463bc6 (dll-keep/r139, includes run 138), NOT swapped: window ~04:09,
  rides with item 37) SWAPPED run 142 04:17 in md5 f65439ce
  (DFHack r2rc1 build).** At 239-07-09:0025 df-ai put every squad on battle
  stations with no "mustering ... invaders approach" suffix, so great_danger
  was true (old rule: a great beast or active_invader), yet no alert line.
  civilian_alert's only silent return for a great danger is the mood hold
  with `urgent`: Olon Vucaravuz (Planter) was possessed at 07-03 and still
  gathering (gamelog: possessed line 128808, siege "An ambush!" 134506,
  "began a mysterious construction" 135607), and `urgent` meant thirst >
  30000 or hunger > 50000. Dwarves eat at ~45000 and moody dwarves neither
  eat nor drink (wiki Strange mood), so nearly every mood passes 50000
  hunger a few days in; one moody planter kept 185 citizens out of the
  Safety burrow for the whole siege. Her timers at the time can't be read
  now (mood over), so the cause is the only silent path, not a measured
  value. Fix (population_military.cpp civilian_alert): urgent = thirst >
  60000 or hunger > 90000 (wiki: thirst death 75000, starving 75000, fat
  burnt from 100000), i.e. the mood wins over a great danger only when the
  moody dwarf has ~12 game days left; harmless dangers keep the mood hold.
  The hold log line now says how many moods are near death and whether the
  danger is great. Live: 0 moody citizens now. Probe after the swap: at the
  next siege/raid during a mood, "danger on the map: civilian alert" (or
  the hold line with "great danger: yes" and N near death > 0).

- **Raids and sieges of marauders never raised the civilian alert (run 138,
  system not doing its job; C++ built md5 caf310d6, dll-keep/r138, NOT
  swapped; window ~04:09, rides with item 37) SWAPPED run 142 04:17 in md5 f65439ce
  (DFHack r2rc1 build).** "The Squeezing Siege"
  239-07-08: 78 goblins in the fort, every squad got murder-ball orders at
  07-08:1093, but battle stations only came at 07-09:0025 and the civilian
  alert never (no raise line since 235-04-22, through raids in 237, 238 x2
  and this siege). 4 dwarves died, 3 of them civilians (squad -1) at the
  west map edge x1-5 z174-175. Cause: Population's danger scan counted only
  `isGreatDanger || flags1.active_invader`; every dead goblin of 235-239
  (152) carries `marauder`, none `active_invader` (the flag may clear on
  death, but the day-long gap after the murder-ball orders shows the scan
  missed them live). Fix (population_military.cpp): 3+ reachable, revealed
  (`!hidden_in_ambush`) marauders count as great danger (alert + every
  squad on Ready); a lone thief still doesn't. Also the strange-mood
  carve-out now logs "danger on the map, but N strange mood(s) still
  gathering items: no civilian alert yet" instead of returning silently
  (still unexplained why 07-09's battle stations raised no alert). Live
  replica now: 3 dangers (pitted thief, bushtit, nematode fiend), 0
  reachable raiders, great_danger false (no false alert). Probe after the
  swap: at the next raid/siege, df-ai.log shows "danger on the map:
  civilian alert" within a game hour of the first murder-ball order, and
  battle stations on the same tick range; civilians dead outside the
  Safety burrow drop.


- **df-ai crashed DF in its threat check (run 137, crash; C++ SWAPPED
  22:09 in md5 597c063c with runs 133/134/136).** crash_2026-12-11-21-45-49
  (dll 2ba07539, its own pdb, symcrash.py): AI::tag_enemies military.cpp
  (782b0a6 line 433) - the unit loop's `!Maps::getTileDesignation(
  Units::getPosition(u))->bits.hidden` on a unit whose valid position has no
  map block (null designation; a flier above the top z or a unit past the
  map edge are the cases that fit). The supervisor reloaded autosave 3
  (21:35) at 21:47, ~10 real minutes lost; 0 deaths since. Fix
  (military.cpp `unit_tile_hidden`): a null designation counts as hidden;
  the same pattern in `ai threats` fixed too (the only other unit-position
  `getTileDesignation(...)->` in the C++; plant/room ones left). Probe: no
  new crashlog with a tag_enemies frame for ~24 h (the old code ran ~6 h
  after its 16:11 swap before this crash, so a quiet day is the bar).

- **The owner's steel chain never ran: dfai-armory had moved the standing
  "keep 10 steel spears" order to iron (run 135, system conflict: dfai-armory
  retarget vs dfai-standing-orders; Lua, DEPLOYED 19:58).** Gamelog last
  ~60000 lines: ~1100 "Forge steel <armour/weapon>: Needs N steel bars"
  cancels (top 9 of the list) plus 49 "Forge iron spear: Needs N iron bars".
  Live 238-343k: 0 iron, 0 pig iron, 0 steel bars free in reach while 11
  hematite + 6 magnetite boulders, 15 limestone (flux) and 126 coal bars
  (114 charcoal + 12 coke) are in reach; the hematite/magnetite smelt orders
  are active. Daily order #9840 (standing-orders entry "steel spears", its
  condition LessThan 10 STEEL weapons) read material INORGANIC:IRON:
  dfai-armory's retarget() moves any unstarted MakeWeapon order on an
  over-promised metal to another metal, and a Daily order resets to
  unstarted every day, so with 0 steel bars it moved the owner's steel spear
  order to iron. The order can never meet its steel condition, so it forged
  iron spears from every iron bar smelted, and pig iron (needs 5 iron) and
  steel (5 iron + 5 pig iron) never started. Fix: retarget() only touches
  OneTime orders; dfai-standing-orders puts back the entry's material on any
  kept order whose material another script changed (log "material restored:
  <name>", status line). Deploy restored "steel spears" at once (#9840 back
  to STEEL, still STEEL after an armory pass). Probe: "Forge iron spear"
  cancels after gamelog byte 1593248457 ~0; free iron bars rising above 0,
  then a pig iron and a steel bar; steel forge cancels falling.
  Run 136 (239-62k): the armory part CONFIRMED (1 "Forge iron spear"
  cancel after byte 1593248457, was 49 per 60k lines; #9840 still STEEL),
  but iron bars still 0 and the steel cancels go on (~580 in ~100 game
  days). Second writer found: df-ai's own forge needs (queue_need_forge:
  "Forge iron cap" #10731, "pair of iron gauntlets" #10692, iron bolts)
  forged every iron bar as it was smelted (last ~3000 items: 33 iron
  pieces), so the pig iron order (AtLeast 5 iron bars) never saw 5 at once.
  See the next item (C++, waits for the swap).

- **df-ai's iron gear ate the iron the owner's pig iron/steel orders wait
  for (run 136, system conflict: Stocks queue_need_forge / hold_bar_orders
  vs dfai-standing-orders' gated reactions; C++ built md5 46799e4d
  (dll-keep/r136), SWAPPED run 137 22:09 as md5 597c063c; was NOT swapped: window after ~22:11).** New
  `repeating_bar_reserve()` (stocks_forge.cpp): per metal, the highest
  AtLeast (GreaterThan+1) BAR condition of an open repeating CustomReaction
  order whose recipe uses that metal, skipped when its AtMost/LessThan BAR
  cap is already reached; queue_need_forge subtracts it from the bars it
  plans with, hold_bar_orders from its budget (holds df-ai's one-time orders
  below it). Logs "stocks: keeping bars for repeating orders that wait on
  them: 5 iron, 5 pig iron" on change. Forge orders' surplus gates ("silver
  bolts when > 10 silver") reserve nothing. Lua replica on the live orders:
  iron 5 (#9829, #9830), pig iron 5 (#9830). Probe after the swap: the
  keeping line, no new df-ai iron forge orders while iron < 5, free iron
  bars reaching 5, then pig iron and steel bars, steel forge cancels falling.
  Run 137: SWAPPED 22:09; first pass 239-06-09 "stocks: keeping bars for
  repeating orders that wait on them: 5 iron, 5 pig iron". Free iron bars
  4 just before the swap. Next: iron 5 -> pig iron -> steel.
  Run 139 (240-9100): free iron bars 8, pig iron 1, steel 1 (all 0 at run
  135); pig iron order #9829 active, steel #9830 waiting; 15 iron ore
  boulders; "Forge iron spear" cancels 0 after the swap. Steel forge
  cancels go on (~460 per 16k gamelog lines) until steel bars pile up.
  Next: steel bars > 5 and the steel forge cancels falling.

- **Coal mined for the orders that wait on fuel (was Open 34, owner Q12
  "mine up some coal and such, keep digging, it's there somewhere"; run 130,
  C++ built md5 051ab330 (kept in dll-keep/r130), NOT swapped: window after
  ~16:30).** Run 117's "no coal seams on the map" was WRONG: a block_events
  count finds 9581 coal vein tiles still in rock at Chantedink (bituminous
  coal z152-173, lignite z153-173, the fort's own levels), all in df-ai's
  vein list (list_map_veins takes every mineral). df-ai mined raw coke only
  from its own small coal need, while the owner's 18 smelt orders wait on
  "at least 100 coal bars". Changed (stocks_forge.cpp
  `mine_for_fuel_orders`, daily after mine_for_bar_orders): when any open
  order's AtLeast/GreaterThan BAR COAL condition is above the free coal bars
  in reach, fewer than 10 raw coke boulders are in reach and no raw coke vein
  is queued, mark the nearest raw coke vein; logs "stocks: mining <coal> for
  N order(s) waiting on fuel ..." (or, at most monthly, "no raw coke vein is
  left to mine"). queue_use_raw_coke turns the boulders into coke. Live
  now: 158 free coal bars in reach vs a max gate of 100 (18 gated orders, 0
  short), so the new code will do nothing until coal drops under 100.
  Probe after the swap, once coal < 100: the mining line, Dig jobs on
  coal tiles, raw coke boulders up, then coke bars and smelt jobs.

- **The supervisor no longer quits at the restart cap; waits on needs-human screens (was Open 36; run 129, supervisor, deployed 10:29, md5 800536f4).** **The supervisor quits for good after 3 restarts in an hour, leaving the fort unwatched (run 128, system not doing its job; supervisor).** 2026-12-11 00:16-02:07 a land holder (baron) meeting froze the game on dwarfmode/Diplomacy/ElevateLandHolder (dfai-diplomacy answered "NEEDS-HUMAN"); the supervisor's freeze path killed DF and reloaded an autosave 5 times (00:25, 00:48, 01:08, 01:29, 01:48; each reload threw away play and the meeting came straight back), then hit max_restarts_per_hour and `raise SystemExit(2)`. From 02:07 to 09:18 no supervisor ran: no quicksaves (newest save stayed 01:51 while the game played 08:19-09:18 after the owner's 08:16 session answered the meeting, commit 649bc4c), no helper keeper, no diplomacy, no crash recovery. Run 128 restarted it via dfai-supervisor-restart. Fix (generic): on the cap, stop RESTARTING but keep running (quicksaves while the clock moves, helpers, diplomacy, ping once), and retry restarts after the hour window; and a freeze on a known "needs a human" screen should ping and wait rather than reload (a reload can't answer a meeting). Needs care: the cap exists so a crash loop doesn't thrash; keep it.
  Run 129: changed (dfai_supervisor.py): at max_restarts_per_hour `restart()` returns instead of `SystemExit(2)`: one ping "holding restarts until HH:MM (still watching the game)", a log line every 10 min, and the next restart goes through once the oldest leaves the hour window; a failed relaunch no longer exits either. While the clock is frozen and dfai-diplomacy said NEEDS-HUMAN/STUCK in the last 2 min, the freeze path pings once ("waiting on a screen only a human can answer") and never reloads; the alert re-arms when the clock moves. No quicksave while the clock is frozen. Offline mock test (scratch r129test.py): cap held 5 polls with 1 ping, then restarted after the window; 27 frozen minutes on ElevateLandHolder with NEEDS-HUMAN: 0 reloads, 1 ping, 0 quicksaves; without NEEDS-HUMAN the normal restart still fires. Live: restarted via dfai-supervisor-restart 10:29:45, one supervisor process. Verify at the next real freeze, needs-human meeting or crash loop: the held/waiting lines and the process still alive after.

- **Supervisor falls back to an older save after load crashes (was Open 35; run 128, supervisor, deployed 09:21, md5 43d7e430).** **A quicksave that crashed DF on every load; the supervisor has no fallback save (run 127, system not doing its job; supervisor).** 2026-12-10 23:10 the swap's quicksave (autosave 2, 117 files, written 23:10:38-23:11:11; tick ~205k) crashed DF 3 times in a row ~17 s into the load (crash_2026-12-10-23-12-30 / 23-21-30 / 23-28-27, identical stack: Dwarf_Fortress+0x110809D null read <- DF+0x7D690A <- dfhack.dll (symbolized as Textures::getTexposByHandle+0xA52) <- overlay_plug render; no df-ai frame, no Lua, before any onMapLoad line). NOT the new plugin: the third load ran a rebuild of the pre-run-123 code (md5 10ec7ee1, kept in C:/Users/dad/dfai-stream/dll-keep/) and crashed the same way. autosave 3 (22:38, tick 159779) loaded fine with that dll at 23:38 through a one-off `launch_and_load("autosave 3")` run in the desktop session (temp schtask, deleted). Lost ~46k ticks (235-159779..205634); the 4 goblin-raid deaths at t127k are before it. autosave 1 (23:06 save) untested. The supervisor only ever loads newest_save(): after a crash DURING load it retries the same save until max_restarts_per_hour, then quits ("needs a human"). Fix (generic, supervisor): count crashes before "loaded <save>" per save; after 2, load the next-newest whole save and log it. Blocked this run: dfai_supervisor.py holds another session's uncommitted edits (launch_via_steam); do it once those are committed. Also open: why the save crashes (DFHack overlay render during load?); if it recurs, read the crash with the overlay disabled.
  Run 128: the other session's launch_via_steam edits are still uncommitted (live on the laptop since 12-10 23:00); committed ONLY this fix by staging a HEAD-based copy (their hunks stay in the working tree). Changed (dfai_supervisor.py): `launch_and_load` notices DF dying during the load (polls df_running while waiting for the map) and records it in logs/load_crashes.json per save folder + newest-file mtime; a crash within 10 min after "loaded" counts too (restart()); `pick_save()` skips a save with 2 load crashes for the newest whole save of the same fort (df-ai-plan.dat site_id, file count >= 80% of that fort's biggest) and pings the owner which save it loaded; restarts go through `relaunch()`, which retries up to 3 launches while DF keeps dying during the load (23:12 case: newest, newest, then the older save). Offline test with mocks (scratch r128test.py): loads autosave 2 (crash) x2, then autosave 1, book n=2, a fresh save in the slot is eligible again. Live: `--once` prints "would load: autosave 1" (= newest); supervisor restarted 09:21 on it. Verify at the next real load crash: "load crash N on <save>" lines and the fallback load; until then, normal restarts must still log "loaded <newest>".

- **Citizens shut in the drained well cistern starved (was Open 33; run
  126, system not doing its job, C++ built md5 7064792e with runs
  123-125; run 127: swapped 23:11, but the swap's save crashed DF on every load (item 35, not this code), so the game runs a pre-123 rebuild again; HEAD rebuilt md5 5df81ee7, NOT installed, next swap window after ~05:15; run 129: SWAPPED 10:27, md5 d3cb06da, no unlock/lock line yet).** Chantedink 234: Rimtar
  (29,31,163, died 06-20) and Likot (20,32,163, 11-19) starved on the
  cistern floor (walk group = exactly the 42-tile cistern box 17..30,
  30..32, 163..165, nothing else). Run 126 found a THIRD live: Besmar
  (Farmer) standing at the stair foot 17,31,165 under hatch 13154,
  hunger_timer 430970 (~a year), HuntVermin. Entry was NOT the hatch: no
  "locked the hatch" line in this fort's df-ai.log ever (the hatch was
  never unlocked), and all three were in the 234-02 brawl in the well
  room right above (gamelog: "Interrupted by a farmer", "I was
  attacked", then "Give food: No food available" within ~2000 lines);
  the open well hole 28,31,166 drops 3 z into the cistern and Rimtar lay
  under it. So: knocked/fell down the well, then the lock (which only
  ever LOCKS, skipping a hatch already forbidden) kept them in. Fix
  (plan_cistern.cpp): the lock pass now unlocks the hatch while a person
  is below ("cistern: unlocked the hatch ... someone is shut in below")
  and re-locks once nobody is. Live, same rule by hand at 235-85944:
  hatch unforbidden -> Besmar left within ~650 ticks (group 164 -> 1),
  ate, hunger 432405 -> 33726 by 91100. Probe after the swap: the
  re-lock line once nobody is below (hatch 13154 forbidden again), and
  at the next person below, the unlock line + them leaving. Seen after
  the hand unlock: a rush in, ~20 DumpItem jobs for stray dog skeletons
  (dump_rotten skipped them while the pocket was cut off), drink
  deliveries and a pot haul; 6 people below at 92k, 2 at 94649, 0 deaths,
  cistern 2/7 and can't refill (item 24), so the hatch stays open until
  the last one leaves (old plugin re-locks then: check its lock line).
  Risk for other forts: the refill path (monitor_cistern opening the
  inlet) does not check for people below; look at it if a cistern that
  CAN refill ever gets this unlock. Open idea
  (not built): keep brawlers from falling down wells (a grate/floor bars
  under a well isn't possible; maybe bars around the well tile).
  Run 131 (236-361k, ~8 game months after the swap): NO lock/unlock line
  yet, hatch 13154 closed and NOT forbidden (since run 126's hand unlock),
  0 citizens below. Cause: 13154 is not in the cistern's or the well
  room's layout: generic01_well puts the stair hatch in its own 1-tile
  corridor room (plan room 877 at 17,31,166, on the well room's
  accesspath), and monitor_cistern only read hatches of the cistern and
  its workshop, so df-ai never locked or unlocked it in this fort (that is
  also why run 126 found no lock line ever). Fixed (plan_cistern.cpp):
  the pass also takes hatches of rooms on the cistern's and the well
  room's accesspaths when the hatch sits at the cistern's max z + 1
  within 1 tile of its x/y box (checked against the saved plan: only
  13154 qualifies; the tap hatch 16541 is not on those paths). Built md5
  797f54c6 (dll-keep/r131, includes run 130's coal change), NOT swapped:
  window after ~16:30. Probe after the swap: "cistern: locked the hatch
  over the cistern stair at (17, 31, 166)" within a game day while nobody
  is below, hatch forbidden; later an unlock line if anyone falls in.
  Run 133: LOCK PART CONFIRMED: after the other session's 16:11 swap (md5
  2ba07539, includes run 131) df-ai.log 237-11-09 "cistern: locked the
  hatch over the cistern stair at (17, 31, 166): the cistern holds water";
  hatch 13154 reads closed + forbidden. The unlock part waits for someone
  falling in.
  Old notes:
  33. **Two planters starved inside the sealed, drained well cistern (run
     125, fort harm, cause not found; likely ours).** Chantedink 234:
     Rimtar Ralikthag (Planter) HUNGER at 29,31,163 (234-06-20, t191257)
     and Likot Stukosmostib (Planter) HUNGER at 20,32,163 (234-11-19,
     t358380): both on the floor of the drained cistern (18..30,30..32,
     163..165, 2/7), the sealed pocket where the 77 dogs live, under hatch
     13154 (17,31,166), which reads closed AND forbidden. A forbidden hatch
     over a dwarf below is a trap: suspects plan_cistern's hatch lock (runs
     25/98: locks only while no person is below; does its test see a dwarf
     on the cistern floor, or only the stair column?), the yearly unforbid
     (lets them in, then the lock shuts them in), a fall through a well
     (wells 16553/17433 at 28,31 stand over this cistern). Next: gamelog
     lines for both names before death (last jobs, "Dangerous terrain"),
     replicate the lock's below-test on 20,32,163, and list every way in
     (hatch, wells, ramps). Fixed = no dwarf can end up below a locked
     hatch (lock opens when one is below), 0 HUNGER deaths in the cistern.

- **Holidays parked the wounded's carers (run 121, system conflict, Lua,
  DEPLOYED).** Chantedink 233: dfai-holiday's 28-day Spring Break cleared
  every labor, incl. FEED_WATER_CIVILIANS / RECOVER_WOUNDED / the doctors'
  (0 citizens held the first two, 1 the doctors'), while 14 wounded lay in
  bed at the deep fort (z77): 15 GiveWater, 7 DiagnosePatient, 4 GiveFood
  jobs, 0 worked; 16 citizens thirsty/hungry. The holiday ended during the
  run and the same probe read GiveWater 12/12 worked. Changed
  (dfai-holiday.lua care_needs/add_care_crew): while anyone is a patient
  (dfai-hospital-water is_patient), carers who had those labors before the
  holiday keep them: water/food/carry one per two patients (3..10), each
  doctor labor 3, best skill first, patients excluded; status line
  "N tending M wounded", Herald `care`. Dry run on the live fort: 13
  patients -> 17 carers picked. Verify at the next holiday (Harvest Fest,
  ~136 game days after 233-128k): `dfai-holiday status` shows the care
  line and GiveWater/DiagnosePatient jobs get workers while it runs.
  Run 122: Harvest Fest began ~233-302k with 0 patients (1 earlier in
  the run), so no care line and nothing to test; waits for a holiday with
  someone wounded (next: Spring Break 234).

- **df-ai forgot every ore vein after a reload (run 117, system not doing
  its job; owner's Q11 answer "mine and smelt bars if that is needed";
  C++ built md5 6b9dbdb9, NOT swapped: window after ~15:38).** Found:
  Chantedink has 2 free reachable iron ore boulders (limonite) and 1 pig
  iron bar, while a budgeted block_events scan counts thousands of iron
  ore vein tiles still in rock (magnetite ~3700 at z150-159, ~2400 at
  z170-179; hematite ~1800 at z160-169; limonite ~1600 at z150-159). The
  last `dig_vein` line in df-ai.log for this fort is 171-02 (fort planned
  168). Cause: `Plan::map_veins` is filled only by the first planning pass
  (plan_setup.cpp) and is not in df-ai-plan.dat, so after every reload
  `dig_vein`/`can_dig_vein` saw no veins and may_forge_bars never mined.
  Fix: Plan::load re-lists the veins (counting only vein tiles still in
  rock) and sorts them nearest-first (`Plan::sort_map_veins`, shared with
  setup); logs "[Plan] mineral veins after load: N kinds in M blocks".
  Smelting itself stays with the owner's standing orders (manager orders:
  smelt each ore at >= 5 boulders, >= 100 coal bars, <= 10 bars). Probe
  after the swap: the load line, then `dig_vein MAGNETITE|HEMATITE|LIMONITE`
  lines and Dig jobs on iron ore tiles, iron ore boulders > 2, then iron
  bars > 0 and the held steel order #9651 released. Watch fuel: 102
  charcoal bars, no wood in reach and no coal veins, so the 100-coal gate
  lets only ~2 smelts through (see RALPH Q12).
  Run 122: SWAPPED 16:50 (md5 c8142c96). Load line 233-08-24 "[Plan]
  mineral veins after load: 154 kinds in 20303 blocks". Next: dig_vein
  lines and iron ore boulders > 2. No dig_vein line in the first ~38000
  ticks after the swap.
  Run 129: run 123's mine_for_bar_orders SWAPPED 10:27 (md5 d3cb06da) and
  acted in the first game day: 236-03-16 "stocks: mining hematite for 2
  order(s) that need iron bars: 2 boulder(s) ... in reach" (7 dig_vein
  HEMATITE) and "mining malachite for 1 order(s) that need copper bars"
  (2 dig_vein MALACHITE). Next: Dig jobs worked, iron ore boulders 2 -> 10,
  then bars.
  Run 123 (234-01-25, ~5 game months after the swap): still 0 dig_vein
  lines. Why: df-ai digs a vein only from its OWN stock needs
  (queue_need_forge -> may_forge_bars, coal/gypsum needs), and `ai report`
  lists no metal need; the bars are wanted by the owner's standing orders
  (keep-10 steel armour #9832-9838, pig iron #9829, steel #9830/#9651,
  copper chain #9790), which df-ai never reads. Live: IRON 0 / STEEL 0 /
  COPPER 0 free bars; iron ore boulders in reach 2 (limonite), copper ore 0.
  Changed (C++ stocks_forge.cpp `mine_for_bar_orders`, once a game day after
  hold_bar_orders): any open order (one-time or repeating) whose recipe
  needs bars of a metal with none free in reach asks for its ores (steel /
  alloys: the bar reagents of a reaction making it, 3 steps deep; steel ->
  iron ores); while < 10 such boulders are in reach and no vein of them is
  still queued, the nearest vein is marked; logs "stocks: mining X for N
  order(s) that need Y bars". Plan::vein_queued() added. Built md5
  80404689, NOT swapped (window after ~22:50). Probe after the swap: the
  mining line for hematite/magnetite/limonite and a copper ore, Dig jobs on
  those tiles, iron ore boulders in reach 2 -> 10, then no new vein while
  >= 10 sit unsmelted (fuel, Q12).

- **Metal-bar orders posted jobs with the bars gone (run 115, system not
  doing its job; C++ built md5 2a84560f with runs 113/114, NOT swapped:
  window after ~09:37; hand hold applied live at 231-~70k, gamelog byte
  1550427242).** Top gamelog cancel in the last 6 MB (~72000 lines, 230-08
  .. 231-03): "Make steel bars: Needs 1 iron bars" 96, every few game days
  all year. One-time order #9651 STEEL_MAKING (placed by may_forge_bars
  230-06-08, when an iron bar was free) stayed active with 0 iron bars on
  the map (1 pig iron); no hold covered metal-bar reagents (the fuel hold
  only checks coal). Fix (stocks_forge.cpp `hold_bar_orders`, called from
  hold_input_orders): every one-time order whose recipe names metal bars
  (a CustomReaction's fixed-metal BAR reagents; a metal item forged from
  bars) gets an AtLeast BAR <metal> condition at all + 1 and back to
  checking while no free bar of that metal is in the fort's walk group;
  released oldest first per metal. Logs "stocks: held N order(s) that need
  metal bars: none free in reach (iron)" / "released". may_forge_bars still
  counts a held order as "already smelting", so no duplicate. Live: #9651
  held by hand (AtLeast iron 1, active false). Probe: "Make steel bars"
  cancels after gamelog byte 1550427242 ~0; after the swap the held line
  once and no other metal order left active with 0 free bars of its metal
  (scratch r115b-style list).
  Run 116: SWAPPED 09:38 (dll md5 2f46cdee, laptop matches, Planning
  complete 8 unchanged, no crashlog). 0 "Make steel bars" cancels in 5960
  gamelog lines after the hand hold. After the swap #9651 stays held
  (AtLeast IRON 1, active false; 0 iron bars on the map) and no other
  one-time metal order is active without its bars (free: lead 152,
  platinum 48, bismuth 16, nickel 6, gold 6, silver 5, steel 1). No
  "held" line yet: the hand hold already matches what the code writes, so
  it logs nothing. Next: the line on the first NEW short order, and a
  release when iron comes back.

- **(was Open 27) 58 of 60 marksdwarves carry no bolts while 50038 lie loose (run
  101, system not doing its job; NEW, ranked top).** Chantedink 226-01:
  the 6 crossbow squads (35/38/41/44/47/50, 10 members each, 3 ammo specs
  and 12-16 assigned ammo stacks each) have 2 members with bolts in a
  quiver (75 and 25); loose unforbidden bolts in the fort 50038 (6320
  metal). Seen because Tobul's Squad (35, kill order on a cave crocodile
  since 226-01-07, croc loose in cavern 1 since 225-11-04, 11-13 wounds,
  fleeing) chases it with empty quivers: members' path goals
  FleeFromOpponent / SeekStation, scattered over cavern 1; job cancels
  "Interrupted by a cave crocodile" ~25 in 24521 gamelog lines.
  soldier_armed counts a crossbow as armed with no bolts, so
  military_random_squad_attack_unit picks bolt-less crossbow squads for
  wildlife. Research lead (DF wiki Ammunition, Bugs, 53.17 page): DF bug
  0012008 "marksdwarves may not equip ammunition if the squad was not
  assigned the default Archer uniform when it was created" - df-ai makes
  its squads and uniforms in code (population_military.cpp ~659 gives the
  ammo specs). Next (read-only first): compare one squad's uniform /
  ammo spec fields (flags use_combat/use_training, item_filter) with a
  squad made in the game UI from the Archer template; check the
  assigned stacks' positions and walk group; whether members on Ready
  with a kill order ever post a PickupEquipment job for ammo. Fix the
  root in squad creation for every fort; meanwhile the squad pick could
  skip crossbow squads with no bolts carried. Probe: members carrying
  bolts per crossbow squad, then the next wildlife kill time.
  Run 101 probe (squads 35, 38): spec 0 = combat ammo (material class
  14, amount 300) has 13-14 assigned stacks of iron bolts, but they lie in
  Box buildings (chests) at 59,14,171 / 27,68,174 or are in_job (being
  hauled), all in walk group 1; specs 1-2 = TRAINING ammo (classes 18
  and 3, amount 200) have 0 assigned stacks despite 50038 loose bolts.
  Each position has a quiver (eq.quiver set). So: training bolts never
  get assigned, and combat bolts sit in chests / in haul jobs instead of
  quivers even on a kill order. Next: who hauls assigned bolts (job type
  of the in_job ones; our stockpile_containers bins?) and why DF assigns
  no training ammo (material class vs the loose bolts' materials).
  Run 102 (226-205k..218k): CAUSE FOUND, a DF deadlock. 50
  StoreSquadEquipmentItem jobs (ids 1.79M..4.63M, job_next_id 4.67M), 0
  with a worker, 0 suspended, each holding one AMMO stack lying loose on a
  floor in the fort group (dining rooms, farms, a bin), destined for the
  barracks chests (Box in Barracks 13282 / 13318). 28 of those 50 stacks are
  in soldiers' `uniform.uniform_pickup` (DF paired them): squads 38/44/50
  are in a uniform month (schedule uniform_mode 0) and want them, but an
  item in a job can't be picked up. A 40 x 100-tick sampler: 0 store jobs
  ever got a worker, ~380 PickupEquipment item picks, 0 of them AMMO. Removing
  2 of the jobs (dfhack.job.removeJob, items freed) does not help: DF made
  new workerless store jobs on both within ~2500 ticks, nobody picked them
  up first. New bolts are made all the time (840 stacks in the last 50000
  item ids), so the community "make new bolts to force re-pairing" tip
  (Steam thread, RESEARCH.md) doesn't clear it either. Squad ammo.update
  reads 64 (ammo bit) on every squad while the global update is 0 (DF
  leaves it; our code sets all bits together, so not ours).
  Changed (C++ population_military.cpp `Population::squad_has_bolts`, built,
  NOT swapped; window after ~21:21): a soldier whose usable weapons are all
  ranged counts only with bolts in the quiver, a free paired stack (no job,
  not forbidden, fort walk group), or - nothing paired - a free stack
  assigned to the squad's combat spec; squads need half. Used where a
  squad is picked to shoot or hunt (flier, wildlife/random pick, great-beast
  shooters, `ai threats` count); battle_stations (sieges) untouched. Live
  replica: squads 38 (2 of 9) and 44 (1 of 9) read false, 35/41/47/50 true.
  Probe after the swap: no "Ordering squad" for 38/44 while their bolts
  stay locked; the next wildlife order goes to a squad that has bolts.
  Run 106: squad_has_bolts SWAPPED 21:32 with run 104 (probe still needs a
  wildlife/flier order). Quivers at 227-397k (month 12, early): 35 9/10,
  41 5/9, 47 2/9, 38/44/50 0/9 each (off-duty month); ammo-unlock 0
  freed in 2 passes since the reload.
  NOT fixed: the deadlock itself. Next idea (DFHack issue #4915 research):
  drop the locked stacks from the squad's `ammo.ammunition[i].assigned`,
  `ammo.ammo_items/ammo_units` and the unit's uniform lists (lists must stay
  sorted ascending), so DF pairs free stacks; test on ONE squad in an
  off-duty month first, since the GitHub tests saw DF re-pair the same
  stacks when done wrong.
  Run 103 (226-361k..391k): the store jobs never get a worker (job
  labor -1; destination chests 375-3150 of 6000 volume, so not full;
  no cross-squad pairing conflict: all 51 held stacks were the owning
  squad's own combat spec). DF re-locks fresh assigned stacks in new
  workerless store jobs within ~5000 ticks (squad 38: 9 of 15), but
  soldiers of an IN-UNIFORM squad pick theirs up first. Hand test on
  squad 35 (in uniform, 12 of 14 assigned locked): unassign + unpair +
  removeJob -> quivers with bolts 0 -> 7 of 10 in ~6000 ticks. Fix
  (Lua, generic, deployed ~18:05 + onMapLoad): `dfai-ammo-unlock`
  every 600 ticks frees assigned AMMO stacks held by a store job idle
  for 1200+ ticks, for squads in uniform this month. First passes:
  11 stacks for 3 squads; squad 41 0 -> 3 and squad 47 0 -> 2 quivers
  filled within ~1200 ticks. Probe: marksdwarves with bolts per
  in-uniform crossbow squad (scratch r103_mon.lua logic: quiver AMMO
  stack_size) at the next month turns; status line freed count.
  The C++ squad_has_bolts (run 102) still waits for its swap (~21:21).
  Run 104 (227 month 3, squads 35/41/47 in uniform, 38/44/50 off): early
  in the month 35 read 0 of 10 with bolts (9 of 10 not even wearing a
  quiver, all on PickupEquipment/GrabUniform: the monthly uniform swap
  strips and re-equips); at tick 125398 (month end 134400) in-uniform
  squads 10 of 30 with bolts (35: 3, 41: 5, 47: 2), off-duty 38/50 0.
  Unlock: 147 stacks freed in 67 passes. Partial: better than 0 of 30,
  far from full; keep waiting one more month turn, then look at why
  soldiers fetch the quiver and armour first and bolts last.
  Run 105 (227-248k, month 7 at 39%; 38/44/50 in uniform): in-uniform
  squads 18 of 30 with bolts (38: 5, 44: 9, 50: 4), off-duty 35/41/47
  0/3/1; unlock 230 stacks freed in 127 passes. Improving (2 of 60 at
  run 101, 10 of 30 at run 104). Side effect found: Equipment mismatch
  cancels (Waiting item above).
  Run 107 (228-115k, month 4 at ~44%; 35/41/47 in uniform): in-uniform
  squads only 4 of 30 with bolts (35: 0, 41: 2, 47: 2), off-duty 38 0,
  44 4, 50 0; unlock 81 stacks freed in 56 passes since the reload.
  Worse than run 105 (18 of 30 at 39% of a month): not improving month
  over month. If month 4's end still reads under 10 of 30, reopen and
  read squad 35's members' uniform_pickup ammo ids vs in_job again.
  Run 108 (228-247k, month 8 at 32%; 38/44/50 in uniform): in-uniform
  4 + 9 + 4 = 17 of 30 with bolts (run 105, same squads: 18 of 30); off-duty
  35 0, 41 3, 47 1. Squads 38/44/50 hold about half; 35/41/47 did worse
  in their months (4 of 30 at run 107). Month 4's end was not measured
  (the loop runs ~4 game months an hour). Keep waiting: next read when
  35/41/47 are in uniform, late in the month.

- **Cistern hatch lock held off by animals below (run 98, from item 00 /
  silent failure; C++ built md5 14b0a0be, NOT swapped; window after
  ~15:19, batch with run 97).** All 77 of Chantedink's dogs live sealed in
  the drained well cistern (walk group 166, under hatch 13154, which is
  closed + forbidden), 71 of them slaughter-marked by autobutcher and
  unreachable. plan_cistern's hatch lock ("only while nobody is below")
  counted ANY live unit in the cistern or its stair: a replica of that test
  on the live map reads 77 below (old rule) vs 0 (new rule), so if that
  hatch were ever opened df-ai would never lock it again, and a river-fed
  cistern with fish or a stray animal in it would stay open for good. Fix
  (plan_cistern.cpp): only units whose caste can learn (people) hold the
  lock. Nothing changes live (hatch already locked). Probe after the swap:
  in a fort whose cistern hatch is open with only animals below, the
  "cistern: locked the hatch over the cistern stair" line appears; here,
  hatch 13154 stays forbidden.
  Run 101: SWAPPED 15:21 with runs 97-99 (rebuilt, md5 74e91fa3 matches
  the laptop), Planning complete count 8 unchanged, tick 226-79050 ->
  80534 (no rollback), no new crashlog.

- **Wildlife attacking a citizen was let go and re-ordered in the same
  pass (run 97, item 00 system conflict; C++ built md5 4a3a5071, NOT
  swapped; window after ~15:19).** df-ai.log tail (220-224): 156
  "[MILITARY] crossbow squad N lets go of Giant Bat ...: out of range",
  in bursts (220-11, 221-06, 224-07), each followed 1 tick later by 5
  "Ordering squad X to kill Giant Bat: attacking citizen: <soldier>"
  lines. Giant bats dive at soldiers in cavern 1 (z118-122) over open air
  (walk group 0): tag_enemies' prune pass drops a target that is neither
  reachable nor shootable, then the order loop of the same pass re-adds
  it through the "attacking citizen" branch (roaming wildlife near_fort +
  is_attacking_citizen). Fix (military.cpp tag_enemies prune): the same
  test keeps the target (not for a hungry squad). No bat on the map now
  (224-t259789), so nothing to test live. Probe after the swap, at the
  next cavern flier burst: no "lets go of" line followed within a few
  ticks by "attacking citizen" for the same creature; let-go lines per
  burst well under 5 x orders.
  Run 101: SWAPPED 15:21 with runs 97-99 (rebuilt, md5 74e91fa3 matches
  the laptop), Planning complete count 8 unchanged, tick 226-79050 ->
  80534 (no rollback), no new crashlog.

- **Web collection left on with every web out of reach (run 95, from item
  15; C++ built md5 157dfe9f, NOT swapped; window after ~03:49; hand fix
  applied live at 220-t361474, gamelog line 19148119).** "Collect webs:
  Needs 1 undisturbed thread" ~13 per 16000 gamelog lines after the run 94
  swap: DF's "automatically collect webs" standing order posts a
  CollectWebs job for every web on the map, and all 20 webs at Chantedink
  hang over cavern 1 (walk group 0) or in other groups, none in the fort's.
  df-ai turns the order on (Stocks cloth path when webs are in reach, the
  mood silk handler) but nothing ever turned it off. Fix (stocks_update.cpp
  web_collection_off_when_unreachable, once a game day): switch it off
  while no unforbidden web is in the fort's walk group and no moody dwarf's
  open job item wants silk; logs "stocks: web collection turned off: no
  web in reach (N out of reach)". The cloth path turns it back on when a
  web in reach is wanted. Live: set to 0 by hand (no moody citizen).
  Probe: "Collect webs" cancels after gamelog line 19148119 ~0; after the
  swap the turned-off line once while webs stay out of reach, and no
  on/off flapping (count the line per game day).
  Run 96: hand fix held: 0 "Collect webs" cancels in 230833 gamelog lines
  (19148119..19378943, ~190 expected at the old rate), order still 0 at
  224-t96269. SWAPPED with run 96 (md5 a6edda85). The new code logs only
  when it switches the order off, and it is already off, so its own proof is
  the next time something turns it on with every web out of reach.

- **Coke and alloy orders posted jobs with no fuel (run 90, from item 15;
  C++ built md5 4670e66a with run 89, NOT swapped; window after ~21:45).**
  Gamelog 19005829..19013721 (218 late autumn): "Make coke from lignite:
  Needs refined coal" 28 times, until a bituminous-coal batch got fuel and
  both coke orders completed (then 0 in ~12000 lines). The run 87 fuel hold
  only covered SmeltOre/MeltMetalObject and metal-material forge orders;
  [FUEL] CustomReactions (LIGNITE_TO_COKE, BITUMINOUS_COAL_TO_COKE, every
  alloy such as BRASS_MAKING; all BUILDING:SMELTER, checked in the live
  raws) were placed with fuel on hand and kept posting when it ran out.
  Fix (stocks_forge.cpp `fuel_reaction`): the fuel hold also takes a
  CustomReaction whose raw reaction has the FUEL flag, unless the magma
  version of a furnace it may use stands (smelter/glass furnace/kiln).
  Live now: 5 coal bars (3 in reach), 0 fuel-reaction orders open, so
  nothing to hold by hand. Probe after the swap: at the next no-fuel spell
  "stocks: held N order(s) that need fuel" covers coke/alloy orders and
  "Make coke ... Needs refined coal" cancels stay ~0.
  Run 94: SWAPPED 21:49 (md5 2537b706); waits for a no-fuel spell.

- **Fuel and ash orders kept posting jobs with no fuel or ash (run 87, from
  item 15; C++ built md5 7a4f936c with runs 85/86, NOT swapped; window after
  ~15:36; Lua hold applied live by hand at 217-t278160, gamelog line
  18950831; floodguard Lua deployed).** Last 20000 gamelog lines: "Smelt
  native platinum ore: Needs refined coal" 37, "Forge iron breastplate:
  Needs refined coal" 19, "Make potash from ash: Needs ash" 24. Live: 0
  free fuel: the fort's only 2 coal bars are built into VERTICAL BARS
  (19935 at 14,26,121 and 20072 at 77,10,176, dfai-floodguard's shaft bars:
  constructBuilding with no items lets DF take any BAR, fuel included),
  charcoal held for want of logs, 0 ash, 0 magma furnaces; df-ai's placers
  check fuel only when placing (count_free, no reach), so orders #8042 (iron
  breastplate, since 06-02) and #8046 (platinum smelt, since 06-12) stayed
  active for months. Fix: (C++ stocks_forge.cpp, hold_log_orders ->
  hold_input_orders) the log hold is now one table of three holds: logs
  (as run 86), fuel (SmeltOre/MeltMetalObject with no magma smelter, any
  metal-material order with no magma forge; condition BAR mat COAL) and ash
  (MakePotashFromAsh/MakeLye; BAR mat ASH); an order that no longer needs
  the input (a magma forge built) loses the hold too. Logs "stocks: held N
  order(s) that need fuel: none in reach" / "released". (Lua
  dfai-floodguard) shaft bars are built from a free reachable METAL bar only
  (533 copper/etc. on hand), else "no free metal bar in reach". Live: hand
  hold put #8041/#8042/#8046 inactive. Probe: "Needs refined coal" + "Needs
  ash" cancels after gamelog line 18950831 ~0 (~80 per 20000 before); after
  the swap the held lines; when coke/charcoal is made the released line and
  the smelt/forge orders run.
  Run 87 live: 4 such cancels in the first 50 lines after 18950831 (jobs
  posted before the hold), then 0 in the next ~2395 (~10 expected).
  Run 89: SWAPPED (md5 f2e6f772). The C++ hold took over the hand holds
  (#8041/#8042/#8046 still active false, conditions BAR:7>=3 / BAR:9>=1);
  4 cancels in the ~48000 gamelog lines after 18950831, all pre-hold jobs.

- **Log orders kept posting jobs with no log in reach (run 86, from item 15;
  C++ built, NOT swapped; window after ~15:36, batch with run 85; Lua hold
  applied live by hand at 217-t108640, gamelog line 18918400).** Top gamelog
  cancels in the last 20000 lines: "Make charcoal: Needs logs" 31, "Make
  ash" 28, "Make twenty-five wooden bolts" 22 (+ soap needs lye 26, the ash
  chain). Live: 74 logs on the map, 0 usable in the fort's walk group: 47
  forbidden in 7/7 water (floodguard, right), 26 built in, 1 on a cavern
  ledge; `autochop status` 0 accessible trees. Placers: Stocks' coal case
  has no wood input check at all, and input counts use is_item_free (no
  reach), so 5 one-time orders (charcoal 7721/7985, ash 7964, wood bolts
  7888/7983) stayed active. Fix (stocks_forge.cpp hold_log_orders, every
  Stocks::update): one-time charcoal/ash/wood-category orders get an
  AtLeast WOOD condition at all logs + 1 and go back to checking while no
  reachable log exists; the condition is dropped when one is in reach.
  Logs "stocks: held N order(s) that need logs" / "released". Probe:
  "Needs logs" cancels after gamelog line 18918400 ~0 (the 5 orders read
  active false); after the swap the held line once; when logs return (a
  caravan, a tree in reach) the released line and the orders run.
  Run 86 live (hand hold): 5427 gamelog lines after 18918400: 0 "Needs
  logs" (~22 expected at the old rate), all 5 orders still active false.
  Built dll md5 8f1902ff (includes run 85).
  Run 87: 7 "Needs logs" in the 31500 gamelog lines after 18918400 (all
  within lines 9352-11815, then 0 in ~19700): 3 reachable logs turned up
  (77 total, so the hand hold's all+1 condition was met and DF re-ran the
  orders once). Expected rate without the hold ~127. Held orders read
  active false again; waits for the swap.
  Run 89: SWAPPED; the new code acted at once: df-ai.log 218-06-23 "stocks:
  released 4 held order(s) that need logs: 5 in reach again" (#7721,
  #7888, #7964, #7985 back to checking). 0 "Needs logs" since. Watch the
  held line when the logs run out again.

- **Every wildlife order went to the same squad (run 85, from item 18; C++
  SWAPPED run 89 ~15:45 in md5 f2e6f772; no wildlife order yet).** See item 18's run
  85 note. Probe after the swap: "Ordering squad ... (nearest member N tiles
  off)" lines name different squads for threats in different places, never
  a squad with assigned_army_controller_id != -1, and N is the smallest of
  the squads at home (spot-check one event with a squad-distance probe).

- **Wounded steered to a hospital the civilian alert keeps them out of (run
  83, system conflict; Lua dfai-hospital-water, deployed).** dfai-hospital-
  water closed the 4 dry upper hospitals (zones 13176/14903/14906/15097)
  and left only the deep fort's wet one (20157, level 77) open; df-ai's
  civilian alert (on for most of 214-215) holds every civilian in the
  "Safety" burrow, which ends 4 levels below the lowest bedroom, so the
  only open hospital was outside it: gamelog last 20000 lines 20 "Give
  water: No water source" cancels. Fix: during an alert a wet hospital
  outside the alert's burrows doesn't count as a free bed with a doctor
  (`alert_burrows()`, `in_shelter()`), so the dry ones inside the shelter
  reopen; after the alert the old steering resumes (empty dry ones close
  again). Live at 215-12: upper hospitals active 0 -> 4 (all in Safety),
  deep one stays open, status "civilian alert: 1 wet hospital outside the
  shelter, not steered to". Not fixed: no lasting water INSIDE Safety (its
  3 wells are dry), so Give-water may still fail during an alert; the C++
  Safety burrow could take the hospital + its well (owner's call: that is
  the deep level the beast rule cuts off). Probe: at the next wounded
  civilian during an alert, they lie in an upper hospital and get
  diagnosed; when the alert lifts (run 80 swap), the 4 close again within
  a few passes if empty.
  Run 84: re-close part CONFIRMED: alert lifted 216-06-22, status "3 dry
  hospitals closed ... 1 dry one kept open for the patients in it" (1
  wounded down). The alert-care part still waits for a wounded civilian
  during an alert.

- **Pit forbids the chute's foot, df-ai unforbids it daily (run 79, system
  conflict; C++ SWAPPED run 79 03:35, md5 0e62beec, + Lua dfai-pit).**
  df-ai.log tail: 5561 "stocks: unforbid CORPSEPIECE ..." lines, 1296 a
  game day on 213-11-08..12 (the pit's reseal window, runs 77-78):
  Stocks::update_corpses unforbids every item at the dump's foot (t =
  17,17,158) once a day (DF forbids dumped items itself, wiki Garbage
  dump), and dfai-pit's forbid_shaft_items forbids them again up to 300
  ticks later: a daily window of bait down an open shaft, the same bait
  that starved 7 in 213. The yearly unforbid-all would undo it too. Fix:
  plugin Lua function `set_hold_forbidden(owner, "x,y,z;...")`
  (Stocks::hold_forbidden_by); update_corpses skips both unforbid loops when
  t is held, the yearly unforbid skips held tiles, and the per-item log line
  is now one count ("stocks: unforbade N corpse(s) at the dump's foot").
  dfai-pit `hold_bait` sends the pen + shaft columns (zb-1..zt-1) every pass
  while WORKING[phase], clears it otherwise. Live after the swap: Planning
  complete stayed 3121477, tick 166898 -> 178224 (no rollback), the
  function is exported, pit phase running (hold cleared), foot holds 0
  items (crusher), so nothing to test on now. Probe at the next pit work
  phase (open..reseal): 0 "unforbid"/"unforbade" lines at the foot while
  the phase is WORKING, items at the foot stay forbidden across a game day,
  0 "Dump item" jobs at the foot, 0 falls.

- **Dry wells counted as hospital water (was Open 24 (a); run 70, Lua
  deployed).** dfai-hospital-water's water_points took any well with 1/7+
  water under it; in a cold fort it also takes wells over df-ai's cistern.
  Chantedink's cistern stands at 2/7 (z163, max 3), so wells 16553/17433
  (28,31) are dry (a well needs 3/7, RESEARCH run 53) and well 17654
  (22,34,169) stands over solid floor, yet all 4 upper hospitals counted as
  "beside lasting water" off those wells and fort-health said "4 wells".
  Fix: `well_water(x,y,z)` (first water >= 3/7, or 7/7 further down its
  column), `dry_wells()`; water_points skips dry wells; status lists them
  ("3 dry wells, not counted as water"); fort-health "4 wells (3 dry)";
  `dfai-hospital-water wells` = read-only verdict per well and hospital.
  Live (210-315k): status "1 beside lasting water (9 beds); 4 dry hospitals
  closed" (zones 13176/14903/14906/15097 Active false, 0 patients in them;
  the deep-fort hospital 20157 at level 77 by well 20158, 7/7, stays on);
  no new hospital ordered (dfai-build already has hospital@37,62,175 queued
  since 168). Probe: 0 "Give water: No water source" cancels and 0 thirsty
  patients over a game season; wounded reach the level-77 hospital or the
  upper ones reopen when its 9 beds fill. Owner asked (RALPH Q10) whether
  carrying the wounded ~90 levels down is wanted.
  Run 71 (211-80k): 0 "Give water" cancels in the last 30000 gamelog
  lines, but also 0 real patients, so the probe can't show much yet. Two
  faults found in the same helper and fixed (Lua, deployed): (1) FLAPPING:
  the cistern at 2/7 sloshes to 3/7 at the well (4 of 68 samples, 10 ticks
  apart), so the one-reading verdict reopened 3 hospitals and shut them
  again: 4 "closed for now" announcements since run 70. Now a well's
  verdict changes only after 3 passes in a row agree (`steady_ok`); 12
  status reads over ~8 min after deploy: no reopen. (2) PATIENTS: "wounded
  down" was any citizen with a wound (old scars count) and `on_ground`
  (also set when a dwarf goes prone to pass another, or sleeps): 14 counted,
  0 in bed or needing care; it fed the bed need (wounded > beds orders a
  hospital), the bucket want (53) and the Herald's wounded count. Now
  `is_patient(u)` = Rest/RecoverWounded job or a DF care flag
  (`unit_health_info.flags` needs_healthcare / should_not_move / rq_*);
  live 0 patients, bucket want 25; dfai-overlay-state uses the same test.
  Probe: 0 "without lasting water closed" lines after gamelog line
  18532387 unless a hospital really changes; at the next real injury,
  "wounded down" > 0 while the dwarf is in bed.
  Run 72 (211-264k): flapping part holds: 0 "closed for now" lines in the
  ~21000 gamelog lines after 18532387 (4 in the ~25000 before). Still 0
  patients, 0 "Give water" cancels; patient part waits for an injury.

- **Deep-dig shaft floored over by a later df-ai room (run 68; Lua
  deployed).** A live scan of all 1044 constructions found ONE built over a
  stair: 13,26,173 FLOOR over MineralStairD, the deep-dig shaft (175 -> 72)
  where df-ai later planned "stockpile (finished_goods) (level 3)"; find_start
  only checked the shaft's top level against df-ai's plan, and the finished
  shaft was only checked for water. Fix: dfai-deep-dig sends its column to
  df-ai's keep-open list every pass (cleared while flooded: a floor over a
  flooded shaft is welcome), a finished dry shaft re-checks the column and
  takes up a floor built over its stair (RemoveConstruction, only over a
  stair, one job at a time; galleries wait), and a stalled dig level that
  is a floored stair is un-floored instead of re-marked. Live: status now
  "the shaft is closed at level 173 (left so)" (flooded, no repair, as
  designed). Probe (next fort or if the water goes): a dry shaft never shows
  "closed at level" for long, "floors taken up" stays <= 1.

- **Well builders sank into df-ai's own water (run 58, from Open 25; Lua
  deployed).** dfai-wellshaft find_site took any 4+ water with 12 wet tiles
  in a 7x7 and any walkable floor: at Chantedink it put well 19834 in the
  planned library (12,31,170) over a shaft into the river-fed cistern
  aqueduct, which fills the shaft to the top and floods the room (Open
  25). Fix: the water and the air above it must lie in no df-ai planned
  room (`natural_water`), and the well and stairhead tiles must not be in a
  planned room other than a plain corridor or a hospital, nor in a dining
  or meeting zone that isn't a hospital's (`well_floor_ok`);
  dfai-fort-health's shallow-lake well skips water in planned rooms too.
  `dfai-wellshaft check X Y TOP WZ` prints the verdict. Live (deployed
  205-117k): check 12 31 170 167 -> natural water false (aqueduct), floor
  false (library); check 13 31 170 166 -> water false (reserve cistern);
  find_site over x10-14 ran in 0.06 s, no site; both loops restarted.
  Probe: the next well shaft a fort plans (`dfai-wellshaft` status "a well
  shaft is planned at ..."): `dfai-wellshaft check` on it is true/true, and
  no water on the well's floor once built.

- **Dump marks on corpses the fort can't reach (run 38; SWAPPED run 39,
  2026-12-06 ~03:20, md5 f7022fc6). Run 39: acted at once (df-ai.log
  195-07-17 "stocks: unmarked 55 corpse(s)" + "[REFUSE] unmarked 11
  rotten items"), dump-marked corpses 65 -> 10, Drop-off inaccessible
  cancels 116 in the ~5500 gamelog lines before -> 0 in the 1075 after
  17758038. Move to Done after one more clean count (small sample). Run 40: the
  unreachable part holds (14 dump-marked, 13 in the fort group), but cancels
  came back from a second cause, the pit hatch (see the item above).** "Dump item:
  Drop-off inaccessible" 750 cancels in gamelog 17680000..17717995 (~20 per
  1000 lines, spread over every citizen; run 27 counted 276 per 32500).
  50 dump-marked corpses lay outside the fort's walkable group: 20 on the
  floor under the refuse chute (17,17,158), 10 in the sealed pit pen
  (z157), ~20 in cavern pockets (z61, z71-73). Stocks::update_corpses marked
  every free corpse on the ground with no reach check, and items keep the
  mark after falling off the chute's dump tile. Fix: update_corpses and
  dump_rotten skip items whose walkable group is not Plan::fort_group()
  and clear an old mark there (log "stocks: unmarked N corpse(s) the fort
  can't reach" / "[REFUSE] unmarked N rotten items"). Probe after the
  swap: that log line once, dump-marked unreachable corpses 50 -> ~0
  (bounded IN_PLAY pass), and Drop-off inaccessible cancels per 1000
  gamelog lines after the swap line ~0.

- **Swap batch of runs 30/32/33/34 (SWAPPED run 34, 2026-12-05 21:03,
  dll md5 c888d7ad, Planning complete stayed 8, clock running).** Acting at
  once: df-ai.log line 3167839 "cistern: the inlet floodgate at (8, 31,
  166) is jammed open by something on its tile; keeping the outlet shut"
  (192-10-04). Each item's own probe below.

- **Off-map soldiers counted as present (was Open 17; SWAPPED run 34).**
  position_unit_on_map also requires the unit in world->units.active.
  Live before: 176 living squad members, 160 in units.active, 16 not (the
  captains). No log line of its own; low harm. Probe: squads still take
  kill orders in the next fight. Close after the next fight with no new
  problem.

- **Tavern well over the deep cistern drowned dwarves (was Open 0a; C++
  SWAPPED run 29, 2026-12-05 15:0x, dll md5 59ef08ba, Planning complete
  stayed 8).** Chantedink 187-188: 30 DROWN deaths at 20-22,30-32,163 under
  tavern well 17673 (21,31,166); the old plugin rebuilt the well after a
  hand fill. Fix: Plan::tavern_well_hazard + remove_tavern_well (see git
  77c4a57). Run 29: ~3 min after the swap df-ai.log logged "well skipped:
  deep water under a tavern" and "well removed: tavern well over deep water
  at (21, 31, 166)" (189-08-27); well 17673 has a do_now DestroyBuilding
  job, unclaimed for the first ~16000 ticks. 0 own-civ deaths in 189 so far.
  Probe: well 17673 gone, tile 21,31,166 a constructed floor, no new
  "cistern: well ordered" for the tavern, 0 DROWN deaths at the cistern
  for a game year. If the DestroyBuilding job stays unclaimed for a game
  month, find out why (labor? reachability?) before anything else; the
  open shaft stays a hazard until floored.
  Run 30: still unclaimed at 190-120100 because the tavern itself is
  under 7/7 water (see Open 0e): the well is unreachable, not unwanted
  (179 of 181 citizens were masons before the holiday). Waits on 0e.

- **Cistern access hatch left unlocked: two drownings (run 25, C++ SWAPPED
  run 29; hatch 13154 still forbidden+closed after the reload; the lock line
  only logs when it changes a hatch, so it shows in a fort with one open). Run 26: the hatch was NOT the
  main route: 26 more drowned under the tavern well with the hatch locked
  (see Open 0a and the mist item); keep the hatch lock, it is still right.** Chantedink 186: Nil Oddometur
  (Scholar, 186-09-15, after slipping into depression twice) and Lokum
  Tizotmonom (Doctor, 186-10-20) drowned; both bodies lie on the well
  cistern's access stair at 17,31,163/164, under hatch 13154 in the tavern
  well room (17,31,166), which was NOT forbidden (the tap stair's hatch is
  locked by plan_cistern, the well room's never was). The cistern (18..30,
  30..32, 163..165) is full (7/7), fed by the surface aqueduct, and the
  tavern mist generator's pumps draw from it, so its level moves. A 200-tick
  x10 watcher saw the hatch stay closed with no live unit on the stair; the
  route in is unproven (low level + thirsty/depressed dwarf is the guess).
  Fix (plan_cistern.cpp monitor_cistern): once the cistern is channeled,
  forbid every finished, closed hatch in the cistern and its well room when
  no live unit is in the cistern or the stair column; logs "cistern: locked
  the hatch over the cistern stair". Live: hatch 13154 forbidden at ~10:45
  (nobody below). Probe after the swap (window after 14:57): that log line
  in a fort whose hatch is open, hatch 13154 still forbidden, 0 new DROWN
  deaths at a cistern. Also seen: mist steady state puts up to 4 water on
  the well room floor (z166 sum ~57, max 4) and 7 at the pump tiles at z167
  ("Eat: Dangerous terrain" 57 per ~12000 gamelog lines): not a drowning
  depth, watch it.

- **Process plants orders only took plant 0 (run 21, C++ SWAPPED run 24
  09:05; live: both ProcessPlants orders -1/-1 after the swap).** Top gamelog cancels after line
  17384381 (~10000 lines): "Weave thread into cloth: Needs 1 unused
  collected plant thread" 294 and "Process plants: Needs unrotten
  processable plant" 132, with 0 plant thread and 272 pig-tail stacks in
  barrels/pots (all suitable and reachable per isSuitableItem/Material).
  Cause: manager_order_template's ctor sets mat_type -1 but mat_index 0, and
  the cloth path (stocks_queue.cpp, `proc`) and the mood path build fresh
  templates, so their ProcessPlants orders asked for material index 0 =
  SINGLE-GRAIN_WHEAT; all 4 farmer's workshops held 5 stuck jobs each, so
  the good -1/-1 order 2318 (27 left since 177-02) never got a slot. Fix
  (stocks_manager.cpp): add_manager_order turns (-1, 0) into (-1, -1), and
  count_manager_orders migrates old (-1, 0) orders of the same job type.
  Live (baseline gamelog 17394862): orders 2170/2809/2859 + 4 jobs set to
  -1 -> within ~5 min plant thread 0 -> 7, weave order 2397 3 -> 2 left, 0
  "processable plant" cancels. The OLD plugin re-places a (-1, 0) order
  each pass (2859, then 2865, left as is to absorb merges): the swap's
  migration should fix it. Probe after the swap (window after 00:27
  2026-12-05): no ProcessPlants order with mat_index 0, `grep -c
  "processable plant"` and "collected plant thread" cancels ~0 per 5000
  lines, plant thread / plant cloth rising.

- **Dye cloth orders asked for amber dye (run 20, C++ built NOT swapped,
  live order fixed by hand).** Top gamelog cancel at Chantedink: "Dye cloth:
  Needs 1 unused dyeable color amber cloth" 380 per ~20000 lines, with 16
  whole undyed cloths and 314 bags of dimple/redroot dye on hand (0 of 28
  cloths ever dyed). Cause: df-ai's manager_order_template leaves
  art_specifier_id1/2 at 0; for DyeCloth those are the pre-dye and source
  color, and color 0 is AMBER (job_item dye_color 0). DF's/tailor's default
  is -1. Fix (stocks_manager.cpp create_manager_order): ids -1 when the
  template has no art specifier. Live: order 2415 set to -1/-1 and reset to
  checking at gamelog line 17384549. Probe: `grep -c "color amber cloth"`
  after that line ~0 (2 more from the 2 old jobs at 17384572-3), and cloths
  with a dye (thread improvement dye.mat_type ~= -1) rising from 0. Swap at
  the next window (after 00:27 2026-12-05). Run 20 live result: order
  validated+active, new jobs carry dye_color -1, 0 amber cancels after
  17384573, first cloth dyed (0 -> 1 of 30, order 4 -> 2 left) within ~10
  min; one "Needs 1 unused dyeable cloth" cancel (no colour) at 17385215.
  Move to Done once the swapped plugin places a NEW dye order that works.
  Run 21: the old plugin placed amber order 2737 (45 amber cancels from
  gamelog 17390866); set to -1/-1 by hand again.
  Run 24: SWAPPED 09:05 (md5 1944afc1), but 310 amber cancels in ~24000
  gamelog lines before it, and after it the fixed plugin MERGED new
  requests into the old amber order 3470 ("merged into order #3470", 3x in
  185-186): template_equals ignores art ids, so the create fix never shows.
  Built (NOT swapped; window after ~15:05): count_manager_orders migrates
  OneTime orders of the same job with art type None and ids 0/0 to -1/-1 +
  recheck. Live: 3470 fixed by hand (baseline gamelog 17516529). Probe:
  `grep -c "color amber cloth"` after 17516529 ~0; dyed cloths > 0.
  Run 25: 0 "color amber cloth" cancels in the ~11500 gamelog lines
  after 17516529 (310 per ~24000 before); dyed cloths 0 -> 39 of 129 (order
  4608, 19 left). Outcome CONFIRMED; only the migration code (for old amber
  orders in other forts) still waits for the swap, then move to Done.
  Run 29: SWAPPED (md5 59ef08ba); 2 DyeCloth orders, 0 with art ids 0/0.
  Move to Done (left here one run for the record).

- **Leftover raw glass orders with no sand (run 19, part 1 SWAPPED
  18:27, part 2 built NOT swapped). Run 20: live reset VERIFIED - last
  "raw green glass" cancel at gamelog line 17376747, 0 in the ~6800 lines
  after the baseline 17377597; part 2 still waits for the swap.** Erush's glassmaker mood (cheated
  176-12-10) left MakeRawGlass order 2054; with no sand in the fort DF
  posted its job and a dwarf cancelled it "Needs sand-bearing item" 10-40
  times per 2000 gamelog lines for months (Open 11a). Part 1
  (population_mood.cpp): raw glass is ordered only when sand exists, and
  `hold_rawglass_orders` gives any no-sand MakeRawGlass order an item
  condition (POWDER_MISC + flags1.sand_bearing, at least 1) - logged
  "[MOOD] held 1 raw glass order(s)" at 177-08-24, but the order stayed
  ACTIVE and jobs kept coming (31 cancels in ~1900 lines): DF checks
  conditions only while an order is "checking". Live: reset order 2054 to
  checking by hand (Lua, what `orders recheck` does) -> validated true,
  active false, 0 MakeRawGlass jobs over 8 checks (ticks 292198..302189).
  Part 2 (SWAPPED run 24, 09:05): the hold also resets active/validated. Probe: `grep -c "raw green glass"` in
  gamelog after line 17377597 stays ~0; at the next mood needing raw glass
  in a sandless fort, no order placed (cheat only).

- **Corpse dumping vs mood release, take 2 (run 16; SWAPPED run 19,
  2026-12-04 18:27).** (Tekkud's surgeon mood 177-03-12..17 on the OLD
  plugin showed the churn again: 25+ "[MOOD] released ... [bone]" passes.) Run 12's guard counted a job item as filled once ANY item was
  attached: Ablel's bone carver ("[bone] [body_part] x3", 174-02-13..16)
  got 1 bone, the guard switched off, and Stocks::update_corpses re-dumped
  7-8 skeletons twice a game day while the mood pass released them (10
  release passes, 1-8 items each, in 4 days). Fix: mood_wants_body_part
  uses the quantity-aware mood_open_job_items (stocks_update.cpp). Swap at
  the next window (after ~18:25 on 2026-12-04). Probe at the next bone
  mood with quantity > 1: no "stocks: dump CORPSE" lines between its
  "[MOOD] released" lines.

- **Planned-site clearing vs mood release (run 13, C++ built, NOT swapped).**
  clear_build_sites (population.cpp, daily) dumped a boulder lying on a
  planned building site that Endok's weaponsmith mood needed; the mood pass
  released it again: 10 daily pairs "[REFUSE] cleared planned building
  sites" -> "[MOOD] released ... BOULDER of rock" (171-11-28..12-12), thirst
  40062 before the mood pass carried tetrahedrite in by hand (the same mood
  also re-showed run 12's skeleton churn: ~2 dumps/day, old plugin). Fix:
  shared `mood_open_job_items` / `mood_wants_item` (population.h, built on
  the mood pass's own matcher); clear_build_sites skips such items and logs
  "[REFUSE] left N item(s) on planned building sites: a strange mood needs
  them". SWAPPED run 14 (2026-12-04 12:45, dll md5 a61dfa2c..., Planning
  complete stayed 8, clock running).
  Probe at the next mood: no "cleared planned building sites" followed by
  "[MOOD] released" for the same job item; the "left N" line if it fires.
  Run 15: Libash's mood (173-09-22..) logged no "cleared planned building
  sites" line at all, so the case did not come up; still waiting.

- **Old fort's holiday leaking into a new embark (was Open 0c, run 11).**
  After Chantedink's embark the room tour sat in holiday party mode on the
  depot because dfai-holiday's saved data said a holiday was on (Wetpage's
  Harvest Fest, 16 people; the new fort had 7). Likely mechanism (unproven,
  see RESEARCH.md 2026-12-04): DFHack keys site data by
  `plotinfo.site_id`, which DF only (re)assigns at the first save, so a new
  embark in the same DF session may read and write the LAST fort's store
  until then. Fix (Lua, live): dfai-holiday stamps a holiday with
  `plotinfo.main.fortress_site.id` and drops (and clears) one from another
  site, or an unstamped one whose dwarves are none of ours, without
  restoring its labors; the room tour asks `dfai-holiday.is_active()`
  instead of reading the store. It also prints "[holiday] site data id N is
  not this fort's site M" when the two ids differ. Live test (run 11):
  other-site stamp -> inactive and cleared; unstamped with foreign units ->
  inactive; this fort's stamp -> active; real data restored. Probes: (1) the
  calendar's Spring Break (1 Hematite, 28 days) starts, is stamped
  site 48, and the tour goes into party mode (run 12: Spring Break and
  Harvest Fest 170 both ran at Chantedink, store stamped site 48 =
  fortress_site 48, 43 dwarves came back; party camera not seen live); (2) at the next embark, the
  DFHack console/stdout for the "[holiday] site data id" line in the first
  minutes (proves or disproves the stale-id theory) and the tour's party
  mode staying off. Still open: other scripts' site data across an embark
  (tour, build, walls, guard, gate, ghost-watch, pit); if the stale id is
  confirmed, fix it once for all of them.

- **Slab engrave/cut starvation (run 9).** dfai-ghost-watch marked every
  EngraveSlab job do_now with 0 blank slabs: 404 of the last 3000 gamelog
  lines were "engrave memorial: Needs unengraved slab", 50 do-now engrave
  jobs vs 7 ConstructSlab jobs nobody worked (86 engrave orders). Fix:
  prioritise_slabs boosts only as many engrave jobs as free blank slabs,
  suspends (holds) the rest, and boosts ConstructSlab while any are held.
  Live: 64 held, 0 such cancels in the next 48 gamelog lines (~13000
  ticks), a ConstructSlab worked at once and 1 blank slab cut -> 1 engrave
  job released. Probe: `dfai-ghost-watch status` (held count falling, set
  slabs rising), gamelog tail `grep -c "unengraved slab"`. Done when held
  slabs get engraved and set and ghosts fall (Wetpage has 2 citizens left,
  so this may only show in the next fort).

## Done

- **81. CONFIRMED run 333.** The 120-04-23 ambush (7 goblins): alert
  raised 04-23:0285, "[MILITARY] civilian alert kept: 1 raider(s) still
  about" at 04-23:1035 once under 3 were left, the last free raider (Tode
  Lizardlie) killed 04-24:0825, alert lifted 04-26:0185 (two captured
  goblins stay caged); no "danger gone" line while a raider was free. Was:
  lifted at 118-03-23 with 2 spearmen still killing. Thob Luretowns died
  04-26:0445 of wounds from 04-23 (killer dead since 04-24), not a late
  lift. The 3 dead (Kosoth Farmer, Geshud Engineer, Thob) lay at
  43-51,39-40,168, in the pen ~22 tiles north of the gate, outside the
  army's home ring: same spot as Kogan (119-08); added to Q31.
- **81. (SWAPPED run 331, 18:31-18:36, laptop md5 f7917ff0, loaded the
  swap's autosave 2, no crashlog, Planning complete count 10 unchanged;
  item 80's fix rides along. Waits for the next raid with raiders left
  out past home.)**
  (original entry) The civilian alert was lifted while 2 goblin raiders were still
  killing dwarves at the farm house (run 329, system not doing its job; C++
  BUILT md5 f7917ff0 dll-keep/r329, which includes item 80's fix, NOT
  swapped: 6 h rule to ~18:31).** Sculpturebells 118-03-21:0770 an ambush
  of 4 raised the alert (3+ raiders = great danger). Once fewer than 3 were
  left, Population's danger test was false: the 2 goblin spearmen left were
  at the farm house 28 tiles out, where tag_enemies' stay-home branch only
  counts them as `invaders_far`, and invaders_far never fed civilian_alert's
  `danger` argument (the comment said it did). "danger gone: civilian alert
  lifted" at 03-23:0370, then Atis (03-23:0850) and Zulban (03-24:0421)
  died to them at 73,63,169 / 75,65,168; Mestthos had died at 03-23:0120.
  All 3 were squad members off duty in their trades (Potter, Gelder, Bone
  Carver) whom battle stations turned into Recruits on the spot outside
  (gamelog "has become a Recruit" right after "An ambush!"), so the
  civilian alert would not have covered them; the lift let every civilian
  back out to the same yard. Murder-ball orders at 03-24:0190 were
  cancelled "out past the fort" at 0590 (owner's stay-home rule, unchanged).
  Fix (population_military.cpp): the population scan counts every
  reachable, revealed marauder or active invader (`raiders_left`), and an
  alert that is up stays up while any is left (raise 3+, keep 1+), logging
  "[MILITARY] civilian alert kept: N raider(s) still about" once. Verify
  after the swap at the next raid: no "danger gone" line while a seen,
  reachable raider is on the map, and the kept line appears when the
  count drops under 3. The soldiers-caught-outside part went to Q31.


- **74. Siege order/cancel churn at the army's 20-tile keep line; soldiers
  chased to the map edge (run 322, system conflict; C++ BUILT md5 084bf2bc
  /c/dfbuild/dll-keep/r322 = the installed 7f807650 + this, NOT swapped:
  6-hour rule until ~12:21 and 12 marauders on the map).** Sculpturebells
  114-08-28: "60 soldiers against 44 invaders: the army stays home"; 44
  own dead 114-09-01..10 (40 to goblins), 27 of them soldiers lying 18-22
  tiles north of the gate (42,62,168) at z167-168, 7 more at the north map
  edge (y 0-2, 60 tiles out), several Recruits. df-ai.log: 895 "Ordering
  squad X to kill Y: marauder (murder ball)" vs 480 "Cancelling ... out
  past the fort: the army stays home"; 163 of 498 squad/target pairs
  flipped 2-11 times. Cause: in the kill pass the stay-home cancel skipped
  any target with a soldier within 3 tiles (soldier_engaged), and that same
  test then let the murder ball order it to EVERY squad, anywhere: a goblin
  past the 20-tile keep line was cancelled, re-ordered the moment a soldier
  reached it, and a chasing soldier dragged all squads after a fleeing
  goblin to the map edge. Fix (military.cpp `engaged_on_leash`): a soldier
  in contact is only a KEEP test (target already on a kill list) and only
  within 30 tiles / 6 levels of the gate; new orders need the 15-tile home
  box. Verify after the swap, at the next siege: Ordering vs "out past the
  fort" cancels per squad/target pair (flips 2+ near 0), no soldier deaths
  beyond ~30 tiles of the gate. Probe: scratch r322flip.py on a findstr
  slice of the siege days, r322d.lua (deaths by spot vs entrance).
  Run 324: it happened AGAIN in a goblin raid on the old plugin (115-08-09
  alert .. 08-25 lifted; 6 goblins, 7 trolls, 20 elk birds killed): 156
  murder-ball orders vs 67 "army stays home" cancels, 25 of 121
  squad/target pairs with 3+ state changes; 7 own dead, ALL outside: 3
  Recruits 33-53 tiles from the gate (58,95 / 91,61 / 95,14) after the
  murder-ball orders, 4 civilians 22-30 tiles out (outdoor pen 53,40 and
  69,32) 260-950 ticks after the alert (the raid was seen at the map edge
  only ~170 ticks before the alert; no system fault found for those).
  That raid is this item's "before"; still waiting for the swap.
  Run 325: a third raid on the old plugin, 116-05-05..08 (alert 05-05,
  lifted 05-08): 126 murder-ball orders vs 72 "out past the fort" cancels in
  df-ai.log 116-04..05; 2 soldiers struck down outside by goblins, 28 and 46
  tiles north of the gate (42,34,167 and 39,16,166). Swap window opens
  ~12:21 (last_swap + 6 h); 1 goblin marauder still alive on the map.
  Side note (watch, no item): before the raid, fresh recruits walked to
  the north map edge (45,2 / 41,12) to fetch uniform pieces of the 114-09
  dead that the stand-down had unforbidden; one met the raid there. Now
  only 1 assigned piece lies outside (7,12, 50 tiles out), so no fix yet.
  Run 326: SWAPPED 12:31-12:35 (dll 084bf2bc on the laptop = dll-keep/r322,
  no C++ change since 48a6d3d; loaded the swap's autosave 1, no new
  crashlog, clock running, no re-plan). The lone marauder (goblin spearman
  3396, sealed in walk group 107 at z153 since ~115, 0 kill orders, no
  citizen can reach it; Q26 precedent) did not hold it; it was gone from
  the active list after the reload. Now waits for the next raid: Ordering
  vs "out past the fort" flips per squad/target pair.
  Run 327: CONFIRMED in the first raid after the swap (3 goblin
  hammermen + a troll, 117-06-02..16): every squad/goblin pair was
  ordered exactly ONCE (8 squads x Stozu, 8 x Nako, 18 murder-ball lines
  in all) and 0 "out past the fort" cancels (was 126-895 orders vs
  67-480 cancels per raid). 4 own dead (Meng, Vabok, Urist, Dobar), all
  13-26 tiles from the gate, none past the 30-tile leash.


- **72. dfai-cavern-seal kept one unreachable bat on every squad's kill
  list, so the first cavern was never cleared (run 321, system conflict;
  Lua DEPLOYED md5 46f3d3c1).** Sculpturebells 114-03..04: df-ai.log
  "[MILITARY] crossbow squad 150/153/156 lets go of Bugbat at 67,3,111:
  out of range" 30 times in 36 game days, with no "Ordering" line for it:
  the writer was dfai-cavern-seal's first-cavern "clearing" phase, which
  every game day erased and re-made a 'Clear the caverns' kill list of
  every creature seen in the cavern on ALL 12 squads; df-ai stripped the
  bat (a flier, walk group 0) and the extra squads, and the bat kept the
  quiet-day count at 0 (status "clearing the first cavern: 1 creatures out
  there, 0 of 3 quiet days"), so dfai-cavern-ore never started. Fix: only
  creatures in the fort's walk group are foes (others listed as "out of
  reach (ignored)"), the list goes to ONE squad (most armed+armored members
  at home) and is left alone while unchanged, quiet days count once per game
  day. Live: status went to "0 creatures out there, 1 more out of reach
  (ignored)"; the phase reached "mining" right after the redeploy (2 of the
  3 quiet counts came from the same game day: my `now` before the per-day
  fix) and dfai-cavern-ore is watching (0 marked, Holeevil nearby rule).
  Verify: no more Bugbat let-go lines after the deploy (~114-05-04; 0 by
  05-11, the last at 04-25, normally every 3-8 days); no 'Clear the
  caverns' order on more than one squad (0 on any at 114-145998).
  Run 322 (114-349k): CONFIRMED: no "lets go of Bugbat" line since
  114-04-25 (~6 game months), no "Clear the caverns" order; status "first
  cavern open and mined, 1 more out of reach (ignored)".

- **70. Low wells hung right over an open cavern let dwarves fall into a
  beast's lake (run 319, harm from run 318's own change; Lua DEPLOYED md5
  see runs.md).** Sculpturebells 112: run 318's low wells (65,17,126-129)
  stood one level over the open cavern air (123-125) above the lake (122)
  where forgotten beast Holeevil (CAN_SWIM, not a flier, walk group never
  the fort's) hunts. Well users cancelled "Fill pond: Interrupted by a
  forgotten beast" (3 at once), a weaver fell through ("The forgotten beast
  jumps out of the weaver's flight path!"), and 2 dwarves were struck down
  by Holeevil (112-111623 at 66,18,122, 112-155325 at 83,25,122), bodies
  with a recruit's in the lake under the wells. Wiki Well: "a well is
  essentially a hole in the floor, so dwarves can fall through it ...
  fighting near a well may not be [safe]". Fix dfai-wellshaft: when any
  neighbour of the shaft column under its last rock level is open, low
  wells start GUARD=3 levels up (over a closed 1x1 rock shaft) and older
  wells below that line come down once one guarded well stands (their
  ropes go to the new ones). Live 112-340k..360k: 126/127/128 taken down,
  wells at 129/130 built, 131 ordered within ~20k ticks. Verify: 4 wells
  129-132, no more "Interrupted by a forgotten beast" on Fill pond/Drink at
  the wells, no own deaths in the lake under them, thirsty stays low.
  Run 320 (113-199k, ~0.57 game year later): wells 129/130/131/132 stand
  (status "4 low wells ... 7-10 over the water"), the last "Fill pond:
  Interrupted by a forgotten beast" (12 in the last 30 MB of gamelog) is at
  line 404287, before the 112-389860 death line (412977); none in the
  ~8000 lines (~half a game year) since. Other "Interrupted by a forgotten
  beast" cancels (114 in all) include beast Heartnightmares' raid into the
  fort at z158 (killed Nomal 113-99780; the beast is dead now). No own
  death in the lake since 112-155325, thirsty 2 of 78, drinks 712. One
  more check next run, then Done.
  Run 321 (114-106k): CONFIRMED, move to Done at the next tidy: wellshaft
  status "4 low wells ... levels 129,130,131,132", every own death since
  (6, 113-99780..333610) was at z158 to beasts inside the fort, none in the
  lake; thirsty 1 of 95, drinks 1529.

- **64. A daily squad swap: merge_small_squads strips a squad it can't
  disband, the draft refills it (run 320, system conflict; C++ BUILT md5
  88e0cdfe, /c/dfbuild/dll-keep/r320 = r317 + this, NOT swapped: forgotten
  beasts on the map, RALPH Q29).** Sculpturebells 113-07: df-ai.log tail
  (20000 lines) "Recruiting new squad member" Kel "Oartheater" 84 and
  Bomrek "Pulleyhair" 84 (alternate days), "Failed to recruit ... no free
  position in" 357+337+5x121, "Selecting squad:" 1584. Live watcher (every
  5 ticks, 113-203669..206839): once a game day one leaves squad 147 slot 1
  and the other enters slot 1 within 5-21 ticks; no Dismissed/disbanded
  line. Cause: 10 of 12 squads (147, 148, 150-158) are led by militia
  captains with NO unit on the map (hf 4143/4217/4204/4076..., the Q7
  commuters); merge_small_squads (2 members <= 3, leader post number -1)
  removed every removable member, then `members(sq) != 0` kept the squad
  silently, and the draft put the next civilian back in. The "Failed"
  spam: find_good_squad chose captain-of-the-guard squad 143 (9 soldiers,
  only place 0 empty; Udib reads 143/0 but the slot's occupant is -1)
  though Run fills places 1.. only. Fix (population_military.cpp): merge
  skips a squad with any occupant lacking an active unit; find_good_squad
  needs a free place >= 1. Gamelog side effect seen with it: each swap is
  followed by a burst of "X has become a Speardwarf / Stoneworker" for all
  of squads 143 and 148 (~75 pairs each in 30000 lines); see if that stops
  too. Verify after the swap: 0 recruit lines naming the same dwarf twice,
  "Failed to recruit" ~0, Kel/Bomrek squad ids steady over 3 game days.
  Run 321: CONFIRMED (live since the main session's 06:22 swap, md5
  7f807650): in the 36 game days after the load (114-03-03..04-09) 7
  recruit lines, each a different dwarf, 0 "Failed to recruit" (was ~1500
  in the 20000 lines before), Bomrek stays in squad 147 slot 1, Kel not
  re-recruited.

- **68. Cloth farm plots lie fallow for years where no thread crop has
  seeds (run 317, system not doing its job; C++ BUILT md5 aca9d8cb,
  dll-keep/r317, NOT swapped: window opens 03:34, and a forgotten beast
  was on the map).** Sculpturebells 111-148k (temperate shrubland, 113
  citizens): of the 5 built FARM_PLOTs, 3 are df-ai cloth plots (4804,
  4805, 4813 on the surface, 39 of 57 farm tiles, plant_id -1 in all four
  seasons since 109-10: "[FARM] farm plot N left fallow for season S: no
  free seeds of any crop it may grow"). The biome's thread crops are hemp
  and rope reed, 0 seeds of either; dye is stocked (30/10), so no dye
  crop either. Meanwhile 59 free potato, 52 bilberry, 38 prickleberry
  seeds (all brewable), and the fort ran dry every winter: drinks 351 ->
  15 over 110-296k..111-22k (history.json), 7 more citizens died of thirst
  111-02-11..03-04 (Solon, Dastot, Rovod, Asob, Såkzul, Thob, Inod), with
  no holiday on (Harvest Fest 110 was put off, Spring Break 111 came
  after). Half the 44 planned plots (22) are cloth, so irrigation (now
  running, item 67) would add more idle tiles. Fix (stocks_farm.cpp
  farmplot): a cloth plot with no free or held seed of a thread crop (or
  of a dye crop while dye is wanted) for that season picks from the food
  list (non-first rules: overstock check applies), logged once per plot
  and season "[FARM] cloth farm plot N grows food in season S"; it
  returns to cloth once a thread seed exists. Probe after the swap:
  plant_id of 4804/4805/4813 for the current season >= 0, PlantSeeds jobs
  on them, the log line; then the winter drink low in history.json vs 15
  last winter.
  Run 321: CONFIRMED (same swap): "[FARM] cloth farm plot 4804/4805 grows
  food in season N" lines at 114-03-04; spring plant_id 4804=84, 4805=35,
  4813=54 (all -1 before), 31 PlantSeeds jobs. Left to watch: next winter's
  drink low in history.json vs 15.

- **Alert lifted / army stood down / soldiers dismissed while forgotten
  beasts were still killing (run 312, was Open 65, system conflict).**
  Furynet fell 105-11..106-02 to three forgotten beasts in a row (RIP lines naming Oggez
  64, Tob 17, Uzod 31; 162 RIP lines in all). Twice the danger check lost the
  beast while tag_enemies kept ordering squads onto it: 105-11-25:0160
  "danger gone: civilian alert lifted" + 5 "stand down" + 5x4 "army of N
  is over its N best fighters" (65 -> 45 soldiers) while Oggez killed 9
  more on 11-26/27 and kill orders went out at 11-26:0736 and 11-27:0140;
  again 12-09..12-15 with Tob alive (badly wounded only 12-20). Cause (by
  elimination, both tests see the same unit flags): Population::update's
  great_danger reach test used canWalkBetween from the LOWEST-ID citizen,
  tag_enemies uses fort_walk_group (most citizens' group). Fix C++: the
  danger check uses fort_walk_group (anchor citizen only when it is 0).
  BUILT md5 d1d30ba0 (C:/dfbuild/dll-keep/r312 = runs 310+311+312), SWAPPED
  run 314 21:34 (laptop md5 match, loaded the swap's autosave 1, no new
  crashlog, Planning complete count 10 unchanged). Replica on Sculpturebells: old and new agree
  (0 reachable dangers; 3 underworld great dangers unreachable both ways),
  so no false alert from the change. Verify: at the next great beast or
  siege, no "danger gone"/"stand down"/"best fighters" line while
  "Ordering squad ... to kill" lines for it continue.
  Run 321: CONFIRMED at forgotten beast Ibruk Gnarledmine (in the fort,
  z158): alert + battle stations 113-10-13:0300, held through 5 own deaths,
  beast killed 113-11-02:0845, "danger gone ... lifted" and "stand down"
  only at 113-11-04:0250; no "best fighters" line in between.

- **69. A deep well can't water a fort: one bucket 42 levels down (run
  318, system not doing its job; Lua DEPLOYED).** Sculpturebells 112-08k:
  47 of 103 citizens thirsty, 14 own thirst deaths in summer 111 (41 own
  deaths this year), 31 drinks; the only well (6053, 65,17,164, water 6/7 at
  122) cycles its bucket 164 -> 122 -> 164 in ~2900 ticks (bucket_z sampled
  every 20 ticks), i.e. ~0.4 draws a game day for Drink + FillPond +
  GiveWater; gamelog tail: 725 Give water / 535 Fill pond / 709 Clean
  patient "No water source". Thirsty dwarves kept hauling (only 2 Drink
  jobs at the well). Lake shore is NOT in the fort walk group (0 tiles), so
  no Water Source zone is possible. Fix dfai-wellshaft: a finished shaft
  more than DEEP=10 levels over the water reopens its stair (seal wall
  removed, stair head re-carved) and stacks LOW_WELLS=4 wells in the shaft
  column at zlo..wz+8 (here 126-129, 4-7 levels over the water); new deep
  shafts skip the seal. Live: wall down, stair head 66,17,164 StoneStairD,
  66,17,126 in fort group 478, low well 1 ordered 112-42k. Live result:
  all 4 low wells (126-129) built 112-44k..~88k (each in ~1500-2000
  ticks), the top well taken down, floor ordered over its hole; thirsty
  citizens 47 (112-08k) -> 36 (46k) -> 10 (79k) -> 4-7 (83k-92k); bucket
  jobs (FillPond/GiveWater) 1-4 -> 6-10 at once; drinks 31 -> 150. Still
  21 own THIRST deaths in 112 up to 72k (the last at 72395, dwarves already
  dry when the wells came). Verify over a season: no new THIRST death after
  112-73k, thirsty stays low, the top floor built. Holeevil (forgotten
  beast) at 49,72,121 can't walk to 66,17,126 (checked).
  Verify: 4 low
  wells finished, Drink jobs at 66,17,126-129, thirsty count well under 47
  and no new THIRST deaths over a game season; FillPond cancels down.
  Run 319 (112-302k): CONFIRMED. No own THIRST death after 112-72395
  (0 in ~230k ticks, over two seasons), thirsty 5 of 85, drinks 444. The
  wells sat too close to the cavern, though: see 70 (two beast deaths).

- **Squads made and disbanded every game day (run 309, system conflict:
  the draft vs merge_small_squads; C++ SWAPPED 15:22, md5 f01c2545).**
  Furynet 100-104: 115 "Creating new squad", 111 "had only N soldier(s):
  disbanded ... (12 places free)", in bursts (102-02 28/28, 103-09 28/27),
  each pair one game day apart, the same captains made and unmade, and
  every disband/create re-shuffled every squad's training rotation. Cause:
  merge counted DF's 10 places per squad as room, the draft fills only up
  to its own cap (6 below 24 soldiers, 8 below 32), so the freed soldiers
  found no squad "with room" and a new squad was made. Fix: one shared
  `draft_squad_size()`; merge counts room up to that cap. Live 104-122k:
  squads of 7/6/6/4 (23 soldiers, cap 6), no squad <= 3 now, so nothing to
  see yet. Verify: in the Furynet slice of df-ai.log after line
  3956726, no "disbanded" followed by "Creating new squad" within 2 game
  days (r309ai2.sh's counts per month), and squads <= 3 kept while the
  others are at the cap.
  Run 310: VERIFIED. From the swap (log line 3956726, 104-04-13) to
  105-04 (about a game year, pop 73 -> 104): 0 "disbanded", 5 "Creating
  new squad" (growth into full militia at 100+, all squads 10/10 and one
  at 7), and every drafted name recruited once (was 58 times for one
  clothier). No squad <= 3 formed in that window, so the merge branch
  itself was not exercised.

- **Outdoor refuse order on only while safe (run 307, owner Q28 answer
  "a"; Lua DEPLOYED in dfai-refuse-yard).** Run 309: the OFF switch worked
  at the first real threat: brush titan 104-04-11..13 (civilian alert
  04-11:0100 -> lifted 04-13:0700; killed a goat and Ustuth, a soldier
  drafted 104-02-16; the titan was slain by Kumil); status went on -> off -> on (3 switches, back on
  at 104-116044 = right after the lift). The off reason is not kept (only
  the last state); 0 haulers died outside. One more quiet check, then Done. New `order_tick` every 100
  ticks owns `standing_orders_gather_refuse_outside`: ON when `danger()`
  is nil (civ_alert_idx <= 0; no visible, uncaged active_invader/marauder
  anywhere; no visible great danger on an outside tile; yardwatch
  threats() empty), OFF otherwise; state `order`/`order_at`/
  `order_changes` in site data, `status` prints it. Furynet 102-140344:
  switched on (2 hidden underworld demons correctly ignored). Probe r307j:
  loose refuse outside 13 (12 dump-marked) at 142.7k -> 4 at 147.8k -> 1
  (0 dump-marked) at 153.1k; the 12 went to dump zone 317 (2,52,168),
  which appeared since run 306. Verify: at the next real invader, beast or
  agitated animal over the yard, status shows "off (<why>)" and it comes
  back on after; no hauler deaths outside while it is on.
  Run 310: quiet check passed: still on since 104-116044 (3 switches,
  none since the titan), 0 own deaths since the swap. Done.

- **A human caravan left with no trade: bought goods lying on the depot
  counted as our trade goods (run 300, system not doing its job: the
  marker's "already there" count and the barter's offer list used
  different filters; owner's trade-every-caravan rule; C++ BUILT md5
  13190ec8 (C:/dfbuild/dll-keep/r300 = r298 + this), NOT SWAPPED: 6 h rule,
  window after 09:06).** Chantedink 283-04-11 Wuspindur (HUMAN, import
  14896): "Checked 27638 possible trade items (1977 willing), marked 0 ...
  301 worth 83969 already there", then 04-19 "We have 0 dorfbux ... of items
  we're willing to trade", every request "Cannot afford", "Nothing we want
  and can afford"; the caravan left (state 3 at 283-175k). r300d/e: 298 of
  our items on the depot (TEMP, not trader), ids 1299024..1849924 = goods
  BOUGHT over years and never hauled off (44 bars, 43 chests, 38 weapons, 22
  instruments, 19 tools, 16 ammo...; 3 store jobs on them), none of a kind
  willing_to_trade_item sells, but mark_goods_for_trade counted every TEMP
  non-trader item, so budget (4x import = 59584) and the 300-item cap read
  as full. Fix (trade_manager.cpp offered_depot_good): one test for both
  lists (TEMP, usable, non-empty bin, no unit, not refused, willing).
  Replica r300f on today's depot: old have 298 / 80696 -> new 0 / 0. Probe
  after the swap, next caravan: the "Checked ... marked N" line with N > 0
  and "already there" counting only sellable goods, "We have N dorfbux"
  > 0, a trade (and the run-290 extras item rides on it: this caravan was
  the heavy-paying kind it waits for).
  Run 303: a FOURTH caravan lost the same way on the old dll (284-04-15
  Wuspindur humans: "We have 0 dorfbux", "Nothing we want"). LIVE since
  07:58: the owner session swapped a build of f355c0b (md5 c538ced9,
  pdb holds offered_depot_good and target_kept_home), so this and the
  run-290 extras item now wait only for the next caravan.
  Run 304: VERIFIED. 284-07-15 our own civ's caravan (import 7686):
  "marked 77 worth 30940 for the depot, 0 worth 0 already there" (was
  "marked 0 ... 286-301 already there" for the last four caravans), then
  07-25 "We have 30690 dorfbux" (was 0) and "Traded 1 stacks worth 2826
  dorfbux for 10 stacks worth 1275".

- **Big trades got no extras: payment picked most-valuable-first was all
  heavy food barrels, filling the traders' carry allowance (run 290,
  system not doing its job: owner's generous-trade rule; C++ BUILT md5
  dfea46e2 (C:/dfbuild/dll-keep/r290), NOT SWAPPED: 6 h rule, window
  after 19:33).** Chantedink 280-04-18 (Wuspindur caravan, df-ai.log):
  "We have 23532 dorfbux" vs request 4902 (>= 4x, so the target was 3x =
  14706), yet "Offered ... 5931" (1.21x) and no "Adding extra items"
  line; the 33 stacks paid were 20 Prepared Food pots + 4 food barrels +
  9 bone crafts. r290w: a food barrel/pot weighs 6000-8000 (value
  110-320), an amulet 50 (10), a cut gem 20 (40), a book 100, a bar 600;
  the carry cap is request weight x1.5 + 200, so the food alone was many
  times the cap and every extra was skipped. Run 288's 279-07 trade
  (~1.03x, no extras) is the same shape. The small 280-01-22 trade did
  get extras (551 for 253). Fix (trade_manager.cpp): the paying part is
  picked in the same light-first gift_score order as the extras; new log
  "[trade] No extra items fit the traders' packs (our side weighs N of
  the M they can take ...)" when none fit. Probe after the swap, next
  caravan: Offered/Requested by getValue near the 2-3x target, an
  "Adding N extra items" line (or the new line with the weights), the
  trade still completes.
  Run 293: SWAPPED 19:44-19:48 (laptop dll md5 dfea46e2 = dll-keep/r290,
  Planning complete still 8, no new crashlog, clock running, ~3000 ticks
  lost to the swap save). The 281-01-15 elven trade (old dll) did get
  extras (207 items, 7274 offered for 3190): elves carry light goods, so
  only heavy-paying caravans (dwarves/humans) show the fix. Waits for the next caravan.
  Run 300: the 283-04 human caravan (the right kind) got NO trade at all
  (run 300 item: bought goods on the depot filled the marker's count), so
  this still waits, now on the r300 swap too.
  Run 301: a THIRD caravan lost the same way (283-07-10 elves Ineth Iseth,
  import 10449: "marked 0 ... 298 worth 80673 already there", then "We have
  0 dorfbux"); 282-07-11 was the same too (322 already there). Swap r300 at
  the 09:06 window.
  Run 304: VERIFIED on the first heavy-paying caravan since the swap (our
  own dwarven civ, 284-07-25): "Adding 1 extra items to our side of the
  trade", Requested 1275 / Offered 2826 by trader value (2.2x, was 1.21x
  and no extras at 280-04), trade completed.

- **Miners never fetched picks: tool labors set from code without the
  game's equipment re-check flag (run 302, system not doing its job; was
  Open 60).** Chantedink 284-27.8k (r302a..g, after Harvest Fest): 24
  miners with MINE on (dfai-toollabor + Miners detail), 0 holding a pick,
  36 loose unforbidden picks all on plotinfo equipment.items_unassigned,
  equipment.work_weapons held no pick (only a hunter's bow+quiver), 0
  PickupEquipment jobs, 30 Dig jobs 0 worked. Cause: DF only (re)equips a
  civilian tool when `unit.uniform.pickup_flags.update` is set (DF's labor
  screen, DFHack manipulator and autolabor all set it); dfai-toollabor
  wrote `status.labors` only, and the holiday's labor hand-back the same.
  Fix Lua dfai-toollabor: set the flag for every unit whose tool labor
  changed or who has MINE/CUTWOOD without the tool. DEPLOYED md5
  26d24196. Live (r302h, ~50 s apart): picks held 0 -> 7 -> 10,
  PickupEquipment 5, Dig jobs worked 0 -> 6 -> 7. Still to see: the
  memorial hall build-101 (0 of 45 at run 301) gets dug, plain stone comes
  in and the two ghosts (Nomal, Stakud) get slabs; and that miners keep
  their picks after the next holiday (Spring Break, 284-~01-01).
  Run 303 (284-164k, after Spring Break 284): VERIFIED. Miners with a
  pick 24 of 24 (0 of 24 at run 302); the memorial hall build-101 that
  sat at 0 of 45 is dug and holds 8 set slabs, and the next one
  (build-102, 3..11,59..63 z168) is dug too; 101 plain-stone slabs set
  in buildings among the newest 40000 items. Ghosts: Nomal's slab is
  engraved and waits to be set, Stakud's is on order (249 dead still
  without a slab after the 281 siege: stone throughput, not a stall).


- **The Herald's war office counted the pit's prisoners as invaders on the
  map (run 301, FIX_PLAN 59, Lua dfai-overlay-state DEPLOYED md5 61042c23).**
  Of the scripts that test hostiles near the fort, dfai-room-tour (captive():
  indoor tile outside the fort walk group), dfai-yardwatch (40 tiles of the
  entrance and z >= entrance-6; deep threats need the fort walk group) and
  dfai-fps (run 296 can_reach) already skip the execution pit's pen. The
  overlay state's military block counted every live uncaged isInvader unit:
  /state.json military.invaders 28 with 27 at the pit bottom z157 (alert 0,
  crawl count 0), so the war office article read "28 invaders are on the
  map" and its stance "hold". Now an invader on an indoor tile outside the
  fort's walk group counts as a captive (new field `captives`). VERIFIED
  live: military.invaders 28 -> 1 (the giant cave swallow at the map edge),
  captives 27.

- **Placed memorial slabs stand on tiles where another slab's stone lies
  (run 298, system conflict: df-ai's cemetery slab placer
  Stocks::update_slabs and dfai-ghost-watch's set_slabs both took any floor
  tile with no BUILDING, never looking for items; C++ BUILT md5 aa53b092
  C:/dfbuild/dll-keep/r298 = runs 294+295+297+298, SUPERSEDES r297, NOT
  SWAPPED (window after 02:47); Lua DEPLOYED dfai-ghost-watch).**
  Chantedink 282-09: two more dwarves scared to death by murderous ghosts
  (Ezum Trammellabor by Muthkat Pulleytooth 09-06, Ducim Diamondswamp by
  Likot Flaxwhip 09-10; 14 -> 12 citizens). The 281 siege toppled placed
  slabs; each fallen stone was re-set elsewhere (so it is in a job) but lay
  on its old tile, which the next pass gave to another slab: 49 slab sites
  suspended for good (DF's "Item blocking site" cancel, 592 in the 3 MB
  gamelog tail; suspendmanager does not keep them, nobody unsuspends),
  Uvash Ardesalath's ghost slab among them. Fix Lua: spots (hall and by the
  gate) must hold no loose item (`blocker_at`); a placed, unworked slab whose
  tile holds a foreign item is taken down (`unblock_slab_sites`, before
  set_slabs so a ghost's slab is set again in the same tick); while the old
  plugin is live only ghosts' slabs are taken down, because update_slabs put
  slabs straight back on the same tiles (37-39 a pass, seen twice). C++:
  update_slabs skips tiles with a loose item (`slab_tile_cluttered`).
  Live so far: suspended slab constructions 49 -> 0; the 3 ghosts' slabs
  re-set on clear tiles (Uvash 19,23,175, Likot 32,43,175; Muthkat's
  original 23,72,168 was clear and got a carrier during the run); 38
  non-ghost sites still blocked (waiting for the plugin). Verify after the
  swap: probe r298u (blocked sites -> ~0 within a few passes, ghost-watch
  status "took down N" then 0, no new slab building ids on downed tiles),
  ghosts walking 3 -> 0, no more "scared to death".
  Run 299: VERIFIED. Before the swap (Lua part only) the 3 ghosts were all
  put to rest (Muthkat 282-10-26, Likot 11-07, Uvash 12-02; ghosts walking
  3 -> 0, no "scared to death" since 09-10). SWAPPED r298 (md5 aa53b092)
  03:06; blocked unworked slab sites 17 -> 0 within ~7000 ticks
  (ghost-watch took down 18 in one pass), none re-placed on a blocked tile;
  dead without a set slab 767 (run 297) -> 344.

- **Ghosts' placed slabs wait in a queue of 537 equal slab jobs (run 297,
  system conflict: stocks_update.cpp marks EVERY ConstructBuilding do-now,
  so ghost-watch's priority means nothing; C++ BUILT md5 85fae489
  (C:/dfbuild/dll-keep/r297 = runs 294+295+297, supersedes r295; itself
  superseded by r298), NOT SWAPPED: 6 h rule, window after 02:47; Lua DEPLOYED dfai-ghost-watch md5
  9756cbfc).** Chantedink 282-04-03: Udil Fencedglided scared to death by
  the murderous ghost Ustuth Freshclasped (hf 4039), whose engraved slab
  was already placed (slab bld 27012, job 73 of 537, unworked). 767 dead
  without a slab set, 14 citizens, 7 of them setting slabs (~14 set per 25
  real min). Fix: C++ leaves Slab construction jobs out of the blanket
  do-now; ghost-watch `ghost_slabs_first` makes only ghosts' placed slabs
  do-now while any wait (unworked others cleared), all of them again when
  none wait, and stands down if the plugin re-marks them (old dll: seen
  live, 8 -> 515 of 515 do-now within ~75 s; status says "needs the
  run-297 plugin"). Ustuth's slab is still unset at 282-179k. Probe
  after the swap: `dfai-ghost-watch status` shows "N ghost slabs placed go
  first", r297k.lua do_now count = ghost slabs only, the ghosts' placed
  slabs built within a game day or two, ghosts walking 5 -> fewer.
  Run 299: VERIFIED with run 298's item: all 5 ghosts of run 297 laid to
  rest (0 walking at 283-58k), C++ part swapped 03:06 (r298 carries it);
  ghost-watch status no longer reports df-ai re-marking slab jobs do-now.

- **Battle speed held on by pitted prisoners (run 296, system not doing
  its job; Lua, deployed and VERIFIED).** dfai-fps counted any hostile
  within 15 tiles / 3 z of a citizen as a fight; the 27 pitted goblins at
  the pit bottom (z157, walk group 193) matched peasants at 16,19,160
  (group 247, canWalkBetween false): 241 "Battle speed" announcements in
  the newest 3 MB of gamelog, fight=true with cap 20 at 282-29339. Fix:
  the proximity test requires the hostile to reach the citizen (same walk
  group, flier, or group 0). Deployed md5 aaa75e63 (match); 16 samples
  282-35269..42684: fight false, cap 100, 0 new announcements, while the
  old rule still matched 27 units. Note: actual FPS is 4-8 regardless, so
  the cap was not what slowed the game. Same unguarded pattern may sit in
  dfai-room-tour / dfai-yardwatch / dfai-overlay-state (not checked).

- **Yearly unforbid-all handed held battlefield gear back (run 284,
  system conflict found while verifying run 283; C++ BUILT md5
  dada8959 (rebuilt run 285 as 195e50eb), NOT SWAPPED: 6 h rule, swapped 07:27).** Stocks::update's
  once-a-year pass (stocks_update.cpp, `last_unforbidall_year`) clears
  `forbid` on every on-ground item except deep water / pit holds /
  constructions, so at each new year it also unforbade the uniform
  pieces hold_outside_gear keeps forbidden (258 held at Chantedink
  278-10), the same fetch-into-danger window run 283 closed in
  clear_build_sites. Fix: skip `outside_gear_held()` ids, log "stocks:
  yearly unforbid left N uniform piece(s) on the battlefield
  forbidden". Verify after the swap at 279-01-01: that line appears and
  no "[MILITARY] danger: N ... forbidden" burst follows within ~300
  ticks (unless danger has ended and the hold was released).
  Run 289: SWAPPED 13:33, after 280-01-01 (that new year ran on the old
  plugin: "left 704 item(s) in deep water", no held gear then). Check at
  281-01-01.
  Run 293: CLOSED (no regression; the skip path is unexercised). The
  281-01-01 pass ran on the new plugin: "left 704 item(s) in deep water
  forbidden", no battlefield line because nothing was held (no danger at
  the new year), and no "[MILITARY] danger ... forbidden" burst after it.
  The skip only matters when a new year falls inside a battle; reopen if
  a forbid burst follows a new-year unforbid then.

- **The garbage dump went dead after a chute drop: the shut hatch kept
  an unwalkable path index, so DF posted no dump job (run 291, from Open
  57, system not doing its job: dfai-pit; Lua DEPLOYED dfai-pit).**
  Chantedink 280-275k: "Construct building: Item blocking site" 199 of
  the newest ~4500 gamelog lines (512 in 39000), 9 of 56 ConstructBuilding
  sites had a loose item on them (r291b): 5 of them dump-marked foreign
  clothing (clear_build_sites dumps foreign gear), plus a bed, 2 rough
  gems on coffin sites. 2106 dump-marked items on the ground (1774 in the
  fort's walk group) and 0 DumpItem jobs in 4 samples; the dump zone is
  df-ai's 1x1 on the pit's chute hatch 16481 (17,17,169), whose tile read
  `walkable` 0 (other closed hatches 270) and `canWalkBetween` false;
  last drop 280 t210794 (1032 items, 20 trips cut short), nothing on the
  hatch since. Tests (r291v/y/k): unlock + trigger cycle -> still 0;
  unlocked 300 ticks -> still 0; `world.reindex_pathfinding = true`
  with the hatch LOCKED -> walkable within 20 ticks, then DumpItem jobs
  0 -> 73-78 (37-49 worked), 108 items on the hatch in ~5000 ticks, and
  blocked construction sites 9 -> 0 (construct jobs 56 -> 19: the
  bedroom furniture for the migrants got built). A side test (dump zone on
  the floor beside the hatch, r291dump, removed after ~3000 ticks) piled 39
  items on that floor instead of the hatch; they are dump-marked and
  should go to the hatch. Fix (dfai-pit.lua `refresh_walk`, every
  running pass and the 150-tick step after each drop): when the shut hatch
  reads walkable 0, ask DF for one path re-index (at most every 3000
  ticks); status shows "path index refreshed Nx". Probe next run(s):
  after the next drop, the status count rises and DumpItem jobs stay > 0
  while dump-marked items wait; the 39 items at 18,17,169 gone; "Item
  blocking site" per 1000 gamelog lines well below run 291's ~44.
  Old item 57 text, for the record: (run 288, system not doing its job?, cause not found).** Chantedink
    279: 520 of these in the last 4 MB of gamelog (52838 lines), 313 in the
    newest ~10000 lines, ~30 in the 1500 lines before Harvest Fest 279
    started; cancellers are anyone (mayor 34, bookkeeper 22, messengers,
    smiths), so likely furniture placement. Live at 279-298k: 28
    ConstructBuilding jobs, 24 stone coffins (catacomb wings, z164/165) and
    2 doors suspended "Managed by buildingplan" (waiting for stone), 1
    archery target unsuspended; only 2 coffin sites (40,64 / 41,64,164) have
    a loose item on them (rough smoky quartz, not forbidden). Report `pos`
    of the cancel is the WORKER's tile, not the site (r288r: useless for
    this). Watcher r288w (every 10 ticks: construct jobs that lose their
    worker in the tick a blocking report appears) saw 0 cancels in ~1200
    ticks: the game ran ~8 ticks/s, so it needs a game day or more. Next,
    after the holiday: run that watcher ~3000+ ticks, name the buildings and
    the blocking items (forbidden? held battlefield gear? a dump-marked
    corpse? in a stockpile?), then find which of our systems should clear
    them (df-ai clear_build_sites only covers df-ai's own planned sites;
    ghost-watch slabs, dfai-catacomb coffins and dfai-build sites may not).
  Run 292 (280-400k..281-18k): VERIFIED for dumps inside the fort. The
  refresh ran 5x; 5 more drops (292, 114, 7, 5, 2 items); the 39 items at
  18,17,169 are gone; at the new year 26 fresh dump marks inside the fort
  got DumpItem jobs and landed on the hatch within ~3000 ticks (sampler
  r292s), then the next drop. The 1473 dump-marked items still waiting
  were ALL on outside tiles: a different cause, Open 58. "Item blocking
  site" 112 in the newest 4000 gamelog lines (run 291: 199 in ~4500), 0
  construct sites with a loose item on them now.

- **Workshops never rebuilt: a shrub on the floor (run 286, system
  conflict: room::constructions_done vs Plan::try_furnish_construction;
  C++ BUILT md5 0fa8f514 with runs 284/285, NOT SWAPPED: 6 h rule, window
  after 13:27).** Chantedink 277-11 .. 279-03: "rebuild missing workshop
  (Carpenters) (level 1/2)" + "construct" every 1-2 game months (13 each
  in the last 30000 df-ai.log lines; also Mechanics 12/5, Craftsdwarfs
  5/11, Butchers 11, Tanners 9, Still 6). `ai report` tasks: 4
  construct_workshop tasks stuck on "want construction type Floor ...
  but have Shrub/ShrubDead (SHRUB) instead of FLOOR" (Carpenters 1 at
  34..36,26..28,174, Carpenters 2 ~30..32,26..28,174, Mechanics 1
  32..34,36..38,169, Craftsdwarfs 2 ~20..22,24..26,169). try_furnish
  calls any basic-Floor tile but a sapling done (builds nothing);
  constructions_done wanted shape FLOOR exactly. Every tile of the 4 rooms
  is FLOOR or SHRUB (r286g), DFHack checkFreeTiles true on the shrub tiles.
  Fix (room.cpp): constructions_done uses try_furnish's test. Probe after
  the swap: the 4 workshops exist at those boxes (r286w-style count of
  Carpenters 3 -> 5), the 4 tasks gone from `ai report`, no more "rebuild
  missing" for them. Side, not ours yet: SAPLINGS grow on the soil floors
  of stockpiles next to them (30..32,25,174, 37,26..27,174): future trees
  inside the fort; check whether anything removes saplings indoors.
  Run 289: SWAPPED 13:33. Within ~5 game days all 4 stuck workshops were
  placed (r289b: Carpenters 3 built + 2 unbuilt, Mechanics 1 + 1 unbuilt,
  Craftsdwarfs 3 + 1 unbuilt; before the swap 3/1/3 and none placed). No
  "rebuild missing" line since the load (last 280-01-15, old plugin).
  Next: the 4 finish building and stay (Carpenters 5).
  Run 290 (280-125k): VERIFIED. All 4 finished: Carpenters 5, Mechanics
  2, Craftsdwarfs 4, none unbuilt (r290b); no "rebuild missing workshop"
  line since the swap load (last 280-01-15, old plugin; 13 per 30000 lines
  before).

- **Murder ball / muster flip on a far invader (run 285, system conflict;
  C++ BUILT md5 195e50eb with run 284's fix, NOT SWAPPED: 6 h rule,
  window after 13:27).** Chantedink 278-10..12: one riderless elk bird
  (marauder, 89,44,120, ~50 levels under the gate, in the fort's walk
  group) got "Ordering squad X ... marauder (murder ball)" / "Cancelling
  ... invader still far off" 30 times per squad (235 cancels, df-ai.log
  278-10..12), with 7 battle stations / stand down pairs, each stand-down
  re-allowing ~15 held outside uniform pieces. Cause: the murder-ball
  take test (charge AND 40% mustered) has no matching keep test once the
  squads leave the gate, and an invader on the murder ball did not count
  toward battle_stations' danger (invaders_far only), so after 8 passes
  the squads stood down mid-chase, left the gate, and the next pass
  cancelled. Fix: invader_keep keeps a targeted invader while charge
  holds; the murder-ball branch counts pop.invaders_fought, which keeps
  all_hands true (civilian alert unchanged). Probe after the swap (from the
  second game day after the load): per squad, order/cancel lines for the
  same target (want 0 cancels while charge holds) and battle stations /
  stand down pairs per game month (want 0 while an invader is chased).
  Run 289: SWAPPED 13:33. The old churn had already stopped by itself
  (last murder-ball/far-off lines 279-04, nobody chased since), so this
  waits for the next invader the murder ball takes.
  Run 290: VERIFIED. Four chases since the swap (kobold thieves 280-02-06
  and 04-16/17, war jabberer 03-25): 0 "Cancelling" lines in the whole
  post-swap log (235 per squad-season before), one battle stations / stand
  down pair per raid, each stand-down 2 game days after the order, not
  mid-chase; the kobold was struck down 04-17.

- **Caravan haul storm: df-ai marked every tradeable item for the depot,
  so the fort hauled for the caravan's whole stay (run 278, system doing
  harm; C++ SWAPPED run 284 07:27, md5 49a0d1c3).** Chantedink 277-07-13 (probes r278c/v/x): "[trade] Checked
  21775 possible trade items, marked 971" for a caravan with
  `import_value` 7637 (capacity 1700); 926 of our items (81562 dorfbux
  top-level) already on the depot and ~709 still on the way at 277-07-21;
  three job snapshots 10 s apart: 68 of 114 adult citizens (56 soldiers,
  12-15 civilians) on BringItemToDepot, 1 of 61 workshop jobs worked; the
  broker waits on every BringItemToDepot job until time_remaining < 1000
  (2313 then). Last caravan (274-08): 326 marked, 65 stacks traded. Fix
  (trade_manager.cpp mark_goods_for_trade): mark by perceived value,
  most valuable first, until our goods on the depot + marked reach 4x the
  caravan's import_value (fallback 5000), max 300 items, skipping goods
  the civ refuses; the Checked line now prints willing / marked worth /
  already there / caravan worth. Owner's generosity rule untouched
  (perform_trade unchanged: 3x / 2x / 1.4x). Probe after the swap at the
  next caravan: the Checked line's marked count (expect <= 300, worth ~4x
  import), BringItemToDepot jobs per adult in a job tally a game day
  after arrival, the "Traded N stacks" line still present and the
  "Adding N extra items" line still there. Side (not fixed, owner rule
  says generous): the current caravan's 700 marked items keep hauling
  until it leaves; no hand clean-up (removing jobs could orphan goods).
  Run 288: VERIFIED. Two caravans since the swap (279-04-11 humans,
  279-07-11): "Checked 27907 possible trade items (1402 willing), marked
  0 worth 0 for the depot, 1453 worth 122738 already there (enough for a
  caravan worth 14436)" and "... marked 0 ..., 1335 worth 99550 already
  there (... 8148)" (was 971 / 1415 marked); 0 "Bringing item to trade
  depot" lines after 278-07-15 (1915 before), 0 BringItemToDepot jobs
  posted at 279-303k. Trades went through ("Traded 19 stacks worth 1526
  for 10 stacks worth 430", 279-04-13; "Traded 1 stacks worth 367 for 3
  stacks worth 358", 279-07-13). Side (not this fix): the second trade
  gave only ~1.03x the caravan's goods, below the owner's 1.4x floor, and
  no "Adding N extra items" line in the whole 8000-line tail (none
  before the swap either): check perform_trade at the next caravan.

- **Forbid churn: the refuse pass unforbade held battlefield gear every day,
  the military pass forbade it again (run 283, system conflict; C++ SWAPPED run 284 07:27, md5 49a0d1c3,
  owner Q26 (a); VERIFIED run 284).** Chantedink 278-02..07 (df-ai.log after the last
  Planning complete): daily "[REFUSE] cleared planned building sites: ...
  30 unforbidden for hauling" then ~200 ticks later "[MILITARY] danger: 30
  uniform piece(s) lying outside forbidden (257 held)", 81/83 times. Probe
  r283g: of the 257 held ids, 77 lie on unbuilt ghost-watch Slab sites by
  the gate (25968/25975/25979 hold 17/18/27), 56 unforbidden at that
  moment. Fix (population.cpp clear_build_sites): skip ids in the
  hold_outside_gear site-data set (new `outside_gear_held()`), log "[REFUSE]
  left N uniform piece(s) ... held forbidden" once per change. Verify after
  the swap: the daily "30 unforbidden" / "30 ... forbidden" pair stops
  (expect "danger: N" lines only for new pieces).
  Run 284: after the swap the refuse pass logged "0 unforbidden for
  hauling" + "left 34 uniform piece(s) ... held forbidden" (09-22) and
  "0 unforbidden" (09-27); no daily refuse/military pair 09-23..09-30
  (was daily 278-02..09-22). The 09-22:0670 "27 forbidden" line is the
  reload replaying the pre-save 0420 pass. 10-01 "15" and "8" forbidden
  lines follow 9 recruitments by ~250 ticks (DF re-assigning uniforms;
  not a daily pair, watch only).

- **Walk-group ids still cut to 16 bits in 7 places (run 281, latent
  system failure; SWAPPED run 284 in md5 49a0d1c3; closed at the swap:
  build loads, "stocks: keeping bars" line right after load).** Run 268 widened df-ai's
  walk-group copies to uint32_t for DFHack 53.17-r2+ (`block.walkable` is
  int32 in df.block.xml), but `grep -n uint16_t *.cpp *.h` still found:
  population_military.cpp fort_walk_group's static cache, plan.cpp:1625
  `fg`, and the fg parameter of Stocks::hold_bar_orders /
  mine_for_bar_orders / mine_for_fuel_orders / trim_melt_orders /
  trim_ore_reaction_orders (callers pass uint32_t fort_group()). Harmless
  while ids stay < 65536 (Chantedink max ~300). Fixed: all uint32_t.
  Verify after the swap: build loads, "stocks: held/released" and squad
  kill-order lines keep appearing as before (no behaviour change expected
  on today's maps); close at the swap.

- **Pitted prisoners counted as invaders: the army never "outnumbered"
  a raid, so the murder ball never fired (run 276, system conflict; C++
  SWAPPED 22:16, md5 a9ed9003, dll-keep/r276).** Run 275's raid
  (276-11-16..23, ~6 goblins, 3 own dead) showed order / "invader still
  far off" cancel flips (15 squads x 2 targets at 11-17:0735, again
  11-19/20) and NO "N soldiers against M invaders" stance line: the last
  one was 275-11-24 ("67 vs 53: holding the gate"). Probe r276i: the
  army_outnumbers replica counted 68 invaders with none live: 67 pitted
  marauders at the pit bottom (z157, walk group 228/232, logged "shut in a
  pocket" by military.cpp) were excluded only from kill orders, not from
  that count. So c_invaders never reached 0 (no new stance), and 93
  soldiers < 2 x 67 kept `charging` false for good: the 40%-mustered /
  dwarves-dying murder ball can't fire, raids fall back to the 25-tile /
  10-tile proximity boxes, and goblins skirting them flip. Fix:
  shut_in_pocket is now AI::shut_in_pocket (cached per unit + walk group
  600 ticks) and army_outnumbers skips pocket units. Live after swap:
  df-ai back, Planning complete 8, clock running, pocket lines logged by
  the new code (277-03-14). Probe at the next raid: a fresh "N soldiers
  against M invaders" line with M = the raiders only, "clearly
  outnumbered" when N >= 2M, and no "still far off" cancel on a target
  the murder ball ordered while dwarves are dying.
  VERIFIED run 280: the 277-09-16 siege logged "62 soldiers against 99
  invaders: holding the gate" (a fresh stance line; 99 = the raiders,
  the 74 pitted pocket marauders left out, else M would be ~173), and
  the murder ball then fired on dwarves dying (3465 "murder ball" orders
  on 09-16..28, max 4 per squad+target a day: no churn).
- **(VERIFIED run 277) Every farm plot fallow: seeds in a Dyer's linked to
  a full pile (run 267), then seeds cooked under seedwatch 30 (run 271).**
  Full history stays under Waiting "Every farm plot fallow" until the next
  FIX_PLAN tidy. Free seeds per underground crop ~0-30 -> 92-141; summer
  fallow plots 47-67 -> 27.

- **(VERIFIED run 273) Held memorial-slab jobs filled every Mason's workshop: no blank slab
  and no coffin could be made (run 272, item 00 system conflict:
  dfai-ghost-watch prioritise_slabs vs the 10-job workshop cap; Lua
  DEPLOYED md5 92be446a).** Chantedink 276-04 (probes r272i/j/m/o/x):
  9 Mason's workshops x 10 jobs = 90 EngraveSlab jobs, all suspended by
  ghost-watch's "held until blank slabs are cut" (0 blank slabs, 727
  slabs all set/used), one order per dead dwarf (94). DF caps a workshop at
  10 jobs, so ConstructSlab orders 16437/16459 (6 left, active) and 6
  ConstructCoffin orders (active, validated) never posted a job: the blank
  slabs the held jobs waited for were never cut (deadlock), 51 dead
  unburied, 2 ghosts, 0 loose coffins, 35 catacomb coffins waiting in
  buildingplan. Gamelog "Construct building: Item blocking site" 210 in
  the last 16k lines is a separate thing (3 catacomb tiles with rough gems
  on them; buildingplan, no coffins to place). Changed: a held EngraveSlab
  job that came from an order is removed from its shop and its ORDER held
  (AtLeast 1000003 slabs, status reset, never erased); orders with no job
  get as many releases as blank slabs are left over (ghosts first, then
  oldest), the rest held so new orders can't refill the shops. Live at
  276-142.9k (`dfai-ghost-watch now` on a game tick): mason jobs 90 -> 0,
  94 orders held (left 1 each: removing the job did not consume the
  order); ~4400 ticks later 6 ConstructSlab + 6 ConstructCoffin (+3 doors)
  posted, 6 worked. Probe r272x/r272m/r272o: blank slabs > 0, then held
  orders released (status "N held" falls, G.slab_released > 0) and slabs
  engraved; coffins made (fort-health "coffins: N unburied" falls from 51);
  mason shops never full of EngraveSlab again. Side bug noted, not changed:
  fort-health check_coffins counts unbuilt (planned) Coffin buildings as
  "empty coffins" (38 = 3 built + 35 planned), understating the shortage;
  harmless today (10-on-order cap), fix if coffin orders stall again.
  Run 273 (276-221k..234k, r273v): VERIFIED. Mason shops full 9 -> 0
  (EngraveSlab jobs in shops 90 -> 0-1, other mason jobs 9-10 posted),
  free blank slabs 0 -> 4-5, engraved slabs waiting for a spot 0 -> 20,
  held EngraveSlab orders 94 -> 65-69 (about 27 released and engraved),
  ghosts 2 -> 0, unburied fort dead 51 -> 47. Next limit is the
  memorial hall (no site found yet; dfai-build queue stockpile-s |
  memorial, 0 plain stone in reach: 47 of 51 out-of-reach plain
  boulders lie at the pit/chute bottom z157-158, 79 in constructions).

- **(CLOSED run 270, moved run 273) DFHack 53.18-r1 is out (2026-12-17) for DF 53.18 (run 252 daily
   sweep).** Our three plugins are built for 53.17-r2rc1 and will not load
   on DF 53.18; dfai_portrait and dfai_missions also need the new build's
   function addresses (remote-host.md "Steam updates"). Laptop checked: DF
   appmanifest buildid 26545836 = TargetBuildID, Steam not running, so no
   update slips in by itself. Owner's call (RALPH Q25); until then nothing
   changes. If (a): new tree C:/dfbuild/dfhack-5318r1, rebuild all three,
   new addresses, swap in one window, check portraits `ok` and messengers.
   Run 268: owner answered (a) "just swap it". READY, swap at the first run
   after 13:15 (last_swap 07:15). Prepared: tree C:/dfbuild/dfhack-5318r1
   (tag 53.18-r1, core + all three plugins built, df-ai md5 7fcf6d93,
   copies in C:/dfbuild/dll-keep/r268-5318; carries the unswapped r264b +
   r265 fixes). DF 53.18 = 10 changed files (md5 of this PC's Steam-updated
   install vs the laptop's; SDL2*.dll and raws other than vanilla_interface
   info/graphics unchanged; exe PE timestamp 0x6b22816c = DFHack's
   'v0.53.18 win64 STEAM'). Staged on the laptop: C:/Users/thega/dfupdate-5318/
   df-53.18-delta.zip (md5 86e36996) and dfhack-53.18-r1-Windows-64bit.zip
   (ae0f6e51). swap-plugin.sh gained DF_DELTA (backs up the replaced DF files
   to ~/df-backup-<time>, then unzips; tested on a fake DF dir). Addresses
   (scratch r268/findfn.py, now skill scripts/find-df-fn.py): portrait
   0x1401bc340 (+0x120, 7 callers), alloc_ac 0x14013fe80, set_goal
   0x1401000c0, delete_ac 0x14013ff00 (+0xc0 each). DFHack API change
   caught: getWalkableGroup now uint32_t; df-ai's uint16_t group copies
   (fort_group etc., 41 lines) widened (live max group id 296, so no harm
   yet). Swap command: `DFAI_PLUGIN_DIR=/c/dfbuild/dfhack-5318r1/build/plugins/external/df-ai
   DFHACK_ZIP=C:/Users/thega/dfupdate-5318/dfhack-53.18-r1-Windows-64bit.zip
   DF_DELTA=C:/Users/thega/dfupdate-5318/df-53.18-delta.zip timeout 560 bash
   supervisor/swap-plugin.sh`, right after a supervisor quicksave. Then:
   hack/dfhack.dll says 53.18-r1, `plug` df-ai enabled + dfai_portrait +
   dfai_missions loaded, `lua print(require('plugins.dfai_portrait').status())`
   ok, missions status ok, clock moving, Planning complete still 8, no new
   crashlog; point build-local.sh DFHACK and swap-plugin.sh B defaults at
   dfhack-5318r1 and fix README/install.ps1/CI default (53.17 -> 53.18).
   Rollback: ~/dfhack-backup-* hack/ + dfhooks*, ~/df-backup-* DF files,
   dll-keep/r265 (53.17 build). After: try DFHack's new `fastsaveload`
   (lifts the FPS cap during saves/loads; our 20 FPS cap makes saves slow).
   Run 269: SWAPPED 13:30-13:32 right after a supervisor quicksave (no game
   time lost: save 275-268798, back at 270099). hack/dfhack.dll 53.18-r1,
   DF reports v0.53.18 win64 STEAM, md5 match for all three plugins (df-ai
   7fcf6d93), df-ai enabled, dfai_portrait status ok, dfai_missions status
   ok, a fresh 96x96 bust served for the followed unit (portrait_texpos
   built 1 -> 3 citizens in a minute), Planning complete still 8, clock
   moving, no new crashlog. Defaults (build-local.sh DFHACK, swap-plugin.sh
   B, CI dfhack_ref) now 53.18-r1. Waiting: ~45 min soak without a crash,
   and the next real messenger send. README/install.ps1 player text still
   says 53.17 (matches the last release); change it with the next release.
   This PC's fallback copy is still 53.17 (update when convenient).
   Run 270 (275-361k): SOAK VERIFIED: same DF pid 29936 since the swap
   (~85 real min), no new crashlog (newest 2026-12-13), clock moving,
   Planning complete 8, Herald/feed/Desk 200. Messenger part: the foreign
   office said "mission refused for The Cradled Empires" with missions
   status ok; the refusal is at the plugin's target-civ check, BEFORE any
   DF function call, so not the 53.18 addresses. Cause was our script (see
   Waiting "Messengers aimed at sites their civ doesn't govern").
   CLOSED (move to Done at the next tidy).

- **(CLOSED run 250: pitting flows; moved run 273) 181 caged invaders wait for the pit; about 3 a year get pitted (run 241,
   system not doing its job; read-only so far).** Chantedink 268-347574:
   181 live foreign prisoners in cages, all loose on the ground, 178 of them
   in 6 general animal storerooms (58..64,28..46,168 and 70..76,36..54,172;
   ~260 cages there with the empties); 147 cage traps, all re-loaded (so
   the traps still work). df-ai pits only a cage standing within 1 tile of
   the pit (update_caged, population_justice.cpp: on_ground cage,
   spiral_search radius 1 of the pitcage room 19,17,169), i.e. the 3-tile
   "pitting queue" pile 13061 (20,16..18,169, animals, no empty cages,
   take-from links to the 6 storerooms). df-ai.log "marked ... for
   pitting": 2-6 a year (258-268), "waiting ... to be stripped" lines
   with 1-10 items left per prisoner for months. Live: the queue's 3 tiles
   hold (a) a TAME DINGO of our civ (unit 21496, caught wild and trained by
   update_pets, never released: own-civ caged units only go to a
   releasecage room, and this fort has none), (b) a troll miner (21821)
   whose copper great pick (item 1592005, mode Weapon) is dump-flagged but
   gets no DumpItem job (sampler r241samp: 0 jobs for it; other prisoners'
   items do get one, one at a time), (c) Skunkstole (24113), stripped,
   assigned to pit zone 13457 on 268-07-07; its PitLargeAnimal job
   9289469 has had no worker for 4 game months (0 "cancels Pit" in 57k
   gamelog lines; 155 citizens have HAUL_ANIMALS, 18 idle; 0 citizens
   near the pit). So 2 of 3 queue tiles are blocked for good and the third
   waits on a job nobody takes. Wiki Zone#Pit/Pond (v53): a caged creature
   is RELEASED at the cage and led to the pit; Mass pitting: every cage
   adjacent to a hole, forbidden hatches, one pit zone over all holes,
   "too many dwarves in the area" and "any creature set to be pitted
   that is inaccessible" stop all pitting. Note: caged units' `pos` is
   stale (Skunkstole reads 24,38,175, the trap tile; the cage is at
   20,18,169). Next: (1) why job 9289469 is never taken: compare with
   DF's own pit job from the zone menu on a test fort (the stale unit
   tiles 24,38,175 / 19,28,175 are cage traps in the fort's walk group,
   so "unreachable via stale pos" is unlikely),
   (2) generic: queue cages that hold nothing pittable (own-civ tame
   animal: assign it to a pen, the game releases it; a prisoner whose
   dump-marked item got no job for N days) must not hold a queue tile,
   (3) a bigger queue (mass-pitting layout: every pile tile next to a
   hatch) for forts with sieges. Probe: "marked ... for pitting" lines
   per game month, caged foreign count falling, PitLargeAnimal job worked.
   Run 242 (269-66k..89k, probes r242e/p/q/r/z/g/i): the r241 sampler saw
   the pit job unworked for all 60 samples (~26000 ticks); pen jobs get a
   worker within ~400 ticks (PenLargeAnimal churn is steady, 3-4 at once),
   so animal hauling as a whole works and only the PIT job is skipped.
   RULED OUT: zone (Pond type, keep_filled false = pit, active, 1 tile on
   forbidden closed hatch 13458 over OpenSpace down to z157: the standard
   layout, and community reports pitting through closed hatches/bridges in
   v50); job posting (posting 268 live, not dead, 0 applications = no
   dwarf even applies); reach (cage, pit and all 176 citizens in one walk
   group); stale unit pos (synced 24113's pos to its cage 20,18,169 for
   3700 ticks: no taker; reverted); job age (removeJob -> DF reposted
   9360292 at once, still no taker after 4000 ticks); stale pit refs on
   other units (only 24113 holds BUILDING_CIVZONE_ASSIGNED to the pit; every
   unit assigned to any zone is reachable); labor (job labor NONE, all 176
   citizens have HAUL_ANIMALS; 0-1 citizens near the pit or the stale pos).
   Side finds: 2 pitted goblins live at the pit bottom 20,17-18,157 (in
   their own walk group 347); a citizen Leatherworker stood at 16,19,159
   near the landing (check the landing is sealed, skill rule). Left to test:
   the prisoner itself (flags1 marauder/invader_origin: does DF refuse to
   release a hostile? compare a caged non-marauder, e.g. a caged cave bear
   assigned by hand on a test fort), the wiki's "too many dwarves in the
   area" (DF's radius unknown), and whether a dwarf takes it at once if the
   cage is moved adjacent orthogonally (cage is diagonal to the hatch).
   Run 243 (269-187k..201k): Skunkstole's job WAS worked at ~269-06-13
   (pitted, died at the bottom 269-183925; which change, if any, let it go
   is unknown: nothing of ours touched it after run 242's revert). The
   next prisoner (Gozru, blind cave bear, marked 06-18, job 9383900) shows
   the same pattern from the start: the posting's
   rough_number_of_applications goes 0 -> 2 -> 0 -> 3 -> 1 -> 0 -> 1 every
   ~700 ticks for 11000+ ticks with no worker: dwarves DO apply, and DF
   drops every application at its assignment step (so not "nobody
   wants it" as run 242 read it). Next: find what DF checks when it
   turns an applicant into the worker for PitLargeAnimal (the wiki's "too
   many dwarves in the area" fits a reject-at-assignment shape). Side
   find fixed: the eventual release called battle stations (Waiting).
   Run 244 (269-290k..299k): pitting does flow now, about one prisoner a
   game month (Skunkstole 06-13, Gozru ~08-14, Badkindle ~08-24, Sinfulyear;
   all 4 alive or dead at the pit bottom z157), so "3 a year" is stale.
   Blocker (2) found exact: 10 caged TROLL miners each hold a dump-marked,
   unforbidden great pick IN THE HAND (inv mode Weapon, only a UNIT_HOLDER
   ref, not in_job) with no DumpItem job ever (1 DumpItem job fort-wide, a
   rotten roast); no other caged prisoner still holds a weapon, so the game
   strips everyone's gear but never a held great pick (why unknown; not in
   the Reddit archive). df-ai waited on them forever ("1 items remain").
   Fix C++ population_justice.cpp update_caged: a held item that stays
   dump-marked, unforbidden and in no job for 14 game days no longer counts
   as waiting (log once "still holds X N days after ... it goes to the pit
   with it"). Built md5 35dfb458 (dll-keep/r244), NOT swapped (swapped r243
   this run; next window ~12:12). Probe: that line for the trolls, then
   "marked ... Troll Miner for pitting" for Tode (in the queue at 20,16,169).
   Run 245 (269-388k..400k): Verminhates (marked 09-20, stripped, the only
   unit in pit zone 13457's assigned_units) has waited ~3 game months: its
   PitLargeAnimal job 9416145 (UNIT_CAGEE + BUILDING_HOLDER refs, posting
   248) never got a worker; cage 1573156 at 20,18,169, the SAME diagonal
   tile Skunkstole waited 4 months on. Queue now: 20,16 troll Tode (held
   pick), 20,17 the tame dingo, 20,18 Verminhates. Blocker (a) fixed at the
   root: update_caged pens a tame own-civ animal from a loose cage when the
   fort has no finished releasecage room (pen_caged_pet: grazers by grass,
   others to the active reachable pen with the fewest animals; never
   citizens, CAN_LEARN/CAN_SPEAK, or units already zoned). Same write done
   by hand live at 269-397349 (pen 12858): the dingo was OUT of the cage by
   400010 and walking off (22,18,169); its empty cage still on 20,17.
   Built md5 7cfaaf60 (dll-keep/r245, carries r244), NOT swapped (window
   ~12:16). Room sampler r245room (in-game, 45 samples, self-ending) logs
   who stands in the pit room vs the pit job's worker; at 07:2x an idle
   messenger stood ON the locked pit hatch 19,17. Next: does a prisoner
   reach 20,17 (orthogonal to the hatch) and get pitted faster than the
   diagonal tiles? If yes, diagonal queue tiles are the slow ones.

   Run 246 (270-91k..101k): Verminhates WAS pitted (dead at 19,17,157,
   between 269-393829 and 270-31039, i.e. within ~30000 ticks of the
   dingo being penned) and the queue refilled at once: Greenwraiths
   (marked 270-01-04) on 20,17 and Noiselesshate (01-06) on 20,18; the
   dingo is out and alive in its pen (pen_caged_pet's write works live).
   RULED OUT: diagonal tile. Greenwraiths' cage 547488 sits ORTHOGONAL to
   the hatch (20,17 next to 19,17) and its job 9445329 (UNIT_CAGEE 22902)
   has had no worker ~2 game months; cage not in_job/forbidden. RULED OUT:
   crowding. r245room (45 samples 269-391k..270-42k) saw 0-1 dwarves in
   the pit room per sample (dumpers passing over the closed hatch). Both
   hatches read closed+forbidden (P 19,17 forbidden once by df-ai's
   pitcage setup, plan_construct.cpp; chute R 17,17 by dfai-pit); the 8
   chute drops logged in 269-379k..270-74k touch R only. Sampler r246pit
   (in-game, read-only, 400 x 300 ticks from 270-101059) logs on change:
   pit job, cagee, worker, posting applications, P/R hatch state, zone
   active, so the next hand-out shows what differs at that moment. Not
   tried (risky): unforbidding P (an unforbidden hatch is a door in the
   floor over an 11-level drop).
   Run 247 (270-195k): both queued prisoners went down at ~270-184190
   (Greenwraiths' job 9445329 went from no worker to done inside one
   300-tick r246pit sample after ~4 game months; Noiselesshate a few ticks
   later). 79 samples: applications 0 in 68, 1 in 2; P stayed Cf, R flipped
   with chute drops; nothing differed in what the sampler sees at the
   hand-out, so the trigger is outside it (worker side). The fall raised
   battle stations again (see Waiting, pit alarm). Queue now: 20,16 troll
   Tode (held pick, r244), 20,18 a tame Coati in a cage (r245 pen_caged_pet
   case again), 20,17 empty, pit zone has 0 assigned. Both blockers wait
   for the swap.
   Run 248 (270-284k): Scorpionsnarls and Thiefbewitched were pitted
   (bottom z157); queue now 20,16 Tode (held pick), 20,17 Containcrow (elf
   spearman, marked 08-27, pit job 9514042 no worker yet), 20,18 the tame
   Coati. Raid 270-08-23..27 (13 own dead: 11 soldiers struck down outside
   at 45-52,49-54,174-175 in ~800 ticks by goblin hammermen, 2 ex-soldiers
   of squad 104 died of wounds indoors later; one Metalsmith was a soldier
   "enraged and taken off duty" mid-fight): owner's Q24 (a) stance, no
   system fight found (24 "invader still far off" cancels, one per
   squad/thief).
   Run 249: r244+r245 SWAPPED 12:35. First pass 271-01-09: the tame Coati
   "assigned to pasture zone 12861 so the game lets it out" (r245 acts); the
   10 troll miners still "1 items remain": the 14-game-day give-up counts
   from the load (in memory), so the "still holds ... goes to the pit with
   it" line is due ~271-01-23. Sinjackals (goblin pikeman) marked the same
   pass. Side: 169 StoreSquadEquipmentItem jobs, all AMMO, 0 workers (the
   run-102 bolt store deadlock; dfai-ammo-unlock running, watching 153).
   Side: Moldath Slingblocks (Thresher) died COLLISION 270-293535, body in
   a cavern lake at 28,20,69 (open space z70-77 above): a fall in the deep
   caverns, cause not traced.
   Run 250 (271-101k): CLOSED. r244 acted at 271-01-23:1145 ("still holds
   ... great pick 14 days after ... it goes to the pit with it" for the
   troll miners), Tode marked the same tick and at the pit bottom by
   02-01. 13 prisoners marked for pitting 271-01-09..04-01 (was ~1 a game
   month, 3 a year before run 241); caged foreign prisoners alive 181 ->
   155 (132 goblins, 14 trolls); queue 20,16 / 20,18 refilled with goblins.
   Nothing blocks the queue now; reopen only if "marked ... for pitting"
   stops for a game season with prisoners caged.

- **(VERIFIED run 271) A weapon in a dead recruit's hands churned between uniforms every
  df-ai pass for months (run 264, item 00 system conflict: arm_soldiers'
  drop put the weapon on DF's free list, DF re-assigned it; C++ built md5
  005891b2 (dll-keep/r264b), NOT swapped: window after ~13:16).** After the
  r263 swap the churn came back as predicted: "dropped weapon 1462701"
  (steel war hammer in the inventory of dead recruit 23235 at 26,41,175,
  holder isDead/inactive/killed) every 250 ticks, 274-07-01:0085 ->
  07-04:0245 (14 lines in ~3 game days; Metalswam got it back each pass).
  Control: in items_unassigned it was re-assigned within one pass. HAND
  TEST r264x (Lua chain, 274-205369): erased it from
  plotinfo.equipment.items_unassigned.WEAPON at 205474 right after a drop
  -> 0 re-assigns and 0 drop lines to 209969 (was ~18 in that span). The
  item is still off both lists (left so; matches the new code). Changed
  (population_military.cpp arm_soldiers): a dropped weapon whose holder
  is dead is not put on the free list; kept in `dead_held_weapons` and put
  back once no dead unit holds it; log once "[MILITARY] weapon N is held
  by the dead ...". Gap: the set is in memory, so after a reload a
  dead-held weapon stays off both lists even once loose (one weapon idle;
  low). Probe after the swap: 0 repeating "dropped weapon <same id>" lines
  per game day fort-wide. 1462701 itself logs nothing (hand write held).
  Run 271: SWAPPED with the 53.18 build at 13:30 (run 269). df-ai.log from
  275-09 to 276-02-05 (current fort slice): 0 "dropped weapon" lines at
  all (was ~5 a game day for one id), no own deaths. VERIFIED.

- **(VERIFIED run 267) Hair at the refuse chute's foot flipped dump / undump every game day
  (run 266, item 00 conflict, from the post-siege df-ai.log sweep).**
  df-ai.log 274-09-26..11-28: "stocks: unmarked N corpse(s) the fort can't
  reach for the dump" 46 times (2 -> 5 per line). In-game watcher r266w
  (100-tick passes) named them: 5 stray yak/water buffalo hair pieces at
  17,17,158 (walk group 228, the chute foot, already dumped), marked at
  371084 and 373924, cleared at 371484 and 374859. Writers: dfai-declutter
  hair_pass (marks plain hair while bone/hair piles are full, no reach
  test; it counted 24 unreachable pieces toward its 50-piece reserve and
  re-marked exactly these 5 every pass) vs Stocks::update_corpses (takes
  the mark off corpse pieces outside the fort group daily). Fix Lua
  dfai-declutter: hair outside the fort group (same test as the C++) is
  neither counted nor marked. Deployed 274-~378k, md5 5e2a58c9 match;
  status right after: "hair: 0 marked now, 26 plain hair left" (was 5
  marked, 50). Probe: 0 "unmarked N corpse(s)" lines in df-ai.log after
  274-12-03 for a game month (a real new unreachable corpse logs once, not
  daily).
  Run 267 (275-03-04): VERIFIED. Last "unmarked N corpse(s)" line
  274-12-07:0050 (the deploy pass); 0 in the ~3 game months since (was
  46 in ~2.5 months, about one a day).

- **(DONE run 259) Bolts loaded into bolt throwers stayed on squads' ammo lists (run 258,
  item 00 system conflict: our turret scripts' bolt throwers vs DF squad
  ammo assignment; Lua dfai-ammo-unlock DEPLOYED md5 fa4c8fbb).**
  Chantedink 272-398k (probes r258s/r258e): squad 38 in uniform, 1 of 10
  marksdwarves with bolts, 0 store jobs, but 23 of its 36 assigned stacks
  sat INSIDE SiegeEngine buildings (12 in Box, 1 on the ground); fort-wide
  56 of the 110 stacks loaded in the 6 bolt throwers were squad-assigned
  (sq38 23, sq50 25, sq47 7, sq44 1). Nobody can fetch a loaded bolt.
  Hand test (r258x, sq38 only, 272-402080): dropped the 23 from its lists;
  after the year turn DF re-assigned 60 stacks, none in an engine (17
  ground, 10 workshop, 9 box, 6 bin...), 2 PickupEquipment under way.
  Changed: dfai-ammo-unlock also drops assigned stacks held by a
  SiegeEngine (in-uniform squads, same edit + defer rules, no job to
  remove; status "(N from bolt throwers)"). Live: first pass freed 33 for
  3 squads (273-4159); engines' squad-assigned 56 -> 0; sq38 quivers
  1/10 -> 4/10 (70 bolts) by 273-4770. Probe: r258e (engines'
  squad-assigned stays ~0) + r258q (sq38 quivers >= half late in a
  uniform month). Root cause in DF (it assigns or loads squad stacks into
  engines) not known; whether DF loads assigned stacks or assigns loaded
  ones is the next thing to watch (a stack id first seen assigned then
  inside an engine).
  Run 259 (273-99k, ~95000 ticks / 3 game months later): CONFIRMED.
  Engines' squad-assigned stacks still 0 of 110 (433 bolts loaded);
  sq38 quivers 1/10 -> 9/10 (200 bolts), sq50 7/7, sq44 5/9. The unlock's
  bolt-thrower count stayed at 33 (nothing new to drop). Whether DF loads
  assigned stacks or assigns loaded ones is still unknown (not needed).

- **(was Open 52) Goblin siege 267-11-15, 68 own dead outside a wall-less
  fort (run 238; owner Q24 answered (a), run 246).** The owner keeps the
  current doctrine for forts with no curtain wall: once invaders are near,
  the army meets them out front. Nothing changed in the code. Notes kept:
  Chantedink 180 -> 117
  citizens. df-ai.log: 11-15:0535 alert + battle stations (6 of 18 squads
  "fetching its weapons", none ever "has its weapons"), 0785 "86 soldiers
  against 79 invaders: holding the gate inside the wall" (charge needs
  2:1), murder-ball orders from 11-16:01 (198/156/372/312/192 per 2-hour
  bucket) as invaders came within invader_close's 25-tile entrance box;
  11-26 "clearly outnumbered" at 33 vs 14; alert lifted 12-04, stand-down
  12-09 (510 outside uniform pieces freed). Dead (r238d): 49 struck down,
  8 bled, 6 shot, 2 suffocated by goblins; 25 Wrestlers, 8 Recruits, 6
  each Marks/Axe/Speardwarves; 63 of 68 on `outside` tiles at x19-39
  y35-65 z175, entrance 27,33,175. Cause in our systems: Chantedink has
  NO curtain wall (`dfai-walls`: "every ring would cut through a building
  or project"; `dfai-gate` idle), so outside_defenses() never fires and
  "hold" means fighting on the open slope. Minor: kill orders on mounts
  and rats flipped ordered/"still far off" about once a game day for two
  weeks (Dostngosp giant rat 5 rounds x 12 squads): the 25/40-tile
  hysteresis working as built, low. Also 12-19/20: Doctor and Planter
  killed by agitated giant kangaroos at the WEST MAP EDGE (1,27 / 0,39,
  z175): why civilians were at x0-1 is unknown (Q23 says leave agitation
  alone; check their last jobs at the next such death). Next: owner's Q24
  answer; if (b), C++ in military.cpp: no wall + not charging -> take only
  invaders on non-outside tiles or within ~5 tiles of the entrance, keep
  test unchanged for engaged ones.

- **VERIFIED run 241: Two site finders took the same ground: a dfai-build stone storeroom
  laid its stone pile over a new catacomb wing (run 240, item 00 system
  conflict, dfai-build vs dfai-catacomb; Lua dfai-plan/dfai-build/
  dfai-catacomb DEPLOYED 01:4x).** Chantedink 268-236k: the watch-ordered
  wing 77..81,76..84,171 held 18 coffins AND stockpile 23681 (stone, the
  whole box) = dfai-build built #67 "stockpile-s" on the identical box.
  Audit of site data: 3 overlaps in this fort (memorial #15 on wing
  24,67,168; memorial #48 on wing 63,61,171; #67). Cause: both scripts pick
  an all-rock 5x9 block behind a corridor doorway and check only df-ai's
  plan and zones; a picked site stays rock until the miners reach it, so
  the other script sees it as free for the whole dig. Changed: dfai-plan
  `claimed_at(box, z, me)` = the other script's `current` box/door/tunnel
  overlaps the box + its wall ring, or a tile there is marked for digging;
  both fits() refuse such sites. Live: claimed_at from dfai-build's side
  on the wing returns "dfai-catacomb room at 77,76,171", `dfai-catacomb
  find` still finds a site (39,7..43,15,173, 0.79 s); the stone pile over
  the coffins was removed (one-off, game tick). Old memorial overlaps left
  as they are. Probe: at the next time both have a site in flight, their
  boxes (site data current) never overlap; re-run r240o.lua (overlaps of
  dfai-build built vs catacomb wings) and expect still 3.
  Run 241 (268-347574): both in flight at once, on separate ground:
  dfai-build #68 stockpile-s 90,33..94,41 z171 (picked after the fix) and
  the catacomb wing 36,1..44,5 z173; r241c.lua overlaps of built rooms +
  current vs wings still 3 (the old ones), 0 new. Not shown: claimed_at
  actually refusing a site (no log line for a refusal).

- **VERIFIED run 240: A new catacomb wing ordered by the watch was never dug (run 237,
  system not doing its job; Lua dfai-catacomb DEPLOYED 21:4x).**
  Chantedink 267: status "128 of the dead can be carried to a tomb and
  only 0 tombs are free: digging another wing (1 more ordered)" since
  ~267-227k, site data queued 1 / current nil, `repeatUtil.isScheduled
  ('dfai-catacomb')` false. Cause: watch() called scheduleEvery before
  save(s); scheduleEvery runs tick() at once, tick() reloaded the site
  data (queued still 0), and cancelled the loop; the watch never
  re-scheduled because queued was now 1. Only a reload's `resume`
  started such a wing. Changed: schedule after the save, and the watch
  restarts the loop whenever a wing is ordered/under way and the loop
  is missing. Live right after the deploy: loop on, "digging a new
  catacomb wing at 50,87,171" (phase dig). Probe: `dfai-catacomb
  status` reaches "new catacomb wing ready" and free tombs > 0, then
  unburied-in-reach (125) falls; and the NEXT watch-ordered wing starts
  within ~1200 ticks without a reload (proves the watch path itself).
  Run 238 (268-9944): the wing IS being dug without a reload: status
  "digging the new catacomb wing: 16 of 45" (0 at run 237); 0 tombs free,
  273 unburied (216 in reach) after the 267-11 siege. Waiting for "ready".
  Run 239 (268-101k): dug; "furnishing the new catacomb wing: 15 of 18
  coffins", 0 tombs free, 271 unburied (214 in reach). Waiting for
  "ready" and free tombs > 0.
  Run 240 (268-238k): VERIFIED. The 50,87,171 wing went "ready" (in the
  wings list; 18 of 18 coffins hold remains), and the watch ordered the
  NEXT wing by itself with no reload since the 00:10 swap: 77..81,76..84,171
  dug 45 of 45, furnishing 17 of 18 coffins; unburied 271 -> 253. Free
  tombs stay 0 because DF hands a new tomb to the oldest dead at once (the
  stuck-tomb hand-on then passed 16 of them to dead in reach within ~8000
  ticks, 111 in all). Found on the way: run 240's site-claim conflict.

- **VERIFIED run 239: Mason orders re-placed every game day and trimmed the same pass (run
  236, item 00 system conflict: Stocks::queue_need vs hold_input_orders'
  plain-stone trim; C++ built md5 80c9db0d (dll-keep/r236, carries the
  r235 crossbow fix too), SWAPPED run 239 00:08-00:10 as md5 1b07c621
  (dll-keep/r239, same source rebuilt)).** Chantedink
  267-07-06..22 (df-ai.log last 6000 lines): "add_manager_order(15) Make
  rock slab" then "trimmed ... #15356 15 -> 2", next day 13 -> 3, 10 ->
  1, 9 -> 1, 9 -> 2, 6 -> 2, 5 -> 2 (a new order id each time), plus 143
  "released" / 129 "held" plain-stone lines since 266-04. Live: 12
  one-time slab orders open (1-3 left each, oldest #15326 from 267-03-28),
  9 ConstructSlab jobs posted on 9 mason's shops, 0 worked (the 34
  civilians are busy; the 33 idle MASON holders are soldiers training);
  26 plain-stone one-time orders owe 37 vs 27 free plain boulders in the
  fort group. Cause: run 207's input_owed clamp only covers placers with
  an `input` list; mason orders (mat 0/-1) take plain stone with no input
  entry, so queue_need sized them by need alone. Changed: queue_need clamps
  plain-stone mason orders to `plain_stone_budget()` (free plain boulders
  in the fort group minus every open plain-stone order's amount_left),
  logging "not enough plain stone in reach". Dry run r236z: budget -10 =
  no new order until stone comes in or orders finish. Probe after the
  swap (from the second game day): new "Make rock slab (order #" ids and
  "trimmed ... plain stone" lines per game day (was ~1 each a day), count
  of open one-time ConstructSlab orders (12, should not grow).
  Run 239: VERIFIED. Swap 268-04-04 (laptop md5 1b07c621 = build). In the
  22 game days after (04-04..04-26, df-ai.log lines past 3843731): 0
  "add_manager_order ... Make rock slab" and 0 "trimmed ... plain stone"
  lines, vs 4 adds each trimmed the same pass in the 11 days before
  (03-21 #15475 5->2, 03-24 #15476 5->2, 04-01 #15477 8->1, #15478 7).
  Open plain-stone one-time orders 13 (28 left) -> 10 (22 left), slab
  orders 6 -> 3, ConstructSlab jobs 0 -> 2 worked. The "not enough plain
  stone in reach" line has not been written yet (no slab need came up).

- **VERIFIED run 237: The tantrum guard benched a raging soldier and df-ai drafted him back
  three game days later, still raging (run 230, item 00 system conflict;
  C++ built md5 368e64f1 (dll-keep/r230), SWAPPED run 234 18:07).**
  Chantedink 265-12-03: Oddom Zocolstukos (Planter, squad 35) "is throwing
  a tantrum" t372495; dfai-tantrum-guard took him off duty t372670
  (gamelog line 662 of the post-swap slice); df-ai.log 265-12-05:0911
  (t375311) "Recruiting new squad member: Oddom". Gamelog: between the
  bench and the re-draft only civilian-job cancels (Store owned/bin/
  stockpile), then "cancels Pickup equipment: Throwing tantrum" from line
  674 to 1184 (report repeat count 467; 509 lines, a third of the whole
  slice). A 20-sample watch (r230w) saw 0 PickupEquipment jobs held by
  non-soldiers, though 4 civilians keep leftover uniform_pickup lists
  (removeFromSquad clears neither), so the pickups mean he was back in a
  squad mid-tantrum, and the guard did not bench him again (soldier_mood
  not read as Tantrum then: unproven why). His stress now 55940, long-term
  85928 (haggard). Wiki Stress: breakdowns need both short-term and
  long-term stress high. Changed (population_military.cpp draft pool):
  a citizen with stress >= 25000 AND longterm_stress >= 50000 counts as
  near a breakdown and is not drafted; serving soldiers are not dismissed
  for it (no churn). Dry run now (r230z): 23 adult sane civilians, 1 past
  the gate (the messenger, already kept out), 5 serving soldiers past it
  (stay). Probe after the swap: no "Recruiting new squad member" line for a
  citizen whose stress/long-term are past the gate (check each recruit
  line's unit with a probe for a few days), and at the next tantrum no
  re-draft before the dwarf calms (dfai-tantrum-guard site-data log + the
  recruit lines), and no "Pickup equipment: Throwing tantrum" bursts.
  Run 234: SWAPPED 18:04-18:07 (right after the 18:00 supervisor
  quicksave; swap save autosave 2 loaded first time): laptop md5 368e64f1
  = build, Planning complete 8, unpaused, clock 267-39649 -> 40320, no
  crashlog, 8765/6/7 200. The gate has no log line; r230z now: 34 adult
  sane civilians, 1 kept out (the messenger, stress 99780/107796), 4
  serving soldiers past it (stay). Baselines: gamelog byte 1714008732,
  df-ai.log line 3833507; pre-swap 6 MB slice had 468 "Pickup equipment:
  Throwing tantrum" (the old Oddom burst). Waiting for the next real
  tantrum. Post-load "[ERROR] no free barracks" burst (89 lines at
  267-02-06:0445) is the usual load/month burst (86-105 per burst in 264-265), not new.
  Run 235 (267-138209): partial. Erush Idistrath (Planter, ex-Marksdwarf)
  threw a tantrum ~267-04-27 and was benched by the guard; no recruit line
  for him in the 7 game days since (the only recruit batch, 11 at 04-01,
  came before). Oddom himself went melancholy and died of thirst 04-27
  (DF's insanity, not a re-draft). 0 "Pickup equipment: Throwing tantrum"
  cancels since the swap. Keep watching a few more days.
  Run 237 (267-330256): VERIFIED. 0 "Pickup equipment: Throwing
  tantrum" cancels in the 9941 gamelog lines since the swap (468 in the
  slice before); Erush (tantrum ~04-27, benched) has no recruit line
  through 267-10-24 (the only recruit batch was 04-01); a messenger's
  tantrum since (Kosoth) touched no squad.

- **Input-hold log re-logged "held" for orders already held (run 221,
  from the item 00 sweep; C++ built md5 a5d86d71 (dll-keep/r221, carries
  r220); SWAPPED run 224 05:38, md5 443180ff).** stocks_forge.cpp
  hold_input_orders counted an order as held whenever its condition was
  re-stamped (map total moved), so 263-08 logged 8 "held 1 order(s) that
  need plain stone" lines in 20 days. Now only a new hold or a re-held
  ACTIVE order counts. Behaviour unchanged (same condition writes). Probe
  after the swap: "held" lines for plain stone fall to the days a new
  slab/coffin order is placed (match against "add_manager_order ... Make
  rock slab" lines), "released" lines unchanged in rate.
  Run 225 (264-307k): CONFIRMED -> Done. After the swap the "held"
  lines for plain stone mostly match new stone orders (doors #14912,
  coffins #14909/#14913/#14915/#14922, placed outside Stocks' own
  add_manager_order log); 4 lines on 264-09-10..12 had no new order
  (a held order found active again, cause unknown) but the hold works:
  2 "Needs non-economic hard stone" cancels in the last 86092 gamelog
  lines; all 7 held one-time orders inactive with 0 jobs (r225o).

- **0 of 48 ranged soldiers carry a single bolt while 29143 loose bolts
  lie in the fort (run 215, system not doing its job; top harm).**
  Chantedink 261-375k (probe r215b: squad members whose assigned weapon has
  ranged_ammo, AMMO stack_size inside worn quivers): 48 marksdwarves, 0
  with bolts. Effects: the 119-goblin siege of 261-10-08 took 1224 strikes
  on goblins in the gamelog, 3 of them bolts; three wild agitated ravens
  can't be shot and interrupted 199 jobs in 20033 gamelog lines (store in
  barrel 42, pickup equipment 36, store in bin 11: the top cancel source).
  dfai-ammo-unlock runs (6 stacks freed in 50 passes since load) and
  squad_has_bolts keeps bolt-less squads off flier orders, so neither is
  enough. Read first: Done "(was Open 27) 58 of 60 marksdwarves carry no
  bolts" (run 101-108: workerless StoreSquadEquipmentItem deadlock, 4-18
  of 30 in-uniform at best). Next: split the 48 by in-uniform month vs
  off-duty (staggered training: off-duty soldiers leave their quiver in
  the stockpile, so a 0 off-duty is expected), count quivers worn, and
  the in-uniform squads' assigned combat ammo by state (in_job store,
  in a chest, loose). Fixed looks like: in-uniform marksdwarves with
  bolts >= half, bolt strikes in the next siege > a handful, raven
  interrupts falling after a crossbow squad with bolts goes for them.
  Run 216 (262-88k..118k, probes r216a/c/d/e/j/n/o): DF's own ammo
  assigner hands NOTHING to any of the 6 crossbow squads. Assigned per
  squad: 35 = 20 old iron stacks (6 forbidden, 14 in workerless store
  jobs; ammo-unlock freed the 14 at ~115k and DF assigned 0 new), 38/44 =
  1-2 forbidden iron (dropped by hand at 98099: 0 new in 2100 ticks), 41/
  47/50 = 0, on every spec (metal combat, bone/wood training). Free metal
  bolts: ~3600 loose + 7129 in bins on piles (copper/silver), all in
  plotinfo.equipment.items_unassigned.AMMO; 96873 wood/bone in bins. Hand
  test (squad-level add, sorted, items_assigned updated, like DFHack's
  fix/archery-practice AssignAmmoToSquad): 8 silver stacks (held inside
  forges, BUILDING_HOLDER) on squad 50, and 8 binned copper stacks on a
  pile on in-uniform squad 47: DF stripped both within ~1200 ticks and
  put the ids back in items_unassigned. Squad 41 in uniform WITH a Train
  order (activity set, 8 quivers worn) still got 0 in ~4000 ticks. The
  squads' ammo.update holds bit 64 (ammo) permanently; a global
  equipment.update.ammo kick was consumed with no assignment. Dangling
  item ids: 23-320 per squad in members' uniform lists (mostly the item 29
  shoe lists). Ammo piles: 6 piles, 142 tiles, 4 free. Side find, a
  SYSTEM CONFLICT (fixed, C++ built md5 3f3ce978, dll-keep/r216, NOT
  swapped; window after ~23:26): df-ai's training rotation puts Train in
  months m%groups==group while DF's Staggered routine keeps its own 3-on/
  3-off uniform pattern, so 1 of each squad's 3 training months was out of
  uniform (all 6 crossbow squads, e.g. squad 38 trains month 4 off duty):
  archers training with no crossbow/quiver. Now the rotation sets
  uniform_mode Regular on its training months ("[MILITARY] squad N ...
  training month(s) set to wear the uniform"). NOT shown to fix bolts.
  Next: (1) read DFHack #3247 and the Steam threads linked in #4915 for
  what makes DF's assigner skip a squad; (2) compare a NEW test squad's
  spec with ours (a spec made in DF's own UI vs df-ai's allocated
  squad_ammo_spec: amount 300/200, flags, item_subtype); (3) at the next
  siege or hunt, sample assigned per squad every 200 ticks to see whether
  a kill order makes DF assign (squad 35's iron came from somewhere).
  Run 217 (262-225k..234k, probes r217s/m/f): CAUSE FOUND, our bug. Every
  df-ai ammo spec read mattype -1, matindex 0 (the spec is built with
  `new df::squad_ammo_spec()` and only mattype was left at -1), and DF
  matches matindex alone, so "any metal/bone/wood" meant inorganic 0 =
  IRON only: the only stacks ever assigned were squad 35's 7 iron ones.
  Live fix (Lua r217f, 18 specs set matindex -1 at 228040): within ~5700
  ticks assigned 7/0/0/0/0/0 -> 62/54/52/41/51/46 (copper, silver,
  bronze, steel, bone, wood) and squads 44 and 47 wore 100 bolts each in
  quivers (was 0). C++ (built md5 110e876b, dll-keep/r217, NOT swapped;
  window after ~23:26): new specs get mattype AND matindex -1, and the
  daily ranged-range pass repairs old specs in any fort ("[MILITARY]
  squad N: bolt specs set to any material"). Many new stacks sit in
  workerless StoreSquadEquipmentItem jobs (the run-102 deadlock;
  dfai-ammo-unlock handles in-uniform squads). Verify: quiver bolts per
  in-uniform marksdwarf over the next game months (>= half), bolt strikes
  at the next siege, raven interrupts falling.
  Run 218 (262-328729, same live fix, plugin still not swapped): in-uniform
  squads 35/41/47 have 6/10, 4/10, 7/8 marksdwarves with bolts in
  quivers (17 of 28 = 61%, 426 bolts; 0 of 48 at run 215); off-duty
  38/44/50 1/9, 4/8, 0/7 (expected off duty). Assigned stacks 64/54/52/
  65/56/53, every spec matindex -1. First criterion MET; still waiting
  for bolt strikes at the next siege and the swap's daily spec repair
  line. Raven/bluejay interrupts are agitation (Open 51), not bolts.
  Run 219 (SWAPPED 23:37-23:39, md5 72b6b424 = rebuild of r216+r217,
  dll-keep/r219; Planning complete still 8, unpaused, no crashlog): the
  r216 rotation fix ACTED at once, 18 "[MILITARY] squad N: 1 training
  month(s) set to wear the uniform (were off duty)" lines at 263-02-10;
  squad 35 went off duty -> in uniform. No spec-repair line (expected:
  the live specs were already -1). Before the swap (263-31844) in-uniform
  38/44/50 had 8/9, 0/8, 5/7 with bolts (13 of 24); just after the load
  assigned stacks fell 75->15 (38) and 68->5 (44) while 35/41/47 kept
  65/56/53: watch whether DF re-assigns within a game day. Next run:
  re-run r219h (quiver bolts in all in-uniform squads, now incl. 35).
  Run 220 (263-155579, ~4 game months after the swap): CONFIRMED. DF
  re-assigned after the post-load drop (38: 15 -> 67 stacks, 44: 5 -> 51);
  in-uniform squads 35/38/41/47/50 have 8/10, 9/10, 9/10, 6/7, 5/7
  marksdwarves with bolts (37 of 44 = 84%, 798 bolts; 0 of 48 at run 215);
  every spec matindex -1. Bolt strikes at the next siege go to item 49's
  review, not here.

- **Rotten refuse sat on the chute hatch for weeks: miasma inside the fort
  (run 208, two systems missing each other; Lua dfai-pit DEPLOYED 10:4x).**
  Chantedink 260-32k: 38 of 182 citizens stress > 25000 (27 >= 50000), all
  but 2 soldiers (civilians mean 760; squads 35/36/37/39/42 mean 35-46k);
  their shared negative thoughts: Rain 37, NeedsUnfulfilled 37, Miasma 32,
  JoinConflict 19; 111 soldiers carry a Miasma thought. Only miasma source
  near the fort: 16 flows at the refuse chute top 17-21,16-18,z169, where 26
  forbidden dumped items (20 rotten meat/plants, 6 corpse pieces) lay on the
  hatch. dump_rotten sends rotten items there and dfai-pit held the hatch
  while ANY dump trip was in flight (40 passes, up to 3x with 2+ in flight):
  the dump stream rarely stops, drops came every 4000-25000 ticks (last
  19154 -> 44082). Changed: a load holding a rotten item drops after at most
  4 passes (ROTTEN_HOLD), no 3x extension; drops log `rot`. Live: dropped 31
  items at 44082 right after the deploy. Probe (r208o/r208e/r208m): opens
  with rot > 0 have held <= ~5; soldiers with a Miasma thought 111 -> down
  and stress >= 50000 27 -> down over a game season; "Dump item: Drop-off
  inaccessible" cancels per 10000 gamelog lines (expect a few more). Also
  still open: Rain 37 of 38 (soldiers outdoors: training/muster spots?) and
  needs unmet by most citizens (BeWithFriends 167/182, MakeMerry 153,
  PrayOrMeditate 143): next lead for item 42's tantrums.
  Run 209 (260-135479): the cap holds: 8 opens since 51634, held <= 4
  passes each (r208o). Miasma flows 64 in z150-192, none at the chute top
  now; 56 sit in barracks 14264 (66-72,52-59,169): soldiers' dropped food
  (rotten pangolin meat, withered plump helmets) on the floor, dump-marked,
  and DF gave those exact items DumpItem jobs within a minute (DF serves
  rotten/newest dump items first; 679 marked, mostly surface corpses, don't
  starve them). Soldiers with Miasma 111 -> 127 (stress >= 50k 27 -> 27);
  the siege then killed 29 (110 / 23 after), so the season trend is
  confounded. Keep waiting.
  Run 212 (261-67k..72k): SOURCE CONFIRMED: miasma flows with density > 0
  in z150-195 = 1 (64 at run 209, none at the chute top); citizens with a
  Miasma emotion 144, but only 25 of them from the last game month (the
  rest are old thoughts that linger). The 4 butchers still hold 359 fat
  globs, ~80-110 rotting each (r212c.lua), no flows now. Thought count is
  a slow signal: move to Done if Miasma-within-a-month stays <= ~25 at the
  next check. Follow-up (cancels from the rotten cap) is the run 212 item.
  Run 220 (263-155579, probe r220m): CONFIRMED. Citizens with a Miasma
  emotion from the last game month 14 (9 soldiers; 25 at run 212, 111+
  soldiers at run 208), any age 18 (144 at run 212); live miasma flows
  z150-195: 1.

- **A crossbow squad ordered at and let go of one agitated raven ~20 times
  a game month for 7 months (run 211, system conflict in tag_enemies; C++
  built md5 b3b343c7 (dll-keep/r211), NOT swapped: window after ~17:26).**
  Chantedink 259-12..260-12: df-ai.log "Ordering squad Ingish's Squad to
  kill Agitated Raven: hostile flier over the fort" 92 and "crossbow squad
  35 lets go of Agitated Raven ... out of range" 85 in the last 12000
  lines (18-28 a month), the pair every ~2 game days. One raven (unit
  22422, wild, agitated, flier, not reachable) roams the whole map 6-17
  levels above the surface (let-go spots 90,74,188 / 2,95,188 /
  95,92,181): it comes over the yard, the take test passes, it flies off,
  the keep test (55-tile box, 15 range) drops it. Not take/keep flicker in
  one pass; the bird really leaves. Squad 35 was off duty with 0-1 bolts
  per member, so the orders did nothing. Raven harm now small (gamelog
  last 104k lines: 454 raven lines, most in 259 spring/summer when it
  fought planters and a messenger; ~10 "Interrupted by a agitated raven"
  pickup/haul cancels). Changed (military.cpp): an ordinary flier (no
  CAN_LEARN, not a great danger) a crossbow squad let go of as out of
  range is not re-ordered as "hostile flier over the fort" or "agitated
  creature over the fort" for 7 game days unless it attacks a dwarf
  (flier_cooling; the "attacking citizen" branch is untouched). Probe
  after the swap: raven order lines per game month 18-28 -> ~4 (a cycle
  per week at most), and any raven attack still ordered at once.
  Run 213: still not swapped (window 17:29). Raven orders 261-04 9, 05 54,
  06 8 (to 06-04). Its harm rose: gamelog 6820 lines after byte
  1706830000 hold ~60 "Interrupted by a agitated raven" cancels (pickup
  equipment 24, store item 19, sleep/drink/give water/pasture 13): the
  bird now flies low over the fort. The cooldown only stops useless orders;
  if the interruptions stay this high after the swap, the next lever is
  getting a crossbow squad WITH bolts and on duty to it (squad_has_bolts).
  Run 214: SWAPPED 17:4x (laptop md5 b3b343c7, Planning complete 8, no
  crash, unpaused, load ~261-09-07). There are now THREE wild agitated
  ravens (units 22729/22730/22731, z177-191) plus a tame one (civ 13);
  22422 is gone. After the load: 4 "hostile flier" orders and 4 let-gos
  (09-08..09-10, one cycle per bird as expected), then none to 09-15 (was
  one every ~1-2 days); one legit "dangerous creature close to a Farmer"
  order 09-14 (cooldown exempt by design). Probe next run: raven order
  lines per game month (261-05 had 54) -> about 4 per bird. Harm is the
  bigger part: gamelog after byte 1707341239 (3754 lines, 75k ticks) holds
  ~110 "Interrupted by a agitated raven" cancels, the top cancel source
  (store in barrel 39, pickup equipment 17, store in bin 9, sleep 7...).
  Next lever (C++, next window after ~23:45): someone who can actually hit
  them (a crossbow squad with bolts on duty; squad 35 has 0-1 bolts).
  Run 215 (261-375k): CONFIRMED for the order churn: "hostile flier over
  the fort" orders 2 in 261-10 and 3 in 261-11 (to 11-11) for three wild
  ravens, was 54 in 261-05 for one; let-gos 3 and 5. The harm is NOT
  fixed (cooldown never aimed at it): 199 "Interrupted by a agitated
  raven" cancels in 20033 gamelog lines after byte 1707341239, still the
  top cancel source -> Open 50 (nobody carries bolts).


- **The chute hatch opened on rotten loads with up to 13 dump trips in
  flight (run 212, system conflict: dfai-pit's rotten cap (run 208) vs
  the dump stream; Lua dfai-pit DEPLOYED ~15:5x). CONFIRMED run 213.**
  Before: 8 opens in 261 with fl 13, 0, 11, 9, 4, 3, 7, 0 (all forced at
  held=4), "Dump item: Drop-off inaccessible" 232 in 53158 gamelog lines
  (11-51 per 5000). Changed: past ROTTEN_HOLD a rotten load waits up to
  12 passes for <= 2 trips in flight. Run 213 (261-171798): all 8 opens
  since the deploy had fl 2, 0, 2, 0, 0, 1, 0, 1 (held 0-7, never the
  12-pass limit); Drop-off cancels 7 in the 6820 gamelog lines after byte
  1706830000 (6 then 1 per 5000; was 11-51); 0 dwarf deaths in 261.
- **Inputs stuck in other workshops: ash and fuel bars sat in the wood
  furnaces while the asheries waited (run 210, system not doing its job;
  Lua dfai-declutter DEPLOYED ~13:05).** Chantedink 260-252k: wood
  furnaces 14522/13304 held 31 ash + 42 charcoal (35-37 items each),
  smelters 54 coke; no ash, coal or potash bar lay on any stockpile
  (r210o.lua), though every bars pile takes all 5 other mats and the
  level-0 pile 14735 (49 tiles) is empty and reachable. DF posted
  StoreItemInBin jobs for them (r210v.lua, 3 samples) and nobody worked
  them; dfai-declutter only hurried shops at 75+ (CLUTTER). The asheries'
  MakePotashFromAsh/MakeLye jobs (BAR mat 9) sat unworked with no item
  attached: 0 potash completions in ~3 game months. Changed: declutter
  also hurries (first, inside CAP 25) store jobs whose goods match an item
  type/material a waiting unfilled job at ANOTHER shop needs, and coal
  while a non-magma furnace job waits; status shows an "inputs:" part.
  First passes: 12 hurried, 2 ash bars in haulers' hands; by 260-270358
  (26 hurried, "fuel wanted" on) potash #14214 4 -> 2 left (the first
  potash in ~3 game months), but ash in the furnaces 30 -> 32 (still
  produced) and the furnace store jobs sampled idle again. Probe: ash in
  furnaces 30 -> 0, potash order amount_left 13 -> falling, "Make potash
  from ash" completions in the gamelog, coal bars on stockpiles > 0
  (r210o.lua / r210e.lua / r210t.ps1).
  Run 211 (260-368k..372k): CONFIRMED -> Done. Potash is made again:
  gamelog "Make potash from ash" 4 completions (7, 5, 5, 5) and "Make lye"
  2 since the fix (0 potash in the ~3 game months before it); 12 potash bars
  sit in the asheries, the old orders finished and new #14333 is 6 of 26
  in; declutter has hurried 195 input store jobs in all. Ash inside the
  wood furnaces still reads 42 (6 ash bars in haulers' hands): the
  furnaces make ash faster than the asheries use it, not a stall.

- **Lye/potash orders placed daily and trimmed to 1 the same pass (run
  207, system conflict inside Stocks; C++ built md5 0e9f0cb3
  (dll-keep/r207, carries r206 + r203), NOT swapped: window after ~11:26).**
  Chantedink 259-10-04: df-ai.log last 30000 lines hold 287 "held ... need
  ash", 157 "released", 117 "trimmed ... #N 10 -> 1" lines and 60 Make
  potash + 56 Make lye add_manager_order lines; live 21 one-time lye/potash
  orders at amount_left 1 (+ #14170/#14171 held at 11/10) against 22 free
  ash; the 2 asheries finished 15 in ~10000 gamelog lines. queue_need
  clamped each new order to the FREE ash (22) and never saw the ~44 already
  owed, so the hold trimmed each new one to its 1-unit budget. Changed:
  `Stocks::input_owed` (amount_left of every one-time order of the hold's
  kind, held or not, plus active repeating ones) is subtracted from the
  free count in queue_need's input clamp for held inputs (ash, logs,
  fuel); the reason text says "N owed to open orders". Dry run from the
  live numbers: ash 22 free - 44 owed = 0 -> no new lye/potash order until
  the backlog drains. Probe after the swap: 0 new "Make lye" / "Make
  potash" order ids while one-time ones are open, "trimmed ... need ash"
  lines ~0, open one-time lye/potash orders falling from 23.
  Run 209: SWAPPED 11:26 (window opened 11:26, right after the 11:21
  quicksave; no invaders on the map then: 3 foes = pitted goblin + 2
  demons). Laptop md5 0e9f0cb3 = local build, Planning complete still 8,
  no new crashlog, clock moving. Carries r206's C++ stone budget too (see
  the stone item). At load (260-150914, r209l.lua): one-time MakeLye 2
  orders / 2 left (newest #14245), MakePotashFromAsh 4 / 13 left (newest
  #14244); 0 lye/potash add_manager_order and 0 hold lines in ~1.5 game
  days after the load (too early to judge; a siege started 110 ticks
  after the load). Probe next run: newest lye/potash order id still
  <= 14245, "trimmed ... need ash" ~0.
  Run 210 (260-244k..268k): churn part HOLDS: newest lye/potash order
  still #14245 and 0 hold/trim/release lines for ash in the fort's
  df-ai.log slice since the load (~3 game months; was ~560 per 30000
  lines). But the open orders did not drain: potash 4 orders / 13 left
  and lye 2 / 2 left, same as at the load, and the gamelog shows 0 potash
  and 1 lye completion since "Loading Fortress". Cause (not this fix's):
  30 of the 32 free ash bars sat inside two wood furnaces with idle store
  jobs, out of the asheries' reach -> see Waiting "Inputs stuck in other
  workshops". Keep waiting for the orders to drain once ash moves.
  Run 211: CONFIRMED -> Done. df-ai.log "need ash" hold/trim/release lines
  by month: 259-06..260-04 4-68 a month, 260-05 6 (all before the 05-14
  load), 0 since; new lye/potash orders only after the old ones finished
  (1-3 a month: 260-08 1, 09 3, 11 2).

- **Siege 260-05-14 review (was Open 48, run 210: no system fault found;
  run 209's "3 civilians died" was WRONG).** The siege is over (1 free
  invader left = the pitted goblin). Own dwarf deaths 151135-158082: 37,
  all outdoors; invader-side deaths 121 (r210a.lua incidents to 200000):
  the fort won. All 37 dead were squad members: 36 carry a FORMER_SQUAD
  hf link (living: 30/124 soldiers, 3/27 civilians), the Planter /
  Farmer / Fish Dissector / Doctor were soldiers whose profession shows
  their civilian trade (52 living soldiers are "Planter"). Dead units read
  squad_id -1, so the squad must come from the hf link. Where: the open
  surface yard round the trade depot (26-30,19-23,175) and a surface glass
  furnace; Chantedink has no curtain wall, so defense_min/max are unset,
  outside_defenses() is false and invader_close() (within 10 tiles of a
  citizen) sent every invader to the murder ball at 05-14:1092, 67 ticks
  after the alert (1404 orders in one pass, all "marauder (murder ball)"),
  exactly the owner's rule; "holding the gate" only means something with a
  wall. Stance flipped to "clearly outnumbered" at 05-16:0690, alert lifted
  05-20:0325, stand down 05-20:0825. "Dropped weapon ... in someone else's
  hands" (11 lines) = weapons held by goblins after soldiers fell (correct
  path; one weapon sat in two uniforms). Safety burrow does not cover the
  yard (by design: indoors only). Nothing to change; the old-world lines
  in the same df-ai.log (00260-06..09 of another fort) nearly misled this
  review - slice by the last Planning complete line.

- **Brewing starved: df-ai counted the empties on tavern booze piles as
  unusable (run 203, system not doing its job, fort harm; C++ built md5
  4eca736f (dll-keep/r203, also carries r199b's plain-stone hold), NOT
  swapped: window after ~05:19; SWAPPED run 204 at 05:2x).** Chantedink drink fell ~8300 (250) ->
  2700 (255) -> 1249 (258-284k) for 166 dwarves (history.json), food
  ~70000. df-ai.log 257-10..258-09: "held/released/trimmed order(s) that
  need an empty barrel or pot: only 4-19 in reach" 30-55 lines a game
  month, every brew order cut to that. Live census (r203e.lua): 99 empty
  unclaimed barrels + 46 pots in reach lie on the three taverns' booze
  piles (14920 74+38, 14956 19+6, 13183 6+2), 5 elsewhere.
  Stocks' free_food_storage skipped ANY loose item in a location zone (an
  old, unconfirmed observation about one barrel on a tavern floor), so all
  145 read unusable. DF does take them: brew job 8136301's barrel
  1597709 lay on pile 13183 inside tavern loc 2 and was carried to the
  still within ~2000 ticks. Changed (stocks_forge.cpp): the location-zone
  skip only applies to items NOT on a stockpile. Same build: rock mugs and
  pots (MakeGoblet, MakeTool with any rock) joined the plain-stone hold
  (df-ai's one-time mug order #13754 cancelled with the slabs). Probe after
  the swap: df-ai.log "released N held order(s) that need an empty barrel
  or pot: ~150 in reach again", brew jobs up (3 now), empties on the
  three tavern piles falling, drink (history.json) rising over game weeks,
  and no rise of "Needs empty food storage item" cancels.
  Run 204 (swap 05:2x, md5 matched, no crash, Planning complete count
  unchanged): first pass after load "released 3 held order(s) that need an
  empty barrel or pot: 144 in reach again" (was 7-10 before the swap); at
  259-10984 9 df-ai brew orders active (#14011 21 left, no longer trimmed),
  6 brew jobs (0 working), drink 1235, 139 empties + 22 full drink
  containers on location-zone piles. Gamelog byte at 259-~11000:
  1701597984. Next: drink and brew jobs over game weeks; if brew jobs stay
  ~6 with 20+ left on active orders, the limit is stills/brewers, not
  containers (count stills, BREWER labor, still occupancy).
  Run 205 (259-113379, ~100k ticks after the swap): CONFIRMED. Drink 1235
  -> 1832 (r204d.lua), 8 "Brew drink from plant (20-26) has been
  completed" in the 5999 gamelog lines after byte 1701597984, 0 "Needs
  empty food storage item" cancels, empties on location-zone piles 139 ->
  117. Remaining brew orders: df-ai #14052 20 left active.

- **[Crime] lines re-printed for every old crime at each load (was Open
  44, run 193; C++ built md5 61328102 (dll-keep/r193, carries nothing
  else new since the r192 swap), NOT swapped: window after ~21:00).**
  Population::update_crimes starts last_checked_crime_year/tick at -1, so
  the first pass after a load let every discovered crime at the site
  through as "New crime discovered" (live 256-3799: 209 discovered site
  crimes, 206 discovered before 255 = the 208 lines at the r192 load).
  Changed (population_justice.cpp): the first pass only records the
  clock (no log); conviction handling still runs. Probe after the swap:
  0 "[Crime] New crime discovered" lines in the load ticks, and a real
  new crime still logs later.
  Run 197: window open (20:53) but not swapped: 30 inactive invaders still
  on the map after the 257-01 siege; rides in r197's build (54b0d7e9).
  Run 199: CONFIRMED. Swapped 23:18 (r199 build carries it): 0 "[Crime]
  New crime discovered" lines in the load ticks (was 208 at the r192
  load).

- **df-ai.log re-printed every past death at each load (run 189, df-ai
  doing its job wrong: log noise that misleads death counts; C++ built md5
  185acef9 (dll-keep/r189), NOT swapped: window after ~14:13).** The
  df-ai.log tail (12000 lines, 253-08..254-09) held 5666 [RIP] lines in
  253 vs 27 in 254: 2808 in ONE tick at 253-09-10:1151 (the r183 swap's
  load) and 2820 at 253-11-05:1090 (the r186 load), e.g. "In the early
  spring of 177, the cavy boar ... died of old age". Population::deathwatch
  started with seen_death 0, so the first pass after any load logged every
  death event at the site, stamped with the load date: a `[RIP]` + year
  grep (the skill's own "deaths this year" recipe) counted decades of dead
  pets and dwarves as this year's. Changed (population.cpp/population_
  death.cpp): seen_death starts at -1 and the first pass only records the
  list size. Probe after the swap: [RIP] lines in the load tick = 0, and
  new deaths still log (next slaughter/old-age line after the load).
  Run 192: SWAPPED 14:52 (md5 23b0e926). Load part CONFIRMED: 0 [RIP]
  lines in the load ticks 255-09-13:1147 / 09-14:0035 (was ~2800 per
  load). Still to see: a new death logged after the load.
  Run 193: CONFIRMED -> Done: new deaths still log after the load
  (5 slaughter lines 255-11-26..12-20, load 255-09-13), 0 at the load.

- **Siege kill orders flipped order/cancel every pass (run 182, system
  conflict; C++ built, NOT swapped).** Chantedink 253-01-21..23, an ambush
  of ~160 goblins/trolls (132 soldiers, so no charge): tag_enemies gave
  murder-ball kill orders to invaders inside invader_close's box (25 tiles
  of the gate / 10 of a citizen) and cancelled them "invader still far off:
  holding at the muster point" once outside it, with no hysteresis; the
  chasing soldiers are citizens too, so a goblin and its chaser moved the
  box. df-ai.log: 2808 orders vs 558 cancels in ~1.5 game days; for one
  squad (Kel's) 29 of 130 invaders flipped 2-5 times; the same tick held
  order and cancel bursts for different invaders. Churn ended when two
  soldiers died (26231/26360: dwarves_dying latches the charge). Changed
  (military.cpp invader_keep): an invader already on a squad's kill list
  is kept (no new squads, no cancel) while a soldier is within 3 tiles, or
  it is within 40 tiles / 10 levels of the gate, or 20 / 4 of a citizen.
  Built md5 e3d9592c (dll-keep/r182, carries 175-181). Verify after the
  swap at the next siege: "Cancelling squad ... still far off" lines per
  invader (expect at most 1 flip each), count per game day vs 558.

  Run 190 CONFIRMED (first siege since the r183 swap): 254-10-18 a
  "vile force of darkness" came as an ambush, 143 invaders vs 111
  soldiers. df-ai.log 254-10/11: 3124 murder-ball orders, only 36
  "still far off" cancels in the whole siege (was 558 in 1.5 game days);
  per squad and invader 2324 pairs never flipped, 32 flipped once, 2
  read twice (two squads share the name "Urdim's Squad"). Siege won:
  48 goblins caged, 7 dwarves dead (6 soldiers on the surface, 1 lye
  maker inside), alert raised the tick the ambush showed.

- **Every food pile is full; dye plants hold a third of them (run 173,
  system not doing its job: Stocks::farmplot cloth plots; C++ built md5
  6d452b08, dll-keep/r173).** 250-185k: all 42 glob-taking food piles
  (1182 tiles) 0 free, 0 empty containers; DF posts no store job for the
  982 fat globs in butchers. Contents: PLANT 50512 units in 761 containers
  (dimple cup 20261, plump helmet 20112, pig tail 5074), dye bags 6539 (dimple
  dye 31426), tallow 14095 / fat 10277 units. `ai report`: dye 34194 / 10,
  dye_plant 4881, dimple cups 23994 with 63 of 279 summer tiles still
  planted. Cause: non-first cloth plots always took thread OR dye plants and
  the seed rule picked dimple cups when pig tail seeds ran short; a plot
  with no legal crop kept its old crop. Changed (stocks_farm.cpp): dye plants
  only while need_more(dye) and < 20 dye plants free; a plot whose list is
  empty goes fallow for this/next season ("[FARM] farm plot N left fallow
  ... nothing it may grow is needed (was MUSHROOM_CUP_DIMPLE)"). Probe
  (scratch r173p.lua): season-1/2 MUSHROOM_CUP_DIMPLE tiles 63/9 -> 0 after
  the swap; dimple cups stop rising in `ai report`. Not done: the existing
  stock (24k dimple cups, 31k dye in 6539 bags) still fills the piles; next
  step is a bounded dump/trade of surplus dye plants and dye (like the hair
  pass) so fat and harvests get room - needs a haul-load check first.
  SWAPPED 18:23 (laptop md5 6d452b08, Planning complete 8, clock moving, no
  crashlog). Acts at once: season 2 (autumn, now) dimple tiles 9 -> 0,
  season 3 63 -> 0 ("farm plot 18601 left fallow for season 3: nothing it
  may grow is needed (was MUSHROOM_CUP_DIMPLE)" + normal re-picks). Season 1
  (past) still reads 72 and is left alone by design. Seen too: plump helmet
  20760 in stock with 12 seeds (winter plump tiles 144 -> 36 by the seed
  rule): seeds only come back when plants are eaten/brewed; low, food is
  plentiful.
  Run 174 (250-282k..299k): the surplus part, Lua DEPLOYED (dfai-declutter
  food surplus pass). 1582 food containers: 138 barrels (4883 contents) and
  56 pots (2440) hold ONLY dye powder, bags of dye or dimple cups; 68 of
  146 food piles full (all 42 glob piles 0 free); 1287 GLOB items in
  workshops. Hand test: 2 pots marked dump (60 and 15 bags) were carried
  whole to the dump zone 17,17,169 within ~4600 ticks (contents went
  along). Changed: every 4th pass (~140 ms), containers on a full food pile
  (< 2 free tiles) whose whole contents are dye / dye bags / inedible,
  undrinkable dye plants are dump-marked, pots first, barrels only while
  20+ empty barrels are spare, max 6 outstanding, reserve 500 dye / 100
  dye-plant units; `dfai-declutter surplus` = dry run. First live pass: 6
  pots marked (1749 dye units), 212 candidates. Probe (scratch r174a.lua):
  glob piles' free tiles 0 -> rising, GLOB in workshops 1287 -> falling,
  dye 34289 / dimple plants 23981 units falling to the reserve.
  Run 175 (251-8060): FARM PART CONFIRMED for every season: 0 dimple cup
  tiles in spring/summer/autumn/winter (spring was 18 at run 174, the
  first season the new rule picked for). Surplus part moving: 38
  containers dump-marked in all, dye 34289 -> 27262 units, glob piles
  0 -> 2 free tiles, GLOB in workshops 1287 -> 1234; dimple plant units
  23981 -> 23906 (the pass reached plant barrels only lately). 177
  candidates left at max 6 outstanding: judge again in a few real hours.
  Run 176 (251-115k): dye 27262 -> 16141 units, dimple plant units
  22816, GLOB in workshops 1234 -> 1151, glob piles 2 -> 0 free; 6
  containers marked and waiting with 0 DumpItem jobs because Spring Break
  (holiday, 185 partying, 10.6 days left) parks hauling - not a stall.

  Run 190 CONFIRMED (255-11644): dye 16141 -> 4959 units, dimple cup
  plants 22816 -> 7213 units, GLOB items held in buildings 529 (1151 at
  run 176, a slightly different count: in_building or holder building).
  The 42 glob-taking piles still read 0 free tiles: the room went to new
  harvests and fat; reopen only if fat in workshops climbs again.

- **Caravans sold food to a fort whose food piles are full (run 176,
  system conflict: Stocks::want_trader_item vs dfai-declutter's surplus
  pass; C++ built md5 ce245dd3 (dll-keep/r176, carries run 175's melt
  fix), NOT swapped: window after ~00:23).** df-ai.log since the fort's
  plan: food bought from every caravan since 245 (~250 stacks: plump
  helmets 70 with 20000 in stock, fruit ~80, fish/turtles/lobsters ~55,
  cheese ~35) because want_trader_item said "more food is always good"
  for CHEESE/EGG/FISH/MEAT/PLANT/PLANT_GROWTH, while 68 of 146 food piles
  (all 42 glob piles) sat full and dfai-declutter dumped surplus off them.
  `ai report` 251-115k: meal 2471 / 396, food_ingredients 16372.
  Changed (stocks_trade.cpp): food is wanted only while need_more(meal) or
  free food_ingredients < 10 per dwarf (food_headcount); a new fort short
  of food still buys. Checked against today's numbers: both false, so no
  food requested here. Probe after the swap, at the next caravan (Coliricote
  comes early each year): 0 "[trade] Requesting item" lines for food in
  that trade while meals/ingredients stay over need; wood/thread/clay still
  bought.
  Run 177: superseded build r177 (md5 198de6bc) carries this fix; swap
  that one. The Ineth Iseth caravan (251-07) traded under the OLD code, so
  judge at the NEXT caravan after the swap.
  Run 178: SWAPPED 00:23 (r177 build, laptop md5 198de6bc). Waits for the
  next caravan.
  Run 189: CONFIRMED. Two caravans traded after the r183/r186 swaps
  (254-02-01: 12 requests, 254-07-27: 20): 0 food items requested (wood,
  clay, thread, yarn, bars, weapons only) vs 119 food requests in 251-252.

- **Melt orders placed and trimmed twice a game day for 5 game months (run
  175, system conflict: Stocks queue_use(goblinite) vs trim_melt_orders;
  C++ built md5 ae36c3c6 (dll-keep/r175), NOT swapped: window after
  ~00:23).** df-ai.log (current fort, after Planning complete line
  3121477): "add_manager_order(22-24) Melt a metal object" 262 times in
  250-01..05 (52-56 a game month, 0-2 a year before), each followed the
  same day by "trimmed melt orders to the 2-5 melt-designated item(s) in
  reach: #N 24 -> 0" and "removed runaway order". Cause: the goblinite
  stock summed STACK units (find_item_info default_count) while the trim
  counts items; one melt job takes one whole item (wiki Melt item: "Ammo
  (full stack of 25)" is one melt), so 2-5 designated bolt stacks read
  22-24. Changed (stocks_find.cpp): goblinite counts 1 per item. Live now:
  0 melt-flagged items, 0 melt orders (the churn stopped at 250-05-25 when
  the stacks were melted). Probe after the swap, at the next melt marks:
  no "trimmed melt orders" line the same day as an add_manager_order Melt
  line, and the order amount = the designated items in reach.
  Run 176: superseded build r176 (md5 ce245dd3) carries this fix too;
  swap that one.
  Run 177: superseded again by r177 (md5 198de6bc).
  Run 178: SWAPPED 00:23 (laptop md5 198de6bc). Waits for the next melt
  marks.
  Run 189: CONFIRMED. Melt order #13427 added 254-09-18 for 3, with 3
  items in ANY_MELT_DESIGNATED, and no "trimmed melt orders" line after it
  (was 262 add/trim pairs in 250-01..05).

- **Room value monitors stuck at "(smoothing)" for good: no room ever
  engraved, guildhalls/temples under value, guilds re-petition every ~10
  days (run 177, system conflict inside Plan::smooth; C++ built md5
  198de6bc (dll-keep/r177, carries runs 175/176), NOT swapped: window
  after ~00:23).** df-ai.log since the fort's plan: ~10900 "rejecting
  petition to construct a guildhall/temple ... no remaining space" lines,
  110-186 a year since 174, from 3 guilds (PLANTER, CRAFTSMAN, FARMER) and 2
  religions (deities 37/36); 16513 agreements in the world, the newest 4000
  all rejected Location petitions. Every petition is for a location that
  already EXISTS at our site, built by df-ai when it accepted them in
  171-173, but at tier 0 (location_value: craftsman 1594, planter 1019,
  farmer 1501, temple 1666; established = 2000). Copied plan (autosave 3,
  22:42): all 16 monitor_room_value tasks (5 locations + 11 noble rooms)
  read "room value is N too low (smoothing)". Live: those halls are 169 of
  169 tiles smooth, 0 marks, 0 jobs in the box; the fort had 2 SmoothFloor
  jobs elsewhere. Cause: Plan::smooth set all_already_smooth = false for
  ANY Smooth/Detail job in the fort, so in a busy fort no room ever passed
  the smoothing step to engraving. Changed (plan_smooth.cpp): only a job on
  one of the room's own tiles counts. No live rejection thoughts found
  (0 Rejected/IgnoredGuildhallPetition emotions in living citizens), so the
  cost is unmet guild needs, log noise and agreement bloat, not stress.
  Probe after the swap (scratch r177v.lua + a copied plan): monitor tasks
  move from "(smoothing)" to "(engraving)", DetailWall/DetailFloor jobs
  appear in the halls, location_value rises; then whether DF stops the
  petitions once a hall reaches tier 1. If engraving is not enough (917
  needs +1480), the "TODO: build statues" step is next.
  SWAPPED run 178 00:23 (laptop md5 198de6bc, Planning complete still 8,
  the swap's own save loaded with no crash, clock moving). ACTS at once:
  251-368934 the fort has 998 DetailWall/DetailFloor jobs (0 before), 860
  of them in 6 of the 7 guildhall/temple zones (169 each = whole rooms; the
  tier-1 temple 0, the 520-value guildhall 15). Values before the engravers
  work (251-343k): 1594 / 1876 / 1666 / 520 / 1019 / 1501, temple 0 at
  4083 tier 1. Next: values rise and petitions stop for halls reaching
  2000; also watch that 1000 queued engrave jobs don't starve other stone
  work (masons/engravers) or FPS.
  251-376794 (~8000 ticks later): OUTCOME MOVED: Brushed Glutton 1594 ->
  6714, Walled Father 1876 -> 2096, Splattered Zealot (15) 1501 -> 4011 (all
  three now tier 1), Mucous Cook 1666 -> 1916, Ominous Sack 520 -> 1000,
  Splattered Zealot (8) 1019 -> 1159; 444 smooth/detail jobs left. Still to
  see: the "rejecting petition" lines stop (or thin out) for the halls now
  at tier 1, then move to Done.
  Run 179 (252-77k..85k): VALUE PART CONFIRMED: all 7 halls/temples at
  tier 1 (2570-7056; the 520 ranger hall -> 2570). PETITION PART FAILED:
  "rejecting petition" lines went on at the old rate (251-10..252-03: 7, 7,
  5, 13, 7, 4 a game month; 6 a month before), every one asking tier 1 for
  a profession/deity whose hall is now tier 1 (FARMER guild 106 x14,
  PLANTER 108 x23, CRAFTSMAN 105 x7, religions 36/37 in the last 60
  agreements). Cause: plotinfo.continuing_agreement_id is EMPTY - the
  171-173 accepted agreements (5702-5708) were dropped unmet (tier 0 for a
  year; no flag), and a guild with no open agreement keeps petitioning;
  df-ai's answer_location only looks for a free PLANNED room, so it
  rejected them all. Hand test (same steps as approve()): FARMER petition
  16570 accepted at 252-83629 -> by 252-85484 DF had removed it from
  continuing_agreement_id and set convicted_accepted (= fulfilled; the old
  106/137 craftsman agreements carry the same flag). Changed (C++
  population_occupations.cpp answer_location + existing_location): a
  petition for a guildhall/temple that already stands at the asked tier is
  accepted (DF fulfils it); one under value is accepted only when its
  df-ai room can be raised (required_value + monitor_room_value task);
  else the old planned-room path. Built md5 b108cad7 (dll-keep/r179,
  carries 175-177), NOT swapped: window after ~06:26 (state.json
  last_swap + 6 h). Probe: FARMER petitions stop after 252-83629 (hand
  test, before the swap); after the swap "accepting petition ... already
  stands at tier" lines, 0 "rejecting petition" for these 5 parties, and
  continuing_agreement_id empties again within a few thousand ticks
  (fulfilled, convicted_accepted).
  Run 180 (252-201k..212k): the hand test DISPROVES "accepting stops it":
  after 16570 was fulfilled the FARMER guild petitioned 10 more times
  (252-104660..205460), same tier 1, the rate unchanged. Real difference
  found: worldgen guilds carry an `ab_profile` entry on their site link
  ({id = their GUILDHALL, residence + headquarters}; religions {TEMPLE,
  place_of_worship}); our 5 guilds (105-109) have NONE, and religions 36/37
  have no site link to our site at all. df-ai's Plan::create_location makes
  halls without that tie, so DF never counts them as the guild's. Guild 107
  (prof 10, hall 7) and 109 (prof 61, no hall) don't petition (member
  count?). Live test: ab_profile {15, residence+headquarters} added to
  guild 106's site link at 252-208024 (the last FARMER petition was 205460;
  FPS 9 so few ticks this run). Changed (C++ population_occupations.cpp
  link_guild_to_hall, called when a guildhall petition meets an existing
  hall): ties the guild the same way, logs "tied guild #N to its guildhall".
  Built md5 49af129d (dll-keep/r180, carries 175-179), NOT swapped (window
  ~06:26). Probe next run (r180p.lua): no FARMER (e106) petition after
  208024 while CRAFTSMAN 105 / PLANTER 108 go on = the tie works; then the
  swap ties those two on their next petition. If FARMER keeps coming, take
  the tie out (erase the ab_profile entry) and look elsewhere. Religions
  (need a new site link + place_of_worship) only after the guild result.
  Run 181 (252-320184): the tie CHANGES what DF sees but not the rate:
  guild 106 asked tier 2 (grand guildhall) in all 9 petitions since the
  tie (252-210260..317060; tier 1 before), the untied CRAFTSMAN 105 /
  PLANTER 108 still ask tier 1; rate ~9 per 100000 ticks, as before. So
  repeat petitions are DF's own pace while a guild wants more; the tie
  stays (ab_profile {15} still on e106). Risk found in the r180 build:
  it would ACCEPT those tier-2 petitions (raise to 10000) though df-ai
  only smooths/engraves (best hall 7056; values now 2570-7056), so the
  agreement would be abandoned after a year with an unhappy thought (0
  rejection/abandon thoughts in living citizens now). Changed
  (population_occupations.cpp answer_location): a petition above the
  tier of an existing location is rejected with "cannot raise a room to
  tier N", never accepted or re-planned. Built md5 589e520d
  (dll-keep/r181, carries 175-180), NOT swapped (window ~06:26). Probe
  after the swap: "tied guild #105/#108" lines at their next petitions,
  then their asks move to tier 2 and get the new reject line; 0
  AbandonedGuildhallAgreement thoughts. Religion tie: skipped (same
  outcome expected: tier-2 asks we'd reject). Then move to Done; the
  remaining petition lines are DF's pace, noise only.
  Run 189: DONE. After the r183 swap: "tied guild #108 to its guildhall
  #8" (253-10-02) and temples accepted at tier 1; every petition since
  asks tier 2 and gets "cannot raise a room to tier 2" (254: 2-7 a game
  month, DF's pace as expected); 0 Abandoned/Rejected petition thoughts in
  living citizens.

- **dfai-build's memorial hall dig sits at 0 of 45 for 18+ game days (run
   187, system not doing its job).** Chantedink build-15, box 23..27,67..75
   z168, door 28,71 (MineralWall, visible) beside corridor 29,71 (reachable).
   253-t380459 and t402910: 45 box tiles designated but hidden, 3 Dig jobs
   in the whole fort (door 28,71 do_now false; 28,70 and 28,72 do_now
   true), none taken; 8 citizens hold MINE (skill 0-4, none carrying a
   pick, all hauling: StoreItemInBarrel), 52 free picks in reach;
   `autolabor list` says the plugin is not enabled in legacy mode. Next:
   why no miner takes a reachable Dig job (pick pickup? work details vs
   labors on DF 53? another script's burrow?); compare with the last dig
   that DID progress. Ghost-watch's outside slabs cover the dead meanwhile.
   Run 188 (254-140153..177330): the dig MOVES now, 3 -> 39 of 45 in this
   run with no change of ours: the door 28,71 and its flank tiles were dug
   meanwhile, which uncovered the box (hidden tiles get no Dig jobs). Cause
   of the stall: 1 of 8 MINE citizens carried a pick (21167); the other 7
   never fetched one of the 50 free picks in reach, always on other do_now
   work (DFHack prioritize: ~50 StoreItemInBarrel do_now hauls). Hand tests,
   all undone: specialist flag (flags4.only_do_assigned_jobs) on 4 miners,
   HAUL_* off on 2, MINE off/on on 2: none of the pickless ones dug or
   fetched a pick. dfai-toollabor's daily pass later handed 1 pick to an
   idle new miner (21263). Lever left = hand picks to busy miners too
   (moves an item into a hand: RALPH Q19, owner's call). Downgraded to
   watch; reopen if a dfai-build dig sits at the same count for 10 game
   days with the box uncovered.
  Run 189: DONE, `dfai-build status` reads "15 rooms built on order"
  (the hall finished). Q19 (picks for busy miners) stays open for the owner.

- **Engraved memorial slabs sat in storage while their dead rose as ghosts
  (run 187, system not doing its job; Lua).** Chantedink 253-12: Uzol
  "Papersword" (Poet, died of thirst at the swallow wave) rose as a ghost
  and scared Edem "Lancerrhymed" (Swordmaster) to death (incident 27035,
  SCARE, t368861); his slab was engraved and the ghost put to rest only
  after. ghost-watch then: 78 dead without a slab set, 13 engraved slabs
  "waiting for a spot" (no hall spot; the new memorial hall build-15 at
  23..27,67..75 z168 dig 0 of 45: door dig job 28,71 untaken, 8 MINE-labor
  citizens hauling, 52 free picks), and set_slabs only put a GHOST's slab
  (or holiday slabs) outside. Changed dfai-ghost-watch.lua set_slabs: also
  the slab of any dead whose body lies in no coffin goes on open ground by
  the gate when no hall spot is free (owner Q3 "slap them outside if
  necessary"); coffined dead still wait for a hall; ranked ghost > no coffin
  > rest. Live: deployed ~08:50; by 253-t402910 218 of 219 Slab buildings
  built (200 before: 18 new by the gate, 23..31,31..38 z175), 1 engraved
  slab left loose. Probe: `dfai-ghost-watch status` "dead without a memorial slab"
  falls from 78; own-civ SCARE deaths 0 for a game season. The stalled
  memorial hall dig is Open item 43.
  Run 188 (254-140153): CONFIRMED. `dfai-ghost-watch status`: "No ghosts.
  Every dead dwarf of the fort has a memorial slab set" (78 -> 0); own-civ
  deaths since 253-t402910: 0 SCARE (3 tame animals of old age only),
  ~140000 ticks (about 1.4 game seasons).

- **Riderless invader fliers over the yard: 33 citizens died of thirst
  beside 5800 drinks (run 183, two systems missing each other; C++ built md5
  6f7f30c0, dll-keep/r183, NOT swapped: invaders on the map).** Chantedink
  253-03..05: 11 giant cave swallows (goblin mounts, civ 19, active_invader /
  marauder, walk group 0) circled at z183-192 over the yard after the 253-01
  ambush. 130 of 158 citizens stand on `outside` tiles; every one who saw a
  swallow dropped its job: last 3 MB of gamelog 302 "Drink: Interrupted by a
  giant cave swallow", 1036 Pickup equipment, 118 Fill waterskin, 81 Give
  water. 33 own-civ THIRST deaths 253-t76885..126499, 52 thirsty at t127029
  (55 citizens on FleeFromOpponent, all outside, 0 in Safety; Safety holds
  4726 drink units). Why no system acted: hostile_flier_over_fort skips
  invaders/marauders; the danger scan needs canWalkBetween (air = group 0),
  so civilian_alert never got danger; the invader branch counted them
  "still far off" (invaders_far) and battle stations / stand down flipped 12
  times in 253-02..05 with every squad mustered OUTSIDE at the gate. Changed
  (military.cpp invader_flier_out_of_reach + over_fort_yard: an invader
  flier no squad can reach or shoot sets flier_threat (alert) when over the
  yard, cancels its kill orders, no invaders_far; population_military.cpp
  safety_drink: no drink break while the Safety burrow holds free drink >=
  citizens). A Lua stopgap that raised the alert by hand was tried 06:12 and
  REMOVED at 06:17: df-ai lifted it every ~500 ticks ("danger gone", alert
  up ~20% of samples), i.e. a new conflict with no sheltering seen.
  Probe after the swap: df-ai.log "invader flier no squad can reach or
  shoot" once per swallow; civ_alert_idx 1 held while they circle (no "danger
  gone" / "drink break" flips); "Drink: Interrupted by a giant cave swallow"
  per 1000 gamelog lines falls to ~0; thirsty count falls; no new THIRST
  [RIP]. Swap blocked by the "no swap while invaders are on the map" rule
  (the swallows may never leave): RALPH Q18 asks the owner.
  Run 184 (253-t258349): 98 own-civ THIRST deaths in 253, 92 citizens, 26
  thirsty, 5481 drink units. 70 of 92 citizens are SOLDIERS on 15 squads'
  muster MOVE order to the gate 27,33,175 (outside), 54 with no job; the
  swallows are now marauder only (active_invader false; the fix's branch
  takes both). battle_stations re-adds a muster order to any squad without
  one, so no Lua lever holds. Swap still blocked; second ping sent.
  Run 185: owner said "Yes swap" (Q18); swapped 07:34 (md5 6f7f30c0 on the
  laptop, Planning complete count unchanged, clock running). df-ai.log
  253-09-11: "invader flier no squad can reach or shoot" once for each of
  9 swallows, "civilian alert, everyone into the Safety burrow", "33 of 92
  ... no drink break". Probes t281494 / 289079 / 298484 / 300739:
  alert 1/1/1/1, thirsty 24/22/10/8, citizens outside 75/37/55/32, squad
  MOVE orders 0/0/17/18. "Drink: Interrupted by a giant cave swallow" per
  1000 gamelog lines: 20.6 in the 2.9 MB before the swap, 8.6 in the slice
  07:41-07:46. THIRST deaths since load: 3 (t280375, 280810, 287295), none
  in the 13k ticks after. Left open: the muster came back ("7 invaders
  approach" 253-09-18, stand down 09-26) as swallows dropped to z181-187
  and drifted to the map edge (new Open item). Keep watching thirsty and
  THIRST [RIP] next run; move to Done if no new thirst death.
  Run 186 (253-t343550): DONE. No own-civ death of any cause after
  t287295 (56k ticks); THIRST deaths since the swap stay at the 3 already
  dry; 0 thirsty, 0 hungry, 86 citizens; alert held until the swallows left
  ("danger gone" 253-10-01).

- **Farm plots took a crop with 0 seeds when their tiles held last
  season's plants (run 164, from item 15; C++ built md5 ee583114
  (dll-keep/r164, carries r163), NOT swapped: window after ~10:19).**
  Gamelog (43405 lines after byte 1643500000): top cancel "Plant seeds:
  Needs pig tail seeds" 51, 40 of them within 80 lines right after
  "Spring Break! is over" (line 4662; run 157 saw the same burst after
  the 246 one). Both holidays start on a season's first day (Hematite 1,
  Moonstone 1) and park PLANT labor for 28 days, so last season's crops
  stay unharvested in the plots. Stocks::farm_seed_need_of counted EVERY
  planted seed as covering a tile, so a plot full of old crops read need 0
  and kept/took a crop with no seeds (`left >= 0`, keep rule `need == 0`);
  once harvested, each tile posted a doomed PlantSeeds job. Live
  (247-287244, autumn): dimple cup 8 plots, 56 own + 16 old-crop tiles, need
  read 0, 0 free spawn; pig tail 3 plots, 2 own + 8 old, need 17 (real 25),
  15 free. Changed: farm_seed_need_of(bld, season, pid) counts only seeds
  of that crop; the picker judges each candidate by its own need. Probe
  after the swap: "Plant seeds: Needs" cancels in the ~200 gamelog lines
  after the next holiday end (Spring Break 248, ~40 before) and per 10000
  lines between; r164p.lua (scratch) per crop need_new vs free seeds. The
  Harvest Fest 247 end (old plugin) is the before-number.
  Run 165: before-number taken: 0 "Plant seeds" cancels in the ~18800
  gamelog lines after "Harvest Fest! is over" (winter: little planted),
  vs 40 after Spring Break 247. Spring Break 248 starts Hematite 1 (248
  tick ~100800) and ends ~134400; compare there.
  Run 167: SWAPPED 10:22 (md5 88d99558). Spring Break 248 ended under the
  old plugin; the next holiday end is the probe (Harvest Fest 248 end).
  Run 168: Harvest Fest 248 ended (new plugin): 0 "Plant seeds" cancels
  in the ~12800 gamelog lines after it (0 in the last 3 MB at all); but the
  247 Harvest Fest end was 0 too (winter), so this proves little. The real
  probe is the Spring Break 249 end (247's had 40 within 80 lines).
  Run 170: CONFIRMED (weakly). Spring Break 249 ended (gamelog "Spring
  Break! is over" ~18200 lines before the end of the 12 MB window, new
  plugin): 0 "Plant seeds: Needs" cancels after it, vs 40 within 80
  lines after Spring Break 247. Caveat: the 248 one (old plugin) also had
  0 (only 1 "Too depressed"), so the burst may need conditions that
  didn't recur. Moved to Done; reopen on a post-holiday burst.

- **(was Open 42) 2958 "has become a <profession>" lines: soldiers flip
  Planter <-> Hammer Lord (run 169, CLOSED: DF's own duty display, not a
  conflict).** A 40-tick watcher of every citizen's `getProfessionName`
  (249-119684..136279) saw 0 changes mid-month and 73 in ONE tick at the
  month turn (134410, month 3 -> 4): squads 37/41/45/49 (trained months
  3/7/11) went off duty and took their civilian profession, squads
  34/38/42/48/50 (months 0/4/8) went on duty and showed their military one.
  `u.profession` itself never changes (PLANTER stays; the military title is
  derived from on-duty state). schedule_training's rotation (each squad trains
  every 4th month, `m % groups == group`) gives 2 flips per soldier per 4
  months, ~80 lines per month turn, plus 2 per battle stations/stand down;
  gamelog bursts sit exactly on month turns (squad 36, months 2/6/10: Avuz
  Wrestler at the month-2 turn, Planter at the month-3 turn). No df-ai labor
  or draft writes involved. Harm: a soldier going on duty drops his current
  job once a month (by design of the owner's rotation). Nothing to change.

- **Dye cloth orders placed daily and trimmed the same day (run 165,
  system conflict inside Stocks; C++ built md5 20d4ff64 (dll-keep/r165,
  carries r163/r164), NOT swapped: window after ~10:19).** df-ai.log
  247-03..248-01: 59 "add_manager_order Dye cloth" (5-10 each), 95
  "trimmed order(s) that need undyed cloth" (5 -> 1 the same game day),
  74 held / 73 released; live 16 open one-time DyeCloth orders, 27 left,
  2 jobs, 0 worked. Two counts of the same thing: the surplus path
  (WatchStock cloth_nodye 10, queue_use) counted every free undyed whole
  bolt, 171 of them lying fresh on looms (DF never gives a bolt in a
  building to another workshop's job), while hold_input_orders
  (undyed_whole_bolt) counts only bolts not held by a building: 35 in bins,
  5 in jobs. Changed: the cloth_nodye stock skips bolts held by a building
  unless in a job (stocks_find.cpp), the same rule as the hold. Expected:
  count ~40 -> wish (40-10)/4 = 7 < 27 queued, so no new order until the
  open ones run down. Probe after the swap (from the second game day):
  "add_manager_order(N) Dye cloth" lines per game month ~6 -> <= 1 and
  "trimmed ... undyed cloth" ~10 -> ~0; open DyeCloth orders 16 -> a few
  (scratch r165c.lua). The 1000 bolts on workshops are Open 40.
  Run 167: SWAPPED 10:22 (rebuilt HEAD md5 88d99558, dll-keep/r167, with
  runs 163/164); the swap save crashed on load, the game came back on
  autosave 3 at 248-258434 with this dll (FIX_PLAN 41). Before-numbers at
  248-245k: 16 open DyeCloth orders, 31 left, 11 active; df-ai.log line
  3481332 = the load. Judge from 248-08-22 on.
  Run 168 (248-370k): CONFIRMED. df-ai.log "add_manager_order ... Dye
  cloth" 248-09..12: 1 (was 4-19 a month in 247-248); "trimmed ...
  undyed" 0 since 248-08 (was 4-31 a month); open DyeCloth orders 16 -> 2
  (4 left, 1 active). Undyed whole bolts: 190 held on workshops (item 40),
  14 in bins, 10 in jobs.

- **23 owned bedrooms with no bed, no zone and no furnish task; every load
  asked the empty plan for 191 bedrooms (run 163, system not doing its job,
  C++ built md5 51dbeed3 (dll-keep/r163), NOT swapped: window after ~10:19).**
  df-ai.log: "[ERROR] AI can't getbedroom" 191 at ONE tick (247-02-13:0774,
  the 04:19 swap's load; same burst at every load: 241, 242, 244, 245) plus
  "no free barracks" 101: AI::startup ran pop.update_citizenlist (game
  labors) BEFORE plan.startup, so Plan::new_citizen looked every citizen up
  in an empty plan. Live (247-161k): 101 adult citizens own a Bedroom zone,
  85 don't (66 soldiers, 19 civilians). Copied autosave-3 plan: 132 bedrooms,
  all finished and owned; 23 of them (owners all living citizens, e.g. unit
  17421, 13397, 10568) have bed bld_id -1, zone_id -1 and NO furnish task,
  while 32 free beds sit in stock and a keep-10 bed order exists. checkroom
  only re-queued furniture whose building vanished (bld_id set), so a room
  left with bld_id -1 and no task stays bare forever. Changed: ai.cpp fills
  the citizen list after plan.startup (getbedroom then finds each owner's
  room and furnish_room re-queues it); plan_task.cpp checkroom re-queues any
  non-ignored furniture of an OWNED bedroom/nobleroom with bld_id -1 and no
  furnish task (log "refurnish N missing piece(s) ... in bedroom (owned by
  ...)"); unowned (freed) bedrooms stay bare as before. Probe after the
  swap: "can't getbedroom" at the load tick ~62 (the citizens the plan has
  no room for) not 191; refurnish lines; then Bedroom zones assigned
  115 -> ~138 and adults without one 85 -> ~62 (scratch r163b/r163z.lua,
  plan rooms r163q.py). The remaining ~62 (mostly soldiers) are a plan
  capacity question, not this bug.
  Run 167: SWAPPED 10:22 (md5 88d99558), load at df-ai.log line 3481332
  (248-08-20). "can't getbedroom" at the load tick 191 -> 54 (now logged
  after the plan load, as intended). Within ~5000 ticks: Bedroom zones
  117 -> 122 (assigned 115 -> 120), built beds 306 -> 321, adults without
  a bedroom zone 81 -> 75 (pop 181 active: captains off-map after the
  load). No "refurnish" line yet (startup's getbedroom re-queued them
  first). Re-probe r163b/r163z.lua next run for ~62 without.
  Run 168 (248-370k): CONFIRMED. Adults owning a bedroom zone 120, without
  60 (was 85 before the swap; the ~62 the plan has no room for, mostly
  soldiers); 56 "refurnish" lines in df-ai.log since the swap.

- **Livestock starving (was Open 13, run 16) CONFIRMED run 165.** 0 tame
  HUNGER deaths in all of 247 (tame deaths 247: old age 3, bleed 2,
  suffocate 1, struck down 5; incidents by death_cause). Old notes:
  a mule died of HUNGER (incident death_cause). Probe: grass tiles vs
  assigned grazers per Pen zone (livestock.md), dfai-pastures status.
  Fixed: no tame HUNGER deaths in a year.
  Run 163: 0 tame HUNGER deaths among the newest ~600 incidents
  (246-102k..247-161k); the tame deaths there are old age and goblin raids
  on the surface pasture (44-50,33-41,175). Close if 247 ends the same.

- **Order gates counted items built into walls (run 156, system not doing
  its job: DF's item conditions vs the owner's library gates; Lua DEPLOYED
  245-~131500, C++ built md5 3ae23318 (dll-keep/r156, carries 152+153+155),
  NOT swapped: window ~22:16).** Top gamelog cancels after the wood gates
  (8 MB tail, 99688 lines): "Forge steel mail shirt/shield/spear/war hammer:
  Needs N steel bars" 117 (plus weave 106 = DF auto_loom, run 151). The
  fort's ONLY steel bar (item 604773) carries `flags.construction`: it is
  the material of a ConstructedPillar at 27,31,169 (walk group 0). DF's
  condition count takes built-in items, so "AtLeast 1 BAR STEEL" passed and
  the Daily gear orders posted jobs that cancelled (amount_left 6-9 of 10 on
  4 of them). Items with the construction flag: 1097 blocks, 79 boulders, 3
  bars (so "LessThan 10 BLOCKS" could never fire either). Changed:
  dfai-standing-orders forbids every built-in item of a type its library's
  conditions name, each daily pass (status "built-in inputs: N kept
  forbidden"); DF's count skips forbidden items (run 151: the WOOD gate held
  with 63 forbidden logs). C++ stocks_update.cpp: df-ai's yearly unforbid
  leaves forbidden built-in items alone (else one day a year of churn).
  Live: 1179 built-in items forbidden at 245-~131500, gamelog byte
  1630009702 (bar 604773 by hand at 245-128934). Probe: "Needs N steel
  bars" after that byte ~0 over a game season (was ~117 per 100k lines),
  the steel gear orders stay inactive with amount_left 10/10 while no
  usable steel bar exists; status keeps "0 new" except after new
  constructions; after the swap, the next new year leaves them forbidden.
  Run 157: CONFIRMED (245-236284, 25574 gamelog lines after byte
  1630009702, ~105000 ticks = a season): "steel bars" cancels 0 (old rate
  ~30 per that many lines); status "1179 built-in item(s) kept forbidden
  (0 new)". C++ yearly-unforbid skip SWAPPED 22:17 (md5 408adeb8,
  dll-keep/r157); its proof comes at the next new year (245 -> 246): the
  status count stays ~1179 with 0 re-forbids.

- **Wood standing orders posted jobs with no logs (run 151, system not
  doing its job: dfai-standing-orders library; Lua DEPLOYED 243-~346000).**
  Top gamelog cancels in the 30432 lines after byte 1619071930: "Make
  charcoal: Needs logs" 40, "Make wooden bin: Needs logs" 28 (then weave 13,
  ash 3). Logs on the map: 95, of which 63 forbidden in 7/7 water
  (dfai-floodguard, correct), 26 built in, 3 in jobs, 3 free (1 in the fort's
  walk group). The owner's library already gates ash, splints and crutches
  on "AtLeast 50 WOOD" (and that gate held: ash order inactive with 0 ash
  bars, so DF's count leaves the forbidden logs out), but charcoal (<120
  coal bars), beds, barrels, bins and buckets had no wood condition, so the
  Daily orders posted a job every day and the carpenter/wood burner walked
  to it and cancelled. Changed: standing-orders.json appends the owner's
  own gate, AtLeast 50 WOOD, to those five (appended last so the order's
  first condition, which identifies it, stays the same); deploy re-imported
  them once (old 9770/9772/9795/... retired, new 11654-11658 carry it),
  `drift` 0. df-ai's own Stocks still orders barrels/beds/bins when short
  (its one-time orders have the log hold), so drink barrels don't depend on
  these. Probe: "Make charcoal|wooden bin|wooden barrel|bed|bucket: Needs
  logs" after gamelog byte 1621625070 ~0 over a game season, and the five
  orders active again once 50+ usable logs exist (saplings grow back).
  The threshold 50 copies the owner's; lower it if the owner wants.
  Run 152 (244-~55000, 23338 gamelog lines after byte 1621625070):
  "Make charcoal: Needs logs" 40 -> 0, all five Daily orders inactive on
  the gate. Left: "Make ash: Needs logs" 11 and "Make wooden bin" 9, both
  from df-ai's OWN one-time orders (#11596 ash 5 left, active, no
  condition; #11603 bins 6, held at AtLeast 93 WOOD). Cause:
  Stocks::hold_input_orders counted inputs "free OR in a job" as its
  release budget, and released an order for any budget > 0: the fort's
  only log in reach sat in #11596's own ash job, so the 5-left order was
  released and DF posted its other jobs (df-ai.log: ~100 "released" vs
  ~850 "held" log lines in 400k, one release per pass). Changed
  (stocks_forge.cpp): the budget counts FREE inputs only, and a released
  order bigger than the budget is cut to it ("stocks: trimmed order(s)
  that need <x> to the N free in reach: #id a -> b"). Built md5 f9a513f6
  (dll-keep/r152b), NOT swapped (window ~22:16). Live replica by hand:
  #11596 5 -> 1 (its running job's log) at 244-70984, gamelog byte
  1623646523. Probe: "Make ash|wooden bin: Needs logs" after that byte
  ~0; after the swap, the trimmed line when logs trickle in, no
  "Needs logs" cancels.
  Run 157: CONFIRMED: "Needs logs" 0 and "Make wooden bin" 0 in the
  25574 gamelog lines after byte 1630009702 (a season); after the 22:17
  swap (md5 408adeb8) run 152's trim acted within a minute: "trimmed
  order(s) that need ash to the 24 free in reach: #11828 20 -> 12" and
  "undyed cloth ... #11863 27 -> 6".

- **Ore reaction orders outlived their boulders (run 149, system not doing
  its job: Stocks may_forge_bars; C++ built md5 4344025d (dll-keep/r149,
  carries 148), NOT swapped: window ~16:10).** Gamelog "Make bronze bars
  (use ore): Needs tin-bearing boulders" per 3.3 MB slice (oldest ->
  newest): 2, 4, 2, 28, 2, 52. Live 243-~97000: one-time order #10666
  BRONZE_MAKING (placed 238-09-25 x8, 1 left) with 0 tin-bearing boulders
  on the map; the placer sized it from free boulders (no reach rule) and
  nothing shrank it once they went to other jobs. Changed: new
  `Stocks::trim_ore_reaction_orders` (stocks_forge.cpp, every
  hold_input_orders pass) cuts one-time CustomReaction orders with BOULDER
  reagents, oldest first, to matching boulders (free or in a job) in the
  fort's walk group, logging "stocks: trimmed boulder reaction orders to
  the boulders in reach: #id <reaction> a -> b"; may_forge_bars now counts
  boulders in the fort's walk group only (same rule, no order/trim churn).
  Live: same trim by hand (scratch r149t.lua replica, agrees: only #10666,
  1 -> 0) at 243-~97000, gamelog byte 1616528081; the order sat at 0 a
  minute later (not yet retired, unlike the melt orders). Probe: "tin-bearing"
  cancels after byte 1616528081 ~0; after the swap, r149t.lua dry run
  shows no order above "can", and the trimmed line only when boulders vanish.
  Run 149 also: run 148's melt hand trim holds (0 "Needs melt-designated
  item" in 1 MB of gamelog after byte 1615492421, was ~50 per slice).
  Run 150 (243-216539): #10666 is gone from the order list; 9 more
  "tin-bearing" cancels after byte 1616528081, the last at slice line 24590
  of 28368 (just before "Autumn has come"), so the order retired late in
  that slice. Melt: still 0. Probe next run: 0 "tin-bearing" after byte
  1619071930.
  Run 151 (243-338084): 0 "tin-bearing" and 0 "melt-designated" in the
  30432 gamelog lines after byte 1619071930: both hand trims hold. The C++
  trims still wait for the swap (window ~16:10).
  Run 152: SWAPPED at 16:16 (rebuilt md5 75ad044e, dll-keep/r152, runs
  148+149), laptop md5 matches, Planning complete 8, clock 244-55357 ->
  67919 -> 70984, no crashlog; caged/pitted goblins only on the map. 0
  "tin-bearing" / "melt-designated" in 23338 gamelog lines after byte
  1621625070. The new code acted at once: "trimmed melt orders to the 12
  melt-designated item(s) in reach: #11639 14 -> 12" (244-02-27). Ash
  #11596 (hand-cut to 1) finished and left the list; 1 ash cancel in the
  next 22 gamelog lines (a job posted before the cut).
  Done once a season passes with 0 of both and the trimmed
  lines appear only when items vanish.
  Run 153 (244-185889, 11573 gamelog lines after byte 1623646523): 0
  "tin-bearing", 0 "melt-designated", charcoal "Needs logs" 0, ash 1;
  "Make wooden bin: Needs logs" 17 (df-ai's one-time bin order: run 152's
  free-input budget waits for the ~22:16 swap).
  Run 157: CONFIRMED: 0 "tin-bearing" in the 25574 gamelog lines after
  byte 1630009702 (a season, C++ live since run 152).

- **Melt orders outlived the items they were for (run 148, system not doing
  its job: Stocks queue_use goblinite; C++ built md5 324f576a
  (dll-keep/r148), NOT swapped: window ~16:10).** Gamelog "Melt a metal
  object: Needs melt-designated item" per 3.3 MB slice (oldest -> newest):
  0, 0, 3, 34, 54, 53. Live 242-373930: one-time melt orders #10924 (3 of
  25 left, placed 240-02-13 and merged 5 more four times) and #11422 (13 of
  13, placed 242-01-01 + 02-28) with ANY_MELT_DESIGNATED empty and 0 items
  flagged melt: the goblinite count sized each order by the items marked
  that day, and nothing shrank an order once its items went another way
  (melted under the older order, traded, carried off). Changed: new
  `Stocks::trim_melt_orders` (stocks_forge.cpp, every hold_input_orders
  pass) cuts one-time melt orders, newest first, to the melt-designated
  items in the fort's walk group and logs "stocks: trimmed melt orders to
  the N melt-designated item(s) in reach: #id a -> b"; the runaway pass
  retires an order at 0. The goblinite count now takes a flagged item only
  when it is in reach (same rule, so no order/trim churn). Live: the same
  trim by hand (scratch r148t.lua, replica) at 242-~374000 set both to 0;
  the running plugin's runaway pass removed them within a minute (0 melt
  orders, 0 melt jobs). Probe: "Needs melt-designated item" after gamelog
  byte 1615492421 ~0; after the swap, at the next goblinite melt, the
  trimmed line only when items vanish and no melt order with amount_left
  above the designated items in reach (r148t.lua dry run).
  Run 157: CONFIRMED: 0 "melt-designated" in the 25574 gamelog lines
  after byte 1630009702 (a season), trims logged only when items vanish.

- **Weave orders fired on leftover thread scraps (run 150, system not
  doing its job: dfai-standing-orders, Lua deployed 243-226929).** Gamelog
  after byte 1616528081 (28368 lines, spring-autumn 243): "Weave yarn into
  cloth: Needs 1 unused collected yarn thread" 12, "Weave thread into
  cloth: Needs 1 unused collected plant thread" 8, from 4 WeaveCloth jobs
  posted at once on 4 looms. The owner's "cloth (yarn/plant/silk)" Daily
  orders gate on "AtLeast 5 collected THREAD"; DF counts every thread item,
  and the fort held 7 yarn items of which 5 were scraps under the 15000 a
  weave needs (plant: 1 whole, 7 scraps). Changed: standing-orders.json
  gives the three weave conditions `min_dimension: 15000` (DF's own field,
  `orders import` reads it; silver bolts already used 150), and the
  script's drift signature now compares min_dimension, so live orders are
  re-imported once (9802-9804 -> 11617-11619, all min_dim 15000; next
  pass "0 kept order(s) differ"). Probe: "Weave (yarn|thread) into cloth:
  Needs" after gamelog byte 1619071930 ~0 over a game season, and woven
  cloth still made when 5 whole threads exist (WeaveCloth jobs worked).
  Run 151 (243-338084): ORDERS PART CONFIRMED -> Done. The three weave
  orders (11617-11619) read active false (gate unmet: 1 whole yarn, 2 whole
  plant thread on the map), and all 4 live WeaveCloth jobs carry no order:
  they are DF's auto_loom standing order (value 2, "weave all thread"),
  the same source run 96 found. 13 weave cancels in the 30432 gamelog lines
  after byte 1619071930 (was 20 per 28368), all from those auto-loom jobs.
  Left as DF's (auto_loom also weaves the odd whole thread; switching it off
  is the owner's call if it ever grows). Low.


- **15 of 18 squads trained in ONE shared barracks (run 143, system not
  doing its job: both share paths took the first active barracks; C++ built
  md5 835f5395 (dll-keep/r143); SWAPPED run 147 10:10 inside r146
  da51669d).**
  Chantedink 241-04: 6 Barracks zones (7x8 each, 8 beds/cabinets/chests);
  zone 13282 had train rights for 15 squads, 13318 for 5, the other four 1
  each. Plan::assign_barrack_squad gives a squad whose room is only an
  archery range a share of `the first active barracks` and never takes it
  back once the squad gets its own (34, 35, 37, 39, 40 kept it), and
  update_military's "had no barracks" loop restarts its round robin at the
  first barracks every pass. df-ai.log "[ERROR] no free barracks" (102 in
  one burst on 241-01-11) = more squads than planned barracks, not harm by
  itself. Changed (population_military.cpp): `least_loaded_barracks()`
  (fewest squads with train) for both share paths; `balance_shared_barracks`
  (once a game day, one change, squads with no orders only): a squad with
  its own (sleep) barracks drops its extra shares; a squad with one share
  moves to the least loaded barracks when its own share is 2+ squads busier.
  Lua dry run on the live rooms: 15 changes -> 3 squads in each of the 6.
  Probe after the swap: df-ai.log "[MILITARY] squad N moved from shared
  barracks" / "dropped its share" lines, one a game day, then none (no
  ping-pong); r143b-style count of train rights per zone reads 3/3/3/3/3/3;
  soldiers inside 13282 at a read (16 at run 143) down.
  Run 147 (6 game days after the swap): one change a game day as designed
  (08-09 squad 34, 08-10 35, 08-11 37 dropped shares of 13282; 08-12 squad
  38 moved 13282 -> 14264; 08-13 39; 08-14 39 dropped 13318; 08-15 40);
  train rights 13282 15 -> 10 -> 9, 13318 5, 14264 2, three others 1. Not
  settled yet. Side effect to watch: schedule_training regroups squads
  whose barracks changed (~10 "training rotation" lines a game day since
  the swap, none in this fort's log before); it should stop when the
  balancer stops. Reopen if rotation lines keep coming after the last
  barracks line.
  Run 148 CONFIRMED: train rights per Barracks zone 3/3/3/3/3/3 (13282 15 -> 3); last balancer line 242-08-24 (squad 48), "training rotation" lines stopped after 08-23 (none 08-24..12-02); 0 ping-pong.

- **Whole army mustered at the gate every few days for a goblin shut in the
  pit pen (run 133, system conflict: update_caged's pitting vs tag_enemies'
  invader rule; C++ built md5 ab3d8c67 (dll-keep/r133), SWAPPED run 137 22:09 as md5 597c063c; was NOT swapped: window
  after ~22:11).** df-ai.log since the 237-11-09 swap: 28 "[MILITARY]
  battle stations: every squad on the Ready routine ... mustering at the gate
  while 1 invaders approach" lines and 25 "stand down" (237-11-16 ..
  238-03-04, one every 2-4 game days), starting a week after "pop: marked
  Amxu ... Goblin Thief for pitting" (237-11-09). The thief (unit 6984,
  marauder) stands at 20,15,157 in the pit pen: walk group 190 (25 tiles
  within 15/3) vs the fort's 216, "pit: 2 in the pen alive". tag_enemies'
  invader branch counted it in invaders_far ("still far off"), which sets
  all_hands -> battle_stations for every squad. Fix (military.cpp
  `shut_in_pocket`): an invader/marauder that is not a flier, whose walk
  group is not the fort's and has < 100 tiles within 15 tiles / 3 levels,
  gets no muster and no kill orders (logged once per unit: "... is shut in
  a pocket it can't leave: no muster, no kill orders"). A siege outside a
  raised gate stands in the big surface group, so it still counts. Replica
  on the live map (same box count): the thief reads 25 tiles -> shut in.
  Probe after the swap: the pocket line for unit 6984, then 0 "battle
  stations" lines while no other invader is on the map (was ~1 per 3 game
  days), and at the next real siege battle stations still fire.
  Run 137: SWAPPED 22:09; 239-06-09 "Amxu ... Goblin Thief at 20,15,157 is
  shut in a pocket it can't leave: no muster, no kill orders". Next: 0
  battle-stations lines over the next game weeks.
  Run 139 (240-01): 2 battle-stations lines since the swap (was ~1 per 3
  game days): 07-09 (the siege) and 10-24 "1 invaders approach", 2 days,
  with a fresh "Thief!" gamelog line in that stretch (a new thief, not
  Amxu). Holding; close after another quiet game month.
  Run 148 CONFIRMED: "battle stations" lines in this fort 238 37, 239 7 (siege + thieves), 240 2 (lone thieves), 241 0, 242 0 while the pitted thief stayed on the map (was ~1 per 3 game days).

- **df-ai marked open cavern air for mining inside a vein's box (run 141,
  system not doing its job: Plan::do_dig_vein; C++ built md5 60f34d9a
  (dll-keep/r141), NOT swapped: window ~04:09).** Gamelog 240 (11590 lines
  after byte 1598645944): "Dig: Inappropriate dig square" 11, in bursts of
  3-5 dwarves at once. A bounded scan of designated blocks found 6 Default
  (mine) marks on OpenSpace at 56-58,51-52,122 (the cavern-1 ceiling level)
  inside a 5x4 box of wall marks: do_dig_vein marks EVERY tile of a vein's
  bounding box that has no mark yet, checking only that open neighbours are
  revealed, never that the tile itself is rock (240-03-26 "mining
  cassiterite for 1 order(s) that need tin bars" is the only dig_vein of the
  year). Its queue re-check also tries to construct a FLOOR on any queued
  open tile, i.e. floors hanging over a cavern. Changed (plan.cpp):
  do_dig_vein skips tiles that are not Wall; AI::dig_tile refuses (and
  clears) a Default mark on an Open-shape tile, for every caller. Live: the 6
  marks cleared by hand (no building on them). Probe: "Dig: Inappropriate
  dig square" after gamelog byte 1599733452 (was 11 per 11590 lines) ~0;
  after the swap no Default mark on an Open tile in the designated-block scan
  (scratch r141dig.lua logic) after the next dig_vein line.
  Run 142: 0 "Inappropriate dig square" in the 26146 gamelog lines after
  byte 1599733452 (was 11 per 11590; the hand clear, old plugin). SWAPPED
  run 142 04:17 (md5 f65439ce, DFHack r2rc1). Next: the Open-mark scan after
  the next dig_vein line.
  Run 148 CONFIRMED: 0 dig marks on Open tiles in the 21 designated blocks at 242-373930; "Inappropriate dig square" 18/42 in the two oldest of six 3.3 MB gamelog slices, 0 in the four newest. No dig_vein line since the swap, so the code's own refusal is untested; reopen on a new burst.

- **The surplus mill ground every dimple cup into dye and ate every bag
  (run 119, system conflict; C++ built md5 cbd3c60b with runs 117/118, NOT
  swapped: window after ~15:38).** Chantedink 232: 6633 bags, 6605 full,
  6472 of them holding dimple dye (31427 units; `ai report` dye 31717 / 10)
  and 64 redroot dye; only 28 empty, 1 free in reach. Cause: WatchStock
  mill_plant 4 sends every surplus millable plant (5168 free, 4326 of them
  dye plants: 21282 dimple cup units vs 2118 cave wheat, 1967 sweet pods)
  to queue_use, whose MillPlants order is unpinned, so DF grinds dimple cups
  (all 4 live mill jobs); each takes a bag, the bag shortage queue_needs
  cloth bags ("Make cloth bag" 91 order lines in the last 8000 df-ai.log
  lines), which the mill takes next. Gamelog last slice: "Mill plants:
  Needs empty bag" 39 (0 in the 5 slices before), "Store item in bag: Job
  item misplaced" 30; 1231 seed stacks lie loose. Fix (stocks_queue.cpp
  best_mill_plant): once dye is stocked the surplus path pins its order to
  the most plentiful free NON-dye millable plant (none: "have enough dye")
  and pins older unpinned one-time MillPlants orders to it (log "stocks:
  mill order #N pinned to X: N dye on hand"); the dye / dye_seeds need
  path pins to a dye plant. Live test: order #9975 pinned by hand to cave
  wheat (419/175) at 232-270160; #9979 (unpinned, df-ai's, 27) left as the
  control; at 232-278010 neither validated yet. Probe: #9975 validated and
  a MillPlants job with mat 419/175 worked, wheat flour bags 3 -> more
  (scratch r119m.lua lists mill jobs and free mill plants); if a pinned
  order never validates while #9979 does, unpin it and drop the pinning
  before the swap. After the swap: the pinned line, 0 MillPlants jobs on
  dimple cups while dye > 10, "Needs empty bag" cancels ~0, empty bags rising.
  Run 120 (233-01-01): the hand pin WORKS: #9975 (cave wheat 419/175)
  and the control #9979 both ran to completion and left the order list;
  dwarven wheat (cave wheat) flour now 105 units, sugar 35. The unpinned
  orders since (#10007, #10018) still grind dimple cups (2 of 4 live mill
  jobs hold a dimple cup; dimple dye 31611); empty bags 20 of 6683. Also
  found: 0 free dimple cup seeds while 198 tiles in spring and 198 in
  winter are dimple (cloth plots: thread OR dye plants once the first plot
  has its thread crop). Dimple cups can't be eaten or brewed, so milling
  is their only seed source; with the fix (no dye milling while dye is
  stocked) the dimple plots should drift to thread plants as seeds run
  out. After the swap also check `seed-check.lua`: dimple tiles falling,
  no "Plant seeds: Needs dimple cup spawn" cancels.
  Run 122: SWAPPED 16:50 (md5 c8142c96). First pass 233-08-24 "stocks:
  mill order #10096 pinned to GRASS_WHEAT_CAVE: 32150 dye on hand"; mill
  jobs on dimple cups 1 -> 0, empty bags 4 -> 5. Next: empty bags rising
  over game months, 0 "Needs empty bag" cancels.
  Run 148 CONFIRMED: empty bags 5 (run 122) -> 39 at 242-373930; no new mill-pin line needed in 242.

- **Drunk tavern brawls (was Open 32; owner Q13 "turn off tavern keepers", run 125) CONFIRMED run 143.** Own-civ SUFFOCATE deaths: 233 10, 234 19, then 235 0, 236 0, 237 2, 238 1, 239 1, 240-241 0 (incident death_cause per year); 0 tavern keepers at our site (the 1 filled TAVERN_KEEPER occupation is at another site of the world). 102 of 186 citizens drunk now, so drink still flows from barrels. Old notes:
  32. **A brawl at the deep fort's meeting hall killed 11 (run 121, fort
     harm, cause not found yet).** Chantedink 233 ticks 44670-50761 (before
     the holiday): 10 SUFFOCATE + 1 STRUCK_DOWN, bodies at 24-31,14-18,77
     (MeetingHall zone 20157, location 16) and two at 16,19-20,97/120/125;
     gamelog shows planters, performers, scholars punching, grabbing,
     biting (~1000 blows in 4000 lines), "is enraged and has been taken off
     duty" lines, then "found dead". Next: what started it (a tantrum,
     a drunk brawl, a vampire?) and whether a system of ours put the crowd
     there (deep camp tavern, holiday parties, hospital steering); count
     suffocations by wound (throat/lung) and the first attacker's name.
     Run 124: it happened AGAIN, bigger: 234-02-12..02-22 (ticks
     46950-58990) 22 dead (19 SUFFOCATE, 2 STRUCK_DOWN/BLEED, 1 DROWN), plus
     1 SUFFOCATE at 115730 and 1 HUNGER at 191257: 24 own-civ deaths in 234,
     citizens 175 -> 149. Bodies in MeetingHall zones at z77 (deep fort),
     z166-173 (main fort) and down the 16,20 stairwell; killers are
     planters, tavern keepers, performers, a weaver: dwarf on dwarf,
     civ 13. NOT the civilian alert: none of the 19 spots is in the Safety
     burrow and the 233 brawl (02-09..02-14) fell between alerts. NOT stress:
     7 of 149 at 25k+ now. What fits: drunk tavern brawls (wiki Tavern,
     "Alcohol problems": drunk dwarves brawl, friends and family join,
     trained soldiers escalate them; tavern keepers over-serve): 94 of 149
     citizens inebriated at 234-206k, 133 of 149 are soldiers (full_militia)
     with wrestling training (suffocation = chokes), and 9 of the 16
     civilians still hold a weapon (dismissed soldiers; see Waiting
     "recruit/dismiss churn"). Same month both years (Slate 9-22): unknown.
     Next: what's yearly in early Slate (training rotation month, a
     brewing burst, the yearly unforbid); count inebriation by
     soldier/civilian and by tavern keeper service; a generic brake is the
     owner's call (fewer tavern keepers/mugs? -> Q13).

- **Melt orders never melted anything: df-ai flagged items for melting
  without DF's melt list (run 134, system not doing its job; C++ built md5
  d984e87a (dll-keep/r134), SWAPPED run 137 22:09 as md5 597c063c; was NOT swapped: window after ~22:11).** Top-5
  gamelog cancel: "Melt a metal object: Needs melt-designated item" 97 in
  the last ~84500 lines (6 MB), spread over the whole slice. Live: order
  #10356 (MeltMetalObject, OneTime, 30 left, active) at smelter 13323; 19
  melt-flagged items (goblin iron/copper bows and arrows from the 238
  raid), all loose, unforbidden, in the fort's walk group, no alert; but
  `world.items.other.ANY_MELT_DESIGNATED` held 0 of them. DF's melt job
  searches only that list (DFHack's Items::markForMelting and the stocks
  plugin both insert into it). Writer: Stocks' goblinite predicate
  (stocks_find.cpp) set `flags.melt` with uncategorize()/categorize(),
  which does not add the item to the list; arrows and bows are exactly
  what it picks (ammo we can't use, ranged weapons we can't make). Not the
  foreign flag: clearing it on one arrow (1289233) left the cancels going
  (5 in the next 154 gamelog lines). Fix: the predicate marks through
  Items::markForMelting, and any melt-flagged item it meets is inserted
  into ANY_MELT_DESIGNATED (insert_into_vector, no duplicates), which
  also repairs items flagged before. Live hand test: 1289233 inserted at
  238-215689 (gamelog byte 1593040524): 0 melt cancels in the next 217
  lines (5 per 154 before); the item not yet taken (the smelter was busy
  smelting ore). Probe after the swap: ANY_MELT_DESIGNATED size equals
  the melt-flagged count, "Needs melt-designated item" cancels ~0 after
  the swap's gamelog byte, melt-flagged items falling, smelter 13323's
  `melt_remainder` growing.
  Run 137: SWAPPED 22:09: ANY_MELT_DESIGNATED 0 -> 19 = the 19 melt-flagged
  items within ~2 min; 0 "Needs melt-designated item" in the first 159
  gamelog lines. Next: flagged count falling.
  Run 135: hand test CONFIRMED the mechanism: arrow 1289233 (the one put
  into the list by hand) is gone, melt order #10356 30 -> 29 left, smelter
  13323 melt_remainder holds a fraction; melt-flagged 19 -> 18, list still
  0 for the rest. The C++ fix still waits for the swap (~22:11).
  Run 139: CONFIRMED. Gamelog "Needs melt-designated item" per 16k lines:
  21/19/16/39/11/7/51/8 before the 22:09 swap (load line 124066), 0 and 0
  in the ~33000 lines after; melt-flagged 29 = ANY_MELT_DESIGNATED 29 (new
  goblin gear flagged and listed), melt order #10356 30 -> 26 left.

- **No tavern keepers (owner Q13 answer "B turn off tavern keepers";
  run 125, C++ built md5 4e504de9 with runs 123/124, NOT swapped: window
  ~22:50).** Chantedink 234 had 6 TAVERN_KEEPER posts filled over 3
  taverns (loc 2: 1, loc 11: 2, loc 12: 3), most of them soldiers.
  df-ai only ever filled its own first tavern (4 per 200 citizens, min 1).
  Changed (config.h/.cpp `tavern_keepers`, default false;
  population_occupations.cpp update_locations): need 0, and every
  TAVERN_KEEPER occupation at the site is vacated each pass (unit's
  occupations entry erased, slot unit/histfig -1), logged "[LOCATIONS]
  took N tavern keeper(s) off duty". Live (Lua, same steps, 234-360214):
  6 vacated, no error; the OLD plugin re-filled 1 at loc 12 within ~170
  ticks (its need is 2), expected until the swap. Verify after the swap:
  the took-off line once, 0 keepers at the site on later passes, no crash;
  then the outcome: own-civ SUFFOCATE/brawl deaths at the next early-Slate
  (235-02) vs 11 (233) and 22 (234), and inebriated citizens (94 of 149
  at 234-206k).
  Run 126 (235-76630, early Felsite, so 235's Slate is past): 0 own-civ
  deaths in 235 (vs 11 / 22 in Slate 233 / 234), 171 citizens; 4 keeper
  posts filled (old plugin still refills). Encouraging, not yet the new
  code's doing: judge again after the swap and at 236-Slate.
  Run 129: SWAPPED 10:27 (md5 d3cb06da, laptop matches, Planning complete
  8 unchanged, no crashlog). 236-03-17 "[LOCATIONS] took 3 tavern keeper(s)
  off duty (no tavern keepers: drunk brawls)". 236's Slate passed under the
  old plugin with 0 own-civ deaths (only 4 tame animals of old age), 183
  citizens. Next: 0 keepers on later passes (no repeat line), 237-Slate.
  Run 130 (236-222k, ~4 game months after the swap): 0 TAVERN_KEEPER posts
  filled at the site, the took-off line logged once only. Keeper part
  CONFIRMED; the brawl outcome waits for 237-Slate.
  Run 133 (238-62929, late Slate): 237 had 2 own-civ deaths, both shot by
  a goblin raid in early summer (none in Slate); 238 so far 0. Slate deaths
  233/234/235/236/237: 11/22/0/0/0. Brawl outcome holds; move to Done if
  238-Slate ends clean.
  Run 134 (238-200k): CONFIRMED -> Done. 238's Slate ended with 0 own-civ
  deaths (238 deaths so far: 2 to a goblin crossbow raid 03-14, 1 to an
  ettin 04-17, none a brawl). Slate deaths 233-238: 11/22/0/0/0/0.


- **Squad recruit/dismiss churn (run 124, system conflict, C++ built NOT
  swapped; run 129: SWAPPED 10:27, md5 d3cb06da).** Chantedink 234-01-20..02-23: the same least-skilled dwarves
  (Minkot 6x, Doren, Urist, Ilral, Erib) were recruited, then dismissed
  hours or days later ("army of 158 is over its 154 best fighters", 10
  dismiss lines in a game month), each time given a weapon that then
  stayed in their hands (36 "gave iron war hammer" to one dwarf; 9 of 16
  civilians wield a weapon). full_militia's target moves by 1-6 between
  passes; drafting up to it and dismissing down to it flips the same
  dwarves. Changed (population_military.cpp): dismiss only when over the
  target by max(6, 4% of citizens); drafting unchanged. Built md5 see
  runs.md, waits for the swap window (~22:50). Verify: "over its ... best
  fighters" lines per game month ~10 -> 0-1, and no name both recruited
  and dismissed twice in a month.
  Run 130: 0 "over its ... best fighters" lines in 236-03-16..07-17 (~4
  game months after the swap; ~10 a game month before), 2 recruit lines.
  Looks fixed; close after one more quiet read.
  Run 131 (236-11-23, ~8 game months after the swap): still 0 "over its
  ... best fighters" lines since the swap (last one 235-04-01).
  CONFIRMED -> Done.

- **Home caravans arrived "trade sentiments are terrible" every visit (was
  Open 31, runs 112-118 -> swap run 122 -> run 130):** every MERCHANT event
  since the swap has goods_value_end > 0 (234: 2925 -> 11730, 235: 14220 ->
  42663; all 24 before read end 0), the home caravan now comes every year
  (234, 235, 236; before every 3) and its arrival lines read "very good" and
  then "fantastic" (gamelog; 30 "terrible" before). 236-07-15 trade: 214
  stacks worth 59091 for 600 worth 18430; all 575 trader-flag items on the
  map carry the ENTITY_ITEMOWNER ref to civ 13. Caravan-watch stays on.

- **Pasture ping-pong and every animal read as an owned pet (runs 113/114
  -> swap run 116 -> run 119):** "Rest: In Custody" cancels per ~60000
  gamelog lines 29 / 25 / 33 / 31 before the swap, 15 in the swap's slice,
  0 in the last 59786 lines (all were the wounded alpaca 14959). 0 "no
  pasture has grass" / "(no pasture)" / "(need bones)" slaughter lines.
  Pen moves after the swap ~5 a game month (goats, rabbits; one rabbit moved
  back 36 days later): watch only, reopen if an id repeats within days.
- **Soldiers short of backpacks, flasks and quivers (run 110 -> swap run
  111 -> run 115):** positions lacking backpack 150 -> 123 -> 65 -> 0,
  flask 95 -> 0, quiver 21 -> 0 (231-68k).
- **Crossbowmen with no quiver while df-ai read 10 spare (run 109 -> swap
  run 111 -> run 112):** crossbow positions with `equipment.quiver` -1
  21 -> 0 at 230-44k; in-uniform squads 38/44/50 with bolts 24 of 30 (run
  108: 17). `ai report` quiver 15 / 2 -> 0 / 10 at the swap.
- **Bolt orders with ~125000 bolts on the map (runs 104/107 -> swaps 106
  and 111 -> run 112):** ammo counts 25 -> ~12000 / ~117000; no bolt order
  line of any kind in df-ai.log from 229-09-28 to 230-02-09 (~4.4 game
  months; before: a bone-bolt order every few game days, 88 in 8000 lines).

- **dfai-ammo-unlock's edits cancel marksdwarves' pickups (run 105,
  system conflict, Lua deployed 227-~250k).** "Pickup equipment:
  Equipment mismatch" cancels: 1, 2, 1, 0, 0 in the five ~60000-line
  gamelog slices before, then 21 in the last ~60000 lines (from about
  226 month 11, when the unlock started); all 11 named cancellers are
  marksdwarves of squads 35/38/41/44, the squads it edits. Likely: erasing
  stacks from `ammo.assigned/ammo_items/ammo_units` makes DF re-pair the
  squad, and a member already walking to fetch gear finds it no longer
  his. Change: a squad with a member on a PickupEquipment job waits
  (up to 6 passes = 3600 ticks); status line counts "pass(es) waited
  for pickups". Probe: mismatch cancels per gamelog line from byte
  1528522510 (gamelog size at 20:14) - fixed is <= ~3 per 60000 lines,
  with quivers (Waiting item 27's probe) not dropping.
  Run 106: 2 in 16699 lines (both Planters, ~7 per 60000; was 21), skip
  branch still unused (0 passes waited): falling, not yet at the target.
  Run 107 (228-115k): 9 in 42650 lines (~13 per 60000) from byte
  1528522510, 7 of them in the last 20000 gamelog lines; all 8 cancellers
  found are crossbow-squad members (35 in uniform; 38/44 off-duty this
  month, profession read as Planter/Wrestler/Carpenter), so still tied to
  the squads the unlock edits; skip branch now used (26 passes waited,
  81 stacks freed in 56 passes). Not at target: next look at whether the
  off-duty squads' cancels are DF's own month-turn strip (baseline 1-2)
  or the unlock acting across a month turn.
  Run 108 (228-247k, month 8): 20 in 65176 lines from byte 1528522510
  (~18 per 60000; 11 in the last 30000). The game's report list (last
  10000 reports, back to 227-11k) holds 23 of them, all crossbow-squad
  members (35/38/41/44), and 9 of the 23 came in the squad's OFF-duty month,
  which dfai-ammo-unlock never edits (it only acts on in-uniform squads), at
  month positions 70..24970: so at least ~40% are DF's own re-pairing, and
  some rise is expected now that soldiers actually fetch bolts (before the
  unlock nobody picked ammo up at all). df-ai's C++ made no squad edits in
  the last 20000 df-ai.log lines (no Seating/Drafted/Assigned uniform/
  Confiscating). Changed (Lua, deployed 228-~249k): the unlock keeps a log
  of its edits (year, tick, squad, stacks; `dfai-ammo-unlock log`) and
  `dfai-ammo-unlock mismatch` sorts each recent cancel into "after our edit"
  (same squad, <= 2400 ticks before) or "no edit of ours". Probe: run
  `mismatch` after a game month: if "after our edit" stays near 0, the
  target was wrong (DF's own cancels) -> Done; if most are after our edits,
  make the unlock wait for the squad's pickups longer or edit one stack per
  pass.
  Run 109 (228-380k): CONFIRMED the target was wrong -> Done. `dfai-ammo-unlock
  mismatch` over 228-254919..380539 (~3.7 game months, edits made all
  along: 211 stacks freed in 176 passes): 3 mismatch cancels, 0 of them
  within 2400 ticks after an edit of ours; all 26 in the report list read
  "no edit of ours". The cancels are DF's own re-pairing; the unlock stays.

- **Stair mark under a hatch re-made for decades (run 99, from item 16;
  C++ built md5 ed7f652271bd with runs 97/98, NOT swapped; window after
  ~15:19).** "Carve downward staircase: Inappropriate dig square" 32 per
  200000 gamelog lines (4 in the last 18710), all at 17,27,175 (run 24 found
  the same tile). There df-ai's blueprint surface outpost (room 32, cage-trap
  yard 15..19,25..29,175, status finished) has a hatch furniture (f94, dig
  DownStair) whose building 13456 went up on the soil floor BEFORE the stair
  was carved, so the stair can never be dug. Plan::checkroom runs
  room::dig() on every finished room, and dig_mode(17,27,175) = DownStair on
  a FLOOR tile marks it again; DF posts a CarveDownwardStaircase job (seen
  live: worker -1, prio 4000) and a miner walks up and cancels it. Below,
  corridor 1130 (17,27,174, outpost, status dig) waits forever on
  "UpDownStair-designated tile ... is SoilWall" (dig 2 at 174, no job).
  Fix (plan.cpp AI::dig_tile): never mark a dig on a tile a non-stockpile
  building stands on, and clear a mark already there. Replica on the live
  map: 13 more stale Default marks under beds/workshops/coffins/slabs (no
  cancels from those). Probe after the swap: 0 "Inappropriate dig square"
  cancels per 20000 gamelog lines from the swap line, and no dig mark at
  17,27,175. Not fixed: the hatch-before-stair furnish order, and
  dig_reachable counting a floor above a wall as a way in (1130 never
  parks); both harmless now.
  Run 101: SWAPPED 15:21 with runs 97-99 (rebuilt, md5 74e91fa3 matches
  the laptop), Planning complete count 8 unchanged, tick 226-79050 ->
  80534 (no rollback), no new crashlog.
  Right after: no dig mark at 17,27,175 (hatch 13456 on it); 10
  older marks still under 1x1 furniture (beds, coffins, a statue):
  dig_tile clears one only when the room code touches that tile.
  Probe: "Inappropriate dig square" cancels from gamelog byte ~1519.9M.
  Run 102: 1 "Inappropriate dig square" in the 26435 gamelog lines from
  byte 1519900000 (~5.6 expected at the old rate). Check once more next run.
  Run 103: CONFIRMED -> Done: 1 "Inappropriate dig square" in 51329
  gamelog lines from byte 1519900000 (~8 expected at the old 32 per
  200000), the same single cancel as run 102.

- **Refuse chute hatch opened under dump trips in flight (run 100, item 15
  "Dump item: Drop-off inaccessible", system conflict dfai-pit vs DF's
  dumping fed by dump_rotten; Lua deployed ~14:20, tick 225-308449).**
  Gamelog last 60000 lines: bursts of 4-8 "Dump item: Drop-off
  inaccessible" (e.g. 8 at once near line 19465k). dfai-pit's chute hatch
  (dump zone 13087, one tile on hatch 17,17,169) waits for dump trips in
  flight to land, but only HATCH_HOLD = 40 passes: its own drop log
  (site data dfai-pit `opens`) shows 2 of the last 8 drops hit the cap and
  opened with 6 and 7 trips in flight (the bursts), the others waited 0-30
  passes. Fix (dfai-pit.lua): past the cap it keeps waiting, up to 3x, for
  a moment with at most 1 trip in flight. Probe: new `opens` entries
  (`dfhack.persistent.getSiteData('dfai-pit')`) have fl <= 1, held may
  exceed 40; "Drop-off inaccessible" per 20000 gamelog lines from byte
  1517779823 well under the old ~8.
  Run 101: CONFIRMED (outcome) -> Done. Gamelog from byte 1517779823
  (24521 lines, 225 autumn..226-01): 0 "Drop-off inaccessible" (~10
  expected at the old rate). 6 drops since the deploy, all fl=0, held
  0-27: none reached the 40-pass cap, so the new wait-past-the-cap branch
  itself has not run yet; reopen if a burst comes back.

- **Held input orders were all released for 1-3 inputs (run 96, from item
  15; C++ SWAPPED run 96 ~09:19, md5 a6edda85, gamelog line 19379921).**
  Gamelog 19148119..19378943 (220 autumn..224 spring): "Needs logs" 240
  (charcoal 87, ash 79, bolts 61, bins 10) plus "Make lye/potash: Needs
  ash" 22. df-ai.log shows why: every few game weeks "released 5-6 held
  order(s) that need logs: 2 in reach again", then "held 4-5 ... none in
  reach" a week later: Stocks::hold_input_orders released EVERY held order
  as soon as one input was in reach, so all but one or two posted a job that
  cancelled. Fix (stocks_forge.cpp): an inputs budget (= usable) walks the
  orders oldest first; an order is released (or stays out) only while the
  budget lasts (each takes max(1, amount_left)), the rest stay held, logged
  "held N order(s) that need X: only K in reach, kept for the orders ahead".
  Acted at once: 224-04-03 "held 1 order(s) that need an empty barrel or
  pot: only 3 in reach, kept for the orders ahead". Probe next run: from
  gamelog line 19379921, "Needs logs" + "Needs ash" per 20000 lines (was
  ~23) and no released/held flapping for the same order more than the
  input changes.
  Run 97: CONFIRMED -> Done. Gamelog 19379921..19404657 (24932 lines,
  224 spring..summer): "Needs logs" 6 (~29 expected at the old rate),
  "Needs ash" 0. df-ai.log shows the budget at work ("held 5 ... only 2
  in reach, kept for the orders ahead"). The 6 left are charcoal; low.

- **Brewing posted jobs with no empty barrel or pot (run 91, from item 15;
  C++ built md5 644bccf3 with runs 89/90, NOT swapped; window after ~21:45;
  hand hold applied live at 219-t108499, gamelog line 19043446).** Top
  gamelog cancel: "Brew drink from plant: Needs empty food storage item"
  136 per 20000 lines (40 in the last 1000), with "71 free empty barrels".
  All 74 empty barrels and 10 empty pots were CLAIMED as containers by
  food stockpiles (`item.stockpile.id` / pile `storage.container_item_id`:
  145 piles with max_barrels > 0, one empty spare each); DF never gives a
  claimed one to a job. Only 2 unclaimed pots (in the drained cistern,
  walk group not the fort's) and 2 barrels (1 hauled, 1 on a tavern floor
  unused for a year). Two bugs of ours: (1) Stocks' tool count
  (find_item_helper_tool) replaced is_item_free with its own test, so
  food_storage read 65 free (48 caravan pots, 9 at the depot, full ones)
  and no pot was ever ordered; `ai report` said barrel 0/10 (no wood),
  food_storage 65/4. (2) brew orders had no input hold. Fix: tool count
  uses is_item_free (stocks_find.cpp); hold_input_orders gets a 5th hold
  "an empty barrel or pot" for every reaction whose raw reagent has
  FOOD_STORAGE_CONTAINER (BREW_DRINK_FROM_PLANT(_GROWTH), MAKE_MEAD) while
  no unclaimed, free, reachable empty barrel/pot outside buildings and
  location zones exists (condition AtLeast BARREL all+100). Drink is not
  short (5659 / 652 needed). Hand hold: #8200 (23 left) and #8225 (5)
  inactive. Probe: brew "Needs empty food storage" cancels after gamelog
  line 19043446 ~0 once the posted jobs are gone; after the swap `ai
  report` food_storage ~2/4 and a MakeTool large-pot order appears, and
  "stocks: held/released N order(s) that need an empty barrel or pot".
  Run 94: SWAPPED 21:49 (md5 2537b706). The new code acted at once:
  "released 1 held order(s) that need an empty barrel or pot: 96 in reach
  again" (220-06-11), i.e. the hand hold on the brew order is lifted.
  Next: brew "Needs empty food storage" cancels per 1000 gamelog lines
  from here, and `ai report` food_storage.
  Run 95: CONFIRMED -> Done. 0 "Brew drink: Needs empty food storage item"
  cancels in the ~22000 gamelog lines after the swap (19123282..19145331;
  136 per 20000 before).

- **Dye orders posted jobs with no usable bolt (run 89, from item 15; C++
  built md5 947749f0, NOT swapped; window after ~21:45; hand hold applied
  live at 218-t203099, gamelog line 18999059).** After run 88's count fix
  went in (swap 15:4x), "Dye cloth: Needs 1 unused dyeable cloth" kept
  coming (82 per 20000 gamelog lines, 5 in the ~850 lines after the swap):
  orders #8105 (23 left) and #8130 (5), placed by the old plugin, stayed
  active while all 12 undyed whole bolts were unusable: 8 in citizens'
  chests (Box) and 4 fresh on the looms (BUILDING_HOLDER of a Workshop; DF
  doesn't take them for another workshop's job). Fix (stocks_forge.cpp
  hold_input_orders): a 4th hold, "undyed cloth", for DyeCloth while no
  undyed whole bolt outside any building is in reach; its condition counts
  EVERY cloth (DF can't test undyed) with +100 headroom, since cloth is
  woven all the time. Also: a non-needing order's matching condition is no
  longer stripped (only fuel's need changes; any other one is a player's).
  Hand hold (Lua, AtLeast CLOTH total+1000, does not release by itself
  until the swap): both orders active false. Probe: 0 dye cancels after
  gamelog line 18999059 (first ~1030 lines: 0); after the swap "stocks:
  held/released N order(s) that need undyed cloth" and dyed bolts rising
  when bolts reach a stockpile.
  Run 90: hand hold holding: 2 dye cancels in the ~27000 gamelog lines
  after 18999059 (~160 expected at the old rate); #8105 17 left, #8130 5,
  both active false.
  Run 94: SWAPPED 21:49 (md5 2537b706). The plugin lifted the hand
  hold on its first pass: "released 2 held order(s) that need undyed
  cloth: 12 in reach again" (220-06-11). Next: dye cancels per 1000
  gamelog lines from here (a bolt must really be usable now).
  Run 95: CONFIRMED -> Done. 0 dye cancels in the ~22000 gamelog lines
  after the swap (82 per 20000 before); the hold cycles by itself ("held 2
  ... undyed cloth: none in reach" 220-10-02, "released 2 ... 1 in reach
  again" 11-01).

- **Dye-cloth order kept open for cloth that was already dyed (run 88, from
  item 15; C++ built md5 f2e6f772 with runs 85-87, NOT swapped; window after
  ~15:39).** "Dye cloth: Needs N unused dyeable cloth" was the top
  non-container cancel (38 per 20000 gamelog lines). Stocks' cloth_nodye
  count compared each THREAD improvement's own material (the fibre: llama
  hair, cave spider silk) with the dye plants, but DF keeps the dye in the
  improvement's `dye` field (`itemimprovement_threadst.dye.mat_type/
  mat_index`, here PLANT:MUSHROOM_CUP_DIMPLE:MILL), so 1285 of 1591 bolts
  read undyed (really 84, 18 free, 8 free whole bolts in reach) and the
  WatchStock(10) rule kept adding 5 to a DyeCloth order every ~2-6 game
  weeks (#7916, #7969, #8009, #8050, #8077; #8077 26 left, 2 jobs posted
  needing 10000 = a whole bolt). Fix (stocks_find.cpp): a bolt with a dyed
  thread improvement counts as dyed, and only whole bolts (dimension 10000)
  count as dyeable. Live replica of the new count: 8 (< 10, so no new
  order). Probe after the swap: no new "add_manager_order(..) Dye cloth"
  line while whole undyed bolts <= 10; the cancels fall as #8077 drains
  (new cloth is woven undyed, so a few remain).
  Run 89: SWAPPED 15:4x (md5 f2e6f772 matched on the laptop, Planning
  complete stayed 3121477, tick 218-180k -> 196k, no rollback). No new dye
  order since the load; cancels went on from the OLD orders -> item above.
  Run 95: CONFIRMED -> Done with the item above (0 dye cancels since the
  swap).

- **Hair spun into useless thread; weave orders counted thread looms can't
  take (run 92, from item 15; run 93 dropped the failed pin: C++ built md5
  0029d395 with runs 89-92, NOT swapped; window after ~21:45).** Chantedink 219: 126 hair threads (reindeer
  52, yak 40, water buffalo 20, mole 9, cow 5) lay on the 4 farmer's
  workshops, 0 hair thread on any stockpile (pile thread lists hold only
  [YARN] wool, silk, plant fibre, metal; wiki Hair: hair thread can't be
  woven). Stocks' `wool` count took every hair_wool/yarn corpsepiece and its
  SpinThread order (material_category strand) spins hair as readily as wool;
  149 loose free true-wool pieces (llama 76, 24:187 41, 24:176 33) were there
  too. Weave cancels ("Weave yarn/thread/silk: Needs 1 unused collected ...
  thread" ~24 + Collect webs 8 per 20000 gamelog lines): the weave count
  took thread in chests (3 yarn in Boxes) and on farmer's workshops (pig tail
  fresh from ProcessPlants). Fix: wool counts [YARN] materials only; the
  spin order is pinned (mat_type/index) to the most plentiful free wool;
  the weave count skips building-held thread and thread outside the fort's
  walk group. Live: orders 8114, 8227, 8263 pinned by hand to llama wool
  (24:186) at 219-t~262k, item_next_id was 1071059. UNKNOWN whether DF
  honours a material on a SpinThread order: probe = new THREAD items with
  id >= 1071059 by material (llama wool only = honoured) and SpinThread
  jobs' job_items mat. If DF ignores it, drop the pin and hold strand orders
  instead. After the swap: no new hair thread, weave cancels ~0.
  Run 92 later: DF validated the pinned orders and posted 4 SpinThread jobs
  with job mat 24:186 (job_items stay -1:-1), none worked yet. The old
  plugin added order 8264 (-1, 30 left) because the pinned ones no longer
  matched its count; the new code pins such orders itself.
  Run 93 (220-t13k..35k): the PIN FAILED. 0 wool or hair thread made
  since the pin (2 new THREAD, both pig tail) while 77 free reachable llama
  wool lay on piles and every citizen had SPINNER; the 4 pinned jobs never
  got a worker in ~155k ticks. Unpinning one job (mat -1): taken within
  ~5800 ticks and spun into llama wool thread. Pin moved to the job item
  instead: not taken in ~7400 ticks. Order material_category.yarn: DF
  still posts the job item as body_part+hair_wool (no filter). Wool pieces
  carry corpse_flags.yarn (hair only hair_wool). Changed (C++
  stocks_queue.cpp, built md5 0029d395 with runs 89-92, NOT swapped):
  no pin; spinning is ordered only while free [YARN] wool exists (amount
  capped by it), and any OneTime SpinThread order with a material is
  unpinned. Live: orders 8114/8227/8263 and 5 posted jobs unpinned by hand,
  8264 back to strand (tick 34774, item_next_id 1077216). DF still spins
  hair when wool and hair are both free; idea for later: dump-mark hair
  pieces and hair thread (useless) in the daily dump pass. Probe after the
  swap: new THREAD by material (>= 1077216), "unpinned order" in the
  stocks reason, weave cancels.
  Run 94: SWAPPED 21:49 (md5 2537b706, rebuilt from af32a1d), tick
  180974 -> 196184 with no rollback, Planning complete count unchanged.
  First 15k ticks: 1 new llama wool thread, 0 hair thread; 8 SpinThread
  jobs, 4 strand orders (8227/8263/8264/8308). Re-probe new THREAD by
  material (>= 1081380) and weave cancels after gamelog line 19123282.
  Run 95: -> Done. 0 hair thread since the swap (no THREAD id >= 1081380
  at all until 220-t348k, then 1) and df-ai placed 0 weave orders since
  (df-ai.log from 220-06-11). The ~24 weave cancels per 16000 gamelog lines
  left come from DF's own "weave all thread" standing order
  (standing_orders_auto_loom = 2) finding the 3-6 threads in citizens'
  chests/bins, not from df-ai. Spinning itself is slow, not broken: 8
  SpinThread jobs wait at the 4 farmer's workshops behind milk, shear,
  plant and cheese jobs (DF posts one job per workshop at a time; 7 of 8
  spin jobs read posting_index -1), and cloth is plentiful (1590), so no
  harm; watch only.

- **A flier sealed in the execution pit kept the civilian alert on all year
  (run 80, system conflict; C++ built md5 91ac02a1, NOT swapped; window
  after ~09:35).** `ai threats`: "Agitated Bushtit Man at 17,17,158:
  HOSTILE FLIER over the fort -> every crossbow squad + civilian alert ...
  not reachable; held by 6 squads" - a captive dfai-pit dropped down the
  refuse chute (11 levels of open shaft under closed hatch 169). df-ai.log:
  civilian alert raised 13 times in 213-12..214-09, on for most of 214
  (06-28..07-23, 07-27..09-21, 09-22..now); gamelog last 20000 lines: 311
  "Slaughter Stray Llama: Animal inaccessible" + ~280 more slaughter/pen
  cancels (animals outside the Safety burrow). Cause: military.cpp
  hostile_flier_over_fort takes an unreachable flier when
  Population::military_target_shootable is true, and that only asked for a
  fort-group tile in a 9x9 box up to 10/15 levels below, walls ignored: a
  fort stair column (16,19,151-158) 2 tiles away behind rock passed. Fix:
  the fort tile also needs a clear line of fire (shot_line_clear: no wall
  but fortification on the way, every level change through open space/stair
  with no closed hatch, bridge or floor grate, no closed door/floodgate).
  Lua replica on the live map: the pit flier 16 box tiles -> 0 with a line
  of fire; pretend fliers 4-9 levels over the yard keep 80-81. Probe after
  the swap: `ai threats` no longer says HOSTILE FLIER for the pit's
  bushtit men, df-ai.log "danger gone: civilian alert lifted" within ~8
  checks with no new "danger on the map" while no real threat, the 6
  squads "let go of" it, and "Animal inaccessible" cancels per 1000
  gamelog lines falling from ~30. Run 81: the top gamelog cancel, 635
  "Collect webs: Needs 10 undisturbed thread" per 20000 lines, is the same
  alert: all 6 reachable webs (z120, cavern 1) lie outside the Safety
  burrow (DF's own standing order makes the loom jobs); count it too.
  At run 81 (215-68k) `ai threats` read the bushtit (now 20,18,157) as
  "not close", alert still ON, flier last seen 1009 ticks before.

  Run 82: alert still on (civ_alert_idx 1). It also explains the wood
  cancels (last 20000 gamelog lines: "Make wooden barrel: Needs logs" 86,
  charcoal 65, ash 60, bolts 47): all 41 free logs lie OUTSIDE the Safety
  burrow. Separately the fort has no reachable tree (`autochop status`: 0
  accessible, 49 inaccessible; 0 surface trees, all trees at z60-69 in
  caverns outside the fort group; 3728 surface saplings/shrubs), so logs
  will run short once the alert lifts. Probe after the swap: those cancels
  per 20000 lines.
  Run 84: SWAPPED 09:36 (md5 1e50849b matched on the laptop, Planning
  complete count stayed 8, tick 216-183729 -> 184621, no rollback). Right
  after the load `ai threats`: "hostile flier last seen never", the pit's
  bushtit man "not close ... not reachable, held by 0 squads" (was HOSTILE
  FLIER held by 6). df-ai.log 216-06-22 "danger gone: civilian alert
  lifted" (8 quiet checks = ~8 game days after the load), no new "danger
  on the map" through 06-27. Baselines for the cancel probe (gamelog line
  18871243 = the swap): last 20000 lines before had 337 Animal
  inaccessible, 245 webs, 45 Needs logs, 13 No water source. Next run:
  count them in the lines after the lift (06-22), and that the alert stays
  off with no real threat.
  Run 85 (216-346k): CONFIRMED. The alert stayed off from 216-06-22 to
  now (no "danger on the map" line since). Last 20000 gamelog lines vs
  the 20000 before the swap: Animal inaccessible 337 -> 0, Collect webs 245
  -> 3, Needs logs 45 -> 0, No water source 13 -> 0. The whole gamelog
  cancel list is down to ~50 per 20000 lines (top: Dye cloth 16, refined
  coal 17).

- **Grazers moved back and forth between two pens (run 81, system
  conflict inside getpasture; C++ built md5 1e50849b, NOT swapped; window
  after ~09:35, batch with run 80).** df-ai.log tail: ~1840 "[PASTURE] X
  moved to a pasture with grass to spare" (SHEEP 466, CAVY 363, GOAT 360,
  RABBIT 327, ALPACA 323), ~20 a game week all of 214. Live watcher (every
  ~100 ticks, 22080 ticks): 18 moves by 12 animals, sheep u14320 4 times,
  all between pens 12858 (5x5) and 12866 (11x11), pairs swapping in the
  same pass. Cause: Plan::getpasture judges a pen twice with two counts:
  branch 1 by the GAME zone (assigned_units: 12866 = 48-52 grazers, need
  1118 on 121 tiles, free -1042) moves animals out of 12866; branch 2 then
  re-judges every pen by the df-ai ROOM's users list (12866: 14 users,
  12858: 10 users vs 6 assigned) and its room search sends 12858's animals
  back into 12866. Fix: a game Pen zone already judged in branch 1 is not
  re-judged by the room count (room search left as is, so newborn grazers
  are still penned, never culled: 0 "no pasture" culls ever in df-ai.log,
  and all 98 grazers have hunger < 50000). Replica of the zone rule on the
  live map: 0 animals would move now. Probe after the swap (from the second
  game day): "moved to a pasture with grass to spare" per game week falls
  from ~20 to a few, and a re-run of the per-unit pen watcher shows no
  animal moving back to a pen it left; 0 "marked for slaughter" lines
  from [PASTURE] or "(no pasture)".
  Run 84: SWAPPED with run 80 (see there). df-ai.log 216-06-14..27 after
  the load: 6 "moved to a pasture" lines (CAVY 3, ALPACA, SHEEP, RABBIT),
  on 06-24/25, i.e. the first days after a load (df-ai's pen choices start
  empty). The last 20000 lines before the swap had stopped at 216-03-23,
  so the before-rate for this year is unclear. Next run: count from
  216-06-28 on per game week, and per animal with the pen watcher.
  Run 85: CONFIRMED. "moved to a pasture with grass to spare" from
  216-06-28 to 216-11-03: 12 lines in ~19 game weeks (~0.6 a week vs ~20
  a week before), at most 3 on one day; 0 slaughter lines from [PASTURE].

- **Pit crusher held for good by livestock remains (run 78; Lua dfai-pit,
  deployed, VERIFIED).** Status read "not crushing, the remains of one of
  our own lie there" with no name: 16 items crushed of 13438 dropped. The
  crusher floor 17,17,158 held 0 dwarf remains but 269 own-civ LIVESTOCK
  pieces (pig 97, goat 163, sheep 3, cats, dogs, geese): our_dead_at took any
  hf with our civ_id, and tame animals carry it. Now only remains of the
  civ's race or a pet (PetOwner set; a named animal with no unit left) hold
  it. Live 214-17k..26k: crushed 16 -> 2539 within a minute, 0 items left
  on the tile, bridge back up, 0 deaths. The 7 dwarves' bodies lie in the
  pen (z157), not on the crusher, and stay.

  Run 78 check of the two pit items below: reseal finished (phase running),
  no new `falls` entry since 213-144286, 0 own-civ deaths 213-280k..214-26k.
  Both CONFIRMED.

- **Seven dwarves shut in under the execution pit died (run 77; Lua dfai-pit,
  deployed; our system, caused after run 76 let the pit move on).**
  Chantedink 213: Monom Kalankol COLLISION t143651 (19,17,157, a fall), then
  THIRST: Zefon (chief medical dwarf) 207560, Aban 210021, Kubuk 210123, Kib
  Nethled 210246, Asen 250590, Dastot (mayor) 257495, bodies in the pen
  (z157) and at the chute foot 17,17,158. All 7 were in one gamelog burst of
  "Dump item: Drop-off inaccessible" (slice line 23338, ~byte 1451.3M)
  followed by fall impacts. Cause: the shaft was open for the reseal and DF
  posted DumpItem jobs for the ~2500 dump-marked items at the chute foot;
  reseal checked ours_below ONCE, ordered the builders' stair out, and the
  RemoveConstruction job ran later with haulers down there. The rescue
  (falls entry 213-144286, phase -> open) placed a down stair at the top
  (18,17,169) whose only stone (jet) lay INSIDE the sealed pen (19,17,157,
  walk group 186 vs fort 222): no worker for ~145k ticks, and the spur
  cap's RemoveConstruction was unreachable too. Fix: while WORKING,
  forbid every loose item in the pen, foot, crusher tile and shaft columns
  (s.forbidden_bait; 12617 at once); a stage-0 construction of ours at the
  stair top or spur with an item out of the fort's walk group gets the item
  forbidden and is re-placed (s.replaced); reseal cancels a pending stair
  RemoveConstruction whenever one of ours is below. Live (213-291k): stuck
  stair re-placed, built within ~2 min, spur cap removed, phase open ->
  builders' hatch. Probe: the next reseal completes with 0 `falls` entries
  and 0 own-civ deaths in the shaft/pen; no DumpItem job whose item lies
  in the shaft while the phase is open..reseal.

- **A planter fell down the refuse chute (run 75; Lua dfai-pit, deployed).**
  Chantedink 212 t343335: Zas Adilekast (Planter, unit 13086) died at the
  chute's foot 17,17,158 (SUFFOCATE; gamelog: 48 "Dump item: Drop-off
  inaccessible" cancels at once, then "The planter ... takes the full force
  of the impact ... loses hold of the withered plump helmets" = a fall of 11
  levels from the dump hatch 16481 at 17,17,169 while carrying rotten food
  to it). dfai-pit records every drop of its own (`opens`, with the gamelog
  byte size): the 8 recorded drops each line up with a cancel burst or none,
  but this burst (gamelog byte ~1448238604) matches NO drop of ours (last
  one at t306079, ~30-47k ticks earlier). Opener not proven. The hatch was
  UNLOCKED (an unlocked hatch is a door in the floor that creatures can open
  to pass; ravens and giant flies were about), and our own drop only checked
  the hatch tile itself (a dwarf one step away can walk on in the ticks it
  stands open). Tested live: dumping works onto a LOCKED hatch (load 14 ->
  165 in 7000 ticks) and `ai trigger 16481 0` still opens a locked hatch
  (shut again within 10 ticks; 165 items dropped). Fix: the chute hatch is
  kept locked every pass; a drop needs nobody alive within 1 tile of the
  hatch and nobody in the chute below; a citizen found below now records a
  `falls` entry (phase, ticks since our last drop, gamelog byte) shown in
  status. Also fixed the stall the rescue left: the 'dig' phase designated a
  down stair in the spur's CONSTRUCTED floor (18,16,158: CarveDownwardStaircase
  job with no worker beside a RemoveConstruction job); it now takes the
  floor up instead. Live: within a minute the spur floor came up, the pit
  went dig -> drop -> cap ("waiting for Rimtar ... to climb out of the pen":
  dwarves fetch the dead planter's gear), hatch forbidden true. Probe: the
  pit back at "running" with drops recorded, 0 own-civ deaths at the chute
  foot, and no `falls` entry; if one appears, its after_drop says whether a
  drop of ours did it.
  Run 77: FAILED as feared: 7 died shut in below during the reseal (see
  the item above, now the main pit item).
  Run 76 (213-142k): the pit was stuck in 'cap' for ~150k ticks (its
  floor job suspended, see Done "Script-placed buildings"); now in
  'reseal', 0 falls recorded. 2508 items lie at the chute foot (no
  crushing since 212-343k) and, with the shaft open for the reseal, DF
  posted ~70 DumpItem jobs to haul foot items back up to the hatch:
  finite, but watch that reseal completes and the crusher clears the
  pile once running.

- **Script-placed buildings that DF suspended stayed suspended forever
  (run 76; Lua dfai-fort-health, deployed).** The pit sat at "flooring over
  the miners' stair" from 212-368k to 213-126k: its floor job (18,16,158,
  material attached, reachable) was suspended after two "Construct
  building: Interrupted by a agitated raven" cancels and never resumed,
  with suspendmanager enabled. Cause: a building placed by
  dfhack.buildings.constructBuilding without items keeps mat_type -1, and
  suspendmanager's isBuildingPlanJob() is just `mat_type == -1`, so it files
  the job under "Managed by buildingplan" (an external reason: never
  unsuspended); buildingplan doesn't own it either. 13 of our scripts place
  buildings that way; 6 df-ai FarmPlot jobs (one, job 73253, years old)
  were stuck the same way. Fix: fort-health check 7 unsuspends suspended
  ConstructBuilding jobs with mat_type -1 that buildingplan doesn't own,
  skipping yard-watch holds and flow > 1, at most 3 tries per job (then
  reported). Live: 7 resumed at 213-131k; by 213-141k all 7 were BUILT (pit
  floor done, pit went cap -> crusher -> reseal; 6 farm plots built), 0
  such jobs left. Watch: status "N left suspended after 3 tries".

- **Patients steered to a hospital with no doctor (run 73, system
  conflict: dfai-hospital-water steering vs df-ai's doctor staffing; Lua
  deployed, C++ built md5 b51abeee with run 72's flier fix, NOT swapped;
  window after ~21:28 2026-12-07).** Tholtig Claspcity (ex-Spearmaster,
  Planter) was hurt by an agitated pygmy mammoth on the surface (211-12-27,
  civilians and unarmed soldiers brawling it) and died SUFFOCATE at
  212-01-06 in a bed of the deep fort's hospital (loc 16, zone 20157, level
  77), the only one left open by the dry-well rule (owner Q10). At death his
  health flags still read rq_diagnosis + needs_healthcare: never diagnosed.
  Loc 16 had NO occupation slots; the four upper hospitals each have a
  DOCTOR. df-ai's update_locations only staffed hospitals of its own
  infirmary rooms, so every dfai-build / deep-fort hospital had no doctor
  (DF 53: only the hospital's DOCTOR holders treat there). Fix: (Lua)
  `has_doctor(ab)`; a hospital counts as serving only when staffed;
  `park_undoctored` closes hospitals with no doctor while a staffed one
  exists, and unpark_all keeps them closed. Live: zone 20157 Active false,
  the 4 staffed upper zones back on ("no free bed with a doctor beside
  lasting water; 1 with no doctor closed"), stable on a second pass. (C++
  population_occupations.cpp) staff every HOSPITAL location of the fort site
  with a zone (not DOES_NOT_EXIST), not only df-ai's infirmaries; a dead
  doctor no longer counts. Probe after the swap: df-ai.log "created DOCTOR
  slot at The Reclusive Pain" then an assign line; loc 16 has a living
  DOCTOR; dfai-hospital-water reopens 20157 and parks the 4 dry ones again
  ("dry hospitals closed"); at the next injury the patient's rq_diagnosis
  clears within a few game days.
  Run 74: SWAPPED 21:31 (md5 b51abeee matched on the laptop, Planning
  complete stayed 8, tick 201609 at the save -> 201729 after, no
  rollback). Within ~3 min df-ai.log: "created DOCTOR slot at The Reclusive
  Pain" + "assigning occupation DOCTOR ... to Edzul Rurlolok, broker";
  loc 16 has a living DOCTOR; zone 20157 Active again and the 4 dry upper
  zones closed (status "4 dry hospitals closed (9 free beds by water)").
  Staffing part CONFIRMED (owner's Q10 rule back in force). Left: at the
  next real injury the patient reaches the deep hospital and rq_diagnosis
  clears.
  Run 75 (212-368k): one patient, Libash Sheshekushrir (Fish Dissector,
  unit 13496) with rq_diagnosis + needs_healthcare, walking (Eat job) at
  27,37,172, not yet in a hospital. Re-check this unit next run: diagnosed,
  or in the deep hospital (zone 20157), or still waiting.
  Run 76 (213-122k): Libash (unit 13496) alive, rq_diagnosis and
  needs_healthcare both cleared within a season, 0 patients fort-wide,
  0 own-civ dwarf deaths in 213. CONFIRMED -> Done.

- **Crossbow squads took and dropped a circling flier every 200 ticks (run
  72, system conflict: tag_enemies' order rule vs its own prune; C++ built
  md5 dbab9df1, NOT swapped; window after ~21:28 2026-12-07).** df-ai.log
  211-05-28..08-25: "Ordering squad <X> to kill Agitated Giant Bluejay:
  hostile flier over the fort" 128-135 times for each of the 6 crossbow
  squads (orders 200 ticks apart, e.g. 08-25:0390 and :0590), with no
  cancel line: the prune in tag_enemies drops it silently. `ai threats`
  sampled 18 times over ~2.5 min: HOSTILE FLIER (held by 6) in 2 samples,
  both when it touched down at z176 inside the 40-tile gate box; in the other
  16 it circled at x80-95 / up to 16 levels up, just past the box (entrance
  ~45,52,176 by the samples), "not close", held by 0. Gamelog (last 30000
  lines): ~80 job cancels "Interrupted by a agitated giant bluejay" (Plant
  seeds 21, Drink 11, Store 21, Sleep 9, bolts 9). Fix (military.cpp):
  hostile_flier_over_fort(keep=true) for a flier a crossbow squad already
  holds: 55-tile box, 15 levels up, citizen within 25/10 (take stays 40 / 10
  / 15,6); the prune keeps such a flier unless the squad is hungry, and logs
  "[MILITARY] crossbow squad N lets go of X at x,y,z: out of range / the
  squad must eat" (drops were silent). Probe after the swap (skip the first
  game day): "Ordering squad ... hostile flier" lines per game day per flier
  (~2.6 per squad before), "lets go of" lines, and "Interrupted by a
  agitated" cancels per 1000 gamelog lines (~2.7 now); the bird may also die
  first (5 of 6 bluejays are dead, one to the bunker-roof bolt thrower).
  Run 74: SWAPPED 21:31 with the doctor fix (md5 b51abeee). Baseline before
  (last 20000 df-ai.log lines): Agitated Giant Fly 26 + 19 order lines on
  212-02-02/03, Giant Bat ~5 a game day (02-03..02-17); 113 "Interrupted by
  a agitated" in the last 30000 gamelog lines (to line 18583613). df-ai.log
  baseline line 3213726. Count from the second game day after 212-07-06.
  First read (212-07-14, 13 game days after the load): 0 "hostile flier"
  order lines and 0 "lets go of" (Giant Bat ~5 a game day before); the
  bat may simply be gone, so not yet proof. Re-count at the next flier.
  Run 75: CONFIRMED. df-ai.log after line 3213726 (212-07-06..12-21, ~165
  game days): 92 "hostile flier" order lines for several birds (66 Agitated
  Raven, 26 Giant Fly) = ~0.1 per squad per game day (the bluejay alone was
  ~2.6 per squad per day), and every drop is now logged: 57 "lets go of ...
  out of range" (birds at the map edge, 0,19,191 / 26,0,192). "Interrupted
  by a agitated" job cancels 38 in the ~26000 gamelog lines after 18583613
  (~1.5 per 1000; ~3.8 before).

- **Soldiers sleep on the floor in their squad's "None" sleep months (run
  69; C++).** After run 61's barracks fix, rough-floor thoughts were still
  44 of 45 soldiers (Mud 19, Grass 7; 17 of the last month's 23 own a
  bedroom, 68 dorm beds for 67 bedless). Tallying this year's thoughts by
  the squad's `schedule.routine[cur].month[m].sleep_mode` in the month they
  happened: ~70 rough/mud/grass under None (-1) vs 3 under AnywhereAtWill
  (0), about equal soldier-months each. DF's default "Staggered training"
  keeps None in its old 3-month off blocks (squad 34: T0 .0 .0 .n Tn .n
  ...); df-ai rewrote the orders, never the sleep mode. Fix
  (population_military.cpp training rotation, every pass): None months ->
  AnywhereAtWill (the Off duty routine's value), logged "[MILITARY] squad N
  ...: k month(s) set to sleep in bed at will". Probe: that line once per
  squad after the swap; this year's SleptRoughFloor/Mud/Grass thoughts per
  game month (scratch r69t.lua idea: tally by month) falling from ~20 to
  a few; LackBedroom unchanged is fine.
  SWAPPED run 69 ~15:29 (md5 8cca51a7, Planning complete stayed 8, no
  rollback): 18 "set to sleep in bed at will" lines at 210-05-16, 6 months
  each. Baseline: count rough thoughts with year 210 and year_tick > 153024.
  Run 70 (210-315k): CONFIRMED. Thoughts on living citizens: SleptRoughFloor
  45 -> 1, SleptMud 19 -> 1, SleptGrass 7 -> 0; both left are civilians
  (0 soldiers), from months 6 and 8 (after the swap). LackBedroom 72.

- **No bedroom left for a growing fort (was Open 20; run 46, Lua deployed).**
  Chantedink 199: 184 citizens, 137 Bedroom zones, 54 dwarves with no
  bedroom of their own (36 of them soldiers), 0 Dormitory zones, 78 "lack a
  bedroom" and 34 "slept on a rough floor" (+13 mud, 6 grass) thoughts;
  "[ERROR] AI can't getbedroom" 10-23 a game month, the same ~10 ids over
  and over (captains who lost their rooms in 195 and come back to none).
  Plan::getbedroom only hands out rooms the blueprint holds; nothing ever
  adds sleeping space. Fix: new `dfai-housing` (onMapLoad + helpers list),
  once a game day: no-bedroom dwarves minus dormitory beds (17 per dorm on
  order) >= 9 -> `dfai-build new dormitory 1`, one on order at a time, max
  4 per fort. Live: "54 dwarves have no bedroom and 0 dormitory beds:
  ordered dormitory 1 of 4"; dfai-build "digging a new dormitory at level
  170" (44,41..48,49). 9 free bed items in stock (17 needed). Spring Break
  holiday on (6 days), so digging waits. Probe: `dfai-housing status`
  dormitory beds 0 -> 17, then the second order; SleptRoughFloor/Mud/Grass
  thoughts (34+13+6) falling; getbedroom errors stay (the C++ log line is
  noise once dorms exist: consider logging it once per id).
  Run 47 (199-336k, Harvest Fest on): dug and furnished 16 of 17 (19 of
  20 beds in the box built), the last bed waits on manager order 6054
  (1 left, active) with 0 free bed items and 45 free logs; the holiday
  parks the carpenter. No Dormitory zone yet (zone phase after 17/17).
  Run 48 (200-131k, Spring Break on): dorm 1 DONE: 17/17 beds, Dormitory
  zone 19773 (44,41..48,49,170, active); a citizen with no bedroom (9422)
  seen asleep on one of its beds. dfai-housing ordered dorm 2 (box
  62,41..66,49 z170, furnishing 7 of 17 by its count). Floor-sleep
  thoughts not down yet (SleptRoughFloor 35, Mud 21, Grass 8, LackBedroom
  76: memories, they fade slowly). Move to Done when they fall.
  Run 49 (200-318k, Harvest Fest on): "54 dwarves have no bedroom, 34
  dormitory beds; a dormitory is on order"; SleptRoughFloor 43, Mud 14,
  Grass 10, LackBedroom 74 (up during the holiday). Still waiting.
  Run 61 (206-256k): 184 citizens, 65 with no Bedroom zone, 4 dormitory
  zones with 68 beds ("enough"), but SleptRoughFloor 51, Mud 23, Grass 7,
  LackBedroom 89: the floor sleepers are soldiers held by barracks sleep
  rights (see the item above), not a bed shortage. Waits on that swap.
  Run 69 (210-100k): squad sleep rights 6, 67 bedless vs 68 dorm beds,
  SleptRoughFloor 45 (44 soldiers), Mud 19, Grass 7: the beds are there;
  the cause was the squads' sleep mode (Waiting item above). Close this one
  with it.
  Run 70: closed with the sleep-mode item (floor/mud/grass 45/19/7 -> 1/1/0).

- **Deep fort stair stuck at "1 of 42 to go" for years (run 65; Lua
  deployed).** dfai-deepfort's stair from the fort floor (16,20,118) down to
  its corridor level 77 was dug through, but the top tile, natural floor, got
  a CONSTRUCTED down stair (building 15888, stage 0, from long ago: next id
  20130) whose stone (orthoclase 548589) lay at 16,20,98, inside the shaft
  it was meant to open (walk group 190 vs the fort's 321). Nobody can fetch
  it, DF never swaps it, so the job sat with no worker and the deep fort
  (hospital over the cavern lake) never started. Fix: a natural-floor top
  tile is CARVED (dig DownStair, no material; never marked twice while a dig
  job stands there); an unbuilt construction there is removed; on a
  constructed floor (can't be dug) an unbuilt stair construction whose stone
  is out of reach from beside the site is dropped and re-ordered. Live
  (208-212k): construction removed, "Carve downward staircase" done within
  ~20 s, 16,20,118 StoneStairD, the shaft joined the fort's walk group (184
  citizens in it), deepfort moved on: "digging the deep fort corridor at
  level 77: 0 of 24", 23 tiles marked, a miner on one. Probe: corridor
  N of 24 rising, then "rooms and a well ordered" (hospital first).
  Run 67 (209-165k): STALLED again at 4 of 24 for half a game year: the
  carved stair head 16,20,118 had been covered by a CONSTRUCTED floor
  (blocks, original tile StoneStairD), so the shaft (group 188) was cut off
  from the fort (216) and no miner could reach the corridor's Dig job. The
  tile lies in df-ai's "corridor (veinshaft)" (dfai-plan at), whose room
  fixup floors any open tile it wants as floor; dfai-deepfort had moved on
  to phase 'dig' and never looked at its stair again. Fix (Lua, deployed):
  dfai-deepfort registers its stair column, tunnel and corridor with df-ai's
  keep-open list every pass (`set_keep_open`, as dfai-wellshaft does), checks
  the whole stair every pass after it is dug (blocked -> back to 'stair',
  then back to the phase it left, so rooms are never ordered twice; status
  "stair re-opened N time(s)"), and takes off a constructed floor over the
  stair head (RemoveConstruction, only when it covered a stair or floor,
  never twice). Live: removal job taken by a dwarf at once, StoneStairD again
  within ~2000 ticks, shaft in the fort's group, corridor 4 -> 5 of 24 and a
  miner on tile 6 a minute later. Probe: "stair re-opened" stays at 1, the
  corridor keeps rising, then "rooms and a well ordered".
  Run 68 (209-347k): CONFIRMED. Corridor 24 of 24, rooms ordered: the deep
  fort's hospital is built at level 77 (dfai-build built #8, box
  24,14..32,18), dining hall digging 31 of 45, two dormitories and a food
  store queued; "stair re-opened" stayed at 1 across a game season.

- **Deep dig reported a flooded shaft as a dry Deep Hall (run 66, from Open
  26; Lua deployed).** dfai-deep-dig said "done" for 36 game years while its
  shaft stood 7/7 from level 119 to the hall at 72; it tried a gallery every
  84 days (146 tries, counted as "146 exploration galleries" in the Herald;
  1 was dug), and the tour showed "The Deep Hall" at the bottom. Fix: once
  done, each daily pass scans the shaft column (top..bottom, ~100 tiles)
  for 4+ water: status 'flooded' + flood_top, galleries stop, the hall's
  projects end, a log note; back to done (galleries after 28 days) when it
  drains. dfai-deep.json `galleries` = galleries actually dug; Herald
  "Water Fills The Deep Shaft" card; the tour stop becomes "The Flooded
  Deep Shaft" at the dry stairhead. Live: status "flooded ... from level
  119", json status flooded / flood_top 119 / galleries 1, tour stop
  "The Flooded Deep Shaft@13,26,120", served overlay.html md5 = repo.

- **Overflowing well drowned dwarves in the library hall (was Open 25; run
  64, owner Q9 answer b; Lua deployed).** Chantedink: well 19834
  (12,31,170, dug by dfai-wellshaft into the river-fed cistern aqueduct)
  stood in 1-5 water with 2-4 on its own tile; 30 own-civ DROWN since 202,
  the last 6 bodies at the shaft bottom 12,31,167 (Nish 207-t260430, Logem
  207-t341440 since run 63). Fix (dfai-wellshaft check_retire/retire_step):
  a finished well of its own with water on the well tile and 2+ wet
  neighbours on 3 passes >= 1000 ticks apart is taken down (DestroyBuilding,
  nobody within 1 tile in the same tick), s.done cleared, then a
  constructed floor is ordered when the hole holds <= 1/7 water (nobody
  beside it). Also dfai-fort-health's water search skips 4+ water in a
  planned room (aqueduct/cistern/flooded room). Live: well gone by the
  next check (~30 s later), floor 20091 ordered at 1/7 and built
  (12,31,170 ConstructedFloor at 207-t384720); hall z170 x2-12 y24-34 then
  119 wet tiles, sum 168, max 2. No other well reaches lasting water;
  wellshaft finds no new site. Probe: hall wet sum/max falling, 0 own-civ
  DROWN at x12-15 z167 for a game year (6 in 207 before), Give water
  "No water source" cancels (the fort lost its only working well).
  One more drowned there, Obok Migruretur (Administrator) 207-t368985,
  body 12,31,167: within about a minute of the well coming down (open hole,
  no floor yet until ~207-t384k); before or after the removal can't be told
  from the logs. 31 since 202.
  Run 65 (208-195k): 0 own-civ deaths in 208; 0 "Give water" cancels in 57555 gamelog
  lines; dfai-hospital-water: 3 of 4 hospitals beside lasting water, 25
  wounded, 0 thirsty. Keep waiting to a full game year (~207-385k -> 208-385k).
  Run 66: CONFIRMED over a full game year (207-385k -> 208-388k): 0 own-civ
  deaths in 208 (2 tame animals, old age); last 40000 gamelog lines: 0
  "drown", 0 "No water source", 0 "Dangerous terrain".

- **A smelt order with its ore out of reach blocked all smelting (run 63;
  SWAPPED run 64, 2026-12-07 09:28, md5 22a60fda, Planning complete stayed
  8, clock running at 208-01; no "stocks: held" line yet: 4310 was held by
  hand).** Stocks::queue_use_metal_ore returned "already smelting"
  on ANY SmeltOre order. Order 4310 (magnetite, 1 of 8 left) wanted the
  fort's only magnetite boulder, on an unwalkable cavern tile (4,26,72,
  group 0; citizens' group 2274): "Smelt magnetite ore: Needs magnetite"
  133 in the last 60000 gamelog lines, while 108 tetrahedrite, 31
  malachite, 30 galena, 13 limonite, 12 hematite (+ platinum, garnierite,
  bismuthinite) boulders sat unsmelted. Fix (stocks_forge.cpp): ore is
  picked only from boulders in the fort's walk group; a mat-specific
  SmeltOre order with no reachable boulder of its ore gets an AtLeast
  BOULDER condition at (all of that ore + 1), is sent back to checking, and
  stops blocking; the condition is removed once a reachable boulder exists.
  population_mood's metal_bar_coming ignores held orders. Live (by hand,
  Lua, same rule): order 4310 held at 207-t204439, active false, its job
  gone; gamelog baseline line 18327851. Probe: "cancels Smelt magnetite"
  after 18327851 ~0 (Lua part); after the swap, df-ai.log "stocks: held"
  only for out-of-reach orders, a NEW SmeltOre order for a reachable ore
  and free tetrahedrite falling.
  Run 65: CONFIRMED: 0 "cancels Smelt" in the 57555 gamelog lines after 18327851; df-ai queued new reachable SmeltOre orders (tetrahedrite #7087 208-01-18, #7157 208-06-08).

- **Half of the barracks rooms were only archery ranges (run 62; SWAPPED
  run 64 09:28 with runs 60-63, md5 22a60fda). At 208-01-18 df-ai.log: "had
  no Barracks zone; added it" x3 (zones 20094/20097/20098) and "no
  ArcheryRange zone" x3 (13318/13282/14264), each once. Next: squads
  34/37/39 Sleep on their new Barracks zones.** A barracks room holds a weapon rack and an archery target,
  both `makeroom`, but a room had ONE zone: Plan::make_room_zone returned
  whatever zone the room already had, so the furniture built first decided
  it. Chantedink: rooms 10,35,169 / 58,39,169 / 58,52,169 (7 beds each)
  are ArcheryRange zones 13036/13877/14150 with no Barracks zone (their
  squads 34/37/39, 29 soldiers, can't sleep in their own 21 beds and hold
  rights on shared barracks 13282), and rooms 58,7,171 / 26,68,174 /
  66,52,169 are Barracks zones with no range. Fix: make_room_zone gives a
  barracks room both zones stacked on the same tiles (wiki Archery target:
  "Barracks and Archery Range zones can be stacked"), r->zone_id stays on
  the Barracks; update_military adds the missing zone to finished rooms
  once and re-assigns the room's own squad to its new barracks. Probe after
  the swap: df-ai.log "[MILITARY] barracks room had no Barracks zone;
  added it" x3 and "...no ArcheryRange zone" x3 (each once), squads
  34/37/39 with Sleep on a Barracks zone in their own room, 6 Barracks + 6
  ranges in `ACTIVITY_ZONE`, SleptRoughFloor (51) falling with run 61's fix.
  Run 65: CONFIRMED: squads 34/37/39 hold Sleep on their own new Barracks zones 20094/20097/20098; the add lines appeared once each, never again.

- **Soldiers sleep on the floor: 20 squad sleep rights on 6 bedless or
  8-bed zones (run 61; SWAPPED run 64 09:28, md5 22a60fda). At 208-01-18:
  20 "sleeps at home, not in barracks zone" lines (13282 x14, 13318 x4,
  ranges 13036/13877/14150), once each. Next: SleptRoughFloor over a
  season.** Found verifying the bedroom
  item below: 4 dormitories hold 68 beds for 65 dwarves with no bedroom,
  yet SleptRoughFloor 51 (48 of them soldiers, 29 of those OWN a bedroom),
  Mud 23, LackBedroom 89. DF houses every member of a squad with the Sleep
  right in that barracks and needs one bed per member (wiki Barracks).
  Two fallback writers (population_military "squad had no barracks" and
  Plan::assign_barrack_squad's "range-only squad" fallback) gave Sleep with
  the shared zone: barracks 13282 (8 beds) carried sleep rights for 15
  squads (~146 soldiers), 13318 for 5, 14264 for 1, and 3 archery ranges
  (no beds) for 3 more. Fix: the fallbacks no longer grant Sleep, and
  fit_barracks_sleep (each military update) keeps Sleep only for the
  barracks' own planned squad plus others that fit the built beds left,
  drops it on archery ranges, never adds it back; log line "[MILITARY]
  squad N sleeps at home, not in barracks zone Z". Dry run on the live
  map: 13282 keeps 36 (own), drops 14 others; 13318 keeps 35; 14264 keeps
  40. Probe after the swap: those log lines once per squad (not repeating),
  squad.rooms sleep flags 23 -> ~3, soldiers' Sleep jobs on beds/dorms,
  SleptRoughFloor (51) falling over a game season. Side finding: 6
  finished planned barracks rooms but only 3 Barracks zones (rooms at
  10,35,169 / 58,39,169 / 58,52,169 have none) -> run 62 item above.
  Run 65 (208-195k): CONFIRMED: squad sleep rights 23 -> 6, "sleeps at home" logged once per squad at 208-01-18 only; thoughts SleptRoughFloor 51 -> 36, SleptMud 23 -> 19, LackBedroom 89 -> 66 (memories, still fading).

- **Mid-season replant with no seeds left (run 60; SWAPPED run 64 09:28,
  md5 22a60fda; judge at the late-spring burst, skip the first game day's
  "left fallow" lines after the load).** "Plant seeds: Needs
  plump helmet spawn" 923 in gamelog 18247843..18250481, ending 5 lines
  before "Spring has arrived!" (late winter 205); earlier late-winter
  bursts 345 / 246 / 383. Plump helmets ripen in 25 days (wiki Farming),
  so a plot is harvested and replanted within a season, but
  Stocks::farmplot kept a plot's crop whenever anything was growing in it
  ("don't switch mid-season") with no seed check, so every harvested tile
  posted a PlantSeeds job that was cancelled until the season turned.
  Live: season-0 plump 144 tiles, 37 "free" plump spawn of which 18 are
  plantable (4 on the atom-smasher bridge and 7 on the cistern floor are
  out of reach, 10 held in a workshop, 8 planted ones counted as free).
  Fix (stocks_farm.cpp): the mid-season keep needs need == 0 or seeds left
  (left + held > 0), else the plot goes fallow / to a crop with seeds;
  seed_plantable skips in_building seeds (planted ones passed
  is_item_free). Live test: plot 12898 set fallow mid-season for 1500
  ticks: planted seeds 9 -> 9 (4976 ticks, growing crop kept; restored to plump). Probe after the swap: "Needs
  plump helmet spawn" per season-end (late season) burst, ~0 vs 923, and
  "left fallow" lines per game month not back to the run-48 churn.
  Run 65: CONFIRMED: "Needs plump helmet spawn" 0 in the ~27500 gamelog lines after spring 208 began (through late spring into summer) vs 923 in late winter 205. "left fallow" still ~30-110 lines a game month, up to ~6 repeats per plot per season (plots 19688/19679): low, watch.

- **Seeds in hauling jobs counted as plantable (run 45; C++ built md5
  790686fb, NOT swapped; window after ~15:12 2026-12-06).** Run 46 (old
  plugin, spring 199 start): 118 more "Plant seeds: Needs" in gamelog
  17893566..17916349, 113 of them plump helmet in one burst at
  17901000..17909999 (spring 199 start); seed-check plump 108 tiles / 110
  free seeds by the old count. Same shape as winter: compare at the summer
  or autumn start after the swap (Spring Break runs now, 0 planting). After the run 44
  seed cap, "Plant seeds: Needs" fell to 175 in the 26600 gamelog lines
  after 17866966 (was 2171 in ~19000), but the winter 198 start still had a
  burst: 147 plump helmet spawn (85 in 17882000..17888694, just before the
  Harvest Fest holiday at 17888791). Live (198-329k, holiday on, 0 PLANT
  labor so 0 PlantSeeds jobs): 11 plump plots / 99 tiles, 0 planted; 113
  plump spawn loose (69 on dining chairs, 18 on farm plots, median item id
  783449 of next 784052 = dropped during the holiday) and 20 held by 25
  StoreItemInBag jobs with no worker. Stocks::is_item_free lets items in
  HAULING jobs count as free, so the seed cap counted seeds DF won't hand
  to a planter (StoreItemInBag holds its seeds and blocks the bag's
  contents: wiki Farming#Bugs, DF bug 9004; not proven on our fort). Fix
  (stocks_farm.cpp seed_plantable): a seed in any job, or in a bag that is
  in a job / forbidden / dumped, is not counted. Probe after the swap and
  the holiday: "Plant seeds: Needs" per 1000 gamelog lines at the spring
  199 start (winter 198 start: ~85 in ~6700 lines) and seed-check.lua
  tiles <= plantable seeds. If loose dining-room seeds still cancel with
  planters working, look at DF's item search (chair tiles?) next.
  Run 49: SWAPPED with the fallow fix (~15:14, 200-12-21). Harvest Fest
  holiday runs (15.4 days left at 200-317k), so 0 planting: judge at the
  first season start after the holiday.
  Run 50: CONFIRMED. "Plant seeds: Needs" 47 in the last 40000 gamelog
  lines of 201 (35 plump, 11 dimple; the biggest season-start burst 39),
  was 2171 in ~19000 lines before the seed cap and 113-147 per season-start
  burst after it.


- **Farm plots flip crop <-> fallow (run 48; C++ built md5 c63228e1 with
  the seed item below, NOT swapped; window after ~15:12 2026-12-06).**
  "[FARM] farm plot N left fallow" was 2196 of the last 8000 df-ai.log
  lines (780 in 198, 1045 in 199, 371 in 200 to 04-28), the same plots
  again and again (19688: 328 lines, seasons 1-3 together every 2-6 game
  days). The line only logs on a crop -> fallow change, so each one is a
  flip: a partly covered plot (left seeds > 0 but < its tiles) went fallow
  whenever a few seeds left the free count, and took the crop back on the
  next pass. Fix (stocks_farm.cpp farmplot): a plot keeps its partly
  covered crop while any seed of it is left; a fallow plot takes a partly
  covered crop only with at least min(tiles, 5) seeds left. Probe after the
  swap: "left fallow" lines per game month (199: ~87) down to a handful,
  and seed-check tiles still <= free seeds + one plot.
  Run 49: SWAPPED 2026-12-06 ~15:14 (md5 c63228e1 on the laptop,
  Planning complete stayed 8, pause false, clock running; old plugin had
  70-129 "left fallow" a game month in 200, plot 19688 412 times in the
  last 20000 lines). After the load (df-ai.log line 3183724, 200-12-21): a
  one-off burst of 237 on 12-21/22 (fresh plugin state, 75 plots x
  seasons), then 22 in 12-23..12-28 and 23 at the spring 201 turn; no plot
  more than 3 times. Too short to judge: count lines per plot and per game
  month from 201-01-02 on (old plugin: same plot every 2-6 days).
  Run 50 (201-206k): NOT fixed. 392 "left fallow" in 201-01..06 (43-120
  a game month, 61 plots, plot 19679 49 times), 74% of them for seasons
  other than the current one (by distance: +0 96, +1 110, +2 73, +3 90).
  Two causes: (1) seeds in PlantSeeds jobs (18-29, swinging every 8 s) and
  in bag-hauling jobs (20-38) leave the plantable count while their tiles
  still count as needing a seed, so a marginal plot's "left" dips below
  0 and back; (2) seasons 2-3 ahead were re-decided against today's
  stock, which this season's planting eats until the harvest. Fix (C++,
  built md5 1ec481af, NOT swapped; window after ~21:14 2026-12-06):
  count_seeds keeps a `seeds_held` count (seeds in a job or bag, not
  forbidden/dump/trader) used only to KEEP a crop (left + held > 0), and
  seasons 2+ ahead are no longer re-decided. Probe after the swap (skip the
  first game day): "left fallow" per game month and per relative season;
  +2/+3 should be ~0, +0/+1 well under 96/110 per half year.
  Run 54: SWAPPED 2026-12-06 ~21:31 (md5 264c8332 on the laptop,
  Planning complete stayed 8, pause false, clock running at 203-06-18).
  df-ai.log baseline line 3192280; count from 203-06-20 on. Same swap:
  run 51's `ai cistern` flush is CONFIRMED (run_command_silent output
  0 -> 1605 chars).
  Run 55: CONFIRMED. 225 "left fallow" lines from 203-06-20 to 203-11-15
  (~5 game months, was 392 in 6): seasons +2/+3 0 (were 73/90 per half
  year), +0 61 / +1 164, of which 129 are the once-per-plot decision on the
  first day of a season (07-01, 10-01); 96 other lines; worst plot 9 lines
  (was 49). Residual: a few +1 flips per plot per season (19688 season 3
  x4), low.

- (the loop adds items here with the number that moved)
- Fertilize every plot at 5 potash (run 55 -> swap run 59 -> run 60):
  "Fertilize field: Needs potash" ~10 per 1000 gamelog lines before, ~0.9
  with the Lua part, 0 in the ~15300 lines after the swap (18240785..
  18256043).
- Yearly unforbid freed items lying in deep water (run 56 -> swap run 59 ->
  run 60): df-ai.log 206-01-01 "stocks: yearly unforbid left 460 item(s) in
  deep water forbidden". (The drownings themselves are Open 25.)
- Soldiers drowned fetching water from dry wells (run 53 flask guard ->
  run 59): "Fill waterskin" cancels 1 in the ~120000 gamelog lines after
  18117432 (the one before the switch; ~0.6 per 1000 before), 0 squads on
  Water. The drownings that went on are the library-hall well (Open 25),
  not flasks.
- Tavern/infirmary/pump room flood (was Open 0e, runs 30-36 -> run 47):
  floodguard door locks + cistern jam rule; 0 own-civ drownings from
  195-06-24 (item 22, watch) through 199-336k, 4 game years; flooded
  rooms left as they are (owner Q5).
- Trade goods out of the haulers' reach (run 27 -> run 33 cache fix ->
  run 46): caravans 195-07-10 and 198-07-17 logged "Checked 3958 possible
  trade items, marked 168 for the depot (2090 out of the haulers' reach
  skipped)" and traded (198-08-01: 11 stacks worth 8901 for 100 stacks
  worth 3210); "Bring item to depot: Could not find path" 0 in the 49000
  gamelog lines after 17866966 (2296 in the 187 caravan's stay).
- Bedrooms torn down when a citizen leaves the map (run 32 -> run 35
  citizen_hf fix, swapped run 39 -> run 46): "is away for good" 0 lines in
  df-ai.log after 195-07-17 (3.5 game years; ~10 a game month before).
  The getbedroom errors that remain come from having no bedroom left
  (Waiting: dfai-housing).
- Farm plots given more crop tiles than seeds (run 42 -> swap run 44 ->
  run 45): "Plant seeds: Needs" 2171 in ~19000 gamelog lines on the old
  plugin (17847982..17866966, ~114 per 1000) -> 175 in 26600 lines after
  the swap (17866966..17893566, ~6.6 per 1000); plot tiles track free seeds
  (winter plump 99 tiles / ~100 seeds). The winter-start residue is the
  Waiting item "Seeds in hauling jobs".
- Pit hatch opened under incoming dump jobs (run 40/41 -> run 42): "Dump
  item: Drop-off inaccessible" ~24 per 1000 gamelog lines before run 40,
  30 in ~20300 lines after it (8-pass cap), then 0 in the 23033 lines after
  the 40-pass cap (17799187..17822220); chute still dropping (2536 -> 3575).
- Mist ring over a drain (run 26 -> run 27): 28 DROWN deaths in 187 up to
  t298610 (26 between runs 25 and 26), then 0 own-civ drownings through
  188 tick 172644 (~277000 ticks; 188 deaths: 4 tame animals of old age);
  dfai-mist status "stopped, a drain on the tavern floor". The C++ well
  rule (Open 0a) and owner Q4 (mist back on?) still open.
- Holiday slab crew (run 22 -> run 27): during Spring Break 187 the gamelog
  shows 4 crew calls ("N memorial slab job(s) for the dead: 3 dwarves leave
  the party") each followed by engrave completions and "The memorial slabs
  are done"; `dfai-ghost-watch status`: "No ghosts. Every dead dwarf of
  the fort has a memorial slab set" (31 unburied, 0 ghosts).
- Pit tore down its own cap (run 23 -> run 24): "Carve downward staircase:
  Inappropriate dig square" 292 per ~43000 gamelog lines before -> 25 in
  the ~97000 lines after the fix (likely the separate 17,27,175 mark, now
  Open 16); `dfai-pit status` reached "running: 4 in the pen alive, 16
  items crushed, 693 dropped down the chute" (was stuck "1 tiles left").
  Its status text says "the remains of  lie there" with an empty name: small
  bug, noted in Open 16.
- Safety burrow never grew (run 18, swapped run 19 -> run 21): the next
  civilian alert (troll, 179-02-22..03-11, 17 days) logged 0 "Store item
  in bin: Drop-off inaccessible" cancels in the whole gamelog after the
  run-19 baseline 17377597 (before: 10680 in two 3-day alerts).
- Instrument piece orders with a raw the fort lacks (run 17 -> run 18):
  gamelog after the run-17 baseline (21700 lines): 46 "Make lashed case:
  Needs sand" and 41 "Make istrath pipes: Needs clay boulders" cancels, all
  in the first ~20% of lines, 0 in the last ~17000; collection 2 -> 5 of 29
  kinds, status "2 piece order(s) wait for sand/clay".
- dfai-armory bronze weapon orders over-promised (run 15 -> run 16): gamelog
  from the run-15 baseline (17317466) +11200 lines holds 0 "Forge bronze"
  cancels (before: ~190 per 5000 lines). Only combat lines mention bronze.
- (REOPENED run 16: quantity bug, see Waiting) Corpse dumping vs mood release (run 12, swapped run 14): during Libash's
  bone mood (173-09-22..10-01) df-ai.log has 0 "stocks: dump" lines (Id's
  mood before the fix: 147 dumps / 79 releases in 40 days). 23 "[MOOD]
  released ... [bone] [body_part]" lines remained, 1-2 items per pass, with
  no dumper of ours logging: likely new corpses forbidden by DF's standing
  orders (not proven). Libash was also a squad member (drafted 173-02-12)
  while moody; not a problem seen yet.
- Petty crimes never tried (run 8, owner's swap 06:37): Chantedink logged 3
  "[Crime] New crime discovered" (all production-order violations,
  171-08-10, 171-11-24, 172-08-08) and 0 "[Crime] Convicting" lines; the
  last Convicting line in the whole df-ai.log is line 281985 (an old fort's
  year 174), before Chantedink's Planning complete (line 3121477). Run 13's
  "still convicting" alarm came from grepping by year, which matched an
  older fort's 171/172. Not yet seen: a disorderly-conduct case in this
  fort. dfai-prison-watch stays (pardons at thirst > 25000).
- Trade depot before the first caravan (run 10 -> run 11): depot 12986
  built (stage 3/3) and the summer 169 caravan traded at 169-07-13 ("Traded
  2 stacks worth 417 dorfbux for 13 stacks worth 375"), after the 168
  caravan left with nothing.
- Dig stall (run 4): Wetpage retired; dfai-digboost runs in Chantedink: 877
  boosts since load, only 3 never taken, 3 miners working. Memorial hall
  and lake hospital items closed with Wetpage (Chantedink: no ghosts, no
  deep fort).
- No hammerer (run 5, swapped run 7): after the swap "[NOBLES] Meng ... is
  no longer hammerer" logged once, HAMMERER seat histfig -1.
- Laid-up nobles (run 6, swapped run 7): before, every "laid up" line was
  followed by "Appointing" the same dwarf (68 in year 165, 6 in 166-06..07).
  After the swap: Ilral laid up 166-07-08 -> bookkeeper went to Meng, no
  re-appoint of Ilral. (Doren, manager, lying in bed, not yet released.)
- Siege stance verified FAILED by a real siege (77 dead vs 69 before): see Open 0.

## Conflicts found

- Run 266: dfai-declutter hair_pass (marks surplus plain hair for the
  dump) vs Stocks::update_corpses (unmarks corpse pieces the fort can't
  reach): 5 hair pieces at the chute foot flipped every game day for 3
  game months. Fix: declutter skips hair outside the fort group with the
  C++ test (see Waiting).

- Run 83: dfai-hospital-water steering (close dry hospitals, send the
  wounded to the wet one) vs df-ai's civilian alert (civilians held in the
  Safety burrow, cut 4 levels under the bedrooms): the only open hospital
  lay outside the shelter. Fix: no steering to hospitals outside the
  alert's burrows while it is on.

- Run 81: Plan::getpasture zone count (branch 1) vs room users count
  (branch 2) for the same pen: grazers swapped between two pens every few
  hundred ticks. One measure per decision now (Waiting, "Grazers moved
  back and forth").

- dfai-pit (forbids loose items down the open shaft while it works) vs
  df-ai Stocks::update_corpses (unforbids everything at the dump's foot
  once a game day, and all items yearly): 1296 unforbids a day during the
  213-11 reseal (run 79). Fix: hand-off API set_hold_forbidden; the pit
  holds its tiles while working, Stocks leaves held tiles alone.

- dfai-pit's shut-in rescue (puts a construction back on the miners' spur)
  vs dfai-pit's own 'dig' phase (designates a down stair there): a stair
  can't be carved in a constructed floor, so after the rescue for a fallen
  planter the pit sat in 'dig' with a dead CarveDownwardStaircase job and the
  chute stopped dropping (run 75). Fix: 'dig' takes a constructed floor up.

- dfai-hospital-water steering (close dry hospitals, send the wounded to
  the wet one) vs df-ai's doctor staffing (only its own infirmaries): the
  only wet hospital had no doctor; one dwarf died there undiagnosed (run
  73). Fix: staffed-only steering (Lua) + staff every hospital (C++).

- tag_enemies' flier order rule vs its own prune (run 72): one test with one
  40-tile box for taking AND keeping a hostile flier: a bird circling on the
  edge was ordered on landing and dropped 200 ticks later, 6 squads x ~135
  orders in 3 game months. Fix: looser keep test (55 tiles, 15 levels) and
  logged drops (built, not swapped). Look for the same take == keep test in
  other threat rules (agitated_over_fort, near_fort).

- dfai-hospital-water vs itself (flip churn, run 71): a well verdict read
  once per pass on water sloshing around 3/7 opened and shut three
  hospital zones every few passes. Fix: 3-pass hysteresis per well. Same
  pattern to look for in any script that switches something on a single
  water/temperature reading.

- df-ai Plan::fixup_open (floors every open tile in its corridors) vs
  helper scripts that carve stairs through a df-ai corridor: the deep
  fort's stair head was floored over and its 24-tile corridor stalled at 4
  for half a game year (run 67). Hand-off: the helper lists its tiles with
  `set_keep_open` every pass (dfai-wellshaft, dfai-deepfort, and run 68
  dfai-deep-dig, whose shaft was floored at 173 by a later stockpile room).
  Run 68 live scan: of 1044 constructions only that one covers a stair, so
  dfai-ore-scrub, dfai-digboost, dfai-watchpost and dfai-gateturret show no
  floored stair now; give them the list if one ever does.

- population_military shared-barracks fallback + assign_barrack_squad's
  range fallback (Sleep right on a shared zone) vs Plan bedrooms and
  dfai-housing dormitories: 20 squad sleep rights on 8-bed barracks and
  bedless ranges kept soldiers who own a bedroom sleeping on the barracks
  floor (48 soldiers with SleptRoughFloor at 206). Fix run 61 (built).

- Stocks::update yearly "unforbid every item" vs DF's forbid-dead orders
  and our own forbids (floodguard wet items, cage traps): drowned
  dwarves' gear and food in 7-deep water came back as job bait each year;
  ~345 items, 16 drowned in 202-204 (run 56: C++ skip built, Lua re-forbid).

- plan_cistern jam safety (outlet kept shut while the inlet is jammed) vs
  the wells on that cistern (need 3/7): the cistern drained to 2/7 for
  years, wells dry, squads fetched flask water from open water and drowned
  (run 53: 8 in 202). Flask guard (squads carry any drink) built; the
  refill itself is Open 24.

- plan_cistern's breach (channel from above -> walkable ramp from the
  brook) vs plan_cistern's own seal_tap_stair (hatch on the stairhead):
  the seal assumes the stair is the only way in; the breach opened a
  second one. 3 drownings in 201 (run 51; bars refused while the tunnel is wet: open item 23).

- Stocks::farmplot seed cap vs itself (run 48): plots re-decided from zero
  every pass flipped crop <-> fallow as seeds moved in and out of jobs,
  ~3 flips a game day (1045 log lines in 199). Hysteresis built, not
  swapped.

- dfai-holiday (parks all labors) vs population_military full_militia crew
  count (civilians holding a tool labor): 2 dismissals at every holiday
  start, redrafted after (run 36, low, not fixed).

- Population::update_citizenlist (off-map = gone: free + deconstruct the
  bedroom) vs Plan::getbedroom on return (assign + re-furnish): ~200
  pairs a game year for 16 commuting captains (run 32, built).

- plan_cistern monitor (opens the outlet when the cistern is low and
  the inlet "closed") vs a jammed inlet floodgate both it and
  dfai-floodguard read as closed ("closing" flag): river pressure
  through the cistern flooded the tavern level to 7/7 (run 30).

- df-ai tavern well furnish (rebuilds a missing well whenever water lies
  below) vs the emergency fill of that well tile (Discord session, ~t160k):
  df-ai rebuilt it within ~14k ticks and drownings resumed (7 after t225k).
  Also dfai-mist's ring vs the same well: the ring's pump drew through it.
  Fix: run 26 mist drain guard (Lua); C++ well rule = Open 0a.

- dfai-pit 'cap' (floor over the spur) vs dfai-pit's own shut-in rescue
  (reopen when one of ours is below): the cap's builder on the shaft stair
  triggered the rescue, which tore the unbuilt cap down; ~300 impossible
  stair-dig cancels per 1.5 years, pit stuck -> cap built and resealing
  within ~10 min of the fix (run 23).

- dfai-toollabor ranking (nobles last) vs DF tool retention: nobles who lost
  MINE/CUTWOOD kept carrying 2 of 3 picks and both axes; the dwarves given
  the labors had no tool. Before: Dig 66 jobs / 0 worked, FellTree 2 / 0,
  2 miners and both woodcutters idle. After (run 10, tool holders rank
  first): Dig 3 worked (all 3 miners), both FellTree done in under 1 min.

- dfai-ghost-watch's own EngraveSlab do_now vs its ConstructSlab order
  (input starvation): 404 "Needs unengraved slab" cancels per 3000 gamelog
  lines -> 0 in the next 48 lines (run 9).
- population_nobles.cpp no-hammerer (run 5) vs population_justice.cpp
  manage_justice convicting every crime: with no hammerer every sentence is
  jail, and nobody in a small bedridden fort waters the prisoner. 1 death
  (Meng, thirst, caged), 1 more convict (Udil) pardoned at thirst 25108.
  Fix: petty crimes never tried (run 8, not swapped) + dfai-prison-watch.
- population_nobles.cpp laid-up release vs AssignNobles/FillSeats re-appoint
  (broker, manager posts): 68 release+re-appoint pairs in year 165 -> ?
  (run 6, not swapped yet).
- (writer A vs writer B, resource, churn per day before -> after, fix commit)
- Run 240: dfai-build vs dfai-catacomb, the same undug ground picked for a
  storeroom and a catacomb wing (3 overlaps in Chantedink). Fix: shared
  `claimed_at` in dfai-plan (see Waiting).
- population.cpp clear_build_sites (dump items on planned building sites)
  vs population_mood release, a boulder a mood needed: 10 daily flips ->
  ? (run 13, not swapped). Generic fix: every dumper asks mood_wants_item.
- Stocks::update_corpses (dump) vs population_mood release, a skeleton a
  bone mood needs: ~2 flips per game day for 40 days -> ? (run 12, not
  swapped).
- DF's own LoadCageTrap posting vs no empty cage (0 free of 199; 58 of 134
  cage traps sprung, cages full of caged goblins): dwarves took and
  cancelled "Load cage trap: Needs empty cage" endlessly (~3000 in the
  recent gamelog). Before: 76 cancels / 5489 ticks (13.8 per 1000). Fix:
  `dfai-cagetraps` (onMapLoad) holds unworked reload jobs beyond the free
  empty cages. After: 6 / 7566 ticks (0.8 per 1000), 56 jobs held. Still
  needs cages freed (item 4: pit the captives) or made (df-ai MakeCage).
- Candidate (run 4, not fixed): MINE labor went 12 -> 3 citizens within
  ~10 minutes. DF's "Miners" work detail had 12 members (mode 3) while
  dfai-toollabor sets MINE once a game day to its share (3 of 17). Find
  who puts the 12 back (work detail membership vs toollabor's want list),
  count flips per day, give MINE one owner.
- Candidate (run 4) dfai-holiday vs urgent digs: owner decided (Q3) no
  digging crew, but a slab crew; built run 22 (see Waiting).
- Run 211: tag_enemies flier take ("hostile flier over the fort" /
  "agitated creature over the fort") vs the crossbow let-go prune on a
  wild raven roaming the map edge: ~20 order/let-go pairs a game month.
  Fix: 7-day cooldown after an out-of-range let-go (see Waiting).
- Run 272: dfai-ghost-watch's held EngraveSlab jobs (suspended, one per
  dead dwarf) vs DF's 10-job workshop cap: 90 held jobs filled all 9
  Mason's workshops, so the ConstructSlab/ConstructCoffin orders that would
  end the hold never posted (deadlock). Fix: hold the ORDER, not the job
  (see Waiting).
