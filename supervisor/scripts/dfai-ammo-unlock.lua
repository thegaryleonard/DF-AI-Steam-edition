-- dfai-ammo-unlock: frees squad bolts stuck in "store squad equipment" jobs.
-- DF pairs each marksdwarf with stacks from the squad's ammo assignment and
-- makes a StoreSquadEquipmentItem job to carry loose assigned stacks to the
-- barracks chest. Those jobs can sit with no worker for years, and a stack
-- held by a job can't be picked up, so the soldier who was paired with it
-- waits with an empty quiver (Chantedink 226: 58 of 60 marksdwarves).
-- Each pass, for squads in uniform this month, an assigned ammo stack held
-- by a store job that has had no worker for a game day is dropped from the
-- squad's assignment (and its pairing) and the job is removed; DF then
-- assigns free stacks, which the soldiers pick up (run 103: squad 35 went
-- from 0 to 7 of 10 quivers filled in ~6000 ticks).
-- Editing a squad's ammo lists makes DF re-pair its stacks, and a member
-- already walking to pick up gear then cancels with "Equipment mismatch"
-- (run 105: ~1 a year before this script, ~22 in its first game year, all
-- by marksdwarves of the squads it edits). So a squad with a member on a
-- PickupEquipment job is left for a later pass (at most MAX_DEFER passes).
--   dfai-ammo-unlock start | stop | status
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-ammo-unlock'
local WAIT = 1200 -- ticks a store job must sit workerless before we act
local MAX_DEFER = 6 -- passes a squad may wait for its members' pickups

state = state or {seen = {}, freed = 0, passes = 0, last = 'not run yet'}
state.defer = state.defer or {}
state.deferred = state.deferred or 0

local function erase_val(vec, id)
    for i = #vec - 1, 0, -1 do
        if vec[i] == id then vec:erase(i) return true end
    end
    return false
end

local function in_uniform(sq)
    local r = sq.schedule.routine[sq.cur_routine_idx]
    if not r then return false end
    local m = df.global.cur_year_tick // 33600
    return r.month[m].uniform_mode == 0
end

local function squad_units(sq)
    local t = {}
    for _, p in ipairs(sq.positions) do
        local hf = p.occupant >= 0 and df.historical_figure.find(p.occupant)
        local u = hf and df.unit.find(hf.unit_id)
        if u then t[#t + 1] = u end
    end
    return t
end

local function picking_up(units)
    for _, u in ipairs(units) do
        local j = u.job.current_job
        if j and j.job_type == df.job_type.PickupEquipment then return true end
    end
    return false
end

local function squad_has_held(sq, held)
    for _, spec in ipairs(sq.ammo.ammunition) do
        for _, id in ipairs(spec.assigned) do
            if held[id] then return true end
        end
    end
    return false
end

local function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local ok, err = pcall(function()
        local now = df.global.world.frame_counter
        -- workerless store jobs, by the item they hold
        local held, alive = {}, {}
        local link = df.global.world.jobs.list.next
        while link do
            local j = link.item
            if j and j.job_type == df.job_type.StoreSquadEquipmentItem and #j.items > 0
                    and not dfhack.job.getWorker(j) then
                alive[j.id] = true
                local first = state.seen[j.id]
                if not first then state.seen[j.id] = now
                elseif now - first >= WAIT then
                    local it = j.items[0].item
                    if it:getType() == df.item_type.AMMO then held[it.id] = j end
                end
            end
            link = link.next
        end
        for id in pairs(state.seen) do if not alive[id] then state.seen[id] = nil end end

        local freed, squads = 0, 0
        local gid = df.global.plotinfo.group_id
        for _, sq in ipairs(df.global.world.squads.all) do
            local go = sq.entity_id == gid and #sq.ammo.ammunition > 0 and in_uniform(sq)
                and squad_has_held(sq, held)
            local units = go and squad_units(sq) or nil
            if go and picking_up(units) and (state.defer[sq.id] or 0) < MAX_DEFER then
                state.defer[sq.id] = (state.defer[sq.id] or 0) + 1
                state.deferred = state.deferred + 1
                go = false
            end
            if go then
                state.defer[sq.id] = nil
                local n = 0
                for _, spec in ipairs(sq.ammo.ammunition) do
                    local a = spec.assigned
                    for i = #a - 1, 0, -1 do
                        local id = a[i]
                        local j = held[id]
                        if j then
                            a:erase(i)
                            local ai, au = sq.ammo.ammo_items, sq.ammo.ammo_units
                            for k = #ai - 1, 0, -1 do
                                if ai[k] == id then ai:erase(k); au:erase(k) end
                            end
                            for _, u in ipairs(units) do
                                erase_val(u.uniform.uniform_pickup, id)
                                for _, v in pairs(u.uniform.uniforms) do erase_val(v, id) end
                            end
                            state.seen[j.id] = nil
                            held[id] = nil
                            dfhack.job.removeJob(j)
                            n = n + 1
                        end
                    end
                end
                if n > 0 then squads = squads + 1; freed = freed + n end
            end
        end
        state.passes = state.passes + 1
        state.freed = state.freed + freed
        if freed > 0 then
            state.last = ('freed %d bolt stack(s) for %d squad(s) at %d-%d'):format(freed, squads, df.global.cur_year, df.global.cur_year_tick)
        end
    end)
    if not ok then state.last = 'error: ' .. tostring(err) end
end

function status()
    local n = 0
    for _ in pairs(state.seen) do n = n + 1 end
    return ('ammo-unlock: %d stack(s) freed in %d passes; %d idle store job(s) watched; %d pass(es) waited for pickups; last: %s')
        :format(state.freed, state.passes, n, state.deferred, state.last)
end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 600, 'ticks', tick)
    dfhack.timeout(5, 'ticks', tick)
    print('ammo-unlock: watching')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    print('ammo-unlock: stopped')
else
    print(status())
end
