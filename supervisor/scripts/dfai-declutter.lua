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
--   dfai-declutter start | stop | status | once | hair (dry run)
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

-- while every bone/hair pile is full: mark surplus plain hair for the dump
function hair_pass(dry)
    local free, piles = refuse_room()
    local r = {free = free, piles = piles, marked = 0, pending = 0, plain = 0}
    if piles == 0 then r.why = 'no pile takes bones or hair'; return r end
    if not dump_zone() then r.why = 'no garbage dump zone'; return r end
    local cand = {}
    for _, it in ipairs(df.global.world.items.other.CORPSEPIECE) do
        if plain_hair(it) or (it.flags.dump and it.corpse_flags.hair_wool and not it.corpse_flags.yarn) then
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

function tick()
    local ok, err = pcall(function()
        state.passes = state.passes + 1
        local counts, cand, already = {}, {}, 0
        for _, j in utils.listpairs(df.global.world.jobs.list) do
            if STORE[j.job_type] then
                local it = goods(j)
                local b = it and dfhack.items.getHolderBuilding(it)
                if b and is_shop(b) then
                    if counts[b.id] == nil then counts[b.id] = held(b) end
                    if counts[b.id] >= CLUTTER then
                        if j.flags.do_now then
                            already = already + 1
                        else
                            cand[#cand + 1] = {j = j, n = counts[b.id]}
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
        local h = hair_pass(false)
        state.hair = (state.hair or 0) + h.marked
        state.hair_last = ('hair: %d marked for the dump now (%d in all), %d on the way, %d plain hair left (reserve %d), bone/hair piles %d free tile(s)%s')
            :format(h.marked, state.hair, h.pending, h.plain - h.marked, HAIR_RESERVE, h.free, h.why and ('; ' .. h.why) or '')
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
    return ('declutter: %d pass(es), %d haul job(s) hurried in all%s; last: %s; %s'):format(state.passes, state.marked, since, state.last, state.hair_last or 'hair: not run yet')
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
elseif cmd == 'once' then
    tick()
    print(status())
else
    print(status())
end
