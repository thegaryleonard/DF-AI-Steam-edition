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
--   dfai-hospital-water start | now | status
--@module = true

local repeatUtil = require('repeat-util')
local utils = require('utils')
local KEY = 'dfai-hospital-water'
local REACH = 40
local BUCKETS_PER = 5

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

-- lasting water the fort can walk to: {x, y, z, p (where to stand), what}
local function water_points(g)
    local out = {}
    for _, b in ipairs(df.global.world.buildings.other.WELL) do
        if b:getBuildStage() >= b:getMaxBuildStage() then
            for z = b.z - 1, math.max(0, b.z - 100), -1 do
                local f = dfhack.maps.getTileFlags(b.x1, b.y1, z)
                if not f then break end
                if f.flow_size >= 1 and not f.liquid_type then
                    if not in_cistern(b.x1, b.y1, z) then
                        local p = stand(b.x1, b.y1, b.z, g)
                        if p then out[#out + 1] = {x = b.x1, y = b.y1, z = b.z, p = p, what = 'well'} end
                    end
                    break
                end
                local a = attrs(b.x1, b.y1, z)
                if not (a and (a.shape == Sh.EMPTY or a.shape == Sh.RAMP_TOP)) then break end
            end
        end
    end
    for _, z in ipairs(df.global.world.buildings.other.ANY_ZONE) do
        if z.type == df.civzone_type.WaterSource then
            local p = stand(z.x1, z.y1, z.z, g) or stand(z.x1, z.y1, z.z + 1, g)
            if p then out[#out + 1] = {x = z.x1, y = z.y1, z = z.z, p = p, what = 'water source'} end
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

local function step(s)
    local g = main_group()
    if not g then return 'no citizens' end
    local cits = dfhack.units.getCitizens(true)
    local waters = water_points(g)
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
