# Fix plan: Done items and past conflicts (moved out of docs/FIX_PLAN.md, run 340)

Newest first. Add new Done items at the top of "## Done".

- **202 CONFIRMED run 560 (tavern meals pile, owner's two-pile rule):**
  dfai-tavern-check `start` (daily) placed meals pile 18223 (1x4) in the
  public tavern at 199-35049; 33 prepared meals on it ~2100 ticks later,
  and by 199-105317 (three daily checks later) status reads "2 tavern(s),
  0 without a meals pile" with still ONE meals pile per tavern (18223 in
  The Splattered Zealot, 12818 in The Long Temple): no duplicates.

- **190 CONFIRMED run 557 (militia captains sent off the map, C++ r544b):**
  at 198-08 (about a game year after the 197-06 swap) all 6 captain posts
  that lead a squad have a holder ON the map (units active), 0 posts with
  army controller 0, 0 off-map holders; the game's population count (200)
  equals the citizens on the map (200). No new captain post was created
  since (no "Created new militia captain" line), so the bare-`new` path
  itself is still unexercised; the refilled posts hold.
- **197 CLOSED run 557 (skull sink via totem trade, owner Q50), half done:**
  the bin half works: the 198-07 caravans took crafts out of the fort's bins
  (148 "Offering item" lines, mostly bone amulets/earrings/rings; 6 Finished
  Goods bins hauled; "1396 willing" vs ~180-370 before), the first crafts to
  leave since 186-07-28. The totem half can't work under the owner's
  light-first trade rule: a skull totem is 500 weight for ~23 value (value
  per weight 0.05, the LOWEST of every good at the depot; earrings 7.2,
  rings 3.8), so it is always picked last and never fits the packs: 30
  totems sat at the depot in bins, 0 offered, totems 1990 -> 1990. Skulls
  meanwhile leave the butchers for the yard refuse piles (196). Owner asked
  Q52 whether surplus totems should go to the dump.

- **189 CONFIRMED run 553 (gun crews leaving the farm house at the alert
  raise, C++ set_shelter_keep, r542 in r545):** 197-12-13 siege (35
  invaders): "Safety burrow: 4 gun post box(es) kept inside from the start"
  at the raise; "Fire bolt thrower: Forbidden area" 1 cancel (was 9 in the
  195-07 siege); turretwatch raid 197-384579..392330: 431 shots, gun 11087
  manned in 19 of 23 samples (was 0 of 17 on all 11 guns). Cost seen: 4
  roof crew struck down on the roof itself (item 199 / Q51).
- **194 CONFIRMED run 553 (gate lever, sealed pit invaders):** dfai-gate
  "lever linked, shut 34 times, 2 pulls, 66 fallbacks" (run 547: 0 pulls,
  66 fallbacks): pulls > 0 and no new fallback since the lever.
- **196 CONFIRMED run 553 (butcher-held skulls, refuse yard piles):**
  butcher-held corpse pieces 2028 -> 1669, yard piles 3 -> 4 (cap, 185/192
  tiles used), Miasma thoughts 131 -> 120. The long-term sink is 197.
- **176 CONFIRMED run 553 (outdoor deep wells retired, owner Q47 a):**
  `dfai-wellshaft sky` "0 open-sky well(s) over a deep drop, 4 roofed";
  85,2 / 88,3 / 90,4 z164 all ConstructedFloor, no building.

- **192 CONFIRMED run 551 (daily squad make/disband churn, C++ r545,
  swapped run 550):** df-ai.log shows the last "had only 3 soldier(s):
  disbanded" at 197-06-17:0710 (the one planned disband right after the
  load) and no "Creating new squad" / disband line through 197-08-08
  (~1.7 game months; before: one of each every game day, 197-05-19..06-17).
  6 squads, 60 soldiers, every squad led. "Pickup equipment: Equipment
  mismatch" fell 77 -> 48 per 30000 gamelog lines.

- **193 CONFIRMED run 549 (surface mist stuck priming on an iced roof
  hole; Lua run 546):** with spring 197's warmer air the priming resumed
  by itself: `dfai-mist-surface status` "running, 7/7 water, 10 mist
  clouds" at 197-85840 (was "priming, 0/7" for 14+ game days, then "waits
  for warmer weather ... 1 hole(s) iced" after the fix). No pond left on an
  iced hole (75 pond zones, the iced one removed in run 546).

- **195 DONE run 548 (the Desk's game speed read 3x low; run 546 lead):**
  dfai-fps status, dfai-metrics (the Desk's speed stat and chart) and
  dfai-assess showed `enabler.calculated_fps`, which on DF 53 counts
  main-loop frames (frame_timings ~150 ms each), not game ticks: it read
  5-6 while the clock did 18 ticks a second (378 ticks in 21.07 s of
  `enabler.clock`). Now dfai-fps's 50-tick watcher samples (clock ms, tick)
  into its `_G` state and `ticks_per_second()` gives the rate over the last
  ~30 s (nil when unsampled, 0 when paused); the other two read it. Live
  (md5 fps ea08c450, metrics ac660c95): status "running at 20 / 19 game
  ticks a second" and metrics fps 19 beside the independent 17.9. The
  fort's real speed is ~18-20 of the cap 100.

- **183 CONFIRMED run 543 (steel gear orders posted ten jobs a day for
  one kit; Lua run 532):** once the steel chain ran again (item 188) the
  ten kit-gated Daily orders (71-80, amount 1/1) made one full kit: 12
  new steel pieces (2 breastplate/mail, 1 helm, 2 gauntlets, 2 greaves/
  leggings, 2 boots, 1 shield, 2 weapons) and 0 "Forge steel ...: Needs
  N steel bars" cancels in the last 60000 gamelog lines (was ~36 per
  activation). All ten inactive again at 2 free steel (196-37894).
- **188 CONFIRMED run 542 (flux quarry, Lua run 541):** the dfai-build
  stone storeroom at 46,10..50,18 z156 is dug 45 of 45 (195-368589, 0 dig
  marks left); 7 boulders on its floor (4 dolomite) after some were used;
  `dfai-standing-orders` flux "5 flux boulder(s) free in reach, 1 in jobs;
  0 pig iron/steel order(s) held" (was 2, both held). Pig iron #68 and
  steel #69 released: "Make pig iron bars" 2 and "Make steel bars" 2
  completed in the last 30000 gamelog lines, a STEEL_MAKING job worked
  now; steel 4 free + 3 in a job + 10 built in = 17 (was 12).
- **187 CONFIRMED run 542 (no flux mining; layer flux left general-use):**
  closed with 188: the reserve kept the quarry's flux for the furnace and
  the steel chain runs again (numbers above).
- **186 CONFIRMED run 542 (squad pieces worn by dwarves in no squad; C++
  runs 536/537, swapped run 540):** r537p supply slots held 0, nobody 0,
  ok 143 (was 141 ok + 2 held), r536c civ 0 / bare 0; each of the 3
  "who is in no squad" drops logged once (helm 768307, gloves 1183198,
  flask 638211), none repeated.

- **185 CONFIRMED run 536 (armour claimed by two squad positions, the
  one without it bare for good; C++ run 535):** 2 game months after the
  swap (194-05-11 -> 194-07), double-claimed pieces stay 0 (was 18-22),
  owners bare of a piece 11 -> 3 -> 2 (the rest are worn by non-soldiers:
  item 186). "Pickup equipment: Equipment mismatch" per 10000 gamelog
  lines over the last 60000: 13, 31, 11, 10, 10, 10 (newest last; ~15
  before the swap); the rest are Elite
  Marksdwarves' training-bolt re-pairing (DF's, item 29 run 432).

- **182 CONFIRMED run 531 (hospitals ordered beside the fort's only
  lasting water were dropped and never re-ordered; Lua run 530):** the
  re-ordered hospital at level 123 (zone 18056, 35,27..39,35) stands with
  9 beds; `dfai-hospital-water status` 0 -> "1 beside lasting water (9
  beds there)". It then sat CLOSED: the wildlife rule parked it for a
  giant mole at 42,37,114 (walk group 5, zone group 760, canWalkBetween
  false; 0 "Interrupted by a giant mole" in 60 MB of gamelog). Run 531:
  wild_near counts a creature only if it can walk to a zone tile or is a
  FLIER (can_come); deployed md5 d8880d2b; 4 min later the zone is active,
  "5 dry hospitals closed (9 free beds by water); 1 reopened", the giant
  rat in the box (group 0) ignored.

- **181 CONFIRMED run 530 (ore and coal mining had stopped: vein digs with
  no way in held every later vein dig; r528 swapped run 529):** the 72
  Digging jobs queued 192-10-08..10 were all worked once Harvest Fest
  ended (0 left at 193-01-07); coal boulders 2 -> 41 bituminous (+6
  lignite, 64 gypsum) in reach; coal bars 9 -> 127 (88 coke, 39 charcoal),
  above the fuel gate of 100. 40 "no tunnel can reach" lines, no daily
  re-marking since 192-10-10.

