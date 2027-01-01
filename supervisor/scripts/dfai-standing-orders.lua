-- dfai-standing-orders: the user's own standing work orders, kept in every fort.
-- User: "just keep a stock of minimum of 10 of everything you use regularly. i
-- have work orders saved from when i played manually that worked very well.
-- bake that into dfhack instead of manually issuing individual work orders for
-- things like steel bars and armor."
-- The orders come from the user's order libraries (docs/saves/orders: 33.json,
-- the region55 fort, decently.json), curated by tools/gen_standing_orders.py
-- into supervisor/standing-orders.json and embedded below. They are Daily
-- conditional orders ("fewer than 10 -> make 10"; smelting and the steel chain
-- gated on ore, coal and bars), so DF itself keeps the stock topped up.
-- Once a game day (and on start) every entry is checked: if its order is gone
-- (deleted, or a new fort) it is imported again with `orders import`, one
-- order per file so one bad entry can't sink the rest. Entries whose
-- material, reaction or item subtype doesn't exist in this world (or that the
-- civ can't forge, for weapons) are skipped and listed by `status`. A Daily
-- order that already matches an entry (imported by hand earlier) is adopted,
-- not duplicated. Order ids live in the fort's site data.
-- An order is kept as written: when another system changed a kept order's
-- conditions (df-ai's smelt hold deleted the owner's "at least 5 ore" gates
-- on every Daily smelt order), the order is retired (OneTime, 0 left, the
-- way a bad import is zeroed) and imported again from the library. An entry
-- that drifts twice within 7 game days is left alone for 28 days (another
-- system keeps editing it; `status` says which), so two writers can't churn.
-- Stone orders wait for plain stone: entries made of "any stone" (rock
-- furniture, slabs, coffins, blocks, mugs, pots) need non-economic stone, and
-- their keep-10 gates count only the products. With no free plain boulder in
-- the fort's reach DF still posted their jobs every day and every one
-- cancelled "Needs non-economic hard stone boulders" (Chantedink 257: ~300
-- per 50000 gamelog lines, all 0 plain boulders free; the 25 plain ones on
-- the map were workshop materials). Such a kept order gets one extra
-- condition, AtLeast HOLD_VAL boulders (never met), while no plain boulder
-- is free in reach, and loses it once RELEASE_AT are. The marker is the
-- order's last condition and drift() ignores it.
-- Plain stone only comes from digging, and a grown fort can dig nothing for
-- seasons (Chantedink 258: 16 stone orders held, 0 plain boulders free in
-- reach, slabs 5 and coffins 9 against their keep-10, 0 dig jobs; owner Q12:
-- "keep digging. its there somewhere"). When a held order's own gates pass
-- (the stock really is short) for QUARRY_WAIT game days with no plain stone,
-- stone storerooms are ordered from dfai-build: digging them leaves boulders
-- (~80% of the rock round the fort's levels is plain stone) and the rooms
-- store them. A dug stone tile leaves a boulder only 1 time in 4 (wiki
-- Mining, v53), so one 5x9 room brings ~11: Chantedink 271's storeroom #40
-- (42 stone tiles) left 2 boulders near it and 16 orders still waited. So
-- one order buys enough rooms for ~2 boulders per short order (1-3 rooms),
-- the next batch at most every QUARRY_EVERY days, never while one is pending.
-- Bone orders wait for bones the crafters will carve: the owner's Daily
-- "bone crafts" gate (GreaterThan 10 unrotten bone body_part) counts every
-- bone on the map, sapient ones included, but dwarves SHUN making trophies of
-- sapient remains (entity raws: ETHIC:MAKE_TROPHY_SAPIENT:SHUN), so a fort
-- full of goblin bones from sieges and the pit posts the jobs every day and
-- each cancels "Needs unrotten bone body part" (Sculpturebells: the top live
-- cancel, ~110 per 1000 gamelog lines). A kept order whose material category
-- is bone gets the same hold marker while bones_free() <= BONE_HOLD_AT and
-- loses it at BONE_RELEASE_AT (hysteresis: no daily flip).
--   dfai-standing-orders start | now | status | drift | stone | bones | dyes | threads | gems | ores | stop
--@module = true

local json = require('json')
local repeatUtil = require('repeat-util')
local KEY = 'dfai-standing-orders'
S = rawget(_G, 'dfai_standing_orders') or {last = 'idle', skipped = {}}
rawset(_G, 'dfai_standing_orders', S)

local LIBRARY = [==[
[{"name":"beds","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"BED","value":10},{"condition":"AtLeast","item_type":"WOOD","value":50}],"job":"ConstructBed","material_category":["wood"],"amount_left":10}},{"name":"barrels","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","flags":["empty"],"item_type":"BARREL","value":10},{"condition":"AtLeast","item_type":"WOOD","value":50}],"job":"MakeBarrel","material_category":["wood"],"name":"Make wooden barrel","amount_left":10}},{"name":"bins","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","flags":["empty"],"item_type":"BIN","value":10},{"condition":"AtLeast","item_type":"WOOD","value":50}],"job":"ConstructBin","material_category":["wood"],"name":"Make wooden bin","amount_left":10}},{"name":"thrones","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"CHAIR","material":"INORGANIC","value":10}],"job":"ConstructThrone","material":"INORGANIC","amount_left":10}},{"name":"doors","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"DOOR","material":"INORGANIC","value":10}],"job":"ConstructDoor","material":"INORGANIC","amount_left":10}},{"name":"chests","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","flags":["empty"],"item_type":"BOX","material":"INORGANIC","value":10}],"job":"ConstructChest","material":"INORGANIC","amount_left":10}},{"name":"cabinets","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","flags":["empty"],"item_type":"CABINET","material":"INORGANIC","value":10}],"job":"ConstructCabinet","material":"INORGANIC","amount_left":10}},{"name":"weapon racks","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","flags":["empty"],"item_type":"WEAPONRACK","material":"INORGANIC","value":10}],"job":"ConstructWeaponRack","material":"INORGANIC","amount_left":10}},{"name":"armor stands","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","flags":["empty"],"item_type":"ARMORSTAND","material":"INORGANIC","value":10}],"job":"ConstructArmorStand","material":"INORGANIC","amount_left":10}},{"name":"hatch covers","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"HATCH_COVER","material":"INORGANIC","value":10}],"job":"ConstructHatchCover","material":"INORGANIC","amount_left":10}},{"name":"blocks","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"BLOCKS","material":"INORGANIC","value":10}],"job":"ConstructBlocks","material":"INORGANIC","amount_left":10}},{"name":"tables","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"TABLE","material":"INORGANIC","value":10}],"job":"ConstructTable","material":"INORGANIC","amount_left":10}},{"name":"slabs","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"SLAB","material":"INORGANIC","value":10}],"job":"ConstructSlab","material":"INORGANIC","amount_left":10}},{"name":"coffins","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","flags":["empty"],"item_type":"COFFIN","material":"INORGANIC","value":10}],"job":"ConstructCoffin","material":"INORGANIC","amount_left":10}},{"name":"mechanisms","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"TRAPPARTS","material":"INORGANIC","value":10}],"job":"ConstructMechanisms","material":"INORGANIC","amount_left":10}},{"name":"goblets","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","flags":["non_economic","hard"],"item_type":"BOULDER","material":"INORGANIC","value":20},{"condition":"AtMost","item_type":"GOBLET","value":10}],"job":"MakeGoblet","material":"INORGANIC","amount_left":1}},{"name":"buckets","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtMost","flags":["empty"],"item_type":"BUCKET","value":10},{"condition":"AtLeast","item_type":"WOOD","value":50}],"job":"MakeBucket","material_category":["wood"],"amount_left":1}},{"name":"large pots","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","flags":["non_economic","hard"],"item_type":"BOULDER","material":"INORGANIC","value":20},{"condition":"AtMost","flags":["empty"],"item_subtype":"ITEM_TOOL_LARGE_POT","item_type":"TOOL","value":25}],"item_subtype":"ITEM_TOOL_LARGE_POT","job":"MakeTool","material":"INORGANIC","amount_left":1}},{"name":"splints","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"WOOD","value":50},{"condition":"AtMost","item_type":"SPLINT","value":1}],"job":"ConstructSplint","material_category":["wood"],"amount_left":1}},{"name":"crutches","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"WOOD","value":50},{"condition":"AtMost","item_type":"CRUTCH","value":1}],"job":"ConstructCrutch","material_category":["wood"],"amount_left":1}},{"name":"chains","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"CHAIN","material":"INORGANIC:COPPER","value":10},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:COPPER","value":1}],"job":"MakeChain","material":"INORGANIC:COPPER","amount_left":10}},{"name":"cut gems","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"GEM","value":10}],"job":"CutGems","name":"Cut gems","amount_left":10}},{"name":"drink (plants)","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"DRINK","value":100}],"job":"CustomReaction","reaction":"BREW_DRINK_FROM_PLANT","amount_left":10}},{"name":"drink (fruit)","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"DRINK","value":100}],"job":"CustomReaction","name":"Brew drink from fruit","reaction":"BREW_DRINK_FROM_PLANT_GROWTH","amount_left":10}},{"name":"meals","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","flags":["unrotten"],"item_type":"FOOD","value":10}],"job":"PrepareMeal","meal_ingredients":4,"amount_left":10}},{"name":"charcoal","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_type":"BAR","material":"COAL","value":120},{"condition":"AtLeast","item_type":"WOOD","value":50}],"job":"MakeCharcoal","amount_left":10}},{"name":"ash","order":{"amount_total":4,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"WOOD","value":50},{"condition":"AtMost","item_type":"BAR","material":"ASH","value":10}],"job":"MakeAsh","amount_left":4}},{"name":"potash","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BAR","material":"ASH","value":5},{"condition":"AtMost","item_type":"BAR","material":"POTASH","value":20}],"job":"MakePotashFromAsh","amount_left":1}},{"name":"lye","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BAR","material":"ASH","value":5},{"condition":"AtLeast","flags":["empty"],"item_type":"BUCKET","value":5},{"condition":"AtMost","contains":["lye"],"reaction_id":"MAKE_SOAP_FROM_TALLOW","value":5}],"job":"MakeLye","amount_left":1}},{"name":"soap (tallow)","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","flags":["unrotten"],"item_type":"GLOB","reaction_class":"TALLOW","reaction_product":"SOAP_MAT","value":5},{"condition":"AtLeast","contains":["lye"],"reaction_id":"MAKE_SOAP_FROM_TALLOW","value":3},{"condition":"AtMost","flags":["soap"],"item_type":"BAR","value":5}],"job":"CustomReaction","reaction":"MAKE_SOAP_FROM_TALLOW","amount_left":1}},{"name":"soap (oil)","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"LIQUID_MISC","reaction_product":"SOAP_MAT","value":5},{"condition":"AtLeast","contains":["lye"],"reaction_id":"MAKE_SOAP_FROM_OIL","value":3},{"condition":"AtMost","flags":["soap"],"item_type":"BAR","value":5}],"job":"CustomReaction","reaction":"MAKE_SOAP_FROM_OIL","amount_left":1}},{"name":"thread","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","flags":["unrotten","body_part","hair_wool"],"value":5}],"job":"SpinThread","material_category":["strand"],"amount_left":1}},{"name":"cloth (silk)","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","flags":["collected","silk"],"item_type":"THREAD","value":5,"min_dimension":15000},{"condition":"AtMost","flags":["silk"],"item_type":"CLOTH","value":100}],"job":"WeaveCloth","material_category":["silk"],"amount_left":1}},{"name":"cloth (plant)","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","flags":["collected","plant"],"item_type":"THREAD","value":5,"min_dimension":15000},{"condition":"AtMost","flags":["plant"],"item_type":"CLOTH","value":100}],"job":"WeaveCloth","material_category":["plant"],"amount_left":1}},{"name":"cloth (yarn)","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","flags":["collected","yarn"],"item_type":"THREAD","value":5,"min_dimension":15000},{"condition":"AtMost","flags":["yarn"],"item_type":"CLOTH","value":100}],"job":"WeaveCloth","material_category":["yarn"],"amount_left":1}},{"name":"dyed cloth","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","flags":["dyeable"],"item_type":"CLOTH","value":5},{"condition":"AtLeast","flags":["unrotten","dye"],"value":3}],"job":"DyeCloth","amount_left":1}},{"name":"slurry","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtMost","flags":["non_pressed"],"item_type":"GLOB","reaction_class":"PAPER_SLURRY","value":2}],"job":"CustomReaction","reaction":"MAKE_SLURRY_FROM_PLANT","amount_left":1}},{"name":"pressed paper","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","flags":["non_pressed"],"item_type":"GLOB","reaction_class":"PAPER_SLURRY","reaction_id":"PRESS_PLANT_PAPER","value":2},{"condition":"AtMost","item_type":"SHEET","value":10}],"job":"CustomReaction","reaction":"PRESS_PLANT_PAPER","amount_left":1}},{"name":"plant sheets","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtMost","item_type":"SHEET","value":10}],"job":"CustomReaction","reaction":"MAKE_SHEET_FROM_PLANT","amount_left":1}},{"name":"quires","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_subtype":"ITEM_TOOL_QUIRE","item_type":"TOOL","value":10}],"job":"CustomReaction","reaction":"MAKE_QUIRE","amount_left":10}},{"name":"book bindings","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_subtype":"ITEM_TOOL_BOOK_BINDING","item_type":"TOOL","material":"INORGANIC","value":10}],"item_subtype":"ITEM_TOOL_BOOK_BINDING","job":"MakeTool","material":"INORGANIC","amount_left":10}},{"name":"scroll rollers","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_subtype":"ITEM_TOOL_SCROLL_ROLLERS","item_type":"TOOL","material":"INORGANIC","value":10}],"item_subtype":"ITEM_TOOL_SCROLL_ROLLERS","job":"MakeTool","material":"INORGANIC","amount_left":10}},{"name":"bone crafts","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"GreaterThan","flags":["unrotten","bone","body_part"],"value":10}],"job":"MakeCrafts","material_category":["bone"],"amount_left":10}},{"name":"smelt bismuthinite","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:BISMUTHINITE","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:BISMUTH","value":10}],"job":"SmeltOre","material":"INORGANIC:BISMUTHINITE","amount_left":1}},{"name":"smelt cassiterite","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:CASSITERITE","value":25},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:TIN","value":10}],"job":"SmeltOre","material":"INORGANIC:CASSITERITE","amount_left":1}},{"name":"smelt galena","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:GALENA","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:LEAD","value":10}],"job":"SmeltOre","material":"INORGANIC:GALENA","amount_left":1}},{"name":"smelt garnierite","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:GARNIERITE","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:NICKEL","value":10}],"job":"SmeltOre","material":"INORGANIC:GARNIERITE","amount_left":1}},{"name":"smelt hematite","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:HEMATITE","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:IRON","value":10}],"job":"SmeltOre","material":"INORGANIC:HEMATITE","amount_left":1}},{"name":"smelt horn silver","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:HORN_SILVER","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:SILVER","value":10}],"job":"SmeltOre","material":"INORGANIC:HORN_SILVER","amount_left":1}},{"name":"smelt limonite","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:LIMONITE","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:IRON","value":10}],"job":"SmeltOre","material":"INORGANIC:LIMONITE","amount_left":1}},{"name":"smelt magnetite","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:MAGNETITE","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:IRON","value":10}],"job":"SmeltOre","material":"INORGANIC:MAGNETITE","amount_left":1}},{"name":"smelt malachite","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:MALACHITE","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:COPPER","value":10}],"job":"SmeltOre","material":"INORGANIC:MALACHITE","amount_left":1}},{"name":"smelt native aluminum","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:NATIVE_ALUMINUM","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:ALUMINUM","value":10}],"job":"SmeltOre","material":"INORGANIC:NATIVE_ALUMINUM","amount_left":1}},{"name":"smelt native copper","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:NATIVE_COPPER","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:COPPER","value":10}],"job":"SmeltOre","material":"INORGANIC:NATIVE_COPPER","amount_left":1}},{"name":"smelt native gold","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:NATIVE_GOLD","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:GOLD","value":10}],"job":"SmeltOre","material":"INORGANIC:NATIVE_GOLD","amount_left":1}},{"name":"smelt native silver","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:NATIVE_SILVER","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:SILVER","value":10}],"job":"SmeltOre","material":"INORGANIC:NATIVE_SILVER","amount_left":1}},{"name":"smelt native platinum","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:NATIVE_PLATINUM","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:PLATINUM","value":10}],"job":"SmeltOre","material":"INORGANIC:NATIVE_PLATINUM","amount_left":1}},{"name":"smelt sphalerite","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:SPHALERITE","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:ZINC","value":10}],"job":"SmeltOre","material":"INORGANIC:SPHALERITE","amount_left":1}},{"name":"smelt tetrahedrite","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BOULDER","material":"INORGANIC:TETRAHEDRITE","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:COPPER","value":10}],"job":"SmeltOre","material":"INORGANIC:TETRAHEDRITE","amount_left":1}},{"name":"pig iron","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:IRON","value":5},{"condition":"AtLeast","item_type":"BOULDER","reaction_class":"FLUX","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:PIG_IRON","value":10}],"job":"CustomReaction","reaction":"PIG_IRON_MAKING","amount_left":1}},{"name":"steel","order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:IRON","value":5},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:PIG_IRON","value":5},{"condition":"AtLeast","item_type":"BOULDER","reaction_class":"FLUX","value":5},{"condition":"AtLeast","item_type":"BAR","material":"COAL","value":100},{"condition":"AtMost","item_type":"BAR","material":"INORGANIC:STEEL","value":14}],"job":"CustomReaction","reaction":"STEEL_MAKING","amount_left":1}},{"name":"silver bolts","order":{"amount_total":10,"frequency":"Daily","item_conditions":[{"condition":"GreaterThan","item_type":"BAR","material":"INORGANIC:SILVER","min_dimension":150,"value":10}],"item_subtype":"ITEM_AMMO_BOLTS","job":"MakeAmmo","material":"INORGANIC:SILVER","amount_left":10}},{"name":"steel breastplates","bar_need":3,"order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_subtype":"ITEM_ARMOR_BREASTPLATE","item_type":"ARMOR","material":"INORGANIC:STEEL","value":10},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:STEEL","value":14}],"item_subtype":"ITEM_ARMOR_BREASTPLATE","job":"MakeArmor","material":"INORGANIC:STEEL","amount_left":1}},{"name":"steel mail shirts","bar_need":2,"order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_subtype":"ITEM_ARMOR_MAIL_SHIRT","item_type":"ARMOR","material":"INORGANIC:STEEL","value":10},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:STEEL","value":14}],"item_subtype":"ITEM_ARMOR_MAIL_SHIRT","job":"MakeArmor","material":"INORGANIC:STEEL","amount_left":1}},{"name":"steel helms","bar_need":1,"order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_subtype":"ITEM_HELM_HELM","item_type":"HELM","material":"INORGANIC:STEEL","value":10},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:STEEL","value":14}],"item_subtype":"ITEM_HELM_HELM","job":"MakeHelm","material":"INORGANIC:STEEL","amount_left":1}},{"name":"steel gauntlets","bar_need":1,"order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_subtype":"ITEM_GLOVES_GAUNTLETS","item_type":"GLOVES","material":"INORGANIC:STEEL","value":10},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:STEEL","value":14}],"item_subtype":"ITEM_GLOVES_GAUNTLETS","job":"MakeGloves","material":"INORGANIC:STEEL","amount_left":1}},{"name":"steel greaves","bar_need":2,"order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_subtype":"ITEM_PANTS_GREAVES","item_type":"PANTS","material":"INORGANIC:STEEL","value":10},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:STEEL","value":14}],"item_subtype":"ITEM_PANTS_GREAVES","job":"MakePants","material":"INORGANIC:STEEL","amount_left":1}},{"name":"steel leggings","bar_need":1,"order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_subtype":"ITEM_PANTS_LEGGINGS","item_type":"PANTS","material":"INORGANIC:STEEL","value":10},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:STEEL","value":14}],"item_subtype":"ITEM_PANTS_LEGGINGS","job":"MakePants","material":"INORGANIC:STEEL","amount_left":1}},{"name":"steel boots","bar_need":1,"order":{"amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"LessThan","item_subtype":"ITEM_SHOES_BOOTS","item_type":"SHOES","material":"INORGANIC:STEEL","value":10},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:STEEL","value":14}],"item_subtype":"ITEM_SHOES_BOOTS","job":"MakeShoes","material":"INORGANIC:STEEL","amount_left":1}},{"name":"steel shields","bar_need":1,"order":{"job":"MakeShield","item_subtype":"ITEM_SHIELD_SHIELD","material":"INORGANIC:STEEL","amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"LessThan","value":10,"item_type":"SHIELD","item_subtype":"ITEM_SHIELD_SHIELD","material":"INORGANIC:STEEL"},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:STEEL","value":14}],"amount_left":1}},{"name":"steel spears","bar_need":1,"order":{"job":"MakeWeapon","item_subtype":"ITEM_WEAPON_SPEAR","material":"INORGANIC:STEEL","amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"LessThan","value":10,"item_type":"WEAPON","item_subtype":"ITEM_WEAPON_SPEAR","material":"INORGANIC:STEEL"},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:STEEL","value":14}],"amount_left":1}},{"name":"steel war hammers","bar_need":1,"order":{"job":"MakeWeapon","item_subtype":"ITEM_WEAPON_HAMMER_WAR","material":"INORGANIC:STEEL","amount_total":1,"frequency":"Daily","item_conditions":[{"condition":"LessThan","value":10,"item_type":"WEAPON","item_subtype":"ITEM_WEAPON_HAMMER_WAR","material":"INORGANIC:STEEL"},{"condition":"AtLeast","item_type":"BAR","material":"INORGANIC:STEEL","value":14}],"amount_left":1}}]
]==]

