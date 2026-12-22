# Safe water for a fort whose only water is a beast lake (design, run 332)

Owner (RALPH Q30, 2026-12-21): "definitely need a well improvement design or a
water pump stack at some point. this well business is eating cycles and is
unsustainable."

## What goes wrong today (Sculpturebells, measured)

- The fort's only water is a cavern lake at z122 (4-5/7 deep). Two forgotten
  beasts live in that cavern.
- dfai-wellshaft's 4 "low wells" (65,17 at z129-132) sit over an OPEN column
  that drops straight into the cavern: 65,17 is open air at z123-127 (cavern
  space) and lake water (4/7) at z122. The shaft stair 66,17 is beside it.
- A dwarf on the stair can see down the column into the cavern. 27 beast
  sightings on the shaft ("Interrupted by a forgotten beast"); a startled
  dwarf's only side step is the hole: 4 dead (115-117) at the column bottom.
- No cover keeps a well working (wiki Well: hatches, bars, grates between a
  well and its water block it). Guard levels of rock above the cavern don't
  help: the well column itself is the fall path.

Root cause: the well's water is the beasts' water, and the well column is a
window into their cavern. Both designs below cut that link.

## Design A (recommended): sealed sump beside the lake, no power

A small cistern dug in solid rock right beside the lake, filled from it by
level (gravity), with a floodgate on the 1-tile inlet. Wells stand over the
cistern, not over the lake.

```
side view (z up)          plan at lake level (z_L)
  z_L+7  W W W  wells        # # # # #
  ...    | | |  sealed       # c c c #      c = cistern (dug, floor at z_L-1)
  z_L+1  rock roof           # c c c #      G = floodgate on the inlet
  z_L    c c c G ~ lake      # c c c #
  z_L-1  c c c floor         # # G # #
                             ~ ~ ~ ~ ~      ~ = lake
```

- Cistern: 3x3, two levels (z_L and z_L-1), all in natural rock (no
  `feature_local` cavern tile in it or its 1-tile wall ring, no aquifer).
- Inlet: one tile between the cistern and lake water at z_L, a floodgate on a
  lever. Water evens out to the lake's level (here 4-5/7 at z_L, 7/7 at
  z_L-1, so wells always find >= 3/7; wiki Well: 7/7 anywhere below counts).
- Wells: a NEW sealed shaft from a fort floor straight down to the cistern
  (well tiles over cistern tiles, stair beside them, the shaft's every level
  closed rock except the well column). No tile of the shaft or cistern sees
  into the cavern: line of sight down the column ends on the cistern's own
  water, and the inlet is a sideways tile at the bottom.
- Gate rule (Lua, every 100 ticks): CLOSED while a great danger, hostile or
  wild creature is within 15 tiles / 3 z of the inlet, or while the cistern
  stands >= 6/7; OPEN otherwise (refill). Same-tick check before opening.
  Closed is the safe default (a reload or a dead loop leaves it closed; the
  cistern holds ~9x7 + 9x5 units = ~1000 well uses at 1/7 per 10 uses).
- Escape: a stair inside the cistern up to the shaft, so a dwarf who does
  fall (from 6+ levels, into 5-7/7 water) can climb out. No beast can be
  there to kill him, which is what killed the four.
- Breach (the one dangerous step): dig the inlet LAST, from above as a
  channel, with the floodgate frame (mechanism + lever) already built on the
  cistern side; nobody in the cistern when it opens (same-tick unit check),
  then close the gate. Done only while no beast is within 30 tiles of the
  inlet.
- Cost: ~30 dig tiles + one floodgate, one lever, 2 mechanisms, 4 wells
  moved. No power, no windmills.
- Old low wells: once the sump's wells stand, dfai-wellshaft takes the four
  low wells over the open column down and floors their column at every
  level (it already floors dead levels, run 327).

Live fit at Sculpturebells (survey r332s.lua, read-only): solid rock block
x63-67, y12-14 (and x63-65 y15) from z121 to z128, with lake water at 65,17
and 67-69,16 one tile south of it at z122 (65,16 and 66,16 are natural wall).
Cistern 63-65,13-15 z121-122, inlet 65,16, new shaft at 64,13 up to a fort
floor; the existing stair 66,17 reaches z129, 3-4 tiles away.

## Design B: pump stack to a cistern near the hospital

Screw pumps (wiki Screw pump): each lifts water ONE level (from z-1 under the
tile beside its input to the tile beside its output), 10 power each; stacked,
power passes through the stack, so one input at the top runs all of them.
Windmills give 20-40 (0 in calm), axles cost 1 power per tile (wiki Axle).

- Lifting from z122 to a cistern on the main fort levels (~z150) = ~28 pumps =
  280 power + ~20 axle tiles from the surface windmills = 8-15 windmills.
- The bottom pump stands in the cavern beside the lake (builders there with
  the beasts); "if anything breaks a pump in your stack, every pump above it
  will be disassembled" (wiki, forgotten beasts named).
- Wins: water near the hospital (short bucket trips), no shaft at all.
- Loses: big build in beast country, power that dies in calm weather, and a
  great deal of code (stack placement, power line, failure handling).

A short stack (2-6 pumps) is Design A's fallback for a fort where no rock
pocket beside the lake sits at the lake's level.

## Generic rule (any fort)

dfai-wellshaft only sinks wells over water that is NOT a cavern lake (no
`feature_local` water and no great beast's walk group reaching it). Over a
cavern lake it builds the sump (Design A) instead; pump stack only when no
sump site exists. Water with no creature access (aquifer, a sealed cistern,
a brook-fed reserve) keeps today's direct wells.

## Status

Design only. Nothing built or dug. The dry-run finder exists (run 333):
`dfai-wellshaft sump [X Y Z]` prints cistern, inlet/floodgate, well and
escape-stair tiles and the nearest beast; at Sculpturebells it picks cistern
63-65,12-14 z121-122, inlet 63,11,122, well 64,12 level 161 (37 sealed
levels). The builder waits for the owner's go (RALPH Q32).
