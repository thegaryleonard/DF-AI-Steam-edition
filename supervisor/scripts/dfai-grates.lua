-- dfai-grates: the owner's floor bars (his fort Salvesneaked, region18):
-- every hole in the ground that drops into the fort is plugged with floor
-- bars so invaders (and anything else walking the surface) can't come in
-- that way, while air and light still pass. The owner put iron floor bars
-- over one-tile holes above his still, kitchen, tanner's, butcher's and
-- fishery (the vents that keep their smell and miasma out of the fort).
--
--   holes  a pass looks at one level per tick (resumable) for an open-air
--          tile with open sky above, ground round it, and a floor below
--          (up to 4 levels down) that opens onto ROOFED fort floor: that
--          is a way in. Each gets floor bars (a free metal bar); with no
--          metal bar free for 2 days, a plain constructed floor instead.
--          Left alone: the mist generator's holes (screw pumps beside
--          them), wells, garbage dumps and pits, water, anything being dug
--          or built on, and holes the player designated.
--   vents  each finished still, kitchen, tanner's, butcher's and fishery
--          whose centre-above tile is natural ground under the sky gets
--          its vent channelled, but only while a metal bar is free for the
--          bars (so the hole never stands open waiting for one)
--   dfai-grates start | stop | status | find (dry run: list the holes)
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-grates'
local EVERY = 100          -- ticks per level scanned
local FLOOR_AFTER = 2400   -- ticks a hole waits for a metal bar before a plain floor
local SH = df.tiletype_shape
local VENTED = {Still = true, Kitchen = true, Tanners = true, Butchers = true, Fishery = true}

