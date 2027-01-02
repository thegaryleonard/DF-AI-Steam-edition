-- dfai-wellshaft: water for a fort whose water lies below it.
--
-- A cistern only fills by gravity (df-ai taps water at or above it). Most
-- forts' water is a lake or cavern below the halls (Topcloister: a lake 11
-- levels under its cistern). A well needs only an open column down to water,
-- so dig one:
--
--   fort level   . T S .     T  the well (built over the open shaft)
--                # C S #     S  a stair down beside the shaft, for the diggers
--                # C S #     C  the shaft: channelled out level by level
--                # C S #        from the stair
--   lake air       ~           shaft breaks through the ceiling over the water
--   water        ~ ~ ~ ~
--
-- Then the stairhead is walled up (nothing climbs up from the lake) and the
-- well goes on. Only when the fort has no well that reaches water. Every
-- tile of the shaft and stair has solid rock all round, so it opens into
-- nothing but the air over the lake. Shallow lakes (open space 1-4 levels
-- under the floor) are dfai-fort-health's job: it builds the well directly.
--   dfai-wellshaft start | status | find [tunnel] (dry run) | now | sump [X Y Z] (dry run)
-- A well of ours that overflows (water on its own tile and round it) is
-- taken down and its hole floored once the water allows (owner, RALPH Q9).
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-wellshaft'
local SURF = reqscript('dfai-surface')

local PLAN = reqscript('dfai-plan')
local function load()
    local ok, s = pcall(dfhack.persistent.getSiteData, KEY, {})
    if ok then return s end
    return {_bad = true, last = 'site data unreadable (' .. tostring(s):sub(1, 80) .. '): run dfai-fix-sitedata ' .. KEY}
end
-- site data must be UTF-8: a DF (CP437) name stored raw makes every later
-- load throw (v53-porting-pitfalls.md); convert any such string on save
local function utf8_clean(v)
    if type(v) == 'string' then return utf8.len(v) and v or dfhack.df2utf(v) end
    if type(v) ~= 'table' then return v end
    for k, x in pairs(v) do v[k] = utf8_clean(x) end
    return v
end
local function save(s)
    if s._bad then return end   -- never overwrite unreadable data with the stand-in
    dfhack.persistent.saveSiteData(KEY, utf8_clean(s))
end
local function attrs(x, y, z) local tt = dfhack.maps.getTileType(x, y, z) return tt and df.tiletype.attrs[tt] end
local Sh, Mat = df.tiletype_shape, df.tiletype_material
scanning = scanning or false   -- a search is running (module global: survives reloads of the loop)

local function rock(x, y, z)
    local a = attrs(x, y, z)
    if not a or a.shape ~= Sh.WALL then return false end
    if a.material ~= Mat.STONE and a.material ~= Mat.MINERAL and a.material ~= Mat.SOIL then return false end
    local f = dfhack.maps.getTileFlags(x, y, z)
    return f and not f.water_table
end
local function open_air(x, y, z)
    local a = attrs(x, y, z)
    local f = dfhack.maps.getTileFlags(x, y, z)
    return a and f and a.shape == Sh.EMPTY and f.flow_size == 0
end
local function water(x, y, z)
    local f = dfhack.maps.getTileFlags(x, y, z)
    return f and f.flow_size >= 4 and not f.liquid_type
end
local function fort_floor(x, y, z)
    local a = attrs(x, y, z)
    return a and a.shape == Sh.FLOOR and SURF.walkable(x, y, z) and not dfhack.buildings.findAtTile(xyz2pos(x, y, z))
end

-- the water under a well is df-ai's cistern (it runs dry: Boatsbrands'
-- patients went without water 2,066 times, "Give water: No water source")
local function in_cistern(x, y, z)
    local ok, ai = pcall(require, 'plugins.df-ai')
    if not ok or not ai.planned_room_at then return false end
    local ok2, d = pcall(ai.planned_room_at, x, y, x, y, z)
    return ok2 and type(d) == 'string' and d:find('^cistern') ~= nil
end

-- does any well already reach water that doesn't run dry (a lake, a
-- cavern pool, a river)? A well over the cistern doesn't count, nor one
-- standing in a cavern (Polishring's only one was 50 levels under its
-- hospitals). zlo..zhi: the levels it must be on (default: the main fort,
-- from 20 under the entrance up).
local function in_cavern(x, y, z)
    local f = dfhack.maps.getTileFlags(x, y, z)
    return f and (f.feature_local or f.feature_global)
end
local function working_well(zlo, zhi)
    if not zlo then
        local e = SURF.entrance()
        if e then zlo, zhi = e.z - 20, e.z + 5 end
    end
    for _, b in ipairs(df.global.world.buildings.other.WELL) do
        if b:getBuildStage() >= b:getMaxBuildStage() and not in_cavern(b.x1, b.y1, b.z)
            and (not zlo or (b.z >= zlo and b.z <= zhi)) then
            for z = b.z, math.max(0, b.z - 80), -1 do
                local f = dfhack.maps.getTileFlags(b.x1, b.y1, z)
                if not f then break end
                if f.flow_size >= 1 and not f.liquid_type then
                    if not in_cistern(b.x1, b.y1, z) then return b end
                    break
                end
                local a = attrs(b.x1, b.y1, z)
                if z < b.z and not (a and (a.shape == Sh.EMPTY or a.shape == Sh.RAMP_TOP)) then break end
            end
        end
    end
end

local D4 = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}

WELL_FILTERS = {
    {flags2 = {building_material = true, non_economic = true}},
    {flags2 = {lye_milk_free = true}, item_type = df.item_type.BUCKET, vector_id = df.job_item_vector_id.BUCKET},
    {item_type = df.item_type.CHAIN, vector_id = df.job_item_vector_id.CHAIN},
    {item_type = df.item_type.TRAPPARTS, vector_id = df.job_item_vector_id.TRAPPARTS},
}

-- all tiles round the shaft and stair, level by level, are rock
local function sealed(cx, cy, sx, sy, zlo, zhi)
    for z = zlo, zhi do
        for x = math.min(cx, sx) - 1, math.max(cx, sx) + 1 do
            for y = math.min(cy, sy) - 1, math.max(cy, sy) + 1 do
                if not ((x == cx and y == cy) or (x == sx and y == sy)) and not rock(x, y, z) then return false end
            end
        end
        if not rock(cx, cy, z) or not rock(sx, sy, z) then return false end
    end
    return true
end

-- tunnel-mode tiles (tunnel, well tile and stair head, all on the well's
-- level) are cut out of rock nobody has checked: every D8 neighbour must be
-- solid rock off the aquifer or dry fort ground (no cavern, no open space,
-- no liquid, nothing hidden but rock) and the tile above must be neither
-- liquid nor open space, or the new floor opens the fort onto a cavern, an
-- aquifer or a drop (sealed() only covers the levels under the well)
function dig_safe(tiles, z)
    local mine = {}
    for _, t in ipairs(tiles) do mine[t[1] .. ',' .. t[2]] = true end
    for _, t in ipairs(tiles) do
        for dx = -1, 1 do for dy = -1, 1 do
            local x, y = t[1] + dx, t[2] + dy
            if not mine[x .. ',' .. y] then
                local a, f = attrs(x, y, z), dfhack.maps.getTileFlags(x, y, z)
                if not a or not f or f.flow_size > 0 or f.water_table or f.feature_local or f.feature_global
                    or a.shape == Sh.EMPTY or (f.hidden and a.shape ~= Sh.WALL) then return false end
            end
        end end
        local a, f = attrs(t[1], t[2], z + 1), dfhack.maps.getTileFlags(t[1], t[2], z + 1)
        if not a or not f or f.flow_size > 0 or a.shape == Sh.EMPTY then return false end
    end
    return true
end

-- a site: T (well, fort floor) over rock over open air over real water
-- the search box round the entrance
-- hospitals (df-ai's infirmary rooms, from the zones the game has): the
-- well goes as close to one as it can. Patients in bed only get water
-- carried to them in buckets (user: "people die when they are injured and
-- dont have water to drink")
local function hospitals()
    local out = {}
    -- DF 53: a hospital is a meeting-hall zone assigned to a Hospital
    -- location (there is no hospital zone type)
    pcall(function()
        local site = df.global.plotinfo.main.fortress_site
        local hosp = {}
        for _, ab in ipairs(site.buildings) do
            if ab:getType() == df.abstract_building_type.HOSPITAL then hosp[ab.id] = true end
        end
        for _, z in ipairs(df.global.world.buildings.other.ANY_ZONE) do
            if z.location_id ~= -1 and hosp[z.location_id] then
                out[#out + 1] = {x = (z.x1 + z.x2) // 2, y = (z.y1 + z.y2) // 2, z = z.z}
            end
        end
    end)
    return out
end

local ANCHOR   -- set while planning a well for somewhere else (the deep fort)
local function box()
    local cit = dfhack.units.getCitizens(true)[1]
    if not cit then return nil end
    local e = ANCHOR or SURF.entrance() or cit.pos
    local mx, my = dfhack.maps.getTileSize()
    local hosp_loc = {}
    pcall(function()
        for _, ab in ipairs(df.global.plotinfo.main.fortress_site.buildings) do
            if ab:getType() == df.abstract_building_type.HOSPITAL then hosp_loc[ab.id] = true end
        end
    end)
    return {e = {x = e.x, y = e.y, z = e.z}, x1 = math.max(2, e.x - 50), x2 = math.min(mx - 3, e.x + 50), hosp = hospitals(), hosp_loc = hosp_loc}
end

-- how far a well at x,y,z is from the nearest hospital (tiles, a level
-- counting as 3)
local function hosp_dist(bx, x, y, z)
    local best = 60
    for _, h in ipairs(bx.hosp or {}) do
        local d = math.abs(h.x - x) + math.abs(h.y - y) + 3 * math.abs(h.z - z)
        if d < best then best = d end
    end
    return best
end

-- The water must be nature's (a lake, a cavern pool), never df-ai's own
-- aqueduct or cistern: those are fed from a river and stand under its
-- pressure, so an open shaft into one fills to the top and spills over the
-- well. Chantedink's shaft went into the cistern aqueduct under a library
-- (its 7x7 "real body of water" test passed with 12 aqueduct tiles); the
-- floor stood 2-5 deep around the well and 20 dwarves drowned in 202-205.
local function natural_water(x, y, wz, zair)
    return not PLAN.planned_column(x, y, wz, zair)
end

-- The well's own floor (and its stairhead): not a room df-ai planned for
-- something else (dwarves eat, sit and leave seeds in libraries and dining
-- halls) and not a dining or meeting zone; a plain corridor or a hospital
-- (the patients need the water) is fine. Owner, RALPH Q9.
local function well_floor_ok(bx, x, y, z)
    local d = PLAN.planned_room_at(x, y, x, y, z)
    if d and not ((d:find('^corridor') and not d:find('aqueduct')) or d:find('^location %(hospital%)')) then
        return false
    end
    for _, zn in ipairs(df.global.world.buildings.other.ACTIVITY_ZONE) do
        if zn.z == z and zn.x1 <= x and zn.x2 >= x and zn.y1 <= y and zn.y2 >= y
            and (zn.type == df.civzone_type.DiningHall or zn.type == df.civzone_type.MeetingHall)
            and not (zn.location_id ~= -1 and bx.hosp_loc and bx.hosp_loc[zn.location_id]) then
            return false
        end
    end
    return true
end

-- The well and its stairhead stand under a roof, never on open-sky ground
-- (FIX_PLAN 176): Faintbridges' three surface wells (z164) hung over a
-- 50-level open column into a cavern pool; the open sky above made that
-- pool's top freeze every winter (the wells read dry from late autumn to
-- spring, FIX_PLAN 134), and the yard round them is where raids are fought:
-- two soldiers (159 and 190) dodged onto a well in a fight and fell 50
-- levels to their death. A roofed well keeps its water liquid and lies
-- off the battlefield.
local function open_sky(x, y, z)
    local f = dfhack.maps.getTileFlags(x, y, z)
    return f and f.outside
end

-- how deep a shaft may go. A well works over water any distance below, as
-- long as the column is open: Boatsbrands' only lasting water was a cavern
-- lake 55 levels under the entrance, past the old 45-level limit, and a pump
-- stack that tall would need some 550 power
local MAX_DEPTH = 90

-- scan columns x1..x2 (all of them if not given), keeping the best in `best`
function find_site(xa, xb, best)
    local bx = box()
    if not bx then return nil, 'no citizens' end
    local e = bx.e
    local mx, my = dfhack.maps.getTileSize()
    for x = xa or bx.x1, xb or bx.x2 do
        for y = math.max(2, e.y - 50), math.min(my - 3, e.y + 50) do
            -- walk down the column: floor, rock (>=1), air (>=0), water
            local top, rocks, airs = nil, 0, 0
            for z = e.z + 3, math.max(1, e.z - MAX_DEPTH), -1 do
                if top and airs == 0 and rock(x, y, z) then
                    rocks = rocks + 1
                elseif top and rocks > 0 and open_air(x, y, z) then
                    airs = airs + 1
                elseif top and rocks > 0 and water(x, y, z) then
                    local wz = z
                    local cost = rocks * 3 + math.abs(x - e.x) + math.abs(y - e.y) + math.abs(top - e.z) + 2 * hosp_dist(bx, x, y, top)
                    if not best or cost < best.cost then
                        -- a real body of water, not a puddle
                        local n = 0
                        for dx = -3, 3 do for dy = -3, 3 do
                            local f = dfhack.maps.getTileFlags(x + dx, y + dy, wz)
                            if f and f.flow_size >= 3 and not f.liquid_type then n = n + 1 end
                        end end
                        if n >= 12 and natural_water(x, y, wz, top - rocks - 1) and well_floor_ok(bx, x, y, top)
                            and not open_sky(x, y, top) then
                            local zlo = top - rocks   -- lowest rock level of the shaft
                            for _, d in ipairs(D4) do
                                local sx, sy = x + d[1], y + d[2]
                                if fort_floor(sx, sy, top) and not open_sky(sx, sy, top) and well_floor_ok(bx, sx, sy, top) and sealed(x, y, sx, sy, zlo, top - 1)
                                    -- not through rooms df-ai has planned on the levels below
                                    and not PLAN.planned_column(x, y, zlo, top - 1) and not PLAN.planned_column(sx, sy, zlo, top - 1) then
                                    -- someone can still reach the well, and the stairhead, once walled
                                    local t_ok, s_ok = false, false
                                    for _, d2 in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1}}) do
                                        local ax, ay = x + d2[1], y + d2[2]
                                        if not (ax == sx and ay == sy) and fort_floor(ax, ay, top) then t_ok = true end
                                        local bx, by = sx + d2[1], sy + d2[2]
                                        if not (bx == x and by == y) and fort_floor(bx, by, top) then s_ok = true end
                                    end
                                    if t_ok and s_ok then
                                        best = {x = x, y = y, sx = sx, sy = sy, top = top, zlo = zlo, wz = wz, cost = cost}
                                        break
                                    end
                                end
                            end
                        end
                    end
                    break
                elseif fort_floor(x, y, z) then
                    top, rocks, airs = z, 0, 0
                else
                    if top and rocks > 0 then break end   -- something else in the way
                    top, rocks, airs = nil, 0, 0
                end
            end
        end
    end
    if not best then return nil, 'no spot where a shaft from the fort floor goes through solid rock to water' end
    return best
end

-- Fallback when no fort floor stands straight over the water (FIX_PLAN 67:
-- Sculpturebells' halls lay beside its lake, not over it, and the fort had
-- no well for three years): the well tile may be solid rock at the end of a
-- straight tunnel of up to TUNNEL_MAX rock tiles from a fort floor. The
-- stair goes beside the well tile OFF the tunnel axis, so the tunnel's last
-- tile touches it only at a corner and walling the stairhead leaves the
-- well reachable.
--   fort floor  F t t T      t tunnel (dug first), T well tile (dug, then
--                     S        channelled like any shaft), S stair
TUNNEL_MAX = 12

