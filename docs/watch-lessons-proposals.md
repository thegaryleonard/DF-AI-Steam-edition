# Watch-session lessons → df-ai: proposals not yet built

From the owner's hand-played fort (Salvesneaked, 2026-12-19; notes in
`C:/Users/dad/dfai-stream/manual-play/2026-12-19/lessons.md`). The built parts are on branch
`watch-lessons`. These two need a fresh embark to test, so they're designed but not coded yet.

## 1. River tap with a diagonal pressure break

Owner's tap: river → shaft down → on the cistern level two **corner-only (diagonal) steps** →
tunnel → cistern under the well. Pressure doesn't pass a diagonal-only link, so the fall can't push
water up the well.

df-ai today: the tap A* (`Plan::plan_cistern_tap`, plan_cistern.cpp ~975-1030, moves `M5` =
orthogonal + z+1) and the embark aqueduct BFS (`PlanSetup::handle_special_exits`,
plan_setup_blueprint.cpp ~1259) never step diagonally. Flood safety rests only on the two floodgates
being worked in the right order (`monitor_cistern`), plus the Lua floodguard. Recorded floods:
- Roughnessbell: 19 drowned
- Channelevened: music hall and hospital well flooded
- Chantedink 190: a jammed inlet flooded the tavern and infirmary
- FIX_PLAN #22-#26

Plan:
1. In the A*:
   - Add 4 diagonal moves, legal only on the reserve's z.
   - Both corner tiles of a diagonal must be natural rock and in no room.
   - Carry a `brk` flag in the search state: z+1 moves and the goal need `brk`.
   - If no path exists with a break, keep the old path but don't breach, and log `[WATER] no pressure break`.
   - Reject paths whose diagonal corners are themselves path tiles.
2. In the segment cutter (~1049): cut at every diagonal, so each diagonal tile is its own 1×1 corridor.
   A merged 2×2 bounding box would dig the corners and remove the break.
3. Add `Plan::aqueduct_has_pressure_break()`, checked before "cistern: test channel" and "do channel".
   Existing forts need a grandfather flag.
4. Same rule in `handle_special_exits` for embark-time aqueducts.

Risks:
- Check that dwarves can mine and walk a corner-only link (the owner did by hand).
- Taps that attach mid-aqueduct (`reroute_cistern_aqueduct`) bypass the break.
- Tight rock may give no path.
- Fills are slower.

## 2. Two-level archery range (bolt recovery)

Owner's range:
- targets on a ledge along the far wall
- a one-row channel right in front of them; bolts bounce off and fall to z-1
- a z-1 corridor with its own stair so any dwarf collects the bolts
- racks and stands on the opposite wall
- barracks and range zones overlap

df-ai today: `rooms/templates/generic01_barracks/{north,south}.json` (tlg01 copies it via
`tools/gen_tlg01.py`): one flat 7×8 room, a target at (3,0) with racks beside it.

Plan:
1. Room 0 becomes 7×10:
   - targets at row 0 (x 1, 3, 5)
   - `{"dig":"Channel","construction":"NONE"}` on row 1, x 0..6
   - the furniture rows shift to y2..9
   - racks move to the door wall
2. Add a z-1 corridor under row 1 and a stair corridor to it.
3. Regenerate south and tlg01, then run `tools/bpcheck.py` and `ai validate`.

Must-solve before building:
- **Dig order.** The z-1 corridor must be dug BEFORE the channel. Otherwise the channel leaves ramps,
  and dwarves can walk up onto the ledge.
- **Builder access.** Builders need to reach the ledge. Either place the targets before
  channelling, or leave one unchannelled tile as a walkway.
- **Ammo stockpile.** Add one on z-1 and keep the fallen bolts unforbidden.

## 3. Location value: shared platinum-block wall

Owner trick: a wall of platinum blocks inside several overlapping location zones raises every
location's value (guildhalls, temples). It's fed by a Daily ConstructBlocks INORGANIC:PLATINUM
order. Not designed yet. First check in-game how DF counts the value: placed blocks or a stockpile
of blocks.

## 4. Smaller gaps found but not changed

- **Trade:** cut gems stored in a wooden bin are never offered to elves, because the whole bin is
  refused. Offer the contents loose. `represents_plant_murder` misses paper and plant sheets.
- **Ammo:** the owner uses 2×250 bolts for combat+training. The standing user rule ("metal bolts to
  kill, bone+wood to train") is kept. Ask before changing it.
- **Drink:** the standing brew order keeps <100 regardless of population (the owner ran dry at 77 pop).
  The C++ drink need already scales; check that the Lua order doesn't cap it.
