-- dfai-gate: shut the curtain wall's gate when the fort is badly outnumbered
-- (owner, after Wetpage lost 77 dwarves to 166 goblins at an open gate:
-- "close the gate when badly outnumbered and fight only what gets in", but
-- "don't go too far": a shut gate is a delay, not a fortress).
--
-- For any fort with a dfai-walls ring: a raising drawbridge is built across
-- the gate gap (raises toward the outside; a 1-deep bridge becomes a wall on
-- its own tiles, which building destroyers can't break; lowered it's just
-- the gate floor, wagons cross it). A lever a few tiles inside the gate is
-- built and linked to it (one + two mechanisms, real Mechanic jobs), and the
-- gate is worked by a dwarf pulling that lever (owner: no cheats). While a
-- pull is pending, a 5-tick guard suspends it whenever anyone stands in the
-- gateway (lowering crushes, raising flings). Only if the fort is
-- outnumbered and no pull got done within PULL_WAIT ticks (no lever yet, no
-- free puller) does it fall back to df-ai's `ai trigger <id> 0|1` (0 raises,
-- 1 lowers), and every such use is logged as a fallback.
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
local PULL_WAIT, PULL_SETTLE, LEVER_MIN, LEVER_MAX = 600, 300, 3, 9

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
-- gate_flags.raised stays set while the bridge is LOWERING (seen live), so
-- a lowering bridge must not read as raised: that re-pulled the lever and
-- the gate flapped open/shut.
local function raised(b) return (b.gate_flags.raised and not b.gate_flags.lowering) or b.gate_flags.raising end
local function moving(b) return b.gate_flags.raising or b.gate_flags.lowering end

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

