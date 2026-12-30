-- dfai-toollabor: mining, woodcutting and hunting go to civilians, matched
-- to the tools the fort has.
--
-- A dwarf in a squad won't take up a pick, an axe or a crossbow for work, but
-- autolabor only counts a dwarf as military by profession, and militia keep
-- their civilian ones: it handed woodcutting to soldiers. Channelevened (183
-- dwarves, nearly all in squads) had 4 of 5 woodcutters in squads, one of its
-- two axes locked in a squad's uniform, 70 trees marked and none felled, and
-- no wood for a year: no beds, bins, barrels or charcoal, so no metal, so no
-- new axes.
--
-- So these three labors are taken out of autolabor (`autolabor X disable`:
-- it never touches a disabled labor) and set here, once a game day: as many
-- civilians as there are tools for (up to a share of the fort), the ones who
-- already have the labor first, then the most skilled; never soldiers. An
-- axe or pick held in a squad's uniform list while civilians lack one is
-- taken back out of it.
-- While dig jobs wait unworked, MINE goes to more civilians (dig_demand);
-- tools are never put into a dwarf's hands (owner, RALPH Q19).
--   dfai-toollabor start | status | now
--   dfai-toollabor want MINE <n>   (another script asks for more miners for a while)
--@module = true

local repeatUtil = require('repeat-util')
local utils = require('utils')
local KEY = 'dfai-toollabor'
local L = df.unit_labor
local LABORS = {
    {labor = L.MINE, name = 'MINE', skill = df.job_skill.MINING, share = 12, min = 3, max = 12, demand_max = 24},
    {labor = L.CUTWOOD, name = 'CUTWOOD', skill = df.job_skill.AXE, share = 20, min = 2, max = 8},
    {labor = L.HUNT, name = 'HUNT', skill = nil, share = 0, min = 1, max = 1},
}

