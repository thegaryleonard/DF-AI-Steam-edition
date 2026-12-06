# Fix plan (the hourly loop's backlog, see docs/RALPH.md)

Rank: system conflicts first, then systems not doing their job, then fort
harm with no system cause found yet (owner's rule: fort health is the
system-health indicator; see docs/RALPH.md step 3). One item per run. Each item: what's wrong (with a number), the
probe that shows it, and what "fixed" looks like.

## Open

22. **Doctor drowned in the cistern with every door unlocked (run 39,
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

0e. **Tavern, infirmary and pump room flooded 7/7 (run 30, Chantedink 190).**
   The cistern's inlet floodgate 13202 (8,31,166) is jammed "closing" since
   185: Mebzuth's skeleton and clothes lie on its tile (he drowned there).
   df-ai and dfai-floodguard both read "closing" as shut, so the cistern
   cycle opened the outlet (13221, 16,31,165) with the inlet stuck open and
   the river pushed up the cistern's wells: z166 tavern + infirmary (x7-30,
   y28-34) and the z167 pump room hold 7/7 water (sums z166 868, z167 973,
   steady), both levers (18,30/18,32,166) under water. 2 more own-civ
   DROWN deaths in 189 after run 29 (t355540 at 17,31,164; t388230 at
   15,31,165). Done run 30: plan_cistern floodgate_jammed/floodgate_shut +
   "keep the outlet shut" (C++, built, NOT swapped; window after ~21:00);
   dfai-floodguard: jam = open, closes the closable gate, finds levers by
   BUILDING_HOLDER (it never found one before): live it closed outlet 13221
   at once (instant lever pull, mild cheat). Left: draining the rooms and
   clearing the jam (owner, Q5). Probe: water sums z166/z167, outlet stays
   closed, `cistern: the inlet floodgate ... jammed` in df-ai.log after the
   swap.
   Run 31: one more DROWN at 190 t169130 (Nil Ralrithol, Planter, body at
   28,31,163 = under infirmary well 16553 at 28,31,166); her last gamelog
   lines: "cancels Eat: Dangerous terrain" (17588222, the last such cancel
   in the gamelog) then "missing for a week". Water steady (z163/164 280,
   z165 287, z166 868; pump room z167 ~428), outlet 13221 still closed,
   inlet 13202 still jammed closing. Three unforbidden doors led from dry
   corridors into the 7/7 rooms (13140 22,35 / 13142 20,35 / 13196
   31,31, all z166). Changed (Lua, live): dfai-floodguard locks doors with
   deep water on one side and dry floor on the other (nobody in the water
   nearby), keeps the ids in site data, unlocks only those when the water
   is down. Live: all 3 locked at once. Waiting: 0 new own-civ drownings
   and 0 "Dangerous terrain" cancels after gamelog line 17588947; unlock
   path untested (needs the water to drop).
   Run 32: door lock part CONFIRMED: 0 own-civ deaths from 190 t169130 to
   191 t228000 (only 3 animals of old age, 1 rat), 0 "Dangerous terrain"
   cancels in the ~23000 gamelog lines after 17588947; the 3 doors still
   locked, water unchanged (z166 868), outlet closed, inlet still jammed.
   Owner Q5: (a) leave the rooms flooded. Left here: the C++ jam rule
   (built, rides the next swap with run 32's batch) and the unlock path.
   Run 36: unlock path CONFIRMED. The water fell (z166 868 -> 697, pump
   room z167 973 -> 98); the infirmary floor is 2-3 deep, so floodguard
   unlocked its east door 13196 ("unlocked door 13196 (water down)") and
   locked door 13147 (25,33,166) between the infirmary and the still 7/7
   tavern room instead (locked list 13140, 13142, 13147). Jam rule acted at
   the run 34 swap. Nothing left to build here; close once the infirmary
   stays dry-ish and 0 own-civ drownings for a game year (0 in 192-193 so
   far). Watch: the reopened infirmary's well 16553 (28,31,166) stands over
   a 7-deep shaft (z165/z164 EMPTY 7), where Nil drowned during the flood;
   the owner's hospital design wants that well, so it stays.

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

20. **No bedroom left for a growing fort (run 35, Chantedink 193).** The
   saved plan holds 132 bedrooms, all finished and owned, none planned or
   free, for 184 citizens on the map (+16 away). Every returning citizen
   logs "[ERROR] AI can't getbedroom" (~25-30 a game month). Find out
   whether the planner ever adds bedroom space when it runs out (dormitory?
   new bedroom wing?) and whether the other ~50 sleep in a dormitory. Probe:
   bedrooms by status/owner in the copied df-ai-plan.dat, citizens with no
   bed (dormitory zones).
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
99. (low, housekeeping; not a pick before the items below) **Skill SKILL.md is over its 100,000-character limit (run 22: 101.8k)**,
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
3. **Hospital order with no site.** `hospital@59,3,174` (beside a frozen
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
13. **Livestock starving (run 16).** Year 174 at Chantedink: a yak cow and
   a mule died of HUNGER (incident death_cause). Probe: grass tiles vs
   assigned grazers per Pen zone (livestock.md), dfai-pastures status.
   Fixed: no tame HUNGER deaths in a year.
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

- **Plots given more crop tiles than seeds (run 42; SWAPPED run 44,
  2026-12-06 ~09:12, dll md5 736ca7db = HEAD b350d2b rebuilt, Planning
  complete stayed 8, not paused).** Top gamelog
  cancel after 17799187: "Plant seeds: Needs plump helmet spawn" 1669 (of
  ~23000 lines), all in one burst 17807000..17812360 (winter 196), by every
  kind of dwarf; also sweet pod 73, rock nuts 42, dimple cup 22. Live 197
  summer: 76 plots, winter assignment plump helmet 342 tiles for 173 free
  spawn, spring dimple cup 324 tiles for 132, quarry bush 279 tiles for 31.
  Cause: Stocks::farmplot ranks crops by seeds/plants/plots but never caps
  tiles by seeds, so every food plot gets the one winter crop. Fix
  (stocks_farm.cpp): count tiles still needing a seed per (season, crop)
  (current season: area minus planted SEEDS in the plot), pick the
  best-ranked crop whose free seeds cover the plot, else the crop with the
  most seeds left, else fallow (plant_id -1, logged once per plot/season
  "[FARM] farm plot N left fallow"); a plot with crops growing keeps its
  crop for the season under way. Probe after the swap: plant_id tile sums
  per season <= free seeds (+ one partial plot), and "Plant seeds: Needs"
  cancels per 1000 gamelog lines at the next winter start ~0 (was 1669 in
  ~5400 lines).
  Run 43 baseline (still the OLD plugin, winter 197 began before the swap
  window): "Plant seeds: Needs" 489 in gamelog 17822220..17847982 (cave
  wheat 317, dimple cup 148, rock nuts 16, pig tail 6, sweet pod 2), in
  bursts (123 in one 1000-line block). Swap window opens 09:10 2026-12-06.
  Run 44: old-plugin spring/summer 198 added 2171 more "Plant seeds:
  Needs" in 17847982..17866966 (569 and 503 in the first two 1000-line
  blocks, last at ~17862000). After the swap the fix ACTED at once:
  121 "[FARM] farm plot N left fallow for season S" lines (198-05-01),
  and plot tile sums now sit near free seeds (season 0 plump helmet 198
  tiles / 171 seeds, was 342 / 173 for winter; season 3 plump 198 / 171;
  season 2 pig tail 207 / 166 and cave wheat 198 / 175: partial plots).
  Outcome still waits: "Plant seeds: Needs" per 1000 gamelog lines after
  17866966 at the autumn start 198-07-01 (old plugin: 500+ per 1000 at a
  season start). If the over-shoot (pig tail +41) still cancels, cap the
  partial plot to the seeds left.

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

- **Bedrooms torn down whenever a citizen leaves the map (run 32, C++
  SWAPPED run 34. Note: the last "free bedroom" line on the OLD plugin was
  192-01-17 (line 3166093), so the churn had already paused ~9 game
  months: judge over a full game year).** Chantedink 190-191: df-ai.log
  (this fort only, lines after Planning complete 3121477) holds ~200
  "free bedroom" / "assign bedroom" pairs for 16 militia captains, ~430
  furnish lines and 274 "[ERROR] AI can't getbedroom" for the same ids:
  update_citizenlist treated a citizen off on the world map like a dead one
  and freebedroom deconstructed their bed/cabinet/chest/statue each trip.
  Fix (population.cpp): an absent but living citizen keeps the bedroom
  (`away_since`); dining/farm/barracks are freed as before; the bedroom is
  freed when they die, stop being citizens or stay away a game year
  ("[Population] citizen N is away for good"). Probe after the swap:
  `free bedroom` lines for this fort's captains ~0 per game month (was
  ~17), `can't getbedroom` falling.
  Run 35: FAILED. After the swap df-ai.log logged "citizen N is away for
  good" for the same captains every few game months (192-10 9, 192-12 13,
  193-01 8, 193-02 11, 193-04 14) and "can't getbedroom" stayed ~25-30 a
  month (214 in 192-10). Cause: DF UNLOADS a unit that leaves the map: all
  16 captains have df::unit::find == null (units.all 2226), so the `!au`
  test called them gone at once (and a unit already unloaded when first
  missed went straight to del_citizen). Their historical figures are alive
  (died_year -1, all 16 found via squad positions). Fix (population.cpp,
  built md5 f2f410eb, NOT swapped; window after ~03:03 2026-12-06):
  `citizen_hf` remembers each citizen's figure; a missing unit is away
  while its figure lives. Probe after the swap: 0 "away for good" lines
  for living captains within a game year, `can't getbedroom` for them ~0
  (but see Open 20: no bedroom is free anyway).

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