-- the shortest straight rock tunnel from a fort floor to x,y,z (not counting
-- x,y,z itself): {dx, dy, len} (len 0: the floor is right beside it)
function tunnel_to(x, y, z, maxlen)
    local best
    for _, d in ipairs(D4) do
        for k = 1, (maxlen or TUNNEL_MAX) + 1 do
            local tx, ty = x + d[1] * k, y + d[2] * k
            if fort_floor(tx, ty, z) then
                if k == 1 or not PLAN.planned_room_at(math.min(x + d[1], x + d[1] * (k - 1)), math.min(y + d[2], y + d[2] * (k - 1)), math.max(x + d[1], x + d[1] * (k - 1)), math.max(y + d[2], y + d[2] * (k - 1)), z) then
                    if not best or k - 1 < best.len then best = {dx = -d[1], dy = -d[2], len = k - 1} end
                end
                break
            end
            if not rock(tx, ty, z) then break end
        end
    end
    return best
end

-- the tunnel's tiles, from the fort floor end to the well tile (inclusive)
function tunnel_tiles(p)
    local t = {}
    if not p.tunnel then return t end
    if p.tunnel.tiles then
        for i, v in ipairs(p.tunnel.tiles) do t[i] = {v[1], v[2]} end
        return t
    end
    for k = p.tunnel.len, 0, -1 do
        t[#t + 1] = {p.x - p.tunnel.dx * k, p.y - p.tunnel.dy * k}
    end
    return t
end

function find_site_tunnel(xa, xb, best)
    local bx = box()
    if not bx then return nil, 'no citizens' end
    local e = bx.e
    local mx, my = dfhack.maps.getTileSize()
    -- the well must count as the fort's (working_well looks from 20 under the
    -- entrance up; a deep-fort anchor wants it within 3 levels)
    local zmin, zmax = e.z - (ANCHOR and 3 or 20), e.z + 3
    for x = xa or bx.x1, xb or bx.x2 do
        for y = math.max(2, e.y - 50), math.min(my - 3, e.y + 50) do
            -- a rock run (rt..rb), then open air, then water
            local rt, rb, airs = nil, nil, 0
            for z = zmax, math.max(1, e.z - MAX_DEPTH), -1 do
                if rt and airs == 0 and rock(x, y, z) then
                    rb = z
                elseif rt and open_air(x, y, z) then
                    airs = airs + 1
                elseif rt and water(x, y, z) and rt > rb then
                    local wz = z
                    local n = 0
                    for dx = -3, 3 do for dy = -3, 3 do
                        local f = dfhack.maps.getTileFlags(x + dx, y + dy, wz)
                        if f and f.flow_size >= 3 and not f.liquid_type then n = n + 1 end
                    end end
                    if n >= 12 and natural_water(x, y, wz, rb - 1) then
                        for top = math.min(rt, zmax), math.max(rb + 1, zmin), -1 do
                            local rocks = top - rb
                            local tun = not PLAN.planned_column(x, y, rb, top) and tunnel_to(x, y, top)
                            if tun then
                                local cost = rocks * 3 + tun.len * 3 + 10 + math.abs(x - e.x) + math.abs(y - e.y) + math.abs(top - e.z) + 2 * hosp_dist(bx, x, y, top)
                                if not best or cost < best.cost then
                                    for _, sd in ipairs({{-tun.dy, tun.dx}, {tun.dy, -tun.dx}}) do
                                        local sx, sy = x + sd[1], y + sd[2]
                                        local cand = {x = x, y = y, sx = sx, sy = sy, top = top, zlo = rb, wz = wz, cost = cost,
                                            tunnel = {dx = tun.dx, dy = tun.dy, len = tun.len}}
                                        local cut = tunnel_tiles(cand)
                                        cut[#cut + 1] = {sx, sy}
                                        if rock(sx, sy, top) and sealed(x, y, sx, sy, rb, top - 1)
                                            and not PLAN.planned_column(sx, sy, rb, top) and dig_safe(cut, top) then
                                            best = cand
                                            break
                                        end
                                    end
                                end
                            end
                        end
                    end
                    break
                elseif rock(x, y, z) then
                    rt, rb, airs = z, z, 0
                else
                    rt, rb, airs = nil, nil, 0
                end
            end
        end
    end
    if not best then return nil, ('no spot where a shaft from the fort floor, or from a rock tunnel of up to %d tiles off it, goes through solid rock to water'):format(TUNNEL_MAX) end
    return best
end

-- the same search spread over game ticks, 3 columns of the box at a time
-- (all at once is ~300,000 tiles: the game would stall)
local function scan_async(done)
    local bx = box()
    if not bx then done(nil, 'no citizens') return end
    local best
    local finder = find_site
    local function slice(x)
        if x > bx.x2 then
            if best then done(best) return end
            if finder == find_site then
                -- nothing straight under a fort floor: try tunnels off one
                finder = find_site_tunnel
                dfhack.timeout(2, 'ticks', function() slice(bx.x1) end)
                return
            end
            done(nil, ('no spot where a shaft from the fort floor, or from a rock tunnel of up to %d tiles off it, goes through solid rock to water'):format(TUNNEL_MAX))
            return
        end
        local ok, b = pcall(finder, x, math.min(bx.x2, x + 2), best)
        if ok and b then best = b end
        dfhack.timeout(2, 'ticks', function() slice(x + 3) end)
    end
    slice(bx.x1)
end

-- dig designations (only where there's no dig job yet)
-- each repair is printed once per session, not on every pass
local noted = {}
local function note(msg)
    if noted[msg] then return end
    noted[msg] = true
    print('dfai-wellshaft: ' .. msg)
end

local function designate(p)
    local jobs = {}
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and (j.job_type == df.job_type.Dig or j.job_type == df.job_type.DigChannel or j.job_type == df.job_type.CarveUpwardStaircase
            or j.job_type == df.job_type.CarveDownwardStaircase or j.job_type == df.job_type.CarveUpDownStaircase) then
            jobs[j.pos.x .. ',' .. j.pos.y .. ',' .. j.pos.z] = true
        end
        l = l.next
    end
    local function set(x, y, z, how)
        if jobs[x .. ',' .. y .. ',' .. z] then return end
        local f, occ = dfhack.maps.getTileFlags(x, y, z)
        if f and f.dig ~= how then
            f.dig = how
            dfhack.maps.getTileBlock(x, y, z).flags.designated = true
        end
    end
    local DD, CT = df.tile_dig_designation, df.construction_type
    -- 1. the whole stair first. Rock is dug; anything else in the way is
    -- repaired, or the dig waits forever (Boatsbrands: a floor had been
    -- built over the stair head, and one level of the stair had been dug
    -- out as a plain floor, which can't be dug into a stair again):
    --   - a constructed tile (floor, wall) is taken down first;
    --   - an open tile (floor, ramp, open space) gets the stair BUILT.
    local stairs_done = true
    for z = p.zlo, p.top do
        local sa = attrs(p.sx, p.sy, z)
        local want = (z == p.top and Sh.STAIR_DOWN) or (z == p.zlo and Sh.STAIR_UP) or Sh.STAIR_UPDOWN
        if sa and sa.shape ~= want then
            stairs_done = false
            local bld = dfhack.buildings.findAtTile(xyz2pos(p.sx, p.sy, z))
            if sa.material == Mat.CONSTRUCTION then
                if not bld then
                    pcall(dfhack.constructions.designateRemove, xyz2pos(p.sx, p.sy, z))
                    note(('took down the construction on the shaft stair at level %d'):format(z))
                end
            elseif sa.shape == Sh.WALL then
                set(p.sx, p.sy, z, (z == p.top and DD.DownStair) or (z == p.zlo and DD.UpStair) or DD.UpDownStair)
            elseif not bld then
                local kind = (z == p.top and CT.DownStair) or (z == p.zlo and CT.UpStair) or CT.UpDownStair
                if pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = kind, pos = xyz2pos(p.sx, p.sy, z)}) then
                    note(('building the shaft stair at level %d (an open tile can\'t be dug into a stair)'):format(z))
                end
            end
        end
    end
    if not stairs_done then return end
    -- 2. then the shaft from the BOTTOM up, one level at a time, each only
    -- once the level below is open. Channelling every level at once killed a
    -- miner at Channelevened: a level was cut out from above while he worked
    -- on it, and he fell 32 levels. Bottom-up, every channelled tile has open
    -- air under it, so nobody ever stands in the column.
    for z = p.zlo, p.top do
        if not open_air(p.x, p.y, z) then
            set(p.x, p.y, z, DD.Channel)
            return
        end
    end
end

local function shaft_open(p)
    for z = p.zlo, p.top do if not open_air(p.x, p.y, z) then return false end end
    return true
end

local function rope_ready()
    for _, i in ipairs(df.global.world.items.other.CHAIN) do
        if not (i.flags.forbid or i.flags.in_job or i.flags.in_building or i.flags.trader) then return true end
    end
    local queued = false
    for _, mo in ipairs(df.global.world.manager_orders.all) do
        if mo.job_type == df.job_type.MakeChain and mo.amount_left > 0 then queued = true end
    end
    if not queued then
        local cloth = 0
        for _, i in ipairs(df.global.world.items.other.CLOTH) do if not (i.flags.forbid or i.flags.in_job) then cloth = cloth + 1 end end
        dfhack.run_command_silent('workorder', cloth > 0 and '{"job":"MakeChain","material_category":["cloth"],"amount_total":2}'
            or '{"job":"MakeChain","material_category":["metal"],"amount_total":2}')
    end
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and j.job_type == df.job_type.MakeChain then j.flags.do_now = true j.flags.suspend = false end
        l = l.next
    end
    -- water before restraints: Topcloister's only 4 ropes were all tied up in
    -- empty restraints, with no cloth to make another. Take one down that
    -- isn't holding anything; its rope comes free for the well.
    for _, b in ipairs(df.global.world.buildings.other.CHAIN) do
        if b:getBuildStage() >= b:getMaxBuildStage() and not b.chained and #b.jobs == 0 then
            if pcall(dfhack.buildings.deconstruct, b) then return false end
        end
    end
    return false
end

local function units_in_stair(p)
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and u.pos.x == p.sx and u.pos.y == p.sy and u.pos.z >= p.zlo and u.pos.z < p.top then return u end
    end
end

-- dig the tunnel and the well tile out to plain floor (then the usual dig)
local function tunnel_step(s, p)
    local left, DD = 0, df.tile_dig_designation
    local todo = {}
    for _, t in ipairs(tunnel_tiles(p)) do
        local a = attrs(t[1], t[2], p.top)
        if a and a.shape == Sh.WALL then
            left = left + 1
            todo[t[1] .. ',' .. t[2] .. ',' .. p.top] = true
            local f = dfhack.maps.getTileFlags(t[1], t[2], p.top)
            if f and f.dig ~= DD.Default then
                f.dig = DD.Default
                f.hidden = false
                dfhack.maps.getTileBlock(t[1], t[2], p.top).flags.designated = true
            end
        end
    end
    if left == 0 then p.phase = 'dig' return false end
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and todo[j.pos.x .. ',' .. j.pos.y .. ',' .. j.pos.z] then j.flags.do_now = true end
        l = l.next
    end
    if not p.labor then dfhack.run_command_silent('dfai-toollabor', 'want', 'MINE', '8') p.labor = true end
    s.last = ('digging the tunnel to the well shaft at %d,%d level %d: %d of %d tiles to go'):format(p.x, p.y, p.top, left, p.tunnel.len + 1)
    return true
end

local function step(s)
    local p = s.current
    if p.phase == 'tunnel' and tunnel_step(s, p) then return end
    if p.phase == 'dig' then
        if shaft_open(p) then
            p.phase = 'seal'
        else
            designate(p)
            -- water comes first: enough miners to dig it even when half the
            -- fort is in bed (Topcloister: 24 of 56 resting, every miner
            -- resting or carrying water to them)
            if not p.labor then dfhack.run_command_silent('dfai-toollabor', 'want', 'MINE', '8') p.labor = true end
            -- and to the front of the queue: this is the fort's water
            local l = df.global.world.jobs.list.next
            while l do
                local j = l.item
                if j and j.pos.z >= p.zlo and j.pos.z <= p.top and ((j.pos.x == p.x and j.pos.y == p.y) or (j.pos.x == p.sx and j.pos.y == p.sy)) then
                    j.flags.do_now = true
                end
                l = l.next
            end
            local left = 0
            for z = p.zlo, p.top do if not open_air(p.x, p.y, z) then left = left + 1 end end
            s.last = ('digging the well shaft at %d,%d: %d of %d levels to go, water %d levels down'):format(p.x, p.y, left, p.top - p.zlo + 1, p.top - p.wz)
            return
        end
    end
    if p.phase == 'seal' then
        local a = attrs(p.sx, p.sy, p.top)
        -- a deep shaft keeps its stair: the low wells are reached by it
        if (a and a.shape == Sh.WALL) or p.top - p.wz > DEEP then
            p.phase = 'well'
        else
            local u = units_in_stair(p)
            if u then s.last = 'waiting for everyone to climb out of the shaft stair before it is walled up' return end
            if not dfhack.buildings.findAtTile(xyz2pos(p.sx, p.sy, p.top)) then
                local ok, err = pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.Wall, pos = xyz2pos(p.sx, p.sy, p.top)})
                if not ok then s.last = 'could not order the wall over the shaft stair: ' .. tostring(err) return end
            end
            s.last = 'shaft open to the water; walling up its stair so nothing climbs out'
            return
        end
    end
    if p.phase == 'well' then
        local b = dfhack.buildings.findAtTile(xyz2pos(p.x, p.y, p.top))
        if b and b:getType() == df.building_type.Well then
            if b:getBuildStage() >= b:getMaxBuildStage() then
                p.phase = 'done'
                p.well = b.id
                local occ = dfhack.maps.getTileBlock(p.x, p.y, p.top).occupancy[p.x % 16][p.y % 16]
                p.blocks = df.tile_building_occ[occ.building]
                s.done = p
                s.current = nil
                s.last = ('well built over the shaft at %d,%d level %d: water %d levels down'):format(p.x, p.y, p.top, p.top - p.wz)
                dfhack.gui.showAnnouncement('A well now draws water from the lake far below.', COLOR_LIGHTCYAN, true)
                pcall(function() reqscript('dfai-projects').done('wellshaft') end)
            else
                local has_rope = false
                for _, j in ipairs(b.jobs) do
                    j.flags.do_now = true j.flags.suspend = false
                    for _, ji in ipairs(j.items) do if ji.item:getType() == df.item_type.CHAIN then has_rope = true end end
                end
                if has_rope or rope_ready() then
                    s.last = 'the well is being built over the shaft'
                else
                    s.last = 'the well is waiting for a rope or chain (ordered; an empty restraint is taken down for one)'
                end
            end
            return
        end
        -- order the well first, so it is already waiting when a rope comes
        -- free (df-ai put a freed rope straight back into a new restraint)
        -- any plain stone, not just blocks: Topcloister had 495 blocks, none
        -- free (all in walls), and the well kept failing "unable to complete"
        local ok, err = pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Well, pos = xyz2pos(p.x, p.y, p.top), filters = WELL_FILTERS})
        if not ok then s.last = 'could not order the well: ' .. tostring(err) return end
        s.last = 'well ordered over the shaft'
        return
    end
end