function entries()
    -- keyed on the text: S lives in _G across a redeploy, and a cached old
    -- library would keep the old entries until the game restarts
    if S.lib ~= LIBRARY then S.entries, S.lib = json.decode(LIBRARY), LIBRARY end
    return S.entries
end

-- 'INORGANIC' alone = any stone (mat_type 0, index -1); nil = no material
local function mat_of(token)
    if not token or token == '' then return -1, -1 end
    if token == 'INORGANIC' then return 0, -1 end
    local mi = dfhack.matinfo.find(token)
    if mi then return mi.type, mi.index end
end

local function subtype_of(itype, id)
    if not id or id == '' then return -1 end
    local it = df.item_type[itype]
    if not it then return end
    for i = 0, dfhack.items.getSubtypeCount(it) - 1 do
        local d = dfhack.items.getSubtypeDef(it, i)
        if d and d.id == id then return i end
    end
end

local JOB_ITEM = {   -- item_type an order's item_subtype belongs to
    MakeArmor = 'ARMOR', MakeHelm = 'HELM', MakeGloves = 'GLOVES', MakePants = 'PANTS',
    MakeShoes = 'SHOES', MakeShield = 'SHIELD', MakeWeapon = 'WEAPON', MakeAmmo = 'AMMO',
    MakeTool = 'TOOL', MakeTrapComponent = 'TRAPCOMP', MakeSiegeAmmo = 'SIEGEAMMO',
}

