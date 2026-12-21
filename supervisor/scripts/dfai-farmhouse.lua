-- dfai-farmhouse: the owner's surface farm house (read from his own fort,
-- Salvesneaked/region18): a 10x9 ring of constructed walls on open ground
-- near the gate, a door facing the fort, a constructed roof over the lot and
-- a stair up to it, and two 3x3 farm plots inside growing SURFACE crops.
-- Under the roof the plots stay above ground (light, not subterranean), so
-- they grow what the outdoor fields grow, safe from weather, thieves and
-- wildlife. Any fort: the spot is found like the other surface projects
-- (dfai-surface), inside the curtain wall when there is one.
--
-- Phases (one pass every 600 ticks):
--   walls  the wall ring, the door, the up stair inside
--   roof   constructed floors on the level above, grown outward from the
--          stair top (a floor is placed only next to a finished one, so the
--          builders always have something to stand on)
--   plots  two 3x3 farm plots; crops picked each season from the seeds in
--          stock that grow in this biome in that season
--   done   crops kept planted; the house is a mission-mode project until then
--   dfai-farmhouse start | status | find (dry run) | stop
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-farmhouse'
local S = reqscript('dfai-surface')
local W, H = 10, 9        -- outer size, walls included
local MIN_CITIZENS = 20

local function load() return dfhack.persistent.getSiteData(KEY, {}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end

local SOILISH = {}
for _, k in ipairs({'SOIL', 'GRASS_LIGHT', 'GRASS_DARK', 'GRASS_DRY', 'GRASS_DEAD', 'PLANT'}) do
    if df.tiletype_material[k] then SOILISH[df.tiletype_material[k]] = true end
end

-- the curtain wall's box, if dfai-walls planned one
local function wall_box()
    local w = dfhack.persistent.getSiteData('dfai-walls', {})
    return w.box, w.z
end

-- layout in house-local (u, v): u 0..W-1, v 0..H-1; door on u=0 (turned
-- toward the gate by the orientation below)
local function cell(u, v)
    if u == 0 and v == H // 2 then return 'door' end
    if u == 0 or v == 0 or u == W - 1 or v == H - 1 then return 'wall' end
    if u == W - 2 and v == H // 2 then return 'stair' end
    if u >= 1 and u <= 3 and ((v >= 1 and v <= 3) or (v >= H - 4 and v <= H - 2)) then return 'plot' end
    return 'floor'
end
-- house-local to map, for a house whose door wall faces `side`
local function at(h, u, v)
    local side = h.side
    if side == 'W' then return h.x1 + u, h.y1 + v end
    if side == 'E' then return h.x1 + (W - 1 - u), h.y1 + v end
    -- N/S: the house is turned, H wide and W tall
    if side == 'N' then return h.x1 + v, h.y1 + u end
    return h.x1 + v, h.y1 + (W - 1 - u)
end

local function tile_ok(x, y, z)
    if not S.buildable(x, y, z) then return false end
    local f = dfhack.maps.getTileFlags(x, y, z)
    if not f.outside then return false end
    local a = S.attrs(x, y, z)
    if a.material == df.tiletype_material.CONSTRUCTION then return false end
    local b = S.attrs(x, y, z - 1)
    if not b or b.shape == df.tiletype_shape.EMPTY then return false end
    local up = S.attrs(x, y, z + 1)
    if not up or up.shape ~= df.tiletype_shape.EMPTY then return false end   -- open sky for the roof
    -- a pasture may give up ground (df-ai's main pasture grows over the
    -- whole yard); no other zone
    local zs = dfhack.buildings.findCivzonesAt(xyz2pos(x, y, z))
    for _, zn in ipairs(zs or {}) do
        if zn.type ~= df.civzone_type.Pen and zn.type ~= df.civzone_type.PlantGathering then return false end
    end
    return true
end

function find_site()
    local e = S.entrance()
    if not e then return nil, 'no fort entrance known yet' end
    -- inside the curtain wall first; walled and roofed itself, the house
    -- may stand outside it when the yard has no room (a door, no open plots)
    for pass = 1, 2 do
        local site, why = find_site_in(e, pass == 1 and wall_box() or nil)
        if site or pass == 2 then return site, why end
    end
end
function find_site_in(e, box)
    -- the door faces the gate: try the orientation whose door wall is nearest
    local best, why
    for _, side in ipairs({'W', 'E', 'N', 'S'}) do
        local w, h = W, H
        if side == 'N' or side == 'S' then w, h = H, W end
        local site, err = S.find_near_gate(w, h, function(x, y, z, dx, dy)
            if box and (x <= box.x1 + 1 or x >= box.x2 - 1 or y <= box.y1 + 1 or y >= box.y2 - 1) then return false end
            if not tile_ok(x, y, z) then return false end
            -- the plots need soil or grass
            local hh = {x1 = x - dx, y1 = y - dy, side = side}
            for u = 1, 3 do for v = 1, H - 2 do
                local px, py = at(hh, u, v)
                if px == x and py == y and cell(u, v) == 'plot' then
                    return SOILISH[S.attrs(x, y, z).material] == true
                end
            end end
            return true
        end, {levels = {0, 1, -1, 2, -2}, min_dist = 5, max_dist = 30})
        if site then
            site.side = side
            -- the door's side should face the gate
            local dx, dy = at({x1 = site.x1, y1 = site.y1, side = side}, 0, H // 2)
            local d = math.abs(dx - e.x) + math.abs(dy - e.y)
            local cx, cy = (site.x1 + site.x2) // 2, (site.y1 + site.y2) // 2
            if d <= math.abs(cx - e.x) + math.abs(cy - e.y) and (not best or d < best.d) then
                site.d = d
                best = site
            end
        else
            why = err
        end
    end
    if not best then return nil, why or 'no open ground for the farm house' end
    return best
end

local function each(h, want, fn)
    for u = 0, W - 1 do for v = 0, H - 1 do
        local c = cell(u, v)
        if c == want then local x, y = at(h, u, v) fn(x, y, u, v) end
    end end
end
local function is_shape(x, y, z, shape)
    local a = S.attrs(x, y, z)
    return a and a.shape == shape and a.material == df.tiletype_material.CONSTRUCTION
end
local function place(btype, sub, x, y, z, extra)
    if dfhack.buildings.findAtTile(xyz2pos(x, y, z)) then return false end
    local spec = {type = btype, subtype = sub, pos = xyz2pos(x, y, z)}
    for k, v in pairs(extra or {}) do spec[k] = v end
    return pcall(dfhack.buildings.constructBuilding, spec)
end
local function hurry(x, y, z)
    local b = dfhack.buildings.findAtTile(xyz2pos(x, y, z))
    if b then for _, j in ipairs(b.jobs) do j.flags.do_now = true end end
end

-- phase walls: returns done, total
local function walls(h)
    local done, total = 0, 0
    local function wall(x, y)
        total = total + 1
        if is_shape(x, y, h.z, df.tiletype_shape.WALL) then done = done + 1 return end
        place(df.building_type.Construction, df.construction_type.Wall, x, y, h.z)
        hurry(x, y, h.z)
    end
    each(h, 'wall', wall)
    each(h, 'door', function(x, y)
        total = total + 1
        local b = dfhack.buildings.findAtTile(xyz2pos(x, y, h.z))
        if b and b:getType() == df.building_type.Door and b:getBuildStage() >= b:getMaxBuildStage() then done = done + 1 return end
        if not b then place(df.building_type.Door, -1, x, y, h.z) end
    end)
    each(h, 'stair', function(x, y)
        total = total + 1
        if is_shape(x, y, h.z, df.tiletype_shape.STAIR_UP) then done = done + 1 return end
        place(df.building_type.Construction, df.construction_type.UpStair, x, y, h.z)
    end)
    return done, total
end

-- phase roof: floors on z+1, each next to a finished roof tile (or the stair top)
local function roof(h)
    local z = h.z + 1
    local built, want = {}, {}
    local total, done = 0, 0
    for u = 0, W - 1 do for v = 0, H - 1 do
        local x, y = at(h, u, v)
        total = total + 1
        local st = cell(u, v) == 'stair'
        local ok = st and is_shape(x, y, z, df.tiletype_shape.STAIR_DOWN) or (not st and is_shape(x, y, z, df.tiletype_shape.FLOOR))
        if ok then done = done + 1 built[x * 10000 + y] = true else want[#want + 1] = {x, y, st} end
    end end
    for _, t in ipairs(want) do
        local x, y, st = t[1], t[2], t[3]
        if st then
            place(df.building_type.Construction, df.construction_type.DownStair, x, y, z)
        else
            local next_to = false
            for dx = -1, 1 do for dy = -1, 1 do if built[(x + dx) * 10000 + (y + dy)] then next_to = true end end end
            if next_to then place(df.building_type.Construction, df.construction_type.Floor, x, y, z) end
        end
        hurry(x, y, z)
    end
    return done, total
end

-- crops: per season, the seed in stock (most free seeds) that grows in this
-- plot's biome in that season and above ground
local SEASON = {'SPRING', 'SUMMER', 'AUTUMN', 'WINTER'}
local function seeds_by_plant()
    local n = {}
    for _, it in ipairs(df.global.world.items.other.SEEDS) do
        if not it.flags.forbid and not it.flags.in_job and not it.flags.in_building and not it.flags.dump then
            n[it.mat_index] = (n[it.mat_index] or 0) + it.stack_size
        end
    end
    return n
end
local function pick_crops(plot, seeds)
    local rx, ry = dfhack.maps.getTileBiomeRgn(plot.centerx, plot.centery, plot.z)
    local bt = rx and dfhack.maps.getBiomeType(rx, ry)
    local flag = bt and ('BIOME_' .. df.biome_type[bt])
    for s = 0, 3 do
        if plot.plant_id[s] == -1 then
            local best, bn
            for pid, n in pairs(seeds) do
                local p = df.plant_raw.find(pid)
                if p and p.flags[SEASON[s + 1]] and p.flags.SEED and not p.flags.BIOME_SUBTERRANEAN_WATER and (not bn or n > bn) then
                    local okf = false
                    if flag then pcall(function() okf = p.flags[flag] end) end
                    if okf then best, bn = pid, n end
                end
            end
            if best then plot.plant_id[s] = best end
        end
    end
end

local function plots(h)
    local have = 0
    for _, v0 in ipairs({1, H - 4}) do
        local x1, y1 = at(h, 1, v0)
        local x2, y2 = at(h, 3, v0 + 2)
        local lx, ly = math.min(x1, x2), math.min(y1, y2)
        local b = dfhack.buildings.findAtTile(xyz2pos(lx + 1, ly + 1, h.z))
        if b and b:getType() == df.building_type.FarmPlot then
            have = have + 1
        elseif not b then
            pcall(dfhack.buildings.constructBuilding, {type = df.building_type.FarmPlot, pos = xyz2pos(lx, ly, h.z), width = 3, height = 3})
        end
    end
    return have
end

local function house_plots(h)
    local out = {}
    for _, b in ipairs(df.global.world.buildings.other.FARM_PLOT) do
        if b.z == h.z and b.x1 >= h.x1 and b.x2 <= h.x2 and b.y1 >= h.y1 and b.y2 <= h.y2 then out[#out + 1] = b end
    end
    return out
end

local function step(s)
    if not s.house then
        if #dfhack.units.getCitizens(true) < MIN_CITIZENS then s.last = ('farm house: waits for %d citizens'):format(MIN_CITIZENS) return end
        local site, why = find_site()
        if not site then s.last = 'farm house: ' .. tostring(why) return end
        s.house = {x1 = site.x1, y1 = site.y1, x2 = site.x2, y2 = site.y2, z = site.z, side = site.side}
        s.phase = 'walls'
        pcall(function() reqscript('dfai-projects').add(KEY, 'The Farm House', site.x1, site.y1, site.z, site.x2, site.y2, site.z + 1, true) end)
        S.builders(true, KEY)
        s.last = ('farm house: building the walls at %d,%d,%d'):format(site.x1, site.y1, site.z)
        return
    end
    local h = s.house
    if s.phase == 'walls' then
        local d, t = walls(h)
        s.last = ('farm house: walls %d of %d'):format(d, t)
        if d >= t then s.phase = 'roof' end
    elseif s.phase == 'roof' then
        local d, t = roof(h)
        s.last = ('farm house: roof %d of %d'):format(d, t)
        if d >= t then s.phase = 'plots' S.builders(false, KEY) end
    elseif s.phase == 'plots' then
        local n = plots(h)
        s.last = ('farm house: %d of 2 farm plots'):format(n)
        if n >= 2 then
            s.phase = 'done'
            pcall(function() reqscript('dfai-projects').done(KEY) end)
            dfhack.gui.showAnnouncement('The farm house is finished.', COLOR_LIGHTGREEN, false)
        end
    end
    if s.phase == 'done' or s.phase == 'plots' then
        local seeds = seeds_by_plant()
        local n = 0
        for _, p in ipairs(house_plots(h)) do pick_crops(p, seeds) n = n + 1 end
        if s.phase == 'done' then
            local crops = {}
            for _, p in ipairs(house_plots(h)) do
                local pr = df.plant_raw.find(p.plant_id[df.global.cur_season])
                crops[#crops + 1] = pr and pr.name or 'fallow'
            end
            s.last = ('farm house: standing, growing %s'):format(table.concat(crops, ', '))
        end
    end
end

local function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local ok, err = pcall(step, s)
    if not ok then s.last = 'farm house: error: ' .. tostring(err) end
    save(s)
end

function status() return load().last or 'farm house: idle' end

if dfhack_flags.module then return end
local args = {...}
local cmd = args[1]
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 600, 'ticks', tick)
    dfhack.timeout(1, 'ticks', tick)
    print('farm house: started')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    print('farm house: stopped')
elseif cmd == 'find' then
    local site, why = find_site()
    if not site then print('no site: ' .. tostring(why)) return end
    print(('site %d,%d..%d,%d level %d, door on the %s side'):format(site.x1, site.y1, site.x2, site.y2, site.z, site.side))
else
    print(status())
end
