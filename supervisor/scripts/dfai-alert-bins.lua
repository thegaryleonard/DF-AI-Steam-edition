-- dfai-alert-bins: bins outside the civilian-alert shelter are held (forbidden)
-- while the alert is up, so sheltering haulers stop looping on them.
--
-- Why (ralph run 372): during df-ai's civilian alert every civilian is kept in
-- the alert's burrow ("Safety"). df-ai's Population::civilian_alert takes the
-- tiles round every entrance (and down its stair column) OUT of that burrow on
-- purpose, so nobody shelters in the doorway where raiders walk in. Storerooms
-- that sit beside the entrance stair stay outside it, and DF keeps handing the
-- sheltering haulers StoreItemInBin jobs whose bin stands on those piles: each
-- dwarf takes the job, finds the drop-off outside his burrow and cancels, in a
-- loop. Sculpturebells 125: "Store item in bin: Drop-off inaccessible" was the
-- top cancel (about 5000 of the last 20000 cancel lines), in bursts of 500-5000
-- lines that each start with the battle-stations call-up; one metalcrafter
-- logged 1135 of them, a doctor 482 (time not spent on the wounded). Six bin
-- piles (5 of them flanking the entrance stair) were outside the shelter.
-- DF never offers a FORBIDDEN bin as a drop-off, so holding those bins for the
-- length of the alert ends the loop without touching the shelter rule.
--
-- Every 100 ticks: alert up -> forbid each bin that stands on a stockpile tile
-- outside every alert burrow (not one already forbidden, in a job, carried or
-- built in, and never a bin holding squad gear: soldiers kit up from bins
-- during the alert and are not bound by it), and drop the unworked
-- StoreItemInBin jobs that point at it. Alert down (or after a load with no
-- alert) -> unforbid exactly the bins this script forbade (ids in site data).
-- Owner of the decision: this script; it only ever unforbids its own ids.
--   dfai-alert-bins start | stop | status | dry
--@module = true

local repeatUtil = require('repeat-util')
local utils = require('utils')
local KEY = 'dfai-alert-bins'
local MAX_PER_PASS = 200

local function load()
    local ok, s = pcall(dfhack.persistent.getSiteData, KEY, {})
    if ok and type(s) == 'table' then
        s.held = type(s.held) == 'table' and s.held or {}
        return s
    end
    return {held = {}, last = 'alert bins: state record was unreadable, started over'}
end
local function save(s)
    dfhack.persistent.saveSiteData(KEY, s)
end
local last_err
local function guarded(fn)
    return function()
        local ok, err = pcall(fn)
        err = not ok and tostring(err) or nil
        if err and err ~= last_err then print('[alert-bins] error: ' .. err) end
        last_err = err
    end
end