local function reaction_exists(code)
    for _, r in ipairs(df.global.world.raws.reactions.reactions) do
        if r.code == code then return true end
    end
end

local function civ_weapon(id)
    local ent = df.global.plotinfo.main.fortress_entity
    if not ent then return true end
    for _, sub in ipairs(ent.entity_raw.equipment.weapon_id) do
        local d = df.itemdef_weaponst.find(sub)
        if d and d.id == id then return true end
    end
end

-- nil if the order can be imported in this world, else the reason it can't
function unusable(o)
    if not df.job_type[o.job] then return 'job ' .. o.job end
    if o.reaction and not reaction_exists(o.reaction) then return 'reaction ' .. o.reaction end
    if o.material and not mat_of(o.material) then return 'material ' .. o.material end
    if o.item_subtype then
        local it = JOB_ITEM[o.job]
        if not it or not subtype_of(it, o.item_subtype) then return 'item ' .. o.item_subtype end
        if o.job == 'MakeWeapon' and not civ_weapon(o.item_subtype) then return 'civ cannot make ' .. o.item_subtype end
    end
    for _, c in ipairs(o.item_conditions or {}) do
        if c.material and not mat_of(c.material) then return 'condition material ' .. c.material end
        if c.item_subtype and not subtype_of(c.item_type, c.item_subtype) then return 'condition item ' .. c.item_subtype end
        if c.reaction_id and not reaction_exists(c.reaction_id) then return 'condition reaction ' .. c.reaction_id end
    end
end

local function cats(o)   -- material_category bit names, sorted
    local t = {}
    if type(o) == 'table' then
        for _, n in ipairs(o) do t[#t + 1] = n end
    else
        for k, v in pairs(o) do if v == true then t[#t + 1] = k end end
    end
    table.sort(t)
    return table.concat(t, ',')
end

-- what makes an order "the same order": job, reaction, product, material,
-- material category and its first condition (mechanisms keep-10 vs keep-20)
function sig_of_entry(o)
    local mt, mx = mat_of(o.material)
    local sub = o.item_subtype and subtype_of(JOB_ITEM[o.job], o.item_subtype) or -1
    local c = (o.item_conditions or {})[1]
    return table.concat({o.job, o.reaction or '', sub, mt, mx, cats(o.material_category or {}),
        c and (c.condition .. c.value) or ''}, '|')
end

function sig_of_order(mo)
    local c = mo.item_conditions[0]
    return table.concat({df.job_type[mo.job_type], mo.reaction_name, mo.item_subtype, mo.mat_type, mo.mat_index,
        cats(mo.material_category), c and (df.logic_condition_type[c.compare_type] .. c.compare_val) or ''}, '|')
end

-- one condition as comparable text: compare, value, item type/subtype,
-- material, reaction class, minimum size (flags and "contains" are not
-- compared). The size matters: DF counts every leftover thread scrap for
-- "AtLeast 5 THREAD", while a weave needs one whole 15000 thread, so the
-- weave orders kept posting jobs that cancelled "Needs 1 unused collected
-- yarn thread" (Chantedink 243: 7 yarn items, 1 whole and not in reach).
local function csig_entry(c)
    local mt, mx = mat_of(c.material)
    local it = c.item_type and df.item_type[c.item_type] or -1
    local sub = c.item_subtype and subtype_of(c.item_type, c.item_subtype) or -1
    return table.concat({df.logic_condition_type[c.condition] or c.condition, c.value, it, sub or -1,
        mt or -1, mx or -1, c.reaction_class or '', c.min_dimension or -1}, '|')
end

local function csig_order(c)
    return table.concat({c.compare_type, c.compare_val, c.item_type, c.item_subtype, c.mat_type, c.mat_index,
        c.reaction_class, c.min_dimension > 0 and c.min_dimension or -1}, '|')
end

local function cond_text(c)
    local mi = dfhack.matinfo.decode(c.mat_type, c.mat_index)
    return ('%s %d %s%s'):format(df.logic_condition_type[c.compare_type], c.compare_val,
        df.item_type[c.item_type] or 'any', mi and (' ' .. mi:getToken()) or '')
end

HOLD_VAL = 1000000
RELEASE_AT = 5
BONE_HOLD_AT = 10      -- the owner's gate wants more than 10
BONE_RELEASE_AT = 15
-- released first when stone comes back (lower = sooner)
STONE_FIRST = {slabs = 1, coffins = 2}

function is_stone_hold(c)
    return c.compare_type == df.logic_condition_type.AtLeast and c.compare_val == HOLD_VAL
        and c.item_type == df.item_type.BOULDER
end

-- an entry made of "any stone" (material INORGANIC with no index)
function needs_plain_stone(o)
    return o.material == 'INORGANIC'
end

-- the walk group most citizens stand in
local function fort_group()
    local n, best, bn = {}, nil, 0
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isCitizen(u) and not dfhack.units.isDead(u) then
            local g = dfhack.maps.getWalkableGroup(u.pos)
            if g ~= 0 then
                n[g] = (n[g] or 0) + 1
                if n[g] > bn then best, bn = g, n[g] end
            end
        end
    end
    return best
end

-- free non-economic stone boulders a dwarf can walk to
function plain_stone_free()
    local g = fort_group()
    if not g then return 0 end
    local econ = df.global.plotinfo.economic_stone
    local inos = df.global.world.raws.inorganics.all
    local n = 0
    for _, b in ipairs(df.global.world.items.other.BOULDER) do
        local f = b.flags
        if b.mat_type == 0 and b.mat_index >= 0 and (econ[b.mat_index] or 0) == 0
                and not (f.forbid or f.in_job or f.construction or f.in_building or f.dump
                    or f.trader or f.owned or f.removed or f.garbage_collect)
                and inos[b.mat_index].material.flags.IS_STONE then
            local x, y, z = dfhack.items.getPosition(b)
            if x and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) == g then n = n + b.stack_size end
        end
    end
    return n
end

-- would the fort's civ refuse this ethic (same test as trade_manager.cpp)
local function civ_refuses(ethic)
    local ent = df.historical_entity.find(df.global.plotinfo.civ_id)
    local r = ent and ent.entity_raw and ent.entity_raw.ethic[ethic]
    return r ~= nil and r >= df.ethic_response.MISGUIDED and r <= df.ethic_response.UNTHINKABLE
end

-- is this race's bone one the civ won't carve (own race, or any sapient)
function bone_refused(race, caste, own_race, no_sapient, no_same)
    if race == own_race then return no_same end
    local cr = df.creature_raw.find(race)
    if not cr or #cr.caste == 0 then return false end
    -- DFHack raises on an out-of-range vector index (caste -1 on odd
    -- items): judge by the first caste then, never index past the end
    local ca = (caste and caste >= 0 and caste < #cr.caste) and cr.caste[caste] or cr.caste[0]
    return no_sapient and (ca.flags.CAN_LEARN or ca.flags.CAN_SPEAK) or false
end

-- free unrotten bones in reach that the fort's crafters will carve; second
-- value: free bones in reach they refuse; nil if the scan ran out of time
function bones_free()
    local g = fort_group()
    if not g then return 0, 0 end
    local own = df.global.plotinfo.race_id
    local no_sap = civ_refuses(df.ethic_type.MAKE_TROPHY_SAPIENT)
    local no_same = civ_refuses(df.ethic_type.MAKE_TROPHY_SAME_RACE)
    local n, refused, t0 = 0, 0, os.clock()
    for _, i in ipairs(df.global.world.items.other.CORPSEPIECE) do
        local f = i.flags
        if i.corpse_flags.bone and not i.corpse_flags.unbutchered
                and not (f.rotten or f.forbid or f.in_job or f.dump or f.construction or f.in_building
                    or f.trader or f.owned or f.removed or f.garbage_collect) then
            local x, y, z = dfhack.items.getPosition(i)
            if x and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) == g then
                if bone_refused(i.race, i.caste, own, no_sap, no_same) then
                    refused = refused + i.stack_size
                else
                    n = n + i.stack_size
                end
            end
        end
        if os.clock() - t0 > 2 then return nil end
    end
    return n, refused
end

-- Dye a dyer can take (same rule as df-ai's C++ takeable_dye): IS_DYE powder,
-- unrotten, not forbidden, in the fort's walk group, and no container on the
-- way out in a job, forbidden, or lying on a workshop. Dye is milled into
-- bags that sit on the quern until hauled, and the hauled bags go into a food
-- pile barrel that a StoreItemInBarrel haul holds for 900+ ticks at a time;
-- DF takes nothing out of either. The owner's Daily "dyed cloth" gate
-- (AtLeast 3 dye) counts all of them, so its job posts and cancels "Dye
-- cloth: Needs unrotten dye item" (Sculpturebells 133: 12 dyes, 8 in the busy
-- barrel, 4 in bags on querns/the dyer's shop; ~7 cancels per 1000 gamelog
-- lines). nil if the scan ran out of time.
DYE_HOLD_AT = 2        -- the owner's gate wants 3
DYE_RELEASE_AT = 4
function dyes_free()
    local g = fort_group()
    if not g then return 0 end
    local n, t0 = 0, os.clock()
    for _, i in ipairs(df.global.world.items.other.POWDER_MISC) do
        local f = i.flags
        if not (f.rotten or f.forbid or f.in_job or f.trader or f.dump or f.removed or f.garbage_collect) then
            local mi = dfhack.matinfo.decode(i)
            local ok = mi and mi.material and mi.material.flags.IS_DYE
                and not dfhack.items.getHolderBuilding(i)
            local c, d = dfhack.items.getContainer(i), 0
            while ok and c and d < 4 do
                d = d + 1
                if c.flags.in_job or c.flags.forbid or c.flags.trader or dfhack.items.getHolderBuilding(c) then ok = false end
                c = dfhack.items.getContainer(c)
            end
            if ok then
                local x, y, z = dfhack.items.getPosition(i)
                if x and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) == g then n = n + i.stack_size end
            end
        end
        if os.clock() - t0 > 1 then return nil end
    end
    return n
end

-- Brewable plants/fruit a brewer can take: DRINK_MAT reaction product (DF's
-- "fermentable"), unrotten, free, in the fort's walk group. The owner's Daily
-- "drink (fruit)" entry is gated on drink < 100 only, so in a dry spell with
-- no fruit about DF posts its 10 jobs again and again and the brewer cancels
-- "Brew drink from fruit: Needs unrotten fermentable leaf or fruit"
-- (Faintbridges 143-147: 417 cancels in 20000 gamelog lines, in bursts that
-- each ended with that order's "(10) has been completed"). kind = 'PLANT' or
-- 'PLANT_GROWTH'; nil if the scan ran out of time.
BREW_HOLD_AT = 2
BREW_RELEASE_AT = 10   -- the entries' own amount
function brewables_free(kind)
    local g = fort_group()
    if not g then return 0 end
    local n, t0 = 0, os.clock()
    for _, i in ipairs(df.global.world.items.other[kind]) do
        local f = i.flags
        if not (f.rotten or f.forbid or f.in_job or f.trader or f.dump or f.removed or f.garbage_collect or f.construction) then
            local mi = dfhack.matinfo.decode(i)
            local ok = false
            if mi and mi.material then
                local rp = mi.material.reaction_product
                for k = 0, #rp.id - 1 do
                    if rp.id[k].value == 'DRINK_MAT' then ok = true break end
                end
            end
            if ok then
                local x, y, z = dfhack.items.getPosition(i)
                if x and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) == g then n = n + i.stack_size end
            end
        end
        if os.clock() - t0 > 1 then return nil end
    end
    return n
