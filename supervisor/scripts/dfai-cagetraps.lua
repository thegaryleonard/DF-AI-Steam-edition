-- dfai-cagetraps: no "Load cage trap" job while there is no empty cage.
--
-- Wetpage after the 163 siege: 102 goblins caged, 134 cage traps, 58 of
-- them sprung with no cage, and 0 empty cages free. DF keeps posting
-- "Load cage trap" jobs for the sprung traps; a dwarf takes one, cancels
-- at once ("Needs empty cage") and takes the next: ~3000 cancels in the
-- recent gamelog, and the fort's idle miners were the ones looping, so 173
-- dig jobs (a memorial hall for ghosts that had begun killing) sat unworked.
--
-- Every 100 ticks: count FREE empty cages (no unit or item inside, not in a
-- building or job, not forbidden, dumped or a trader's). Unworked
-- LoadCageTrap jobs beyond that count are suspended; held ones are
-- released, oldest first, as cages turn up. Nothing else in df-ai suspends
-- LoadCageTrap jobs, so a suspended one is taken as ours (that survives a
-- reload), except jobs dfai-yardwatch holds (it releases its own). The
-- cages come from df-ai's stocks (MakeCage) and from the pit emptying
-- prisoners' cages; this script makes nothing.
--   dfai-cagetraps start | stop | status | now
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-cagetraps'

local G = rawget(_G, 'dfai_cagetraps') or {held = 0, last = 'idle'}
rawset(_G, 'dfai_cagetraps', G)

local function free_empty_cages()
    local n = 0
    for _, it in ipairs(df.global.world.items.other.CAGE) do
        local f = it.flags
        if not (f.in_building or f.in_job or f.forbid or f.dump or f.trader or f.removed or f.garbage_collect
            or f.construction or f.in_inventory or f.hostile or f.owned) then
            local full = false
            for _, r in ipairs(it.general_refs) do
                local t = r:getType()
                if t == df.general_ref_type.CONTAINS_UNIT or t == df.general_ref_type.CONTAINS_ITEM then full = true break end
            end
            if not full then n = n + 1 end
        end
    end
    return n
end

-- jobs dfai-yardwatch is holding (it keys them by tostring(job id))
local function yard_held()
    local ok, s = pcall(dfhack.persistent.getSiteData, 'dfai-yardwatch', {held = {}})
    return ok and s and s.held or {}
end

local function each_load_job(fn)
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and j.job_type == df.job_type.LoadCageTrap then fn(j) end
        l = l.next
    end
end

function tick()
    local ok, err = pcall(function()
        local cages = free_empty_cages()
        local yard = yard_held()
        local jobs = {}
        each_load_job(function(j) if not dfhack.job.getWorker(j) then jobs[#jobs + 1] = j end end)
        table.sort(jobs, function(a, b) return a.id < b.id end)
        -- the first `cages` unworked jobs may run, the rest wait
        local allowed, held, released = cages, 0, 0
        for _, j in ipairs(jobs) do
            if yard[tostring(j.id)] then
                -- dfai-yardwatch's hold, not ours
            elseif allowed > 0 then
                allowed = allowed - 1
                if j.flags.suspend then j.flags.suspend = false released = released + 1 end
            else
                j.flags.suspend = true
                held = held + 1
            end
        end
        G.held = held
        G.last = ('%d empty cage%s free; %d reload job%s waiting for a cage%s'):format(cages, cages == 1 and '' or 's',
            held, held == 1 and '' or 's', released > 0 and ('; %d released'):format(released) or '')
    end)
    if not ok then G.last = 'error: ' .. tostring(err) end
end

function holding() return (G.held or 0) > 0 end

function status() return 'cage traps: ' .. G.last end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 100, 'ticks', tick)
    print('cage traps: watching')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    local yard = yard_held()
    each_load_job(function(j) if j.flags.suspend and not yard[tostring(j.id)] then j.flags.suspend = false end end)
    G.held = 0
    G.last = 'stopped'
    print('cage traps: stopped, held jobs released')
elseif cmd == 'now' then
    tick()
    print(status())
else
    print(status())
end
