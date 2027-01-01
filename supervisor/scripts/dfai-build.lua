-- dfai-build: dig and furnish a new room of any kind df-ai builds, on the
-- Overseer's order. Finds solid, dry rock beside a corridor near rooms of the
-- same kind, digs the room behind a doorway, then furnishes and zones it with
-- a generated quickfort blueprint (dfhack-config/blueprints/dfai-gen/). The
-- furniture comes from the fort's stock; df-ai makes more when it runs short.
--   dfai-build kinds              the menu, as JSON (for the desk)
--   dfai-build new <kind> [n]     order n rooms (they are built one at a time)
--   dfai-build new <kind> <n> <x> <y> <z>   ... around that spot (the deep fort)
--   dfai-build find <kind>        dry run: where it would go
--   dfai-build cancel             drop the queue (a room being dug is kept)
--   dfai-build status | resume
--@module = true

local repeatUtil = require('repeat-util')
local json = require('json')
local KEY = 'dfai-build'
local BP = 'dfai-gen/room.csv'
-- failed site searches before an order pinned to one spot is dropped
-- (one search per ~12000 ticks, so about a third of a game year)
local PINNED_MAX_FAILS = 8
-- storerooms and memorial halls may sit at the end of a straight tunnel of
-- up to this many tiles from the corridor: after 54 stone storerooms every
-- spot straight off a Faintbridges corridor was taken, the quarry's 55th room
-- failed its site search 17 times over ~4 game years and 16 stone orders
-- waited the whole time (run 479)
local STORE_TUNNEL = 10