end

-- the item list an entry brews from, or nil
function brews_from(o)
    if o.reaction == 'BREW_DRINK_FROM_PLANT_GROWTH' then return 'PLANT_GROWTH' end
    if o.reaction == 'BREW_DRINK_FROM_PLANT' then return 'PLANT' end
    return nil
end

-- Thread a weaver can take, per kind (plant/silk/yarn): THREAD of that
-- material flag with 15000+ dimension (one weave takes a whole piece),
-- collected, not reserved for a location (the hospital's supplies), not in a
-- chest or other building, not in a busy/forbidden container, free, in the
-- fort's walk group. The owner's Daily 'cloth (plant/yarn/silk)' gates
-- (AtLeast 5 collected thread, min 15000) pass on thread DF won't weave, so
-- the weave jobs post and cancel 'Weave thread into cloth: Needs 1 unused
-- collected plant thread' (Faintbridges 164: 12 plant thread, 9 reserved
-- by hospitals, 1 whole piece free; 16 plant + 12 yarn cancels in 20000
-- gamelog lines while df-ai itself last ordered a weave in 148). nil if the
-- scan ran out of time.
THREAD_HOLD_AT = 2
THREAD_RELEASE_AT = 5  -- the owner's gate
THREAD_KINDS = {plant = 'THREAD_PLANT', silk = 'SILK', yarn = 'YARN'}
function threads_free()
    local g = fort_group()
    local n = {plant = 0, silk = 0, yarn = 0}
    if not g then return n end
    local t0 = os.clock()
    for _, i in ipairs(df.global.world.items.other.THREAD) do
        local f = i.flags
        if not (f.rotten or f.forbid or f.in_job or f.trader or f.dump or f.removed or f.garbage_collect
                or f.construction or f.spider_web or f.owned or i.flags2.location_reserved)
                and i:getTotalDimension() >= 15000 and not dfhack.items.getHolderBuilding(i) then
            local mi = dfhack.matinfo.decode(i)
            local kind
            if mi and mi.material then
                for k, flag in pairs(THREAD_KINDS) do
                    if mi.material.flags[flag] then kind = k break end
                end
            end
            local c, d, ok = dfhack.items.getContainer(i), 0, kind ~= nil
            while ok and c and d < 4 do
                d = d + 1
                if c.flags.in_job or c.flags.forbid or c.flags.trader or dfhack.items.getHolderBuilding(c) then ok = false end
                c = dfhack.items.getContainer(c)
            end
            if ok then
                local x, y, z = dfhack.items.getPosition(i)
                if x and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) == g then n[kind] = n[kind] + 1 end
            end
        end
        if os.clock() - t0 > 1 then return nil end
    end
    return n
end

-- the thread kind a WeaveCloth entry weaves, or nil
function weaves_from(o)
    if o.job ~= 'WeaveCloth' then return nil end
    for _, c in ipairs(o.material_category or {}) do
        if THREAD_KINDS[c] then return c end
    end
    return nil
end

-- Rough gems a gem cutter can take: ROUGH of an inorganic gem (mat_type 0;
-- 3-5 is raw glass, which is CutGlass), free, not on a workshop, not in a
-- busy/forbidden container, in the fort's walk group. The owner's Daily 'cut
-- gems' entry is gated only on 'LessThan 10 GEM' (the product), so a fort
-- with no rough gems left posts a job every day that cancels 'Cut gems:
-- Needs gem rough gems' (Faintbridges 167: 0 rough gems on the map, 1 raw
-- glass, 42 such cancels in 20000 gamelog lines). nil if out of time.
GEM_HOLD_AT = 0
GEM_RELEASE_AT = 3
function roughs_free()
    local g = fort_group()
    if not g then return 0 end
    local n, t0 = 0, os.clock()
    for _, i in ipairs(df.global.world.items.other.ROUGH) do
        local f = i.flags
        if i.mat_type == 0 and not (f.forbid or f.in_job or f.trader or f.dump or f.removed or f.garbage_collect
                or f.construction or f.owned) and not dfhack.items.getHolderBuilding(i) then
            local c, d, ok = dfhack.items.getContainer(i), 0, true
            while ok and c and d < 4 do
                d = d + 1
                if c.flags.in_job or c.flags.forbid or c.flags.trader or dfhack.items.getHolderBuilding(c) then ok = false end
                c = dfhack.items.getContainer(c)
            end
            if ok then
                local x, y, z = dfhack.items.getPosition(i)
                if x and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) == g then n = n + i.stack_size end
            end
        end
        if os.clock() - t0 > 1 then return nil end
    end
    return n
end

-- an entry that cuts rough gems
function cuts_gems(o)
    return o.job == 'CutGems'
end

-- an entry that dyes cloth
function needs_dye(o)
    return o.job == 'DyeCloth'
end

-- an entry that consumes bone (material category bone)
function needs_bone(o)
    for _, c in ipairs(o.material_category or {}) do
        if c == 'bone' then return true end
    end
    return false
end

-- A SmeltOre entry: the ore's inorganic index and the boulder count its own
-- gate asks for. DF's gate counts EVERY boulder of that ore on the map,
-- reachable or not, so ore lying in a sealed pocket (a pit landing, a
-- walled-off level) keeps the order active and a job posts and cancels
-- "Needs <ore>" every day (Sculpturebells 124: 7 magnetite boulders, 0 in
-- the fort's walk group, ~1460 "Smelt magnetite ore: Needs magnetite"
-- cancels in 6 MB of gamelog; ralph run 369). Held like the bone orders.
function ore_gate(o)
    if o.job ~= 'SmeltOre' then return nil end
    local mt, mx = mat_of(o.material)
    if mt ~= 0 or not mx or mx < 0 then return nil end
    for _, c in ipairs(o.item_conditions or {}) do
        if c.item_type == 'BOULDER' and c.material == o.material then
            if c.condition == 'GreaterThan' then return mx, (c.value or 0) + 1 end
            if c.condition == 'AtLeast' then return mx, c.value or 1 end
        end
    end
    return mx, 1
end

-- per inorganic index: free boulders in the fort's walk group, and boulders
-- already in a job (a smelt or a haul: kept on the hold's KEEP side, or the job taking
-- its boulder would re-hold the order it came from); nil if out of time
function ores_free()
    local g = fort_group()
    local free, busy = {}, {}
    if not g then return free, busy end
    local t0 = os.clock()
    for _, b in ipairs(df.global.world.items.other.BOULDER) do
        local f = b.flags
        if b.mat_type == 0 and b.mat_index >= 0 and not (f.forbid or f.construction or f.in_building
                or f.dump or f.trader or f.owned or f.removed or f.garbage_collect) then
            local x, y, z = dfhack.items.getPosition(b)
            if x and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) == g then
                local t = f.in_job and busy or free
                t[b.mat_index] = (t[b.mat_index] or 0) + b.stack_size
            end
        end
        if os.clock() - t0 > 2 then return nil end
    end
    return free, busy
end

-- An entry gated on flux boulders (pig iron, steel): the count its own gate
-- asks for. DF's gate counts every unforbidden flux boulder on the map, so
-- flux in a sealed pocket keeps the order active while the furnace finds
-- none it can reach and the job cancels "Needs flux boulders" (Faintbridges
-- 160: 5 flux boulders in reach, 11 more in two walled-off groups; 31 pig
-- iron/steel flux cancels in 20000 gamelog lines; ralph run 430). Held like
-- the smelt orders, from the same boulder count.
function flux_gate(o)
    for _, c in ipairs(o.item_conditions or {}) do
        if c.item_type == 'BOULDER' and c.reaction_class == 'FLUX' then
            if c.condition == 'GreaterThan' then return (c.value or 0) + 1 end
            if c.condition == 'AtLeast' then return c.value or 1 end
        end
    end
    return nil
end

local flux_cache
function flux_mats()   -- inorganic index -> true for every FLUX-class stone
    if flux_cache then return flux_cache end
    local t = {}
    for i, ino in ipairs(df.global.world.raws.inorganics.all) do
        for _, c in ipairs(ino.material.reaction_class) do
            if c.value == 'FLUX' then t[i] = true break end
        end
    end
    flux_cache = t
    return t
end

