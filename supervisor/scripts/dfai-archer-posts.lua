-- dfai-archer-posts: when a great beast creeps into the fort's own space (a
-- stairwell, a tunnel) the marksdwarf squads take up a post a few tiles off,
-- with a clear line of fire, and shoot at it (user: "bonus points you could
-- station archers at those little exposed areas and take shots at it?").
--
-- Every ~5 game seconds: a forgotten beast / titan / megabeast / demon that's
-- seen, alive and in fort space (underground, not cavern - see
-- dfai-room-tour close_to_fort) or near citizens. For each one, the ranged
-- squads at home (half or more of the members carry a bow or crossbow) get a
-- move order to a post 5-12 tiles from it on its level: open floor, a clear
-- straight line to the beast, reachable by the squad, and not next to it. The
-- squad goes on its Ready routine (full gear). Stationed marksdwarves fire at
-- what they can see. The post moves when the beast moves; when the beast dies
-- or goes back down, the orders are dropped. A beast out past the fort
-- (open sky, outside the wall ring, over 15 tiles from the gate) gets no post:
-- the army stays home (owner rule), and the posts themselves stay home too.
--   dfai-archer-posts start | stop | status | test
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-archer-posts'
local TAG = -7778   -- order.year marks our move orders
local NOTIFY = (os.getenv('LOCALAPPDATA') or '') .. '/hermes/cache/dfai_notify.txt'
local function notify(msg) local f = io.open(NOTIFY, 'a') if f then f:write(msg .. '\n') f:close() end end

P = rawget(_G, 'dfai_archers') or {posts = {}, last = 'watching', on = false}
rawset(_G, 'dfai_archers', P)

local function great_beast(u)
    return dfhack.units.isForgottenBeast(u) or dfhack.units.isMegabeast(u) or dfhack.units.isSemiMegabeast(u)
        or dfhack.units.isTitan(u) or dfhack.units.isDemon(u)
end
local function shape(x, y, z)
    local tt = dfhack.maps.getTileType(x, y, z)
    return tt and df.tiletype.attrs[tt].shape
end
local OPEN = {[df.tiletype_shape.FLOOR] = true, [df.tiletype_shape.RAMP] = true, [df.tiletype_shape.STAIR_UP] = true,
    [df.tiletype_shape.STAIR_DOWN] = true, [df.tiletype_shape.STAIR_UPDOWN] = true, [df.tiletype_shape.BOULDER] = true,
    [df.tiletype_shape.PEBBLES] = true, [df.tiletype_shape.SHRUB] = true, [df.tiletype_shape.SAPLING] = true,
    [df.tiletype_shape.RAMP_TOP] = true, [df.tiletype_shape.EMPTY] = true, [df.tiletype_shape.FORTIFICATION] = true,
    [df.tiletype_shape.TWIG] = true}
local STAND = {[df.tiletype_shape.FLOOR] = true, [df.tiletype_shape.PEBBLES] = true, [df.tiletype_shape.BOULDER] = true,
    [df.tiletype_shape.STAIR_UP] = true, [df.tiletype_shape.STAIR_DOWN] = true, [df.tiletype_shape.STAIR_UPDOWN] = true}
local function blocked_by_building(x, y, z)
    local b = dfhack.maps.getTileBlock(x, y, z)
    local o = b and b.occupancy[x % 16][y % 16]
    if not o then return true end
    -- walls, closed doors, hatches, statues and the like stop bolts
    return o.building == df.tile_building_occ.Impassable or o.building == df.tile_building_occ.Obstacle
end
local AIR = {[df.tiletype_shape.EMPTY] = true, [df.tiletype_shape.RAMP_TOP] = true}
local function clear_line3(x0, y0, z0, x1, y1, z1)
    local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0))
    local px, py, pz = x0, y0, z0
    for i = 1, n - 1 do
        local x = x0 + math.floor((x1 - x0) * i / n + 0.5)
        local y = y0 + math.floor((y1 - y0) * i / n + 0.5)
        local z = z0 + math.floor((z1 - z0) * i / n + 0.5)
        if not OPEN[shape(x, y, z)] or blocked_by_building(x, y, z) then return false end
        if z ~= pz and not AIR[shape(x, y, math.max(z, pz))] then return false end
        px, py, pz = x, y, z
    end
    if z1 ~= pz and not AIR[shape(x1, y1, math.max(z1, pz))] and not AIR[shape(px, py, math.max(z1, pz))] then return false end
    return true
end
local function clear_line(x0, y0, x1, y1, z)
    local dx, dy = math.abs(x1 - x0), math.abs(y1 - y0)
    local sx, sy = x0 < x1 and 1 or -1, y0 < y1 and 1 or -1
    local err, x, y = dx - dy, x0, y0
    while not (x == x1 and y == y1) do
        local e2 = 2 * err
        if e2 > -dy then err = err - dy x = x + sx end
        if e2 < dx then err = err + dx y = y + sy end
        if x == x1 and y == y1 then break end
        if not OPEN[shape(x, y, z)] or blocked_by_building(x, y, z) then return false end
    end
    return true