-- walkable tiles touching the gate gap (either side; the gap's own level
-- and one up/down, since ramps lead to it), and the inner ones. The tile
-- straight inside the middle can be a ramp top (walk group 0), so reach is
-- always tested from a tile with a walk group.
function gate_sides(g)
    local dx = ({W = 1, E = -1, N = 0, S = 0})[g.side]
    local dy = ({W = 0, E = 0, N = 1, S = -1})[g.side]
    local gap = {}
    for _, p in ipairs(g.tiles) do gap[p[1] .. ',' .. p[2]] = true end
    local all, inner, seen = {}, {}, {}
    for _, dz in ipairs({0, -1, 1}) do
        for _, p in ipairs(g.tiles) do
            for ox = -1, 1 do for oy = -1, 1 do
                local x, y, z = p[1] + ox, p[2] + oy, g.z + dz
                local k = x .. ',' .. y .. ',' .. z
                if not seen[k] and not (dz == 0 and gap[x .. ',' .. y]) then
                    seen[k] = true
                    local pos = xyz2pos(x, y, z)
                    if dfhack.maps.isValidTilePos(pos) and dfhack.maps.getWalkableGroup(pos) ~= 0 then
                        all[#all + 1] = pos
                        if ox * dx + oy * dy > 0 then inner[#inner + 1] = pos end
                    end
                end
            end end
        end
    end
    return all, inner
end

local function flier(u)
    local cr = df.creature_raw.find(u.race)
    local ca = cr and cr.caste[u.caste]
    return ca and ca.flags.FLIER or false
end

-- can this unit get to the gate (either side)? Fliers always can. Invaders
-- sealed away (a pit landing, a closed-off cavern) can't, and counting them
-- kept the gate from ever building its lever (run 547: 21 goblins and cave
-- beasts at the bottom of the execution pit, walk group 66, read as a live
-- siege for good).
function reaches(u, sides)
    if flier(u) then return true end
    for _, t in ipairs(sides) do
        if dfhack.maps.canWalkBetween(u.pos, t) then return true end
    end
    return false
end

-- live invaders that can reach the gate, armed soldiers, citizens outside
-- the ring, citizens in the gateway, any unit in the gateway, invaders near
-- the gate; sealed = live invaders that can't reach it (not counted)
function counts(g)
    local c = {inv = 0, armed = 0, outside = 0, in_gate = 0, any_in_gate = 0, near = 0, sealed = 0}
    local sides = gate_sides(g)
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
            elseif (u.flags1.active_invader or u.flags1.marauder) and not u.flags1.caged and not u.flags1.chained
                and not reaches(u, sides) then
                c.sealed = c.sealed + 1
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

local function free_item(it)
    local f = it.flags
    return not (f.in_job or f.forbid or f.dump or f.trader or f.in_building or f.construction
        or f.garbage_collect or f.owned or f.hostile or f.removed or f.in_inventory)
end

local function free_mechanisms(n)
    local out = {}
    for _, it in ipairs(df.global.world.items.other.TRAPPARTS) do
        if free_item(it) then out[#out + 1] = it if #out >= n then break end end
    end
    return out
end

-- the lever's mechanism holding a link to building b
function linked(lever, b)
    for _, m in ipairs(lever.linked_mechanisms) do
        local r = dfhack.items.getGeneralRef(m, df.general_ref_type.BUILDING_HOLDER)
        if r and r.building_id == b.id then return true end
    end
    return false
end

local function job_of(bld, jt)
    for _, j in ipairs(bld.jobs) do if j.job_type == jt then return j end end
end

-- a free floor tile LEVER_MIN..LEVER_MAX tiles inside the gate, reachable
-- from the gate's inner side, nearest the middle first
function lever_spot(g)
    local dx, dy = ({W = 1, E = -1, N = 0, S = 0})[g.side], ({W = 0, E = 0, N = 1, S = -1})[g.side]
    local gx, gy = (g.x1 + g.x2) // 2, (g.y1 + g.y2) // 2
    local _, inner = gate_sides(g)
    local from = inner[1]
    if not from then return nil end
    for d = LEVER_MIN, LEVER_MAX do
        for _, o in ipairs({0, 1, -1, 2, -2, 3, -3}) do
            local x, y = gx + dx * d + dy * o, gy + dy * d + dx * o
            local pos = xyz2pos(x, y, g.z)
            local tt = dfhack.maps.getTileType(pos)
            local a = tt and df.tiletype.attrs[tt]
            local fl, oc = dfhack.maps.getTileFlags(pos)
            if a and a.shape == df.tiletype_shape.FLOOR and fl and not fl.hidden and fl.flow_size == 0
                and not dfhack.buildings.findAtTile(pos) and dfhack.maps.canWalkBetween(from, pos) then
                return pos
            end
        end
    end
end

-- build the lever and link it to the bridge; returns the lever once linked
local function lever_setup(s, g, b, quiet)
    local lever = s.lever and df.building.find(s.lever)
    if lever and (lever:getType() ~= df.building_type.Trap or lever.trap_type ~= df.trap_type.Lever) then lever = nil end
    if not lever then
        s.lever = nil
        if quiet then return nil end
        if s.lever_tried and now() - s.lever_tried < 1200 then return nil end
        s.lever_tried = now()
        if #free_mechanisms(3) < 3 then say(s, 'gate lever waits for 3 free mechanisms') return nil end
        local pos = lever_spot(g)
        if not pos then say(s, 'no free floor for the gate lever inside the gate') return nil end
        local nl, err = dfhack.buildings.constructBuilding{type = df.building_type.Trap,
            subtype = df.trap_type.Lever, pos = pos}
        if nl then
            s.lever = nl.id
            nl.name = 'Gate'
            say(s, ('gate lever placed at %d,%d,%d'):format(pos.x, pos.y, pos.z))
        else
            say(s, 'could not place the gate lever: ' .. tostring(err))
        end
        return nil
    end
    if not finished(lever) then
        for _, j in ipairs(lever.jobs) do j.flags.do_now = true end
        return nil
    end
    if linked(lever, b) then return lever end
    local lj = job_of(lever, df.job_type.LinkBuildingToTrigger)
    if lj then lj.flags.do_now = true return nil end
    if quiet then return nil end
    local m = free_mechanisms(2)
    if #m < 2 then say(s, 'gate lever built; linking waits for 2 free mechanisms') return nil end
    -- same job df-ai's Plan::link_lever posts for its cistern levers
    local job = df.job:new()
    job.job_type = df.job_type.LinkBuildingToTrigger
    job.pos = xyz2pos(lever.centerx, lever.centery, lever.z)
    job.flags.do_now = true
    local rt = df.general_ref_building_triggertargetst:new()
    rt.building_id = b.id
    local rh = df.general_ref_building_holderst:new()
    rh.building_id = lever.id
    job.general_refs:insert('#', rt)
    job.general_refs:insert('#', rh)
    lever.jobs:insert('#', job)
    dfhack.job.linkIntoWorld(job, true)
    dfhack.job.attachJobItem(job, m[1], df.job_role_type.LinkToTarget, -1, -1)
    dfhack.job.attachJobItem(job, m[2], df.job_role_type.LinkToTrigger, -1, -1)
    say(s, 'gate lever built; linking it to the drawbridge')
    return nil
end

-- queue a real lever pull (do_now) unless one is pending
local function pull(lever)
    if job_of(lever, df.job_type.PullLever) then return false end
    dfhack.run_command_silent('lever', 'pull', '--id', tostring(lever.id), '--priority')
    return true
end

-- every 5 ticks while a pull is pending: nobody may be in the gateway when
-- the bridge moves, so hold the job while anyone stands there
local function guard()
    if not dfhack.isMapLoaded() then return end
    local s = load()
    local lever = s.lever and df.building.find(s.lever)
    local j = lever and lever.jobs and job_of(lever, df.job_type.PullLever)
    if not j then repeatUtil.cancel(KEY .. '-guard') return end
    local g = gate()
    if not g then return end
    local busy = false
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isActive(u) and not dfhack.units.isDead(u) and on_gate(g, u) then busy = true break end
    end
    j.flags.suspend = busy
end

local function start_guard()
    repeatUtil.scheduleEvery(KEY .. '-guard', 5, 'ticks', function()
        local ok, e = pcall(guard) if not ok then _G.dfai_gate_err = 'guard: ' .. tostring(e) end
    end)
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
    -- the lever is built and linked while no invaders are about
    local lever = lever_setup(s, g, b, c.inv > 0)
    -- a pull just done: let the bridge finish moving and settle before
    -- judging it again (PULL_SETTLE ticks after the job is gone)
    local pending = lever and job_of(lever, df.job_type.PullLever)
    if s.pending and not pending then s.pulled_at = now() end
    s.pending = pending and true or nil
    if moving(b) or (s.pulled_at and now() - s.pulled_at < PULL_SETTLE) then save(s) return end
    local act, msg = decide(s, g, b, c)
    if act == 'wait' then s.want_at = s.want_at or now()
    elseif act ~= 'close' then s.want_at = nil end
    if act ~= 'close' and act ~= 'open' then s.pull_at = nil end
    if raised(b) and not s.closed_at then s.closed_at = now() end
    if act == 'close' or act == 'open' then
        s.pull_at = s.pull_at or now()
        local late = now() - s.pull_at >= PULL_WAIT
        if lever and not (act == 'close' and late) then
            -- a dwarf walks to the lever; the guard holds the pull while
            -- anyone is in the gateway. A pull only moves the bridge the
            -- lever's way, so a pull that changed nothing is followed by
            -- another.
            if pull(lever) then
                s.pulls = (s.pulls or 0) + 1
                s.pending = true
                msg = msg .. ' (lever pulled)'
            else
                msg = msg .. ' (waiting for the lever pull)'
            end
            start_guard()
        elseif act == 'close' then
            -- fallback: outnumbered and no pull got done in time. Drop the
            -- pending pull first: done later it could lower the bridge again.
            if counts(g).in_gate == 0 then
                local pj = lever and job_of(lever, df.job_type.PullLever)
                if pj then dfhack.job.removeJob(pj) end
                trigger(b, 0)
                s.fallbacks = (s.fallbacks or 0) + 1
                msg = msg .. ' (FALLBACK ai trigger: ' .. (lever and 'lever not pulled in time' or 'no linked lever') .. ')'
            else
                msg = 'outnumbered: a dwarf is standing in the gateway'
            end
        elseif act == 'open' and not lever then
            -- no lever: never leave dwarves shut out; same-tick check
            if counts(g).any_in_gate == 0 then
                trigger(b, 1)
                s.fallbacks = (s.fallbacks or 0) + 1
                msg = msg .. ' (FALLBACK ai trigger: no linked lever)'
            else
                msg = 'waiting to open: someone is in the gateway'
            end
        else
            msg = msg .. ' (waiting for a lever pull)'
        end
    end
    if raised(b) then
        if not s.was_raised then s.closes = (s.closes or 0) + 1 end
        s.was_raised = true
    else
        s.was_raised = false
        s.closed_at = nil
    end
    if (act == 'close' and raised(b)) or (act == 'open' and not raised(b)) then s.pull_at = nil end
    say(s, msg)
    save(s)
end

function status()
    local s = load()
    local g = gate()
    local b = g and bridge_at(g)
    local st = b and (finished(b) and (raised(b) and 'SHUT' or 'open') or 'being built') or 'none'
    local lever = s.lever and df.building.find(s.lever)
    local ls = not lever and 'no lever' or not finished(lever) and 'lever being built'
        or (b and linked(lever, b)) and 'lever linked' or 'lever not linked yet'
    return ('gate: %s (drawbridge %s, %s, shut %d times, %d pulls, %d fallbacks)'):format(s.last or 'idle', st, ls,
        s.closes or 0, s.pulls or 0, s.fallbacks or 0)
end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 100, 'ticks', function() local ok, e = pcall(tick) if not ok then _G.dfai_gate_err = tostring(e) end end)
    print('gate: watching')
elseif cmd == 'pulltest' then
    -- trigger-direction test: queue one real pull with nobody about
    local s = load()
    local lever = s.lever and df.building.find(s.lever)
    local g = gate()
    local b = g and bridge_at(g)
    if not (lever and b and finished(lever) and linked(lever, b)) then print('gate: no linked lever yet') return end
    local c = counts(g)
    if c.inv > 0 or c.any_in_gate > 0 then print('gate: not testing with invaders about or someone in the gateway') return end
    local ok = pull(lever)
    if ok then s.pending = true save(s) end
    print(ok and ('gate: lever %d pull queued (state %d, bridge %s)'):format(lever.id, lever.state, raised(b) and 'raised' or 'lowered')
        or 'gate: a pull is already pending')
    start_guard()
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    repeatUtil.cancel(KEY .. '-guard')
    print('gate: stopped')
elseif cmd == 'test' then
    local g, why = gate()
    if not g then print('gate: ' .. why) return end
    print(('gate tiles %d,%d..%d,%d z%d side %s'):format(g.x1, g.y1, g.x2, g.y2, g.z, g.side))
    local c = counts(g)
    print(('invaders %d that can reach the gate (%d sealed away, not counted; near gate %d), armed soldiers %d, citizens outside the ring %d, in gateway %d'):format(c.inv, c.sealed, c.near, c.armed, c.outside, c.in_gate))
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
