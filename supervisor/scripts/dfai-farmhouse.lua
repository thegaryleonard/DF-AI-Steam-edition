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
--   guns   (from done on) five bolt throwers on the roof's back half, like
--          the owner's: three along the back wall, two on the side walls,
--          each facing out, fire at will (enemies only). The roof sits on
--          the walls (never a free-standing slab: those collapse)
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
-- plot's biome in that season and above ground. Only seeds a planter can
-- actually use count: loose or in a bag/barrel on the plot's walk group, not
-- forbidden, dumped, in a job, held by a workshop (seeds left on a kitchen or
-- still) or carried. Run 377 (Sculpturebells 128): both plots kept POTATO
-- after a harvest while no usable potato seed was left (3 lay on a sealed
-- level, 6 on workshops), and the planters cancelled "Plant seeds: Needs
-- potato seeds" 1050 times in 5000 gamelog lines, the top cancel, because a
-- crop once picked was never changed.
local SEASON = {'SPRING', 'SUMMER', 'AUTUMN', 'WINTER'}
local RETURN_SEEDS = 3   -- a fallow plot takes a crop again at this many
local function plot_group(plot)
    for x = plot.x1, plot.x2 do
        for y = plot.y1, plot.y2 do
            local g = dfhack.maps.getWalkableGroup(xyz2pos(x, y, plot.z))
            if g and g ~= 0 then return g end
        end
    end
    return 0
end
local function seeds_by_plant(g)
    local n = {}
    for _, it in ipairs(df.global.world.items.other.SEEDS) do
        local f = it.flags
        if not (f.forbid or f.in_job or f.in_building or f.dump or f.trader or f.garbage_collect)
            and not dfhack.items.getHolderBuilding(it) and not dfhack.items.getHolderUnit(it) then
            local x, y, z = dfhack.items.getPosition(it)
            if x and (g == 0 or dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) == g) then
                n[it.mat_index] = (n[it.mat_index] or 0) + it.stack_size
            end
        end
    end
    return n
end
-- tiles of the plot with no seed planted in them
local function empty_tiles(plot)
    local planted = 0
    for _, ref in ipairs(plot.contained_items) do
        if ref.item:getType() == df.item_type.SEEDS then planted = planted + 1 end
    end
    return math.max(0, (plot.x2 - plot.x1 + 1) * (plot.y2 - plot.y1 + 1) - planted)
end
local function plant_name(pid)
    local p = pid >= 0 and df.plant_raw.find(pid)
    return p and p.name or 'fallow'
end
-- returns a note when the current season's crop was changed
local function pick_crops(plot, seeds)
    local rx, ry = dfhack.maps.getTileBiomeRgn(plot.centerx, plot.centery, plot.z)
    local bt = rx and dfhack.maps.getBiomeType(rx, ry)
    local flag = bt and ('BIOME_' .. df.biome_type[bt])
    local function best_crop(s, min)
        local best, bn
        for pid, n in pairs(seeds) do
            local p = df.plant_raw.find(pid)
            if n >= min and p and p.flags[SEASON[s + 1]] and p.flags.SEED and not p.flags.BIOME_SUBTERRANEAN_WATER and (not bn or n > bn) then
                local okf = false
                if flag then pcall(function() okf = p.flags[flag] end) end
                if okf then best, bn = pid, n end
            end
        end
        return best
    end
    local cs = df.global.cur_season
    local note
    for s = 0, 3 do
        local cur = plot.plant_id[s]
        if s == cs then
            local empty = empty_tiles(plot)
            if cur ~= -1 and empty > 0 and (seeds[cur] or 0) == 0 then
                -- tiles wait for a seed nobody can fetch: switch to a crop
                -- with seeds in reach, or leave the season fallow (planted
                -- tiles keep growing and are harvested as usual)
                local best = best_crop(s, 1)
                plot.plant_id[s] = best or -1
                note = ('plot %d: no %s seeds in reach for %d empty tile(s): now %s'):format(
                    plot.id, plant_name(cur), empty, plant_name(best or -1))
            elseif cur == -1 then
                local best = best_crop(s, math.max(1, math.min(RETURN_SEEDS, empty)))
                if best then
                    plot.plant_id[s] = best
                    note = ('plot %d: %s again'):format(plot.id, plant_name(best))
                end
            end
        elseif cur == -1 then
            local best = best_crop(s, 1)
            if best then plot.plant_id[s] = best end
        end
    end
    return note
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