-- the burrows of the alert in force (empty = no restriction)
local function alert_burrows()
    local a = df.global.plotinfo.alerts
    local al = a.list[a.civ_alert_idx]
    local out = {}
    if not al then return out end
    for _, id in ipairs(al.burrows) do
        for _, b in ipairs(df.global.plotinfo.burrows.list) do
            if b.id == id then out[#out + 1] = b end
        end
    end
    return out
end
-- the shelter as df-ai builds it, for the dry run while no alert is up
local function safety_burrow()
    for _, b in ipairs(df.global.plotinfo.burrows.list) do
        if b.name == 'Safety' then return {b} end
    end
    return {}
end
local function in_any(bs, pos)
    for _, b in ipairs(bs) do
        if dfhack.burrows.isAssignedTile(b, pos) then return true end
    end
    return false
end

local GEAR = {}
for _, t in ipairs({'WEAPON', 'ARMOR', 'HELM', 'GLOVES', 'SHOES', 'PANTS', 'SHIELD', 'AMMO',
        'QUIVER', 'FLASK', 'BACKPACK', 'SIEGEAMMO', 'TRAPCOMP'}) do
    GEAR[df.item_type[t]] = true
end
local function holds_gear(bin)
    for _, c in ipairs(dfhack.items.getContainedItems(bin)) do
        if GEAR[c:getType()] then return true end
    end
    return false
end
local function on_pile(it)
    local b = dfhack.buildings.findAtTile(it.pos)
    return b and b:getType() == df.building_type.Stockpile and b or nil
end
-- bins a sheltering hauler could be sent to but may not reach
local function outside_bins(bs)
    local list = {}
    for _, it in ipairs(df.global.world.items.other.BIN) do
        local f = it.flags
        if f.on_ground and not f.forbid and not f.in_job and not f.in_inventory and not f.construction
            and not f.in_building and not f.garbage_collect and not f.removed
            and not in_any(bs, it.pos) and on_pile(it) and not holds_gear(it) then
            list[#list + 1] = it
            if #list >= MAX_PER_PASS then break end
        end
    end
    return list
end
-- unworked StoreItemInBin jobs whose bin is one of `ids`
local function drop_jobs(ids)
    local n = 0
    local doomed = {}
    for _, j in utils.listpairs(df.global.world.jobs.list) do
        if j.job_type == df.job_type.StoreItemInBin and not dfhack.job.getWorker(j) then
            for _, ji in ipairs(j.items) do
                if ids[ji.item.id] then doomed[#doomed + 1] = j break end
            end
        end
    end
    for _, j in ipairs(doomed) do
        if dfhack.job.removeJob(j) then n = n + 1 end
    end
    return n
end

local function release(s, why)
    local n = 0
    for sid in pairs(s.held) do
        local it = df.item.find(tonumber(sid))
        if it and it.flags.forbid then it.flags.forbid = false n = n + 1 end
    end
    s.held = {}
    s.last = ('alert bins: %d bin(s) freed (%s), %d.%d'):format(n, why, df.global.cur_year, df.global.cur_year_tick)
    save(s)
end

local function step(test_bs)
    local s = load()
    local bs = test_bs or alert_burrows()
    if #bs == 0 then
        -- (a `test` pass holds bins for 50 ticks with no alert up)
        local now = df.global.cur_year * 403200 + df.global.cur_year_tick
        if next(s.held) and not (s.testing and now - s.testing < 200 and now >= s.testing) then release(s, 'no alert') end
        return
    end
    local list = outside_bins(bs)
    if #list == 0 then return end
    local ids = {}
    for _, it in ipairs(list) do
        it.flags.forbid = true
        ids[it.id] = true
        s.held[tostring(it.id)] = true
    end
    local jobs = drop_jobs(ids)
    local total = 0
    for _ in pairs(s.held) do total = total + 1 end
    s.passes = (s.passes or 0) + 1
    s.total = (s.total or 0) + #list
    s.last = ('alert bins: %d bin(s) outside the shelter held during the alert (%d new, %d unworked store job(s) dropped), %d.%d'):format(
        total, #list, jobs, df.global.cur_year, df.global.cur_year_tick)
    save(s)
end

function status()
    local s = load()
    local n = 0
    for _ in pairs(s.held) do n = n + 1 end
    local up = #alert_burrows() > 0
    return (s.last or 'alert bins: nothing held yet') .. ('\nalert %s; %d bin(s) held now; %d held in all'):format(
        up and 'UP' or 'down', n, s.total or 0) .. (s.test and ('\n' .. s.test) or '')
end

if dfhack_flags.module then return end
local cmd = ({...})[1]
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 100, 'ticks', guarded(step))
    print('alert bins: watching (every 100 ticks)')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    dfhack.timeout(1, 'ticks', guarded(function() local s = load() if next(s.held) then release(s, 'stopped') end end))
    print('alert bins: stopped; held bins are freed on the next tick')
elseif cmd == 'test' then
    -- one real hold pass against df-ai's Safety burrow with no alert up, freed
    -- again 50 ticks later (the loop's own release path); result in status
    if #alert_burrows() > 0 then print('an alert is up: not testing') return end
    dfhack.timeout(1, 'ticks', guarded(function()
        step(safety_burrow())
        local t = load()
        local held = 0
        for _ in pairs(t.held) do held = held + 1 end
        t.test = ('test %d.%d: %s'):format(df.global.cur_year, df.global.cur_year_tick, t.last or '?')
        t.testing = df.global.cur_year * 403200 + df.global.cur_year_tick
        save(t)
        dfhack.timeout(50, 'ticks', guarded(function()
            local s = load()
            local still = 0
            for sid in pairs(s.held) do
                local it = df.item.find(tonumber(sid))
                if it and it.flags.forbid then still = still + 1 end
            end
            s.testing = nil
            release(s, 'test over')
            s.test = s.test .. (' | after 50 ticks %d of %d still forbidden, then %s'):format(still, held, s.last)
            save(s)
        end))
    end))
    print('alert bins: test pass on the next tick, freed 50 ticks later; see status')
elseif cmd == 'dry' then
    -- which bins the next alert would hold (alert burrows, else df-ai's Safety burrow)
    local bs = alert_burrows()
    local which = 'alert'
    if #bs == 0 then bs, which = safety_burrow(), 'Safety (no alert up)' end
    if #bs == 0 then print('no shelter burrow yet') return end
    local per = {}
    local list = outside_bins(bs)
    for _, it in ipairs(list) do
        local p = on_pile(it)
        per[p.id] = (per[p.id] or 0) + 1
    end
    print(('%d bin(s) on piles outside %s would be held:'):format(#list, which))
    for id, n in pairs(per) do
        local p = df.building.find(id)
        print(('  pile %d at %d,%d,%d: %d bin(s)'):format(id, p.x1, p.y1, p.z, n))
    end
else
    print(status())
end
