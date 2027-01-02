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
--   5. winter: where the surface water freezes (a cold region, or ice seen
--      on the fort's water), wells over df-ai's cistern count as hospital
--      water, and dfai-deepfort starts early: a hospital over a cavern lake
--      (underground water doesn't freeze). Wetpage (temperature 41): 4 patients died of thirst,
--      all in midwinter, with no well possible. Ice seen is written to
--      dfhack-config/dfai-freeze.json, which new_fort.py's site picking reads.
--   6. steering: while a hospital beside lasting water has a free bed, the
--      hospitals without lasting water are switched off (their zone's Active
--      flag; zone, beds and location untouched), so the wounded are carried
--      to the wet one (Wetpage: 4 hospitals, 3 of them dry). Never one with a
--      patient in it. They are switched back on when their own water returns,
--      when the wet beds are full, or when no wet hospital is left (a frozen
--      lake): any hospital beats none. 'restore' switches them all back on.
--   7. wildlife: a wet hospital with wild creatures in view (WILD_XY tiles,
--      WILD_Z levels; seen within WILD_HOLD ticks) that can walk (or fly)
--      to it is not steered to and is
--      closed while empty, like a dry one. Run 168: Chantedink's only wet
--      hospital sat 2-8 levels above a cavern lake whose crundles climbed into
--      its well shaft; a wounded planter on the 40-level stair down to it had
--      ~60 rests in a row "Interrupted by a crundle" and died of thirst on the
--      stair with 8089 drinks in the fort.
--   dfai-hospital-water start | now | status | wells | restore
--@module = true

local repeatUtil = require('repeat-util')
local utils = require('utils')
local KEY = 'dfai-hospital-water'
local REACH = 40
local BUCKETS_PER = 5
local FREEZE_BELOW = 60      -- region temperature; new_fort.py's default too
local WILD_XY, WILD_Z = 15, 8  -- wildlife this close to a hospital zone scares its patients
local WILD_HOLD = 8400         -- ticks (7 game days) a sighting keeps a hospital unsafe

local function load() return dfhack.persistent.getSiteData(KEY, {ordered = {}}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end
local function attrs(x, y, z) local t = dfhack.maps.getTileType(x, y, z) return t and df.tiletype.attrs[t] end
local Sh = df.tiletype_shape

-- Water a bucket can use STANDS: falling water (a mist ring's spray dropping
-- through an open-space tile) is never a source. Sculpturebells 137 (run
-- 397): a 1-tile Water Source zone on the open-space tile under the surface
-- mist ring read 7/7 in 4 of 18 samples 50 ticks apart and dry otherwise;
-- the zone stayed active, counted as the fort's "1 lasting water point" and
-- drew Give water jobs while the only well was dry. Water in an open-space
-- (or ramp-top) tile counts only over 7/7 water below (a deep lake's top).
function standing_water(x, y, z, min)
    local f = dfhack.maps.getTileFlags(x, y, z)
    if not f or f.liquid_type or f.flow_size < (min or 1) then return false end
    local a = attrs(x, y, z)
    if a and (a.shape == Sh.EMPTY or a.shape == Sh.RAMP_TOP) then
        local fb = dfhack.maps.getTileFlags(x, y, z - 1)
        return fb ~= nil and not fb.liquid_type and fb.flow_size >= 7
    end
    return true
end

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

-- A well draws only over water at least 3/7 deep (or 7/7 further down the
-- same water column); shallower, or over a floor, DF calls it dry ("Fill
-- waterskin: Well dry", wiki Well). Chantedink (run 70): two wells over a
-- cistern drained to 2/7 still counted as the hospitals' winter water, and a
-- third stood over solid floor. Returns the first water level and depth (nil
-- when there is none) and whether a bucket can be filled there.
local WELL_MIN = 3
function well_water(x, y, z)
    for zz = z - 1, math.max(0, z - 100), -1 do
        local f = dfhack.maps.getTileFlags(x, y, zz)
        if not f then return nil, 0, false end
        if f.flow_size >= 1 and not f.liquid_type then
            if f.flow_size >= WELL_MIN then return zz, f.flow_size, true end
            for z2 = zz - 1, math.max(0, zz - 20), -1 do
                local f2 = dfhack.maps.getTileFlags(x, y, z2)
                if not f2 or f2.flow_size == 0 or f2.liquid_type then break end
                if f2.flow_size >= 7 then return zz, f.flow_size, true end
            end
            return zz, f.flow_size, false
        end
        local a = attrs(x, y, zz)
        if not (a and (a.shape == Sh.EMPTY or a.shape == Sh.RAMP_TOP)) then return nil, 0, false end
    end
    return nil, 0, false
end

-- Water to spare for things that only look nice (the mist generators'
-- priming ponds). Sculpturebells 136 (run 396): the surface mist generator
-- went back to priming whenever its water ran low and kept a pond open on
-- the fort's ONLY wet well, a sealed tank drained to 2-3/7, while patients
-- needed the same buckets (41 'Fill pond: No water source' per 3000 gamelog
-- lines, all the mist pond's). Spare = a finished well whose first water
-- level is at least SPARE_START/7 (SPARE_KEEP/7 once spare), or an active
-- Water Source zone on open-sky water (a river or brook that lasts); never
-- frozen. Same bar as df-ai's irrigation (5/7 to start, 4/7 to keep).
-- Returns spare (bool) and a short reason.
local SPARE_START, SPARE_KEEP = 5, 4
function water_to_spare(was)
    local bar = was and SPARE_KEEP or SPARE_START
    local best = 0
    for _, b in ipairs(df.global.world.buildings.other.WELL) do
        if b:getBuildStage() >= b:getMaxBuildStage() then
            local wz, d = well_water(b.x1, b.y1, b.z)
            if wz and not frozen_at(b.x1, b.y1, wz) then
                if d >= bar then return true, ('the well at %d,%d,%d stands over %d/7'):format(b.x1, b.y1, b.z, d) end
                best = math.max(best, d)
            end
        end
    end
    for _, z in ipairs(df.global.world.buildings.other.ANY_ZONE) do
        if z.type == df.civzone_type.WaterSource and z.spec_sub_flag.active then
            for x = z.x1, z.x2 do for y = z.y1, z.y2 do for _, zz in ipairs({z.z, z.z - 1}) do
                local f = dfhack.maps.getTileFlags(x, y, zz)
                if f and f.outside and standing_water(x, y, zz, bar) and not frozen_at(x, y, zz) then
                    return true, ('open water at %d,%d,%d (%d/7)'):format(x, y, zz, f.flow_size)
                end
            end end end
        end
    end
    return false, ('no well or open water holds %d/7 (best well %d/7)'):format(bar, best)
end

-- Water near the 3/7 line sloshes: Chantedink's cistern at 2/7 read 3/7 at
-- the well in 4 of 68 samples 10 ticks apart (run 71), so a one-reading
-- verdict flipped three hospitals open and shut every few passes (4
-- "closed for now" announcements in a game season). A well's verdict only
-- changes after STEADY readings in a row (one per pass) say so; the first
-- reading after a load is taken as it is.
local STEADY = 3
local well_memo = {}   -- building id -> {ok = trusted, cand = candidate, n = streak}
local function steady_ok(id, ok, update)
    local m = well_memo[id]
    if not m then
        if not update then return ok end
        well_memo[id] = {ok = ok, cand = ok, n = 0}
        return ok
    end
    if not update then return m.ok end
    if ok == m.ok then
        m.n = 0
    else
        if m.cand == ok then m.n = m.n + 1 else m.cand, m.n = ok, 1 end
        if m.n >= STEADY then m.ok, m.n = ok, 0 end
    end
    return m.ok
end

-- finished wells that can't fill a bucket: {x, y, z, depth}
-- (the steady verdict, as water_points last judged it)
function dry_wells()
    local out = {}
    for _, b in ipairs(df.global.world.buildings.other.WELL) do
        if b:getBuildStage() >= b:getMaxBuildStage() then
            local wz, d, ok = well_water(b.x1, b.y1, b.z)
            if not steady_ok(b.id, ok, false) then out[#out + 1] = {x = b.x1, y = b.y1, z = b.z, depth = d, water = wz} end
        end
    end
    return out
end

-- lasting water the fort can walk to: {x, y, z, p (where to stand), what}
-- (with reserve = true, wells over df-ai's cistern count too: in a fort
-- whose surface water freezes the filled cistern is the winter water)
local function water_points(g, reserve, readonly)
    local out = {}
    for _, b in ipairs(df.global.world.buildings.other.WELL) do
        if b:getBuildStage() >= b:getMaxBuildStage() then
            local wz, _, ok = well_water(b.x1, b.y1, b.z)
            if steady_ok(b.id, ok, not readonly) and wz then
                local cis = in_cistern(b.x1, b.y1, wz)
                if not cis or reserve then
                    local p = stand(b.x1, b.y1, b.z, g)
                    if p then out[#out + 1] = {x = b.x1, y = b.y1, z = b.z, p = p, what = cis and 'reserve well' or 'well'} end
                end
            end
        end
    end
    for _, z in ipairs(df.global.world.buildings.other.ANY_ZONE) do
        -- only a zone with liquid water in it (a dry one at Wetpage counted
        -- as the fort's winter water)
        local wet = false
        if z.type == df.civzone_type.WaterSource then
            for x = z.x1, z.x2 do for y = z.y1, z.y2 do for _, zz in ipairs({z.z, z.z - 1}) do
                if standing_water(x, y, zz) then wet = true end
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

-- A hospital treats nobody without a living DOCTOR on its staff (DF 53:
-- only the hospital's DOCTOR holders take its diagnosis/treatment jobs).
-- Run 73: this script closed the four staffed upper hospitals and steered
-- the wounded to the only wet one, the deep fort's, which had NO doctor
-- slot; a wounded planter lay there undiagnosed for 9 days and suffocated.
-- So a hospital counts as serving the wounded only when it is staffed;
-- df-ai (population_occupations.cpp) staffs every hospital location.
function has_doctor(ab)
    for _, o in ipairs(ab.occupations) do
        if o.type == df.occupation_type.DOCTOR and o.unit_id ~= -1 then
            local u = df.unit.find(o.unit_id)
            if u and not dfhack.units.isDead(u) then return true end
        end
    end
    return false
end

local function dist(a, b) return math.abs(a.x - b.x) + math.abs(a.y - b.y) + 3 * math.abs(a.z - b.z) end

-- The burrows of the civilian alert that is on now (empty when none is).
-- Run 83: during df-ai's civilian alert every civilian (doctors, orderlies
-- and the wounded) is held in the "Safety" burrow, which df-ai cuts off 4
-- levels below the lowest bedroom (beasts come from below). Chantedink's
-- only wet hospital, the deep fort's at level 77, lay outside it, so with the
-- four upper hospitals closed for being dry, the wounded had no hospital
-- they were allowed to use for most of a game year (20 "Give water: No water
-- source" cancels in 20000 gamelog lines).
function alert_burrows()
    local al = df.global.plotinfo.alerts
    local a = al.civ_alert_idx >= 0 and al.list[al.civ_alert_idx] or nil
    local out = {}
    if a then
        for _, id in ipairs(a.burrows) do
            local b = df.burrow.find(id)
            if b then out[#out + 1] = b end
        end
    end
    return out
end
function in_shelter(bs, x, y, z)
    if #bs == 0 then return true end
    local p = xyz2pos(x, y, z)
    for _, b in ipairs(bs) do
        if dfhack.burrows.isAssignedTile(b, p) then return true end
    end
    return false
end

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
    -- dfai-wellshaft's sealed tank is not a shore (run 393: a zone in it)
    local okb, sbox = pcall(function() return reqscript('dfai-wellshaft').sump_box() end)
    if not okb then sbox = nil end
    local function step()
        for _ = 1, 40 do
            local b = blocks[i]
            if not b then done(best) return end
            i = i + 1
            for x = 0, 15, 2 do for y = 0, 15, 2 do
                local d = b.designation[x][y]
                if d.flow_size >= 3 and not d.liquid_type and not d.feature_local and not d.feature_global then
                    local px, py, pz = b.map_pos.x + x, b.map_pos.y + y, b.map_pos.z
                    if not in_cistern(px, py, pz) and not (sbox and px >= sbox.x1 and px <= sbox.x2
                        and py >= sbox.y1 and py <= sbox.y2 and pz >= sbox.z1 and pz <= sbox.z2) then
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

-- A Water Source zone with no water in it is worse than none: DF still
-- sends bucket jobs (Fill pond, Give water, Clean patient) to it and they
-- cancel "No water source". Sculpturebells 135 (run 394): a 7x7 zone over a
-- dry well room and a 1-tile zone under the surface mist pumps, both dry
-- for good, while the sealed tank's well had water: 376 "Fill pond" and
-- 103 "Give water: No water source" in 3000 gamelog lines. Every dry zone
-- (no liquid water on its tiles or the level below, STEADY passes in a row)
-- is switched off (spec_sub_flag.active = false: reversible, the zone
-- stays), and switched back on once water stands in it again. Only zones
-- this script switched off are ever switched back on (s.dry_off).
local zone_memo = {}
-- (water on a zone tile, the level below it, or a tile beside either: DF
-- draws from water next to a zone tile, wiki Zone#Water_source)
local function zone_wet(z)
    for x = z.x1, z.x2 do for y = z.y1, z.y2 do
        if not z.room.extents or dfhack.buildings.containsTile(z, x, y) then
            for _, zz in ipairs({z.z, z.z - 1}) do
                for dx = -1, 1 do for dy = -1, 1 do
                    if standing_water(x + dx, y + dy, zz) then return true end
                end end
            end
        end
    end end
    return false
end
local function park_dry_sources(s)
    s.dry_off = s.dry_off or {}
    local off, back, seen = 0, 0, {}
    for _, z in ipairs(df.global.world.buildings.other.ANY_ZONE) do
        if z.type == df.civzone_type.WaterSource then
            local key = tostring(z.id)
            seen[key] = true
            local wet = zone_wet(z)
            local m = zone_memo[key]
            if not m then m = {wet = wet, n = 0} zone_memo[key] = m end
            if wet == m.wet then m.n = 0 else m.n = m.n + 1 if m.n >= STEADY then m.wet, m.n = wet, 0 end end
            if not m.wet and z.spec_sub_flag.active then
                z.spec_sub_flag.active = false
                s.dry_off[key] = df.global.cur_year
                off = off + 1
            elseif m.wet and s.dry_off[key] then
                if not z.spec_sub_flag.active then z.spec_sub_flag.active = true back = back + 1 end
                s.dry_off[key] = nil
            end
        end
    end
    local n = 0
    for key in pairs(s.dry_off) do
        if seen[key] then n = n + 1 else s.dry_off[key] = nil end
    end
    if off > 0 then print(('[hospital-water] %d dry water source zone%s switched off: no water in them'):format(off, off == 1 and '' or 's')) end
    if back > 0 then print(('[hospital-water] %d water source zone%s back on: water in them again'):format(back, back == 1 and '' or 's')) end
    return n > 0 and ('%d dry water source zone%s off'):format(n, n == 1 and '' or 's') or nil
end

-- the bucket-filled winter reserve was dropped (user: "cistern by bucket
-- will take way too long"): a pond zone left from it is removed. Winter water
-- comes from the deep fort's hospital over a cavern lake (dfai-deepfort).
local function drop_bucket_reserve(s)
    if s.reserve_dropped then return end
    for _, b in ipairs(df.global.world.buildings.other.ACTIVITY_ZONE) do
        if b.type == df.civzone_type.Pond and b.name == 'Winter Water Reserve' then pcall(dfhack.buildings.deconstruct, b) end
    end
    s.reserve_dropped = true
end

-- Steering (user: take the dry hospitals out of use while one beside
-- lasting water has room). A hospital that isn't served (no lasting water
-- within REACH) gets its zone switched off (spec_sub_flag.active = false:
-- reversible, the zone, its beds and its location stay as they are) while a
-- served hospital has a free bed, so the next wounded dwarf is carried to
-- the wet one. Never one with a patient lying in it (they'd lose their
-- doctor mid-treatment). Switched back on as soon as its own water is back,
-- the wet beds are all taken, or no served hospital is left (a frozen lake):
-- then any hospital beats none. Only zones this script switched off
-- (s.parked) are ever switched back on. 'dfai-hospital-water restore'
-- switches them all back on by hand.
-- A patient: a citizen DF itself says needs care (unit_health_info flags:
-- diagnosis, treatment, "should not move") or one resting in bed (Rest /
-- RecoverWounded job). NOT "wounded and on_ground": on_ground is also set
-- for a dwarf going prone to squeeze past another on a tile, and for
-- sleepers, and old healed wounds (scars) stay in body.wounds for life, so
-- that test counted 14 busy farmers and haulers as patients with 0 in bed
-- (run 71), inflating the bed need, the bucket want and "wounded down".
local CARE = {'needs_healthcare', 'should_not_move', 'rq_diagnosis', 'rq_immobilize', 'rq_dressing',
    'rq_cleaning', 'rq_surgery', 'rq_suture', 'rq_setting', 'rq_traction'}
function is_patient(u)
    local j = u.job.current_job
    if j and (j.job_type == df.job_type.Rest or j.job_type == df.job_type.RecoverWounded) then return true end
    local h = u.health
    if h then
        for _, f in ipairs(CARE) do
            local ok, v = pcall(function() return h.flags[f] end)
            if ok and v then return true end
        end
    end
    return false
end

local function beds_in(zn)
    local n = 0
    for _, b in ipairs(df.global.world.buildings.other.BED) do
        if b.z == zn.z and b.x1 >= zn.x1 and b.x1 <= zn.x2 and b.y1 >= zn.y1 and b.y1 <= zn.y2 then n = n + 1 end
    end
    return n
end
local function patients_in(zn, cits)
    local n = 0
    for _, u in ipairs(cits) do
        if is_patient(u) and u.pos.z == zn.z
            and u.pos.x >= zn.x1 and u.pos.x <= zn.x2 and u.pos.y >= zn.y1 and u.pos.y <= zn.y2 then n = n + 1 end
    end
    return n
end
local function unpark_all(s, keep)
    local n = 0
    for id in pairs(s.parked or {}) do
        local zn = df.building.find(tonumber(id))
        if keep and keep[id] then
            -- stays closed: no doctor there (see park_undoctored)
        elseif zn and df.building_civzonest:is_instance(zn) and not zn.spec_sub_flag.active then
            zn.spec_sub_flag.active = true
            n = n + 1
        end
    end
    local left = {}
    for id, v in pairs(s.parked or {}) do if keep and keep[id] then left[id] = v end end
    s.parked = left
    return n
end
-- Hospitals with no doctor are closed while any staffed hospital is open,
-- patients or not (a patient there gets no care at all; with the zone off
-- DF takes them to a staffed one). With no staffed hospital at all nothing
-- is closed for this: any hospital beats none. Returns the set of zone ids
-- kept closed and how many were closed now.
local function park_undoctored(s, hosps)
    local keep, staffed, n = {}, false, 0
    for _, h in ipairs(hosps) do if h.doc then staffed = true end end
    if not staffed then return keep, 0 end
    for _, h in ipairs(hosps) do
        if not h.doc then
            local key = tostring(h.zone.id)
            keep[key] = true
            if h.zone.spec_sub_flag.active then
                h.zone.spec_sub_flag.active = false
                s.parked[key] = df.global.cur_year
                n = n + 1
            end
        end
    end
    return keep, n
end
-- Can the creature get to the hospital: it walks to some tile of the zone,
-- or it flies (a flier comes up an open well shaft, which walk groups don't
-- see). Run 531: Faintbridges' only wet hospital (level 123) stayed closed
-- for a giant mole on the cavern floor 9 levels down, in another walk group
-- (no way up); 0 "Interrupted by a giant mole" in 60 MB of gamelog.
local function can_come(u, zn)
    local ok, fl = pcall(function()
        local c = df.creature_raw.find(u.race).caste[u.caste]
        return c.flags.FLIER
    end)
    if ok and fl then return true end
    for x = zn.x1, zn.x2 do for y = zn.y1, zn.y2 do
        if not zn.room.extents or dfhack.buildings.containsTile(zn, x, y) then
            local t = xyz2pos(x, y, zn.z)
            if dfhack.maps.getWalkableGroup(t) ~= 0 then
                return dfhack.maps.canWalkBetween(u.pos, t)
            end
        end
    end end
    return true     -- no walkable tile found in the zone: keep the old, careful verdict
end
-- A wild creature (no civ, not tame, not caged or chained, alive, on a
-- revealed tile) or any unit DF calls a danger, within WILD_XY/WILD_Z of the
-- zone, that can get to it (can_come). Returns the first one found.
local function wild_near(zn)
    for _, u in ipairs(df.global.world.units.active) do
        local p = u.pos
        if p.z >= zn.z - WILD_Z and p.z <= zn.z + WILD_Z
            and p.x >= zn.x1 - WILD_XY and p.x <= zn.x2 + WILD_XY
            and p.y >= zn.y1 - WILD_XY and p.y <= zn.y2 + WILD_XY
            and not dfhack.units.isDead(u) and not u.flags1.caged and not u.flags1.chained
            and not dfhack.units.isCitizen(u) then
            local wild = u.civ_id == -1 and not dfhack.units.isTame(u)
            if wild or dfhack.units.isDanger(u) then
                local f = dfhack.maps.getTileFlags(p)
                if f and not f.hidden and can_come(u, zn) then return u end
            end
        end
    end
end
-- Mark h.wild on wet hospitals with wildlife seen near them lately (sightings
-- kept in s.wild[zone id] = absolute tick, so a creature stepping out of view
-- for a moment doesn't reopen the hospital).
local function mark_wild(s, hosps)
    s.wild = s.wild or {}
    local now = df.global.cur_year * 403200 + df.global.cur_year_tick
    local n = 0
    for _, h in ipairs(hosps) do
        local key = tostring(h.zone.id)
        local u = h.served and wild_near(h.zone)
        if u then
            s.wild[key] = now
            s.wild_what = dfhack.df2utf(dfhack.units.getReadableName(u))
        end
        local t = s.wild[key]
        if t and (now < t or now - t > WILD_HOLD) then s.wild[key] = nil t = nil end
        if t and h.served then h.wild = true n = n + 1 end
    end
    return n
end
local function steer_patients(s, hosps, cits)
    s.parked = s.parked or {}
    -- forget zones that are gone or were switched back on by someone else
    for id in pairs(s.parked) do
        local zn = df.building.find(tonumber(id))
        if not zn or not df.building_civzonest:is_instance(zn) or zn.spec_sub_flag.active then s.parked[id] = nil end
    end
    local keep, nodoc = park_undoctored(s, hosps)
    local wildn = mark_wild(s, hosps)
    -- wet hospitals with wildlife near: closed like a dry one while empty,
    -- and unpark_all must not reopen them (pass them as kept closed)
    local keepw = {}
    for k, v in pairs(keep) do keepw[k] = v end
    local wildnote = ''
    if wildn > 0 then
        local closed = 0
        for _, h in ipairs(hosps) do
            if h.wild and h.doc then
                local key = tostring(h.zone.id)
                if h.zone.spec_sub_flag.active and patients_in(h.zone, cits) == 0 then
                    h.zone.spec_sub_flag.active = false
                    s.parked[key] = df.global.cur_year
                    closed = closed + 1
                end
                if s.parked[key] then keepw[key] = true end
            end
        end
        if closed > 0 then
            dfhack.gui.showAnnouncement(('%d hospital%s closed for now: wild creatures about (%s). The wounded go elsewhere.'):format(closed, closed == 1 and '' or 's', s.wild_what or '?'), COLOR_LIGHTCYAN, false)
        end
        wildnote = ('; %d wet hospital%s unsafe, wildlife near (%s)'):format(wildn, wildn == 1 and '' or 's', s.wild_what or '?')
    end
    if nodoc > 0 then
        dfhack.gui.showAnnouncement(('%d hospital%s with no doctor closed for now: the wounded go where a doctor works.'):format(nodoc, nodoc == 1 and '' or 's'), COLOR_LIGHTCYAN, false)
    end
    local nkeep = 0
    for _ in pairs(keep) do nkeep = nkeep + 1 end
    local docnote = nkeep > 0 and ('; %d with no doctor closed'):format(nkeep) or ''
    local wet_beds, wet_free = 0, 0
    for _, h in ipairs(hosps) do
        -- (a wet hospital the alert keeps civilians out of serves nobody
        -- now: with none left, the dry ones inside the shelter reopen)
        if h.served and h.doc and not h.out and not h.wild then
            local b = beds_in(h.zone)
            wet_beds = wet_beds + b
            wet_free = wet_free + math.max(0, b - patients_in(h.zone, cits))
        end
    end
    if wet_free == 0 then
        local n = unpark_all(s, keepw)
        if n > 0 then
            dfhack.gui.showAnnouncement('No free bed with a doctor beside lasting water: the dry hospitals take patients again.', COLOR_LIGHTCYAN, false)
            return ('no free bed with a doctor beside lasting water: %d dry hospital%s back in use%s%s'):format(n, n == 1 and '' or 's', docnote, wildnote)
        end
        return (nkeep > 0 or wildn > 0) and ('no free bed with a doctor beside lasting water' .. docnote .. wildnote) or nil
    end
    local parked, back, busy = 0, 0, 0
    for _, h in ipairs(hosps) do
        local key = tostring(h.zone.id)
        if not h.doc then
            -- park_undoctored has it
        elseif h.wild then
            -- closed above while empty; reopens once the wildlife is gone
        elseif h.served then
            if s.parked[key] then
                h.zone.spec_sub_flag.active = true      -- its water is back
                s.parked[key] = nil
                back = back + 1
            end
        elseif h.zone.spec_sub_flag.active then
            if patients_in(h.zone, cits) > 0 then
                busy = busy + 1
            else
                h.zone.spec_sub_flag.active = false
                s.parked[key] = df.global.cur_year
                parked = parked + 1
            end
        end
    end
    if parked > 0 then
        dfhack.gui.showAnnouncement(('%d hospital%s without lasting water closed for now: the wounded go to the beds beside the water.'):format(parked, parked == 1 and '' or 's'), COLOR_LIGHTCYAN, false)
    end
    local n = 0
    for id in pairs(s.parked) do if not keepw[id] then n = n + 1 end end
    if n == 0 and busy == 0 and back == 0 then return (nkeep > 0 or wildn > 0) and (docnote .. wildnote):sub(3) or nil end
    return ('%d dry hospital%s closed (%d free bed%s by water)%s%s%s%s'):format(n, n == 1 and '' or 's', wet_free, wet_free == 1 and '' or 's', docnote, wildnote,
        busy > 0 and ('; %d dry one%s kept open for the patients in it'):format(busy, busy == 1 and '' or 's') or '',
        back > 0 and ('; %d reopened, its water is back'):format(back) or '')
end

-- Wet hospital in the shelter (run 556, FIX_PLAN 200). df-ai's alert puts
-- every well with water into the Safety burrow (safety_add_wells), but not
-- the hospital beside it: Faintbridges' only wet hospital (zone 18056, 9
-- beds, 5 tiles from the shaft wells at 42,31,123) had 0 of 45 tiles in
-- Safety. At every alert it counted as 'outside the shelter', steering
-- reopened all 5 dry hospitals, the siege's wounded were laid in dry beds,
-- and those stayed open 'for the patients in it' for months: 35 'Give
-- water / Apply cast: No water source' cancels after the 197-12 siege. So a
-- staffed hospital that has a WELL on its own level within SHELTER_SPAN
-- tiles (walkable inside the box, no open-sky tile in it) is handed to
-- df-ai as a shelter keep box (added in the same update as each alert's
-- re-flood) and, during an alert, its missing tiles are added at once.
-- A cavern water source zone never counts (df-ai keeps caverns out).
local SHELTER_SPAN, SHELTER_KEY = 16, 'dfai-hospital-water'
local WALKSHAPE = {}
for _, n in ipairs({'FLOOR', 'RAMP', 'STAIR_UP', 'STAIR_DOWN', 'STAIR_UPDOWN', 'BOULDER', 'PEBBLES'}) do
    WALKSHAPE[df.tiletype_shape[n]] = true
end
local function box_walk(b, a, c)
    -- 4/8-way walk over walkable tiles inside the box (one level), a -> c
    local function ok(x, y)
        if x < b.x1 or x > b.x2 or y < b.y1 or y > b.y2 then return false end
        local at = attrs(x, y, b.z)
        return at and WALKSHAPE[at.shape] or false
    end
    if not ok(a.x, a.y) or not ok(c.x, c.y) then return false end
    local seen, q, qi = {[a.y * 1000 + a.x] = true}, {{a.x, a.y}}, 1
    while qi <= #q do
        local x, y = q[qi][1], q[qi][2]
        qi = qi + 1
        if x == c.x and y == c.y then return true end
        for dx = -1, 1 do for dy = -1, 1 do
            local nx, ny = x + dx, y + dy
            if not seen[ny * 1000 + nx] and ok(nx, ny) then seen[ny * 1000 + nx] = true q[#q + 1] = {nx, ny} end
        end end
    end
    return false
end
function wet_shelter_boxes(hosps, waters, g)
    local boxes = {}
    for _, h in ipairs(hosps) do
        local zn = h.zone
        local hp = h.doc and not h.wild and stand(h.x, h.y, h.z, g)
        for _, w in ipairs(hp and waters or {}) do
            if w.what ~= 'water source' and w.p.z == zn.z then
                local b = {x1 = math.min(zn.x1, w.p.x), y1 = math.min(zn.y1, w.p.y),
                           x2 = math.max(zn.x2, w.p.x), y2 = math.max(zn.y2, w.p.y), z = zn.z, z2 = zn.z, id = zn.id, h = h}
                local fits = b.x2 - b.x1 <= SHELTER_SPAN and b.y2 - b.y1 <= SHELTER_SPAN
                if fits then
                    for x = b.x1, b.x2 do for y = b.y1, b.y2 do
                        local f = dfhack.maps.getTileFlags(x, y, b.z)
                        if f and f.outside then fits = false end
                    end end
                end
                if fits and box_walk(b, hp, w.p) then boxes[#boxes + 1] = b break end
            end
        end
    end
    return boxes
end
local function join_shelter(boxes, bs, dry)
    local okf, FH = pcall(reqscript, 'dfai-farmhouse')
    if not dry and okf then FH.publish_shelter_keep(SHELTER_KEY, boxes) end
    local added = 0
    if #bs == 0 then return added end
    for _, b in ipairs(boxes) do
        for x = b.x1, b.x2 do for y = b.y1, b.y2 do
            local p = xyz2pos(x, y, b.z)
            for _, bu in ipairs(bs) do
                if not dfhack.burrows.isAssignedTile(bu, p) then
                    if not dry then dfhack.burrows.setAssignedTile(bu, p, true) end
                    added = added + 1
                end
            end
        end end
    end
    return added
end

local function step(s)
    local g = main_group()
    if not g then return 'no citizens' end
    local cits = dfhack.units.getCitizens(true)
    watch_ice(s)
    local okz, zn = pcall(park_dry_sources, s)
    local cold = freezes(s)
    local waters = water_points(g, cold)
    s.lasting = 0
    for _, w in ipairs(waters) do if w.what ~= 'reserve well' then s.lasting = s.lasting + 1 end end
    local hosps = hospitals()
    local wounded, thirsty = 0, {}
    for _, u in ipairs(cits) do
        if is_patient(u) then
            wounded = wounded + 1
            if u.counters2.thirst_timer >= 40000 then thirsty[#thirsty + 1] = u end
        end
    end
    local report = {}

    -- 1. no lasting water at all: a water source on natural water, and a well
    if #waters == 0 then
        -- (a scan cut short by a reload never calls back: expire the flag)
        local now = df.global.world.frame_counter
        if not scan or now - scan > 5000 or now < scan then
            scan = now
            find_natural(g, function(w)
                scan = nil
                local s2 = load()
                s2.made = s2.made or {}
                if w then
                    local key = ('%d,%d,%d'):format(w.x, w.y, w.z)
                    if not s2.made[key] then make_water_source(w) s2.made[key] = true end
                    s2.note = ('a Water Source zone at %d,%d level %d'):format(w.x, w.y, w.z)
                    s2.no_natural = nil
                else
                    s2.note = 'no natural water the fort can reach'
                    s2.no_natural = true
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
    local nodoc, outside = 0, 0
    local shelter = alert_burrows()
    for _, h in ipairs(hosps) do
        h.doc = has_doctor(h.ab)
        if not h.doc then nodoc = nodoc + 1 end
        local hp = stand(h.x, h.y, h.z, g)
        for _, w in ipairs(waters) do
            if hp and dist(h, w) <= REACH and dfhack.maps.canWalkBetween(hp, w.p) then served = served + 1 h.served = w break end
        end
        if h.served and not in_shelter(shelter, h.x, h.y, h.z) then
            h.out = true
            outside = outside + 1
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
    -- 2a. a wet hospital beside a well joins the alert shelter (run 556)
    pcall(function()
        local boxes = wet_shelter_boxes(hosps, waters, g)
        local added = join_shelter(boxes, shelter)
        if #boxes > 0 then
            s.shelter_note = ('%d wet hospital(s) kept in the alert shelter%s'):format(#boxes,
                added > 0 and (' (%d tile(s) added %d-%d)'):format(added, df.global.cur_year, df.global.cur_year_tick) or '')
            report[#report + 1] = s.shelter_note
        end
        if added > 0 then
            for _, b in ipairs(boxes) do
                if b.h.out then b.h.out = nil outside = outside - 1 end
            end
        end
    end)
    -- 2b. steer the wounded to the wet hospitals (see steer_patients)
    local oks, note = pcall(steer_patients, s, hosps, cits)
    if not oks then report[#report + 1] = 'steering: error: ' .. tostring(note)
    elseif note then report[#report + 1] = note end
    if outside > 0 then
        report[#report + 1] = ('civilian alert: %d wet hospital%s outside the shelter, not steered to'):format(outside, outside == 1 and '' or 's')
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
        local b = dfhack.persistent.getSiteData('dfai-build', {})
        if b.current and tostring(b.current.kind or b.current[1] or b.current):find('hospital') then building = true end
    end)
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
            -- an order dfai-build dropped (a pinned spot it found no site
            -- at: 8 searches) is tried again after 2 game years, since
            -- dfai-build's search may have learned a way (run 530: the 4
            -- shaft-well orders of 146-152 all dropped for want of corridor
            -- floor, and none was ever re-ordered; `building` above is false
            -- only while no hospital is on order)
            local when = tonumber(s.ordered[key])
            if when and df.global.cur_year - when >= 2 then s.ordered[key] = nil end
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
    pcall(drop_bucket_reserve, s)
    if cold then
        local okd, d = pcall(function() return reqscript('dfai-deepfort').status() end)
        report[#report + 1] = 'water freezes here; ' .. (okd and d or 'deep fort: ?')
    end
    local dry = dry_wells()
    s.dry_wells = #dry
    if #dry > 0 then
        local at = {}
        for i, w in ipairs(dry) do
            if i > 4 then at[#at + 1] = '...' break end
            at[#at + 1] = ('%d,%d,%d (%s)'):format(w.x, w.y, w.z, w.water and (w.depth .. '/7') or 'no water')
        end
        report[#report + 1] = ('%d dry well%s, not counted as water: %s'):format(#dry, #dry == 1 and '' or 's', table.concat(at, ', '))
    end
    if s.note then report[#report + 1] = s.note end
    if not okz then report[#report + 1] = 'dry zone check: error: ' .. tostring(zn)
    elseif zn then report[#report + 1] = zn end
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
elseif cmd == 'shelter' then
    -- read-only: the wet hospitals that would join the alert shelter, and
    -- how many of their tiles the Safety burrow lacks now
    local g = main_group()
    local waters = water_points(g, freezes(load()), true)
    local hosps = hospitals()
    for _, h in ipairs(hosps) do h.doc = has_doctor(h.ab) end
    local boxes = wet_shelter_boxes(hosps, waters, g)
    local bs = {}
    for _, bu in ipairs(df.global.plotinfo.burrows.list) do if bu.name == 'Safety' then bs[#bs + 1] = bu end end
    print(('%d box(es); Safety burrow lacks %d of their tiles'):format(#boxes, join_shelter(boxes, bs, true)))
    for _, b in ipairs(boxes) do
        print(('hospital zone %d: box %d,%d - %d,%d level %d'):format(b.id, b.x1, b.y1, b.x2, b.y2, b.z))
    end
elseif cmd == 'wells' then
    -- read-only: each finished well's verdict, and which water each hospital
    -- would be served by now
    for _, b in ipairs(df.global.world.buildings.other.WELL) do
        if b:getBuildStage() >= b:getMaxBuildStage() then
            local wz, d, ok = well_water(b.x1, b.y1, b.z)
            print(('well %d at %d,%d,%d: %s'):format(b.id, b.x1, b.y1, b.z,
                wz and (('water %d/7 at level %d, %s'):format(d, wz, ok and 'usable' or 'DRY')) or 'no water below: DRY'))
        end
    end
    local g = main_group()
    local s = load()
    local waters = water_points(g, freezes(s), true)
    for _, h in ipairs(hospitals()) do
        local hp = stand(h.x, h.y, h.z, g)
        local by = 'none'
        for _, w in ipairs(waters) do
            if hp and dist(h, w) <= REACH and dfhack.maps.canWalkBetween(hp, w.p) then by = ('%s at %d,%d,%d'):format(w.what, w.x, w.y, w.z) break end
        end
        print(('hospital zone %d at %d,%d,%d: served by %s'):format(h.zone.id, h.x, h.y, h.z, by))
    end
elseif cmd == 'restore' then
    local s = load()
    local n = unpark_all(s)
    save(s)
    print(('hospital water: %d hospital zone%s switched back on'):format(n, n == 1 and '' or 's'))
else
    print(status())
end
