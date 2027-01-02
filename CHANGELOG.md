# Unreleased

- Farm house: the raid door lock no longer reports the door as locked after someone else has opened it.
- Taverns: every tavern now keeps a prepared-meals pile beside its booze pile, as the owner's rule says, in any fort, not only in taverns df-ai laid out from its own templates. Once a game day `dfai-tavern-check` adds a missing meals pile on a short free strip along the bar hall's edge (it ignores a music hall's instruments pile and the rented rooms) and gives every booze pile a barrel per tile. `dfai-tavern-check` alone lists each tavern's piles.

- Milling: df-ai no longer stacks up new mill orders while the querns still have plenty queued. Each short spell of dye used to add another order for 30 that later turned into more sweet-pod milling (one fort had 101 sweet pods waiting in five orders). The watchdog also no longer reports orders as stuck when they are just waiting in line behind another order of the same kind.

- Hospitals: a staffed hospital with a working well on its own level now counts as part of the civilian-alert shelter, so during a siege the wounded are carried to the beds beside the water instead of the dry upper hospitals (where carers then cancelled "Give water: No water source" for months). `dfai-hospital-water shelter` shows what joins.

- Farm house: the ground door locks while a raider that can reach it is within 20 tiles (owner's choice: the crew inside stays at the guns, late crew can't get in) and opens again once none has been near for a while, or at once when someone inside needs a drink. Only its own locks are lifted. `dfai-farmhouse door` is the dry run.

- Farm house: the roof gets parapet walls where it meets outside ground (a house built against a slope let raiders walk onto the gun roof), unless a wall would cut a gun or door off the roof stair. `dfai-farmhouse parapet` is the dry run.

- Trade: caravans take crafts again. Finished-goods bins mix crafts with clothing, and df-ai refused to send any bin holding clothing, so no craft had been traded in eleven game years at Faintbridges (1990 skull totems and over 1000 scepters sat binned). Non-metal clothing beyond two per dwarf, and quivers, backpacks, flasks and toys beyond one per two dwarves, now count as trade goods, so those bins go to the depot whole.

- Wells: open-sky wells over a deep drop (a fall of 4+ levels) now come down one at a time once the fort has two roofed wells, and each hole is floored over. Soldiers fighting in the yard fell down such wells, and the open sky froze the water under them every winter. `dfai-wellshaft sky` lists them.

- Refuse yard: when the open-air refuse and corpse pile is full and refuse is waiting (including the skulls and hair butcher's shops keep until a pile has room), a second pile goes down near the gate, up to four. At Faintbridges the butcher's shops held about 2000 skulls and hair of culled livestock, making miasma beside three bedrooms; the first new pile drew 43 haul jobs within a minute.

- Game speed: the Overseer's Desk and `dfai-fps` now show the real speed in game ticks a second, measured from the game clock. They showed DF's own frame counter, which on DF 53 counts screen-loop frames and read about a third of the real speed (6 while the fort ran at 18).

- Gate: the curtain-wall gate now counts only invaders that can actually reach it (or fly). Goblins and beasts sealed at the bottom of the execution pit had read as a live siege for 40 game years, so the gate never built its lever and moved only by the trigger shortcut (66 times). It also measured reach from a ramp-top tile with no walk group. At Faintbridges the lever was placed and built within a minute of the fix.

- Mist generator (surface): in cold weather it no longer pours buckets into roof holes that freeze solid. Priming waits until the air over the holes is above freezing, and the bucket pond only goes on an open hole, never an iced one (Faintbridges' pond sat 14+ game days on an ice plug with no jobs).
- Military: a squad whose captain is gone now gets a new captain from the draft, and df-ai no longer breaks up a small squad into "room" that only a captain's place offers. Before, it broke up the same 3-soldier squad every game day and made a new one for them the next (10 days in a row at Faintbridges).

- Military: if a fort has none of the game's own uniforms, the uniform df-ai makes for new squads no longer asks for amber-coloured gear by mistake (its colour and picture fields now mean "any", like the game's).

- Military: the farm house and the yard bunkers are now inside the civilian shelter from the very moment an alert goes up. Before, df-ai rebuilt the shelter first and the helpers put the gun posts back a few ticks later, which was enough for the game to send the gun crews out of the house toward the fort; in a 76-goblin siege they walked into the yard, 7 civilians were killed beside the house and all 11 bolt throwers stayed unmanned.
- Metal: when pig iron or steel orders keep waiting on flux and no flux vein can be reached, the fort now digs a stone storeroom into flux rock (dolomite, limestone, marble), so the room's own boulders feed the furnace.
- Metal: flux stone that forms whole rock layers (dolomite, limestone, marble) is usable by anyone in a new fort, so masons and builders used it all up and steel-making waited on flux for years. While pig iron or steel orders wait on flux and the masons have enough other stone, those layers are now kept for the furnace, and freed again once enough flux is on hand or other stone runs low.

- Metal: when pig iron or steel orders wait on flux stone (limestone, calcite, marble...) and too little lies in reach, df-ai now mines a flux vein for them, the way it already mined ore and coal; before, the steel chain stopped for good once the loose flux from early digging was used up.
- Military: the same goes for a soldier's quiver, backpack and flask: when another dwarf wears the one assigned to him (someone in no squad, or a second soldier it is also assigned to), it is taken off his list and DF hands him one from stock.
- Military: an armour piece a soldier is assigned but that a dwarf outside every squad is wearing (a dismissed soldier, a civilian who can't put it away) is also taken off the soldier's uniform, and DF hands him another from stock; before, he went without that piece for good.
- Military: an armour piece, helm, glove, boot, leggings or shield that DF assigned to two soldiers at once is taken off the uniform of the one who does not have it, and DF is asked to hand him another from stock; before, he went without it for good and his equipment pickups kept cancelling ("Equipment mismatch"). Weapons already worked this way.
- Guildhalls: a new hall for a guild is dug on the fort's value level (the level with the precious-metal wall) when there is room, so it starts at the grand tier; halls dug a level off stayed at tier 1 and the guild's grand-hall petitions were turned down.
- Standing orders: the steel gear orders (breastplate, helm, shield, spear...) now make one piece each per day when a full kit of steel bars is in stock, instead of posting ten jobs each for one kit's bars and cancelling most of them ("Needs 3 steel bars"); an order's daily amount is also kept as written in the library.
- Hospitals: a hospital beside water is no longer closed for a wild creature that is merely nearby; only one that can walk (or fly) to it counts (a giant mole on the cavern floor nine levels below, with no way up, kept the fort's only watered hospital shut).
- Hospitals: a hospital ordered beside a well at the foot of a stair shaft can now be dug off the stairs (it was dropped for want of a corridor), and a dropped hospital order is tried again after two game years.
- Mining: a vein deep in the rock is only marked when a tunnel can reach it (a vein shaft may now start from a finished fort corridor when the plan has none), and a vein dig nobody can ever reach no longer stops all later ore and coal mining.

- Turret watch: our own dwarves and animals who die in a raid are no longer announced as bolt-thrower kills ("the bolt thrower ... shot down" a Spearmaster a goblin crossbowman had shot), and a shot death with a named killer who never fired an engine is not claimed for the engine.

- Bolt-thrower bunkers: during a civilian alert each yard bunker (and its roof gun) joins the shelter at once, and the walk from the fort to its door joins too while no raider is within 25 tiles, so siege operators can man the bunker guns in a raid instead of leaving them empty.

- Stone quarry: when the usual areas round the fort's busiest levels have no room left for a new storeroom, df-ai's room builder also searches the rest of those levels, so a fort that has dug dozens of stone storerooms still finds a site and its waiting stone orders (coffins, slabs) get stone again.
- Soap orders: a new "Make soap from tallow" order is sized to the thawed, free lye in reach after the open orders (the lye hold's own budget), so it is no longer placed big and cut to 1 the next pass, and held one-time soap orders stop piling up.
- Well shafts: new wells and their stairheads are only placed under a roof, never on open-sky ground, so the water below doesn't freeze in winter and the well isn't on the battlefield where fighting dwarves can dodge into it and fall.

- Plugin swap: waits for a save already in progress to finish before asking for its own quicksave, so the swap save gets its own slot and a load crash falls back to a minutes-old save instead of a 20-minute-old one.

- Military: when a lone invader calls the army out, df-ai.log now says what it was doing (pit job, who leads it, where), to track down prisoners on their way to the pit that set off a full muster.

- Military: df-ai no longer drafts civilians into squads in the middle of a battle (they left the shelter and walked into the fight with no gear); drafting waits until the stand-down, or resumes after a game month for a battle that never ends.

- Guilds: a guild petition is now given a guildhall room the plan already dug and furnished but never handed to a guild, instead of being turned down for "no remaining space".

- Guilds: a guild whose trade has no guildhall in the fort, and whose petitions df-ai keeps turning down for lack of a planned hall, now gets a new guildhall dug and zoned for it (one at a time).

- Dye cloth: new dye orders are sized to the dye the fort can take after what older dye orders already owe, so they are no longer cut down on the next pass.

- Log orders: new charcoal, ash and wooden-goods orders are sized to the logs the fort can actually reach (after what older orders already owe), instead of being placed big and cut down on the next pass.

- Turret watch: each raid's record now also counts soldiers holding a weapon and soldiers fighting bare-handed within 2 tiles of an enemy (with their unit and squad), so a siege post-mortem shows who went into the melee unarmed.
- Tool labors: a dwarf who can't hold a tool (no working hand) or can't stand no longer gets mining, woodcutting or hunting, so those places go to dwarves who can do the work.
- Farm house roof guns: a gun standing above the roof (a bunker turret built on the house) is now inside the civilian shelter too, so its operator can man it during a raid.
- Yard watch: siege engine crews (fire and load jobs on bolt throwers, ballistae, catapults) are no longer suspended and called off when a raider comes near, so roof guns stay manned during a raid.
- Ghost watch: memorial slabs that raiders toppled lie forbidden on the floor; they are now freed (once no enemy is near) and set again, ghosts first, so a toppled slab no longer lets its ghost rise for good.
- Farm house roof guns: the house and roof join the civilian shelter within a few ticks of the alert going up (was up to a 600-tick pass), so gun operators already on the roof stay at their guns instead of being sent indoors (a siege found all 11 guns unmanned for its whole length).
- Cavern wood gate: while the gate stands open, a light watch every 100 ticks closes it as soon as a cavern predator shows up, instead of waiting for the once-a-day pass (a crundle pack killed a doctor out in the cavern between two passes).
- Cavern wood gate: no dwarf is sent to the gate (door take-down, wall, door, breach) while a predator stands within 15 tiles of it; the door stays locked and queued take-downs are cancelled until it leaves (a planter was killed taking the door out beside a drunian).

- Soldiers: a soldier whose melee weapon is not a kind he likes trades it for a free metal weapon of a kind he does like (his slot becomes the game's "individual choice, melee"; he fetches the new one himself). Never during a battle, at most once a game month per soldier and three trades at a time; axes and picks stay with the miners and woodcutters. Only fixed weapon slots are traded (each at most once), and never for a weapon too big for the soldier's race (dwarves can't hold pikes, halberds, mauls, great axes or two-handed swords; the old size check compared against the wrong scale and never fired, for blank-slot fills and caravan weapon buys too).

- Cavern seal: the outpost list is kept per fort (it used to read only the last 8 MB of the shared df-ai.log, so a fort whose outposts were logged earlier got no seal, water gate or first-cavern cycle at all); a breach marked sealed while its wall was still natural rock is re-checked every pass; breaches into the first cavern stay open while that cavern is open on purpose (and are walled with it when a great danger shows up); at most one new water gate a pass; new dry run `dfai-cavern-seal audit`.
- Cavern wood gate: the wall check no longer errors on every pass (a helper was called before it was defined), and an opening made for wood now becomes the door instead of closing again at once (the logs the opening made reachable had counted as "wood is fine"), and a closing no longer mistakes its own autochop pause for "enough wood". New check script `supervisor/tools/lua_use_before_local.py` finds such calls.
- Cavern wood gate: letting a shut-out dwarf home no longer turns the gate into an open door (an open gate counted every citizen as "shut out" and unforbade every cavern item); the gap closes again behind them, and while it closes the cavern logs are forbidden too (autochop is paused then), so haulers stop walking out.
- Soldiers: a blank melee weapon slot gets one free weapon in reach, the kind the soldier likes first, then his best weapon skill (at most once a game month per soldier). The armory now forges spears, war hammers, maces and short swords (fewest in stock first) and keeps 5 of each kind the civilization makes, so soldiers have a choice.
- Cavern wood gate: a dwarf shut out on the cavern side of the sealed gate is let home (the wall comes down while no predator is about; with one about, the status says who is out there).

- Cavern wood gate: the gate's own "take the wall down for wood" order no longer survives a change of mind. The removal is a dig designation the game keeps re-posting, so a later pass that found a predator or enough wood left it standing and the wall came down anyway (twice, three dwarves killed). Every pass that doesn't want the wall gone now clears the designation and cancels the job.

- Cavern wood gate: a walled-up gate now checks every pass that its wall still stands. If it is gone, the gate goes back to closing (bait forbidden, wall re-ordered once everyone is home) instead of reporting "walled up" over an open floor; a removal job on the wall while a predator is about is cancelled and logged.

- Cavern wood gate: the door is never locked while dwarves are out in the cavern (a locked door stranded 21 of them with a giant cave spider and 5 more died); with a predator about, the loose items out there are forbidden instead so nobody walks out after them, and freed again when the gate reopens. The gate now walls up for wood when autochop reaches its own log target, instead of at 60 logs while autochop kept sending woodcutters out.

- Cavern wood gate safety: a door does not stop giant cave spiders (building destroyers that the game does not count as "dangerous"), and two of them came in through the gate and killed 5 dwarves. The gate now treats any non-benign wild creature in that cavern as a predator: the breach waits for it, the door locks, and the gate is walled up (door out, constructed wall in) once dwarves are home; it is also walled up once 60 logs are stocked, and only dug open again while wood is short and the cavern is clear.

- Caverns for wood: when the fort has no grown tree and no free log in reach, dfai-cavern-seal digs a stair (with a short rock tunnel if needed) from a fort corridor down to a known cavern that has trees, breaches it only while no great danger is out there, and puts a door on the way in that locks while anything dangerous is in that cavern. Dry run: `dfai-cavern-seal wood`.

- Trade: caravans now leave with a profit sized to what they brought (about double their goods' value, if the fort has it), not a few times the small item df-ai bought. The home caravan had been leaving only 5-15% up and arrived with "terrible" trade sentiments almost every year; sentiment follows the profit relative to the caravan's goods.

- Soldiers' weapons: when the game gave the same weapon to two soldiers, the one who did not carry it stood bare-handed for good (4 of 60 soldiers, two of them Spearmasters). df-ai now takes the weapon off the uniform of the soldier who does not carry it. Their empty weapon slot still needs filling (not yet automatic).

- Farm house roof guns: during a civilian alert the house was part of the shelter, but nothing joined it to the rest of the shelter, so sheltered dwarves could never walk to the roof and the guns stood unmanned in every raid. The shortest walkable route from the house to the shelter is now added too while no raider is within 25 tiles of it (taken out again when one comes near). Suspended gun-firing jobs inside the shelter are unsuspended.

- Rooms on order: stone storerooms (and other storerooms and memorial halls) may now sit at the end of a short tunnel of up to 10 tiles when no spot is left right beside a corridor. A grown fort had used up every such spot, so its stone quarry found no site for years and the stone furniture, coffin and slab orders waited with no stone.

- Standing orders: the keep-10 wood orders (beds, barrels, bins, buckets, splints, crutches, charcoal, ash) now wait while fewer logs than their own gate lie where a dwarf can walk; the game's "at least 50 logs" check also counted logs in the caverns, so carpenters kept taking barrel and bin jobs and cancelling them ("Needs logs").

- Turret watch: the operator's line of sight no longer counts the gun itself as a wall (bolt throwers are 1x1 and the operator stands right behind them, so every operator line read "blocked"); raid samples also count "ready" samples (manned and the operator sees a foe in the cone) with the last such foe's distance, angle, height and hidden flag.

- Turret watch: raid samples now say, per bolt thrower, whether a foe in its cone had a clear line of sight from the gun and from its operator, and which tile blocked it (`dfai-turretwatch los X Y Z` checks a line by hand); kills by the farm house roof guns are no longer credited to "the bunker roof".

- Farm house: once finished it now keeps its walls, door and roof standing; any missing piece is put back (with a dated repair log, `dfai-farmhouse shell`), where before only its stair was checked and a house that had lost most of its walls still read "standing".

- Surface building: bunkers and other outdoor projects no longer go up on top of finished ones (one stood on the farm house roof and blocked two of its guns): the project areas were never actually reserved, and bunkers no longer count a roof as open ground.

- Instrument collection: pieces made of plain stone (keyboards and the like) now wait while no such stone lies where a dwarf can walk, instead of posting a job that cancels every few minutes; the collection moves on to the next instrument meanwhile.

- Holidays: when a moody dwarf still needs a rough gem, the party now really sends miners to dig one; raw glass no longer counts as the gem the mood is waiting for.

- Turret watch: the per-gun raid tally (manned, walking, enemies in front) now actually runs during a civilian alert; a scoping slip meant it silently never did.

- Clay statues: df-ai no longer fires surplus clay into statues once the fort holds one free statue per dwarf (at least 20), and never while coal is short for smelting (without a magma kiln each firing burns a coal bar). One fort had 467 fired statues, 394 of them unused.

- Totems: df-ai no longer carves surplus skulls into totems once the fort holds one totem per dwarf (at least 20). One fort had piled up almost 2,000 of them from a 15-totem order every game week; the skulls now wait (moods can use them).

- Mood shelter: moods that need bones, skulls, shells, horn, teeth or other body parts now get the nearest such items added to the shelter too (before, only their workshop was), and the item search is reused for a while so it doesn't slow the game.

- Mood shelter (new helper): when a civilian alert holds everyone indoors, a dwarf in a strange mood gets his workshop and the items he needs added to the shelter, so he no longer cancels the mood ("Forbidden area") and goes mad.

- Turret watch: during a civilian alert it now samples every bolt thrower (manned, operator on the way, an enemy in front of it) and shows the raid's summary in its status, so a raid with no shots tells whether the guns were unmanned or had nothing to aim at.
- Turret watch: its status now lists shots per bolt thrower (position and date of the last shot), so a raid shows which guns actually fired.

- Farm house: during a civilian alert the farm house and its roof are part of the shelter (owner's choice), so siege operators may man the five roof guns instead of being held indoors; the tiles are re-added after every alert raise.

- Strange moods: the mood pass no longer frees items on tiles a helper holds forbidden (the execution pit's sealed pen and chute), and frees items lying on a garbage dump only when nothing else will do: DF forbids everything dumped there, so a freed bone fell down the pit chute and the next arrival was freed again every pass.
- Strange moods: a mood missing one bone (or a few boulders) now frees only the nearest few forbidden or dumped matches, not every one on the map; freeing 300-660 dumped bones per mood made the corpse dumper re-mark ~580 items in one burst after each mood.
- Refuse yard: prisoners still alive in the sealed execution-pit pen no longer count as danger, so "gather outdoor refuse" is not held off for good; an invader counts only under the open sky or where it can walk to a citizen.

- Stocks: while a strange mood waits for bone, the corpse dumper no longer marks "mangled skeletons" (which carry no bone flag) for the dump, so the mood's release and the dumper stop flipping the same skeleton twice a day.

- Stocks: new brewing orders (and any order that needs an empty barrel or pot) are sized by the empty barrels in reach that the older orders don't already owe, so df-ai no longer places a brew order only to cut it back the same day.

- Stocks: new dye-cloth orders are sized by the dyes a dyer can actually take (not dye sitting in a barrel a hauler is filling), less what open orders already owe, so df-ai no longer places a big dye order every few days only to cut it back the next day.

- Military: in the current month the training rota leaves the game's own trainer swaps alone (the game takes a wounded soldier resting in hospital off the training order and puts a squadmate on instead); df-ai only frees places when too many train, so it no longer undoes that swap every game day.

- Standing orders: the "cut gems" order waits while the fort has no rough gems it can reach, instead of posting a job every day that a gem cutter cancels; it starts again once mining brings three or more

- Military: the monthly training rota counts only soldiers who are actually on the map, so it no longer fights the game every day over a captain who is away (the game swapped one trainer in, df-ai swapped it back)

- Trade: when a caravan has nothing df-ai wants, it still buys their most valuable good it can pay four times over for, so every caravan trades and leaves with a profit (a civilization whose goods were never wanted got no trade for years)

- Standing orders: the daily weave orders wait while the fort has too little whole thread a weaver can take (thread kept for the hospitals or in chests doesn't count), so they no longer post weave jobs that cancel for want of thread

- Farming: irrigation fills at most one pond per well with water to spare (was two), so the wounded's water buckets aren't stuck behind pond fills when some wells freeze in winter

- Army: the soldiers who don't train that month are now actually taken off the training order (the game had put every soldier on it, so the lower minimum alone freed nobody); which half trains turns each month

- Army: with all-year training only half of each squad (at least 2) trains each month and the rest are free for workshop jobs, hauling and the rest (`train_share` in df-ai.json, default 50; 100 = the whole squad trains)
- Soap orders wait while the fort has no usable lye (unfrozen, in a container) instead of posting jobs that cancel "Needs lye-containing item"
- Army: at most 60 soldiers (`army_cap` in df-ai.json, 0 = no cap), and every squad trains all year (`train_all_year`, default on) instead of 3 months in 12; squads on a guard post that month still guard (owner's choice after sieges kept killing novice soldiers)

- Steel: the owner's pig iron and steel orders now wait while the flux stone the furnace can actually reach is short of their own "5 flux" check (the game also counted flux in walled-off spots, so the furnace kept starting and cancelling "Needs flux boulders")

- Instruments: string pieces that need collected silk (or wool/plant) thread now wait until the fort has some, instead of cancelling over and over while the only silk is uncollected webs in the caverns.

- Deep dig: the shaft now stops above the semi-molten rock that caps the magma sea (it can't be dug) and carves the Deep Hall there. Before, it kept marking those levels for digging every 10 game days, so dwarves walked down, gave up, and the hall was never started (8 game years in the current fort).

- Strange moods: df-ai no longer counts items a creature is carrying (a caged goblin's pack) as material the moody dwarf can use. It used to take the dump mark off those items on every pass while the prisoner-stripping code put it back, so the goblin was never stripped, and the fort was never told it was actually short of the material.

- Refuse: df-ai no longer marks a pet's or citizen's remains for the dump on one pass and takes the mark off again on the next. Two checks disagreed about whose remains they were (one asked the animal, the other its history record), so a feral pet's bone on a building site went back and forth every game day for half a year.

- Farm house: the stair up to the roof is now checked on every pass after the house is finished, and put back if it goes missing. In one fort the inside stair vanished while the roof's stair still stood, so the roof and its bolt throwers were cut off; a dwarf who had gone up to fire a gun died of thirst there, and the other operators could no longer reach the guns.
- Execution pit: a caged animal that was tamed after it had been set for the pit is now taken off the pit and let out into a pasture. The game never pits a tame animal of ours, and its untaken pit job held up every other captive, so the pit queue stood still for most of a game year while 20 goblins waited in cages.
- Execution pit: the crusher at the foot of the refuse chute now gets built. The pit forbade every loose item around its shaft, including the stones lying where the crusher goes, and the game can't build over a forbidden item, so the pit waited for years with captives piling up in cages. df-ai also no longer marks those stones for the dump, which only sent haulers down the shaft to carry them back up the chute.
- Military: the civilian alert's shelter now includes every well that has water under it, as long as no enemy stands near it. Before, a fort whose only working wells were deep below the living levels kept them all outside the shelter, so through a long alert nobody could fetch water for the wounded and they died of thirst in their beds.

- Standing orders: the daily "brew drink from fruit" and "brew drink from plants" orders now wait while the fort has nothing of that kind to brew within reach (2 or fewer), and start again at 10. Before this, in a dry spell the fruit order posted brewing jobs with no fruit about, and brewers cancelled them hundreds of times instead of brewing plants.

- Military: a person (not an animal) who is trying to kill one of our dwarves is now fought even when they stand outside the 15-tile area around the gate where the army normally stays, as long as they are within 50 tiles of the gate. Every squad goes and the civilians go to safety. Before this, a caravan guard from a civilization at peace with us killed two dwarves 25 and 34 tiles out from the gate, and df-ai neither sent a squad nor raised the alert.

- Gems: a gem-cutting order for one kind of gem is cut down to the rough gems of that kind the fort can still reach. An old "cut rose quartz" order with no rose quartz left kept posting a job that failed every day, and because df-ai places no new gem order while one is open, it also stopped every other gem from being cut (strange moods that needed a cut gem included).

- Labors: a dwarf who can't use their hands or feet (including a "walking dead" migrant) now also loses cleaning while unfit, not just animal training, so they stop taking cleaning jobs and cancelling them as too injured; it comes back once they heal.
- Drink: while drinks are under 3 per dwarf, food stockpiles that don't take drinks keep no barrels, so the empty barrels they held in reserve go to the stills. In a fort with no water, 20 of 29 empty barrels sat reserved by food piles while brewing waited and 24 dwarves died of thirst. They get their barrels back at 5 drinks per dwarf.
- Labors: a dwarf the game still marks as killed but who walks around and takes jobs (it can happen when a dwarf struck down at an older fort comes back as a migrant) now also loses animal training while he has no working hands or feet, like crippled citizens do. One such miner had filled the game log with thousands of "Too injured" training cancels.

- New fort: the embark now goes on the part of the chosen map tile where the river or brook runs. Before, it always went near the middle, and a tile whose river ran along one edge gave a fort with no surface water at all.

- Refuse chute: our own dead are never dropped down the chute any more. A dwarf who dies inside a cage leaves it only as a rubbish haul, so his body was carried to the chute's hatch and fell with the next load; now the hatch stays shut while one of our dead lies on it, and the body loses its rubbish mark so it can be buried.

- Refuse chute: the execution pit now also keeps its builders' stair and the crusher floor at the chute's foot sealed from the fort. An old archery-range tunnel had joined that stair to the fort, so haulers walked down, picked up refuse that had already been dropped and carried it back up to the hatch, and the dump never went quiet; any such opening is now walled up (once nobody is inside), and refuse lying at the foot loses its dump mark.

- Refuse chute: a drain of the garbage dump that had to be given up (someone still standing at the hatch) used to mean the next drop opened blind on every dwarf still carrying rubbish there, cancelling up to 60 trips at once; the pit now waits longer for the hatch to clear and tries the drain again (up to three times) before it ever drops blind.

- Water: when a sealed water tank runs low, its last water spreads thin over the floor and the well over it reads dry; the well-shaft helper now digs a one-tile pit under the well so what is left gathers deep enough to draw from, and a tank top-up that has used up its water pocket looks for the next one instead of stopping for good.

- Labors: a citizen who can't grasp or can't stand (in the game's labor mode) loses animal training while it lasts and gets it back once healed; crippled dwarves kept taking training jobs and cancelling them "Too injured" (the top cancel, about a quarter of all gamelog lines in one fort).

- Water: farm irrigation no longer counts a small closed water tank as water to spare just because its bottom is full: deep water further down a well only counts when it belongs to a lake or river (150+ wet tiles), so irrigation can't bucket the wounded's reserve dry.

- Water: the dry-tank top-up deepens a tank only when it is all but empty (a stair dug down under standing water floods and nobody can dig the new level) and drops a stuck deepening when the stair below is flooded; helpers' bars, hatches and doors on the tank's walkway come down; df-ai's natural water source zone now needs a tile a dwarf can stand on inside the zone (it once zoned a flooded stair foot at the bottom of a sealed tank).

- Water: a sealed water tank that runs dry is topped up from the nearest water pocket in the rock (cavern pockets only once allowed): the tank is first dug one level deeper when the pocket holds more than it can take, and the tunnel ends in a carved fortification so water flows in but nothing walks through (`dfai-wellshaft sump topup [cavern|reset]`).

- Work orders: df-ai's one-time bone orders (bone bolts) wait while no bone the crafters will carve is in reach (sapient and own-race bones don't count when the civ shuns such trophies), instead of posting jobs that cancel "Needs unrotten bone body part".

- Well shaft helper: `dfai-wellshaft sump pockets` (dry run) lists sealed water pockets near the sump tank (no cavern tile, no beast can walk up to them) that a short rock tunnel could join to the tank.

- Archery range: a range cut off from the fort (its tunnel ran onto a stair that was sealed later, e.g. the underground pit's access stair) now gets a new tunnel by itself; new range tunnels never end on a pit shaft; `ai archery-range` shows the plan again (it said "no range planned yet").

- Hospital water helper: falling water (a mist ring's spray through an open tile) no longer counts as a water source; a water source zone that only catches spray is switched off and no longer reported as lasting water.

- The mist generators (surface and underground) prime only while the fort has water to spare (a well over 5/7 water, or open river water); otherwise the priming pond comes down so the buckets stay with the wounded.

- dfai-floodguard leaves dfai-wellshaft's sealed sump column alone (it had barred the sump well's only standing tile), and the wellshaft guard takes down bars, hatches or wells blocking its well.
- dfai-wellshaft retires its low wells once the sealed sump well serves (wells down, column floored) and never tries to carve a stair through a built floor.

- dfai-hospital-water switches off Water Source zones that hold no water (dwarves sent there cancel "No water source"), and back on when water returns.
- Irrigation shares wells with the wounded: at most 2 ponds fill at a time per well (or zone) with water to spare, instead of up to 12 on one well.
- dfai-wellshaft keeps its sealed lake tank to itself: any water zone or second well another helper puts inside it is removed, and dfai-hospital-water / dfai-fort-health no longer pick the tank as a shore or well site.
- dfai-wellshaft sump builder: the walkway floors to the inlet are ordered in side-on steps from the stair (a floor ordered corner-on was never built), and stale unworked floor orders off the path are removed.
- dfai-wellshaft sump builder (stage 2): once the tank is dug it builds floors from the escape stair to the inlet, smooths and carves the fortification inlet (never with a great beast within 30 or onto 7/7 water), waits for the tank to fill, opens the well hole and builds the well.
- dfai-wellshaft sump builder (stage 1): `sump build` digs the tunnel, escape stair, two-level cistern and well column of the sealed lake tank in sealed rock, never the inlet; site data is now saved as UTF-8 and an unreadable store is never overwritten.
- dfai-wellshaft sump finder: the well column may reach the fort through an L-shaped rock tunnel (one bend, up to 24 tiles), and the search reaches 16 tiles from the lake point.
- dfai-wellshaft sump finder: inlets may face a cavern lake's shallow top level (1-6/7 with a 4/7+ tile near), and the well column may reach the fort through a straight rock tunnel (owner Q32: build the sealed tank and a pump stack).

- Dyeing: dye in a bag still lying on the quern that milled it no longer counts as dye a dyer can take, and the standing "dyed cloth" order now waits while no takeable dye is in reach (dye in a barrel a hauler is filling, or on a workshop, can't be used). Both kept dyers walking to the shop and cancelling "Needs unrotten dye item" all day.

- Irrigation: a water-source zone only counts as water to spare for irrigation when it holds lasting water at the well's depth bar for several checks in a row. Spray from a mist generator falling into such a zone used to count, which switched irrigation back on beside dry wells and took water from bedridden dwarves. The log line now says which water made it count.

- Dyeing: dye is milled into bags that end up inside one barrel of a food stockpile, and while a hauler carries another bag to that barrel the game won't take anything out of it, so dyers kept walking to the dyer's shop and giving up ("Needs unrotten dye item"). df-ai now holds its dye orders while no dye can actually be taken and releases them, cut to what can be taken, when the barrel is free.

- Refuse chute: before dropping a load while dwarves are still carrying refuse to the chute, the pit switches the garbage dump off so those trips land first, instead of cutting them all short ("Dump item: Drop-off inaccessible") and leaving rotten loads in the corridors. A big wave can take two game days to land, so the wait now runs up to that long at any time of day (it used to give up after a few hundred ticks), and df-ai keeps treating the switched-off dump as the fort's dump meanwhile, so it doesn't unmark rotten items in the gap.

- Instruments: pieces that need tanned hide (drum heads and the like) are skipped while the fort has no free leather, and an order already placed for one waits for leather instead of posting jobs that cancel; held piece orders now really pause (they stayed active before).

- Stocks: cheese is ordered one job per container of milk (a cheese job takes the whole barrel or bucket), and only for milk a job can actually take: not frozen, not rotten, in a container that isn't sitting in a workshop or at the depot. A loose stack of milk no longer brings in a dozen cheese jobs that can only cancel, and open cheese orders pause while no usable milk is in reach.

- Irrigation: farm ponds are only filled from a well with water to spare (5/7 under it to start, 4/7 to keep going, or a full column below). A well over a shallow lake tile that sits near the dry line is left to the hospital's carers and the fort's drinkers, instead of a dozen pond fills drawing it dry so that patients' water fails with "No water source".

- Stocks: a mill order for one kind of plant (dye from dimple cups, flour from one crop) is paused once none of that plant is left within reach, and cut down to what is left, instead of sending millers to the quern for a plant that isn't there until the next harvest. Dye orders are no longer larger than the dye plants on hand.

- Farm house: when the plots' crop has no seed a planter can reach and a tile waits to be planted, the plot switches to the crop with the most usable seeds (or rests fallow until 3 are back) instead of keeping every planter walking to a seed that isn't there. Seeds on a sealed level or left on a workshop no longer count. `dfai-farmhouse crops` shows the plots' seeds without changing anything.

- Military: when invaders come, every squad gathers at the fort entrance first; once 40% of the soldiers are there (or after half a game day) every squad attacks every invader it can reach, wherever it is, instead of only those within 15 tiles of the gate. A forgotten beast, titan or demon inside the fort or next to a dwarf gets every squad once they have gathered, melee squads too (before, melee waited until it was badly wounded).

- Military: dwarves who can't hold a weapon (both hands useless) or can't stand are no longer drafted, and a soldier who stays that way for 14 game days goes back to civilian life (and can be drafted again once healed). Before, such dwarves stayed in squads and were sent to fights.
- Work orders: a one-time "process plant to bag" (quarry bush) or "make plant slurry" order whose plants have all been used is now held until a fitting plant is in reach. Before, the leftover order sent a dwarf to the farmer's workshop every day for a plant that wasn't there.
- Civilian alert: storerooms outside the shelter whose bins hold soldiers' gear (they stay usable for kitting up) now take items only from their links while the alert lasts, so loose clothing and armour inside the fort stop sending sheltering haulers to a pile they may not reach.
- Civilian alert: bins on storerooms outside the shelter (the ones beside the entrance stair, left out so nobody shelters in the doorway) are held for the length of the alert and freed after. Sheltering haulers used to loop on them thousands of times per alert ("Store item in bin: Drop-off inaccessible"), a doctor among them.
- Forge orders: df-ai no longer counts a player's repeating work order that is switched off by its own condition ("keep 10 steel breastplates" with no steel) as using up bars. Those idle orders held every bolt order back, so crossbow squads went years with empty quivers while copper bars lay free.
- Cavern clearing: the squad sent to clear the first cavern must be armored and actually holding its weapons (crossbows only with bolts in the quiver). Before, an off-duty squad could "hold" a giant cave spider on its list for weeks while df-ai, seeing it taken, sent nobody else.
- Standing orders: smelting orders now wait while the ore they need lies only where no dwarf can walk (a sealed pit landing, a walled-off level). The game's own check counts that ore too, so a smelter job was posted and cancelled every day.

- Refuse yard: the helper that switches "gather outdoor refuse" off while invaders or beasts are about could stop for good after saving a name with accented letters, leaving the order on during raids. Names are now saved safely, an unreadable record starts over, and an error no longer ends its checks.

- Farms: irrigation (dwarves carrying buckets to fill farm ponds) now waits while a forgotten beast or other great danger is near the water of the fort's wells, and for a week after it was last seen there. Bucket carriers at a well over a cavern lake were being chased off by the beast in it and stranded in the cavern, where they died of thirst.
- Moods: when a moody dwarf needs rock blocks and only economic stone lies about, the blocks are cut from the least needed stone (plain or plaster stone before flux, fuel such as lignite last) rather than simply the commonest.
- Standing orders: bone-craft orders wait while the fort holds 10 or fewer free bones its crafters will actually carve (dwarves shun carving sapient remains such as goblin bones, which the order's own stock check counts), and start again at 15 (`dfai-standing-orders bones` shows the count). A bone with an odd caste value, or any error in the bone count, no longer stops the daily upkeep of the other standing orders.
- Taverns: a flooded tavern (water or magma 4/7 deep) no longer counts toward the fort's biggest tavern, so it is never the public one and the grand tavern gets ordered to replace it; dfai-build does not count a flooded room it built as standing.
- Taverns: a wholly flooded tavern is never opened to visitors, and the open tavern stays the public one unless another has a tenth more dry floor, so water rising and falling in a tavern no longer swaps the public tavern back and forth.
- dfai-build: a grand tavern counts as flooded once it has fewer than 300 dry floor tiles, the same line df-ai uses to ask for one, so a partly flooded grand tavern no longer blocks the rented rooms forever.
- Sealed-sump planner (dry run): the tank's inlet is now a carved fortification instead of a gated gap, since an open floodgate lets swimming beasts through; it only picks an inlet where the lake stands below full depth (a fully submerged fortification lets swimmers pass).
- Well shafts: the new tunnel fallback (a well dug at the end of a short rock tunnel when no floor stands over the water) only picks a tunnel whose every tile, well tile and stair head sit in sealed rock or dry fort ground, so it never cuts into a cavern, an aquifer or under water.
- Workshop vents: a fishery or butcher's vent waiting for a free metal bar is logged once per workshop instead of every game day.
- Strange moods: when every reachable stone is economic (ores, gypsum, flux) and none may be freed, the rock-block help pins the mason's blocks to an economic stone with a clear surplus (20+ boulders, not a metal ore) and keeps its economic flag, instead of giving up.
- Stocks: one-time tanning orders wait while no hide is in reach (a strange mood's "Tan a hide" order cancelled ~1000 times waiting for a hide), and one-time leather-goods orders leave alone the tanned leather a strange mood waits on (backpacks, waterskins and a quiver took the hide tanned for a mood, which then needed the leather cheat).

- Nobles: the broker, bookkeeper and manager no longer also hold a library or tavern post (a scholar broker spent the caravans' stays researching); new appointments prefer dwarves with no such post.

- Water: `dfai-wellshaft sump` prints where a sealed water tank beside a beast-held cavern lake would go (tank, gated inlet, well and escape stair); a dry run, nothing is dug.

- Water: a written design for safe water in forts whose only water is a cavern lake with beasts in it (a sealed tank beside the lake with a gated inlet, or a pump stack); nothing changes in game yet (docs/water-sump.md).

- Trade: when two or three caravans stand at the depot together, df-ai now trades with each of them in turn (each deal only touches that caravan's own goods) instead of leaving them all to the player.

- Supervisor: a planned restart (plugin swap) less than 10 minutes after a load no longer counts as a load crash, so two quick swaps can't make it skip a good save.

- Military: a civilian alert stays up while any seen, reachable raider is still on the map (raised at 3+, kept at 1+), so two leftover goblins out past home no longer end it.
- Moods: the rock-block helper no longer frees a stone some reaction names as an input (lignite, bituminous coal), and its direct block job only counts boulders the chosen mason's shop can reach.

- dfai-wellshaft: floor the dead levels of a well shaft above its highest low well (the open hole beside the stair was a fall path into a beast lake)

# v1.2.0 (2026-12-21)

- Archer posts: the crossbow squads no longer walk out to a great beast that is out past the fort (open sky, outside the wall, over 15 tiles from the gate); they take a post only once it comes home, and the post itself stays home too.
- Farm house: the status line says when the roof guns are unmanned because the civilian alert keeps their operators indoors.

- generic01 dining halls load again: both templates listed 16 optional tables and chairs outside the hall's layout, so the game's blueprint loader rejected them; the hall now holds all 20 tables.
- During a siege the army no longer flips its kill orders on and off at the edge of home ground: a soldier standing next to a goblin out past the fort only keeps an order the squads already have, and only within 30 tiles of the gate, instead of handing that goblin to every squad wherever it was (one chasing soldier used to drag the whole army to the map edge).

- The first-cavern clearing no longer hands every squad a kill list of every creature it can see down there each day: only creatures the soldiers can actually walk to count, one squad gets the list, and a bat flying out of reach no longer keeps the cavern "not clear" forever (it had been put on 12 squads and taken off again every day, and the cavern's ore was never mined).

- The army no longer swaps one civilian in and another out of a squad every game day: a small squad is only broken up when every soldier in it can really leave (a captain away off the map can't, so the squad stays as it is), and the draft no longer picks a squad whose only free place is its leader's (one fort logged about 1,500 failed recruit attempts and two dwarves traded places in a squad 84 times each).

- Stacked low wells no longer hang right over an open cavern: when the space under a well shaft is open, the wells start three levels up over a closed rock shaft, and older wells below that line come down (dwarves at wells one level over a cavern lake saw a forgotten beast below, one fell through, and two died in the lake).
- A fort whose only well hangs far over its water no longer goes thirsty at it: a well shaft more than 10 levels deep gets four more wells stacked in the same shaft just over the water, reached by the shaft's stair, and the slow top well comes down once two of them stand (one fort's 42-level well gave about one drink every two game days and 14 dwarves died of thirst in a summer).
- Cloth farm plots no longer lie empty for years where nothing they could grow has seeds: a cloth plot with no thread (or wanted dye) seed that season grows food and drink crops instead, and goes back to cloth once thread seeds turn up (one fort had 39 of its 57 farm tiles idle for two years while dwarves died of thirst, with potato and berry seeds in stock).
- Holidays no longer drink a fort dry: a calendar holiday waits until the barrels hold 3 drinks per dwarf, and any holiday ends early when they fall under 1 per dwarf (one fort with no water came out of a holiday with half its drink, could not brew, and lost four dwarves to thirst).
- The deep fort by a cavern lake now runs its corridor out over the lake water, so a short well can be sunk from it for the hospital: one deep fort dug its corridor the other way, never got a well, and a wounded dwarf died of thirst in its hospital (patients drink only water).
- New embarks are no longer thrown away when the surface mining shaft won't fit: both plans now treat its shaft segments as optional (min 0), since one site failed all 50 planning attempts and four of them lacked only that.

- The army no longer stands down in the middle of a fight with a forgotten beast: the danger check tested reach from one citizen while kill orders used the area most citizens are in, so the alert was lifted and soldiers were sent back to their trades while the beast was still killing. Both now use the same test.
- Crossbow squads get their bolts again: squads using the game's "Crossbows" uniforms (which name the crossbow itself) were set up with no ammunition at all, so marksdwarves carried empty quivers and a forgotten beast was fought by melee squads only. New squads get metal bolts for combat and bone/wood for training, and existing crossbow squads with no bolts are repaired once a game day.
- A fort with no garbage dump zone no longer marks rotting corpses and refuse for dumping (a dump mark sends items only to a dump, so they lay stranded); old marks come off so the refuse pile can take them.
- df-ai no longer makes and disbands a squad every game day in small armies: merging small squads now counts room the way the draft fills squads (6 or 8 a squad, not the game's 10), so the soldiers of a disbanded squad really join the others.
- The "gather outdoor refuse" order also stays off while any garbage dump is under the open sky (or drops onto open ground): haulers would carry the dumped refuse back out of the pit and get hit by the next load.
- The refuse yard also switches the game's "gather outdoor refuse" order on while nothing dangerous is about and off when invaders, a big monster or angry animals show up, so battlefield junk outside is cleared too (owner Q28).
- Every fort gets one open-air stockpile for corpses and refuse near the gate (like the owner's own fort), so butcher scraps and bodies stop rotting indoors; `dfai-refuse-yard status`.

- A brand-new fort no longer stops work for a calendar holiday. The new fort's 7 founders got the 28-day Spring Break in their first summer, before a farm or a still stood, with every job parked; calendar holidays now wait until the fort has at least 20 dwarves (the Overseer's Desk can still start one by hand).

- Miners fetch their picks again. The tool-labor helper switched mining (and woodcutting) on by writing the labor directly, but the game only sends a dwarf to pick up a pick or axe when its equipment check is flagged, which the game's own labor screen does; 24 miners held no pick beside 36 free ones and 30 dig jobs sat untaken. The helper now flags that check, and within a minute 10 miners had picks and 7 were digging.
- The newspaper's war office no longer counts the execution pit's prisoners as invaders on the map. Raiders dropped into the pit keep their invader mark, so the paper read "28 invaders are on the map" with 27 of them walled in at the pit bottom; they are counted as captives now.
- Caravans are traded with again when old purchases lie on the depot. Goods bought from earlier caravans stay on the depot until hauled off, and df-ai counted them as goods it had brought to sell, so it brought nothing; a human caravan then left with no trade at all (298 bought items worth 83969 on the depot, 0 offered). Only goods df-ai would actually sell count now.
- Memorial slabs are no longer set on a tile where something already lies. After a siege toppled slabs, their fallen stones sat on tiles that the next slabs were given, and those slabs could never be built (49 stuck, one a ghost's). Blocked slabs are now taken down and set again on a clear tile, ghosts' first.
- Ghosts' memorial slabs are set first. df-ai marked every construction job "do now", so a ghost's placed slab waited among hundreds of other slabs (537 at Chantedink after a lost siege) while its murderous ghost scared a dwarf to death. Slab constructions are now left to the ghost watch, which makes only ghosts' slabs urgent while any wait.

- Prisoners dropped into the pit no longer slow the game to "battle speed". The automatic speed control counted any hostile within 15 tiles of a dwarf as a fight, including the goblins sealed in the pit pen three levels under a room by the pit, so the game kept announcing "Battle speed" and capping the speed while nothing was fighting. A hostile now counts only if it can actually walk to that dwarf (fliers always count).

- Goblins that get inside the fort are always fought. Before, the army only went after an attacker near the gate or near a dwarf, and dropped one that slipped deeper into the fort away from everyone ("still far off, holding at the muster point"); in a siege at Chantedink 53 goblins inside the fort were picked up and dropped like that for weeks while most of the dwarves who died were killed indoors.

- In a siege at the gate, the army no longer gets called back from goblins that step just past its home line. An attacker that a squad was already fighting stays its target a few tiles further out than the line that started the fight, so goblins milling around that line don't turn every squad around again and again.

- The garbage dump no longer goes dead after the refuse chute drops its load. The chute's trapdoor opens to drop the refuse and swings shut, but the game kept treating the shut trapdoor as a hole, so nobody carried refuse to it: at Chantedink nothing was dumped for about two game months, 1,774 items piled up, and furniture for new bedrooms couldn't be built because junk waiting for the dump lay on the spots. The pit watcher now asks the game to recheck its paths whenever the shut trapdoor reads as unreachable; dumping restarted within moments and the blocked furniture got built.

- Caravans leave with the extra goods they were meant to get. df-ai pays for what it buys and then adds extra items to keep the merchants happy, as long as the merchants can carry them. It used to pay with its most valuable goods first, which at Chantedink meant 24 heavy barrels and pots of prepared food. They used up everything the merchants could carry, so a big trade ended at 1.2 times the value of what we bought, with no extras. It now pays with light, valuable goods first (cut gems, crafts), the same way it picks the extras, and logs it when nothing more fits.

- Farms stop replanting a food crop the fort already has piles of. With 17,000 plump helmets in stock for 47 dwarves, half the civilians spent their days replanting more, and the farmer's workshops, querns and kitchens sat idle (so no pig tail seeds were made). Once a crop's free stock passes 150 per citizen (at least 2,000), only the first food plot keeps growing it; the others switch to another crop or rest, and it comes back when stock falls to three quarters of that.

- Workshops lost in a siege are rebuilt even when shrubs have sprouted on their floor. Two of df-ai's checks disagreed about a shrub on a room's floor: one called it a finished floor and built nothing, the other waited for a "real" floor before placing the workshop. At Chantedink two carpenter's workshops, a mechanic's and a craftsdwarf's workshop stood missing for a game year and a half, with df-ai noting "rebuild missing" every month. Both checks now treat a shrub as floor (as the game does; only saplings still block).

- The army no longer marches out and back for a far-off invader. When the squads outnumber the invaders, the "go once 40% are mustered" rule sent them after a target and then, once they had left the gate, called them back because it was "still far off". It also stood every squad down mid-chase, then called battle stations again: 30 times per squad in two and a half game months for one riderless mount deep below the fort. A target the army already chases is now kept while the squads still outnumber, and a chase counts as a battle until it ends.

- The new-year "unforbid everything" pass also leaves the soldiers' gear held on a battlefield alone. It used to unlock those pieces once a year, giving soldiers the same fetch trip into danger the site-clearing fix closed.

- Soldiers' gear left on a battlefield stays put while danger lasts. The pass that clears planned building sites used to unlock every forbidden item on them each day, including the uniform pieces the army keeps locked outside so nobody walks into the danger to fetch them, and the army locked them again a few moments later, every day. The site-clearing pass now leaves those pieces alone.

- Reach checks keep working on very large maps. Since DFHack 53.17-r2 the game's "which tiles connect" numbers can go past 65535, and seven places in df-ai (the army's walk-area cache, the plan's natural water-source check, and the ore, fuel and melt order holds) still cut them short, so on a big enough map they would have called everything out of reach. They now keep the full number. No current fort is affected yet (Chantedink's highest is in the hundreds).

- A dead dwarf's bedroom is no longer torn down. df-ai used to deconstruct the bed, chest, cabinet and statue of every dwarf who died and build them all again for the next owner: after a siege that killed 70 at Chantedink, 156 take-down jobs were queued (37 of them statues) and soldiers worked them mid-battle. The room now simply loses its owner and stays furnished for the next dwarf.
- Caravans no longer pull the whole fort into hauling. When traders arrived, df-ai sent every item it was willing to sell to the depot: at Chantedink 971 items for a caravan whose goods were worth 7637, with 81562 worth already waiting there, and for days 68 of 114 adult dwarves carried goods while 60 of 61 workshop jobs sat untouched. It now sends goods up to four times the value of what the caravan brought (the most valuable first, at most 300 items, nothing that civilization refuses), which is still more than the generous barter can use.
- Catacomb wings are no longer dug for dead livestock. The catacomb watcher counted every dead animal of our civilization that has a history entry (slaughtered or killed goats, hens, llamas) as "dead who can be carried to a tomb", so it kept ordering new 18-coffin wings: at Chantedink 49 such "dead" lay in reach, 36 of them livestock and none of them fort members, and the fort had dug 41 wings in a fort short of stone. Now it counts only fort members and pets. The fort-health coffin count likewise counts only bodies that can be carried in, and only built coffins as empty.

- The army charges small raids again. Prisoners dropped down the execution pit and still alive at the bottom were counted as invaders when df-ai weighed its army against a raid, so at Chantedink 93 soldiers never "clearly outnumbered" six raiding goblins (the 67 at the pit bottom counted too): the squads never charged as one, were sent out and called back for a week, and three dwarves died. Units shut in a pocket they can't leave no longer count.

- Memorial slabs and coffins get made again when the dead pile up. The ghost watch kept every memorial-slab job it couldn't start yet (no blank slab) waiting in its workshop, one per dead dwarf; a workshop takes only 10 jobs, so at Chantedink 90 waiting slab jobs filled all nine Mason's workshops and the blank slabs and coffins they were waiting for could never be ordered into a shop: 51 dead lay unburied. Waiting slab work is now held on the work order instead of in the workshop, and released as blank slabs are cut, ghosts first.

- Seeds for underground farms are no longer cooked away. DFHack's seedwatch kept only 30 seeds of each crop out of the kitchen, while df-ai lays out dozens of underground plots: Chantedink had 74 such plots on 0-30 free seeds per crop, so most stood fallow every season while the cooks put those seeds into meals. The daily fort-health check now sets seedwatch's target for each underground crop to its share of the underground plot tiles (30-200; dye-only plants stay at 30), and drops every target back to 30 while prepared meals are short.

- The foreign office now sends messengers only to towns their civilization actually governs. It picked the nearest town a civilization listed, but the game sends the envoy to whoever runs that town: Chantedink's nearest human capital has no government left, so every monthly attempt was refused and no messenger ever left, and the next choice, an elven town held by goblins at war with us, would have sent the envoy to the goblins. A refused choice now falls through to the next one, and `dfai-foreign-office dry` lists the choices without sending anyone.

- The stream game now runs Dwarf Fortress 53.18 with DFHack 53.18-r1; local build and swap scripts and the CI default build against 53.18-r1.

- Ready for Dwarf Fortress 53.18 / DFHack 53.18-r1: the portrait and messenger helpers know the new game's addresses, df-ai keeps the full walk-group numbers DFHack reports since 53.17-r2 (it cut them to 16 bits, which would have made everything look unreachable on a map with more than 65535 separate areas), and swap-plugin.sh can install the changed game files from a zip (DF_DELTA) so Steam never has to run on the game PC.

- The workshop declutter helper no longer marks hair that already lies at the bottom of the refuse chute (or anywhere else the fort can't walk to) for the dump. df-ai takes the dump mark off such pieces once a game day, so the two kept undoing each other daily, and the out-of-reach hair also counted toward the 50-piece hair reserve.

- During a civilian alert, dwarves no longer shelter at the bottom of the fort's entrance stairs. The shelter area left out only 3 levels below each entrance, but a straight entrance stairwell can run deeper: at Chantedink it runs 5 levels down, and in a 142-goblin siege five civilians sheltering on its lowest landings were cut down by goblins walking down it. The shelter now follows an entrance stairwell to its bottom (up to 10 levels) and leaves out the area around every landing.

- Soldiers' uniforms no longer keep getting a weapon that lies in a dead dwarf's hands. df-ai took such a weapon off the uniform and put it back on the fort's free list, so the game gave the same steel war hammer to the next soldier and df-ai took it away again, every few seconds for months at Chantedink. A weapon held by the dead now stays off the free list until the body is moved or the weapon falls loose.
- Drafting, weapon hand-outs and the training rotation no longer stall behind a militia captain stuck at the map edge. df-ai waits for newly arrived dwarves to settle before drafting, and it counted a captain caught in the game's return loop (standing at the map edge for months) as a new arrival, so at Chantedink nothing was drafted, armed or rotated for 5 game months while the fort grew from 149 to 170. A dwarf now holds the draft for at most 7 game days, and never while still standing at the map edge.
- Fallen dwarves whose bodies end up inside a cage now get carried out and buried. Two df-ai passes undid each other twice a game day: one marked everything in cages for the dump (the only way the game empties a cage), the other took the dump mark off our own dead so they could be buried. At Chantedink two soldiers' bodies sat in cages for 4 and 10 game months (725 back-and-forth log lines) before they reached a coffin. A body in a cage now keeps its dump mark until it is out, and is unmarked and buried after that.
- Marksdwarves in the youngest crossbow squads get bolts again: the game hands bolts to older squads first and could leave newer ones with none for months (at Chantedink two squads had 2 and 132 of the 700 bolts they asked for, with over 100,000 free bolts in storage). The ammo helper now gives a squad that stays under half its bolts free stacks from storage, the way the squad's ammo menu would, and backs off if the game hands them back. In the live fort one squad went from 0 to 9 of 9 marksdwarves with bolts, and the other got its full 700 bolts assigned at once.
- Bolts loaded into bolt throwers no longer count as a marksdwarf's bolts: the game sometimes gave squads bolt stacks sitting inside a bolt thrower, which nobody can take out, so the marksdwarf paired with them waited with an empty quiver. The ammo helper now drops those from the squad so the game hands out loose bolts instead. At Chantedink 56 of the 110 stacks in the six bolt throwers were given to squads (23 of one squad's 36); after the change none were, and that squad went from 1 to 4 of 10 marksdwarves with bolts within minutes.
- Marksdwarves' bolts: df-ai no longer turns on barracks "squad equipment" storage, and switches it off for squads that already have it. The game never stores squad gear in a barracks (a known bug); instead it posted a "store squad equipment" job for each loose bolt stack the squad was given, nobody ever did the job, and a stack held by a job can't be picked up. At Chantedink 196 such jobs held the bolts, and only 14 of 55 marksdwarves had any. In a live test on one squad, its store jobs fell from 54 to 1 and its marksdwarves with bolts rose from 1 to 4 of 9, while squads that still had the setting locked their new bolts again.
- Picks no longer vanish into bins: weapons stockpiles that use bins stop taking mining picks (the bin-free first weapons pile keeps them on the floor), because dwarves never fetch a pick out of a bin. At Chantedink 48 of 67 picks sat in bins while 14 of 24 miners had none and ordered digs waited weeks.
- Stone quarry: a memorial hall order that is still looking for a site no longer holds up the stone storeroom the quarry digs for stone, and memorial halls now search as many levels as storerooms do. At Chantedink a memorial order searching full tomb levels kept 16 stone orders waiting; the quarry ordered its storeroom the moment the fix went in.

- Temple petitions: a religion's request for a temple is now declined when the temple standing for it isn't tied to that religion in the game's records. The game never counted df-ai's temples as those religions' own, so accepting left the deal unmet until the game dropped it a year later, giving every follower an unhappy thought (37 at Chantedink in 271-272). Declining has shown no such thoughts.

- Build orders: a room ordered for one exact spot (a hospital beside a water point, a deep-fort room) is dropped after 8 failed site searches, so the script that ordered it can choose another spot. At Chantedink a hospital ordered beside a surface brook in year 168 had found no site for 103 game years, and while it stood the hospital-water script ordered no other hospital anywhere.

- Standing orders: the stone quarry now digs enough stone storerooms for what is short (1-3 at a time, about 2 boulders per waiting stone order) and may order again after 14 game days instead of 28. A dug stone tile leaves a boulder only one time in four, so a single storeroom brought ~11 boulders, and at Chantedink 16 stone orders were still waiting after one was dug.
- Build orders: storerooms (the stone quarry's above all) now look for a site on any of the fort's room levels near the busiest one, not just the six busiest. At Chantedink those six were full after 39 stone storerooms, the quarry's next one found no site for over three game months, and 16 stone orders waited for stone the whole time.
- Stockpiles: df-ai no longer links its plain storerooms of one kind to each other. Every storeroom level gave to every lower one, so stored food was carried level 3 -> 2 -> 1 before a kitchen or still pile took it; at Chantedink 57-108 dwarves at a time (whole squads in their uniform month) were moving about 210 food items between barrels. Storerooms still feed workshop piles, tavern booze piles and the pitting queue; old links between plain storerooms are removed once a game day.
- Military: a prisoner falling down the execution pit no longer calls battle stations. For the moment of the fall it stands on open air, and df-ai counted it as an invader approaching (Chantedink 270: every squad on Ready and the outside gear forbidden for two days after one pit drop). Anything in flight is now judged once it lands.
- Pitting / pets: a tamed animal left sitting in a cage (caught wild, trained in the cage) is now put out to pasture when the fort has no release room, so the game lets it out. At Chantedink a tame dingo held one of the three pitting-queue spots for game years.
- Pitting: a caged prisoner whose weapon the game never takes off it (troll miners keep their great pick in hand) no longer waits forever to be stripped. After 14 game days with the item marked for dumping and nobody fetching it, the prisoner goes to the pit with it. Ten trolls had waited for game years at Chantedink, one of them blocking a spot in the pitting queue.
- Military: a caged prisoner being led to the execution pit no longer calls battle stations. While a dwarf walks it out of its cage it is an uncaged goblin like any other, and df-ai put every squad on Ready and forbade the soldiers' outside gear for two days over one leashed prisoner (Chantedink 269).
- Rooms dug by the helper scripts: a new storeroom or hall no longer lands on ground another script has already picked and is still digging. The stone-storeroom builder and the catacomb builder chose the same patch of rock three times at Chantedink, and once laid a stone stockpile right over a new wing's coffins.
- Catacombs: a new wing ordered because the tombs ran out is now actually dug. The order started its loop before saving itself, so the loop read "nothing ordered" and stopped at once; the wing waited until the next game reload (128 dead waited four game months at Chantedink).
- Stocks: stone furniture and slab orders are no longer placed beyond the plain stone in reach. Each day a new "Make rock slab" order of 5-15 was placed and cut down to 1-3 in the same pass, so a dozen slab orders piled up.
- Army: a weapon in the hands of a dwarf gone insane (melancholy, raving, berserk) is no longer dropped from a soldier's uniform every few moments; the game kept handing the same weapon straight back (one crossbow was dropped 111 times in 25 game days).
- Catacombs: a tomb the game reserved for a dead dwarf whose body can never be brought in (lost outside, under water, eaten) is given, after 3 game days, to the longest-dead dwarf whose body lies in reach with no tomb. The game fills free tombs oldest death first and never checks the body can be fetched, so 56 of 407 coffins at Chantedink sat empty while 144 reachable dead went unburied. `dfai-catacomb tombs` lists them (dry run). deploy.sh now also restarts loops started with `resume`.

- df-ai military: a dwarf close to an emotional breakdown (unhappy and haggard: short-term stress 25000+ and long-term stress 50000+) is no longer drafted. A soldier the tantrum guard had just taken off duty was drafted back three game days later, still throwing his tantrum; dwarves already serving are not dismissed for it.

- df-ai farms: seeds lying inside a workshop (a quern's or still's leftovers, a bag of them in a kitchen or dyer's) no longer count as seeds a farmer can plant. Farmers never fetch them from there, so plots kept waiting for seeds that never came (727 "Needs seeds" cancels in the last 87000 log lines; 36 of 41 sweet pod seeds sat in querns). The earlier fix for this checked a flag the game doesn't set on workshop contents and never fired.

- df-ai military: while danger is on the map, uniform pieces lying loose outside (helmets, gloves, armor dropped on an old battlefield or at the map edge) are forbidden, so soldiers called out don't walk into the danger to fetch them; they are given back when the squads stand down, also after a reload. A soldier re-drafted during a mammoth hunt went out for his kit and was killed by the mammoth; 67 such pieces lay outside.

- df-ai military: a weapon carried strapped on the body now counts as armed. Soldiers in uniform carry their weapon strapped and only draw it once they have an order to fight, so in a 12-goblin raid 12 of 18 fully kitted squads waited "fetching weapons" for six days while the other 6 fought alone (23 dwarves died). The "N soldiers against M invaders" count now also counts only the squads that will actually go.

- df-ai farming: seeds sitting in a bag inside a workshop (a kitchen's leftovers) or out of the farmers' reach no longer count as seeds on hand. The farm planner gave plump helmet plots to 30 spawn stuck in a kitchen, and farmers cancelled "Plant seeds: Needs plump helmet spawn" about 15 times per 1000 log lines; such plots now go to a crop with real seeds or lie fallow.

- df-ai military: squads whose weapons are still in storage no longer get kill or muster orders. Off-duty soldiers leave their gear in the stockpiles, and when a goblin raid caught them at farm and pasture work, every squad was ordered to attack at once and the farmers charged bare-handed (12 soldiers died, 10 of them unarmed). Now a squad fights once half of its members hold a weapon; until then it stays on Ready and fetches its kit.
- df-ai stocks: the input-hold log line "held N order(s)" now counts only orders newly held, not orders already held whose count was refreshed, so log reviews can tell real holds from daily bookkeeping. No change to what gets held.
- df-ai military: the civilian alert's Safety burrow no longer starts at the fort's door. Tiles within 5 of an entrance (and up to 3 levels under it) are left out, so civilians don't shelter in the first rooms invaders walk into; three did and died that way in a goblin siege. The dining hall, cistern and food stockpiles stay in.
- df-ai military: marksdwarves get bolts again. df-ai's bolt requests meant "any material" but were read by the game as "iron only", so squads got no copper, silver, bone or wood bolts at all (0 bolts in 48 quivers through a 119-goblin siege). New squads ask for any material, and old squads are repaired once a game day.
- df-ai military: a squad's training months are now always uniform months. DF's staggered routine has its own on/off uniform pattern, and one of every squad's three training months fell in an off month, so archers trained with no crossbow, quiver or bolts.
- dfai-pit: past the one-day limit, a rotten load on the chute hatch now waits (up to about three game days) for a moment when at most 2 dwarves are on their way to the dump, instead of opening at once. Opening with a dozen trips in flight cancelled them all ("Drop-off inaccessible", the fort's most common cancel).
- df-ai military: a wild flier (an agitated raven) that a crossbow squad lost because it flew out of range is not ordered again for a week unless it attacks a dwarf. One raven roaming high over the whole map was ordered and let go about 20 times a game month for seven months, and the squad never shot it.
- dfai-declutter: products another workshop is waiting for (ash for the ashery, coal for the smelters) are hurried out of the workshop that made them, even when that workshop isn't cluttered. Ash and charcoal sat inside the wood furnaces for months, so no potash was made.
- dfai-pit: rotten refuse waiting on the chute hatch is dropped within about a game day instead of waiting for the dump stream to stop (it sat there for weeks and filled the fort with miasma; most soldiers carried a miasma thought).
- df-ai stocks: lye and potash (and other orders on ash, logs or fuel) are no longer ordered again while earlier orders still owe the same input. df-ai counted only the free ash, placed 10 more every game day, then cut each to 1 at once, leaving a pile of 1-left orders.
- dfai-standing-orders and df-ai stocks: the two stone holds no longer spend the same boulders. Each one now leaves out the stone the other's running orders and posted jobs will take; before, a delivery of 9 plain boulders released both df-ai's own stone orders and the owner's daily coffins, so coffin jobs cancelled. `dfai-standing-orders stone` shows the stone already owed.
- dfai-standing-orders: a released stone order now gets only as many jobs as there is plain stone for (its amount is lowered to its share), and an idle keep-10 order is held again when it would post more jobs than there is stone. A keep-10 coffin order released for 5 boulders had posted 8 jobs, and most of them cancelled.
- df-ai stocks: empty barrels and pots on a tavern's booze stockpile now count as free for brewing. They were skipped as "inside a tavern", so a fort with ~150 empties there counted 4-19 and cut every brew order to that while drink fell from ~8300 to ~1250; the game does take them. Rock mugs and pots also wait for plain stone like slabs.
- dfai-standing-orders: when plain stone comes back, only the short stone orders it can feed start again (slabs and coffins first, one boulder per job), the rest on later days: releasing all of them at once for a dozen boulders cancelled 31 jobs. `dfai-standing-orders stone N` shows what N boulders would release.
- dfai-standing-orders: when a stone order waiting for plain stone is really short (its own keep-10 check passes, counting only loose items as the game does) for 7 game days, a stone storeroom is dug through dfai-build for its stone (one at a time, at most one every 28 days). Nothing else digs in a grown fort, so the held orders could otherwise wait for good.
- dfai-standing-orders: the owner's keep-10 stone orders (rock furniture, slabs, coffins, blocks, mechanisms, mugs, pots) wait while no plain (non-economic) stone boulder is in reach, and start again once 5 are: with none to use, DF posted their jobs daily and each one cancelled "Needs non-economic hard stone boulders" (~300 per 50000 log lines). `dfai-standing-orders stone` shows the state.

- df-ai stocks: one-time mason and mechanic orders with no stone named (slabs, coffins, doors, blocks, mechanisms...) are held while no plain (non-economic) stone boulder is in reach, and released when some is: a fort that had stopped digging kept posting slab jobs that cancelled "Needs non-economic hard stone boulders" about 100 times per 20000 log lines.
- dfai-ghost-watch: when memorial slabs wait and no plain (non-economic) stone boulder is in reach, it orders a memorial hall dug for its stone (one at a time, at most every 28 game days); engrave jobs held for blank slabs now count as needing stone too.
- df-ai military: invaders that have left the map (DF marks them inactive) are no longer targets; a retreating siege's 30 leavers at the map edge got 540 kill orders re-given every pass, because the game empties kill lists naming them.
- dfai-toollabor: no longer moves picks and axes out of bins onto the floor (owner: no teleporting items).

- dfai-holiday: a crew member busy only with self-care or soldier chores (drinking, sleeping, picking up gear, filling a waterskin) now counts as idle and is swapped out; before, any job at all kept his seat, and an off-duty soldier held a slab seat through a whole holiday without cutting anything.
- dfai-holiday: soldiers whose squad is on duty this month (training, a whole-squad station, a kill list) no longer get seats in the slab, mood or care crews; they never take jobs, so the slab crew cut nothing in two holidays.
- dfai-holiday: the slab/mood crew is now the best-skilled holders of each needed labor (civilians on ties), and a crew member idle a game day while the jobs wait is swapped for the next one (was: the first three in table order, e.g. unskilled soldiers stuck at the party).
- df-ai no longer re-logs every old crime as "New crime discovered" each time a save is loaded.
- dfai-toollabor: no longer puts picks/axes into workers' hands; instead raises the number of miners while dig jobs wait (owner rule: no teleporting into inventories).
- Convicts are no longer left locked up after serving their sentence when
  the fort's sheriff, broker, bookkeeper or manager is stuck off the map:
  df-ai frees such a post after 3 game days away and appoints someone who
  is there.
- df-ai.log no longer re-prints every past death at the site ("[RIP] ..."
  for decades of dead pets and dwarves, ~2800 lines) each time the game is
  loaded; only deaths that happen while df-ai runs are logged.
- Ghost watch: when no memorial hall spot is free, an engraved slab for a
  dwarf whose body lies in no coffin is set by the gate at once, not only a
  walking ghost's, so the dead don't rise while a new hall is dug.
- An invader's flying animal (a mount, ridden or not) no longer counts as
  an approaching invader anywhere on the map: no army muster at the gate,
  the civilian alert stays up steadily until the last one leaves, and a
  squad goes only when it comes down to fight (ralph run 186).
- An invader's flying mount that lost its rider and circles out of reach
  above the fort now sends the civilians indoors (and no longer keeps the
  squads mustered outside at the gate); while the shelter holds drink for
  everyone, thirst no longer lifts the alert for a drink break.
- During a siege the squads keep chasing an invader they are already on
  while it stays near the fort, instead of being called back to the gate
  and sent out again every few moments as it steps in and out of range.
- Petitions for a grand guildhall or temple complex are turned down when
  the fort already has the hall: df-ai can only smooth and engrave, which
  never reaches the grand tier, and an accepted promise left unbuilt for a
  year upsets the guild.
- df-ai now ties a guild to the guildhall built for its profession (as the
  game does for guilds in cities), so the game counts the hall as theirs.
  The guild still petitions at the game's own pace, now for a grand hall
  (seen on the live fort with one guild tied by hand).
- Guilds and religions no longer get turned down for halls and temples the
  fort already has: df-ai accepts such a petition against the existing
  location (the game marks it fulfilled at once), or raises the hall's value
  when it is under the asked tier's value, instead of rejecting it for "no space".
- df-ai now finishes decorating rooms that must reach a value (guildhalls,
  temples, noble rooms): a single smoothing job anywhere in the fort used to
  keep every such room waiting on "smoothing" forever, so none was ever
  engraved and guilds kept petitioning for halls they already had.
- df-ai buys food from caravans only while the fort is short of meals or
  cooking ingredients; a fort with full food stockpiles no longer fills
  them further with bought plump helmets and fruit.
- df-ai no longer places a big melt order for a few bolt stacks and cuts it
  back the same day: melt orders now count designated items, not the bolts
  inside each stack (one melt job takes a whole stack).
- Full food stockpiles get room again: when a food stockpile is full,
  large pots (and barrels, while plenty of empty ones are spare) holding
  nothing but dye, bags of dye or inedible dye plants are taken to the
  garbage dump a few at a time, keeping a reserve. Fat and fresh harvests
  had nowhere to go while old dye surplus filled the piles.
- Cloth farm plots stop growing dimple cups (dye only) while the fort has
  plenty of dye: with no thread crop for the season the plot lies fallow
  instead. One fort had 34000 dye and 24000 dimple cups filling every
  food stockpile, so butchers' fat had nowhere to go.
- Butcher's shops no longer fill up with animal hair: while every refuse
  pile that takes bones and hair is full, surplus plain hair (not wool;
  50 pieces are always kept for sutures and books) goes to the garbage
  dump a few at a time, so the piles make room for bones again.
- Workshops stuffed with finished goods get emptied: a new helper hurries
  the haul jobs out of any workshop holding 75 or more products (the game
  makes such a workshop work 2 to 10 times slower). In the stream fort a
  tanner's shop held over 3000 tanned skins that nobody ever carried out.
- The wounded are no longer sent to a hospital with wild creatures about:
  a hospital beside water counts only while no wild animal is in view of
  it, and the other hospitals take patients meanwhile. A wounded dwarf had
  died of thirst on the long stair down to a hospital whose patients kept
  being scared off their rest by crundles from the cavern below.
- Dye cloth orders no longer pile up: df-ai stops counting fresh bolts still
  lying on the looms as ready to dye, so it no longer places a new dye
  order nearly every day that it then has to cut back.
- Farm plots no longer take a crop with no seeds in stock just because
  their tiles still hold last season's plants: only seeds of the plot's own
  crop count as planted (fewer "Plant seeds: Needs ... seeds" cancels,
  especially after a holiday over a season change).
- Owned bedrooms whose bed was never rebuilt (no furniture task left) get
  furnished again, and df-ai now loads its plan before it looks up each
  citizen's bedroom on load (it used to log "can't getbedroom" for every
  citizen at every load).
- The steel armour and weapon standing orders now wait for a full kit of
  steel (14 bars) instead of each waking on 1-3 bars, so one new bar no
  longer sends ten forge jobs that all but one cancel; steel making now
  runs up to that kit.

- A booze stockpile linked to a full storeroom now also gets a link to the next storeroom with room, so its empty barrels and pots keep leaving.

- Empty large pots are now cleared off tavern booze stockpiles the same way as empty barrels: the empty-barrel storeroom takes empty pots too, and df-ai counts them when it decides a storeroom is needed. Before, once the barrels had gone, 29 empty pots filled a tavern's 5-tile booze pile.

- The standing work orders' "only with N bars/logs/stone" checks no longer count items built into walls, floors and pillars: those items are kept forbidden (and df-ai's yearly unforbid leaves them so). Before, one steel bar built into a pillar let the steel armour and weapon orders post forge jobs every day that were all cancelled with "Needs steel bars".
- When empty barrels have nowhere to go (every furniture storeroom full, none left in the plan), df-ai now has a storeroom dug just for empty barrels (up to 4 per fort). Before, tavern booze stockpiles filled up with empties and no booze could be delivered there.
- A booze stockpile cluttered with empty barrels is now linked to a storeroom for barrels that has room, so haulers carry the empties there (slowly: about a dozen per game season in one fort). The live test that had ruled this out had a full storeroom and too short a wait.
- Charcoal, ash, wooden furniture, dyeing and brewing orders that df-ai holds while their input runs out are now let go only for the inputs that are actually free, and cut down to that many. Before, the last log already in use by one ash job let a whole 5-job order go, and the other jobs were cancelled with "Needs logs".
- The standing orders for charcoal, beds, barrels, bins and buckets now wait for at least 50 usable logs, like the ash, splint and crutch orders already did. Before, with no wood in reach they posted a job every day that was cancelled with "Needs logs".
- The standing weave orders (silk, plant and yarn cloth) now count only whole threads. Before, leftover thread scraps met their "at least 5 thread" check and the looms got jobs that were cancelled with "Needs 1 unused collected yarn thread".
- Smelter orders that take ore boulders ("make bronze bars (use ore)", flux for pig iron and steel) are now cut back to the boulders the fort can reach, and new ones are sized only from reachable boulders. Before, an order whose ore was used up kept posting a job every day that was cancelled with "Needs tin-bearing boulders".
- Melt orders are now cut back when the items they were placed for are gone (melted under an older order, traded, carried off). Before, leftover melt orders posted a job every day that was cancelled with "Needs melt-designated item".
- A siege that arrives while migrants (or a returning militia captain) are still settling in now gets battle stations and the civilian alert; before, df-ai skipped its whole danger check until every newcomer had settled.
- The daily "empty barrels lying loose" check no longer counts barrels that a stockpile has already claimed as its next container (about 70 of the ~160 it reported). Empty barrels piling up on tavern booze stockpiles are still open: linking a furniture stockpile to collect them didn't get them hauled in a live test.
- Squads without a barracks of their own now share the least crowded barracks instead of all piling into the first one (one fort had 15 of 18 squads training in a single room), and squads that got their own barracks give up the shared one.

- Updated to DFHack 53.17-r2rc1 (test release; fixes a DFHack texture crash while loading saves). The game manager no longer restarts the game while a plugin or DFHack install is still copying files: once it started the game on half-installed files and it hung at startup.

- Ore digging no longer marks open cavern air for mining: a vein near a cavern ceiling used to get the whole box around it marked, so miners kept walking over to tiles they could never dig ("Inappropriate dig square"), and df-ai would try to build floors over the cavern there.

- Smelting no longer strips your standing smelt orders' "at least 5 ore" check, steel armour and weapon orders wait until there are enough steel bars instead of cancelling every day, and standing orders another system edited are put back as written.

- A dwarf in a strange mood no longer keeps the whole fort out of shelter during a siege: df-ai skips the civilian alert while a mood is gathering its materials (a moody dwarf shut out of them goes mad), but it counted a moody dwarf as "in danger" from ordinary hunger a few days into any mood, so one possessed planter kept every civilian out working through a 78-goblin siege. Sieges, raid parties and megabeasts now raise the alert unless a moody dwarf is truly close to dying of thirst or hunger.

- Raids and sieges now sound the civilian alert: DF 53 sends its goblin raids, ambushes and sieges as marauders, which df-ai's danger check didn't count, so a 78-goblin siege fought through the fort with civilians still out working and the squads on battle stations only a day later. Three or more reachable marauders now count as an invasion (a lone thief still doesn't), and a strange mood that holds the alert back now says so in the log.

- Fixed a game crash: df-ai's threat check read the map tile under every creature, and a creature standing where the map has no tile (a flier above the top level or one stepping off the map edge) crashed the game. Such a creature is now treated as out of sight.

- The steel chain gets its iron: df-ai no longer spends the last iron bars on its own iron helmets, gauntlets and bolts while a repeating pig iron or steel order is waiting for 5 iron bars on hand. Before, every iron bar was forged into iron gear the moment it was smelted, so the pig iron order never saw 5 bars at once and no steel was ever made. Waits for the next plugin install.

- The steel chain runs again: the weapon helper used to move a standing "keep 10 steel spears" order to iron whenever steel ran out, and that order then turned every new iron bar into iron spears, so no pig iron or steel was ever made. The helper now leaves repeating orders alone, and the standing orders put back any material another script changed.

- Melt orders work again: df-ai marked invaders' arrows and bows for melting in a way the game never saw, so every "Melt a metal object" job cancelled with "Needs melt-designated item" and nothing was ever melted. df-ai now marks them the game's way and repairs items marked the old way.

- An enemy shut in a small pocket it can't walk out of (for example a goblin df-ai dropped into the pit pen) no longer calls the whole army to battle stations. Before, one pitted goblin thief made every squad stop training and muster at the gate every few game days for months.
- The cistern's stair hatch is now locked and unlocked by df-ai even when the plan puts the stair in its own small corridor room beside the well room (the generic01 well layout). Before, df-ai only looked at hatches inside the cistern and the well room, so that hatch was never locked while the cistern held water, and never opened for a dwarf who had fallen in.
- df-ai now mines bituminous coal or lignite for manager orders that wait on fuel: when an order is held until the fort has N coal bars and it has fewer, the nearest coal vein is marked until 10 boulders of it are on hand (they are turned into coke). Before, df-ai dug coal only for its own small fuel need, so the player's smelt orders could stop for good with thousands of coal tiles in the rock.
- Stream supervisor: after three restarts in an hour it now holds further restarts until the hour is up and keeps watching the game (saves, helper pages, diplomats), instead of shutting itself down. When the game is stuck on a diplomat meeting only a human can answer, it waits and pings rather than reloading a save, since the same meeting would just come back (a baron meeting once caused five reloads and then seven unwatched hours).

- Stream supervisor: a save that crashes the game while it loads is no longer retried forever. After it has crashed the game twice, the supervisor loads the newest older save of the same fort instead and says so (one swap's save crashed the game on every load and took the stream down until it was loaded by hand).
- A dwarf who ends up inside a locked cistern (for example knocked down the well during a brawl) is let out: df-ai now unlocks the cistern hatch while someone is below and locks it again once they have left. Before, it only ever locked it, and two farmers starved down there.
- No more tavern keepers by default (new df-ai.json option `tavern_keepers`, false): df-ai fills no keeper post and takes every keeper at the fort off duty. Dwarves still drink from barrels; this is meant to cut the drunk brawls that turned lethal in full-militia forts.
- Full-militia forts no longer recruit and dismiss the same dwarves every few days: the army is trimmed only when it is clearly over its target, so dismissed dwarves stop walking off with a weapon each round.
- df-ai now mines ore for the player's own manager orders: when an order (one-time or repeating) waits on metal bars with none free, it marks a vein of that metal's ore (steel and alloys: the ores of their ingredients) until 10 boulders are on hand.

- Holidays: dwarves who give water and food, carry the wounded and doctor them keep those jobs while anyone lies wounded (a 28-day holiday had left 14 patients with nobody to bring them water).
- The mill no longer grinds every spare dimple cup into dye. Surplus plants were milled with no say in which plant, so one fort piled up over 31,000 units of dye in 6,400 bags while it needed 10, every new bag went straight to the mill, and df-ai kept weaving cloth bags to replace them. Once the fort has its dye, df-ai mills only flour and sugar plants.
- Goods df-ai sells to a caravan now really belong to the merchants, so they pack them and take them home. Before, every item df-ai traded away stayed behind in the depot for good (one fort had over 2000, mostly totems and meals), the game recorded each visit as the caravan going home with nothing, and df-ai's next trade mistook its own old totems for the caravan's wares. Items left behind that way are handed back to the fort once no caravan is on the map.
- df-ai mines ore veins again after a fort is reloaded. Its list of the map's veins was only made when it first planned the fort and was never saved, so after the first reload it thought the map held no ore at all: a fort with thousands of iron ore tiles left mined none for decades and its steel orders waited on iron forever.
- Steel, alloy and other metal orders now wait while the fort has no free bars of the metal they need, instead of sending a dwarf to the workshop to give up every few days (a steel order whose iron had gone elsewhere was the fort's most common cancelled job for a whole year).
- Wounded farm animals that lie down to rest are no longer led straight back to their pasture, which cancelled their rest over and over.
- Fixed df-ai reading the wrong memory when checking whether an animal is someone's pet (every animal looked like a pet), and pasture moves now judge each pen by the animals the game has in it: an alpaca was put into a pen holding about nine times what its grass could feed. Animals are culled for lack of grass only when they are actually starving.
- New read-only helper `dfai-caravan-watch` logs what the game records about each caravan visit (the values it tracks while the caravan is at the depot, and the visit record it keeps when they leave), to find out why the home caravan keeps arriving with "trade sentiments are terrible" although df-ai pays it about three times what it takes.
- df-ai now orders backpacks, flasks and quivers to cover every soldier who has none (ten at a time), and no longer counts backpacks that belong to a soldier as spare; before, it kept only two spare, and 150 of 177 soldiers had no backpack to carry food.
- df-ai no longer counts quivers and flasks that belong to a soldier (left in a stockpile while his squad is off duty) as spare, so it orders quivers when crossbowmen have none; before, 21 crossbow soldiers went without a quiver, and so without bolts, while df-ai thought it had 10 spare.
- The bolt-freeing helper keeps a log of its changes and can list which "Equipment mismatch" cancels followed one of them, to tell its own side effects from the game's.
- df-ai no longer turns spare bones into training bolts while the fort already holds far more training bolts than it needs (it kept ordering bone bolts every few days with over 100,000 in stock).
- The bolt-freeing helper no longer reshuffles a squad's bolts while one of its soldiers is on the way to pick up gear, which made those soldiers give up the trip ("Equipment mismatch").
- df-ai counts the fort's bolts correctly again and stops queuing new bolt orders every week while tens of thousands of bolts lie in stock (a counting bug saw almost none).
- Marksdwarves fill their quivers again: bolts the game ties up in storage jobs that no dwarf ever does are released from the squad, so it hands out bolts the soldiers can actually pick up (new helper dfai-ammo-unlock).
- Crossbow squads whose bolts are stuck out of reach (the game ties them up in storage jobs nobody does) are no longer sent to shoot fliers, hunt wildlife or face great beasts; a squad with bolts, or a melee squad, goes instead.
- The refuse chute waits longer for a quiet moment before it opens its hatch, so dwarves carrying refuse there are no longer turned back ("Drop-off inaccessible") in bursts.
- df-ai no longer marks digs on tiles a building stands on (a stair planned under a hatch that was built first): miners kept walking there and cancelling "Inappropriate dig square", and stale marks under furniture are cleared.
- The cistern hatch is locked again even when animals (dogs, fish from the river) are down in the cistern; before, any creature below kept df-ai from ever locking an open hatch.
- Squads no longer let go of a wild creature that is attacking a dwarf just because it flew out of reach for a moment (they were re-ordered after it the next instant, over and over, when giant bats dived at soldiers in the caverns).
- Orders held for want of an input (logs for charcoal, ash, bolts; ash for lye; empty barrels for brewing) are now released only as far as the inputs in reach go, oldest first, instead of all at once when one log turns up; the rest stay held, so they stop posting jobs that cancel "Needs logs".
- df-ai now switches DF's "collect webs" standing order off while no web is within the fort's reach (and no moody dwarf wants silk), so looms stop posting web-collecting jobs that can only be cancelled.
- Spinning orders are no longer pinned to one wool (DF never started a pinned spinning job); df-ai orders spinning only while real wool is on hand and unpins old pinned orders.

- Spinning now uses only real wool (sheep, llama, alpaca): yak, cow and
  reindeer hair was being spun into thread that can't be woven and that no
  stockpile takes, so it piled up on the farmer's workshops. Weaving orders
  also no longer count thread sitting in dwarves' chests or still on another
  workshop, which looms can't use.
- Brewing now waits while every empty barrel and pot is held by a food
  stockpile as its spare container, instead of being cancelled "Needs
  empty food storage item" over and over; and df-ai no longer counts
  caravan, full or busy pots as free, so it makes new pots when it runs
  short.
- Coke-making and alloy orders now wait while the fort has no fuel (and
  no magma smelter), like smelting and forging already did, instead of
  being cancelled "Needs refined coal" again and again.
- Cloth dyeing orders now wait while every undyed bolt is still on a loom
  or in someone's chest, instead of being cancelled again and again.
- Cloth dyeing orders are no longer placed for cloth that is already dyed:
  df-ai read every dyed bolt as undyed and kept a dyeing order open that
  the game cancelled again and again.
- Smelting and forging orders now wait while the fort has no fuel (and
  potash/lye orders while it has no ash), instead of being cancelled daily.
  The flood guard's safety bars are built from metal bars only, so they no
  longer use up the fort's charcoal.

- Charcoal, ash and wooden-item orders now wait while the fort has no log
  it can reach, instead of sending a dwarf to cancel the job every day.

- Wild creatures that threaten a dwarf are now handed to the nearest squad at home instead of always the same one. Every cave crocodile, helmet snake and giant olm in the last two years went to one squad wherever it stood, and a squad away on a mission could be picked too. The order line in the log now says how far the squad had to go.
- During a civilian alert the wounded are no longer sent to a hospital outside the shelter. The hospital-water helper had closed the dry hospitals in favour of one beside water deep below the fort, where the alert doesn't let civilians go; now the hospitals inside the shelter reopen while the alert lasts.
- Livestock no longer shuttle back and forth between two pastures. df-ai judged a pen's crowding twice with two different head counts, so one check moved animals out of the big overcrowded pen and the other sent them straight back in, about a thousand hauling trips a year.
- A hostile flier shut inside a sealed space (such as a prisoner dropped into the execution pit) no longer counts as a threat over the fort: df-ai now checks that a marksdwarf standing in the fort really has a clear line of fire to it, not just that some fort floor lies nearby behind the rock. One such bird-man kept the whole fort under a civilian alert for most of a year.
- Execution pit: df-ai no longer unforbids the pile at the foot of the refuse chute while the pit is being rebuilt. It used to free those items once a game day (about 1300 a day) right after the pit had forbidden them, which could lure haulers down the open shaft again. Helper scripts can now tell df-ai which tiles to leave forbidden, and df-ai.log writes one count line instead of one line per item.
- The execution pit's refuse crusher no longer stops for good when a butchered animal's bones land under it: only the remains of the fort's own people and pets hold it.
- Execution pit: while the pit is being rebuilt, everything loose down the shaft (the pile at the foot of the refuse chute, the pen) is forbidden, so haulers no longer walk down to fetch it; the builders' stair is only taken out while nobody is below, and the order is called off if someone goes down before it is done; a construction whose stone lies where nobody can walk is placed again with other stone. Seven dwarves were shut in under the pit and died of thirst, and the stair that would have let them out waited for a stone lying inside the sealed pen.
- Helper scripts: buildings the helper scripts place (the execution pit, new rooms, memorials) no longer sit suspended forever when a creature interrupts the builder. DFHack's suspend manager mistook them for planned buildings and never resumed them; the daily fort check now resumes them (at most three tries each). The execution pit had waited a third of a year on one floor tile, and six farm plots for years.
- Execution pit / refuse chute: the hatch over the refuse chute now stays locked (dwarves still dump onto it, and the pit still drops the load through it), it only opens with nobody on it or one step from it and nobody down the chute, and the pit no longer gets stuck trying to dig a stair through its own floor after rescuing a dwarf from below. A planter carrying rotten food fell eleven levels down the chute and died.
- Hospitals: df-ai now puts a doctor on the staff of every hospital in the fort, including ones built by the helper scripts or by hand, not only its own infirmaries; and the hospital helper never sends the wounded to a hospital that has no doctor (it closes such a hospital while a staffed one is open). A wounded dwarf had been carried to the deep fort's unstaffed hospital and died there undiagnosed.
- Military: crossbow squads now stay on a hostile flier they are already chasing while it circles a little past the fort's yard or climbs a few levels, instead of dropping it the moment it rose and taking it again when it landed (an agitated giant bluejay got six squads ordered and recalled over a hundred times each). Squads letting go of a flier is now logged.
- Hospitals: the hospital helper no longer opens and shuts hospitals over a well whose water level hovers at the edge of usable (it now waits for three checks in a row before changing its mind), and it counts as patients only dwarves resting in bed or flagged by the game as needing care, not every dwarf with an old scar who happened to be lying down. The Herald's wounded count uses the same test.
- Hospitals: a well over water shallower than 3/7 (or over no water at all) no longer counts as a hospital's water. The game calls such wells dry, so orderlies could not fill buckets there, yet the helper still thought the hospitals beside them were fine. Dry wells are now listed in the hospital and fort-health status lines, and the wounded are steered to a hospital with real water.
- Military: soldiers no longer sleep on the floor in the months the training schedule left without a sleep setting. DF's default staggered-training routine kept "no sleep setting" in its old off months, and in those months soldiers dropped to sleep wherever they stood, even with a bedroom or a free dormitory bed. df-ai now sets those months to sleep in bed like the Off duty routine.
- Deep dig: df-ai no longer floors over the deep dig's stair shaft when it later plans a room on a level the shaft passes through (the shaft is on df-ai's leave-open list now), and a finished shaft takes up any floor built over its stair. One fort's shaft had been cut off by a stockpile room's floor.
- Deep fort: df-ai no longer floors over the stair a helper dug down to the deep fort (the helper now tells df-ai which tiles to leave open), and the deep fort checks its stair every pass and re-opens it if anything blocks it. One fort's deep-fort corridor had stalled for half a game year after its stair head was quietly floored over.
- Deep dig: the deep dig now notices when water has filled its stair shaft and the Deep Hall at the bottom. It stops sending miners out on new galleries, and the stream tour and the newspaper show the shaft as flooded instead of as a dry hall. One fort's shaft had stood full of water across 47 levels for decades while the paper still praised "146 exploration galleries" (one was ever dug).
- Deep fort: the stair down to the deep fort is now carved into a natural floor instead of built, and an old stair construction whose stone is stuck out of reach is dropped. One fort's deep fort (hospital by the cavern lake) had waited years at "1 of 42 to go" because its stair's stone lay inside the shaft that stair was meant to open.
- Wells: a well dug by the well-shaft builder whose shaft fills to the top (water standing on the well and the floor round it) is now taken down and its hole floored over once the water is shallow enough to build on. The fort's own water search also skips df-ai's aqueducts, cisterns and flooded rooms. One such well, sunk into a river-fed channel under a library, drowned 30 dwarves.

- Smelting: a smelt order whose ore lies where no dwarf can walk (a boulder on an unreachable cavern tile) no longer blocks all other smelting. It is put on hold until that ore turns up in reach again, and new smelt orders only pick ore the fort can reach. One stuck magnetite order had kept over 200 boulders of other ores unsmelted for years.

- Military: every barracks room now gets both its Barracks zone and its archery range, stacked on the same tiles. Whichever piece of furniture was built first used to decide the room, so half the barracks were only archery ranges whose squads could not sleep in their own beds, and the rest had no range. Older forts get the missing zone added once.
- Military: squads that share another squad's barracks now train and keep their gear there but sleep in their own bedrooms or a dormitory. DF needs a bed in the barracks for every member of every squad allowed to sleep there, and with a dozen squads sharing an 8-bed barracks most soldiers slept on the floor even when they owned a bedroom. Archery ranges no longer carry sleep rights.
- Farming: a plot whose crop is already growing no longer keeps that crop for the rest of the season once its seeds run out. Fast crops such as plump helmets are harvested and replanted within a season, and with no seed left every harvested tile had farmers cancelling "Plant seeds: Needs plump helmet spawn" (900+ times at the end of one winter). Seeds already planted no longer count as free seeds.
- Well shafts are no longer dug into df-ai's own aqueduct or cistern (river-fed water rose through the well and flooded the room around it) or from inside libraries, dining or meeting rooms.
- Water safety: loose items lying in deep water (drowned dwarves' gear, food, flasks) are now forbidden so nobody is sent to fetch, eat or bury them at the water's edge, and df-ai's yearly "unforbid everything" leaves them alone. They are released once their tile is dry.
- Farming: plots are set to fertilize only as far as the potash in stock covers them (a plot needs about one potash per four tiles), instead of every plot at once whenever five potash turned up, which had farmers cancelling "Fertilize field: Needs potash" hundreds of times.
- Water safety: while the fort has drink in stock, squads now fill their flasks with any drink from the barrels instead of water. With the fort's wells dry, soldiers fetching flask water went for open water and drowned.
- Water safety: before df-ai breaks through to the river for a new cistern tap, it now builds vertical bars across the tap tunnel while it is still dry, so river water still flows in but dwarves can no longer walk from a shallow brook down the tap's shaft into deep water.
- Water safety: a dead-end stair shaft standing on deep water now gets vertical bars on its side opening when that tile is dry, so water still flows but dwarves can't wander down into it and drown; a wet opening (the game won't build there) is reported in the flood guard's status. `ai cistern` output can now be read by scripts.
- Farm plots no longer flip between a crop and lying fallow every few days when seeds run short: a plot keeps a partly covered crop while seeds last, and a fallow plot waits for a few spare seeds. Seeds a planter is carrying still count toward keeping a plot's crop, and crops two or more seasons ahead are left alone until their season is next.
- Housing: a fort that outgrows the bedrooms in its plan now gets dormitories (17 beds each, up to 4) once 9 or more dwarves have no bed of their own, instead of sleeping on the floor for good.
- Farms: seeds a hauler has already picked up for bagging no longer count as seeds a farmer can plant, so plots aren't given crops whose only seeds are stuck in a hauling job.
- Farms: a farm plot is no longer given a crop the fort has no seeds left for. Each tile without a seed made a dwarf walk over and cancel (about 1,700 "Needs plump helmet spawn" cancels in one winter); plots now take the best crop with seeds to spare, or lie fallow that season.
- Refuse chute: the hatch under the dump now waits up to ~10 game days for dump trips in progress (was ~2), and logs each drop.
- Refuse chute: the hatch under the dump no longer opens while other dwarves are still walking over with refuse (it waits up to about two game days for them). An open hatch leaves the dump with no floor, and the game cancelled every dump trip in progress, several at a time.
- Corpses and rotten items the fort can't walk to (a sealed pit, under the refuse chute, cavern pockets) are no longer marked for the dump, which stops endless "Dump item: Drop-off inaccessible" cancels.
- A citizen who turns into a werebeast at the full moon is now fought by the armed squads like any night creature, and dropped as a target the moment they turn back (before, df-ai ignored them as one of its own and unarmed neighbours got bitten).

- The bedroom kept for a citizen who is away on the world map now really stays theirs: the game unloads a dwarf who leaves the map, and df-ai took that as "gone for good" and freed the room within weeks. It now asks the dwarf's history record whether they are still alive.
- Soldiers away on the world map no longer count as present when df-ai checks whether a squad is armed enough to fight or how many soldiers still need weapons (every squad's travelling captain was counted at home).
- Trade: the check that skips goods the haulers can't walk to now works out where the fort's dwarves stand on the same game tick. It used to keep that answer for up to a game day, and the game renumbers its walkable areas when the map changes, so at one caravan it judged all 5013 goods out of reach and offered nothing.
- A citizen who leaves the map for a while (a trip to another site, a raid) keeps their bedroom. df-ai used to tear the furniture out every time they left and rebuild it when they came back; a fort whose militia captains travelled often did this hundreds of times a year.
- Flood guard: doors that open from a dry corridor into a room standing 4+ deep in water are now locked while nobody is in the water, and unlocked again (only the ones it locked) once the water is down. A flooded tavern and infirmary had stayed open to traffic and drowned another dwarf a month after the flood.
- Cisterns: a floodgate that can't shut because something lies in its doorway (a drowned dwarf's bones and clothes) is now treated as open. df-ai used to count it as shut and let water into the cistern with the inlet stuck open, so the river pushed up through the cistern's wells and flooded the rooms above. It now keeps the cistern's outlet shut and says why, and the flood guard script closes the outlet itself (it also never found the levers before).

- No well in a tavern over deep water: patrons fell down the open shaft and drowned in the cistern. df-ai no longer builds one there, and takes an existing one down (only while nobody stands beside it) and floors the shaft.

- Trade: goods the haulers can't walk to (on a flooded cistern floor, in the execution pit's pen, in sealed cavern pockets) are no longer sent to the depot; they used to fill the caravan's stay with thousands of "Could not find path" cancels while the broker waited for them.
- Mist generator: it is never placed over a well, channel, hatch or other hole in the tavern floor, and one that finds such a drain under it stops priming and says so on its status (a pump drawing through the tavern well lifted cistern water onto the floor, and dwarves ended up drowned in the cistern below).

- Wells: once the well cistern holds water, df-ai locks the hatch over the cistern's access stair (it was left open, and two dwarves drowned on that stair).

- Dye cloth: old orders that asked for amber cloth are switched to any colour too (new requests were being added onto the old amber order, so the earlier fix never showed).

- Execution pit: the pit no longer tears down its own half-built cap when the builder walks down the shaft stair to lay it (it took the builder for a dwarf shut in below), and it builds a stair where its miners' stair was taken out instead of marking an impossible dig there. A pit stuck "1 tile left" for a year and a half now finishes sealing itself.

- Holidays and ghosts: during a holiday, a few masons, engravers and furniture haulers keep cutting, engraving and setting memorial slabs for the dead (like the strange-mood helpers), and when every memorial hall is full a ghost's slab is set outside by the fort gate instead of waiting.

- Work orders: orders df-ai places for "any material" (plant processing in particular) really take any material now; they used to ask for the world's first plant only, so plant processing never ran, pig tails piled up unused and all the farmer's workshops sat on jobs that were cancelled again and again.

- Clothing: Dye cloth orders now take any dye instead of asking for amber dye nobody had; they were picked up and cancelled hundreds of times a year and no cloth was ever dyed.

- Strange moods: raw glass is only ordered when the fort has sand, and any raw glass order left waiting with no sand now holds until sand arrives, instead of being picked up and cancelled every day (a glassmaker's leftover order was cancelled hundreds of times).

- Civilian alerts: the Safety burrow is rebuilt from scratch at each alert, so it grows with the fort (a re-flood used to add nothing, leaving most stockpiles outside it and civilians cancelling thousands of hauling jobs).

- The instrument collection no longer orders instruments whose parts need sand or clay the fort does not have, and an order already placed for such a part now waits for the material instead of being cancelled over and over (a glass instrument case was cancelled about 70 times per few game days and stalled the whole collection).
- Weapon orders for soldiers no longer count metal bars that are built into the fort or out of reach, or bars already promised to other orders; an order stuck on a missing metal moves to a metal the fort has (bronze spears were cancelled daily for want of bars that were really floor grates).
- Items lying on a planned building site are no longer sent to the dump while a strange mood needs them (a weaponsmith's mood waited 10 days on a boulder that was dumped and released every day).
- A dwarf in a strange mood who needs bones no longer has a skeleton sent to the dump over and over while waiting for it.
- The same fix now holds for moods that need several bones: it used to stop protecting the bones once the first one arrived.
- Holidays: a holiday saved by an earlier fort no longer carries into a new embark (no stuck party-mode camera, no restoring another fort's labors).
- Tool labors: a dwarf already carrying a pick or an axe now keeps mining or woodcutting, even a noble. Dwarves who lost the labor kept their tools, so the dwarves given the job had nothing to work with: a new fort sat with 66 untouched dig jobs and two trees on its trade depot site, and its first caravan left without trading.
- Memorial slabs: the ghost watch no longer rushes slab-engraving jobs when there are no blank slabs to engrave. It used to mark all of them urgent, so the fort's few masons kept grabbing and dropping them ("Needs unengraved slab", hundreds of times) and never cut the blank slabs they needed. Engraving jobs beyond the blank slabs on hand now wait, and cutting blank slabs is rushed instead.
- Justice: df-ai no longer takes petty crimes to trial (ignoring a noble's production mandate or a job order, disorderly conduct, vandalism, tantrum damage). With no hammerer every sentence is jail, and a jailed dwarf only drinks what others carry to him: Wetpage's bookkeeper was jailed for ignoring the mayor's mandate and died of thirst in his cage. Murder, theft and other real crimes are still tried. New safety net `dfai-prison-watch`: a citizen serving prison time who gets thirsty or hungry has the rest of the sentence commuted.
- Gate: the curtain wall's drawbridge now gets a real lever a few tiles inside the gate, built and linked by the fort's mechanics, and a dwarf pulls it to shut or open the gate. The pull is held while anyone stands in the gateway. The old no-lever switch is kept only as a logged fallback for an outnumbered fort whose lever wasn't pulled in time.
- Nobles: a bookkeeper, manager or broker laid up in bed for 3 days loses the post to someone fit, but the seat filler then handed it straight back to the same bedridden dwarf (68 times in one year at Wetpage). Dwarves who are down are no longer candidates for a post.

- Justice: df-ai no longer appoints a hammerer, and releases one it finds. A hammerer it had appointed beat a dwarf to death for breaking a mayor's production mandate; without one, crimes end in jail or a beating instead.

- Digging: in small forts, where every miner also farms and hauls, dig jobs could sit for good while other work always came first. Dig jobs left unworked for a game day now get pushed to the front, up to half the miners at a time, so farming and drink keep going too.

- Cage traps: when there is no empty cage to reload a sprung trap, the reload jobs wait instead of being taken and cancelled over and over ("Needs empty cage"), which kept dwarves, miners included, from other work.

- Sieges: forts with a curtain wall build a drawbridge across the gate and raise it when invaders outnumber the armed soldiers 1.5 to 1, after calling everyone in; it opens again when the odds even out, the invaders leave, or dwarves are stuck outside with no enemy near.

- Sieges: soldiers already fighting an invader are no longer called back when it steps outside the curtain wall (pulling them out mid-melee got them cut down from behind).

- Desk, Systems audit: a flow chart of how the systems connect, read from the code on every deploy.
  - It covers: which script runs or uses which, whose saved state it reads, the plugin calls, the DFHack tools it drives, and the game resources it changes.
  - Click a group for its modules, or a module for its inputs, its outputs and the systems it shares game resources with.
- Ghosts:
  - Engraved memorial slabs no longer pile up once the cemeteries are full; at Wetpage 126 waited while 27 ghosts walked.
  - `dfai-ghost-watch` now sets them in memorial halls (a new `dfai-build` room kind, `memorial`), ghosts' slabs first, up to 20 a day. With slabs waiting and no spot free it orders a hall and puts it at the front of the queue.
- `dfai-build`: an order with no site goes to the back of the queue and is retried after about 10 game days. It no longer holds every order behind it; a hospital by a frozen pool had blocked a memorial hall, a music hall and two workshops.
- Review fixes (night of 2026-12-03):
  - Siege stance has hysteresis: the squads charge at 2:1 and fall back under 1.5:1, so wounded soldiers dropping out don't flip it back and forth.
  - "Inside the wall" is an explicit box test; invaders in the caverns or far below no longer count as inside.
  - Squads muster at the wall gate only while invaders are on the map; for a beast in the caverns they muster at the fort entrance. Muster orders to an earlier gate position are recognised and cleaned up.
  - Uniform weapons: an unheld but unusable item (destroyed, a training weapon) is dropped again; only a weapon in a living citizen's hands is left to DF.
  - Soldiers fill only Doctor posts when no civilian is free, not tavern or library jobs. The doctor labors apply only to this site's doctors.
  - The chief medical post never goes to the militia commander or a squad leader.
  - `dfai-hospital-water`:
    - It no longer orders a second hospital while one is being dug.
    - The natural-water search recovers after a reload, and a Water Source zone is never made twice on the same tile.
  - `dfai-deepfort` starts early only for a fort of 20+ whose water freezes, or that searched and found no natural water, not every cistern-fed fort.
  - `dfai-walls`:
    - It takes down only cage, stone-fall and weapon traps on the wall line.
    - A finished wall reopens only for gaps the builders can actually close.
  - Save check: a stuck `_tmp` save folder older than 10 minutes no longer blanks the Desk's plan pages.
- Execution pit unstuck: when `dfai-pit` reopens the miners' stair for a dwarf shut in below, it builds a constructed stair, which can't be channelled. Capping the pen again then retried "Dig channel" forever ("Inappropriate dig square" 700+ times at Wetpage), and the pit's zone stayed switched off. Nothing was pitted while ~90 goblins sat in cages. The cages they filled left 30 cage traps unloaded ("Load cage trap: Needs empty cage" ~7,000 times). The pit now removes that constructed stair and drops the impossible channel job, then caps the pen with a floor as before.
- Caged prisoners: df-ai logs "marked ... for pitting" and "waiting for ... to be stripped" only when it changes, not every pass (12,000+ identical lines a year). The pitting line says so when the pit zone is switched off.
- Hospitals steer the wounded to water: while a hospital beside lasting water has a free bed, `dfai-hospital-water` switches off the hospitals that have no lasting water (the zone's Active flag only; the zone, its beds and its location stay). The wounded are then carried to the wet one. A dry hospital with a patient in it stays open. The dry hospitals are switched back on when their own water returns, when the wet beds are full, or when no hospital has water left (a frozen lake), since any hospital beats none. Only zones the script switched off are switched back on. `dfai-hospital-water restore` switches them all back on.
- Deep fort: `dfai-deepfort` failed on every pass ("attempt to call a nil value (global 'set_priority')"). A function was used before it was declared, so the deep fort's corridor (the way to the winter hospital over the lake) was marked one tile a pass, at normal dig priority instead of the urgent one. Fixed.
- Indoor pasture: animals are moved in only while its grass can feed them, by the same measure that moves grazers off a crowded pen. Before, 4 animals went in every pass and 4 came straight back out (Wetpage: ~800 "moved to a pasture with grass to spare" lines a month, each one a job to lead an animal).
- Modernized: jobs DFHack 53's own tools do are left to them (new df-ai.json setting `dfhack_handoff`, on by default). df-ai enables the tools and stops doing the same work, so the two no longer undo each other:
  - Unsuspending jobs: DFHack suspendmanager. df-ai's original code unsuspended every suspended job each pass, undoing suspendmanager's holds on walls that would trap their builders and on jobs waiting for materials.
  - Felling trees for wood: DFHack autochop (160-200 logs). df-ai still marks trees for a moody dwarf who needs logs.
  - Herd sizes: DFHack autobutcher. df-ai still places grazers, culls when no pasture has grass, and slaughters half-trained wild animals.
  - Clothing: DFHack tailor. df-ai's clothes orders and DFHack autoclothing are off.
  - Ghosts' memorial slabs: DFHack autoslab.
  - Crops stay with df-ai; DFHack autofarm is switched off.
- Squad weapons: DF assigns uniform items itself since v50. df-ai now drops a weapon from a uniform only when it is gone, or held by the dead or an outsider, not when a fellow dwarf has it. That had made 300+ "dropped weapon" lines a day.
- Overseer's Desk: a new Systems audit page.
  - It lists every module behind the fort: the C++ plugin files, the Lua scripts and the supervisor's Python.
  - For each one it shows what it does and whether it is original df-ai (unchanged, changed or heavily changed, measured against Ben Lubar's last upstream commit) or new in the port. It also shows the commits that changed it and its tunable constants.
  - Live values: whether each script's loop is running, its status line, its saved state, and the df-ai and supervisor settings in force (secrets hidden).
  - A filter shows only the modules to look at.
  - The catalog is built by `supervisor/tools/audit_catalog.py`, run on every `deploy.sh`. Live values come from the read-only `dfai-audit` script.
- Sieges, hold the gate:
  - The squads now muster just inside the curtain wall's gate (`dfai-guard` sends the spot), not at the fort entrance.
  - They fight invaders who come inside the wall. They go out past the wall only when they clearly outnumber the invaders (2 to 1 armed, standing soldiers against invaders on the map). Each change of stance is logged.
  - Wetpage's army of 105 chased a siege back and forth through the gate, and 23 came back.
- Curtain wall:
  - A finished wall is checked every day and rebuilt where a section is missing. `dfai-stranded` takes sections down under stranded dwarves, and those gaps used to stay open for good.
  - Wall build jobs now go first.
  - A trap on the wall line is taken down so the wall can go in.
  - Walls built one level down and the gate's fortification posts now count as standing; 8 of Wetpage's 11 "gaps" were these.
  - New `dfai-walls gaps` lists every missing segment and why.
- Winter water: the hospital goes over a cavern lake.
  - `dfai-deepfort` now aims for the first cavern that holds a lake, not the first cavern; Wetpage's first was dry and its only unfrozen water was 150 levels down. A deep fort already planned over a dry cavern is moved down once a month if a lake is found, and the old stair's unstarted digging is cancelled.
  - When the fort has no lasting water or its water freezes, the deep fort starts at once whatever the population, builds its hospital first, digs at priority 1 with its jobs set to "do now", and asks for 12 miners.
  - The stair may start up to 6 tiles off the fort's floor, reached by a short tunnel: at Wetpage every column under the cavern floor ran into cavern rock, and a clean one was 2 tiles away.
  - Water Source zones count only with liquid water in them, and wells over the cistern count as hospital water where the water freezes.
  - The bucket-filled cistern reserve was dropped as too slow.
- Site picking (`new_fort.py`) refuses sites whose water freezes in winter: region temperature under `min_site_temperature` (default 60), raised to 5 above any fort that saw its water freeze. When every site freezes, it takes the best one anyway.
- Chief medical dwarf:
  - The post goes to the best medic in the fort, soldiers, nobles and the wounded included, and that dwarf leaves their squad.
  - Under the full militia it had stayed empty, with 1,274 "no candidates" in a day while 71 of 76 were wounded.
- Saves: the supervisor, the Overseer's Desk and the room tour no longer read inside a save folder DF may be writing. That means any `*_tmp` folder, `current`, or anything touched in the last 2 minutes. A file held open there can block DF's final rename of the folder. The 3-hourly backup also waits 3 minutes after a quicksave.
- Save check: 3 minutes after each quicksave, the supervisor checks that the save finished and is whole, and pings on Discord if it isn't. On 2026-12-01 a save stuck as `autosave 1_tmp`, and every save for 8 hours copied from it and came out 9 files of 54.
- Hospital water service (`dfai-hospital-water`), once a game day:
  - It finds the fort's lasting water: wells over water that isn't the cistern, and Water Source zones. With none, it puts a Water Source zone on the nearest reachable natural water outside the caverns and asks `dfai-wellshaft` for a well.
  - When no hospital is within 40 tiles' walk of lasting water, or there are more wounded than beds there, it orders a hospital beside the water from `dfai-build`, at the front of its queue.
  - Each hospital stores 5 buckets of its own, and more buckets are made while free ones run short of the wounded.
  - Thirsty patients are reported.
- Doctors: anyone holding a hospital's Doctor post gets the medical labors (diagnosis, surgery, bone setting, suturing, dressing). The post doesn't switch them on, so at Tomemoral the doctors hauled bins while 20 diagnoses waited and no wounded dwarf was treated. With no civilian free, a soldier can be made a doctor, because a full militia had left 3,351 doctor posts unfilled.
- New worlds are pocket-sized by default (supervisor.json `world_size`: pocket, smaller, small, medium or large). A 17x17 world generates in about a minute, keeps the game fast, and its few sites are close together, so caravans and migrants arrive.
- Tool labors stand down during a holiday (dfai-holiday owns every labor then; the two were taking MINE from each other every game day). Work detail member lists are kept sorted, as DF expects.
- Civilian alert: an ordinary animal near the fort (not a great danger, can't learn) now gets one squad sent after it, and civilians keep working. The same goes for an ordinary animal flying over the fort (an agitated giant eagle locked it down again right after the first fix). Only sieges, great beasts, demons, night creatures and thinking creatures lock everyone into the Safety burrow. At Laudedmetal (year 314) agitated skinks, adders, rattlesnakes and jumping spiders kept the fort locked down most of the summer: 20 of 47 dwarves idle beside 140 dig jobs, 160 dead with no memorial slab, 26 ghosts, 44 unhappy.

- Tool labors: each dwarf gets at most one of mining, woodcutting and hunting. DF treats them as exclusive: a dwarf holding two does neither, and the game stops posting dig jobs. Nobles now come last for these jobs instead of never (the bookkeeper, manager, broker and chief medical dwarf last of all). At a 7-dwarf embark every dwarf is a noble: Laudedmetal sat 5 months with nothing dug, and after migrants came its 3 civilians held all three labors and still did nothing. A miner or woodcutter who goes a game day without fetching a tool, while a free one lies on the floor within reach, is handed the nearest one. Two of Laudedmetal's miners stood idle 20 days beside open dig jobs and two free picks; handed one, a miner dug within seconds.

- Nobles: a bookkeeper, manager or broker laid up wounded for 3 game days hands the post to someone fit (they can be appointed again once healed). Polishring's bookkeeper lay in a hospital bed while the stock records went unkept. `dfai-toollabor` no longer makes nobles miners, woodcutters or hunters.
- Execution pit never shuts dwarves in: before the pen is capped, the loose items in it are forbidden, so no hauler goes down for them. Every capping step waits while one of ours is anywhere below. If one is found shut in later, the miners' stair and the shaft stair are opened again. At Polishring haulers went down for the stone dug out of the pen and were capped in: 11 trapped, 4 died of thirst, 4 from falls down the drop.
- Army: weapon slots in uniforms are left blank for the game to fill. df-ai no longer hand-picks a weapon for each soldier; it only drops one that is gone or in someone else's hands. Picking and swapping kept some 260 gear-hauling jobs queued.
- Ghosts: with dead waiting for memorials and no plain stone the masons can reach, the ghost watch frees the commonest reserved stone that isn't an ore, flux or fuel (gypsum at Polishring: 128 boulders) for as long as more than 20 remain. It is reserved again once the dead are seen to. Polishring had built every plain boulder into its walls; 64 dead had no memorial and 23 walked.
- Tools: a pick or axe stored in a bin is taken out and left on the floor where the bin is. Miners never fetched them: 12 miners stood idle by 17 dig jobs with 16 of 18 picks in bins, so no stone was dug.
- Deep fort (`dfai-deepfort`): from 60 citizens, a second set of halls 3 levels of solid rock above the first cavern. A corridor runs off the main stair (or off a new stair sunk through solid rock if none reaches), with a dining hall, two dormitories, a hospital and a food and drink storeroom (built by `dfai-build`, which now takes `new <kind> <n> <x> <y> <z>`). A well beside it drops a short shaft into the cavern air over the lake, for water that never runs dry close to the wounded. The level is found one level per tick.
- Well shaft: a well standing in a cavern, or far below the main fort, no longer counts as the main fort's water. A well can be asked for at a given spot (`request_at`).
- Messengers work on DF 53.17: the missions plugin only knew the 53.16 build, so no trade mission had gone out since the update. The three game functions it calls were found again in 53.17 by their code.
- Priorities: housing counts as met at 90% of a bed per dwarf. A growing fort is always a few beds short, and everything after housing on the list (bunkers, walls, the mist generator, messengers) waited on it for good (163 beds for 178 dwarves).
- Well shafts go down to 90 levels (was 45) and are placed near a hospital. A well works over water any distance below, and a forts' only lasting water is often a cavern lake: this fort's is 49 levels under the floor, where a pump stack would need some 550 power. Hospitals are found the DF 53 way: a zone assigned to a Hospital location.
- Labors: the game's own labor system by default (`manage_labors: "game"`). DFHack's autolabor is switched off, and every citizen's labors are reset to what the work details say, because autolabor doesn't give them back (half of Boatsbrands couldn't haul stone). `dfai-toollabor` still hands out mining, woodcutting and hunting to civilians with tools, now keeping the game's Miners, Woodcutters and Hunters work details in step. `"autolabor"` remains an option.
- Water that lasts: a well over df-ai's cistern no longer counts as the fort's water, so from 20 citizens `dfai-wellshaft` sinks a well to a lake or cavern even while the cistern is full. Patients in bed only get water carried in buckets, and Boatsbrands' patients went without 2,066 times ("Give water: No water source") as the cistern ran dry.
- Civilian alert can't dehydrate the fort (Boatsbrands: 183 dwarves died of thirst with ~7,800 drinks in stock, 929 drinks cancelled for "forbidden area", after alerts of 22 and 20 days for an adder, a giant snail and a butterfly):
  - The Safety burrow is grown from the dining hall, not from whichever dwarf happened to be indoors (that could be a walled-off building with nothing to drink).
  - The dining hall, the food and drink stockpiles and the wells are always added to it.
  - When 3 or more citizens (and 5% of the fort) are thirsty or starving, the alert is lifted for a drink break. Sieges and great beasts end the break at once.
- New forts embark reliably (overhaul):
  - The embark goes where it can land. Each region tile's 256 sub-tiles are checked in data, and any placement that is all mountain or water is ruled out. The site finder's own match comes first, then up to 4 spread-out placements. The old code always used the middle, which failed with "Cannot embark entirely on water or mountains" at the same sites on every run for four days.
  - Warnings are read from the game's flags (aquifer, salt, evil, undead), not from screen text. Savage land is still taken.
  - Every site that fails, before or after landing, is remembered per world and never tried again. The old list never matched: it compared (x, y, reason) with (x, y).
  - When a world has no usable site left, a new world is generated (once per run; `auto_new_world: false` in supervisor.json turns it off), so the stream isn't left on the embark map.
  - df-ai's layout generator places the rooms its blueprint still needs a minimum of first. If no full-size layout fits the map, it tries again with every minimum halved (a 1 stays 1) instead of switching df-ai off. On 2x2 embarks it had filled the space with 41 bedrooms, then failed 25 tries for want of a well, stockpiles and noble rooms.
  - `dfai-screen rclick <x> <y>` right-clicks a screen tile.
- Plugin swap waits for the quicksave to finish. DF 53 writes a save into `current` and moves it to its folder at the end; the swap took the half-written copy for a finished save and killed the game, losing the new fort (or reloading an older save).
- Pastures: grazers already in a pen are moved off an overgrazed or overcrowded one to the pen with the most grass to spare, any pasture zone the fort has, not only df-ai's own (Boatsbrands packed 18 into a 5x5 while three pens stood empty, and 45 animals starved). Need is grass tiles, not 11x11 shares, so small pens are no longer overfilled. With no room anywhere, up to 3 a pass go to the butcher: never a pet, a trained or thinking animal, or one of the last 3 of its kind.
- Army: a squad that needs to eat or drink lets go of a flier that isn't a great beast or invader, and the fed squads keep it (one giant sparrow out of reach held 6 squads, and 26 soldiers went hungry and thirsty).
- Overseer's Desk: the trend charts and the vital-sign cards open a big view on click (1 h to 7 days, hover to read any sample, and a table of now / change / lowest / highest / average with when). "Now" is the game host's clock (from each reply's Date header), so a viewer whose clock is off no longer sees every sample as hours old and an empty 6-hour view.
- Mist generator on the surface (`dfai-mist-surface`, user's Showerwheels design made generic): when the underground generator finds no site, a walled 19x11 house is built on flat ground near the gate (inside the curtain wall if it fits), with four statues under holes in its roof and the pump ring and four windmills on the roof. Solid rock is required under the whole footprint and none of it may be on a planned room. Primed by bucket, then runs on its own.
- Well shaft: stairs that can't be dug are repaired. A constructed floor on the stair is taken down, and an already-open tile gets the stair built. df-ai no longer floors, walls or stairs over the shaft and its stair (new Lua function `set_keep_open`); a df-ai corridor had floored over the stair head, and the shaft never got dug.
- Army: the full militia (100+ citizens) keeps a civilian crew of about 8% (at least 8) for the jobs that need tools, because squad members won't pick up a pick, axe or crossbow for work (Boatsbrands drafted 170 of 183 and ran out of wood). Civilians who already hold a tool labor count toward the crew, so dismissals don't spiral down.
- Bunkers: a roof bolt thrower no dwarf can reach gets its stair re-placed; if it's still unreachable after about 100 checks, the bunker is finished with its inside engine and the roof one taken down (one had waited 696 days with all its parts).
# v1.1.0 (2026-11-12)

Built for Dwarf Fortress 53.17 and DFHack 53.17-r1 (Steam).

- Water: df-ai never digs a room or corridor that would open into an aqueduct (a tile beside one on the same level, diagonals included, or right above/below one for a room with stairs). An aqueduct always holds river water under pressure, since its river end has no gate: at Roughnessbell a corridor planned beside the aqueduct's stair shaft was dug into it, and 13 levels flooded to just under the river (19 dwarves drowned, the stills and food went under, and the rest died of thirst). Such a room is dropped for good and logged as [WATER]; a room partly dug stops before its last wall.
- Army: from 100 citizens the whole fort is under arms. Everyone the draft pool allows joins a squad, still rotated through training (about a quarter trains in a month) and armed and armored; below 100 the army stays the best ~30% of fighters. A full militia stays drafted down to 90 citizens, so deaths around 100 don't dismiss and redraft half the fort. With the full militia, a lone dangerous creature by a dwarf calls out only squads totalling ~30% of the fort, so farming and brewing go on; sieges, megabeasts and forgotten beasts still call every squad.
- swap-plugin.sh waits until DF has actually written the quicksave (a new world.sav, up to 6 minutes) before closing the game. The fixed 45 s wait could close it mid-save, and the reload then lost the minutes since the last autosave.
- Great beasts (forgotten beasts, titans, megabeasts, unique demons): the crossbow squads get the kill order; melee squads stay home until the beast is badly wounded (40% of its blood or 3 body parts lost, knocked out or webbed), or go in only when no armed squad with ammunition is at home. Melee kill orders already on it are withdrawn while they wait. Two Cloisterbolt beasts killed ~24 dwarves, one 13 soldiers in 5 game days, as every squad walked into it. `ai threats` shows the plan for every great beast on the map (hidden ones too). Research and the design for the lockable beast-trap chamber: docs/beast-trap.md (chamber not built yet).
- Tantrum guard (`dfai-tantrum-guard`, on at map load): a soldier throwing a tantrum, enraged, berserk, raving or otherwise insane is taken out of his squad at once (no kill orders, no weapon), and df-ai doesn't draft anyone in such a state. A soldier "Champion" killed 6 Cloisterbolt citizens in one day.
- Ghost watch: a memorial slab for EVERY dead citizen without one, buried or not (user: slabs for everyone before burial, to be safe), up to 10 new orders a day; slab jobs are marked do-now and moved to the front of their workshop's queue, and autolabor's engraver minimum goes up (to 6) while slab jobs wait, back down after.
- Burials: two tomb zones on one coffin are cut back to one (four coffins at Cloisterbolt stood empty that way while their dead lay on the corpse pile); a catacomb wing's coffins are re-placed every few passes (a wing sat at 7 of 18 coffins with 102 coffins in stock) and the wing is zoned by DFHack's burial (no second zone on coffins already zoned).
- Mist generator: the drive axle no longer crosses the pump ring. Power comes in on the ring's side facing the shaft (an extra gear on the west side), machine cells must hold the right building (an axle over a pump tile used to pass as the pump), and an existing plan whose axle runs through the ring is re-routed and the ring rebuilt. The status says what's really wrong: Cloisterbolt's read "waiting for wind" while its two windmills made 80 power - the pumps were simply not connected. `dfai-mist repair-check` is a dry run of the repair.
- Broadsheet portraits work on DF 53.17 (the portrait plugin knows DF's portrait builder in 53.17). The builder widget retries the plugin every 5 minutes instead of giving up for the session, and swap-plugin.sh installs the two helper plugins with df-ai.
- Now built for Dwarf Fortress 53.17 / DFHack 53.17-r1 (README, player kit, CI default). The release kit takes the versions from the DFHack tree's tag.
- Installer and uninstaller refuse unknown parameters (a misspelt -DfDir used to be ignored, so they went for the game Steam reports instead).
- Overseer's Desk: a Live game page (first in the sidebar) shows the game window, relayed by the desk from the game feed to its allowed clients; it only streams while the page is open. The sidebar's broadsheet link uses the LAN copy when the desk is opened from another machine.
- Supervisor keeps the stream's helper pages alive: every 3 minutes it restarts the broadsheet, the game feed, the desk or the LAN copy if one isn't listening (they were all down for an hour after the helpers were stopped to restart the manager).
- Supervisor: before each launch it checks the game folder's DFHack against the one df-ai was built for (swap-plugin.sh records both), and pings the owner once when Steam has updated DFHack: df-ai must be rebuilt. A launch that fails because DFHack doesn't support the game's version says so instead of "needs a human". (DF 53.17 / DFHack 53.17-r1, 2026-11-09.)
- Dangerous creatures in the fort: any creature that can hurt dwarves (agitated, a DF danger, a large or ambush predator, a webber, or one seen attacking a citizen) that the fort can reach and that is in the fort's own dug space or within 15 tiles of a dwarf now gets EVERY squad at home, the squads go on Ready, and the civilians go to the Safety burrow until it is dead or gone. A single giant cave spider in the deep workings killed 17 Cloisterbolt dwarves in one week (168-08) while df-ai sent one squad, once a game day. The army now checks every 200 ticks instead of once a day. `ai threats` lists what it would do about each dangerous creature in view.
- Hostile fliers over the fort: every crossbow squad keeps its kill order (the one-squad-per-target cleanup used to strip it again) and the civilians are called indoors until the flier is dead or gone (22 dwarves lost to giant wrens, sparrows, butterflies, eagles and ospreys in three years).
- Yard watch, underground: a dangerous creature loose below puts every job within 30 tiles of it on hold, and while one is out in a cavern every job in or beside the caverns is held, so miners and haulers come out until it is dealt with. Cavern ore mining stops and takes back its unclaimed dig jobs meanwhile. `dfai-yardwatch test x y z` is a dry run.
- Watchdog: thirst deaths now say why (insane dwarves stop drinking; dwarves shut in a sealed-off spot; others), instead of always blaming the hospital, and thirsty dwarves cut off from the fort are reported while they are still alive. At Cloisterbolt two of the three were insane and one was shut in a sealed 5x5 pocket; every hospital bed could walk to four wells with water.
- Work orders starved of workers: when a workshop labor's unworked jobs pass 4 per worker (Cloisterbolt: 39 clothier jobs, one clothesmaker), the fort health check raises that labor's autolabor minimum by 2 a day, up to a tenth of the fort, and puts the old minimum back once the queue clears.
- Mist generator: a dig tile that stays hidden (the top of the stair column) is uncovered when a seen, open tile is beside it, so the dig job gets made; the build sat 22 days on its last tile.
- Built against DFHack 53.17-r1 (Steam moved Dwarf Fortress to 53.17 on 2026-11-09).

- Surface farm plots only inside the curtain wall (user rule): inside the wall's box once it is planned, and before that within 9 tiles of the fort entrance (inside the smallest ring the wall ever takes). A plot outside waits without holding up the rest of the dig list; underground farms are unaffected.
- Watch post RETIRED: free-standing constructed roofs collapse. The second Cloisterbolt post, on solid ground inside the gate, caved in about once a game month as it was rebuilt (19 dead under it). dfai-watchpost now does nothing and gives no guard post; it is off the map-load list. Bolt throwers stay on walls and bunker roofs.
- Fliers: every crossbow squad at home is sent after an agitated or hostile flier, not just one (user: bolt throwers + archers are the answer to flying things).
- Gate turret: if the stair stops short of the wall top (the wall grew a level after the turret was planned), it goes back and finishes the stair; the engine had waited on a tile nobody could reach.
- Overseer's Desk: `desk_lan_clients` in supervisor.json opens it to exactly those LAN addresses (every other address gets 403; posts must come from the desk's own page). Pair with a firewall rule for the same addresses.
- Watchdog: conditional work orders that are waiting on their own condition ("make beds when fewer than 10") no longer count as stuck.
- Curtain wall: `drop_unreachable` (dfai-surface) deconstructed buildings while looping over the building list, so every dfai-walls pass crashed after its first removal and no new segment was placed (Cloisterbolt's wall sat at 133 of 173 for 187 days). It now collects first, and only touches the caller's own tiles: unfiltered, one pass took 154 unbuilt constructions in the wall's box, df-ai's own included.
- Curtain wall segments on a stockpile now take that tile out of the stockpile (extents and the tile's occupancy, which reads Passable afterwards) instead of waiting forever.
- Watch post moved off the stair head: it now stands just inside the curtain-wall gate, on ground with solid rock right under it and no df-ai room planned there, clear of the trade depot (trees on the spot are felled first). A post found over dug ground is retired (no guards, nothing more built; its roof is left standing). Cloisterbolt's post stood over the entrance stair shaft: the ground under it caved in six times and dropped stone, logs and cages down the shaft (13 dwarves and pets dead).
- Indoor pasture: no more cave-ins. Pasture and tunnel tiles need solid ground over them and their edge (Machinegems dug under a hillside; 12 cave-ins, 9 dwarves crushed at the foot of the main stair), the dig waits until food is secure, and a slow dig is only given up when no miner can reach it (it was dropped every 3 days, leaving eight half-dug pastures).
- Watch post waits for the curtain wall instead of trying to put its stair in the fort's stair shaft.
- New fort: the site finder is clicked again only when the game says it's closed (a second click shut a slow-opening finder: "Begin is not on screen").
- Burials: free tombs that refused citizens (quickfort's default; every free tomb at Channelevened) are opened to them, new catacomb wings' tombs take citizens, and `dfai-catacomb` orders a new wing whenever the dead who can be carried in outnumber the free tombs. Memorial slab orders are one per ghost (142 had piled up).
- Fixed a crash on load: a pasture's list of animals kept ids of animals that were gone, and df-ai crashed looking one up (`Plan::getpasture`).
- Watch post (`dfai-watchpost`): a roof over the fort entrance with four bolt throwers on top (N, E, S, W), built a ring at a time from what already holds it, with a built stair up. Guard duty stations squads there (and on the gate turrets) instead of at the bunkers outside the wall; guard duty is on again.
- Gate turrets handle walls more than one level high (a stair column up to the real top) and place the 1x1 engine with an explicit size (the default 3x3 check refused every wall top).
- Food and drink reserves: surplus brewing and cooking stop once the fort holds about two years of drink (40 a dwarf) or meals (25 a dwarf); real shortages still order. Channelevened had 63,000 drinks and 17,000 meals for 64 dwarves.
- Squads hold inside the curtain wall during sieges: invaders out past it get no kill orders (the bolt throwers deal with them). At Channelevened 111 of 149 goblin kills were outside the wall.
- The army is the fort's best fighters, about 30% of it (at least 10), ranked by combat skill, instead of everyone; the least skilled go back to their trades a few at a time when it's quiet.
- `dfai-stranded`: a dwarf stuck on top of the curtain wall (builders get pushed up there; 15 died of thirst) gets the wall section under them taken down and walks home.
- Guard duty at the bunkers is off by default for now (`dfai-guard on` to resume).
- Gate turrets (`dfai-gateturret`): a bolt thrower on the curtain wall beside each gate, facing out, with a built stair up to it; parts from the siege workshop, built by the dwarves.
- Guard rotation: squads stand guard at the bolt-thrower bunkers and gate turrets in months they don't train (four soldiers in uniform per post, the rest of the squad works; "G" in the training-rotation log). The posts come from `dfai-guard` through the new plugin Lua function `set_guard_posts`; the duty moves on each year so every squad takes turns. Dangers still call battle stations.
- The Herald runs fewer masterwork stories: at most one a game month, and only a dwarf's first, the first of an item, or one a season after the last (27 masterworks over two months became 3 stories).
- `dfai-turretwatch`: counts bolts fired by bolt throwers and, when one kills something, posts it to the supervisor's Discord relay with an `{owner}` mention.
- Bolt-thrower bunkers get a second bolt thrower on the roof (open sky, for fliers) and a built stair up through the roof, so the roof's middle can be built from above and the turret has an operator. Parts for both are ordered at the start. Fixed: the engine was placed one tile off (quickfort centres a siege engine on its cell) and pushed into the front wall, so no bunker ever got its engine; the engine check now looks anywhere in the bunker. `dfai-bunker expedite` (testing only) finishes the placed sites with build-now.
- Cistern flood fixed: the two floodgates never stand open together with water behind the inlet (df-ai closes the inlet and calls off a queued pull that would open the second gate; `dfai-floodguard` backs it up). The gate test's "open both to get in" fallback only runs before the cistern ever had water.
- Cistern river checks searched nothing (`spiral_search` takes max then min; "0, 3" was backwards), so every breached tap read as dead and the river always as dry. Fixed; a tap retired by mistake that still opens on the river comes back into use and the spare tap is dropped; the aqueduct chain is kept linked; the stall detector leaves aqueduct tunnels to the cistern code.
- Stock goals follow what the plan's furniture waits for (up to 20 at a time), statues can be ordered at all, and the code's goals are floors that a fort's saved table can raise but not lower (saves had frozen every goal at its founding value).
- The cistern reads the river as running if any unfrozen, fed water is by the breach (one dry bank tile kept the inlet shut beside a full river); walled-off dead taps stay out of the plan.
- The supervisor doesn't count a planned restart (`swap-plugin.sh`) as a crash or ping anyone about it.
- `dfai-build` never sites a room on ground df-ai has planned, dug or not (new Lua function `planned_room_at` in the df-ai plugin), and searches one area per check instead of freezing the game.
- Tools before weapons: axes and picks scale with the fort (3 and 4 per 100 dwarves on top of 2 spare), weapon forging waits while fewer than 2 are spare, and gear marked for melting no longer counts as stock.
- Stalled digs are set aside: a room (and its way in) with no tile a miner can reach for two weeks has its designations cleared and is retried when it becomes reachable (`[STALL]` in the log).
- Irrigation runs more ponds at once in a big fort; more mechanics (3-10) for traps, wells and levers; furniture tasks keep their waiting reason across saves.
- `supervisor/swap-plugin.sh` installs a new build with a save and restart instead of a hot reload.
- Mining, woodcutting and hunting are given to civilians only, as many as the fort has tools for (`dfai-toollabor`; autolabor gave them to militia soldiers, who won't take up tools). Axes and picks are never melted down and are unmarked if they were. A 183-dwarf fort had gone a year without wood.
- `dfai-build` keeps an order when it finds no site and tries again later (it dropped them silently), looks beside rooms of the same kind first, and searches about 4x faster.
- A cistern tap whose water runs out (a pond) is replaced by a tap to fed water, whatever the length; the dead tap is walled off where it joins the aqueduct, and the new one isn't breached until that wall stands.
- The cistern builds its never-built wells itself once there is water under them (a stockpile on a well's tile gives it up), and empties its reserve into the cistern when the tap's water is gone. `ai cistern-wells` tries them now and says why not.
- Wells are built once there is water under them, and a well that was never built (its cistern was dry) is built when the water comes.
- A cistern tap's stair is shut with a hatch, locked once nobody is inside, before the breach (it had made the reserve a public walkway).
- The cistern reroutes a stalled embark aqueduct: when the planned tunnel still has a long way to go, it plans a tap from the dug part to the nearest real water and, if much shorter, drops the undug rest (a 300-tile route to a lake on the map edge became a 5-tile tap to the river beside the fort). `ai cistern` shows the cistern plan; `ai cistern-reroute [now]` dry-runs or does the reroute.
- Indoor pastures (`dfai-build new pasture`) find soil next to the fort's corridors on any nearby level, may sit at the end of a tunnel up to 30 tiles, and can be dug one level under the surface.
- `dfai-build` no longer waits forever on a hole in a new room's floor (such as a well shaft); it is left open.
- Food first: a fort that isn't fed (no farm plot, or under 2 drinks or 2 food per citizen) digs its food rooms ahead of the queue - butcher (which also lets autolabor make hunters), fishery (fishers), farmer's workshop, mechanic's (for the well), kitchen, farm plots - one at a time, and they and their corridors get dig priority 2. A starving fort had its butcher, kitchen and mechanic's workshop never dug, all behind a noble's office.
- Smoothing waits until the fort is fed: smoothing jobs beat digging and farming in the dwarves' choice, and 74 of them had 7 of 12 dwarves polishing rooms in a starving fort's first year.
- With no well, df-ai zones the nearest reachable natural water as a bucket water source, so irrigation ponds can fill (it only ever zoned its well).
- Well shafts dig their stair first, then channel bottom-up one level at a time (a miner fell 32 levels), and only start when the fort has no water to drink.
- New fort: "retire, new fort here" uses the world the game has loaded (it looked for the previous world after a hand-made one).
- Militia: once grown, every eligible citizen joins a squad and the training rotation; raids only when asked; messengers reach hostile civilizations only at 200 citizens.
- Unarmed squads don't fight: during a siege or great danger a squad where fewer than half of its members on the map have a weapon (in hand, or assigned and fetchable) goes off duty and shelters in the Safety burrow with the civilians, gets no kill or muster orders (df-ai's or `dfai-charge`'s), and rejoins once armed. 55 of 95 dead in one goblin siege had no weapon.
- Weapons: `dfai-armory` forges spears and war hammers (split evenly; the best metal each kind has bars for, fewer when bars run short), up to 25 a day, for every soldier on the map with no usable weapon plus spares for the next recruits; it counts weapons in stockpile bins (it missed 38 binned maces), marks invaders' dropped metal weapons for melting when bars run out, and `dfai-armory plan [N]` dry-runs it. df-ai hands out binned weapons too, skips weapons too big for the soldier, drops uniform weapons that are gone or in someone else's hands, and buys melee weapons from caravans first while soldiers lack them.
- Cloth: goods waiting at the trade depot, merchants' goods and the contents of chests and cabinets no longer count as stock (122 of 150 'cloth' were a caravan's), rope and bags are ordered only in a cloth the fort has (leather bags without cloth), df-ai weaves cloth from its thread (collecting webs or processing fibre plants when there is none), and one-time rope/bag/clothing orders in a cloth the fort has none of are dropped daily instead of failing thousands of times.
- Loose items on planned building and construction sites are cleared once a game day: forbidden leftovers (most of the blockers) are unforbidden for hauling, rubble and refuse go to the dump, invaders' metal gear to melt ("Item blocking site" had failed 6000+ times).
- Food: drink and meal targets are 3 and 2 a head, counted on the citizens plus the last three months' growth (migrant waves come in runs), and while meals or drinks are short more dwarves fish, farm, cook and brew.
- The cistern looks for water after embark, not just a river at embark: it tunnels from the reserve's inlet to any real water at or above it, through solid rock, and breaches the last wall from open ground. With no water it can reach it says so and stops working the levers over an empty reserve. (`ai cistern-tap X Y Z` dry-runs the planner.)
- Forts whose water lies below them sink a well shaft to it: a channel through solid rock beside a digging stair, the stair walled off once the shaft is open, then a well on top (`dfai-wellshaft`).
- The execution pit checks that its pen is cut off from the fort, and walls up any way out before executions resume.
- Soldiers no longer get kill orders on creatures no dwarf can reach; marksdwarves only get fliers that are over the fort's own ground.
- Curtain walls and bunkers are only planned on ground the fort can walk to; unreachable wall orders are taken down so their stone is freed. Bunkers take up traps standing on their wall line.
- Squads no longer stand guard over caged animals: caged and chained creatures are never kill targets, and prisoners waiting to be pitted no longer get a "just in case" kill order (it parked squads at the pit for days).
- Yard watch (`dfai-yardwatch`): while a dangerous creature is loose over the fort, outdoor jobs within 25 tiles of it are put on hold and their workers called off; they resume once the yard has been clear a while.
- Irrigation ponds only ask for water when a bucket can actually be filled (a water zone with water in it, or a well that reaches water), at most 3 at a time, and never ahead of other jobs: with no water they cycled "Fill pond" tens of thousands of times and tied up the buckets the wounded need.
- Well shaft wells use any plain stone (not only blocks, which run out to walls) and take down an empty restraint for its rope when there is no other.
- The fort keeps at least 10 of the everyday items in stock (blocks, rope, buckets, mechanisms, bags, barrels, bins, splints, crutches, soap) so jobs don't wait on them.
- The watchdog repeats a problem at most every 12 real hours instead of every few game days.

# 53.16-r3 (unofficial port)

Ported to Dwarf Fortress 53.16 and DFHack 53.16-r3. The v50+ game replaced the keyboard menus df-ai used to drive, so every action now changes game data directly through DFHack.

- Stockpiles are created directly; their settings come from DFHack's `stockpiles` presets plus df-ai's per-room restrictions.
- Rooms are now zones: bedrooms, offices, dining halls, barracks, archery ranges, tombs and dungeons are created as v50 zones and owned through the zone.
- Pastures, ponds, pits, garbage dumps and plant-gathering areas are zones.
- Taverns, temples, libraries, guildhalls and hospitals are created as locations attached to meeting-area zones.
- Work orders are created and merged directly in the manager order list.
- Squads are created with DFHack's military API; uniforms, kill orders and training routines are set directly.
- Nobles and occupations (tavern keeper, performer, scholar, scribe) are appointed directly.
- Goods the AI is willing to sell are marked for the trade depot when a caravan arrives.
- Saves are read from and written to `save/<world>/df-ai-plan.dat`.
- `labormanager` is not available for v50+; `autolabor` is used instead.
- Removed: lockstep mode, CMV movie recording, abandoning forts, dfplex and weblegends integration.
- Caravan trades are completed by transferring the chosen goods directly (experimental, `direct_trade`).
- Criminals are convicted through the Justice menu with its own keys, after checking the culprit (experimental, `manage_justice`).
- Citizenship petitions are accepted via DFHack's `makeown`; temple and guildhall petitions are accepted when a matching room is planned.
- Automatic world generation and embarking is back as an experimental option (`random_embark`, off by default).
- Not yet automated (logged once): residency petitions, recognizing temple priesthoods.
- No longer depends on Boost.

# Future

- Added announcements to the lockstep movie recording log.
- Added plants to the stocks report.
- Adjusted thresholds for metal bar usage to avoid getting stuck on foreign metals.
- Animals are moved between pastures as grass runs out.
- Caught wild animals are now trained and butchered.
- Fixed the camera following pets and non-active military.
- Fixed the military equipment confiscation logic failing when a captain of the guard exists.
- Fixed military uniforms assigning non-metal helmets.
- If the broker, bookkeeper, or manager somehow ends up in the military, they are dismissed.
- Important hauling jobs are now prioritized.
- Military drafting now waits until all migrants leave their "migrant" state.
- Priesthoods are now recognized once the temple reaches the required value.
- The AI can now use custom embark profiles.
- The AI tries to make sure there are bones available.
- Wooden crossbows no longer have a requirement of enough pickaxes and hatchets like melee weapons do.
- Written-on quires are no longer counted as quires for stockkeeping.

## Floor Plan

- Added doors between corridors that are far apart in the plan but physically nearby.
- Blocks are used instead of boulders when possible.
- Blueprints can now change the size of the military (default 25% to 75% of the population of the fortress).
- Blueprints can now modify the stock item goals.
- Cage traps are now delayed if another use for mechanisms is active, such as freeing caged units, building levers, or setting up the cistern.
- Cage traps are scattered around the exterior of the fortress for extra defense.
- Fixed constructed floors being generated in pastures.
- Improved the layout of bedrooms.
- Moved the cage release area to the interior of the fortress.
- Simplified the mining outpost's layout.
- Some mining tunnels are pre-planned at fortress generation to avoid freezing the game later.
- The number of rooms that can be built at once increases as more picks are available.
- The well and cistern have been re-added to the floor plan.

# 0.47.05-r1

- Disabling the camera now remembers what unit or item you were following.
- Fixed a crash related to lockstep mode on Windows.
- If the manager does not have an office, chairs will be queued directly at the workshop.
- Manager orders are no longer queued for tiny changes in amount.
- Outdoor gathering zones are now hidden from view.
- Sheriff will not be assigned until there is a jail.
- The AI buys animals from traders.
- The AI can free caged citizens and pets using a lever.
- The AI prioritizes important jobs, like preparing food or drinks when stocks are low.

## Military

- Added the ability to craft wooden ammo.
- Squad orders to attack enemies who have left the map are now cancelled.
- The AI no longer attacks non-hostile undead.
- The AI will now make weapons if there are not enough picks but also no metal to make picks with.

## Floor Plan

- Added an area at the start of the fortress with some necessities to reduce startup time.
- Added cage traps to the fortress entrance.
- Fixed a case where irrigating a farm plot would never stop.
- Fixed miners waiting for trees to be cut down in pastures.
- Fixed nest boxes not being built. Fertile eggs in nest boxes are automatically forbidden.
- Improved pathfinding for mining and cavern outposts. The AI now builds a small structure to start these projects.
- Optimized stockpile configuration to take fewer button presses.
- Removed dining halls from the blueprint. Dwarves now eat at the tavern.
- Reorganized construction priorities in the generic01 plan.
- Rooms are now ordered by distance from the fortress entrance.
- Rooms can now count as multiple other rooms, such as the new dormitory room.
- Rooms with a required value are now monitored and decorated.
- Staircases are now simplified to only go in one direction if there is nothing on the other side.

# 0.47.04-r2

- Added `allow_pause` config setting (defaults to true, set to false for old behavior).
- df-ai will now act as a client of dfplex if dfplex is enabled.
- Fixed a long-standing bug that could cause the game to completely freeze if lockstep was disabled under certain conditions.
- The weblegends pages df-ai adds are now rendered in the faux Wikipedia style of the rest of weblegends.

# 0.47.04-beta1

## Exclusive Mode

- Error messages are now more likely to contain the correct line number.
- Fixed an error that would occur when abandoning before embark.
- If an expected screen is not present, the AI will pause until it is, to avoid crashing. User input may be required in the case of such bugs.

## Military

- Fixed a stall while attempting to draft dwarves into the military when the entire government is dead.

## Floor Plan

- Required room value is now tracked.
- Petitions for guildhalls and temples can now be accepted.
- Stockpiles and activity zones are now built using the UI.
- Improvements to pastures:
  - The AI will no longer attempt to floor over saplings.
  - Pastures can now be constructed before shrubs are removed.
  - Added some safeguards against animals being butchered if a pasture is not quite ready.
- Improved readability in the weblegends blueprint.

## Blueprint

- Fixed some corridors in the generic01 plan missing a staircase.
- Reduced the number of staircases generated by generic01.
- Unused corridors are now removed after the blueprint is generated.
- Added the ability for room instances to blacklist certain templates.
- Removed legacy blueprint and legacy layout generation code.

# 0.47.03-beta1

- Planning the fortress now happens on a custom viewscreen.
- Petitions are handled more intelligently.
- Cleaned up weblegends output.
- Fixed some crashes and hangs.

# 0.44.12-r3

# 0.44.12-r2

- The web UI has a new coat of paint. (GitHub issue #53, thanks @mattregul)

## Military

- The AI no longer requires that there are more picks and axes than soldiers. (GitHub issue #55, thanks @mattregul)
  - Instead, if a mining or woodcutting job is waiting and no civilian has access to the tool needed, it will be taken from a military dwarf.
  - Weapons will not be confiscated from military dwarves who are currently in combat.
  - When a weapon is confiscated, the dwarf will be assigned a new melee weapon type, favoring weapon types that are in stock and craftable within the fortress.

## Blueprint

- The code to ensure rooms had walls is no longer completely broken. (GitHub issue #56, thanks @mattregul)
- Fixed room entrances sometimes being embedded in rock at the back of the room. (GitHub issue #57, GitHub issue #59, thanks @mattregul)

# 0.44.12-r1 update 1

- This version fixes several crashes and hangs present in the initial df-ai 0.44.12-r1 release.

# 0.44.12-r1

- Exclusive callbacks now use a coroutine-based implementation. This should not have any visible change in behavior, but as always, if there are problems, report them on the [issues page](https://github.com/BenLubar/df-ai/issues).

# 0.44.12-alpha1

## Floor plan generator

- Added an entirely new plan: `generic01`.
  - Rooms no longer have fixed locations. However, a few rooms have specific constraints to limit how crazy the fortress layout can be:
    - Corridor segments that have bedrooms may *only* have bedrooms.
    - Each corridor segment has at least one exit that can only be another corridor.
    - Staircases are only connected to corridors.
    - Regular-sized (3x3) workshops are placed in groups of 3 with a small stockpile nearby, similar to the `legacy` plan.
    - Underground farm plots are placed in clusters and use the same irrigation style as the `legacy` plan. However, the `generic01` underground farm plots connect to the rest of the fortress on the *upper* level so floods will not affect other areas.
  - There are no cage traps at the fortress entrance. This may or may not be modified in the future.
  - The central staircase is 3x3 instead of 1x3. There may also be more than one major staircase in the fortress.
  - Kennels and siege workshops have been added to the plan, but the AI does not currently use them.
  - There can now be multiple taverns, libraries, and temples in the fortress. Only one of each will be built before most of the fortress has been completed.
  - Additional rooms and room variants will be added in the future. [Suggestions and bug reports](https://github.com/BenLubar/df-ai/issues/new) of all kinds are encouraged.
- The [plan editor](https://benlubar.github.io/df-ai/plan-editor/) is partially functional and may be helpful when modifying or viewing rooms or plans.
- Editors such as [Visual Studio Code](https://code.visualstudio.com/) that support JSON Schema now have auto-complete and partial validation for df-ai plan and room JSON files, which makes manually editing them much easier.
- Disabled `legacy` plan by default. It can be re-enabled by renaming the file from `legacy.json.disabled` to `legacy.json`.
- Fixed an issue where only non-corridor rooms would block their own exits.
- Documented plan verbosity level 4, which logs messages about room exits being discarded.

# 0.44.11-beta1

- Added support for the messenger occupation to the web interface.
- Fixed incompatibilities caused by DFHack changes. (GitHub issue #46)

# 0.44.10-r2

- The military will no longer kill-steal from hunters. (GitHub issue #45)

# 0.44.10-r1

# 0.44.10-beta1

- Changed `windmill` from a furniture type to a room type.

# 0.44.10-alpha1

# 0.44.09-r1

# 0.44.09-alpha1

# 0.44.08-alpha1

- Fixed a crash when the AI checked to see if it could use an item that wasn't in the fortress.

# 0.44.07-alpha1

## Quality of life
*A few quality of life improvements have been made that make it easier to interact with the AI while it is running. Additionally, some repetitive error messages have been fixed, and the AI now waits longer before building large dining rooms.*

- Added the `ai abandon` command to allow a new fort to be started without disabling lockstep or closing Dwarf Fortress.
- The infirmary is now also an animal training zone, so the [dwarfvet](https://dfhack.readthedocs.io/en/stable/docs/Plugins.html#dwarfvet) plugin will work.
- If a mercenary would be added to an empty squad, a citizen will be moved from an existing squad first. Previously, drafting the mercenary would fail.
- Fixed an error message about not being able to recruit a captain of the guard. The captain of the guard would previously still be recruited through the squad management system.
- Increased the number of dwarves allowed in the temporary (tiny, in-hallway) dining room from 6 to 9, which will prevent larger dining rooms from being dug before the first migrant wave.
- Split the report into three pages in weblegends: tasks, population, and stocks.
- Workshops and furnaces now show information about what items they are missing in the tasks report.

### Population report
*The population report has been expanded to show additional information, like medical and criminal history.*

- Fixed diplomats like the outpost liaison being shown in the residents section of the population report.
- The report now shows residents' occupations, such as monster slayer, mercenary, or performer.
- Added information about crimes to the report.
- Added health information to the report. The information is currently displayed in a pretty messy format.
- Expanded squad kill orders in the report to show individual units instead of "kill keas" or "kill various".
- Split the job list in the population report into active jobs and jobs that are waiting for a worker.

### Stocks report
*The stocks report has been expanded with a new layout that is easier to read in a browser.*

- Improved formatting of the stocks section of the report. There are now meters and progress bars in browsers that support them, and the data is formatted in a table instead of a list.
- The total number of an item type in the fortress is now displayed next to the amount available and the goal amount in the report.
- Subtypes of items like ammo, clothing, and weapons are now tracked individually.
- Added a description of what is being done to items in the stocks report, or why nothing is being done.

## Production management
*There are some fixes for bugs that would prevent item production or produce too many of an item, as well as some new safeguards against running out of wood and metal.*

- The stocks module updates more frequently and assigns all manager orders for an update at once instead of waiting a few frames between each assignment.
- Manager orders that are not started will be cancelled and combined with new manager orders, to reduce the length of the list.
- Fixed items in hauled bins and barrels being considered "in use".
- Gloves and boots are now counted individually instead of in pairs.
- Fixed boots being made using the `MakeGloves` job, which would cause a large number of gauntlets to be stockpiled, and no boots ever.
- Anvils are only purchased from trade caravans if each individual anvil is needed, instead of purchasing all anvils if any are needed.
- Cutting trees will stop waiting after a while and cut additional trees if wood stocks continue to be low.
- There is no limit on meals and drinks as long as both meals and drinks are stockpiled to at least the "need" level and there are extra food storage containers available.
- The production of all non-bed wooden items made is suspended if more beds are needed. Previously, only barrels were suspended.

### Metal equipment
*Metal production is now much more efficient, and the AI will make better choices when selecting a metal to produce equipment from.*

- Fixed alloys that are not going to be used being produced. This most commonly manifested in a fortress full of [billon](https://en.wikipedia.org/wiki/Billon_(alloy)) and no copper or silver.
- [Goblinite](https://dwarffortresswiki.org/index.php/DF2014:Goblinite) is now collected and processed. (#20)
- Metal crossbows and bolts will now be made.
- Improved the priorities of various metal types when deciding what to use for weapon making.
  - Ammunition uses the most abundant metal, either based on the ingots currently available, or the non-alloy ingots that could be made.
  - Ranged weapons use the lightest metal available, excluding candy.
  - Edged weapons like swords and axes use the metal with the highest shear fracture score. See [the material science page on the wiki](http://dwarffortresswiki.org/index.php/DF2014:Material_science#Material_and_item_properties).
  - Blunt weapons like hammers and maces use the metal with the highest density.

# 0.44.05-r2 update 1

This release fixes manager order queueing on Linux and Mac OS X. Additionally, manager order queueing will handle failure to find the expected order more gracefully on all operating systems. There are no changes other than this bugfix.

# 0.44.05-r2

## DFHack compatibility
*df-ai makes a lot of assumptions about Dwarf Fortress's behavior, but some of those assumptions can be incorrect when other DFHack plugins or scripts are enabled. This update fixes many of the most common incompatibilities.*

- Unexpected DFHack viewscreens are now logged, just like unexpected Dwarf Fortress viewscreens.
- `fix/merchants` - Fixed a soft lock when a guild representative arrives at the trade depot. (#39)
- `warn-starving` - Fixed a soft lock when this script was run while a dwarf or a visitor was starving or dehydrated. (#37)
- `gui/extended-status` - Fixed a soft lock when updating stocks (if JSON events are enabled), or when convicting a dwarf of a crime. (#37)
- `gui/load-screen` - Fixed a soft lock when embarking. (#41)

## Exclusive mode
*Exclusive mode allows df-ai to show what it is doing by pressing at most one key per frame.*

- Game over state is detected and handled during exclusive mode contexts.
- Exclusive mode contexts can now be queued to run as soon as possible instead of only one exclusive context being allowed at a time.
- Fixed an edge case where exclusive mode could exit early.
- Embarking now detects and handles some DFHack viewscreens. See the *DFHack compatibility* section for details.
- Manager orders are now entered in exclusive mode.
  - The AI can enter some orders that aren't normally able to be entered through this interface. For example, engraving slabs is not usually possible through manager orders. However, cheating here is a lot easier than implementing a separate job management system just for slabs, and doesn't significantly change gameplay or make it less difficult.
  - The list of manager orders is filtered by entering the first word of the order, or in the case of some common words, a later word, before selecting it. Care has been taken to handle cases like slabbing where non-ASCII characters may be in the first word.
- See the *Military management* section for more changes related to exclusive mode.

## Lockstep improvements
*Lockstep mode has had some stability improvements and should crash or hang much less often. In addition, disabling lockstep mode is now possible without restarting the game.*

- Lockstep mode no longer takes over if the intro video is playing.
- Lockstep mode will stop recording a CMV when entered or exited.
  - It will immediately start a new recording if `record_movie` is enabled in `dfhack-config/df-ai.json`.
  - The first CMV recorded in a lockstep-enabled session includes the console output.
  - A CMV that is recording when lockstep mode exits is no longer corrupted.
- `unload df-ai` and `disable df-ai` no longer happen immediately if lockstep mode is enabled. Lockstep mode will shut down before the plugin is unloaded or disabled. `disable df-ai` while in lockstep mode will automatically try again after lockstep mode exits.
- There should no longer be a crash when exiting the game during lockstep mode, such as when `no_quit` is set to false.
- CMV files produced in lockstep mode do not contain a sound header, so they are about 12 kilobytes smaller per file. The limit per file remains at around 5 megabytes.

## Military management
*Military management has always been a weak point of df-ai. This update improves the handling of some situations where a fortress could die slowly if nothing was done to change the status quo.*

- Citizens will be dismissed from the military if there are fewer than 1 civilian for every 3 soldiers.
  - This mirrors the already-existing rule to draft new soldiers so that there is at least 1 soldier for every 3 civilians.
  - Soldiers with more total skill experience will be dismissed before soldiers with less experience overall, which also mirrors the logic used to draft new soldiers.
  - Squad leaders with subordinates and non-citizen residents are never dismissed from the military.
- Mercenaries recruited through the tavern are now drafted into the military as soon as possible.
- Soldier management now uses an exclusive context:
  - If a squad has space for a soldier, they are added to the squad's first available slot.
  - New squads will be created in this order: ranged, melee, melee.
  - If an appropriate uniform does not exist, one will be created. The AI uses metal armor and a shield for both melee and ranged squads.
- Squad kill orders now use an exclusive context and should no longer disappear when there is an incompatibility between df-ai's logic and Dwarf Fortress's logic.
- Squad kill orders now report a reason for being added or removed in the log.

## Blueprint/Plan
*A small change was made to the blueprint system to improve the speed of the initial setup of fortresses.*

- The `dig_immediate` mode now pauses all other build queues until digging is completed in addition to not waiting in the queue itself.
- The default legacy plan now builds five rooms before any of the living space such as bedrooms and dining rooms:
  1. Masons' workshop
  2. Carpenters' workshop
  3. Farm plot (food)
  4. Farm plot (cloth)
  5. Garbage dump

# 0.44.05-r1

*This update is mostly just to keep df-ai usable on a new version of Dwarf Fortress and DFHack. There are no significant new features.*

- Updated code to work with the data structure changes for DFHack 0.44.xx.
- Removed things that no longer make sense as of Dwarf Fortress 0.44.xx:
  - Trees suspected to have dwarves stuck in them are no longer cut down as dwarves no longer get stuck in trees.
  - Removed the news given by the outpost liaison from the log as the news is now just a message saying to view the civilization screen.
- Reorganized plan verbosity levels so that lower levels always give less specific information.
- Added comments to the `dfhack-config/df-ai.json` file describing what each option does and its possible values.

# 0.43.05-r3

## Blueprints
*The AI can now build a fort using a system based on the [TileGen](https://developer.valvesoftware.com/wiki/Swarm_TileGen) map generator in [Alien Swarm: Reactive Drop](https://store.steampowered.com/app/563560/).*

- If generating a fortress layout from a blueprint fails too many times in a row, the AI will use the old layout generation system. You can disable this in `dfhack-config/df-ai.json`.
- The blueprint plan included in this version attempts to replicate the layout from previous versions.
- Known issue: The legacy plan does not yet include a cistern.
- Some new rooms have been added in conjunction with new features:
  - There are now jails near the infirmary.
  - The underground farms are now irrigated without cheating.
- A [work-in progress visual editor](https://benlubar.github.io/df-ai/plan-editor/) is now available for editing plans and rooms.

## Weblegends integration
*Wondering what the AI is doing, but don't want to stop it to check? View the current status of the AI in a web browser!*

- Simply install [weblegends 0.43.05-r3](https://github.com/BenLubar/weblegends/releases/tag/0.43.05-r3) in addition to df-ai to enable this functionality.
- Available views include a summary of the AI's status, an extended version of the `ai report` command, a live floor plan of the fortress, and the version of the df-ai plugin.
- Additionally, new information has been added to `ai report`, such as a list of jobs, the available metals, any curses a citizen or visitor might have, and the reason a task has not yet completed.

## Other improvements

- lockstep has received a few bugfixes, so it should be more stable now. If you still experience problems, try running df-ai with an empty `dfhack.init` file and adding the commands you want back one by one.
- The AI now reports on criminal justice, assigns law enforcement administrators, and convicts criminals.
- `manage_labors` can now be set to `"autolabor"` or `"labormanager"` for additional automated setup of those plugins.
- Soldiers are not assigned to train until their barracks has been excavated.
- Squads are now dismissed from attacking caged enemies that are not about to be thrown into a hole.
- The first squad is now a squad of marksdwarves to avoid being incapable of fighting birds until the third squad is created.
- The military is no longer sent to attack foreigners that fight citizens in self defense, such as when a citizen is a werebeast or has gone insane.
- The military will more consistently attack wild animals that are threatening the lives of citizens.
- The AI is now capable of building some additional furniture, like floor hatches, restraints, and cages.
- Trees containing stuck dwarves will be cut down.
- Metal items are now made in a more consistent way.

# 0.43.05-r2

## Lockstep Mode

*Lockstep mode replaces the entire event loop of Dwarf Fortress, making Dwarf Fortress run inside df-ai instead of the other way around. This allows df-ai to make the game think it's running at the default frame rate regardless of how fast the game is actually running, and add information about what the AI is thinking to the recorded CMV files.*

- Enable or disable lockstep mode at any time using `ai enable lockstep` or `ai disable lockstep`.
- Lockstep mode is saved in `df-ai-config.json`, so it can also be toggled in that file if Dwarf Fortress is not running.
- Dwarf Fortress will ignore all input while lockstep mode is active, but DFHack commands will work normally.
- Lockstep mode does not work with `[PRINT_MODE:TEXT]`, so Linux and Mac users that want headless df-ai will need [Xvfb](https://en.wikipedia.org/wiki/Xvfb) or a similar program and `[PRINT_MODE:2D]`.
- Lockstep mode modifies code in memory when it is enabled or disabled, so there is a risk of crashing Dwarf Fortress. However, there should not be any higher risk of crashing when not in the middle of toggling lockstep mode.
- Lockstep mode pretends to run at 100 simulation frames per second.
- Lockstep mode pretends to run at 50 graphical frames per second during gameplay and 100 graphical frames per second when menus are open.
- I say "pretends" because lockstep mode will run as fast as the resources given to Dwarf Fortress will allow it to run.
- If a CMV is already being recorded when lockstep mode is enabled, the console will not be displayed. To avoid this, restart Dwarf Fortress after enabling lockstep, or enable lockstep in `df-ai-config.json` before starting Dwarf Fortress.

## Trading

*df-ai now attempts to trade with merchants! Currently, the goods offered and requested are from a hard-coded list, but this may be extended in the future. This is also the first use of the "exclusive" mode in df-ai, where the AI can stop everything it's doing to focus on menus. [Watch it in action!](https://benlubar.github.io/cmvjs/#ai_trade.cmv)*

- When a caravan arrives, dwarves are ordered to bring all prepared meals and food storage containers containing exclusively prepared meals to the depot.
- The broker is tracked, and if they are taking too long to arrive, other dwarves will be requested instead.
- If the trade goods take too long to arrive at the depot, trading will happen before all the goods have arrived.
- The dwarves will trade for (in order, from "need" to "would be nice to have"):
    1. Logs
    2. Anvils (only if none are available and a forge is waiting to be built)
    3. Books and other items containing writing
    4. Musical instruments
    5. The rest:
        - Boulders
        - Bars (metal, ash, soap, etc.)
        - Cloth
        - Leather
        - Thread
        - Cooking ingredients
- The AI does not attempt to handle modded worlds where multiple civilizations can arrive during the same season to trade. In this case, some caravans may be ignored, depending on the timing of arrival and departure.
- The AI will attempt to please civilizations opposed to plant murder, but wood products such as soap, certain types of glass, and decorations are not handled.
- Civilizations opposed to animal murder are also handled, but this has no effect in unmodded worlds.
- The AI will attempt to give the trader a good deal, starting with offering at least 110% of the requested value, and adding offerings or removing requests each time the trade is declined. Counter-offers are accepted immediately.

## Fortress Layout

*This update fixes several bugs that could ruin or halt the progress of a fortress. Steps have been taken to streamline the fortress building process and to make the AI more efficient.*

- Fixed some cases where the AI would try to dig a room that was not connected to any room the dwarves could access and get stuck.
- The AI will no longer attempt to patch the floors it removed from the well.
- Room, furniture, and item types are now identified internally by numbers instead of text. This will make the AI faster as well as reduce the chance of bugs related to typos.
- Farms can now be built in places with trees or shrubs. The plants will be removed before the farm is built.
- Furniture-related tasks have been split into a separate queue, so having a large migrant wave no longer slows down workshop building by requesting a large amount of furniture.
- Claimed bedrooms, noble rooms, rooms being built while idle, and cavern exploration no longer count towards the limits of other room types being built.
- Rooms that are planned but not yet ready to be dug are highlighted in blue instead of yellow.
- Room priority has been modified. For example, the trade depot will now be built much earlier and the library and temple will be built much later.
- Certain rooms will be smoothed and then engraved when the AI is idle.
- Walls will no longer be smoothed if they are to be removed later.
- The dwarves will keep the pitting tower free of trees and other objects that could break the fall of its victims.
- Added an additional level below the fortress for food storage.
- The trade depot now has ramps on the eastern side if it is to the east of the fort entrance.
- Fixed some cases where aqueduct tunnels would not line up, causing flooding and death.
- Custom workshops and furnaces can now be built if you edit the floorplan manually.

## Other Changes

- The camera position will be saved in more situations, most noticeably when migrants arrive.
- AI camera control can now be enabled and disabled while the game is running with `ai enable camera` and `ai disable camera`.
- The AI no longer freezes when the outpost liaison greets a land-holding dwarf.
- Unpausing now happens after a specific number of frames, not an amount of real time.
- The AI is less interested in watching people sleep.
- Dwarves will now remove clothing from goblins even if they are outside.
- The embark information screens will now be displayed before confirming the embark location.
- Immigrant mothers will still drop their babies on the floor, but now they'll go back to pick them up. (See [Dwarf Fortress bug 0005551](http://www.bay12games.com/dwarves/mantisbt/view.php?id=5551).)
- Book bindings will be made, and library books will now be bound.
- Toys will be made for the children to play with.
- Above-ground farm plots will now consider biome when deciding what plants to grow.

# 0.43.05-r1

- Added `ai version` command that gives exact version numbers of df-ai components.

# 0.43.05-beta1

# 0.43.03-r1

- Automatic labor and noble management can be disabled in the configuration file.

# 0.43.03-alpha1

- AI control of the camera and the FPS meter can be disabled in the config file. See #4.
- Log messages that mention rooms now give more information about which room is being mentioned.
- Fixed some crashes that happened when embarking on a glacier.
- The message that appears when first contact is made with elves after no trees have been cut is now handled by the auto-unpause code.
- The AI now reports deaths.
- Mining mishaps such as missing staircases are now fixed immediately instead of waiting for the entire room to be dug.
- Manager orders are now entered using the UI.
- There is now an `ai report` command that gives much more detail than the `ai` command about what is going on in the game.
- Ice boulders can be used to build constructions such as stairs.
- Squads are no longer sent to attack caged prisoners before they are marked for pitting.
- Training axes have been removed from the list of items the AI can request. See Dwarf Fortress bug [0000712](http://www.bay12games.com/dwarves/mantisbt/view.php?id=712).
- `ai` and `ai report` are disabled during embark. They did not produce useful information until the embark completed and sometimes would crash.
- Reduced stocks spam.
- The depot entrance is no longer able to be placed under the wagon.
- Important dwarves such as the manager, broker, and bookkeeper are no longer able to be drafted into the military.
- The "new age" message is now dismissed even if it appears without a pause.

# 0.42.06-r1 update 2

- Added `dfhack-config/df-ai.json`. The file will be created if it does not exist when Dwarf Fortress is started.
- The AI will generate a new world if it runs out of possible embarks or there is no world set. To use an existing world, set `"random_embark_world" : "region1",` (or some other region number) in the config file.
- Movie recording is now disabled by default.
- [Site finder](http://dwarffortresswiki.org/index.php/DF2014:Site_finder) options can be adjusted in the config file.
- The `"wealth"` event has been added to df-ai-events.json.
- Fixed some cases of messages being delayed (such as the `ai` command without the AI enabled).

# 0.42.06-r1 update 1

- Bedrooms and pastures are now unassigned even if the game was saved between the owner dying and the next population update.
- Fixed trees not being designated for cutting.
- @lethosor has provided a Mac OS X build.

# 0.42.06-r1

- Added visitors and residents to the status command and population event.
- Fixed a case where residents would be counted as pets.
- Saving always happens right before an autosave and whenever the ESC menu is opened.
- Fixed a crash after game over caused by the floor plan being saved during the game over screen.
- Trees that are inaccessible from the fort or submerged in an underground lake are ignored by the tree cutting algorithm.
- Fixed enemy finding code. Enemy finding code now runs once a week in addition to immediately after a megabeast announcement.

# 0.42.06-beta1

- Improved megabeast finding algorithm
- Added `ai enable events` command to log various events for use by third party code
- Saving and loading now works in most cases

# 0.42.06-alpha1