-- the owner's five roof guns (house-local u, v) and which way each faces:
-- 'back' = away from the door, 'side' = out past its side wall
local GUNS = {{W - 1, 0, 'back'}, {W - 1, H // 2, 'back'}, {W - 1, H - 1, 'back'}, {5, 0, 'side'}, {5, H - 1, 'side'}}
local FACE = {N = 0, E = 2, S = 4, W = 6}
local BACK = {W = 'E', E = 'W', N = 'S', S = 'N'}
local function gun_facing(h, v, kind)
    if kind == 'back' then return FACE[BACK[h.side]] end
    if h.side == 'W' or h.side == 'E' then return v == 0 and FACE.N or FACE.S end
    return v == 0 and FACE.W or FACE.E
end
local function parts_free()
    local n = 0
    for _, i in ipairs(df.global.world.items.other.BOLT_THROWER_PARTS or {}) do
        if not i.flags.in_building and not i.flags.forbid and not i.flags.in_job then n = n + 1 end
    end
    return n
end
local function parts_ordered()
    local n = 0
    for _, mo in ipairs(df.global.world.manager_orders.all) do
        if mo.job_type == df.job_type.ConstructBoltThrowerParts then n = n + mo.amount_left end
    end
    return n
end
local function siege_workshop()
    for _, b in ipairs(df.global.world.buildings.other.WORKSHOP_ANY) do
        if b.type == df.workshop_type.Siege then return b:getBuildStage() >= b:getMaxBuildStage() and 'built' or 'planned' end
    end
end
-- returns ready, total
local function guns(s, h)
    local z = h.z + 1
    local ready, waiting = 0, 0
    s.gun_ids = s.gun_ids or {}
    -- placed engines whose job holds no parts yet: each needs a free set
    local unparted = 0
    for i, g in ipairs(GUNS) do
        local x, y = at(h, g[1], g[2])
        local b = dfhack.buildings.findAtTile(xyz2pos(x, y, z))
        if b and b:getType() == df.building_type.SiegeEngine and b:getBuildStage() < b:getMaxBuildStage() then
            local has = false
            for _, j in ipairs(b.jobs) do for _, ji in ipairs(j.items) do
                if ji.item:getType() == df.item_type.BOLT_THROWER_PARTS then has = true end
            end end
            if not has then unparted = unparted + 1 end
        end
    end
    for i, g in ipairs(GUNS) do
        local x, y = at(h, g[1], g[2])
        local b = dfhack.buildings.findAtTile(xyz2pos(x, y, z))
        if b and b:getType() == df.building_type.SiegeEngine then
            if b:getBuildStage() >= b:getMaxBuildStage() then
                ready = ready + 1
                if s.gun_ids[i] ~= b.id then
                    local face = gun_facing(h, g[2], g[3])
                    dfhack.timeout(1, 'ticks', function()
                        b.facing, b.resting_orientation = face, face
                        b.action = df.siegeengine_action.FireAtWill   -- enemies only; metal bolts are for killing
                    end)
                    s.gun_ids[i] = b.id
                end
            else
                waiting = waiting + 1
            end
        elseif not b and is_shape(x, y, z, df.tiletype_shape.FLOOR) then
            -- one placed per free set of parts (a placed engine waits for
            -- its parts otherwise, and the parts order would never stop)
            if parts_free() > unparted then
                place(df.building_type.SiegeEngine, df.siegeengine_type.BoltThrower, x, y, z, {width = 1, height = 1})
                waiting, unparted = waiting + 1, unparted + 1
            end
        end
    end
    -- parts still to come: engines not placed yet plus placed ones with none
    local missing = (#GUNS - ready - waiting) + unparted
    if missing > 0 then
        dfhack.run_command_silent('autolabor', 'SIEGECRAFT', '1', '3')
        local ws = siege_workshop()
        if not ws then
            if not s.ws_ordered then dfhack.run_command_silent('dfai-build', 'new', 'workshop-ws') s.ws_ordered = true end
        elseif parts_free() + parts_ordered() < missing then
            dfhack.run_command_silent('workorder', ('{"job":"ConstructBoltThrowerParts","amount_total":%d,"material_category":["wood"]}'):format(missing - parts_free() - parts_ordered()))
        end
    end
    if ready > 0 then dfhack.run_command_silent('autolabor', 'SIEGEOPERATE', '2', '6') end
    -- Siege operators are civilians: while df-ai's civilian alert holds
    -- them in its Safety burrow (indoor fort only), a gun outside it is
    -- unmanned (gamelog "Fire bolt thrower: Forbidden area"). Said in the
    -- status so nobody counts these guns as the fort's defence during raids
    -- (FIX_PLAN 78, owner question Q31 in RALPH.md).
    local unmanned = 0
    if df.global.plotinfo.alerts.civ_alert_idx > 0 then
        local okh, HW = pcall(reqscript, 'dfai-hospital-water')
        local bs = okh and HW.alert_burrows() or {}
        for _, g in ipairs(GUNS) do
            local x, y = at(h, g[1], g[2])
            local b = dfhack.buildings.findAtTile(xyz2pos(x, y, z))
            if b and b:getType() == df.building_type.SiegeEngine and b:getBuildStage() >= b:getMaxBuildStage()
                and okh and not HW.in_shelter(bs, x, y, z) then
                unmanned = unmanned + 1
            end
        end
    end
    return ready, #GUNS, unmanned
end

-- the stair up to the roof, re-checked on every pass once the house stands.
-- Run 419 (Faintbridges 151): the inside up stair (house level) was gone,
-- removed by something since 'done' (natural soil floor again, no
-- construction), while the roof's down stair still stood: the roof and its
-- three west guns became their own walking area, a bookkeeper who had gone
-- up to fire a gun could never come down and died of thirst there, and
-- every other siege operator cancelled "Fire bolt thrower: Could not find
-- path" (91 in 3000 gamelog lines). A finished phase must keep checking the
-- path it depends on. Returns a note while repairing, nil when whole.
local function stair_repair(s, h)
    local note
    each(h, 'stair', function(x, y)
        local parts = {{h.z, df.tiletype_shape.STAIR_UP, df.construction_type.UpStair, 'up stair'},
                       {h.z + 1, df.tiletype_shape.STAIR_DOWN, df.construction_type.DownStair, 'roof stair'}}
        for _, p in ipairs(parts) do
            local z, shp, ctype, what = p[1], p[2], p[3], p[4]
            if not is_shape(x, y, z, shp) then
                local b = dfhack.buildings.findAtTile(xyz2pos(x, y, z))
                local a = S.attrs(x, y, z)
                if not b and a and (a.shape == df.tiletype_shape.FLOOR or a.shape == df.tiletype_shape.EMPTY) then
                    if place(df.building_type.Construction, ctype, x, y, z) then
                        s.stair_repairs = (s.stair_repairs or 0) + 1
                        print(('dfai-farmhouse: the %s at %d,%d,%d was gone: placed it again (repair %d)'):format(what, x, y, z, s.stair_repairs))
                    end
                end
                hurry(x, y, z)
                note = ('putting the %s back at %d,%d,%d (the roof was cut off; repairs so far %d)'):format(what, x, y, z, s.stair_repairs or 0)
            end
        end
    end)
    return note
end

-- the shell (wall ring, door, roof), re-checked on every pass once the
-- house stands, like the stair. Run 474 (Faintbridges 178): 21 of the 35
-- ring walls, the door and roof floors were gone (natural grass again, a
-- sapling on some) while the status still said "standing"; completed
-- constructions only go by a deliberate removal, a cave-in or a siege's
-- battering ram (wiki Siege, v53), and the house had seen four sieges.
-- Each piece put back is logged with the date so a repeat remover shows.
-- Returns a note while pieces are missing, nil when whole.
local function shell_repair(s, h, dry)
    local missing, placed = 0, 0
    local function put(what, btype, sub, x, y, z, ok_here)
        local b = dfhack.buildings.findAtTile(xyz2pos(x, y, z))
        if b then
            -- our own piece waiting for a builder; anything else (a siege
            -- engine standing on the roof edge) is left alone
            if b:getType() == btype then missing = missing + 1 if not dry then hurry(x, y, z) end end
            return
        end
        if not ok_here(x, y, z) then return end
        missing = missing + 1
        if dry then print(('  missing %s at %d,%d,%d'):format(what, x, y, z)) return end
        place(btype, sub, x, y, z)
        if dfhack.buildings.findAtTile(xyz2pos(x, y, z)) then
            placed = placed + 1
            hurry(x, y, z)
            s.shell_repairs = (s.shell_repairs or 0) + 1
            local line = ('%s at %d,%d,%d (%d-%d)'):format(what, x, y, z, df.global.cur_year, df.global.cur_year_tick)
            s.shell_log = s.shell_log or {}
            table.insert(s.shell_log, line)
            while #s.shell_log > 12 do table.remove(s.shell_log, 1) end
            print('dfai-farmhouse: the ' .. what .. ' was gone: placed it again: ' .. line)
        end
    end
    each(h, 'wall', function(x, y)
        if is_shape(x, y, h.z, df.tiletype_shape.WALL) then return end
        put('wall', df.building_type.Construction, df.construction_type.Wall, x, y, h.z, S.buildable)
    end)
    each(h, 'door', function(x, y)
        local b = dfhack.buildings.findAtTile(xyz2pos(x, y, h.z))
        if b and b:getType() == df.building_type.Door then return end
        put('door', df.building_type.Door, -1, x, y, h.z, S.buildable)
    end)
    -- roof: only open-air tiles beside a standing roof piece (a floor is
    -- built from a neighbour), never a tile another project built on
    local z = h.z + 1
    local function roofed(x, y)
        local a = S.attrs(x, y, z)
        return a and a.material == df.tiletype_material.CONSTRUCTION and a.shape ~= df.tiletype_shape.EMPTY
    end
    for u = 0, W - 1 do for v = 0, H - 1 do
        if cell(u, v) ~= 'stair' then
            local x, y = at(h, u, v)
            local a = S.attrs(x, y, z)
            if a and a.shape == df.tiletype_shape.EMPTY then
                put('roof floor', df.building_type.Construction, df.construction_type.Floor, x, y, z, function(x, y, z)
                    local f = dfhack.maps.getTileFlags(x, y, z)
                    if not f or f.flow_size > 0 then return false end
                    for dx = -1, 1 do for dy = -1, 1 do
                        if (dx ~= 0 or dy ~= 0) and roofed(x + dx, y + dy) then return true end
                    end end
                    return false
                end)
            end
        end
    end end
    if missing == 0 then return nil end
    return ('rebuilding %d missing wall/door/roof piece(s), %d placed this pass (repairs so far %d)'):format(missing, placed, s.shell_repairs or 0)
end

-- Parapet: roof edge walls where the roof can be walked onto from outside.
-- Run 553 (Faintbridges 197-12 siege, 35 invaders): 4 roof gun crew (inside
-- the shelter, Q42 (b)) were struck down by goblins with halberds ON the
-- roof at 50-53,33-37,165. The house stands against a slope: natural ramps
-- beside its east wall (60,28-37,164) climb onto any z+1 tile next to them,
-- and the house's own wall ring makes the roof edge such a tile, so the
-- roof was open ground for raiders. A roof edge tile is exposed when a tile
-- outside the box beside it is walkable at the roof's level, or is a ramp
-- one level down. Each exposed edge tile (constructed floor, no building)
-- gets a constructed wall, unless walling it would cut the roof stair off a
-- gun or door it reaches now (8-way flood over the roof); tiles next to a
-- door are tried last, so a gun room's doorway stays open. Up to 3 placed a
-- pass. Returns a note while walls are wanted, nil when none.
local ROOF_WALK = {}
for _, n in ipairs({'FLOOR', 'RAMP', 'STAIR_UP', 'STAIR_DOWN', 'STAIR_UPDOWN', 'BOULDER', 'PEBBLES', 'SHRUB', 'SAPLING', 'TWIG'}) do
    if df.tiletype_shape[n] then ROOF_WALK[df.tiletype_shape[n]] = true end
end
local function roof_plan(h)
    local z = h.z + 1
    local function inb(x, y) return x >= h.x1 and x <= h.x2 and y >= h.y1 and y <= h.y2 end
    local function standable(x, y, blocked)
        if blocked[x * 10000 + y] then return false end
        local a = S.attrs(x, y, z)
        if not a or not ROOF_WALK[a.shape] or a.shape == df.tiletype_shape.RAMP then return false end
        -- buildings by the game's own tile occupancy: siege engines and
        -- planned walls block, doors (Dynamic) and furniture pass
        local occ = dfhack.maps.getTileBlock(x, y, z).occupancy[x % 16][y % 16].building
        return occ ~= df.tile_building_occ.Obstacle and occ ~= df.tile_building_occ.Impassable
            and occ ~= df.tile_building_occ.Planned
    end
    local start
    each(h, 'stair', function(x, y) start = {x, y} end)
    local targets = {}
    for _, b in ipairs(df.global.world.buildings.all) do
        local t = b:getType()
        if b.z == z and inb(b.centerx, b.centery) and (t == df.building_type.SiegeEngine or t == df.building_type.Door) then
            targets[#targets + 1] = b
        end
    end
    local function flood(blocked)
        local seen, q = {}, {}
        if not start or not standable(start[1], start[2], blocked) then return seen end
        seen[start[1] * 10000 + start[2]] = true
        q[1] = start
        local i = 1
        while q[i] do
            local x, y = q[i][1], q[i][2]
            i = i + 1
            for dx = -1, 1 do for dy = -1, 1 do
                local nx, ny = x + dx, y + dy
                local k = nx * 10000 + ny
                if not seen[k] and inb(nx, ny) and standable(nx, ny, blocked) then seen[k] = true q[#q + 1] = {nx, ny} end
            end end
        end
        return seen
    end
    local function reached(seen)
        local r = {}
        for i, b in ipairs(targets) do
            local ok = false
            if b:getType() == df.building_type.Door then ok = seen[b.centerx * 10000 + b.centery]
            else
                for x = b.x1 - 1, b.x2 + 1 do for y = b.y1 - 1, b.y2 + 1 do if seen[x * 10000 + y] then ok = true end end end
            end
            r[i] = ok and true or false
        end
        return r
    end
    local blocked = {}
    local cands = {}
    for x = h.x1, h.x2 do for y = h.y1, h.y2 do
        local edge = x == h.x1 or x == h.x2 or y == h.y1 or y == h.y2
        local a = S.attrs(x, y, z)
        if edge and a and a.shape == df.tiletype_shape.FLOOR and a.material == df.tiletype_material.CONSTRUCTION then
            local b = dfhack.buildings.findAtTile(xyz2pos(x, y, z))
            local exposed = false
            for dx = -1, 1 do for dy = -1, 1 do
                local nx, ny = x + dx, y + dy
                if not inb(nx, ny) then
                    local a1 = S.attrs(nx, ny, z)
                    local a0 = S.attrs(nx, ny, h.z)
                    if (a1 and ROOF_WALK[a1.shape]) or (a0 and a0.shape == df.tiletype_shape.RAMP) then exposed = true end
                end
            end end
            if exposed then
                if b and b:getType() == df.building_type.Construction then
                    blocked[x * 10000 + y] = true   -- our wall waiting for a builder
                elseif not b then
                    local door_side = false
                    for _, d in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
                        local nb = dfhack.buildings.findAtTile(xyz2pos(x + d[1], y + d[2], z))
                        if nb and nb:getType() == df.building_type.Door then door_side = true end
                    end
                    cands[#cands + 1] = {x, y, door_side}
                end
            end
        end
    end end
    table.sort(cands, function(p, q)
        if p[3] ~= q[3] then return not p[3] end
        if p[1] ~= q[1] then return p[1] < q[1] end
        return p[2] < q[2]
    end)
    local base = reached(flood({}))
    local want, kept = {}, {}
    -- a gun or door the roof stair can't reach is manned from outside
    -- ground: walling the edge would cut it off, so wall nothing
    for i = 1, #targets do
        if not base[i] then return {}, cands, z, targets[i] end
    end
    for _, c in ipairs(cands) do
        local k = c[1] * 10000 + c[2]
        blocked[k] = true
        local r = reached(flood(blocked))
        local ok = true
        for i = 1, #targets do if base[i] and not r[i] then ok = false end end
        if ok then want[#want + 1] = c else blocked[k] = nil kept[#kept + 1] = c end
    end
    return want, kept, z
end
local function parapet(s, h, dry)
    local want, kept, z, cut = roof_plan(h)
    if cut then
        return ('parapet: none: the %s at %d,%d,%d is reached only from outside ground, not from the roof stair (%d open edge tile(s))'):format(
            df.building_type[cut:getType()], cut.centerx, cut.centery, cut.z, #kept)
    end
    if dry then
        for _, c in ipairs(want) do print(('  parapet wall at %d,%d,%d'):format(c[1], c[2], z)) end
        for _, c in ipairs(kept) do print(('  left open at %d,%d,%d (the only way to a gun or door)'):format(c[1], c[2], z)) end
    else
        local placed = 0
        for _, c in ipairs(want) do
            if placed >= 3 then break end
            if place(df.building_type.Construction, df.construction_type.Wall, c[1], c[2], z)
                and dfhack.buildings.findAtTile(xyz2pos(c[1], c[2], z)) then
                placed = placed + 1
                hurry(c[1], c[2], z)
                s.parapet_n = (s.parapet_n or 0) + 1
            end
        end
        if placed > 0 then
            print(('dfai-farmhouse: parapet: %d roof edge wall(s) ordered where the roof meets outside ground (%d-%d)'):format(placed, df.global.cur_year, df.global.cur_year_tick))
        end
    end
    if #want == 0 then
        if #kept > 0 then return ('parapet: roof sealed but %d edge tile(s) left open as the only way to a gun or door'):format(#kept) end
        return nil
    end
    return ('parapet: %d roof edge tile(s) open to outside ground, walling them (%d ordered so far)'):format(#want, s.parapet_n or 0)
end

local function house_plots(h)
    local out = {}
    for _, b in ipairs(df.global.world.buildings.other.FARM_PLOT) do
        if b.z == h.z and b.x1 >= h.x1 and b.x2 <= h.x2 and b.y1 >= h.y1 and b.y2 <= h.y2 then out[#out + 1] = b end
    end
    return out
end

-- A gun standing ABOVE the roof inside the house's footprint (a bunker's roof
-- turret built on the house roof, reached by its stair from the roof) is a
-- roof gun too: run 505, the 186-11 ambush at Faintbridges, gun 13333 at
-- z+2 over the house had 9 foes in front with a clear line and 0 operators
-- (its level was outside the shelter). Returns the highest such level, at
-- most 2 above the roof.
local function house_top(h)
    local top = h.z + 1
    for _, b in ipairs(df.global.world.buildings.all) do
        if b:getType() == df.building_type.SiegeEngine and b.z > top and b.z <= h.z + 3
            and b.centerx >= h.x1 and b.centerx <= h.x2 and b.centery >= h.y1 and b.centery <= h.y2 then
            top = b.z
        end
    end
    return top
end

-- Owner rule (RALPH Q42 (b)): the house and its roof are part of the
-- civilian shelter, so siege operators may man the roof guns during an
-- alert (two raids at two forts got 0 shots: "Fire bolt thrower: Forbidden
-- area"). The Safety burrow belongs to df-ai's C++ civilian alert
-- (population_military.cpp), which clears and re-floods it when it raises
-- the alert; this pass only ADDS the house box (floor level + roof level,
-- walls included) to every burrow of the active alert, so it is redone
-- within one pass after each raise. Writes nothing outside an alert.
-- Returns tiles added, tiles in the box, burrows touched.
local function shelter_house(h, dry)
    local al = df.global.plotinfo.alerts
    if al.civ_alert_idx <= 0 then return 0, 0, 0 end
    local okh, HW = pcall(reqscript, 'dfai-hospital-water')
    local bs = okh and HW.alert_burrows() or {}
    if #bs == 0 then return 0, 0, 0 end
    local added, total = 0, 0
    for z = h.z, house_top(h) do
        for x = h.x1, h.x2 do
            for y = h.y1, h.y2 do
                total = total + 1
                local p = xyz2pos(x, y, z)
                for _, b in ipairs(bs) do
                    if not dfhack.burrows.isAssignedTile(b, p) then
                        if not dry then dfhack.burrows.setAssignedTile(b, p, true) end
                        added = added + 1
                    end
                end
            end
        end
    end
    return added, total, #bs
end

-- The house piece was an island (run 480, FIX_PLAN 158): the burrow had the
-- 180 house/roof tiles but no walkable burrow tile joined them to the rest
-- of the shelter (r480p: 128 tiles reached from inside the house, 0 outside
-- it; the door opens onto yard tiles outside the burrow). DF keeps burrowed
-- civilians on burrow tiles, so in the 180-01 raid no operator could walk to
-- the roof: 0 manned samples on the 6 house guns in 27. shelter_path adds the
-- shortest walkable route from the house's own floor to the rest of the
-- shelter (at most PATH_MAX tiles), only while an alert is up and no live
-- invader or marauder stands within PATH_SAFE tiles (and 6 z) of any route
-- tile, checked every pass; when one comes near, the route tiles this pass
-- added are taken out again (the house stays in), so civilians are never
-- sent across a yard with a raider beside it. Route tiles are remembered in
-- s.path and forgotten when the alert ends (the C++ alert re-floods Safety
-- at every raise). Returns a note or nil.
local PATH_MAX, PATH_SAFE = 40, 25
local WALK = {}
for _, n in ipairs({'FLOOR', 'RAMP', 'STAIR_UP', 'STAIR_DOWN', 'STAIR_UPDOWN', 'BOULDER', 'PEBBLES', 'SHRUB', 'SAPLING', 'TWIG'}) do
    WALK[df.tiletype_shape[n]] = true
end
local function shp(x, y, z)
    local tt = dfhack.maps.getTileType(x, y, z)
    return tt and df.tiletype.attrs[tt].shape
end
local function in_box(h, x, y, z)
    return z >= h.z and z <= h.z + 1 and x >= h.x1 and x <= h.x2 and y >= h.y1 and y <= h.y2
end
local function in_all(bs, x, y, z)
    local p = xyz2pos(x, y, z)
    for _, b in ipairs(bs) do if not dfhack.burrows.isAssignedTile(b, p) then return false end end
    return true
end
local function step_nbs(x, y, z)
    local nb = {}
    for dx = -1, 1 do for dy = -1, 1 do
        if dx ~= 0 or dy ~= 0 then nb[#nb + 1] = {x + dx, y + dy, z} end
        if shp(x + dx, y + dy, z - 1) == df.tiletype_shape.RAMP then nb[#nb + 1] = {x + dx, y + dy, z - 1} end
    end end
    local sh = shp(x, y, z)
    if sh == df.tiletype_shape.STAIR_UP or sh == df.tiletype_shape.STAIR_UPDOWN then nb[#nb + 1] = {x, y, z + 1} end
    if sh == df.tiletype_shape.STAIR_DOWN or sh == df.tiletype_shape.STAIR_UPDOWN then nb[#nb + 1] = {x, y, z - 1} end
    if sh == df.tiletype_shape.RAMP then
        for dx = -1, 1 do for dy = -1, 1 do nb[#nb + 1] = {x + dx, y + dy, z + 1} end end
    end
    return nb
end
-- shortest route of walkable non-burrow tiles from a walkable burrow tile in
-- the house box to a burrow tile outside it; nil if none within PATH_MAX
local function route_to_shelter(h, bs)
    local function key(x, y, z) return (z * 1000 + y) * 1000 + x end
    local seen, par, q, qi, dist = {}, {}, {}, 1, {}
    for z = h.z, h.z + 1 do for x = h.x1, h.x2 do for y = h.y1, h.y2 do
        if WALK[shp(x, y, z)] and in_all(bs, x, y, z) then
            local k = key(x, y, z)
            seen[k] = true dist[k] = 0 q[#q + 1] = {x, y, z}
        end
    end end end
    if #q == 0 then return nil, 'no walkable house tile in the shelter' end
    local t0 = os.clock()
    while qi <= #q and os.clock() - t0 < 0.5 do
        local c = q[qi] qi = qi + 1
        local ck = key(c[1], c[2], c[3])
        local from_house = in_box(h, c[1], c[2], c[3])
        for _, n in ipairs(step_nbs(c[1], c[2], c[3])) do
            local k = key(n[1], n[2], n[3])
            if not seen[k] and WALK[shp(n[1], n[2], n[3])] and not in_box(h, n[1], n[2], n[3]) then
                seen[k] = true
                par[k] = c
                if in_all(bs, n[1], n[2], n[3]) then
                    if from_house then return {} end   -- already joined
                    local path, p = {}, c
                    while p and not in_box(h, p[1], p[2], p[3]) do
                        path[#path + 1] = p
                        p = par[key(p[1], p[2], p[3])]
                    end
                    return path
                end
                dist[k] = dist[ck] + 1
                if dist[k] <= PATH_MAX then q[#q + 1] = n end
            end
        end
    end
    return nil, ('no route of %d tiles or less'):format(PATH_MAX)
end
local function foe_near(path)
    local best
    for _, u in ipairs(df.global.world.units.active) do
        if (u.flags1.active_invader or u.flags1.marauder) and not u.flags1.caged
            and not u.flags1.inactive and not dfhack.units.isDead(u) then
            for _, p in ipairs(path) do
                local d = math.max(math.abs(u.pos.x - p[1]), math.abs(u.pos.y - p[2]))
                if math.abs(u.pos.z - p[3]) <= 6 and d <= PATH_SAFE and (not best or d < best) then best = d end
            end
        end
    end
    return best
end
local function shelter_path(s, h, dry, bs_dry)
    local al = df.global.plotinfo.alerts
    local bs
    if bs_dry then
        bs = bs_dry
    else
        if al.civ_alert_idx <= 0 then s.path = nil return nil end
        local okh, HW = pcall(reqscript, 'dfai-hospital-water')
        bs = okh and HW.alert_burrows() or {}
    end
    if #bs == 0 then return nil end
    -- tiles this alert's earlier passes added
    local mine = {}
    for _, t in ipairs(s.path or {}) do mine[#mine + 1] = t end
    local function drop_mine()
        for _, t in ipairs(mine) do
            for _, b in ipairs(bs) do dfhack.burrows.setAssignedTile(b, xyz2pos(t[1], t[2], t[3]), false) end
        end
        s.path = nil
    end
    local route, why
    if #mine > 0 then route = mine else route, why = route_to_shelter(h, bs) end
    if not route then return 'no route from the house to the shelter (' .. tostring(why) .. ')' end
    if #route == 0 then return nil end
    local d = foe_near(route)
    if d then
        if #mine > 0 and not dry then drop_mine() end
        return ('route to the house held: a raider %d tile(s) from it'):format(d)
    end
    if #mine > 0 then return nil end
    if not dry then
        for _, t in ipairs(route) do
            for _, b in ipairs(bs) do dfhack.burrows.setAssignedTile(b, xyz2pos(t[1], t[2], t[3]), true) end
        end
        s.path = route
    end
    return ('%d route tile(s) %s the shelter to the house (%d-%d)'):format(#route, dry and 'would join' or 'join',
        df.global.cur_year, df.global.cur_year_tick)
end

-- The same shelter join for any other walled gun post outside the fort
-- (owner Q46 (a), run 524: dfai-bunker's yard bunkers; 189-11 siege: 4
-- bunker guns, 0 manned). h = {x1, y1, x2, y2, z}: the post's floor level,
-- its roof level above. st = a table the caller keeps (and persists) per
-- post for the route tiles it added (st.path).
function shelter_box(h, dry) return shelter_house(h, dry) end
function shelter_top(h) return house_top(h) end
function shelter_route(st, h, dry, bs) return shelter_path(st, h, dry, bs) end
function route_of(h, bs) return route_to_shelter(h, bs) end

-- Fast join (run 498, FIX_PLAN 158): the main pass runs every 600 ticks, but
-- df-ai's C++ alert clears and re-floods the Safety burrow at the raise, so
-- for up to a pass the roof is outside the shelter. In the 184-10 siege at
-- Faintbridges 10 of 11 guns were manned in peace, the raise sent every
-- operator off the roof ("Forbidden area", fire jobs suspended), the house
-- rejoined ~1850 ticks later and the yard route stayed held (raiders near), so
-- 0 manned in 14 samples, 0 shots. This watcher checks two house tiles every
-- WATCH_TICKS while an alert is up and adds the house box at once when they
-- are missing, so operators already on the roof stand on shelter tiles and
-- dfai-turretwatch's unsuspend finds the guns inside it.
local WATCH_KEY, WATCH_TICKS = KEY .. '-watch', 5

-- Same-tick shelter (run 542, FIX_PLAN 189): the fast watcher above is still
-- 1-5 ticks late, and DF checks the gun crews in between: at the 195-07-13
-- raise 9 operators cancelled "Fire bolt thrower: Forbidden area", left by
-- the door for the fort and 5 died in the yard; 0 of 11 guns manned all
-- siege. df-ai (plugin from run 542) box-adds every box a helper hands it
-- in the same update as its re-flood. In memory only: sent every pass.
function publish_shelter_keep(key, boxes)
    local okp, ai = pcall(require, 'plugins.df-ai')
    if not okp or not ai.set_shelter_keep then return nil end
    local t = {}
    for _, b in ipairs(boxes) do
        t[#t + 1] = ('%d,%d,%d,%d,%d,%d'):format(b.x1, b.y1, b.z, b.x2, b.y2, b.z2 or (b.z + 1))
    end
    local ok, n = pcall(ai.set_shelter_keep, key, table.concat(t, ';'))
    return ok and n or nil
end
local watch = {h = nil, seen = nil}
local function house_watch()
    if not dfhack.isMapLoaded() or df.global.gamemode ~= df.game_mode.DWARF then return end
    local al = df.global.plotinfo.alerts
    if al.civ_alert_idx <= 0 then watch.seen = nil return end
    local h = watch.h
    if not h then return end
    local now = df.global.world.frame_counter
    watch.seen = watch.seen or now
    local okh, HW = pcall(reqscript, 'dfai-hospital-water')
    local bs = okh and HW.alert_burrows() or {}
    if #bs == 0 then return end
    local cx, cy = (h.x1 + h.x2) // 2, (h.y1 + h.y2) // 2
    if in_all(bs, cx, cy, h.z) and in_all(bs, cx, cy, h.z + 1) then return end
    local added = shelter_house(h)
    if added > 0 then
        local s = load()
        s.fast_n = (s.fast_n or 0) + 1
        s.fast_last = ('%d tile(s) at %d-%d, %d tick(s) after the alert was seen'):format(
            added, df.global.cur_year, df.global.cur_year_tick, now - watch.seen)
        s.shelter_note = ('%d house/roof tile(s) added to the shelter (%d-%d, fast)'):format(
            added, df.global.cur_year, df.global.cur_year_tick)
        save(s)
        print('dfai-farmhouse: fast shelter join: ' .. s.fast_last)
    end
end

-- Raid lock (owner Q51 (a), run 554; FIX_PLAN 199): the 197-12 siege killed
-- 4 gun crew on the west roof, which only the house stair reaches, so the
-- raiders most likely came in through the ground door. While a live invader
-- or marauder that can walk to the door's outside (or flies) stands within
-- LOCK_NEAR tiles and 6 z of it, the house's ground door is locked: crew
-- already inside stay at the guns, late crew can't get in (owner's choice).
-- It opens again once none has been within LOCK_FAR for LOCK_QUIET ticks, or
-- at once when someone inside the house gets badly thirsty. Only a lock this
-- script set is ever lifted (a player's lock stays), and nothing is locked
-- while a creature stands in the doorway (checked in the same tick).
local DOOR_KEY, DOOR_TICKS = KEY .. '-door', 20
local LOCK_NEAR, LOCK_FAR, LOCK_QUIET, LOCK_THIRST = 20, 25, 300, 50000
local function house_door(h)
    local found
    each(h, 'door', function(x, y)
        local b = dfhack.buildings.findAtTile(xyz2pos(x, y, h.z))
        if b and b:getType() == df.building_type.Door and b:getBuildStage() == b:getMaxBuildStage() then found = b end
    end)
    return found
end
-- walkable tiles just outside the ring next to the door
local function door_outside(h, d)
    local t = {}
    for ox = -1, 1 do for oy = -1, 1 do
        local x, y = d.x1 + ox, d.y1 + oy
        if x < h.x1 or x > h.x2 or y < h.y1 or y > h.y2 then
            local p = xyz2pos(x, y, h.z)
            if dfhack.maps.isValidTilePos(p) and dfhack.maps.getWalkableGroup(p) ~= 0 then t[#t + 1] = p end
        end
    end end
    return t
end
-- nearest live foe that can get to the door (Chebyshev tiles), or nil
function door_foe(h, d, outs)
    local best, bu
    for _, u in ipairs(df.global.world.units.active) do
        if (u.flags1.active_invader or u.flags1.marauder) and not u.flags1.caged and not u.flags1.chained
            and not u.flags1.inactive and not dfhack.units.isDead(u) and math.abs(u.pos.z - d.z) <= 6 then
            local dist = math.max(math.abs(u.pos.x - d.x1), math.abs(u.pos.y - d.y1))
            if dist <= LOCK_FAR and (not best or dist < best) then
                local cr = df.creature_raw.find(u.race)
                local ca = cr and cr.caste[u.caste]
                local ok = ca and ca.flags.FLIER
                if not ok then
                    for _, p in ipairs(outs) do
                        if dfhack.maps.canWalkBetween(u.pos, p) then ok = true break end
                    end
                end
                if ok then best, bu = dist, u end
            end
        end
    end
    return best, bu
end
local function thirsty_inside(h)
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        local p = u.pos
        if p.z >= h.z and p.z <= house_top(h) and p.x >= h.x1 and p.x <= h.x2 and p.y >= h.y1 and p.y <= h.y2
            and u.counters2.thirst_timer > LOCK_THIRST then return u end
    end
end
local door_h, door_err = nil, nil
local function door_watch()
    if not dfhack.isMapLoaded() or df.global.gamemode ~= df.game_mode.DWARF then return end
    local h = door_h
    if not h then return end
    local d = house_door(h)
    if not d then return end
    local st = dfhack.persistent.getSiteData(DOOR_KEY, {})
    local now = df.global.world.frame_counter
    local mine = st.locked == d.id
    local changed = false
    -- Unlocked by someone else (or the door was rebuilt): forget our lock AND
    -- save it, or the status keeps saying "locked" for good (run 560: the
    -- door stood open 40000 ticks after the 199-03 siege while the status
    -- still read "house door locked (raiders near)").
    if st.locked and (not mine or not d.door_flags.forbidden) then
        st.locked, st.quiet_since = nil, nil
        st.note = ('unlocked %d-%d: opened by someone else'):format(df.global.cur_year, df.global.cur_year_tick)
        mine, changed = false, true
    end
    local dist, u = door_foe(h, d, door_outside(h, d))
    if not mine then
        if dist and dist <= LOCK_NEAR and not d.door_flags.forbidden and not thirsty_inside(h) then
            local _, occ = dfhack.maps.getTileFlags(xyz2pos(d.x1, d.y1, d.z))
            if occ and not occ.unit and not occ.unit_grounded then
                d.door_flags.forbidden = true
                st.locked, st.quiet_since = d.id, nil
                st.n = (st.n or 0) + 1
                st.note = ('locked %d-%d: %s %d tile(s) from the door'):format(df.global.cur_year, df.global.cur_year_tick,
                    dfhack.units.getReadableName(u):gsub('[\128-\255]', '?'), dist)
                print('dfai-farmhouse: house door ' .. st.note)
                changed = true
            end
        end
    else
        local thirsty = thirsty_inside(h)
        if dist then st.quiet_since = nil
        elseif not st.quiet_since or now < st.quiet_since then st.quiet_since = now changed = true end
        if thirsty or (st.quiet_since and now - st.quiet_since >= LOCK_QUIET) then
            d.door_flags.forbidden = false
            st.locked, st.quiet_since = nil, nil
            st.note = ('unlocked %d-%d: %s'):format(df.global.cur_year, df.global.cur_year_tick,
                thirsty and 'someone inside needs a drink' or 'no raider near for a while')
            print('dfai-farmhouse: house door ' .. st.note)
            changed = true
        end
    end
    if changed then dfhack.persistent.saveSiteData(DOOR_KEY, st) end
end
function door_status()
    local st = dfhack.persistent.getSiteData(DOOR_KEY, {})
    local t = st.locked and 'house door locked (raiders near)' or 'house door open'
    if st.n then t = t .. ('; raid locks %d, last %s'):format(st.n, st.note or '?') end
    return t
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
    if s.phase == 'done' or s.phase == 'plots' then
        publish_shelter_keep(KEY, {{x1 = h.x1, y1 = h.y1, x2 = h.x2, y2 = h.y2, z = h.z, z2 = house_top(h)}})
    end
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
        local by_group = {}
        for _, p in ipairs(house_plots(h)) do
            local g = plot_group(p)
            by_group[g] = by_group[g] or seeds_by_plant(g)
            local note = pick_crops(p, by_group[g])
            if note then
                s.crop_note = ('%s (%d-%d)'):format(note, df.global.cur_year, df.global.cur_year_tick)
                print('dfai-farmhouse: ' .. note)
            end
        end
        if s.phase == 'done' then
            local crops = {}
            for _, p in ipairs(house_plots(h)) do
                local pr = df.plant_raw.find(p.plant_id[df.global.cur_season])
                crops[#crops + 1] = pr and pr.name or 'fallow'
            end
            local sa = shelter_house(h)
            if sa > 0 then
                s.shelter_note = ('%d house/roof tile(s) added to the shelter (%d-%d)'):format(sa, df.global.cur_year, df.global.cur_year_tick)
                print('dfai-farmhouse: ' .. s.shelter_note)
            end
            local pn = shelter_path(s, h)
            if pn then
                if (pn:match('^[^:(]+') or pn) ~= ((s.path_note or ''):match('^[^:(]+') or '') then print('dfai-farmhouse: ' .. pn) end
                s.path_note = pn
            end
            local r, t, un = guns(s, h)
            s.last = ('farm house: standing, growing %s; roof guns %d of %d%s'):format(table.concat(crops, ', '), r, t,
                un > 0 and (' (%d unmanned: the civilian alert keeps the operators indoors)'):format(un) or '')
            if s.crop_note then s.last = s.last .. '; last crop change: ' .. s.crop_note end
            if s.shelter_note then s.last = s.last .. '; alert shelter: ' .. s.shelter_note end
            if s.path_note then s.last = s.last .. '; route: ' .. s.path_note end
            local rep = stair_repair(s, h)
            if rep then s.last = s.last .. '; ' .. rep end
            local sh = shell_repair(s, h)
            if sh then s.last = s.last .. '; ' .. sh end
            local pp = parapet(s, h)
            if pp then s.last = s.last .. '; ' .. pp end
        end
    end
end

local function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local ok, err = pcall(step, s)
    if not ok then s.last = 'farm house: error: ' .. tostring(err) end
    watch.h = (s.phase == 'done' and s.house) or nil
    door_h = ((s.phase == 'done' or s.phase == 'plots') and s.house) or nil
    save(s)
end

function status()
    local s = load()
    local t = s.last or 'farm house: idle'
    if s.fast_n then t = t .. ('; fast shelter joins %d (last %s)'):format(s.fast_n, s.fast_last or '?') end
    if watch.err then t = t .. '; shelter watch error: ' .. watch.err end
    local okd, dn = pcall(door_status)
    t = t .. '; ' .. (okd and dn or ('door status error: ' .. tostring(dn)))
    if door_err then t = t .. '; door watch error: ' .. door_err end
    return t
end

if dfhack_flags.module then return end
local args = {...}
local cmd = args[1]
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 600, 'ticks', tick)
    repeatUtil.scheduleEvery(WATCH_KEY, WATCH_TICKS, 'ticks', function()
        local ok, err = pcall(house_watch)
        if not ok then watch.err = tostring(err) end
    end)
    repeatUtil.scheduleEvery(DOOR_KEY, DOOR_TICKS, 'ticks', function()
        local ok, err = pcall(door_watch)
        door_err = (not ok) and tostring(err) or nil
    end)
    dfhack.timeout(1, 'ticks', tick)
    print('farm house: started')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    repeatUtil.cancel(WATCH_KEY)
    repeatUtil.cancel(DOOR_KEY)
    print('farm house: stopped')
elseif cmd == 'crops' then
    -- dry run: usable seeds and empty tiles per house plot, nothing changed
    local h = load().house
    if not h then print('no farm house') return end
    for _, p in ipairs(house_plots(h)) do
        local g = plot_group(p)
        local seeds = seeds_by_plant(g)
        local cur = p.plant_id[df.global.cur_season]
        print(('plot %d group %d: %s, %d empty tile(s), %d usable seed(s) of it'):format(
            p.id, g, plant_name(cur), empty_tiles(p), cur >= 0 and (seeds[cur] or 0) or 0))
    end
elseif cmd == 'shelter' then
    -- dry run: how much of the house box the active alert's burrows lack,
    -- and the same against the "Safety" burrow even with no alert up
    local h = load().house
    if not h then print('no farm house') return end
    local a, t, nb = shelter_house(h, true)
    print(('alert %d: %d of %d house/roof tile(s) missing from %d alert burrow(s)'):format(
        df.global.plotinfo.alerts.civ_alert_idx, a, t, nb))
    for _, b in ipairs(df.global.plotinfo.burrows.list) do
        if b.name == 'Safety' then
            local inb, all = 0, 0
            for z = h.z, h.z + 1 do for x = h.x1, h.x2 do for y = h.y1, h.y2 do
                all = all + 1
                if dfhack.burrows.isAssignedTile(b, xyz2pos(x, y, z)) then inb = inb + 1 end
            end end end
            print(('Safety burrow %d: %d of %d house/roof tile(s) inside'):format(b.id, inb, all))
            -- the walkable route that would join the house piece to the rest of it
            local note = shelter_path({}, h, true, {b})
            print('route: ' .. (note or 'house already joined to the shelter (or not in it)'))
            local rt = route_to_shelter(h, {b})
            if rt and #rt > 0 then
                local t = {}
                for _, p in ipairs(rt) do t[#t + 1] = ('%d,%d,%d'):format(p[1], p[2], p[3]) end
                print('  ' .. table.concat(t, ' '))
            end
        end
    end
elseif cmd == 'shell' then
    -- dry run: wall/door/roof pieces the done phase would put back, plus the
    -- dated repair log
    local s = load()
    if not s.house then print('no farm house') return end
    local n = shell_repair(s, s.house, true)
    print(n or 'shell whole')
    for _, l in ipairs(s.shell_log or {}) do print('  repaired ' .. l) end
elseif cmd == 'door' then
    -- dry run: the house door, its lock, the nearest raider that can reach it
    local s = load()
    if not s.house then print('no farm house') return end
    local d = house_door(s.house)
    if not d then print('no finished house door') return end
    local outs = door_outside(s.house, d)
    local dist, u = door_foe(s.house, d, outs)
    print(('door %d at %d,%d,%d locked %s; %d outside tile(s); nearest raider that can reach it: %s'):format(d.id, d.x1, d.y1, d.z,
        tostring(d.door_flags.forbidden), #outs, dist and (('%d tile(s), unit %d'):format(dist, u.id)) or 'none within ' .. LOCK_FAR))
    print(door_status())
    if args[2] == 'test' then
        -- one lock + unlock cycle through door_watch with a pretend raider,
        -- both in the same game tick (the door is never left locked);
        -- results in _G.dfai_farmhouse_door_test
        local real, touched = door_foe, false
        _G.dfai_farmhouse_door_test = 'pending'
        dfhack.timeout(1, 'ticks', function()
            local ok, err = pcall(function()
                local st0 = dfhack.persistent.getSiteData(DOOR_KEY, {})
                if st0.locked then error('door already locked by the watcher') end
                if d.door_flags.forbidden then error('door already locked by hand') end
                door_h = s.house
                touched = true
                local cit = dfhack.units.getCitizens(true)[1]
                door_foe = function() return 5, cit end
                door_watch()
                local a = d.door_flags.forbidden
                door_foe = function() return nil end
                local st = dfhack.persistent.getSiteData(DOOR_KEY, {})
                st.quiet_since = df.global.world.frame_counter - LOCK_QUIET - 1
                dfhack.persistent.saveSiteData(DOOR_KEY, st)
                door_watch()
                local b = d.door_flags.forbidden
                dfhack.persistent.saveSiteData(DOOR_KEY, st0)   -- test leaves no record
                return ('locked after pretend raider: %s; locked after quiet: %s'):format(tostring(a), tostring(b))
            end)
            door_foe = real
            if touched and not ok and d.door_flags.forbidden then d.door_flags.forbidden = false end
            _G.dfai_farmhouse_door_test = ok and err or ('error: ' .. tostring(err))
        end)
    end
elseif cmd == 'parapet' then
    -- dry run: roof edge tiles open to outside ground that would be walled
    local s = load()
    if not s.house then print('no farm house') return end
    local t0 = os.clock()
    print(parapet(s, s.house, true) or 'parapet: no roof edge tile open to outside ground')
    print(('(%.3f s)'):format(os.clock() - t0))
elseif cmd == 'find' then
    local site, why = find_site()
    if not site then print('no site: ' .. tostring(why)) return end
    print(('site %d,%d..%d,%d level %d, door on the %s side'):format(site.x1, site.y1, site.x2, site.y2, site.z, site.side))
else
    print(status())
end
