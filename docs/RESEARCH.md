# Research notes (the hourly loop's outside knowledge, see docs/RALPH.md)

One entry per finding: the claim, the source (link), the date, and whether
it was verified on our fort. Newest first. Unverified claims are leads, not
facts.

## Sources that work from here

- DFHack releases and issues: GitHub API (`research.py releases|issues`).
- DF wiki: MediaWiki API (`research.py wiki`). Watch for pre-v50 pages.
- Reddit: only through the PullPush archive (`research.py reddit|comments`).
  Live Reddit blocks scripts and the cloud browser. The archive lags, by
  months at times (newest r/dwarffortress post in it was 2026-03 when
  checked on 2026-12-03).
- YouTube: yt-dlp search and auto-captions (`research.py youtube|transcript`).
- Bay12 forums: plain HTTP fetch works (no helper yet).

## Findings

- 2027-01-01 (run 552) DFHack issues #4836 (closed: "show warning when
  unethical items come along for the ride when selecting bins in the bring
  goods UI") and #4808 (open: "deselect bins when changing selection of
  items within the bin"): selecting a BIN for the depot brings everything in
  it; items inside a bin can also be picked one by one in the UI. So a bin is
  traded whole, and a mixed bin carries every good inside. Verified on our
  fort: yes in effect (df-ai refuses mixed bins, 0 of 1011 tradeable at
  Faintbridges 197); the one-by-one path was not tried.
  https://github.com/DFHack/dfhack/issues/4836
- 2027-01-01 (run 552) Daily sweep: no DFHack release after 53.18-r1
  (2026-12-17); Reddit archive newest 2026-10-05, nothing for our list.

- 2027-01-01 (run 544) DFHack 53.18-r1 `library/xml/df.entity.xml` (local
  tree C:/dfbuild/dfhack-5318r1): `entity_position_assignment` has NO
  init-value on `assigned_army_controller_id`, `histfig`, `histfig2`,
  `squad_id` (st_id/ab_id/vassal_* are -1), and `entity_uniform_item` none on
  `item_color`, `image_thread_color`, `art_image_id/subid`, so a bare `new`
  leaves them 0 while the game itself uses -1 (`squad.assigned_army_controller_id`
  does carry -1). Verified on our fort: yes (190: 15 captains sent to army
  controller 0; r544b probe: the game's 4 uniform templates hold -1 in all
  four colour/image fields). Not reported upstream (the loop never posts).