- **Trade marked goods the haulers can't reach (run 27, C++ SWAPPED run
  29, 2026-12-05 15:0x; waiting for the 189 autumn caravan).** During the 187 autumn caravan
  (gamelog ~16000-19700) dwarves cancelled "Bring item to depot: Could not
  find path" 2296 times (top cancel of ~32500 lines; captain of the guard
  208, stone carver 164, messenger 157, ...); the depot (12986, 26..30,
  19..23, 175) is in the citizens' group 319 (all 181), but 1100+ loose
  items sit in other groups (433 on the flooded cistern floor 22,31,163 =
  group 0, 642 in the pit pen 17,17,158 = group 186). trade_manager
  `mark_goods_for_trade` marked items with no reach check, and the broker
  waits on every BringItemToDepot job. Fix: skip items whose
  `Items::getPosition` group isn't `Plan::fort_group()`; the "Checked N"
  line now ends "(K out of the haulers' reach skipped)". Probe at the
  first caravan after the swap (188 autumn): that log line with K > 0, and
  `grep -c "Bring item to depot: Could not find path"` in its stay ~0.
  Run 33: FAILED the other way. The 191 autumn caravan (the first after
  the swap) logged "Checked 0 possible trade items, marked 0 ... (5013 out
  of the haulers' reach skipped)" and "Nothing we want and can afford";
  0 path cancels after gamelog 17539423, but nothing was traded
  (sentiment "terrible"). Cause (likely): Plan::fort_group cached the
  citizens' walkable group id for 1200 frames (frame_counter moves only
  ~300 per 10 real min here, so up to ~40 min of play), and DF renumbers
  walkable groups when the map changes (citizens' group 319 in 188, 244
  now). Live now: 183/183 citizens and 226 of 256 sampled goods in group
  244, so a fresh id works. Fix (plan.cpp, C++ built md5 2a54e2eb, NOT
  swapped; SWAPPED run 34 at 21:03): cache for the same game tick only (also
  fixes dig_reachable / ip_dig_unreachable, same helper). Probe at the
  192 autumn caravan: the "Checked N" line with N > 0 and marked > 0, and
  path cancels still ~0.
  Run 36: still no caravan after the swap: df-ai.log holds no "[trade]
  Checked" line in 193 (to 193-10; the last was 192-07-15 on the old
  plugin, marked 195). If none comes by 194 summer, look at why caravans
  stopped (sentiment "terrible" after 191's empty visit?), not the filter.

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

- (the loop adds items here with the number that moved)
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
