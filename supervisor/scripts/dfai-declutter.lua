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
--   dfai-declutter start | stop | status | once
--@module = true

local repeatUtil = require('repeat-util')
local utils = require('utils')
local KEY = 'dfai-declutter'
local CLUTTER = 75 -- held products at which a workshop slows down (wiki Clutter)
local CAP = 25 -- store jobs we keep marked at once
local EVERY = 600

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
    return ('declutter: %d pass(es), %d haul job(s) hurried in all%s; last: %s'):format(state.passes, state.marked, since, state.last)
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
elseif cmd == 'once' then
    tick()
    print(status())
else
    print(status())
end
