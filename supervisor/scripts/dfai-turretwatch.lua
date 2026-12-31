-- dfai-turretwatch: notices when a bolt thrower kills something, and tells
-- the owner (a line in the supervisor's Discord relay file, with "{owner}"
-- for the relay to turn into the owner's mention).
-- It watches bolts in flight from every bolt thrower's tile, remembers who
-- fired them, and on a death checks whether one of those operators (or a
-- bolt shot moments before) was the killer.
--   dfai-turretwatch start | stop | status | test (one raid sample now, dry) | los X Y Z | suspended (dry run)
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-turretwatch'
local NOTIFY = (os.getenv('LOCALAPPDATA') or '') .. '/hermes/cache/dfai_notify.txt'

state = state or {shots = {}, firers = {}, last_shot = -1, last_shot_engine = nil}

local function load() return dfhack.persistent.getSiteData(KEY, {shots = 0, kills = 0, log = {}}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end

local function engines()
    local list = {}
    for _, b in ipairs(df.global.world.buildings.all) do
        if b:getType() == df.building_type.SiegeEngine and b.type == df.siegeengine_type.BoltThrower
            and b:getBuildStage() >= b:getMaxBuildStage() then
            list[#list + 1] = b
        end
    end
    return list
end

local function engine_at(pos, list)
    for _, b in ipairs(list) do
        if pos.z == b.z and math.abs(pos.x - b.centerx) <= 1 and math.abs(pos.y - b.centery) <= 1 then return b end
    end
end

local function where(b)
    -- a bunker's roof engine stands on open sky; the other is under the roof
    if not b then return 'a bolt thrower' end
    -- the farm house roof guns (dfai-farmhouse) stand on open sky too: run 475
    -- found their kills credited to "the bunker roof"
    local ok, h = pcall(function() return dfhack.persistent.getSiteData('dfai-farmhouse', {}).house end)
    if ok and h and h.x1 and b.z == (h.z or -99) + 1 and b.centerx >= h.x1 and b.centerx <= h.x2
        and b.centery >= h.y1 and b.centery <= h.y2 then
        return 'the bolt thrower on the farm house roof'
    end
    local up = dfhack.maps.getTileType(b.centerx, b.centery, b.z + 1)
    local open = up and df.tiletype.attrs[up].shape == df.tiletype_shape.EMPTY
    return open and 'the bolt thrower on the bunker roof' or 'the bolt thrower inside the bunker'
end

-- forward declaration: scan() below calls sample_raid, defined further down.
-- Without it scan's pcall got a nil global and every raid sample failed
-- silently (run 469: the 176-05 siege left no raid line).
local sample_raid
local sample_err
local unsuspend_fire

local function notify(text)
    local f = io.open(NOTIFY, 'a')
    if f then f:write(text .. '\n') f:close() end
end

-- bolts in flight from an engine's tile
local function scan()
    local now = df.global.world.frame_counter
    local list = engines()
    if #list == 0 then return end
    if now % 100 < 3 then
        local oku, erru = pcall(unsuspend_fire, list)
        if not oku and erru ~= sample_err then
            sample_err = erru
            print('[turretwatch] unsuspend error: ' .. tostring(erru))
        end
        local ok, err = pcall(sample_raid, list)
        if not ok and err ~= sample_err then
            sample_err = err
            print('[turretwatch] raid sample error: ' .. tostring(err))
        end
    end
    local s
    local link = df.global.world.projectiles.all.next
    while link do
        local p = link.item
        if p and df.proj_itemst:is_instance(p) and not state.shots[p.id] then
            local b = engine_at(p.origin_pos, list)
            if b then
                state.shots[p.id] = now
                state.last_shot, state.last_shot_engine = now, b.id
                if p.firer then state.firers[p.firer.id] = {t = now, engine = b.id} end
                s = s or load()
                s.shots = (s.shots or 0) + 1
                -- per engine, so a raid's shots can be told apart by gun
                -- (e.g. the farm-house roof guns vs the bunker's)
                s.by = s.by or {}
                if not s.by_since then
                    s.by_since = ('%d-%d'):format(df.global.cur_year, df.global.cur_year_tick)
                end
                local k = tostring(b.id)
                local e = s.by[k] or {n = 0}
                e.n = (e.n or 0) + 1
                e.last = ('%d-%d'):format(df.global.cur_year, df.global.cur_year_tick)
                s.by[k] = e
            end
        end
        link = link.next
    end
    if s then save(s) end
    -- forget old shots
    for id, t in pairs(state.shots) do if now - t > 4800 then state.shots[id] = nil end end
end

-- Raid sampling (run 464): the 174-08 siege at Faintbridges got 0 shots from
-- all 11 engines although the farm house was in the shelter 149 ticks after
-- the raise and no "Forbidden area" cancel came after that. Shots alone can't
-- tell an unmanned gun from a manned one with nothing in front of it, so
-- every 100 ticks while a civilian alert is up each engine is sampled:
-- manned (its FireBoltThrower job's worker stands within 1 tile), walking
-- (a worker holds the job but is elsewhere), foes (a live, uncaged invader
-- or marauder within 40 tiles, 3 z, inside the 90-degree cone the engine
-- faces). At the alert's end the counts go into s.raids (last 5) and status.
local DIRS = {[0] = {0, -1}, {1, -1}, {1, 0}, {1, 1}, {0, 1}, {-1, 1}, {-1, 0}, {-1, -1}}

-- Line of sight (run 475, FIX_PLAN 158): manned guns with foes in the cone
-- fired 0 shots in two raids. Wiki Siege engine (v53.17): a wall between the
-- operator and the target stops the shot, fortifications don't. Each sample
-- now also counts, per engine, foes in the cone with a clear line from the
-- engine (c) and from where its operator stands (o). Same tile rules as
-- dfai-archer-posts' clear_line3: every tile on the 3D line is open (floor,
-- ramp, stair, air, fortification...), no wall-like building in it, and each
-- level change passes through open air on the upper tile.
local function tshape(x, y, z)
    local tt = dfhack.maps.getTileType(x, y, z)
    return tt and df.tiletype.attrs[tt].shape
end
local OPEN = {[df.tiletype_shape.FLOOR] = true, [df.tiletype_shape.RAMP] = true, [df.tiletype_shape.STAIR_UP] = true,
    [df.tiletype_shape.STAIR_DOWN] = true, [df.tiletype_shape.STAIR_UPDOWN] = true, [df.tiletype_shape.BOULDER] = true,
    [df.tiletype_shape.PEBBLES] = true, [df.tiletype_shape.SHRUB] = true, [df.tiletype_shape.SAPLING] = true,
    [df.tiletype_shape.RAMP_TOP] = true, [df.tiletype_shape.EMPTY] = true, [df.tiletype_shape.FORTIFICATION] = true,
    [df.tiletype_shape.TWIG] = true}
local AIR = {[df.tiletype_shape.EMPTY] = true, [df.tiletype_shape.RAMP_TOP] = true}
local function blocked_by_building(x, y, z)
    local blk = dfhack.maps.getTileBlock(x, y, z)
    local o = blk and blk.occupancy[x % 16][y % 16]
    if not o then return true end
    return o.building == df.tile_building_occ.Impassable or o.building == df.tile_building_occ.Obstacle
end
-- returns true, or false plus the first blocking tile as "x,y,z:SHAPE".
-- sx,sy,sz (optional) is a tile to look through: the engine itself on an
-- operator's line (run 476: bolt throwers are 1x1 Obstacle buildings and the
-- operator stands right behind one, so every operator line "hit" its own gun
-- and the 178-09 raid read operator 0 on every engine).
local function los(x0, y0, z0, x1, y1, z1, sx, sy, sz)
    local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0))
    local px, py, pz = x0, y0, z0
    local function why(x, y, z)
        return ('%d,%d,%d:%s'):format(x, y, z, df.tiletype_shape[tshape(x, y, z) or -1] or '?')
    end
    for i = 1, n - 1 do
        local x = x0 + math.floor((x1 - x0) * i / n + 0.5)
        local y = y0 + math.floor((y1 - y0) * i / n + 0.5)
        local z = z0 + math.floor((z1 - z0) * i / n + 0.5)
        local skip = x == sx and y == sy and z == sz
        if not skip and not OPEN[tshape(x, y, z)] then return false, why(x, y, z) end
        if not skip and blocked_by_building(x, y, z) then return false, why(x, y, z) .. '/building' end
        if z ~= pz then
            local top = math.max(z, pz)
            if not AIR[tshape(x, y, top)] then return false, why(x, y, top) .. '/level' end
        end
        px, py, pz = x, y, z
    end
    if z1 ~= pz then
        local top = math.max(z1, pz)
        if not AIR[tshape(x1, y1, top)] and not AIR[tshape(px, py, top)] then return false, why(x1, y1, top) .. '/level' end
    end
    return true
end

local function in_arc(b, u)
    local d = DIRS[b.facing]
    if not d then return false end
    local dx, dy, dz = u.pos.x - b.centerx, u.pos.y - b.centery, u.pos.z - b.z
    if math.abs(dz) > 3 then return false end
    local r = math.sqrt(dx * dx + dy * dy)
    if r < 1 or r > 40 then return false end
    local dl = math.sqrt(d[1] * d[1] + d[2] * d[2])
    return (dx * d[1] + dy * d[2]) / (r * dl) >= 0.7
end

-- Suspended fire jobs (run 480, FIX_PLAN 158): when the civilian alert goes
-- up, operators at guns outside the shelter cancel "Fire bolt thrower:
-- Forbidden area", and DF SUSPENDS the engine's standing FireBoltThrower job.
-- dfai-farmhouse puts the house and roof in the shelter a pass later, but a
-- suspended job is never claimed again (suspendmanager only handles
-- constructions), so the roof guns stayed unmanned for the whole raid (180-01:
-- 6 of 11 fire jobs suspended, manned 0 in 19 samples). This script is the
-- only writer of that flag: a suspended FireBoltThrower job with no worker is
-- unsuspended when no alert is up or the engine stands inside the shelter;
-- each job at most once per 1200 ticks, so a job DF keeps re-suspending for
-- another reason is not fought every pass (re-suspends are counted).
local UNSUSPEND_GAP = 1200
unsuspend_fire = function(list, dry)
    local al = df.global.plotinfo.alerts
    local bs = {}
    if al.civ_alert_idx > 0 then
        local ok, HW = pcall(reqscript, 'dfai-hospital-water')
        bs = ok and HW.alert_burrows() or {}
    end
    local now = df.global.world.frame_counter
    state.unsusp = state.unsusp or {}
    local n, held, again, out = 0, 0, 0, {}
    for _, b in ipairs(list) do
        for _, j in ipairs(b.jobs) do
            if j.job_type == df.job_type.FireBoltThrower and j.flags.suspend and not dfhack.job.getWorker(j) then
                local inside = true
                for _, br in ipairs(bs) do
                    if not dfhack.burrows.isAssignedTile(br, xyz2pos(b.centerx, b.centery, b.z)) then inside = false end
                end
                local last = state.unsusp[j.id]
                if not inside then
                    held = held + 1
                    out[#out + 1] = ('%d outside the shelter'):format(b.id)
                elseif last and now - last < UNSUSPEND_GAP then
                    held = held + 1
                    out[#out + 1] = ('%d re-suspended %d ticks after the last unsuspend'):format(b.id, now - last)
                else
                    if last then again = again + 1 end
                    if not dry then
                        j.flags.suspend = false
                        state.unsusp[j.id] = now
                    end
                    n = n + 1
                    out[#out + 1] = ('%d unsuspended'):format(b.id)
                end
            end
        end
    end
    if n > 0 and not dry then
        local s = load()
        s.unsusp_n = (s.unsusp_n or 0) + n
        s.unsusp_again = (s.unsusp_again or 0) + again
        s.unsusp_last = ('%d fire job(s) at %d-%d'):format(n, df.global.cur_year, df.global.cur_year_tick)
        save(s)
    end
    return n, held, out
end

sample_raid = function(list, dry)
    local s = load()
    local alert = dry or df.global.plotinfo.alerts.civ_alert_idx > 0
    if not alert then
        if s.raid then
            s.raid.ended = ('%d-%d'):format(df.global.cur_year, df.global.cur_year_tick)
            s.raid.shots1 = s.shots or 0
            s.raids = s.raids or {}
            table.insert(s.raids, s.raid)
            while #s.raids > 5 do table.remove(s.raids, 1) end
            s.raid = nil
            save(s)
        end
        return
    end
    local foes = {}
    for _, u in ipairs(df.global.world.units.active) do
        if (u.flags1.active_invader or u.flags1.marauder) and not u.flags1.caged
            and not u.flags1.inactive and not dfhack.units.isDead(u) then
            foes[#foes + 1] = u
        end
    end
    local r = s.raid or {began = ('%d-%d'):format(df.global.cur_year, df.global.cur_year_tick),
                         shots0 = s.shots or 0, n = 0, by = {}}
    r.n = r.n + 1
    for _, b in ipairs(list) do
        local k = tostring(b.id)
        local e = r.by[k] or {m = 0, w = 0, f = 0, at = ('%d,%d,%d'):format(b.centerx, b.centery, b.z)}
        e.c, e.o = e.c or 0, e.o or 0
        local op
        for _, j in ipairs(b.jobs) do
            if j.job_type == df.job_type.FireBoltThrower then
                if j.flags.suspend then e.sus = (e.sus or 0) + 1 end
                local w = dfhack.job.getWorker(j)
                if w then
                    if w.pos.z == b.z and math.abs(w.pos.x - b.centerx) <= 1 and math.abs(w.pos.y - b.centery) <= 1 then
                        e.m = e.m + 1
                        op = w
                    else
                        e.w = e.w + 1
                    end
                end
            end
        end
        local front, clear, opclear = false, false, false
        for _, u in ipairs(foes) do
            if in_arc(b, u) then
                front = true
                local ok, block = los(b.centerx, b.centery, b.z, u.pos.x, u.pos.y, u.pos.z)
                if ok then clear = true elseif block then e.block = block end
                if op and not opclear
                    and los(op.pos.x, op.pos.y, op.pos.z, u.pos.x, u.pos.y, u.pos.z, b.centerx, b.centery, b.z) then
                    opclear = true
                    -- the foe a READY gun (manned, operator can see it) has in
                    -- front: distance, angle off the facing, z difference,
                    -- hidden ambusher flag (the next raid's answer to 158)
                    local d = DIRS[b.facing]
                    local dx, dy = u.pos.x - b.centerx, u.pos.y - b.centery
                    local dist = math.sqrt(dx * dx + dy * dy)
                    local cosv = (dx * d[1] + dy * d[2]) / (dist * math.sqrt(d[1] * d[1] + d[2] * d[2]))
                    local hid = false
                    pcall(function() hid = u.flags1.hidden_in_ambush or u.flags1.hidden_ambusher end)
                    e.best = ('d%d a%d dz%d%s'):format(math.floor(dist + 0.5),
                        math.floor(math.deg(math.acos(math.max(-1, math.min(1, cosv)))) + 0.5),
                        u.pos.z - b.z, hid and ' hidden' or '')
                end
                if clear and (opclear or not op) then break end
            end
        end
        if front then e.f = e.f + 1 end
        if clear then e.c = e.c + 1 end
        if opclear then e.o = e.o + 1 end
        -- ready: manned AND its operator sees a foe in the cone, same sample
        e.r = (e.r or 0) + ((op and opclear) and 1 or 0)
        r.by[k] = e
    end
    -- Soldiers' arms during the raid (FIX_PLAN 124, run 508): sieges kept
    -- killing soldiers and every post-mortem came too late to read who
    -- fought with nothing in hand (the 187-05 dead admin fought as an
    -- "Elite Wrestler"). Per sample: soldiers on the map, those holding a
    -- weapon (Weapon or Strapped mode; crossbows ride Strapped), those
    -- within 2 tiles of a foe on their level, and those of them bare.
    pcall(function()
        local W, S = df.inv_item_role_type.Weapon, df.inv_item_role_type.Strapped
        for _, u in ipairs(df.global.world.units.active) do
            if u.military.squad_id ~= -1 and not u.flags1.inactive and not dfhack.units.isDead(u)
                and dfhack.units.isCitizen(u) then
                local armed = false
                for _, inv in ipairs(u.inventory) do
                    if (inv.mode == W or inv.mode == S) and inv.item:getType() == df.item_type.WEAPON then
                        armed = true
                        break
                    end
                end
                local melee = false
                for _, f in ipairs(foes) do
                    if f.pos.z == u.pos.z and math.abs(f.pos.x - u.pos.x) <= 2 and math.abs(f.pos.y - u.pos.y) <= 2 then
                        melee = true
                        break
                    end
                end
                r.sol = (r.sol or 0) + 1
                if armed then r.arm = (r.arm or 0) + 1 end
                if melee then
                    r.mel = (r.mel or 0) + 1
                    if not armed then
                        r.melbare = (r.melbare or 0) + 1
                        r.bare = r.bare or {}
                        local id = tostring(u.id)
                        if r.bare[id] == nil then
                            local n = 0
                            for _ in pairs(r.bare) do n = n + 1 end
                            if n < 8 then r.bare[id] = u.military.squad_id end
                        end
                    end
                end
            end
        end
    end)
    if dry then return r end
    s.raid = r
    save(s)
end

local function flier(u)
    local r = df.creature_raw.find(u.race)
    local c = r and r.caste[u.caste]
    return c and c.flags.FLIER
end

local function on_death(unit_id)
    local u = df.unit.find(unit_id)
    -- isCitizen() is false for a DEAD unit (isSane fails), so it never kept
    -- our own dwarves out: run 525 found "the bolt thrower on the farm
    -- house roof shot down Ilral", a Spearmaster a goblin crossbowman had
    -- shot (191-06-04), counted as a bolt-thrower kill. Skip our own civ
    -- (dwarves, pets, livestock) by civ id.
    if not u or u.civ_id == df.global.plotinfo.civ_id then return end
    local now = df.global.world.frame_counter
    local inc = df.incident.find(u.counters.death_id)
    local killer = inc and inc.criminal or -1
    local cause = inc and inc.death_cause
    local f = state.firers[killer]
    local engine
    if f and now - f.t < 2400 then
        engine = f.engine
    elseif killer == -1 and cause == df.death_type.SHOT and state.last_shot ~= -1 and now - state.last_shot < 600 then
        -- the time-only guess is for deaths with no named killer; a death
        -- whose killer is a unit that never fired an engine (an enemy
        -- crossbowman, a hunter) is not ours to claim
        engine = state.last_shot_engine
    end
    if not engine then return end
    local b = df.building.find(engine)
    local name = dfhack.df2utf(dfhack.units.getReadableName(u))
    local s = load()
    s.kills = (s.kills or 0) + 1
    table.insert(s.log, {t = now, victim = name, flier = flier(u) and true or false, where = where(b)})
    while #s.log > 20 do table.remove(s.log, 1) end
    save(s)
    local fort = 'The fort'
    pcall(function()
        local n = df.global.world.world_data.active_site[0].name
        fort = (dfhack.translation and dfhack.translation.translateName or dfhack.TranslateName)(n, true)
    end)
    notify(('{owner} **%s:** %s shot down %s%s! (bolt-thrower kills so far: %d)'):format(
        fort, where(b), name, flier(u) and ', a flier' or '', s.kills))
    dfhack.gui.showAnnouncement(('%s shot down %s.'):format(where(b), name), COLOR_LIGHTGREEN, false)
end

function status()
    local s = load()
    local last = s.log and s.log[#s.log]
    local out = ('turret watch: %d bolts fired, %d kills%s'):format(s.shots or 0, s.kills or 0,
        last and ('; last: ' .. last.victim .. ' by ' .. last.where) or '')
    -- shots per standing engine (0 = never fired since per-engine counting began)
    local per = {}
    for _, b in ipairs(engines()) do
        local e = s.by and s.by[tostring(b.id)]
        per[#per + 1] = ('%d at %d,%d,%d: %d%s'):format(b.id, b.centerx, b.centery, b.z,
            e and e.n or 0, e and e.last and (' (last ' .. e.last .. ')') or '')
    end
    if #per > 0 then
        out = out .. '\nshots per engine since ' .. (s.by_since or 'now') .. ': ' .. table.concat(per, '; ')
    end
    local function raid_line(r, live)
        local parts = {}
        for k, e in pairs(r.by or {}) do
            parts[#parts + 1] = ('%s at %s: manned %d, walking %d, foes in front %d%s%s'):format(k, e.at or '?', e.m, e.w, e.f,
                e.c and (', clear line %d (operator %d, ready %d%s)%s'):format(e.c, e.o or 0, e.r or 0,
                    e.best and (', last ready foe ' .. e.best) or '', e.block and (', last block ' .. e.block) or '') or '',
                (e.sus or 0) > 0 and (', job suspended %d'):format(e.sus) or '')
        end
        table.sort(parts)
        local arms = ''
        if r.sol then
            local ids = {}
            for id, sq in pairs(r.bare or {}) do ids[#ids + 1] = ('%s (squad %s)'):format(id, tostring(sq)) end
            table.sort(ids)
            arms = ('; soldiers armed %d of %d soldier-samples, in melee %d, bare in melee %d%s'):format(
                r.arm or 0, r.sol, r.mel or 0, r.melbare or 0, #ids > 0 and (': ' .. table.concat(ids, ', ')) or '')
        end
        return ('%s %s..%s, %d samples, shots %d: %s%s'):format(live and 'raid now' or 'raid', r.began or '?',
            r.ended or 'now', r.n or 0, (r.shots1 or s.shots or 0) - (r.shots0 or 0), table.concat(parts, '; '), arms)
    end
    if s.raid then out = out .. '\n' .. raid_line(s.raid, true) end
    if s.raids and #s.raids > 0 then out = out .. '\n' .. raid_line(s.raids[#s.raids], false) end
    if s.unsusp_n then
        out = out .. ('\nsuspended fire jobs: %d unsuspended in all (%d re-suspended later); last %s'):format(
            s.unsusp_n, s.unsusp_again or 0, s.unsusp_last or '?')
    end
    return out
end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    local eventful = require('plugins.eventful')
    eventful.enableEvent(eventful.eventType.UNIT_DEATH, 5)
    eventful.onUnitDeath[KEY] = on_death
    repeatUtil.scheduleEvery(KEY, 3, 'ticks', function() pcall(scan) end)
    print('turret watch: on')
elseif cmd == 'test' then
    -- one raid sample now, alert or not, nothing saved
    local r = sample_raid(engines(), true)
    for k, e in pairs(r.by) do
        print(('%s at %s: manned %d, walking %d, foes in front %d, clear line %d (operator %d, ready %d%s)%s'):format(k, e.at, e.m, e.w,
            e.f, e.c or 0, e.o or 0, e.r or 0, e.best and (', foe ' .. e.best) or '', e.block and (', block ' .. e.block) or ''))
    end
    local ids = {}
    for id, sq in pairs(r.bare or {}) do ids[#ids + 1] = ('%s (squad %s)'):format(id, tostring(sq)) end
    print(('soldiers %d, armed %d, in melee %d, bare in melee %d %s'):format(r.sol or 0, r.arm or 0, r.mel or 0,
        r.melbare or 0, table.concat(ids, ', ')))
elseif cmd == 'suspended' then
    -- dry run of the unsuspend pass: which fire jobs it would unsuspend now
    local n, held, out = unsuspend_fire(engines(), true)
    print(('fire jobs suspended: %d would be unsuspended, %d held'):format(n, held))
    for _, l in ipairs(out) do print('  ' .. l) end
elseif cmd == 'los' then
    -- dfai-turretwatch los X Y Z: per engine, is the point in its cone and is
    -- the line from the engine clear (nothing saved)
    local a = {...}
    local x, y, z = tonumber(a[2]), tonumber(a[3]), tonumber(a[4])
    if not (x and y and z) then qerror('usage: dfai-turretwatch los X Y Z') end
    for _, b in ipairs(engines()) do
        local ok, block = los(b.centerx, b.centery, b.z, x, y, z)
        local opline = ''
        for _, j in ipairs(b.jobs) do
            local w = j.job_type == df.job_type.FireBoltThrower and dfhack.job.getWorker(j)
            if w and w.pos.z == b.z and math.abs(w.pos.x - b.centerx) <= 1 and math.abs(w.pos.y - b.centery) <= 1 then
                local ok2, block2 = los(w.pos.x, w.pos.y, w.pos.z, x, y, z, b.centerx, b.centery, b.z)
                opline = ', operator line ' .. (ok2 and 'clear' or ('blocked at ' .. tostring(block2)))
            end
        end
        print(('%d at %d,%d,%d (%s): in cone %s, line %s%s'):format(b.id, b.centerx, b.centery, b.z, where(b),
            tostring(in_arc(b, {pos = {x = x, y = y, z = z}})), ok and 'clear' or ('blocked at ' .. tostring(block)), opline))
    end
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    pcall(function() require('plugins.eventful').onUnitDeath[KEY] = nil end)
    print('turret watch: off')
else
    print(status())
end