-- tell df-ai to leave the shaft and its stair alone: a df-ai corridor laid
-- across the stair head floored it over, and the shaft was never dug
-- (Boatsbrands). Re-sent every pass (df-ai keeps the list only in memory).
function keep_open(p)
    local okp, ai = pcall(require, 'plugins.df-ai')
    if not okp or not ai.set_keep_open then return end
    if not p then pcall(ai.set_keep_open, KEY, '') return end
    local t = {}
    for z = p.zlo, p.top do
        t[#t + 1] = ('%d,%d,%d'):format(p.x, p.y, z)
        t[#t + 1] = ('%d,%d,%d'):format(p.sx, p.sy, z)
    end
    for _, c in ipairs(tunnel_tiles(p)) do t[#t + 1] = ('%d,%d,%d'):format(c[1], c[2], p.top) end
    pcall(ai.set_keep_open, KEY, table.concat(t, ';'))
end

-- A well of ours whose shaft fills to the top: water stands on the well's
-- own tile and on the floor round it. The water under it is under pressure
-- (a river-fed channel), so it spills over the room; dwarves crowd the well
-- to drink and fetch water and fall into the shaft (Chantedink: 30 drowned
-- at the bottom of one in 202-207). Owner (RALPH Q9): take it down, and floor
-- the hole once the water lets a floor be built. A finished well this script
-- built counts as overflowing after 3 wet passes in a row (1200 ticks each).
local function overflowing(x, y, z)
    local f = dfhack.maps.getTileFlags(x, y, z)
    if not f or f.liquid_type or f.flow_size < 1 then return false end
    local wet = 0
    for dx = -1, 1 do for dy = -1, 1 do
        if dx ~= 0 or dy ~= 0 then
            local g = dfhack.maps.getTileFlags(x + dx, y + dy, z)
            if g and not g.liquid_type and g.flow_size >= 1 then wet = wet + 1 end
        end
    end end
    return wet >= 2
end

local function unit_near(x, y, z)
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and u.pos.z == z and math.abs(u.pos.x - x) <= 1 and math.abs(u.pos.y - y) <= 1 then return u end
    end
end

-- a floor job is ordered only while the hole holds this much water or less
-- (DF refuses to build on a submerged site)
-- (Chantedink: one try at 1-2/7 was refused, the next at 1/7 was taken)
FLOOR_MAX_WATER = 1

local function retire_step(s)
    local r = s.retire
    local pos = xyz2pos(r.x, r.y, r.z)
    local what = r.what or 'overflowing well'
    local b = dfhack.buildings.findAtTile(pos)
    if b and b:getType() == df.building_type.Well then
        for _, j in ipairs(b.jobs) do
            if j.job_type == df.job_type.DestroyBuilding then
                j.flags.do_now = true
                r.last = ('taking down the ' .. what .. ' at %d,%d level %d'):format(r.x, r.y, r.z)
                return
            end
        end
        -- checked in the same tick as the order
        if unit_near(r.x, r.y, r.z) then r.last = 'the ' .. what .. ' is to come down; someone stands at it' return end
        dfhack.buildings.deconstruct(b)
        r.last = ('ordered the ' .. what .. ' at %d,%d level %d taken down'):format(r.x, r.y, r.z)
        print('[wellshaft] ' .. r.last)
        return
    end
    -- the well is gone: the fort no longer has a well of ours (a new shaft
    -- may be planned, by the rules that keep wells off df-ai's own water)
    if s.done and (s.done.well == r.well or (s.done.x == r.x and s.done.y == r.y and s.done.top == r.z)) then
        s.done = nil
        print(('[wellshaft] the ' .. what .. ' at %d,%d level %d is down'):format(r.x, r.y, r.z))
    end
    local a = attrs(r.x, r.y, r.z)
    if a and a.shape == Sh.FLOOR then
        s.retire = nil
        s.last = ('the ' .. what .. '\'s hole at %d,%d level %d is floored over'):format(r.x, r.y, r.z)
        print('[wellshaft] ' .. s.last)
        return
    end
    if b and b:getType() == df.building_type.Construction then
        local why = 'waiting for a builder'
        for _, j in ipairs(b.jobs) do
            j.flags.do_now = true
            if j.flags.suspend then why = 'the job is suspended (water on the site)' end
        end
        r.last = ('flooring the old well hole at %d,%d level %d: %s'):format(r.x, r.y, r.z, why)
        return
    end
    if b then r.last = 'the old well hole has another building on it' return end
    local f = dfhack.maps.getTileFlags(r.x, r.y, r.z)
    if f and f.flow_size > FLOOR_MAX_WATER then
        r.last = ('the old well is down; its hole at %d,%d level %d holds %d/7 water, floored once it drops to %d'):format(r.x, r.y, r.z, f.flow_size, FLOOR_MAX_WATER)
        return
    end
    if unit_near(r.x, r.y, r.z) then r.last = 'the old well hole is to be floored; someone stands beside it' return end
    -- constructBuilding returns nil (no error) when the site won't take it
    local ok, fl, err = pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.Floor, pos = pos})
    r.last = (ok and fl) and ('floor ordered over the old well hole at %d,%d level %d'):format(r.x, r.y, r.z)
        or ('the game would not take a floor over the old well hole (%d/7 water): %s; trying again next pass'):format(f and f.flow_size or -1, tostring(ok and err or fl))
    print('[wellshaft] ' .. r.last)
end

-- A well on open-sky ground over a deep drop (owner, RALPH Q47 "a"):
-- Faintbridges' three yard wells hung over a 49-level open column; two
-- soldiers fell down them in raid fights (159, 190) and the open sky froze
-- the pool under them every winter. Once the fort has ROOFED_MIN finished
-- wells under a roof, such wells come down one at a time and each hole is
-- floored (retire_step). Only wells outside df-ai's own plan (a planned
-- well would be rebuilt by df-ai's furnish pass) and outside caverns.
SKY_DROP = 4        -- open levels under the well that make a fall deadly
ROOFED_MIN = 2
local function open_drop(x, y, z)
    local n = 0
    for zz = z - 1, math.max(0, z - 90), -1 do
        local a = attrs(x, y, zz)
        if not a or not (a.shape == Sh.EMPTY or a.shape == Sh.RAMP_TOP) then break end
        n = n + 1
    end
    return n
end
function sky_wells()
    local roofed, sky = 0, {}
    for _, b in ipairs(df.global.world.buildings.other.WELL) do
        if b:getBuildStage() >= b:getMaxBuildStage() and not in_cavern(b.x1, b.y1, b.z) then
            if open_sky(b.x1, b.y1, b.z) then
                local drop = open_drop(b.x1, b.y1, b.z)
                local okp, ai = pcall(require, 'plugins.df-ai')
                local planned = false
                if okp and ai.planned_wells then
                    local ok2, d = pcall(ai.planned_wells)
                    planned = ok2 and type(d) == 'string' and (';' .. d):find((';%d,%d,%d,'):format(b.x1, b.y1, b.z), 1, true) ~= nil
                end
                if drop >= SKY_DROP and not planned then sky[#sky + 1] = {b = b, drop = drop} end
            else
                roofed = roofed + 1
            end
        end
    end
    return sky, roofed
end

local function check_retire(s)
    local d = s.done
    if not s.retire then
        local sky, roofed = sky_wells()
        if #sky > 0 and roofed >= ROOFED_MIN then
            local w = sky[1]
            s.retire = {x = w.b.x1, y = w.b.y1, z = w.b.z, well = w.b.id, what = 'open-sky well'}
            print(('[wellshaft] the open-sky well at %d,%d level %d (%d open levels under it) comes down: %d roofed well(s) serve'):format(w.b.x1, w.b.y1, w.b.z, w.drop, roofed))
            dfhack.gui.showAnnouncement('An open-sky well over a deep drop is coming down; the fort drinks from its roofed wells.', COLOR_LIGHTCYAN, true)
        end
    end
    if not s.retire and d and d.well then
        local b = df.building.find(d.well)
        if b and b:getType() == df.building_type.Well and b:getBuildStage() >= b:getMaxBuildStage() and overflowing(d.x, d.y, d.top) then
            -- passes at least 1000 ticks apart (a restart runs the loop at once,
            -- and `now` once more)
            local now = df.global.cur_year * 403200 + df.global.cur_year_tick
            if not s.wet_at or now - s.wet_at >= 1000 or now < s.wet_at then
                s.wet = (s.wet or 0) + 1
                s.wet_at = now
            end
            if s.wet >= 3 then
                s.retire = {x = d.x, y = d.y, z = d.top, well = d.well}
                s.wet, s.wet_at = nil, nil
                dfhack.gui.showAnnouncement('The well overflows: water rises through it onto the floor. It is coming down.', COLOR_LIGHTCYAN, true)
            end
        else
            s.wet, s.wet_at = nil, nil
        end
    end
    if s.retire then retire_step(s) end
end

-- A deep shaft's one well is far too slow to drink from: the bucket takes
-- ~35 ticks a level each way, so a well 42 levels over the water serves
-- about one drink every 2900 ticks (wiki Well: "if your water source is very
-- deep ... thirsty dwarves will swarm the well awaiting their turn").
-- Sculpturebells 111-112: 47 of 103 thirsty and 14 dead of thirst in one
-- summer beside such a well. So a shaft deeper than DEEP keeps its stair
-- open and gets LOW_WELLS more wells stacked in the same column just over
-- the water, each reached from the stair beside it (wells stacked in one
-- column don't block each other, wiki Well). Each bucket travels a few levels.
DEEP = 10
LOW_WELLS = 4
-- A well is a hole in the floor: dwarves can fall through it when they
-- flee or dodge (wiki Well). Wells hung straight over an open cavern see
-- what lives there: Sculpturebells 112, low wells one level over a cavern
-- lake, forgotten beast Holeevil swimming below; well users cancelled
-- "Fill pond: Interrupted by a forgotten beast", a weaver fell through
-- ("jumps out of the weaver's flight path") and two dwarves died in the
-- lake under the wells. So when the space under the shaft's last rock level
-- is wide open, the low wells start GUARD levels up, over a closed 1x1 rock
-- shaft, and any older well below that line comes down.
GUARD = 3
local function open_below(p)
    for dx = -1, 1 do
        for dy = -1, 1 do
            if dx ~= 0 or dy ~= 0 then
                local a = attrs(p.x + dx, p.y + dy, p.zlo - 1)
                if a and a.shape ~= Sh.WALL then return true end
            end
        end
    end
    return false
end
local function low_start(p)
    return p.zlo + (open_below(p) and GUARD or 0)
end
local function low_levels(p)
    local t = {}
    local z0 = low_start(p)
    for z = z0, math.min(p.top - 2, math.max(p.wz + 8, z0 + LOW_WELLS - 1)) do
        if #t >= LOW_WELLS then break end
        t[#t + 1] = z
    end
    return t
end
-- Once the sealed sump's well serves (item 83), the low wells over the open
-- lake are retired: they hang over 1-2/7 water a beast swims in, four
-- dwarves fell down that column (Q30), and re-carving the stair head fought
-- a floor built over it (Sculpturebells 136: "Carve downward staircase:
-- Inappropriate dig square" 79 per 3000 gamelog lines). The stair head is
-- left as it is (a floor there seals the shaft), the low wells come down and
-- their open column is floored, a few levels at a time.
local function sump_well_serves(s)
    local b = s.sump
    if not b or b.phase ~= 'done' or not b.well then return nil end
    local w = df.building.find(b.well)
    if w and w:getType() == df.building_type.Well and w:getBuildStage() >= w:getMaxBuildStage() then return w end
end
local function retire_low_wells(s, p, sw)
    -- our own stair-head carve: unmark it and drop its unworked job
    local f = dfhack.maps.getTileFlags(p.sx, p.sy, p.top)
    if f and f.dig == df.tile_dig_designation.DownStair then f.dig = df.tile_dig_designation.No end
    local drop = {}
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and j.job_type == df.job_type.CarveDownwardStaircase and j.pos.x == p.sx and j.pos.y == p.sy and j.pos.z == p.top
            and not dfhack.job.getWorker(j) then drop[#drop + 1] = j end
        l = l.next
    end
    for _, j in ipairs(drop) do pcall(dfhack.job.removeJob, j) end
    local function unit_on(x, y, z)
        for _, u in ipairs(df.global.world.units.active) do
            if not dfhack.units.isDead(u) and u.pos.x == x and u.pos.y == y and u.pos.z == z then return true end
        end
    end
    -- the low wells come down
    local wells = 0
    for z = p.zlo, p.top - 1 do
        local b = dfhack.buildings.findAtTile(xyz2pos(p.x, p.y, z))
        if b and b:getType() == df.building_type.Well then
            wells = wells + 1
            local queued = false
            for _, j in ipairs(b.jobs) do
                if j.job_type == df.job_type.DestroyBuilding then j.flags.do_now = true queued = true end
            end
            if not queued then
                dfhack.buildings.deconstruct(b)
                print(('[wellshaft] the low well at %d,%d level %d comes down: the sealed sump well at %d,%d level %d serves'):format(p.x, p.y, z, sw.x1, sw.y1, sw.z))
            end
        end
    end
    if wells > 0 then
        s.last = ('retiring the low wells at %d,%d: %d coming down (the sealed sump well at %d,%d level %d serves)'):format(p.x, p.y, wells, sw.x1, sw.y1, sw.z)
        return true
    end
    -- then their open column is floored, at most 4 floors pending at a time
    local pending, open = 0, {}
    for z = p.zlo, p.top - 1 do
        local b = dfhack.buildings.findAtTile(xyz2pos(p.x, p.y, z))
        if b and b:getType() == df.building_type.Construction then
            pending = pending + 1
            for _, j in ipairs(b.jobs) do j.flags.suspend = false end
        elseif not b and open_air(p.x, p.y, z) then
            open[#open + 1] = z
        end
    end
    local placed = 0
    for i = #open, 1, -1 do
        local z = open[i]
        if pending + placed >= 4 then break end
        if not unit_on(p.x, p.y, z) then
            local ok, fl = pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.Floor, pos = xyz2pos(p.x, p.y, z)})
            if ok and fl then placed = placed + 1 end
        end
    end
    if placed > 0 then
        print(('[wellshaft] flooring the retired low-well column at %d,%d: %d floor(s) ordered, %d level(s) still open'):format(p.x, p.y, placed, #open - placed))
    end
    if pending + #open > 0 then
        s.last = ('flooring the retired low-well column at %d,%d: %d level(s) open, %d floor(s) being built'):format(p.x, p.y, pending + #open, pending + placed)
    else
        s.last = ('the low wells at %d,%d are retired and their column floored: the fort drinks from the sealed sump well at %d,%d level %d'):format(p.x, p.y, sw.x1, sw.y1, sw.z)
    end
    return true
end
local function low_wells(s)
    local p = s.done
    if not p or not p.wz or not p.sx or p.top - p.wz <= DEEP then return false end
    local sw = sump_well_serves(s)
    if sw then return retire_low_wells(s, p, sw) end
    keep_open(p)
    -- 1. the stair head is open again (an older pass walled it)
    local a = attrs(p.sx, p.sy, p.top)
    if a and a.shape == Sh.WALL then
        local pos = xyz2pos(p.sx, p.sy, p.top)
        if a.material == Mat.CONSTRUCTION and not dfhack.buildings.findAtTile(pos) then
            pcall(dfhack.constructions.designateRemove, pos)
        end
        s.last = ('the well at %d,%d is %d levels over the water, too slow to drink from: opening its shaft stair for wells further down'):format(p.x, p.y, p.top - p.wz)
        return true
    end
    -- taking the wall down leaves a plain floor (Sculpturebells): carve the
    -- stair head again (a DownStair dig on a floor works in DF 53)
    if a and a.shape == Sh.FLOOR and not dfhack.buildings.findAtTile(xyz2pos(p.sx, p.sy, p.top)) then
        local f = dfhack.maps.getTileFlags(p.sx, p.sy, p.top)
        -- a BUILT floor can't be carved (DF cancels "Inappropriate dig
        -- square" every time): take the construction down instead, which
        -- brings back the stair under it
        if a.material == Mat.CONSTRUCTION then
            if f.dig == df.tile_dig_designation.DownStair then f.dig = df.tile_dig_designation.No end
            pcall(dfhack.constructions.designateRemove, xyz2pos(p.sx, p.sy, p.top))
            s.last = ('taking up the floor built over the stair head at %d,%d level %d to reach the low wells'):format(p.sx, p.sy, p.top)
            return true
        end
        if f.dig ~= df.tile_dig_designation.DownStair then
            f.dig = df.tile_dig_designation.DownStair
            dfhack.maps.getTileBlock(p.sx, p.sy, p.top).flags.designated = true
        end
        local l = df.global.world.jobs.list.next
        while l do
            local j = l.item
            if j and j.pos.x == p.sx and j.pos.y == p.sy and j.pos.z == p.top then j.flags.do_now = true end
            l = l.next
        end
        s.last = ('carving the stair head at %d,%d level %d down to the low wells'):format(p.sx, p.sy, p.top)
        return true
    end
    -- 2. the stair runs all the way down
    for z = p.zlo, p.top - 1 do
        local sa = attrs(p.sx, p.sy, z)
        if not sa or (sa.shape ~= Sh.STAIR_UPDOWN and sa.shape ~= Sh.STAIR_UP) then
            s.last = ('the shaft stair at %d,%d is broken at level %d; no low wells'):format(p.sx, p.sy, z)
            return true
        end
    end
    -- 3. the wells, lowest first, one order at a time
    local built, levels = 0, low_levels(p)
    -- 3a. wells below the guard line (an older pass hung them right over the
    -- open space) come down once one guarded well stands; their ropes and
    -- buckets then go into the guarded ones
    local guarded = false
    for _, z in ipairs(levels) do
        local b = dfhack.buildings.findAtTile(xyz2pos(p.x, p.y, z))
        if b and b:getType() == df.building_type.Well and b:getBuildStage() >= b:getMaxBuildStage() then guarded = true end
    end
    if guarded then
        local busy = false
        for z = p.zlo, low_start(p) - 1 do
            local b = dfhack.buildings.findAtTile(xyz2pos(p.x, p.y, z))
            if b and b:getType() == df.building_type.Well then
                local queued = false
                for _, j in ipairs(b.jobs) do
                    if j.job_type == df.job_type.DestroyBuilding then j.flags.do_now = true queued = true end
                end
                if not queued then
                    dfhack.buildings.deconstruct(b)
                    print(('[wellshaft] the low well at %d,%d level %d comes down: it hangs right over open space (%d levels of closed shaft wanted)'):format(p.x, p.y, z, GUARD))
                end
                busy = true
            end
        end
        if busy then
            s.last = ('taking down the wells at %d,%d below level %d: they hang right over open space'):format(p.x, p.y, low_start(p))
            return true
        end
    end
    for _, z in ipairs(levels) do
        local pos = xyz2pos(p.x, p.y, z)
        local b = dfhack.buildings.findAtTile(pos)
        if b and b:getType() == df.building_type.Well then
            if b:getBuildStage() >= b:getMaxBuildStage() then
                built = built + 1
            else
                local has_rope = false
                for _, j in ipairs(b.jobs) do
                    j.flags.do_now = true j.flags.suspend = false
                    for _, ji in ipairs(j.items) do if ji.item:getType() == df.item_type.CHAIN then has_rope = true end end
                end
                if not has_rope then rope_ready() end
                s.last = ('low well %d of %d going up at %d,%d level %d (%d over the water)%s'):format(built + 1, #levels, p.x, p.y, z, z - p.wz,
                    has_rope and '' or ', waiting for a rope or chain')
                return true
            end
        elseif not b and open_air(p.x, p.y, z) then
            local ok, w = pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Well, pos = pos, filters = WELL_FILTERS})
            s.last = (ok and w) and ('low well %d of %d ordered at %d,%d level %d (%d over the water)'):format(built + 1, #levels, p.x, p.y, z, z - p.wz)
                or ('the game would not take a well at %d,%d level %d: %s'):format(p.x, p.y, z, tostring(ok and 'site refused' or w))
            if ok and w then print('[wellshaft] ' .. s.last) end
            return true
        end
    end
    -- 4. the top well's bucket is ~10x slower than a low one, and dwarves
    -- queue there first and wait (Sculpturebells: 5 standing at it, one at
    -- thirst 48000, while a low well stood free). Once two low wells stand,
    -- the top one comes down and its hole is floored.
    local top = xyz2pos(p.x, p.y, p.top)
    local tb = dfhack.buildings.findAtTile(top)
    local function unit_on(pos)
        for _, u in ipairs(df.global.world.units.active) do
            if not dfhack.units.isDead(u) and same_xyz(u.pos, pos) then return true end
        end
    end
    if built >= 2 and tb and tb:getType() == df.building_type.Well then
        for _, j in ipairs(tb.jobs) do
            if j.job_type == df.job_type.DestroyBuilding then j.flags.do_now = true s.last = 'taking down the slow top well: the low wells serve faster' return true end
        end
        if not unit_on(top) then
            dfhack.buildings.deconstruct(tb)
            print(('[wellshaft] the top well at %d,%d level %d (%d over the water) comes down: %d low wells serve faster'):format(p.x, p.y, p.top, p.top - p.wz, built))
        end
        s.last = 'taking down the slow top well: the low wells serve faster'
        return true
    end
    if built >= 2 and tb and tb:getType() == df.building_type.Construction then
        for _, j in ipairs(tb.jobs) do j.flags.do_now = true end
        s.last = 'flooring the old top well hole'
        return true
    end
    if built >= 2 and not tb and open_air(p.x, p.y, p.top) and not unit_on(top) then
        local ok, fl = pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.Floor, pos = top})
        s.last = (ok and fl) and 'floor ordered over the old top well hole' or 'the game would not take a floor over the old top well hole; trying again'
        return true
    end
    -- 5. the shaft between the top and the highest low well serves no well
    -- any more, but it is still an open hole beside every step of the stair,
    -- straight down into the water. Sculpturebells 115-117: beasts in the
    -- lake were seen up the column, startled dwarves dodged into it (9 falls
    -- to the lake; one victim was last seen 26 levels up) and 4 died. Floor it, level by
    -- level, once every low well stands (a floor never goes where a well is
    -- still to be built); the column under the wells stays open for the
    -- buckets.
    if built >= #levels and #levels > 0 and not (tb and tb:getType() == df.building_type.Well) then
        local pending, open = 0, {}
        for z = levels[#levels] + 1, p.top - 1 do
            local pos = xyz2pos(p.x, p.y, z)
            local b = dfhack.buildings.findAtTile(pos)
            if b and b:getType() == df.building_type.Construction then
                pending = pending + 1
                for _, j in ipairs(b.jobs) do j.flags.suspend = false end
            elseif not b and open_air(p.x, p.y, z) then
                open[#open + 1] = z
            end
        end
        local placed = 0
        for _, z in ipairs(open) do
            if pending + placed >= 4 then break end
            local pos = xyz2pos(p.x, p.y, z)
            if not unit_on(pos) then
                local ok, fl = pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.Floor, pos = pos})
                if ok and fl then placed = placed + 1 end
            end
        end
        if placed > 0 then
            print(('[wellshaft] flooring the dead shaft above the low wells at %d,%d: %d floor(s) ordered, %d level(s) still open'):format(p.x, p.y, placed, #open - placed))
        end
        if pending + #open > 0 then
            s.last = ('flooring the open shaft above the low wells at %d,%d (levels %d-%d): %d level(s) to go, %d floor(s) being built'):format(
                p.x, p.y, levels[#levels] + 1, p.top - 1, pending + #open, pending + placed)
            return true
        end
    end
    s.last = ('the fort drinks from %d low wells in the shaft at %d,%d (levels %s, %d-%d over the water)%s'):format(
        built, p.x, p.y, table.concat(levels, ','), levels[1] - p.wz, levels[#levels] - p.wz,
        (tb and tb:getType() == df.building_type.Well) and ' and one at the top' or '')
    return true
end

local function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local ok, err = pcall(function()
        check_retire(s)
        if s.sump and s.sump.phase ~= 'done' then
            local oks, e = pcall(sump_step, s)
            if not oks then s.sump.last = 'error: ' .. tostring(e) end
        elseif s.sump then
            local oks, e = pcall(topup_step, s)
            if not oks and s.sump.topup then s.sump.topup.last = 'error: ' .. tostring(e) end
            local okp, ep = pcall(pit_step, s)
            if not okp then s.sump.pit = s.sump.pit or {phase = 'error'} s.sump.pit.last = 'error: ' .. tostring(ep) end
        end
        if s.sump then
            local okg, e = pcall(sump_guard, s.sump)
            if not okg then s.sump.guard = 'guard error: ' .. tostring(e) end
        end
        if not s.current and s.want_at then
            -- a well asked for somewhere else (dfai-deepfort): plan it there
            local a = s.want_at
            local w = working_well(a.z - 3, a.z + 3)
            if w then s.want_at = nil s.last = ('the deep fort has its well (%d,%d level %d)'):format(w.x1, w.y1, w.z) return end
            if scanning then return end
            scanning = true
            ANCHOR = {x = a.x, y = a.y, z = a.z}
            s.last = ('looking for a well site by %d,%d level %d'):format(a.x, a.y, a.z)
            scan_async(function(p, why)
                scanning = false
                ANCHOR = nil
                local s2 = load()
                if not p then
                    s2.last = 'no well site by the deep fort: ' .. tostring(why)
                    s2.want_at.tries = (s2.want_at.tries or 0) + 1
                    if s2.want_at.tries >= 3 then s2.want_at = nil end
                    save(s2) return
                end
                p.phase = p.tunnel and 'tunnel' or 'dig'
                s2.current = p
                s2.want_at = nil
                s2.last = ('a well shaft for the deep fort is planned at %d,%d level %d, water %d levels down'):format(p.x, p.y, p.top, p.top - p.wz)
                pcall(function() reqscript('dfai-projects').add('wellshaft', 'A Well for the Deep Fort', p.x, p.y, p.zlo, p.sx, p.sy, p.top, true) end)
                save(s2)
            end)
            return
        end
        if not s.current and (not s.retire or s.retire.what) and low_wells(s) then return end
        if not s.current then
            local w = working_well()
            if w then s.last = ('the fort has a well over water that lasts (%d,%d level %d)'):format(w.x1, w.y1, w.z) return end
            -- a fresh fort only when the game itself says there's no water (it
            -- has no well yet but usually drinks from a river or pond:
            -- Channelevened started a 32-level shaft on its first day). From
            -- 20 citizens the fort needs water that never runs dry: patients
            -- in bed get only water carried in buckets, and the cistern well
            -- goes dry (user: "people die when they are injured and dont have
            -- water to drink")
            local citizens = #dfhack.units.getCitizens(true)
            local okp, pri = pcall(reqscript, 'dfai-priorities')
            if citizens < 20 and okp and not pri.no_water() then s.last = 'no well, but the fort has water to drink' return end
            -- looking is not free: once a game month at most
            local now = df.global.cur_year * 403200 + df.global.cur_year_tick
            if s.looked and now - s.looked < 33600 then return end
            s.looked = now
            if scanning then return end
            scanning = true
            s.last = 'no well reaches water: looking for a place to sink a shaft'
            scan_async(function(p, why)
                scanning = false
                local s2 = load()
                if not p then s2.last = 'no well shaft possible: ' .. tostring(why) save(s2) return end
                p.phase = p.tunnel and 'tunnel' or 'dig'
                s2.current = p
                s2.last = ('a well shaft is planned at %d,%d level %d, water %d levels down'):format(p.x, p.y, p.top, p.top - p.wz)
                pcall(function() reqscript('dfai-projects').add('wellshaft', 'A Well Shaft to the Lake', p.x, p.y, p.zlo, p.sx, p.sy, p.top, true) end)
                dfhack.gui.showAnnouncement('No well reaches water: the miners will sink a shaft to the lake below.', COLOR_LIGHTCYAN, true)
                save(s2)
            end)
            return
        end
        keep_open(s.current)
        step(s)
    end)
    if not ok then s.last = 'error: ' .. tostring(err) end
    save(s)
end

-- dfai-deepfort asks for a well by its halls
function request_at(x, y, z)
    local s = load()
    s.want_at = {x = x, y = y, z = z}
    save(s)
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
end

function status()
    local s = load()
    return 'well shaft: ' .. (s.last or 'idle') .. (s.retire and ('; ' .. (s.retire.last or 'an overflowing well is coming down')) or '')
        .. (s.sump and ('; sump (' .. tostring(s.sump.phase) .. '): ' .. (s.sump.last or 'planned')
            .. (s.sump.guard and ('; ' .. s.sump.guard) or '')
            .. (s.sump.topup and ('; top-up (' .. tostring(s.sump.topup.phase) .. '): ' .. (s.sump.topup.last or 'planned')) or '')
            .. (s.sump.pit and ('; well pit (' .. tostring(s.sump.pit.phase) .. '): ' .. (s.sump.pit.last or 'planned')) or '')) or '')
end

-- Sealed sump beside a cavern lake (docs/water-sump.md, design A; owner
-- RALPH Q30/Q32). DRY RUN ONLY: plans and prints, digs nothing. A 3x3,
-- two-level cistern in natural rock at the lake's level (no cavern tile,
-- no aquifer in it or its wall ring), one inlet tile between it and the
-- lake water (the floodgate's place), and a well column + escape stair over
-- the cistern, sealed in rock up to a fort floor.
SUMP_R = 16         -- how far from the lake point the cistern may sit (12 missed Sculpturebells' only pocket, 13 off)
local function lake_water(x, y, z)
    return water(x, y, z) and in_cavern(x, y, z)
end
-- any lake water (1/7+): a cavern lake's surface level is mostly shallow
-- (Sculpturebells 133: 454 wet tiles at the top level, only the hollows at
-- 7/7), and 1-3/7 still runs into a cistern dug lower beside it
local function lake_wet(x, y, z)
    local f = dfhack.maps.getTileFlags(x, y, z)
    return f and f.flow_size >= 1 and not f.liquid_type and in_cavern(x, y, z)
end
local function solid(x, y, z)
    return rock(x, y, z) and not in_cavern(x, y, z)
end
-- the cistern box x0..x0+2, y0..y0+2 at zl-1..zl, its ring, roof and floor
local function sump_box_ok(x0, y0, zl)
    for z = zl - 2, zl + 1 do
        for x = x0 - 1, x0 + 3 do
            for y = y0 - 1, y0 + 3 do
                if not solid(x, y, z) then return false end
            end
        end
    end
    return true
end
-- an inlet: a ring tile at zl beside the cistern whose outer side is lake
-- water; both ring tiles beside it stay rock (checked by sump_box_ok).
-- The inlet is a CARVED FORTIFICATION, not a dug gap: an open floodgate
-- lets creatures through (wiki Floodgate), so a dug inlet plus the escape
-- stair would be a swim-in route from the beasts' lake into the fort.
-- A fortification passes water, blocks creatures and is immune to building
-- destroyers, but only while it is NOT fully submerged: at 7/7 swimmers
-- pass (wiki Fortification, DF bug 3327). The cistern settles at the
-- lake's level, so the lake tile outside must stand at 4-6/7.
local function sump_inlet(x0, y0, zl)
    local best
    for i = 0, 2 do
        for _, c in ipairs({{x0 + i, y0 - 1, 0, -1}, {x0 + i, y0 + 3, 0, 1}, {x0 - 1, y0 + i, -1, 0}, {x0 + 3, y0 + i, 1, 0}}) do
            local ox, oy = c[1] + c[3], c[2] + c[4]
            local of = dfhack.maps.getTileFlags(ox, oy, zl)
            if lake_wet(ox, oy, zl) and of.flow_size <= 6 then
                -- the lake side must be real lake, not a 1-tile puddle:
                -- 6+ wet tiles round it, at least one of them 4/7+
                local n, deep = 0, false
                for dx = -2, 2 do for dy = -2, 2 do
                    if lake_wet(ox + dx, oy + dy, zl) then n = n + 1 end
                    if lake_water(ox + dx, oy + dy, zl) then deep = true end
                end end
                if not deep then n = 0 end
                if n >= 6 and (not best or n > best.n) then best = {x = c[1], y = c[2], z = zl, lx = ox, ly = oy, n = n, depth = of.flow_size} end
            end
        end
    end
    return best
end
-- the well column and escape stair: two side-by-side cistern tiles whose
-- columns run through sealed rock from the roof up to a fort floor
local function sump_shaft(x0, y0, zl)
    local bx = box()
    local best
    local bent = {}
    for cx = x0, x0 + 2 do
        for cy = y0, y0 + 2 do
            for _, d in ipairs(D4) do
                local sx, sy = cx + d[1], cy + d[2]
                if sx >= x0 and sx <= x0 + 2 and sy >= y0 and sy <= y0 + 2 then
                    for top = zl + 2, math.min(zl + MAX_DEPTH, df.global.world.map.z_count - 1) do
                        if fort_floor(cx, cy, top) and fort_floor(sx, sy, top) then
                            if (not bx or (well_floor_ok(bx, cx, cy, top) and well_floor_ok(bx, sx, sy, top)))
                                and sealed(cx, cy, sx, sy, zl + 2, top - 1)
                                and not PLAN.planned_column(cx, cy, zl + 2, top - 1) and not PLAN.planned_column(sx, sy, zl + 2, top - 1)
                                and (not best or top < best.top) then
                                best = {x = cx, y = cy, sx = sx, sy = sy, top = top}
                            end
                            break
                        end
                        if not solid(cx, cy, top) or not solid(sx, sy, top) then break end
                        -- tunnel fallback (as find_site_tunnel): the column
                        -- tops out in rock beside a fort floor up to
                        -- TUNNEL_MAX tiles off; the well and stairhead are
                        -- cut out of that rock and a tunnel joins them
                        if top >= zl + 4 and (not best or top + 3 < best.top) then
                            local tun = tunnel_to(cx, cy, top)
                            if not tun then
                                -- no straight line: one bend (cached per tile and level)
                                local key = cx .. ',' .. cy .. ',' .. top
                                if bent[key] == nil then bent[key] = tunnel_bent(cx, cy, top) or false end
                                tun = bent[key] or nil
                            end
                            if tun and ((sx - cx) ~= -tun.dx or (sy - cy) ~= -tun.dy) and sealed(cx, cy, sx, sy, zl + 2, top - 1)
                                and not PLAN.planned_column(cx, cy, zl + 2, top) and not PLAN.planned_column(sx, sy, zl + 2, top) then
                                local cand = {x = cx, y = cy, sx = sx, sy = sy, top = top, tunnel = {dx = tun.dx, dy = tun.dy, len = tun.len, tiles = tun.tiles, from = tun.from, bend = tun.bend}}
                                local cut = tunnel_tiles(cand)
                                cut[#cut + 1] = {sx, sy}
                                if dig_safe(cut, top) then
                                    cand.top_cost = top + 3 * tun.len + 3
                                    if not best or cand.top_cost < (best.top_cost or best.top) then best = cand end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end
-- an L-shaped rock tunnel (two straight legs, one bend) from a fort floor to
-- x,y,z, for a sump whose rock runs solid up past every straight line to the
-- fort (Sculpturebells 133: the only pocket by the lake sat dx 6, dy 11 off
-- the nearest fort floor). Returns {tiles (floor end .. x,y inclusive), len
-- (tiles without x,y), dx, dy (the leg into x,y, toward x,y), from, bend} or nil.
SUMP_TUNNEL_MAX = 24
function tunnel_bent(x, y, z, maxlen)
    maxlen = maxlen or SUMP_TUNNEL_MAX
    local best
    for _, d1 in ipairs(D4) do
        for k1 = 1, maxlen do
            if best and k1 >= best.len then break end
            local bx, by = x + d1[1] * k1, y + d1[2] * k1
            if not rock(bx, by, z) then break end
            for _, d2 in ipairs(D4) do
                if (d1[1] == 0) ~= (d2[1] == 0) then   -- perpendicular legs
                    for k2 = 1, maxlen - k1 + 1 do
                        if best and k1 + k2 - 1 >= best.len then break end
                        local tx, ty = bx + d2[1] * k2, by + d2[2] * k2
                        if fort_floor(tx, ty, z) then
                            local tiles, planned = {}, false
                            for k = k2 - 1, 1, -1 do tiles[#tiles + 1] = {bx + d2[1] * k, by + d2[2] * k} end
                            for k = k1, 0, -1 do tiles[#tiles + 1] = {x + d1[1] * k, y + d1[2] * k} end
                            for i = 1, #tiles - 1 do
                                if PLAN.planned_room_at(tiles[i][1], tiles[i][2], tiles[i][1], tiles[i][2], z) then planned = true break end
                            end
                            if not planned then
                                best = {tiles = tiles, len = #tiles - 1, dx = -d1[1], dy = -d1[2], from = {tx, ty}, bend = {bx, by}}
                            end
                            break
                        end
                        if not rock(tx, ty, z) then break end
                    end
                end
            end
        end
    end
    return best
end
local function nearest_beast(x, y, z)
    local bd, bn
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and dfhack.units.isGreatDanger(u) and not dfhack.units.isCitizen(u) then
            local d = math.max(math.abs(u.pos.x - x), math.abs(u.pos.y - y)) + 3 * math.abs(u.pos.z - z)
            if not bd or d < bd then bd, bn = d, dfhack.units.getReadableName(u) end
        end
    end
    return bd, bn
end
-- lx, ly, lz: a lake water tile (default: the water under our shaft)
function find_sump(lx, ly, lz)
    if not lx then
        local p = load().done
        if not p or not p.wz then return nil, 'no lake point: our shaft has no water level (give X Y Z)' end
        lx, ly, lz = p.x, p.y, p.wz
    end
    if not lake_wet(lx, ly, lz) then
        return nil, ('%d,%d,%d is not cavern lake water: wells there need no sump'):format(lx, ly, lz)
    end
    local mx, my = dfhack.maps.getTileSize()
    local t0, sites, best = os.clock(), 0, nil
    for x0 = math.max(2, lx - SUMP_R), math.min(mx - 5, lx + SUMP_R) do
        for y0 = math.max(2, ly - SUMP_R), math.min(my - 5, ly + SUMP_R) do
            if sump_box_ok(x0, y0, lz) and not PLAN.planned_room_at(x0 - 1, y0 - 1, x0 + 3, y0 + 3, lz)
                and not PLAN.planned_room_at(x0 - 1, y0 - 1, x0 + 3, y0 + 3, lz - 1) then
                local inlet = sump_inlet(x0, y0, lz)
                if inlet then
                    sites = sites + 1
                    local sh = sump_shaft(x0, y0, lz)
                    -- cost: shaft height (or a big penalty without one), then distance
                    local cost = (sh and ((sh.top_cost or sh.top) - lz) or 1000) + math.abs(x0 + 1 - lx) + math.abs(y0 + 1 - ly)
                    if not best or cost < best.cost then
                        best = {x0 = x0, y0 = y0, z = lz, inlet = inlet, shaft = sh, cost = cost}
                    end
                end
            end
        end
        if os.clock() - t0 > 3 then break end   -- bounded: never stall the game
    end
    if not best then return nil, ('no 3x3 rock pocket with a lake inlet (lake water outside it, 4/7+ within 2) within %d tiles of %d,%d,%d'):format(SUMP_R, lx, ly, lz) end
    best.sites = sites
    best.secs = os.clock() - t0
    best.beast_d, best.beast = nearest_beast(best.inlet.x, best.inlet.y, best.inlet.z)
    return best
end
-- Sump builder, stage 1 (FIX_PLAN 83 A2): dig everything that stays in
-- sealed rock - the tunnel and the well's floor on the well level, the
-- escape stair down into the cistern, the 3x3 two-level cistern, then the
-- well column bottom-up. NEVER the inlet: the lake wall stays whole until
-- stage A3 carves the fortification. Phases: tunnel, stair, cistern,
-- shaft, dug. `dfai-wellshaft sump build` plans it (find_sump) and the loop
-- digs it; `sump stop` drops it (marks already made stay).
local function sump_tiles_top(b)
    local t = {}
    if b.shaft.tunnel then
        for _, v in ipairs(tunnel_tiles(b.shaft)) do t[#t + 1] = {v[1], v[2]} end
    end
    return t
end
local function dig_jobs_at()
    local jobs = {}
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and df.job_type.attrs[j.job_type].type == df.job_type_class.Digging then
            jobs[j.pos.x .. ',' .. j.pos.y .. ',' .. j.pos.z] = j
        end
        l = l.next
    end
    return jobs
end
local function mark(jobs, x, y, z, how)
    local j = jobs[x .. ',' .. y .. ',' .. z]
    if j then j.flags.do_now = true return end
    local f = dfhack.maps.getTileFlags(x, y, z)
    if f and f.dig ~= how then
        f.dig = how
        f.hidden = false   -- a hidden mark reached only by a stair never gets a job
        dfhack.maps.getTileBlock(x, y, z).flags.designated = true
    end
end
-- the tiles the sump's dig opens, for df-ai's keep-open list
local function sump_keep_open(b)
    local okp, ai = pcall(require, 'plugins.df-ai')
    if not okp or not ai.set_keep_open then return end
    if not b then pcall(ai.set_keep_open, KEY .. '-sump', '') return end
    local sh, t = b.shaft, {}
    for z = b.z - 1, sh.top do
        t[#t + 1] = ('%d,%d,%d'):format(sh.sx, sh.sy, z)
        if z > b.z then t[#t + 1] = ('%d,%d,%d'):format(sh.x, sh.y, z) end
    end
    for z = b.z - 1, b.z do
        for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do t[#t + 1] = ('%d,%d,%d'):format(x, y, z) end end
    end
    for _, c in ipairs(sump_tiles_top(b)) do t[#t + 1] = ('%d,%d,%d'):format(c[1], c[2], sh.top) end
    local tu = b.topup
    if sump_deep(b) then
        for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do t[#t + 1] = ('%d,%d,%d'):format(x, y, b.z - 2) end end
    end
    if b.pit and b.pit.z then t[#t + 1] = ('%d,%d,%d'):format(sh.x, sh.y, b.pit.z) end
    if tu and tu.path then
        for _, c in ipairs(tu.path) do t[#t + 1] = ('%d,%d,%d'):format(c[1], c[2], b.z) end
    end
    pcall(ai.set_keep_open, KEY .. '-sump', table.concat(t, ';'))
end
-- the constructed-floor path from the escape stair to the tile just inside
-- the inlet, in ORTHOGONAL steps inside the 3x3, never the well column. A
-- floor ordered only diagonally off the stair was never claimed in ~5 game
-- months (run 392, likely cause: ConstructBuilding posted, materials reachable, 180
-- builders, nobody took it), so every floor touches the last standing tile
-- (the stair or the previous floor) on a side
local function sgn(v) return v > 0 and 1 or (v < 0 and -1 or 0) end
function sump_access_path(b)
    local sh, inl = b.shaft, b.inlet
    local tx, ty = 2 * inl.x - inl.lx, 2 * inl.y - inl.ly
    if tx < b.x0 or tx > b.x0 + 2 or ty < b.y0 or ty > b.y0 + 2 then return nil, 'the inlet is not beside the cistern' end
    if tx == sh.x and ty == sh.y then return nil, 'the tile inside the inlet is the well column' end
    local path, cx, cy = {}, sh.sx, sh.sy
    for _ = 1, 6 do
        if cx == tx and cy == ty then break end
        local nx, ny
        -- x first unless that lands on the well column, then y
        if cx ~= tx and not (cx + sgn(tx - cx) == sh.x and cy == sh.y) then nx, ny = cx + sgn(tx - cx), cy
        elseif cy ~= ty and not (cx == sh.x and cy + sgn(ty - cy) == sh.y) then nx, ny = cx, cy + sgn(ty - cy)
        else return nil, 'no floor path round the well column' end
        cx, cy = nx, ny
        path[#path + 1] = {cx, cy}
    end
    if cx ~= tx or cy ~= ty then return nil, 'no floor path to the inlet' end
    return path
end
-- floor orders inside the cistern's upper level that are no longer on the
-- path (an older plan): removed while nobody works them and nothing is
-- brought, so a stale unreachable order doesn't sit there for good
function sump_drop_stale_floors(b, path)
    local on = {}
    for _, c in ipairs(path) do on[c[1] .. ',' .. c[2]] = true end
    for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do
        if not on[x .. ',' .. y] then
            local bl = dfhack.buildings.findAtTile(xyz2pos(x, y, b.z))
            if bl and bl:getType() == df.building_type.Construction and bl:getBuildStage() == 0 then
                local busy = false
                for _, j in ipairs(bl.jobs) do
                    if dfhack.job.getWorker(j) or #j.items > 0 then busy = true end
                end
                if not busy then dfhack.buildings.deconstruct(bl) end
            end
        end
    end end
end
function sump_step(s)
    local b = s.sump
    if not b or b.phase == 'done' then return end
    local sh, DD = b.shaft, df.tile_dig_designation
    local jobs = dig_jobs_at()
    sump_keep_open(b)
    if not b.labor then dfhack.run_command_silent('dfai-toollabor', 'want', 'MINE', '8') b.labor = true end
    if b.phase == 'tunnel' then
        local left, n = 0, 0
        for _, c in ipairs(sump_tiles_top(b)) do
            n = n + 1
            local a = attrs(c[1], c[2], sh.top)
            if a and a.shape == Sh.WALL then
                left = left + 1
                mark(jobs, c[1], c[2], sh.top, DD.Default)
            end
        end
        if left > 0 then
            b.last = ('digging the tunnel to the sump well at %d,%d level %d: %d of %d tiles to go'):format(sh.x, sh.y, sh.top, left, n)
            return
        end
        b.phase = 'stair'
    end
    if b.phase == 'stair' then
        local left = 0
        for z = sh.top, b.z - 1, -1 do
            local want = (z == sh.top and Sh.STAIR_DOWN) or (z == b.z - 1 and Sh.STAIR_UP) or Sh.STAIR_UPDOWN
            local a = attrs(sh.sx, sh.sy, z)
            if a and a.shape ~= want then
                left = left + 1
                if a.shape == Sh.WALL or (z == sh.top and a.shape == Sh.FLOOR) then
                    mark(jobs, sh.sx, sh.sy, z, (z == sh.top and DD.DownStair) or (z == b.z - 1 and DD.UpStair) or DD.UpDownStair)
                else
                    b.last = ('the sump stair at %d,%d level %d is %s, not rock: stopped (needs a look)'):format(sh.sx, sh.sy, z, tostring(df.tiletype_shape[a.shape]))
                    return
                end
            end
        end
        if left > 0 then
            b.last = ('digging the stair down to the sump at %d,%d: %d of %d levels to go'):format(sh.sx, sh.sy, left, sh.top - b.z + 2)
            return
        end
        b.phase = 'cistern'
    end
    if b.phase == 'cistern' then
        -- both levels dug out first, then the upper level's floor channelled
        -- away (into the dug level below: no ramps, nobody falls more than 1)
        local walls = 0
        for z = b.z - 1, b.z do
            for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do
                if not (x == sh.sx and y == sh.sy) then
                    local a = attrs(x, y, z)
                    if a and a.shape == Sh.WALL then walls = walls + 1 mark(jobs, x, y, z, DD.Default) end
                end
            end end
        end
        if walls > 0 then
            b.last = ('digging out the sump cistern %d-%d,%d-%d levels %d-%d: %d of 16 tiles to go'):format(b.x0, b.x0 + 2, b.y0, b.y0 + 2, b.z - 1, b.z, walls)
            return
        end
        local floors = 0
        for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do
            if not (x == sh.sx and y == sh.sy) and not open_air(x, y, b.z) then
                floors = floors + 1
                mark(jobs, x, y, b.z, DD.Channel)
            end
        end end
        if floors > 0 then
            b.last = ('opening the sump cistern into two levels: %d of 8 floors to channel'):format(floors)
            return
        end
        b.phase = 'shaft'
    end
    if b.phase == 'shaft' then
        -- bottom-up, one level at a time (see designate(): a level cut from
        -- above under a miner dropped him 32 levels). It stops UNDER the well
        -- level: the well tile's own floor stays until the well is ordered
        -- over it (A4), so no open hole sits in a fort floor meanwhile
        for z = b.z + 1, sh.top - 1 do
            if not open_air(sh.x, sh.y, z) then
                mark(jobs, sh.x, sh.y, z, DD.Channel)
                b.last = ('channelling the sump well column at %d,%d: level %d (%d of %d to go)'):format(sh.x, sh.y, z, sh.top - z, sh.top - b.z - 1)
                return
            end
        end
        b.phase = 'dug'
        b.last = ('sump dug (cistern %d-%d,%d-%d levels %d-%d, well column %d,%d up to level %d); the lake wall stays whole until the inlet is carved (A3)'):format(
            b.x0, b.x0 + 2, b.y0, b.y0 + 2, b.z - 1, b.z, sh.x, sh.y, sh.top)
        return
    end
    -- stage 2 (A3/A4): floors to the inlet, smooth + carve the fortification
    -- inlet, let the tank fill, open the well hole, build the well
    if b.phase == 'dug' then b.phase = 'access' end
    local inl = b.inlet
    if b.phase == 'access' then
        -- the upper cistern level was channelled away, so nobody can stand
        -- beside the inlet to carve it: constructed floors from the escape
        -- stair to the tile just inside the inlet, one at a time (a builder
        -- needs the previous floor to stand on), never on the well column
        local path, why = sump_access_path(b)
        if not path then b.last = 'sump inlet: ' .. why .. ' (needs a look)' return end
        pcall(sump_drop_stale_floors, b, path)
        for i, c in ipairs(path) do
            local a = attrs(c[1], c[2], b.z)
            if a and a.shape ~= Sh.FLOOR then
                if a.shape ~= Sh.EMPTY then
                    b.last = ('sump floor %d,%d level %d is %s, not open: stopped (needs a look)'):format(c[1], c[2], b.z, tostring(df.tiletype_shape[a.shape]))
                    return
                end
                local pos = xyz2pos(c[1], c[2], b.z)
                local bl = dfhack.buildings.findAtTile(pos)
                if bl then
                    for _, j in ipairs(bl.jobs) do j.flags.do_now = true j.flags.suspend = false end
                else
                    -- constructBuilding returns nil (no error) when the site is refused
                    local ok, fl = pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.Floor, pos = pos})
                    if not ok or not fl then
                        b.last = ('could not order a floor at %d,%d level %d inside the sump (%s)'):format(c[1], c[2], b.z, tostring(ok and 'site refused' or fl))
                        return
                    end
                end
                b.last = ('building floor %d of %d inside the sump so the inlet can be carved (%d,%d level %d)'):format(i, #path, c[1], c[2], b.z)
                return
            end
        end
        b.phase = 'smooth'
    end
    if b.phase == 'smooth' or b.phase == 'carve' then
        local a = attrs(inl.x, inl.y, inl.z)
        local f = dfhack.maps.getTileFlags(inl.x, inl.y, inl.z)
        if a and a.shape == Sh.FORTIFICATION then
            b.phase = 'filling'
        elseif not a or a.shape ~= Sh.WALL then
            b.last = ('the sump inlet %d,%d level %d is %s, not wall: stopped (needs a look)'):format(inl.x, inl.y, inl.z, a and tostring(df.tiletype_shape[a.shape]) or '?')
            return
        else
            local smooth = a.special == df.tiletype_special.SMOOTH
            if smooth then
                -- carving opens the lake wall: never with a great beast
                -- within 30, never onto 7/7 (submerged fortifications let
                -- swimmers through, DF bug 3327); the mark comes off again
                local bd, bn = nearest_beast(inl.x, inl.y, inl.z)
                local of = dfhack.maps.getTileFlags(inl.lx, inl.ly, inl.z)
                if bd and bd <= 30 then
                    f.smooth = 0
                    b.last = ('waiting to carve the sump inlet: %s is %d tiles off (needs 30+)'):format(dfhack.df2utf(bn or '?'), bd)
                    return
                end
                if of and of.flow_size >= 7 then
                    f.smooth = 0
                    b.last = 'waiting to carve the sump inlet: the lake beside it stands 7/7 (a submerged fortification lets swimmers through)'
                    return
                end
                b.phase = 'carve'
            end
            if f.smooth == 0 then
                f.smooth = 1
                f.hidden = false
                dfhack.maps.getTileBlock(inl.x, inl.y, inl.z).flags.designated = true
            end
            local l = df.global.world.jobs.list.next
            while l do
                local j = l.item
                if j and j.pos.x == inl.x and j.pos.y == inl.y and j.pos.z == inl.z then j.flags.do_now = true end
                l = l.next
            end
            b.last = (smooth and 'carving the fortification inlet at %d,%d level %d (water passes, creatures do not)'
                or 'smoothing the lake wall at %d,%d level %d so the inlet can be carved'):format(inl.x, inl.y, inl.z)
            return
        end
    end
    if b.phase == 'filling' then
        -- wells count 7/7 anywhere below; the lower level fills first
        local f = dfhack.maps.getTileFlags(sh.x, sh.y, b.z - 1)
        local d = (f and not f.liquid_type) and f.flow_size or 0
        if d < 7 then b.last = ('the sump is filling through its inlet: %d/7 under the well column'):format(d) return end
        b.phase = 'hole'
    end
    if b.phase == 'hole' then
        -- the well tile's floor comes off only now, with the well ordered
        -- right after (a well stands over open space)
        if not open_air(sh.x, sh.y, sh.top) then
            mark(jobs, sh.x, sh.y, sh.top, DD.Channel)
            b.last = ('opening the well hole at %d,%d level %d over the filled sump'):format(sh.x, sh.y, sh.top)
            return
        end
        b.phase = 'well'
    end
    if b.phase == 'well' then
        local pos = xyz2pos(sh.x, sh.y, sh.top)
        local wb = dfhack.buildings.findAtTile(pos)
        if wb and wb:getType() == df.building_type.Well then
            if wb:getBuildStage() >= wb:getMaxBuildStage() then
                b.phase = 'done'
                b.well = wb.id
                b.last = ('sump well built at %d,%d level %d over the sealed tank'):format(sh.x, sh.y, sh.top)
                dfhack.gui.showAnnouncement('A well now draws water from the sealed tank by the lake.', COLOR_LIGHTCYAN, true)
                pcall(function() reqscript('dfai-projects').done('sump') end)
                return
            end
            for _, j in ipairs(wb.jobs) do j.flags.do_now = true j.flags.suspend = false end
            b.last = rope_ready() and 'the sump well is being built' or 'the sump well waits for a rope or chain'
            return
        end
        local ok, w = pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Well, pos = pos, filters = WELL_FILTERS})
        if not ok or not w then b.last = 'could not order the sump well (' .. tostring(ok and 'site refused' or w) .. ')' return end
        b.last = 'sump well ordered over the filled tank'
    end
end
-- The sealed tank is this script's alone: its cistern, rock ring and inlet
-- (box x0-1..x0+3, y0-1..y0+3, levels z-1..z+1). Other water finders
-- (dfai-hospital-water's natural-water scan, dfai-fort-health's "well over
-- the water") saw the tank fill and put a Water Source zone and a second
-- well INSIDE it (run 393: zone on the 7/7 bottom level, irrigation then
-- read it as deep water and posted Fill pond jobs nobody could do; the well
-- would send dwarves down the escape stair beside the open 7/7 holes).
-- They ask sump_box()/in_sump() and skip it; sump_guard removes any zone or
-- foreign well that is already there.
function sump_box()
    local s = load()
    local b = s and s.sump
    if not b or not b.x0 or not b.y0 or not b.z then return nil end
    return {x1 = b.x0 - 1, y1 = b.y0 - 1, x2 = b.x0 + 3, y2 = b.y0 + 3, z1 = sump_low(b), z2 = b.z + 1}
end
function in_sump(x, y, z, box)
    box = box or sump_box()
    return box ~= nil and x >= box.x1 and x <= box.x2 and y >= box.y1 and y <= box.y2 and z >= box.z1 and z <= box.z2
end
function sump_guard(b)
    if not b.x0 then return end
    local own = b.well
    local zones, wells = 0, 0
    -- a deepened tank reaches one level lower (run 401: df-ai's own natural
    -- water finder zoned the flooded stair foot at b.z - 2)
    for z = sump_low(b), b.z + 1 do
        for x = b.x0 - 1, b.x0 + 3 do
            for y = b.y0 - 1, b.y0 + 3 do
                local pos = xyz2pos(x, y, z)
                for _, zn in ipairs(dfhack.buildings.findCivzonesAt(pos) or {}) do
                    if zn.type == df.civzone_type.WaterSource then
                        dfhack.buildings.deconstruct(zn)
                        zones = zones + 1
                    end
                end
                local wb = dfhack.buildings.findAtTile(pos)
                if wb and wb:getType() == df.building_type.Well and wb.id ~= own then
                    dfhack.buildings.deconstruct(wb)
                    wells = wells + 1
                end
            end
        end
    end
    if zones + wells > 0 then
        b.guard = ('kept the tank sealed: removed %d water zone(s) and %d well(s) other helpers put inside it (%d-%02d-%d)'):format(
            zones, wells, df.global.cur_year, df.global.cur_year_tick // 33600 + 1, df.global.cur_year_tick)
    end
    -- once the well serves: nothing may stand on the tiles round the well
    -- (Sculpturebells 136: dfai-floodguard barred 58,4, the well's only
    -- standing tile, as the "entry" of the escape stair over the tank, and
    -- the fort's only wet well sat cut off while a doctor died of thirst),
    -- and the escape stair, only needed while the tank was dug, is floored
    -- at the well level so nobody walks down into the water
    local sh = b.shaft
    if b.phase ~= 'done' or not sh or not sh.top then return end
    local freed = 0
    for dx = -1, 1 do for dy = -1, 1 do
        if dx ~= 0 or dy ~= 0 then
            local pos = xyz2pos(sh.x + dx, sh.y + dy, sh.top)
            local fb = dfhack.buildings.findAtTile(pos)
            if fb and fb.id ~= own then
                local t = fb:getType()
                if t == df.building_type.BarsVertical or t == df.building_type.BarsFloor
                    or t == df.building_type.Well or t == df.building_type.Hatch then
                    local queued = false
                    for _, j in ipairs(fb.jobs) do
                        if j.job_type == df.job_type.DestroyBuilding then j.flags.do_now = true queued = true end
                    end
                    if not queued then
                        dfhack.buildings.deconstruct(fb)
                        print(('[wellshaft] %s %d at %d,%d,%d comes down: it blocks the sump well'):format(df.building_type[t], fb.id, pos.x, pos.y, pos.z))
                    end
                    freed = freed + 1
                end
            end
        end
    end end
    if freed > 0 then
        b.guard = ('kept the sump well open: %d building(s) on its standing tiles coming down (%d-%02d-%d)'):format(
            freed, df.global.cur_year, df.global.cur_year_tick // 33600 + 1, df.global.cur_year_tick)
    end
    -- nor on the tank's own walkway (stair foot, access floors, the top-up
    -- tunnel's standing tile): Sculpturebells 138 (run 401) found bars 9608
    -- an older dfai-floodguard had put on 58,5 (the stair's "side opening"),
    -- so the top-up tunnel's dig job sat unworked with the wounded dying of
    -- thirst. Bars, hatches and doors from other helpers come down.
    local walk = 0
    for z = b.z - 1, b.z do
        for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do
            local pos = xyz2pos(x, y, z)
            local fb = dfhack.buildings.findAtTile(pos)
            if fb and fb.id ~= own then
                local t = fb:getType()
                if t == df.building_type.BarsVertical or t == df.building_type.BarsFloor
                    or t == df.building_type.Hatch or t == df.building_type.Door then
                    local queued = false
                    for _, j in ipairs(fb.jobs) do
                        if j.job_type == df.job_type.DestroyBuilding then j.flags.do_now = true queued = true end
                    end
                    if not queued then
                        dfhack.buildings.deconstruct(fb)
                        print(('[wellshaft] %s %d at %d,%d,%d comes down: it blocks the sealed tank\'s walkway'):format(df.building_type[t], fb.id, x, y, z))
                    end
                    walk = walk + 1
                end
            end
        end end
    end
    if walk > 0 then
        b.guard = ('kept the tank walkway open: %d building(s) inside the tank coming down (%d-%02d-%d)'):format(
            walk, df.global.cur_year, df.global.cur_year_tick // 33600 + 1, df.global.cur_year_tick)
    end
    -- (the escape stair stays open: its top is reachable only diagonally, and
    -- a floor order with only a diagonal standing tile is never claimed, run
    -- 392; sealing it waits for FIX_PLAN 109)
end
-- the sump's own column (tank, escape stair, well shaft) from the tank floor
-- up to the well level: other helpers leave it alone (dfai-floodguard)
function sump_column(x, y, z)
    local s = load()
    local b = s and s.sump
    if not b or not b.x0 or not b.shaft or not b.shaft.top then return false end
    return x >= b.x0 - 1 and x <= b.x0 + 3 and y >= b.y0 - 1 and y <= b.y0 + 3 and z >= sump_low(b) and z <= b.shaft.top
end
function sump_start(lx, ly, lz)
    local b, why = find_sump(lx, ly, lz)
    if not b then return nil, why end
    if not b.shaft then return nil, 'no sealed column or tunnel from the cistern to a fort floor' end
    -- re-check the well-level cut right before marking it (find_sump did,
    -- but the map may have changed since a cached dry run)
    local cut = sump_tiles_top(b)
    cut[#cut + 1] = {b.shaft.sx, b.shaft.sy}
    if #cut > 1 and not dig_safe(cut, b.shaft.top) then return nil, 'the well-level cut is no longer dig-safe' end
    b.phase = b.shaft.tunnel and 'tunnel' or 'stair'
    b.started = df.global.cur_year * 403200 + df.global.cur_year_tick
    -- never store DF-encoded (CP437) text in site data: the JSON decoder
    -- rejects it and every later load() of this script's data fails
    b.beast = nil
    b.secs = nil
    local s = load()
    s.sump = b
    save(s)
    pcall(function() reqscript('dfai-projects').add('sump', 'A Sealed Water Tank by the Lake', b.x0, b.y0, b.z - 1, b.x0 + 2, b.y0 + 2, b.shaft.top, true) end)
    return b
end
-- Sealed water pockets that could top the tank up (DRY RUN only: digging
-- one in is the owner's call). A still cavern lake's top level does not
-- last: Sculpturebells 137-138 (runs 397-399) the inlet faced 1/7 water,
-- the tank fell to 2/7, its well went dry and 7 wounded died of thirst in
-- three game months. Rock often holds small pockets of water that are no
-- part of the cavern: no cavern tile, not the water the inlet faces. Joined
-- to the tank's upper level by a short tunnel through solid rock, such a
-- pocket fills the tank's lower level once, with no route from the
-- beasts' lake (once it has spread out it stands well under 7/7, so even
-- a swimmer could not pass). Returns candidates sorted by tunnel length.
local POCKET_R, POCKET_TUNNEL = 16, 8
local D4 = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
local function pocket_body(x, y, z, lim)
    local seen, q, body = {}, {{x, y, z}}, {tiles = 0, sum = 0, cavern = 0, set = {}, dry = {}}
    while #q > 0 and body.tiles < 2000 do
        local p = table.remove(q)
        local k = p[1] .. ',' .. p[2] .. ',' .. p[3]
        if not seen[k] and p[1] >= lim.x1 and p[1] <= lim.x2 and p[2] >= lim.y1 and p[2] <= lim.y2 and p[3] >= lim.z1 and p[3] <= lim.z2 then
            seen[k] = true
            local f = dfhack.maps.getTileFlags(p[1], p[2], p[3])
            if f and f.flow_size > 0 and not f.liquid_type then
                body.tiles, body.sum = body.tiles + 1, body.sum + f.flow_size
                if f.feature_local or f.feature_global then body.cavern = body.cavern + 1 end
                body.set[k] = true
                for _, d in ipairs({{1, 0, 0}, {-1, 0, 0}, {0, 1, 0}, {0, -1, 0}, {0, 0, 1}, {0, 0, -1}}) do
                    q[#q + 1] = {p[1] + d[1], p[2] + d[2], p[3] + d[3]}
                end
            elseif f then
                -- a dry open neighbour: who can walk up to this water?
                local g = dfhack.maps.getWalkableGroup(xyz2pos(p[1], p[2], p[3]))
                if g ~= 0 then body.dry[g] = true end
            end
        end
    end
    return body
end
function sump_pockets(cavern)
    local s = load()
    local b = s.sump
    if not b or not b.x0 or not b.z then return nil, 'no sealed tank planned' end
    local zl = b.z
    local lim = {x1 = b.x0 - POCKET_R, x2 = b.x0 + 2 + POCKET_R, y1 = b.y0 - POCKET_R, y2 = b.y0 + 2 + POCKET_R, z1 = zl - 3, z2 = zl + 2}
    local sbox = sump_box()
    -- the water the inlet faces is the lake, not a pocket
    local lake = {}
    if b.inlet and b.inlet.lx then
        local lb = pocket_body(b.inlet.lx, b.inlet.ly, b.inlet.z, lim)
        lake = lb.set
    end
    local below = 0
    for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do
        local f = dfhack.maps.getTileFlags(x, y, zl - 1)
        below = below + (f and f.flow_size or 0)
    end end
    -- beasts' walk groups (a pocket they can walk up to is not sealed)
    local beast_g = {}
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and not dfhack.units.isCitizen(u) and (dfhack.units.isGreatDanger(u) or dfhack.units.isInvader(u)) then
            local g = dfhack.maps.getWalkableGroup(u.pos)
            if g ~= 0 then beast_g[g] = true end
        end
    end
    local done, out = {}, {}
    for z = zl - 1, zl do
        for x = lim.x1, lim.x2 do for y = lim.y1, lim.y2 do
            local k = x .. ',' .. y .. ',' .. z
            local f = dfhack.maps.getTileFlags(x, y, z)
            if f and f.flow_size > 0 and not f.liquid_type and not done[k] and not lake[k] and not in_sump(x, y, z, sbox) then
                local body = pocket_body(x, y, z, lim)
                for kk in pairs(body.set) do done[kk] = true end
                local reach = false
                for g in pairs(body.dry) do if beast_g[g] then reach = true end end
                if (cavern or body.cavern == 0) and body.tiles >= 4 and not reach then
                    -- shortest tunnel on the tank's upper level through solid rock
                    local prev, q, hit = {}, {}, nil
                    for tx = b.x0, b.x0 + 2 do for ty = b.y0, b.y0 + 2 do
                        local kk = tx .. ',' .. ty
                        prev[kk] = false
                        q[#q + 1] = {tx, ty, 0}
                    end end
                    local qi = 1
                    while qi <= #q and not hit do
                        local p = q[qi]
                        qi = qi + 1
                        if p[3] < POCKET_TUNNEL then
                            for _, d in ipairs(D4) do
                                local nx, ny = p[1] + d[1], p[2] + d[2]
                                local nk = nx .. ',' .. ny
                                if prev[nk] == nil then
                                    if p[3] > 0 and body.set[nx .. ',' .. ny .. ',' .. zl] then
                                        hit = p
                                        break
                                    end
                                    local inlet = b.inlet and nx == b.inlet.x and ny == b.inlet.y
                                    local ok3 = cavern and (rock(nx, ny, zl) and rock(nx, ny, zl + 1) and rock(nx, ny, zl - 1))
                                        or (solid(nx, ny, zl) and solid(nx, ny, zl + 1) and solid(nx, ny, zl - 1))
                                    if not inlet and ok3 then
                                        prev[nk] = p[1] .. ',' .. p[2]
                                        q[#q + 1] = {nx, ny, p[3] + 1}
                                    end
                                end
                            end
                        end
                    end
                    if hit then
                        local path, kk = {}, hit[1] .. ',' .. hit[2]
                        while prev[kk] do
                            local px, py = kk:match('(-?%d+),(-?%d+)')
                            table.insert(path, 1, {tonumber(px), tonumber(py)})
                            kk = prev[kk]
                        end
                        -- every tunnel side tile must be rock, the tank, the tunnel or the pocket
                        local onpath = {}
                        for _, t in ipairs(path) do onpath[t[1] .. ',' .. t[2]] = true end
                        -- safe: every side of every tunnel tile sealed; carved_safe: the
                        -- same without the LAST tile, which a top-up leaves standing as a
                        -- carved fortification (its sides may be cave trees or open water)
                        local safe, carved_safe = true, true
                        for i, t in ipairs(path) do
                            for _, d in ipairs(D4) do
                                local sx, sy = t[1] + d[1], t[2] + d[2]
                                if not (onpath[sx .. ',' .. sy] or in_sump(sx, sy, zl, sbox) or body.set[sx .. ',' .. sy .. ',' .. zl] or (cavern and rock or solid)(sx, sy, zl)) then
                                    safe = false
                                    if i < #path then carved_safe = false end
                                end
                            end
                        end
                        out[#out + 1] = {x = x, y = y, z = z, tiles = body.tiles, sum = body.sum, path = path, safe = safe, carved_safe = carved_safe, cavern = body.cavern > 0,
                            after = math.min(63, below + body.sum)}
                    end
                end
            end
        end end
    end
    table.sort(out, function(a, c) return #a.path < #c.path or (#a.path == #c.path and a.sum > c.sum) end)
    return out, below
end

-- Top-up of a dry sealed tank (owner Q36, "dig deeper for more water"): a
-- still lake's top level does not last (Sculpturebells 137-138: the tank
-- fell to 2/7, its well went dry and the wounded died of thirst). When the
-- tank's lower level averages under 3/7 (a well needs 3/7), the loop picks
-- the nearest water pocket joinable by a short rock tunnel on the tank's
-- upper level: sealed pockets always, CAVERN pockets only once the owner
-- allowed them (`dfai-wellshaft sump topup cavern`, site data
-- topup_cavern). If the pocket holds more than the tank can take, the tank
-- is first dug one level deeper (stair extended, the new level dug, the old
-- floor channelled into it), so the water is kept rather than spilling out
-- through the inlet into the lake. Then the tunnel is dug up to its last
-- tile, which is smoothed and carved into a FORTIFICATION: water passes,
-- creatures don't, so no walkable gap opens into a cavern. Carving waits
-- while a great beast is within 30. Once only.
TOPUP_DRY = 3 * 9
-- the tank was dug one level deeper (a top-up's deepening; kept in b.deep
-- once that top-up is dropped, so the box still covers the flooded stair foot)
function sump_deep(b) return (b.topup and b.topup.deep) or b.deep or false end
-- the tank's lowest wet level: the deepened level, or the well pit's floor
function sump_low(b)
    local z = b.z - (sump_deep(b) and 2 or 1)
    if b.pit and b.pit.z and b.pit.z < z then z = b.pit.z end
    return z
end
function sump_lower_sum(b)
    local n = 0
    for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do
        local f = dfhack.maps.getTileFlags(x, y, b.z - 1)
        n = n + ((f and not f.liquid_type) and f.flow_size or 0)
    end end
    if sump_deep(b) then
        for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do
            local f = dfhack.maps.getTileFlags(x, y, b.z - 2)
            n = n + ((f and not f.liquid_type) and f.flow_size or 0)
        end end
    end
    if b.pit and b.pit.z and b.shaft and (b.pit.z < b.z - 2 or not sump_deep(b)) then
        local f = dfhack.maps.getTileFlags(b.shaft.x, b.shaft.y, b.pit.z)
        n = n + ((f and not f.liquid_type) and f.flow_size or 0)
    end
    return n
end
-- may the tank go one level deeper? the new level, its ring and its floor
-- solid rock (no cavern, no aquifer), the stair tile above an up stair
local function deepen_ok(b)
    local zd = b.z - 2
    for x = b.x0 - 1, b.x0 + 3 do for y = b.y0 - 1, b.y0 + 3 do
        if not solid(x, y, zd) then return false, ('%d,%d level %d is not solid rock'):format(x, y, zd) end
        if x >= b.x0 and x <= b.x0 + 2 and y >= b.y0 and y <= b.y0 + 2 and not solid(x, y, zd - 1) then
            return false, ('%d,%d level %d (the new floor) is not solid rock'):format(x, y, zd - 1)
        end
    end end
    return true
end
function topup_plan(b, s)
    local list, below = sump_pockets(s.topup_cavern)
    if not list then return nil, below end
    local pick
    for _, p in ipairs(list) do
        if p.carved_safe and #p.path >= 1 then
            -- the first tunnel tile must have a standing tile in the tank beside it
            local c = p.path[1]
            local stand = false
            for _, d in ipairs(D4) do
                local tx, ty = c[1] + d[1], c[2] + d[2]
                if tx >= b.x0 and tx <= b.x0 + 2 and ty >= b.y0 and ty <= b.y0 + 2 then
                    local a = attrs(tx, ty, b.z)
                    if a and a.shape ~= Sh.EMPTY and a.shape ~= Sh.WALL then stand = true end
                end
            end
            if stand then pick = p break end
        end
    end
    if not pick then return nil, ('no %spocket within reach with a sealed rock tunnel from a standing tile in the tank (%d looked at)'):format(s.topup_cavern and '' or 'sealed (non-cavern) ', #list) end
    local deep = false
    -- the stair dug down first drains what is left in the tank into its one
    -- tile: 4/7 or more there and nobody can walk down to dig the new level
    -- (Sculpturebells 138, run 401: 8 units fell into the stair, 7/7, and
    -- the deepening sat at 8 of 8 tiles for 4 game months while the wounded
    -- died of thirst). Deepen only a tank that is all but empty.
    if below + pick.sum > 63 and sump_lower_sum(b) < 4 then
        local ok, why = deepen_ok(b)
        if ok then deep = true end
    end
    return {phase = deep and 'stair' or 'tunnel', want_deep = deep, path = pick.path, px = pick.x, py = pick.y, pz = pick.z,
        sum = pick.sum, cavern = pick.cavern, deep = deep}
end
function topup_step(s)
    local b = s.sump
    if not b or b.phase ~= 'done' or not b.shaft then return end
    local tu = b.topup
    if not tu then
        if sump_lower_sum(b) >= TOPUP_DRY then return end
        local t, why = topup_plan(b, s)
        if not t then
            b.topup = {phase = 'none', last = 'the tank is dry and nothing can top it up: ' .. tostring(why), at = df.global.cur_year * 403200 + df.global.cur_year_tick}
            return
        end
        b.topup = t
        tu = t
        tu.last = ('planned: %s pocket at %d,%d,%d (%d/7 units), tunnel %d tile(s)%s'):format(tu.cavern and 'cavern' or 'sealed',
            tu.px, tu.py, tu.pz, tu.sum, #tu.path, tu.deep and ', tank dug one level deeper first' or '')
        print('[wellshaft] sump top-up ' .. tu.last)
        pcall(function() reqscript('dfai-projects').add('sump-topup', 'Topping Up the Water Tank', b.x0, b.y0, b.z - 2, b.x0 + 3, b.y0 + 3, b.z, true) end)
    end
    if tu.phase == 'none' then
        -- look again a game month later, or at once when allowed more
        local now = df.global.cur_year * 403200 + df.global.cur_year_tick
        if now - (tu.at or 0) > 33600 then b.deep = sump_deep(b) b.topup = nil end
        return
    end
    if tu.phase == 'done' then
        -- the pocket it joined is spent and the tank is dry again: look for
        -- the next one (run 404: 'once only' left a drained pocket's top-up
        -- marked done for good, so nothing ever looked again)
        local pf = tu.px and dfhack.maps.getTileFlags(tu.px, tu.py, tu.pz)
        if pf and pf.flow_size == 0 and sump_lower_sum(b) < TOPUP_DRY then
            b.deep = sump_deep(b)
            b.topup_used = b.topup_used or {}
            table.insert(b.topup_used, ('%d,%d,%d'):format(tu.px, tu.py, tu.pz))
            b.topup = nil
        end
        return
    end
    local sh, DD = b.shaft, df.tile_dig_designation
    local jobs = dig_jobs_at()
    sump_keep_open(b)
    if tu.phase == 'stair' or tu.phase == 'deepen' or tu.phase == 'open' then
        -- a flooded stair foot on the new level: nobody can get down there
        -- to dig, so drop the deepening (its marks too) and go straight to
        -- the tunnel; the flooded stair stays part of the tank (deep kept)
        local f2 = dfhack.maps.getTileFlags(sh.sx, sh.sy, b.z - 2)
        if f2 and f2.flow_size >= 4 then
            local un = 0
            for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do
                for _, z in ipairs({b.z - 2, b.z - 1}) do
                    local f = dfhack.maps.getTileFlags(x, y, z)
                    if f and f.dig ~= DD.No and not (x == sh.sx and y == sh.sy) then f.dig = DD.No un = un + 1 end
                    local j = jobs[x .. ',' .. y .. ',' .. z]
                    if j and not dfhack.job.getWorker(j) and not (x == sh.sx and y == sh.sy) then dfhack.job.removeJob(j) end
                end
            end end
            tu.want_deep = false
            tu.phase = 'tunnel'
            tu.skipped = ('the tank stair at %d,%d level %d is flooded (%d/7): deepening dropped, %d mark(s) cleared (%d-%02d)'):format(
                sh.sx, sh.sy, b.z - 2, f2.flow_size, un, df.global.cur_year, df.global.cur_year_tick // 33600 + 1)
            print('[wellshaft] sump top-up: ' .. tu.skipped)
        end
    end
    if tu.phase == 'stair' then
        -- the escape stair's foot (an up stair) becomes up/down, the level below an up stair
        local a1, a2 = attrs(sh.sx, sh.sy, b.z - 1), attrs(sh.sx, sh.sy, b.z - 2)
        if a1 and a1.shape == Sh.STAIR_UP then
            mark(jobs, sh.sx, sh.sy, b.z - 1, DD.UpDownStair)
            tu.last = ('extending the tank stair at %d,%d down from level %d'):format(sh.sx, sh.sy, b.z - 1)
            return
        end
        if a2 and a2.shape == Sh.WALL then
            mark(jobs, sh.sx, sh.sy, b.z - 2, DD.UpStair)
            tu.last = ('digging the tank stair down to level %d'):format(b.z - 2)
            return
        end
        if not (a1 and a1.shape == Sh.STAIR_UPDOWN and a2 and a2.shape == Sh.STAIR_UP) then
            tu.last = ('the tank stair at %d,%d is %s / %s: stopped (needs a look)'):format(sh.sx, sh.sy,
                a1 and tostring(df.tiletype_shape[a1.shape]) or '?', a2 and tostring(df.tiletype_shape[a2.shape]) or '?')
            return
        end
        tu.phase = 'deepen'
    end
    if tu.phase == 'deepen' then
        local walls = 0
        for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do
            if not (x == sh.sx and y == sh.sy) then
                local a = attrs(x, y, b.z - 2)
                if a and a.shape == Sh.WALL then walls = walls + 1 mark(jobs, x, y, b.z - 2, DD.Default) end
            end
        end end
        if walls > 0 then tu.last = ('digging the tank one level deeper (level %d): %d of 8 tiles to go'):format(b.z - 2, walls) return end
        tu.phase = 'open'
    end
    if tu.phase == 'open' then
        -- the old bottom's floor channelled into the new level (1-level drop)
        local floors = 0
        for x = b.x0, b.x0 + 2 do for y = b.y0, b.y0 + 2 do
            if not (x == sh.sx and y == sh.sy) and not open_air(x, y, b.z - 1) then
                floors = floors + 1
                mark(jobs, x, y, b.z - 1, DD.Channel)
            end
        end end
        if floors > 0 then tu.last = ('opening the tank\'s old floor into the new level: %d of 8 to channel'):format(floors) return end
        tu.phase = 'tunnel'
    end
    local last = tu.path[#tu.path]
    if tu.phase == 'tunnel' then
        local left = 0
        for i = 1, #tu.path - 1 do
            local c = tu.path[i]
            local a = attrs(c[1], c[2], b.z)
            if a and a.shape == Sh.WALL then left = left + 1 mark(jobs, c[1], c[2], b.z, DD.Default) end
        end
        if left > 0 then tu.last = ('digging the tunnel to the water pocket: %d of %d tiles to go'):format(left, #tu.path - 1) return end
        tu.phase = 'carve'
    end
    if tu.phase == 'carve' then
        local a = attrs(last[1], last[2], b.z)
        local f = dfhack.maps.getTileFlags(last[1], last[2], b.z)
        if a and a.shape == Sh.FORTIFICATION then
            tu.phase = 'done'
            tu.last = ('the water pocket at %d,%d,%d runs into the tank through a carved fortification at %d,%d (%d-%02d)'):format(
                tu.px, tu.py, tu.pz, last[1], last[2], df.global.cur_year, df.global.cur_year_tick // 33600 + 1)
            pcall(function() reqscript('dfai-projects').done('sump-topup') end)
            dfhack.gui.showAnnouncement('Water runs into the sealed tank from a pocket in the rock.', COLOR_LIGHTCYAN, true)
            return
        end
        if not a or a.shape ~= Sh.WALL then
            tu.last = ('the tunnel end %d,%d level %d is %s, not wall: stopped (needs a look)'):format(last[1], last[2], b.z, a and tostring(df.tiletype_shape[a.shape]) or '?')
            return
        end
        local smooth = a.special == df.tiletype_special.SMOOTH
        if smooth then
            local bd, bn = nearest_beast(last[1], last[2], b.z)
            if bd and bd <= 30 then
                f.smooth = 0
                tu.last = ('waiting to carve the pocket wall: %s is %d tiles off (needs 30+)'):format(dfhack.df2utf(bn or '?'), bd)
                return
            end
        end
        if f.smooth == 0 then
            f.smooth = 1
            f.hidden = false
            dfhack.maps.getTileBlock(last[1], last[2], b.z).flags.designated = true
        end
        local l = df.global.world.jobs.list.next
        while l do
            local j = l.item
            if j and j.pos.x == last[1] and j.pos.y == last[2] and j.pos.z == b.z then j.flags.do_now = true end
            l = l.next
        end
        tu.last = (smooth and 'carving a fortification into the pocket wall at %d,%d level %d (water passes, creatures do not)'
            or 'smoothing the pocket wall at %d,%d level %d so it can be carved'):format(last[1], last[2], b.z)
    end
end

-- Well pit (run 404): a sealed tank drawn down spreads its last water thin
-- over its 3x3 floor, and the well over it reads dry (a bucket needs 3/7, or
-- 7/7 further down the same column) while 20-30 units still stand in the
-- tank. Sculpturebells 139-11: 27 units at 2-3/7, well dry, 'Give water: No
-- water source' 194 per 3000 gamelog lines, a wounded dwarf dead of thirst.
-- A 1x1 pit channelled under the well column gathers the water 7/7 straight
-- under the bucket, so the well keeps working until the tank is all but
-- empty. Only into solid rock (no cavern, no aquifer) under and round the
-- pit, from a dry-enough tile beside it, one level, once per tank.
PIT_MIN_WATER = 7
local function pit_well_wet(b)
    local okh, hw = pcall(reqscript, 'dfai-hospital-water')
    if okh and hw and hw.well_water then
        local _, _, ok = hw.well_water(b.shaft.x, b.shaft.y, b.shaft.top)
        return ok
    end
    return true
end
function pit_plan(b)
    local sh = b.shaft
    if not sh or not sh.x then return nil, 'no well column' end
    -- the bottom of the well column inside the tank
    local zb = b.z
    while zb >= b.z - 3 do
        local a = attrs(sh.x, sh.y, zb)
        if not a or not (a.shape == Sh.EMPTY or a.shape == Sh.RAMP_TOP) then break end
        zb = zb - 1
    end
    local a = attrs(sh.x, sh.y, zb)
    if not a or a.shape ~= Sh.FLOOR then
        return nil, ('the well column ends on %s at level %d, not a floor'):format(a and tostring(df.tiletype_shape[a.shape]) or '?', zb)
    end
    if zb < b.z - 2 then return nil, 'the well column already reaches below the tank' end
    -- the pit tile, its floor and its ring: rock, or the tank's own dug tiles
    local zp = zb - 1
    if not solid(sh.x, sh.y, zp) then return nil, ('%d,%d level %d under the well is not solid rock'):format(sh.x, sh.y, zp) end
    if not solid(sh.x, sh.y, zp - 1) then return nil, ('%d,%d level %d (the pit floor) is not solid rock'):format(sh.x, sh.y, zp - 1) end
    for dx = -1, 1 do for dy = -1, 1 do
        local x, y = sh.x + dx, sh.y + dy
        local inside = x >= b.x0 and x <= b.x0 + 2 and y >= b.y0 and y <= b.y0 + 2
        if not solid(x, y, zp) and not (inside and not in_cavern(x, y, zp)) then
            return nil, ('%d,%d level %d beside the pit is not rock or tank'):format(x, y, zp)
        end
    end end
    -- somewhere for the miner to stand: a tank tile beside it on its level, under 4/7
    local stand
    for dx = -1, 1 do for dy = -1, 1 do
        local x, y = sh.x + dx, sh.y + dy
        if (dx ~= 0 or dy ~= 0) and x >= b.x0 and x <= b.x0 + 2 and y >= b.y0 and y <= b.y0 + 2 then
            local a2, f2 = attrs(x, y, zb), dfhack.maps.getTileFlags(x, y, zb)
            if a2 and f2 and f2.flow_size < 4 and a2.shape ~= Sh.EMPTY and a2.shape ~= Sh.WALL then stand = stand or {x, y} end
        end
    end end
    if not stand then return nil, 'no tile beside the pit under 4/7 water to dig from' end
    return {x = sh.x, y = sh.y, zb = zb, z = zp, stand = stand}
end
function pit_step(s)
    local b = s.sump
    if not b or b.phase ~= 'done' or not b.shaft then return end
    local pit = b.pit
    if pit and pit.phase == 'done' then return end
    local DD = df.tile_dig_designation
    if not pit then
        if pit_well_wet(b) then return end
        local w = sump_lower_sum(b)
        if w < PIT_MIN_WATER then return end
        local p, why = pit_plan(b)
        if not p then
            b.pit = {phase = 'none', last = ('the well is dry with %d/7 units in the tank, but no pit: %s'):format(w, tostring(why)),
                at = df.global.cur_year * 403200 + df.global.cur_year_tick}
            return
        end
        pit = {phase = 'dig', x = p.x, y = p.y, zb = p.zb, z = p.z}
        b.pit = pit
        print(('[wellshaft] well pit: the well at %d,%d is dry with %d/7 units in the tank; channelling %d,%d level %d so the water gathers under it'):format(
            b.shaft.x, b.shaft.y, w, p.x, p.y, p.zb))
    end
    if pit.phase == 'none' then
        local now = df.global.cur_year * 403200 + df.global.cur_year_tick
        if now - (pit.at or 0) > 33600 then b.pit = nil end
        return
    end
    sump_keep_open(b)
    local a = attrs(pit.x, pit.y, pit.zb)
    if a and a.shape ~= Sh.FLOOR then
        pit.phase = 'done'
        pit.last = ('a pit at %d,%d level %d gathers the tank\'s last water under the well (%d-%02d)'):format(pit.x, pit.y, pit.z,
            df.global.cur_year, df.global.cur_year_tick // 33600 + 1)
        print('[wellshaft] well pit: ' .. pit.last)
        dfhack.gui.showAnnouncement('A pit under the tank\'s well gathers the last of its water.', COLOR_LIGHTCYAN, true)
        return
    end
    mark(dig_jobs_at(), pit.x, pit.y, pit.zb, DD.Channel)
    pit.last = ('channelling %d,%d level %d under the dry well so the tank\'s water gathers 7/7 beneath it'):format(pit.x, pit.y, pit.zb)
end

function sump_text(b)
    local t = {('sump (dry run): cistern %d-%d,%d-%d at levels %d-%d in solid rock; inlet (carved fortification) at %d,%d,%d (lake water %d/7 beside it at %d,%d, %d lake tiles near)'):format(
        b.x0, b.x0 + 2, b.y0, b.y0 + 2, b.z - 1, b.z, b.inlet.x, b.inlet.y, b.inlet.z, b.inlet.depth, b.inlet.lx, b.inlet.ly, b.inlet.n)}
    if b.shaft then
        t[#t + 1] = ('well at %d,%d level %d, escape stair at %d,%d down into the cistern; sealed shaft %d levels (%d-%d)'):format(
            b.shaft.x, b.shaft.y, b.shaft.top, b.shaft.sx, b.shaft.sy, b.shaft.top - b.z - 2, b.z + 2, b.shaft.top - 1)
        if b.shaft.tunnel and b.shaft.tunnel.from then
            t[#t] = t[#t] .. (', both cut out of rock; tunnel of %d tile(s) from the fort floor at %d,%d with one bend at %d,%d'):format(b.shaft.tunnel.len,
                b.shaft.tunnel.from[1], b.shaft.tunnel.from[2], b.shaft.tunnel.bend[1], b.shaft.tunnel.bend[2])
        elseif b.shaft.tunnel then
            t[#t] = t[#t] .. (', both cut out of rock; tunnel of %d tile(s) from the fort floor at %d,%d'):format(b.shaft.tunnel.len,
                b.shaft.x - b.shaft.tunnel.dx * (b.shaft.tunnel.len + 1), b.shaft.y - b.shaft.tunnel.dy * (b.shaft.tunnel.len + 1))
        end
    else
        t[#t + 1] = 'no sealed column from the cistern up to a fort floor: the builder would need a tunnel'
    end
    t[#t + 1] = ('%d candidate site(s), %.2f s'):format(b.sites, b.secs)
    if b.beast_d then t[#t + 1] = ('nearest great beast %s, %d tiles from the inlet (breach only past 30)'):format(b.beast, b.beast_d) end
    return table.concat(t, '; ')
end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
    print('well shaft: watching')
elseif cmd == 'now' then
    dfhack.timeout(1, 'ticks', function() local s = load() s.looked = nil save(s) tick() end)
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
    print('well shaft: checking on the next tick')
elseif cmd == 'check' then
    -- dfai-wellshaft check X Y TOP WZ: would the rules take a well at X,Y,TOP over water at WZ?
    local a = {...}
    local x, y, top, wz = tonumber(a[2]), tonumber(a[3]), tonumber(a[4]), tonumber(a[5])
    if not wz then print('dfai-wellshaft check X Y TOP WZ') return end
    local bx = box()
    print(('natural water: %s (%s); well floor ok: %s (%s)'):format(tostring(natural_water(x, y, wz, top - 1)),
        tostring(PLAN.planned_column(x, y, wz, top - 1) or 'nothing planned'), tostring(well_floor_ok(bx, x, y, top)),
        tostring(PLAN.planned_room_at(x, y, x, y, top) or 'nothing planned')))
elseif cmd == 'sump' then
    -- dfai-wellshaft sump [X Y Z]: dry run of the sealed-sump finder
    -- dfai-wellshaft sump build [X Y Z]: plan it and let the loop dig stage 1
    -- dfai-wellshaft sump stop: drop the sump plan (marks already made stay)
    local a = {...}
    if a[2] == 'build' then
        local s0 = load()
        if s0.sump then print('sump: already planned (' .. tostring(s0.sump.phase) .. '); `sump stop` first') return end
        dfhack.timeout(1, 'ticks', function()
            local okb, b, why = pcall(sump_start, tonumber(a[3]), tonumber(a[4]), tonumber(a[5]))
            _G.dfai_sump_start = okb and (b and ('planned: ' .. sump_text(b)) or ('not planned: ' .. tostring(why))) or ('error: ' .. tostring(b))
            print('dfai-wellshaft: sump ' .. _G.dfai_sump_start)
        end)
        repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
        print('sump: planning on the next tick (read the result with `dfai-wellshaft status`)')
        return
    elseif a[2] == 'pockets' then
        -- dfai-wellshaft sump pockets: sealed water pockets near the tank (dry run)
        local t0 = os.clock()
        local list, below = sump_pockets()
        if not list then print('sump pockets: ' .. tostring(below)) return end
        print(('sump pockets: tank lower level holds %d/63; %d sealed pocket(s) within %d tiles (%.2f s)'):format(below, #list, POCKET_R, os.clock() - t0))
        for i, p in ipairs(list) do
            if i > 5 then break end
            local tiles = {}
            for _, t in ipairs(p.path) do tiles[#tiles + 1] = t[1] .. ',' .. t[2] end
            print(('  pocket at %d,%d,%d: %d tiles, %d/7 units of water; tunnel %d tile(s) on the tank level: %s%s; lower level would hold %d/63'):format(
                p.x, p.y, p.z, p.tiles, p.sum, #p.path, table.concat(tiles, ' '), p.safe and '' or ' (NOT sealed: a side tile is open)', p.after))
        end
        return
    elseif a[2] == 'topup' then
        -- dfai-wellshaft sump topup [cavern|show|reset]: the dry-tank top-up
        local s0 = load()
        if not s0.sump or s0.sump.phase ~= 'done' then print('sump topup: no finished sealed tank') return end
        if a[3] == 'cavern' then
            s0.topup_cavern = true
            if s0.sump.topup and s0.sump.topup.phase == 'none' then s0.sump.topup = nil end
            save(s0)
            print('sump topup: cavern pockets allowed (owner); the loop plans on its next pass')
        elseif a[3] == 'reset' then
            s0.sump.deep = sump_deep(s0.sump)
            s0.sump.topup = nil
            save(s0)
            print('sump topup: plan dropped (marks already made stay)')
        else
            local t, why = topup_plan(s0.sump, s0)
            print(('sump topup (dry run): tank lower water %d/%d; cavern pockets %s; %s'):format(sump_lower_sum(s0.sump), 63,
                s0.topup_cavern and 'allowed' or 'not allowed', t and (('%s pocket at %d,%d,%d, %d/7 units, tunnel %d tile(s), deepen %s'):format(
                t.cavern and 'cavern' or 'sealed', t.px, t.py, t.pz, t.sum, #t.path, tostring(t.deep))) or ('nothing: ' .. tostring(why))))
            if s0.sump.topup then print('current: ' .. tostring(s0.sump.topup.phase) .. ': ' .. tostring(s0.sump.topup.last)) end
        end
        return
    elseif a[2] == 'pit' then
        -- dfai-wellshaft sump pit: dry run of the well pit under a dry tank's well
        local s0 = load()
        if not s0.sump or s0.sump.phase ~= 'done' then print('sump pit: no finished sealed tank') return end
        local p, why = pit_plan(s0.sump)
        print(('sump pit (dry run): well wet %s; tank lower water %d/7 units; %s'):format(tostring(pit_well_wet(s0.sump)),
            sump_lower_sum(s0.sump), p and ('would channel %d,%d level %d (pit %d), digging from %d,%d'):format(p.x, p.y, p.zb, p.z, p.stand[1], p.stand[2])
            or ('no pit: ' .. tostring(why))))
        if s0.sump.pit then print('current: ' .. tostring(s0.sump.pit.phase) .. ': ' .. tostring(s0.sump.pit.last)) end
        return
    elseif a[2] == 'stop' then
        local s0 = load()
        s0.sump = nil
        save(s0)
        sump_keep_open(nil)
        print('sump: plan dropped')
        return
    end
    local b, why = find_sump(tonumber(a[2]), tonumber(a[3]), tonumber(a[4]))
    print(b and sump_text(b) or ('sump: ' .. tostring(why)))
elseif cmd == 'sky' then
    -- dry run: the open-sky wells over a deep drop and the roofed wells
    local sky, roofed = sky_wells()
    for _, w in ipairs(sky) do print(('open-sky well %d at %d,%d level %d, %d open levels under it'):format(w.b.id, w.b.x1, w.b.y1, w.b.z, w.drop)) end
    print(('%d open-sky well(s) over a deep drop, %d roofed well(s); they come down %s'):format(#sky, roofed,
        roofed >= ROOFED_MIN and 'one at a time' or ('once ' .. ROOFED_MIN .. ' roofed wells stand')))
elseif cmd == 'find' then
    local w = working_well()
    if w then print(('a well already reaches water: %d,%d level %d'):format(w.x1, w.y1, w.z)) end
    local p, why
    if ({...})[2] ~= 'tunnel' then p, why = find_site() end
    if not p then
        if why then print('no site straight under a fort floor: ' .. tostring(why)) end
        local t0 = os.clock()
        p, why = find_site_tunnel()
        print(('tunnel pass: %.2f s'):format(os.clock() - t0))
    end
    if not p then print('no site: ' .. tostring(why)) return end
    print(('well at %d,%d level %d, stair at %d,%d; shaft through rock to level %d, water at level %d (%d levels down)%s'):format(
        p.x, p.y, p.top, p.sx, p.sy, p.zlo, p.wz, p.top - p.wz,
        p.tunnel and (' ; tunnel of %d tile(s) from the fort floor at %d,%d'):format(p.tunnel.len, p.x - p.tunnel.dx * (p.tunnel.len + 1), p.y - p.tunnel.dy * (p.tunnel.len + 1)) or ''))
else
    print(status())
end
