-- dfai-digboost: dig jobs that nobody picks up get "do now", a few at a time.
--
-- Wetpage 164 (17 citizens, all 12 miners also farm and haul): 173-177 Dig
-- jobs, reachable, miners holding picks, MINE labor on every tick - and 0
-- worked across ~10 real minutes, in several runs. Fresh re-designated jobs
-- next to an idle miner sat 90 s unworked; setting the designation priority
-- to 1 on posted jobs changed nothing; the same jobs with do_now were dug
-- within 15 s. In a small fort every miner always has another job to take
-- (prioritize's ~40 do_now job types, farming, hauling), so plain dig jobs
-- starve: the memorial hall for the ghosts stayed 0 of 45 dug while a ghost
-- scared a dwarf to death.
--
-- Every 200 ticks: dig-type jobs waiting unworked for WAIT ticks get do_now,
-- until the boosted-or-worked dig jobs reach a budget of half the miners
-- (min 1), so digging takes a share of the miners' time but never all
-- of it (farms and drink keep going). Ordered digs come first: a job whose
-- designation priority was set above normal (dfai-build stamps 2000 on its
-- rooms, e.g. the memorial hall for ghosts) within NEAR of the fort; then
-- the job nearest the fort (median citizen position, z counted x3), then
-- the most urgent designation priority. Hidden tiles are never boosted
-- (nobody can reach them until the tile in front is dug). Distance first: the first version took priority first and sent the
-- miners to far cavern-ore and deep-dig marks at the map edge and z23
-- (dfai-deepfort hurries its own marks). A boosted job nobody has taken
-- after two days gets its do_now back off and is left alone for ten days
-- (unreachable or walled in, say). Skips suspended jobs and jobs within
-- 15 tiles / 5 z of a seen great danger (dfai-cavern-ore's beast rule:
-- far digs fed a beast miners one by one). Owner of do_now on dig jobs is
-- whoever sets it first: this script never clears do_now it didn't set
-- (dfai-deepfort's hurry_jobs also sets it on its own shaft).
--   dfai-digboost start | stop | status | now
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-digboost'
local WAIT = 1200        -- one game day unworked before a boost
local BEAST_R, BEAST_Z = 15, 5
local NEAR = 80          -- ordered digs farther than this wait their turn by distance

local G = rawget(_G, 'dfai_digboost') or {seen = {}, boosted = {}, skip = {}, last = 'idle', total = 0}
G.skip = G.skip or {}
rawset(_G, 'dfai_digboost', G)

local DIG = {
    [df.job_type.Dig] = true, [df.job_type.DigChannel] = true, [df.job_type.CarveRamp] = true,
    [df.job_type.CarveUpwardStaircase] = true, [df.job_type.CarveDownwardStaircase] = true,
    [df.job_type.CarveUpDownStaircase] = true,
}

local function now() return df.global.cur_year * 403200 + df.global.cur_year_tick end

local function miners()
    local n = 0
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        if u.status.labors.MINE then n = n + 1 end
    end
    return n
end

local function beasts()
    local list = {}
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and not u.flags1.caged and dfhack.units.isGreatDanger(u) then
            local f = dfhack.maps.getTileFlags(u.pos)
            if f and not f.hidden then list[#list + 1] = u.pos end
        end
    end
    return list
end

local function near_beast(p, bl)
    for _, b in ipairs(bl) do
        if math.abs(b.x - p.x) <= BEAST_R and math.abs(b.y - p.y) <= BEAST_R and math.abs(b.z - p.z) <= BEAST_Z then return true end
    end
    return false
end

-- median citizen position: where the fort lives
local function centre()
    local xs, ys, zs = {}, {}, {}
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        xs[#xs + 1] = u.pos.x ys[#ys + 1] = u.pos.y zs[#zs + 1] = u.pos.z
    end
    if #xs == 0 then return nil end
    table.sort(xs) table.sort(ys) table.sort(zs)
    local m = #xs // 2 + 1
    return {x = xs[m], y = ys[m], z = zs[m]}
end

local function prio(p)
    local b = dfhack.maps.getTileBlock(p)
    if not b then return 4000 end
    for _, e in ipairs(b.block_events) do
        if e:getType() == df.block_square_event_type.designation_priority then
            local v = e.priority[p.x % 16][p.y % 16]
            return v > 0 and v or 4000
        end
    end
    return 4000
end

function tick()
    local ok, err = pcall(function()
        local t = now()
        local m = miners()
        local budget = math.max(1, (m + 1) // 2)
        local busy, waiting, live = 0, {}, {}
        local l = df.global.world.jobs.list.next
        while l do
            local j = l.item
            if j and DIG[j.job_type] then
                live[j.id] = true
                G.seen[j.id] = G.seen[j.id] or t
                local b = G.boosted[j.id]
                if dfhack.job.getWorker(j) then
                    busy = busy + 1
                    if b then G.boosted[j.id] = t end   -- taken: restart its clock
                elseif b and t - b < 2 * WAIT then
                    busy = busy + 1
                elseif b then
                    -- boosted two days, never taken: ours to take back
                    j.flags.do_now = false
                    G.boosted[j.id] = nil
                    G.skip[j.id] = t
                elseif not j.flags.suspend and not j.flags.do_now and t - G.seen[j.id] >= WAIT
                    and not (G.skip[j.id] and t - G.skip[j.id] < 10 * WAIT) then
                    waiting[#waiting + 1] = j
                end
            end
            l = l.next
        end
        for id in pairs(G.seen) do if not live[id] then G.seen[id] = nil end end
        for id in pairs(G.boosted) do if not live[id] then G.boosted[id] = nil end end
        for id in pairs(G.skip) do if not live[id] then G.skip[id] = nil end end
        local added = 0
        if m > 0 and busy < budget and #waiting > 0 then
            local bl = beasts()
            local c0 = centre() or waiting[1].pos
            local cand = {}
            for _, j in ipairs(waiting) do
                local f = dfhack.maps.getTileFlags(j.pos)
                if f and not f.hidden and not near_beast(j.pos, bl) then
                    local d = math.abs(j.pos.x - c0.x) + math.abs(j.pos.y - c0.y) + 3 * math.abs(j.pos.z - c0.z)
                    local p = prio(j.pos)
                    cand[#cand + 1] = {j = j, d = d, p = p, o = (p < 4000 and d <= NEAR) and 0 or 1, w = t - G.seen[j.id]}
                end
            end
            table.sort(cand, function(a, b)
                if a.o ~= b.o then return a.o < b.o end
                if a.d ~= b.d then return a.d < b.d end
                if a.p ~= b.p then return a.p < b.p end
                if a.w ~= b.w then return a.w > b.w end
                return a.j.id < b.j.id
            end)
            for _, c in ipairs(cand) do
                if busy >= budget then break end
                c.j.flags.do_now = true
                G.boosted[c.j.id] = t
                busy = busy + 1
                added = added + 1
            end
        end
        G.total = G.total + added
        local nb = 0 for _ in pairs(G.boosted) do nb = nb + 1 end
        local ns = 0 for _ in pairs(G.skip) do ns = ns + 1 end
        G.last = ('%d miner%s, %d dig job%s waiting over a day; %d boosted now (budget %d)%s; %d boosted since load')
            :format(m, m == 1 and '' or 's', #waiting, #waiting == 1 and '' or 's', nb, budget,
                added > 0 and ('; +' .. added) or '', G.total) .. (ns > 0 and ('; %d never taken, left alone'):format(ns) or '')
    end)
    if not ok then G.last = 'error: ' .. tostring(err) end
end

function status() return 'dig boost: ' .. G.last end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 200, 'ticks', tick)
    print('dig boost: watching')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    G.last = 'stopped'
    print('dig boost: stopped (boosted jobs keep do_now)')
elseif cmd == 'now' then
    tick()
    print(status())
else
    print(status())
end