-- u runs along the room's long side (0..L-1), v away from the door (0..S-1);
-- the door opens onto v=0 at the middle of the long side
local function catacomb(u, v, L, S) if (v == 0 and u ~= L // 2) or v == S - 1 then return 'n' end end
local function tables(u, v, L, S)
    if u >= 1 and u <= L - 2 and u % 2 == 1 then
        if v == 2 then return 't' end
        if v == 1 or v == 3 then return 'c' end
    end
end
local K = {
    catacomb  = {label = 'Catacomb wing', L = 9, S = 5, furn = catacomb, zone_each = 'T', near = {df.civzone_type.Tomb},
                 help = '17 coffins, each with its own tomb'},
    dormitory = {label = 'Dormitory', L = 9, S = 5, furn = function(u, v, L, S) if (v == 0 and u ~= L // 2) or v == S - 1 then return 'b' end end,
                 zone = 'D', near = {df.civzone_type.Dormitory, df.civzone_type.Bedroom}, help = '17 beds in one hall'},
    bedroom   = {label = 'Bedroom', L = 3, S = 3, furn = function(u, v) if v == 2 then return ({'f', 'b', 'h'})[u + 1] end end,
                 zone = 'b', near = {df.civzone_type.Bedroom}, help = 'a bed, a cabinet and a chest behind a door'},
    dining    = {label = 'Dining hall', L = 9, S = 5, furn = tables, zone = 'h', near = {df.civzone_type.DiningHall}, help = '4 tables, 8 chairs'},
    tavern    = {label = 'Tavern (citizens only)', L = 9, S = 5, furn = tables, zone = 'm{location=tavern allow=citizens}',
                 near = {df.civzone_type.MeetingHall, df.civzone_type.DiningHall}, help = 'tables and chairs; citizens only, so the fort keeps one public tavern'},
    temple    = {label = 'Temple', L = 9, S = 5, furn = function(u, v, L, S) if v == S - 1 and u % 2 == 0 and u > 0 and u < L - 1 then return 's' end end,
                 zone = 'm{location=temple}', near = {df.civzone_type.MeetingHall}, help = 'a hall to every god, with 3 statues'},
    hospital  = {label = 'Hospital', L = 9, S = 5, furn = function(u, v, L, S)
                     if v == S - 1 then return 'b' end
                     if v == 0 then return ({[0] = 'R', [1] = 'h', [2] = 't', [6] = 't', [7] = 'h', [8] = 'R'})[u] end end,
                 zone = 'm{location=hospital}', near = {df.civzone_type.MeetingHall}, help = '9 beds, 2 traction benches, tables and chests'},
    barracks  = {label = 'Barracks', L = 9, S = 5, furn = function(u, v, L, S)
                     if v == S - 1 then return 'b' end
                     if v == 0 and u ~= L // 2 then return (u % 2 == 0) and 'a' or 'r' end end,
                 zone = 'B', near = {df.civzone_type.Barracks}, help = '9 beds, armor stands and weapon racks'},
    pasture   = {label = 'Indoor pasture', L = 11, S = 9, soil = true, zone = 'n', near = {df.civzone_type.Pen},
                 help = 'dug in soil (cave grass only grows on soil); feeds about 12 grazers once the grass is in'},
    -- user: "another 20x20 room with a stockpile for the instruments, no
    -- containers ... make that part of the tavern zone and lets see what happens"
    music     = {label = 'Music hall (part of the public tavern)', L = 20, S = 20, pile = 'g', instruments = true, attach = 'public tavern',
                 help = 'a 20x20 hall beside the public tavern with an instruments-only stockpile, zoned into the tavern'},
    -- slabs are set by dfai-ghost-watch, one per spot (spots() below): the
    -- engraved slab of a named dwarf can't come from a blueprint
    memorial  = {label = 'Memorial hall', L = 9, S = 5, near = {df.civzone_type.Tomb}, wide = true,
                 help = 'a hall for 16 memorial slabs (set by the ghost watch), for when the cemeteries are full'},
    jail      = {label = 'Jail cell', L = 3, S = 3, furn = function(u, v) if u == 1 and v == 1 then return 'v' end end,
                 zone = 'j', near = {df.civzone_type.Dungeon}, help = 'a cell with a chain'},
}
-- Owner's tavern (Salvesneaked, region18, read from his save): ONE big open
-- room, no tables or chairs (the whole floor dances), instruments along a
-- wall (dfai-instruments places them in the public tavern), a chest of
-- goblets, booze and meal piles in two corners. df-ai orders it at 30
-- citizens and makes it the public tavern (the biggest one).
-- min_dry = 300: population_occupations.cpp update_locations asks for a
-- grand tavern while no tavern has 300 dry floor tiles; a built one under
-- that must not count here either, or C++ keeps asking for it, `ensure`
-- answers "already built" and the rented rooms are never ordered
K.grand_tavern = {label = 'Grand tavern (public)', L = 28, S = 16, max_built = 1, min_dry = 300,
    furn = function(u, v, L, S) if u == L - 1 and v == S // 2 then return 'h' end end,
    places = function(L, S) return {
        {L - 7, 0, L - 1, 2, 'f{name="tavern booze"}:=booze'},
        {L - 7, S - 3, L - 1, S - 1, 'f{name="tavern meals"}:=preparedmeals'}} end,
    zone = 'm{location=tavern}', near = {df.civzone_type.MeetingHall, df.civzone_type.DiningHall},
    help = "the owner's tavern: a 28x16 open dance floor, goblet chest, booze and meal corners; becomes the public tavern"}
-- ...and its rented rooms: the owner's rooms.csv stamp (14 rooms of 6x1 off a
-- 2-wide hall, each a door, chest, cabinet and bed), one Dormitory zone
-- joined to the public tavern. u: room 0-5, door 6, hall 7-8, door 9, room
-- 10-15; rooms on the odd rows, solid rock between them.
K.rented_rooms = {label = 'Rented rooms (part of the public tavern)', L = 16, S = 14, max_built = 1,
    dig = function(u, v) return u == 7 or u == 8 or v % 2 == 1 end,
    furn = function(u, v) if v % 2 == 1 then return ({[0] = 'b', [3] = 'f', [4] = 'h', [6] = 'd', [9] = 'd', [11] = 'h', [12] = 'f', [15] = 'b'})[u] end end,
    attach = 'public tavern', attach_zone = 'D',
    help = "14 rented rooms off a 2-wide hall (the owner's rooms.csv), zoned into the public tavern"}
local WORKSHOPS = {wc = "Carpenter's", wm = "Mason's", wr = "Craftsdwarf's", wf = "Metalsmith's forge", wj = "Jeweler's", wb = "Bowyer's",
    wt = "Mechanic's", wl = 'Still', wz = 'Kitchen', wu = "Butcher's", wn = "Tanner's", we = 'Leather works', wk = "Clothier's",
    wo = 'Loom', wh = 'Fishery', ww = "Farmer's", wy = 'Ashery', wd = "Dyer's", wS = "Soap maker's", wq = 'Quern',
    ws = 'Siege workshop', es = 'Smelter', ew = 'Wood furnace', eg = 'Glass furnace', ek = 'Kiln'}
for k, name in pairs(WORKSHOPS) do
    local plain = name:find("'s") ~= nil   -- "Carpenter's" -> "Carpenter's workshop"; "Kiln" stays
    K['workshop-' .. k] = {label = plain and (name .. ' workshop'):gsub(' forge workshop$', ' forge') or name,
        L = 5, S = 5, workshop = k, group = 'Workshops', help = 'in its own 5x5 room'}
end
local PILES = {f = 'Food', s = 'Stone', w = 'Wood', g = 'Finished goods', b = 'Bars and blocks', e = 'Gems', h = 'Cloth',
    l = 'Leather', p = 'Weapons', d = 'Armor', u = 'Furniture', z = 'Ammo', a = 'Animals', c = 'Corpses'}
for k, name in pairs(PILES) do
    K['stockpile-' .. k] = {label = name .. ' storeroom', L = 9, S = 5, pile = k, group = 'Storerooms', help = 'a 5x9 stockpile room'}
end
-- owner (RALPH Q15): "make a stockpile for empty barrels and it will take
-- care of itself". Drinks are drunk straight from the barrel, so a tavern's
-- booze pile fills with empties once every furniture pile is full (Chantedink
-- 244: 12 barrel-taking piles, 23 free tiles, 33 empties on a 5-tile booze
-- pile). df-ai's barrel_overflow orders this room (`ensure barrels`) when its
-- plan has no furniture storeroom left to dig. Empty large pots clog the
-- booze pile the same way (run 158: 29 on Chantedink's 5-tile tavern pile
-- once the barrels had left), so it takes empty pots too (FOOD_STORAGE).
-- A guild whose profession has no hall at the site petitions every few game
-- days, and df-ai rejects each one once its plan has no guildhall slot left
-- ("no remaining space for buildings of this type"): Faintbridges' PLANTER,
-- CRAFTSMAN and DOCTOR guilds made 272 of the last 400 agreements in the
-- world (run 513) and never got a hall. The guild check below orders one of
-- these per profession (w.prof, queued as "guildhall:PROFESSION"); a
-- guildhall is where its members meet and hold demonstrations.
K.guildhall = {label = 'Guildhall', L = 9, S = 5, furn = tables, max_built = 6, desk = false, needs_prof = true,
    zone = function(w) return ('m{location=guildhall profession=%s}'):format(tostring(w.prof or 'none'):lower()) end,
    near = {df.civzone_type.MeetingHall}, value_level = true,
    help = 'a meeting hall for a guild with no hall (ordered by the guild check)'}
K.barrels = {label = 'Empty barrel storeroom', L = 9, S = 5, pile = 'u', barrels = true, group = 'Storerooms',
    max_built = 4, help = 'a 5x9 furniture stockpile that takes empty barrels and large pots only'}
-- A stone storeroom dug INTO flux rock (dolomite, limestone, marble, chalk,
-- calcite): each dug stone tile leaves a boulder 1 time in 4 (wiki Mining),
-- so a 5x9 room that is 60%+ flux brings ~7-11 flux boulders for pig iron and
-- steel. df-ai mines only flux VEINS, and drops every vein it can't reach
-- (Faintbridges 195: 7 calcite veins, none reachable, flux 2 of the 5 the
-- steel orders want, while 3000+ dolomite layer faces touched fort floor;
-- ralph run 541). dfai-standing-orders orders it while a flux gate is held.
K['stockpile-flux'] = {label = 'Flux stone storeroom', L = 9, S = 5, pile = 's', group = 'Storerooms', mat_class = 'FLUX',
    max_built = 6, help = 'a 5x9 stone stockpile dug into flux rock (its boulders feed pig iron and steel)'}
MAT_SHARE = 0.6   -- share of a mat_class room's tiles that must be that rock

local function load() return dfhack.persistent.getSiteData(KEY, {queue = {}, built = {}}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end
local function project(fn, ...)
    local a = {...}
    pcall(function() reqscript('dfai-projects')[fn](table.unpack(a)) end)
end
local function attrs(x, y, z)
    local tt = dfhack.maps.getTileType(x, y, z)
    return tt and df.tiletype.attrs[tt]
end
local function is_wall(x, y, z)
    local a = attrs(x, y, z)
    return a and a.shape == df.tiletype_shape.WALL and a.material ~= df.tiletype_material.CONSTRUCTION
        and a.material ~= df.tiletype_material.TREE and a.material ~= df.tiletype_material.ROOT
end
local function is_floor(x, y, z)
    local a = attrs(x, y, z)
    return a and a.shape == df.tiletype_shape.FLOOR
end
-- roof_ok: the level above may be the surface (soil lies just under it: an
-- indoor pasture one level down keeps the ground above as its roof, and the
-- "nothing open above" rule below still holds)
local function safe(x, y, z, roof_ok)
    if not dfhack.maps.isValidTilePos(x, y, z) or not is_wall(x, y, z) then return false end
    for dz = -1, 1 do for dx = -1, 1 do for dy = -1, 1 do
        local f = dfhack.maps.getTileFlags(x + dx, y + dy, z + dz)
        if not f then return false end
        if f.flow_size > 0 or f.water_table or f.feature_global or f.feature_local then return false end
        if f.outside and not (roof_ok and dz == 1) then return false end
        local a = attrs(x + dx, y + dy, z + dz)
        if a and dz ~= 0 and a.shape == df.tiletype_shape.EMPTY then return false end
    end end end
    return true
end


-- designate a tile for digging with a priority (quickfort's own designation of
-- the doorway didn't stick: the corridor walls are smoothed, and something
-- clears it); the room behind it stays hidden until the doorway is open
local function designate(x, y, z, prio, keep_flag)
    local f = dfhack.maps.getTileFlags(x, y, z)
    local b = dfhack.maps.getTileBlock(x, y, z)
    if not f or not b then return end
    if not keep_flag then f.dig = df.tile_dig_designation.Default end
    local ev
    for _, v in ipairs(b.block_events) do
        if v:getType() == df.block_square_event_type.designation_priority then ev = v break end
    end
    if not ev then
        b.block_events:insert('#', {new = df.block_square_event_designation_priorityst})
        ev = b.block_events[#b.block_events - 1]
    end
    ev.priority[x % 16][y % 16] = prio or 2000
    if not keep_flag then b.flags.designated = true end
end
-- (a designated tile becomes a Dig job and its flag clears: only re-mark
-- tiles with neither, or every check piles up another job)
local to_dig_fwd
local function keep_digging(w)
    local x1, y1, x2, y2 = table.unpack(w.box)
    local jobs = {}
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j.job_type == df.job_type.Dig and j.pos.z == w.z then jobs[j.pos.x * 10000 + j.pos.y] = true end
        l = l.next
    end
    local function want(x, y)
        if is_floor(x, y, w.z) then return end
        if not jobs[x * 10000 + y] and dfhack.maps.getTileFlags(x, y, w.z).dig == df.tile_dig_designation.No then
            designate(x, y, w.z, 2000)
        elseif jobs[x * 10000 + y] then
            -- already a job (quickfort's mark): stamp the priority only, so
            -- dfai-digboost knows this dig was ordered and takes it first
            designate(x, y, w.z, 2000, true)
        end
    end
    want(w.door[1], w.door[2])
    for _, c in ipairs(w.tunnel or {}) do want(c[1], c[2]) end
    for x = x1, x2 do for y = y1, y2 do if to_dig_fwd(w, x, y) then want(x, y) end end end
end
local DIRS = {{0, -1}, {0, 1}, {-1, 0}, {1, 0}}
-- a room of L x S behind a door at corridor tile f + d
local function room_of(fx, fy, z, d, L, S, t)
    local dx, dy = d[1], d[2]
    t = t or 1
    local doorx, doory = fx + dx * t, fy + dy * t
    local x1, y1, x2, y2
    if dy ~= 0 then
        x1, x2 = doorx - (L // 2), doorx - (L // 2) + L - 1
        if dy < 0 then y2 = doory - 1 y1 = y2 - S + 1 else y1 = doory + 1 y2 = y1 + S - 1 end
    else
        y1, y2 = doory - (L // 2), doory - (L // 2) + L - 1
        if dx < 0 then x2 = doorx - 1 x1 = x2 - S + 1 else x1 = doorx + 1 x2 = x1 + S - 1 end
    end
    local tunnel = {}
    for i = 1, t - 1 do tunnel[#tunnel + 1] = {fx + dx * i, fy + dy * i} end
    return {door = {doorx, doory}, box = {x1, y1, x2, y2}, z = z, d = d, L = L, S = S, tunnel = tunnel}
end
-- room-local (u, v) of a map tile
local function uv(w, x, y)
    local x1, y1, x2, y2 = table.unpack(w.box)
    local dx, dy = w.d[1], w.d[2]
    if dy ~= 0 then return x - x1, dy > 0 and (y - y1) or (y2 - y) end
    return y - y1, dx > 0 and (x - x1) or (x2 - x)
end
local function xy(w, u, v)
    local x1, y1, x2, y2 = table.unpack(w.box)
    local dx, dy = w.d[1], w.d[2]
    if dy ~= 0 then return x1 + u, dy > 0 and (y1 + v) or (y2 - v) end
    return dx > 0 and (x1 + v) or (x2 - v), y1 + u
end
-- a room tile that is dug (rooms with inner walls say which: kind.dig)
local function to_dig(w, x, y)
    local kind = K[w.kind or ''] or w.kind_def
    if not kind or not kind.dig then return true end
    local u, v = uv(w, x, y)
    return kind.dig(u, v, w.L, w.S)
end
to_dig_fwd = to_dig
local function is_soil(x, y, z)
    local a = attrs(x, y, z)
    return a and a.material == df.tiletype_material.SOIL
end
-- the memorial halls' slab spots (as a catacomb's coffins: the back wall
-- and the door wall, not the doorway): {x, y, z}
function memorial_spots()
    local out = {}
    for _, r in ipairs(load().built or {}) do
        if r.kind == 'memorial' and r.box and r.d then
            local x1, y1, x2, y2 = table.unpack(r.box)
            for x = x1, x2 do for y = y1, y2 do
                local u, v = uv(r, x, y)
                local L, S = (r.d[2] ~= 0) and (x2 - x1 + 1) or (y2 - y1 + 1), (r.d[2] ~= 0) and (y2 - y1 + 1) or (x2 - x1 + 1)
                if catacomb(u, v, L, S) then out[#out + 1] = {x, y, r.z} end
            end end
        end
    end
    return out
end
-- a hall of that kind on order or being dug
function pending(kname)
    local s = load()
    if s.current and s.current.kind == kname then return true end
    for _, q in ipairs(s.queue or {}) do
        local k = tostring(q):match('^([^@]+)')
        if k == kname or (k and k:match('^([^:]+)') == kname) then return true end
    end
    return false
end
-- a hall of that kind with a site, being dug or furnished now (an order
-- still looking for a site digs nothing)
function digging(kname)
    local c = load().current
    return c ~= nil and c.kind == kname
end
local ok_plugin, DFAI = pcall(require, 'plugins.df-ai')
-- a df-ai planned room (dug or not) on this ground, or nil
function planned_room_at(x1, y1, x2, y2, z)
    if not ok_plugin or not DFAI.planned_room_at then return nil end
    local ok, d = pcall(DFAI.planned_room_at, x1, y1, x2, y2, z)
    if ok and d and d ~= '' then return d end
end
-- the geo layer's stone at a tile (any tile: floors keep their layer index)
function layer_mat_at(x, y, z)
    local b = dfhack.maps.getTileBlock(x, y, z)
    if not b then return nil end
    local d = b.designation[x % 16][y % 16]
    local rx, ry = dfhack.maps.getTileBiomeRgn(xyz2pos(x, y, z))
    local rb = rx and dfhack.maps.getRegionBiome(rx, ry)
    local gb = rb and df.world_geo_biome.find(rb.geo_index)
    local l = gb and gb.layers[d.geolayer_index]
    return l and l.mat_index
end
-- the inorganic a natural rock tile is made of: a vein/cluster's mineral
-- (block mineral events, the last one covering the tile) or the geo layer's
-- stone; nil for soil, constructions and anything else
function rock_mat_at(x, y, z)
    local a = attrs(x, y, z)
    if not a then return nil end
    local b = dfhack.maps.getTileBlock(x, y, z)
    if not b then return nil end
    if a.material == df.tiletype_material.MINERAL then
        local m
        for _, ev in ipairs(b.block_events) do
            if ev:getType() == df.block_square_event_type.mineral
                    and (ev.tile_bitmask.bits[y % 16] & (1 << (x % 16))) ~= 0 then
                m = ev.inorganic_mat
            end
        end
        return m
    elseif a.material == df.tiletype_material.STONE then
        return layer_mat_at(x, y, z)
    end
end
local cls_cache = {}
function mat_in_class(mx, cls)
    if not mx or mx < 0 then return false end
    local k = cls .. ':' .. mx
    if cls_cache[k] == nil then
        local ino = df.global.world.raws.inorganics.all[mx]
        local hit = false
        if ino then
            for _, c in ipairs(ino.material.reaction_class) do if c.value == cls then hit = true break end end
        end
        cls_cache[k] = hit
    end
    return cls_cache[k]
end
local function fits(fx, fy, z, d, L, S, soil, t, mcls)
    local w = room_of(fx, fy, z, d, L, S, t)
    if not safe(w.door[1], w.door[2], z, soil) then return nil end
    for _, c in ipairs(w.tunnel) do if not safe(c[1], c[2], z, soil) then return nil end end
    -- a tunnel through rock must not open into anything beside it (only its
    -- two ends touch floor): rock on both sides of every tunnel tile
    if not soil and #w.tunnel > 0 then
        local sx, sy = (d[2] ~= 0) and 1 or 0, (d[1] ~= 0) and 1 or 0
        for _, c in ipairs(w.tunnel) do
            if not is_wall(c[1] + sx, c[2] + sy, z) or not is_wall(c[1] - sx, c[2] - sy, z) then return nil end
        end
    end
    local x1, y1, x2, y2 = table.unpack(w.box)
    -- cheap pass first (walls all round, enough soil); the 27-tile safety
    -- check per tile only for rooms that pass it (a pasture search over
    -- every corridor froze the game for 36 seconds)
    local sn = 0
    for x = x1 - 1, x2 + 1 do for y = y1 - 1, y2 + 1 do
        if not (x == w.door[1] and y == w.door[2]) and not is_wall(x, y, z) then return nil end
        if soil and x >= x1 and x <= x2 and y >= y1 and y <= y2 and is_soil(x, y, z) then sn = sn + 1 end
    end end
    if soil and sn < L * S * 0.7 then return nil end
    -- a room dug for its rock (the flux quarry): most of it that rock
    if mcls then
        local mn = 0
        for x = x1, x2 do for y = y1, y2 do
            if mat_in_class(rock_mat_at(x, y, z), mcls) then mn = mn + 1 end
        end end
        if mn < L * S * MAT_SHARE then return nil end
        w.mat_n = mn
    end
    -- never on ground df-ai has planned for a room, dug or not
    if planned_room_at(x1, y1, x2, y2, z) then return nil end
    for _, c in ipairs(w.tunnel) do if planned_room_at(c[1], c[2], c[1], c[2], z) then return nil end end
    -- nor on ground another script picked and is still digging (a catacomb
    -- wing and a stone storeroom once took the same box): room + wall ring
    do
        local okP, PLAN = pcall(reqscript, 'dfai-plan')
        if okP and PLAN.claimed_at then
            if PLAN.claimed_at(x1 - 1, y1 - 1, x2 + 1, y2 + 1, z, KEY) then return nil end
            for _, c in ipairs(w.tunnel) do if PLAN.claimed_at(c[1] - 1, c[2] - 1, c[1] + 1, c[2] + 1, z, KEY) then return nil end end
        end
    end
    for x = x1, x2 do for y = y1, y2 do
        do
            if not safe(x, y, z, soil) then return nil end
            -- never on another room's ground: a music hall was laid over the
            -- hospital's (still undug) zone, its well shaft and all
            local zs = dfhack.buildings.findCivzonesAt(xyz2pos(x, y, z))
            if zs and #zs > 0 then return nil end
            if soil and is_soil(x, y, z) then w.soil_n = (w.soil_n or 0) + 1 end
        end
    end end
    -- grass only grows on soil, and soil underground is ragged: most of it will do
    if soil and (w.soil_n or 0) < L * S * 0.7 then return nil end
    return w
end

-- where to look: around rooms of the same kind, else around the fort's busiest levels
-- the fort's public tavern (visitors allowed): the location and its zones
function public_tavern()
    local site = dfhack.world.getCurrentSite()
    if not site then return end
    for _, b in ipairs(site.buildings) do
        if b:getType() == df.abstract_building_type.INN_TAVERN and b.flags.VISITORS_ALLOWED then
            local zones = {}
            for _, id in ipairs(b.contents.building_ids) do
                local z = df.building.find(id)
                if z then zones[#zones + 1] = z end
            end
            if #zones > 0 then return b, zones end
        end
    end
end

-- The fort's value level: the level with the most constructed walls of a
-- precious material (df-ai's Plan::build_value_wall puts its platinum wall
-- on the level holding most noble rooms, temples and guildhalls, and
-- attach_value_walls adds that wall to every such zone on the level). A
-- guildhall dug there starts at the grand tier; one dug a level off stays
-- at tier 1 for good, and df-ai rejects the guild's grand-hall petitions
-- (Faintbridges run 533: halls #14-16 on z162 at ~2770 value, ~1 rejected
-- tier-2 petition a game month, while #0/#17 on z160 stand at tier 2).
-- Same test as the C++ (material value >= 30). Cheap: the construction
-- list, not the map (~1650 entries, 7 ms).
function value_level()
    local per, sx, sy = {}, {}, {}
    for _, c in ipairs(df.construction.get_vector()) do
        local tt = dfhack.maps.getTileType(c.pos)
        if tt and df.tiletype.attrs[tt].shape == df.tiletype_shape.WALL then
            local mi = dfhack.matinfo.decode(c.mat_type, c.mat_index)
            if mi and mi.material and mi.material.material_value >= 30 then
                local z = c.pos.z
                per[z], sx[z], sy[z] = (per[z] or 0) + 1, (sx[z] or 0) + c.pos.x, (sy[z] or 0) + c.pos.y
            end
        end
    end
    local best
    for z, n in pairs(per) do if n >= 10 and (not best or n > per[best]) then best = z end end
    if not best then return nil end
    return {z = best, n = per[best], x = sx[best] // per[best], y = sy[best] // per[best]}
end

local function anchors(kind)
    if kind.attach then
        local _, zones = public_tavern()
        local out = {}
        for _, z in ipairs(zones or {}) do out[#out + 1] = {z = z.z, n = 1, x = (z.x1 + z.x2) // 2, y = (z.y1 + z.y2) // 2} end
        return out
    end
    local want = {}
    for _, t in ipairs(kind.near or {}) do want[t] = true end
    local by = {}
    for _, z in ipairs(df.global.world.buildings.other.ACTIVITY_ZONE) do
        if not next(want) or want[z.type] then
            local k = z.z
            by[k] = by[k] or {z = k, n = 0, x = 0, y = 0}
            by[k].n, by[k].x, by[k].y = by[k].n + 1, by[k].x + (z.x1 + z.x2) // 2, by[k].y + (z.y1 + z.y2) // 2
        end
    end
    if not next(by) and next(want) then return anchors({value_level = kind.value_level}) end
    local out = {}
    for _, a in pairs(by) do out[#out + 1] = {z = a.z, n = a.n, x = a.x // a.n, y = a.y // a.n} end
    table.sort(out, function(a, b) return a.n > b.n end)
    if kind.value_level then
        local V = value_level()
        if V then
            for i = #out, 1, -1 do if out[i].z == V.z then table.remove(out, i) end end
            table.insert(out, 1, V)
        end
    end
    return out
end
-- soil rooms: fort corridors that border soil-rich ground, on the levels
-- around the given ones (Channelevened's soil lay west of the fort, out of
-- reach of a search around its surface pens). Cheap: one pass per level over
-- 16x16 blocks.
local function soil_anchors(levels)
    local cit = dfhack.units.getCitizens(true)[1]
    local fg = cit and dfhack.maps.getWalkableGroup(cit.pos) or 0
    local out = {}
    for z in pairs(levels) do
        local soil, fort = {}, {}
        for _, b in ipairs(df.global.world.map.map_blocks) do
            if b.map_pos.z == z then
                local s, f, fx, fy = 0, 0, 0, 0
                for x = 0, 15 do for y = 0, 15 do
                    local a = df.tiletype.attrs[b.tiletype[x][y]]
                    local d = b.designation[x][y]
                    if a.shape == df.tiletype_shape.WALL and a.material == df.tiletype_material.SOIL and not d.water_table then s = s + 1 end
                    if a.shape == df.tiletype_shape.FLOOR and b.walkable[x][y] == fg and fg ~= 0 and not d.outside then
                        f, fx, fy = f + 1, fx + x, fy + y
                    end
                end end
                local k = (b.map_pos.x // 16) * 1000 + b.map_pos.y // 16
                soil[k] = s
                if f > 0 then fort[k] = {x = b.map_pos.x + fx // f, y = b.map_pos.y + fy // f} end
            end
        end
        for k, c in pairs(fort) do
            local bx, by = k // 1000, k % 1000
            local near = 0
            for dx = -2, 2 do for dy = -2, 2 do near = near + (soil[(bx + dx) * 1000 + (by + dy)] or 0) end end
            if near > 300 then out[#out + 1] = {z = z, n = near, x = c.x, y = c.y} end
        end
    end
    table.sort(out, function(a, b) return a.n > b.n end)
    return out
end

-- where to look for a kind of room, nearest first
local function site_anchors(kind)
    local list = anchors(kind)
    if kind.soil then
        -- soil is a thin layer: try the levels around each anchor too, and
        -- then the fort's corridors beside soil-rich ground on those levels
        local more, levels = {}, {}
        for i, A in ipairs(list) do
            if i > 2 then break end
            for dz = -2, 2 do
                more[#more + 1] = {z = A.z + dz, n = A.n, x = A.x, y = A.y}
                levels[A.z + dz] = true
            end
        end
        -- rooms of the same kind first (a new pasture beside the last one),
        -- then a few soil-rich spots: the soil list alone filled every slot
        -- and the second batch of pastures found no site
        list = {}
        for _, A in ipairs(more) do list[#list + 1] = A end
        local sa = soil_anchors(levels)
        for i = 1, math.min(#sa, 8) do list[#list + 1] = sa[i] end
    end
    -- storerooms (the stone quarry above all) may go on any of the fort's
    -- room levels: after 39 stone storerooms the 6 busiest levels had no
    -- 5x9 site left and the quarry order waited 3+ game months with 16 stone
    -- orders held (run 250). Levels far from the busiest one (deep outposts)
    -- stay out: haulers would walk the stone up from there.
    -- Memorial halls too (`wide`): after 24 of them the tomb levels were
    -- full, the order searched the same 6 areas forever, and while it stood
    -- the stone quarry waited on it (run 255).
    local cap = kind.soil and 16 or ((kind.group == 'Storerooms' or kind.wide) and 16 or 6)
    local top = list[1] and list[1].z
    local out = {}
    for i, A in ipairs(list) do
        if #out >= cap then break end
        if i <= 6 or kind.soil or (top and math.abs(A.z - top) <= 12) then
            out[#out + 1] = {x = A.x, y = A.y, z = A.z}
        end
    end
    -- storerooms and memorial halls: the rest of the busiest levels too,
    -- after the areas above. Each area is a 61x61 box round a level's
    -- centre of rooms, so on a 96x96 map the rock beyond it was never
    -- searched: after 84 stone storerooms Faintbridges' quarry order failed
    -- 10 searches over ~1.4 game years with 16 stone orders (coffins and
    -- slabs among them) waiting, while 2000-4800 rock tiles per busy level
    -- lay outside those boxes (run 523). Four more areas per level, one
    -- searched per check like the others.
    if kind.group == 'Storerooms' or kind.wide then
        local m = df.global.world.map
        local lo_x, hi_x = 30, math.max(30, m.x_count - 31)
        local lo_y, hi_y = 30, math.max(30, m.y_count - 31)
        local n = #out
        for i = 1, math.min(n, 6) do
            local A = out[i]
            for _, o in ipairs({{-1, -1}, {1, -1}, {-1, 1}, {1, 1}}) do
                local x = math.max(lo_x, math.min(hi_x, A.x + o[1] * 32))
                local y = math.max(lo_y, math.min(hi_y, A.y + o[2] * 32))
                if math.abs(x - A.x) > 15 or math.abs(y - A.y) > 15 then
                    out[#out + 1] = {x = x, y = y, z = A.z}
                end
            end
        end
    end
    -- rooms dug for their rock: only areas where that rock is, most first
    -- (the geo layer under a 5x5 grid of points 6 tiles apart; layers run
    -- across whole levels, so this is cheap and close enough to rank by)
    if kind.mat_class then
        local scored = {}
        for i, A in ipairs(out) do
            local n = 0
            for ox = -2, 2 do for oy = -2, 2 do
                local x, y = A.x + ox * 6, A.y + oy * 6
                if dfhack.maps.isValidTilePos(x, y, A.z) and mat_in_class(layer_mat_at(x, y, A.z), kind.mat_class) then n = n + 1 end
            end end
            if n > 0 then scored[#scored + 1] = {A = A, n = n, i = i} end
        end
        table.sort(scored, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.i < b.i end)
        out = {}
        for _, s in ipairs(scored) do out[#out + 1] = s.A end
    end
    return out
end

-- the longest tunnel a room of this kind may sit behind
function tunnel_max(kind)
    if kind.soil then return 30 end
    if kind.group == 'Storerooms' or kind.wide then return STORE_TUNNEL end
    return 1
end

-- the best site around one anchor, or nil. pinned: an order pinned to one
-- spot ("kind@x,y,z") may also leave from a STAIR tile: the spot is often a
-- well at the foot of a stair shaft with no corridor floor anywhere near
-- (Faintbridges' 4 shaft wells at 42,31 z120-123: 4 hospitals ordered beside
-- them by dfai-hospital-water, each dropped after 8 searches found no floor)
local function corridor_at(x, y, z, pinned)
    if is_floor(x, y, z) then return true end
    if not pinned then return false end
    local a = attrs(x, y, z)
    return a and (a.shape == df.tiletype_shape.STAIR_UP or a.shape == df.tiletype_shape.STAIR_DOWN
        or a.shape == df.tiletype_shape.STAIR_UPDOWN)
end
local function search_anchor(kind, A, pinned)
    local cit = dfhack.units.getCitizens(true)[1]
    local best, bd
    local R = kind.soil and 24 or 30
    for x = A.x - R, A.x + R do for y = A.y - R, A.y + R do
        if corridor_at(x, y, A.z, pinned) and not dfhack.buildings.findAtTile(xyz2pos(x, y, A.z))
            and (not cit or dfhack.maps.canWalkBetween(cit.pos, xyz2pos(x, y, A.z))) then
            for _, d in ipairs(DIRS) do
                -- straight off the corridor; soil rooms may sit at the end of a
                -- tunnel (up to 30: the soil near a fort is often patchy, and
                -- grass only grows on soil)
                for t = 1, tunnel_max(kind) do
                    local w = fits(x, y, A.z, d, kind.L, kind.S, kind.soil, t, kind.mat_class)
                    if w then
                        local dist = (x - A.x) ^ 2 + (y - A.y) ^ 2 + t * t * 4
                        if not bd or dist < bd then best, bd = w, dist end
                        break
                    end
                    if not safe(x + d[1] * t, y + d[2] * t, A.z, kind.soil) then break end
                end
            end
        end
    end end
    return best
end

-- all at once (the dry run, 'find')
local function find_site(kind)
    for _, A in ipairs(site_anchors(kind)) do
        local w = search_anchor(kind, A)
        if w then return w end
    end
end

-- the furniture cells of a room: {x, y, key}
local function furniture(kind, w)
    local out = {}
    local x1, y1, x2, y2 = table.unpack(w.box)
    if kind.furn then
        for x = x1, x2 do for y = y1, y2 do
            local u, v = uv(w, x, y)
            local k = kind.furn(u, v, w.L, w.S)
            if k then out[#out + 1] = {x, y, k} end
        end end
    elseif kind.workshop then
        out[#out + 1] = {x1 + 1, y1 + 1, kind.workshop .. '(3x3)', big = true}
    end
    return out
end
local function write_bp(kind, w)
    local x1, y1, x2, y2 = table.unpack(w.box)
    local gx1, gy1 = math.min(x1, w.door[1]), math.min(y1, w.door[2])
    local gx2, gy2 = math.max(x2, w.door[1]), math.max(y2, w.door[2])
    local cells = {}
    for _, c in ipairs(furniture(kind, w)) do cells[c[1] * 10000 + c[2]] = c[3] end
    local function grid(fn)
        local rows = {}
        for y = gy1, gy2 do
            local r = {}
            for x = gx1, gx2 do r[#r + 1] = fn(x, y) or '' end
            rows[#rows + 1] = table.concat(r, ',')
        end
        return table.concat(rows, '\n')
    end
    for _, c in ipairs(w.tunnel or {}) do
        gx1, gy1, gx2, gy2 = math.min(gx1, c[1]), math.min(gy1, c[2]), math.max(gx2, c[1]), math.max(gy2, c[2])
    end
    local tun = {}
    for _, c in ipairs(w.tunnel or {}) do tun[c[1] * 10000 + c[2]] = true end
    local inroom = function(x, y)
        if x >= x1 and x <= x2 and y >= y1 and y <= y2 then return not kind.dig or kind.dig(uv(w, x, y)) end
        return tun[x * 10000 + y]
    end
    local body = '#dig label(dig) start(1;1)\n' .. grid(function(x, y) if (x == w.door[1] and y == w.door[2]) or inroom(x, y) then return 'd' end end)
        .. '\n#build label(build) start(1;1)\n' .. grid(function(x, y)
            if x == w.door[1] and y == w.door[2] then return 'd' end
            return cells[x * 10000 + y] end)
    if kind.zone then
        body = body .. '\n#zone label(zone) start(1;1)\n' .. grid(function(x, y)
            if x == x1 and y == y1 then
                local zs = type(kind.zone) == 'function' and kind.zone(w) or kind.zone
                return ('%s(%dx%d)'):format(zs, x2 - x1 + 1, y2 - y1 + 1) end end)
    elseif kind.zone_each then
        body = body .. '\n#zone label(zone) start(1;1)\n' .. grid(function(x, y) if cells[x * 10000 + y] then return kind.zone_each end end)
    end
    if kind.pile then
        body = body .. '\n#place label(place) start(1;1)\n' .. grid(function(x, y)
            if x == x1 and y == y1 then return ('%s(%dx%d)'):format(kind.pile, x2 - x1 + 1, y2 - y1 + 1) end end)
    elseif kind.places then
        local at = {}
        for _, p in ipairs(kind.places(w.L, w.S)) do
            local ax, ay = xy(w, p[1], p[2])
            local bx, by = xy(w, p[3], p[4])
            at[math.min(ax, bx) * 10000 + math.min(ay, by)] = ('%s(%dx%d)'):format(p[5], math.abs(bx - ax) + 1, math.abs(by - ay) + 1)
        end
        body = body .. '\n#place label(place) start(1;1)\n' .. grid(function(x, y) return at[x * 10000 + y] end)
    end
    local dir = dfhack.getDFPath() .. '/dfhack-config/blueprints/dfai-gen'
    dfhack.filesystem.mkdir_recursive(dir)
    local f = io.open(dir .. '/room.csv', 'w')
    f:write(body .. '\n')
    f:close()
    return gx1, gy1
end
local function qf(kind, w, label, dry)
    local gx, gy = write_bp(kind, w)
    local args = {'quickfort', 'run', BP, '-n', '/' .. label, '-c', ('%d,%d,%d'):format(gx, gy, w.z)}
    if dry then args[#args + 1] = '--dry-run' end
    return dfhack.run_command_silent(table.unpack(args))
end
-- the room's own buildings
local function at_box(w, want)
    local x1, y1, x2, y2 = table.unpack(w.box)
    for _, b in ipairs(df.global.world.buildings.all) do
        if b.z == w.z and want(b) and b.x1 >= x1 and b.x2 <= x2 and b.y1 >= y1 and b.y2 <= y2 then return b end
    end
end
-- instruments only, no bins/barrels/wheelbarrows (the user's rule for a
-- first pile and for this one)
local function setup_instrument_pile(w)
    local pile = at_box(w, function(b) return b:getType() == df.building_type.Stockpile end)
    if not pile then return false end
    dfhack.run_command_silent('stockpiles', 'import', 'cat_finished_goods', '-s', tostring(pile.id))
    dfhack.run_command_silent('stockpiles', 'import', 'cat_finished_goods', '-s', tostring(pile.id), '-m', 'disable', '-f', 'type/')
    dfhack.run_command_silent('stockpiles', 'import', 'cat_finished_goods', '-s', tostring(pile.id), '-m', 'enable', '-f', 'type/INSTRUMENT')
    pile.storage.max_bins, pile.storage.max_barrels, pile.storage.max_wheelbarrows = 0, 0, 0
    return true
end
-- empty drink containers only (furniture types BARREL and FOOD_STORAGE =
-- large pots, every material and quality), no containers or wheelbarrows of
-- its own; a full barrel or pot counts as food, so only empties come
local function setup_barrel_pile(w)
    local pile = at_box(w, function(b) return b:getType() == df.building_type.Stockpile end)
    if not pile then return false end
    local id = tostring(pile.id)
    dfhack.run_command_silent('stockpiles', 'import', 'cat_furniture', '-s', id)
    dfhack.run_command_silent('stockpiles', 'import', 'cat_furniture', '-s', id, '-m', 'disable', '-f', 'type/')
    dfhack.run_command_silent('stockpiles', 'import', 'cat_furniture', '-s', id, '-m', 'enable', '-f', 'type/BARREL')
    dfhack.run_command_silent('stockpiles', 'import', 'cat_furniture', '-s', id, '-m', 'enable', '-f', 'type/FOOD_STORAGE')
    pile.storage.max_bins, pile.storage.max_barrels, pile.storage.max_wheelbarrows = 0, 0, 0
    local t = pile.settings.furniture.type
    return pile.settings.flags.furniture and t[df.furniture_type.BARREL] ~= 0
        and t[df.furniture_type.FOOD_STORAGE] ~= 0 and t[df.furniture_type.BED] == 0
end
-- storerooms built before they took pots (run 158) get the pot setting too;
-- `ensure barrels` (df-ai's daily call) runs it. Returns how many changed.
local function refresh_barrel_piles(s)
    local n = 0
    for _, b in ipairs(s.built) do
        if K[b.kind] and K[b.kind].barrels then
            local pile = at_box(b, function(x) return x:getType() == df.building_type.Stockpile end)
            if pile and pile.settings.furniture.type[df.furniture_type.FOOD_STORAGE] == 0 then
                if setup_barrel_pile(b) then n = n + 1 end
            end
        end
    end
    return n
end
-- make the room's zone part of the public tavern (as quickfort's own
-- location=tavern/label does for zones in one blueprint), on the game's tick
local function attach_to_tavern(w)
    local loc = public_tavern()
    local zone = at_box(w, function(b) return b:getType() == df.building_type.Civzone end)
    if not loc or not zone then return false end
    dfhack.timeout(1, 'ticks', function()
        local site = dfhack.world.getCurrentSite()
        local have = false
        for _, id in ipairs(loc.contents.building_ids) do if id == zone.id then have = true end end
        if not have then loc.contents.building_ids:insert('#', zone.id) end
        zone.site_id = site.id
        zone.location_id = loc.id
        zone:uncategorize()
        zone:categorize(true)
    end)
    return true
end

-- a hole in a new room's floor (open space) can never be "dug"; it held a
-- music hall at 399 of 400 for good. It is often meant (here, the shaft of
-- the tavern's cistern well below), so it counts as done and is left alone.
local function is_hole(x, y, z)
    local a = attrs(x, y, z)
    return a and (a.shape == df.tiletype_shape.EMPTY or a.shape == df.tiletype_shape.RAMP_TOP)
end
local function dug(w)
    local x1, y1, x2, y2 = table.unpack(w.box)
    local n, of = 0, 0
    for x = x1, x2 do for y = y1, y2 do
        if to_dig(w, x, y) then
            of = of + 1
            if is_floor(x, y, w.z) or is_hole(x, y, w.z) then n = n + 1 end
        end
    end end
    return n, of
end
local function furnished(kind, w)
    local n, of = 0, 0
    for _, c in ipairs(furniture(kind, w)) do
        of = of + 1
        local b = dfhack.buildings.findAtTile(xyz2pos(c[1] + (c.big and 1 or 0), c[2] + (c.big and 1 or 0), w.z))
        if b and b:getType() ~= df.building_type.Civzone and b:getBuildStage() >= b:getMaxBuildStage() then n = n + 1 end
    end
    return n, of
end

local function step(s)
    local w = s.current
    if not w then
        -- a search that found nothing waits a while before the next (each
        -- costs the game a few seconds)
        s.retry_at = nil   -- (the old whole-queue wait: per-job now, below)
        -- a job whose site search failed lately goes to the back, so one
        -- room with no site doesn't hold up every order behind it (a
        -- hospital by a frozen pool held a memorial hall, a music hall and
        -- two workshops for days at Wetpage)
        local now = df.global.world.frame_counter
        s.failed = s.failed or {}
        local function failed_lately(q) local f = s.failed[tostring(q)] return f and now >= f and now - f < 12000 end
        for _ = 1, #s.queue do
            if not failed_lately(s.queue[1]) then break end
            table.insert(s.queue, table.remove(s.queue, 1))
        end
        local job = s.queue[1]
        if not job then return end
        if failed_lately(job) then return end   -- every order failed lately: wait
        -- "kind@x,y,z": built around that spot only (dfai-deepfort)
        local at
        local kname, ax, ay, az = tostring(job):match('^([^@]+)@(%-?%d+),(%-?%d+),(%-?%d+)$')
        if kname then at = {x = tonumber(ax), y = tonumber(ay), z = tonumber(az)} else kname = job end
        local prof
        do local b, pr = tostring(kname):match('^([^:]+):(.+)$') if b then kname, prof = b, pr end end
        local kind = K[kname]
        if not kind then table.remove(s.queue, 1) s.last = 'unknown room kind ' .. tostring(job) return end
        if kind.attach and not public_tavern() then
            s.last = ('the %s waits for the fort to open a public tavern'):format(kind.label:lower())
            return
        end
        -- the site search runs one area per check (all at once froze the
        -- game for 8-36 seconds on stream)
        if not s.search or s.search.job ~= job then
            s.search = {job = job, list = at and {at} or site_anchors(kind), i = 1}
            s.last = ('looking for a site for a %s'):format(kind.label:lower())
            return
        end
        local A = s.search.list[s.search.i]
        if A then
            w = search_anchor(kind, A, at ~= nil)
            s.search.i = s.search.i + 1
            if not w then
                s.last = ('looking for a site for a %s (%d of %d areas)'):format(kind.label:lower(), s.search.i - 1, #s.search.list)
                return
            end
        end
        s.search = nil
        if not w then
            -- keep the order (a failed search used to drop it silently: three
            -- pastures ordered, none built) and try again in about 10 game days
            s.failed[tostring(job)] = df.global.world.frame_counter
            -- an order pinned to one spot ("kind@x,y,z") searches only that
            -- spot, so if it fails PINNED_MAX_FAILS times it never will: drop
            -- it, so its caller can order elsewhere (a hospital pinned to a
            -- brook on the open surface waited 103 game years at Chantedink,
            -- and dfai-hospital-water ordered no other while it stood; run 252)
            s.fails = s.fails or {}
            local fk = tostring(job)
            s.fails[fk] = (s.fails[fk] or 0) + 1
            if at and s.fails[fk] >= PINNED_MAX_FAILS or kind.mat_class and s.fails[fk] >= PINNED_MAX_FAILS then
                for i = #s.queue, 1, -1 do
                    if tostring(s.queue[i]) == fk then table.remove(s.queue, i) break end
                end
                s.fails[fk], s.failed[fk] = nil, nil
                s.last = at and ('dropped the %s order at %d,%d,%d: no site there after %d searches'):format(kind.label:lower(), at.x, at.y, at.z, PINNED_MAX_FAILS)
                    or ('dropped the %s order: no site in that rock after %d searches'):format(kind.label:lower(), PINNED_MAX_FAILS)
                print('[dfai-build] ' .. s.last)
                return
            end
            if #s.queue > 1 then table.insert(s.queue, table.remove(s.queue, 1)) end
            s.last = ('no site yet for a %s (it is still on order; trying again in a while)'):format(kind.label:lower())
            return
        end
        table.remove(s.queue, 1)
        if s.fails then s.fails[tostring(job)] = nil end
        s.retry_at = nil
        w.kind, w.phase, w.prof = kname, 'dig', prof
        w.key = ('build-%d'):format((s.n or 0) + 1)
        s.n = (s.n or 0) + 1
        s.current = w
        qf(kind, w, 'dig')
        project('add', w.key, 'A New ' .. kind.label, w.box[1], w.box[2], w.z, w.box[3], w.box[4], w.z, true)
        s.last = ('digging a new %s at level %d'):format(kind.label:lower(), w.z)
        return
    end
    local kind = K[w.kind]
    if w.phase == 'dig' then
        local n, of = dug(w)
        s.last = ('digging the new %s: %d of %d'):format(kind.label:lower(), n, of)
        local tunnel_open = true
        for _, c in ipairs(w.tunnel or {}) do if not is_floor(c[1], c[2], w.z) then tunnel_open = false end end
        if n == of and tunnel_open and is_floor(w.door[1], w.door[2], w.z) then
            w.phase = 'build'
            qf(kind, w, 'build')
            if kind.pile or kind.places then qf(kind, w, 'place') end
        else
            keep_digging(w)
        end
    elseif w.phase == 'build' then
        local n, of = furnished(kind, w)
        s.last = ('furnishing the new %s: %d of %d'):format(kind.label:lower(), n, of)
        w.waits = (w.waits or 0) + 1
        if kind.instruments and not w.pile_set then w.pile_set = setup_instrument_pile(w) or nil end
        if kind.barrels and not w.pile_set then w.pile_set = setup_barrel_pile(w) or nil end
        if w.waits % 20 == 0 then qf(kind, w, 'build') end   -- re-place anything cancelled
        if n >= of then w.phase = 'zone' end
    elseif w.phase == 'zone' then
        if kind.zone or kind.zone_each then qf(kind, w, 'zone') end
        if kind.attach then
            if not w.zoned then qf({zone = kind.attach_zone or 'm'}, w, 'zone') w.zoned = true return end   -- a plain meeting zone first
            if not attach_to_tavern(w) then s.last = 'could not join the new hall to the public tavern' end
        end
        table.insert(s.built, {kind = w.kind, box = w.box, z = w.z, d = w.d, door = w.door, prof = w.prof})
        s.current = nil
        project('done', w.key)
        s.last = ('a new %s is ready at level %d'):format(kind.label:lower(), w.z)
    end
end

local function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local ok, err = pcall(step, s)
    if not ok then s.last = 'error: ' .. tostring(err) end
    save(s)
    if not s.current and #s.queue == 0 then repeatUtil.cancel(KEY) end
end

function status()
    local s = load()
    local q = {}
    for _, k in ipairs(s.queue) do
        local kn, where = tostring(k):match('^([^@]+)@(.+)$')
        kn = kn or k
        q[#q + 1] = (K[kn] and K[kn].label:lower() or kn) .. (where and (' at ' .. where) or '')
    end
    return ('build: %s%s; %d rooms built on order%s'):format(s.last or 'nothing ordered',
        #q > 0 and ('; next: ' .. table.concat(q, ', ')) or '', #s.built, s.guilds and ('; ' .. s.guilds) or '')
end

-- Guilds asking for a hall their profession doesn't have: counts per
-- profession over the newest 200 agreements in the world (bounded; the list
-- holds thousands), skipping professions that have a hall at the site or one
-- on order. A guild with an accepted, open agreement stops petitioning, so 3+
-- asks means df-ai keeps rejecting them.
local GKEY = 'dfai-build-guilds'
function guild_asks()
    local site = df.global.plotinfo.main.fortress_site
    if not site then return {} end
    local have = {}
    for _, b in ipairs(site.buildings) do
        if df.abstract_building_guildhallst:is_instance(b) then have[b.contents.profession] = true end
    end
    local s = load()
    local function mark(p) local n = p and df.profession[p] if n then have[n] = true end end
    for _, b in ipairs(s.built) do if b.kind == 'guildhall' then mark(b.prof) end end
    if s.current and s.current.kind == 'guildhall' then mark(s.current.prof) end
    for _, q in ipairs(s.queue) do mark(tostring(q):match('^guildhall:([%u_]+)')) end
    local ag, asks = df.global.world.agreements.all, {}
    for i = #ag - 1, math.max(0, #ag - 200), -1 do
        for _, d in ipairs(ag[i].details) do
            if d.type == df.agreement_details_type.Location then
                local loc = d.data.Location
                if loc.type == df.abstract_building_type.GUILDHALL and loc.site == site.id and not have[loc.profession] then
                    asks[loc.profession] = (asks[loc.profession] or 0) + 1
                end
            end
        end
    end
    return asks
end
-- one guildhall on order at a time, for the profession asking most
function guild_check(dry)
    if not dfhack.isMapLoaded() or df.global.gamemode ~= df.game_mode.DWARF then return 'no fort' end
    local best, bn = nil, 0
    for p, n in pairs(guild_asks()) do if n > bn and df.profession[p] then best, bn = p, n end end
    if not best or bn < 3 then return 'guilds: every guild asking for a hall has one' end
    local name = df.profession[best]
    if pending('guildhall') then return ('guilds: %s asked %d times; a guildhall is already on order'):format(name, bn) end
    local s, built = load(), 0
    for _, b in ipairs(s.built) do if b.kind == 'guildhall' then built = built + 1 end end
    if built >= K.guildhall.max_built then return ('guilds: %s asked %d times; %d guildhalls built, no more'):format(name, bn, built) end
    if dry then return ('guilds: would order a guildhall for the %s guild (%d petitions)'):format(name, bn) end
    s.queue[#s.queue + 1] = 'guildhall:' .. name
    s.last = ('ordered a guildhall for the %s guild (%d petitions with no hall)'):format(name, bn)
    save(s)
    print('[dfai-build] ' .. s.last)
    repeatUtil.scheduleEvery(KEY, 600, 'ticks', tick)
    return s.last
end
local function guild_tick()
    local ok, r = pcall(guild_check)
    local s = load()
    s.guilds = ok and r or ('guild check error: ' .. tostring(r))
    save(s)
end

if dfhack_flags.module then return end
local args = {...}
local cmd = args[1]
if cmd == 'kinds' then
    local out = {}
    for k, v in pairs(K) do if v.desk ~= false then out[#out + 1] = {key = k, label = v.label, help = v.help, group = v.group or 'Rooms'} end end
    local G = {Rooms = 1, Storerooms = 2, Workshops = 3}
    table.sort(out, function(a, b) if a.group ~= b.group then return G[a.group] < G[b.group] end return a.label < b.label end)
    print(json.encode(out))
elseif cmd == 'new' then
    local kind = args[2]
    local base, prof = tostring(kind):match('^([^:]+):?(.*)$')
    if not K[base] then qerror('unknown kind; see dfai-build kinds') end
    if K[base].needs_prof and (prof == '' or not df.profession[prof]) then qerror('order it as ' .. base .. ':<PROFESSION>, e.g. guildhall:PLANTER') end
    local n = math.max(1, math.min(5, tonumber(args[3]) or 1))
    local at = ''
    if args[6] then at = ('@%d,%d,%d'):format(tonumber(args[4]), tonumber(args[5]), tonumber(args[6])) end
    local s = load()
    for _ = 1, n do s.queue[#s.queue + 1] = kind .. at end
    save(s)
    repeatUtil.scheduleEvery(KEY, 600, 'ticks', tick)
    dfhack.timeout(1, 'ticks', tick)
    print(('build: %d %s ordered'):format(n, K[base].label:lower()))
elseif cmd == 'ensure' then
    -- order one room of a kind unless one is already on order or being
    -- built, or max_built of them stand (for callers that check daily)
    local kind = K[args[2] or '']
    if not kind then qerror('unknown kind; see dfai-build kinds') end
    if kind.barrels then
        local n = refresh_barrel_piles(load())
        if n > 0 then print(('build: %d empty barrel storeroom(s) now take empty large pots too'):format(n)) end
    end
    if pending(args[2]) then print('build: a ' .. kind.label:lower() .. ' is already on order') return end
    -- a built room standing under 4/7+ water or magma on half its floor (or
    -- with fewer dry tiles than kind.min_dry, the caller's own threshold) is
    -- lost and does not count (owner, RALPH Q5: a flooded tavern gets
    -- replaced elsewhere); one box, at most 28x16 tiles
    local function flooded(b)
        if not b.box or not b.z then return false end
        local x1, y1, x2, y2 = table.unpack(b.box)
        local wet, all = 0, 0
        for x = x1, x2 do for y = y1, y2 do
            local f = dfhack.maps.getTileFlags(x, y, b.z)
            if f then all = all + 1 if f.flow_size >= 4 then wet = wet + 1 end end
        end end
        if all == 0 or wet == 0 then return false end
        if kind.min_dry and all >= kind.min_dry then return all - wet < kind.min_dry end
        return wet * 2 >= all
    end
    local s, built = load(), 0
    for _, b in ipairs(s.built) do
        if b.kind == args[2] then
            if flooded(b) then print(('build: the %s at %d,%d,%d is flooded; not counted'):format(kind.label:lower(), b.box[1], b.box[2], b.z))
            else built = built + 1 end
        end
    end
    if kind.max_built and built >= kind.max_built then
        print(('build: %d %s(s) already built, no more'):format(built, kind.label:lower())) return
    end
    s.queue[#s.queue + 1] = args[2]
    save(s)
    repeatUtil.scheduleEvery(KEY, 600, 'ticks', tick)
    dfhack.timeout(1, 'ticks', tick)
    print(('build: 1 %s ordered'):format(kind.label:lower()))
elseif cmd == 'find' then
    local kind = K[args[2] or '']
    if not kind then qerror('unknown kind') end
    if args[3] == 'at' then
        -- the search a pinned order ("kind@x,y,z") runs, around that spot only
        local A = {x = tonumber(args[4]), y = tonumber(args[5]), z = tonumber(args[6])}
        if not (A.x and A.y and A.z) then qerror('find <kind> at X Y Z') end
        local t0 = os.clock()
        local w = search_anchor(kind, A, true)
        print(('at %d,%d,%d: %s (%.2f s)'):format(A.x, A.y, A.z,
            w and ('room %d,%d..%d,%d level %d, door %d,%d, tunnel %d'):format(w.box[1], w.box[2], w.box[3], w.box[4], w.z, w.door[1], w.door[2], #w.tunnel) or 'no site',
            os.clock() - t0))
        return
    end
    if args[3] then
        -- one area only (the whole search can stall the game for seconds)
        local list = site_anchors(kind)
        local A = list[tonumber(args[3])]
        if not A then print(('no area %s (%d areas)'):format(args[3], #list)) return end
        local t0 = os.clock()
        local w = search_anchor(kind, A)
        print(('area %s of %d at %d,%d,%d: %s (%.2f s)'):format(args[3], #list, A.x, A.y, A.z,
            w and ('room %d,%d..%d,%d level %d, door %d,%d, tunnel %d'):format(w.box[1], w.box[2], w.box[3], w.box[4], w.z, w.door[1], w.door[2], #w.tunnel) or 'no site',
            os.clock() - t0))
        return
    end
    local w = find_site(kind)
    if not w then print('no site') return end
    print(('site: room %d,%d..%d,%d level %d, door %d,%d'):format(w.box[1], w.box[2], w.box[3], w.box[4], w.z, w.door[1], w.door[2]))
    print((qf(kind, w, 'dig', true):gsub('%s+', ' ')))
    local f = io.open(dfhack.getDFPath() .. '/dfhack-config/blueprints/' .. BP) print(f:read('a')) f:close()
elseif cmd == 'cancel' then
    local s = load() s.queue = {} save(s) print('build: queue cleared')
elseif cmd == 'resume' then
    local s = load()
    if s.current or #s.queue > 0 then repeatUtil.scheduleEvery(KEY, 600, 'ticks', tick) end
    repeatUtil.scheduleEvery(GKEY, 1200, 'ticks', guild_tick)
elseif cmd == 'guilds' then
    -- `guilds` dry run (asks per profession); `guilds now` orders like the daily check
    for p, n in pairs(guild_asks()) do print(('  %s: %d petition(s), no hall'):format(df.profession[p] or p, n)) end
    print(guild_check(args[2] ~= 'now'))
else
    print(status())
end
