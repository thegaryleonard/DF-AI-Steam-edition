-- dfai-tavern-check: every tavern gets TWO food piles, booze (drinks only,
-- in barrels) and prepared meals (owner rule). df-ai's location templates
-- carry both, but taverns built any other way (a taken-over fort, an older
-- plan, a helper's hall) had only the booze pile and nobody added the meals
-- one: Faintbridges' public tavern ran years with drinks only, and the old
-- by-hand `fix` was never run again. The piles are checked per LOCATION, in
-- its MeetingHall zones only (a music hall's instruments pile or the rented
-- rooms' Dormitory zone are not the bar), and a missing meals pile goes on a
-- free floor strip in the booze pile's hall (else the biggest hall).
--   dfai-tavern-check            list every tavern's piles (read-only)
--   dfai-tavern-check fix        fix now (on a game tick)
--   dfai-tavern-check start      fix once a game day (onMapLoad)
--   dfai-tavern-check stop | status
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-tavern-check'
local TRIES = 3     -- placements per tavern that did not give a meals pile before it gives up

local function on(v) return v == true or (type(v) == 'number' and v ~= 0) end
function kind(sp)
    local fo = sp.settings.food
    if not sp.settings.flags.food then return 'other' end
    local d, other = 0, 0
    for _, v in ipairs(fo.drink_plant) do if on(v) then d = d + 1 end end
    for _, v in ipairs(fo.drink_animal) do if on(v) then d = d + 1 end end
    for _, l in ipairs({'meat', 'fish', 'unprepared_fish', 'egg', 'plants', 'cheese_plant', 'cheese_animal', 'seeds', 'leaves', 'powder_plant', 'powder_creature', 'glob', 'glob_paste', 'glob_pressed', 'liquid_plant', 'liquid_animal', 'liquid_misc'}) do
        local t = fo[l]
        if t then for _, v in ipairs(t) do if on(v) then other = other + 1 break end end end
    end
    if d > 0 and not on(fo.prepared_meals) and other == 0 then return 'drinks' end
    if d == 0 and on(fo.prepared_meals) and other == 0 then return 'meals' end
    return ('mixed(drinks %d meals %s other %d)'):format(d, tostring(fo.prepared_meals), other)
end

local function free(x, y, z)
    local tt = dfhack.maps.getTileType(x, y, z)
    if not tt or df.tiletype.attrs[tt].shape ~= df.tiletype_shape.FLOOR then return false end
    local f, o = dfhack.maps.getTileFlags(x, y, z), dfhack.maps.getTileBlock(x, y, z).occupancy[x % 16][y % 16]
    return o.building == 0 and not f.hidden and f.flow_size == 0
end

local function in_zone(z, x, y)
    if x < z.x1 or x > z.x2 or y < z.y1 or y > z.y2 then return false end
    if not z.room.extents then return true end
    return z.room.extents[(y - z.room.y) * z.room.width + (x - z.room.x)] ~= 0
end

-- piles inside or touching a zone
local function piles_of(z)
    local out = {}
    for _, sp in ipairs(df.global.world.buildings.other.STOCKPILE) do
        if sp.z == z.z and sp.x2 >= z.x1 - 1 and sp.x1 <= z.x2 + 1 and sp.y2 >= z.y1 - 1 and sp.y1 <= z.y2 + 1 then out[#out + 1] = sp end
    end
    return out
end

-- a free 1xN strip (2-4 tiles) inside the zone, along its edge when it can
-- (a strip through the middle cuts the dance floor up)
local function strip(z)
    local best
    for y = z.y1, z.y2 do for x = z.x1, z.x2 do
        for _, d in ipairs({{1, 0}, {0, 1}}) do
            local n = 0
            while n < 4 do
                local tx, ty = x + d[1] * n, y + d[2] * n
                if tx > z.x2 or ty > z.y2 or not in_zone(z, tx, ty) or not free(tx, ty, z.z) then break end
                n = n + 1
            end
            local edge = (d[1] == 1 and (y == z.y1 or y == z.y2)) or (d[2] == 1 and (x == z.x1 or x == z.x2))
            local score = n + (edge and 10 or 0)
            if n >= 2 and (not best or score > best.score) then best = {x = x, y = y, d = d, n = n, score = score} end
        end
    end end
    return best
end

local function loc_name(loc) return dfhack.df2utf(dfhack.translation.translateName(loc.name, true)) end

-- every live tavern: {loc, halls, other, piles = {{sp, kind, zone}}, booze_hall, has_meals, has_drinks}
function taverns()
    local out = {}
    local site = dfhack.world.getCurrentSite()
    if not site then return out end
    for _, loc in ipairs(site.buildings) do
        if df.abstract_building_inn_tavernst:is_instance(loc) and not loc.flags.DOES_NOT_EXIST then
            local t = {loc = loc, halls = {}, other = {}, piles = {}}
            local seen = {}
            for _, bid in ipairs(loc.contents.building_ids) do
                local z = df.building.find(bid)
                if z and df.building_civzonest:is_instance(z) then
                    if z.type == df.civzone_type.MeetingHall then
                        t.halls[#t.halls + 1] = z
                        for _, sp in ipairs(piles_of(z)) do
                            if not seen[sp.id] then
                                seen[sp.id] = true
                                local k = kind(sp)
                                if k:find('^mixed') and tostring(sp.name):find('tavern meals') then k = 'meals' end
                                t.piles[#t.piles + 1] = {sp = sp, kind = k, zone = z}
                                if k == 'meals' then t.has_meals = true end
                                if k == 'drinks' then t.has_drinks = true; t.booze_hall = t.booze_hall or z end
                            end
                        end
                    else
                        t.other[#t.other + 1] = z
                    end
                end
            end
            out[#out + 1] = t
        end
    end
    return out
end

local function load() local ok, s = pcall(dfhack.persistent.getSiteData, KEY, {}) return ok and type(s) == 'table' and s or {} end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end

-- place what is missing; returns a one-line summary. Never lowers a setting.
function fix_all()
    local quickfort = reqscript('quickfort')
    local s = load()
    s.tries = type(s.tries) == 'table' and s.tries or {}
    local placed, missing, gave_up, barrels = 0, 0, 0, 0
    local ts = taverns()
    for _, t in ipairs(ts) do
        for _, p in ipairs(t.piles) do
            local tiles = (p.sp.x2 - p.sp.x1 + 1) * (p.sp.y2 - p.sp.y1 + 1)
            if p.kind == 'drinks' and p.sp.storage.max_barrels < tiles then
                p.sp.storage.max_barrels = tiles
                barrels = barrels + 1
            end
        end
        if not t.has_meals and #t.halls > 0 then
            missing = missing + 1
            local key = tostring(t.loc.id)
            local n = tonumber(s.tries[key]) or 0
            if n >= TRIES then
                gave_up = gave_up + 1
            else
                -- the bar's hall first, then the biggest hall
                local order, rest = {}, {}
                if t.booze_hall then order[1] = t.booze_hall end
                for _, z in ipairs(t.halls) do if z ~= t.booze_hall then rest[#rest + 1] = z end end
                table.sort(rest, function(a, b) return (a.x2 - a.x1 + 1) * (a.y2 - a.y1 + 1) > (b.x2 - b.x1 + 1) * (b.y2 - b.y1 + 1) end)
                for _, z in ipairs(rest) do order[#order + 1] = z end
                for _, z in ipairs(order) do
                    local best = strip(z)
                    if best then
                        local w, h = best.d[1] == 1 and best.n or 1, best.d[2] == 1 and best.n or 1
                        local ok, err = pcall(quickfort.apply_blueprint, {mode = 'place', data = ('f{name="tavern meals"}:=preparedmeals(%dx%d)'):format(w, h), pos = xyz2pos(best.x, best.y, z.z)})
                        s.tries[key] = n + 1
                        local msg = ('%s: meals pile %dx%d at %d,%d,%d placed %s%s'):format(loc_name(t.loc), w, h, best.x, best.y, z.z, tostring(ok), ok and '' or (' (' .. tostring(err) .. ')'))
                        print('[tavern-check] ' .. msg)
                        s.last_place = msg
                        if ok then placed = placed + 1 end
                        break
                    end
                end
            end
        end
    end
    -- a tavern that has its meals pile now is done: forget its tries
    for _, t in ipairs(taverns()) do if t.has_meals then s.tries[tostring(t.loc.id)] = nil end end
    s.last = ('tavern piles: %d tavern(s), %d without a meals pile%s%s%s (%d-%d)'):format(#ts, missing,
        placed > 0 and (', ' .. placed .. ' meals pile(s) placed now') or '',
        gave_up > 0 and (', ' .. gave_up .. ' given up after ' .. TRIES .. ' tries (no free floor?)') or '',
        barrels > 0 and (', ' .. barrels .. ' booze pile(s) set to one barrel per tile') or '',
        df.global.cur_year, df.global.cur_year_tick)
    save(s)
    return s.last
end

local function tick()
    if not dfhack.isMapLoaded() then return end
    local ok, err = pcall(fix_all)
    if not ok then
        local s = load() s.last = 'tavern piles: error ' .. tostring(err) save(s)
    end
end

function status()
    local s = load()
    return (s.last or 'tavern piles: not checked yet') .. (s.last_place and ('; last placed: ' .. s.last_place) or '')
end

if dfhack_flags.module then return end
if not dfhack.isMapLoaded() then print('no map loaded') return end
local cmd = ({...})[1]
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
    dfhack.timeout(1, 'ticks', tick)
    print('tavern piles: checking once a game day')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    print('tavern piles: stopped')
elseif cmd == 'fix' or cmd == 'now' then
    dfhack.timeout(1, 'ticks', tick)   -- on a game tick, never from the console mid-save
    print('tavern piles: fixing on the next tick; see dfai-tavern-check status')
elseif cmd == 'status' then
    print(status())
else
    for _, t in ipairs(taverns()) do
        print(('%s (%s): %d hall(s), %d other zone(s)%s'):format(loc_name(t.loc), t.loc.flags.VISITORS_ALLOWED and 'public' or 'citizens',
            #t.halls, #t.other, t.has_meals and '' or ', NO MEALS PILE'))
        for _, z in ipairs(t.halls) do print(('   hall zone %d %d..%d,%d..%d z%d'):format(z.id, z.x1, z.x2, z.y1, z.y2, z.z)) end
        for _, p in ipairs(t.piles) do
            print(('   pile %d %dx%d at %d,%d: %s, barrels %d'):format(p.sp.id, p.sp.x2 - p.sp.x1 + 1, p.sp.y2 - p.sp.y1 + 1, p.sp.x1, p.sp.y1, p.kind, p.sp.storage.max_barrels))
        end
        if not t.has_meals then
            local z = t.booze_hall or t.halls[1]
            local best = z and strip(z)
            print(best and ('   a meals pile would go at %d,%d,%d (%s, %d tiles)'):format(best.x, best.y, z.z, best.d[1] == 1 and 'row' or 'column', best.n) or '   no free strip in the bar hall')
        end
    end
end
