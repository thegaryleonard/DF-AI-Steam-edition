-- dfai-gate: shut the curtain wall's gate when the fort is badly outnumbered
-- (owner, after Wetpage lost 77 dwarves to 166 goblins at an open gate:
-- "close the gate when badly outnumbered and fight only what gets in", but
-- "don't go too far": a shut gate is a delay, not a fortress).
--
-- For any fort with a dfai-walls ring: a raising drawbridge is built across
-- the gate gap (raises toward the outside; a 1-deep bridge becomes a wall on
-- its own tiles, which building destroyers can't break; lowered it's just
-- the gate floor, wagons cross it). It is worked like a lever pull through
-- df-ai's `ai trigger <id> 0|1` (0 raises, 1 lowers) - a mild cheat: no
-- lever, no mechanic walking to it.
--
-- Stance, checked every 100 ticks:
--   close when live invaders >= 5 and >= 1.5 x armed soldiers, after
--     calling everyone in (up to CALL_IN ticks for citizens outside the
--     ring), never with a citizen standing in the gateway;
--   reopen when the invaders are gone, or the odds swing back to 1:1 or
--     better (after MIN_CLOSED ticks, so it doesn't flap), or briefly for
--     dwarves stuck outside while no invader is near the gate.
-- Soldiers keep holding just inside the gate meanwhile (dfai-guard's
-- defense gate in df-ai), ready for whatever gets in: fliers, diggers, a gap.
-- The bridge is only placed while no invaders are on the map.
--   dfai-gate start | stop | status | test (dry run: counts and decision)
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-gate'
local CLOSE_RATIO, OPEN_RATIO, MIN_INV = 1.5, 1.0, 5
local MIN_CLOSED, CALL_IN, NEAR_GATE = 1200, 1000, 20

local function load() return dfhack.persistent.getSiteData(KEY, {}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end
local function now() return df.global.cur_year * 403200 + df.global.cur_year_tick end

-- the gate gap from dfai-walls: tiles, level, side, ring box
function gate()
    local w = dfhack.persistent.getSiteData('dfai-walls', {})
    if not w.ring or not w.side or not w.box or not w.z then return nil, 'no curtain wall planned' end
    local t = {}
    for _, r in ipairs(w.ring) do if r[3] == 'gate' then t[#t + 1] = {r[1], r[2]} end end
    if #t == 0 then return nil, 'the wall has no gate' end
    -- the level the gate floor is on (the wall follows the ground)
    local z
    for _, dz in ipairs({0, 1, -1, 2, -2}) do
        local ok = true
        for _, p in ipairs(t) do
            local tt = dfhack.maps.getTileType(p[1], p[2], w.z + dz)
            local sh = tt and df.tiletype.attrs[tt].shape
            if sh ~= df.tiletype_shape.FLOOR then ok = false break end
            local b = dfhack.buildings.findAtTile(xyz2pos(p[1], p[2], w.z + dz))
            if b and b:getType() == df.building_type.Bridge then ok = true break end
        end
        if ok then z = w.z + dz break end
    end
    if not z then
        -- an existing bridge counts even if its tiles no longer read as floor
        for _, dz in ipairs({0, 1, -1, 2, -2}) do
            local b = dfhack.buildings.findAtTile(xyz2pos(t[1][1], t[1][2], w.z + dz))
            if b and b:getType() == df.building_type.Bridge then z = w.z + dz break end
        end
    end
    if not z then return nil, 'gate tiles are not level floor' end
    local x1, y1, x2, y2 = math.huge, math.huge, -1, -1
    for _, p in ipairs(t) do
        x1, y1, x2, y2 = math.min(x1, p[1]), math.min(y1, p[2]), math.max(x2, p[1]), math.max(y2, p[2])
    end
    return {tiles = t, z = z, side = w.side, box = w.box, x1 = x1, y1 = y1, x2 = x2, y2 = y2}
end

local function bridge_at(g)
    for _, p in ipairs(g.tiles) do
        local b = dfhack.buildings.findAtTile(xyz2pos(p[1], p[2], g.z))
        if b and b:getType() == df.building_type.Bridge then return b end
    end
end

local function finished(b) return b:getBuildStage() >= b:getMaxBuildStage() end
local function raised(b) return b.gate_flags.raised or b.gate_flags.raising end

local function on_gate(g, u)
    local p = u.pos
    return p.z == g.z and p.x >= g.x1 and p.x <= g.x2 and p.y >= g.y1 and p.y <= g.y2
end

local function armed(u)
    for _, it in ipairs(u.inventory) do
        if it.mode == df.inv_item_role_type.Weapon then return true end
    end
    return false
end

-- live invaders, armed soldiers, citizens outside the ring, citizens in
-- the gateway, any unit in the gateway, invaders near the gate
function counts(g)
    local c = {inv = 0, armed = 0, outside = 0, in_gate = 0, any_in_gate = 0, near = 0}
    local b = g.box
    local gx, gy = (g.x1 + g.x2) // 2, (g.y1 + g.y2) // 2
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isActive(u) and not dfhack.units.isDead(u) then
            local p = u.pos
            if on_gate(g, u) then c.any_in_gate = c.any_in_gate + 1 end
            if dfhack.units.isCitizen(u) then
                if u.military.squad_id ~= -1 and armed(u) then c.armed = c.armed + 1 end
                -- out on the surface past the ring (the fort below reaches past
                -- the ring's footprint: only open-sky tiles count)
                if (p.x < b.x1 or p.x > b.x2 or p.y < b.y1 or p.y > b.y2) and dfhack.maps.getTileFlags(p).outside then c.outside = c.outside + 1 end
                if on_gate(g, u) then c.in_gate = c.in_gate + 1 end
            elseif (u.flags1.active_invader or u.flags1.marauder) and not u.flags1.caged and not u.flags1.chained then
                c.inv = c.inv + 1
                if math.abs(p.x - gx) <= NEAR_GATE and math.abs(p.y - gy) <= NEAR_GATE and math.abs(p.z - g.z) <= 3 then c.near = c.near + 1 end
            end
        end
    end
    return c
end

local function say(s, msg)
    if s.last ~= msg then
        s.log = s.log or {}
        table.insert(s.log, 1, ('%d-%02d: %s'):format(df.global.cur_year, df.global.cur_year_tick // 33600 + 1, msg))
        while #s.log > 8 do table.remove(s.log) end
    end
    s.last = msg
end

local function trigger(b, v)
    return dfhack.run_command_silent('ai', 'trigger', tostring(b.id), tostring(v))
end

-- the decision, without acting: 'close', 'open', 'wait' or nil, and why
function decide(s, g, b, c)
    local t = now()
    local outnumbered = c.inv >= MIN_INV and c.inv >= CLOSE_RATIO * math.max(c.armed, 1)
    if not raised(b) then
        if not outnumbered then return nil, ('open; %d invaders, %d armed soldiers'):format(c.inv, c.armed) end
        local since = s.want_at and t - s.want_at or 0
        if c.outside > 0 and since < CALL_IN then
            return 'wait', ('outnumbered %d to %d: calling %d dwarves in before shutting the gate'):format(c.inv, c.armed, c.outside)
        end
        if c.in_gate > 0 then return 'wait', 'outnumbered: a dwarf is standing in the gateway' end
        return 'close', ('outnumbered %d invaders to %d armed soldiers: gate shut%s'):format(c.inv, c.armed,
            c.outside > 0 and (', ' .. c.outside .. ' dwarves still outside') or '')
    end
    local held = t - (s.closed_at or t)
    if c.inv == 0 then return 'open', 'invaders gone: gate open' end
    if c.inv <= OPEN_RATIO * c.armed and held >= MIN_CLOSED then
        return 'open', ('odds back to %d invaders vs %d armed soldiers: gate open'):format(c.inv, c.armed)
    end
    if c.outside > 0 and c.near == 0 and held >= 200 then
        return 'open', ('%d dwarves shut outside and no invader near the gate: opening to let them in'):format(c.outside)
    end
    return nil, ('gate shut: %d invaders vs %d armed soldiers%s'):format(c.inv, c.armed,
        c.outside > 0 and (', ' .. c.outside .. ' dwarves outside') or '')
end

local function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local g, why = gate()
    if not g then s.last = 'idle: ' .. why save(s) return end
    local b = bridge_at(g)
    local c = counts(g)
    if not b then
        if c.inv > 0 then s.last = 'no drawbridge yet; not building one with invaders on the map' save(s) return end
        if s.tried_at and now() - s.tried_at < 1200 then save(s) return end
        s.tried_at = now()
        local dir = ({W = 0, E = 1, N = 2, S = 3})[g.side]
        local nb, err = dfhack.buildings.constructBuilding{
            type = df.building_type.Bridge, pos = xyz2pos(g.x1, g.y1, g.z),
            width = g.x2 - g.x1 + 1, height = g.y2 - g.y1 + 1, fields = {direction = dir}}
        say(s, nb and ('drawbridge placed across the gate (%d,%d..%d,%d,%d), raises to the %s'):format(g.x1, g.y1, g.x2, g.y2, g.z, g.side)
            or ('could not place the drawbridge: ' .. tostring(err)))
        if nb then s.bridge = nb.id end
        save(s)
        return
    end
    s.bridge = b.id
    if not finished(b) then
        say(s, 'drawbridge across the gate being built')
        if c.inv == 0 then for _, j in ipairs(b.jobs) do j.flags.do_now = true end end
        save(s)
        return
    end
    local act, msg = decide(s, g, b, c)
    if act == 'wait' then s.want_at = s.want_at or now()
    elseif act ~= 'close' then s.want_at = nil end
    if act == 'close' then
        -- same tick as the check: nobody of ours in the gateway
        if counts(g).in_gate == 0 then
            trigger(b, 0)
            s.closed_at = now()
            s.want_at = nil
            s.closes = (s.closes or 0) + 1
        else
            msg = 'outnumbered: a dwarf is standing in the gateway'
        end
    elseif act == 'open' then
        -- lowering smashes whatever stands on the tiles: nobody there now
        if counts(g).any_in_gate == 0 then
            trigger(b, 1)
            s.closed_at = nil
        else
            msg = 'waiting to open: someone is in the gateway'
        end
    end
    say(s, msg)
    save(s)
end

function status()
    local s = load()
    local g = gate()
    local b = g and bridge_at(g)
    local st = b and (finished(b) and (raised(b) and 'SHUT' or 'open') or 'being built') or 'none'
    return ('gate: %s (drawbridge %s, shut %d times)'):format(s.last or 'idle', st, s.closes or 0)
end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 100, 'ticks', function() local ok, e = pcall(tick) if not ok then _G.dfai_gate_err = tostring(e) end end)
    print('gate: watching')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    print('gate: stopped')
elseif cmd == 'test' then
    local g, why = gate()
    if not g then print('gate: ' .. why) return end
    print(('gate tiles %d,%d..%d,%d z%d side %s'):format(g.x1, g.y1, g.x2, g.y2, g.z, g.side))
    local c = counts(g)
    print(('invaders %d (near gate %d), armed soldiers %d, citizens outside the ring %d, in gateway %d'):format(c.inv, c.near, c.armed, c.outside, c.in_gate))
    local b = bridge_at(g)
    if b then
        print(('bridge %d: %s, %s'):format(b.id, finished(b) and 'built' or 'being built', raised(b) and 'raised' or 'lowered'))
        if finished(b) then print('decision: ' .. tostring(select(1, decide(load(), g, b, c))) .. ' - ' .. select(2, decide(load(), g, b, c))) end
    else
        print('no bridge yet')
    end
    if rawget(_G, 'dfai_gate_err') then print('last error: ' .. _G.dfai_gate_err) end
else
    print(status())
end
