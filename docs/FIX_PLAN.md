# Fix plan (the hourly loop's backlog, see docs/RALPH.md)

Rank: system conflicts first, then systems not doing their job, then fort
harm with no system cause found yet (owner's rule: fort health is the
system-health indicator; see docs/RALPH.md step 3). One item per run. Each item: what's wrong (with a number), the
probe that shows it, and what "fixed" looks like.

## Back online (run 365, 2026-12-23 08:05)

- SSH answers again (outage ~12-22 01:33 .. 12-23 ~07:50; the
  supervisor quicksaved 07:49, restarted OBS 07:52). DF up, Sculpturebells
  122-50540, 176 citizens, no new crashlog (newest still 12-20 15:21),
  installed dll still r335 28c2bb5a, 0 own dwarf deaths in 122.
- Done this run: item 87 hold deployed (moved to Waiting).
- Run 366: the next swap is now C:/dfbuild/dll-keep/r366 md5 bbc2e22a
  (= r358 + item 89's irrigation hold), not r358.
- Still to do from the list below, one per run: deploy dfai-wellshaft
  (67, then `find tunnel`, `sump`, 83) and dfai-build (0f); the r358 swap
  waits (1 invader + 4 great dangers on the map, swap rule).
  Run 368: DONE, both deployed (wellshaft md5 f8e72a9a, build 545ad23e,
  laptop match, loops restarted). Live dry runs: `find tunnel` 3.52 s (the
  console call is synchronous; the loop runs it async) -> well 92,37 level
  158 over water at 122 (the cavern lake: the cavern filter still waits
  for Q32); `sump` -> cistern 63-65,13-15 z121-122, inlet 62,15,122 facing
  4/7 water (run 345 rule works; run 333's 7/7 pick is gone), but "no
  sealed column from the cistern up to a fort floor" (needs a tunnel),
  Echocankers 47 tiles off. `ensure grand_tavern` -> "1 grand tavern ...
  already built" (0f Lua half as designed on a dry grand tavern).
  Only the r366 swap (item 89) is left from this list.
- New from the r347beast probe (item 56/73 lead, not probed): of 17 squads,
  5 have members on the map but 0 ranged and 0 melee armed (143, 147, 153,
  161, 165 read "ranged 0, melee 0"), and crossbow squads 156/168 have 0
  bolts in quivers. Run probes/r349/r349arms.lua next.
- New top cancel (gamelog last 20000 cancel lines of a 6 MB tail): "Store
  item in bin: Drop-off inaccessible" 7719 (bone crafts 3612, smelt
  magnetite 1133, tan a hide 1093, fill pond 584). Run 372: probed, the civilian alert
  vs bin piles outside Safety; built as item 94 (Waiting).

## Review (run 364, after runs 361-363 made no progress)

- Blocker (unchanged since run 340): the game laptop has been off the
  network since 12-22 ~01:33, now ~29 h (ssh 192.168.1.19 times out, LAN
  scan finds only .24/.25/.29; ping "replies" come from .24 saying
  unreachable). Every Open item left needs it: 87/73/56 have probes ready,
  0f/67/83/88 are built or reviewed and only wait to deploy, 39/55 need
  live counts, 77/78 wait on owner Q30/Q31, item 8 needs
  dfai_supervisor.py (another session's uncommitted edits since 12-21).
- What went wrong in the approach: runs 359-363 each spent a full run
  re-checking the same ready kit, which is no progress by definition. The
  offline kit is complete and re-verified (r358 dll md5 f34d0051 + pdb,
  probes r338/r347/r349/r355); more review of it adds nothing.
- Approach change: RALPH.md "Host offline" now has a check-only mode: once
  this review is done and no code-only item with a proven cause is left,
  an offline run only tests SSH (and the scan), logs one runs.md line and
  ends; it does not count toward the streak and pings nothing. The first
  run that reaches the laptop runs the list below at once.
- Owner asked once (Q34, one ping): is the laptop off on purpose, and when
  will it be back?

## Review (run 340, after 3 blocked runs)

- Blocker: the game laptop has been off the network since ~01:33 (runs
  337-340: no SSH on the /24, no mDNS). Nothing in Open or Waiting can be
  probed or verified until it is switched on; only the owner can do that
  (asked once by ping).
- Approach change: RALPH.md "Host offline" now says what an offline run
  does instead of stopping (code-only items, building the next swap, docs,
  research) and that one ping per outage is enough.
- This file was 550 KB, too big to read whole each run: Done and past
  conflicts moved to docs/FIX_PLAN_DONE.md.
- First thing when the laptop is back: run probes/r355/r355back.sh (run 355, read-only, one call: DF process, crashlogs, dll md5, supervisor tail, site/date/citizens/thirst/invaders/great dangers, `enable` incl. autolabor, holiday, Planning complete count, "has no weapons" and [RIP] lines; usage in its header), then the crashlog / lost game time check,
  supervisor relaunched DF,  then item 87 probe (supervisor/logs/ralph/probes/r338/r338bone.lua, copied out of scratch; run 342 added the sapient/animal bone split),
  then deploy dfai-standing-orders.lua (run 356 bone hold, item 87) if the probe shows few carvable bones, then the swap window for item 88 (C:/dfbuild/dll-keep/r358 md5 f34d0051 = r350 f75d5db4 + run 358's mood stone ranking (item 88); r350 = r346 a3247c12 + run 350's public-tavern hysteresis (item 0f); r346 = r343 c5618fc6 (= r336 0b425be6 + item 10's vent log-once) + item 0f's dry-tavern count, built, not swapped; 82/85/86 are in and wait for events; stage it with the helper dlls per remote-host.md),
  then deploy dfai-wellshaft.lua (run 341 tunnel fallback, item 67) and dfai-build.lua (runs 346+351, item 0f) and run `dfai-wellshaft find tunnel`, then `dfai-wellshaft sump` (run 345 inlet rule, item 83).
  Any great beast on the map (now or later): run probes/r347/r347beast.lua (item 73, Q33).
  Any "[MILITARY] ... has no weapons" line in df-ai.log: run probes/r349/r349arms.lua, then `uniform-unstick --all` (report only) (item 56).
  Also (run 348 sweep): read the `enable` list; if DFHack autolabor is enabled, DFHack #6083 (autolabor crash on a make job whose workshop is gone) applies to us until a release carries #6084: add it to Open.

## Open

200. **"Give water / Apply cast: No water source" trickle after the 197-12 siege
  (run 555, fort harm, no deaths; follows 134).** Faintbridges gamelog
  lines 28.30M-28.39M (spring 198): 35 cancels (Give water 14, Apply cast 19,
  Clean patient 2), ~1 per 1000 lines, steady, not one burst; 0 thirst over
  40000, 0 deaths. Probe r555x/z: the fort's ONLY wells now are the 4
  stacked shaft wells 42,31,120-123 (7/7 at z113; each has one landing, the
  stair at 41,31, reachable from z158); the 3 surface wells were retired
  (Q47) and the tavern/hospital wells at 39,36 / 46,36,158 are dry shafts
  (bars, item 198), so every bucket job walks ~35-45 levels down. Water
  source zones: 10438 (36-42,33-39,158, INACTIVE, 0 wet tiles) and 13479
  (1x1 wall in the cavern lake, active, see 134). Hypothesis (unproven): a
  bucket job whose nearest well is busy or too far cancels; DF may not
  search that far. Next: during the next wounded spell sample GiveWater /
  ApplyCast jobs every 8 s (worker, bucket, well, holder), and test whether
  the hospitals get a nearer lasting water point (dfai-hospital-complex
  idles here: no fed water).
  Run 556: CAUSE FOUND. The only wet hospital (zone 18056, 35-39,27-35,123,
  9 beds, 5 tiles from the shaft wells) had 0 of 45 tiles in the Safety
  burrow (df-ai's alert adds the watered wells, not the hospital), so at the
  siege's alert steering saw it as outside the shelter and reopened all 5
  dry hospitals (gamelog "No free bed with a doctor beside lasting water"
  at line 355 of the last 90000, before the 35 cancels); the wounded went
  to dry beds and those stayed open for their patients until the last
  re-close (line 49677). Report spots (world.status.reports pos) were the
  carers' bucket/workshop spots, all reachable to the 4 wells. Well sampler
  (r556ws, 1200 ticks, 0 patients): only the top well 11745 in use (16/38).
  Fix (Lua, every fort): dfai-hospital-water joins a staffed hospital with
  a well on its own level within 16 tiles (box walkable, no open sky) to
  the shelter: set_shelter_keep box (df-ai adds it at each raise) + box-add
  during an alert. DEPLOYED md5 e3fa1edc (laptop match); `shelter` dry run:
  box 35,27-41,35 z123, 60 tiles missing now; status "1 wet hospital(s)
  kept in the alert shelter". Verify at the next alert: the hospital's
  tiles in Safety, no dry-hospital reopen line, no "No water source" burst.
  Run 560 (after the 199-02-27..03-04 siege, 78 invaders, 24 own dead): the
  shelter half WORKS: df-ai.log "5 gun post box(es) kept inside" at the
  raise, NO "dry hospitals take patients again" line in this siege (the
  last one is the 197-12 siege's), and all 3 wounded lie in wet hospital
  18056 (z123). But ~45 "Give water / Clean patient: No water source"
  cancels still came, AFTER the alert was lifted (gamelog: last siege death
  Adil t72685 > lift 03-04:0985 = t71785, then the cancels, by 30+
  different carers, then Spring Break), so no burrow is involved. Sampler
  r560s (100 ticks x 43, 3 patients): 0 cancels; each GiveWater carer took
  a bucket at z155-157 and walked ~32 levels down stair 41,31 (~1300 ticks),
  the top well's bucket takes ~1400 ticks for its 10 levels (bucket_z
  113..123). Hypothesis (unproven): with ~20 fresh wounded, 4 stacked wells
  at ~1400 ticks a draw are all busy and DF cancels the extra water jobs
  instead of queueing them. Next at a mass-wounded spell: the same sampler
  plus each well's bucket state at the tick of each cancel report; levers
  to test: a bucket pile beside the wet hospital (shorter trip), a 2nd well
  column there.

199. **Roof gun crews killed ON the farm-house roof (run 553, fort harm;
  system hole: the Q42 (b) shelter treats the roof as safe).** Faintbridges
  197-12-13..18 goblin siege (35 invaders vs 48 soldiers; muster then all
  attack as built): 18 own dead, 10 civilians; 4 gun crew (Sinewworks,
  Bellsthroats, Glazeorb, Learnedspear) struck down by goblin halberds at
  50-53,33-37,165 on the roof, inside Safety; 6 civilians outside Safety on
  the yard/hillside 46-79,14-38,164 up to ~1500 ticks after the raise (DF
  hauling pattern of runs 515/541). Map r553m: the house (50-59,29-37,164)
  stands against a slope, natural ramps at 60,28-37,164 make the east roof
  edge (x59) walkable from outside ground; by DF tile occupancy the guns at
  54,29 / 54,37 (Impassable) cut the roof in two, so the east strip and the
  gun room (door 58,33,165, gun 55,32) are reached ONLY from outside, and
  the west roof where the 4 died only by the house stair, i.e. through the
  unlocked ground door 59,33,164 (likely path, not proven). Built (Lua,
  every fort): dfai-farmhouse `parapet` walls exposed roof edge tiles unless
  that cuts the stair off a gun/door, and does nothing when some gun/door is
  already outside-only (here: "none: the Door at 58,33,165 is reached only
  from outside ground"). DEPLOYED md5 bcbd48c5 (laptop match), a no-op in
  this fort. Locking the house door in a raid is owner Q51.
  Run 554: Q51 answered (a). dfai-farmhouse door watch (every 20 ticks):
  locks the finished ground door while a live invader/marauder that can
  walk to its outside tiles (or flies) is within 20 tiles / 6 z, only when
  nobody stands in the doorway (same tick); unlocks after 300 ticks with
  none within 25, or at once for a citizen inside with thirst > 50000;
  only its own lock (site data dfai-farmhouse-door). DEPLOYED md5 bff39f87
  (laptop match). `door test` (real door_watch, pretend raider, one tick):
  "locked after pretend raider: true; locked after quiet: false", door
  10779 open after; the 19 pit prisoners (z149, group 67) don't count.
  Verify at the next raid: a `house door locked` line in the DF console /
  status, 0 crew struck down on the west roof, unlock after the raid.
  Run 560 (199-02-27 siege, 78 invaders): the door watch ACTED (8 raid
  locks, last 199-68924 for a beak dog 17 tiles off) and the roof guns
  fired 179 shots in the raid (turretwatch; most earlier sieges 0-2). 24 own
  dead (16 soldiers, 8 civilians): 0 crew struck down on the west roof, 1
  thresher SHOT there by a goblin crossbowman (52,32,165; a lock can't stop
  bolts), 6 planters/farmers/armorer/peasant struck down outside Safety at
  58-61,36-41,164 just SE of the house, the siege operator killed by a cave
  crawler at 61,33,164 by the ground door. Bug found: the door was open
  again (not by our unlock) while the status said "locked" for up to
  ~50000 ticks (the clear was never saved); fixed, md5 f2b1c83e (laptop match),
  status now "house door open; ... opened by someone else". Who opened it
  is unknown (no script of ours writes that door). Verify at the next
  raid: lock, then our own "no raider near" unlock line.

198. **Floor bars over a planned well's open shaft while its cistern is dry
  (owner, chat 2027-01-01).** Owner: "these holes in the tavern hospital
  thing should either be a well or have bars installed so its safe."
  Faintbridges: tavern well room (39,36,158) and the hospital's well
  (46,36,158) stood as open 3-level drops onto the dry cistern floor, because
  `try_furnish_well` waits for water before building the well. Fix (commit on
  test-build-wd4062, built, NOT swapped): `Plan::bar_well_hole` puts
  BarsFloor (one free metal bar) over the shaft while no water is under it;
  once water comes, `try_furnish_well` deconstructs the bars, then builds the
  well. Live stopgap already in: BarsFloor buildings 18176/18177 ordered by
  hand (copper). Verify after the next swap: df-ai.log `well: floor bars over
  the dry well's shaft` in a new fort's well rooms, and bars coming off
  (`taking the floor bars off`) then a Well built once the cistern fills.
  Run 555: SWAPPED stage-r552 (md5 abfa76f2, laptop match) 23:25-23:29
  after the 23:24 save check; loaded the swap's own autosave 1 (198-151920),
  no new crashlog, clock on, Planning complete 11. No bar line yet (this
  fort's two shafts already hold the hand-ordered bars: counted as done).

(197 CLOSED run 557, see FIX_PLAN_DONE.md: crafts trade from bins again;
totems never leave by trade (lowest value per weight), owner Q52.)

197. (closed run 557) **Skull sink: totems can't leave the fort (owner Q50, run 551/552; follows
  196).** Probe r552 (Faintbridges 197-334160, Harvest Fest): 1705 skulls (1485
  held in butcher's shops, 206 on piles), 581 hair (272 wool, being spun: 3
  SpinThread orders; plain hair dumped past 50 by dfai-declutter), and 1990
  TOTEMS already on the map, so df-ai's totem cap (one per citizen, run 467)
  is why skulls stay skulls. The totems never leave: all 1990 sit in 238
  Finished Goods bins, every one MIXED with clothing (gloves 3717, pants
  1508), and `willing_to_trade_item` refuses a bin holding any unwilling good
  ("not willing to move Finished Goods Bin ... contains sheep wool shoe"):
  0 of 1011 filled bins were tradeable, no craft traded since 186-07-28 (the
  last "Offering item: ... skull totem"), trades since offer food barrels.
  Fix (C++, built, NOT swapped; stage-r552 md5 abfa76f2, includes 198):
  `surplus_trade_good` (stocks_trade.cpp) makes non-metal wear past 2 per
  citizen and quivers/backpacks/flasks/toys past 1 per 2 citizens (min 20;
  never owned, worn or squad-assigned) trade goods, so such bins go whole.
  Lua replica on the live bins: tradeable bins 0 -> 118 (5715 crafts incl.
  428 totems, plus 2499 surplus wear); 95 bins stay blocked by quivers (free
  count under reserve), splints, chains, tools. Free non-metal: shoes 13193,
  gloves 9543, pants 3446, armor 2969, helms 382 (reserve 400). Verify after
  the swap at the next caravan: "[trade] Checked ... (N willing)" well above
  ~180-370, "Offering item: ... totem", totem count falling; then the totem
  cap lets skulls become totems again (held skulls falling). Pit/execution
  chamber refuse (3): the chute foot holds 69 items in the sealed pen (19
  live prisoners, no hauler may walk in), left as is.
  Run 555: SWAPPED in stage-r552 (23:29, see 198). Waits for the next
  caravan (none on the map at 198-153094).
  Run 556: two caravans in (Lor Rafum, Sodel Ngotan, 198-07-11): "Checked
  5338 possible trade items (1396 willing)" (was ~180-370), but "marked 0
  worth 0 for the depot, 242 worth 29388 already there": the depot already
  holds loose crafts/meat/barrels, so no bin (and no totem) is hauled; trade
  not done yet. Totems leave only once the depot runs short: watch whether
  they are ever picked (next lead: which goods the depot marker prefers).

(Run 546 triage, Faintbridges 196-08 (at work, 2 caravans), 48 onMapLoad
statuses read, none erroring: 193 opened and fixed (mist pond on ice).
Leads not probed: (gate lever: item 194, run 547). (dfai-fps reading:
item 195, run 548, done.)
fort-health "75 plot(s) waiting for potash, 3 free". The rest is known
noise: 192's churn until the swap, fallow, dye hold/trim ~1 a day, the
195-07 "Cannot find unit" siege burst, getbedroom = the 10:54 load.)

(Run 543 triage, Faintbridges 196-02 (at work, 185 citizens, 0 own dead
since 195-07-18), no item opened: 4th pit escape (Gozru, Mace Lord, marked
196-01-04, loose 01-11, murder ball + alert 01-12..13, dead; Q48); sweet
pod 21 PlantSeeds jobs for ~11 empty tiles, 29 free seeds (16 cancels,
noise); "Store owned item: Too injured" 80 = one wounded miner (DF's);
ash add/trim pairs are 1-job clamps (run 207's input_owed), low.)

(Run 541 triage, Faintbridges 195-08: LOSS, goblin siege 195-07-13..18,
76 invaders vs 49 soldiers home: 11 own dead in 07-13..18 (Morul of
wounds), 9 of them CIVILIANS (gun crew, farmers, a doctor), 7 struck
down around the farm house (box 50-59,29-37) in the first ~1050 ticks
after the raise, Morul there of wounds later -> Waiting 189; Edzul
(06-12) died in the 13-invader raid of 06-11 (not an escaped prisoner).)

(Run 534 triage, Faintbridges 194-01 (at work, quiet), no item opened:
the 6 great dangers are DEMON_12 hidden at z6 (underworld, no walk to
the fort). Top buckets are years wide (8000 df-ai.log lines = 191-07..
194-01): fallow ~290 a year (seed shortage, runs 448/499; plump spawn
188 free, 34 Plant seeds cancels per 30000 gamelog lines), guild tier-2
rejects of #15 ~weekly (184's z162 halls, by design), getbedroom/outpost/
dig_vein = the load days. 183: steel 3 free, orders 71-80 still 1/1.)

(Run 533, Faintbridges 193-11 (at work, quiet): 184 opened and fixed
(guildhalls dug off the platinum value level). 183 waits (1 free steel
bar). Noise: outpost/getbedroom/dig_vein/cloth-plot bursts are load days
or once a year; gamelog = sparring.)

(Run 532, Faintbridges 193-07 (at work, 2 caravans): 183 opened and fixed
(kit-gated steel gear orders posted 10 jobs each per passing day).
Noise: fallow lines ~10 per plot+season over 2 game years = seed
shortage (runs 448/499); outpost/getbedroom/dig_vein bursts are the three
load days 191-07-23 / 192-10-08 only.)

(Run 531, Faintbridges 193-03 (Spring Break): 182 confirmed once the
wildlife rule stopped closing the new level-123 hospital for a giant
mole 9 levels down with no way up (creatures must now walk or fly to
the zone).)

(Run 529, Faintbridges 192-10 (Harvest Fest): r528 swapped; 181's code
acts (Digging jobs 0 -> 72), waits for the holiday to end.)

(Run 528, Faintbridges 192-06 (at work): 181 opened and built (vein digs
with no way in held all ore and coal mining). 178 confirmed.)

(Run 527, Faintbridges 192-03 (at work): 175's diagnostic fired: an
escaped prisoner (DF cancels the pitting, see 175), now Q48. 178: 9 stone
freed tables (192 d26), 0 free again, 16 stone orders wait; the new stone
storeroom at level 156 is ready. 0 own deaths since Ducim (191-06-08).)

(Run 526 triage, Faintbridges 192-01 (at work), no item opened: 179
confirmed in the 191-11 human raid (0 own dead). "Hunt: No ammunition" 10
per 30000 gamelog lines = the fort's ONE hunter (Bembul, also a tavern
Performer, civilian): quiver holds 1 bolt, his PickupEquipment took a
1-bolt stack (r526u/i), and every hunt ends in "I must withdraw!". 642 of
845 free/binned bolt stacks are singles (fired bolts come back one by one)
of mixed quality 0-5, so DFHack `combine all --types=ammo --dry-run`
would merge only 223 -> 202 stacks: no lever there. Low (meat is not
short). 456 single bolts "on SiegeEngine" tiles are the engines' loaded
ammo. The range corridor 69,5..12 z159 holds 237 loose bolts in the fort
walk group; 19 of 26 ammo store jobs carry them to bunker 1's full 2-tile
ammo pile (z166, 23 jobs with no worker): recovery works, slowly.)

(Run 525 triage, Faintbridges 191-10 (Harvest Fest, labor probes void):
item 180 opened and fixed (turretwatch misclaims). 191-06 siege dead by
place (r525d): 7 soldiers in the melee NE of the farm house (58-61,
21-25,164), 2 civilians outside the shelter in the yard (Iden, Doctor,
52,25: 4 tiles N of the house; Alath, Bone Carver, 51,44, interrupted
harvesting at 59,33 at 171899, ~900 ticks after the alert), Ducim
inside (48,37,158). Winter fallow lines (232 since 191-07, 67 of 78
plots) are the season: only plump helmet and dimple cup grow
underground in winter. "not willing to move Finished Goods Bin" ~330
debug lines per caravan check = bins mixing crafts with clothing: noise,
trades still go (226 stacks for 146, 191-08-03).)

(Run 524 triage, Faintbridges 191-07: LOSS, goblin siege with trolls
191-06-03..09 (muster then all attack as built, alert up 06-03..06-09):
10 own dead (Ilral and Iden shot by goblin crossbows, Erib, Alåth, Inod,
Ustuth, Lòr, Atír, Ineth struck down, Ducim suffocated 06-08), ~8 foes
killed by dwarves; 175 citizens. Yard bunker guns manned 0 -> item 179.)

(Run 523 triage, Faintbridges 191-04 (Spring Break), item 178 opened (stone
quarry). Noise: guild tier-2 petitions rejected ~2 a month (guildhalls
#14-16 sit on z162 at value ~2770; only the value level z160 has the
platinum wall, its halls #0/#17 are tier 2), 0 Petition thoughts on 184
citizens; idea for later: dfai-build guildhalls on the value level first.
Dye trims ~12 a month again: fresh orders placed at a peak of dye out of a
busy barrel and cut the next pass as it falls (171's verdict, 0 Dye cloth
cancels). 68 "Cannot find unit for squad kill order" = one burst in the
189-11 siege.)

(Run 521 triage, Faintbridges 190-10 (Harvest Fest), no other item opened:
Ustuth (Planter) suffocated 190-09-25 of a beating by Adil (Surgeon) in a
tantrum (gamelog: spine nervous tissue torn; died later in a hospital bed);
Adil stress 36350 / long-term 77035, 4 tantrums since ~189 (DF psychology,
no system of ours; fort stress fine: 113 of 183 below 0, 8 above 25000).
SawDeadBody looked huge (3934 emotions on 175 citizens, 190-07..10) but
every one is emotion type -1, strength 0: desensitized, no stress.)

(Run 520 triage, Faintbridges 190-07 (quiet, at work, 2 caravans), no item
opened: getbedroom 58 and "outpost: searching" 184 are one burst each at
190-04-1x = the 03:43 fallback load; top cancels are known (Morul "Too
injured" 57, DF auto_loom yarn 45, Equipment mismatch 37). Temple rejects
(~37/yr) checked for harm: 0 Rejected/Ignored/Abandoned petition emotions
on 185 citizens (r520e), so the run-260 "revisit if it climbs" stays off.)

(Run 518 triage, Faintbridges 190-02 (quiet, at work): "Clean patient: No
water source" 54 in the last 30000 gamelog lines, all in winter 189-190
after the 11-15 siege's wounded (by 2000-line bucket 8/10/7/11/8/5/3/4,
1 since spring), 2 Give water; the three surface wells' column is
FrozenFloor1 at z114 in winter, the 4 stacked shaft wells at 42,31
z120-123 draw 7/7 at z113; 0 patients and 0 thirst deaths now. Same shape
as item 134's winter-157 burst (hypothesis b, carers queueing at the shaft
wells' single landing tiles): probe it at the next winter with wounded.
Slaughter "Animal inaccessible" 43 = stray kitten/boar no longer marked;
the 5 slaughter-marked animals now all stand in the fort group.)

(Run 515 triage, Faintbridges 189-06 (quiet after a human siege
189-05-22..25: 10 raiders, 1 own dead, Rith the carpenter shot at
73,32,165 outside the Safety burrow 534 ticks after the alert; at the
alert tick he stood on the map edge 95,6 on a Store item in bin haul, the
siege appeared at 95,16 and the alert came 49 ticks after it: DF's
hauling, no system of ours), no item opened. Religion temple petitions
rejected ~37 a game year (Moist Fellowship / Silvery Coven: a temple stands
but is not tied to them; Order of Rumors: no space). quickfort can only
make all-gods temples (zone.lua deity_data Religion=-1), worship works
there, and no unhappy thought comes from df-ai's reject: low; a
"temple:RELIGION" dfai-build kind would need a deity_type/deity_data write
after the zone (owner's call if wanted). Fallow lines: plot 13726 s0 logged
14 times in ~2.5 game years (real seed shortage, runs 448/499).)

(Run 513 triage, Faintbridges 188-11: item 172 opened (guilds with no
hall, see Waiting). The 19 "invaders" are uncaged goblins + a war cave
dragon in the pit pen (walk group 67, not the fort's 758); the 3rd great
danger is a hidden Blizzard Devil at z5. "Too injured" 72 = Morul (DF's).)

(Run 512 triage, Faintbridges 188-07-22 (quiet, at work), no item opened:
two caravans at once trade one after the other as built (Sodel Ngotun: 41
for 145 stacks, the broker stays, 68 more goods hauled, 68 -> 11 in 4
days); [REFUSE] 1-17 a day = summer rot, single items; cistern no-source
1-2 a month (no spot exists); getbedroom 56 = one burst at the 187-10 swap
load, dfai-housing 56 without a room vs 65 dorm beds: enough; gamelog
combat spam = 102 conflicts, all Encounter level (sparring).)

(Run 511 triage, Faintbridges 188-04 (Spring Break holiday, labor probes
void), no item opened: logs hold still quiet after 170 (1 trim in
188-01..04, an ash order 5 -> 4 a week after placement); dye trims go on
until 171's swap; fallow lines max 3 per plot+season (real seed shortage);
the 36 plump-helmet seed cancels were one burst; 26 "Weave yarn" cancels
are DF's auto_loom (=2) jobs (order_id -1) for whole yarn kept in chests,
our 3 cloth orders held (threads_free 0/0/0): DF's, as decided runs 151/439;
48 onMapLoad script statuses read, none erroring; supervisor log clean
since the 12-25 new-fort attempt.)

(Run 510 triage, Faintbridges 188-01 (quiet): item 171 opened (Dye cloth
fresh-order trims, built). Noise: "outpost: searching z-level N" 184 =
ONE burst at 187-10-20 (the swap's load: cavern_max_level starts at -1 and
walks every z once to 0, then returns at once); 405 "left fallow: no free
seeds" (runs 448/499: real seed shortage); plain stone trims ~3 a month
(stone used between passes); 43 "Too injured" = Morul (DF's).)

(Run 507 triage, Faintbridges 187-05 (quiet): item 169 opened and done
(handless miner held MINE, see FIX_PLAN_DONE). Rest noise: 87 "Pickup
equipment: Equipment mismatch" per 60000 gamelog lines (DF's re-pairing,
known), 34 "Weave yarn into cloth: Needs yarn thread" spread over many
weavers/haulers (low), guild/temple petition rejects ~1 a game day (0
rejection thoughts, run 177/255 notes), 9 "Hunt: No ammunition".)

(Run 506 triage, Faintbridges 187-55369 (spring), no item opened: the
187-02-04 "51 soldiers against 1 invaders" muster was a caged goblin mount
(Ber, voracious cave crawler, marked for pitting 187-01-07) that broke free
on the haul; every squad killed it at 187-37810, 0 own dead: rule working.
Tooth dump lines (30-46) are one burst per fight, not per-item churn.
Season 0 seed tiles vs free (sweet pod 126/20, quarry bush 99/19) are
fully planted (145/103 in_building): no over-assignment. "No water source"
Give water/Clean patient ~1 per 1000 gamelog lines in spring with 0
patients, surface wells still DRY (frozen column), shaft wells 7/7: low.
168/166 wait: no civilian alert since 186-11.)

(Run 501 triage, Faintbridges 186-01 (new year), no item opened: 61 (watch)
re-checked: 0 StoreSquadEquipmentItem jobs; 16 of 22 marksdwarves carry
bolts, the 6 without are all squad 174 members off the training order at the
month turn (uniform_mode 0, 2 on PickupEquipment): the re-fetch, not a lock.
Dye hold/release flips daily (1-4 dyes out of a busy barrel vs 12600 powder on
the map, which counts flour/sugar), 0 Dye cloth cancels: the hold working.
60 "Plant seeds: Needs dimple cup spawn" in winter 185 (two bursts), no plot
holds dimple cup now, 44 free spawn: low. "not updating stocks" 87 per 8000
df-ai.log lines = the background count overrunning the 600-tick update about
1 pass in 3 (that update is skipped while the count runs on): low. Tidied: confirmed 162/138/157 notes
removed (in FIX_PLAN_DONE.md).)

(Run 500 triage, noise: 3 of 4 thirsty citizens (30-33k) stood on roof-gun
FireBoltThrower jobs. By DF design (wiki Thirst): busy dwarves drink only at
35000; the sampler saw 4 of 4 leave the gun for DrinkItem at 35000-35500. No
harm beyond a "Thirsty" thought per cycle for the peacetime gun crew (owner
Q42 keeps the guns manned). Harvest Fest 185 began at 185-~302k with 0
patients and 0 slab/coffin jobs open, so the holiday crew items stay
unverified. 163, 161, 159 moved to Done.)

(Run 499 triage, no item opened (Faintbridges 185-188989, quiet): 1002
"left fallow: no free seeds" lines in ~2 game years for 75 plots = real
underground seed shortage with food plenty (plump helmet 10558 plants / 36
seeds, meals 5918, drink 7822; brewing rightly held, seedwatch on), not
churn. Pig-tail thread: ProcessPlants order #7894 works ~5 a month (the
monthly queue_use size), 3964 free pig tails; cloth 2827, so no harm. Broker
waits: 38 of 73 waits in the 184-07 trade were on a Fire bolt thrower job
(the only trade of 23 this fort with any), trade done 184-08-08: noise.
"16 stone orders waiting" = held but stocked (0 plain stone in reach, no
order short, so no quarry): fine. `ai report` clothes_* read 0 free with
500+ loose clothes per slot (likely owned items, not checked); tailor owns
clothing (dfhack_handoff), only trade reads it: low harm.)

(165 moved to Waiting to verify, run 493: favourite-weapon trade built, swap
waits for the ~00:21 window.)

(164 moved to Waiting to verify, run 492: outposts persisted, sealed
re-checked, dry run `audit`.)

164. (see Waiting to verify) **dfai-cavern-seal sees none of this fort's cavern breaches (run 483,
  system silently not doing its job).** `outposts()` reads only the last 8 MB
  of df-ai.log (460 MB, every fort) for `outpost: wall/target` lines; this
  fort's 30 outposts were logged in 143-145, ~18 MB back, so ops is empty:
  the first-cavern cycle sits at phase "mining" with no breach (status shows
  no note) and the water gate can never act. Fix: keep each breach's wall +
  target in site data when first seen (and read the log from the last
  `Planning complete` on a miss, bounded), then re-check the first-cavern
  step. Lua; no swap needed.
  RUN 490 probe (r490f/r490k, read-only): s.done holds 27 keys all
  'sealed' (z64-93, first_cavern 1,77,93 phase 'mining'), but only 2 tiles
  are constructed walls; 25 are smooth floors/stairs in the FORT walk group
  (1) with cavern tiles of the same group beside them; 0 dangers in the
  fort group now. Likely second bug (not proven): the main loop marks a breach 'sealed' when
  shape == WALL, which a NATURAL rock wall passes (df-ai logs the outpost
  before digging it), and never re-checks. Before restoring ops: (1) require
  tiletype material CONSTRUCTION for 'sealed' and re-check done keys (one
  per pass); (2) water_gate would act on all 27 at once (no_water() is true
  here): cap it to one new water gate at a time; (3) then persist ops in
  site data. Big live change (walls 25 corridors): dry-run first.

(160 moved to Waiting to verify, run 483: owner Q43 "b", the cavern wood gate.)

(158 CONFIRMED run 505: 97 shots in the 186-11 ambush, see FIX_PLAN_DONE.md;
follow-up 168 in Waiting to verify.)

(157 moved to Waiting to verify, run 474: the done phase now rebuilds the
house's walls, door and roof.)

(Run 463 triage, noise: the top gamelog cancel, 204 "Store owned item: Too
injured" per 60000 lines, is ONE butcher (unit 14173) with the motor nerves
of both hands severed (0 of 2 GRASP parts usable, 10 owned items carried).
DF's own retry loop; no system of ours involved. 96 "Equipment mismatch":
`dfai-ammo-unlock mismatch` 1 after our edits, 26 with none = DF's.)

(Run 459 triage, noise: 32 "Weave yarn into cloth: Needs 1 unused collected
yarn thread" cancels per 20000 gamelog lines (172-09..173-01). The standing
yarn-cloth order's THREAD AtLeast 5 full-size yarn condition counts thread
kept in placed chests (Box BUILDING_HOLDER, TEMP: 4 of 4 full yarns), which
jobs can't use. No code change at this rate.)

(142 CLOSED run 443 as a false alarm: the lines came from an older world's
fort earlier in df-ai.log; see FIX_PLAN_DONE.md.)

(139 moved to Waiting to verify, run 435: owner Q41 answered, C++ built in
dll-keep/r435, waits for the swap.)

139. (see Waiting to verify) **Workshops have nearly stopped since the army trains all year (run 434,
  system conflict: owner Q40's train_all_year + army_cap 60 vs every
  workshop's labor; needs the owner, Q41).** Faintbridges 162-203k..206k,
  119 citizens = 60 soldiers + 51 adult civilians + 8 children. Six job
  snapshots 10 s apart (probes/r434/r434q): 49-50 workshops/furnaces hold a
  job, 4-6 worked (3-4 of them butchers); every civilian busy (0 idle, 8-21
  hauling); 45 of 60 soldiers hold no job (training, r434s). Unworked first
  jobs (r434p) are up to ~167k job ids old: brewing x5, milling x4, coffins
  x9, process plants, loom x4 (incl. cloth for the moody Dyer who "needs
  silk"), lye. Gamelog half-years (r434r, "has been completed"): 214 in
  spring 160, 152 in autumn 160 (swap at 160-10), then 57, 38, 38; brew,
  mill, weave, lye, coffin completions ~70 -> 0-1. Before run 431 soldiers
  worked 9 of 12 months. Drinks 3862 (enough for about a year). Levers
  (owner's call): army share of adults, `min_count` below squad size so
  part of each squad works (population_military.cpp schedule_training sets
  it to `members`), or training months back to a rotation. Done = brew/mill
  completions back near the 160 level.

(Run 448 triage, noise: 49-61 of 63 underground farm plots lie fallow each
season and df-ai.log logs ~300 "left fallow ... no free seeds" lines a year
(max 7 per plot in 168). Real seed shortage, not a bug: autumn underground
seeds in reach are plump 74 (81 tiles sown), cave wheat 60, pig tail 47,
quarry bush 64; seed bags sit in transient StoreItemInBag jobs (new job ids
every ~40 s, worked; seeds_held covers them on the keep side). Food is
plentiful (`ai report`: meal 3249 / 390, drink 7090 / 655, food_ingredients
3617), 0 hunger deaths, 13 Plant seeds cancels per 20000 gamelog lines.)

134. (see Waiting to verify, run 437: cause narrowed, C++ built in dll-keep/r437) **"Give water / Clean patient: No water source" burst at the end of
  winter 157, a few weeks after the siege (run 427, not probed live; cause
  unknown).** Faintbridges: 28 such cancels in ~60 gamelog lines just
  before "Spring has arrived!" (158), 5 more in early spring, 0 since Spring
  Break; 0 thirst deaths, 0 wounded down at 158-150349. Not during the
  civilian alert (lifted 157-12-03), so item 125 (shelter wells) stands.
  Live wells (r427i.lua): all 7 draw 7/7 water at z113 (cavern 14); the three
  at 85-90,2-4,164 hang over a column whose water tile reads light=true,
  subterranean=false, temp 10009 in spring (water freezes at 10000;
  hospital-water says "water freezes here"); the four at 42,31,120-123 sit
  stacked in one column (subterranean, temp 10015). Hospital-water: "5
  hospitals, 0 beside lasting water", every hospital zone "served by none".
  Hypotheses (unproven): (a) the lit column under the surface wells freezes
  in winter, leaving the stacked shaft wells, of which maybe only the
  lowest works; (b) carers can't reach a working well from the hospitals.
  Next: in late winter 158 run probes/r427/r427i.lua (tiletype Ice?, temp
  per well water tile) and count the cancels per 2000 gamelog lines; also
  test whether a well directly above another well is usable (gamelog "well
  dry"?) before touching dfai-wellshaft or hospital-water.
  Run 428 (159-5609, early spring): (a) half CONFIRMED: the three surface
  wells' water tile at z114 is now FrozenFloor1 (flow 0, temp 9993), and
  hospital-water reads them DRY; the four stacked shaft wells draw 7/7 at
  z113 (temp 10015). The wiki (Well, v53.17) says stacked wells all work and
  that only stairs/hatches/bars in the column block one, so the shaft is
  fine. But freezing alone is NOT the burst: winter 158 with the same frozen
  wells logged only 2 Give water cancels (gamelog lines 38930-38932 of the
  last 40000), against 28 at the end of winter 157 right after the siege's
  wounded. Each shaft well has ONE walkable tile beside it (walk group
  1375x1), so four carers at a time serve the whole fort in winter. Next:
  at the next mass-wounded event in winter, sample Give water jobs (worker,
  bucket, target well) every 8 s; if carers queue at the shaft, the fix is
  a second unfrozen well site (dfai-wellshaft) or a wider landing per well.

124. **Goblin siege 147-01-12..22 at Faintbridges killed 19 dwarves (run 415,
  not probed)**
  Run 491: TWO more sieges since run 490: 183-05-22..25 (25 own dwarves
  dead; stand down 05-26) and 183-06-05..07 (81 invaders, battle stations
  06-05:0835, every squad attacks 06-06:0399, alert lifted 06-14:0535;
  20 dead, goblins with halberds/pikes/great axes and blind cave ogres).
  185 -> 171 citizens after migrants. Not probed (owner accepts war losses;
  no ping, today's 3 used). Roof guns: 2 shots in the 183-06 raid sample.: 18 struck down or shot by goblins (Blowingfly army plus 3
  ambushes) for 8 goblins and 1 manera dead; of our dead 4 were Wrestlers and
  6 Recruits (unarmed or untrained soldiers). df-ai raised the alert at
  01-12:1010 and gave murder-ball kill orders from 01-13:0150. 7 goblins are
  caged now. Live at 147-319729 (Harvest Fest, off duty): 98 soldiers, 60
  carrying a weapon, 60 free weapons of 160. Next, outside a holiday: per
  squad, members with no weapon vs free weapons that fit (military-equipment.md
  bare-army counts); probes/r349/r349arms.lua is the ready probe.
  Run 416 (148-242684, at work): the probe found 0 unarmed: 16 soldiers on
  the map in 4 squads, all armed; the 147 siege's army is gone. A second
  siege, 77 invaders (148-05-09, every squad mustered then murder ball),
  killed 97 dwarves that month (76 struck down + 14 bled by goblins);
  23 citizens left. Too late to read the 147 kit; keep for the next siege:
  run probes/r416/r416arms.lua at the "battle stations" line.
  Run 427: a THIRD siege, 157-11-26 (40 invaders vs 105 soldiers; muster
  then "every squad attacks" after 600 ticks at 11-27:0285): 53 own dwarves
  dead 157-11-26..12-03 (35 struck down, 15 bled, 3 suffocated; 45 in
  11-26..29), 24 goblins + 2 trolls killed; 177 -> 151 citizens after
  migrants. The arms probe at 158-162498 (r416arms.lua): 122 soldiers in
  18 squads, every member on the map armed, 0 wanting a weapon, ~200 free
  weapons in reach, so arms are not the gap now. The civilian alert was
  lifted at 12-03:0220 for a strange mood while battle stations still
  held (1 more death 118 ticks later); low harm, designed tradeoff
  (great_danger false by then). Next lead (not probed): armor worn per
  soldier and soldier skill vs the goblins' masters; still read the kit at
  the next "battle stations" line.
  Run 429: a FOURTH siege, 159-02-03 (53 invaders under a demon, "seeking
  a parley", ignored per Q37): muster, then "every squad attacks" at
  02-04:0299 as built; 62 own dwarves dead 159-37184..47785 (all but 4
  outside on the surface z164-165 at x57-82 y0-34; 56 struck down, 5 bled,
  1 suffocated; plus a Recruit who fell 50 levels down the surface well
  88,3 mid-fight, COLLISION at z114), 79 invaders dead this year; 159 -> 123
  citizens. Probes r429k/a/c/t/x: killers were masters: six goblin Mace
  Lords (mace skill 13-14) killed 22, lashers (whip 10) 13, hammermen
  (7-8) 12. Our dead: top combat skill novice (<3) for ~33 of 62. Live
  army 90-99 soldiers: 66 novice, 18 competent, 6 expert; 77 armed; 62 wear
  metal body armour (copper/iron/bronze, 7 steel in the fort), 56 a full
  metal body+helm+legs set; 16 in-uniform soldiers have an assigned metal
  breastplate lying in a stockpile in reach (1 of 15 picked up in ~12000
  ticks: slow DF pickup, not stuck). Training works but little: each squad
  trains 3 of 12 months (4 rotation groups, no churn: 118 rotation lines
  this fort, all at squad-set changes); in a training month ~49 combat
  exp per soldier per 2800 ticks (about one level a month at novice), 0
  in off months; 10-12 of ~19 training soldiers stood in the barracks with
  no activity in 5 samples (wiki: demonstrations wait for all students).
  So the gap is skill, not arms or tactics: novices vs master goblins.
  More training time is the owner's call (Q40); no code change.
  Run 440: a SEVENTH siege, 165-02-04 (vile force, 43 invaders + 3
  ambushes; muster then every squad attacks at 02-05:0090 as built): 14 own
  dwarves dead 02-04..12 (12 struck down, 2 suffocated) for ~13 goblins;
  alert lifted 02-09, stand down 02-10; 175 citizens after migrants. The
  5 roof guns got 0 shots (item 78, Q42).
  Run 443: an EIGHTH siege, 166-06-01 (80 invaders, 51 soldiers on the
  map; alert + battle stations 06-01:0560, stand down 06-09:0710): 31 own
  dwarves dead in 166-06 (38 in 166 so far) for 24 goblins; 182 -> 145
  citizens. Before battle stations (06-01:0480..1080) 4 marauders got
  all-squad kill orders and were cancelled ~200 ticks later as "out past
  the fort" (65 cancels, each target once: a one-off flip, not a loop).
  Not probed further (arms/skill reads as in run 429 still the lead).
  Run 447: a NINTH siege, 168-02-10 (32 invaders + war cave dragons/beak
  dogs vs 50 soldiers; alert + battle stations 02-10:0420, every squad
  attacks 02-10:1085, alert lifted 02-16:0470, stand down 02-16:0720): 23
  own dwarves dead 02-11..02-17 (20 struck down, 3 suffocated after), ~35
  goblins/trolls/mounts killed; ~40 tame animals killed in the outdoor
  main pasture 10245 (49-74,46-95,166); 183 -> 160 citizens. Not probed.
  Run 445: a raid 167-02-03 (battle stations 02-03:0610, every squad
  attacks 02-04:0075, stand down 02-05:0710): 1 own death, Deler
  "Flagshocked" (Doctor) bled to death 02-05:1090, slain by a war cave
  dragon; 12+ war cave dragons dead (dump lines 167-04-18). A 1-invader
  alarm 02-28..03-02 the same way. The 20-odd goblins at 86-90,32-35,149
  are the old sealed pocket (`ai threats`: not reachable, held by 0).
  Run 454: a TENTH siege, 170-10-10 (58-59 invaders vs 55 soldiers;
  alert + battle stations 10-10:0610, muster then all attack, alert lifted
  10-21:0660, stand down 10-21:0910): 11 own dwarves dead 10-11..10-21,
  ALL soldiers (master spear/crossbow/hammer), ALL outside at 53-74,42-73,
  164-168 (r454s); 24 foes killed by dwarves (19 goblins, 2 trolls);
  185 -> 174 citizens. Best ratio of the ten. Prisoners from it reach the
  pit, slowly (~80 days: DF posts the strip DumpItem jobs late; df-ai's
  14-day give-up then waits again while an item is in_job - correct; the
  waiting/marked log lines flip daily as DF strips one item at a time,
  noise). Open lead: after the 10-27 give-up NO "marked for pitting" line
  until 171-01-06, so the cages sat away from the pitcage room ~70 days
  ("not in place" logs nothing); next time, log or probe cage positions
  vs the pit room before calling the queue slow. Not probed further.
  Run 455 (171-166389): lead closed, the queue is EMPTY (0 caged
  non-citizens on the map; the last "marked for pitting" 171-02-02), so
  the 10-27..01-06 gap was a slow haul, not a stuck cage. Since the siege:
  0 own deaths to 171-05, 184 citizens.
  Run 460: an ELEVENTH siege, 173-03-15 (48 invaders vs 54 soldiers;
  muster, every squad attacks 03-15:1125, alert lifted / stand down
  03-23:1060): 18 own dwarves dead 03-16..03-24 (13 struck down on
  03-16/17, 1 bled by an arrow, 4 suffocated of wounds), 13 goblins killed
  by dwarves; 25 invaders on the map after (prisoners being stripped for
  the pit). Plus Mestthos Pointcrafted killed by a crundle inside the fort
  173-05-16 (squad ordered, nearest member 115 tiles off). 185 -> 176
  citizens. Not probed (owner accepts war losses; army watch announces).
  Run 462: Udil Tongsrain suffocated, slain by the cave dragon Azstrog
  Ulcerdoomed, 174-01-22 (not probed; 183 citizens at 174-72574).
  Run 464: a TWELFTH siege, 174-08-19 (vile force under Cubor
  Councilfallen, 55 invaders incl. blind cave ogres vs 56 soldiers; muster,
  every squad attacks 08-20:0430, alert lifted 08-25:1170, stand down
  08-26): 6 own dwarves dead 08-20..08-25 (Oddom, Udib, Deler, Mistem
  struck down/shot, Lorbam and Unib suffocated of wounds), all outside at
  26-68,18-29,164; ~5 goblins + 2 ogres killed; 34 caged after. Roof guns 0
  shots (item 150). 177 citizens.
  Run 469: a THIRTEENTH siege, 176-05-13..20 (goblins + a troll; alert and
  battle stations 05-13:0975, lifted 05-20:0825): 5 own dwarves dead
  05-15..19 (Sarvesh, Zasit, Fikod struck down/shot, Domas and Medtob
  suffocated of wounds); ~10 goblins killed. Roof guns 1 shot, bunker 67
  (item 150). Afterwards 282 dump-marked corpses outside, 45 civilians on
  DumpItem and 0 of 36 workshop first jobs worked a month later (the 148
  refuse order doing its job; 282 -> 243 in ~6 game days). 171 citizens.
  Run 474: a FOURTEENTH siege, 178-02-23..03-01 (goblins with troll and
  blind cave ogre siege engineers, cave dragons; murder ball 02-24, alert
  lifted 03-01:0810): 9 own dwarves dead (Moldath, Ducim Gloveacts, Olin,
  Zulban, Alath, Iton, Edzul shot/struck down 02-23..24; Zasit Judgeorb and
  Lokum suffocated of wounds), 19 goblins + 1 ogre killed; 185 -> 176
  citizens. Roof guns 0 shots again (item 158). 9 invaders caged, 18 in the
  pit pen group.
  Run 480: a FIFTEENTH siege, 179-12-13..20 (39 invaders: goblins,
  jabberers, a troll, a blind cave ogre; alert + battle stations 12-13:0810,
  every squad attacks 12-14:0275, alert lifted 12-20:1170): 7 own dwarves
  dead (Bembul, Lor Standardshot, Ushat, Adil shot, Mosus by the ogre, Logem;
  Lokum suffocated of wounds 12-22), ~15 foes killed. Then a human raid
  180-01-21 (alert 01-21:0870, attack 01-22:0280): Lor Arrowbulwark struck
  down 01-24, Feb Anvilbreached killed by a crundle 01-26. 185 -> 176
  citizens. Roof guns 0 shots in both (item 158, cause found run 480).
  Run 508: siege 187-05-26..06-01 (28-40 goblins vs 50 soldiers; alert +
  battle stations 05-26:0720, every squad attacks 05-27:0285, lifted
  06-01:0370): 4 own dead. Udil (Planter) struck down outside 315 ticks
  after the alert while gathering plants at 83,16,164; Amost (marksdwarf)
  went berserk, DF took him off duty and he died outside as a civilian;
  Ingish (Spearmaster) outside 90,47,168; As "Shadowquake" fought as an
  "Elite Wrestler" (no weapon in hand), badly injured, suffocated of
  wounds 06-03 in a meeting hall (r508d/r508a). Every killer dead; 0
  patients now. Roof guns 0 shots (few foes in front; 13333 manned, 168).
  Arms now 60 of 60 squad_armed, 59 of 60 holding a weapon (r508arms).
  New: dfai-turretwatch's raid sample also counts soldiers on the map,
  holding a weapon (Weapon/Strapped), within 2 tiles of a foe, and bare in
  melee (up to 8 unit ids + squad), printed on the raid line (md5
  0a26e11d, laptop match; `test` read 60/59/0/0 in peace). Next siege: read
  the raid line's "bare in melee" first; if > 0, those soldiers' uniform
  specs and assigned weapons (r416arms.lua) are the lead.

(123 moved to Waiting to verify, run 415: the owner's Daily brew-from-fruit
order now holds while no fruit is in reach; full notes below.)

123. (DEPLOYED run 415, see Waiting to verify.) **"Brew drink from fruit: Needs unrotten fermentable leaf or fruit" is
  the top live cancel (run 414, not probed): 310 of the last 3000 gamelog
  lines, spread across the slice (Faintbridges 146-147).** Next: list the
  open BrewDrink orders (fruit vs plant, one-time vs Daily, amount_left), who
  placed them (df-ai.log has 8 "Brew drink from fruit" add_manager_order
  lines + 5 merges), and count free unrotten fermentable fruit/leaves in the
  fort group (DF's reagent); then hold or trim like 121/86 if it is ours.
  Run 415: the poster is the OWNER'S Daily "drink (fruit)" entry (#32, amount
  10, gate drink < 100 only): in the last 20000 gamelog lines the 417 fruit
  cancels came in bursts (lines 5786-17185), each followed by "Brew drink
  from fruit (10) has been completed" (4 times); df-ai's own one-time fruit
  orders are amount 1 and complete as "(1)". Live now: 19-20 free fermentable
  growths in reach, order #32 inactive (drink 609). Fix (Lua, generic):
  dfai-standing-orders.lua brewables_free(kind) counts free, unrotten
  DRINK_MAT plants / growths in the fort walk group; every brew entry gets the
  hold marker at <= 2 and loses it at >= 10. DEPLOYED md5 1547bf60 (laptop
  match); status line "brew: ... plants 312, fruit/leaves 19 in reach".
  Done = fruit cancels near 0 in the next dry spell (drink < 100) while fruit
  brewing still completes when fruit is about.

(122 moved to Waiting to verify, run 414: cause found, C++ fix built in
dll-keep/r414, waits for the swap.)

(116 moved to Waiting to verify, run 407: cause found, Lua guard deployed;
the remains already below wait for owner Q39.)

(92 moved to Waiting to verify, run 371: built, waits for the swap.)

(106 moved to Waiting to verify, run 398: cause found, C++ fix built in
dll-keep/r398, waits for the swap.)

(103 CONFIRMED run 408, see FIX_PLAN_DONE.md.)

87. (DEPLOYED run 365, see Waiting to verify.) **"Make bone crafts: Needs unrotten bone body part" is the top live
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
  Run 342 (offline): second hypothesis from the wiki (RESEARCH.md): the
  gate also counts SAPIENT bones (goblins from sieges and the pit), which
  dwarves refuse to craft. Probe (now supervisor/logs/ralph/probes/r338/)
  prints usable_sapient / usable_animal and the top races; compiles under
  Lua 5.3. If usable_animal < 10 while the gate passes, the hold counts
  only non-sapient (no CAN_LEARN/CAN_SPEAK caste), reachable, unforbidden,
  undumped, not-in-job bones.
  Run 356 (offline): the game's own raws back hypothesis 2: the dwarf
  civ has ETHIC:MAKE_TROPHY_SAPIENT:SHUN (MAKE_TROPHY_SAME_RACE:APPALLING),
  and DF counts sapient bones in the gate. Hold BUILT in
  dfai-standing-orders.lua (NOT deployed): bones_free() counts free,
  unrotten, butchered, unforbidden, undumped, not-in-job bones in the fort
  walk group whose race the civ's ethics allow (same MISGUIDED..UNTHINKABLE
  test as trade_manager.cpp; own race uses SAME_RACE); every kept entry with
  material category bone gets the stone hold marker at <= 10 and loses it at
  >= 15; `dfai-standing-orders bones` = dry run, `status` prints a bone line.
  Offline lupa mock probes/r356 (whole script loaded, step() run per day):
  40 goblin + 3 cow -> held (40 refused), 12 cow stays held, 16 released,
  forbidden / other walk group / rotten / dumped / dwarf bones don't count;
  with a civ that finds sapient trophies ACCEPTABLE the goblin bones count.
  Run 357 (offline pre-deploy review): `cr.caste[caste]` raised on a caste
  out of range (DFHack vectors raise, they don't return nil), and the
  throw sat inside step()'s one pcall, so one odd bone would have stopped
  the daily upkeep of all 72 orders. Fixed: bound-checked caste (falls back
  to caste 0) and bones_free in its own pcall (status: "bone count failed
  (...)"). Mock probes/r357 (strict caste vectors): caste -1/7 counted,
  a throwing bone count leaves the order and the step's other work alone;
  r356 cases unchanged. Still NOT deployed.
  When back: run r338bone.lua first, then deploy dfai-standing-orders and
  run `dfai-standing-orders bones`; done = the bone-crafts cancel count in
  the next 20000 gamelog lines near 0 while bone crafts still get made when
  animal bones are about.

83. **Safe water for a beast-lake fort: sealed sump beside the lake (owner
  Q30 answer, run 332; design done, build waits for Q32).**
  RUN 388: OWNER ANSWERED Q32: "A and B, pump stack to secure cistern and
  hospital above cistern". Build order: A1 sump finder fixed (this run),
  A2 builder stage 1 = dig cistern + shaft + escape stair + tunnel (all in
  sealed rock, nothing opens onto the lake), A3 carve the fortification
  inlet last (no beast within 30), A4 wells over the cistern, old low wells
  down; B1 pump stack from the sump (screw pumps, windmill power through a
  vertical axle) up to a new sealed cistern on the main fort levels, B2 a
  hospital zone right above that cistern with its own well. Run 388 survey
  (r388l/r388t): the lake is big (z122: 454 wet tiles, sum 1709; z121: 210,
  sum 1470) but its top level is shallow (only hollows 7/7), the old
  default point 65,17,122 is 2/7, so the finder found NO site. Fixed
  (deployed md5 46718b22): the inlet may face 1-6/7 water if a 4/7+ tile is
  within 2 (a fortification facing a shallow top level is never
  submerged), and sump_shaft has a tunnel fallback (straight tunnel up to
  TUNNEL_MAX, dig_safe). Live: `dfai-wellshaft sump 63 10 122` -> cistern
  57-59,4-6 z121-122, inlet 59,7,122 (2/7, 6 lake tiles), still "no sealed
  column": its columns are solid rock z123-150 and open onto the SURFACE at
  z151; no straight fort floor within 30 on any level below z157. Next (A2):
  an L-shaped tunnel (two straight legs) to the old well stair landing at
  65-66,17 z129 (dx 8, dy 12 from 58,5), or a well at z129 cut out of rock
  joined to that landing; then the dig stage. Also widen SUMP_R / scan the
  lake's whole rim for pockets (only 1 site within 12 of 63,10).
  Run 389 (A2 finder half): L-shaped tunnel fallback in sump_shaft
  (`tunnel_bent`, two straight rock legs, up to SUMP_TUNNEL_MAX 24 tiles,
  no planned room on it, dig_safe like the straight tunnel, cached per tile
  and level), SUMP_R 12 -> 16; DEPLOYED md5 caea1478 (laptop match). Live
  `dfai-wellshaft sump` (default point, 0.69 s): cistern 57-59,4-6 z121-122,
  inlet 59,7,122, well 57,4 level 133 + escape stair 57,5, sealed shaft
  124-132, tunnel 20 tiles from the fort floor 65,17,133 (beside the old
  well stair) bending at 65,4; nearest beast 61 tiles. Another thirst death
  since: Eral Paddleaxes 133-06-19. Next (A2 builder): a `sump build` stage
  that designates tunnel + well/stair column + cistern (dig priority 1,
  dig_safe re-checked at designation), never the inlet; then A3.
  Run 390 (A2 builder): `dfai-wellshaft sump build [X Y Z]` / `sump stop`;
  tick() steps s.sump: tunnel (well-level cut) -> stair (57,5 from 133 down
  to 121) -> cistern (both levels dug, then the upper 8 floors channelled)
  -> shaft (well column bottom-up, stops UNDER the well level so no hole
  sits in a fort floor until A4 orders the well) -> dug; never the inlet;
  df-ai keep-open list `dfai-wellshaft-sump`. DEPLOYED md5 1c667dfa (laptop
  match) and STARTED at 134-~90000: first dig worked within ~1 game day, 3 of
  21 tunnel tiles dug by 134-102840. The first start stored the beast's CP437
  name in site data and broke every load() for ~2 min (repaired with
  getSiteDataString/gsub; save() now converts non-UTF-8 strings and load()
  pcalls). Next: watch phases to 'dug' (~70 dig jobs), then A3 (smooth +
  carve the fortification inlet while no beast within 30) and A4 (well over
  57,4,133, old low wells down). Auto-start for other forts not built yet
  (today only by command).
  Run 391 (A3/A4 builder): stage 1 reached `dug` by 134-250874 (all 21
  tunnel tiles, stair, cistern, column). Found: the carver had nowhere to
  stand (the cistern's upper floors were channelled, the inlet's only
  neighbours are open air). sump_step now goes on: access (constructed
  floors from the escape stair to the tile inside the inlet, one at a
  time, never the well column: 58,6 then 59,6 at z122) -> smooth -> carve
  (fortification; mark removed while a great beast is within 30 or the
  lake tile is 7/7) -> filling (7/7 under the well column at z121) -> hole
  (channel the well tile) -> well (WELL_FILTERS) -> done. DEPLOYED md5
  df0f5ce4 (laptop match); floor 1 ordered at once (Construction 9530,
  do_now, no builder yet at 134-274339). Next: watch the floors, the carve
  and the fill; then A4b (old low wells down) and B (pump stack).
  Run 392: the first floor (58,6, diagonal to the escape stair) was never
  claimed in ~5 game months (no worker, no item, no cancel; 180 builders,
  177 logs / 53 blocks / 575 bars reachable, suspendmanager not holding
  it). sump_access_path now steps ORTHOGONALLY (58,5 -> 59,5 -> 59,6) and
  sump_drop_stale_floors removes unworked off-path floor orders; DEPLOYED
  md5 09ce5d5f (laptop match). Floor 58,5 claimed within ~45 s and built in
  ~3 min, floor 2 (59,5) claimed right after. Next: floor 3, smooth, carve.
  Run 393 (135-207k..223k): A1-A4 DONE. All 3 floors built, inlet
  59,7,122 carved (FORTIFICATION), tank z121 9/9 tiles 7/7, z122 2/7 (the
  lake's top level), sump well 9550 at 57,4,133 built ("A well now draws
  water from the sealed tank" in the gamelog) and USED: 4 samples 15 s
  apart, bucket down to 127-130, FillPond workers at 58,4/57,5,133. Found
  a conflict of our own: while the tank filled, dfai-hospital-water's
  natural-water scan put a 1-tile Water Source zone (9548) on the tank's
  7/7 bottom (58,6,121) and dfai-fort-health ordered a second well (9549)
  inside it at 58,4,122 (dwarves would walk down the escape stair beside
  the open 7/7 holes); C++ irrigation then read zone 9548 as deep water
  ("deep enough again (water source zone 9548 ...)" 135-03-24) and Fill
  pond: No water source 137 / Give water 53 in the 716 gamelog lines after
  the well. Fix (Lua, generic): dfai-wellshaft owns the tank box
  (`sump_box`/`in_sump`), `sump_guard` removes any Water Source zone or
  foreign well inside it every pass; hospital-water and fort-health skip
  the box. DEPLOYED (wellshaft 47e3ffed, hospital-water 079ad5cc,
  fort-health 5f8001c7, laptop match): status "removed 1 water zone(s) and
  1 well(s)" at 135-07-217764; 9548/9549 gone. Year 135 so far: Lor
  Gusilanan thirst 132247 (before the well), Cog infection 147419, Kivish
  suffocated 205379. Left: A4b (old low wells 65,17,129-132 are dry 2/7:
  take them down and floor the column) and B (pump stack to a cistern with
  the hospital above it). Waiting: see "Sump tank guard" under Waiting.
  Run 397 (137-172k..193k): the tank is DRY for wells: z121 2 2 2 2 2 2 3 2
  3, z122 0 (r397w), the well's first water 2/7 -> "0 lasting water
  points"; 3 thirst deaths this year (Kivish Roughfrills 109930, Alath
  Cudgelcombined 111740, Litast Worshippaddle 144999) and Give water: No
  water source 224 in 2890 lines. Map r397m/r397l: the inlet 59,7,122 faces
  a dry hollow (58-59,8 z122, rock below) that winds SW to the lake, whose
  z122 top level is now 1/7 everywhere; the 7/7 water is z121 (x40-62,
  y16-36), and a perched 7/7 pool at 61-66,6-10 z122 sits on rock with wall
  between it and the hollow. So the gravity design's source (the top level
  of a STILL lake) does not last; a lasting feed must face the 7/7 level
  (bug 3327: swimmers pass a 7/7 fortification) or be pumped. Owner Q36.
  Generic finder rule to add with the answer: an inlet faces the lake's
  full (7/7) level, never only its top level.
  Run 400 (138-243k..): OWNER ANSWERED Q36 "D dig deeper for more water".
  Built generic `topup_step` in dfai-wellshaft (runs after the tank is
  done, when its lower level holds < 27/63): picks the nearest pocket a
  short rock tunnel on the tank's upper level reaches (sealed pockets
  always, cavern ones only after `sump topup cavern` = site data
  topup_cavern, set now per the answer); if pocket + tank > 63 it first
  digs the tank ONE LEVEL DEEPER (stair foot UpStair -> UpDown, z-2 UpStair,
  8 tiles dug, z-1 floor channelled), then digs the tunnel and leaves its
  LAST tile as a carved FORTIFICATION (no walkable cavern gap; carve waits
  for no great beast within 30). Pocket tunnels count safe without the
  last tile's sides (carved_safe: 61,7 is a cave tree). DEPLOYED md5
  bcf5d0c1 (laptop match): planned "cavern pocket at 61,8,122 (119/7
  units), tunnel 2 tile(s), tank dug one level deeper first"; the first
  job (CarveUpDownStaircase 57,5,121) was posted within one pass. Verify:
  phases stair -> deepen -> open -> tunnel -> carve -> done, then the tank
  sum (18 at start; >= 63 expected) and its well no longer "dry".
  Run 399 (138-90k): 7 MORE thirst deaths in 138 (wounded in beds at
  33,71-75,158 / 73-74,59,132 / 71,8,133), tank z121 2/7 all 9 tiles,
  "Give water: No water source" 589 + "Clean patient" 107 in 3000 lines.
  New dry run `dfai-wellshaft sump pockets` (DEPLOYED md5 bdaf1449): sealed
  water pockets (no cavern tile, not the inlet's water, no beast walk group
  beside them) within 16 tiles, with a rock tunnel on the tank level: 0
  found. The 7/7 pool 2 tiles east of the tank (61-66,6-10 z122, 17 tiles,
  119/7, cave trees at 61,7 and 60,8) is CAVERN water (feature_global; run
  399's first probe read only feature_local and called it sealed). Joining
  it would be a one-time fill of the tank's lower level (18 -> 63/63) but
  is a cavern opening: owner Q36 option (d).
  Run 396: tank 2-3/7 at z121, z122 dry; the sump well reads 2-3/7 (dry for
  a bucket below 3/7). Irrigation is held and the mist pond now too (110),
  so what is left is patients and drinkers on one slow-filling tank: the
  next step is B or a second, lower inlet (owner decision if it needs a
  gate; a 7/7 fortification lets swimmers through).
  Run 395: the sealed tank is down to 4/7 (refilled only through the
  inlet facing the lake's 1-2/7 top level) and its well was cut off by
  floodguard bars (Waiting 109, fixed); the 4 dry low wells are retired
  (Waiting 107). Army workflow (Q31/Q33, r376) seen in a real raid at
  136-06-23: 10 goblins, "66 soldiers ... gather at the entrance first",
  "the squads had 600 ticks to gather: every squad attacks", 3 dwarves
  struck down by one pikeman at 44,37-40,167-168 before the attack, raid
  then cut down. Tank refill rate is the next capacity question (B).
  Run 394: one more death, Olin Kogandural (Miller) suffocated 135-340310
  (not probed; no ping, n=3). The sealed tank's well is the fort's ONLY
  wet water point and no hospital is within reach of it ("5 hospitals, 0
  beside lasting water"), so B (cistern with the hospital above) is what
  ends the bucket queue; meanwhile see Waiting 108 and Open 107.
  Deaths since run 391: Zuntir Guildmyth thirst 134-310940 (83,36,161),
  Ingish Quakedrum suffocated 134-347811 (73,87,166); no ping (n=3).
  Year 134 so far (run 391 probe r391d): 10 thirst deaths, 9 in hospital
  beds (MeetingHalls 3736/4169/4980, 0 wounds) 78610-115870 and a baby at a
  door 142745; owner pinged (n=3).
  Thirst deaths continue: Mosus Glovedsaved 133-05-25 (bed in MeetingHall
  4923), Stodir Wheelesteemed 133-06-05; Give water: No water source 161 /
  7217 gamelog lines. Owner: "need a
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
  Run 345 (offline, research: wiki Floodgate + Fortification): design A had
  a hole: an open floodgate lets creatures through, so gated inlet + escape
  stair = swim-in route from the lake. Inlet is now a carved fortification
  (passes water, blocks creatures, immune to building destroyers) and
  `sump_inlet` only takes a lake tile at 4-6/7 (a 7/7 fortification lets
  swimmers pass, DF bug 3327). Run 333's live pick faced 7/7 water at 63,10,
  so it would now be rejected: when the laptop is back, deploy and rerun
  `dfai-wellshaft sump` on Sculpturebells (another inlet at 4-5/7, e.g. by
  65,17, or none). Offline mock probes/r345/run_mock_sump.py: 5/7 and 6/7
  -> site, 7/7 -> none, 7/7 with a 5/7 strip -> inlet faces the strip.
  NOT deployed.

78. (see Waiting to verify 150, run 462: owner Q42 (b) built) **The farm-house roof guns never fire in a raid: siege operators are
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
  Safety burrow; the line itself shows only at the next alert). Probe:
  r325f.lua (engines, groups, Safety), r325b.sh (gamelog bolt-thrower lines).
  Run 440: the same at Faintbridges (owner-style farm house, roof guns 5 of
  5): the 165-02-04 vile force (43 invaders, 14 own dwarves dead) got 0
  shots; 4 "Fire bolt thrower: Forbidden area" cancels (siege operator,
  planter, furnace operator, carpenter) in the first ~150 gamelog lines of
  the siege, then none (probes/r440/r440g.sh). Still the shelter-vs-guns
  tradeoff: asked the owner again as Q42 (short form).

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
  Run 347 (offline): probe ready, supervisor/logs/ralph/probes/r347/
  r347beast.lua (read-only, units.active + fort squads, 3 s budget): per
  great beast pos, cavern/fort space, the C++ badly-wounded inputs (blood,
  severed, unconscious/webbed), citizens within 15; per squad routine, ammo
  specs, ranged/melee members (Weapon or Strapped), quiver bolts, kill-list
  beasts, nearest member and members whose path.dest is at the beast.
  Offline mock (run_mock.py, lupa): beast + 2 squads and no-beast cases
  print as designed. Pair it with a gamelog count of bolt hit lines naming
  the beast. The rule question is now Q33 in RALPH.md.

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
  Run 341 (offline, laptop down): tunnel fallback BUILT in
  dfai-wellshaft.lua (Lua, not deployed): when the plain pass finds no
  floor over water, scan_async runs find_site_tunnel - a rock run over air
  over a real (12+ tile, not planned) body of water, well tile T = rock at a
  level from 20 under the entrance up, reached by a straight rock tunnel of
  up to 12 tiles from a fort floor (no planned room on it), stair beside T
  off the tunnel axis (corner-only to the last tunnel tile), sealed() as
  before; new phase 'tunnel' digs tunnel + T to floor, then the usual dig;
  keep_open covers the tunnel. `dfai-wellshaft find tunnel` = dry run of the
  tunnel pass. Offline mock (lupa Lua 5.3, supervisor/logs/ralph/probes/r341):
  lake 3 tiles off a corridor -> plain pass none, tunnel well 58,50 len 2,
  stair 58,51; corridor over the lake -> plain pass, no tunnel; 13-tile gap
  -> none; tunnel phase marks exactly the 3 tiles, then hands to dig. NOT
  live-tested.
  Run 344 (offline review before deploy): the tunnel tiles, well tile and
  stair head on the well's level were never checked for what they open
  onto (sealed() covers only the levels under the well), so a tunnel could
  have been cut next to a cavern, an aquifer wall or under water. Added
  dig_safe(): every D8 neighbour of those tiles is rock off the aquifer or
  dry, revealed, non-cavern fort ground, and the tile above is neither
  liquid nor open space. Mock (probes/r344/run_mock3.py): baseline site
  unchanged; cavern / aquifer / water-above / hidden pocket beside the cut
  -> no site; a fort floor beside it -> still a site (shorter tunnel).
  Next (laptop back): deploy, `dfai-wellshaft find tunnel` on
  Sculpturebells (timing + a sane site; its working well keeps the planner
  idle there), then verify at the next riverless fort. Item 83: a
  cavern-lake well is the sump's job; this pass keeps the old rules (the
  cavern filter waits for Q32 with the sump builder).

(65 moved to Waiting to verify, run 312.)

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
  Run 349 (offline): probe ready, supervisor/logs/ralph/probes/r349/
  r349arms.lua (read-only, fort squads + items.other.WEAPON, 3 s budget):
  per squad the C++ squad_armed verdict; per unarmed member what is in hand
  (Strapped noted, squad_armed counts only Weapon), every weapon spec
  (type/subtype/material class/material) and each assigned id with why it
  fails weapon_usable_by (held by another unit, training, gone) and where it
  lies; then unassigned stock per subtype (free in the soldiers' walk group,
  binned/loose, held, forbidden, in job, built in, other group) beside how
  many unarmed members want it. Offline mock (run_mock.py, lupa via `uv run
  --with lupa`): armed / held-by-another / no-spec members and binned,
  forbidden, other-group and training stock all print as designed.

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

39. **(Run 539: superseded by Waiting 187, same flux gap, two causes found: no flux mining and layer flux left general-use.) The owner's steel chain waits on flux (run 148, system not doing its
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
   Run 432 (Faintbridges 161-170k..183k): "Equipment mismatch" up to 42-95
   per 5000 gamelog lines (was 1-44) since every squad wears its uniform all
   year (item 136). 10 soldiers make ~all of it, 8 of them in crossbow squad
   171; every one of them HOLDS all assigned gear (probe r432i.lua: armor,
   weapon, quiver, flask), and the pickups are AMMO only (wood/bone training
   bolts in bins, in jobs or in another member's quiver). dfai-ammo-unlock:
   0 edits ("0 after our edits, 26 with none"). So it is DF re-pairing
   training bolts for a squad that now trains every month: walking only, not
   ours. Reopen only if marksdwarves' quivers read empty.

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
   Run 346 (offline, code read: nothing noticed a flooded tavern; the
   public-tavern pick and the grand-tavern order counted every MeetingHall
   tile, wet or dry): C++ update_locations now counts only tiles under 4/7
   water/magma, so a flooded tavern is neither the public one nor "big
   enough" and `dfai-build ensure grand_tavern` is called; dfai-build's
   `ensure` no longer counts a built room whose floor is half or more under
   4/7+ toward max_built (prints "... is flooded; not counted"). Offline
   mock probes/r346 (lupa): dry / 30% wet -> "already built", 50% / 100%
   wet -> "flooded; not counted" + "ordered", none built -> "ordered". C++
   BUILT dll-keep/r346 md5 a3247c12 (= r343 + this), NOT swapped; Lua NOT
   deployed. Hospitals/temples not covered (no replacement builder for
   them). Verify after swap+deploy: no "[LOCATIONS] opened" line for a
   flooded tavern; `dfai-build ensure grand_tavern` on a fort with a dry
   grand tavern still says "already built".
   Run 350 (offline pre-swap review of run 346): two holes. (1) A tavern
   with 0 dry tiles still became the public one when it was the only tavern
   (pub_tiles starts at -1), so visitors were sent to a room nobody can walk
   into. (2) With dry counts, water rising and falling round 4/7 in a tavern
   can swap the public tavern back and forth between two of similar size
   (VISITORS_ALLOWED flip + the rented rooms' attach target), a new churn of
   our own making. Fix (C++): a tavern whose MeetingHall tiles are all wet
   is skipped; the tavern open now stays public unless another has 10%+
   more dry tiles. g++ mock (scratch r350mock.cpp, 7 cases incl. tie ->
   oldest, empty tavern still picked, flooded-only -> none) as designed.
   BUILT C:/dfbuild/dll-keep/r350 md5 f75d5db4 (= r346 + this), NOT
   swapped. Extra verify after the swap: "[LOCATIONS] opened" lines in
   df-ai.log stay at most one per real tavern change (no repeats).
   Run 351 (offline review of run 346's Lua half): the two halves disagreed.
   C++ asks `ensure grand_tavern` while no tavern has 300 dry tiles, but Lua
   counted a built 28x16 (448) grand tavern as flooded only at half wet, so
   between 149 and 223 wet tiles C++ kept asking, Lua answered "already
   built", and `ensure rented_rooms` was never called (silent stall). Fix
   (Lua): kind.min_dry (grand_tavern = 300, same number as the C++ call); a
   built room with fewer dry tiles than that is "flooded; not counted".
   Offline mock probes/r351 (lupa): 0/20/32% wet -> already built, 34/50/100%
   -> flooded + ordered; without min_dry 34% still showed the old gap. Lua NOT
   deployed (deploy with dfai-build at the back-online step).

0d. **Owner (Q4): move the mist to a hallway, not over a well.** This
   fort's ring stays off (owner's option). Generic follow-up: when
   dfai-mist reports a built ring "stopped, a drain on the tavern floor",
   find a new drain-free site (corridor/hallway, find_drains clear) and
   re-site the pumps there, re-using the windmill power line. Big build:
   survey first, Lua only.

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
   Run 346: obsolete. military.cpp now sets `charge = false` for good (army
   stays home), so mustered/dying never feed invader_close; the later
   flips were fixed by target_kept_home and the fort-dug rule (Waiting,
   runs 294/295).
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
   Run 343 (offline): wait logged once per workshop (C++ vent_workshops,
   "... (waiting for one)"), built in dll-keep/r343 md5 c5618fc6 (= r336 +
   this), NOT swapped; verify after the swap: one line per vent wait.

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
   Run 360 (offline): autonestbox RULED OUT from its 53.18-r1 source
   (RESEARCH.md): it only assigns hens to empty Pen zones with a nest box at
   the zone's top-left tile, never touches buildings; its complaint means
   no such pen. Left lead: the vanished ids were unbuilt placements whose
   construct job went away (the 25-tick watcher saw 0 of 8 BUILT ones go).
   Next probe (live): per NestBox/Hive id, stage + its job's presence each
   25 ticks from placement, plus gamelog lines naming nest boxes at that time.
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

## Waiting to verify

(202 CONFIRMED run 560, see FIX_PLAN_DONE.md.)

201. **Sweet pod mill orders pile up: df-ai's surplus mill path queued a
  new 30 each time dye dipped (run 558, system conflict inside Stocks).**
  Faintbridges 198-11 (r558j/r558m): MillPlants #10056 (5/28 left, worked)
  plus #10069 6, #10099/10103/10105 30 each, all pinned POD_SWEET, 0 jobs
  (queued behind #10056 at the 4 querns); ~4 sweet pods milled a month.
  Cause: queue_use(mill_plant) builds an UNPINNED template while dye is
  short; add_manager_order counts only same-material orders, so it adds
  "Mill plants (30)"; the next pass with dye enough pins every unpinned
  one-time mill order to sweet pods; the next dye dip repeats (09-04,
  09-16, 09-21 adds). Fix (C++, stocks_queue.cpp): the mill_plant case
  subtracts every other one-time MillPlants order's amount_left (the querns'
  shared queue) and returns "the querns already have N plants to mill".
  BUILT dll-keep/r558 + stage-r558 md5 c41e77f9 (pdb c6faf038; helpers =
  stage-r552), NOT swapped (window from ~05:25; last swap 23:25). Verify
  after the swap: no new "add_manager_order(30) Mill plants" while 96+
  sweet pods wait, the "querns already have" reason in `ai report`, the
  queued total falling. Also the watchdog's "work orders have not moved"
  line listed orders queued behind a moving order of the same type (milk
  548 days behind #9820, Daily lye/potash): dfai-watchdog skips a job type
  whose orders moved within 10 days (md5 0e14ed2c, laptop match); 9 -> 5
  listed at once, the rest clear once their lead order records a move.
  Run 560: SWAPPED stage-r558 (c41e77f9, laptop match) 05:27-05:31 right
  after the 05:25 quicksave; loaded the swap's own autosave 3 (199-111000,
  no time lost), no new crashlog, Planning complete 11, clock on. Before:
  4 MillPlants orders, 85 one-time left (#10099 4, #10103 30, #10105 30,
  #10158 21 cave wheat). Spring Break holiday: no milling, no new mill add
  yet; verify after the holiday (no new "Mill plants (30)", total falls).

(199 stays in Open with its notes: parapet no-op here, raid door lock
built run 554; verify both at the next raid.)

(196 CONFIRMED run 553, see FIX_PLAN_DONE.md.)

(194 CONFIRMED run 553, see FIX_PLAN_DONE.md.)

(193 CONFIRMED run 549, see FIX_PLAN_DONE.md.)

(192 CONFIRMED run 551, see FIX_PLAN_DONE.md.)

(190 CONFIRMED run 557, see FIX_PLAN_DONE.md.)

190. (confirmed run 557) **New militia captains leave the map forever (owner: "stop sending
  the militia commanders out!").** Faintbridges 196 sat at 185 citizens while
  DF's population count (plotinfo.tasks.population) read 200 = the
  STRICT_POPULATION_CAP, so no migrants: 15 militia captains (assignments
  14-28, squads 172-187) were alive, fort members, IN_ARMY in worldgen army 0
  (entity 149 "The Large Mightiness", controller 0 ESCAPE / 23 CAMP), each
  gone since the year df-ai recruited them. Each earlier fort of the world
  lost 15 the same way (army 0 holds 15 of site govs 200, 426, 600). Cause:
  find_vacant_squad_assignment (population_military.cpp) made the new captain
  post with a bare `new`, leaving assigned_army_controller_id (and histfig2,
  st_id...) at 0; DF sends a post's holder to that army controller. Fix: every
  id field starts at -1, like population_nobles.cpp. Live stopgap 2027-01-01
  ~10:00: the 15 posts' controller id set to -1 by hand (clear_ac0.lua). The
  15 already gone are NOT back and still count (pop 200): ask the owner
  before removing them from the fort. Verify after the swap: the next
  "Created new militia captain position" line, then that captain still on
  the map a game month later and its post's assigned_army_controller_id -1.
  Build: dll-keep/r544 (0155b65, md5 55c30015d65448f2a82f9f166e6f23c3),
  carries r542 (387def5) too. Run 544: superseded by dll-keep/r544b +
  stage-r544b (md5 ae308bf0, = r544 + item 191; helper dlls match the
  laptop): swap stage-r544b at the next window (~11:16, after a quicksave).
  Run 544 check: all 29 posts read controller -1 (stopgap holds), pop 200,
  the 15 captains have no unit (hf only); removing them is owner Q49.
  2027-01-01 10:45 (owner: "ya fix the live fort", "swap now"): the 15
  released (release_ghosts.lua: posts histfig -1, squad place 0 emptied,
  FORMER_MEMBER, off the fort's histfig/nemesis lists): tasks.population
  200 -> 185. r544b (ae308bf0) swapped 10:45-10:54, laptop md5 match, clock
  on; post 17 already refilled (hf 11228, on the map, controller -1).
  Left: 7 other alive members off the map (not army 0), not counted.

191. **df-ai's fallback uniform asked for AMBER items (run 544, our bug, same
  class as 190).** `add_uniform_part` bare-`new`ed entity_uniform_item and set
  only mattype/matindex: item_color, image_thread_color, art_image_id/subid
  stayed 0 (DFHack 53.18 xml has no init-value for them; colour 0 = AMBER),
  and ApplyUniform copies item_color into every squad spec. Probe r544b: the
  game's 4 templates hold -1 in all four; 1190 live specs all -1 (this fort
  uses the game templates). The fallback ("Heavy melee/ranged") was created
  9 times in older forts (df-ai.log 147-179, before the pick-by-name code),
  so it only matters where a fort lacks the game's templates. Fix: set the
  four to -1. Built in stage-r544b. Verify: compile only; no fort here
  reaches the fallback, so it closes when the next "Created new uniform"
  line shows specs with color -1 (or stays latent).

(189 CONFIRMED run 553, see FIX_PLAN_DONE.md.)

(185 CONFIRMED run 536, see FIX_PLAN_DONE.md.)

184. **New guildhalls were dug off the value level, so they never reach the
  grand tier (run 533, system not doing its job: dfai-build vs the value
  wall).** Faintbridges 193-11: the platinum wall (40 tiles) stands on z160,
  where halls #0/#17 are tier 2 (15826/14543); dfai-build's three halls for
  item 172 (#14-16, CRAFTSMAN/PLANTER/DOCTOR) went to z162 (busiest
  MeetingHall level) at ~2770 value, and df-ai rejects their grand-hall
  petitions ("cannot raise a room to tier 2", 193-10-17 and 11-01; 62 rejects
  of all kinds in 193). Fix (Lua, every fort): guildhall anchors put the
  value level first (level with the most constructed walls of material
  value >= 30, from the construction list, 7 ms; needs 10+). DEPLOYED md5
  4f3078e6 (laptop match, deploy.sh by hand path worked); `dfai-build find
  guildhall 1` now reads area 1 = 46,31,160 -> room 42,49..50,53 level 160
  (area 2 is 57,45,162, where #14-16 were dug). The three z162 halls stay as they
  are. Verify at the next hall-less guild's order: hall dug on the value
  level, its zone gets the wall ("[VALUE] zone N ... added") and tier 2.

(183 CONFIRMED run 543, see FIX_PLAN_DONE.md.)

180. **dfai-turretwatch claimed our own dead as bolt-thrower kills (run 525,
  our bug: a wrong in-game announcement on stream).** Faintbridges 191-06
  siege: "the bolt thrower on the farm house roof shot down Ilral
  Biglashed, Spearmaster" (gamelog report 172031) while df-ai's [RIP] says
  the goblin Damsto Terrorfoot shot him with a crossbow; the kill log also
  held Iden (Doctor, shot by a goblin crossbowman) and a tame reindeer calf.
  Causes: on_death skipped citizens with `isCitizen`, which is false for a
  DEAD unit; and the time-only fallback (any SHOT death within 600 ticks of
  a bolt) claimed deaths whose killer was a named non-operator (enemy or
  our marksdwarf). Fix (Lua, every fort): skip units of our own civ by
  civ_id; the fallback only for deaths with no named killer. DEPLOYED md5
  39a90f98 (laptop match). Checked on the real dead: own dwarves and calves
  read civ_own=true (skipped), goblins/trolls false. The 3 misclaimed
  entries dropped from the kill log (98 -> 95). Verify at the next raid: no
  "shot down <our dwarf/pet>" announcement, engine kills still logged.

(179 CONFIRMED run 526, see FIX_PLAN_DONE.md.)

(182 CONFIRMED run 531, see FIX_PLAN_DONE.md.)

(177 CONFIRMED run 525, see FIX_PLAN_DONE.md.)

(176 CONFIRMED run 553, see FIX_PLAN_DONE.md.)

(174 CONFIRMED run 521, see FIX_PLAN_DONE.md.)

175. **A war animal led to the pit raises a full muster and is killed by the
  army (run 518, system conflict? df-ai's pitting vs battle stations; cause
  not proven).** Faintbridges 190: both caged War Jabberers marked for
  pitting (Bax 01-03:1135, Aslot 02-02:0985) later counted as "1 invaders"
  (01-10:1125 / 02-03:0925): every squad got "marauder (murder ball)" kill
  orders, battle stations ~2 game days each, the civilian alert sent the
  fort indoors ("I must withdraw!"), and the army killed them (gamelog:
  Spearmaster, Mace Lord and bolts on "the war jabberer"). The 8 goblins
  pitted in the same weeks went down quietly ("shut in a pocket" at
  86-89,34-35,149). being_pitted() (run 243) covers a led prisoner only
  while its PitLargeAnimal job HAS a worker, so the jabbers were loose with
  no worked job at the count; why (leader dropped the job? the beast broke
  away? it never reached the pit zone?) is unknown. 0 own deaths, so no
  blind fix. Diagnostic C++ (army_outnumbers): when the count turns on with
  1-3 invaders, one "[MILITARY] lone invader: <unit> at x,y,z group G (fort
  F), pit/pond zone Z, pit job J worker W | no pit job, following U, own job
  T" line per invader. BUILT dll-keep/r518 + stage-r518 md5 82125217 (=
  r517 + this; pdb 1bb41cb3; helpers match laptop), NOT swapped (window
  ~03:34). Next: at the next lone-invader muster read that line; if it is a
  prisoner whose pit job lost its worker, decide (owner Q if it needs a
  tradeoff: e.g. leave war animals caged, or hold the alert for a lone
  prisoner already in the pit zone's walk group). Caged queue now 0.
  Run 519: SWAPPED with stage-r518 (03:37, md5 match, see 174); the line
  only shows at the next 1-3 invader muster.
  Run 527: the line FIRED (192-03-04:0190): "lone invader: Ngoso
  Tickbreaths, Goblin Elite Crossbowman at 87,34,161 group 1 (fort 1),
  pit/pond zone 11505, pit job 3426412 worker -1". Cause PROVEN, and it is
  DF's: the gamelog has "Ilral, Weaver cancels Pit/pond Ngoso: Interrupted
  by a goblin Elite Crossbowmen" then "Ngoso: I was released from
  confinement"; he was marked 02-24, loose at the pitcage door, 18 squads got
  murder-ball orders, battle stations, dead by 03-04:0830, stand down only
  03-05:1075 (8 quiet checks). In 60 MB of gamelog: 6 such pit cancels (4 by
  a war jabberer = the 190 cases, 2 by goblin crossbowmen), interrupter's race
  = the prisoner's every time; 4 "released from confinement". Not our pit
  layout: drop hatch 14524 at 89,34,161 is closed + forbidden and the queue
  pile is beside it, the wiki's own mitigations (Zone#Pit/Pond, Mass
  pitting: "multiple reports of hostile creatures escaping confinement while
  pitting"). 0 own deaths in 3 escapes; cost = ~1 game day of alert. The
  response is the owner's call (RALPH Q48): meanwhile kept as is. The
  diagnostic line stays (cheap, fires only at 1-3 invaders).

173. **Finished guildhall rooms never given to a guild (run 516, system not
  doing its job; root of 172).** Plan triage (r516plan.dat): rooms 506
  (48-58,17-27,160) and 650 (76-86,25-35,159) are status finished, type
  guildhall, data1 NONE, zone -1; their construct_activityzone tasks wait
  "no profession assigned" forever, because the petition handler
  (population_occupations.cpp) looked only at status plan rooms and said "no
  remaining space" (Hall of Gilding 188-12-03, Company of Gorges 188-12-18/24)
  while they stood empty; 172's dfai-build then dug new halls. Live (r516z2):
  650 = 121 open tiles, no zone, no building; 506 = 101 open tiles, its 20
  value-wall tiles in 13 noble/hall zones. C++ fix: a guild petition first
  takes a finished guildhall room with data1 NONE and no zone (sets data1,
  required_value, re-adds construct_activityzone). BUILT dll-keep/r516 +
  stage-r516 md5 a6945855 (pdb a35bf047, helpers match laptop), NOT swapped
  (window from ~03:34, right after a quicksave; run 517: swap stage-r517
  instead = r516 + item 174). Verify after the swap at the
  next hall-less guild petition: "giving it the finished, unassigned" line,
  a guildhall zone on room 650 or 506, and no new dfai-build guildhall order.
  Run 519: SWAPPED with stage-r518 (see 174). Every asking guild has a hall
  now (only Company of Gorges' tier-2 asks, rejected by design), so it
  waits for a new guild's petition.

(172 CONFIRMED run 514, see FIX_PLAN_DONE.md.)

(171 CONFIRMED run 515, see FIX_PLAN_DONE.md.)

(170 CONFIRMED run 510, see FIX_PLAN_DONE.md.)

(166 CONFIRMED run 515, see FIX_PLAN_DONE.md.)

164. (moved from Open, run 492) **Cavern seal: outposts out of the log
  window, natural walls counted as sealed.** RUN 492 probe (r492w): all 30
  of Faintbridges' outposts lead into ONE cavern (feature 19, z64-96), the
  first cavern, open on purpose (phase mining). So the 25 open 'sealed'
  corridors did no harm now, but would have stayed open if a great danger
  had sent the first cavern back to 'sealed' (only its own key was cleared,
  and first_cavern() was recomputed from the sealed keys, so the cycle could
  jump to another corridor). Fix Lua (md5 0ef9f16b, laptop match): outposts
  kept in site data `ops` (first pass reads back to the last Planning
  complete, max 64 MB, ~1 s once; then a 2 MB tail); `s.first.key` kept;
  'sealed' keys re-checked each pass (open -> back to the loop); breaches into
  the open first cavern's feature are neither walled nor water-gated; one new
  water gate a pass; `dfai-cavern-seal audit` dry run. Live 183-27xxxx: ops 0
  -> 30, done 27 -> 3 (2 constructed walls + the first key), 0 walls or doors
  ordered, wood gate untouched (open, 15 logs). Verify at the next great
  danger in the first cavern: every open corridor of feature 19 gets a wall
  ("walling the outpost corridor" notes) once nobody is out there; and at the
  next fort, outposts seen from the start.

160. **No wood source: the cavern wood gate (owner Q43 "b", run 483).**
  RUN 497 (184-374909): LOSS: the doctor Sazir Strappainted killed by a
  crundle OUT IN the cavern (body 88,3,114, feature_global, now walled off)
  on 184-09-08; civilians brawled more crundles, one reached the stair top
  (88,10,121). Gamelog order: "found dead" (line ~196975) BEFORE the gate's
  "A predator in the caverns: the forest gate is walled up" (~197578): the
  gate was open with no foe seen, because the full pass runs once a game day
  (1200 ticks) and the pack walked in between passes (crundles are not
  BENIGN, so they do count). Fix Lua (md5 5a74e264, laptop match): a light
  `gate_watch` every 100 ticks while the phase is door/open runs the full
  pass at once when wood_danger/danger_near_gate sees a foe; status adds
  "gate watch closed early N time(s)". Live: both loops scheduled, no error,
  phase sealed (watch idle). Verify at the next open phase: a foe closes it
  within ~100 ticks (watch_hits), no death out there.
  RUN 495 (184-179175): LOSS through the gate's own closing: 184-05-18 a
  drunian (cavern predator) stood 3 tiles from the gate (89,12,114); the
  predator closing forbade the door and queued its Destroy building job, a
  planter (Kubuk) took it and was attacked, then Kikrost Fencedchanneled took
  it and was killed (184-05-19, body 88,3,113); the drunian got into the fort
  (squads: "dangerous creature inside the fort"). Fix Lua (md5 c84ed509,
  laptop match): danger_near_gate (any non-benign wild/danger unit, cavern or
  not, within 15 tiles and 3 z of the gate) counts as foe for the whole gate;
  in closing it keeps the door locked, cancels DestroyBuilding jobs on it,
  orders no wall, and suspends (then releases, own only) a wall construction
  job; status "closing waits, predator X N tile(s) from the gate". Live: no
  danger within 15/40 tiles now (15 crundles within 80), phase sealed, status
  OK after deploy. Verify at the next closing with a predator near the gate:
  that note, `near_holds` in site data, no civilian gate job, no death there.
  Also seen: 7 thirsty (31-33k), 3 of them walking to FireBoltThrower jobs
  with no alert up: look next run if it repeats.
  Thirst note closed run 496: 1 thirsty at 184-262084, no repeat.
  RUN 492 (183-274600): phase open by itself (door built), logs free in
  reach 0 -> 13-15 (+6 in jobs), autochop designating, lost stays 4. The 71
  forbidden cavern logs are NOT ours: all 71 lie in 4+ water (walk group 0)
  and sit on dfai-floodguard's wet list, which frees them when dry (correct).
  The 8 wood orders still held (gate 50 logs). Left: logs rise past the
  gates and the orders release.
  RUN 491 (183-188k): phase sealed (why predator: Blind Cave Ogre), wall
  ConstructedPillar, lost stays 4, no dig mark/job, blocked 1. So door ->
  closing -> sealed ran by itself on a predator, as designed. Wood still 0
  free logs in reach; 98 cavern logs on the ground, 71 forbidden (w.forbade
  400 = cap); 1 planter shut out (Kikrost, status names her). Left: wood
  never reached home while the door stood; check at the next door phase
  whether cavern logs get hauled before the next predator closes it.
  RUN 490: wall stood (phase sealed, lost 4) but every sealed pass since run
  489's deploy had errored: shut_out() called the file-local fort_group()
  ABOVE its definition (nil global; status "wood gate: ...:55: attempt to
  call a nil value"). Moved it up (md5 c90dd406). The next pass then took the
  wall down for wood (0 free logs) and, the moment it was down, re-read wood
  as "not short" (the gap made 49 cavern logs reachable) and went to a
  'rescue' closing, which forbids the logs and pauses autochop = a loop.
  Fix (md5 25b02a50, deployed 17:3x, laptop match): our own WOOD take-down
  finishing goes to 'door'. Live state at deploy: closing/rescue, 5 out
  (one more cycle to go). Verify next run: sealed -> take-down -> phase
  'door' (not closing/rescue), lost stays 4. New tool:
  supervisor/tools/lua_use_before_local.py (run it on any edited script).
  Third self-trap found the same run: wood_enough() read autochop's live
  status, which OUR pause (target 0 0) always shows as "at target", so a
  wood closing never reopened (41 logs vs a 160 minimum). Now judged by the
  saved minimum while paused (md5 92b1acf2, laptop match). Live 183-93210:
  phase door (door being ordered), autochop back at 160-200 designating, 7
  out. Left: 71 cavern logs stay forbidden from the rescue closing (only the
  sealed->door path frees w.forbade); free them on any reopen to door.
  RUN 489: the watcher named the remover: OUR OWN rescue take-down
  (designateRemove from wood_gate line 878 at 182-295734, run 488's
  shut-out release for farmer Ilral). Two bugs after it: (1) with the wall
  down the cavern joins the fort's walk group, so shut_out() counted all
  185 citizens as shut out, the gate went to 'door' and free_cavern_items
  unforbade every cavern item; the half-built door was then deconstructed
  by closing; (2) closing waits for nobody out, but 145 unforbidden cavern
  logs kept 11-16 haulers going out, so it never finished. Fix (md5
  b748cebf, deployed 16:0x, laptop match): shut_out = 0 when cavern group
  == fort group; a take-down only for shut-out dwarves is marked w.rescue
  and goes straight back to closing (why 'rescue'), never door; own
  take-downs finishing with a predator about are no longer counted lost;
  predator/rescue closings pause autochop first and then forbid logs too
  (129 of 145 cavern logs forbidden at once; forbade 384 of cap 400). Live:
  out 16 -> 10 in ~4000 ticks. Verify: out -> 0, wall at 87,9,114, phase
  sealed, lost stays 4.
  RUN 488: lost = 4 (two more losses after run 487's fix, last
  182-193509; wall standing again, ConstructedPillar, no dig mark, no job,
  blocked 1, no df-ai.log/gamelog line names the tile). Found a farmer
  (Ilral Curlgranite) SHUT OUT at the wall's cavern side (group 5 vs fort
  746) with a Blind Cave Ogre about. Lua fix deployed (3641a777): sealed
  takes the wall down to let shut-out dwarves home when no predator is
  about, else says so in the status. Watcher running on the laptop
  (r488w.lua, 150000 ticks from 182-221984: logs every tile/dig/job change
  at 87,9,114 to C:/Users/thega/r488w.log and wraps designateRemove with a
  Lua traceback for calls near the gate): read it next run to name the
  remover.
  RUN 487 ROOT CAUSE (our bug, found): the remover was the gate itself.
  `sealed` with wood short (logs < 10, < 5 trees) and no predator calls
  `dfhack.constructions.designateRemove`, which sets the tile's DIG
  DESIGNATION (DF re-posts the RemoveConstruction job from it). Any later
  pass with wood no longer short or a predator about just said "walled up"
  and returned, leaving the designation, so the wall came down anyway; run
  486's job-cancel guard lost to DF re-posting from the designation. Lost
  twice (181-403134, 182-90839); third death through it: Urvad Keycontrols,
  giant cave spider Murkymeanness, 182-01-05 (dwarves out while closing).
  Fix (md5 a15bfe74, deployed 13:28, laptop match): with the wall standing,
  any take-down not wanted THIS pass (predator, or wood not short, or no
  w.removing mark) clears the designation AND cancels the job (w.blocked);
  our own take-down is marked w.removing so its finish goes to the door, not
  counted as "lost". Live test: set the designation by hand -> one pass ->
  designation No, a just-posted job cancelled ("undone (wood not short)"),
  wall ConstructedPillar, group 0 (cavern 5, fort 1). Verify next runs:
  w.lost stays 2, gate tile still a wall.
  RUN 486 HARM, part three (our bug): the gate WAS walled (phase sealed)
  but by 181-09 the wall at 87,9,114 was gone (bare StoneFloor2, no
  construction, no building) and the cavern had joined the fort's walk group
  (1); `sealed` never re-checked the wall and status kept saying "walled
  up". Maroonphrased (giant cave spider) killed 2 more out there: Datan
  Scrapedfences (Recruit, 11,9,117, 181-09-11) and Ducim Palesyrup
  (Marksdwarf, 32,36,115, 09-14); 10 haulers were out fetching cavern items
  (SeekItemForStorage) at 181-392k. Who removed the wall is NOT found: no
  script of ours names that tile (dfai-stranded needs a dwarf on the wall
  top; 87,9,115 is rock), no gamelog announcement. Fix (md5 916b2a9b,
  deployed 12:10, laptop match): sealed checks the wall every pass; gone ->
  w.lost/lost_last, phase back to closing (forbid bait, door/wall logic as
  before); a RemoveConstruction job on the walled gate while a predator is
  about is removed and recorded in w.blocked/blocked_last (worker name) so
  the remover shows itself. Live: "the wall is gone (1, 181-403134);
  closing again", forbade 64 cavern items by 182-3669. Verify: wall back,
  phase sealed, cavern group != 1; w.blocked names the remover if it tries
  again.
  RUN 485 HARM, part two (our bug): run 484's lock stranded 21 dwarves in
  the cavern (woodcutters, haulers) behind the forbidden door; Fliersoothe
  killed 5 more out there 181-06-01..02 (Ingish, Dobar, Datan, Urdim, Goden;
  all in the cavern, r485c) before Lokum shot it: 11 dwarves dead through the
  gate. Also a conflict: the gate's 60-log "enough" vs autochop's 160-200
  target, so autochop kept ~20 dwarves felling cavern trees and the wall could
  never go in. Fix (md5 0fe70acc, deployed 11:05, laptop match): the door is
  NEVER forbidden while citizens are out; with a predator the loose items in
  that cavern (z +-6, region match, cap 400) are forbidden instead (ids in
  w.forbade, freed on reopen); closing for wood = autochop not designating
  (status "waiting for min threshold"; 200 logs without autochop) and a wood
  closing goes back to open if autochop starts cutting again. First deploy
  forbade 400 items INCLUDING logs: autochop's count fell 184 -> 76 and it
  designated 87 cavern trees (woodcutters out again, 2 -> 15 citizens out);
  now logs are never forbidden (the ones forbidden were freed: 205 logs),
  and a predator closing sets `autochop target 0 0` (old 200/160 in
  w.ac_saved, put back when walled up) and removes chop marks in that
  cavern (0 designated tree tiles after). Live 181-27xk: predator Troll,
  0 citizens out, door still in (next pass takes it out). Minutes later 3
  soldiers were back out (SeekStation / asleep out there: df-ai kill orders
  on cavern wildlife; predators now Troll, Voracious Cave Crawler), so the
  close waits on the army's own hunts; if soldiers keep the gate open for
  days, the fix is in military (no wildlife orders past a closing gate),
  not walling them out.
  Verify: citizens out -> 0, door out, wall at 87,9,114, phase sealed.
  RUN 484 HARM (our bug): the gate WORKED for wood (190 logs free in reach,
  0 wood orders held at 181-160489) but its door let two named giant cave
  spiders (Leapeddove, Fliersoothe) in: 5 dwarves dead 181-05-07..22 (two in
  the cavern, one at z162 in the fort, two marksdwarves hunting it). Cause:
  the door locked only for isDanger/great danger; a giant cave spider is
  plain wildlife (isDanger false, LARGE_PREDATOR + AMBUSHPREDATOR) and a
  BUILDINGDESTROYER, so no door stops it anyway. Fix (dfai-cavern-seal md5
  3e4015e6, deployed 09:44): wood_danger = any non-BENIGN wild/danger unit
  in the cavern floor's walk group, hidden or not; the breach waits for it;
  door/open phases go to `closing` (door out, constructed wall in, waiting
  while citizens are out in the cavern) on a predator or >= 60 logs free;
  `sealed` reopens (wall removed, door) only when no_wood() with the gate
  shut and no predator. Owner pinged. Live 181-163929: closing, waiting for
  3 marksdwarves of squad 171 still hunting Fliersoothe at z117. Verify:
  the wall stands at 87,9,114 (phase sealed), cavern group != fort group,
  no more spider deaths.
  dfai-cavern-seal now has a wood gate for every fort: when < 10 logs are
  free in reach and < 5 grown trees stand in the fort walk group, it picks
  the discovered cavern walk group with the most grown trees (20+), finds a
  gate site (cavern floor C, breach tile D beside it with dry rock round it
  and rock above, stair column B through closed rock climbing <= 12 levels
  to a fort corridor floor beside it or a straight rock tunnel <= 10 tiles
  to one; no zone/building on that floor), digs the tunnel + stair at dig
  priority 1, digs D only while no great danger is in that cavern, puts a
  door on D (seal_door.csv) and forbids it while anything dangerous is out
  there. Dry run `dfai-cavern-seal wood`. Faintbridges 181-45234: 0 logs,
  1 tree in reach; 163 cavern trees (group 5, whole map, z113-116); site =
  stair 86,9 z121->114, tunnel 87,9,121 off the x88 corridor, door
  87,9,114 onto cavern floor 88,9,114 (slice r483z). DEPLOYED md5 75e90366
  (laptop match); 9 tiles designated, a miner on the tunnel tile within a
  minute. Verify: stair dug, breach + door built, logs free in reach > 0
  and the 8 held wood orders (159) released; Needs logs cancels stay low.
  Earlier notes (run 478): **The fort has no wood source left: the surface is clear-cut and its
  saplings never grow up (run 478, fort harm, cause partly DF; owner Q43).**
  Faintbridges 179: 0 logs in reach, 34 out of reach (caverns), autochop 1
  accessible tree of 314, 327 harvested. Probe r478t/s: grown trees with a
  fort-group neighbour sit only in cavern pockets (z66-94) and the open
  cavern z113-117 (~640 grown, walk group 5, never connected); the surface
  (z162-168) holds 0 grown trees, 686 living saplings and 565 dead ones.
  Of the living: 544 have nothing on the tile, 69 stand on stockpile tiles
  (24 on pile 12496), 47 under buildings, 57 under items; grow_counter <
  50000 on 521 (young), ~87 past the ~3.5 months a sapling needs. Wiki Tree
  (v53.17): saplings don't mature on a tile with an item, building or
  stockpile, and heavy foot traffic kills them. Wood now comes only from
  caravans (trade already ranks logs first). The Daily wood orders are held
  (159), so no cancel churn. Not built: a protected tree patch (restricted
  traffic, no piles) or a cavern breach are both owner calls (Q43, Q23 said
  leave tree cutting as it is). Meanwhile nothing changes.

(168 CONFIRMED run 508: roof gun 13333 manned 6 of 8 raid samples, see
FIX_PLAN_DONE.md.)

157 CONFIRMED run 476 (shell whole through the 178-09 human siege), see
FIX_PLAN_DONE.md.

(Run 471 triage, noise/by design: (a) pit escapes: a goblin Master Lasher
released from its cage for pitting broke free at 177-01-12 and fought the
hauler; ~60 civilians cancelled jobs on seeing it, archers killed it within
a day, no own dead. 4 such escapes in ~400k gamelog lines (3 elf swordsmen,
1 goblin), a known DF behaviour (wiki Mass pitting); the wiki's lever is
animal hauling done by trained dwarves, not a squad at the pit (too many
dwarves stops pitting). Not worth a labor change at this rate. (b) 9
civilians stand at the 11 bolt throwers in peacetime (FireAtWill set by our
gun scripts, so the guns are manned when a raid comes, owner Q42); wiki
Siege engine: operators still break for food, drink and sleep. 4 of 182
citizens over 30000 thirst, none of them at a gun.)

156. **Surface projects built on top of finished ones: a bunker stands
  on the farm house roof (run 473, system conflict: dfai-bunker vs
  dfai-farmhouse via dfai-surface.reserved()).** Faintbridges: bunker 2
  (54-58,30-36, z165, facing West, engines 13296/13333) sits ON the farm
  house roof (house 50-59,29-37, z164-165). Its corner walls stand on
  54,30 and 54,36 z165, the operator tiles of side guns 11562 (resting North)
  and 11465 (resting South): in their own facing neither can be manned (DF
  turned them NE/SE, the only facings with a standable tile, r473f).
  Cause: reserved() read `p.x1` on dfai-projects entries, but add() stores
  `p.box = {x1,y1,z1,x2,y2,z2}`, so NO project box was ever reserved; and
  finished projects are pruned an hour after done, so a finished house had
  no reservation at all; bunker good_tile took any FLOOR, constructed roof
  floors included. Fix Lua (every fort): reserved() reads p.box (old p.x1
  kept as fallback) and adds the farm house box (site data `house`, z..z+1);
  bunker good_tile refuses CONSTRUCTION-material tiles. DEPLOYED surface md5
  7d467fcc, bunker 8181c6de (laptop match). Probe r473p: reserved boxes 4 ->
  6, a box holding the house floor 0 -> 1, taken(house west half) false ->
  true; `dfai-bunker find` = no site (3 built, cap). The live bunker stays
  (low harm: DF re-faced both guns). Done = the next bunker, refuse yard or
  surface mist site placed in any fort lies outside every project box and
  off constructed floors (check the new site against `reserved()` boxes).

154. **Holiday mood crew read raw glass as a rough gem (run 470, our bug:
  system not doing its job).** Faintbridges 176-10 (r470m/r470n): Stukos
  "Glazeripe" (fey) needed ROUGH mat_type 0; df-ai marked a fire agate vein
  (55,36,156) at 176-10-08, but Harvest Fest had parked every labor (0
  citizens with MINE) and dfai-holiday's `on_hand` counted 6 free raw glass
  lumps (mat 4/5) as suitable via isSuitableMaterial, so no miner was given
  MINE back. The dig waited for the party's end (thirst 24826 -> 30175; then
  dug within minutes, gem attached). Fix Lua: on_hand checks the job item's
  mat_type/mat_index first (as dfai-mood-shelter's suits() does). DEPLOYED
  md5 53e6452b (laptop match). Done = at the next mood during a holiday that
  lacks a made/dug item, status shows the mood line and the crew gets the
  labor. Not verified (holiday ended before deploy).

- **153** CONFIRMED run 474 and **150** (shelter half) CONFIRMED run 474,
  see FIX_PLAN_DONE.md; 150's zero shots continue as Open 158.

- **148** CONFIRMED run 463 (siege half: off for the 174-07 elf ambush at
  214312, on again at 217512 after the alert lifted), see FIX_PLAN_DONE.md.


- **144, 145, 146** CONFIRMED run 452 (r450 swapped 17:45; ~5 game months
  after: rota writes only on day 01, 0 dye or brew orders cut in the pass
  after placement, 4 one-unit barrel trims as barrels were used), see
  FIX_PLAN_DONE.md.
  Run 454 triage (145, noise): 170-04..171-01 logs ~60 dye holds + ~57
  releases, about one pair a day ("only 1 in reach" <-> "5-6 in reach
  again"): the running dye job's barrel is busy, so the rest of that
  barrel's dye is out of reach until it ends. The hold follows real state,
  logs only on change; its trims (18 in that span) that I sampled (r453e)
  hit orders placed days earlier, not in the pass after placement: working.
  Run 455 triage (lye hold, noise): ~1 soap-order hold/release pair a
  week in 171-02..05 ("none in reach (N on the map)"); r455l/w: only 2 lye
  items, one bucket still inside Ashery 11493 as a product (contained,
  use_mode 0, not in a job) waiting for a hauler. Fresh lye sits there
  until hauled, so "none in reach" is true; soap bars 53, soap orders
  complete (new order ids each time). No change.

- **139** CONFIRMED run 446 (rota churn 14 lines/day -> 1 in 8 days,
  jobless soldiers 27/60), see FIX_PLAN_DONE.md. Next swap window from
  ~17:45 (epoch >= 1798422330); r449 (items 144 + 145, stage-r449) is
  staged for it (run 449; supersedes stage-r447).

- **Swap done run 446 (11:45-11:48, autosave 3, ~0.5 game day lost to the
  swap save delay):** run 445
  REBUILT from HEAD 445d684 (no foreign uncommitted .cpp/.h): dll-keep/r445
  md5 93ba9d15 (pdb d206f598) = r442 (139 on-map rota) + 0d52f6e (mood
  rescue, string "could not carry any of" present). Staged with the
  laptop's helper dlls (md5 match) in C:/dfbuild/stage-r445: swap with
  `DFAI_PLUGIN_DIR=C:/dfbuild/stage-r445`, after checking
  `git diff --stat 445d684 HEAD -- '*.cpp' '*.h'` is still empty.

- **143** CONFIRMED run 445 (0 "Cut gems: Needs" in 16947 gamelog lines
  since the hold, was 42/20000), see FIX_PLAN_DONE.md.

- **134** CONFIRMED run 444 (0-1 "No water source" over autumn+winter 166),
  see FIX_PLAN_DONE.md.

- **141** CONFIRMED run 443 (Lor Rafum 166-07-14: fallback buy, "Traded 8
  stacks"), see FIX_PLAN_DONE.md.

- **141 (old notes). Caravans whose goods we never want get no trade at all (run 439,
  system not doing its job vs owner rule "trade with every caravan, they
  should leave happy").** Faintbridges df-ai.log: Lor Rafum's summer
  caravans 161-07-16 and 164-07-25 (and 162-07, no Traded line) logged
  "Scanning 100 goods ... We have 10947/11683 dorfbux ... Nothing we want
  and can afford from Lor Rafum; goods stay at the depot", no Requesting
  line (empty wish list), and its next arrival read trade sentiment
  "terrible"; the winter elven caravans traded every year (3x offers).
  Fix (C++ trade_manager.cpp PerformTradeExclusive): with an empty request,
  buy the trader good of highest perceived value we can pay 4x for, so the
  3x generosity path runs; log "[trade] Nothing on our wish list from X;
  buying one item anyway so they leave happy (worth N to them)". BUILT
  dll-keep/r439 md5 0179b366 (= r437 99c58583 + this; r437's items 134/139
  ride along), NOT swapped (window from ~05:45). Done = at the next Lor
  Rafum (summer 165) caravan: that log line, then "Traded N stacks" and
  "Adding N extra items"; later, its arrival sentiment better than
  "terrible". (Side, found same run: 64 of 97 civilians + 21 soldiers on
  BringItemToDepot right after an elven caravan's arrival, 183 marked: a
  game-day burst by the run-278 cap, so workshop probes then are void.)
  Run 441: r439 SWAPPED 05:45-05:48 (dll+pdb md5 0179b366/475c4421 match,
  autosave 2 loaded, no game time lost, Planning complete 11 -> 11, no new
  crashlog). Lor Rafum sent NO caravan in summer 165 (last df-ai.log
  mention 164-07-25; the old dll was still in then), so the test waits for
  their next one (summer 166). If they never come back after 'terrible',
  verify on the next caravan of any civ whose wish list is empty.

- **140** CONFIRMED run 439 (orders held; the rest is DF's auto_loom), see
  FIX_PLAN_DONE.md.

- **134 (old notes). "No water source" (Fill pond / Give water / Clean patient) all
  autumn-winter-spring once the surface wells freeze (run 437).**
  Faintbridges, gamelog per season (probe r437q): spring+summer 163 0 in
  62626 lines; autumn 163 35 (34 Fill pond); winter 163 111 (54 Fill pond,
  26 Give water, 22 Clean patient); spring 164 so far 70 in 11314 (42/7/12).
  The 3 surface wells (85-90,2-4,164) read "no water below" (frozen column)
  from autumn on; the 4 stacked shaft wells 42,31,120-123 stay 7/7. Job trace
  (r437t, 25-tick steps): a bucket job walks to its BUCKET first (bucket
  piles 28-34,9-79,155-162), then to a well, then to the target; the cancel
  reports sit at the bucket piles. Wells sampled every 5 ticks (r437s): two
  stacked wells busy at once in 54 of 287 samples, so they do work in
  parallel. 8 irrigation ponds keep_filled (cap 2 per deep well = 8 for 4
  wells; summer had 10 for 7 wells with 0 cancels). Likely cause: too many
  bucket jobs per well once 3 freeze. Fix (C++ plan_construct.cpp
  monitor_farm_irrigation): irrigation cap 1 pond per deep water point
  (was 2). BUILT dll-keep/r437 md5 99c58583 (= r436 + this), NOT swapped
  (window from ~05:45). Done = after the swap, keep_filled ponds <= 4 here
  and No water source per 2000 gamelog lines well under ~13 (spring 164
  rate) while the surface wells stay frozen; Give water/Clean patient part
  falls too. Side note: water source zone 13479 (1x1, 57,33,113) is active
  on a WALL tile inside the cavern lake, walk group 0 (creator unknown, not
  df-ai's finder this fort); dfai-hospital-water counts it wet (water next
  to it). Not shown to cause cancels; leave.
  Run 441: in with the r439 swap (05:48, 165-361698, late winter). Before:
  0 'No water source' in the last 20000 gamelog lines (gamelog byte
  1806122975), so this winter's rate was already low on the old dll.
  After: 4 of 75 pond zones keep_filled (cap 1 per deep well, as built).
  Done = the cancel rate stays near 0 through spring 166 and next winter.
  Run 443 (166-269039, just into autumn): 1 'No water source' in the last
  20000 gamelog lines (a Fill pond). Waits for winter 166.
  Run 444 (167-21499, early spring): CONFIRMED, see FIX_PLAN_DONE.md.

- **139. Workshops idle under all-year training (run 434; owner Q41 answered
  run 435: "anyone available ... stop limiting dwarves").** Run 435 probes
  (probes r435w/p/j/s, Faintbridges 162-402k..163-4.7k): 128 citizens = 60
  soldiers + 60 adult civilians + 8 kids; every adult holds BREWER, MILLER,
  LYE_MAKING, WEAVER etc. (work details: only Miners/Woodcutters/Hunters/
  Fishers are only-selected); 0 of 80 workshops have a profile limit;
  43 hold a job, 11 first jobs worked; soldiers 48-51 of 60 jobless in 4
  snapshots, every squad's month order trainst min_count 10 = whole squad.
  Fix (C++ population_military.cpp schedule_training + config train_share,
  default 50): with train_all_year each training order's min_count = max(2,
  ceil(occupied * share / 100)), guard orders unchanged; log "[MILITARY]
  squad N: X of Y soldiers train each month, the rest work". BUILT
  dll-keep/r435 md5 6e4b57de (= r433 lye hold + this), NOT swapped (window
  ~23:42). Baseline: gamelog byte 1781740206; soldiers jobless 48-51/60;
  workshop first jobs worked 11/43. Done = after the swap soldiers with a
  civilian job rise (jobless well under 50) and brew/mill completions per
  half-year climb back toward run 434's 160 level (214/152). Unknown (wiki
  Scheduling): high-discipline soldiers off order may still drill instead
  of working; count it.
  Run 436: r435 SWAPPED 23:42-23:46 (md5 6e4b57de match, Planning complete
  count 11 -> 11, no new crashlog); df-ai logged "5 of 10 soldiers train
  each month" for all 17 squads at 163-08-03. But soldiers stayed jobless
  50/53/50/50 of 60 in 4 snapshots: min_count frees NOBODY, because DF puts
  every position on the order (`month[m].order_assignments[pos]
  .assigned_order_idx` = 0 for all 10). Live test squad 170 month 7:
  positions 5-9 set to -1 -> within ~4000 ticks all 5 took civilian jobs
  (MakeLye, ConstructSlab, CustomReaction, HarvestPlants, FillPond) and the
  other 5 began training activities; DF kept the -1s across the month 7->8
  change. Fix (C++ schedule_training, BUILT dll-keep/r436 md5 cf1db4d7, NOT
  swapped, window from ~05:45): every train month, the k-th filled position
  trains if (k + m) % n < trainers, else -1 (rotates monthly); log
  "[MILITARY] squad N ...: X month place(s) freed for work, Y set to train".
  Interim hand replica on every squad (probes/r436/r436r.lua set: 334
  freed, 173 set to train; dry run after = 0), so after the swap the code
  should log nothing for these squads. First post-change sample was void: a
  1-goblin battle stations 163-09-06..08 put 44 jobless soldiers in
  Conflict activities. Done = in peace, jobless soldiers well under 50 of
  60 and workshop completions per half-year back toward 160's 214/152.
  Run 436 after the stand-down (163-280584..283459, 4 snapshots): soldiers
  jobless 26/26/27/28 of 60 (was 48-53), with ConstructCoffin, CutGems,
  MillPlants, MakePotashFromAsh, DyeCloth, MakeCheese, HarvestPlants among
  their jobs; adult civilians idle 2. Hand replica works; still waiting for
  the C++ swap and for the half-year completion counts.
  Run 437 (164-42724, after a 1-goblin stand-down 01-15): soldiers jobless
  32 of 60 (hand replica holds); the next swap is dll-keep/r437 (= r436 +
  item 134). Gamelog completions since byte 1781740206: 152 (dye 28, rock
  coffin 18, pig iron 9, steel 8, soap 8, brew 6).
  Run 441: C++ version installed (r439 swap 05:48). Its first pass at
  165-11-23 logged 'N month place(s) freed for work, 1 set to train' for
  every squad, mostly 0-1 freed (the hand replica already matched), so the
  code acts. Soldiers jobless 23/60 just before, 25/60 after. Still to
  read: completions per half-year from byte 1806122975.
  Run 442 (166-118k..126k, Spring Break holiday: workshop counts void):
  the C++ rotation FIGHTS DF daily. Every game day all 17 squads log
  "0-1 freed, 1 set to train" (116 lines per squad in 4000 df-ai.log
  lines). Probes r442p/q (all 12 months, 10 samples): 0 mismatches between
  passes except right after each day start (123669, 126029: 18 each), all
  in the CURRENT month: DF sets the off-map captain's place (pos 0, the Q7
  "has returned" loop; 13 squads have one) to -1 and puts one present
  member on the order to keep min_count, then df-ai flips both back.
  Fix (C++ schedule_training): count and rotate only soldiers on the map
  (position_unit_on_map); absent soldiers' places are left to DF. BUILT
  dll-keep/r442 md5 a6d233c3 (= r439 + ff2f7ad moods + this), NOT swapped
  (window from ~11:45). Done = after the swap no "set to train" lines on
  ordinary days (only at month or membership changes).

- **137. CONFIRMED run 436, moved to FIX_PLAN_DONE.md.** df-ai's one-time soap orders had no lye hold (run 433, system not
  doing its job).** Faintbridges 161-12: #4378 MAKE_SOAP_FROM_TALLOW (3 of 5
  left, active) with 0 LYE items on the map cancelled "Make soap from tallow:
  Needs lye-containing item" 39 times in 20000 gamelog lines (2nd cancel).
  Fix (C++, stocks_forge.cpp input_holds): hold "lye that isn't frozen"
  (LIQUID_MISC, mat LYE; needs = a CustomReaction whose reagent is LYE
  liquid; matches = unfrozen lye in a container no building holds; count_all
  since DF counts frozen lye too). Built r433 (dll-keep/r433 md5 4c87bc45),
  NOT swapped (6 h rule: window from ~23:42; run 435: swap r435 instead,
  which = r433 + item 139). Interim hand hold on #4378 (the
  exact condition, AtLeast LIQUID_MISC mat 11 = 127, inactive) at 162-7649;
  the new code adopts it. Probe: 0 "Needs lye-containing" from gamelog byte
  1777575983 (2 jobs already posted cancel once), and after the swap a
  df-ai.log hold line naming "lye that isn't frozen".

- **130. Mood release vs caged-invader stripping (run 422, system conflict:
  population_mood.cpp item scan vs Population::update_caged).** Faintbridges
  153-12-20..27: update_caged logged "pop: marked item serpentine blocks for
  dumping" 412 times (14 blocks in a caged goblin's pack, every pass) and the
  mood helper "[MOOD] released 14 forbidden/dumped item(s) for Udib Monomezar,
  Leatherworker: BLOCKS of rock" 30 times: the mood's first item loop counted
  items CARRIED BY A UNIT as usable and cleared their dump mark (its carry-in
  loop already skipped them), so the goblin's strip never finished and the
  blocks shortfall was hidden from the blocks handler. The mood ended by
  itself (octopus leather quiver). Fix C++ population_mood.cpp: the first loop
  skips `in_inventory && getHolderUnit` items. BUILT dll-keep/r422 md5
  46ca251e (= r421 03bb777d + this; carries 129), SWAPPED run 425 10:30-10:33
  (dll+pdb md5 match, autosave 1 loaded, no crashlog). Was: NOT swapped (window after
  10:30). Done = at the next mood whose item a caged invader carries, no
  "[MOOD] released" line alternating with "pop: marked item ... for dumping"
  for that kind (probe: probes/r422/r422a.sh digit tail).
  Run 427: one mood since the swap (Bootelbow, 157-11-28..158-01-01) logged
  15 "[MOOD] released" lines (blocks, wood, bone, boulders) and 0 "marked
  item ... for dumping" lines for those kinds (the dump marks were caged
  goblins' clothes and weapons), so no churn, but its items were not in a
  caged carrier's pack: still waiting for that case.

- **Swap note (run 415): dll-keep/r414 md5 05066fd7 (items 119, 120, 121,
  122) was SWAPPED 22:27-22:30 (autosave 1, Planning complete count
  unchanged, no new crashlog, clock running). Each item below still waits
  for its own probe or event.**

- **123. The owner's Daily brew-from-fruit order posted jobs with no fruit
  in reach (run 415, Lua hold DEPLOYED md5 1547bf60).** Probe: count "Brew
  drink from fruit: Needs unrotten fermentable" per 2000 gamelog lines while
  drink < 100, and `dfai-standing-orders status` brew line / "[dfai-standing-
  orders] nothing to brew in reach, holding" in the console log. Before: 417
  in 20000 lines (bursts up to 224 per 2000). Full notes in Open 123.

- **122. A hostile human of a caravan at peace killed dwarves out past the
  15-tile home box and df-ai did nothing (run 413 found, run 414 cause).**
  122. **Two human caravan guards killed 3 dwarves (run 413, fort harm, cause
  not found).** Faintbridges 145-05-07..09: the Belrokdur caravan (civ 36,
  The Scorching Empire, at Peace with us) announced "leaving soon"; ~130
  gamelog lines later its lasher Uda and pikeman Apup attacked a trapper
  training a "Stray Gray Langur" and a miner on a dump job, then killed
  Endok (Trapper), Inod (Miner) and Lokum (Axedwarf). df-ai reacted as
  built (dangerous creature -> squads, civilian alert, muster, both killed).
  No war-office raid (log empty), no df-ai trade line that visit. Leads,
  unproven: the langur was the caravan's animal (taming/caging it?), or a
  dump job touching caravan goods. Probe at the next caravan: caravan
  animals vs our cage traps/train jobs, dump-marked items with flags.trader.
  Run 414: it happened again. Faintbridges 146: Tod Gisudidde, a human
  swordsman (hf 6041, member of civ 36 The Scorching Empire, at peace, and of
  its site government 52), came with the next Belrokdur caravan; 25 gamelog
  lines after the arrival our messenger cancelled "Harvest plants:
  Interrupted by a human swordsman". He killed Ineth Uzolamud (captain of the
  guard, 146-140910, at 85,9,164 outside), a wild gray langur and Unul
  Shakethkib (Miner, 159042, at 48,53,164 outside), then left with the
  "stuck merchants". df-ai.log has NO line naming him (no order, no alert),
  while 145's pikeman at 81,20,165 got "dangerous creature close to ...:
  every squad at home". Cause: tag_enemies' stay-home branch (military.cpp
  `target_at_home`: indoors, inside the wall, or within 15 tiles / 3 z of
  the entrance; muster point 82,34,165): 85,9 is 25 north, 48,53 is 34 west,
  so the cancel branch ran (silent: no order to cancel), close_threat was
  never reached, and no civilian alert came either (invaders_far counts only
  raiders). Why the guards turn hostile is still unknown. Fix (C++):
  `defending_citizens` - a sapient (CAN_LEARN) non-raider in a lethal fight
  with a citizen (`is_attacking_citizen`) within 50 tiles / 8 z of the gate
  skips the stay-home cancel, so close_threat gives every home squad + the
  civilian alert; keep test: already on a kill list in that box with a
  citizen within 20. Wildlife keeps the old rule. `ai threats` prints
  "attacking our dwarves (fought past the home box)". BUILT dll-keep/r414
  md5 05066fd7 (= r413 + this), NOT swapped (window after 22:27). Verify at
  the next hostile non-raider attacking a dwarf out past the box: a
  "dangerous creature close to" line for it and squads' kill lists naming
  it; trigger untested until then. Also: Deduk (Scholar) died of thirst
  146-192164 at 43,60,113 after "missing for a week" (cavern level,
  crundles), separate.

- **119. Food stockpiles hoarded the empty barrels while the fort died of
  thirst (run 411, system conflict: Population::stockpile_containers vs
  brewing / Stocks' empty-barrel hold). LOSS: 24 dwarves of Faintbridges
  died of THIRST 143-09-22..11-28, none wounded or a patient (r411d).** The
  map has no reachable water (item 117), migrants took the fort 15 -> 38 in
  143, drink fell 199 -> 0 (history.json 16:35-17:21). df-ai.log all
  autumn: "held 1 order(s) that need an empty barrel or pot: only 1-3 in
  reach (50 on the map)". Live after (r411b/r411p): 20 of 29 empty barrels
  CLAIMED as next container by 20 of the 24 barrel-taking food piles
  (stockpile_containers gives every non-showcase food pile a barrel per
  tile, and DF claims one empty ahead per pile), 6 free; 148 brewable
  plants, 226 logs, 2 stills. Lever test (r411t): pile 10257 max_barrels
  3 -> 0 freed its claimed barrel within 50 ticks; df-ai's next daily pass
  set it back to 3 and the barrel was re-claimed (self-reverting). Fix C++
  stockpile_containers: while drinks < 3 per citizen, food piles that take
  no drinks get max_barrels 0; back to a barrel per tile at 5 per citizen
  (log "[STOCKS] drinks low ... keep no barrels" / "drinks back up");
  drink piles untouched. BUILT dll-keep/r411 md5 dd5b92eb, NOT swapped
  (window after 22:27). Verify after the swap at the next drink dip: the
  log line, claimed empty barrels near 0, brew orders no longer held for
  barrels, drinks rising. No owner ping (3 today).
  Run 412: the next swap is dll-keep/r412 (r411 + item 120).

- **121. A stale one-gem cut order blocked all gem cutting (run 413,
  system not doing its job, C++).** Faintbridges 146: one-time order #730
  "Cut rose quartz" 1/6 left, 0 rough rose quartz on the map; its job posts
  daily and cancels "Cut rose quartz: Needs gem rough rose quartzes" (27 of
  the last 3000 gamelog lines), and Stocks::queue_use_gems places no gem
  order while ANY one-time CutGems order is open, so ~200 other rough gems
  (33 kinds, all in reach) wait; 143-08-21 a mood's gem cutting logged
  "there is already a manager order to cut gems: Cut green jade (1
  remaining)" three times. Fix: Stocks::trim_gem_orders (end of
  hold_input_orders) cuts one-time single-gem orders, oldest first, to the
  rough gems of that kind in the fort group (free or in a job); 0-left
  orders are retired by the runaway pass. BUILT dll-keep/r413 md5 b8220672
  (= r412 + this), NOT swapped (window after 22:27). Probe r413g.lua
  (rough per kind, CutGems orders/jobs). Verify after the swap: df-ai.log
  "trimmed gem orders ... #730 ... 1 -> 0", order 730 gone, 0 "Cut rose
  quartz" cancels, and a new CutGems order for a gem in stock.
  Run 417 (149-229924): order 730 is gone and 0 "Cut rose quartz" cancels
  in the last 6000 gamelog lines, a new one-time CutGems #1776 (11 left,
  mat 0:40) is open; but df-ai.log has NO "trimmed gem orders" line, so
  730 left some other way: still waiting for the trim to be seen.

- **117. New forts embark beside the river, not in the middle of its tile
  (run 409, system not doing its job).** Sculpturebells fell 141 (14:19);
  the auto new fort (after a crash at 14:21, two aquifer rejects) embarked
  Faintbridges at region tile (17,23) offset (7,7). The tile scored +200 for
  a river, but DF's midmap rivers there run only through mid tiles x 0-5:
  the fort has NO surface water (0 water, 0 ice from the surface down to
  z94; the only water is a 693-tile cavern lake at z113, citizens at z156).
  Fix (new_fort.py, deployed to the laptop, md5 5a07f305; the supervisor
  imports it at the next fort change): PLACE_LUA flags each placement wet
  from `rivers_vertical/horizontal.active`, placements() tries wet all-land
  placements first and skips a dry finder match when a wet one exists.
  Tested: the live (17,23) details give 31 wet placements, picks
  (2,7),(3,8),(5,4),(3,5) vs (7,7) before; dry/old-format input unchanged.
  Verify at the next embark: log line "has a river or brook on N
  placements" and surface water tiles > 0 on the new map. Faintbridges
  itself keeps the cavern lake as its only water (Q38-style risk; watch
  thirst and the well/tank helpers there).


- (Swap run 405 / items 101 standable zone tile, 113, 114, 115: CONFIRMED
  run 406, see FIX_PLAN_DONE.md.)

- **Siege 141 (run 408, LOSS, not a fix item):** The Tool of Coincidence
  (civ 44) again, "preparing to lay siege. They seek a parley!" (left
  unanswered, Q37), alert + battle stations 141-02-18, "600 ticks to gather:
  every squad attacks" 02-19 (item 97 rule as built). 156 own deaths in 141
  by 141-156398 (mostly STRUCK_DOWN/BLEED by legendary swords/hammer
  masters at z162-168; 12+ THIRST: wells dry, Q38), citizens 158 -> 18 within
  the run; 43 invaders left (4 inside Safety, 39 at the gate z165-168).
  auto_new_fort is true on the game PC, so the supervisor retires the fort
  when citizens reach 0. No code change: owner Q24/Q37 stance.

- **Siege 139-05 (run 403, LOSS, not a fix item):** The Tool of
  Coincidence (dwarf civ 44, which raided us in 137 too) sieged with 28
  ("70 soldiers against 28 invaders"), asked for a parley that df-ai's
  petition code leaves unanswered ("answering parley petitions is not
  supported yet"); gather 600 ticks then all attack (item 97 rule worked as
  built); 66 of ours died 139-141945..151475 (20 recruits, 12 wrestlers,
  11 marksdwarves), 25 of theirs. 93 soldiers now, 58 armed. Parley = owner
  Q37.

- **83 / Q36 / Q38 water (run 406): the sealed tank is nearly dry** (3 wet
  tiles, sum 4 at 140-275289); 3 more died of thirst in 140 (Kadol
  Boundtreaty 198880, Meng Craftedwound 243190, Kogan Carnalpaddled 260825),
  Give water NWS 205 per 2251 lines. Waits for owner Q38.
  Run 407 (141-23k): 2 more dead late 140: Nil Manorpondered thirst
  140-12-02, Etur Cryptswamp infection 140-12-23; tank 3 tiles sum 3; Give
  water NWS 380 of the newest 3000 lines; patient Olin Locunurvad at thirst
  71659 (no ping: 3 today).
  Run 401 text: the sealed tank was FULL again.** Run 400's
  plan stalled 4 game months at "deepen: 8 of 8 tiles to go" while 6 more
  wounded died of thirst (138-10..11): the stair dug down drained the
  tank's last 8 units into its one tile (57,5,120 7/7), so nobody could
  walk down to dig; df-ai's C++ setup_natural_water_source then zoned that
  flooded stair foot (WaterSource 9833, no standable tile) and irrigation
  read it as 7/7 deep; and old floodguard bars 9608 on 58,5,122 cut the
  walkway to the tunnel's standing tile (59,6 in group 199, not 12).
  Fix Lua dfai-wellshaft (md5 619b050d, laptop match): deepen only when
  the tank holds < 4 units; a flooded stair foot drops the deepening and
  its marks (-> tunnel); sump_guard covers the deepened level and takes
  foreign bars/hatches/doors off the tank walkway. Live: deepening dropped
  (8 marks), zone 9833 removed, bars 9608 down, tunnel 60,6 dug in ~3 min,
  61,6 smoothed + carved at 139-01; tank z121 7/7 x9, z122 1-2/7, well
  9550 "water 1/7 at level 122, usable". C++ (plan.cpp standable zone
  tile) BUILT dll-keep/r401 md5 1ef4988a (= r399 + this) = next swap
  (after ~10:05). Verify: Give water / Clean patient "No water source"
  per 1000 gamelog lines after byte 1757179670 (before: 510 + 87 per
  3000), no thirst deaths, no new WaterSource zone inside the tank box
  (zone churn until the swap: the guard removes it, C++ re-makes it
  every ~12000 frames while it finds no water).
  Run 402 (139-128759): Give water "No water source" 2 and Clean patient 0
  in 2357 lines after byte 1757179670 (was 510 + 87 per 3000), 0 deaths
  in 139, 0 wounded down. But the tank is NOT refilled: its water body is
  11 wet tiles (flood fill r402f), sum 60 (63 at 139-01): the pocket gave
  its water once, nothing flows in, and irrigation drains it (item 113).
  Run 403 (139-257098): tank body 10 wet tiles, sum 31 (60 at run 402), ponds
  5307/5321 keep_filled false already (irrigation held "under 5/7" at
  139-06-28), so the siege's wounded drinking is the likely draw (not
  probed). Give water NWS 39 + Clean 7 in 11573 lines after byte 1757179670
  (34 in the newest 3000). At this rate the tank is dry in ~a season:
  topup_step should fire again when it is under 4 units; check it does.


- (Swap run 400 / items 106 + 112: CONFIRMED run 402, see FIX_PLAN_DONE.md.)

- **Swap run 390 (15:19-15:22): dll-keep/r387 md5 ed9229da installed**
  (items 105 irrigation well-bar streak, 104 C++ bag-on-a-workshop rule),
  staged C:/dfbuild/stage-r387 with the installed helper dlls; loaded the
  swap's autosave 2, last Planning complete line unchanged (3968323), no new
  crashlog, clock 134-86650 -> 88850. Gamelog baseline byte 1754986225
  (before the swap). Acting: "held/released 14 order(s) that need dye out of
  a busy barrel" flips every 1-3 game days (31 in reach vs none; watch for
  churn); Dye cloth 4 in the first 1298 lines. 105: no "deep enough again"
  line yet. Give water: No water source 455 in those 1298 lines (Q32/83).
  Next swap after ~21:20.
  Run 391 (5752 lines after that byte): 105 CONFIRMED (Done). 104 Dye
  cloth 18 (3.1/1000, not under 2); the C++ hold flips held/released 10
  orders every 1-2 game days ("30 in reach again" at :0150, "none in reach"
  at :0750: one barrel going in and out of haul jobs). Stays Waiting; if
  still >2/1000 next run, add hysteresis (release only after N checks).

- **Swap run 385 (09:15-09:18): dll-keep/r384 md5 4dca7a72 installed**
  (items 103 C++ half, 104), staged C:/dfbuild/stage-r384 with the installed
  helper dlls; loaded the swap's autosave 2, Planning complete stayed 10, no
  new crashlog, clock 132-53103 -> 55239 (no time lost). Acting at 132-02-18:
  "released 1 held order(s) that need dye out of a busy barrel: 1 in reach
  again" (104). Gamelog baseline byte 1753096228 (before the swap). Next
  swap after ~15:18. Previous dll r380 kept.
  Run 386 (132-219698, 2398 gamelog lines after that byte): 104 Dye cloth
  11 (4.6 per 1000, was ~7; target ~2), the hold flips held/released every
  1-2 game days ("only 1 in reach" / "8 in reach"); 103 Drop-off 33, 27 of
  them at bytes 1753120000-1753160000 (before the 8-entry opens log), 6
  since, last 8 drops fl 0-1. Both stay Waiting. NEXT SWAP: dll-keep/r387
  md5 ed9229da (= r386 53f2b329 + item 104's bag-on-a-workshop rule).
  Run 387 (133-25759, 5931 lines after that byte): 104 Dye cloth 39 (6.6 per
  1000: NOT better), 103 Drop-off 126 (51 in one burst at ~1753320000, before
  the pit's opens log; 8 logged drops since all fl 0-2).
  Run 388 (133-185256, 7217 lines after byte 1753521546): 104 Dye cloth 20
  (2.8/1000, down from 6.6 with the Lua Daily hold alone; the C++ half
  waits for the r387 swap). 103 Drop-off 182 (25/1000, NOT better: 178 are
  "Dump item", in bursts of 26-35 per 100 lines at lines ~6000-6500; pit
  status "last drop: 49 items, 4 dump trip(s) cut short"). 103 has passed
  its ~24 h: next run reopen it with the burst-time pit log read first.

- **105. CONFIRMED run 391, moved to FIX_PLAN_DONE.md (0 false
  "deep enough again" in ~6 game months after the r387 swap).** Old text:
  Irrigation released on a splash: bucket_water_available counted
  ANY water (1/7+) in a WaterSource zone as "deep" (run 386, system
  conflict: irrigation vs the patients' water; C++ BUILT
  C:/dfbuild/dll-keep/r386 md5 53f2b329 = r384 + this, NOT swapped, window
  after ~15:18).** Sculpturebells 132: "irrigation: deep enough again"
  8 times in 6 game months while the well tile 65,17,122 read 2/7 or 3/7 in
  every one of 55 samples (10 ticks apart; 3/7 = wet in 27%) and the
  only wells are those four; in the 06-25..07-04 release window "Fill pond:
  No water source" 131 in 2398 gamelog lines (all in that window), beside
  "Give water: No water source" 101 and 5 thirst deaths in hospital beds
  this year. The only other path to "deep" is a WaterSource zone with any
  water: 3787 (21-27,69-75,158, old meeting hall over hatches/open space)
  and 9270 (1 tile 78,42,169, open space over a statue at 168, ringed by
  the 4 surface mist pumps at 169). Sampler r386s (every 100 ticks): zone
  9270 held water in 8 of 59 samples, up to 7/7 (the mist's spray, in one
  burst), 3787 in 0; the well tile 2/7 x44, 3/7 x15. Fix
  (plan_construct.cpp): a zone counts deep only with a tile at the well bar
  (5/7 to start, 4/7 to keep) at 5 checks in a row (~5 game days; all 8
  wet samples fell in the first 38, i.e. bursts); the "deep enough again" line now names its
  source (zone or well, depth, tile, streak). Verify after the swap: no
  "deep enough again" while the wells read under 5/7 (or the line names a
  real lasting source), and 0 Fill pond cancels outside such windows.

- **Water emergency (run 385, Q32 urgent, owner pinged; run 386 CORRECTION:
  run 385 counted 2 thirst deaths, the year had 5 by its end, and pinged
  again):** 132 thirst deaths, all in hospital beds (r386d): Etur
  Manorchanted 01-17 (MeetingHall 4169, 80,59,132), Kogan Paperblow 01-25
  (4923), Reg Dearthmirror 02-10 (3736), Ral Bronzeamuses 02-20 (4980),
  Olon Alliedwind 03-03 (4980); plus Unib Lancedices 131-12-04. At
  132-219698 one patient left (Onget, rq_cleaning, thirst 39832 -> 5345
  later: he got water while the well tile sloshed to 3/7).
  Earlier text: the lake tile
  under the 4 low wells (65,17,122) is 2/7 (63,10,122 is 7/7), so the wells
  are dry; Unib Lancedices (Blacksmith) died of thirst in a hospital bed
  (MeetingHall 4980, hospital location 12) 131-12-04 after "missing for a
  week"; at 132-~53000 7 resting patients, thirst 15k-69k (3 over 63k).
  Give water: No water source 309 in 8507 gamelog lines. Probes r385c (patients),
  r385w (water under the wells). Nothing built until Q32. After the ping:
  Ral Bronzeamuses (Planter, same hospital bed 47,29,164) died of thirst
  132-02-20; at 132-63674 3 patients left resting, one at thirst 69035.

- **104. (Run 385: SWAPPED in r384; the hold logged its first release at
  132-02-18; before-count 60 Dye cloth cancels in 8507 lines after byte
  1752453442 (~7 per 1000); 0 in the first 136 lines after byte 1753096228.
  Verify: under ~2 per 1000 over a few thousand lines.)
  "Dye cloth: Needs unrotten dye item" ~16 per 1000 gamelog lines
  with 22-24 free dyes (run 384, system not doing its job; C++ BUILT in
  r384, not swapped).** Sculpturebells 131: 47 cancels in 4821 lines after
  byte 1752223983 (82/85/86 per 5000 in older slices), cancellers anyone with
  the dyer labor (bone doctor 16, engraver 11). Orders: df-ai one-time #6303
  (7/26) and #6331 (21/21) + the owner's Daily #43. Cause (r384f/g/j): 23 of
  24 dyes lie in bags inside ONE barrel (105674, 52-56 bags) on food pile
  4401 (1x3, 3 barrels); a StoreItemInBarrel of another bag holds that
  barrel 900+ ticks (hauler 24-40 tiles off), in a job in 20 of 24 samples,
  and DF takes nothing out of a container in a job. Fix (stocks_forge.cpp):
  input hold "dye out of a busy barrel" on DyeCloth one-time orders,
  `takeable_dye` = IS_DYE powder, unrotten, not forbidden/trader, no
  container on the way out in a job/forbidden; condition counts every
  POWDER_MISC (+100 headroom). Lua replica r384r (8 samples / 450 ticks):
  takeable 0, 0, 1, 1, 1, 1, 22, 22 -> hold twice, then trim to 1, then
  release. Verify after the swap: "held/released ... dye out of a busy
  barrel" lines, Dye cloth cancels per 1000 lines after the swap's byte
  under ~5 while dyed cloth still gets made. Owner's Daily #43 not covered
  (dfai-standing-orders; add there if its jobs still cancel).
  Run 387 FAILED as built (39 cancels in 5931 lines, 6.6/1000): (1) the live
  DyeCloth job belonged to the OWNER'S Daily #43 ("dyed cloth", gate AtLeast
  3 dye), which the C++ hold never touches; (2) the C++ count read 3-5 dyes
  "in reach again" daily that lie in BAGS ON QUERNS (fresh mill output,
  holder = workshop; r387e: 12 dyes = 8 in busy barrel 105674 + 4 in bags on
  3 querns and the dyer's shop), so df-ai's one-time orders were released for
  dye no dyer takes. Fix: Lua dfai-standing-orders dye hold for #43
  (dyes_free = takeable_dye + walk group + no container on a workshop; hold
  <= 2, release >= 4; `dfai-standing-orders dyes` dry run), DEPLOYED md5
  2e831888 (laptop match), held at once ("only 0 takeable dye(s), holding:
  dyed cloth"); C++ takeable_dye also rejects a container held by a building,
  BUILT dll-keep/r387 md5 ed9229da, waits for the swap. Baseline gamelog byte
  1753521546. Verify: Dye cloth cancels after that byte under ~2 per 1000,
  and dyed cloth still made when dye is free (#43 released lines).
  Run 389 (16305 lines after byte 1753521546): Dye cloth 35 (2.1 per 1000,
  from 6.6), only 2 in the newest 3000 (0.7/1000): the Lua Daily hold works.
  Stays Waiting only for the C++ half (r387 swap, after ~15:18).

- **Swap run 381 (03:11-03:14):** dll-keep/r380 md5 bdb1d707 installed
  (items 97, 99, 100, 101), staged in C:/dfbuild/stage-r380 with the
  installed helper dlls; loaded the swap's own autosave 3, Planning complete
  stayed 10, no new crashlog, clock 130-59599 -> 75899. Acting at 130-02-24
  (first game day): "held 1 order(s) that need milk in a container: none in
  reach (549 on the map)" (101), "held 3 mill order(s): none of their plant
  free in reach (dimple cup plant, hide root plant)" (99), "[WATER]
  irrigation held: the well water is too shallow to share (under 5/7)"
  (100). Gamelog baseline byte 1751192940 (before the swap; 6000-line
  before counts: Fill pond 642, sanreb head 193, Mill hide root 185, cheese
  166, Give water 68). 97 waits for a raid. Previous dll r375 kept.

- **Swap run 376 (20:56-21:01, owner Q35 struck the invaders/beasts swap
  rule):** dll-keep/r375 md5 cf9ed841 installed (items 89, 92, 95, 96;
  pdb copied by hand after a "busy" failure, swap-plugin.sh now retries).
  Planning complete stayed 10, no new crashlog, clock ran on. Seen acting
  within ~10 game days: 89 "[WATER] irrigation held: ... Echocankers ... near
  the water of the well at (65, 17, 129)" (keep_filled ponds 0 of 76);
  92 df-ai MakeAmmo orders #5772 (3) and #5773 (11, 6 done), the first metal
  bolt orders in years (bolts in quivers 281 -> 123 at the probe: training
  use; recheck). 96: no dismiss line yet (14 game days). Previous dll kept
  as dll-keep/r335 (fetched back from the laptop).

- **103. (Run 389: REOPENED, see Open 103: 29 Drop-off cancels per 1000
  lines, last drop 127 items / 57 trips cut short.) (Run 384: GOOD SO FAR. Last 8 drops (131-201949..254790) all
  drained first (dr 5-30), fl 2,2,0,0,1,1,0,2 = 8, and exactly 8 Drop-off
  cancels in the 814 gamelog lines after byte 1752453442 (~10 per 1000, was
  27); 0 drains given up under the new code (no drain_abort_last). Since
  byte 1752223983: 92 in 4821 (19 per 1000), 45 of them in ONE burst at
  ~1752320000-1752340000 whose drop rolled off the 8-entry `opens` log
  (cause unseen: a DRAIN_MAX drop on many?). Still waits for the C++ half
  (now in r384) and a big wave.)
  (Run 383: FAILED as built, reworked. Drop-off cancels ROSE to 291
  in 10609 gamelog lines after byte 1751303221 (27 per 1000; 96 in the
  newest 1500), each burst at a drop: fl 60 -> 61 cancels, fl 71 -> 83,
  fl 88 -> 88. 14 of 16 drains were given up: a 550-tick drain squeezed into
  one game-day window can't land a big wave. Live drain test (r383t, zone off
  with 45 trips out): 26 left after 1285 ticks, 8 after 1416, 2 after 2405,
  1 stuck carrier never landed; crossing 3 day starts unmarked only 1 rotten
  item each. Lua dfai-pit md5 838ba575 (deployed, laptop match): no day
  window, DRAIN_MAX 2400, drop at 0 trips, or after 1200 ticks at <= 2 trips,
  or at the end with <= 2 carrying; a drain kept in site data over a reload
  restarts its check chain. Second change the same run (md5 e2d1c31d): a
  2400-tick drain was given up with >2 still carrying and the blind drop at
  the hold cap then cut 33, so at DRAIN_MAX it now drops on whatever is left
  (only someone at the hatch / in the chute holds it, 300 ticks more; the
  status line names a given-up drain's reason). Pitfall: a dfhack.timeout
  chain from the OLD script survives a deploy (abort 17 came from it).
  First drains under it (131-115215 / 120440): dr 5 fl 1, dr 1 fl 0;
  Drop-off cancels 1 in the 728 gamelog lines after byte 1752223983 (smaller
  loads than the wave: 25 and 7 items).
  C++ (dll-keep/r383 md5 5902784c, = r380 + this,
  next swap after ~09:15): Lua `set_dump_drain(zone, ticks)` makes
  fort_has_dump_zone count the drained zone, so dump_rotten doesn't unmark
  meanwhile (the Lua calls it when the plugin has it). Verify: new `opens`
  entries with dr set and fl <= 2, Drop-off cancels per 1000 gamelog lines
  after byte 1752064160 well under 27.)
  The refuse chute's hatch opened on dump trips in flight: "Dump
  item: Drop-off inaccessible" 65 of 1583 gamelog lines, the top cancel
  (run 382, system not doing its job: dfai-pit's drop timing vs a big rotten
  wave).** Sculpturebells 130: after the raid and a farm rot wave (hundreds of
  withered pig tails / cabbages), dfai-pit's `opens` log shows drops forced
  at the rotten cap with 25, 5, 9 and 24 trips in flight; the bursts in the
  gamelog match each drop's byte offset (27 cancels at fl 25, 6 at fl 5).
  Each cut trip drops its rotten load where the carrier stands. Live test
  (r382x.lua): with the chute's Dump zone switched off, 6 trips in flight
  finished in 250 ticks with 0 cancels and DF posted no new dump jobs. Fix
  (Lua dfai-pit.lua, deployed md5 1a3d2180, laptop match): past the cap the
  pit tries ONE drain per load: Dump zone off, check every 20 ticks, drop at
  0 in flight (or at the end with <= 2 carrying), zone back on 30 ticks after
  the drop; the drain only starts at tick 300-600 of a game day and ends by
  1150, because df-ai's daily dump_rotten (first ~250 ticks of a day)
  unmarks rotten items while no dump zone is active. A given-up drain falls
  back to the old lull wait. Live: each drop's cancel burst equals its fl
  (gamelog byte bursts 9 at fl 9, 24 at fl 24: interim versions without the
  one-try rule, whose drains (10) were all given up in the big wave with 3+
  carriers out: 40+ tile trips outlast 550 ticks). Final version: 2 drops,
  one plain (fl 0), one after a drain that let 5 trips land (dr 5, fl 0,
  carrying 0); 0 Drop-off cancels after byte 1751314270.
  Next (C++, next swap): fort_has_dump_zone counts a Dump zone a helper
  switched off for a drain (e.g. a plugin hold like set_hold_forbidden), so
  a drain may run until the carriers land. Verify: `dfai-pit status`
  "dump drained before N drop(s)" rising, new `opens` entries with dr set
  and fl <= 2, Drop-off cancels per 1000 gamelog lines after byte
  1751303221 under the 41 per 1000 seen in the wave.

- **89. (Run 368: 2 MORE dead the same way in 123, not by irrigation:
  Cog (Planter, CleanSelf) and Ustuth (Furnace Operator, StoreItemInBin)
  were interrupted on the stair 66,17,132 beside the top well (reports
  t260290 / t237471), then Cog "Gruesome wounds" at 65,17,122 (fell down
  the well column into the lake) and Ustuth on the cavern shore 84,21,126
  (group 23, the same cut-off spot as Tekkud/Etur/Tholtig). At the probe 3
  planters held CleanSelf jobs at 66,17,129-132; Fill pond beast
  interruptions are down to 2 per 20000 lines. So the hold below covers
  only one of the draws; washing (and passing) are DF's own, and only the
  Q32 sump or taking the wells down ends it. The shaft stair runs on to
  66,17,126, an up-stair over open cavern air (65-67,17,123-125 EMPTY).)
  Irrigation sends bucket carriers to the beast lake: 3 dead the same
  way (run 366, fort harm with a system cause: df-ai irrigation vs the low
  wells over the forgotten-beast lake). BUILT, waits for the swap.**
  Sculpturebells: Tekkud (gamelog line 334671 of the last 30 MB, 120),
  Etur (407973 -> found dead 410771) and Tholtig (413237 -> died of thirst
  122-07-10, tick 213409) each logged "Fill pond: Interrupted by a
  forgotten beast", then the watchdog's "thirsty dwarves are cut off" at
  82-85,20-22,125-126 = cavern floor by the lake, walk group 21 (fort is
  3), no way back. The only bucket water is the 4 low wells at
  65,17,129-132 (water 3/7 at z122, the lake) and WaterSource 3787.
  Echocankers swims right under the wells (66,19,122; 80,14,123 20 s
  later). Fill pond cancels in the same 30 MB: 1447 "No water source",
  35 beast interruptions; 285 in the newest 15k lines. Fix (C++,
  plan_construct.cpp `irrigation_beast_watched`): irrigation (keep_filled
  on ponds) holds while a living, uncaged great danger is within 25 tiles
  and from 5 under the first water up to the level of any finished well
  over water, and for 7 game days after the last sighting; logs "[WATER]
  irrigation held: <beast> is near the water of the well at ..." once and
  "irrigation resumed" once. Only irrigation uses bucket_water_available,
  so drinking/wounded water is untouched. Lua replica r366h (3 samples):
  all 4 wells HELD. Build C:/dfbuild/dll-keep/r366 md5 bbc2e22a (= r358 +
  this). Verify after the swap: the held line in df-ai.log, 0 ponds with
  keep_filled while the beast stays, Fill pond cancels near 0, no more
  "cut off" thirst deaths by the lake. Swap blocked while great dangers
  are on the map (they live in that lake: may need the owner, see Q32).

- **87. (Run 366: cancels CONFIRMED down: 1733 per 20000 gamelog lines
  before, the last at line 412328 of 414929, 0 in the ~2600 since; status
  "1 free bone in reach ... hold at 10 or fewer". The other half, bone
  crafts made again at 15+, waits for animal bones.) Bone-crafts hold
  DEPLOYED run 365 (dfai-standing-orders md5
  74457cbd, laptop match).** Probe r338bone before: 203 bones on the map,
  47 in the fort group, usable_animal 0, usable_sapient 2 (both DWARF),
  owner's Daily order #50 active/validated, 1/10 left. Gamelog baseline:
  1733 "Make bone crafts: Needs unrotten bone body part" in the last 20000
  lines (3619 in the 6 MB tail, gamelog byte 1746585917). After deploy:
  "only 0 carvable bone(s) in reach (0 refused), holding: bone crafts";
  #50 active false, validated false, conds 2. Verify: the cancel count in
  the gamelog after byte 1746585917 near 0, and #50 released once 15+
  animal bones are free (butchering).

- (was Open 62, moved here run 361: fixed and deployed run 330, only
  waits for a swap < 10 min after a load.)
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
  Run 358 (offline pre-swap review): the pick went by count alone, so a
  fort with more lignite (fuel, a coke reagent) or flux than gypsum would
  cut its fuel into blocks. Now ranked by need first: plain/plaster stone,
  then FLUX, then COAL class or any reaction's named reagent, commonest
  within a tier (20+ floor kept). g++ mock probes/r358 (7 cases incl.
  gypsum 30 vs lignite 400 -> gypsum; old code picked lignite). BUILT
  C:/dfbuild/dll-keep/r358 md5 f34d0051 (= r350 + this), NOT swapped.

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

Moved to docs/FIX_PLAN_DONE.md (run 340) so a run can read this file whole.
New Done items go at the top of that file; past conflicts are at its end.