- 2026-12-31 (run 527) DF wiki Zone#Pit/Pond and Mass pitting
  (https://dwarffortresswiki.org/index.php/Mass_pitting): "multiple reports
  of hostile creatures escaping confinement while pitting"; mitigations: a
  forbidden closed hatch over each hole, every cage directly beside the pit
  (no leading across distance), few dwarves in the pitting area. Verified on
  our fort: yes, it happens (Faintbridges: 6 "cancels Pit/pond ...
  Interrupted by" + 4 "released from confinement" per 60 MB of gamelog)
  with df-ai's pitcage already using the hatch and adjacent queue (FIX_PLAN
  175).

- 2026-12-30 (run 511) daily sweep: no new DF or DFHack release (DFHack
  53.18-r1 of 12-17 is still the newest; we run it). New DFHack items, none
  needing work: PR #6099 (https://github.com/DFHack/dfhack/pull/6099) says
  DF 53.18 PAUSES and asks to enable multithreading when it is off and the
  frame rate drops under 50; our fort runs at ~8 FPS, so checked live:
  `d_init.feature.flags.MULTITHREADING` is true on the laptop (verified yes),
  so that prompt can't freeze the stream. If it is ever found off, that modal
  is a fort-freezer. Issue #6097 (item.lua `condition_type` with a number
  never matches): no script of ours calls it (grep). #6090 (fix/ownership
  crash) noted run 470, not used by us. Reddit archive newest 2026-09-13.
  research.py's GitHub calls failed with Python "certificate has expired"
  while curl/gh worked (Python's OpenSSL vs Windows TLS); get() now retries
  through curl on CERTIFICATE_VERIFY_FAILED.

- 2026-12-30 (run 502) DF wiki Building destroyer
  (https://dwarffortresswiki.org/index.php/Building_destroyer): most
  buildings are "toppled" (deconstructed), leaving the material unbuilt but
  unharmed. The page snippet says nothing about forbidding; on our fort the
  13 slabs toppled in the 186-03 raid were all found forbidden on the floor
  (verified yes, the forbidding itself not attributed with certainty).

- 2026-12-29 (run 482) DF wiki Trading, tips (v53.17,
  https://dwarffortresswiki.org/index.php/Trading): high merchant profit
  raises a civ's trade sentiment, low profit or a loss lowers it, and it is
  the profit RELATIVE to the caravan's initial goods value that counts, not
  the absolute profit; the home civ can't be courted by messenger
  (ImproveTrade), so only profit helps there. Wiki Caravan lists the
  "problems" a visit can have (vanished, hardship, seized, offended, missing
  goods). Matches Faintbridges (run 482, r482m): home caravan Lòr Rafum
  2700-3100 of goods per visit, left +5..+45% (one loss, 178), arrival
  sentiment "terrible" 8 of the last 10 visits; Sodel Ngotan (messenger
  ImproveTrade yearly) "fantastic" even after losses. Not yet verified that
  a ~100% profit lifts the home civ's sentiment (FIX_PLAN 163).

- 2026-12-29 (run 478) DF wiki Tree, Growing trees (v53.17,
  https://dwarffortresswiki.org/index.php/Tree#Growing_trees): saplings
  appear by themselves on free tiles of a fitting biome and need ~3.5 months
  to become trees; they never mature on a tile holding an item, a building or
  a stockpile, and heavy foot traffic kills them. Partly matches Faintbridges
  (686 living surface saplings, 565 dead, 173 on piles/buildings/items, 521
  younger than 50000 ticks, 0 grown trees); the traffic part is not measured
  on our fort (FIX_PLAN 160, Q43).

- 2026-12-28 (run 465) DF wiki Burrow (v53.17,
  https://dwarffortresswiki.org/index.php/Burrow): citizens in active burrows
  take jobs only inside them and never leave them to collect job items, but
  "a dwarf can walk out of a burrow to get to another part of it" (non-
  contiguous burrows work). Basis of dfai-mood-shelter (FIX_PLAN 151) and the
  farm-house shelter add. Walking part not yet verified on our fort (no mood
  in an alert since).

- 2026-12-26 (run 435) DF wiki Scheduling (v53.17,
  https://dwarffortresswiki.org/index.php/Scheduling): an order's
  "Minimum soldiers to follow" (squad_schedule_order.min_count) sets how
  many soldiers follow it; the rest have no order. Off-order soldiers whose
  squad has a training barracks may still do individual drill, and "off-duty
  soldiers with high discipline tend to ignore all civilian labors if
  training is an option"; sparring wants 2+ per training order. Verified on
  our fort: not yet (train_share 50 waits for the r435 swap).

- 2026-12-25 (run 410, daily sweep) DFHack releases: newest is still
  53.18-r1 (2026-12-17), which the game PC runs; nothing new to test.
  GitHub issues: nothing on active units carrying flags2.killed (searched
  "killed unit still active"; only #957 cursecheck, #1246 dead-units).
  Verified on our fort: a raider killed at Sculpturebells 137 came back
  to Faintbridges as a migrant of the same civ with `killed` set, hf
  died_year -1, active and taking jobs (FIX_PLAN 118).

- 2026-12-23 (run 360, for FIX_PLAN 14) DFHack autonestbox source
  (C:/dfbuild/dfhack-5318r1/plugins/autonestbox.cpp, our installed 53.18-r1):
  it never creates, moves or removes a building or zone. It only adds a
  BUILDING_CIVZONE_ASSIGNED ref putting a free tame female egg-layer into an
  ACTIVE, EMPTY Pen zone whose UPPER-LEFT tile (x1,y1) holds a NestBox with
  one contained item and no claimant (or the unit that already claimed it).
  "Not enough free nestbox zones" (once a season) just means no pen of that
  shape exists: df-ai's nest boxes stand in corridor rooms or along the
  indoor pen's walls, never as a pen's top-left tile, so autonestbox does
  nothing for them. Rules autonestbox out as the cause of vanishing boxes.
  Verified on our fort: no (source read; laptop offline).

- 2026-12-22 (run 345, for FIX_PLAN 83 / Q32) Wiki "Floodgate" (v53.18):
  an OPEN floodgate lets liquids, objects AND creatures pass; closed it acts
  as a wall. Wiki "Fortification" (v53.17): passes liquids (not
  vertically), blocks creatures, carved from a smoothed natural wall,
  immune to building destroyers as a construction; bug 3327: a fully
  submerged (7/7) fortification does NOT stop swimmers; bug 5458: 6/7 or
  less blocks them, but strongly flowing 2-3/7 water can push one through.
  https://dwarffortresswiki.org/index.php/Floodgate ,
  https://dwarffortresswiki.org/index.php/Fortification . Used: the sump's
  inlet is a carved fortification facing lake water at 4-6/7 (no gate).
  Verified on our fort: no (design only; laptop offline).

- 2026-12-22 (run 342, for FIX_PLAN 87) Wiki "Bone" (v53.17): dwarves
  won't butcher sapient creatures, and the bones left when a sapient's
  severed limbs rot "cannot typically be used for crafting" (undead
  invaders' bones sometimes can, "presumably a bug").
  https://dwarffortresswiki.org/index.php/Bone . Lead for 87: a goblin-heavy
  fort (sieges, pit) holds many goblin bones that the Daily order's
  "unrotten bone body_part > 10" condition may count while the job's
  reagent refuses them. DFHack issues: nothing on "unrotten" bone gates;
  Reddit archive: one 2010 post only (archive lag, not proof). Verified on
  our fort: no (probe r338bone.lua now splits usable bones sapient/animal
  and by race; laptop offline).

- 2026-12-19 (run 292) Wiki "Standing orders" (v53.17): "Workers gather
  outdoor refuse" toggles whether dwarves gather refuse outside.
  https://dwarffortresswiki.org/index.php/Standing_orders. Verified on our
  fort: YES, and wider than the wording: with it off (default) no dump job
  is posted for ANY dump-marked item on an outside tile (clothing, armour,
  weapons, corpses); on for ~6700 ticks gave 21-78 outside dump jobs.
- 2026-12-19 (run 291) Wiki "Hatch cover" (v53.17): a garbage dump on the
  floor NEXT to a hole with an unlinked hatch piles the items on the hatch
  cover. https://dwarffortresswiki.org/index.php/Hatch_cover. Verified on
  our fort: NO - a 1x1 dump zone beside Chantedink's closed, locked,
  unlinked chute hatch got 39 items in ~3000 ticks, all on the floor tile,
  none on the hatch. The real cause of the dead dump was a stale path index
  (see FIX_PLAN Waiting, dfai-pit refresh_walk).

- 2026-12-13 (run 175) One melt job melts one whole item: the wiki's
  return table lists "Ammo (full stack of 25)" as a single melt (0.3
  bars) and a single bolt as 1/25 of that.
  https://dwarffortresswiki.org/index.php/Melt_item (v53.17). Verified on
  our fort: indirectly - df-ai's melt trim (counting items) and its melt
  placer (counting stack units) disagreed 22-24 vs 2-5 for 5 game months;
  the placer now counts items (C++, waiting for the swap).

- 2026-12-13 (run 172) Hair from butchering spins into thread that can't
  be woven; it can be dyed and used for sutures and book binding. Wool
  (corpse_flags.yarn) is the weavable kind.
  https://dwarffortresswiki.org/index.php/Hair (v53.17). Verified on our
  fort: yes for the split - 2030 hair pieces, 1230 of them yarn (llama,
  sheep, alpaca), the rest cow/yak/buffalo hair; dfai-declutter keeps 50
  plain hair and dumps the surplus only while refuse piles are full.

- 2026-12-13 (run 171) A workshop holding 75+ items (by volume, max 1200
  units each) works 2x slower, each further 25 items one step more, 10x
  at 275+; the fix is stockpile space and haulers, or new workshops.
  https://dwarffortresswiki.org/index.php/Clutter (v53.17, migrated
  section marked "verify"). Verified on our fort: partly - the clutter
  is real (12 shops over 275), and hurrying the haul jobs (do_now) moved
  254 skins out of one tanner's in ~7100 ticks where 0 moved before; the
  slowdown itself was not measured.

- 2026-12-08 (run 79) DF marks items dumped at a garbage dump forbidden by
  itself ("Dumped items are automatically marked as forbidden"), so
  df-ai's daily unforbid at the dump's foot is what makes dumped corpses
  usable/buryable again. https://dwarffortresswiki.org/index.php/Garbage_dump
  (v53.17). Verified on our fort: partly - at Chantedink the chute's foot
  held 0 forbidden items while the pit ran; the 1296/day unforbids came
  from dfai-pit's own forbids during its rebuild.

- 2026-12-06 (run 56) Dwarves walk through water up to 3/7; at 4/7+ they
  cancel the job ("Dangerous terrain"), and at 7/7 an unskilled swimmer
  drowns at once; a dwarf in 4+ water only tries to leave if an exit lies
  within ~20 tiles. https://dwarffortresswiki.org/index.php/Water ,
  https://dwarffortresswiki.org/index.php/Swimmer (v53). Verified on our
  fort: victims cancelled "Eat: Dangerous terrain" days before drowning
  in a channel holding ~345 unforbidden items. Daily sweep: no new DFHack
  release (53.17-r1 newest; 53.16-r4rc1 older); DFHack #6045 (Textures
  module unsafe texture handling, closed 2026-12-02) is worth a look for
  dfai_portrait at the next DFHack update. research.py `reddit` crashed on
  string created_utc from the archive; fixed.

- 2026-12-06 (run 53) Wells need water at least 3/7 deep under them (or
  7/7 somewhere below), otherwise they show "dry"; 10 uses take 1/7.
  https://dwarffortresswiki.org/index.php/Well (v53.17). Soldiers carry
  flasks filled per the squad's supplies setting (q -> equip -> supplies):
  https://dwarffortresswiki.org/index.php/Flask. DFHack structures:
  `squad.supplies.carry_water` (squad_water_level_type None/NoWater/Water/
  AnyDrink); job types FillWaterskin ("from drink area") and
  FillWaterskinItem ("from container"). Verified on our fort: 3 of 4 wells
  over <3/7 or no water, "Fill waterskin: Well dry" cancels by squad
  members before drownings; switching squads to AnyDrink brought
  FillWaterskinItem jobs at once.

- 2026-12-03 Raising drawbridges: the raised wall is 1 z tall, 1 tile
  thick along the chosen raise edge, invulnerable to building destroyers;
  a lever signal acts after 100 ticks; a creature of size >= 1,200,000 on
  the bridge stops it working; lowering destroys what is under it.
  https://dwarffortresswiki.org/index.php/Bridge (v53.17 page) - basis of
  dfai-gate; not yet verified on our fort (bridge still being built).
- 2026-12-04 Hammerer: the DF wiki (v53.17 page) says the hammerer acts
  only on capital crimes, and advises not appointing one if you don't want
  dwarves killed by justice. https://dwarffortresswiki.org/index.php/Hammerer
  Checked on our fort: the "capital crimes only" part is WRONG for us -
  Wetpage's hammerer killed a dwarf accused only of a production-order
  (mandate) violation (df-ai.log: crime 165-04-12, death by the hammerer's
  maul 165-04-15). We now follow the advice: no hammerer.

- 2026-12-03 Daily sweep: no DFHack release after 53.17-r1; no open
  DFHack issue about drawbridges (only #5687 drawbridge-tiles tweak, closed).

- 2026-12-03 DFHack 53.17-r1 (2026-11-09) is the newest release; it's what
  we run. https://github.com/DFHack/dfhack/releases/tag/53.17-r1 - verified.

## 2026-12-04: DFHack site data and a new embark (run 11)

- Claim: `dfhack.persistent.getSiteData/saveSiteData` key the store by
  `World::GetCurrentSiteId()` = `plotinfo->site_id`, falling back to
  `plotinfo->main.fortress_site` only when site_id < 0; DF assigns site_id
  at the first save (on a reclaim it stays -1 until then). Source: DFHack
  issue #5716 and PR #5923 (in 53.16-r2),
  https://github.com/DFHack/dfhack/pull/5923; our tree
  C:/dfbuild/dfhack-5317 library/modules/World.cpp GetCurrentSiteId.
  Verified on our game: the code path yes; whether a fresh embark in the
  same DF session keeps the LAST fort's site_id until the first save: NOT
  yet (dfai-holiday now logs the mismatch at the next embark).

- 2026-12-05 Daily sweep (run 36): no DFHack release after 53.17-r1
  (still what we run); no new DFHack issue on flooding or locations;
  nothing in the Reddit archive on caravans that stop coming (archive
  newest 2025-08). Nothing to act on.

- 2026-12-06 (run 45) Claim: "Store item in container" jobs block access to items already in the container, so stored seeds become unavailable and planting cancels spam (DF bug 9004; workarounds: seed pile takes from links only, or 0 barrels on the seed pile). Source: https://dwarffortresswiki.org/index.php/Farming#Bugs (v53.17 page). Verified on our fort: partly - 20 plump spawn sat in 25 idle StoreItemInBag jobs during a winter-start cancel burst; df-ai now leaves seeds in any job or job-held bag out of its seed count (built, not swapped).

## 2026-12-06 run 47: captains stuck in a "has returned" loop

- DFHack `fix/stuck-squad` (53.17-r1, hack/scripts/fix/stuck-squad.lua):
  only rescues squads whose army has `controller_id ~= 0` but no
  controller, by moving them into a returning squad's or messenger's army.
  Our captains' armies have a valid MOVE_TO_SITE controller: not this case.
  Verified on our fort: yes (read the script, probed the armies).
- DFHack `fix/retrieve-units`: activates units in units.all with
  flags1.inactive and (incoming or merchant/invader): sets move_state,
  clears inactive/incoming, inserts into units.active. Our stuck captains
  have every flags1 bit false, so it would skip them. Verified: yes (read).
- Reddit 1rxmy3m (2026-03, archive): a player recovered a squad member that
  never came home with gui/gm-editor; the unit "was listed as being
  assigned to an army still". Lead only; not verified.

- 2026-12-06 Fertilizing a farm plot takes floor(plot_size/4)+1 potash (DF keeps it as building max_fertilization; current_fertilization counts units applied). https://dwarffortresswiki.org/index.php/Farming#Yield_and_fertilization - verified on our fort yes (9-tile plots read max 3).

- 2026-12-07 Barracks and Archery Range zones can be stacked on the same tiles, and the wiki advises putting the range inside the marksdwarves' barracks; both must be assigned to the squad separately. https://dwarffortresswiki.org/index.php/Archery_target - verified on our fort: not yet (fix waits for the swap).

- 2026-12-07 Squad schedules: the v53 wiki (Scheduling, Barracks, Military F.A.Q.) says nothing about the per-month sleep setting (`squad_schedule_entry.sleep_mode`: None/AnywhereAtWill/InBarracksAtWill/InBarracksAtNeed; the v50 UI hides it). F.A.Q.: soldiers "always leave training temporarily to eat, drink or sleep". Our own tally (Chantedink 210): rough-sleep thoughts ~70 in None months vs 3 in AnywhereAtWill months. https://dwarffortresswiki.org/index.php/Scheduling - verified on our fort: correlation yes, the fix waits for the swap.

- 2026-12-08 (run 76) DFHack suspendmanager (53.17-r1, plugins/suspendmanager.cpp isBuildingPlanJob) treats ANY construction job whose building has mat_type == -1 as "Managed by buildingplan", an external reason it never unsuspends; buildings placed by dfhack.buildings.constructBuilding without items keep mat_type -1. Source: our tree C:/dfbuild/dfhack-5317 (read) and suspendmanager_suspensionDescription on the live job. Verified on our fort: yes (7 such jobs stuck, all built after a manual unsuspend pass).
- 2026-12-08 Daily sweep (run 76): no DFHack release after 53.17-r1 (what we run); no new suspendmanager issue beyond #5777/#5945 (machine deconstruction, fixed). Nothing to act on.
- 2026-12-09 Daily sweep (run 97): still no DFHack release after
  53.17-r1. Merged for the next release: #6043 tailor "universal
  coverage" + bug fixes (we run tailor; re-check its behaviour when the
  owner updates); #6047 fixes a use-after-free in DFHack's Textures
  module (#6045: handles cached across a world load go stale; seen with a
  mod pushing many dynamic textures). Our dfai-portrait only READS
  enabler.textures.raws fresh each time, so not our crash path; note for
  any future texture work. Open #6051 "Caravan omnibus": `caravan happy`
  clears every caravan flag (would break tribute caravans), a planned
  finalize/repair command for caravans that never finalize, and
  `force Caravan` should refuse a second caravan of the same civ. We use
  none of these from code. https://github.com/DFHack/dfhack/issues/6051
  Verified on our fort: no (read only). Reddit archive: nothing new on
  hospitals (newest archived post 2026-09).
- 2026-12-09 (run 101) DF wiki Ammunition (v53.17 page), Bugs: "Marksdwarves
  may not equip ammunition if the squad they are in was not assigned the
  default Archer uniform when it was created" (DF bug 0012008).
  https://dwarffortresswiki.org/index.php/Ammunition Lead for FIX_PLAN 27
  (58 of 60 marksdwarves with empty quivers; df-ai builds squads and ammo
  specs in code). Verified on our fort: no (not yet tested).
- 2026-12-09 (run 102) DFHack issue #4915 "autofix assigned ammo" (open)
  and the Steam thread it links ("Finding out which bolts a marksdwarf is
  assigned to", 2024-09): marksdwarves skip ammo when the stacks DF paired
  with them (unit `uniform.uniform_pickup`, squad `ammo.ammunition[i].assigned`,
  `ammo.ammo_items/ammo_units`) are forbidden or unreachable; DF re-pairs the
  same stacks and reconsiders only when new bolts appear; hand edits of those
  lists must keep them sorted ascending or DF undoes them. Wiki Squad: bug
  0012008 note. https://github.com/DFHack/dfhack/issues/4915
  https://steamcommunity.com/app/2346660/discussions/0/4756452379512383421/
  Verified on our fort: partly. Chantedink's paired stacks are blocked by
  workerless StoreSquadEquipmentItem jobs (a case the thread doesn't name);
  removing the job doesn't help (DF re-creates it within ~2500 ticks), and
  new bolts are made constantly with no re-pairing (FIX_PLAN 27).
  Run 103: the #4915 thread's safer lever works on our case: dropping the
  job-locked stacks from the squad's `ammo.ammunition[i].assigned` (plus
  `ammo_items/ammo_units` and the units' uniform lists) AND removing the
  store job, on a squad IN UNIFORM, let DF assign free stacks that the
  soldiers picked up (squad 35: 0 -> 7 of 10 quivers in ~6000 ticks). On
  an off-duty squad DF re-locks most new stacks in fresh store jobs within
  ~5000 ticks. #6015 (2026-10, open): haulers re-bin single bolts at archery
  ranges; community answer is combine + forbid used ammo. Verified: yes
  (dfai-ammo-unlock).
- 2026-12-10 (run 112) DF wiki Caravan (v53.17 page), "problems" of a
  visit that make the parent civ unhappy: never seen again, suffered
  hardships, seized goods, offended, and "missing goods": the value of the
  caravan's goods when they left was less than when they arrived. Trading
  page: "next year's caravan is partly based on the profits from the
  previous year" [Verify]. https://dwarffortresswiki.org/index.php/Caravan
  Our data: every MERCHANT history event at Chantedink since 195 has
  goods_value_initial = what df-ai bought and goods_value_end = 0
  (df-structures history_event_merchantst; caravan_state has
  export_value_total = goodsvalue_end, offer_value, mood = tolerance).
  df-ai barters by flipping trader flags, not via DF's trade screen.
  Verified on our fort: the event values yes; the cause no
  (dfai-caravan-watch waits for the next caravan, FIX_PLAN 31).
- 2026-12-10 daily sweep (run 117): newest DFHack is still 53.17-r1
  (2026-11-09, matches the install); no new DF build to test. DFHack's
  autochop (plugins/autochop.cpp 53.17) counts a tree as accessible only if
  a citizen can walk to a tile beside its TRUNK base (canWalkBetween), and
  only TREE-material, revealed tiles: saplings never count. Verified on our
  fort: yes (49 visible trees, all at z69 in an unconnected cavern; surface
  in the fort's walk group but only saplings left).
- 2026-12-10 (run 118) DFHack issue #6051 "Caravan omnibus" (ab9rf, from
  a sweep of DF's caravan code): a caravan's goods are items with the
  `trader` flag AND an `ENTITY_ITEMOWNER` ref to its civ; ownership queries
  resolve to the first caravan of that civ; leftover goods after a caravan
  is finalized are "orphaned" and claimable (acquirecivitem). Native
  departure tears down all TRADE_AT_DEPOT jobs. https://github.com/DFHack/dfhack/issues/6051
  Verified on our fort: yes - 2056 items df-ai "sold" (trader flag only,
  no owner ref) still sat in the depot years later; 110 bought items still
  carry ref ent 13. Also: the run-112 note "goods_value_initial = what
  df-ai bought" was a coincidence of 228 (df-ai bought everything); 231
  traded nothing and still reads initial 2965 = import value, end 0.
- 2026-12-11 daily sweep (run 130): DFHack 53.17-r2rc1 (pre-release, today;
  https://github.com/DFHack/dfhack/releases/tag/53.17-r2rc1). Fixes: Textures
  use-after-free when DF clears dynamic texture slots during world load
  (issue #6045, PR #6047: handles kept across DF's texture clear go stale);
  getWalkableGroup widened to uint32 (group ids > 65535 were truncated);
  new `dead-noble` (a dead landholder's successor never migrates; Bay12
  disabled it), `fix/repause`, stuck-invasion notifier (a stuck invasion
  blocks caravans, migrants, diplomats); tailor plans clothes per body plan
  and counts pending orders. Verified on our fort: NO (not installed). Our
  run-127 load crash (DF+0x110809D under overlay_plug render, symbolized
  Textures::getTexposByHandle) fits #6045; unproven until the update.
  DFHack issue #2679 (open): locate-ore can't find coal - irrelevant, df-ai
  reads block_events itself.
- 2026-12-12 daily sweep (run 150): newest DFHack is still 53.17-r2rc1
  (installed since run 142); no new DF build. New on GitHub since run 130,
  nothing that touches us: #6056 Maps API `levelmap` is 32-bit in DF (merged
  to develop, a DFHack-side fix), #6058 Units::teleport special cases, #6057
  dfhack-run no longer crashes when DF isn't running, #6053 faster Lua object
  pushes. Verified on our fort: n/a.
- 2026-12-12 (run 150) DF manager-order item conditions count ITEMS, not
  size: "AtLeast 5 THREAD" passes on leftover scraps while WeaveCloth needs
  one thread of dimension 15000 (job_item quantity 15000; wiki Thread lists
  dimension 1-15000). DFHack `orders import`/export carry `min_dimension`
  (plugins/orders.cpp 53.17-r2rc1). Verified on our fort: yes (7 yarn items,
  5 under 15000; 20 weave cancels in half a game year).
- 2026-12-13 Large pots are hauled under the Haul Item labor and stored in the
  furniture stockpile's "Large Pots/Food Storage" entry (barrels have their own).
  https://dwarffortresswiki.org/index.php/Large_pot - verified on our fort: partly
  (run 160: piles with FOOD_STORAGE on do hold pots; a take-from link moved 2
  barrels and 0 pots in ~112000 ticks with 183/184 citizens on Haul Item).
- 2026-12-13 (run 161) Several keep-N forge orders that each gate on their
  own bar need (AtLeast 1-3 steel bars) all activate on the same bars, since
  DF checks every order's conditions separately; the wiki's armour-suit recipe
  says to gate on a full kit's worth of bars "to avoid cancellation spam".
  https://dwarffortresswiki.org/index.php/Work_orders (Make Full Suits of
  Armor). Verified on our fort: the cause yes (~190 steel forge cancels for 11
  items in one spring); the kit gate's effect waits (FIX_PLAN Waiting).

- **Guildhall/temple petitions and room value (run 177).** Wiki Guildhall:
  2000 room value to be established (10000 grand; x3 on hard economy); "if
  a guild's petition has been accepted but not built after one year, the
  agreement is abandoned"; denying or ignoring gives an unhappy thought.
  Wiki Petition: rejecting gives a negative thought. DF 53 thought types
  RejectedGuildhallPetition 260 / IgnoredGuildhallPetition 261 /
  AbandonedGuildhallAgreement 262 (and Temple 254-256). Sources:
  https://dwarffortresswiki.org/index.php/Guildhall ,
  https://dwarffortresswiki.org/index.php/Petition (read 2026-12-13).
  Verified on our fort: tier-0 halls keep their guilds petitioning (yes,
  ~10900 rejections); the rejection thought: NOT seen (0 in living
  citizens; df-ai rejects by flag, not through DF's screen).

- 2026-12-14 (run 178) Mental breakdown / Tantrum (https://dwarffortresswiki.org/index.php/Tantrum, v53.17 page, stub): a tantruming dwarf starts fist fights that can badly injure others; being hurt adds stress, so one tantrum can spiral. Fits Chantedink 251-09-28: one tantrum (Inkflanks) then 6 strangling deaths in 5 days, 5 in hospital beds. Says nothing on fights continuing inside hospitals. Verified on our fort: the tantrum line and the deaths yes; the hospital carry-over is unproven (FIX_PLAN 42).
- 2026-12-14 (run 179) Guildhall (https://dwarffortresswiki.org/index.php/Guildhall, v53.17): the location screen shows "Agreed to build guildhall" until the requirements are met, so DF ties an accepted petition to the existing location by type/profession and value, not by a location id (the agreement's Location details carry none: applicant, government, site, type, deity_type/data, profession, tier). Verified on our fort: yes - a hand-accepted FARMER petition with a tier-1 farmer hall standing left plotinfo.continuing_agreement_id with flags.convicted_accepted within ~1850 ticks; accepted agreements that stay unmet for a year are dropped from that list with no flag (Chantedink 5702-5708), after which the guild petitions again.
- 2026-12-14 (run 180) df-structures df.entity.xml (DFHack 53.17-r2rc1): `entity_site_link.ab_profile` (entity_site_ab_profilest: abstract building id + purpose_flag residence/place_of_worship/headquarters) is how an entity is tied to a location; worldgen guilds hold {GUILDHALL, residence+headquarters}, religions {TEMPLE, place_of_worship}. df.agreement.xml: Location `tier` 1 = temple/guildhall, 2 = complex/grand, matching contents.location_tier. Wiki Guildhall (v53.17) says nothing on repeat petitions; reddit archive has a removed "Petition for a guildhall that already exists" (1lcdl70, 2025-06). Verified on our fort: fort guilds have no ab_profile and keep petitioning with tier-1 halls standing (yes); that the tie stops them: testing (FIX_PLAN, guild 106 tied 252-208024).
- 2026-12-14 (run 181) Result of the run-180 lead (our own test, no new outside source): tying guild 106 to its hall with an ab_profile {hall, residence+headquarters} moved its petitions from tier 1 to tier 2 (grand guildhall) from the next one on, at the same rate (~9 per 100000 ticks); untied guilds kept asking tier 1. Verified on our fort: yes (252-208024..320184). The tie does NOT stop petitions; the rate is the game's own.
- 2026-12-14 (run 193, daily sweep) DFHack 53.17-r2 released 2026-12-14 (https://github.com/DFHack/dfhack/releases/tag/53.17-r2): rc1's #6045 Textures fix plus PR #6059 (https://github.com/DFHack/dfhack/pull/6059, merged 2026-12-14): `deleteHandle` frees textures only between frames (the render thread could be drawing them) and reuses freed texpos; also dead-noble, fix/repause, stuck-invasion notifier, tailor counts pending orders, caravan speed-up. Open issue #5972: DF may crash on Windows if launched from a shell with stdin redirected to null (our supervisor launches DF directly, not via a redirected shell as far as known - unchecked). Verified on our fort: no (r2 not installed; owner's call, RALPH Q21).
- 2026-12-15 (run 213, daily sweep) No DFHack release after 53.17-r2 (2026-12-14; still FIX_PLAN 45, owner Q21 = not yet). Seeds: DFHack issue #3307 (https://github.com/DFHack/dfhack/issues/3307, open): `combine` on seeds makes farmers plant whole stacks; we do not run combine (onMapLoad/dfhack.init checked). Issue #5396 (open, https://github.com/DFHack/dfhack/issues/5396) asks for a seed-bag consolidator; none ships yet. `seedwatch` is enabled on our fort with target 30 per crop (live check), which caps the free seed pool far below a crop's tile count (pig tail 21 plots = 189 tiles). Reddit archive: nothing on post-holiday planting cancels. Verified on our fort: combine not run (yes); seedwatch target (yes).
- 2026-12-15 (run 216) Squad ammo assignment. DFHack issue #4915 "autofix assigned ammo" (open, https://github.com/DFHack/dfhack/issues/4915, research by amade-w): DF re-evaluates unpicked squad ammo when a member runs out or new ammo is made, prefers the NEWEST stacks, keeps squad `ammo.ammunition[i].assigned` and `ammo_items` sorted ascending (out-of-order edits get reshuffled), and a working hand fix also adds the stacks to members' `uniform.uniforms.REGULAR` + `uniform_pickup`; forbidden/unreachable/other-unit stacks block pickups; several marksdwarf squads conflict over stacks. The author later says "a lot of the assumptions in this thread are incorrect" and the ranged update fixed most issues. DFHack ships `fix/archery-practice` (hack/scripts/fix): splits training ammo into stacks of 5 and assigns them squad-level (insert + sort `assigned` and `plotinfo.equipment.items_assigned.AMMO`). Verified on our fort: squad-level adds were STRIPPED by DF within ~1200 ticks (off-duty, in-uniform idle, both); the "newest stacks" preference picks bolts still held inside the forge that made them (not pickable). Cause of zero assignment still unknown (FIX_PLAN 50).
- 2026-12-15 (run 218) Agitated wildlife. Wiki Creature#Agitation (https://dwarffortresswiki.org/index.php/Creature#Agitation, v53.17): in a SAVAGE biome, woodcutting and fishing may bring "agitated" animals that seek out and attack dwarves; rate and threshold are difficulty settings. DFHack's own `agitation-rebalance` docs (hack/scripts/docs/agitation-rebalance.rst, 53.17-r2rc1 tree) give the mechanics: surface counter `plotinfo.outdoor_irritation` +100 per tree felled (fishing adds too), no agitation below `custom_difficulty.wild_irritate_min`, chance 0-100% over the next `wild_sens`, minus `wild_irritate_decay` once a year, savagery must be > 65; only one wildlife group on the surface at a time, each new group rolls again, so past the threshold the waves never stop. The tool (when enabled) resets the counter to the minimum each time an agitated group arrives (next group calm); its cavern part caps cavern invaders by removing extras at the map edge. Verified on our fort: yes, the state - Chantedink savagery 66, outdoor_irritation 95400 (min 2000, sens 10000 = 100% every group, decay 500/year = ~187 years to fall), autochop 1893 trees felled, 5 agitated giant bluejays alive and 26 dead, agitated wildlife top 4 of the "Interrupted by" cancels (bluejay 556, raven 394, pygmy mammoth 64, giant firefly 61 in the last 15 MB of gamelog), 3 citizens killed by agitated wildlife in 262. That the tool would end the flood: not tested (owner's call, RALPH Q23).
- 2026-12-16 (run 233) Tombs. Wiki Tomb (https://dwarffortresswiki.org/index.php/Tomb, v53.17): one tomb zone holds one dwarf; "a dwarf who dies will be placed in a random available tomb, unless they have a tomb assigned to them specifically". Verified on our fort, and sharper than the wiki: DF assigns every free tomb zone to an unburied dead dwarf at once, OLDEST death first, with no check that the body can be fetched; the assignment never lapses. 56 of 407 tombs at Chantedink were held by dead whose remains lay out of reach or were gone, while 144 reachable corpses had none; unassigning them (setOwner nil) made DF re-assign all 56 to other unreachable dead within a game day. Assigning them to reachable dead by hand (setOwner unit) holds. Daily sweep, same run: no DFHack release since 53.17-r2 (2026-12-14); merged on develop (unreleased): #6063 FPS uncapping during load/save, #6071 crash/hang on exit with remote clients bound to a plugin (we drive the game through dfhack-run), #6068 overlay.lua hardening (our load crashes sit under overlay render, FIX_PLAN 41). Not tested; for the next release.
- 2026-12-17 (run 241) Pitting caged prisoners. Wiki Zone#Pit/Pond (https://dwarffortresswiki.org/index.php/Zone, v53.17): a caged creature assigned to a pit is RELEASED from its cage where the cage stands (the cage is not carried) and led to the pit; hostiles may escape on release. Wiki Mass pitting (https://dwarffortresswiki.org/index.php/Mass_pitting, v53.17): every queued cage directly next to a hole, forbidden hatches over the holes, ONE pit zone over all holes, the animal pile with empty cages off; pitting fails when \"too many dwarves\" are in the area, and a bug: any creature set to be pitted that is inaccessible stops ALL pitting until it is unassigned. Verified on our fort: df-ai design matches (3-tile queue pile beside a forbidden hatch pit); pitting rate 2-6 a year with 181 caged; the one assigned prisoner's PitLargeAnimal job unworked 4 game months (cause not found yet, FIX_PLAN 53).
- 2026-12-17 (run 242) Reddit r/dwarffortress 1lak5yu "This might be a new mass pitting solution" (2025-06, archive): commenters pit caged goblins through a CLOSED unlinked bridge and through hatch covers in v50, and report escapes during release as the known mass-pitting bug. Says nothing on a pit job no dwarf takes. Verified on our fort: our pit is a forbidden closed hatch, so the closed cover is likely not the blocker (FIX_PLAN 53, run 242 ruled-out list).
- 2026-12-17 (run 252, daily sweep) DFHack 53.18-r1 released 2026-12-17 (https://github.com/DFHack/dfhack/releases/tag/53.18-r1): "the main reason for this release is to provide compatibility with Dwarf Fortress 53.18"; also fast save/load (frame-rate limit lifted while saving/loading, on by default; ~33% faster load in their test). Our 53.17-r2rc1 plugins will not load on DF 53.18 (version string check), and dfai_portrait/dfai_missions hard-code per-build DF addresses. Verified on our fort: laptop DF appmanifest buildid 26545836 = TargetBuildID, StateFlags 4, Steam not running (no pending update can slip in). Update is the owner's call (RALPH Q25, FIX_PLAN 54).
- 2026-12-17 (run 253) Wiki Guildhall (https://dwarffortresswiki.org/index.php/Guildhall, v53.17): "If a guild's petition has been accepted, but has not been built after one year, the agreement ... will be abandoned. Should you deny or ignore the petition, the dwarves involved will get an unhappy thought." Verified on our fort: the abandon part yes for TEMPLES (37 AbandonedTemplePetition emotions after df-ai accepted two tier-1 temple petitions in 270 against existing tier-1 temples whose religions have no site link to our site; agreements never fulfilled); the deny part NOT seen (0 Rejected*Petition emotions in living citizens across years of guild rejections, unhappy thought types 254/260 exist in the enum). Thought ids: Accepted/Rejected/Ignored/AbandonedTemplePetition 252/254/255/256, Guildhall 258/260/261/262.
- 2026-12-17 (run 257) Wiki Barracks (https://dwarffortresswiki.org/index.php/Barracks, v53.17), Bugs: "Barracks will not store equipment" (DF bug 1445). The Individual Eq / Squad Eq options are meant to store gear in the barracks' chests/cabinets/armor stands. Verified on our fort: yes in effect. 196 StoreSquadEquipmentItem jobs (all AMMO, 0 worked) locked in-uniform squads' bolts. Clearing squad_eq on ONE squad's barracks (live A/B) took its store jobs from 54 to 1 and its quivers from 1/9 to 4/9 within ~4200 ticks, while the control squads re-locked 7-10 each (FIX_PLAN Waiting, run 257).
- 2026-12-18 (run 261) DFHack issue #4915 "autofix assigned ammo" (https://github.com/DFHack/dfhack/issues/4915, open; Steam-forum research by amade-w quoted there): squad ammo lives in `squad.ammo.ammunition[i].assigned` (squad level) and `ammo_items`/`ammo_units` (stack -> unit pairing, kept sorted by item id); DF re-evaluates unpicked pairings when a unit runs out; it prefers the NEWEST stacks; older squads get first pick at equipment (myk002); several marksdwarf squads conflict over stacks; adding stacks to a squad's `assigned` list (as the squad ammo menu would) lets DF pair them itself, best while off duty. Verified on our fort: yes for the "add to assigned" part. Squad 44 sat at 2 of 700 bolts for 75000+ ticks with ~118000 free; 30 stacks put on its lines by hand (plotinfo lists kept in step) -> DF paired them and quivers went 0/9 -> 9/9 in ~9000 ticks; DF dropped the 8 wood stacks at once (kept metal and bone). Older squads 35-47 stayed full; the two youngest (44, 50) starved, matching "older squads first".
- 2026-12-18 (run 262) DF wiki Cage (v53.17, https://dwarffortresswiki.org/index.php/Cage, "Emptying refuse"): animals that die in a cage leave the corpse inside until it is marked for dumping and a dwarf carries it to a garbage dump; seeds left after cage taming come out the same way. Verified on our fort: partly. df-ai's caged-prisoner pass marks cage contents for the dump, and two fallen soldiers' bodies left their cages only after months (the burial pass kept undoing the mark, run 262 fix). Not yet seen: a dump job for 2 goblin corpses dump-marked in loose cages since ~272-10 (no DumpItem job at 274-01).
- 2026-12-18 (run 268) DF 53.18 release notes (Steam copy, release notes.txt) + DFHack 53.18-r1 docs/changelog.txt (tag tree): DF changed 10 files only (exe, vanilla_interface graphics/info, vanilla_procedural info, data/init/generators.lua, notes); SDL2 unchanged (portrait SDL_Surface reads still valid). DF notes worth watching: "work orders prefer workshops with fewer tasks", announcements now newest-first in the UI, autosave prints over everything. DFHack: new `fastsaveload` (lifts the FPS limiter during staged save/load), MaterialInfo::getToken now CREATURE_MAT:/PLANT_MAT: (we match only COAL/INORGANIC tokens), plugin_shutdown runs with the core suspended (ours wait on no thread), unload/reload over dfhack-run fail when in use (we never hot-unload), struct diffs: job cancel reason TargetTooFarAway appended, a building_id on the work-order screen, interface texpos arrays grew. Since 53.17-r2(rc1) getWalkableGroup returns uint32_t (df-ai kept uint16_t copies; widened). Verified on our fort: addresses yes (byte match in the 53.18 exe), the rest at the swap.
- 2026-12-18 (run 272, daily sweep) No DF/DFHack release since 53.18-r1 (2026-12-17; installed run 269). New DFHack issues/PRs 2026-12-18: #6081 (open) dfhack.persistent / json writes floats with the locale's decimal comma, making the data unreadable (https://github.com/DFHack/dfhack/issues/6081) - our scripts keep site data through dfhack.persistent; the laptop user locale uses "." (sDecimal checked run 272), so not hit here; a player on a comma locale would be; #6079/#6080 (open PRs) autochop burrow-index bug mixing up per-burrow settings - df-ai hands tree felling to autochop, burrow settings unused as far as known (unchecked); #6076 save nothing to site data when no site is loaded. Reddit archive: nothing new on 53.18 (newest matching post 2026-08). Verified on our fort: none yet (leads only).
- 2026-12-19 (run 288, daily sweep) No DF/DFHack release since 53.18-r1 (still the installed one). New DFHack PRs: #6082 (open, https://github.com/DFHack/dfhack/pull/6082) fixes #6081 by always writing "." in JSON floats (not hit here: the laptop locale uses "."); #6075 (open) pushes enum fields to Lua as integers - if merged, Lua probes that compare enum fields with df.X names or print them may change behaviour after a future DFHack update (check our scripts then). Also read the 53.17 docs for item 7: `autotraining` (auto-assigns citizens needing Martial Training to a training squad; df-ai disables it) and `burial` (1x1 tomb zones on unzoned coffins; already used by our scripts). Verified on our fort: none (leads only).
- 2026-12-20 (run 302) Reddit r/dwarffortress 1on6oxq "Miners not picking up picks" (https://reddit.com/r/dwarffortress/comments/1on6oxq/, 2025-11): top comment "Mining is a uniform". Confirmed in DFHack source: manipulator.cpp and autolabor legacyengine.cpp set `unit->uniform.pickup_flags.bits.update` after changing an exclusive (tool) labor; DF then fetches/puts away the pick or axe. Verified on our fort: yes (run 302, picks held 0 -> 10, dig jobs worked 0 -> 7 after dfai-toollabor set the flag).
- 2026-12-20 (run 309, daily sweep) No DF/DFHack release since 53.18-r1 (installed). New DFHack issues: #6083 (open, https://github.com/DFHack/dfhack/issues/6083) autolabor crashes (null read in jlfunc_make::get_labor) on a make job whose workshop is gone or whose job_items is empty - only matters while autolabor is enabled (it is OFF in Furynet, checked); if a fort ever enables it, df-ai/script-made jobs with empty job_items are a crash risk; #6084 is its fix PR. #6085 (+commands run once). Verified on our fort: none (leads only).
- 2026-12-20 (run 315) DF wiki Health care (v53.17 page, https://dwarffortresswiki.org/index.php/Health_care): water is used to clean wounds and to give drink "as patients do not drink alcohol"; orderlies (Feed patients/prisoners) carry food or a bucket of water to patients; a well inside or near the hospital is the advice. Verified on our fort: yes (Sculpturebells 109-05: ~40 "Give water / Clean patient: No water source" cancels, then a bedridden pump operator died of thirst with drink in stock; the fort has no surface water).
- 2026-12-21 (run 318) DF wiki Well (v53.17, https://dwarffortresswiki.org/index.php/Well): "The water can be any distance directly below the well, but it will take a while for the bucket to go down and back up on long distances"; "if your water source is very deep ... thirsty dwarves will swarm the well awaiting their turn"; "It is possible to build wells directly above one another ... They will not obstruct one another"; "Wells cannot function through a stairwell". Verified on our fort: yes for the slow bucket (Sculpturebells well 42 levels over the water: ~2900 ticks a draw, 5 dwarves queued, 47 thirsty) and for stacking (low wells at 126/127 in the same column built and in use within minutes, the top well still working).
- 2026-12-21 (run 319) DF wiki Well (same page): "A well is essentially a hole in the floor, so dwarves can fall through it under the right circumstances. Using a well is safe, while fighting or flooding near a well may not be"; "Enemies that can swim can and will path into your fort through a well". Verified on our fort: yes (Sculpturebells 112: low wells one level over an open cavern lake; a weaver fell through after seeing a swimming forgotten beast, 2 dwarves killed by it in the lake under the wells).

- **Wells can't be covered, and swimmers use them (2026-12-21, run 323).**
  Wiki Well (v53.17 page): "Hatches, floor bars and floor grates will block
  well functionality, if they are between it and the water" (they work again
  only when opened by lever); "Enemies that can swim can and will path into
  your fort through a well"; "A well is essentially a hole in the floor, so
  dwarves can fall through it ... fighting or flooding near a well may not be
  [safe]"; obstacles under a well are fine only below the water's surface.
  https://dwarffortresswiki.org/index.php/Well . Verified on our fort: yes
  for the fall (Sculpturebells 115-29640, a miner on the shaft stair beside
  a low well, interrupted by a forgotten beast seen in the lake, hit the
  bottom of the well column 180 ticks later and was killed there).

- 2026-12-21 daily sweep (run 329): no DF or DFHack release after 53.18-r1
  (2026-12-17), which the game already runs; nothing new in DFHack issues on
  alerts; Reddit archive (PullPush) has nothing on ambush/alert handling
  newer than 2022 (archive lag, not proof). Verified on our fort: n/a.

- **Screw pumps, axles, windmills for a water lift (2026-12-21, run 332).**
  Wiki Screw pump (v53.17): a pump lifts water ONE level, from z-1 under
  the tile beside its input to the tile beside its output, never higher than
  its own level; 10 power; in a stack power passes pump to pump, so one input
  runs all; "if anything breaks a pump in your stack, every pump above it will
  be disassembled" (forgotten beasts named); a manual operator stands on the
  input tile and gives no power to anything else. Wiki Axle: 1 power per
  tile. Wiki Windmill: 40, 20 or 0 power by wind, centre tile must be
  outside. https://dwarffortresswiki.org/index.php/Screw_pump ,
  .../Axle , .../Windmill . Used for docs/water-sump.md (design B sizing).
  Verified on our fort: no (design only).

- 2026-12-22 daily sweep (run 348, laptop offline): no DF release after 53.18
  (Steam news 2026-12-17: "one last planned patch of the year"), no DFHack
  release after 53.18-r1 (the game runs it). Open DFHack PRs/issues that
  touch us (untrusted, unmerged): #6083/#6084 autolabor SIGSEGV in
  jlfunc_make::get_labor when a dwarf's current make job names a building
  that no longer exists or has empty job_items (repro: MakeCrafts with a
  dead BUILDING_HOLDER, autolabor on, crash within 100 ticks; same null read
  in the construct/destroy mappers). Matters only while DFHack autolabor is
  ENABLED: the stream config is manage_labors "game" (ai.cpp enables
  autolabor only for "autolabor"/"labormanager"), so check `enable` on the
  live game before assuming either way. #6081: json encodes floats with the
  locale's decimal comma on Windows (site/world data holding a non-integer
  is lost on the next read); 55 of our scripts use site data - harmless on
  an en-US locale, check the game PC's locale if site data ever "resets".
  #6076: site-data saves become a no-op with no site loaded (was a Lua
  error). #6075: enum fields pushed as integers (getOuterContainerRef().type
  was `true`; we never call it). #6085: `+command` on DF's command line
  hangs startup since #5625 (our supervisor loads through the title screen,
  not `+load-save`). scripts #1663: makeown sets check_cleanup on a
  converted merchant's caravan (df-ai's petition path calls
  makeown.make_own). Nothing new on FIX_PLAN 41's load crash under overlay
  render. https://github.com/DFHack/dfhack/issues/6083 , .../pull/6084 ,
  .../issues/6081 , .../pull/6076 , .../pull/6075 , .../pull/6085 ,
  https://github.com/DFHack/scripts/pull/1663 . Verified on our fort: no
  (laptop offline).

## 2026-12-23 run 371: daily sweep

- No new DF or DFHack release since 53.18-r1 (2026-12-17); we run it.
  Source: research.py releases. Verified on our game: n/a.
- DFHack #6081 / PR #6082 (open, 2026-12-18/23): `dfhack.persistent` JSON
  writes floats with the locale's decimal comma on some systems, making the
  data unreadable. Our site data stores floats in a few scripts; the laptop
  runs an en-US locale, so not hit (no load errors in the status lines).
  https://github.com/DFHack/dfhack/issues/6081 . Verified on our game: no
  (not reproduced; watch if the laptop locale ever changes).
- DFHack #6083/#6084 (autolabor crash) still open; autolabor is off here.
- Reddit archive: no posts for "bolts marksdwarves" (r/dwarffortress timed
  out, r/dfhack 0): not in the archive.

## 2026-12-24 run 390: daily sweep

- No new DF or DFHack release since 53.18-r1 (2026-12-17); we run it.
  Source: research.py releases. Verified on our game: n/a.
- DFHack issues "carve fortification": only old ones (#2020 dig-now could
  not carve fortifications, closed 2022): carve with a normal job, not
  dig-now, at the sump inlet (FIX_PLAN 83 A3). Verified on our game: no.
- Reddit archive: r/dwarffortress timed out, r/dfhack 0 posts for "cistern
  well cavern lake": not in the archive.
- Dead shrubs and construction (run 423, 2026-12-26): the DF wiki Shrub
  page (v53.17) only says a shrub tile "can be designated ... to be dug out
  or removed". On our fort a dig mark on a ShrubDead floor tile got no job
  in 14000 ticks, and a constructed floor placed on a ShrubDead tile was
  built in ~8000 ticks: a dead shrub does not block a construction.
  Source: https://dwarffortresswiki.org/index.php/Shrub. Reddit archive: 0
  posts for "item blocking site shrub". Verified on our game: yes.
- Semi-molten rock (run 424, 2026-12-26): the DF wiki (v53.17) says SMR
  lies under every magma sea and in a layer near the map bottom, "cannot be
  mined through by conventional means, nor smoothed"; channelling down
  into UNREVEALED SMR can open the underworld (an eerie glowing pit). So a
  deep shaft must stop above it, never dig into it. In DFHack it reads as
  tiletype material MAGMA, shape WALL, flow 0 (SemiMoltenRock).
  Source: https://dwarffortresswiki.org/index.php/Semi-molten_rock.
  Verified on our game: yes (Faintbridges z34-42: every stair job there
  cancelled "Inappropriate dig square").

- 2026-12-26 run 428: wells (FIX_PLAN 134). The wiki (Well, v53.17) says
  wells may be stacked directly above one another in one shaft and all
  work; only stairs, hatches, floor bars or grates in the column block a
  well; a water tile under a well can still freeze when it is exposed (the
  well then has no water). Source: https://dwarffortresswiki.org/index.php/Well.
  Verified on our game: freezing yes (Faintbridges z114 FrozenFloor1 under
  3 surface wells, early spring 159); stacked wells: hospital-water reads
  all 4 of 42,31,120-123 usable, carer use not yet watched.

- 2026-12-26 (run 429) Military training, DF wiki Training (v53.17),
  https://dwarffortresswiki.org/index.php/Training: demonstrations start only
  when all their students are present (those there wait or drill alone);
  sparring needs two soldiers at competent (3) fighter skill and is the
  fastest trainer; squads of 2-3 with one weapon type spar most; soldiers
  dodge into wells and off cliffs, so keep barracks away from them.
  Verified on our game: partly. Faintbridges 159: 10-12 of ~19 training
  soldiers stood in the barracks with no activity in 5 samples; training
  squads gained ~49 combat exp each per 2800 ticks, off-month squads 0;
  a Recruit fell down a surface well mid-siege (COLLISION 50 levels down).

- 2026-12-26 (run 430) daily sweep: no new DF or DFHack release (DFHack
  53.18-r1 of 2026-12-17 is still latest; bay12 news newest is DF 53.18,
  12/17). DF wiki Danger room (2026-03-09 edit),
  https://dwarffortresswiki.org/index.php/Danger_room: the old spear-trap
  training room is now far more dangerous since the combat changes, and
  barracks training is the better way; so no danger room for Q40.
  Reddit archive ("training military"): nothing usable, newest 2026-09.
  Verified on our game: no (not tried; the wiki advises against it).
- 2026-12-26 (run 433) DF wiki Lye (v53.17),
  https://dwarffortresswiki.org/index.php/Lye: lye = 1 ash bar + 1 EMPTY
  bucket at an ashery (no water); lye freezes in cold weather and soap must
  wait for it to thaw; frozen lye has no stockpile entry, so it is never
  hauled. Used for df-ai's soap lye hold (unfrozen lye only). Verified on our
  game: partly (raws: MAKE_SOAP_FROM_TALLOW reagent 0 = LIQUID_MISC mat 11,
  LYE melting point 10000; the freeze case not seen live).

- 2026-12-28 (run 470) daily sweep: no new DF or DFHack release (gh: DFHack
  53.18-r1 of 2026-12-17 still latest; research.py hit an SSL error, gh used).
  New DFHack issues: #6090 crash in fix/ownership.lua (SIGSEGV in
  virtual_identity::find, Linux 53.18-r1) - we never run fix/ownership
  (not in onMapLoad.init/dfhack.init, no script calls it); #6083 autolabor
  crash in jlfunc_make::get_labor on a make job with no workshop or no job
  items - our scripts call `autolabor` (siege labors, fort-health minimums),
  and df-ai creates workshop-less jobs rarely; watch crashlogs for
  autolabor_plug frames; #6081 persistent json writes floats with a locale
  decimal comma - our site data is written on an en-US laptop (not seen).
  Verified on our game: no crash of either kind in crashlogs/ (newest
  2026-12-28 05:52, swap-load pair).
- 2026-12-28 (run 471) Pitting escapes and siege operators. Wiki Mass pitting (https://dwarffortresswiki.org/index.php/Mass_pitting, v53.17): "multiple reports of hostile creatures escaping confinement while pitting"; advice: few animal haulers, ideally with military training, and NOT a squad parked over the pit (too many dwarves in the area stops pitting). Wiki Siege engine (https://dwarffortresswiki.org/index.php/Siege_engine, v53.17): modes Not in use / Loaded / Prepare to fire / Training / Fire at enemies; operators are civilians and break for hunger, thirst, sleep. Verified on our fort: 4 release escapes in ~400k gamelog lines (Faintbridges 177-01-12 goblin Master Lasher, shot by archers within a day, no own dead); 9 civilians man the 11 FireAtWill bolt throwers in peace, none over 30000 thirst at the sample.
- 2026-12-28 (run 474) What removes completed constructions. Wiki Construction#Destruction (https://dwarffortresswiki.org/index.php/Construction, v53.17): completed constructions resist building destroyers; only deliberate removal, magma+water obsidian, cave-ins or siege circumstances. Wiki Siege (v53.17): invaders can bring battering rams that "destroy trees and constructions", and siege engineers (trolls, blind cave ogres) carrying 20 blocks build stairs/floors to climb walls. Wiki Building destroyer (v53.18): doors are damaged until destroyed. Verified on our game: no (the farm house lost 21 walls and 17 roof floors over four sieges, 0 "battering ram" gamelog lines in 120 MB; dfai-farmhouse now logs each repair with its date, FIX_PLAN 157).
- 2026-12-28 (run 476) Bolt thrower footprint. Wiki Siege engine (https://dwarffortresswiki.org/index.php/Siege_engine, v53.17): bolt throwers are 1x1, the operator stands in an adjacent square opposite the firing direction, and dwarves will not walk through a bolt thrower; catapult/ballista fields of fire are ~19 degrees (bolt thrower width not given). Verified on our game: yes (all 11 engines 1x1, occupancy Obstacle, each worker on the tile opposite its facing; dfai-turretwatch's operator line now looks through its own engine, FIX_PLAN 158).
- 2026-12-28 (run 475) Siege engine line of sight and reach. Wiki Siege engine (https://dwarffortresswiki.org/index.php/Siege_engine, v53.17): bolt thrower range ~60 tiles; operators stand opposite the firing direction; if a wall obstructs the operator's view of the target they will not fire, while all engines fire through fortifications; catapults/ballistae aim up to ~4 z-levels (community test). Verified on our game: partly (after the farm house walls/roof were rebuilt its two west roof guns fired 37 bolts in peace; raid-time line of sight now sampled by dfai-turretwatch, FIX_PLAN 158).
- 2026-12-29 (run 491) daily sweep: no new DF or DFHack release (gh: DFHack
  53.18-r1 of 2026-12-17 still latest; bay12 news newest is DF 53.18,
  12/17). New DFHack issues since run 470: #6097 item.lua
  condition_type(tab, number) never matches (compares to the global `type`);
  #6098 df.job.find codegen; #6104 edgescroll stops; #6101 console clear;
  #6096 mod-version Lua. Checked: no script of ours calls item.lua
  condition_type or df.job.find (grep supervisor/scripts), so none applies.
  Verified on our game: n/a (nothing to test).
- 2026-12-31 (run 532) daily sweep: no new DF or DFHack release (gh:
  DFHack 53.18-r1 of 2026-12-17 still latest; bay12 news newest 12/17).
  No new DFHack issues since run 491 (#6096-#6104 already checked). Merged
  since 12-29, not yet released: #6084 autolabor skips make jobs with no
  workshop or job items (the #6083 crash; DFHack autolabor is off on our
  stream fort), #6082/#6102/#6103 json decimal point, #6085 command-line
  +commands run once. Verified on our game: n/a (no release to test).
- 2027-01-01 (run 539) DF wiki Economic stone (v53.18, https://dwarffortresswiki.org/index.php/Economic_stone): economic stones that form entire geological layers at the site (flux stones, obsidian) are allowed for general use by default; restrict them early to keep them. Verified on our fort: yes (Faintbridges economic_stone dolomite/limestone/marble 0, calcite 1; 243 flux constructions); dfai-standing-orders now reserves them while pig iron/steel wait on flux.
- 2027-01-01 (run 541) DF wiki Mining (v53.18, https://dwarffortresswiki.org/index.php/Mining): removing the wall part of a stone tile leaves a boulder 25% of the time; vein minerals 33%, small clusters/single tiles 100%; a channel/ramp dug together with the tile above gets one roll for both. Verified on our fort: not yet (the first flux stone storeroom's yield will show it; expect ~7-8 from 30 dolomite tiles).
