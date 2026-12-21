-- dfai-deepfort: a second, deeper fort just above the first cavern that
-- holds a lake, with its hospital first (where the fort's water freezes or
-- it has none that lasts, it starts at once, at top dig priority).
--
-- User (2026-11-23): "build another deeper backup fort down at the caverns
-- level so they are closer to water and have places to go". The cavern lake
-- is water that never runs dry, and the main fort's well can be 50 levels
-- above it; injured dwarves die for want of water carried to their beds.
--
--   main fort  ...
--   main stair  S
--   deep fort   S===========   a corridor off the main stair through solid
--               |  |  |  |     rock, 3 levels above the cavern roof, with a
--             dining dorms hospital food   (dfai-build rooms) and a well
--   (rock x2)                  (dfai-wellshaft: a short shaft down into the
--   cavern air  ~ ~ ~ ~        cavern air over the lake)
--   lake        ~ ~ ~ ~
--
-- Once the fort has DEEP_POP citizens and its main stair reaches that level
-- (df-ai's mine shaft usually does). The level is found by a scan that reads
-- one level per tick (no whole-map scan in one go). Nothing is dug next to a
-- cavern: every corridor tile has rock all round, and dfai-build's rooms
-- only go into sealed rock. (set_priority is declared before designate():
-- it was a nil global there, and every pass errored before digging.)
--   dfai-deepfort start | status | find (dry run) | now
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-deepfort'
local DEEP_POP = 60
local ABOVE = 3          -- levels of rock between the halls and the cavern roof
local CORRIDOR = 24      -- tiles; rooms go on both sides
-- the hospital first: the wounded are why it's down there
local ROOMS = {'hospital', 'dining', 'dormitory', 'dormitory', 'stockpile-f'}
local LAKE = 40         -- water tiles (4/7 deep or more) that make a cavern a lake

local function load() return dfhack.persistent.getSiteData(KEY, {}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end
local function attrs(x, y, z)
    local tt = dfhack.maps.getTileType(x, y, z)
    return tt and df.tiletype.attrs[tt]
end
local Sh = df.tiletype_shape

-- solid natural rock with rock (or our own floor) all round, nothing open
-- above or below, no water, not a cavern
local function sealed_rock(x, y, z)
    if not dfhack.maps.isValidTilePos(x, y, z) then return false end
    local a = attrs(x, y, z)
    if not a or a.shape ~= Sh.WALL or a.material == df.tiletype_material.CONSTRUCTION
        or a.material == df.tiletype_material.TREE or a.material == df.tiletype_material.ROOT then return false end
    for dz = -1, 1 do for dx = -1, 1 do for dy = -1, 1 do
        local f = dfhack.maps.getTileFlags(x + dx, y + dy, z + dz)
        if not f or f.flow_size > 0 or f.outside or f.feature_local or f.feature_global or f.water_table then return false end
        local b = attrs(x + dx, y + dy, z + dz)
        -- above and below: rock, or the stair the corridor starts from
        if dz ~= 0 and b and b.shape ~= Sh.WALL and b.shape ~= Sh.STAIR_UP and b.shape ~= Sh.STAIR_DOWN and b.shape ~= Sh.STAIR_UPDOWN then return false end
    end end end
    return true
end

-- a stair column x,y from zhi down to zlo: rock all the way, rock (or open
-- fort floor on the top level) all round, nothing wet or cavern next to it
local function column_ok(x, y, zlo, zhi)
    for z = zlo, zhi do
        local a = attrs(x, y, z)
        if not a or a.shape ~= Sh.WALL or a.material == df.tiletype_material.CONSTRUCTION then return false end
        for dx = -1, 1 do for dy = -1, 1 do
            local f = dfhack.maps.getTileFlags(x + dx, y + dy, z)
            if not f or f.flow_size > 0 or f.outside or f.feature_local or f.feature_global or f.water_table then return false end
            if not (dx == 0 and dy == 0) then
                local b = attrs(x + dx, y + dy, z)
                if not b or b.shape ~= Sh.WALL then return false end
            end
        end end
    end
    -- and the level under the halls is rock too
    for dx = -1, 1 do for dy = -1, 1 do
        local f = dfhack.maps.getTileFlags(x + dx, y + dy, zlo - 1)
        if not f or f.feature_local or f.feature_global or f.flow_size > 0 then return false end
    end end
    return true
end

-- a tile inside a room df-ai has planned (corridors don't count: a stair in
-- a corridor is fine)
local function in_room(x, y, z)
    local ok, ai = pcall(require, 'plugins.df-ai')
    if not ok or not ai.planned_room_at then return false end
    local ok2, d = pcall(ai.planned_room_at, x, y, x, y, z)
    return ok2 and type(d) == 'string' and d ~= '' and not d:find('^corridor')
end

local function lowest_home()
    -- the lowest level with beds: the deep fort only goes well below it
    local lo
    for _, b in ipairs(df.global.world.buildings.other.BED or {}) do
        if not lo or b.z < lo then lo = b.z end
    end
    return lo
end

-- the level scan: from under the lowest bedroom down, the first cavern that
-- holds a lake (a dry cavern is no use to the wounded: Wetpage's first cavern
-- was dry and its only unfrozen water was the third cavern's lake, 150
-- levels down). With no lake anywhere, the first cavern. One level per tick.
local DIRS = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
local scanning = false
lake_found = false
local function scan_levels(done)
    lake_found = false
    local cit = dfhack.units.getCitizens(true)[1]
    local home = lowest_home()
    if not cit or not home then done(nil, 'no citizens or beds yet') return end
    local g = dfhack.maps.getWalkableGroup(cit.pos)
    local blocks = {}
    for _, b in ipairs(df.global.world.map.map_blocks) do
        local z = b.map_pos.z
        if z < home then blocks[z] = blocks[z] or {} table.insert(blocks[z], b) end
    end
    local z = home - 1
    local band, first   -- the cavern being scanned (top level, water seen)
    local function level()
        local cav, wet = 0, 0
        if z >= 1 then
            for _, b in ipairs(blocks[z] or {}) do
                for x = 0, 15 do for y = 0, 15 do
                    local d = b.designation[x][y]
                    if (d.feature_local or d.feature_global) and df.tiletype.attrs[b.tiletype[x][y]].shape ~= Sh.WALL then
                        cav = cav + 1
                        if d.flow_size >= 4 and not d.liquid_type then wet = wet + 1 end
                    end
                end end
            end
        end
        local pick
        if cav >= 200 then
            band = band or {top = z, water = 0}
            band.water = band.water + wet
            if band.water >= LAKE then pick = band.top end
        elseif band then
            first = first or band.top
            band = nil
        end
        if not pick and z < 1 then
            pick = first or (band and band.top)
            if not pick then done(nil, 'no cavern under the fort') return end
        end
        if pick then
            z = pick
            if band and band.water >= LAKE then lake_found = true end
            local tz = z + 1 + ABOVE
            -- the main stair (fort-walkable, not a cavern) on that level
            local stairs = {}
            for _, b in ipairs(blocks[tz] or {}) do
                for x = 0, 15 do for y = 0, 15 do
                    local d = b.designation[x][y]
                    if b.walkable[x][y] == g and g ~= 0 and not d.outside and not d.feature_local and not d.feature_global then
                        stairs[#stairs + 1] = {x = b.map_pos.x + x, y = b.map_pos.y + y}
                    end
                end end
            end
            if #stairs > 0 then done({z = tz, cavern = z, stairs = stairs}) return end
            -- no stair down there: the fort's lowest level above it, and a
            -- column of solid rock from there down to sink a stair in
            local top
            for zz = tz + 1, home do
                for _, b in ipairs(blocks[zz] or {}) do
                    for x = 0, 15 do for y = 0, 15 do
                        local d = b.designation[x][y]
                        if b.walkable[x][y] == g and g ~= 0 and not d.outside and not d.feature_local and not d.feature_global
                            and df.tiletype.attrs[b.tiletype[x][y]].shape == Sh.FLOOR then
                            top = top or {z = zz, tiles = {}}
                            table.insert(top.tiles, {x = b.map_pos.x + x, y = b.map_pos.y + y})
                        end
                    end end
                end
                if top then break end
            end
            if not top then done(nil, 'no fort level above the cavern to dig down from') return end
            -- candidates a few per tick (each checks a column of 30+ levels):
            -- straight under a floor tile, or up to 6 tiles off it through
            -- rock, reached by a short tunnel (Wetpage: every column under
            -- the cavern floor the fort stood on ran into cavern rock; a
            -- clean one was 2 tiles away)
            local i = 1
            local function try()
                for _ = 1, 3 do
                    local t = top.tiles[i]
                    if not t then done(nil, ('no solid rock to sink a stair from level %d to %d'):format(top.z, tz)) return end
                    i = i + 1
                    if not dfhack.buildings.findAtTile(xyz2pos(t.x, t.y, top.z)) and not in_room(t.x, t.y, top.z)
                        and column_ok(t.x, t.y, tz, top.z - 1) then
                        done({z = tz, cavern = z, stairs = {{x = t.x, y = t.y}}, sink = {x = t.x, y = t.y, top = top.z}})
                        return
                    end
                    for _, d in ipairs(DIRS) do
                        local path = {}
                        for k = 1, 6 do
                            local x, y = t.x + d[1] * k, t.y + d[2] * k
                            local a = attrs(x, y, top.z)
                            local f = dfhack.maps.getTileFlags(x, y, top.z)
                            if not a or a.shape ~= Sh.WALL or a.material == df.tiletype_material.CONSTRUCTION
                                or not f or f.flow_size > 0 or in_room(x, y, top.z) then break end
                            if column_ok(x, y, tz, top.z - 1) then
                                done({z = tz, cavern = z, stairs = {{x = x, y = y}}, sink = {x = x, y = y, top = top.z, path = path, rock = true}})
                                return
                            end
                            path[#path + 1] = {x, y}
                        end
                    end
                end
                dfhack.timeout(1, 'ticks', try)
            end
            try()
            return
        end
        z = z - 1
        dfhack.timeout(1, 'ticks', level)
    end
    level()
end

-- lake water (4/7+, a cavern's) somewhere under x,y within the cavern band
-- (cached per call of plan_corridor)
local function lake_under(cache, x, y, cz)
    local k = x * 1000 + y
    if cache[k] == nil then
        cache[k] = false
        for z = cz, math.max(1, cz - 15), -1 do
            local f = dfhack.maps.getTileFlags(x, y, z)
            if f and f.flow_size >= 4 and not f.liquid_type and (f.feature_local or f.feature_global) then cache[k] = true break end
        end
    end
    return cache[k]
end

-- the corridor: straight off a stair tile through sealed rock. Over a lake
-- cavern, a corridor that passes over the lake water comes first (the
-- well's shaft goes straight down from a corridor floor tile; dfai-wellshaft
-- needs a floor right above the water), then the one ending nearest the
-- lake, then the longest. Sculpturebells (109): the longest run went west,
-- away from the lake 20 tiles north, the deep fort never got its well, and
-- a wounded pump operator died of thirst in its hospital.
local function plan_corridor(site)
    local best, cache = nil, {}
    local function lake_key(st, d, n)
        if not site.cavern then return 0, 0 end
        local over, near = 0, 99
        for i = 1, n do
            local x, y = st.x + d[1] * i, st.y + d[2] * i
            if lake_under(cache, x, y, site.cavern) then over = 1 near = 0 break end
        end
        if over == 0 then
            -- the corridor's end: how far to lake water (a short tunnel or
            -- a later room may reach it); every 3rd tile in a 15-tile box
            local ex, ey = st.x + d[1] * n, st.y + d[2] * n
            for dx = -15, 15, 3 do for dy = -15, 15, 3 do
                local dd = math.abs(dx) + math.abs(dy)
                if dd < near and dfhack.maps.isValidTilePos(ex + dx, ey + dy, site.cavern) and lake_under(cache, ex + dx, ey + dy, site.cavern) then near = dd end
            end end
        end
        return over, near
    end
    for _, st in ipairs(site.stairs) do
        for _, d in ipairs(DIRS) do
            local n = 0
            while n < CORRIDOR and sealed_rock(st.x + d[1] * (n + 1), st.y + d[2] * (n + 1), site.z) do n = n + 1 end
            -- (sealed_rock wants rock all round; the stair tile itself is
            -- still rock on a sink site, which is fine)
            if n >= 12 then
                local over, near = lake_key(st, d, n)
                if not best or over > best.over or (over == best.over and (near < best.near or (near == best.near and n > best.n))) then
                    best = {x = st.x, y = st.y, z = site.z, dx = d[1], dy = d[2], n = n, over = over, near = near}
                end
            end
        end
    end
    return best
end

local function corridor_tiles(c)
    local t = {}
    for i = 1, c.n do t[#t + 1] = {c.x + c.dx * i, c.y + c.dy * i} end
    return t
end

local function dug(c)
    local n = 0
    for _, p in ipairs(corridor_tiles(c)) do
        local a = attrs(p[1], p[2], c.z)
        if a and a.shape == Sh.FLOOR then n = n + 1 end
    end
    return n
end

-- (defined further down, next to 'urgent'; declared here because designate
-- calls it: as a later 'local function' it was a nil global here and every
-- corridor mark errored with "attempt to call a nil value (global
-- 'set_priority')", which stopped the deep fort's dig)
local set_priority
local function designate(c)
    for _, p in ipairs(corridor_tiles(c)) do
        local a = attrs(p[1], p[2], c.z)
        if a and a.shape == Sh.WALL then
            local f, occ = dfhack.maps.getTileFlags(p[1], p[2], c.z)
            if f.dig == df.tile_dig_designation.No then
                f.dig = df.tile_dig_designation.Default
                dfhack.maps.getTileBlock(p[1], p[2], c.z).flags.designated = true
                set_priority(p[1], p[2], c.z)
            end
        end
    end
end

-- the fort has no water that lasts (dfai-hospital-water counts it): the deep
-- fort, with its hospital over a cavern lake, can't wait for DEEP_POP
-- (a cistern-fed or brand-new fort has lasting == 0 too: only a fort whose
-- water freezes, or that searched and found no natural water, and is big
-- enough to spare the miners)
local function thirsty_fort()
    local h = dfhack.persistent.getSiteData('dfai-hospital-water', {})
    return (h.froze or (h.lasting == 0 and h.no_natural)) and #dfhack.units.getCitizens(true) >= 20
end

-- dig priority 1 (as quickfort sets it) when the fort has no water that
-- lasts: the stair to the lake is 100 levels at Wetpage, and at the default
-- priority the few healthy miners always found a nearer dig job first
local urgent = false
set_priority = function(x, y, z)
    if not urgent then return end
    local b = dfhack.maps.getTileBlock(x, y, z)
    if not b then return end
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
-- dig jobs already made from our marks go first too
local function hurry_jobs(tiles)
    if not urgent then return end
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if tiles[j.pos.x * 1000000 + j.pos.y * 1000 + j.pos.z] then j.flags.do_now = true end
        l = l.next
    end
end

local function dig_job_at(x, y, z)
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j.pos.x == x and j.pos.y == y and j.pos.z == z and df.job_type.attrs[j.job_type].type == df.job_type_class.Digging then return true end
        l = l.next
    end
    return false
end

-- every stone tied to an unbuilt construction lies where a dwarf can walk
-- from beside the site (DF never fetches one it can't reach, and never
-- swaps it for another)
local function stone_reachable(bld, pos)
    local g = {}
    for dx = -1, 1 do for dy = -1, 1 do
        local w = dfhack.maps.getWalkableGroup(xyz2pos(pos.x + dx, pos.y + dy, pos.z))
        if w ~= 0 then g[w] = true end
    end end
    for _, j in ipairs(bld.jobs) do
        for _, r in ipairs(j.items) do
            local x, y, z = dfhack.items.getPosition(r.item)
            if x and not g[dfhack.maps.getWalkableGroup(xyz2pos(x, y, z))] then return false end
        end
    end
    return true
end

-- tell df-ai to leave our stair column, its tunnel and the corridor alone.
-- The stair head sits in a df-ai corridor (in_room lets corridors through),
-- and df-ai's room fixup floors any open tile its corridor wants as floor:
-- at Chantedink the carved stair head was covered with a constructed floor
-- (blocks) after the first 4 corridor tiles, and the deep fort, already in
-- its 'dig' phase, never looked at its stair again. Re-sent every pass
-- (df-ai keeps the list only in memory), the same hand-off dfai-wellshaft
-- uses.
local function keep_open(site)
    local okp, ai = pcall(require, 'plugins.df-ai')
    if not okp or not ai.set_keep_open then return end
    if not site then pcall(ai.set_keep_open, KEY, '') return end
    local c, k, t = site.corridor, site.sink, {}
    if k then
        for z = k.top, c.z, -1 do t[#t + 1] = ('%d,%d,%d'):format(k.x, k.y, z) end
        for _, p in ipairs(k.path or {}) do t[#t + 1] = ('%d,%d,%d'):format(p[1], p[2], k.top) end
    end
    t[#t + 1] = ('%d,%d,%d'):format(c.x, c.y, c.z)
    for _, p in ipairs(corridor_tiles(c)) do t[#t + 1] = ('%d,%d,%d'):format(p[1], p[2], c.z) end
    pcall(ai.set_keep_open, KEY, table.concat(t, ';'))
end

-- the sunk stair still goes all the way down (checked after it was dug)
local function stair_whole(site)
    local k, c = site.sink, site.corridor
    if not k then return true end
    for z = k.top, c.z, -1 do
        local a = attrs(k.x, k.y, z)
        local want = (z == k.top and Sh.STAIR_DOWN) or (z == c.z and Sh.STAIR_UP) or Sh.STAIR_UPDOWN
        if not a or a.shape ~= want then return false, z end
    end
    return true
end

local function removing(pos)
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j.job_type == df.job_type.RemoveConstruction and j.pos.x == pos.x and j.pos.y == pos.y and j.pos.z == pos.z then return true end
        l = l.next
    end
    return false
end

local function step(s)
    urgent = thirsty_fort()
    keep_open(s.site)
    local pop = #dfhack.units.getCitizens(true)
    local now = df.global.cur_year * 403200 + df.global.cur_year_tick
    -- a deep fort planned over a dry cavern: look again for one over a lake
    -- (once a game month); the new one replaces it if a lake is found
    local relook = s.site and not s.site.lake and s.site.phase ~= 'rooms' and (not s.lake_looked or now - s.lake_looked >= 33600)
    if not s.site or relook then
        if not s.site and pop < DEEP_POP and not thirsty_fort() then s.last = ('waits for %d citizens (%d now)'):format(DEEP_POP, pop) return end
        if relook then s.lake_looked = now
        else
            if s.looked and now - s.looked < 33600 then return end   -- once a game month
            s.looked = now
        end
        if scanning then return end
        scanning = true
        if not s.site then s.last = 'looking for a cavern lake under the fort' end
        scan_levels(function(site, why)
            scanning = false
            local s2 = load()
            s2.relook = nil
            if not site or why then if not s2.site then s2.last = 'no deep fort yet: ' .. tostring(why) else s2.relook = tostring(why) end save(s2) return end
            if s2.site and (not lake_found or site.cavern == s2.site.cavern) then s2.relook = ('no lake below (best cavern %d, lake %s)'):format(site.cavern, tostring(lake_found)) save(s2) return end
            local c = plan_corridor(site)
            if not c then if not s2.site then s2.last = ('no deep fort yet: no sealed rock off the stair at level %d'):format(site.z) else s2.relook = 'no corridor at level ' .. site.z end save(s2) return end
            local old = s2.site
            s2.site = {z = site.z, cavern = site.cavern, corridor = c, sink = site.sink, phase = site.sink and 'stair' or 'dig', lake = lake_found}
            s2.last = ('a deep fort is planned at level %d, %d levels above the cavern%s at %d'):format(site.z, ABOVE, lake_found and ' lake' or '', site.cavern)
            if old then
                s2.last = s2.last .. (' (moved down from level %d: that cavern is dry)'):format(old.z)
                -- the old stair's dig orders that weren't dug yet are cancelled
                local k = old.sink
                if k then
                    for zz = k.top, old.z, -1 do
                        local a = attrs(k.x, k.y, zz)
                        local f = dfhack.maps.getTileFlags(k.x, k.y, zz)
                        if a and a.shape == Sh.WALL and f and f.dig ~= df.tile_dig_designation.No then f.dig = df.tile_dig_designation.No end
                    end
                end
            end
            dfhack.gui.showAnnouncement(('The miners will dig a deep fort at level %d, %s.'):format(site.z, lake_found and 'over the cavern lake, with the hospital first' or 'by the first cavern'), COLOR_LIGHTCYAN, true)
            pcall(function() reqscript('dfai-projects').add('deepfort', 'The Deep Fort', c.x, c.y, c.z, c.x + c.dx * c.n, c.y + c.dy * c.n, c.z, true) end)
            save(s2)
        end)
        return
    end
    local site, c = s.site, s.site.corridor
    if site.phase == 'stair' then
        -- dig the stair down from the fort's lowest level, top first (each
        -- level is reached from the one above); the top tile is open floor,
        -- so it gets a down stair built, not dug
        local k = site.sink
        local DD, CT = df.tile_dig_designation, df.construction_type
        local left = 0
        local ours = {}
        for z = k.top, c.z, -1 do ours[k.x * 1000000 + k.y * 1000 + z] = true end
        -- the tunnel from the fort's floor to the stair's column
        for _, p in ipairs(k.path or {}) do
            local a = attrs(p[1], p[2], k.top)
            if a and a.shape == Sh.WALL then
                left = left + 1
                local f = dfhack.maps.getTileFlags(p[1], p[2], k.top)
                if f.dig == DD.No then f.dig = DD.Default dfhack.maps.getTileBlock(p[1], p[2], k.top).flags.designated = true set_priority(p[1], p[2], k.top) end
                ours[p[1] * 1000000 + p[2] * 1000 + k.top] = true
            end
        end
        for z = k.top, c.z, -1 do
            local a = attrs(k.x, k.y, z)
            local want = (z == k.top and Sh.STAIR_DOWN) or (z == c.z and Sh.STAIR_UP) or Sh.STAIR_UPDOWN
            -- (dug from the top down: a level is only reached from the one above)
            if a and a.shape ~= want then
                left = left + 1
                set_priority(k.x, k.y, z)   -- marks from before it got urgent too
                if z == k.top and k.rock and a.shape == Sh.WALL then
                    local f = dfhack.maps.getTileFlags(k.x, k.y, z)
                    if f.dig ~= DD.DownStair then f.dig = DD.DownStair dfhack.maps.getTileBlock(k.x, k.y, z).flags.designated = true set_priority(k.x, k.y, z) end
                elseif z == k.top then
                    local pos = xyz2pos(k.x, k.y, z)
                    local bld = dfhack.buildings.findAtTile(pos)
                    if a.shape == Sh.FLOOR and a.material ~= df.tiletype_material.CONSTRUCTION then
                        -- natural floor: carve the stair (a dig, no material).
                        -- A constructed stair needs a stone, and DF can tie
                        -- one that lies inside the shaft below: the shaft is
                        -- only reached through that stair, so nobody fetches
                        -- it (Chantedink: construction 15888's orthoclase at
                        -- level 98, the deep fort stuck at '1 of 42' for
                        -- years). An old unbuilt construction there goes.
                        if bld and bld:getType() == df.building_type.Construction and bld:getBuildStage() == 0 then
                            dfhack.buildings.deconstruct(bld)
                            bld = dfhack.buildings.findAtTile(pos)
                        end
                        local f = dfhack.maps.getTileFlags(k.x, k.y, z)
                        -- (a mark turns into a job and reads No again: never
                        -- mark it twice, or each pass stacks another job)
                        if not bld and f.dig ~= DD.DownStair and not dig_job_at(k.x, k.y, z) then
                            f.dig = DD.DownStair
                            dfhack.maps.getTileBlock(k.x, k.y, z).flags.designated = true
                        end
                        set_priority(k.x, k.y, z)
                    elseif not bld and a.material == df.tiletype_material.CONSTRUCTION and a.shape == Sh.FLOOR then
                        -- someone floored over the stair head (a constructed
                        -- floor can't take a stair): remove it, which brings
                        -- back the tile it covered (our carved stair, or the
                        -- floor to carve). Only when it covered a stair or a
                        -- floor, never a hole.
                        local con = df.construction.find(pos)
                        local orig = con and df.tiletype.attrs[con.original_tile].shape
                        if orig == Sh.STAIR_DOWN or orig == Sh.STAIR_UPDOWN or orig == Sh.FLOOR then
                            if not removing(pos) then
                                dfhack.constructions.designateRemove(pos)
                                s.reopened = (s.reopened or 0) + 1
                            end
                        end
                    elseif not bld then
                        pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = CT.DownStair, pos = pos})
                    elseif bld:getType() == df.building_type.Construction and bld:getBuildStage() == 0 and not stone_reachable(bld, pos) then
                        -- (a constructed floor can't be dug) its stone is out
                        -- of reach: drop it, the next pass orders it afresh
                        dfhack.buildings.deconstruct(bld)
                    end
                elseif a.shape == Sh.WALL then
                    local f = dfhack.maps.getTileFlags(k.x, k.y, z)
                    local how = (z == c.z) and DD.UpStair or DD.UpDownStair
                    if f.dig ~= how then f.dig = how dfhack.maps.getTileBlock(k.x, k.y, z).flags.designated = true set_priority(k.x, k.y, z) end
                end
            end
        end
        hurry_jobs(ours)
        if left > 0 then
            if urgent then pcall(dfhack.run_command_silent, 'dfai-toollabor', 'want', 'MINE', '12') end
            s.last = ('digging the stair down to the deep fort%s: %d of %d to go (level %d, over the cavern%s at %d)'):format(
                k.path and #k.path > 0 and (' (and a ' .. #k.path .. '-tile tunnel to it)') or '', left, k.top - c.z + 1 + #(k.path or {}), c.z, site.lake and ' lake' or '', site.cavern)
            return
        end
        -- (back to where it was if the stair had to be re-opened: a
        -- finished corridor must not order its rooms twice)
        site.phase, site.after = site.after or 'dig', nil
    end
    if site.phase ~= 'stair' and site.sink then
        local whole, bad = stair_whole(site)
        if not whole then
            site.after, site.phase = site.phase, 'stair'
            s.stair_broke = (s.stair_broke or 0) + 1
            s.last = ('the stair down to the deep fort is blocked at level %d: opening it again'):format(bad)
            return
        end
    end
    if site.phase == 'dig' then
        local n = dug(c)
        if n < c.n then
            designate(c)
            s.last = ('digging the deep fort corridor at level %d: %d of %d'):format(c.z, n, c.n)
            return
        end
        site.phase = 'rooms'
        -- the rooms, around the corridor's middle; then a well by it
        local mx, my = c.x + c.dx * (c.n // 2), c.y + c.dy * (c.n // 2)
        for _, k in ipairs(ROOMS) do dfhack.run_command_silent('dfai-build', 'new', k, '1', tostring(mx), tostring(my), tostring(c.z)) end
        pcall(function() reqscript('dfai-wellshaft').request_at(mx, my, c.z) end)
        s.last = ('deep fort corridor dug at level %d: rooms and a well ordered'):format(c.z)
        return
    end
    if site.phase == 'rooms' then
        local okb, b = pcall(reqscript, 'dfai-build')
        local okw, w = pcall(reqscript, 'dfai-wellshaft')
        s.last = ('deep fort at level %d: %s; %s'):format(c.z, okb and b.status() or '?', okw and w.status() or '?')
    end
end

local function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local ok, err = pcall(step, s)
    if not ok then s.last = 'error: ' .. tostring(err) end
    save(s)
end

function status()
    local s = load()
    return 'deep fort: ' .. (s.last or 'idle') .. ((s.stair_broke or 0) > 0 and ('; stair re-opened %d time(s)'):format(s.stair_broke) or '') .. (s.relook and ('; looking for a lake: ' .. s.relook) or '') .. (s.find and ('; dry run: ' .. s.find) or '')
end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
    print('deep fort: watching')
elseif cmd == 'now' then
    local s = load() s.looked = nil save(s)
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
    dfhack.timeout(1, 'ticks', tick)
    print('deep fort: checking on the next tick')
elseif cmd == 'find' then
    scan_levels(function(site, why)
        if not site then local s = load() s.find = tostring(why) save(s) return end
        local c = (not why) and plan_corridor(site)
        local msg = ('cavern at level %d, halls at level %d, %d stair tiles there; corridor %s'):format(site.cavern, site.z, #site.stairs,
            c and ('from %d,%d heading %d,%d, %d tiles'):format(c.x, c.y, c.dx, c.dy, c.n) or (why or 'none in sealed rock'))
        local s = load() s.find = msg save(s)   -- the scan ends after this command returns
    end)
elseif cmd == 'corridor' then
    -- dry run: dfai-deepfort corridor X Y Z CAVERN (a pretend stair at X,Y,Z)
    local a = {...}
    local x, y, z, cz = tonumber(a[2]), tonumber(a[3]), tonumber(a[4]), tonumber(a[5])
    if not cz then print('dfai-deepfort corridor X Y Z CAVERN') return end
    local t0 = os.clock()
    local c = plan_corridor({z = z, cavern = cz, stairs = {{x = x, y = y}}})
    print(c and ('corridor from %d,%d heading %d,%d, %d tiles; over the lake: %s; lake %d tiles from its end (%.0f ms)'):format(
        c.x, c.y, c.dx, c.dy, c.n, c.over == 1 and 'yes' or 'no', c.near, (os.clock() - t0) * 1000) or 'no corridor in sealed rock')
else
    print(status())
end