end

-- ranged squads at home: half or more of the members on the map carry a bow/crossbow
local function ranged_squads()
    local out = {}
    for _, sq in ipairs(df.global.world.squads.all) do
        if sq.entity_id == df.global.plotinfo.group_id then
            local members, ranged = {}, 0
            for _, pos in ipairs(sq.positions) do
                local hf = pos.occupant ~= -1 and df.historical_figure.find(pos.occupant)
                local u = hf and df.unit.find(hf.unit_id)
                if u and dfhack.units.isActive(u) and not dfhack.units.isDead(u) and not u.flags1.inactive then
                    members[#members + 1] = u
                    for _, inv in ipairs(u.inventory) do
                        local it = inv.item
                        if df.item_weaponst:is_instance(it) and it.subtype and it.subtype.ranged_ammo ~= '' then ranged = ranged + 1 break end
                    end
                end
            end
            if #members > 0 and ranged * 2 >= #members then out[#out + 1] = {sq = sq, members = members} end
        end
    end
    return out
end

local function routine(name)
    for i, r in ipairs(df.global.plotinfo.alerts.routines) do if r.name == name then return i end end
end
local function drop_ours(sq)
    for i = #sq.orders - 1, 0, -1 do
        local o = sq.orders[i]
        if df.squad_order_movest:is_instance(o) and o.year == TAG then sq.orders:erase(i) end
    end
end

-- Owner rule, the army stays home (military.cpp target_at_home): posts are
-- only for a beast that is AT HOME - indoors or underground (not an open-sky
-- tile), inside the curtain wall's ring, or within 15 tiles / 3 levels of the
-- fort entrance - and the post tile must pass the same test. Without it a
-- citizen in an outdoor pen made a cyclops 30 tiles out "close", the posted
-- crossbow squad walked out to it, and the cyclops caught a Recruit in the
-- pen (Sculpturebells 116-11-07, ralph run 326) while df-ai's own kill
-- orders still waited for it to come to the gate.
function home_ctx()
    local ok, S = pcall(reqscript, 'dfai-surface')
    local e = ok and S.entrance and S.entrance() or nil
    local w = dfhack.persistent.getSiteData('dfai-walls', {})
    return {e = e and e.x and e or nil, box = w.box and w.z and w.box or nil, wz = w.z}
end
function at_home(x, y, z, h)
    local f = dfhack.maps.getTileFlags(x, y, z)
    if f and not f.outside then return true end
    local b = h.box
    if b and math.abs(z - h.wz) <= 8 and x > b.x1 and x < b.x2 and y > b.y1 and y < b.y2 then return true end
    local e = h.e
    return e ~= nil and math.abs(x - e.x) <= 15 and math.abs(y - e.y) <= 15 and math.abs(z - e.z) <= 3
end

-- a post 5-12 tiles from the beast - on its level, or up to 3 levels below or
-- 1 above when there's open air between (a beast on a ledge over a cavern gets
-- shot from the floor below) - with a clear line of fire, reachable by the
-- squad, and out of the beast's reach (not next to it, and not on its walkable
-- patch if it can't walk to the fort)
local function find_post(b, from, h)
    h = h or home_ctx()
    local best, bs
    local bx, by, bz = b.pos.x, b.pos.y, b.pos.z
    local bgroup = dfhack.maps.getWalkableGroup(b.pos)
    for z = bz - 3, bz + 1 do
        for x = bx - 12, bx + 12 do for y = by - 12, by + 12 do
            local d = math.max(math.abs(x - bx), math.abs(y - by), math.abs(z - bz))
            local flat = math.max(math.abs(x - bx), math.abs(y - by))
            if d >= 4 and d <= 12 and (flat >= 4 or math.abs(z - bz) >= 2) and STAND[shape(x, y, z)] and not blocked_by_building(x, y, z) then
                local f = dfhack.maps.getTileFlags(x, y, z)
                local p = xyz2pos(x, y, z)
                if f and not f.hidden and f.flow_size == 0 and at_home(x, y, z, h) and dfhack.maps.canWalkBetween(from, p)
                    and (z == bz and clear_line(x, y, bx, by, bz) or z ~= bz and clear_line3(x, y, z, bx, by, bz)) then
                    -- ~8 tiles off, close to where the archers are, and not where the beast can walk
                    local sc = math.abs(d - 8) * 4 + (math.abs(x - from.x) + math.abs(y - from.y) + 10 * math.abs(z - from.z)) / 10
                        + (dfhack.maps.getWalkableGroup(p) == bgroup and 30 or 0)
                    if not best or sc < bs then best, bs = {x, y, z}, sc end
                end
            end
        end end
    end
    return best
end

find_post_check = function(x, y, z, from) return find_post({pos = xyz2pos(x, y, z)}, from) end
ranged_squads_check = ranged_squads
local function close(u, cits)
    local ok, m = pcall(reqscript, 'dfai-room-tour')
    if ok and m.close_to_fort then return m.close_to_fort(u, cits) end
    return false
