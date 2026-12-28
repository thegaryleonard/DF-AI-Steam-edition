-- dfai-mood-shelter: a strange mood caught by a civilian alert may still
-- reach its workshop and the items it needs.
--
-- Why (ralph run 465): during df-ai's civilian alert every civilian is held
-- in the alert's burrows ("Safety"), and a burrowed dwarf takes no job and
-- fetches no item outside them (wiki Burrow, v53.17). A strange mood whose
-- workshop or items lie outside cancels "Strange mood: Forbidden area" and the
-- dwarf goes stark raving mad, which ends in death. df-ai's C++ alert lifts
-- itself for a gathering mood, but not while the danger is great (a siege),
-- by design. Faintbridges 174-08-19: Shorast "Brasssports", a fey poet, had
-- claimed a workshop when the twelfth siege arrived; the alert went up for
-- the vile force, about a day later he cancelled the mood (Forbidden area),
-- went mad, and died of thirst 174-10-06.
--
-- A burrow does NOT restrict walking (a dwarf may walk out of a burrow to get
-- to another part of it, wiki Burrow), so adding a few tiles is enough: every
-- 100 ticks while an alert is up, for each citizen in a strange mood with a
-- mood job, add to every alert burrow (1) the claimed workshop's footprint,
-- (2) the tiles of items already attached, and (3) for each requirement with
-- no item yet, the tiles of the nearest few free suitable items in the moody
-- dwarf's walk group. Only ADDS tiles; df-ai re-floods Safety at each raise,
-- so this is redone per raise. Tradeoff (accepted): the moody dwarf may walk
-- out during a siege; a cancelled mood means certain madness.
--   dfai-mood-shelter start | stop | status | dry [unit_id]
--     dry: what would be added (alert burrows, else df-ai's Safety burrow);
--     with unit_id, treat that citizen's current workshop job as the mood job.
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-mood-shelter'
local PER_REQ = 3        -- candidate items per open requirement
local SCAN_CAP = 30000   -- items looked at per requirement

local function load()
    local ok, s = pcall(dfhack.persistent.getSiteData, KEY, {})
    if ok and type(s) == 'table' then return s end
    return {}
end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end

local last_err
local function guarded(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        err = not ok and tostring(err) or nil
        if err and err ~= last_err then print('[mood-shelter] error: ' .. err) end
        last_err = err
    end
end

local function alert_burrows()
    local a = df.global.plotinfo.alerts
    local out = {}
    if a.civ_alert_idx <= 0 then return out end
    local al = a.list[a.civ_alert_idx]
    if not al then return out end
    for _, id in ipairs(al.burrows) do
        for _, b in ipairs(df.global.plotinfo.burrows.list) do
            if b.id == id then out[#out + 1] = b end
        end
    end
    return out
end
local function safety_burrow()
    for _, b in ipairs(df.global.plotinfo.burrows.list) do
        if b.name == 'Safety' then return {b} end
    end
    return {}
end

local function is_moody(u)
    return u.mood >= df.mood_type.Fey and u.mood <= df.mood_type.Fell
end

local function free_item(it)
    local f = it.flags
    return not (f.forbid or f.in_job or f.construction or f.in_building or f.removed
        or f.garbage_collect or f.trader or f.hostile or f.owned or f.dump)
end

local BODY = {'bone', 'shell', 'horn', 'pearl', 'tooth', 'body_part', 'hair_wool', 'ivory_tooth'}
-- the item vectors worth scanning for one job item
local function vectors(ji)
    local other = df.global.world.items.other
    if ji.item_type ~= -1 then
        local name = df.item_type[ji.item_type]
        local ok, v = pcall(function() return other[name] end)
        return ok and v and {v} or {}
    end
    for _, k in ipairs(BODY) do
        local ok, v = pcall(function() return ji.flags2[k] end)
        if ok and v then return {other.CORPSEPIECE, other.CORPSE} end
    end
    return {}
end

-- A body-part requirement (job_item flags2.body_part, e.g. a mood's "bones"
-- or a totem's skull) is matched by DF on the corpse piece's own flags, not
-- its material: dfhack.job.isSuitableMaterial rejects every corpse piece for
-- it (run 466: 0 of 5441 for a live MakeTotem job). job flags2 -> piece
-- corpse_flags; unbutchered pieces don't count.
local BODY_FLAG = {bone = 'bone', shell = 'shell', totemable = 'skull', horn = 'horn',
    pearl = 'pearl', ivory_tooth = 'tooth', hair_wool = 'hair_wool', silk = 'silk',
    leather = 'leather', plant = 'plant', wood = 'wood', soap = 'soap'}
local function flag_on(f, k)
    local ok, v = pcall(function() return f[k] end)
    return ok and v
end
local function suits_body(ji, it)
    local t = it:getType()
    if t ~= df.item_type.CORPSE and t ~= df.item_type.CORPSEPIECE then return false end
    local cf = it.corpse_flags
    if cf.unbutchered then return false end
    if flag_on(ji.flags1, 'unrotten') and it.flags.rotten then return false end
    for jk, ck in pairs(BODY_FLAG) do
        if flag_on(ji.flags2, jk) and not flag_on(cf, ck) then return false end
    end
    return true
end
-- remains of a people race (CAN_LEARN): dwarves may shun crafting them, so
-- they rank after animal remains
local sapient_race = {}
local function sapient(it)
    local r = it.race
    if sapient_race[r] == nil then
        local ok, v = pcall(function()
            local cr = df.creature_raw.find(r)
            if not cr or #cr.caste == 0 then return false end
            return cr.caste[0].flags.CAN_LEARN and true or false
        end)
        sapient_race[r] = ok and v or false
    end
    return sapient_race[r]
end

local function suits(ji, it)
    if flag_on(ji.flags2, 'body_part') then return suits_body(ji, it) end
    local t = it:getType()
    if ji.item_type ~= -1 and t ~= ji.item_type then return false end
    if ji.item_subtype ~= -1 and it:getSubtype() ~= ji.item_subtype then return false end
    if ji.min_dimension > 0 and it:getTotalDimension() < ji.min_dimension then return false end
    local okm, mt, mi = pcall(function() return it:getActualMaterial(), it:getActualMaterialIndex() end)
    if not okm then mt, mi = it:getMaterial(), it:getMaterialIndex() end
    if ji.mat_type ~= -1 and mt ~= ji.mat_type then return false end
    if ji.mat_type ~= -1 and ji.mat_index ~= -1 and mi ~= ji.mat_index then return false end
    if not dfhack.job.isSuitableItem(ji, t, it:getSubtype()) then return false end
    return dfhack.job.isSuitableMaterial(ji, mt, mi, t)
end

-- tiles one mood job needs: {pos list}, plus a short note
local function wanted_tiles(u, job)
    local tiles, seen = {}, {}
    local function add(x, y, z)
        local k = x .. ',' .. y .. ',' .. z
        if not seen[k] then seen[k] = true tiles[#tiles + 1] = xyz2pos(x, y, z) end
    end
    local note = {}
    local b = dfhack.job.getHolder(job)
    if b then
        for x = b.x1, b.x2 do for y = b.y1, b.y2 do add(x, y, b.z) end end
        note[#note + 1] = ('workshop %d at %d,%d,%d'):format(b.id, b.centerx, b.centery, b.z)
    end
    local have = {}
    for _, r in ipairs(job.items) do
        if r.item then
            have[r.job_item_idx] = true
            local x, y, z = dfhack.items.getPosition(r.item)
            if x then add(x, y, z) end
        end
    end
    local g = dfhack.maps.getWalkableGroup(u.pos)
    local found, open = 0, 0
    for idx, ji in ipairs(job.job_items.elements) do
        if not have[idx] then
            open = open + 1
            local best = {}
            local looked = 0
            local body = flag_on(ji.flags2, 'body_part')
            for _, vec in ipairs(vectors(ji)) do
                for _, it in ipairs(vec) do
                    looked = looked + 1
                    if looked > SCAN_CAP then break end
                    if free_item(it) and suits(ji, it) then
                        local x, y, z = dfhack.items.getPosition(it)
                        if x and g ~= 0 and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) == g then
                            local d = math.abs(x - u.pos.x) + math.abs(y - u.pos.y) + 3 * math.abs(z - u.pos.z)
                            if body and sapient(it) then d = d + 100000 end
                            best[#best + 1] = {d = d, x = x, y = y, z = z}
                        end
                    end
                end
            end
            table.sort(best, function(a, c) return a.d < c.d end)
            for i = 1, math.min(PER_REQ, #best) do
                add(best[i].x, best[i].y, best[i].z)
                found = found + 1
            end
        end
    end
    note[#note + 1] = ('%d open requirement(s), %d candidate item tile(s)'):format(open, found)
    return tiles, table.concat(note, ', ')
end

-- body-part scans walk thousands of corpse pieces (~1 s at Faintbridges 175):
-- keep each job's answer for CACHE_TICKS unless its attached items change
local CACHE_TICKS = 1200
local cache = {}
local function wanted_cached(u, job)
    local now = df.global.cur_year * 403200 + df.global.cur_year_tick
    local c = cache[job.id]
    if c and c.n == #job.items and now - c.at >= 0 and now - c.at < CACHE_TICKS then
        return c.tiles, c.note
    end
    local tiles, note = wanted_tiles(u, job)
    cache[job.id] = {at = now, n = #job.items, tiles = tiles, note = note}
    return tiles, note
end

local function mood_jobs(test_id)
    local out = {}
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        local j = u.job.current_job
        if j and ((test_id and u.id == test_id and dfhack.job.getHolder(j)) or (not test_id and is_moody(u))) then
            out[#out + 1] = {u = u, job = j}
        end
    end
    return out
end

-- add (or count, when dry) the tiles; returns added, wanted, lines
local function pass(bs, dry, test_id)
    local added, wanted, lines = 0, 0, {}
    for _, m in ipairs(mood_jobs(test_id)) do
        local tiles, note
        if dry then tiles, note = wanted_tiles(m.u, m.job) else tiles, note = wanted_cached(m.u, m.job) end
        local a = 0
        for _, p in ipairs(tiles) do
            for _, b in ipairs(bs) do
                if not dfhack.burrows.isAssignedTile(b, p) then
                    if not dry then dfhack.burrows.setAssignedTile(b, p, true) end
                    a = a + 1
                end
            end
        end
        added, wanted = added + a, wanted + #tiles
        lines[#lines + 1] = ('%s: %d of %d tile(s) %s (%s)'):format(
            dfhack.df2console(dfhack.units.getReadableName(m.u)), a, #tiles, dry and 'missing' or 'added', note)
    end
    return added, wanted, lines
end

local function step()
    local bs = alert_burrows()
    if #bs == 0 then return end
    local added, wanted, lines = pass(bs, false)
    if added > 0 then
        local s = load()
        s.adds = (s.adds or 0) + added
        s.last = ('mood shelter: %d tile(s) added to the shelter for %d mood(s), %d.%d: %s'):format(
            added, #lines, df.global.cur_year, df.global.cur_year_tick, table.concat(lines, '; '))
        save(s)
        print('[mood-shelter] ' .. s.last)
    end
end

function status()
    local s = load()
    return (s.last or 'mood shelter: nothing added yet') .. ('\nalert %s; %d tile(s) added in all'):format(
        #alert_burrows() > 0 and 'UP' or 'down', s.adds or 0)
end

-- test hook: the tiles `wanted_tiles` picks for any job (read-only)
function probe_job(u, job)
    local tiles, note = wanted_tiles(u, job)
    return #tiles, note
end

-- what the next pass would add (alert burrows, else df-ai's Safety burrow);
-- test_id: treat that citizen's current workshop job as a mood job
function dry_run(test_id)
    local bs, which = alert_burrows(), 'alert'
    if #bs == 0 then bs, which = safety_burrow(), 'Safety (no alert up)' end
    if #bs == 0 then print('no shelter burrow yet') return end
    local t0 = os.clock()
    local added, wanted, lines = pass(bs, true, test_id)
    print(('%s: %d of %d wanted tile(s) outside, %d job(s), %.0f ms'):format(which, added, wanted, #lines, (os.clock() - t0) * 1000))
    for _, l in ipairs(lines) do print('  ' .. l) end
end

if dfhack_flags.module then return end
local args = {...}
local cmd = args[1]
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 100, 'ticks', guarded(step))
    print('mood shelter: watching (every 100 ticks while an alert is up)')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    print('mood shelter: stopped')
elseif cmd == 'dry' then
    dry_run(tonumber(args[2]))
else
    print(status())
end
