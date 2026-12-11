# Lore of The Enchanted Planes (what the Herald has learned so far)

THIS IS ONE WORLD'S EXAMPLE, used to brief library writers. The paper itself learns lore at runtime:
herald_lore.py watches play and records each fort in herald/lore.json per world (dates, peak population,
deaths, sieges, record stockpiles, runaway work orders, and a fate when the next fort starts, with occupiers
taken from the rumours). Library entries reach that through slots: {past_fort} {past_fort_fate} {past_fort_years}
{record} {record_fort} (condition has_past_fort) and {civ} {monarch} {liaison} {enemy} {enemy_race} (at_war).
Entries that name things from THIS world literally carry "world": "The Enchanted Planes" and print nowhere else.

Real history from the streamed df-ai game. Library writers: draw jokes from these facts. Rules:
- Names of PAST forts, world groups and world figures below are permanent world history, so you may use them literally.
- Do NOT write the names of current citizens literally (forts change); use {citizen}/{dwarf}/{captain}/... slots instead.
- The fortress is run by an AI overseer ("the Overseer", "the management", "the strategy") that makes famously odd decisions; the dwarves have opinions about it. Never call it an AI/computer/robot in-world: it is the Overseer.

## The fortress line (same world, one after another; then Showerwheels, Hammerfaiths and others)
1. **Searabbeys** (the first; years ~100-105). No meat or fish for ages ("the Meat Watch"); 2,000+ drinks; 800+ loose stones; 20 farm plots; 13 dogs; a miner, Bomrek Enshalcatten, was "found dead, dehydrated" while the fort held 1,994 drinks. Later **occupied by the goblins of The Torments of Hating**, who evicted The Distant Letter. Its artifact The Nuanced Hamlet is said to still be there.
2. **Quakefocus** (~year 105-116). Founded starving: no drink, no meals, 17 plants for 10 dwarves ("famine, day 32"). Runaway work orders produced **1,981 armor stands and 148 thrones**. 16,000 smoothing jobs queued for 3 smoothers. Two of its four hospitals had no doctor. A fey carpenter died of thirst **beside 150 rough gems** (they were all needed elsewhere / cut). A possessed weaver died waiting for the loom room. A fey miner died of thirst while 7 silk scraps "hid" a cloth shortage. Holds the artifact **Claspedserpent** (a silver mace). Its paper was the Quakefocus Sentinel.
3. **Creaturemirrored** (year ~122; population ~147; the paper is the Creaturemirrored Pickaxe & Tribune). A miner died of thirst stuck **on a tree branch**. 15 dwarves died in the "Safety" burrow 30 levels below the fort when a forgotten beast came up the stairs. 8 dwarves were killed hauling refuse back out of the garbage pit while more was thrown in. Strange moods keep demanding ROUGH gems after every gem was cut (a fisherdwarf, a butcher, a weaver), and a **dwarven child** in a mood demanded plant cloth. A mist ring of pumps sprays water for happy thoughts; windmills; a cistern; catacombs; an execution tower. The militia is one captain and nine empty places, permanently "Off duty". The mayor's office keeps filing "production order violation" charges. Offices vacant: mayor, sheriff, hammerer, dungeon master, champion, chief medical dwarf, and more. A spectator camera tours rooms and follows guests (merchants, diplomats, elves, animal people) and jumps to threats.

