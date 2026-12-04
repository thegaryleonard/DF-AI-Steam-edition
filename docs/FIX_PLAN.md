# Fix plan (the hourly loop's backlog, see docs/RALPH.md)

Rank by harm. One item per run. Each item: what's wrong (with a number), the
probe that shows it, and what "fixed" looks like.

## Open

0. **Siege massacre, Wetpage 163 late spring (fort-killing).** 70 soldiers
   vs 166 goblins (+trolls), days 03-13..03-17: 77 dwarves struck down/shot,
   pop 94 -> 19 (3 soldiers left); 102 goblins now caged. Deaths split
   between the west gate (x16-23, y48-55, z174-175, OUTSIDE the ring
   18,30..46,58) and inside the fort (z171-173). Order churn: 1812 kill
   orders and 471 cancels in five days ("holding the gate" cancels on
   goblins stepping across the wall line mid-melee, then murder ball
   re-orders). Fix part 1 BUILT, NOT SWAPPED (swap window opens 03:25):
   military.cpp `soldier_engaged()` - never cancel a kill order on an
   invader a soldier stands within 3 tiles of. Swap it at the next window
   with no invaders on the map; probe: Cancelling-vs-Ordering counts per day
   in the next siege. Part 2 NEEDS THE OWNER: 2.4:1 odds can't be held at an
   open gate; options: raise a drawbridge/close the gate when invaders
   outnumber 1.5:1 and fight only what breaks in, or bring civilians'
   Safety burrow further in (civilians died at z173).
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
6. **Shared-resource fights.** The Desk flow chart shows ~14 systems change
   labors and ~20 change jobs. Pick the busiest pair that touch the same
   units/jobs (e.g. dfai-toollabor vs dfai-holiday vs population_labors),
   look for one undoing the other in df-ai.log. Fixed: one owner per
   resource or an explicit hand-off, documented in the module header.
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

## Waiting to verify

- **Memorial halls (ghosts).** A hall was being dug at level 172; once dug,
  dfai-ghost-watch sets up to 20 slabs a day. Before: 27 ghosts, 126 engraved
  slabs unset. Probe: `dfai-ghost-watch status`. Done when slabs set > 0 and
  ghosts falling.
- **Lake hospital (deep fort).** Corridor 15 of 24 dug, hospital next.
  Probe: `dfai-deepfort status`, `dfai-hospital-water status` (served
  hospitals, beds). Done when a hospital by lasting water has beds.

## Done

- (the loop adds items here with the number that moved)
- Siege stance verified FAILED by a real siege (77 dead vs 69 before): see Open 0.
