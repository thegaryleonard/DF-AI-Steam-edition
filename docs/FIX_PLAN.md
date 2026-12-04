# Fix plan (the hourly loop's backlog, see docs/RALPH.md)

Rank: system conflicts first, then systems not doing their job, then fort
harm with no system cause found yet (owner's rule: fort health is the
system-health indicator; see docs/RALPH.md step 3). One item per run. Each item: what's wrong (with a number), the
probe that shows it, and what "fixed" looks like.

## Open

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
0. **Siege massacre, Wetpage 163 late spring (fort-killing).** 70 soldiers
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

## Waiting to verify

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
  them". Swap together with run 12's fix at the next window (after 12:39).
  Probe at the next mood: no "cleared planned building sites" followed by
  "[MOOD] released" for the same job item; the "left N" line if it fires.

- **Corpse dumping vs mood release (run 12, C++ built, NOT swapped).**
  Stocks::update_corpses re-dumped a rhesus macaque skeleton (item type
  CORPSE) that Id's possessed potter needed ("[bone] [body_part]"); the
  mood pass released it again: 79 release / 147 dump lines in 170-11..12,
  thirst 33033 before the mood pass carried it in by hand. The old guard
  skipped only CORPSEPIECE. Fix (stocks_update.cpp): while a mood waits on
  a body part, keep every undumped corpse or part whose corpse_flags are
  bone/shell/horn/pearl/tooth/skull. Checked on live data: the skeleton has
  corpse_flags.bone = true. Swap at the next window (after 12:39 Dec 4).
  Probe after swap, at the next bone mood: no alternating "stocks: dump" /
  "[MOOD] released" lines for the same item.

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

- **Jailed for a petty crime, died of thirst (run 8).** Meng (bookkeeper)
  was accused of a production order violation (mayor's mandate) 166-07-21,
  df-ai convicted him through the Justice menu (manage_justice), with no
  hammerer (run 5) the sentence was jail: "cancels Link a building to
  trigger: In Custody", later "Drink: Caged", dead of thirst 166-11-28 in a
  cage at 31,27,173. Udil (broker) was convicted the same way 167-01-09
  (56 days). Fix 1 (C++, built, NOT swapped: next window after
  2026-12-04 10:30): population_justice.cpp `petty_crime()` - order/mandate
  violations, disorderly, vandalism, building destruction are never tried.
  Probe after swap: no "[Crime] Convicting" line for those crime types;
  `justice` list empty of them. Fix 2 (Lua, live): `dfai-prison-watch`
  (onMapLoad) commutes a living citizen's remaining prison time once
  thirst > 25000 or hunger > 50000. Live: it pardoned Udil at thirst 25108
  (he had not been caged yet), and he drank within ~4000 ticks (2295).
  Still to see: a caged prisoner who is fed normally stays jailed.
  Run 13: FIX 1 LOOKS FAILED. The installed dll (md5 5c976d87..., owner's
  06:37 swap; its pdb holds petty_crime) still logged "[Crime] Convicting
  Ast ... of disorderly conduct" at 171-07-13 (the conviction itself failed:
  "JUSTICE_CONVICT did not open the list of suspects"). Production-order
  violations (3 since) were NOT taken to trial. The only call site is guarded
  by petty_crime(crime->mode) and the accusation text comes from the same
  mode, so this is unexplained: next run, check whether DF changes
  crime->mode after discovery, or whether another build was loaded then.

## Done

- (the loop adds items here with the number that moved)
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
- Candidate (run 4): dfai-holiday vs urgent digs. A calendar holiday
  (Harvest Fest, 26 days) strips every labor incl. MINE while ghosts (41)
  are killing dwarves and the memorial hall waits 0 of 45. The holiday
  already keeps a crew for strange moods; a ghost-memorial crew (or putting
  the holiday off while ghosts walk) would be the same pattern.