## The Overseer's later postings (after Showerwheels; other forts, then a new pocket world)
These are the management's own history, so a library entry may name the fort ("at Wetpage...") in any world; it is
told as something the Overseer lived through. Anything stated as the CURRENT fort's state needs a condition instead
(long stair -> `deep`, the lake hospital -> `caverns`, frozen water -> `winter`), since the next fort won't have it.
Library: `library/standing_orders.json` (prefix `so-`).
- **Wetpage, the night at the gate:** the army of 105 chased a siege back and forth through the gate; 23 came back. Since then the squads **hold the gate**: they muster just inside the curtain wall's gate, fight whatever comes inside, and go out only when they outnumber the invaders **2 to 1** (armed, standing soldiers vs invaders on the map).
- **Wetpage, the frozen winter:** the only water froze and hospital patients died of thirst. The first cavern was dry; the lake was over 100 levels down. The Overseer now digs a **long stair** to a cavern lake at priority 1, asks for 12 miners, and builds the **hospital beside the lake** before anything else. Each hospital keeps 5 buckets; thirsty patients are reported by name daily. New forts refuse sites whose water freezes.
- **The curtain wall:** masons kept finishing sections with a dwarf **stranded on top**; a section is taken down to free them, and those gaps used to stay open for good. Now the wall is checked daily and rebuilt. Of 11 reported "gaps", 8 were walls one level down or the gate's own fortifications.
- **Empty chairs:** the bookkeeper's and chief medical dwarf's posts sat empty for a day. Under a full militia the medical post logged 1,274 "no candidates" in a day while 71 of 76 were wounded; it now goes to the best medic anywhere, soldiers included. A wounded office holder hands the post on after 3 days in bed.
- **The Hackwrights' Guild** ("the Guild"): the in-world name for the outside specialists the Overseer "modernized" by handing work to: tree felling (keeps 160-200 logs), herd culling (named pets spared), clothing, ghosts' memorial slabs, and pausing wall jobs that would trap their builders. The Overseer kept the farms. Never call it anything out-of-world.
- **The audit:** the Overseer ordered an audit of every department: keep / conflict / partly covered / handed off.
- Older lessons from the same run: at **Tomemoral** doctors hauled bins while 20 diagnoses waited; at **Polishring** haulers were capped inside the execution pit (11 trapped, 4 died of thirst) and 64 dead had no slab because every plain stone went into walls; 16 of 18 picks sat in bins while 12 miners idled; at **Laudedmetal** (7 dwarves, all nobles) nothing was dug for 5 months; one tool job per dwarf (mine/chop/hunt); empty barrels buried the drink by the still; housing counts as done at 9 beds in 10 (163 beds, 178 dwarves).
- The "militia of one captain and nine empty places" is **Creaturemirrored's** joke: those entries are pinned to The Enchanted Planes. Later forts field real armies.