local function load() return dfhack.persistent.getSiteData(KEY, {waiting = {}}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end
local function attrs(x, y, z) local t = dfhack.maps.getTileType(x, y, z) return t and df.tiletype.attrs[t] end
local function flags(x, y, z) return dfhack.maps.getTileFlags(x, y, z) end
local function key(x, y, z) return ('%d,%d,%d'):format(x, y, z) end

local WALKABLE = {[SH.FLOOR] = true, [SH.STAIR_UP] = true, [SH.STAIR_DOWN] = true, [SH.STAIR_UPDOWN] = true,
    [SH.RAMP] = true, [SH.BOULDER] = true, [SH.PEBBLES] = true, [SH.SAPLING] = true, [SH.SHRUB] = true, [SH.TWIG] = true}
local TREE = df.tiletype_material.TREE
local function walkable(x, y, z) local a = attrs(x, y, z) return a and WALKABLE[a.shape] end
-- tree crowns and branches look like roofed floor: never a hole in the fort
local function treeish(x, y, z)
    for dx = -1, 1 do for dy = -1, 1 do
        local a = attrs(x + dx, y + dy, z)
        if a and (a.material == TREE or a.material == df.tiletype_material.ROOT or a.material == df.tiletype_material.MUSHROOM) then return true end
    end end
end
local function open_air(x, y, z) local a = attrs(x, y, z) return a and a.shape == SH.EMPTY end

local SKIP_ZONE = {}
for _, k in ipairs({'GarbageDump', 'PitPond', 'WaterSource', 'FishingArea', 'Dump'}) do
    if df.civzone_type[k] then SKIP_ZONE[df.civzone_type[k]] = true end
end
local function skip_zone(x, y, z)
    for _, zn in ipairs(dfhack.buildings.findCivzonesAt(xyz2pos(x, y, z)) or {}) do
        if SKIP_ZONE[zn.type] then return true end
    end
end
local function pump_near(x, y, z)
    for dz = 0, 1 do for dx = -3, 3 do for dy = -3, 3 do
        local b = dfhack.buildings.findAtTile(xyz2pos(x + dx, y + dy, z - dz))
        if b and b:getType() == df.building_type.ScrewPump then return true end
    end end end
end
local function water_near(x, y, z)
    for dx = -1, 1 do for dy = -1, 1 do
        local f = flags(x + dx, y + dy, z)
        if f and f.flow_size > 0 then return true end
    end end
end

-- a way in at (x, y, z)? returns the floor below's z, or nil
function hole_at(x, y, z)
    if not open_air(x, y, z) then return nil end
    local f = flags(x, y, z)
    if not f or not f.outside or f.dig ~= df.tile_dig_designation.No then return nil end
    if not open_air(x, y, z + 1) then return nil end     -- the top of the hole: sky above
    if dfhack.buildings.findAtTile(xyz2pos(x, y, z)) then return nil end
    -- a hole in the ground, not a cliff edge: ground on 6+ of its 8 sides,
    -- and somewhere a builder can stand on its own level
    local ground, stand = 0, false
    for dx = -1, 1 do for dy = -1, 1 do if dx ~= 0 or dy ~= 0 then
        local a = attrs(x + dx, y + dy, z)
        -- natural ground only: a gap beside a built roof is not a hole (bars
        -- there would bridge the ground onto the roof)
        if a and a.shape ~= SH.EMPTY and a.shape ~= SH.RAMP_TOP and a.material ~= df.tiletype_material.CONSTRUCTION then ground = ground + 1 end
        if (dx == 0 or dy == 0) and walkable(x + dx, y + dy, z) then stand = true end
    end end end
    if ground < 6 or not stand then return nil end
    -- down the hole to the first floor
    local bz
    for d = 1, 4 do
        if not open_air(x, y, z - d) then bz = z - d break end
    end
    if not bz or not walkable(x, y, bz) then return nil end
    if treeish(x, y, z) or treeish(x, y, bz) then return nil end
    if water_near(x, y, bz) or water_near(x, y, bz + 1) then return nil end
    -- it opens onto roofed fort floor
    local roofed = false
    for _, d in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
        local q = flags(x + d[1], y + d[2], bz)
        if q and not q.outside and walkable(x + d[1], y + d[2], bz) then roofed = true end
    end
    if not roofed then return nil end
    if skip_zone(x, y, z) or skip_zone(x, y, bz) or pump_near(x, y, z) then return nil end
    local below = dfhack.buildings.findAtTile(xyz2pos(x, y, bz))
    if below and (below:getType() == df.building_type.Well or below:getType() == df.building_type.Hatch) then return nil end
    return bz
end

local function free_metal_bar()
    for _, it in ipairs(df.global.world.items.other.BAR) do
        if not it.flags.forbid and not it.flags.in_job and not it.flags.in_building and not it.flags.dump
            and not it.flags.trader and not it.flags.construction and not it.flags.owned then
            local mi = dfhack.matinfo.decode(it)
            if mi and mi.inorganic and mi.inorganic.material.flags.IS_METAL then return it end
        end
    end
end

local function plug(s, x, y, z)
    local k = key(x, y, z)
    local bar = free_metal_bar()
    if bar then
        local ok, b = pcall(dfhack.buildings.constructBuilding,
            {type = df.building_type.BarsFloor, pos = xyz2pos(x, y, z), width = 1, height = 1, items = {bar}})
        if ok and b then s.waiting[k] = nil s.placed = (s.placed or 0) + 1 return 'bars' end
    end
    s.waiting[k] = s.waiting[k] or df.global.cur_year_tick + df.global.cur_year * 403200
    if df.global.cur_year_tick + df.global.cur_year * 403200 - s.waiting[k] >= FLOOR_AFTER then
        local ok, b = pcall(dfhack.buildings.constructBuilding,
            {type = df.building_type.Construction, subtype = df.construction_type.Floor, pos = xyz2pos(x, y, z)})
        if ok and b then s.waiting[k] = nil s.floored = (s.floored or 0) + 1 return 'floor' end
    end
    return 'waiting'
end

-- the owner's vents: channel over a vented workshop only with a bar in hand
local function vents(s)
    local bar = free_metal_bar()
    local n = 0
    for _, b in ipairs(df.global.world.buildings.other.WORKSHOP_ANY) do
        if VENTED[df.workshop_type[b.type]] and b:getBuildStage() >= b:getMaxBuildStage() then
            local x, y, z = b.centerx, b.centery, b.z + 1
            local a = attrs(x, y, z)
            local f = flags(x, y, z)
            if a and f and f.outside and open_air(x, y, z + 1) and a.material ~= df.tiletype_material.CONSTRUCTION
                and (a.shape == SH.FLOOR or WALKABLE[a.shape]) and a.shape ~= SH.RAMP and not dfhack.buildings.findAtTile(xyz2pos(x, y, z)) then
                if f.dig == df.tile_dig_designation.No and bar and n == 0 then
                    -- nobody standing on it as it opens (same tick)
                    local occupied = false
                    for _, u in ipairs(df.global.world.units.active) do
                        if u.pos.x == x and u.pos.y == y and u.pos.z == z then occupied = true break end
                    end
                    if not occupied then
                        f.dig = df.tile_dig_designation.Channel
                        dfhack.maps.getTileBlock(x, y, z).flags.designated = true
                        n = n + 1   -- one vent per free bar per pass
                    end
                end
            end
        end
    end
    return n
end

local function bounds()
    local mx, my, mz = dfhack.maps.getTileSize()
    local e = reqscript('dfai-surface').entrance()
    local z0 = e and e.z or mz - 1
    return mx, my, math.max(1, z0 - 12), math.min(mz - 2, z0 + 12)
end

function scan_level(z, fn)
    local mx, my = bounds()
    for x = 1, mx - 2 do for y = 1, my - 2 do
        if hole_at(x, y, z) then fn(x, y, z) end
    end end
end

local function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local ok, err = pcall(function()
        local _, _, z1, z2 = bounds()
        s.z = (s.z and s.z >= z1 and s.z < z2) and s.z + 1 or z1
        if s.z == z1 then
            -- a full sweep done: the last sweep's count is the status
            s.holes_last, s.holes = s.holes or 0, 0
            s.vents = vents(s) + (s.vents or 0)
        end
        scan_level(s.z, function(x, y, z)
            s.holes = (s.holes or 0) + 1
            plug(s, x, y, z)
        end)
        -- forget waits on holes that are gone (plugged by hand, filled in)
        for k in pairs(s.waiting) do
            local x, y, z = k:match('(-?%d+),(-?%d+),(-?%d+)')
            if not hole_at(tonumber(x), tonumber(y), tonumber(z)) then s.waiting[k] = nil end
        end
        local w = 0
        for _ in pairs(s.waiting) do w = w + 1 end
        s.last = ('floor bars: %d holes plugged with bars, %d with floor, %d waiting for a metal bar; %d vents opened')
            :format(s.placed or 0, s.floored or 0, w, s.vents or 0)
    end)
    if not ok then s.last = 'floor bars: error: ' .. tostring(err) end
    save(s)
end

function status() return load().last or 'floor bars: idle' end

if dfhack_flags.module then return end
local cmd = ({...})[1]
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, EVERY, 'ticks', tick)
    print('floor bars: started')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    print('floor bars: stopped')
elseif cmd == 'find' then
    local _, _, z1, z2 = bounds()
    local n = 0
    for z = z1, z2 do
        scan_level(z, function(x, y, zz)
            n = n + 1
            local bz = hole_at(x, y, zz)
            local b = dfhack.buildings.findAtTile(xyz2pos(x, y, bz))
            local what = b and df.building_type[b:getType()] or ''
            if b and b:getType() == df.building_type.Workshop then what = 'Workshop:' .. df.workshop_type[b.type] end
            print(('hole %d,%d,%d -> floor at level %d %s'):format(x, y, zz, bz, what))
        end)
    end
    print(('%d holes into the fort'):format(n))
else
    print(status())
end
