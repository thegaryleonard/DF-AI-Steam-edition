-- dfai-hospital-water: every hospital has water that lasts, close by.
--
-- User (2026-11-29): "make some sort of water seeking hospital service?
-- dudes are hurt and cant heal without it and its going to drag the fort
-- down always". Patients in bed drink only what orderlies carry to them in
-- buckets, filled at a well or a Water Source zone. Boatsbrands' patients
-- went without 2,066 times ("Give water: No water source") while the
-- cistern well was dry; Polishring's were 50 levels above their only lake.
--
-- Once a game day:
--   1. lasting water: wells over water that isn't df-ai's cistern, and Water
--      Source zones. With none, a Water Source zone goes on the nearest
--      reachable natural water outside the caverns, and dfai-wellshaft is
--      asked for a well (it digs down to a lake if it has to).
--   2. each hospital is "served" when a dwarf can walk from it to lasting
--      water within REACH tiles. If none is, a new hospital is ordered from
--      dfai-build right beside the nearest lasting water (once per water
--      point), so the wounded lie by the well.
--   3. buckets: every hospital keeps BUCKETS_PER of its own, and the fort
--      makes more (wood) when free buckets run short of the wounded.
--   4. thirsty patients are reported (thirst 40000+; 75000 kills).
--   5. winter reserve: where the surface water freezes (a cold region, or
--      ice seen on the fort's water), df-ai's underground cistern is filled
--      by bucket through one of its well holes (a Pond zone, switched off
--      at 3/7 and on again under 2/7) while there is liquid water to carry,
--      and its wells count as water for the hospitals. Underground water
--      doesn't freeze. Wetpage (temperature 41): 4 patients died of thirst,
--      all in midwinter, with no well possible. Ice seen is written to
--      dfhack-config/dfai-freeze.json, which new_fort.py's site picking reads.
--   dfai-hospital-water start | now | status
--@module = true

local repeatUtil = require('repeat-util')
local utils = require('utils')
local KEY = 'dfai-hospital-water'
local REACH = 40
local BUCKETS_PER = 5
local FREEZE_BELOW = 60      -- region temperature; new_fort.py's default too
local RESERVE_FULL, RESERVE_LOW = 3, 2   -- water depth (of 7) under the well hole

local function load() return dfhack.persistent.getSiteData(KEY, {ordered = {}}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end
local function attrs(x, y, z) local t = dfhack.maps.getTileType(x, y, z) return t and df.tiletype.attrs[t] end
local Sh = df.tiletype_shape

local function main_group()
    local gs = {}
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        local g = dfhack.maps.getWalkableGroup(u.pos)
        if g ~= 0 then gs[g] = (gs[g] or 0) + 1 end
    end
    local best, bn
    for g, n in pairs(gs) do if not bn or n > bn then best, bn = g, n end end
    return best
end

-- a walkable tile next to x,y,z in group g (or x,y,z itself)
local function stand(x, y, z, g)
    for _, d in ipairs({{0, 0}, {1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1}}) do
        local p = xyz2pos(x + d[1], y + d[2], z)
        if dfhack.maps.isValidTilePos(p) and dfhack.maps.getWalkableGroup(p) == g and g ~= 0 then return p end
    end
end

local function in_cistern(x, y, z)
    local ok, ai = pcall(require, 'plugins.df-ai')
    if not ok or not ai.planned_room_at then return false end
    local ok2, d = pcall(ai.planned_room_at, x, y, x, y, z)
    return ok2 and type(d) == 'string' and d:find('^cistern') ~= nil
end

local function region_temp()
    local site = dfhack.world.getCurrentSite()
    if not site then return 100 end
    local ok, r = pcall(function() return df.global.world.world_data.region_map[site.pos.x]:_displace(site.pos.y) end)
    return ok and r and r.temperature or 100
end

local function frozen_at(x, y, z)
    for _, zz in ipairs({z, z - 1}) do
        local a = attrs(x, y, zz)
        if a and a.material == df.tiletype_material.FROZEN_LIQUID then return true end
    end
    return false
end

local function freezes(s) return s.froze or region_temp() < FREEZE_BELOW end

-- lasting water the fort can walk to: {x, y, z, p (where to stand), what}
-- (with reserve = true, wells over df-ai's cistern count too: in a fort
-- whose surface water freezes the filled cistern is the winter water)
local function water_points(g, reserve)
    local out = {}
    for _, b in ipairs(df.global.world.buildings.other.WELL) do
        if b:getBuildStage() >= b:getMaxBuildStage() then
            for z = b.z - 1, math.max(0, b.z - 100), -1 do
                local f = dfhack.maps.getTileFlags(b.x1, b.y1, z)
                if not f then break end
                if f.flow_size >= 1 and not f.liquid_type then
                    local cis = in_cistern(b.x1, b.y1, z)
                    if not cis or reserve then
                        local p = stand(b.x1, b.y1, b.z, g)
                        if p then out[#out + 1] = {x = b.x1, y = b.y1, z = b.z, p = p, what = cis and 'reserve well' or 'well'} end
                    end
                    break
                end
                local a = attrs(b.x1, b.y1, z)
                if not (a and (a.shape == Sh.EMPTY or a.shape == Sh.RAMP_TOP)) then break end
            end
        end
    end
    for _, z in ipairs(df.global.world.buildings.other.ANY_ZONE) do
        -- only a zone with liquid water in it (a dry one at Wetpage counted
        -- as the fort's winter water)
        local wet = false
        if z.type == df.civzone_type.WaterSource then
            for x = z.x1, z.x2 do for y = z.y1, z.y2 do for _, zz in ipairs({z.z, z.z - 1}) do
                local f = dfhack.maps.getTileFlags(x, y, zz)
                if f and f.flow_size > 0 and not f.liquid_type then wet = true end
            end end end
        end
        if wet and not frozen_at(z.x1, z.y1, z.z) then
            local p = stand(z.x1, z.y1, z.z, g) or stand(z.x1, z.y1, z.z + 1, g)
            if p then out[#out + 1] = {x = z.x1, y = z.y1, z = z.z, p = p, what = 'water source', surface = dfhack.maps.getTileFlags(z.x1, z.y1, z.z).outside} end
        end
    end
    return out
end

-- DF 53: a hospital is a zone assigned to a Hospital location
local function hospitals()
    local out = {}
    local site = dfhack.world.getCurrentSite()
    if not site then return out end
    local hosp = {}
    for _, ab in ipairs(site.buildings) do
        if ab:getType() == df.abstract_building_type.HOSPITAL then hosp[ab.id] = ab end
    end
    for _, z in ipairs(df.global.world.buildings.other.ANY_ZONE) do
        local ab = z.location_id ~= -1 and hosp[z.location_id]
        if ab then out[#out + 1] = {zone = z, ab = ab, x = (z.x1 + z.x2) // 2, y = (z.y1 + z.y2) // 2, z = z.z} end
    end
    return out
end

local function dist(a, b) return math.abs(a.x - b.x) + math.abs(a.y - b.y) + 3 * math.abs(a.z - b.z) end

-- natural water (not a cavern, not the cistern) a dwarf can stand beside:
-- the nearest few to the fort, by a cheap block pass (one level per call)
local scan
local function find_natural(g, done)
    local blocks = {}
    for _, b in ipairs(df.global.world.map.map_blocks) do
        blocks[#blocks + 1] = b
    end
    local i, best, bd = 1, nil, nil
    local e = dfhack.units.getCitizens(true)[1]
    if not e then done(nil) return end
    local function step()
        for _ = 1, 40 do
            local b = blocks[i]
            if not b then done(best) return end
            i = i + 1
            for x = 0, 15, 2 do for y = 0, 15, 2 do
                local d = b.designation[x][y]
                if d.flow_size >= 3 and not d.liquid_type and not d.feature_local and not d.feature_global then
                    local px, py, pz = b.map_pos.x + x, b.map_pos.y + y, b.map_pos.z
                    if not in_cistern(px, py, pz) then
                        local p = stand(px, py, pz, g) or stand(px, py, pz + 1, g)
                        if p then
                            local dd = dist({x = px, y = py, z = pz}, e.pos)
                            if not bd or dd < bd then best, bd = {x = px, y = py, z = pz, p = p}, dd end
                        end
                    end
                end
            end end
        end
        dfhack.timeout(1, 'ticks', step)
    end
    step()
end

-- a 1-tile Water Source zone (quickfort zone 'w') on the water's edge tile
local function make_water_source(w)
    local dir = dfhack.getDFPath() .. '/dfhack-config/blueprints/dfai-gen'
    dfhack.filesystem.mkdir_recursive(dir)
    local f = io.open(dir .. '/watersource.csv', 'w')
    f:write('#zone label(ws)\nw\n')
    f:close()
    return dfhack.run_command_silent('quickfort', 'run', 'dfai-gen/watersource.csv', '-c', ('%d,%d,%d'):format(w.x, w.y, w.z))
end

-- ice on any Water Source zone: this fort's water freezes (remembered, and
-- written down for site picking)
local function watch_ice(s)
    if s.froze then return end
    for _, z in ipairs(df.global.world.buildings.other.ANY_ZONE) do
        if z.type == df.civzone_type.WaterSource and frozen_at(z.x1, z.y1, z.z) then
            s.froze = true
            pcall(function()
                local json = require('json')
                local path = dfhack.getDFPath() .. '/dfhack-config/dfai-freeze.json'
                local ok, d = pcall(json.decode_file, path)
                d = ok and type(d) == 'table' and d or {}
                d.froze = d.froze or {}
                local site = dfhack.world.getCurrentSite()
                d.froze[dfhack.world.ReadWorldFolder() .. '/' .. tostring(site and site.id)] = region_temp()
                json.encode_file(d, path)
            end)
            dfhack.gui.showAnnouncement('The fort\'s water has frozen. The wounded drink from the underground reserve now.', COLOR_LIGHTCYAN, false)
            return
        end
    end
end

-- depth (0-7) of the first water under an open column
local function water_below(x, y, z)
    for zz = z - 1, math.max(0, z - 30), -1 do
        local f = dfhack.maps.getTileFlags(x, y, zz)
        if not f then return 0 end
        if f.flow_size > 0 and not f.liquid_type then return f.flow_size end
        local a = attrs(x, y, zz)
        if not (a and (a.shape == Sh.EMPTY or a.shape == Sh.RAMP_TOP)) then return 0 end
    end
    return 0
end

local function pond_at(x, y, z)
    for _, b in ipairs(df.global.world.buildings.other.ACTIVITY_ZONE) do
        if b.type == df.civzone_type.Pond and b.z == z and b.x1 <= x and b.x2 >= x and b.y1 <= y and b.y2 >= y then return b end
    end
end

-- fill df-ai's underground cistern before winter: a Pond zone over one of
-- its open well holes (the last one; df-ai builds wells over the others
-- once there's water under them)
local function winter_reserve(s, g)
    local okp, ai = pcall(require, 'plugins.df-ai')
    if not okp or not ai.planned_wells then return 'winter reserve: needs the newer df-ai plugin' end
    local wells = {}
    for x, y, z in (ai.planned_wells() or ''):gmatch('(%d+),(%d+),(%d+),%d') do
        wells[#wells + 1] = {x = tonumber(x), y = tonumber(y), z = tonumber(z)}
    end
    if #wells == 0 then return 'winter reserve: no underground cistern planned yet' end
    local depth = 0
    for _, w in ipairs(wells) do w.depth = water_below(w.x, w.y, w.z) depth = math.max(depth, w.depth) end
    local hole
    for i = #wells, 1, -1 do
        local w = wells[i]
        local a = attrs(w.x, w.y, w.z)
        if a and a.shape == Sh.EMPTY and stand(w.x, w.y, w.z, g) then hole = w break end
    end
    if not hole then return ('winter reserve: cistern %d/7 deep; no open well hole a dwarf can reach to pour into'):format(depth) end
    local zone = pond_at(hole.x, hole.y, hole.z)
    if not zone and depth < RESERVE_FULL then
        local dir = dfhack.getDFPath() .. '/dfhack-config/blueprints/dfai-gen'
        dfhack.filesystem.mkdir_recursive(dir)
        local f = io.open(dir .. '/winterpond.csv', 'w')
        f:write('#zone label(reserve)\np{name="Winter Water Reserve"}\n')
        f:close()
        dfhack.run_command_silent('quickfort', 'run', 'dfai-gen/winterpond.csv', '-c', ('%d,%d,%d'):format(hole.x, hole.y, hole.z))
        zone = pond_at(hole.x, hole.y, hole.z)
        if zone then dfhack.gui.showAnnouncement('Dwarves will carry water down to the underground cistern for the winter.', COLOR_LIGHTCYAN, false) end
    end
    local state = 'not filling'
    if zone then
        if depth >= RESERVE_FULL then zone.spec_sub_flag.active = false
        elseif depth < RESERVE_LOW then zone.spec_sub_flag.active = true end
        state = zone.spec_sub_flag.active and 'filling by bucket' or 'full enough, pond off'
    end
    return ('winter reserve: cistern %d/7 deep under the well (%d,%d,%d), %s'):format(depth, hole.x, hole.y, hole.z, state)
end

local function step(s)
    local g = main_group()
    if not g then return 'no citizens' end
    local cits = dfhack.units.getCitizens(true)
    watch_ice(s)
    local cold = freezes(s)
    local waters = water_points(g, cold)
    local hosps = hospitals()
    local wounded, thirsty = 0, {}
    for _, u in ipairs(cits) do
        if #u.body.wounds > 0 and u.flags1.on_ground then
            wounded = wounded + 1
            if u.counters2.thirst_timer >= 40000 then thirsty[#thirsty + 1] = u end
        end
    end
    local report = {}

    -- 1. no lasting water at all: a water source on natural water, and a well
    if #waters == 0 then
        if not scan then
            scan = true
            find_natural(g, function(w)
                scan = false
                local s2 = load()
                if w then
                    make_water_source(w)
                    s2.note = ('a Water Source zone at %d,%d level %d'):format(w.x, w.y, w.z)
                else
                    s2.note = 'no natural water the fort can reach'
                end
                save(s2)
            end)
        end
        pcall(function()
            local a = hosps[1] or {x = cits[1].pos.x, y = cits[1].pos.y, z = cits[1].pos.z}
            reqscript('dfai-wellshaft').request_at(a.x, a.y, a.z)
        end)
        report[#report + 1] = 'no lasting water yet: looking for some, and asked for a well'
    end

    -- 2. hospital beds beside lasting water, enough for the wounded
    local served, beds = 0, 0
    for _, h in ipairs(hosps) do
        local hp = stand(h.x, h.y, h.z, g)
        for _, w in ipairs(waters) do
            if hp and dist(h, w) <= REACH and dfhack.maps.canWalkBetween(hp, w.p) then served = served + 1 h.served = w break end
        end
        if h.served then
            local zn = h.zone
            for _, b in ipairs(df.global.world.buildings.other.BED) do
                if b.z == zn.z and b.x1 >= zn.x1 and b.x1 <= zn.x2 and b.y1 >= zn.y1 and b.y1 <= zn.y2 then beds = beds + 1 end
            end
        end
        -- 3a. the hospital keeps buckets of its own
        if h.ab.contents.desired_buckets < BUCKETS_PER then h.ab.contents.desired_buckets = BUCKETS_PER end
    end
    -- a hospital on order goes straight after the room being dug now, ahead
    -- of music halls and workshops: the wounded can't wait
    pcall(function()
        local b = dfhack.persistent.getSiteData('dfai-build', {})
        local q = b.queue or {}
        -- (the room being dug is kept apart, in b.current)
        for i = 2, #q do
            if tostring(q[i]):find('^hospital@') then
                table.insert(q, 1, table.remove(q, i))
                dfhack.persistent.saveSiteData('dfai-build', b)
                break
            end
        end
    end)
    local building = false
    pcall(function()
        for _, q in ipairs(dfhack.persistent.getSiteData('dfai-build', {}).queue or {}) do
            if tostring(q):find('^hospital@') then building = true end
        end
    end)
    if (served == 0 or wounded > beds) and #waters > 0 and #cits >= 7 and not building then
        -- the water point most dwarves pass by first (the closest to the fort's middle)
        table.sort(waters, function(a, b) return dist(a, cits[1].pos) < dist(b, cits[1].pos) end)
        for _, w in ipairs(waters) do
            local key = ('%d,%d,%d'):format(w.x, w.y, w.z)
            if not s.ordered[key] then
                s.ordered[key] = df.global.cur_year
                dfhack.run_command_silent('dfai-build', 'new', 'hospital', '1', tostring(w.p.x), tostring(w.p.y), tostring(w.p.z))

                dfhack.gui.showAnnouncement(('A hospital will be built beside the %s at level %d, so the wounded have water.'):format(w.what, w.z), COLOR_LIGHTCYAN, false)
                report[#report + 1] = ('ordered a hospital beside the %s at %s'):format(w.what, key)
                break
            end
        end
    end

    -- 3b. buckets: enough free ones for the wounded (and 10 in hand)
    local free, made = 0, 0
    for _, it in ipairs(df.global.world.items.other.BUCKET) do
        if not it.flags.in_job and not it.flags.forbid and not it.flags.garbage_collect then
            local empty = true
            for _, r in ipairs(it.general_refs) do
                if r:getType() == df.general_ref_type.CONTAINS_ITEM then empty = false end
            end
            if empty then free = free + 1 end
        end
    end
    local want = math.max(10, wounded * 2 + #hosps * BUCKETS_PER)
    if free < want then
        local pending = 0
        for _, o in ipairs(df.global.world.manager_orders.all) do
            if o.job_type == df.job_type.MakeBucket then pending = pending + o.amount_left end
        end
        if pending < want - free then
            made = want - free - pending
            dfhack.run_command_silent('workorder', ('{"job":"MakeBucket","amount_total":%d}'):format(math.min(made, 10)))
        end
    end

    -- 4. report
    local names = {}
    for i, u in ipairs(thirsty) do
        if i > 3 then names[#names + 1] = ('and %d more'):format(#thirsty - 3) break end
        names[#names + 1] = ('%s (%d)'):format(dfhack.df2utf(dfhack.units.getReadableName(u)):match('^[^,"]+'):gsub('%s+$', ''), u.counters2.thirst_timer)
    end
    if #thirsty > 0 and (s.warned or 0) + 1200 * 3 < df.global.cur_year * 403200 + df.global.cur_year_tick then
        s.warned = df.global.cur_year * 403200 + df.global.cur_year_tick
        dfhack.gui.showAnnouncement(('%d wounded dwarves are dangerously thirsty.'):format(#thirsty), COLOR_LIGHTRED, false)
    end
    table.insert(report, 1, ('%d hospital%s, %d beside lasting water (%d beds there); %d lasting water point%s; %d wounded down, %d thirsty%s; %d free buckets (want %d)%s')
        :format(#hosps, #hosps == 1 and '' or 's', served, beds, #waters, #waters == 1 and '' or 's', wounded, #thirsty,
            #names > 0 and (': ' .. table.concat(names, ', ')) or '', free, want, made > 0 and ('; ordered ' .. made .. ' buckets') or ''))
    if cold then
        local ok, r = pcall(winter_reserve, s, g)
        report[#report + 1] = ok and r or ('winter reserve error: ' .. tostring(r))
    end
    if s.note then report[#report + 1] = s.note end
    return table.concat(report, '; ')
end

local function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local ok, r = pcall(step, s)
    s.last = ok and r or ('error: ' .. tostring(r))
    save(s)
end

function status() return 'hospital water: ' .. (load().last or 'idle') end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
    print('hospital water: watching')
elseif cmd == 'now' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
    dfhack.timeout(1, 'ticks', tick)
    print('hospital water: checking on the next tick')
else
    print(status())
end