- **178 CONFIRMED run 528 (the stone quarry had run out of search area):**
  after the quadrant search (run 523) dfai-build dug the stone storeroom
  at level 158 (run 524: 0 -> 5 plain boulders free in reach), released
  stone went to tables (192 d26, 9 boulders), and a further storeroom
  stands ready at level 156. At 192 d165 the stone line shows 16 stone
  orders held but NO quarry note: none of them is short of its own keep-10
  stock (quarry_check's short list is empty), so they wait correctly.

- **179 CONFIRMED run 526 (yard bunker guns never manned in raids; owner
  Q46 (a), run 524: dfai-bunker's 5-tick shelter watcher):** first raid
  after the deploy, a human raid 191-11-14..18 (alert 11-14:0425, muster
  then all attack, lifted 11-18:0125, 0 own dead). `dfai-bunker status`:
  "bunker 3: 16 route tile(s) join the shelter to the bunker (191-352367)";
  dfai-turretwatch raid 191-352389..356698, 9 samples: yard guns 11125
  manned 5 (0 in the 191-06 siege), 11671 9, 13593 9, 13642 9; every
  other gun 4-9. 0 shots: no foe stood in front of any yard gun (11496 had
  the only clear line). `dfai-bunker shelter` after: all 3 boxes 70/70 in
  Safety, routes connected. No civilian death on the route tiles.

- **177 CONFIRMED run 525 (soap orders placed big, trimmed to 1 the next pass;
  run 522, system conflict: Stocks queue_use(tallow) vs the lye hold):**
  Faintbridges
  190-11..191-01 df-ai.log: 13 "add_manager_order(N) Make soap from tallow"
  (N 6-14) and 13 "trimmed order(s) that need lye that isn't frozen ...
  N -> 1" lines, plus 16 held / 17 released; each trim is the order placed
  the pass before (#8883 11 -> 1, #8894 14 -> 1, #8896 13 -> 1 ...). Live
  (r522s.lua, 191-0682x): 11 held one-time soap orders, 18 jobs left, all
  inactive; 145-150 lye on the map, 1-11 free and thawed in reach. Cause:
  clamp_to_hold had branches for barrels, logs and dye only; the lye hold
  (run 433) never got one, so queue_use sized soap by the lye STOCK count.
  0 gamelog soap cancels: the hold works, only churn. C++ fix (every fort):
  lye_order is a template shared by the hold and clamp_to_hold, which caps
  a new soap order to hold_budget("lye that isn't frozen"). BUILT
  C:/dfbuild/dll-keep/r522 + stage-r522, dll md5 bc815650 (pdb 2b13ee97;
  = r518 + this, strings of 173/174/175 present; helper dlls match the
  laptop), NOT swapped (window from ~09:37, last swap 03:37). Verify after
  the swap: no new "Make soap from tallow" order while held ones still owe
  the lye, "need lye" trim lines ~0 per game month, soap still completed
  when lye thaws/arrives.
  Run 524: SWAPPED stage-r522 at 09:44 after the 09:38 quicksave: dll
  bc815650 + pdb 2b13ee97 match on the laptop, loaded autosave 1 (the
  swap's own save, no fallback), no new crashlog, Planning complete 11,
  clock runs. Before (191-06..07): soap orders still held/released each
  pass (3 held 07-12, released 07-13).
  Run 525 CONFIRMED (191-10-16, ~3 game months after the swap): 0 new
  "Make soap from tallow" orders and 0 "need lye" trims since 191-07 (13
  adds / 13 trims in 190-11..191-01 before); the hold still holds and
  releases (lye 99-127 on the map), 1 soap cancel in 30000 gamelog lines.

- **174 CONFIRMED run 521 (no drafting in the middle of a battle):** dll
  82125217 (swapped run 519). Human raid 190-08-22..25 (20 invaders, battle
  stations 08-22:0535, every squad attacks 08-22:1199, stand down
  08-25:1185): df-ai logged "battle on: drafting waits until the stand-down
  (1 would join)" at 08-23:0585, 0 "Recruiting new squad member" lines
  between battle stations and stand down, then 3 recruits 1 tick after the
  stand down (08-25:1186: Oddom, Nish, Moldath). Before (189-11 siege): 4
  drafts during battle_mode. Raid dead: 1 (Asmel, COLLISION, body at the
  foot of a surface well's 50-level column, item 176).

- **171 CONFIRMED run 515 (fresh Dye cloth orders trimmed the pass after
  they were placed):** dll 3e133aa0 (swapped run 514, 189-02-24). From
  189-02-25 to 189-06-06 seven new Dye cloth orders (#8635, 8652, 8657,
  8662, 8668, 8670, 8673; 5-10 each) were placed at the hold's budget; the
  trims that followed came when free dye out of a busy barrel FELL (13 -> 4
  in a day as haulers moved barrels; takeable_dye skips dye in a container
  in a job), not from a placer/trim mismatch: same predicate and walk group
  in input_free_in_reach and hold_input_orders (stocks_forge.cpp). Outcome:
  0 "cancels Dye cloth" and 6 Dye cloth completions in the last 40000
  gamelog lines. The remaining ~1 trim per order is the count's own swing
  (noise, no job cancels).

- **166 CONFIRMED run 515 (toppled memorial slabs lay forbidden):** the
  raid half: the human siege of 189-05-22 toppled 2 slabs (jet, claystone,
  gamelog 189-161141/161151, by an Elite Bowman); by 189-174399 0 memorial
  slabs lie loose (0 forbidden), 0 unbuilt Slab buildings of 731, ghost
  watch 0 ghosts. First half was confirmed run 503 (13 set after 186-03).

- **172 CONFIRMED run 514 (guilds with no hall rejected forever):**
  dfai-build's daily guild check (md5 0b6a2749, run 513) ordered the
  CRAFTSMAN hall, then the PLANTER one. By 189-02 both stand at the site
  (abstract buildings #14 CRAFTSMAN, #15 PLANTER, tier 1, value 2781 each);
  df-ai.log 188-12-13 "tied guild #613 to its guildhall #14" + "accepting
  petition ... location #14 already stands at tier 1", 188-12-24 "tied
  guild #607 to its guildhall #15"; `dfai-build guilds` -> "every guild
  asking for a hall has one" (DOCTOR's last ask, agreement 6826, is out of
  the newest-200 window: it stopped asking). The PLANTER guild now asks for
  tier 2 and is rejected ("cannot raise a room to tier 2"): that is the
  run-181 design (an unmet accepted agreement brings an unhappy thought),
  not a bug, so the run-513 "C++ follow-up" note was wrong and is dropped.

- **170 CONFIRMED run 510 (new log orders trimmed the pass after they
  were placed):** clamp_to_hold now sizes charcoal/ash/unpinned wooden
  orders to `hold_budget("logs")` at placement (dll d4034723, swapped run
  509 at 187-10-20). df-ai.log 187-10-20..188-01-16 (~3 game months):
  "need logs" held/released/trimmed lines 0 (16-29 a month in 187-01..09),
  new log orders placed and never trimmed (charcoal 7, barrel 5, ash
  7/5/5/5/6/8/5), "Needs logs" cancels 0 in 60000 gamelog lines. The
  "not enough logs in reach" reason never had to fire (budget sufficed).

- **165 CLOSED run 509 (owner Q44 second half / Q45 "b": fixed melee
  specs -> the game's own choice):** r494 (dll 80562e99, swapped run 496)
  trades a liked-kind soldier's FIXED melee slot once for a free metal
  weapon of that kind, which makes the slot individual choice. The game
  then picks by skill (spearmasters back on spears, run 497); the owner
  chose to leave that to the game (Q45 b), so no fixed liked weapon is
  forced. df-ai.log to 187-10: 6 trades, none repeated for a soldier;
  blank-slot fills (Q44 a) still pick one weapon for an EMPTY slot.
  "Equipment mismatch" 51 per 3 MB gamelog (40-41 before), DF re-pairing.

- **168 CONFIRMED run 508 (bunker roof gun over the farm house roof left
  out of the alert shelter):** dfai-farmhouse's shelter box covered only
  the house floor + roof (z164-165), so the bunker roof gun 13333 at z166
  was never manned in the 186-11 ambush (9 foes in front, manned 0). Fix
  Lua (md5 a178cc2a): `house_top(h)` lifts the box to the highest siege
  engine over the house. Siege 187-05-26..06-01: fast shelter join 247
  tiles (was 157) 0 ticks after the alert; 13333 manned in 6 of 8 raid
  samples. No shots: no foe in its cone that raid. Yard bunkers: Q46.

- **169 DONE run 507 (tool labors given to a dwarf who can't hold a
  tool):** dfai-toollabor's candidate test had no fitness check, so the
  Faintbridges miner Morul (both hands' motor nerves severed, grasp 0/2,
  skilled so sorted first) held MINE for good: 1 of 24 miner places with
  no pick possible (gamelog: 49 "Store owned item: Too injured" by him, the
  only fit-related cancel; that one is DF's own personal job, no labor).
  Fix Lua (every fort): `fit_for_tools(u)` (grasp and stand limbs, same
  test as df-ai's unfit_labors) gates MINE/CUTWOOD/HUNT candidates.
  DEPLOYED md5 01928a6e (laptop match). Live r507l: MINE 24 of which fit 23
  -> 24 of 24, Morul down to HAUL_ITEM only, held ~8600 ticks later
  (187-140500 -> 149089).

- **158 CONFIRMED run 505 (roof guns fire in a raid):** 186-11-14..21
  goblin ambush (52 invaders), turretwatch raid 186-351619..361094, 20
  samples: 97 shots (every earlier raid since 174: 0); house guns manned
  2-13 samples each with clear lines and ready operators; no FireBoltThrower
  job suspended since the r503 yardwatch exemption (last 186-71209). Gamelog
  still 10 "Fire bolt thrower: Forbidden area", likely (not proven) the
  bunker guns outside the shelter (FIX_PLAN 168, Q46). Old notes:
  RUN 503: CAUSE FOUND, our system conflict: dfai-yardwatch suspends every
  job on an OUTSIDE tile within 25 tiles / 8 z of a raider and removes its
  worker, and 8 of 11 FireBoltThrower jobs sit on outside tiles (roof guns,
  r503y). That is the "re-suspended" count (25 of 48 turretwatch unsuspends
  in 186-03) and why no operator stayed on a gun in any raid. Gamelog
  (last 120000 lines): only 7 Fire bolt thrower cancels, all "Forbidden
  area" at the 186-03 raise, so the rest was the silent yardwatch hold.
  Fix Lua dfai-yardwatch (every fort): Fire/Load BoltThrower, Ballista,
  Catapult jobs are never held (surface or deep); `test X Y Z` also prints
  outdoor jobs held vs crew jobs kept. DEPLOYED md5 39dc6f26 (laptop match):
  test 52 20 164 -> 1 outdoor job held, 6 crew jobs stay manned. Verify at
  the next raid: job suspended ~0 and manned > 0 in the raid line, shots > 0.
  RUN 502 (186-03-03..07 siege, raid 186-70510..75134, 14 samples): the
  fast join WORKS (157 house/roof tiles added at 70328, 0 ticks after the
  alert; route 18 tiles at 73894), but still 0 shots and manned 0 on all 11
  guns; 4 house guns "walking 1" once; fire jobs suspended 7 of 14 samples on
  most guns (48 unsuspended in all, 25 re-suspended). Next: find what
  suspends the FireBoltThrower jobs at a raid (gamelog cancel reason per
  job: "Forbidden area"/"Dangerous terrain"?) - likely the real blocker now.
  RUN 498 (184-10-20..24 siege, 16 invaders, raid 184-326384..331024, 14
  samples): 0 shots, manned 0 on ALL 11 guns in every sample, fire jobs
  suspended 2-8 samples each (42 unsuspends, 21 re-suspended). In peace
  (185-74k, `turretwatch test`) 10 of 11 are manned, so the RAISE (C++
  alert 326220 clears + re-floods Safety without the house) sent every
  operator off the roof; dfai-farmhouse's 600-tick pass re-added the house
  (last add 328070) and the yard route stayed held (raiders near) until
  330030, i.e. the siege's end. Fix Lua (md5 d659be7b, laptop match):
  house_watch every 5 ticks while an alert is up adds the house box the
  moment two centre tiles are missing; status "fast shelter joins N (last
  ...)". Live: both loops scheduled, alert 0, no error. Verify at the next
  raid: fast join within ~5 ticks of the raise, house guns manned > 0 in
  most samples, shots > 0.
  Run 484 (human siege 181-159163..165059, 17 samples): operators now REACH
  the guns (manned samples 13296 9, 11186 3, 11465 3, 11496 2, 11562 2,
  11087 1; every earlier raid read 0 on all 11), 5 suspended fire jobs
  unsuspended; shots still 0 (operator 0, ready 0 in the clear-line
  samples). Next: read the rest of this siege, then why a manned gun with a
  clear line never fires (FireBoltThrower job worker / ammo on the engine).
  Run 475 (178-212k..214k, peace): after run 474's shell repair the two
  west roof guns DID fire: 11087 1 -> 27 shots, 11186 0 -> 11 (last
  178-203124/203099, early autumn, no alert; target not proven, a giant rat
  now caged at 52,22,164 is the likely one), so the guns, bolts (17-103 each)
  and FireAtWill work; every engine manned or worked in peace (r475e). Wiki
  Siege engine (v53.17): a wall between operator and target stops the shot,
  fortifications don't; the roof parapet at z165 is 14 walls + 5
  fortifications. Built Lua dfai-turretwatch (every fort): each raid sample
  now also counts foes in the cone with a clear 3D line from the engine (c)
  and from the operator's tile (o) and keeps the last blocking tile; `los X
  Y Z` dry run; kills on farm-house roof guns no longer say "bunker roof".
  DEPLOYED md5 af8649e9 (laptop match, loop restarted). `los` live: to
  38,25,164 11087/11186/13296/13333 in cone + clear; to 52,22,164 11496
  blocked by the house wall 51,29,164, 13296 by the parapet wall 54,30,165.
  Done = at the next raid the line shows clear-line counts; if manned guns
  with clear lines still get 0 shots, the cause is elsewhere (z reach,
  target choice); if lines are blocked, turn the blocking parapet walls into
  fortifications (dfai-farmhouse, every fort).
  Run 476: the 178-09-03..10 HUMAN siege (35 invaders, 0 own dead) gave the
  first LOS numbers: 18 samples, 0 shots; manned 5-8 samples on 6 guns with
  foes in front and clear lines FROM THE GUN on nearly all of them (11087:
  manned 6, front 7, clear 7), but "operator 0" on every gun. That zero was
  our bug: bolt throwers are 1x1 Obstacle buildings and the operator stands
  right behind one, so every operator line hit its own gun. Fixed Lua
  (operator line looks through its own engine; new "ready" count = manned
  AND operator sees a foe in the same sample, plus that foe's distance,
  angle off the facing, dz and hidden-ambusher flag). DEPLOYED md5 390b01ec
  (laptop match); `los 38 25 164` now reads operator line clear on 11087/
  11186. Next raid: ready > 0 with 0 shots -> look at the foe's angle (cone
  narrower than our 90 degrees?) and dz; ready 0 -> manned and clear never
  overlap (operators come and go).
  Run 480: two more raids. 179-12-13..20 (FIFTEENTH siege, 39 invaders):
  18 samples, 0 shots; manned 0-13 per gun, ready 1 once (11465, foe d36 a7
  dz3). 180-01-21.. (humans + a crundle): 27 samples, manned 0 on ALL 11
  guns while 6 had 13-17 foes in front with clear lines. Cause found (r480p,
  read-only BFS over Safety tiles): the house piece of the shelter is an
  ISLAND: 180 house/roof tiles in the burrow, 128 walkable ones reachable from
  inside, 0 outside the house; the door (x60) opens onto yard tiles outside
  the burrow, so burrowed civilians can never walk to the roof during an
  alert (only those already up there man the guns: the earlier raids'
  manned counts). Also seen: 6 of the house guns' FireBoltThrower jobs read
  suspended at 180-32034 (9 "Fire bolt thrower: Forbidden area" cancels at
  the raise), unsuspended again by 34000 by something not ours (r480t: none
  suspended in 12 samples after). Fix Lua (every fort with a farm house):
  dfai-farmhouse shelter_path adds the shortest walkable route (<= 40 tiles)
  from the house floor to the rest of the shelter while an alert is up and
  no live invader/marauder is within 25 tiles / 6 z of any route tile
  (checked every pass; route tiles taken out again when one comes near; the
  house stays in); `dfai-farmhouse shelter` prints the route. Live dry run:
  18 route tiles 60,32,164 .. 71,28,163. dfai-turretwatch now counts
  suspended fire jobs per raid sample and unsuspends a suspended, workerless
  FireBoltThrower job inside the shelter (or with no alert), once per job
  per 1200 ticks (`suspended` = dry run; 0 now). DEPLOYED farmhouse md5
  99902cb3, turretwatch 5ca7ba99 (laptop match), alert down at deploy.
  Done = next raid: farmhouse status "N route tile(s) join" (or "held: a
  raider N tiles"), house guns manned > 0 in most samples, and shots > 0.

- **167 DONE run 504 (army-watch false @, from the 12-30 daily digest):**
  the army watch matched substrings, so "Kubuk has created a masterpiece
  cow bone figurine of Monom Siegedsilver" posted an @ siege alert to the
  owner (08:38). The watch script (outside the repo, hermes/scripts
  dfai_army_watch.sh) now matches whole words and skips "has created" /
  "masterpiece" lines. Replay of the last 60 MB of the real gamelog: old
  pattern 16 hits, new 14; the only lines dropped are the two figurines; all
  11 ambushes and 3 sieges still match. Tested on the laptop's Git Bash too.
  Run 505: posted the real 186-11 goblin ambush at 10:20 ("An ambush!").

- **163 CONFIRMED run 500 (185-303k):** the home caravan leaves happy now.
  Lor Rafum arrivals since the r482 swap (run 486): "very good", "good",
  "good" (183, 184, 185) where 8 of the last 10 before read "terrible";
  Sodel Ngotun went "tenuous at best" -> "good". Every trade since logs
  the "they brought N, aiming for M" line (182-07 3035/3110 ... 185-07
  8900/8975, 185-08 25031/28822).

- **161 CONFIRMED run 500 (finder half; 185-248):** with tunnels allowed the
  finder places rooms again (two memorial halls dug since 179, dfai-build
  "a new memorial hall is ready at level 156", 117 rooms built on order).
  The stone storeroom never needed to fire: the stone line reads 16 orders
  held, none short (no quarry note, see work-order-holds.md). Reopen only if
  the line shows "N short" with no room found.

- **159 CONFIRMED run 500 (both halves):** hold confirmed run 478 (189 ->
  7 "Needs logs" per 15000 lines), release run 484 (cavern wood); still
  right at 185-248: 68 logs free in reach, 0 wood orders held, 0 "Needs
  logs" in the last 15000 gamelog lines.

  163. **The home caravan arrives "terrible" year after year: df-ai's
    generosity was a multiple of a tiny request (run 482, system not doing its
    job vs owner rule "traders leave happy").** Faintbridges merchant events
    (r482m): Lòr Rafum (our own civ) brings 2700-3100 per visit; df-ai buys one
    item (75) and gives 3x-7x that (500 at 180-07-18), so they leave only
    +5..+45%; arrival sentiment "terrible" 8 of the last 10 visits. Wiki
    Trading: sentiment follows profit relative to the caravan's goods; the home
    civ can't get ImproveTrade messengers. The extras were also capped at
    request volume x1.5 + 200 (five bone trinkets). Fix C++ trade_manager.cpp
    (PerformTradeExclusive): target = max(old target, request + import_value),
    capped at 3/4 of our depot goods; carry cap += half the volume they
    brought; log "they brought N, aiming for M; packs a of b". BUILT
    dll-keep/r482 + stage-r482 (dll 3e9f4f99, includes r481). SWAPPED run 486
    12:14-12:18 after the 12:13 quicksave, loaded autosave 2 (the swap save),
    md5 match, Planning complete 11, no new crashlog, clock 182-3368 -> 3669.
    Verify at the next caravan: the new "they brought N, aiming for M" line and
    the leaving sentiment. (was: NOT swapped
    (window from ~11:51, swap right after a quicksave). Done = next caravan of
    any civ logs the new "aiming for" line with offer ~ request + import
    (merchant event goods_value_end ~2x initial), and later the next Lòr Rafum
    arrival (summer 181) reads better than "terrible". Units note: getBaseWeight
    is a VOLUME (mass kg = volume x solid_density / 100000; r482w), while
    caravan_state.total_capacity is a massst in kg, so they can't be compared.

  161. **The stone quarry found no site for ~4 game years: 16 stone orders
    held with 0 plain stone in reach (run 479, system not doing its job).**
    Faintbridges 179-257: `dfai-standing-orders status` stone: 0 plain boulders
    free in reach, 16 stone orders waiting, "a dug room on order will bring
    stone"; but dfai-build's 55th stone storeroom (54 built) had failed its
    site search 17 times (memorial hall 26), quarry `at` 1372 game days ago.
    Every 5x9 spot straight off a corridor on the 14 anchor levels (z155-168)
    was taken: storerooms only took a door right on the corridor (t = 1),
    while soil rooms could sit behind a tunnel. Fix Lua dfai-build (every
    fort): storerooms and memorial halls may sit at the end of a straight
    tunnel of up to 10 tiles (`tunnel_max`; shortest wins via the distance
    penalty), and a non-soil tunnel needs rock on both sides of every tile so
    it opens into nothing; `find <kind> <i>` dry-runs one area with timing.
    Temp-copy dry run: areas 1/2/10 now find sites (tunnels 2/6/6, 0.3-0.9 s
    per area), area 5 none (1.0 s). DEPLOYED md5 9b0c7ed7 (laptop match).
    Done = dfai-build digs a stone storeroom, plain boulders free in reach > 0
    and the stone hold releases orders (status `stone:` line), after Harvest
    Fest (starts 179-10-01, parks digging 28 days).
    Live after the deploy (179-324839): the memorial hall order (26 failed
    searches) found a site at once: 62,86..66,94 z164 behind a 2-tile tunnel,
    all 45 room tiles dig-marked (probe r479s); the stone storeroom is next in
    the queue. Digging waits for Harvest Fest (8.9 days left at 179-324839).
    Run 481 (180-143849): the first memorial hall is BUILT (62-66,86-94 z164:
    45 floor tiles, no marks left); dfai-build is now digging a second one
    (31-39,3-7 z157 behind a 4-tile tunnel, 12 of 45 at 180-05) with the stone
    storeroom next. Stone: 1 plain boulder free in reach, 16 orders waiting
    (the first hall was soil/grass, little stone). Still waiting.

  159. **The owner's Daily wood orders posted jobs with no log in reach (run 477,
    RELEASE half CONFIRMED run 484: with cavern wood in reach, 190 logs free,
    17 in jobs, 0 wood orders held at 181-05-22; move to Done next tidy.)
    system not doing its job).** Top gamelog cancels: "Make wooden barrel:
    Needs logs" 110 + "Make wooden bin: Needs logs" 79 in the last 15000 lines
    (281 "Needs logs" in the last 36990). Probe r477w/x: barrels #10 / bins #11
    gate on "AtLeast 50 WOOD" and DF's count passes on 45 free logs that ALL lie
    in cavern walk groups (z65-95; fort group 822: 0 logs; autochop: 0
    accessible logs, 1 accessible tree of 312). Same trap as flux (item from
    run 430). Fix Lua dfai-standing-orders: `wood_gate`/`logs_free`, every entry
    with a WOOD gate is held (BOULDER 1000000 marker) while free+busy logs in
    reach < gate, released at >= gate; status line `wood:`. DEPLOYED md5
    18620539 (laptop match) at 179 d53, gamelog byte 1917857895: held 8 (beds,
    barrels, bins, buckets, splints, crutches, charcoal, ash), all inactive.
    7 already-posted barrel/bin jobs (no worker) were left to cancel once.
    Verify: "Needs logs" per 15000 gamelog lines after that byte ~0 (was 189),
    and a release line once 50 logs are in reach (autochop: 5 trees marked).
    Run 478 (179-178k): hold half CONFIRMED: 7 "Needs logs" in the 41441
    gamelog lines after the deploy byte (4 barrel + 3 bin = the 7 jobs posted
    before the hold, each cancelling once; was 189 per 15000), status `wood:
    0 log(s) free in reach, 8 wood order(s) held`. Release half still waits:
    0 logs in reach, autochop 1 accessible tree of 314 (see Open 160).

- **162 CONFIRMED run 492 (183-274600):** the blank-weapon fill works. After
  the r488 swap: 3 "filled the blank weapon slot" lines (Monom, Cog, Tun,
  183-06-20), 0 blank specs since, no repeat fill for them, and soldiers
  carrying no weapon 10 -> 1 of 60 (that one, a weaver, has his weapon
  assigned and is hauling). The open half (fixed melee specs -> individual
  choice) moved to Open as 165.

- **157 CONFIRMED run 476 (178-339860):** the farm house shell stayed whole
  through the 178-09-03..10 human siege (35 invaders, 0 own dead): 33 ring
  walls + door + 69 roof floors, every repair still dated 178-90894 (none
  since). The repair works; whether raids strip it is now moot (it is put
  back either way).

- **153 CONFIRMED run 474 (178-80198):** 0 "Make clay statue" orders since
  the r468 swap (last #6744 at 176-12-20, over a game year), statues 530
  and ceramic 478 flat since run 472, coal bars 132 -> 135. Notes below.
- **150 CONFIRMED run 474 (shelter half):** the farm house + roof joined
  the shelter in all four raids since (180 tiles, ~150 ticks after each
  raise, 0 Forbidden-area fire cancels after the add). The guns still
  fire 0 shots while manned with foes in front: Open 158.

  153. **Surplus clay fired into statues with no cap, burning coal (run 468,
    system not doing its job; the queue_use audit after 152).** Faintbridges
    176-69092 (r468s/r468r): 519 statues on the map, 467 of them fired clay
    (porcelain 361, earthenware 106), 394 free vs need 1, 125 placed; plain
    kilns only (2, no magma), and each MAKE_CLAY_STATUE firing takes a coal
    bar while df-ai mines coal veins for fuel-gated smelt orders (coal 144
    free now, gate 100). df-ai.log last 40000 lines (167-11..176-03): 24 "Make
    clay statue" orders. Fix C++ (stocks_queue.cpp clay case): return
    "statue reserve full (N free, cap C): leaving the clay" while free statues
    >= max(citizens, 20), and "coal kept for smelting" while coal < 100 with
    no magma kiln (same gate as goblinite melting). BUILT dll-keep/r468 md5
    624f5a36 / pdb 806b6f2a (= r467 + this), staged C:/dfbuild/stage-r468
    (helper dlls = stage-r467's). SWAPPED run 472 at 19:07-19:10, right after
    the 19:06 quicksave (laptop md5 624f5a36 match, autosave 2 = the swap's
    slot loaded first try, no crashlog, Planning complete 11, clock 177-224193
    after 212580, no time lost). Before probe (r472s, 177-212580): 530
    statues, ceramic 478 (earthenware 117, porcelain 361; earthenware was 106
    at run 468), coal bars 132, last order #6744 at 176-12-20.
    Run 473 (177-348189, ~4 game months after the swap): 0 new clay statue
    orders, statues 530 (ceramic 478) and coal 136 flat. Weak so far: the
    gap BEFORE the swap (176-12-20 .. 177-212580) was as long; judge at
    177-12-20 (a full year since the last order).
    Done = 0 "Make clay statue" orders for a few game months after the swap
    (old rate ~3 a year, bursts of 3-4 in a month) and the ceramic statue
    count flat.
    Audit of the other queue_use cases (r468o/r468r, `ai report`): cloth
    1495 / 40 is fed by thread_plant -> ProcessPlants and wool -> SpinThread
    (75 + 78 orders) with DF's auto loom weaving it; NOT capped on purpose:
    processing pig tails is the last seed source while the drink and meal
    reserves are full (seeds were short, run 448). Milk/cheese, honey and
    bag_plant (quarry bush) make food/drink with small volumes; fine.

  150. **Roof guns unmanned in raids: the farm house joins the shelter
    (run 462, owner Q42 (b); item 78).** dfai-farmhouse.lua shelter_house():
    each 600-tick pass while a civilian alert is up, the house box (floor +
    roof level, walls incl.; Faintbridges 50,29..59,37 z164-165, 180 tiles)
    is added to every burrow of the active alert (C++ re-floods Safety at
    each raise, so it is redone per raise); nothing written outside an
    alert. DEPLOYED md5 ed0159d8 (laptop match); `dfai-farmhouse shelter` dry
    run: "Safety burrow 0: 0 of 180 inside" now; write path tested on the
    idle Safety burrow (set 180, read back 180, restored 180, r462s). Done =
    at the next raid the status line shows "alert shelter: 180 ... added",
    no "Fire bolt thrower: Forbidden area" cancels after it, and roof-gun
    shots (dfai-turretwatch / gamelog bolt lines) > 0. Watch: farmers going
    out to the house plots mid-raid (deaths at 50-59,29-37,164).
    Run 463, first raid (elf ambush 174-07-11, alert 214420..~217500, 0 own
    deaths, every live elf cage-trapped): the shelter add CONFIRMED (status
    "180 house/roof tile(s) added (174-214576)", Safety 180 of 180 inside,
    156 ticks after the raise); 4 "Fire bolt thrower: Forbidden area"
    cancels came in that 156-tick gap, 0 after it in ~1500 gamelog lines of
    the fight. Shots NOT attributable: turretwatch kept one fort-wide total
    (482). Now per engine (deployed md5 8de1e50a, `dfai-turretwatch status`
    lists the 11 engines, all 0, counting from the deploy at ~174-219100; the 7 farm-house ones are
    50,29/50,33/50,37/54,29/54,37/55,32 z165 and 55,32 z166). Done = a farm-
    house engine > 0 after the next raid. Possible follow-up: the 600-tick
    farm-house pass leaves up to 600 ticks of indoor hold after a raise.
    Run 464, second raid (TWELFTH siege, vile force 174-08-19..25, 55
    invaders vs 56 soldiers; alert 257670, shelter add 257819 = 149 ticks): 7
    "Fire bolt thrower: Forbidden area" cancels all at 257671 (report times),
    0 after the add, and still 0 shots from all 11 engines (turretwatch 482
    before and after, per-engine all 0) while dwarves died 10-15 tiles north
    of the house (52,18 / 61,26 / 68,21 z164). In peace afterwards 7 of 11
    engines are manned (r464j), so jobs and the stair path work. Unknown:
    unmanned during the raid, or manned with nothing in front. Now
    dfai-turretwatch samples every engine every 100 ticks while an alert is up
    (manned / worker walking / a live foe within 40 tiles in its 90-degree
    cone) and keeps the raid summary in `status` (DEPLOYED md5 dfd4b161, laptop
    match; `dfai-turretwatch test` = one dry sample: 7 manned now). Next raid:
    read `status` "raid ..." line; manned 0 with foes in front -> operators
    don't return after the raise cancel (lever: re-post / do_now the engine
    jobs after the shelter add); manned with foes 0 -> facings or placement.
    Run 469, third raid (THIRTEENTH siege 176-05-13..20, goblins + trolls,
    5 own dwarves dead): shelter add again ("180 ... added (176-152245)"),
    farm-house guns 1 shot in all (11087, 176-152299), bunker roof 13642 67
    shots. NO raid line: the sampler never ran. Our bug: scan() called
    `sample_raid` before its `local function` line, so scan saw a nil global
    and the pcall swallowed the error every time (`test` worked: it runs
    below the definition). Fixed with a forward declaration + one printed
    error per message (DEPLOYED md5 120f8036, laptop match; `test` still
    samples all 11). Next raid: the raid line finally says manned vs foes.
    Run 473: the sampler's first raid line (missed by run 472): the 177-05
    raid (28 invaders, alert 177-151120..160149, 21 samples) got 0 shots
    from all 11 engines while 11465 was manned in 5 samples (1 foe in front),
    11496 4 (3), 13296 6 (8), 11186 1 (7); 11087 (8 foes) and 11562 (6) were
    never manned. All 11 engines hold bolts (6-100, r473e), FireAtWill, every
    operator Dabbling (skill 0-1; the bunker gun 13642 fires with the same).
    11087 (NW corner, facing North) can't be manned: its operator tile
    50,30,165 is open air, because the farm house's west and north walls are
    gone (item 157). Next: why manned guns with foes in the cone fire 0 -
    sample line of sight (walls/trees between gun and foe, foe z vs gun z)
    at the next raid, add it to the raid sampler before then.

- **151 CONFIRMED run 473 (177-348189):** strange mood vs the civilian
  alert. Olon "Sinewworks" (fey Scholar) was in his mood through the 177-05
  alert (177-05-14..22, 28 invaders): dfai-mood-shelter added his workshop
  tile to the shelter at 177.158306 ("1 of 10 tile(s) added, workshop 14503"),
  df-ai started the work 177-05-19 and he made a copper figurine. "cancels
  Strange mood: Forbidden area": 0 since (the only one in the last 40 MB of
  gamelog is Shorast's, 174-10, before the fix).

- **147, 149, 149b CONFIRMED run 473 (no churn; release branch not
  exercised):** Erush "Floorcharmed" (fey Bone Carver, 177-08-09..09-12)
  wanted a [shell] [body_part] the fort lacks; at thirst 30066 df-ai relaxed
  it to bone (2115 free) and the mood finished (donkey bone earring). df-ai.log
  for 177: 0 "[MOOD] released" lines and 0 dump lines over 177-08..11, so no
  dump/release pairs and no burst after the mood. With bones free in reach
  the release loop had nothing to do; reopen if a later body-part mood shows
  repeated released/dump pairs.

<!-- moved run 473 -->
151. **Strange mood vs a great-danger civilian alert (run 465, system
  conflict: C++ civilian_alert keeps the alert up for a siege while a mood
  gathers; the burrow then forbids the mood's workshop/items).** Faintbridges:
  Shorast "Brasssports" (fey poet) claimed a workshop just before the 174-08-19
  siege; ~300 gamelog lines after the raise he "cancels Strange mood:
  Forbidden area", went stark raving mad, died of thirst 174-10-06 (the only
  mood cancel in the last 60 MB of gamelog). Wiki Burrow (v53.17): burrows
  restrict jobs and item fetching, not walking. Fix Lua, every fort:
  `dfai-mood-shelter` (onMapLoad; every 100 ticks while an alert is up) adds
  each moody citizen's job workshop footprint, attached items' tiles and the 3
  nearest free suitable items (same walk group) per open requirement to every
  alert burrow; only adds, redone per raise. DEPLOYED md5 efee17b3 (laptop
  match), loop started, live init line 79. Dry tests (r465v/r465w): workshop
  path: 3 of 10 tiles of two live workshops are outside Safety today; finder
  found 3 candidates per typed requirement (ash, plant, bag, bucket, thread)
  in 3-80 ms; untyped body-part requirements (MakeTotem skull) found 0, so
  bone/skull moods get the workshop only. Done = at the next mood during an
  alert, status "mood shelter: N tile(s) added" and no "cancels Strange mood:
  Forbidden area". Not verified.
  Run 466: body-part gap closed. Cause (r466t): for a job item with
  flags2.body_part DF matches the piece's corpse_flags (bone/skull/shell...),
  and dfhack.job.isSuitableMaterial rejected all 5441 corpse pieces (0
  matches for the live MakeTotem job). Now suits_body() maps job flags2 ->
  corpse_flags (totemable -> skull, ivory_tooth -> tooth), skips unbutchered
  and (unrotten) rotten pieces, ranks sapient remains last; each mood job's
  answer is cached 1200 ticks (a body-part scan costs ~300 ms). DEPLOYED md5
  2a13aebc (laptop match); dry test r466u: MakeTotem and MakeCrafts (bone)
  0 -> 3 candidates each. Still waits for a real mood during an alert.

149b. **Mood release vs DF's dump auto-forbid and dfai-pit's held tiles
  (run 460, system conflict, same loop as 149).** Faintbridges 173-05-14..22,
  Datan's mason mood (wants a [bone] [body_part]): the installed r456 loop
  released 229 bones at the start, then 1-7 more EVERY pass (~250 ticks) for
  8 game days. r460f: 47 corpse pieces flipped dump -> forbidden in 100 s, all
  at 91,34,161 = Dump zone 11504 on the pit's drop hatch 14226 (437 items);
  DF forbids every item dumped (wiki Garbage dump), the release unforbade the
  arrivals, the next drop sent them down the chute. Also nothing kept the
  release off dfai-pit's held-forbidden tiles (pen/shaft bait). Fix C++ (on
  top of 149): flagged matches on a `held_forbidden` tile are never released;
  reachable ones on a Dump zone tile rank last (tier max/4). BUILT
  dll-keep/r460 md5 e13fb894 / pdb b9581bd6 (= r458 + this), staged
  C:/dfbuild/stage-r460 (helpers = stage-r458's, which matched the laptop at
  run 458; recheck), supersedes stage-r458. Swap window ~05:50. Done = at
  at the next bone mood, no repeating 1-7 "released" lines per pass and no
  release from 91,34,161 while other bones are about. Run 461: SWAPPED
  05:50-05:54 (laptop dll/pdb e13fb894/b9581bd6). Old-dll baseline: Datan's
  mood 173-05-16..26 logged 48 "released" lines (2-5 a day), then a 102-line
  dump burst at 173-05-27:0971. The swap save (173-11-18) crashed twice on
  load (overlay_plug Textures signature, item 41), the supervisor fell back
  to autosave 1 (173-10-22): 26 game days lost. Waits for the next bone mood.

149. **Mood release vs corpse dumper (run 458, system conflict; explains
  148's re-mark bursts).** Every bone mood's release loop (population_mood.cpp)
  unflagged EVERY matching forbidden/dumped item for one missing bone: 237-662
  per mood since 165 (171-05-26 662, 171-12-03 612, 172-03-12 648), and once the
  mood ended Stocks::update_corpses re-dumped them in one tick (171-06-15 581,
  171-12-13 579, 172-03-20 583 lines). Boulder needs released 49-50 for 3.
  Fix C++: the loop collects flagged matches and releases only the nearest
  reachable ones up to 3x the missing count (min 3; cloth/thread in whole
  pieces), far ones only when none reachable. BUILT dll-keep/r458 md5
  5776c8f6 / pdb d2d6c790, staged C:/dfbuild/stage-r458 (helpers match the
  laptop); swap window opens ~05:50 (last_swap 1798444160). Run 460: the
  swap build is now stage-r460 (= this + 149b); stage-r458 removed. Done = the next
  bone mood logs "released <= 3 ... [bone] [body_part]" and no ~580-line
  dump burst follows its end (grep `\[MOOD\] released` and per-tick `dump `
  counts in the df-ai.log tail, r458r.sh).
- **147** (run 456, system conflict) Corpse dumper vs mood release: during
  Zefon's scribe mood (171-05-26..06-19, wants "[bone] [body_part]") a great
  horned owl skeleton was dumped by Stocks::update_corpses twice a game day
  and released by the mood pass again, 30 pairs in df-ai.log. The keep guard
  tested corpse_flags only; "mangled skeleton" corpses carry NO corpse_flags
  (live r456e: 2 chicken mangled skeletons, BONE material, flags {}), while
  the mood matches by material. Fix: update_corpses also skips any corpse
  `mood_wants_item` accepts (same test as the mood pass). C++, dll-keep/r456
  md5 37f58f3a / pdb 7d027839, staged C:/dfbuild/stage-r456.
  Verify at the next bone/body_part mood: 0 repeated "dump CORPSE of X" +
  "released 1 ... [bone] [body_part]" pairs for the same item (probe: grep
  MOOD and "dump CORPSE" in the df-ai.log tail per mood).

- **155 CONFIRMED run 472 (177-212580):** stone instrument pieces held while
  no plain stone is in reach. "Make razes keyboard: Needs non-economic hard
  stone boulders" went from 28 per 20000 gamelog lines to 0 in the ~45800
  lines since the deploy (last one at 177-03, before the hold took effect);
  `dfai-instruments status`: 3 piece orders wait for sand/clay/leather/
  thread/stone, the collection keeps growing (32 of 81 kinds).

- **152 CONFIRMED run 468 (176-69092):** surplus totems capped. Since the
  r467 swap (load 175-10-23) df-ai placed 0 "Make totem" orders in ~4.5 game
  months (last ones 175-09-19/09-28 from the old dll; old gaps 9-13 days,
  205 such orders in the last 40000 log lines). The two open old orders
  finished (1988 -> 2003 totems, +15 = their remainder) and the count stopped
  there; 0 MakeTotem orders open, 133 skulls left loose.

- **148 CONFIRMED run 463 (siege half):** the refuse yard's outdoor refuse
  order switched OFF at 174-214312 for the elf ambush (invader Elf Spearman
  in sight; df-ai's alert followed at 214420) and back ON at 174-217512
  once every live elf was cage-trapped and the alert lifted (47 switches,
  caged/chained skipped). The haul half was confirmed run 458 (614 -> 0
  dump-marked corpses outside).

- **CONFIRMED run 452 (170-111224), r450 swapped 17:45:** df-ai.log from
  169-11-12 to 170-04-14 (1329 lines, ~5 game months):
  - 144 (training rota vs DF's day-start re-pick): "month place" lines only
    on day 01 of each month (1, 6, 6, 7, 7 = the rota's monthly write), 0
    on any other day. The old dll logged one on 14 of 27 days of 168-07 and
    every day 168-02-17..04-06.
  - 145 (Dye cloth placed then trimmed): 3 Dye cloth adds of 5 (one merged),
    2 dye trims: #5708 21 -> 1 (an order from before the swap) and #5735
    10 -> 9 13 days after it was placed. 0 cut in the pass after a placement,
    against 31 adds / 39 trims (16-19 cut to 1-2) in 8000 lines before.
  - 146 (brew orders placed then trimmed): 6 brew adds, 4 barrel trims, all
    by 1 (#5723 9 -> 8 -> 7 over 8 days, #5760 25 -> 24 after 20 days,
    #5772 2 -> 1 the next day), each as free barrels in reach fell (20 ->
    14, 26 -> 20); 0 clamp cuts were needed. Before: 26 trims in 8000 lines,
    new orders of 5-6 cut to 2-3 the same day. The one-unit next-day trim is
    the hold following barrels being used, which it should.

- **CONFIRMED run 448 (168-274829):** 138 (asheries made no lye or potash
  in 161), fixed with 139 (half-squad training frees soldiers for work).
  Live: both asheries (11493, 12118) have a worked first job (MakeLye
  1941507, MakePotashFromAsh 1932163); gamelog over the last 200000 lines
  (10 slices of 20000): 6 "Make lye (10-16) has been completed" and 5
  potash completions (orders, not jobs), 63 soap completions; 56 ash bars,
  14 potash, 6 lye on hand. Was 0 of either for all of 161.

- **CONFIRMED run 446 (167-361344):** 139 (workshops idle under all-year
  training). r445 swapped 11:45-11:48 (md5 93ba9d15, autosave 3). The
  daily rota fight is gone: df-ai.log "set to train" 14 lines every game
  day 167-11-02..12 on the old dll, 1 line in the 8 game days after the
  swap (squad 174, 11-19). Soldiers jobless 27/60 after Harvest Fest (was
  48-53 under whole-squad training). Gamelog completions per year
  (summer to summer, from byte 1781740206): 158 (163), 247 (164), 214
  (165), 209 (166), vs ~95/year under whole-squad training (run 434) and
  366 in 160 with a smaller army share; brew 51/11/6/22 per year.

- **CONFIRMED run 445 (167-174939):** 143 (owner's Daily "cut gems" order
  posting a doomed job daily with no rough gems). "Cut gems: Needs gem
  rough gems" 0 in the 16947 gamelog lines (1.30 MB) after baseline byte
  1813830997, against 42 in the 20000 before; `dfai-standing-orders status`
  "gem: 0 rough gem(s) a gem cutter can take", order still held. The
  release half (3+ rough gems) is not seen yet; the same hold/release code
  as 123/140 is proven there.
- **CONFIRMED run 444 (167-21499):** 134 (bucket jobs per well once the
  surface wells freeze). Last 120000 gamelog lines (probe r444b): autumn
  166 begins at line 88887, winter at ~line 107000 (r444c), spring 167 at
  117803; "No water source" by 10000-line bucket 3/9/4/2 in spring-summer
  166, 1 in 80000-89999, 0 from line 90000 to the end (all of autumn and
  winter 166), against 111 in winter 163 and 35 in autumn 163. Caveat:
  winter 165, still on the old dll, was already low (0 in 20000 lines
  before the swap), so the cap is not the only cause; pond zones
  keep_filled now 0 of 75 (frozen surface wells don't count). 0 thirst
  deaths in 166-167.
- **CONFIRMED run 443 (166-269039):** 141 (empty-wish-list caravans get a
  trade). Lor Rafum's caravan 166-07-14 logged "Nothing on our wish list
  from Lor Rafum; buying one item anyway so they leave happy (worth 75 to
  them)", "Adding 7 extra items", "Traded 8 stacks worth 490 dorfbux for 1
  stacks worth 75" (161/162/164 visits: no trade at all). Its arrival still
  read "terrible" (sentiment set before this visit); whether it improves
  shows at the next visit, no item kept for that.
- **CLOSED run 443, false alarm:** 142 (weapon drop/give churn for
  "Roomband", item 490000). Every Roomband line is at df-ai.log lines
  63693-81575 (an older world's fort, year 168), far above this fort's
  `Planning complete` line 4080942; the "gave <weapon> to" string is not in
  the source any more and item 490000 does not exist. This fort logged 76
  weapon drops in 25 game years (max 15 a year). Same trap as run 147: slice
  df-ai.log by line number before opening a log-pattern item.

- **CONFIRMED run 440 (165-184798):** 127 (farm-house roof stair repair)
  and 126 (pit crusher + tame-on-the-pit-queue). 127: 0 "Fire bolt
  thrower: Could not find path" cancels in 482,928 gamelog lines since
  byte 1765053038 (91 per 3000 before); stair_repairs still 2, the same
  as run 420 (152), so nothing removed it again in 13 game years. 126:
  the pit is 'running' (4222 items crushed) and 8 captives died "after
  colliding with an obstacle" since 162 (5 in 164; 0 in 147-150 before
  the fixes); 25 alive in the pit pen after the 165-02 siege added more.

- **127. The farm house roof was cut off and a dwarf died of thirst on it
  (run 419, system not doing its job: dfai-farmhouse never re-checked its
  roof stair after 'done').** Faintbridges 151-224139: Urith Mosusakil
  (bookkeeper/Doctor, unit 10548) stood on the farm-house roof at 53,30,165
  on a Fire bolt thrower job, thirst 71660 -> 75001, and was "found dead,
  dehydrated" minutes later. The roof (x50-53 west of the bunker's
  fortifications, guns 11087/11186/11496) was walk group 606 vs the fort's
  14: the house's inside UpStair at 51,33,164 was GONE (SoilFloor3, no
  construction) while the roof's ConstructedStairD at 51,33,165 still
  stood. Remover not found (no df-ai.log line for that tile; dfai-stranded
  only handles walls). Other operators: "Fire bolt thrower: Could not find
  path" 91 of the last 3000 gamelog lines. Fix (Lua, generic):
  dfai-farmhouse stair_repair() re-checks both stair halves every pass in
  phase 'done' and re-places a missing one (status "putting the up stair
  back ... repairs so far N", console line "was gone: placed it again").
  DEPLOYED md5 d154254f (laptop match): placed at once (building 14023),
  claimed by unit 10949 within a minute, BUILT by 151-263744
  (ConstructedStairU): the roof tiles joined the fort's walk group (1274,
  all 81 citizens). Cancel baseline: gamelog byte 1765053038. Done = bolt-thrower "Could not
  find path" cancels near 0; repairs count stays 1 (a rising count means
  something keeps removing it: find it).
  Run 420 (152-189739): repairs = 2, so the stair vanished AGAIN: 51,33,164
  reads SoilFloor1 (was SoilFloor3), no construction, new ConstructBuilding
  job 593832 suspended (alert on, 2 citizens). Not dfai-gateturret (its only
  gate 84,34,165 is still in 'site', never built a stair). Next lead: list
  every writer that can delete a Construction or reset a soil floor there
  (plan_construct.cpp:630 deconstruct, farm-plot placement, grass regrowth
  under a construction?) and log the stair's state every ~500 ticks in the
  next fort to date the removal.

- **126. The execution pit's crusher never got built, so no captive was
  pitted for 2 game years (run 417, system conflict: dfai-pit's bait forbid
  vs its own crusher site; df-ai clear_build_sites dump marks).**
  Faintbridges 147-01..149-07: dfai-pit stayed in phase 'crusher' (pit zone
  off while WORKING), df-ai.log "waiting for <goblin> to be stripped for
  pitting" for 15+ caged goblins (1086 lines since 147-01; 22 invaders on
  the map, all caged). The 2x1 bridge 11585 at 91-92,34,150 (the chute's
  foot) sat at stage 0, job 88156 suspended: 2 boulders (limonite, rock
  salt) on 91,34,150 were FORBIDDEN by forbid_shaft_items every pass and
  DUMP-marked by df-ai's daily clear_build_sites; gamelog "Construct
  building: Item blocking site" 8 in 30000 lines; dfai-fort-health had
  resumed the job 3 times and given up (unsusp n=3). Fix (Lua, generic):
  forbid_shaft_items skips the unbuilt crusher's 2 tiles; crusher phase
  clears forbid + dump on loose items there and resumes the job every 2000
  ticks (status "site: N item(s) freed ... job resumed N"). DEPLOYED md5
  00afcbab at 149-~243000: BUILT, bridge 11585 stage 3/3 by 149-270939 (~25k
  ticks), phase moved on to reseal ("capping the shaft stair again").
  C++ half: clear_build_sites skips tiles held via set_hold_forbidden (log
  "[REFUSE] left N item(s) ... tiles a helper script holds"); BUILT
  dll-keep/r417 md5 ef95b133 (= r416 + this), NOT swapped (window after
  04:27). Done = the pit reaches 'running' and the caged count falls (22
  invaders on the map now), with no dwarf shut below.
  Run 418 (150-225k): the pit is 'running' but NOTHING was pitted in the
  ~0.9 game years since: 23 caged non-citizens (all stripped, inv 0), pit
  zone 11505 (Pond on closed+forbidden hatch 11503, 89,34,161) assigned
  [9902 Badger Sow, 10149 Gray Langur, 10628 Monstercrew], only 2
  PitLargeAnimal jobs (badger, langur), never worked; the 3-tile queue pile
  10350 (88,33-35) full, the other 20 cages on piles at 44-50,49-67,155.
  Badger 9902 is TAME and OUR civ (semi-wild): marked for pitting 149-04-15
  while wild, tamed in its cage later; df-ai's pen_caged_pet skipped it as
  "already zoned" (zoned = the pit). Same shape as Chantedink run 246 (a tame
  dingo on the queue; pitting resumed ~30000 ticks after it was penned).
  Hand fix at 150-257949 (r418fix.lua, on a tick): unzoned 9902 from the pit
  and removed its pit job 416582; df-ai's existing pen_caged_pet penned it
  at 150-08-19 ("assigned to pasture zone 10246"), it is out of the cage.
  Fix C++ (population_justice.cpp pen_caged_pet): a tame own-civ animal
  zoned to a Pond (pit) zone counts as not zoned; its pit jobs are removed
  and it is penned (log "is tame and ours but was still set for the pit").
  BUILT dll-keep/r418 md5 fc5f3260 (= r417 + this), NOT swapped (window
  after 04:27). Done = the langur / Monstercrew pit jobs get worked and the
  caged count (23) falls.
  Run 420: SWAPPED dll-keep/r418 (fc5f3260, carries 119-126) at 04:27-04:30
  via stage-r420; dll+pdb md5 match, no crashlog, clock on, loaded autosave
  3. The langur is dead; a goblin siege (152-04) left 2 citizens and 58
  caged invaders, so the pit can't be judged in this fort: verify in the
  next one.

- **CONFIRMED run 439 (165-14800, orders part):** 140 (the owner's Daily
  weave orders held while no whole, unreserved thread is free). All three
  (#41-43) read active false with 0 whole free thread (plant 4 / yarn 4
  whole, all hospital-reserved). The weave cancels go on (35 since baseline
  byte 1796206966 in 53,880 lines, ~13 per 20,000, was 28), right up to the
  newest lines while every order is held, and 0 WeaveCloth jobs carry an
  order: the rest is DF's own `standing_orders_auto_loom` = 2 (weave all
  thread; nothing of ours sets it), the same remainder runs 95/151 found.
  Left as DF's (noise; switching auto_loom is a fort-wide setting).

- **CONFIRMED run 436 (163-08-03..09-08, r435 swapped 23:42):** 137 (soap
  orders' lye hold). The new code acted at once ("released 1 held order(s)
  that need lye that isn't frozen ... trimmed #4378 3 -> 1"), then held and
  released as lye trickled in (08-11 held, 09-01 released: the hold doing
  its job). Since the run-433 baseline: 13 "Needs lye-containing item"
  cancels in 143,889 gamelog lines (was 39 per 20,000) and 11 soap made
  ("Make soap from tallow (5) has been completed" twice, (1) once).
  Residual: lye in a barrel that is itself in a haul job still counts as in
  reach; a few cancels, low harm.

- **CONFIRMED run 432 (161-170344..182944):** 136 (owner Q40: army cap 60,
  every squad trains all year). Cap: 60 soldiers alive on the map (+15
  squad occupants off the map) with 114 citizens, where full_militia alone
  would draft ~105; 44 at the swap, no over-cap dismissals logged. Training:
  all 60 in a T month; combat exp +92 per soldier per 2800 ticks over a
  quiet 12600-tick window (run 429: +49 in a training month, 0 in the 9 off
  months); over 160-346175..161-170344 (incl. a 6-day siege) +69, every
  one of the 29 kept soldiers gained (probes r431x.out, r432x.out,
  r432x2.out, compare script r432/cmp.py). Side effect: more DF ammo
  re-pairing cancels ("Equipment mismatch", item 29 note), walking only.

- **CONFIRMED run 432 (cancel part):** 135 (pig iron / steel posted with
  no flux in reach). "Needs flux boulders" 0 in the 27818 gamelog lines
  from byte 1772489018 (was 31 per 20000), pig iron/steel worked 4 times;
  status "7 flux boulder(s) free in reach ... 0 held". The hold path
  itself (free flux < 5) has not fired yet; it logs "flux out of reach,
  holding" when it does.

- **CLOSED run 428 (159-20949), not ours:** 133 (Plant seeds cancel bursts
  for cave crops while their seeds sit in one bag). Two snapshots ~1300
  ticks apart at the start of spring 159: 29 then 21 seed bags locked
  (in_job), every one the TARGET (role 2) of a workerless StoreItemInBag job
  carrying ONE seed from a workshop, kitchen or dining spot, with no job id
  in common between the two snapshots (1111705-1111825, then 1111905+); 0
  seed barrels in a job, 0 PlantSeeds jobs holding a bag. So the lock is
  DF's own seed hauling: each single seed being bagged locks the whole bag
  for a few minutes (DF bug 9004: seeds in a bag in a job can't be
  planted), and a crop whose seeds all sit in one bag (plump helmet 33 of
  36, eaten and re-bagged all day) cancels in bursts. Not the seed barrel
  layer run 426 suspected, and not a conflict between our systems;
  df-ai's seed_plantable already skips locked bags. No fix.

- **CONFIRMED run 427 (158-150349):** 129 (bone dump/undump churn between
  clear_build_sites and Stocks::update_corpses): 0 "undump" lines and 0
  "cleared planned building sites" lines in the 4885 df-ai.log lines since
  the r425 swap (157-02-08 .. 158-05), against 172 same-day pairs in 4000
  lines before.

- **CONFIRMED run 426 (157-299031):** 132 (rith string orders cancelled for
  uncollected silk): 1 "Make rith strings: Needs" cancel in the 15550 gamelog
  lines from byte 1767416514 (that one at the deploy; 118 per 20000 before).
  125 (alert shelter without wells): the 157-05-03..06 alert logged "Safety
  burrow: 4 well(s) with water inside"; 0 "Give water / Clean patient: No
  water source" in the last 20000 gamelog lines (only 22 "Fill pond: No water
  source"), 0 thirst deaths at Faintbridges since 151-07 (the alert was short,
  3 days).

- **CONFIRMED run 425 (157-7300):** 131 (deep shaft re-marking semi-molten
  rock): 0 "Inappropriate dig square" in the 9118 gamelog lines from byte
  1766739374 (50 per 6000 before), shaft stays 64..43 ("done", stop_reason
  magma, trimmed 1), and the Deep Hall at 43 is dug: 20 open tiles, 0 dig
  marks left in the 25x25 box.

- **CONFIRMED run 424 (156-104619):** 128 ("Construct building: Item
  blocking site"): after run 423 took down the stuck stage-0 floor 13827 at
  52,30,162 (its block component stuck in_job, neither on the ground nor in
  the building), the cancels fell from 156 per 3000 gamelog lines to 2 in
  the 2375 work-time lines from byte 1766592009 (Spring Break began at the
  very end). Nothing re-placed the floor. No generic guard written: one case.

- **CONFIRMED run 423 (155-138000):** 116 (our dead down the refuse chute):
  dfai-pit held the chute hatch shut while Asmel Lockbust's remains lay on
  it (run 422 status line); after Spring Break the body was carried off
  and buried: corpse 592228 now sits in a Coffin (63,57,158), and the pit
  runs again (1614 items crushed, 0 dump trips cut short).

- **CONFIRMED run 417 (149-229924):** 120 (walking-dead migrants held
  cleaning): after the r414 swap, 0 "Clean: Too injured" in the last 6000
  gamelog lines (148 autumn .. 149 autumn; 215 in 5169 lines before), and
  df-ai.log carries the "animal training and cleaning off" [LABOR] line.

- **CONFIRMED run 412 (145-50726):** 118 (walking-dead migrant held animal
  training): after the r410 swap, 0 "Train ... Too injured" in the 5169
  gamelog lines from byte 1760682033 (2998 of 3000 lines before). The same
  units' "Clean: Too injured" is the follow-up, item 120.

- **CONFIRMED run 408 (141-156398):** 103 (refuse chute drops cut dump
  trips short): after the run-406 stair seal and run-405 drain retries,
  "Dump item: Drop-off inaccessible" 3 in the 2058 gamelog lines from byte
  1758730000 to the siege announcement (1.5 per 1000; 110-133 per 1000
  before), 6 in all 16018 lines since; the pit dropped 41635 -> 41771 items
  meanwhile, last drops 0 trips cut. The siege alert (141-02-18) thins
  hauling, so the pre-siege slice is the number that counts.

- **CONFIRMED run 406 (140-275289, swap run 405 stage-r403 2b1accbd):**
  114: "Train ...: Too injured" 0 in the 2251 gamelog lines after the swap
  byte 1758482686 (781 per 3000 before); df-ai logged "[LABOR] unfit ...
  animal training off" at 140-04-17 (4) and 140-06-23 (1 more). 113: "Fill
  pond: No water source" 0 in those lines (10 per 2357 before), "irrigation
  held: the well water is too shallow to share" at 140-04-17. 101 (plan.cpp
  standable natural-water tile): no WaterSource zone re-made inside the tank
  since the swap (the guard's last removal is still 138-12). 115 (well
  pit): the pit made the well usable (0 Give water NWS in 428 lines) until
  the tank itself ran dry (sum 4 now): the water left is owner Q38.

- **CONFIRMED run 402 (139-128759):** 106: the shared range barracks is
  back in the fort: shooting floor in fort group 12, the 12 waiting furniture
  jobs built (22 buildings in zone 4229, 0 unbuilt), 27-29 soldiers standing
  in the range zone in 3 checks 20 s apart (0 could reach it before).
  112: "Make five bone bolts: Needs unrotten bone body part" 0 in the newest
  3000 gamelog lines (209 before the r399 swap); the hold logged held at 0
  bones and released at 18.

- **CONFIRMED run 399 (138-90164):** 108: "Fill pond: No water source" 0
  in 8538 gamelog lines after byte 1756380341 (was 376 per 3000), dry zones
  3787/9270 stayed off with no flip; sump tank guard: no zone or second well
  in the tank box since 135-07 (status date unchanged); 109: no new bars at
  58,4 (floodguard's last bars line is the old one), the well side stays in
  the citizens' group. The water half of 109/108 (Give water / Clean patient
  "No water source", 589/107 per 3000) is the dry tank itself: item 83, Q36.
- **109. dfai-floodguard barred the sump well's only standing tile (run
  395, system conflict; Lua DEPLOYED 22:05: floodguard md5 883202b9,
  wellshaft bb3aa31e, laptop match).** Probe r395t (136-~230k): Well 9550 at
  57,4,133 had vertical bars 9609 on 58,4,133, its one walkable neighbour;
  the well side (escape stair 57,5) was walk group 391 vs the citizens'
  932, so the fort's only wet well was cut off (built after run 394, which
  saw it busy). hospital-water read "0 lasting water points" and kept
  asking dfai-wellshaft for a new well ("no well site by the deep fort").
  Cause: floodguard's dead-end-stair rule took the sump escape stair (over
  4/7 water) as a trap and barred its entry. Fix (generic): wellshaft
  exports `sump_column(x,y,z)`, floodguard skips stairs in it, and
  sump_guard (phase done) takes down bars/hatches/wells on the well's 8
  standing tiles. Live: "BarsVertical 9609 at 58,4,133 comes down" on
  deploy; 3 min later 58,4 and the escape stair are in the citizens' group
  (178 citizens), hospital-water "1 lasting water point, 1 hospital beside
  lasting water (9 beds), 4 dry hospitals closed". Gamelog byte 1756100955.
  Verify: Give water / Clean patient "No water source" per 1000 lines from
  that byte well under run 395's 16/1000; no new bars at 58,4; no thirst
  death with a free bed by the well. Left open: the escape stair into the
  4/7 tank is still walkable (its top is only diagonally reachable, so a
  floor order there would never be claimed, run 392); seal it from an
  orthogonal tile if a dwarf is ever seen on it.
  Run 396 (137-~12k, 1338 lines after that byte): Give water NWS 0, Clean
  patient 6 (4.5/1000 vs 16), Fill pond 8 (the mist pond, item 110); 58,4
  is bare floor, well side in the citizens' group. One more thirst death
  at 136-07-19 (Uzol Apeslings), at the bars' removal time, so not
  counted against the fix. But the tank itself is now 2-3/7 (refill only
  through the 1-2/7 top level): see 83 B. Keep waiting a game season.

- **108. Dry Water Source zones + one deep well shared by 12 irrigation
  ponds (run 394, follow-up of the sump guard; Lua DEPLOYED 20:36, C++
  BUILT dll-keep/r394 md5 a14d2b5d = r387 + this, NEXT SWAP after 21:19).**
  Run 394 (135-367k): "Fill pond: No water source" 376 and "Give water"
  103 in 3000 gamelog lines, worse than at the sump guard (Waiting item
  below, so the guard alone did not fix it; the guard part itself works:
  9548/9549 gone, no new zone in the box). Two causes found:
  (a) two Water Source zones with NO water (3787, 7x7 at 21-27,69-75,158;
  9270, 1 tile at 78,42,169), never removed by anyone. Hand test: both
  switched off at byte 1755922305 -> 283 lines before/after: Give water
  12 -> 3, Fill pond 62 -> 46. Fix (Lua, generic): dfai-hospital-water
  `park_dry_sources` switches off every Water Source zone with no water on
  its tiles, the level below or beside them (STEADY 3 passes), back on when
  water returns; status "N dry water source zones off". DEPLOYED md5
  d64e3209 (laptop match), switched both off on its first pass.
  (b) the sealed tank's well 9550 is the ONLY wet water point; sampled
  every 10 ticks it was in use 53 of 88 samples, with ~6 FillPond jobs (4
  worked) vs 1 GiveWater, and 11 of 76 ponds keep_filled. Fix (C++):
  MAX_IRRIGATING also capped at 2 per deep well/zone (`water_deep_count`,
  bucket_water_available now counts every deep source instead of returning
  at the first), and ponds over the cap are dropped from `irrigating`.
  Verify after the swap: keep_filled ponds <= 2 while 9550 is the only deep
  well, Fill pond NWS and Give water / Clean patient NWS per 1000 lines from
  the swap's gamelog byte well under today's (Fill pond ~160, Give water
  ~10 per 1000 after the zones were off), and `dfai-hospital-water status`
  keeps the 2 zones off with no flip.
  Run 395: SWAPPED 21:40-21:44 (stage-r394, dll a14d2b5d laptop match,
  loaded the swap's autosave 3, Planning complete unchanged at line
  3968323, no new crashlog, clock on). Gamelog byte before the swap
  1756004882. First 1176 lines after: Fill pond NWS 0 (434 in the 3000
  before), Give water 9 (7.7/1000, from 16/1000); df-ai "irrigation held:
  the well water is too shallow to share" (the tank is down to 4/7). A
  goblin raid ran through this window (civilian alert), so these numbers
  are not clean; re-measure from item 109's byte.

- **Sump tank guard (run 393, item 83; Lua deployed 19:50).** Run 394: the
  guard part holds (9548/9549 gone, no new zone or well in the box), but
  the cancels it was to end did NOT drop (see 108). Other water
  finders placed a zone and a well inside the sealed tank; dfai-wellshaft
  now removes them and the finders skip the box. Gamelog baseline byte
  1755781273 (135-~223000). Verify: no Water Source zone or second well
  inside 56-60,3-7 z121-123 (`dfai-wellshaft status` shows no newer
  "removed" date), no "deep enough again (water source zone" line naming a
  tank tile, and Give water / Clean patient "No water source" near 0 per
  1000 lines while patients exist (was 74/1000 after the well; 166 in the
  3000 lines before this run). The sump well serving: bucket_z moving in
  samples (seen 127-133).
- **CONFIRMED run 398 (137-334730):** 111: zone 9270 stayed off for 141k
  ticks (more than a game season) and hospital-water reads "0 lasting water
  points" steadily; 110: "Fill pond: No water source" 0 in 5532 gamelog
  lines after byte 1756380341 (was 41 per 3000), no priming pond (status
  "priming held ... best well 2/7"). The "primes again" half waits for water.
- **111. Mist spray counted as a water point (run 397, system conflict:
  dfai-mist-surface spray vs dfai-hospital-water; Lua DEPLOYED 00:58, md5
  ab8087d5, laptop match).** Zone 9270 (1 tile, OpenSpace over a soil
  floor at 78,42,169 under the surface mist ring) read 7/7 in 4 of 18
  samples 50 ticks apart (r397s) and stayed active; water_points' one-shot
  wet test counted it, so status flipped between "1 lasting water point"
  and 0 and steering closed/reopened dry hospitals. Fix (generic):
  `standing_water(x,y,z,min)`: water in an open-space/ramp-top tile counts
  only over 7/7 below; used by water_points, park_dry_sources (zone_wet)
  and water_to_spare. Live: "1 dry water source zone switched off", 9270
  active false at 137-193028, status "0 lasting water points". Gamelog
  byte 1756380341. Verify: 9270 stays off over a game season, no flip in
  the lasting count while the tank is dry (cancels can't drop until Q36:
  there is no water at all).

- **110. The mist generators' priming pond took the fort's last bucket
  water (run 396, system conflict: dfai-mist-surface vs the patients and
  irrigation; Lua DEPLOYED 23:25, hospital-water c47c2f33, mist-surface
  f5dc226f, mist abbd2d07, laptop match).** Probe
  r396p (137-~12k): the only keep_filled pond of 76 was 9661 "Mist Generator
  Priming Pond" (75,39,169), new since run 395: a running ring that drops
  under 3/7 goes back to priming and opens a pond again, with no regard for
  the water. C++ irrigation already held ("too shallow to share"), so the 41
  "Fill pond: No water source" per 3000 gamelog lines were the mist pond's,
  while the sealed tank is at 2-3/7 (z121 3 3 3 2 3 3 2 2 3, z122 dry) and
  32 citizens have thirst > 20000. Fix (generic): dfai-hospital-water
  `water_to_spare(was)` (a finished, unfrozen well whose first water level
  is 5/7+, 4/7 to keep, or an active Water Source zone on open-sky water at
  that depth); dfai-mist-surface `prime_ok(p)` (3 spare passes in a row to
  start) gates the priming pond in both mist scripts and takes the pond down
  when held. Live: "priming held, 0/7 of water in; no water to spare (no
  well or open water holds 5/7 (best well 2/7))", pond 9661 gone,
  keep_filled ponds 0. Gamelog byte 1756177294. Verify: "Fill pond: No
  water source" per 1000 lines from that byte near 0, no new priming pond
  while the best well is under 5/7, and the ring primes again once one is.
  Left: the Herald's mist card still reads stage "priming" while held.

- **107. CONFIRMED run 396.** Low wells retired once the sump well serves:
  0 wells left in 65,17 z126-163, column floored, and "Carve downward
  staircase: Inappropriate dig square" 0 in the 1338 gamelog lines after
  byte 1756100955 (was 79 per 3000 before run 395's deploy).

- **105. CONFIRMED run 391.** After the r387 swap (134-~86650) no
  "irrigation: deep enough again" line in ~6 game months (to 134-08-27),
  vs 8 in the 6 months before (all while the well tile read 2-3/7); "Fill
  pond: No water source" not among the top cancels in 5752 gamelog lines
  after byte 1754986225. Patients still go without water: that is the dry
  lake under the old wells (item 83, the sump), not irrigation.

- **100. CONFIRMED run 383 (irrigation half).** "Fill pond: No water
  source" 0 in 10609 gamelog lines after byte 1751303221 (642 per 6000
  before the r380 swap). "Give water: No water source" 79 in those lines
  (~45 per 6000, was 68): the lake under the 4 low wells itself runs
  shallow; that half is Q32 (sump), not an irrigation fix.
  **100. (Run 382: Fill pond cancels DOWN, 642 per 6000 before the swap ->
  33 in 1583 lines after it (~125 per 6000); df-ai flips "irrigation held"
  / "deep enough again" every ~10-20 game days, once per change as
  designed. But "Give water: No water source" went UP, 68 per 6000 -> 41 in
  1583 (~155 per 6000), with 16 "Clean self: Well dry": the lake tile under
  the 4 low wells itself is going shallow, which no irrigation hold fixes.
  That half belongs to Q32 (the sump). Keep waiting one more run for the
  irrigation half.)
  Irrigation drew the fort's only wells dry for the wounded: "Fill
  pond: No water source" 191 and "Give water: No water source" 41 in the
  last 6000 gamelog lines, top cancel (run 379, system conflict: farm
  irrigation vs hospital carers on one marginal well tile).** Sculpturebells
  129-66434: the 4 stacked low wells (65,17,129-132) draw the cavern lake
  tile 65,17,122, which reads 3/7 in 50 and 2/7 (DF: dry) in 11 of 61
  samples 10 ticks apart; 12 irrigation ponds keep_filled (MAX_IRRIGATING at
  183 citizens), 9 FillPond jobs, and every 10 draws take 1/7 off the tile
  (wiki Well). Cancels start right after "[WATER] irrigation resumed"
  (128-11-18) and rise (fill 62 / give 28 in the newest 500 lines). Two
  resting patients read thirst 32400 / 42250 (both below 25000 again ~19000
  ticks later). Cause: Plan::bucket_water_available took ANY water under a
  well (flow_size > 0). Fix (C++ plan_construct.cpp): the same pass also
  sets `water_check_deep`: a well counts for irrigation only with 5/7 under
  it to start and 4/7 to keep going (or 7/7 further down its column); the
  plain verdict stays as it was (it gates setup_natural_water_source, which
  must not zone a cavern lake for a fort with shallow wells); ponds get
  "irrigation held: the well water is too shallow to share (under 5/7)",
  logged once per change. Lua replica probes/r379/r379r.lua: all 4 wells
  first water 3/7, nothing deeper -> held. BUILT C:/dfbuild/dll-keep/r379
  md5 40b1c2d5 (= r378 + this; run 380: swap r380, which carries it, 97
  and 99). Verify after the swap: the held line once, keep_filled ponds 0,
  FillPond jobs 0, "Fill pond / Give water: No water source" near 0 per
  5000 gamelog lines; patients' thirst under 25000.

- **97. CONFIRMED run 382 (first raid after the r380 swap, 130-05-25..26,
  8 goblin marauders vs 96 soldiers).** df-ai.log: battle stations and
  "the squads gather at the entrance first" at 05-25:0685, "the squads had
  600 ticks to gather: every squad attacks every invader it can reach" at
  05-26:0099 (614 ticks later), then 12 squads ordered on each goblin
  ("murder ball"), 0 "out past the fort: the army stays home" cancels (the
  run-379 order/cancel flip is gone), goblins killed 05-26:0370/0425,
  alert lifted 05-27. Losses 2 (Mebzuth Boltscrown during the gather
  window, Zulban Boltwound after the attack began) vs 6 in the 9-goblin
  raid of 128-12. Muster time (600 ticks) is the cost; owner's rule.
- **102. CONFIRMED run 382:** "Make sanreb head: Needs tanned hide" 2 in
  the 1583 gamelog lines after byte 1751200035 (was 193 per 6000, ~51
  expected); df-ai also logs "held 1 order(s) that need tanned leather".
- **101. CONFIRMED run 382:** 0 "Make cheese" cancels in the 1583 lines
  after the item-102 baseline (4 right after the swap = the pre-hold jobs;
  was 236 per 6000); "held 1 order(s) that need milk in a container" at
  130-02-24.
- **99. CONFIRMED run 382:** "Mill dimple cups" 0 and "Mill hide root" 1
  in 1583 lines (hide root was 185 per 6000, ~49 expected); the C++ trims
  pinned mill orders as plants run out ("#6068 17 -> 15 ... 4 -> 1",
  "#6191 12 -> 10 -> 5").

- **90. CONFIRMED run 379: at the late-winter-128 raid and since,
  `dfai-refuse-yard status` reads "outdoor refuse gathering: off (invader
  ... Spatteredsteal ..., Goblin Swordsman) (now off, since 127-27884, 47
  switches)": the loop is alive and switches the order off for a
  threat (it was stuck at 1 under an alert before the fix).** **90. dfai-refuse-yard's loops had died silently and left "gather
  outdoor refuse" ON through an ambush and a civilian alert (run 367,
  system not doing its job).** Its site record held a raw CP437 goblin
  name (df2console output, "Susälogur") saved at 121-373619; JSON
  load then threw "non-utf8 sequence" on every load(), the throw inside
  the repeatUtil callbacks ended both loops (repeatUtil keeps the dead
  timeout id, so `isScheduled` stays true; `dfhack.timeout_active(id)` was
  nil), and the order sat at 1 while `danger()` said "civilian alert on".
  Fix (Lua, deployed md5 1bd4274c): names saved as df2utf, save() converts
  any non-UTF-8 string, load() survives a bad record, both loops run under
  a pcall guard (prints each new error once). Same raw-name save fixed in
  dfai-hospital-complex (breach wait line). Live: both timeouts active
  again, status loads, in-game roundtrip probe (scratch key) raw CP437 ->
  load fails, df2utf -> loads. Verify at the next threat: the order goes
  to 0 with an "off (invader ...)" status line and back on after.
  Fort-wide check (probes/r367/r367f.lua, read-only): all 67 repeat-util
  loops armed after the deploy, none dead. Re-run it at each health check
  when a helper's status looks frozen.

- **98. CONFIRMED run 378: 0 "Plant seeds: Needs potato seeds" in the
  1681 gamelog lines after the deploy baseline (1050 in the 5000 before);
  `dfai-farmhouse crops`: both plots back on potato with 12 usable seeds
  each, one switch logged (7785 -> purple amaranth at 128-256072, no
  flip-flop).** **98. The farm house kept a crop with no seed in reach: "Plant seeds:
  Needs potato seeds" 1050 of the last 5000 gamelog lines, the top cancel
  (run 377, system not doing its job: dfai-farmhouse pick_crops only filled
  fallow seasons and never changed a crop).** Sculpturebells 128-126979:
  the two house plots 7784/7785 grew POTATO in every season; after each
  harvest the usable potato seeds were 0-1 (3 on a sealed level, group 152,
  6 left on workshops) while 128 cabbage seeds lay free; the burst ran from
  line ~3000 to 4794 of the slice, every PLANT holder cancelling (planters,
  the chief medical dwarf, a dancer, a messenger). Fix (Lua, deployed md5
  666ec4a9, laptop match): seeds count only when usable on the plot's walk
  group (not forbidden/dumped/in a job/on a workshop/carried); when the
  current season's crop has 0 usable seeds and the plot has an empty tile,
  it switches to the crop with the most usable seeds, else fallow (planted
  tiles keep growing); a fallow season takes a crop again at 3 usable seeds
  (or as many as the empty tiles). Status line ends "last crop change: ...";
  `dfai-farmhouse crops` = dry run. Live within ~6000 ticks of the deploy:
  potato usable seeds hit 0 with 1-3 empty tiles, both plots switched to
  cabbage (128-154357 / 157039), cabbage seeds 128 -> 124 being planted, 3
  potato cancels in 42 gamelog lines (before the switch). Baseline gamelog
  byte 1750633453. Verify: potato cancels near 0 in the next ~5000 gamelog
  lines, the house plots planted (empty tiles low), no crop flip-flop line
  every pass.

- **96. CONFIRMED run 377: 127-12-07 df-ai dismissed all three (Litast,
  Etur, Doren: "back to civilian life until healed", once each); probe r375f
  at 128-126979: 3 grasp-0/stand-0 citizens, 0 in squads, no re-draft.
  "Report crime: Too injured" 21 in the last 5000 gamelog lines (1931 in
  5042 before).** 96. Crippled dwarves kept in (and drafted into) squads (run 375, system
  not doing its job: Population draft pool / dismiss had no fitness test).**
  Sculpturebells 127-170589: 3 of 185 citizens can't grasp or can't stand
  (`status2.limbs_grasp_count` / `limbs_stand_count` = 0), all 3 in squads:
  Etur 3793 (right upper arm motor nerve severed, grasp 0/2, squad 154),
  Litast 3513 and Doren 4443 (stand 0/2, squads 151/165). Etur is also the
  only source of this slice's top cancel, "Report crime: Too injured", 1931
  of the 5042 gamelog lines after byte 1750006468, nonstop from line ~2750
  (the link between the two is NOT proven; DF owns that job). Fix (C++
  population_military.cpp): `cannot_fight` (grasp max>0 and count 0, or
  stand max>0 and count 0) keeps a dwarf out of the draft pool while it
  lasts; a serving soldier unfit for 14 game days is dismissed when no
  threat is up ("[MILITARY] ... back to civilian life until healed", logged
  once), and can be drafted again once healed. BUILT
  C:/dfbuild/dll-keep/r375 md5 cf9ed841 (= r374 + this), NOT swapped (Q35).
  Verify after the swap: the dismiss line for 3793/3513/4443 within ~14
  game days, 0 squad members with grasp or stand 0 (probe r375f in
  supervisor/logs/ralph/probes/r375), no re-draft loop; and whether the
  Report-crime cancels stop once Etur is a civilian.

- **95. CONFIRMED run 377 (code half): df-ai logged "held 1 order(s) that
  need a bag-processable plant: only 2 in reach" (128-04-13) and trimmed
  #5828/#5844 to the plants in reach; 0 bag cancels in the last 5000
  gamelog lines.** 95. A one-time "Process plant to bag" order outlived its quarry
  bushes: the top live cancel (run 374, system not doing its job:
  Stocks::queue_use(bag_plant) vs hold_input_orders, which had no plant
  hold).** Sculpturebells 126, gamelog since byte 1749753599 (~3900 lines):
  201 "Process plant to bag: Needs unrotten bag-processable plant" cancels,
  the top cancel, steady across the slice. Poster: df-ai's own one-time
  order #5356 (placed 125-11-16, merged up to 25, 2 left a game year later;
  `ai report` bag_plant 0 / 4); 0 quarry bush plants on the map (1442 leaves
  already made), so DF posted a doomed job every day. Fix (C++
  stocks_forge.cpp): two new input holds, "a bag-processable plant"
  (reagents with HAS_MATERIAL_REACTION_PRODUCT:BAG_ITEM) and "a slurry
  plant" (PRESS_PAPER_MAT), DF's own reagent test (matchesRoot, unrotten),
  one-time orders only, PLANT condition with headroom like cloth. Lua
  replica (probes r374r): bag 0 usable -> #5356 held; slurry 367 usable (the
  owner's Daily #44 is repeating, untouched). BUILT C:/dfbuild/dll-keep/r374
  md5 90207e5b (= r371 + this), NOT swapped (great dangers, Q35). Interim
  hand hold (the same condition the code writes, PLANT >= 27648): #5356
  inactive since 18:42 (a cheat until the swap; the new code adopts it).
  Run 375: hand-hold half CONFIRMED: 0 bag cancels in the 5042 gamelog
  lines after the baseline (201 in ~3900 before). The code half (held /
  released log pair) waits for the swap.
  Baseline gamelog byte 1750006468. Verify: bag cancels near 0 in the next
  4000 gamelog lines (hand hold), and after the swap a "held ... a
  bag-processable plant" / "released" pair when quarry bushes come and go.

- **92. CONFIRMED run 377: after the r375 swap df-ai placed metal bolt
  orders every few weeks (#5773 copper 11, #5808 silver 4, #5810, #5821,
  #5824, #5826; 127-11-21..128-02-26), the first in years.** 92. No combat bolts were ever ordered: df-ai's forge budget counted the
  owner's INACTIVE Daily orders as using bars (run 371, system conflict:
  Stocks::queue_need_forge vs dfai-standing-orders' gated keep-10 orders).
  BUILT, waits for the swap.** Sculpturebells 125-176k: `ai report`
  ammo_combat 0 / 507, every crossbow squad 0 quiver bolts (runs 347/369).
  Replica of queue_need_forge's budget (probes r371b.lua): ITEMS_AMMO metals
  iron 0 free, copper 14 free, silver 2, steel 2; the budget takes 4 x
  amount_left off a metal for EVERY manager order of that metal, and the
  owner's standing orders (Daily, amount_left resets to 10 each day) sat
  inactive on their own gates: copper chain #28 -40 (copper 14 -> -26), ten
  steel gear orders -264, silver bolts #69 -40, and #69 (MakeAmmo) also took
  10 off the bolt job count. So no metal ever had > 5 bars, the code fell
  through to iron (0 bars, smelting gated) and queued nothing, silently.
  Fix (C++ stocks_forge.cpp, every forge need: bolts, armor, weapons, anvils,
  cages): a repeating order counts toward stock on the way and bar use only
  while `status.active` (OneTime orders always count). BUILT
  C:/dfbuild/dll-keep/r371 md5 394b979a (= r366 + this), NOT swapped (4
  great dangers on the map; Q35). Expected after the swap: within a game day
  an `add_manager_order` line for copper bolts (about 14 jobs, ~350 bolts),
  `ai report` ammo_combat rising, then quiver bolts > 0 in crossbow squads
  (probes/r347/r347beast.lua). Bolt throwers holding 218 of ~235 metal bolts
  is a separate question (Q31 area), not touched.
- **94. CONFIRMED run 374: the next alert (126-08-04..07) after the
  links-only fix had 6 bin Drop-off cancels in ~3900 gamelog lines (796 in
  one alert before it, 5784 in the 3 MB before run 373's baseline), the
  loop held 8 bins + 2 gear piles and restored them at the lift, 4
  "Pickup equipment" cancels in the slice. Sheltering haulers looped on bins outside the alert's shelter:
  "Store item in bin: Drop-off inaccessible" was the top cancel (run 372,
  system conflict: Population::civilian_alert's entrance drop vs the
  storerooms beside the entrance stair).** Sculpturebells 125, last 20000
  gamelog cancel lines: 4990 of them (25%); in the last 8 MB of gamelog they
  come in bursts of 434-4960 lines, each starting right after the block of
  "has become a Recruit" lines (battle stations, alert raised) and
  interleaved with "Forbidden area" cancels; a handful of dwarves made them
  (metalcrafter 1135, milker 730, thresher 594, blacksmith 486, doctor 482).
  Probes r372s/r372t: 50 of 55 bin piles lie mostly in Safety; the 5 bin
  piles out (3908, 4624, 4651, 5093 at x37-49 y55-69 z160-164 flank the
  entrance stair, 7181 in the pen at z168) are out because
  safety_drop_entrances takes r5 round each entrance down its stair column
  (kept: civilians died on entrance landings). Same symptom as old item 12
  (run 14, fixed then by regrowing the burrow). Fix (Lua, new loop
  dfai-alert-bins, deployed md5 4dddd64f, laptop match, live init line
  added): while an alert with burrows is up, every 100 ticks, free bins on
  stockpile tiles outside every alert burrow (not holding squad gear, not in
  a job/forbidden/built in) are forbidden and their unworked StoreItemInBin
  jobs dropped; ids in site data; freed when the alert is down (also after a
  load). Live: `dry` -> 10 bins on 8 piles (all the entrance-stair
  storerooms); `test` (one hold against Safety with no alert) -> 10 held, 3
  unworked store jobs dropped, 10 of 10 still forbidden ~190 ticks later,
  then 10 freed. Baseline gamelog byte 1749237950. Verify at the next alert:
  "Store item in bin: Drop-off inaccessible" per alert burst far under the
  434-4960 before, status "N bin(s) ... held during the alert", and all held
  bins freed after "danger gone". Watch: no soldier "Pickup equipment"
  forbidden cancels on those bins.
  Run 373 (PARTIAL): two alerts since (126-04-04..06, 04-09..16, 6-goblin
  raid, 2 dead). The loop held 8 bins and freed them at the lift, but 796
  bin Drop-off cancels came in one burst (gamelog lines 4099-5892 after the
  baseline), 730 of them by 3 civilians (Asmel peasant 383, two planters 210
  / 139); every canceller's report pos was inside Safety, several 1-5 tiles
  from the entrance armor pile 5093 (37-42,55,160). Leak (probe r373g): the
  gear-holding bins the loop exempts: 5 on pile 5093 (196 squad-assigned
  pieces) + 2 ammo bins on pen pile 7181, so they can't be forbidden. Fix
  (Lua, deployed md5 36d83f17, laptop match): their PILES get
  `stockpile_flag.use_links_only` for the alert (ids in site data `links`,
  only piles the script switched are switched back) and unworked store jobs
  on those bins are dropped. A/B (r373t, no alert, pile 5093, 30 samples x
  50 ticks each): new store jobs aimed at it 2 off / 0 on (small sample).
  `test`: 8 bins + 2 piles held, both still set 189 ticks later, all
  restored. Baseline gamelog byte 1749753599. Verify at the next alert:
  bin Drop-off cancels per alert far under 796, and no "Pickup equipment"
  cancels on pile 5093/7181 bins.

- **93. CONFIRMED run 371: after the fix the clearing squad (147, 8 of 8
  on the map holding weapons) stood on station in the cavern (members
  SeekStation at z108-110); the next cave killer, a voracious cave crawler,
  killed 1 recruit (125-05-22) and was killed by squad 147's Zuntir the next
  day (6 dead in 25 days to the spider before). Cavern-clearing kill list held cave creatures for a squad that never
  came (run 370, system conflict).** Sculpturebells 124-08-12..09-15: one
  giant cave spider (Rhymewilts) killed 6 dwarves on the first cavern's
  floor, z108-111 (Cilob, Kivish, Kosoth, Rith, Onul, Oddom; 5 suffocated,
  1 bled). df-ai.log: 6 "[MILITARY] dangerous creature close to X: Giant
  Cave Spider ...: a squad goes" lines and NO "Ordering squad" line for it
  in 34 days, while Gorlak (all-squads path) got 10 orders on 09-25. Gamelog:
  the soldiers it met fought it with fists and teeth (Elite Marksdwarf
  "bites", macedwarf "punches/kicks"). By elimination: the victims' tiles
  and the spider's are in the fort group (433) and ~10 squads were kitted,
  so military_random_squad_attack_unit's silent "another squad already holds
  it" return fired: dfai-cavern-seal's "Clear the caverns" list (mining
  phase) gives every reachable cavern creature to ONE squad picked by
  ASSIGNED armor/weapons only, not by who holds a weapon now. Fix (Lua,
  dfai-cavern-seal md5 ffa68452, laptop match): the clearing squad must have
  3+ and half of its members on the map armored AND holding a weapon (in
  hand or strapped; a crossbow only with quiver bolts); none -> its list is
  cleared and df-ai's own threat pass takes the creature; status says "no
  squad holds its weapons now, left to df-ai". Live: picks squad 148 (9 of 9
  held, melee); the crossbow squads (0 quiver bolts, item 92) no longer
  qualify. Verify: at the next cave creature near dwarves, an "Ordering
  squad" line or a kitted squad on "Clear the caverns". C++ follow-up for
  the next batch: military_random_squad_attack_unit should log (once per
  target) when it defers to another squad's list, and not defer to a squad
  that is not kitted.
- **91. CONFIRMED run 370: "Needs magnetite" cancels 28 per last 2000
  gamelog lines before, 0 in the 3839 lines since the deploy byte. Smelt orders posted jobs for ore nobody can reach (run 369, system
  not doing its job).** The owner's Daily "smelt magnetite" (#58) stayed
  active on DF's own gate (AtLeast 5 magnetite boulders), which counts all 7
  on the map: 4 in walk group 3 (z150, Soakedheart's level) and 3 in group
  120 (z153, the pit landing pocket), 0 in the fort's group 1. Gamelog: ~1460
  "Smelt magnetite ore: Needs magnetite" cancels in the last 6 MB, 28 in the
  last 2000 lines. Fix (Lua, dfai-standing-orders md5 ba543dfd, laptop
  match): every SmeltOre entry is held (AtLeast HOLD_VAL marker) while its
  ore free in reach + in jobs < the entry's own boulder gate, released at
  reach >= gate; `ores` dry run, status line "ore: ...". Live: 15 of 16 held
  (only tetrahedrite, 82 in reach, stays free; DF's copper <= 10 gate idles
  it at 18 copper bars), #58 active false. Verify: "Needs magnetite"
  cancels after gamelog byte 1748240077 near 0; a released line once ore
  comes into reach.

- (run 348 tidy: two Waiting entries confirmed long ago moved here unchanged:
  dye-cloth amber fix SWAPPED run 29, raw-glass hold SWAPPED run 24.)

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
- (run 346 tidy, closed stubs moved from Open: 5 loops on map load (camera-lock fine, cavern-ore opt-in), 7 old df-ai features (every module has a verdict, run 288), 16 stair mark (in Waiting) + pit text (fine since run 230))

5. **Loops started on map load but not running:** dfai-cavern-ore and
   dfai-camera-lock (Desk audit: "2 to look at"). Probe: Desk Systems audit
   summary or each script's status. Fixed: running, or removed from
   onMapLoad if retired.
   Run 14: camera-lock status fine ("unlocked; yearly: autumn trees ...
   (done this year)"); cavern-ore reports "off" (opt-in). Close next run
   if the Desk audit no longer flags them.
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


## Done

- (run 361 tidy: Open 51 parked by the owner's Q23 answer "leave it for
  now" (run 233); moved here unchanged. Reopen only if the owner asks.)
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

- **Waiting entries already marked VERIFIED / "move to Done" (run 352 tidy):** 10 entries, verbatim:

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


- **Closed/done stubs moved out of Open (run 343 tidy):** items 66, 64, 45, 19, 99, 0b, 6, 12, verbatim:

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

  99. (DONE run 82: Overseer console section moved to references/overseer-console.md, SKILL.md 102.3k -> ~77k; the stale "40%" military line now names full_militia) **Skill SKILL.md is over its 100,000-character limit (run 22: 101.8k)**,
     so no skill_manage patch on it works; lessons go to references/ until
     someone moves sections (e.g. Overseer console, Event focus) out into
     reference files. Low, but it blocks fixing stale lines (the "40%"
     military rule, see silent-failures.md).

  0b. (moved to Waiting to verify: dig stall, run 4)

  6. (merged into item 00, system conflicts)

  12. (run 18: cause found, see Waiting "Safety burrow never grew")
     **Civilian alert vs hauling (run 14).** During the 172-06-02..04
     civilian alert (Safety burrow), civilians cancelled "Store item in bin:
     Drop-off inaccessible" 2535 times (half of 5000 gamelog lines; gem
     cutter 710, a child 652, woodcutter 582, surgeon 389) plus "Forbidden
     area" store/harvest/build cancels. Stopped when the alert lifted. Low
     harm (log spam, wasted ticks); idea: during the alert, suspend
     StoreItemInBin/StoreItemInStockpile jobs whose destination lies outside
     the Safety burrow, release on lift.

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