end

local function step()
    if not dfhack.isMapLoaded() then return end
    local cits = {}
    for _, c in ipairs(dfhack.units.getCitizens(true)) do cits[#cits + 1] = c.pos end
    local beasts, away = {}, nil
    local home = home_ctx()
    for _, u in ipairs(df.global.world.units.active) do
        if great_beast(u) and dfhack.units.isActive(u) and not dfhack.units.isDead(u) and not u.flags1.caged
            and not dfhack.maps.getTileFlags(u.pos).hidden and close(u, cits) then
            if at_home(u.pos.x, u.pos.y, u.pos.z, home) then beasts[#beasts + 1] = u else away = away or u end
        end
    end
    local squads = ranged_squads()
    if #beasts == 0 then
        if next(P.posts) then
            for _, h in ipairs(squads) do drop_ours(h.sq) end
            for sid in pairs(P.posts) do local sq = df.squad.find(sid) if sq then drop_ours(sq) end end
            P.posts = {}
            P.last = 'stood down: no beast near the fort'
            dfhack.gui.showAnnouncement('The archers stand down.', COLOR_LIGHTCYAN, false)
        end
        if away then
            P.last = ('%s is out past the fort at %d,%d,%d: the archers stay home'):format(
                dfhack.df2utf(dfhack.units.getReadableName(away)):gsub(',.*$', ''), away.pos.x, away.pos.y, away.pos.z)
        end
        return
    end
    local b = beasts[1]
    local name = dfhack.df2utf(dfhack.units.getReadableName(b)):gsub(',.*$', '')
    local posted = 0
    for i, h in ipairs(squads) do
        local cur = P.posts[h.sq.id]
        local moved = not cur or cur.beast ~= b.id or math.max(math.abs(cur.bx - b.pos.x), math.abs(cur.by - b.pos.y)) > 5 or cur.bz ~= b.pos.z
        if moved then
            local post = find_post(b, h.members[1].pos, home)
            if post then
                -- spread squads a little: the second squad a few tiles over
                drop_ours(h.sq)
                local o = df.squad_order_movest:new()
                o.pos = xyz2pos(post[1], post[2], post[3])
                o.point_id = -1
                o.year, o.year_tick = TAG, df.global.cur_year_tick
                h.sq.orders:insert(0, o)
                local ready = routine('Ready')
                if ready then h.sq.cur_routine_idx = ready end
                local first = not next(P.posts)
                P.posts[h.sq.id] = {beast = b.id, bx = b.pos.x, by = b.pos.y, bz = b.pos.z, post = post}
                posted = posted + 1
                if first then
                    local msg = ('%s is in the fort! The archers take up a post %d tiles off and open fire.'):format(name,
                        math.max(math.abs(post[1] - b.pos.x), math.abs(post[2] - b.pos.y)))
                    dfhack.gui.showAnnouncement(dfhack.utf2df(msg), COLOR_LIGHTRED, true)
                    notify('**Archers posted:** ' .. msg)
                end
            end
        else
            posted = posted + 1
        end
    end
    P.last = ('%s in the fort at %d,%d,%d: %d of %d ranged squad%s posted'):format(name, b.pos.x, b.pos.y, b.pos.z, posted, #squads, #squads == 1 and '' or 's')
end

function status() return 'archer posts: ' .. (P.on and 'watching' or 'off') .. ' - ' .. tostring(P.last) end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    P.on = true
    repeatUtil.scheduleEvery(KEY, 100, 'ticks', function() local ok, e = pcall(step) if not ok then P.last = 'error: ' .. tostring(e) end end)
    print('archer posts: watching for beasts in the fort')
elseif cmd == 'stop' then
    P.on = false
    repeatUtil.cancel(KEY)
    dfhack.timeout(1, 'ticks', function()
        for sid in pairs(P.posts) do local sq = df.squad.find(sid) if sq then drop_ours(sq) end end
        P.posts = {}
    end)
    print('archer posts: stopped (orders dropped)')
elseif cmd == 'test' then
    -- dry run: the ranged squads and the post each would get for the nearest great beast
    local cits = {}
    for _, c in ipairs(dfhack.units.getCitizens(true)) do cits[#cits + 1] = c.pos end
    local sq = ranged_squads()
    print(('%d ranged squads'):format(#sq))
    for _, u in ipairs(df.global.world.units.active) do
        if great_beast(u) and not dfhack.units.isDead(u) and not dfhack.maps.getTileFlags(u.pos).hidden then
            print(dfhack.df2console(dfhack.units.getReadableName(u)), u.pos.x, u.pos.y, u.pos.z, 'close', close(u, cits), 'at home', at_home(u.pos.x, u.pos.y, u.pos.z, home_ctx()))
            if sq[1] then local p = find_post(u, sq[1].members[1].pos) print('  post', p and table.concat(p, ',') or 'none (unreachable)') end
        end
    end
else
    print(status())
end
