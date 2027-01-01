-- dfai-repair: furniture and workshops that get knocked down are put back
-- (user: "when dudes rage out and break things they get fixed").
--
-- df-ai already re-places the furniture and workshops of its OWN rooms
-- (Plan::checkroom, "fix furniture"/"rebuild"), but everything else in the
-- fort - the Overseer's dfai-build rooms, statues, doors, hatches, grates and
-- bars our scripts set, anything placed by hand - stayed broken for good: a
-- dwarf in a tantrum (or a raider, a building destroyer) topples it and the
-- item just lies on the floor. This helper keeps a ledger of every finished
-- building of those kinds; when one vanishes WITHOUT a deconstruct job (so
-- nobody took it down on purpose) it waits a day, then queues the same
-- building on the same tiles, built from the very item that fell when it is
-- still free, else from any suitable item (DF picks one).
--
-- Left alone: anything on a df-ai room tile (df-ai fixes those; a second
-- copy would block its furnish task with "tile occupied by building"),
-- memorial slabs (dfai-ghost-watch re-sets them), wells, cages, chains,
-- traps, levers and machines (links and contents can't be restored).
--   dfai-repair start | stop | status | scan (dry run: what is tracked and
--   what would be rebuilt now) | log
--@module = true

local repeatUtil = require('repeat-util')
local json = require('json')
local KEY = 'dfai-repair'
local SCAN_TICKS = 1200     -- ledger pass: once a game day
local JOB_TICKS = 50        -- deconstruct-job watch
local DELAY = 1200          -- wait a day after a building goes (the tantrum ends)
local MAX_TRIES = 3         -- placements per spot before it is given up
local MAX_PER_PASS = 12
local YEAR = 403200

local BT = df.building_type
-- kinds that are rebuilt (the building's type is all DF needs to pick an item)
REPAIRABLE = {
    [BT.Chair] = true, [BT.Bed] = true, [BT.Table] = true, [BT.Coffin] = true, [BT.Door] = true,
    [BT.Floodgate] = true, [BT.Box] = true, [BT.Weaponrack] = true, [BT.Armorstand] = true,
    [BT.Cabinet] = true, [BT.Statue] = true, [BT.WindowGlass] = true, [BT.WindowGem] = true,
    [BT.Hatch] = true, [BT.GrateWall] = true, [BT.GrateFloor] = true, [BT.BarsVertical] = true,
    [BT.BarsFloor] = true, [BT.Bookcase] = true, [BT.DisplayFurniture] = true, [BT.OfferingPlace] = true,
    [BT.TractionBench] = true, [BT.NestBox] = true, [BT.Hive] = true, [BT.Support] = true,
    [BT.Workshop] = true, [BT.Furnace] = true,
}
-- df-ai room types whose whole rectangle is a df-ai building (workshops etc.)
local PLAN_BLD_ROOMS = {workshop = true, furnace = true, tradedepot = true}

G = rawget(_G, 'dfai_repair') or {last = 'not started', removing = {}, rebuilt = 0}
rawset(_G, 'dfai_repair', G)

local function now() return df.global.cur_year * YEAR + df.global.cur_year_tick end
local function kkey(x, y, z, t) return ('%d,%d,%d,%d'):format(x, y, z, t) end
local function tkey(x, y, z) return ('%d,%d,%d'):format(x, y, z) end

local function load_data()
    local s = dfhack.persistent.getSiteData(KEY, {})
    s.l = s.l or {}      -- ledger: kkey -> entry
    s.log = s.log or {}
    return s
end

local function note(s, text)
    table.insert(s.log, 1, {year = df.global.cur_year, tick = df.global.cur_year_tick, text = text})
    while #s.log > 30 do table.remove(s.log) end
    G.last = text
end

-- df-ai's plan: building ids it owns and the tiles its furniture and
-- workshops sit on (re-read whenever the save rewrites the file)
local function plan_path()
    local dir = df.global.world.cur_savegame.save_dir
    local base = dfhack.getSavePath and dfhack.getSavePath() or (dfhack.getDFPath() .. '/save/' .. dir)
    local p = base .. '/df-ai-plan.dat'
    if dfhack.filesystem.isfile(p) then return p end
    p = (os.getenv('APPDATA') or '') .. '/Bay 12 Games/Dwarf Fortress/save/' .. dir .. '/df-ai-plan.dat'
    if dfhack.filesystem.isfile(p) then return p end
end

local function load_plan()
    local p = plan_path()
    if not p then G.plan = G.plan or {ids = {}, tiles = {}, n = 0} return G.plan end
    local mt = dfhack.filesystem.mtime(p)
    if G.plan and G.plan_path == p and G.plan_mtime == mt then return G.plan end
    local ok, plan = pcall(json.decode_file, p)
    if not ok or type(plan) ~= 'table' then G.plan = G.plan or {ids = {}, tiles = {}, n = 0} return G.plan end
    local ids, tiles, n = {}, {}, 0
    local f = plan.f or {}
    for _, r in ipairs(plan.r or {}) do
        if not r.abandoned and r.min and r.max then
            if (r.bld_id or -1) ~= -1 then ids[r.bld_id] = true end
            if PLAN_BLD_ROOMS[r.type] then
                for x = r.min[1], r.max[1] do for y = r.min[2], r.max[2] do for z = r.min[3], r.max[3] do
                    tiles[tkey(x, y, z)] = true
                end end end
            end
            for _, fi in ipairs(r.layout or {}) do
                local fu = f[fi + 1]
                if fu then
                    if (fu.bld_id or -1) ~= -1 then ids[fu.bld_id] = true end
                    if fu.type ~= 'none' then
                        tiles[tkey(r.min[1] + (fu.x or 0), r.min[2] + (fu.y or 0), r.min[3] + (fu.z or 0))] = true
                        n = n + 1
                    end
                end
            end
        end
    end
    G.plan, G.plan_path, G.plan_mtime = {ids = ids, tiles = tiles, n = n}, p, mt
    return G.plan
end

local function dfai_owned(plan, b)
    if plan.ids[b.id] then return true end
    for x = b.x1, b.x2 do for y = b.y1, b.y2 do
        if plan.tiles[tkey(x, y, b.z)] then return true end
    end end
    return false
end

local function complete(b)
    local ok, st = pcall(function() return b:getBuildStage() >= b:getMaxBuildStage() end)
    return ok and st
end

-- the item the building is made of (the one that falls when it is toppled)
local function main_item(b)
    for _, ci in ipairs(b.contained_items) do
        if ci.use_mode == 2 then return ci.item end
    end
end

-- deconstruct jobs: a building with one was taken down on purpose
local function watch_jobs()
    local t = now()
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and j.job_type == df.job_type.DestroyBuilding then
            local b = dfhack.job.getHolder(j)
            if b then G.removing[b.id] = t end
        end
        l = l.next
    end
    for id, at in pairs(G.removing) do
        if t - at > 4 * SCAN_TICKS or t < at then G.removing[id] = nil end
    end
end

local function free_item(id, t)
    local it = id and id ~= -1 and df.item.find(id)
    if not it or it:getType() ~= t then return nil end
    local f = it.flags
    if f.in_building or f.in_job or f.construction or f.in_inventory or f.forbid or f.dump
        or f.trader or f.garbage_collect or f.removed or f.hostile or dfhack.items.getContainer(it) then return nil end
    local p = xyz2pos(dfhack.items.getPosition(it))
    if not p or p.x < 0 then return nil end
    return it
end

local function tiles_free(e)
    for x = e.x, e.x2 do for y = e.y, e.y2 do
        local o = dfhack.maps.getTileBlock(x, y, e.z) and dfhack.buildings.findAtTile(xyz2pos(x, y, e.z))
        if o and o:getType() ~= BT.Civzone and o:getType() ~= BT.Stockpile then return false, o end
    end end
    return true
end

local function place(e)
    local spec = {type = e.t, subtype = e.st, custom = e.c, pos = xyz2pos(e.x, e.y, e.z),
        width = e.x2 - e.x + 1, height = e.y2 - e.y + 1}
    local it = free_item(e.item, e.it)
    if it then spec.items = {it} end
    local ok, b, err = pcall(dfhack.buildings.constructBuilding, spec)
    if (not ok or not b) and it then
        -- the fallen item can't be used (unreachable, wrong filter): any item
        spec.items = nil
        it = nil
        ok, b, err = pcall(dfhack.buildings.constructBuilding, spec)
    end
    if not ok then return nil, tostring(b) end
    return b, err, it
end

local function what(e)
    local n = df.building_type[e.t] or '?'
    if e.t == BT.Workshop then n = (df.workshop_type[e.st] or n) .. ' workshop' end
    if e.t == BT.Furnace then n = (df.furnace_type[e.st] or n) .. ' furnace' end
    return ('%s at %d,%d,%d'):format(n, e.x, e.y, e.z)
end

-- one ledger pass; dry = report only
local function step(dry)
    if not dfhack.isMapLoaded() or df.global.gamemode ~= df.game_mode.DWARF then return end
    local s = load_data()
    local plan = load_plan()
    local t = now()
    local present, rep = {}, {tracked = 0, dfai = 0, missing = {}, rebuilding = 0, placed = {}, dropped = {}}

    for _, b in ipairs(df.global.world.buildings.all) do
        local bt = b:getType()
        if REPAIRABLE[bt] then
            present[b.id] = b
            if complete(b) then
                local k = kkey(b.x1, b.y1, b.z, bt)
                if dfai_owned(plan, b) then
                    rep.dfai = rep.dfai + 1
                    if s.l[k] and not dry then s.l[k] = nil end
                else
                    rep.tracked = rep.tracked + 1
                    local it = main_item(b)
                    local e = s.l[k]
                    if not dry then
                        if not e or e.id ~= b.id or e.state ~= 'ok' then
                            if e and e.state == 'rebuilding' and e.id == b.id then
                                note(s, 'rebuilt ' .. what(e))
                                G.rebuilt = G.rebuilt + 1
                            end
                            e = {t = bt, st = b:getSubtype(), c = b:getCustomType(), x = b.x1, y = b.y1, x2 = b.x2, y2 = b.y2, z = b.z}
                            s.l[k] = e
                        end
                        e.id, e.state, e.tries, e.since = b.id, 'ok', 0, nil
                        e.item, e.it = it and it.id or -1, it and it:getType() or -1
                    end
                end
            end
        end
    end

    local budget = MAX_PER_PASS
    for k, e in pairs(s.l) do
        if not present[e.id] then
            if G.removing[e.id] then
                rep.dropped[#rep.dropped + 1] = what(e) .. ' (taken down on purpose)'
                if not dry then s.l[k] = nil end
            elseif e.state == 'ok' or e.state == 'rebuilding' then
                -- gone: toppled, or a queued rebuild was cancelled
                rep.missing[#rep.missing + 1] = what(e) .. ' (just went)'
                if not dry then
                    if e.state == 'ok' then note(s, 'knocked down: ' .. what(e)) end
                    e.state, e.since = 'missing', t
                end
            elseif e.state == 'missing' then
                rep.missing[#rep.missing + 1] = what(e) .. (t - (e.since or t) >= DELAY and ' (due)' or ' (waiting a day)')
                if not dry and t - (e.since or t) >= DELAY and budget > 0 then
                    local free, other = tiles_free(e)
                    if not free then
                        note(s, ('dropped %s: a %s stands there now'):format(what(e), df.building_type[other:getType()] or '?'))
                        s.l[k] = nil
                    elseif (e.tries or 0) >= MAX_TRIES then
                        note(s, ('gave up on %s after %d tries'):format(what(e), e.tries))
                        s.l[k] = nil
                    else
                        budget = budget - 1
                        local b, err, it = place(e)
                        e.tries = (e.tries or 0) + 1
                        if b then
                            e.id, e.state = b.id, 'rebuilding'
                            rep.placed[#rep.placed + 1] = what(e)
                            note(s, ('rebuilding %s from %s'):format(what(e), it and 'the fallen item' or 'any item in stock'))
                        else
                            e.since = t   -- try again in a day
                            note(s, ('could not place %s: %s'):format(what(e), tostring(err)))
                        end
                    end
                end
            end
        elseif e.state == 'rebuilding' then
            rep.rebuilding = rep.rebuilding + 1
        end
    end
    if not dry then
        dfhack.persistent.saveSiteData(KEY, s)
        G.pass = t
    end
    return rep
end

function status()
    local s = load_data()
    local n, miss, reb = 0, 0, 0
    for _, e in pairs(s.l) do
        n = n + 1
        if e.state == 'missing' then miss = miss + 1 elseif e.state == 'rebuilding' then reb = reb + 1 end
    end
    return ('repair: %s; %d buildings watched, %d knocked down and waiting, %d being rebuilt, %d rebuilt since load; last: %s')
        :format(G.on and 'on' or 'off', n, miss, reb, G.rebuilt or 0, G.last or '-')
end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    G.on = true
    repeatUtil.scheduleEvery(KEY .. '-jobs', JOB_TICKS, 'ticks', function() pcall(watch_jobs) end)
    repeatUtil.scheduleEvery(KEY, SCAN_TICKS, 'ticks', function()
        local ok, e = pcall(step)
        if not ok then G.last = 'error: ' .. tostring(e) end
    end)
    print('dfai-repair: watching the fort\'s furniture and workshops')
elseif cmd == 'stop' then
    G.on = false
    repeatUtil.cancel(KEY)
    repeatUtil.cancel(KEY .. '-jobs')
    print('dfai-repair: stopped')
elseif cmd == 'scan' then
    watch_jobs()
    local rep = step(true)
    if not rep then print('no fort loaded') return end
    local plan = load_plan()
    print(('tracked %d buildings; %d left to df-ai (plan: %d furniture tiles, file %s)'):format(rep.tracked, rep.dfai, plan.n, G.plan_path or 'NOT FOUND'))
    print(('%d missing, %d being rebuilt'):format(#rep.missing, rep.rebuilding))
    for _, m in ipairs(rep.missing) do print('  missing: ' .. m) end
    for _, m in ipairs(rep.dropped) do print('  dropped: ' .. m) end
elseif cmd == 'log' then
    for _, l in ipairs(load_data().log) do print(('%d-%06d %s'):format(l.year, l.tick, l.text)) end
elseif cmd == 'now' then
    -- one real pass right away (testing)
    watch_jobs()
    local rep = step()
    print(rep and ('tracked %d, missing %d, placed %d'):format(rep.tracked, #rep.missing, #rep.placed) or 'no fort')
else
    print(status())
end
