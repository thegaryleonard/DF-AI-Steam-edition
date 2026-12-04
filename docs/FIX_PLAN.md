# Fix plan (the hourly loop's backlog, see docs/RALPH.md)

Rank by harm. One item per run. Each item: what's wrong (with a number), the
probe that shows it, and what "fixed" looks like.

## Open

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
- **Siege stance (charge at 2:1, fall back under 1.5:1, hold the gate).**
  Needs a real siege. Probe: [MILITARY] lines in df-ai.log during one,
  deaths per siege vs the 69 before.

## Done

- (the loop adds items here with the number that moved)