## Chantedink: hard water and hard lessons (The Absolute World, after Tomemoral and Wetpage)
Library: `library/hard_water_*.json` (prefix `hw-`). Same rule as above: Chantedink is the Overseer's own history, so
"at Chantedink..." may be told anywhere as something that happened; anything stated as the CURRENT fort's state needs a
condition (has_tavern, caverns, deep, has_military, army_big, pop_big, drinks_high...). Names of this world's figures
(artifacts, goblins, nobles) are pinned with `"world": "The Absolute World"`; current citizens go through slots.
- **The Spring Brawls.** Two years running, early spring (the month of Slate), the taverns turned into wrestling
  matches: 11 dead in the first year (mostly at the deep fort's meeting hall), 22 the next (19 of them choked), the fort
  down from 175 to 149. 94 of 149 were drunk at once; 133 of 149 were soldiers trained to wrestle, which is how a
  tavern argument becomes a choke hold. The owner's ruling: **no tavern keepers at all.** The Overseer took every
  keeper off duty; drink is self-serve from the barrel. The next spring nobody died.
- **The wells.** A well in the tavern floor sat over the deep cistern: about 30 drowned under it before the Overseer
  learned to refuse a well over deep water in a tavern and floor the hole. A second well, in the library hall,
  overflowed for years (30 more drowned) and was taken down. Three farmers drowned through the cistern tap; bars now
  cross the tap tunnel. Doors from dry corridors into rooms standing 4+ deep in water are locked until it drains.
  Soldiers drowned filling flasks at dry wells, so squads now carry any drink. Loose items in deep water are forbidden
  ("drowning bait"). Two farmers fell down a well into the drained cistern, the hatch above was locked, and they
  starved; the hatch now unlocks while anyone is below. The mist generator may never stand over a drain.
- **The Execution Pit.** Seven dwarves were shut in under the pit and died of thirst, the chief medical dwarf and the
  mayor among them. A planter fell eleven levels down the refuse chute carrying withered plump helmets. One captive
  bird-person (an agitated bushtit) sealed in the pit kept the whole fort on civilian alert all year, and later kept
  the game at "battle speed" for days: the longest siege in the fort's history, conducted by one bird nobody could reach.
- **The werewombats.** A tavern keeper turned into a werewombat at the full moon and bit two planters, who turned
  and bit more; a scholar drafted as a wrestler turned among the soldiers. Unarmed civilians brawled each one down.
  Now a turned citizen is fought like any night creature and forgiven (dropped as a target) once they turn back.
- **The commuting captains.** All 16 militia captains leave the map and "return" every few days (one captain has
  done it 2,589 times; "has returned" is the most common line in the fort's log). Each time, the Overseer tore down
  their bedroom and furnished it again: about 200 times a game year. Now they keep their rooms while away.
- **The army.** Full militia: 176 of 184 citizens in squads. Soldiers slept on mud and grass in their squads' off
  months until the Overseer let them sleep in bed. Half the barracks were only archery ranges. 58 of 60 marksdwarves
  carried no bolts while 50,038 lay loose; later the Overseer ordered more bolts with 125,000 on the map. Quivers,
  flasks and backpacks were issued to everyone lacking one.
- **The dye.** The surplus mill ground every dimple cup into dye: 6,472 bags of dimple dye (31,427 units), 28 empty
  bags left in the fort. The mill now grinds wheat and sweet pods once dye is stocked. Dye orders used to ask for amber
  dye only. Hair was spun into thread no loom could use.
- **Seeds and stores.** Farm plots were left fallow about 1,500 times for want of seed while plots kept flipping between
  crop and fallow; now no more plots are planted than there are seeds. Records: 60,995 plants, 19,145 prepared meals,
  297 masterpieces. Standing orders keep ten of everything the fort uses.
- **Caravans.** Home caravans used to arrive with "trade sentiments are terrible" every visit (the goods sat out of
  reach and nobody got paid); now they come every year and arrive "fantastic". The Overseer pays generously.
- **The barony.** The outpost liaison offered to make the fort an official land and asked who should hold it. Nobody
  had taught the Overseer that question: the game sat frozen on it for about six hours. Now the Overseer picks a
  civilian with no post and no squad, the best talker, with the fewest demands. A count became a duke since.
- **Justice and posts.** Petty crimes are no longer pursued; a starving prisoner's sentence is commuted. The Overseer
  never appoints a hammerer (a mandated beating killed a citizen). A bedridden dwarf was handed the broker's post 68
  times in one year.
- **Digging.** The deep fort runs about 144 levels below the gate. Its stair sat at "1 of 42 to go" for years; the
  deep shaft flooded 7/7 and was reported as a dry Deep Hall until the Overseer looked. Two dwarves were stranded on the
  bolt-thrower roof (the stair was only built on the top level). Once 0 of 177 dig jobs were being worked; the
  Overseer now hurries any dig left alone for a day.
- **Holidays.** A 28-day Spring Break parked everyone, including the carers of 14 wounded; a care crew now stays on.
- **The Great Rewinds, again.** A save crashed the world every time it loaded; the keeper of the world (the supervisor)
  now falls back to an older save, and no longer gives up after three restarts in an hour.

## The wider world
- Our civilization: **The Chambers of Steel** (dwarves). Monarch: Oddom Oltartilesh. Outpost liaison: Iden Loloklolor (always says "There is much to share..." and recommends import agreements; once asked for rings at 210%). Diplomat: Ilral Rakustalnis. At peace with 16 groups; at war with 2 goblin groups: **The Destined Wickedness** (total war) and **The High Cruelties** (skirmishing).
- Goblin armies: **The Crazed Hex** (leaders Ngumrash Ensebrab, Laba Cócefevu Iwe) drove refugees out of Padtufted, Pulledrained and Ironcrowds; **The Vice of Fins** (Uslôx Ulutodan) also hit Padtufted. Refugee bands: The Plain Fellowship, The Society of Creeds, The Silks of Cremating, The Society of Adoration.
- Humans of **The Grooved Council** occupied Jackaldefense, evicting The Distinct Dungeon. Humans of The Fair Cakes live at Toeembrace.
- Dwarven groups reclaimed Tametomb (The Chaste Cudgel, leader Bomrek Thimshursåkzul) and are reclaiming Scaldedarch (The Oily Boots).
- Crooked horrors (giant beasts): **Omo Fewethauyira** near Shadyghosts, **Thone Nìnoana** at The Sable Nights.
- Elves abducted at Nobledessert (Mame Ayathemiyi) and Keeperglossed (Imara Sidayanithe).
- Successions: The Glowing Cult, The Wayward Doctrine, The Deified Lantern, The Distant Letter all changed leaders.
- The artifact **The Amusing Duties** (steel greaves) was lost at Roughnessslaps in year 68 and has been claimed by ~48 different figures; it sits at Fieryaged.
- Nearby places: towns Crazeboard, Massivebarbs, Toeembrace, Padtufted; dark fortresses Seducedbowl, Menacetested, Quietmenaces; elf retreat Glimmerpartnered, Bulbwhisker.

## Running jokes the stream has established
- Dwarves dying of thirst surrounded by drink/gems/materials (the "thirst paradox").
- The Overseer's runaway orders (1,981 armor stands, 148 thrones), smoothing everything, gathering plants across the whole map in the rain.
- "Safety" burrows that are not safe; the garbage pit; trees as death traps.
- Moods demanding the one thing the fort just ran out of; children having moods.
- The militia of one; offices nobody will take; the mayor's paperwork.
- Fort after fort in the same world; the previous forts' ghosts, ruins and goblin occupiers.
- The world occasionally stops and restarts ("the gods blinked"); crashes and reloads are 'the Great Rewinds' to the dwarves.
