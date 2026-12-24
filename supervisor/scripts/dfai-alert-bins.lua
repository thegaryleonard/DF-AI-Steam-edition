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
--
-- Bins holding squad gear can't be forbidden (soldiers kit up from them), and
-- they are the likely rest of the loop (run 373: 796 cancels in the 126-04-09 alert,
-- 730 of them by three civilians; cancellers stood inside the shelter, some
-- 1-5 tiles from the entrance armor pile, whose 6 bins hold 196 squad-assigned
-- pieces): loose clothing and armour inside the fort still
-- wants that pile. Their PILES are set to "take from links only" for the alert
-- instead (no new loose item is sent there; what is stored stays, and soldiers
-- still take their gear out), then set back. Only piles this script switched
-- are switched back (ids in site data `links`).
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
        s.links = type(s.links) == 'table' and s.links or {}
        return s
    end
    return {held = {}, links = {}, last = 'alert bins: state record was unreadable, started over'}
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
    local list, gear = {}, {}
    for _, it in ipairs(df.global.world.items.other.BIN) do
        local f = it.flags
        if f.on_ground and not f.forbid and not f.in_job and not f.in_inventory and not f.construction
            and not f.in_building and not f.garbage_collect and not f.removed
            and not in_any(bs, it.pos) and on_pile(it) then
            if holds_gear(it) then
                gear[#gear + 1] = it
            else
                list[#list + 1] = it
            end
            if #list + #gear >= MAX_PER_PASS then break end
        end
    end
    return list, gear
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
    local n, np = 0, 0
    for sid in pairs(s.held) do
        local it = df.item.find(tonumber(sid))
        if it and it.flags.forbid then it.flags.forbid = false n = n + 1 end
    end
    for sid in pairs(s.links) do
        local p = df.building.find(tonumber(sid))
        if p and p:getType() == df.building_type.Stockpile and p.stockpile_flag.use_links_only then
            p.stockpile_flag.use_links_only = false
            np = np + 1
        end
    end
    s.held = {}
    s.links = {}
    s.last = ('alert bins: %d bin(s) freed, %d gear pile(s) back to normal (%s), %d.%d'):format(
        n, np, why, df.global.cur_year, df.global.cur_year_tick)
    save(s)
end

local function step(test_bs)
    local s = load()
    local bs = test_bs or alert_burrows()
    if #bs == 0 then
        -- (a `test` pass holds bins for 50 ticks with no alert up)
        local now = df.global.cur_year * 403200 + df.global.cur_year_tick
        if (next(s.held) or next(s.links)) and not (s.testing and now - s.testing < 200 and now >= s.testing) then release(s, 'no alert') end
        return
    end
    local list, gear = outside_bins(bs)
    local ids = {}
    for _, it in ipairs(list) do
        it.flags.forbid = true
        ids[it.id] = true
        s.held[tostring(it.id)] = true
    end
    local newp = 0
    for _, it in ipairs(gear) do
        local p = on_pile(it)
        if p and not p.stockpile_flag.use_links_only then
            p.stockpile_flag.use_links_only = true
            s.links[tostring(p.id)] = true
            newp = newp + 1
        end
        if p and s.links[tostring(p.id)] then ids[it.id] = true end
    end
    if #list == 0 and newp == 0 then
        -- still drop fresh unworked store jobs aimed at the switched piles' bins
        if next(ids) then drop_jobs(ids) end
        return
    end
    local jobs = drop_jobs(ids)
    local total, piles = 0, 0
    for _ in pairs(s.held) do total = total + 1 end
    for _ in pairs(s.links) do piles = piles + 1 end
    s.passes = (s.passes or 0) + 1
    s.total = (s.total or 0) + #list
    s.last = ('alert bins: %d bin(s) outside the shelter held during the alert (%d new), %d gear pile(s) on links only (%d new), %d unworked store job(s) dropped, %d.%d'):format(
        total, #list, piles, newp, jobs, df.global.cur_year, df.global.cur_year_tick)
    save(s)
end

function status()
    local s = load()
    local n, np = 0, 0
    for _ in pairs(s.held) do n = n + 1 end
    for _ in pairs(s.links) do np = np + 1 end
    local up = #alert_burrows() > 0
    return (s.last or 'alert bins: nothing held yet') .. ('\nalert %s; %d bin(s) held and %d gear pile(s) on links only now; %d held in all'):format(
        up and 'UP' or 'down', n, np, s.total or 0) .. (s.test and ('\n' .. s.test) or '')
end

if dfhack_flags.module then return end
local cmd = ({...})[1]
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 100, 'ticks', guarded(step))
    print('alert bins: watching (every 100 ticks)')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    dfhack.timeout(1, 'ticks', guarded(function() local s = load() if next(s.held) or next(s.links) then release(s, 'stopped') end end))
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
            local still, lp = 0, 0
            for sid in pairs(s.held) do
                local it = df.item.find(tonumber(sid))
                if it and it.flags.forbid then still = still + 1 end
            end
            for sid in pairs(s.links) do
                local p = df.building.find(tonumber(sid))
                if p and p.stockpile_flag.use_links_only then lp = lp + 1 end
            end
            s.testing = nil
            release(s, 'test over')
            s.test = s.test .. (' | after 50 ticks %d of %d still forbidden, %d pile(s) still links only, then %s'):format(still, held, lp, s.last)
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
    local per, gp = {}, {}
    local list, gear = outside_bins(bs)
    for _, it in ipairs(list) do
        local p = on_pile(it)
        per[p.id] = (per[p.id] or 0) + 1
    end
    for _, it in ipairs(gear) do
        local p = on_pile(it)
        gp[p.id] = (gp[p.id] or 0) + 1
    end
    print(('%d bin(s) on piles outside %s would be held:'):format(#list, which))
    for id, n in pairs(per) do
        local p = df.building.find(id)
        print(('  pile %d at %d,%d,%d: %d bin(s)'):format(id, p.x1, p.y1, p.z, n))
    end
    print(('%d gear bin(s) stay free; their pile(s) would take from links only:'):format(#gear))
    for id, n in pairs(gp) do
        local p = df.building.find(id)
        print(('  pile %d at %d,%d,%d: %d gear bin(s)%s'):format(id, p.x1, p.y1, p.z, n,
            p.stockpile_flag.use_links_only and ' (already links only)' or ''))
    end
else
    print(status())
end
