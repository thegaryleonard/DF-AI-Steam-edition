-- dfai-declutter: gets finished goods hauled out of cluttered workshops.
-- DF 53 keeps a workshop's products inside the building until a hauler
-- carries them to a stockpile, and a workshop holding 75+ items works 2x
-- slower, up to 10x at 275+ (wiki Clutter). In a big fort the haul jobs out
-- of workshops ("store item in bin/stockpile") are posted but lose out to
-- every other haul: run 171 found 13800 products in 29 workshops (a
-- tanner's held 3249 tanned skins) with 47 such jobs posted and 3 worked,
-- and 0 of the tanner's items left in 6400 ticks. Marking those jobs
-- "do now" got them worked (15-40 at a time) and 254 skins left the tanner
-- in ~7100 ticks. A dwarf still carries every item; nothing moves by itself.
-- Each pass marks the store jobs whose goods come out of a workshop or
-- furnace holding CLUTTER+ products, at most CAP marked at once (fullest
-- workshops first), so dumping and food hauls are never starved.
-- Refuse that has nowhere to go: butchers keep bones and hair inside until a
-- refuse pile that takes them has room, and DF posts no store job at all
-- while those piles are full (run 172: 17 bone/hair piles, 423 tiles, 0
-- free, 257 of them hair; 4 butchers held ~1760 bones and ~1290 hair). Plain
-- hair (not wool: corpse_flags.yarn) only makes thread for sutures and book
-- binding (wiki Hair; it can't be woven), so while every bone/hair pile is
-- full, surplus plain animal hair beyond a reserve is marked for the dump,
-- a few at a time (workshop clutter first, then the piles' own tiles), which
-- frees pile room for bones. Wool, bones and remains of people are never
-- marked. Needs an active garbage dump zone.
-- Food that has no use: when every food stockpile is full, DF posts no store
-- job for new food (run 174: 42 fat-taking piles, 1182 tiles, 0 free; 982
-- fat globs stuck in butchers), and a third of the piles' containers held
-- dye plants and bags of dye (34000 dye units against a need of 10) from
-- before the farm fix. On every full food pile (fewer than 2 free tiles),
-- large pots (stone, cheap) and then barrels (only while 20+ empty ones are
-- spare) whose WHOLE contents are dye, bags of dye or inedible dye plants
-- are marked for the dump, a few at a time, keeping a reserve of each. One hauler carries a
-- whole container with its contents to the dump (hand test: two pots with
-- 60 and 15 bags left in under 4600 ticks).
-- Inputs first: a product another workshop is waiting for is hurried out
-- whatever the clutter count. Run 210: 31 ash and 42 charcoal bars sat in
-- two wood furnaces (35-37 items each, under CLUTTER) with their store jobs
-- posted and never worked; the asheries' potash/lye jobs (BAR of ash) sat
-- unworked beside them for ~3 game months (0 potash completed since the
-- load) and the smelters' fuel stayed out of reach. Store jobs whose goods
-- match an item a waiting (unworked, unfilled) job at ANOTHER shop needs,
-- or coal while a fuel-burning furnace job waits, are marked first.
--   dfai-declutter start | stop | status | once | hair (dry run) | surplus (dry run)
--@module = true

local repeatUtil = require('repeat-util')
local utils = require('utils')
local KEY = 'dfai-declutter'
local CLUTTER = 75 -- held products at which a workshop slows down (wiki Clutter)
local CAP = 25 -- store jobs we keep marked at once
local EVERY = 600
local HAIR_RESERVE = 50 -- plain hair pieces always kept (suture thread, books)
local HAIR_CAP = 40 -- hair marked for the dump and not yet dumped, at most
local PILES_FULL = 5 -- bone/hair piles count as full below this many free tiles
local FOOD_FULL = 2 -- a food pile counts as full below this many free tiles
local SURPLUS_EVERY = 4 -- the surplus pass runs every 4th pass (~200 ms)
local SURPLUS_CAP = 6 -- food containers marked for the dump and not yet dumped
local DYE_KEEP = 500 -- dye units always kept (cloth dyeing)
local DYE_PLANT_KEEP = 100 -- dye plant units always kept
local SPARE_BARRELS = 20 -- barrels are dumped only while this many empty ones exist

state = state or {passes = 0, marked = 0, first = nil, last = 'not run yet'}

local STORE = {}
for _, n in ipairs({'StoreItemInBin', 'StoreItemInStockpile', 'StoreItemInBag', 'StoreItemInBarrel'}) do
    if df.job_type[n] then STORE[df.job_type[n]] = true end
end
local CONTAINER_ROLE = 6 -- the bin a StoreItemInBin job fills (items[0])

local function is_shop(b)
    local t = b:getType()
    return t == df.building_type.Workshop or t == df.building_type.Furnace
end

local function held(b)
    local n = 0
    for _, ci in ipairs(b.contained_items) do
        if ci.use_mode == 0 and not ci.item.flags.in_job then n = n + 1 end
    end
    return n
end

-- the goods a store job carries: its first item that is not the container
local function goods(j)
    for _, ji in ipairs(j.items) do
        if ji.role ~= CONTAINER_ROLE then return ji.item end
    end
end

local function nz(v)
    for i = 0, #v - 1 do if v[i] ~= 0 then return true end end
    return false
end

-- what waiting shop jobs need: {t, mt, mi, shop} per job item of every
-- workshop/furnace job nobody works yet that has no item attached, plus
-- whether a fuel-burning furnace job waits (coal wanted)
local MAGMA = {}
for _, n in ipairs({'MagmaSmelter', 'MagmaGlassFurnace', 'MagmaKiln', 'WoodFurnace'}) do
    if df.furnace_type[n] then MAGMA[df.furnace_type[n]] = true end
end
local function waiting_needs()
    local want, fuel = {}, false
    for _, j in utils.listpairs(df.global.world.jobs.list) do
        if not STORE[j.job_type] and #j.items == 0 and not dfhack.job.getWorker(j) then
            local b = dfhack.job.getHolder(j)
            if b and is_shop(b) then
                for _, ji in ipairs(j.job_items.elements) do
                    if ji.item_type >= 0 then
                        want[#want + 1] = {t = ji.item_type, mt = ji.mat_type, mi = ji.mat_index, shop = b.id}
                    end
                end
                if b:getType() == df.building_type.Furnace and not MAGMA[b.type] then fuel = true end
            end
        end
        if #want >= 200 then break end
    end
    return want, fuel
end

local function is_coal(it)
    if it:getType() ~= df.item_type.BAR then return false end
    local m = dfhack.matinfo.decode(it)
    return m ~= nil and (m:getToken() or ''):find('^COAL') ~= nil
end

local function wanted(it, shop, want, fuel)
    if fuel and is_coal(it) then return true end
    local t = it:getType()
    for _, w in ipairs(want) do
        if w.t == t and w.shop ~= shop and (w.mt == -1 or w.mt == it.mat_type) and (w.mi == -1 or w.mi == it.mat_index) then
            return true
        end
    end
    return false
end

-- free tiles over every stockpile that takes bones or hair
local function refuse_room()
    local free, piles = 0, 0
    for _, b in ipairs(df.global.world.buildings.other.STOCKPILE) do
        local st = b.settings
        if st.flags.refuse and (nz(st.refuse.bones) or nz(st.refuse.hair)) then
            piles = piles + 1
            for x = b.x1, b.x2 do for y = b.y1, b.y2 do
                if dfhack.buildings.containsTile(b, x, y) then
                    local _, occ = dfhack.maps.getTileFlags(xyz2pos(x, y, b.z))
                    if occ and not occ.item then free = free + 1 end
                end
            end end
        end
    end
    return free, piles
end

local function dump_zone()
    local ok, zones = pcall(function() return df.global.world.buildings.other.ZONE_DUMP end)
    if not ok then return false end
    for _, z in ipairs(zones) do
        if z.spec_sub_flag.active then return true end
    end
    return false
end

local intelligent = {}
local function person_race(race)
    if intelligent[race] == nil then
        local cr = df.creature_raw.find(race)
        local yes = race == df.global.plotinfo.race_id
        if cr then
            for _, c in ipairs(cr.caste) do
                if c.flags.CAN_LEARN or c.flags.CAN_SPEAK then yes = true end
            end
        end
        intelligent[race] = yes
    end
    return intelligent[race]
end

-- plain animal hair a hauler may take to the dump
local function plain_hair(it)
    local c = it.corpse_flags
    if not c.hair_wool or c.yarn then return false end
    local f = it.flags
    if f.in_job or f.forbid or f.owned or f.artifact or f.in_inventory or f.trader
        or f.construction or f.removed or f.garbage_collect or f.spider_web then return false end
    if it.hist_figure_id >= 0 or person_race(it.race) then return false end
    return true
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

-- Hair lying loose where the fort can't walk (the refuse chute's foot, a
-- sealed pit) is skipped entirely: it is already dumped or out of reach.
-- Same test as df-ai's Stocks::update_corpses, which takes the dump mark
-- off such corpse pieces once a game day: marking them here put it back
-- every pass (run 266: 5 hair pieces at the chute foot flipped 46 times in
-- 3 game months, "unmarked N corpse(s) the fort can't reach").
local function out_of_reach(it, fg)
    local f = it.flags
    return fg and f.on_ground and not f.in_inventory and not f.in_building
        and dfhack.maps.getWalkableGroup(it.pos) ~= fg
end

-- while every bone/hair pile is full: mark surplus plain hair for the dump
function hair_pass(dry)
    local free, piles = refuse_room()
    local r = {free = free, piles = piles, marked = 0, pending = 0, plain = 0}
    if piles == 0 then r.why = 'no pile takes bones or hair'; return r end
    if not dump_zone() then r.why = 'no garbage dump zone'; return r end
    local fg = fort_group()
    local cand = {}
    for _, it in ipairs(df.global.world.items.other.CORPSEPIECE) do
        if out_of_reach(it, fg) then
            -- skipped: see out_of_reach
        elseif plain_hair(it) or (it.flags.dump and it.corpse_flags.hair_wool and not it.corpse_flags.yarn) then
            if it.flags.dump then
                r.pending = r.pending + 1
            else
                r.plain = r.plain + 1
                local b = dfhack.items.getHolderBuilding(it)
                local score = 0
                if b and is_shop(b) then score = 2 elseif not b then score = 1 end
                cand[#cand + 1] = {it = it, s = score, id = it.id}
            end
        end
    end
    if free >= PILES_FULL then r.why = 'refuse piles have room'; return r end
    local room = math.min(HAIR_CAP - r.pending, r.plain - HAIR_RESERVE)
    if room <= 0 then
        r.why = r.pending >= HAIR_CAP and 'enough on the way to the dump' or 'only the reserve left'
        return r
    end
    table.sort(cand, function(a, b) if a.s ~= b.s then return a.s > b.s end return a.id < b.id end)
    for i = 1, math.min(room, #cand) do
        if not dry then cand[i].it.flags.dump = true end
        r.marked = r.marked + 1
    end
    return r
end

-- food stockpiles with fewer than FOOD_FULL free tiles: set of ids
local function full_food_piles()
    local full, n, piles = {}, 0, 0
    for _, b in ipairs(df.global.world.buildings.other.STOCKPILE) do
        if b.settings.flags.food then
            piles = piles + 1
            local free = 0
            for x = b.x1, b.x2 do for y = b.y1, b.y2 do
                if free < FOOD_FULL and dfhack.buildings.containsTile(b, x, y) then
                    local _, occ = dfhack.maps.getTileFlags(xyz2pos(x, y, b.z))
                    if occ and not occ.item then free = free + 1 end
                end
            end end
            if free < FOOD_FULL then full[b.id] = true; n = n + 1 end
        end
    end
    return full, n, piles
end

local function has_product(m, id)
    for _, r in ipairs(m.reaction_product.id) do
        if r.value == id then return true end
    end
    return false
end

-- plants whose only use is dye: millable into a dye, not edible, no drink
local dye_plant_cache
local function dye_plants()
    if dye_plant_cache then return dye_plant_cache end
    local set = {}
    for i, p in ipairs(df.global.world.raws.plants.all) do
        if p.flags.MILL then
            local defs = p.material_defs
            local mill = dfhack.matinfo.decode(defs.type[df.plant_material_def.mill], defs.idx[df.plant_material_def.mill])
            local basic = dfhack.matinfo.decode(defs.type[df.plant_material_def.basic_mat], defs.idx[df.plant_material_def.basic_mat])
            if mill and basic and mill.material.flags.IS_DYE
                and not basic.material.flags.EDIBLE_RAW and not basic.material.flags.EDIBLE_COOKED then
                local drink = false
                for _, m in ipairs(p.material) do
                    if has_product(m, 'DRINK_MAT') then drink = true end
                end
                if not drink then set[i] = basic.type end
            end
        end
    end
    dye_plant_cache = set
    return set
end

local dye_mat = {}
local function dye_powder(it)
    if it:getType() ~= df.item_type.POWDER_MISC then return false end
    local k = it:getMaterial() * 1000000 + it:getMaterialIndex()
    local v = dye_mat[k]
    if v == nil then
        local mi = dfhack.matinfo.decode(it)
        v = mi ~= nil and mi.material.flags.IS_DYE or false
        dye_mat[k] = v
    end
    return v
end

-- units of surplus in one item: kind 'dye' or 'plant', or nil
local function surplus_units(it, out)
    local t = it:getType()
    if dye_powder(it) then
        out.dye = out.dye + it.stack_size
        return true
    elseif t == df.item_type.PLANT then
        local dp = dye_plants()[it.mat_index]
        if dp and dp == it:getMaterial() then
            out.plant = out.plant + it.stack_size
            return true
        end
    elseif t == df.item_type.BAG then
        local inner = dfhack.items.getContainedItems(it)
        if #inner == 0 then return false end
        for _, x in ipairs(inner) do
            if not dye_powder(x) then return false end
            out.dye = out.dye + x.stack_size
        end
        return true
    end
    return false
end

local function container_ok(it)
    local f = it.flags
    if f.in_job or f.forbid or f.dump or f.owned or f.artifact or f.in_inventory or f.trader
        or f.construction or f.removed or f.garbage_collect or not f.on_ground then return false end
    return dfhack.items.getHolderBuilding(it) == nil
end

-- on full food piles: mark containers holding only surplus dye and dye
-- plants for the dump
function surplus_pass(dry)
    local full, nfull, piles = full_food_piles()
    local r = {full = nfull, piles = piles, marked = 0, pending = 0, dye = 0, plant = 0, units_dye = 0, units_plant = 0}
    if piles == 0 then r.why = 'no food pile'; return r end
    if nfull == 0 then r.why = 'food piles have room'; return r end
    if not dump_zone() then r.why = 'no garbage dump zone'; return r end
    -- totals of each surplus kind anywhere, for the reserve
    local total = {dye = 0, plant = 0}
    for _, it in ipairs(df.global.world.items.other.POWDER_MISC) do
        if dye_powder(it) then total.dye = total.dye + it.stack_size end
    end
    local dp = dye_plants()
    for _, it in ipairs(df.global.world.items.other.PLANT) do
        local m = dp[it.mat_index]
        if m and m == it:getMaterial() then total.plant = total.plant + it.stack_size end
    end
    r.units_dye, r.units_plant = total.dye, total.plant
    local spare_barrels = 0
    local cand = {}
    for _, it in ipairs(df.global.world.items.other.FOOD_STORAGE) do
        local inner = dfhack.items.getContainedItems(it)
        if it.flags.dump then
            if #inner > 0 then r.pending = r.pending + 1 end
        elseif #inner == 0 then
            if it:getType() == df.item_type.BARREL and not it.flags.in_job then spare_barrels = spare_barrels + 1 end
        elseif container_ok(it) then
            local pile = dfhack.buildings.findAtTile(it.pos)
            if not (pile and full[pile.id]) then goto next end
            local u = {dye = 0, plant = 0}
            local all = true
            for _, x in ipairs(inner) do
                if not surplus_units(x, u) then all = false; break end
            end
            if all then
                local pot = it:getType() ~= df.item_type.BARREL
                cand[#cand + 1] = {it = it, pot = pot, u = u, n = #inner, id = it.id}
            end
        end
        ::next::
    end
    r.cand = #cand
    local room = SURPLUS_CAP - r.pending
    if room <= 0 then r.why = 'enough on the way to the dump'; return r end
    table.sort(cand, function(a, b)
        if a.pot ~= b.pot then return a.pot end
        if a.n ~= b.n then return a.n > b.n end
        return a.id < b.id
    end)
    local left = {dye = total.dye, plant = total.plant}
    for _, c in ipairs(cand) do
        if r.marked >= room then break end
        if not c.pot and spare_barrels < SPARE_BARRELS then
            r.why = ('barrels kept: only %d empty ones spare'):format(spare_barrels)
            break
        end
        if left.dye - c.u.dye >= DYE_KEEP and left.plant - c.u.plant >= DYE_PLANT_KEEP then
            left.dye = left.dye - c.u.dye
            left.plant = left.plant - c.u.plant
            if not dry then c.it.flags.dump = true end
            r.marked = r.marked + 1
            r.dye = r.dye + c.u.dye
            r.plant = r.plant + c.u.plant
        end
    end
    if r.marked == 0 and not r.why then r.why = 'only the reserve left' end
    return r
end

function tick()
    local ok, err = pcall(function()
        state.passes = state.passes + 1
        local counts, cand, already = {}, {}, 0
        local want, fuel = waiting_needs()
        local inputs = 0
        for _, j in utils.listpairs(df.global.world.jobs.list) do
            if STORE[j.job_type] then
                local it = goods(j)
                local b = it and dfhack.items.getHolderBuilding(it)
                if b and is_shop(b) then
                    if counts[b.id] == nil then counts[b.id] = held(b) end
                    local need = wanted(it, b.id, want, fuel)
                    if counts[b.id] >= CLUTTER or need then
                        if j.flags.do_now then
                            already = already + 1
                        else
                            -- inputs another shop waits for go first
                            cand[#cand + 1] = {j = j, n = counts[b.id] + (need and 100000 or 0)}
                            if need then inputs = inputs + 1 end
                        end
                    end
                end
            end
        end
        table.sort(cand, function(a, b) return a.n > b.n end)
        local new = 0
        for _, c in ipairs(cand) do
            if already + new >= CAP then break end
            c.j.flags.do_now = true
            new = new + 1
        end
        state.marked = state.marked + new
        state.inputs = (state.inputs or 0) + math.min(new, inputs)
        state.inputs_last = ('inputs: %d store job(s) carry goods a waiting shop job needs (%d wanted item kinds%s), %d hurried in all')
            :format(inputs, #want, fuel and ', fuel wanted' or '', state.inputs)
        local h = hair_pass(false)
        state.hair = (state.hair or 0) + h.marked
        state.hair_last = ('hair: %d marked for the dump now (%d in all), %d on the way, %d plain hair left (reserve %d), bone/hair piles %d free tile(s)%s')
            :format(h.marked, state.hair, h.pending, h.plain - h.marked, HAIR_RESERVE, h.free, h.why and ('; ' .. h.why) or '')
        if state.passes % SURPLUS_EVERY == 1 then
            local sp = surplus_pass(false)
            state.surplus = (state.surplus or 0) + sp.marked
            state.surplus_last = ('food surplus: %d container(s) marked for the dump now (%d in all; %d dye, %d dye plant units), %d on the way, %d candidate(s) on %d full food pile(s), dye %d / plants %d units in the fort%s')
                :format(sp.marked, state.surplus, sp.dye, sp.plant, sp.pending, sp.cand or 0, sp.full, sp.units_dye, sp.units_plant, sp.why and ('; ' .. sp.why) or '')
        end
        -- clutter census over every workshop/furnace (cheap: ~60 buildings)
        local shops, total, worst, wid = 0, 0, 0, -1
        for _, b in ipairs(df.global.world.buildings.other.IN_PLAY) do
            if is_shop(b) then
                local n = held(b)
                if n >= CLUTTER then
                    shops = shops + 1
                    total = total + n
                    if n > worst then worst, wid = n, b.id end
                end
            end
        end
        state.first = state.first or {year = df.global.cur_year, tick = df.global.cur_year_tick, total = total, shops = shops}
        state.last = ('%d-%d: %d cluttered workshop(s) hold %d products (fullest #%d: %d); %d store job(s) marked now, %d new')
            :format(df.global.cur_year, df.global.cur_year_tick, shops, total, wid, worst, already + new, new)
    end)
    if not ok then state.last = 'error: ' .. tostring(err) end
end

function status()
    local f = state.first
    local since = f and (' (first pass %d-%d: %d workshop(s), %d products)'):format(f.year, f.tick, f.shops, f.total) or ''
    return ('declutter: %d pass(es), %d haul job(s) hurried in all%s; last: %s; %s; %s; %s'):format(state.passes, state.marked, since, state.last, state.inputs_last or 'inputs: not run yet', state.hair_last or 'hair: not run yet', state.surplus_last or 'food surplus: not run yet')
end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, EVERY, 'ticks', tick)
    dfhack.timeout(7, 'ticks', tick)
    print('declutter: watching')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    print('declutter: stopped')
elseif cmd == 'hair' then
    local h = hair_pass(true)
    print(('hair (dry run): would mark %d; %d on the way, %d plain hair, piles %d free tile(s) in %d pile(s)%s')
        :format(h.marked, h.pending, h.plain, h.free, h.piles, h.why and ('; ' .. h.why) or ''))
elseif cmd == 'surplus' then
    local sp = surplus_pass(true)
    print(('food surplus (dry run): would mark %d container(s) (%d dye, %d dye plant units); %d on the way, %d candidate(s) on %d full of %d food pile(s), dye %d / plants %d units in the fort%s')
        :format(sp.marked, sp.dye, sp.plant, sp.pending, sp.cand or 0, sp.full, sp.piles, sp.units_dye, sp.units_plant, sp.why and ('; ' .. sp.why) or ''))
elseif cmd == 'once' then
    tick()
    print(status())
else
    print(status())
end