-- Flux that forms whole rock layers (dolomite, limestone, marble) starts as
-- general-use stone in DF (wiki Economic stone: layer-forming economic stones
-- are allowed for general use by default), so masons and builders turn every
-- flux boulder into furniture, blocks and walls. Faintbridges 195: dolomite,
-- limestone and marble fill z127-161 round the fort, 243 constructions are
-- flux, 2 flux boulders were left in reach and pig iron/steel sat held on
-- flux for game years (ralph run 539). While a flux-gated order is held and
-- the masons have enough OTHER plain stone, those layer stones are reserved
-- (economic) so new flux boulders wait for the furnace; the reservation is
-- lifted once 3x the gate stands in reach, or when other plain stone runs
-- short (slabs and coffins for the dead come first). Only flags this set are
-- ever cleared (calcite and the like stay as the game or the player had them).
FLUX_RESERVE_PLAIN = 20   -- other plain stone in reach needed to reserve flux
FLUX_RELEASE_PLAIN = 10   -- lift the reservation below this much other stone
function flux_reserve(data, free, flux_free, waiting, gate)
    local econ = df.global.plotinfo.economic_stone
    local inos = df.global.world.raws.inorganics.all
    data.flux_reserved = data.flux_reserved or {}
    local r = data.flux_reserved
    local general = 0      -- free flux in reach the masons may take now
    for mx in pairs(flux_mats()) do
        if (econ[mx] or 0) == 0 then general = general + (free[mx] or 0) end
    end
    local other = math.max(0, plain_stone_free() - general)
    local names = {}
    if next(r) then
        if flux_free >= 3 * gate or other < FLUX_RELEASE_PLAIN or waiting == 0 and flux_free >= gate then
            for k in pairs(r) do
                local mx = tonumber(k)
                if mx and econ[mx] ~= nil then econ[mx] = 0 end
                names[#names + 1] = inos[mx] and inos[mx].id:lower() or k
                r[k] = nil
            end
            print(('[dfai-standing-orders] flux reservation lifted (%d flux in reach, gate %d; %d other plain stone): %s'):format(
                flux_free, gate, other, table.concat(names, ', ')))
            return ('; reservation lifted (%d other plain stone)'):format(other)
        end
        for k in pairs(r) do names[#names + 1] = inos[tonumber(k)].id:lower() end
        return ('; %s reserved for the furnace (%d other plain stone for the masons)'):format(table.concat(names, ', '), other)
    end
    if waiting > 0 and flux_free < gate and other >= FLUX_RESERVE_PLAIN then
        for mx in pairs(flux_mats()) do
            local ino = inos[mx]
            if (econ[mx] or 0) == 0 and ino and ino.material.flags.IS_STONE then
                econ[mx] = 1
                r[tostring(mx)] = true
                names[#names + 1] = ino.id:lower()
            end
        end
        if #names > 0 then
            print(('[dfai-standing-orders] %d pig iron/steel order(s) wait on flux (%d in reach, gate %d): reserved %s for the furnace (%d other plain stone in reach)'):format(
                waiting, flux_free, gate, table.concat(names, ', '), other))
            return ('; reserved %s for the furnace'):format(table.concat(names, ', '))
        end
    end
    return ''
end

-- The reservation keeps flux for the furnace but makes none: something must
-- dig flux rock. df-ai mines flux veins only, and drops every vein it can't
-- reach (Faintbridges 195: no calcite vein left in reach, flux 2 of 5, 3000+
-- dolomite layer faces beside fort floor; ralph run 541). While a flux gate
-- is held and the reservation stands (so the new boulders stay flux), order
-- one flux stone storeroom (dfai-build stockpile-flux: a 5x9 room that is
-- 60%+ flux rock, ~7-11 flux boulders) after FLUX_QUARRY_WAIT days short, at
-- most one every FLUX_QUARRY_EVERY days, never while one is on order.
FLUX_QUARRY_WAIT = 5
FLUX_QUARRY_EVERY = 28
function flux_quarry(data, today, flux_free, waiting, gate)
    data.flux_quarry = data.flux_quarry or {}
    local q = data.flux_quarry
    if waiting == 0 or flux_free >= gate or not next(data.flux_reserved or {}) then
        q.since = nil
        return ''
    end
    if not q.since or today < q.since then q.since = today end
    local okb, B = pcall(reqscript, 'dfai-build')
    if not okb or not B.pending then return '; no dfai-build for a flux quarry' end
    if B.pending('stockpile-flux') then return '; a flux stone storeroom on order will bring flux' end
    if today - q.since < FLUX_QUARRY_WAIT then
        return ('; a flux stone storeroom is dug if still short in %d day(s)'):format(FLUX_QUARRY_WAIT - (today - q.since))
    end
    if q.at and today >= q.at and today - q.at < FLUX_QUARRY_EVERY then
        return ('; next flux stone storeroom in %d day(s)'):format(FLUX_QUARRY_EVERY - (today - q.at))
    end
    local out = dfhack.run_command_silent('dfai-build', 'ensure', 'stockpile-flux') or ''
    q.at, q.n = today, (q.n or 0) + 1
    print(('[dfai-standing-orders] %d pig iron/steel order(s) short of flux (%d in reach, gate %d): flux stone storeroom ordered (%s)')
        :format(waiting, flux_free, gate, (out:gsub('%s+$', ''))))
    return '; ordered a flux stone storeroom'
end

-- flux boulders free in reach and in jobs, summed from ores_free's tables
function flux_count(free, busy)
    local f, b = 0, 0
    for mx in pairs(flux_mats()) do
        f = f + (free[mx] or 0)
        b = b + (busy[mx] or 0)
    end
    return f, b
end

-- An entry gated on logs ("AtLeast 50 WOOD": barrels, bins, beds, buckets,
-- splints, crutches). DF's gate counts every unforbidden log on the map, so
-- logs lying in the caverns keep the order active while the carpenter finds
-- none he can reach and the job cancels "Needs logs" (Faintbridges 179: 45
-- logs, every one in a cavern walk group, 0 in reach; 189 barrel/bin
-- cancels in 15000 gamelog lines; ralph run 477). Held like the smelt orders.
function wood_gate(o)
    for _, c in ipairs(o.item_conditions or {}) do
        if c.item_type == 'WOOD' then
            if c.condition == 'GreaterThan' then return (c.value or 0) + 1 end
            if c.condition == 'AtLeast' then return c.value or 1 end
        end
    end
    return nil
end

-- logs free in the fort's walk group, and logs there already in a job (kept
-- on the hold's KEEP side); nil if out of time
function logs_free()
    local g = fort_group()
    if not g then return 0, 0 end
    local free, busy, t0 = 0, 0, os.clock()
    for _, it in ipairs(df.global.world.items.other.WOOD) do
        local f = it.flags
        if not (f.forbid or f.construction or f.in_building or f.dump or f.trader
                or f.owned or f.removed or f.garbage_collect) then
            local x, y, z = dfhack.items.getPosition(it)
            if x and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) == g then
                if f.in_job then busy = busy + it.stack_size else free = free + it.stack_size end
            end
        end
        if os.clock() - t0 > 2 then return nil end
    end
    return free, busy
end

-- mason/mechanic job types that take plain stone when no stone is named
-- (the same list as df-ai's C++ "plain stone" hold, stocks_forge.cpp)
STONE_JOBS = {}
for _, n in ipairs{'ConstructSlab', 'ConstructCoffin', 'ConstructTable', 'ConstructThrone',
        'ConstructDoor', 'ConstructFloodgate', 'ConstructHatchCover', 'ConstructGrate',
        'ConstructChest', 'ConstructCabinet', 'ConstructArmorStand', 'ConstructWeaponRack',
        'ConstructStatue', 'ConstructBlocks', 'ConstructQuern', 'ConstructMillstone',
        'ConstructMechanisms', 'MakeGoblet', 'MakeTool'} do
    if df.job_type[n] then STONE_JOBS[df.job_type[n]] = true end
end

local function boulder_hold(c)   -- ours (HOLD_VAL) or df-ai's C++ hold
    return c.compare_type == df.logic_condition_type.AtLeast and c.item_type == df.item_type.BOULDER
        and c.mat_type == -1 and c.mat_index == -1 and c.reaction_id == -1
end

-- plain stone other systems will take before our released orders: df-ai's
-- C++ hold releases its one-time stone orders against the SAME free
-- boulders, and both spent them in full (Chantedink 259-07-14/15: df-ai
-- released for 9 in reach, then this script released coffins for the same
-- 9; coffin cancels followed). Counts every unheld stone order that will
-- post jobs (active, or one-time awaiting validation: amount_left each) and
-- posted stone jobs with no boulder attached yet. Returns n, orders, jobs.
function stone_promised()
    local n, no, nj = 0, 0, 0
    for _, mo in ipairs(df.global.world.manager_orders.all) do
        if STONE_JOBS[mo.job_type] and mo.mat_type == 0 and mo.mat_index == -1 and mo.amount_left > 0 then
            local held = false
            for _, c in ipairs(mo.item_conditions) do
                if boulder_hold(c) then held = true break end
            end
            if not held and (mo.status.active or mo.frequency == df.workquota_frequency_type.OneTime) then
                n, no = n + mo.amount_left, no + 1
            end
        end
    end
    local link = df.global.world.jobs.list.next
    local guard = 0
    while link and guard < 100000 do
        guard = guard + 1
        local j = link.item
        if j and j.order_id >= 0 and STONE_JOBS[j.job_type] and j.mat_index == -1 then
            local has = false
            for _, ji in ipairs(j.items) do
                if ji.item and ji.item:getType() == df.item_type.BOULDER then has = true break end
            end
            if not has then n, nj = n + 1, nj + 1 end
        end
        link = link.next
    end
    return n, no, nj
end

-- hold (true) or release (false) one kept order; true if it changed
local function stone_hold(mo, hold)
    local idx
    for i, c in ipairs(mo.item_conditions) do
        if is_stone_hold(c) then idx = i end
    end
    if hold and not idx then
        local c = df.manager_order_condition_item:new()
        c.compare_type = df.logic_condition_type.AtLeast
        c.compare_val = HOLD_VAL
        c.item_type = df.item_type.BOULDER
        c.item_subtype = -1
        c.mat_type, c.mat_index = -1, -1
        c.metal_ore, c.min_dimension, c.reaction_id = -1, -1, -1
        c.has_tool_use, c.dye_color = -1, -1
        mo.item_conditions:insert('#', c)
        mo.status.active = false
        mo.status.validated = false
        return true
    elseif not hold and idx then
        mo.item_conditions[idx]:delete()
        mo.item_conditions:erase(idx)
        mo.status.validated = false
        return true
    end
    return false
end

QUARRY_KIND = 'stockpile-s'
QUARRY_WAIT = 7
QUARRY_EVERY = 14
QUARRY_YIELD = 11      -- boulders from one 5x9 room (45 tiles x 1/4)
QUARRY_PER_ORDER = 2   -- boulders wanted per short stone order
QUARRY_MAX_ROOMS = 3

-- how many stone storerooms one quarry order buys for n short orders
function quarry_rooms(n)
    local want = math.ceil(n * QUARRY_PER_ORDER / QUARRY_YIELD)
    return math.max(1, math.min(QUARRY_MAX_ROOMS, want))
end

-- one item condition judged from a count of the fort's items, the way DF
-- counts them: forbidden items skipped (built-in ones are kept forbidden
-- above), and furniture set in place too (Chantedink: 325 slabs set as
-- memorials, 5 loose, and DF ran the keep-10 slab order); nil if the type
-- can't be counted
function cond_holds(c)
    local tname = df.item_type[c.item_type]
    if not tname or not df.items_other_id[tname] then return nil end
    local n = 0
    for _, it in ipairs(df.global.world.items.other[tname]) do
        local f = it.flags
        if not (f.forbid or f.removed or f.garbage_collect or f.trader or f.in_building)
                and (c.item_subtype < 0 or it:getSubtype() == c.item_subtype)
                and (c.mat_type < 0 or (it:getMaterial() == c.mat_type
                    and (c.mat_index < 0 or it:getMaterialIndex() == c.mat_index))) then
            n = n + it:getStackSize()
        end
    end
    local t, v = df.logic_condition_type, c.compare_val
    if c.compare_type == t.AtLeast then return n >= v
    elseif c.compare_type == t.AtMost then return n <= v
    elseif c.compare_type == t.GreaterThan then return n > v
    elseif c.compare_type == t.LessThan then return n < v
    elseif c.compare_type == t.Exactly then return n == v
    elseif c.compare_type == t.Not then return n ~= v end
end

-- a held stone order that DF would run but for the hold (its stock is short)
function held_but_short(mo)
    local held = false
    for _, c in ipairs(mo.item_conditions) do
        if is_stone_hold(c) then held = true
        elseif cond_holds(c) == false then return false end
    end
    return held
end

-- which short held orders the stone in reach can feed: each released order
-- posts up to its amount in jobs of one boulder each, and releasing all
-- short orders at once for ~12 fresh boulders cancelled 31 jobs (Chantedink
-- 258, the stone storeroom's yield). Slabs and coffins go first (ghosts,
-- owner Q3), then library order; the first always goes. cands: {name, mo,
-- n}; returns the chosen ones and how many wait
function plan_release(cands, plain)
    table.sort(cands, function(a, b)
        local pa, pb = STONE_FIRST[a.name] or 99, STONE_FIRST[b.name] or 99
        if pa ~= pb then return pa < pb end
        return a.n < b.n
    end)
    -- each chosen order gets r.share jobs' worth of stone: the caller trims
    -- its amount_left to that (run 205: the owner's Daily coffin order,
    -- amount 10, was released for 5 boulders and 8 jobs cancelled)
    local chosen, budget = {}, plain
    for _, r in ipairs(cands) do
        local left = math.max(1, r.mo.amount_left)
        local share = math.min(left, budget)
        if #chosen == 0 and share < 1 then share = 1 end
        if share >= 1 then
            r.share = share
            chosen[#chosen + 1] = r
            budget = budget - share
        end
    end
    return chosen, #cands - #chosen
end

-- order a stone storeroom when short stone orders have waited long enough;
-- returns a note for the status line
local function quarry_check(data, today, plain, short)
    data.quarry = data.quarry or {}
    local q = data.quarry
    if plain >= RELEASE_AT or #short == 0 then
        q.since = nil
        return ''
    end
    if not q.since or today < q.since then q.since = today end
    local okb, B = pcall(reqscript, 'dfai-build')
    if not okb or not B.pending then return '; no dfai-build for a quarry' end
    -- a memorial hall brings stone only once it is being dug: one still
    -- looking for a site held the quarry for good (run 255: 16 stone orders
    -- held while the memorial order searched the same full levels)
    local memorial_digs = B.digging and B.digging('memorial') or (not B.digging and B.pending('memorial'))
    if B.pending(QUARRY_KIND) or memorial_digs then
        return '; a dug room on order will bring stone'
    end
    if today - q.since < QUARRY_WAIT then
        return ('; %d short, a stone storeroom is dug if still short in %d day(s)'):format(#short, QUARRY_WAIT - (today - q.since))
    end
    if q.at and today >= q.at and today - q.at < QUARRY_EVERY then
        return ('; %d short, next stone storeroom in %d day(s)'):format(#short, QUARRY_EVERY - (today - q.at))
    end
    local rooms = quarry_rooms(#short)
    dfhack.run_command_silent('dfai-build', 'new', QUARRY_KIND, tostring(rooms))
    q.at, q.n = today, (q.n or 0) + rooms
    print(('[dfai-standing-orders] no plain stone for %d short stone order(s) (%s): %d stone storeroom(s) dug for their stone (~%d boulders)')
        :format(#short, table.concat(short, ', '), rooms, rooms * QUARRY_YIELD))
    return ('; ordered %d stone storeroom(s) for their stone'):format(rooms)
end

-- nil if the live order's conditions are the entry's, else what differs
function drift(e, mo)
    local want = {}
    for _, c in ipairs(e.order.item_conditions or {}) do
        local k = csig_entry(c)
        want[k] = (want[k] or 0) + 1
    end
    local extra = {}
    for _, c in ipairs(mo.item_conditions) do
        local k = not is_stone_hold(c) and csig_order(c)
        if not k then   -- the stone hold marker: not part of the entry
        elseif (want[k] or 0) > 0 then want[k] = want[k] - 1 else extra[#extra + 1] = cond_text(c) end
    end
    local missing = 0
    for _, v in pairs(want) do missing = missing + v end
    if missing == 0 and #extra == 0 then return nil end
    return ('%d condition(s) missing%s'):format(missing,
        #extra > 0 and ('; not in the library: ' .. table.concat(extra, ', ')) or '')
end

local function game_day()
    return df.global.cur_year * 336 + df.global.cur_year_tick // 1200
end

local function order_by_id(id)
    for _, mo in ipairs(df.global.world.manager_orders.all) do
        if mo.id == id then return mo end
    end
end

local function import_one(o)
    local copy = {}
    for k, v in pairs(o) do copy[k] = v end
    copy.id = 1
    copy.frequency = 'Daily'
    copy.amount_left = copy.amount_total
    copy.is_active = false
    copy.is_validated = false
    local name = 'dfai-standing-tmp'
    local path = dfhack.getDFPath() .. '/dfhack-config/orders/' .. name .. '.json'
    local f = assert(io.open(path, 'w'))
    f:write(json.encode({copy}))
    f:close()
    local before = df.global.world.manager_orders.manager_order_next_id
    local out, rc = dfhack.run_command_silent('orders', 'import', name)
    os.remove(path)
    local mo = order_by_id(before)
    if not mo then return nil, 'import failed: ' .. tostring(out):gsub('%s+$', '') end
    -- a condition DF/DFHack dropped would turn "keep 10" into "make 10 a day forever"
    if #mo.item_conditions ~= #(o.item_conditions or {}) then
        mo.frequency = df.workquota_frequency_type.OneTime
        mo.amount_left = 0
        return nil, 'conditions dropped on import; order zeroed'
    end
    return mo.id
end

-- DF's item conditions count items BUILT INTO constructions (walls, floors,
-- pillars made of bars, blocks or boulders) as stock, but they skip forbidden
-- items. Chantedink's only steel bar was the material of a constructed pillar,
-- so the steel gear orders' "AtLeast 1 steel bar" gate passed every day and
-- the forge took and cancelled ~117 jobs per 100k gamelog lines ("Needs N
-- steel bars"). Keep every built-in item of a type the library's conditions
-- count forbidden, so the gates count only stock a dwarf can use. (df-ai's
-- yearly unforbid leaves built-in items alone; a deconstructed item loses
-- the construction flag and is freed by that yearly pass.)
local function forbid_built_inputs()
    local types = {}
    for _, e in ipairs(entries()) do
        for _, c in ipairs(e.order.item_conditions or {}) do
            if c.item_type and df.items_other_id[c.item_type] then types[c.item_type] = true end
        end
    end
    local n, total = 0, 0
    for t in pairs(types) do
        for _, it in ipairs(df.global.world.items.other[df.items_other_id[t]]) do
            if it.flags.construction then
                total = total + 1
                if not it.flags.forbid then
                    it.flags.forbid = true
                    n = n + 1
                end
            end
        end
    end
    S.built = ('y%d d%d: %d built-in item(s) kept forbidden (%d new) so order gates count usable stock only'):format(
        df.global.cur_year, df.global.cur_year_tick // 1200, total, n)
    return n
end

function step()
    if not dfhack.isMapLoaded() or not dfhack.world.isFortressMode() then return end
    forbid_built_inputs()
    local data = dfhack.persistent.getSiteData(KEY, {ids = {}})
    data.ids = data.ids or {}
    local live = {}
    for _, mo in ipairs(df.global.world.manager_orders.all) do
        if mo.frequency ~= df.workquota_frequency_type.OneTime then live[sig_of_order(mo)] = mo.id end
    end
    local added, adopted, kept, restored, resynced = {}, 0, 0, {}, {}
    data.resync = data.resync or {}
    S.skipped = {}
    S.drifting = {}
    local today = game_day()
    local plain = plain_stone_free()
    -- releases and re-holds work on the stone nobody else is owed
    local promised = stone_promised()
    local avail = math.max(0, plain - promised)
    local held, freed, waiting, short, release = {}, {}, 0, {}, {}
    -- the bone count is a side check: an error in it must not stop the
    -- daily upkeep of every other standing order (bones = nil: left as is)
    local okb, bones, refused = pcall(bones_free)
    if not okb then
        S.bone_err = tostring(bones)
        bones, refused = nil, nil
    end
    local bone_held, bone_freed = {}, {}
    local okd, dyes = pcall(dyes_free)
    if not okd then
        S.dye = 'dye count failed (' .. tostring(dyes) .. '); dye orders left as they were'
        dyes = nil
    elseif not dyes then
        S.dye = 'dye count ran out of time; dye orders left as they were'
    end
    local dye_held, dye_freed = {}, {}
    local brew = {}   -- kind -> free brewables in reach (nil: left as is)
    for _, kind in ipairs({'PLANT', 'PLANT_GROWTH'}) do
        local okb2, nb = pcall(brewables_free, kind)
        if okb2 then brew[kind] = nb end
    end
    local brew_held, brew_freed = {}, {}
    local okt, threads = pcall(threads_free)
    if not okt then
        S.thread = 'thread count failed (' .. tostring(threads) .. '); weave orders left as they were'
        threads = nil
    elseif not threads then
        S.thread = 'thread count ran out of time; weave orders left as they were'
    end
    local thread_held, thread_freed = {}, {}
    local okg, gems = pcall(roughs_free)
    if not okg then
        S.gem = 'rough gem count failed (' .. tostring(gems) .. '); gem orders left as they were'
        gems = nil
    elseif not gems then
        S.gem = 'rough gem count ran out of time; gem orders left as they were'
    end
    local gem_held, gem_freed = {}, {}
    local oko, ore_free, ore_busy = pcall(ores_free)
    if not oko then
        S.ore = 'ore count failed (' .. tostring(ore_free) .. '); smelt orders left as they were'
        ore_free = nil
    elseif not ore_free then
        S.ore = 'ore count ran out of time; smelt orders left as they were'
    end
    local ore_held, ore_freed, ore_waiting = {}, {}, 0
    local flux_free, flux_busy
    if ore_free then flux_free, flux_busy = flux_count(ore_free, ore_busy) end
    local flux_held, flux_freed, flux_waiting = {}, {}, 0
    local okw, logs, logs_busy = pcall(logs_free)
    if not okw then
        S.wood = 'log count failed (' .. tostring(logs) .. '); wood orders left as they were'
        logs = nil
    elseif not logs then
        S.wood = 'log count ran out of time; wood orders left as they were'
    end
    local wood_held, wood_freed, wood_waiting = {}, {}, 0
    for _, e in ipairs(entries()) do
        local id = data.ids[e.name]
        local mo = id and order_by_id(id)
        if mo then
            kept = kept + 1
            -- an order is the owner's as written: put back a material another
            -- script changed (dfai-armory once moved "steel spears" to iron,
            -- and the keep-10-steel condition then forged iron every day)
            local mt, mx = mat_of(e.order.material)
            if mt and mx >= 0 and (mo.mat_type ~= mt or mo.mat_index ~= mx) then
                mo.mat_type, mo.mat_index = mt, mx
                restored[#restored + 1] = e.name
            end
            -- the amount as written too: full-kit gear orders post ONE job per
            -- daily check (their gate covers one kit); a live copy imported
            -- with the old amount 10 let 44 jobs go out for 14 steel bars
            local want = e.order.amount_total
            if want and want > 0 and mo.amount_total ~= want then
                mo.amount_total = want
                if mo.amount_left > want then mo.amount_left = want end
                restored[#restored + 1] = e.name .. ' (amount ' .. want .. ')'
            end
            -- conditions as written: retire a changed order and import it anew
            local why = drift(e, mo)
            local r = data.resync[e.name] or {}
            if why and (r.hold or -1) > today then
                S.drifting[#S.drifting + 1] = e.name .. ': ' .. why .. ' (left alone: another system keeps editing it)'
            elseif why then
                local nid, err = import_one(e.order)
                if nid then
                    mo.frequency = df.workquota_frequency_type.OneTime
                    mo.amount_left = 0
                    data.ids[e.name] = nid
                    resynced[#resynced + 1] = e.name .. ' (' .. why .. ')'
                    if r.last and today - r.last <= 7 then r.hold = today + 28 end
                    r.last = today
                    data.resync[e.name] = r
                    local fresh = order_by_id(nid)
                    local still = fresh and drift(e, fresh)
                    if still then   -- the library entry can't be matched: never loop on it
                        r.hold = today + 100000
                        S.drifting[#S.drifting + 1] = e.name .. ': imported copy differs too: ' .. still
                    end
                else
                    S.skipped[#S.skipped + 1] = e.name .. ' (re-import: ' .. err .. ')'
                end
            end
            local cur = order_by_id(data.ids[e.name])
            if cur and needs_plain_stone(e.order) then
                -- hold at 0, release at RELEASE_AT: one fresh boulder would
                -- wake all 16 orders and every forge but one would cancel
                if plain == 0 and stone_hold(cur, true) then held[#held + 1] = e.name end
                -- an idle order that would post more jobs than there is stone
                -- (DF refills a Daily order to its full amount each period)
                -- is held too, so the release below trims it to its share;
                -- not within 2 days of its last release (no hold/release flip)
                local rel = data.released and data.released[e.name]
                if plain > 0 and not cur.status.active and cur.amount_left > avail
                        and not (rel and today - rel >= 0 and today - rel < 2) then
                    stone_hold(cur, true)
                end
                local is_short = held_but_short(cur)
                if avail >= RELEASE_AT and is_short then
                    release[#release + 1] = {name = e.name, mo = cur, n = #release}
                end
                if is_short then short[#short + 1] = e.name end
            end
            if cur and bones and needs_bone(e.order) then
                if bones <= BONE_HOLD_AT and stone_hold(cur, true) then
                    bone_held[#bone_held + 1] = e.name
                elseif bones >= BONE_RELEASE_AT and stone_hold(cur, false) then
                    bone_freed[#bone_freed + 1] = e.name
                end
            end
            if cur and dyes and needs_dye(e.order) then
                if dyes <= DYE_HOLD_AT and stone_hold(cur, true) then
                    dye_held[#dye_held + 1] = e.name
                elseif dyes >= DYE_RELEASE_AT and stone_hold(cur, false) then
                    dye_freed[#dye_freed + 1] = e.name
                end
            end
            local bk = cur and brews_from(e.order)
            local nb = bk and brew[bk]
            if nb then
                if nb <= BREW_HOLD_AT and stone_hold(cur, true) then
                    brew_held[#brew_held + 1] = ('%s (%d in reach)'):format(e.name, nb)
                elseif nb >= BREW_RELEASE_AT and stone_hold(cur, false) then
                    brew_freed[#brew_freed + 1] = ('%s (%d in reach)'):format(e.name, nb)
                end
            end
            local tk = cur and threads and weaves_from(e.order)
            if tk then
                local nt = threads[tk]
                if nt <= THREAD_HOLD_AT and stone_hold(cur, true) then
                    thread_held[#thread_held + 1] = ('%s (%d whole %s thread free)'):format(e.name, nt, tk)
                elseif nt >= THREAD_RELEASE_AT and stone_hold(cur, false) then
                    thread_freed[#thread_freed + 1] = ('%s (%d whole %s thread free)'):format(e.name, nt, tk)
                end
            end
            if cur and gems and cuts_gems(e.order) then
                if gems <= GEM_HOLD_AT and stone_hold(cur, true) then
                    gem_held[#gem_held + 1] = e.name
                elseif gems >= GEM_RELEASE_AT and stone_hold(cur, false) then
                    gem_freed[#gem_freed + 1] = e.name
                end
            end
            local omx, oneed
            if cur and ore_free then omx, oneed = ore_gate(e.order) end
            if omx then
                -- hold while the ore in reach (plus what jobs already hold)
                -- can't meet the order's own gate; release once it can
                local have, busy = ore_free[omx] or 0, ore_busy[omx] or 0
                if have + busy < oneed and stone_hold(cur, true) then
                    ore_held[#ore_held + 1] = ('%s (%d in reach, gate %d)'):format(e.name, have, oneed)
                elseif have >= oneed and stone_hold(cur, false) then
                    ore_freed[#ore_freed + 1] = ('%s (%d in reach)'):format(e.name, have)
                end
                for _, c in ipairs(cur.item_conditions) do
                    if is_stone_hold(c) then ore_waiting = ore_waiting + 1 end
                end
            end
            local fneed = cur and flux_free and flux_gate(e.order)
            if fneed then
                -- the same hold for the flux gate of pig iron and steel
                if flux_free + flux_busy < fneed and stone_hold(cur, true) then
                    flux_held[#flux_held + 1] = ('%s (%d in reach, gate %d)'):format(e.name, flux_free, fneed)
                elseif flux_free >= fneed and stone_hold(cur, false) then
                    flux_freed[#flux_freed + 1] = ('%s (%d in reach)'):format(e.name, flux_free)
                end
                for _, c in ipairs(cur.item_conditions) do
                    if is_stone_hold(c) then flux_waiting = flux_waiting + 1 end
                end
            end
            local wneed = cur and logs and wood_gate(e.order)
            if wneed then
                -- hold while the logs in reach can't meet the order's own gate
                if logs + logs_busy < wneed and stone_hold(cur, true) then
                    wood_held[#wood_held + 1] = ('%s (%d in reach, gate %d)'):format(e.name, logs, wneed)
                elseif logs >= wneed and stone_hold(cur, false) then
                    wood_freed[#wood_freed + 1] = ('%s (%d in reach)'):format(e.name, logs)
                end
                for _, c in ipairs(cur.item_conditions) do
                    if is_stone_hold(c) then wood_waiting = wood_waiting + 1 end
                end
            end
        else
            local why = unusable(e.order)
            if why then
                S.skipped[#S.skipped + 1] = e.name .. ' (' .. why .. ')'
                data.ids[e.name] = nil
            else
                local have = live[sig_of_entry(e.order)]
                if have then
                    data.ids[e.name] = have
                    adopted = adopted + 1
                else
                    local nid, err = import_one(e.order)
                    if nid then
                        data.ids[e.name] = nid
                        added[#added + 1] = e.name
                    else
                        S.skipped[#S.skipped + 1] = e.name .. ' (' .. err .. ')'
                    end
                end
            end
        end
    end
    local chosen, deferred = plan_release(release, avail)
    data.released = data.released or {}
    for _, r in ipairs(chosen) do
        if stone_hold(r.mo, false) then
            local trimmed = ''
            if r.share and r.mo.amount_left > r.share then
                trimmed = (' (%d -> %d)'):format(r.mo.amount_left, r.share)
                r.mo.amount_left = r.share
            end
            freed[#freed + 1] = r.name .. trimmed
            data.released[r.name] = today
        end
    end
    for _, e in ipairs(entries()) do
        local cur = data.ids[e.name] and order_by_id(data.ids[e.name])
        if cur and needs_plain_stone(e.order) then
            for _, c in ipairs(cur.item_conditions) do
                if is_stone_hold(c) then waiting = waiting + 1 end
            end
        end
    end
    if #freed > 0 then
        S.release = ('y%d d%d: %d plain boulder(s) not owed to other orders: released %s%s'):format(df.global.cur_year,
            df.global.cur_year_tick // 1200, avail, table.concat(freed, ', '),
            deferred > 0 and ('; %d short order(s) wait for more stone'):format(deferred) or '')
    end
    local qnote = quarry_check(data, today, avail, short)
    S.stone = ('y%d d%d: %d plain stone boulder(s) free in reach, %d owed to other stone orders/jobs; %d stone order(s) waiting for stone'):format(
        df.global.cur_year, df.global.cur_year_tick // 1200, plain, promised, waiting) .. qnote
    if bones then
        S.bone = ('y%d d%d: %d free bone(s) in reach the crafters will carve, %d they refuse (sapient/own race); bone orders hold at %d or fewer, release at %d'):format(
            df.global.cur_year, df.global.cur_year_tick // 1200, bones, refused, BONE_HOLD_AT, BONE_RELEASE_AT)
    else
        S.bone = S.bone_err and ('bone count failed (' .. S.bone_err .. '); bone orders left as they were')
            or 'bone count ran out of time; bone orders left as they were'
    end
    S.bone_err = nil
    if dyes then
        S.dye = ('y%d d%d: %d dye(s) a dyer can take (in reach, not in a busy barrel or on a workshop); dye orders hold at %d or fewer, release at %d'):format(
            df.global.cur_year, df.global.cur_year_tick // 1200, dyes, DYE_HOLD_AT, DYE_RELEASE_AT)
    end
    if #dye_held > 0 then print(('[dfai-standing-orders] only %d takeable dye(s), holding: %s'):format(dyes, table.concat(dye_held, ', '))) end
    if #dye_freed > 0 then print(('[dfai-standing-orders] %d takeable dye(s) again, released: %s'):format(dyes, table.concat(dye_freed, ', '))) end
    S.brew = ('y%d d%d: brewable plants %s, fruit/leaves %s in reach; brew orders hold at %d or fewer, release at %d'):format(
        df.global.cur_year, df.global.cur_year_tick // 1200, tostring(brew.PLANT or '?'), tostring(brew.PLANT_GROWTH or '?'),
        BREW_HOLD_AT, BREW_RELEASE_AT)
    if #brew_held > 0 then print('[dfai-standing-orders] nothing to brew in reach, holding: ' .. table.concat(brew_held, ', ')) end
    if #brew_freed > 0 then print('[dfai-standing-orders] brewables in reach again, released: ' .. table.concat(brew_freed, ', ')) end
    if threads then
        S.thread = ('y%d d%d: whole thread a weaver can take (not hospital-reserved, not in chests): plant %d, silk %d, yarn %d; weave orders hold at %d or fewer, release at %d'):format(
            df.global.cur_year, df.global.cur_year_tick // 1200, threads.plant, threads.silk, threads.yarn,
            THREAD_HOLD_AT, THREAD_RELEASE_AT)
    end
    if #thread_held > 0 then print('[dfai-standing-orders] too little thread to weave, holding: ' .. table.concat(thread_held, ', ')) end
    if #thread_freed > 0 then print('[dfai-standing-orders] thread to weave again, released: ' .. table.concat(thread_freed, ', ')) end
    if gems then
        S.gem = ('y%d d%d: %d rough gem(s) a gem cutter can take; gem orders hold at %d or fewer, release at %d'):format(
            df.global.cur_year, df.global.cur_year_tick // 1200, gems, GEM_HOLD_AT, GEM_RELEASE_AT)
    end
    if #gem_held > 0 then print('[dfai-standing-orders] no rough gems in reach, holding: ' .. table.concat(gem_held, ', ')) end
    if #gem_freed > 0 then print(('[dfai-standing-orders] %d rough gem(s) in reach again, released: %s'):format(gems, table.concat(gem_freed, ', '))) end
    if ore_free then
        S.ore = ('y%d d%d: %d smelt order(s) held: their ore in reach is short of their own gate (DF counts unreachable ore too)'):format(
            df.global.cur_year, df.global.cur_year_tick // 1200, ore_waiting)
    end
    if #ore_held > 0 then print('[dfai-standing-orders] ore out of reach, holding: ' .. table.concat(ore_held, ', ')) end
    if #ore_freed > 0 then print('[dfai-standing-orders] ore in reach again, released: ' .. table.concat(ore_freed, ', ')) end
    if flux_free then
        local fgate = 0
        for _, e in ipairs(entries()) do fgate = math.max(fgate, flux_gate(e.order) or 0) end
        local okr, rnote = true, ''
        if fgate > 0 then okr, rnote = pcall(flux_reserve, data, ore_free, flux_free, flux_waiting, fgate) end
        if not okr then rnote = '; flux reservation failed: ' .. tostring(rnote) end
        if fgate > 0 then
            local okq, qnote = pcall(flux_quarry, data, today, flux_free + flux_busy, flux_waiting, fgate)
            rnote = (rnote or '') .. (okq and qnote or ('; flux quarry check failed: ' .. tostring(qnote)))
        end
        S.flux = ('y%d d%d: %d flux boulder(s) free in reach, %d in jobs; %d pig iron/steel order(s) held (DF counts unreachable flux too)'):format(
            df.global.cur_year, df.global.cur_year_tick // 1200, flux_free, flux_busy, flux_waiting) .. (rnote or '')
    end
    if #flux_held > 0 then print('[dfai-standing-orders] flux out of reach, holding: ' .. table.concat(flux_held, ', ')) end
    if #flux_freed > 0 then print('[dfai-standing-orders] flux in reach again, released: ' .. table.concat(flux_freed, ', ')) end
    if logs then
        S.wood = ('y%d d%d: %d log(s) free in reach, %d in jobs; %d wood order(s) held (DF counts unreachable logs too)'):format(
            df.global.cur_year, df.global.cur_year_tick // 1200, logs, logs_busy, wood_waiting)
    end
    if #wood_held > 0 then print('[dfai-standing-orders] logs out of reach, holding: ' .. table.concat(wood_held, ', ')) end
    if #wood_freed > 0 then print('[dfai-standing-orders] logs in reach again, released: ' .. table.concat(wood_freed, ', ')) end
    if #bone_held > 0 then print(('[dfai-standing-orders] only %d carvable bone(s) in reach (%d refused), holding: %s'):format(bones, refused, table.concat(bone_held, ', '))) end
    if #bone_freed > 0 then print(('[dfai-standing-orders] %d carvable bone(s) in reach again, released: %s'):format(bones, table.concat(bone_freed, ', '))) end
    if #held > 0 then print('[dfai-standing-orders] no plain stone in reach, holding: ' .. table.concat(held, ', ')) end
    if #freed > 0 then print('[dfai-standing-orders] plain stone in reach again, released: ' .. table.concat(freed, ', ')) end
    dfhack.persistent.saveSiteData(KEY, data)
    S.last = ('y%d d%d: %d kept, %d adopted, %d added, %d skipped'):format(df.global.cur_year,
        df.global.cur_year_tick // 1200, kept, adopted, #added, #S.skipped)
    if #restored > 0 then
        S.restored = ('y%d d%d: %s'):format(df.global.cur_year, df.global.cur_year_tick // 1200, table.concat(restored, ', '))
        print('[dfai-standing-orders] material restored: ' .. table.concat(restored, ', '))
    end
    if #resynced > 0 then
        S.resynced = ('y%d d%d: %s'):format(df.global.cur_year, df.global.cur_year_tick // 1200, table.concat(resynced, '; '))
        print('[dfai-standing-orders] conditions restored (re-imported): ' .. table.concat(resynced, '; '))
    end
    if #added > 0 or #resynced > 0 then
        if #added > 0 then print('[dfai-standing-orders] added: ' .. table.concat(added, ', ')) end
        dfhack.run_command_silent('orders', 'sort')
    end
end

local function guarded()
    local ok, e = pcall(step)
    if not ok then S.last = 'error: ' .. tostring(e) end
end

if dfhack_flags.module then return end

local args = {...}
local cmd = args[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', guarded)
    print('dfai-standing-orders: running daily')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    print('dfai-standing-orders: stopped')
elseif cmd == 'now' then
    dfhack.timeout(1, 'ticks', guarded)
    print('dfai-standing-orders: queued for the next tick; run status')
elseif cmd == 'status' then
    print('last: ' .. tostring(S.last))
    if S.built then print('built-in inputs: ' .. S.built) end
    if S.stone then print('stone: ' .. S.stone) end
    if S.release then print('last release: ' .. S.release) end
    if S.bone then print('bone: ' .. S.bone) end
    if S.dye then print('dye: ' .. S.dye) end
    if S.brew then print('brew: ' .. S.brew) end
    if S.thread then print('thread: ' .. S.thread) end
    if S.gem then print('gem: ' .. S.gem) end
    if S.ore then print('ore: ' .. S.ore) end
    if S.flux then print('flux: ' .. S.flux) end
    if S.wood then print('wood: ' .. S.wood) end
    local data = dfhack.persistent.getSiteData(KEY, {ids = {}})
    local n = 0
    for _, e in ipairs(entries()) do
        local id = (data.ids or {})[e.name]
        local mo = id and order_by_id(id)
        if mo then n = n + 1 end
    end
    print(('%d of %d standing orders present'):format(n, #entries()))
    for _, s in ipairs(S.skipped or {}) do print('  skipped: ' .. s) end
    if S.restored then print('  last material restore: ' .. S.restored) end
    if S.resynced then print('  last condition restore: ' .. S.resynced) end
    for _, s in ipairs(S.drifting or {}) do print('  drifting: ' .. s) end
elseif cmd == 'stone' then   -- dry run: plain stone in reach, held stone orders
    -- (stone N: which short orders N plain boulders would release)
    local data = dfhack.persistent.getSiteData(KEY, {ids = {}})
    local plain = plain_stone_free()
    local promised, po, pj = stone_promised()
    print(('%d plain stone boulder(s) free in reach; %d owed to other stone orders (%d orders, %d posted jobs)'):format(
        plain, promised, po, pj))
    local cands = {}
    for _, e in ipairs(entries()) do
        local id = (data.ids or {})[e.name]
        local mo = id and order_by_id(id)
        if mo and needs_plain_stone(e.order) then
            local h = false
            for _, c in ipairs(mo.item_conditions) do if is_stone_hold(c) then h = true end end
            local s = held_but_short(mo)
            if s then cands[#cands + 1] = {name = e.name, mo = mo, n = #cands} end
            print(('  %s (#%d): %s, active %s%s'):format(e.name, id, h and 'held' or 'free', tostring(mo.status.active),
                s and ', short (its gates pass)' or ''))
        end
    end
    local pretend = tonumber(args[2]) or math.max(0, plain - promised)
    if pretend >= RELEASE_AT then
        local chosen, deferred = plan_release(cands, pretend)
        local names = {}
        for _, r in ipairs(chosen) do names[#names + 1] = ('%s x%d'):format(r.name, r.share or 0) end
        print(('with %d plain boulder(s): release %s; %d short order(s) wait'):format(pretend,
            #names > 0 and table.concat(names, ', ') or 'nothing', deferred))
    else
        print(('with %d plain boulder(s): nothing released (needs %d)'):format(pretend, RELEASE_AT))
    end
elseif cmd == 'dyes' then   -- dry run: takeable dyes, dye orders held or not
    local data = dfhack.persistent.getSiteData(KEY, {ids = {}})
    local n = dyes_free()
    if not n then print('dye count ran out of time') return end
    print(('%d dye(s) a dyer can take; hold at <= %d, release at >= %d'):format(n, DYE_HOLD_AT, DYE_RELEASE_AT))
    for _, e in ipairs(entries()) do
        local id = (data.ids or {})[e.name]
        local mo = id and order_by_id(id)
        if mo and needs_dye(e.order) then
            local h = false
            for _, c in ipairs(mo.item_conditions) do if is_stone_hold(c) then h = true end end
            print(('  %s (#%d): %s, active %s; would be %s'):format(e.name, id, h and 'held' or 'free',
                tostring(mo.status.active), n <= DYE_HOLD_AT and 'held' or (n >= DYE_RELEASE_AT and 'free' or 'left as is')))
        end
    end
elseif cmd == 'bones' then   -- dry run: carvable bones in reach, bone orders held or not
    local data = dfhack.persistent.getSiteData(KEY, {ids = {}})
    local n, refused = bones_free()
    if not n then print('bone count ran out of time') return end
    print(('%d free bone(s) in reach the crafters will carve, %d they refuse; hold at <= %d, release at >= %d'):format(
        n, refused, BONE_HOLD_AT, BONE_RELEASE_AT))
    for _, e in ipairs(entries()) do
        local id = (data.ids or {})[e.name]
        local mo = id and order_by_id(id)
        if mo and needs_bone(e.order) then
            local h = false
            for _, c in ipairs(mo.item_conditions) do if is_stone_hold(c) then h = true end end
            print(('  %s (#%d): %s, active %s; would be %s'):format(e.name, id, h and 'held' or 'free',
                tostring(mo.status.active), n <= BONE_HOLD_AT and 'held' or (n >= BONE_RELEASE_AT and 'free' or 'left as is')))
        end
    end
elseif cmd == 'ores' then   -- dry run: ore in reach per smelt order vs its gate
    local data = dfhack.persistent.getSiteData(KEY, {ids = {}})
    local free, busy = ores_free()
    if not free then print('ore count ran out of time') return end
    for _, e in ipairs(entries()) do
        local id = (data.ids or {})[e.name]
        local mo = id and order_by_id(id)
        local mx, need = ore_gate(e.order)
        if mo and mx then
            local h = false
            for _, c in ipairs(mo.item_conditions) do if is_stone_hold(c) then h = true end end
            local have, b = free[mx] or 0, busy[mx] or 0
            print(('  %s (#%d): %d in reach, %d in jobs, gate %d; %s, active %s; would be %s'):format(e.name, id, have, b, need,
                h and 'held' or 'free', tostring(mo.status.active),
                have + b < need and 'held' or (have >= need and 'free' or 'left as is')))
        end
    end
elseif cmd == 'threads' then   -- dry run: weavable thread per kind, weave orders held or not
    local data = dfhack.persistent.getSiteData(KEY, {ids = {}})
    local n = threads_free()
    if not n then print('thread count ran out of time') return end
    print(('whole thread a weaver can take: plant %d, silk %d, yarn %d; hold at <= %d, release at >= %d'):format(
        n.plant, n.silk, n.yarn, THREAD_HOLD_AT, THREAD_RELEASE_AT))
    for _, e in ipairs(entries()) do
        local id = (data.ids or {})[e.name]
        local mo = id and order_by_id(id)
        local tk = weaves_from(e.order)
        if mo and tk then
            local h = false
            for _, c in ipairs(mo.item_conditions) do if is_stone_hold(c) then h = true end end
            print(('  %s (#%d): %s, active %s; would be %s'):format(e.name, id, h and 'held' or 'free',
                tostring(mo.status.active), n[tk] <= THREAD_HOLD_AT and 'held' or (n[tk] >= THREAD_RELEASE_AT and 'free' or 'left as is')))
        end
    end
elseif cmd == 'gems' then   -- dry run: rough gems in reach, gem orders held or not
    local data = dfhack.persistent.getSiteData(KEY, {ids = {}})
    local n = roughs_free()
    if not n then print('rough gem count ran out of time') return end
    print(('%d rough gem(s) a gem cutter can take; hold at <= %d, release at >= %d'):format(n, GEM_HOLD_AT, GEM_RELEASE_AT))
    for _, e in ipairs(entries()) do
        local id = (data.ids or {})[e.name]
        local mo = id and order_by_id(id)
        if mo and cuts_gems(e.order) then
            local h = false
            for _, c in ipairs(mo.item_conditions) do if is_stone_hold(c) then h = true end end
            print(('  %s (#%d): %s, active %s; would be %s'):format(e.name, id, h and 'held' or 'free',
                tostring(mo.status.active), n <= GEM_HOLD_AT and 'held' or (n >= GEM_RELEASE_AT and 'free' or 'left as is')))
        end
    end
elseif cmd == 'drift' then   -- dry run: which kept orders differ from the library
    local data = dfhack.persistent.getSiteData(KEY, {ids = {}})
    local n = 0
    for _, e in ipairs(entries()) do
        local id = (data.ids or {})[e.name]
        local mo = id and order_by_id(id)
        local why = mo and drift(e, mo)
        if why then
            n = n + 1
            print(('  %s (#%d): %s'):format(e.name, id, why))
        end
    end
    print(('%d kept order(s) differ from the library'):format(n))
else
    print('usage: dfai-standing-orders start|now|status|drift|stone|bones|threads|gems|ores|stop')
end
