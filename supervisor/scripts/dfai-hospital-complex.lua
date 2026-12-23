-- dfai-hospital-complex: the owner's hospital (read from his own fort,
-- Salvesneaked/region18, "The Home of Dyes"), for any fort with a river or
-- brook. Three levels, fed straight from the river by a tap with the owner's
-- diagonal pressure break, so it never runs dry and never floods:
--
--   level Z    the hall, 30x11: 4 traction benches, 4 tables, a chest, a
--              WELL in the hall, a stair down to the service room; and a wing
--              of 14 bed rooms (rooms.csv: 6x1 rooms off a 2-wide hall, each a
--              door, chest, cabinet and bed), all one hospital
--   level Z-1  the service room under the well: a fishery, an open 3x2 hole
--              over the cistern (Fishing Area), a second well over the tap
--              (Water Source zone), a hatch stair down to the cistern
--   level Z-2  a 7x7 cistern under both wells; a tunnel east to two corner-
--              only (diagonal) steps and a stair shaft up to the river's
--              level, and a short tunnel to the river. The diagonal stops
--              water pressure: the shaft fills, the cistern stays 7/7 and
--              never pushes water up the wells (owner: "if the tap is wrong,
--              the cistern floods or stays dry").
--
-- Order: dig everything (miners reach the shaft and river tunnel from the
-- cistern), channel the holes, build and zone, lock the hatch, then - only
-- with nobody on the water path, checked on the same tick - channel the last
-- wall from the surface above it. Every water tile keeps solid rock round it.
--   dfai-hospital-complex start | status | find (dry run) | stop
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-hospital-complex'
local SURF = reqscript('dfai-surface')
local Sh, Mat = df.tiletype_shape, df.tiletype_material
local BP = 'dfai-gen/hospital.csv'
local MIN_CITIZENS = 30

local function load() return dfhack.persistent.getSiteData(KEY, {}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end
local function attrs(x, y, z) local tt = dfhack.maps.getTileType(x, y, z) return tt and df.tiletype.attrs[tt] end

-- ---------------------------------------------------------------- layout
-- local frame: u along the hall (0..29), v across it (0..10), dz levels
-- below the hall; the tap runs toward +u. dir turns the frame on the map.
local function T(o, u, v, dz)
    local d = o.dir
    if d == 0 then return o.x + u, o.y + v, o.z + (dz or 0) end
    if d == 1 then return o.x - u, o.y - v, o.z + (dz or 0) end
    if d == 2 then return o.x - v, o.y + u, o.z + (dz or 0) end
    return o.x + v, o.y - u, o.z + (dz or 0)
end

local HALL_L, HALL_W = 30, 11
local WELL = {19, 5}           -- hall well (dz 0), its hole at dz -1
local SVC = {20, 0, 25, 7}     -- service room u1, v1, u2, v2 at dz -1
local SVC_STAIR = {25, 1}      -- hall DownStair (dz 0) / service UpStair (dz -1)
local CIS_STAIR = {20, 5}      -- service DownStair (dz -1) / cistern UpStair (dz -2)
local FISH_HOLE = {21, 5, 23, 6}
local WELL2 = {24, 5}          -- over the tap tunnel
local CIS = {17, 3, 23, 9}     -- cistern at dz -2
local TUN_V = 5                -- the tap tunnel runs along v = 5 from u = 24

-- the tiles of one plan: p = {o, up (shaft u), c (river tunnel length), dzr
-- (river level - Z)}; returns lists by role
local function plan_tiles(p)
    local L = {dig0 = {}, dig1 = {}, dig2 = {}, water = {}, shaft = {}, river = {}, breach = nil, diag = {}}
    for u = 0, HALL_L - 1 do for v = 0, HALL_W - 1 do L.dig0[#L.dig0 + 1] = {u, v} end end
    -- the bed wing (owner's rooms.csv): hall u 8-9, v 11..25; rooms on v 12,14..24
    for v = 11, 25 do L.dig0[#L.dig0 + 1] = {8, v} L.dig0[#L.dig0 + 1] = {9, v} end
    for v = 12, 24, 2 do
        for u = 1, 7 do L.dig0[#L.dig0 + 1] = {u, v} end
        for u = 10, 15 do L.dig0[#L.dig0 + 1] = {u, v} end
    end
    for u = SVC[1], SVC[3] do for v = SVC[2], SVC[4] do L.dig1[#L.dig1 + 1] = {u, v} end end
    L.dig1[#L.dig1 + 1] = {WELL[1], WELL[2]}
    for u = CIS[1], CIS[3] do for v = CIS[2], CIS[4] do L.dig2[#L.dig2 + 1] = {u, v} L.water[#L.water + 1] = {u, v, -2} end end
    -- tunnel from the cistern's east side to the diagonal
    local up = p.up
    for u = CIS[3] + 1, up - 2 do L.dig2[#L.dig2 + 1] = {u, TUN_V} L.water[#L.water + 1] = {u, TUN_V, -2} end
    -- two corner-only steps: (up-1, 4), shaft at (up, 3)
    L.diag = {{up - 1, TUN_V - 1}, {up, TUN_V - 2}}
    L.dig2[#L.dig2 + 1] = {up - 1, TUN_V - 1}
    L.water[#L.water + 1] = {up - 1, TUN_V - 1, -2}
    for dz = -2, p.dzr do
        L.shaft[#L.shaft + 1] = {up, TUN_V - 2, dz}
        L.water[#L.water + 1] = {up, TUN_V - 2, dz}
    end
    -- at the river's level: a tunnel of c tiles toward +u, the last one the breach
    for i = 1, p.c do
        local t = {up + i, TUN_V - 2, p.dzr}
        L.water[#L.water + 1] = t
        if i == p.c then L.breach = t else L.river[#L.river + 1] = t end
    end
    return L
end

-- ---------------------------------------------------------------- tile rules
local function rock(x, y, z)
    local a = attrs(x, y, z)
    if not a or a.shape ~= Sh.WALL then return false end
    if a.material ~= Mat.STONE and a.material ~= Mat.MINERAL and a.material ~= Mat.SOIL then return false end
    local f = dfhack.maps.getTileFlags(x, y, z)
    return f and not f.water_table and not f.outside and f.flow_size == 0
end
-- a ceiling that holds: rock, or a natural floor with nothing flowing on it
local function sealed(x, y, z)
    if rock(x, y, z) then return true end
    local a = attrs(x, y, z)
    local f = dfhack.maps.getTileFlags(x, y, z)
    return a and f and a.shape == Sh.FLOOR and a.material ~= Mat.CONSTRUCTION and f.flow_size == 0
end
local function fed_water(x, y, z)
    local f = dfhack.maps.getTileFlags(x, y, z)
    -- (an underground river is a local feature: the owner's was; caverns
    -- carry feature_global and are left alone)
    return f and f.flow_size >= 4 and not f.liquid_type and not f.water_stagnant and not f.feature_global
end
local ok_plugin, DFAI = pcall(require, 'plugins.df-ai')
local function planned(x1, y1, x2, y2, z)
    if not ok_plugin or not DFAI.planned_room_at then return false end
    local ok, d = pcall(DFAI.planned_room_at, math.min(x1, x2), math.min(y1, y2), math.max(x1, x2), math.max(y1, y2), z)
    return ok and d and d ~= ''
end

-- does plan p fit? returns nil or the entrance tunnel
WHY = {}
local function why_nil(k) WHY[k] = (WHY[k] or 0) + 1 return nil end
local function fits(p)
    local o = p.o
    -- cheapest first, without building the tile lists: the breach, its
    -- ground, the shaft and the river tunnel
    do
        local bx, by, bz = T(o, p.up + p.c, TUN_V - 2, p.dzr)
        if not rock(bx, by, bz) then return why_nil(1) end
        local a = attrs(bx, by, bz + 1)
        if not a or a.shape ~= Sh.FLOOR or not SURF.walkable(bx, by, bz + 1) then return why_nil(2) end
        for dz = -2, p.dzr do local x, y, z = T(o, p.up, TUN_V - 2, dz) if not rock(x, y, z) then return why_nil(3) end end
        for i = 1, p.c - 1 do local x, y, z = T(o, p.up + i, TUN_V - 2, p.dzr) if not rock(x, y, z) then return why_nil(4) end end
        -- the hall's corners and middle, and the cistern's
        for _, t in ipairs({{0, 0, 0}, {HALL_L - 1, 0, 0}, {0, HALL_W - 1, 0}, {HALL_L - 1, HALL_W - 1, 0}, {15, 5, 0}, {8, 25, 0}, {20, 6, -2}, {23, 9, -2}}) do
            local x, y, z = T(o, t[1], t[2], t[3])
            if not rock(x, y, z) then return why_nil(5) end
        end
    end
    local L = plan_tiles(p)
    local mine = {}
    local function key(x, y, z) return (z * 1000 + x) * 1000 + y end
    local function mark(u, v, dz) local x, y, z = T(o, u, v, dz) mine[key(x, y, z)] = true end
    for _, t in ipairs(L.dig0) do mark(t[1], t[2], 0) end
    for _, t in ipairs(L.dig1) do mark(t[1], t[2], -1) end
    local wet = {}
    for _, t in ipairs(L.water) do
        mark(t[1], t[2], t[3])
        local x, y, z = T(o, t[1], t[2], t[3])
        wet[key(x, y, z)] = true
    end
    -- cheap first: the shaft, the breach's river and its surface
    local bx, by, bz = T(o, L.breach[1], L.breach[2], L.breach[3])
    local rx, ry = T(o, L.breach[1] + 1, L.breach[2], 0)
    if not fed_water(rx, ry, bz) or not rock(bx, by, bz) then return why_nil(1) end
    -- the miner channels the breach from the ground above it
    local a = attrs(bx, by, bz + 1)
    if not a or a.shape ~= Sh.FLOOR or not SURF.walkable(bx, by, bz + 1) then return why_nil(2) end
    for _, t in ipairs(L.shaft) do local x, y, z = T(o, t[1], t[2], t[3]) if not rock(x, y, z) then return why_nil(3) end end
    for _, t in ipairs(L.river) do local x, y, z = T(o, t[1], t[2], t[3]) if not rock(x, y, z) then return why_nil(4) end end
    -- every tile we dig is rock, with rock (or our own tiles) all round;
    -- water tiles: rock all round on their own level (diagonals too), so
    -- nothing but our path ever gets wet
    local function all_rock(list, dz0)
        for _, t in ipairs(list) do
            local x, y, z = T(o, t[1], t[2], t[3] or dz0)
            if not rock(x, y, z) then return false end
        end
        return true
    end
    if not all_rock(L.dig2, -2) or not all_rock(L.dig1, -1) or not all_rock(L.dig0, 0) then return why_nil(5) end
    for _, t in ipairs(L.water) do
        local x, y, z = T(o, t[1], t[2], t[3])
        for dx = -1, 1 do for dy = -1, 1 do
            local k = key(x + dx, y + dy, z)
            -- beside water on its own level: only more of the water path, or
            -- rock (never one of our dry rooms: a shaft through the hall)
            if not wet[k] and (mine[k] or not rock(x + dx, y + dy, z)) then
                -- the breach's own river tile is the one wet neighbour allowed
                if not (z == bz and fed_water(x + dx, y + dy, z) and x == bx and y == by) then return why_nil(6) end
            end
        end end
    end
    -- above every water tile: rock or our own rooms (never open air the
    -- water could reach); below the lowest level: rock (it holds the water)
    for _, t in ipairs(L.water) do
        local x, y, z = T(o, t[1], t[2], t[3])
        if not mine[key(x, y, z + 1)] and not sealed(x, y, z + 1) then
            -- the breach's own ground is channelled from above on purpose
            if not (x == bx and y == by and z == bz) then return why_nil(7) end
        end
        if t[3] == -2 and not rock(x, y, z - 1) then return why_nil(8) end
    end
    -- the diagonal is corner-only: its two side tiles stay rock
    do
        local a1x, a1y = T(o, p.up - 2, TUN_V - 1, -2)   -- beside step 1
        local a2x, a2y = T(o, p.up - 1, TUN_V, -2)
        local b1x, b1y = T(o, p.up - 1, TUN_V - 2, -2)   -- beside step 2
        local b2x, b2y = T(o, p.up, TUN_V - 1, -2)
        for _, c in ipairs({{a1x, a1y}, {a2x, a2y}, {b1x, b1y}, {b2x, b2y}}) do
            if not rock(c[1], c[2], o.z - 2) then return why_nil(9) end
        end
    end
    -- the hall and wing: rock round them too, and a rock ceiling
    for _, t in ipairs(L.dig0) do
        local x, y, z = T(o, t[1], t[2], 0)
        if not sealed(x, y, z + 1) and not mine[key(x, y, z + 1)] then return why_nil(10) end
        for dx = -1, 1 do for dy = -1, 1 do
            if not mine[key(x + dx, y + dy, z)] and not rock(x + dx, y + dy, z) then return why_nil(11) end
        end end
    end
    -- nobody's planned rooms on it
    local x1, y1 = T(o, 0, 0, 0)
    local x2, y2 = T(o, p.up + p.c, 25, 0)
    for dz = p.dzr, -2, -1 do if planned(x1, y1, x2, y2, o.z + dz) then return why_nil(12) end end
    -- a door: the shortest tunnel (up to 40 tiles, any turns, one level)
    -- through rock from the hall or the wing to the fort's walkable floor,
    -- never beside the water path or under/over it
    local z = o.z
    local start = {}
    for _, t in ipairs(L.dig0) do
        local x, y = T(o, t[1], t[2], 0)
        for _, d in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
            local nx, ny = x + d[1], y + d[2]
            if not mine[key(nx, ny, z)] then start[#start + 1] = {nx, ny, nil} end
        end
    end
    local seen, q, qi = {}, {}, 1
    for _, st in ipairs(start) do
        local k = key(st[1], st[2], z)
        if not seen[k] then seen[k] = {0} q[#q + 1] = st end
    end
    local function near_wet(x, y)
        for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do if wet[key(x + dx, y + dy, z + dz)] then return true end end end end
        return false
    end
    while qi <= #q do
        local c = q[qi] qi = qi + 1
        local x, y = c[1], c[2]
        local k = key(x, y, z)
        local depth = seen[k][1]
        local a = attrs(x, y, z)
        if a and (a.shape == Sh.FLOOR or a.shape == Sh.STAIR_UPDOWN or a.shape == Sh.STAIR_UP or a.shape == Sh.STAIR_DOWN)
            and SURF.walkable(x, y, z) and not mine[k] then
            -- walk back to the hall
            local tun = {}
            local pk = seen[k][2]
            while pk do
                local e = seen[pk]
                tun[#tun + 1] = {e[3], e[4]}
                pk = e[2]
            end
            return {tunnel = tun, len = #tun + 1}
        end
        if depth < 40 and a and rock(x, y, z) and not near_wet(x, y) and not planned(x, y, x, y, z) then
            seen[k][3], seen[k][4] = x, y
            for _, d in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
                local nx, ny = x + d[1], y + d[2]
                local nk = key(nx, ny, z)
                if not seen[nk] and not mine[nk] then
                    seen[nk] = {depth + 1, k}
                    q[#q + 1] = {nx, ny}
                end
            end
        end
    end
    return why_nil(13)
end

-- ---------------------------------------------------------------- search
-- where the fort is: its entrance (dfai-poi), else where most citizens are
local function home()
    local e = SURF.entrance()
    if e then return e end
    local byz, n = {}, 0
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        local k = byz[u.pos.z] or {n = 0, x = 0, y = 0}
        k.n, k.x, k.y = k.n + 1, k.x + u.pos.x, k.y + u.pos.y
        byz[u.pos.z] = k
    end
    local best, bz
    for z, k in pairs(byz) do if not best or k.n > best.n then best, bz = k, z end end
    if best then return {x = best.x // best.n, y = best.y // best.n, z = bz} end
end

-- river tiles near the fort
local function river_tiles()
    local e = home()
    if not e then return {} end
    local out = {}
    for _, b in ipairs(df.global.world.map.map_blocks) do
        local z = b.map_pos.z
        if z >= e.z - 20 and z <= e.z + 3 and math.abs(b.map_pos.x + 8 - e.x) < 120 and math.abs(b.map_pos.y + 8 - e.y) < 120 then
            for x = 0, 15, 2 do for y = 0, 15, 2 do
                local d = b.designation[x][y]
                if d.flow_size >= 4 and not d.liquid_type and not d.water_stagnant and not d.feature_global then
                    out[#out + 1] = {b.map_pos.x + x, b.map_pos.y + y, z}
                end
            end end
        end
    end
    table.sort(out, function(a, b) return math.abs(a[1] - e.x) + math.abs(a[2] - e.y) + 3 * math.abs(a[3] - e.z)
        < math.abs(b[1] - e.x) + math.abs(b[2] - e.y) + 3 * math.abs(b[3] - e.z) end)
    return out
end

-- try plans whose breach sits next to river tile r; returns the best
local function plans_at(r)
    local best
    for dir = 0, 3 do
        for dzr = 1, 4 do
            for c = 2, 5 do
                for up = HALL_L + 2, HALL_L + 22, 2 do   -- the shaft clears the hall by a tile of rock
                    -- breach is at (up + c, 3, dzr) and the river at (up + c + 1, 3, dzr)
                    local o = {x = 0, y = 0, z = r[3] - dzr, dir = dir}
                    local px, py = T(o, up + c + 1, TUN_V - 2, 0)
                    o.x, o.y = r[1] - px, r[2] - py
                    local p = {o = o, up = up, c = c, dzr = dzr}
                    local door = fits(p)
                    if door then
                        local score = door.len + up + 4 * dzr
                        if not best or score < best.score then p.door = door p.score = score best = p end
                    end
                end
                if best then break end
            end
            if best then break end
        end
    end
    return best
end

-- one slice of the search (budget seconds), from river tile `from`;
-- returns plan | nil, why, next index (nil = searched them all)
local MAX_RIVER = 300
function find_site(budget, from)
    local t0 = os.clock()
    local list = river_tiles()
    if #list == 0 then return nil, 'no river or brook near the fort' end
    for i = from or 1, math.min(#list, MAX_RIVER) do
        if budget and os.clock() - t0 > budget then return nil, 'searching', i end
        local p = plans_at(list[i])
        if p then return p end
    end
    return nil, ('no rock for the complex beside the river (%d river tiles tried)'):format(math.min(#list, MAX_RIVER))
end

-- ---------------------------------------------------------------- work
local function designate(x, y, z, kind)
    local f = dfhack.maps.getTileFlags(x, y, z)
    local b = dfhack.maps.getTileBlock(x, y, z)
    if not f or not b then return end
    if f.dig ~= df.tile_dig_designation.No then return end
    local a = attrs(x, y, z)
    if kind ~= df.tile_dig_designation.Channel and a and a.shape ~= Sh.WALL then return end
    f.dig = kind
    f.hidden = false
    b.flags.designated = true
    -- priority 1: far digs wait for hours at the default (skill rule)
    local ev
    for _, v in ipairs(b.block_events) do
        if v:getType() == df.block_square_event_type.designation_priority then ev = v break end
    end
    if not ev then
        b.block_events:insert('#', {new = df.block_square_event_designation_priorityst})
        ev = b.block_events[#b.block_events - 1]
    end
    ev.priority[x % 16][y % 16] = 1000
end
local function is_open(x, y, z)
    local a = attrs(x, y, z)
    return a and a.shape ~= Sh.WALL
end

-- every dig of the plan, with its kind; returns undug count
local function dig_all(s)
    local p = s.plan
    local o = p.o
    local L = plan_tiles(p)
    local D = df.tile_dig_designation
    local left = 0
    local function want(u, v, dz, kind)
        local x, y, z = T(o, u, v, dz)
        if not is_open(x, y, z) then left = left + 1 designate(x, y, z, kind or D.Default) end
    end
    local stair = function(u, v, dz) if u == SVC_STAIR[1] and v == SVC_STAIR[2] and dz == 0 then return D.DownStair end
        if u == SVC_STAIR[1] and v == SVC_STAIR[2] and dz == -1 then return D.UpStair end
        if u == CIS_STAIR[1] and v == CIS_STAIR[2] and dz == -1 then return D.DownStair end
        if u == CIS_STAIR[1] and v == CIS_STAIR[2] and dz == -2 then return D.UpStair end
    end
    for _, t in ipairs(L.dig0) do want(t[1], t[2], 0, stair(t[1], t[2], 0)) end
    for _, t in ipairs(L.dig1) do want(t[1], t[2], -1, stair(t[1], t[2], -1)) end
    for _, t in ipairs(L.dig2) do want(t[1], t[2], -2, stair(t[1], t[2], -2)) end
    for i, t in ipairs(L.shaft) do
        local kind = D.UpDownStair
        if i == 1 then kind = D.UpStair elseif i == #L.shaft then kind = D.DownStair end
        want(t[1], t[2], t[3], kind)
    end
    for _, t in ipairs(L.river) do want(t[1], t[2], t[3]) end
    for _, t in ipairs(p.door.tunnel) do
        if not is_open(t[1], t[2], o.z) then left = left + 1 designate(t[1], t[2], o.z, D.Default) end
    end
    return left
end

-- the holes: well shaft, fishing hole, second well: channelled from above
local function holes(s)
    local o = s.plan.o
    local left = 0
    local function hole(u, v, dz)
        local x, y, z = T(o, u, v, dz)
        local a = attrs(x, y, z)
        if a and a.shape == Sh.FLOOR then left = left + 1 designate(x, y, z, df.tile_dig_designation.Channel) end
    end
    hole(WELL[1], WELL[2], -1)
    for u = FISH_HOLE[1], FISH_HOLE[3] do for v = FISH_HOLE[2], FISH_HOLE[4] do hole(u, v, -1) end end
    hole(WELL2[1], WELL2[2], -1)
    -- the hall's well tile last, once the one under it is open
    local x, y, z = T(o, WELL[1], WELL[2], -1)
    if is_open(x, y, z) and not (attrs(x, y, z).shape == Sh.FLOOR) then hole(WELL[1], WELL[2], 0) end
    return left
end

-- quickfort: furniture, wells, the fishery, the hatch, then zones
local function cells(o)
    local c = {[0] = {}, [-1] = {}}
    local function put(dz, u, v, k) local x, y = T(o, u, v, dz) c[dz][x * 10000 + y] = k end
    -- hall (owner's places)
    for _, t in ipairs({{14, 4}, {14, 6}, {17, 2}, {17, 8}}) do put(0, t[1], t[2], 'R') end
    for _, t in ipairs({{10, 3}, {10, 6}, {6, 4}, {5, 7}}) do put(0, t[1], t[2], 't') end
    put(0, 0, 7, 'h')
    put(0, WELL[1], WELL[2], 'l')
    -- the wing's rooms (west: bed u1, cabinet u4, chest u5, door u7; east: door u10, chest u12, cabinet u13, bed u15)
    for v = 12, 24, 2 do
        put(0, 1, v, 'b') put(0, 4, v, 'f') put(0, 5, v, 'h') put(0, 7, v, 'd')
        put(0, 10, v, 'd') put(0, 12, v, 'h') put(0, 13, v, 'f') put(0, 15, v, 'b')
    end
    put(-1, WELL2[1], WELL2[2], 'l')
    put(-1, CIS_STAIR[1], CIS_STAIR[2], 'H')
    return c
end
local function run_qf(o, dz, mode, cellmap, extra)
    local xs, ys = {}, {}
    for k in pairs(cellmap) do xs[#xs + 1] = k // 10000 ys[#ys + 1] = k % 10000 end
    for _, e in ipairs(extra or {}) do xs[#xs + 1] = e[1] ys[#ys + 1] = e[2] end
    if #xs == 0 then return true end
    local gx1, gy1, gx2, gy2 = math.min(table.unpack(xs)), math.min(table.unpack(ys)), math.max(table.unpack(xs)), math.max(table.unpack(ys))
    local rows = {}
    for y = gy1, gy2 do
        local r = {}
        for x = gx1, gx2 do r[#r + 1] = cellmap[x * 10000 + y] or '' end
        rows[#rows + 1] = table.concat(r, ',')
    end
    local dir = dfhack.getDFPath() .. '/dfhack-config/blueprints/dfai-gen'
    dfhack.filesystem.mkdir_recursive(dir)
    local f = io.open(dir .. '/hospital.csv', 'w')
    f:write(('#%s label(x) start(1;1)\n'):format(mode) .. table.concat(rows, '\n') .. '\n')
    f:close()
    return dfhack.run_command_silent('quickfort', 'run', BP, '-n', '/x', '-c', ('%d,%d,%d'):format(gx1, gy1, o.z + dz))
end
local function build(s)
    local o = s.plan.o
    local c = cells(o)
    run_qf(o, 0, 'build', c[0])
    run_qf(o, -1, 'build', c[-1])
    -- the fishery: a 3x3 workshop in the service room's north end
    local fx, fy = T(o, 22, 1, -1)
    local gx, gy = T(o, 24, 3, -1)
    local m = {}
    m[math.min(fx, gx) * 10000 + math.min(fy, gy)] = 'wh(3x3)'
    run_qf(o, -1, 'build', m, {{math.max(fx, gx), math.max(fy, gy)}})
end
local function furnished(s)
    local o = s.plan.o
    local c = cells(o)
    local n, of = 0, 0
    for dz, map in pairs(c) do
        for k in pairs(map) do
            of = of + 1
            local b = dfhack.buildings.findAtTile(xyz2pos(k // 10000, k % 10000, o.z + dz))
            if b and b:getType() ~= df.building_type.Civzone and b:getBuildStage() >= b:getMaxBuildStage() then n = n + 1 end
        end
    end
    return n, of
end
local function rect_cells(o, dz, u1, v1, u2, v2, spec)
    local ax, ay = T(o, u1, v1, dz)
    local bx, by = T(o, u2, v2, dz)
    local m = {}
    m[math.min(ax, bx) * 10000 + math.min(ay, by)] = ('%s(%dx%d)'):format(spec, math.abs(bx - ax) + 1, math.abs(by - ay) + 1)
    return m, {{math.max(ax, bx), math.max(ay, by)}}
end
local function zones(s)
    local o = s.plan.o
    -- the hall and the wing: one hospital (label joins them)
    local m, e = rect_cells(o, 0, 0, 0, HALL_L - 1, HALL_W - 1, 'm{location=hospital/hc}')
    local m2, e2 = rect_cells(o, 0, 1, 11, 15, 25, 'm{location=hospital/hc}')
    for k, v in pairs(m2) do m[k] = v end
    for _, x in ipairs(e2) do e[#e + 1] = x end
    run_qf(o, 0, 'zone', m, e)
    local f, fe = rect_cells(o, -1, FISH_HOLE[1] - 1, FISH_HOLE[2] - 2, FISH_HOLE[3] - 1, FISH_HOLE[4] + 1, 'f')
    run_qf(o, -1, 'zone', f, fe)
    local w, we = rect_cells(o, -1, WELL2[1] - 2, WELL2[2] - 1, WELL2[1] + 1, WELL2[2] + 2, 'w')
    run_qf(o, -1, 'zone', w, we)
end

-- the water path's tiles (cistern, tunnel, diagonal, shaft, river tunnel)
local function water_tiles(s)
    local L = plan_tiles(s.plan)
    local out = {}
    for _, t in ipairs(L.water) do local x, y, z = T(s.plan.o, t[1], t[2], t[3]) out[#out + 1] = {x, y, z} end
    return out
end
local function unit_on(tiles)
    local set = {}
    for _, t in ipairs(tiles) do set[(t[3] * 1000 + t[1]) * 1000 + t[2]] = true end
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isActive(u) and set[(u.pos.z * 1000 + u.pos.x) * 1000 + u.pos.y] then return u end
    end
end
local function hatch(s)
    local x, y, z = T(s.plan.o, CIS_STAIR[1], CIS_STAIR[2], -1)
    local b = dfhack.buildings.findAtTile(xyz2pos(x, y, z))
    if b and b:getType() == df.building_type.Hatch then return b end
end

local function step(s)
    if not s.plan then
        if #dfhack.units.getCitizens(true) < MIN_CITIZENS then s.last = ('hospital complex: waits for %d citizens'):format(MIN_CITIZENS) return end
        if s.no_site_until and df.global.cur_year_tick < s.no_site_until and df.global.cur_year == s.no_site_year then return end
        local p, why, nxt = find_site(1.0, s.search_i)
        if not p then
            if nxt then
                s.search_i = nxt
                s.last = ('hospital complex: looking for rock beside the river (%d tiles tried)'):format(nxt - 1)
                return
            end
            s.search_i = nil
            s.last = 'hospital complex: ' .. tostring(why)
            s.no_site_until, s.no_site_year = df.global.cur_year_tick + 1200 * 28, df.global.cur_year   -- look again in a month
            return
        end
        s.search_i = nil
        s.plan = {o = p.o, up = p.up, c = p.c, dzr = p.dzr, door = p.door}
        s.phase = 'dig'
        local x1, y1 = T(p.o, 0, 0, 0)
        local x2, y2 = T(p.o, p.up + p.c, 25, 0)
        pcall(function() reqscript('dfai-projects').add(KEY, 'The River Hospital', math.min(x1, x2), math.min(y1, y2), p.o.z - 2, math.max(x1, x2), math.max(y1, y2), p.o.z + p.dzr, true) end)
        s.last = ('hospital complex: digging at %d,%d,%d (river tap %d+%d tiles, shaft %d levels)'):format(p.o.x, p.o.y, p.o.z, p.up - 24, p.c, p.dzr + 3)
        dfhack.gui.showAnnouncement('Work begins on a hospital fed by the river.', COLOR_LIGHTCYAN, false)
        return
    end
    if s.phase == 'dig' then
        local left = dig_all(s)
        s.last = ('hospital complex: digging, %d tiles to go'):format(left)
        if left == 0 then s.phase = 'holes' end
    elseif s.phase == 'holes' then
        local left = holes(s)
        s.last = ('hospital complex: channelling the well and fishing holes, %d to go'):format(left)
        if left == 0 then s.phase = 'build' build(s) end
    elseif s.phase == 'build' then
        local n, of = furnished(s)
        s.waits = (s.waits or 0) + 1
        if s.waits % 20 == 0 then build(s) end
        s.last = ('hospital complex: furnishing, %d of %d'):format(n, of)
        -- the water may come in once the cistern hatch stands (it shuts the
        -- only way onto the water path); the rest keeps being built after
        local h = hatch(s)
        if n >= of or (h and h:getBuildStage() >= h:getMaxBuildStage()) then s.phase = 'zone' end
    elseif s.phase == 'zone' then
        zones(s)
        s.phase = 'breach'
        s.last = 'hospital complex: zoned; waiting to open the river tap'
    elseif s.phase == 'breach' then
        -- lock the cistern hatch, then breach with nobody on the water path
        local h = hatch(s)
        if h then h.door_flags.forbidden = true end
        local tiles = water_tiles(s)
        local u = unit_on(tiles)
        if u then s.last = 'hospital complex: waiting for ' .. dfhack.df2utf(dfhack.units.getReadableName(u)) .. ' to leave the water path' return end
        local L = plan_tiles(s.plan)
        local bx, by, bz = T(s.plan.o, L.breach[1], L.breach[2], L.breach[3])
        local a = attrs(bx, by, bz)
        if a and a.shape ~= Sh.WALL then
            s.phase = 'done'
            pcall(function() reqscript('dfai-projects').done(KEY) end)
            dfhack.gui.showAnnouncement('The river reaches the new hospital.', COLOR_LIGHTGREEN, true)
        else
            designate(bx, by, bz + 1, df.tile_dig_designation.Channel)
            s.last = 'hospital complex: channelling the river in'
        end
    elseif s.phase == 'done' then
        local x, y, z = T(s.plan.o, 20, 6, -2)
        local f = dfhack.maps.getTileFlags(x, y, z)
        local n, of = furnished(s)
        s.waits = (s.waits or 0) + 1
        if n < of and s.waits % 20 == 0 then build(s) end
        s.last = ('hospital complex: open, cistern water %d/7, furnished %d of %d'):format(f and f.flow_size or 0, n, of)
    end
end

local function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local ok, err = pcall(step, s)
    if not ok then s.last = 'hospital complex: error: ' .. tostring(err) end
    save(s)
end

function status() return load().last or 'hospital complex: idle' end

if dfhack_flags.module then return end
local args = {...}
local cmd = args[1]
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 600, 'ticks', tick)
    dfhack.timeout(1, 'ticks', tick)
    print('hospital complex: started')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    print('hospital complex: stopped')
elseif cmd == 'find' then
    local t0 = os.clock()
    local p, why = find_site(tonumber(args[2]) or 60)
    if not p then
        local t = {}
        for k, v in pairs(WHY) do t[#t + 1] = k .. '=' .. v end
        table.sort(t)
        print('no site: ' .. tostring(why), ('%.1fs'):format(os.clock() - t0), table.concat(t, ' '))
        return
    end
    print(('site: hall corner %d,%d,%d dir %d, tap tunnel to u=%d, river tunnel %d, river %d level(s) up, door tunnel %d (%.1fs)'):format(
        p.o.x, p.o.y, p.o.z, p.o.dir, p.up, p.c, p.dzr, p.door.len, os.clock() - t0))
    if args[3] == 'show' then
        local L = plan_tiles(p)
        local m = {}
        local function put(u, v, dz, ch) local x, y, z = T(p.o, u, v, dz) m[(z * 1000 + x) * 1000 + y] = ch end
        for _, t in ipairs(L.dig0) do put(t[1], t[2], 0, t[2] > 10 and 'W' or 'H') end
        for _, t in ipairs(L.dig1) do put(t[1], t[2], -1, 'S') end
        for _, t in ipairs(L.water) do put(t[1], t[2], t[3], t[3] == -2 and 'C' or 'X') end
        for _, t in ipairs(L.shaft) do put(t[1], t[2], t[3], 'X') end
        for _, t in ipairs(L.river) do put(t[1], t[2], t[3], 'R') end
        put(L.breach[1], L.breach[2], L.breach[3], 'B')
        for _, t in ipairs(L.diag) do put(t[1], t[2], -2, 'D') end
        for _, t in ipairs(p.door.tunnel) do m[(p.o.z * 1000 + t[1]) * 1000 + t[2]] = 'e' end
        local xs, ys = {}, {}
        for k in pairs(m) do xs[#xs + 1] = (k // 1000) % 1000 ys[#ys + 1] = k % 1000 end
        local x1, x2, y1, y2 = math.min(table.unpack(xs)) - 2, math.max(table.unpack(xs)) + 3, math.min(table.unpack(ys)) - 2, math.max(table.unpack(ys)) + 2
        for z = p.o.z + p.dzr + 1, p.o.z - 2, -1 do
            print('z=' .. z)
            for y = y1, y2 do
                local r = {}
                for x = x1, x2 do
                    local ch = m[(z * 1000 + x) * 1000 + y]
                    if not ch then
                        local a = attrs(x, y, z)
                        local f = dfhack.maps.getTileFlags(x, y, z)
                        ch = (f and f.flow_size > 0) and '~' or (a and a.shape == Sh.WALL and '#' or '.')
                    end
                    r[#r + 1] = ch
                end
                print(('%4d %s'):format(y, table.concat(r)))
            end
        end
    end
else
    print(status())
end