local function load() return dfhack.persistent.getSiteData(KEY, {want = {}}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end

-- A dwarf with no working hand (both lost or their motor nerves cut) can't
-- hold a pick, an axe or a crossbow, and one who can't stand can't walk to a
-- dig face. Faintbridges 187 (ralph run 507): a miner with both hands' nerves
-- severed kept MINE (skilled, so sorted first) and filled one of the 24
-- miner places for good while carrying no pick. Same test as df-ai's
-- unfit_labors (population_labors.cpp).
function fit_for_tools(u)
    local s = u.status2
    if s.limbs_grasp_max > 0 and s.limbs_grasp_count == 0 then return false end
    if s.limbs_stand_max > 0 and s.limbs_stand_count == 0 then return false end
    return true
end

local function adult_civilian(u)
    return dfhack.units.isCitizen(u) and not dfhack.units.isChild(u) and not dfhack.units.isBaby(u)
        and dfhack.units.isSane(u) and u.military.squad_id == -1 and u.mood == -1
        and fit_for_tools(u)
end

-- nobles have their own work (the bookkeeper was made a miner, and df-ai
-- never appoints a miner bookkeeper), so they come last, the busy posts
-- after the rest. But last, not never: at a 7-dwarf embark df-ai makes
-- every dwarf a noble, and Laudedmetal sat 5 months with 1054 tiles marked,
-- 3 picks, nothing dug and all 7 idle, because no one was allowed to mine.
local BUSY_POSTS = {BOOKKEEPER = true, MANAGER = true, BROKER = true, CHIEF_MEDICAL_DWARF = true}
local function noble_tier(u)
    local tier = 0
    for _, np in ipairs(dfhack.units.getNoblePositions(u) or {}) do
        local code = np.position and np.position.code or ''
        tier = math.max(tier, BUSY_POSTS[code] and 2 or 1)
    end
    return tier
end

-- tools of a kind that aren't training weapons, with where they are
local function squad_assigned()
    local set = {}
    for _, id in ipairs(df.global.plotinfo.equipment.items_assigned.WEAPON) do set[id] = true end
    -- a squad position's own list holds it too (that's where the game put
    -- Channelevened's axe)
    for _, sid in ipairs(df.global.plotinfo.main.fortress_entity.squads) do
        local sq = df.squad.find(sid)
        for _, p in ipairs(sq and sq.positions or {}) do
            for _, id in ipairs(p.equipment.assigned_items) do set[id] = true end
        end
    end
    return set
end
-- usable tools of a kind (not training weapons, not held by a soldier, not in
-- a squad's uniform list), and the ones locked in squad uniform lists
local function tools(skill)
    local assigned = squad_assigned()
    local usable, locked = 0, {}
    for _, w in ipairs(df.global.world.items.other.WEAPON) do
        if w.subtype.skill_melee == skill and not w.subtype.flags.TRAINING and not w.flags.garbage_collect and not w.flags.forbid then
            -- a tool marked for melting is never picked up for work: unmark it
            if w.flags.melt and not w.flags.in_job then dfhack.items.cancelMelting(w) end
            local h = dfhack.items.getHolderUnit(w)
            if h then
                if dfhack.units.isCitizen(h) and h.military.squad_id == -1 then usable = usable + 1 end
            elseif assigned[w.id] then
                locked[#locked + 1] = w
            elseif not w.flags.in_building then
                -- owner (RALPH Q20): no script moves a tool out of a bin (that
                -- was a teleport); a pick or axe in a bin stays where it is
                usable = usable + 1
            end
        end
    end
    return usable, locked
end

-- an axe or pick a squad keeps in its uniform list (the game's own uniform
-- assignment does it; df-ai never does) goes back to the stockpile
local function release_from_squads(items)
    local ids = {}
    for _, w in ipairs(items) do ids[w.id] = true end
    local n = 0
    for _, sid in ipairs(df.global.plotinfo.main.fortress_entity.squads) do
        local sq = df.squad.find(sid)
        for _, p in ipairs(sq and sq.positions or {}) do
            for i = #p.equipment.assigned_items - 1, 0, -1 do
                if ids[p.equipment.assigned_items[i]] then p.equipment.assigned_items:erase(i) n = n + 1 end
            end
            for _, spec in ipairs(p.equipment.uniform.weapon) do
                for i = #spec.assigned - 1, 0, -1 do if ids[spec.assigned[i]] then spec.assigned:erase(i) end end
            end
        end
    end
    local eq = df.global.plotinfo.equipment
    for id in pairs(ids) do
        local v = eq.items_assigned.WEAPON
        for i = #v - 1, 0, -1 do if v[i] == id then v:erase(i) end end
    end
    if n > 0 then eq.update.weapon = true end
    return n
end

-- the game's work detail for a labor ("Miners", "Woodcutters", "Hunters"),
-- when it's the "only selected do this" kind
local function detail_for(labor)
    local ok, li = pcall(function() return df.global.plotinfo.labor_info end)
    if not ok or not li then return nil end
    for _, wd in ipairs(li.work_details) do
        if wd.allowed_labors[labor] and wd.flags.mode == df.work_detail_mode.OnlySelectedDoesThis then return wd end
    end
end

-- df-ai runs the game's own labor system now (autolabor off; user: "the
-- games normal labor system will handle things that dont need a specific
-- role"): the work detail's members are the ones given the labor here, so
-- the game agrees with us about who mines
local function sync_detail(labor, on)
    local wd = detail_for(labor)
    if not wd then return end
    for i = #wd.assigned_units - 1, 0, -1 do
        if not on[wd.assigned_units[i]] then wd.assigned_units:erase(i) end
    end
    for id in pairs(on) do
        local found = false
        for _, a in ipairs(wd.assigned_units) do if a == id then found = true break end end
        if not found then wd.assigned_units:insert('#', id) end
    end
    -- assigned_units MUST stay sorted: DF finds members by binary search when
    -- it recomputes labors from the work details, and strips the labor from
    -- every member it can't find. Appending left Laudedmetal's Miners list
    -- out of order: all 8 miners lost MINE minutes after each step, and 140
    -- dig jobs sat untaken while they hauled and planted.
    local ids = {}
    for _, a in ipairs(wd.assigned_units) do ids[#ids + 1] = a end
    table.sort(ids)
    for i, a in ipairs(ids) do wd.assigned_units[i - 1] = a end
end

local function skill_of(u, sk)
    if not sk then return 0 end
    return dfhack.units.getNominalSkill(u, sk, true)
end

-- a tool of this skill in the unit's hands
local function holds_tool(u, skill)
    for _, inv in ipairs(u.inventory) do
        local it = inv.item
        if df.item_weaponst:is_instance(it) and it.subtype.skill_melee == skill then return true end
    end
    return false
end

-- More miners while digging waits. A miner without a pick never digs, and
-- one busy with hauling rarely walks to fetch one: Chantedink's memorial
-- hall waited ~20 game days with 1 pick carrier among 8 miners (run 188).
-- Owner (RALPH Q19): "designate more miners. do not teleport things into
-- dwarf inventories." So tools are never put in a dwarf's hands from here
-- (the old hand_tools did that for idle miners); instead, while dig jobs sit
-- unworked, MINE goes to more civilians (one more per 4 waiting jobs, up to
-- demand_max and the free picks), held two game days after the queue
-- empties so the labor doesn't flip daily. More miners = more dwarves who
-- fetch a pick on their own.
local DIG_JOBS = {}
for _, n in ipairs({'Dig', 'DigChannel', 'CarveDownwardStaircase', 'CarveUpwardStaircase',
        'CarveUpDownStaircase', 'CarveRamp'}) do
    if df.job_type[n] then DIG_JOBS[df.job_type[n]] = true end
end
function dig_waiting()
    local n = 0
    for _, j in utils.listpairs(df.global.world.jobs.list) do
        if DIG_JOBS[j.job_type] and not j.flags.suspend and not dfhack.job.getWorker(j) then n = n + 1 end
    end
    return n
end
local function dig_demand(s, d, base)
    if not d.demand_max then return end
    local waiting = dig_waiting()
    s.digwait = waiting
    if waiting < 3 then return end
    local n = math.min(d.demand_max, base + (waiting + 3) // 4)
    if n <= base then return end
    local now = df.global.world.frame_counter
    local cur = s.want[d.name]
    local live = cur and cur.n and cur.until_tick and now < cur.until_tick
    -- never lower a live request (another script's `want`, or ours)
    s.want[d.name] = {n = live and math.max(cur.n, n) or n,
        until_tick = math.max(now + 1200 * 2, live and cur.until_tick or 0)}
end

function step(s)
    s = s or load()
    s.toolwait = nil
    -- a holiday owns everyone's labors while it lasts (dfai-holiday strips
    -- them and takes back any handed out); don't fight it
    local okh, hol = pcall(function() return reqscript('dfai-holiday').report() end)
    if okh and hol and hol.active then
        if s.last ~= 'standing down: the fort is on holiday' then
            s.last = 'standing down: the fort is on holiday'
            save(s)
        end
        return s.last
    end
    local cits = dfhack.units.getCitizens(true)
    local pop = #cits
    local report = {}
    -- mining, woodcutting and hunting are exclusive in DF: a dwarf with two
    -- of them does neither, and the game posts no new Dig jobs at all.
    -- Laudedmetal's only 3 non-noble dwarves each got MINE and CUTWOOD (one
    -- HUNT too), and 27 Dig and 3 FellTree jobs sat untaken. One tool labor
    -- per dwarf, handed out in LABORS order.
    local taken = {}
    for _, d in ipairs(LABORS) do
        -- autolabor must leave this labor to us
        if not s.disabled or not s.disabled[d.name] then
            dfhack.run_command_silent('autolabor', d.name, 'disable')
            s.disabled = s.disabled or {}
            s.disabled[d.name] = true
        end
        local want = d.share > 0 and math.max(d.min, math.min(d.max, pop // d.share)) or d.min
        pcall(dig_demand, s, d, want)
        local asked = s.want[d.name]
        if asked and asked.n and asked.until_tick and df.global.world.frame_counter < asked.until_tick then
            want = math.max(want, asked.n)
        end
        local have_tools = 999
        if d.skill then
            local n, locked = tools(d.skill)
            if n < want and #locked > 0 then
                local r = release_from_squads(locked)
                if r > 0 then
                    report[#report + 1] = ('%d %s taken back from squads'):format(r, d.name == 'MINE' and 'picks' or 'axes')
                    n = n + math.min(r, #locked)
                end
            end
            have_tools = math.max(n, 1)
        end
        local target = math.min(want, have_tools)
        -- whoever already carries this tool first, then the ones who have
        -- the labor, then the most skilled. A dwarf who loses the labor
        -- keeps carrying the pick or axe, and nobody can fetch it from him:
        -- Chantedink's manager and messenger held 2 of its 3 picks, its
        -- bookkeeper and chief medical dwarf both axes, while the three
        -- dwarves given MINE/CUTWOOD here stood idle by 62 Dig and 2
        -- FellTree jobs (one tree blocking the trade depot for 3 months).
        -- Noble or not, the tool's holder keeps the labor; a dwarf carrying
        -- the OTHER tool goes after everyone else.
        local cand = {}
        for _, u in ipairs(cits) do
            if adult_civilian(u) and not taken[u.id] then
                local mine_tool = d.skill and holds_tool(u, d.skill) or false
                local other = false
                for _, o in ipairs(LABORS) do
                    if o.skill and o.skill ~= d.skill and holds_tool(u, o.skill) then other = true end
                end
                cand[#cand + 1] = {u = u, tier = noble_tier(u), has = u.status.labors[d.labor], sk = skill_of(u, d.skill),
                    holds = mine_tool, other = other}
            end
        end
        table.sort(cand, function(a, b)
            if a.holds ~= b.holds then return a.holds end
            if a.other ~= b.other then return b.other end
            if a.tier ~= b.tier then return a.tier < b.tier end
            if a.has ~= b.has then return a.has end
            return a.sk > b.sk
        end)
        local on = {}
        for i = 1, math.min(target, #cand) do on[cand[i].u.id] = true taken[cand[i].u.id] = true end
        local count, moved, recheck = 0, 0, 0
        for _, u in ipairs(cits) do
            local should = on[u.id] == true
            local changed = u.status.labors[d.labor] ~= should
            if changed then
                u.status.labors[d.labor] = should
                moved = moved + 1
            end
            if should then count = count + 1 end
            -- A tool labor written straight into status.labors is not enough:
            -- the game only fetches (or puts away) the pick, axe or bow when
            -- the unit's equipment re-check flag is set, which is what its own
            -- labor screen, DFHack manipulator and autolabor all do. Without
            -- it Chantedink's 24 miners (all given MINE here, or handed back
            -- by the holiday) held 0 picks for months beside 36 loose free
            -- ones, and 30 dig jobs sat untaken (run 302). Re-check anyone
            -- whose labor changed, or who has the labor but not the tool.
            if d.skill and (changed or (should and not holds_tool(u, d.skill)))
                    and not u.uniform.pickup_flags.update then
                u.uniform.pickup_flags.update = true
                recheck = recheck + 1
            end
        end
        pcall(sync_detail, d.labor, on)
        report[#report + 1] = ('%s %d (tools %s, wanted %d%s%s)'):format(d.name, count, d.skill and tostring(have_tools) or '-', want,
            d.demand_max and (', %d dig jobs waiting'):format(s.digwait or 0) or '',
            recheck > 0 and (', %d sent to fetch or put away a tool'):format(recheck) or '')
    end
    s.last = table.concat(report, '; ')
    save(s)
    return s.last
end

local function tick() dfhack.with_suspend(function() pcall(step) end) end

local args = {...}
if dfhack_flags and dfhack_flags.module then return end
local cmd = args[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
    dfhack.timeout(1, 'ticks', tick)
    print('tool labors: managing mining, woodcutting and hunting')
elseif cmd == 'now' then
    print('tool labors: ' .. step())
elseif cmd == 'want' and args[2] and tonumber(args[3]) then
    local s = load()
    s.want[args[2]:upper()] = {n = tonumber(args[3]), until_tick = df.global.world.frame_counter + 1200 * 28}
    save(s)
    print(('tool labors: %s wanted at %s for a month'):format(args[2]:upper(), args[3]))
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    for _, d in ipairs(LABORS) do dfhack.run_command_silent('autolabor', d.name, 'reset') end
    local s = load() s.disabled = {} save(s)
    print('tool labors: handed back to autolabor')
else
    print('tool labors: ' .. tostring(load().last or 'not run yet'))
end
