-- dfai-pit: the execution pit and the refuse chute, done properly, for any
-- fort (user: "a pit at the bottom of the pit where things that survive can
-- run around. the refuse should still fall under a bridge tile that is up
-- until cycled to destroy refuse, executions can just drop down and splat or
-- survive or fly or whatever but they are still locked in").
--
-- df-ai digs its pit as a 1x3 shaft: the hatch drop (P), the builders' stair
-- (S, capped at the top) and the refuse chute (R) side by side, all landing on
-- one floor. This script finds that shaft by its zones (a dump zone two tiles
-- from a hatch, the stair between) and rebuilds the bottom:
--
--   the pen     one level below the shaft floor, a 5x5 room under the drop:
--               the pit's floor is channelled, so whatever is thrown in lands
--               in the pen. Its only way in was a spur stair for the miners,
--               which gets capped with a constructed floor: nothing walks out,
--               fliers only reach the sealed shaft
--   the crusher at the foot of the chute, a 2-tile drawbridge kept RAISED:
--               refuse lands on the floor under it; lowering it destroys
--               whatever is there, then it goes back up
--   the chute   dwarves won't dump into open space, so the chute gets a hatch:
--               they dump on it and it's opened to drop the load
-- Our own dead are never crushed (they belong in coffins, or they come back).
-- A shaft reopened for a dwarf shut in below gets a CONSTRUCTED down stair
-- on the miners' spur; it can't be channelled when the pen is capped again,
-- so 'cap' removes that construction instead (Wetpage: the pit stayed in
-- 'cap' with its zone off while ~90 goblins waited in cages).
--   dfai-pit start | now | status
--@module = true

local repeatUtil = require('repeat-util')
local utils = require('utils')
local KEY = 'dfai-pit'
local Sh = df.tiletype_shape
local DIG = df.tile_dig_designation

local function load() return dfhack.persistent.getSiteData(KEY, {}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end
local function attrs(x, y, z) local tt = dfhack.maps.getTileType(x, y, z) return tt and df.tiletype.attrs[tt] end
local function shape(x, y, z) local a = attrs(x, y, z) return a and a.shape end
local function rock(x, y, z)
    local a = attrs(x, y, z)
    local f = dfhack.maps.getTileFlags(x, y, z)
    return a and a.shape == Sh.WALL and a.material ~= df.tiletype_material.CONSTRUCTION and f.flow_size == 0 and not f.water_table
end
local function is_construction(x, y, z) local a = attrs(x, y, z) return a and a.material == df.tiletype_material.CONSTRUCTION end
local function open(x, y, z) local s = shape(x, y, z) return s == Sh.EMPTY end
local function floorish(x, y, z) local s = shape(x, y, z) return s and s ~= Sh.WALL and s ~= Sh.EMPTY end
-- tiles that already have a dig job: DF clears the designation when it
-- makes the job, so re-designating every step piled up duplicates (890 of
-- them on Fortresstome's pen, which jammed the miners for 19 days)
local dig_jobs, dig_jobs_tick
local DIGJOB = {[df.job_type.Dig] = true, [df.job_type.DigChannel] = true, [df.job_type.CarveUpwardStaircase] = true,
    [df.job_type.CarveDownwardStaircase] = true, [df.job_type.CarveUpDownStaircase] = true, [df.job_type.CarveRamp] = true}
local function has_dig_job(x, y, z)
    local now = df.global.cur_year_tick
    if dig_jobs_tick ~= now then
        dig_jobs, dig_jobs_tick = {}, now
        local l = df.global.world.jobs.list.next
        while l do
            local j = l.item
            if j and DIGJOB[j.job_type] then dig_jobs[j.pos.x .. ',' .. j.pos.y .. ',' .. j.pos.z] = true end
            l = l.next
        end
    end
    return dig_jobs[x .. ',' .. y .. ',' .. z]
end
-- never on open space: nothing can be dug there. A down stair marked on the
-- open spur tile (its stair taken out by 'cap', then the pit sent back to
-- 'dig' by a dwarf below) was cancelled "Carve downward staircase:
-- Inappropriate dig square" ~300 times in 1.5 years at Chantedink, re-marked
-- every step, and the pit sat at "1 tiles left" for good.
local function designate(x, y, z, d)
    if shape(x, y, z) == Sh.EMPTY then return end
    local f = dfhack.maps.getTileFlags(x, y, z)
    if f and f.dig ~= d and not has_dig_job(x, y, z) then
        f.dig = d
        dfhack.maps.getTileBlock(x, y, z).flags.designated = true
    end
end
local function built(b) return b and b:getBuildStage() >= b:getMaxBuildStage() end
-- dig jobs at a tile that can never be done (a channel on a constructed
-- stair): removed so they stop cancelling over and over
local function drop_dig_jobs(x, y, z)
    local found = {}
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and DIGJOB[j.job_type] and j.pos.x == x and j.pos.y == y and j.pos.z == z then found[#found + 1] = j end
        l = l.next
    end
    for _, j in ipairs(found) do pcall(dfhack.job.removeJob, j) end
    dig_jobs_tick = nil
end
local function trigger(id, state) return dfhack.run_command_silent('ai', 'trigger', tostring(id), state and '1' or '0') end
local function hatch_at(x, y, z)
    for _, h in ipairs(df.global.world.buildings.other.HATCH) do
        if h.x1 == x and h.y1 == y and h.z == z then return h end
    end
end
local function bridge_at(x, y, z)
    for _, b in ipairs(df.global.world.buildings.other.BRIDGE) do
        if x >= b.x1 and x <= b.x2 and y >= b.y1 and y <= b.y2 and b.z == z then return b end
    end
end
local function units_on(x, y, z, citizens_only)
    for _, u in ipairs(df.global.world.units.active) do
        if u.pos.x == x and u.pos.y == y and u.pos.z == z and not dfhack.units.isDead(u) and (not citizens_only or dfhack.units.isCitizen(u)) then return u end
    end
end
-- anyone alive on the tile or one step from it: a dwarf one step away can
-- walk onto the hatch in the ticks it stands open (Chantedink 212: Zas
-- Adilekast, planter, fell 11 levels down the chute carrying rotten plump
-- helmets while 48 dump trips were cancelled at once)
local function units_near(x, y, z)
    for _, u in ipairs(df.global.world.units.active) do
        if u.pos.z == z and math.abs(u.pos.x - x) <= 1 and math.abs(u.pos.y - y) <= 1 and not dfhack.units.isDead(u) then return u end
    end
end
-- anyone alive down the chute itself (dwarves walk down the builders' stair
-- to fetch a fallen dwarf's gear from the chute's foot): no drop onto them
local function chute_busy(sh)
    for _, u in ipairs(df.global.world.units.active) do
        if u.pos.x == sh.r[1] and u.pos.y == sh.r[2] and u.pos.z >= sh.zb and u.pos.z < sh.zt and not dfhack.units.isDead(u) then return u end
    end
end
-- A drop opens the hatch (its tile stops being walkable) and it swings shut,
-- but DF does not re-index pathing for the close: the shut hatch kept
-- walkable 0, DF called the dump "Drop-off inaccessible" and posted NO dump
-- job for ~55 game days (Chantedink 280: 1774 dump-marked items waiting,
-- some of them on furniture sites: "Item blocking site"). One re-index (what
-- DF does itself after any dig) made the locked hatch walkable again and the
-- dump trips resumed at once. Ask for it when the shut hatch reads
-- unwalkable, at most once every 10 passes.
local function refresh_walk(s, sh)
    local h = hatch_at(sh.r[1], sh.r[2], sh.zt)
    if not h or not h.door_flags.closed then return end
    local b = dfhack.maps.getTileBlock(sh.r[1], sh.r[2], sh.zt)
    if not b or b.walkable[sh.r[1] % 16][sh.r[2] % 16] ~= 0 then return end
    local now = df.global.cur_year * 403200 + df.global.cur_year_tick
    if s.reindex_at and now - s.reindex_at < 3000 and now >= s.reindex_at then return end
    df.global.world.reindex_pathfinding = true
    s.reindex_at = now
    s.reindexed = (s.reindexed or 0) + 1
end
-- dump jobs a dwarf is carrying out right now (they all need the dump floor)
local HATCH_HOLD = 40   -- passes of 300 ticks (~10 game days; the dump tile has no capacity limit)
-- rotten refuse waiting on the hatch gives off miasma inside the fort: drop
-- it after at most this many passes (Chantedink 260: 20 rotten items sat on
-- the hatch ~20000 ticks between drops; 111 soldiers carried a Miasma thought)
local ROTTEN_HOLD = 4
local ROTTEN_LULL = 2   -- past ROTTEN_HOLD, open once at most this many dump trips are in flight
-- byte size of gamelog.txt, so a logged hatch drop can be matched to the
-- gamelog lines around it (findstr /o prints byte offsets)
local function gamelog_size()
    local f = io.open('gamelog.txt', 'rb')
    if not f then return -1 end
    local n = f:seek('end')
    f:close()
    return n or -1
end
local function dump_jobs_in_flight()
    local n = 0
    for _, j in utils.listpairs(df.global.world.jobs.list) do
        if j.job_type == df.job_type.DumpItem and dfhack.job.getWorker(j) then n = n + 1 end
    end
    return n
end
-- Draining the dump before a drop: with the chute's Dump zone switched off
-- DF posts no new dump job, and the trips already on their way still land on
-- the hatch (Sculpturebells 130, tested live: 6 in flight -> 0 in 250 ticks,
-- 0 "Drop-off inaccessible"). Opening with trips in flight cancels every one
-- of them (130: a rotten wave forced open at the cap with 25 in flight = 27
-- cancels, each carrier dropping its rotten load where it stood). df-ai's
-- daily dump_rotten unmarks rotten items while no dump zone is active
-- (population.cpp fort_has_dump_zone), so the pit tells the plugin it is
-- draining (`set_dump_drain`, plugins from run 383 on: the drained zone still
-- counts). A big wave drains slowly (Sculpturebells 131, zone off with 45
-- trips out: 26 left after 1285 ticks, 8 after 1416, 2 after 2405, and one
-- carrier never landed), so drains of 550 ticks squeezed into one game-day
-- window (to dodge that unmark) were given up 14 times in 16 and the hatch
-- then opened on 60-88 trips. Now a drain starts at any time and may run
-- DRAIN_MAX ticks; after DRAIN_SOFT it drops once at most ROTTEN_LULL trips
-- are left (stuck carriers), at DRAIN_MAX once at most ROTTEN_LULL are
-- CARRYING an item (those not yet at their item are cut with nothing in
-- hand). Under an older plugin a drain across a day start costs one unmark
-- pass (the test above: 1 rotten item a day), re-marked once the zone is on.
local DRAIN_MAX = 2400        -- ticks one drain may take
local DRAIN_SOFT = 1200       -- after this, a drain drops with <= ROTTEN_LULL trips left
-- A given-up drain used to end the load's draining for good, and the blind
-- drop at the lull cap then came with the whole wave out (Sculpturebells
-- 140, run 405: 3 of the last 8 drops opened undrained on 44, 27 and 60
-- trips, 86 cancels after one; the 5 drained ones cut 0-2). Nearly every
-- give-up was "someone at the hatch" in the 300 ticks after DRAIN_MAX:
-- carriers still landing. So a drain now waits DRAIN_NEAR ticks past
-- DRAIN_MAX for the hatch to clear, and a given-up drain is retried (up to
-- DRAIN_TRIES per load) before any blind drop.
local DRAIN_NEAR = 900
local DRAIN_TRIES = 3
local function plugin_drain(zone, ticks)
    local ok, ai = pcall(require, 'plugins.df-ai')
    if ok and ai and ai.set_dump_drain then pcall(ai.set_dump_drain, zone, ticks) return true end
    return false
end
local function dump_trips_carrying()
    local n = 0
    for _, j in utils.listpairs(df.global.world.jobs.list) do
        if j.job_type == df.job_type.DumpItem and dfhack.job.getWorker(j) then
            for _, ji in ipairs(j.items) do
                if ji.item and dfhack.items.getHolderUnit(ji.item) then n = n + 1 break end
            end
        end
    end
    return n
end
local function dump_zone_at(x, y, z)
    for _, zn in ipairs(df.global.world.buildings.other.ACTIVITY_ZONE) do
        if zn.type == df.civzone_type.Dump and zn.z == z and zn.x1 <= x and zn.x2 >= x and zn.y1 <= y and zn.y2 >= y then return zn end
    end
end
local function abs_tick() return df.global.cur_year * 403200 + df.global.cur_year_tick end
local function end_drain(s)
    local d = s.drain
    if not d then return end
    local zn = df.building.find(d.zone)
    if zn then zn.spec_sub_flag.active = true end
    plugin_drain(d.zone, 0)
    s.drain = nil
end

local function items_at(x, y, z, filter)
    local n = 0
    local blk = dfhack.maps.getTileBlock(x, y, z)
    if not blk then return 0 end
    for _, id in ipairs(blk.items) do
        local it = df.item.find(id)
        if it and it.pos.x == x and it.pos.y == y and it.pos.z == z and it.flags.on_ground and not it.flags.in_job and (not filter or filter(it)) then n = n + 1 end
    end
    return n
end
-- the remains of one of our own: never crushed. "Our own" = someone who
-- could be buried and come back: a member of the civ's own race, or a pet.
-- Livestock carry the civ's id too, and every butchered goat's skull used to
-- count: at Chantedink 269 livestock remains (pigs, goats, sheep) on the
-- crusher floor held it for good (16 items crushed of 13438 dropped).
local function buriable(it, hf)
    local u = (it.unit_id and it.unit_id >= 0 and df.unit.find(it.unit_id)) or (hf.unit_id >= 0 and df.unit.find(hf.unit_id))
    local race = u and u.race or hf.race
    if race == df.global.plotinfo.race_id then return true end
    if u then return u.relationship_ids.PetOwner ~= -1 end
    return hf.name.has_name                                  -- no unit left: a named animal may have been a pet
end
local function our_dead_at(x, y, z)
    local blk = dfhack.maps.getTileBlock(x, y, z)
    if not blk then return nil end
    for _, id in ipairs(blk.items) do
        local it = df.item.find(id)
        if it and it.pos.x == x and it.pos.y == y and it.pos.z == z and (df.item_corpsest:is_instance(it) or df.item_corpsepiecest:is_instance(it)) then
            local hf = it.hist_figure_id and df.historical_figure.find(it.hist_figure_id)
            if hf and hf.civ_id == df.global.plotinfo.civ_id and buriable(it, hf) then
                local nm = dfhack.df2utf(dfhack.translation.translateName(hf.name, true))
                return nm ~= '' and nm or 'one of our own'
            end
        end
    end
end
-- Our own dead must never go down the chute (owner rule). They still reach
-- the hatch: a citizen who dies in a cage only leaves it as a dump haul, and
-- df-ai keeps that mark "until the body is out" (stocks_update.cpp), so the
-- hauler carries it to the dump zone, which here is the chute's hatch.
-- Sculpturebells 139 (run 407): Kubuk Snarlfurnace (wounded, caged, died of
-- infection) went down that way and his skeleton has held the crusher ever
-- since. Take the dump mark off our dead on the hatch tile every pass (they
-- get buried, or the refuse pile takes them) and keep the hatch shut until
-- they are gone.
local function ours_on_hatch(sh)
    local x, y, z = sh.r[1], sh.r[2], sh.zt
    local name = our_dead_at(x, y, z)
    if not name then return nil, 0 end
    local n = 0
    local blk = dfhack.maps.getTileBlock(x, y, z)
    for _, id in ipairs(blk and blk.items or {}) do
        local it = df.item.find(id)
        if it and it.pos.x == x and it.pos.y == y and it.pos.z == z and it.flags.dump
            and (df.item_corpsest:is_instance(it) or df.item_corpsepiecest:is_instance(it)) then
            local hf = it.hist_figure_id and df.historical_figure.find(it.hist_figure_id)
            if hf and hf.civ_id == df.global.plotinfo.civ_id and buriable(it, hf) then
                it.flags.dump = false
                n = n + 1
            end
        end
    end
    return name, n
end

-- ---- find the shaft ----
local plan_ok
local function find_shaft()
    for _, zn in ipairs(df.global.world.buildings.other.ACTIVITY_ZONE) do
        if zn.type == df.civzone_type.Dump and zn.x1 == zn.x2 and zn.y1 == zn.y2 then
            local rx, ry, zt = zn.x1, zn.y1, zn.z
            for _, u in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
                local px, py = rx + 2 * u[1], ry + 2 * u[2]
                if hatch_at(px, py, zt) and open(px, py, zt - 1) then
                    local zb = zt - 1
                    while zb > 0 and open(px, py, zb) do zb = zb - 1 end
                    if floorish(px, py, zb) or open(px, py, zb) then
                        local d = {-u[1], -u[2]}                 -- pit -> stair -> refuse
                        local sx, sy = px + d[1], py + d[2]
                        -- the side for the miners' spur and the pen's sides
                        local first
                        for _, e in ipairs({{d[2], d[1]}, {-d[2], -d[1]}}) do
                            local sh = {p = {px, py}, s = {sx, sy}, r = {rx, ry}, d = d, e = e, zt = zt, zb = zb}
                            first = first or sh
                            if plan_ok(sh) then return sh end
                        end
                        return first
                    end
                end
            end
        end
    end
end

-- the pen: 5x5 at zb-1, from under the stair (a=-1) away from the chute (a=3)
local function pen_tiles(sh)
    local t, p, d, e = {}, sh.p, sh.d, sh.e
    for a = -1, 3 do
        for b = -2, 2 do t[#t + 1] = {p[1] - a * d[1] + b * e[1], p[2] - a * d[2] + b * e[2]} end
    end
    return t
end
local function spur(sh) return sh.s[1] + sh.e[1], sh.s[2] + sh.e[2] end
local function crusher(sh)   -- the 2 bridge tiles: the chute's foot and one beyond
    return {sh.r[1], sh.r[2]}, {sh.r[1] + sh.d[1], sh.r[2] + sh.d[2]}
end

plan_ok = function(sh)
    local zp = sh.zb - 1
    for _, t in ipairs(pen_tiles(sh)) do
        if not (rock(t[1], t[2], zp) or floorish(t[1], t[2], zp)) then return false, ('the pen space at %d,%d,%d is not solid rock'):format(t[1], t[2], zp) end
    end
    local _, beyond = crusher(sh)
    if not (rock(beyond[1], beyond[2], sh.zb) or floorish(beyond[1], beyond[2], sh.zb)) then return false, 'no rock beyond the chute for the crusher' end
    local sx, sy = spur(sh)
    if not (rock(sx, sy, sh.zb) or shape(sx, sy, sh.zb) == Sh.STAIR_DOWN or is_construction(sx, sy, sh.zb)) then return false, 'no rock beside the stair for the miners\' spur' end
    return true
end

-- the pen must be cut off from the fort. Topcloister's had a dug stair right
-- outside its east wall going down into the fort: everything that survived
-- the drop walked out and the soldiers spent their days chasing it. Every
-- check: if any pen floor is in the fort's walkable area, wall up every open
-- tile around the pen (from the fort side), and keep the pit's zone shut
-- until it's sealed.
local function pen_leak(sh)
    local SURF = reqscript('dfai-surface')
    local zp, fg = sh.zb - 1, SURF.fort_group()
    if fg == 0 then return nil end
    local inpen, leaking = {}, false
    for _, t in ipairs(pen_tiles(sh)) do
        inpen[t[1] .. ',' .. t[2]] = true
        if dfhack.maps.getWalkableGroup(xyz2pos(t[1], t[2], zp)) == fg then leaking = true end
    end
    if not leaking then return nil end
    local xs, ys = {}, {}
    for _, t in ipairs(pen_tiles(sh)) do xs[#xs + 1] = t[1] ys[#ys + 1] = t[2] end
    local x1, x2, y1, y2 = math.min(table.unpack(xs)) - 1, math.max(table.unpack(xs)) + 1, math.min(table.unpack(ys)) - 1, math.max(table.unpack(ys)) + 1
    local open_, placed = 0, 0
    for x = x1, x2 do for y = y1, y2 do
        if not inpen[x .. ',' .. y] then
            local st = shape(x, y, zp)
            if st and st ~= Sh.WALL and dfhack.maps.getWalkableGroup(xyz2pos(x, y, zp)) ~= 0 then
                open_ = open_ + 1
                if not dfhack.buildings.findAtTile(xyz2pos(x, y, zp)) then
                    if pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.Wall, pos = xyz2pos(x, y, zp)}) then placed = placed + 1 end
                end
            end
        end
    end end
    if open_ > 0 then
        if placed > 0 then dfhack.gui.showAnnouncement('The execution pit had a way out. Masons are walling it up.', COLOR_LIGHTRED, true) end
        return ('the pen has a way out: walling up %d tile%s around it (executions paused)'):format(open_, open_ == 1 and '' or 's')
    end
    return 'the pen is still joined to the fort (a stair or ramp inside it?): executions paused'
end

local function bridge_dir(d)
    local D = df.building_bridgest.T_direction
    if d[1] == 1 then return D.Right elseif d[1] == -1 then return D.Left elseif d[2] == 1 then return D.Down else return D.Up end
end

-- anything alive that isn't ours down in the shaft or the pen? Tame, harmless
-- animals don't count: a stray cat in the shaft held the builders for 469
-- days at Fortresstome (a pitted giant rat was the real reason for the lock)
local function intruder(sh)
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and not dfhack.units.isCitizen(u) and u.pos.z >= sh.zb - 1 and u.pos.z < sh.zt
            and math.abs(u.pos.x - sh.p[1]) <= 3 and math.abs(u.pos.y - sh.p[2]) <= 4
            and not (dfhack.units.isTame(u) and not dfhack.units.isDanger(u) and u.civ_id == df.global.plotinfo.civ_id) then return u end
    end
end
-- no executions while the builders work down there (a pitted giant rat
-- walked out up their stair): the pit zone is off until the shaft is resealed
local function pit_zone(sh)
    for _, zn in ipairs(df.global.world.buildings.other.ACTIVITY_ZONE) do
        if zn.type == df.civzone_type.Pond and zn.z == sh.zt and zn.x1 <= sh.p[1] and zn.x2 >= sh.p[1] and zn.y1 <= sh.p[2] and zn.y2 >= sh.p[2] then return zn end
    end
end
local WORKING = {open = true, dig = true, drop = true, cap = true, crusher = true, reseal = true}
local SEALED = {crusher = true, reseal = true, hatch = true, running = true}   -- the spur is capped by now
-- one of ours anywhere below the cap: the pen, the spur, the shaft.
-- shut_in: only those who can't walk back up to the shaft stair's top. The
-- builder walking down the shaft stair to lay the spur's cap floor counted as
-- "shut in", so the pit tore its own unbuilt cap down and went back to
-- 'open' -> 'dig' over and over (Chantedink: stuck for 1.5 years, ~300
-- impossible stair digs cancelled).
local function ours_below(sh, shut_in)
    local zp = sh.zb - 1
    local top = xyz2pos(sh.s[1], sh.s[2], sh.zt)
    local function stuck(u)
        if not u then return nil end
        if shut_in and dfhack.maps.canWalkBetween(u.pos, top) then return nil end
        return u
    end
    for _, t in ipairs(pen_tiles(sh)) do
        local u = stuck(units_on(t[1], t[2], zp, true))
        if u then return u end
    end
    local sx, sy = spur(sh)
    for zz = zp, sh.zt - 1 do
        for _, t in ipairs({sh.p, sh.s, sh.r, {sx, sy}}) do
            local u = stuck(units_on(t[1], t[2], zz, true))
            if u then return u end
        end
    end
end
-- loose items in the pen are forbidden before it's capped: haulers went
-- down for the stone dug out of it and were shut in (Polishring: 11 trapped,
-- 4 dead of thirst, 4 from falling down the drop)
local function forbid_pen_items(sh)
    local zp, n = sh.zb - 1, 0
    for _, t in ipairs(pen_tiles(sh)) do
        local blk = dfhack.maps.getTileBlock(t[1], t[2], zp)
        for _, id in ipairs(blk and blk.items or {}) do
            local it = df.item.find(id)
            if it and it.pos.x == t[1] and it.pos.y == t[2] and it.pos.z == zp and it.flags.on_ground and not it.flags.forbid then
                it.flags.forbid = true n = n + 1
            end
        end
    end
    return n
end

-- while the shaft is open, loose items anywhere below the cap are bait: the
-- chute's foot holds thousands of dump-marked items, and DF posts DumpItem
-- jobs for them the moment the builders' stair opens. Haulers walked down,
-- the reseal took the stair out behind them, and 7 starved below
-- (Chantedink 213). Forbid everything loose in the pen, the foot, the
-- crusher tile and the shaft columns while the pit is being worked on.
-- `keep` (optional): set of 'x,y,z' tiles whose items are left alone (the
-- unbuilt crusher's own site, see clear_crusher_site)
local function forbid_shaft_items(sh, keep)
    local n = forbid_pen_items(sh)
    local sx, sy = spur(sh)
    local cr, beyond = crusher(sh)
    local cols = {sh.p, sh.s, sh.r, {sx, sy}, cr, beyond}
    for zz = sh.zb, sh.zt - 1 do
        for _, t in ipairs(cols) do
            local blk = dfhack.maps.getTileBlock(t[1], t[2], zz)
            local skip = keep and keep[t[1] .. ',' .. t[2] .. ',' .. zz]
            for _, id in ipairs((not skip) and blk and blk.items or {}) do
                local it = df.item.find(id)
                if it and it.pos.x == t[1] and it.pos.y == t[2] and it.pos.z == zz and it.flags.on_ground
                    and not it.flags.forbid and not it.flags.in_job then
                    it.flags.forbid = true n = n + 1
                end
            end
        end
    end
    return n
end

-- The builders' stair, the chute and the crusher floor must stay cut off
-- from the fort too, not only the pen. Sculpturebells 140 (run 406): df-ai's
-- archery range dug a straight tunnel (25,72)-(25,63) on z164 in 108 that
-- ended right beside the shaft stair, so the stair column and the crusher
-- floor at its foot joined the fort. Every drop's refuse still lay there
-- dump-marked, haulers carried it back up to the hatch, the dump stream never
-- went quiet and each drop cut 10-49 trips short (319 "Drop-off
-- inaccessible" per 2251 gamelog lines, the top cancel). Any open tile beside
-- the shaft (any level from the foot up to just under the cap) that the fort
-- can walk on is walled up, once none of ours is inside; meanwhile the loose
-- items down there are forbidden (and held so df-ai doesn't unforbid them).
local function shaft_tiles(sh)
    local set, list = {}, {}
    local sx, sy = spur(sh)
    local _, beyond = crusher(sh)
    local function add(x, y, z)
        local k = x .. ',' .. y .. ',' .. z
        if not set[k] then set[k] = true list[#list + 1] = {x, y, z} end
    end
    for zz = sh.zb, sh.zt - 1 do
        add(sh.p[1], sh.p[2], zz) add(sh.s[1], sh.s[2], zz) add(sh.r[1], sh.r[2], zz)
    end
    add(sx, sy, sh.zb) add(beyond[1], beyond[2], sh.zb)
    return set, list
end
local function stair_holes(sh)
    local fg = reqscript('dfai-surface').fort_group()
    if fg == 0 then return nil end
    local joined = false
    for zz = sh.zb, sh.zt - 1 do
        if dfhack.maps.getWalkableGroup(xyz2pos(sh.s[1], sh.s[2], zz)) == fg then joined = true break end
    end
    if not joined then return nil end
    local set, list = shaft_tiles(sh)
    local holes, n = {}, 0
    for _, t in ipairs(list) do
        if dfhack.maps.getWalkableGroup(xyz2pos(t[1], t[2], t[3])) ~= 0 then
            for dx = -1, 1 do for dy = -1, 1 do
                local x, y, z = t[1] + dx, t[2] + dy, t[3]
                local k = x .. ',' .. y .. ',' .. z
                if not set[k] and not holes[k] then
                    local st = shape(x, y, z)
                    if st and st ~= Sh.WALL and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) ~= 0 then
                        holes[k] = {x, y, z} n = n + 1
                    end
                end
            end end
        end
    end
    return holes, n, list
end
local function seal_stair(sh)
    local holes, n, list = stair_holes(sh)
    if not holes then return nil end
    if n == 0 then return 'the shaft stair is joined to the fort, but not through a side opening' end
    local nf = forbid_shaft_items(sh)
    for _, t in ipairs(list) do
        local u = units_on(t[1], t[2], t[3], true)
        if u then
            return ('the shaft stair has %d way(s) in from the fort: walled up once %s is out (%d item(s) down there forbidden)'):format(n,
                dfhack.df2utf(dfhack.units.getReadableName(u)), nf)
        end
    end
    local placed, where = 0, {}
    for _, h in pairs(holes) do
        where[#where + 1] = ('%d,%d,%d'):format(h[1], h[2], h[3])
        if not dfhack.buildings.findAtTile(xyz2pos(h[1], h[2], h[3])) then
            if pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.Wall, pos = xyz2pos(h[1], h[2], h[3])}) then placed = placed + 1 end
        end
    end
    if placed > 0 then dfhack.gui.showAnnouncement('The refuse chute\'s stair had a way in from the fort. Masons are walling it up.', COLOR_LIGHTRED, true) end
    return ('the shaft stair has %d way(s) in from the fort: walling up %s'):format(n, table.concat(where, ' '))
end
-- refuse that went down the chute is dumped: it keeps its dump mark at the
-- foot, and DF hands out DumpItem jobs for marked items it can't reach
-- (cancelled at once, "Drop-off inaccessible") or carries them back up when
-- it can. Clear the mark on everything lying at the foot.
local function unmark_foot(sh)
    local cr, beyond = crusher(sh)
    local n = 0
    for _, t in ipairs({cr, beyond}) do
        local blk = dfhack.maps.getTileBlock(t[1], t[2], sh.zb)
        for _, id in ipairs(blk and blk.items or {}) do
            local it = df.item.find(id)
            if it and it.flags.dump and it.pos.x == t[1] and it.pos.y == t[2] and it.pos.z == sh.zb and it.flags.on_ground and not it.flags.in_job then
                it.flags.dump = false n = n + 1
            end
        end
    end
    return n
end

-- df-ai's Stocks unforbids every item lying at the dump's foot once a game
-- day (and everything once a year), which undid forbid_shaft_items 1296
-- times a day while the shaft stood open (Chantedink 213-11). Hand df-ai
-- the same tiles as held-forbidden while the pit is worked on, and clear
-- the list otherwise. In memory only: re-sent every pass.
local HOLD_KEY = 'dfai-pit'
local held_on = nil
local function hold_bait(sh, on)
    local okp, ai = pcall(require, 'plugins.df-ai')
    if not okp or not ai.set_hold_forbidden then return end
    if not on or not sh then
        if held_on ~= false then pcall(ai.set_hold_forbidden, HOLD_KEY, '') held_on = false end
        return
    end
    local t = {}
    for _, p in ipairs(pen_tiles(sh)) do t[#t + 1] = ('%d,%d,%d'):format(p[1], p[2], sh.zb - 1) end
    local sx, sy = spur(sh)
    local cr, beyond = crusher(sh)
    local cols = {sh.p, sh.s, sh.r, {sx, sy}, cr, beyond}
    for zz = sh.zb - 1, sh.zt - 1 do
        for _, c in ipairs(cols) do t[#t + 1] = ('%d,%d,%d'):format(c[1], c[2], zz) end
    end
    pcall(ai.set_hold_forbidden, HOLD_KEY, table.concat(t, ';'))
    held_on = true
end

-- a construction of ours whose material lies where the fort can't walk
-- (the rescue stair's stone was picked from inside the sealed pen) never
-- gets a worker: DF never swaps the item. Forbid the item and take the
-- unbuilt construction down; the next pass places it again with
-- reachable stone.
local function unbuildable(x, y, z)
    local b = dfhack.buildings.findAtTile(xyz2pos(x, y, z))
    if not b or b:getType() ~= df.building_type.Construction or b:getBuildStage() > 0 then return nil end
    local j = b.jobs[0]
    if not j or dfhack.job.getWorker(j) then return nil end
    local fg = reqscript('dfai-surface').fort_group()
    if fg == 0 then return nil end
    for _, ji in ipairs(j.items) do
        local it = ji.item
        if it and not dfhack.items.getHolderUnit(it) then
            local g = dfhack.maps.getWalkableGroup(xyz2pos(dfhack.items.getPosition(it)))
            if g ~= fg then
                it.flags.forbid = true
                dfhack.buildings.deconstruct(b)
                return ('its stone lay out of reach at %d,%d,%d: placed again'):format(it.pos.x, it.pos.y, it.pos.z)
            end
        end
    end
end

-- The crusher (a 2-tile drawbridge at the chute's foot) is built where the
-- dropped refuse lies, and forbid_shaft_items forbids everything there while
-- the pit is worked on. DF can't build over a FORBIDDEN item: the builder
-- cancels "Construct building: Item blocking site" and DF suspends the job
-- again; dfai-fort-health gives up after 3 resumes. Faintbridges 147-149
-- (run 417): the bridge sat suspended for 2 game years on 2 forbidden,
-- dump-marked boulders while 22 caged goblins waited for the pit. While the
-- bridge is unbuilt its site is kept out of the forbid, its loose items are
-- unforbidden and un-dumped (the builder moves them off; a dump trip would
-- carry them back up to the chute), and the job is resumed every 2000 ticks.
local function crusher_site(sh)
    local cr, beyond = crusher(sh)
    return {[cr[1] .. ',' .. cr[2] .. ',' .. sh.zb] = true, [beyond[1] .. ',' .. beyond[2] .. ',' .. sh.zb] = true}, {cr, beyond}
end
local function clear_crusher_site(s, sh, b)
    local _, tiles = crusher_site(sh)
    local n = 0
    for _, t in ipairs(tiles) do
        local blk = dfhack.maps.getTileBlock(t[1], t[2], sh.zb)
        for _, id in ipairs(blk and blk.items or {}) do
            local it = df.item.find(id)
            if it and it.pos.x == t[1] and it.pos.y == t[2] and it.pos.z == sh.zb and it.flags.on_ground
                and not it.flags.in_job and (it.flags.forbid or it.flags.dump) then
                it.flags.forbid = false
                it.flags.dump = false
                n = n + 1
            end
        end
    end
    s.crusher_cleared = (s.crusher_cleared or 0) + n
    local j = b.jobs[0]
    local resumed = false
    if j and j.job_type == df.job_type.ConstructBuilding and j.flags.suspend then
        local now = df.global.cur_year * 403200 + df.global.cur_year_tick
        if not s.crusher_resumed_at or now - s.crusher_resumed_at >= 2000 or now < s.crusher_resumed_at then
            j.flags.suspend = false
            s.crusher_resumed_at = now
            s.crusher_resumes = (s.crusher_resumes or 0) + 1
            resumed = true
        end
    end
    return n, resumed
end

local function guard(s)
    local sh = s.shaft
    hold_bait(sh, sh and (WORKING[s.phase] or s.stair_leak ~= nil))
    if not sh then return end
    s.leak = SEALED[s.phase] and pen_leak(sh) or nil
    local pz = pit_zone(sh)
    if pz then pz.spec_sub_flag.active = not WORKING[s.phase] and not s.leak end
    -- the chute hatch stays LOCKED: dwarves still walk on it and dump onto it
    -- (tested: 14 -> 165 items dumped onto a locked hatch in 7000 ticks) and
    -- `ai trigger <id> 0` still opens it (shut again within 10 ticks), but
    -- nothing else can open it to pass through (an unlocked hatch is a door
    -- in the floor; that fall matched no drop of ours)
    local ch = hatch_at(sh.r[1], sh.r[2], sh.zt)
    if ch and not ch.door_flags.forbidden then ch.door_flags.forbidden = true end
    local g = s.gate and df.building.find(s.gate)
    if not g then return end
    local foe = intruder(sh)
    if (foe ~= nil) ~= g.door_flags.forbidden then g.door_flags.forbidden = foe ~= nil end
    return foe
end

local step
-- open the hatch on the load (state 0 opens it; it swings shut by itself)
local function drop(s, sh, load_n, rotten, in_flight, drained)
    -- same-tick check: never open on our own dead
    local ours = ours_on_hatch(sh)
    if ours then
        s.ours_held = ours
        return false
    end
    trigger(s.hatch, false)
    s.dropped = (s.dropped or 0) + load_n
    -- remember the last few drops: in-flight dump jobs at that moment are
    -- cancelled by DF, so a drop with fl > 0 shows as a burst of "Drop-off
    -- inaccessible" at gamelog byte gl; dr = trips let land first by a drain
    s.opens = s.opens or {}
    table.insert(s.opens, {y = df.global.cur_year, t = df.global.cur_year_tick, load = load_n, rot = rotten, fl = in_flight, dr = drained, held = s.hatch_held or 0, tr = s.load_drains, gl = gamelog_size()})
    while #s.opens > 8 do table.remove(s.opens, 1) end
    s.hatch_held = nil
    s.drain_tried = nil
    s.load_drains = nil
    dfhack.timeout(150, 'ticks', function() pcall(function() local st = load() step(st) save(st) end) end)
    return true
end

-- every 20 ticks while the dump is switched off: drop once nothing is in
-- flight, give up (dump back on, try again next pass) at DRAIN_MAX
local drain_seen = 0   -- abs tick of the last drain_check (module state: gone after a reload)
local function drain_check()
    local ok, err = pcall(function()
        drain_seen = abs_tick()
        local s = load()
        local d = s.drain
        if not d then return end
        local sh = s.shaft
        local fl = dump_jobs_in_flight()
        local age = abs_tick() - d.t
        local late = age >= DRAIN_MAX
        -- at DRAIN_MAX drop on whatever is left: giving up switched the dump
        -- back on, and the blind drop at the hold cap then came with MORE
        -- trips out (run 383: a 2400-tick drain given up with >2 carrying,
        -- then the hatch opened on 33); only someone at the hatch or a busy
        -- chute keeps it waiting, at most 300 ticks more
        local carrying = (fl > 0 and late) and dump_trips_carrying() or 0
        -- past DRAIN_MAX drop once at most ROTTEN_LULL are carrying (run 405:
        -- dropping at DRAIN_MAX on whatever was out cut 9, 8 of them
        -- carrying); half of DRAIN_NEAR later drop on whatever is left
        local landed = fl == 0 or (age >= DRAIN_SOFT and fl <= ROTTEN_LULL)
            or (late and carrying <= ROTTEN_LULL) or age >= DRAIN_MAX + DRAIN_NEAR // 2
        if landed and sh and s.hatch and df.building.find(s.hatch) and not units_near(sh.r[1], sh.r[2], sh.zt) and not chute_busy(sh) then
            local load_n = items_at(sh.r[1], sh.r[2], sh.zt)
            if load_n > 0 then
                if drop(s, sh, load_n, items_at(sh.r[1], sh.r[2], sh.zt, function(it) return it.flags.rotten end), fl, d.fl) then
                    s.opens[#s.opens].c = carrying
                    s.drains = (s.drains or 0) + 1
                end
            end
            save(s)
            -- the dump comes back on once the hatch has swung shut
            dfhack.timeout(30, 'ticks', function() pcall(function() local st = load() end_drain(st) save(st) end) end)
            return
        end
        if age >= DRAIN_MAX + DRAIN_NEAR then
            end_drain(s)
            s.drain_tried = nil   -- the next pass may drain again (DRAIN_TRIES)
            s.hatch_held = (s.hatch_held or 0) + 1
            s.drain_aborts = (s.drain_aborts or 0) + 1
            s.drain_abort_last = {fl = fl, near = units_near(sh.r[1], sh.r[2], sh.zt) and true or false, busy = chute_busy(sh) and true or false}
            save(s)
            return
        end
        dfhack.timeout(20, 'ticks', drain_check)
    end)
    if not ok then
        pcall(function() local st = load() end_drain(st) st.drain_err = tostring(err) save(st) end)
    end
end

function step(s)
    local foe = guard(s)
    if foe then return 'LOCKED: ' .. dfhack.df2utf(dfhack.units.getReadableName(foe)) .. ' is down in the shaft; the builders wait' end
    if s.leak then return s.leak end
    local sh = s.shaft
    if not sh then
        sh = find_shaft()
        if not sh then return 'no execution pit with a refuse chute yet' end
        local ok, why = plan_ok(sh)
        if not ok then return 'pit found, but ' .. why end
        s.shaft, s.phase = sh, 'open'
    end
    local zp = sh.zb - 1
    local sx, sy = spur(sh)
    local cr, beyond = crusher(sh)
    local function removal_job(x, y, z)
        local l = df.global.world.jobs.list.next
        while l do
            local j = l.item
            if j and j.job_type == df.job_type.RemoveConstruction and j.pos.x == x and j.pos.y == y and j.pos.z == z then return j end
            l = l.next
        end
    end
    local function removing(x, y, z) return removal_job(x, y, z) ~= nil end
    if WORKING[s.phase] then
        local nf = forbid_shaft_items(sh, s.phase == 'crusher' and (crusher_site(sh)) or nil)
        if nf > 0 then s.forbidden_bait = (s.forbidden_bait or 0) + nf end
        for _, t in ipairs({{sh.s[1], sh.s[2], sh.zt}, {sx, sy, sh.zb}}) do
            local why = unbuildable(t[1], t[2], t[3])
            if why then
                s.replaced = (s.replaced or 0) + 1
                return ('the construction at %d,%d,%d: %s'):format(t[1], t[2], t[3], why)
            end
        end
    end
    -- never shut one of ours in: once the pen is sealed, a dwarf found below
    -- gets the miners' stair opened again (a constructed down stair), and the
    -- pit goes back to capping it once they're out
    if s.phase ~= 'open' and s.phase ~= 'dig' and s.phase ~= 'drop' then
        local u = ours_below(sh, true)
        if u then
            -- remember who ended up below and how long after our last drop,
            -- so the next fall can be put down to a drop of ours or not
            if s.phase ~= 'open' then
                local o = s.opens and s.opens[#s.opens]
                s.falls = s.falls or {}
                table.insert(s.falls, {y = df.global.cur_year, t = df.global.cur_year_tick, id = u.id, phase = s.phase,
                    after_drop = o and o.y == df.global.cur_year and (df.global.cur_year_tick - o.t) or -1, gl = gamelog_size()})
                while #s.falls > 8 do table.remove(s.falls, 1) end
            end
            local st = shape(sx, sy, sh.zb)
            -- back to the start: 'open' takes the cap off the shaft stair
            -- and puts the builders' stair in; cap and reseal then wait for
            -- everyone to be out
            s.phase = 'open'
            if st == Sh.STAIR_DOWN or st == Sh.STAIR_UPDOWN then
                goto spur_open
            end
            if st == Sh.FLOOR and is_construction(sx, sy, sh.zb) then
                if not removing(sx, sy, sh.zb) then dfhack.constructions.designateRemove(xyz2pos(sx, sy, sh.zb)) end
            elseif st == Sh.EMPTY then
                local b = dfhack.buildings.findAtTile(xyz2pos(sx, sy, sh.zb))
                if b and b:getType() == df.building_type.Construction and b:getSubtype() == df.construction_type.Floor and b:getBuildStage() < b:getMaxBuildStage() then
                    dfhack.buildings.deconstruct(b)
                elseif not b then
                    pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.DownStair, pos = xyz2pos(sx, sy, sh.zb)})
                end
            end
            return 'OPENING: ' .. dfhack.df2utf(dfhack.units.getReadableName(u)) .. ' is shut in below the pit; the miners\' stair is opened for them'
        end
    end
    ::spur_open::
    -- the builders' way down: df-ai capped the shaft stair with a constructed
    -- floor; it's swapped for a constructed down stair while the work goes on
    -- and capped again at the end
    if s.phase == 'open' then
        local x, y, z = sh.s[1], sh.s[2], sh.zt
        local st = shape(x, y, z)
        if st == Sh.STAIR_DOWN or st == Sh.STAIR_UPDOWN then
            -- a hatch over the builders' stair: it is locked the moment
            -- anything that isn't ours is down there (user: "there is still a
            -- way out": the open stair let a pitted creature walk up)
            local h = hatch_at(x, y, z)
            if built(h) then s.gate, s.phase = h.id, 'dig'
            else
                if not h then pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Hatch, pos = xyz2pos(x, y, z)}) end
                return 'a lockable hatch over the builders\' stair into the shaft'
            end
        elseif st == Sh.FLOOR and is_construction(x, y, z) then
            if not removing(x, y, z) then dfhack.constructions.designateRemove(xyz2pos(x, y, z)) end
            return 'opening the stair into the pit shaft for the builders'
        elseif st == Sh.EMPTY then
            if not dfhack.buildings.findAtTile(xyz2pos(x, y, z)) then
                pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.DownStair, pos = xyz2pos(x, y, z)})
            end
            return 'a stair down into the pit shaft for the builders'
        else
            return 'pit: the shaft stair top is something unexpected (' .. tostring(df.tiletype_shape[st]) .. ')'
        end
    end
    if s.phase == 'dig' then
        -- the miners' spur stair down beside the shaft stair, the pen, and the
        -- tile beyond the chute's foot for the crusher
        local left = 0
        local sst = shape(sx, sy, sh.zb)
        if sst == Sh.EMPTY then
            -- the spur is open space (its constructed stair was taken out):
            -- a down stair can't be dug there, so build one, as the
            -- shut-in rescue above does; 'cap' takes it out again
            left = left + 1
            drop_dig_jobs(sx, sy, sh.zb)
            local f = dfhack.maps.getTileFlags(sx, sy, sh.zb)
            if f and f.dig ~= DIG.No then f.dig = DIG.No end
            if not dfhack.buildings.findAtTile(xyz2pos(sx, sy, sh.zb)) then
                pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.DownStair, pos = xyz2pos(sx, sy, sh.zb)})
            end
        elseif sst == Sh.FLOOR and is_construction(sx, sy, sh.zb) then
            -- the cap (or the rescue's floor) is a construction: a stair
            -- can't be carved in it ("Carve downward staircase:
            -- Inappropriate dig square" forever, the pit stuck in 'dig'
            -- after a rescue). Take it up; the next pass builds the stair.
            left = left + 1
            drop_dig_jobs(sx, sy, sh.zb)
            local f = dfhack.maps.getTileFlags(sx, sy, sh.zb)
            if f and f.dig ~= DIG.No then f.dig = DIG.No end
            if not removing(sx, sy, sh.zb) then dfhack.constructions.designateRemove(xyz2pos(sx, sy, sh.zb)) end
        elseif sst ~= Sh.STAIR_DOWN and sst ~= Sh.STAIR_UPDOWN then left = left + 1 designate(sx, sy, sh.zb, DIG.DownStair) end
        if shape(sx, sy, zp) ~= Sh.STAIR_UP then left = left + 1 designate(sx, sy, zp, DIG.UpStair) end
        for _, t in ipairs(pen_tiles(sh)) do
            if not (t[1] == sx and t[2] == sy) and rock(t[1], t[2], zp) then left = left + 1 designate(t[1], t[2], zp, DIG.Default) end
        end
        if rock(beyond[1], beyond[2], sh.zb) then left = left + 1 designate(beyond[1], beyond[2], sh.zb, DIG.Default) end
        if left > 0 then return ('digging the pen under the pit: %d tiles left'):format(left) end
        s.phase = 'drop'
    end
    if s.phase == 'drop' then
        -- open the pit's floor into the pen
        if not open(sh.p[1], sh.p[2], sh.zb) then
            designate(sh.p[1], sh.p[2], sh.zb, DIG.Channel)
            return 'opening the pit floor into the pen'
        end
        s.phase = 'cap'
    end
    if s.phase == 'cap' then
        -- nobody of ours may be left down in the pen, and nothing left there
        -- to fetch
        forbid_pen_items(sh)
        local u = ours_below(sh)
        if u then return 'waiting for ' .. dfhack.df2utf(dfhack.units.getReadableName(u)) .. ' to climb out of the pen' end
        if shape(sx, sy, sh.zb) == Sh.STAIR_DOWN and is_construction(sx, sy, sh.zb) then
            -- the stair put back for a dwarf shut in below is a construction:
            -- a channel can't be dug in it ("Dig channel: Inappropriate dig
            -- square" 700+ times at Wetpage, and the pit stayed shut while
            -- 90 goblins sat caged). Take it out instead (it leaves
            -- open space, which gets the floor cap below), and drop the
            -- channel job that can never be done.
            drop_dig_jobs(sx, sy, sh.zb)
            if not removing(sx, sy, sh.zb) then dfhack.constructions.designateRemove(xyz2pos(sx, sy, sh.zb)) end
            return 'taking out the constructed stair into the pen'
        elseif shape(sx, sy, sh.zb) == Sh.STAIR_DOWN then
            designate(sx, sy, sh.zb, DIG.Channel)
            return 'closing the miners\' stair into the pen'
        elseif open(sx, sy, sh.zb) then
            if not dfhack.buildings.findAtTile(xyz2pos(sx, sy, sh.zb)) then
                pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.Floor, pos = xyz2pos(sx, sy, sh.zb)})
            end
            return 'flooring over the miners\' stair: the pen is sealed once it is built'
        end
        s.phase = 'crusher'
    end
    if s.phase == 'crusher' then
        local b = bridge_at(cr[1], cr[2], sh.zb)
        if b and b.x2 - b.x1 + b.y2 - b.y1 == 0 then
            -- an old 1-tile smasher here: fine as it is (it crushes when raised)
            s.bridge, s.one_tile, s.phase = b.id, true, 'reseal'
        elseif built(b) then
            s.bridge, s.phase = b.id, 'reseal'
            trigger(b.id, false)    -- state 0 raises a drawbridge (tested): up, waiting
        elseif not b then
            local x1, y1 = math.min(cr[1], beyond[1]), math.min(cr[2], beyond[2])
            pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Bridge, pos = xyz2pos(x1, y1, sh.zb),
                width = sh.d[1] ~= 0 and 2 or 1, height = sh.d[2] ~= 0 and 2 or 1, direction = bridge_dir(sh.d)})
            return 'building the crusher at the foot of the chute'
        else
            local n, resumed = clear_crusher_site(s, sh, b)
            return ('building the crusher at the foot of the chute (site: %d item(s) freed now, %d so far; job resumed %d time(s)%s)'):format(
                n, s.crusher_cleared or 0, s.crusher_resumes or 0, resumed and ', just now' or '')
        end
    end
    if s.phase == 'reseal' then
        -- cap the shaft stair again: nobody of ours left below (pen included)
        local x, y, z = sh.s[1], sh.s[2], sh.zt
        local u = ours_below(sh)
        if u then
            -- the stair removal is a job done minutes after it was ordered:
            -- if one of ours went down meanwhile, call it off (taking the
            -- stair out shut 7 haulers in at Chantedink)
            local rj = removal_job(x, y, z)
            if rj then dfhack.job.removeJob(rj) end
            return 'waiting for ' .. dfhack.df2utf(dfhack.units.getReadableName(u)) .. ' to come up out of the shaft'
        end
        local st = shape(x, y, z)
        local gh = hatch_at(x, y, z)
        if gh then
            gh.door_flags.forbidden = true
            if not gh.flags.almost_deleted then dfhack.buildings.deconstruct(gh) end
            return 'taking the builders\' hatch off the shaft stair'
        end
        if st == Sh.FLOOR then s.phase, s.gate = 'hatch', nil
        elseif st == Sh.STAIR_DOWN and is_construction(x, y, z) then
            if not removing(x, y, z) then dfhack.constructions.designateRemove(xyz2pos(x, y, z)) end
            return 'taking the builders\' stair out of the shaft'
        elseif st == Sh.EMPTY then
            if not dfhack.buildings.findAtTile(xyz2pos(x, y, z)) then
                pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Construction, subtype = df.construction_type.Floor, pos = xyz2pos(x, y, z)})
            end
            return 'capping the shaft stair again'
        else
            return 'pit: can\'t cap the shaft stair (' .. tostring(df.tiletype_shape[st]) .. ')'
        end
    end
    if s.phase == 'hatch' then
        local h = hatch_at(sh.r[1], sh.r[2], sh.zt)
        if built(h) then s.hatch, s.phase = h.id, 'running'
        elseif not h then
            if is_construction(sh.r[1], sh.r[2], sh.zt) and shape(sh.r[1], sh.r[2], sh.zt) == Sh.FLOOR then
                dfhack.constructions.designateRemove(xyz2pos(sh.r[1], sh.r[2], sh.zt))
                return 'taking up the floor over the chute for a hatch'
            end
            pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Hatch, pos = xyz2pos(sh.r[1], sh.r[2], sh.zt)})
            return 'a hatch over the refuse chute'
        else
            return 'a hatch over the refuse chute'
        end
    end
    if s.phase == 'running' then
        if not hatch_at(sh.r[1], sh.r[2], sh.zt) then s.phase = 'hatch' return 'the chute hatch is gone: rebuilding' end
        refresh_walk(s, sh)
        s.stair_leak = seal_stair(sh)
        local um = unmark_foot(sh)
        if um > 0 then s.foot_unmarked = (s.foot_unmarked or 0) + um end
        local ours_top, ou = ours_on_hatch(sh)
        if ou > 0 then
            s.ours_unmarked = (s.ours_unmarked or 0) + ou
            dfhack.gui.showAnnouncement(('The remains of %s were carried to the refuse chute. They stay up for burial.'):format(dfhack.utf2df(ours_top)), COLOR_YELLOW, false)
        end
        s.ours_held = ours_top
        -- drop the load (state 0 opens a hatch; it swings shut by itself)
        -- ...but not while dwarves are on their way with more: an open hatch
        -- leaves the dump zone with no floor, and DF cancels EVERY dump job in
        -- flight ("Dump item: Drop-off inaccessible", 5-8 at once after each
        -- wave of rotten-item marks). Wait for the wave to land, at most
        -- HATCH_HOLD passes, then drop it all at once.
        -- Past HATCH_HOLD, keep waiting (up to 3x) for a quiet moment with at
        -- most one trip in flight: a busy fort's dump stream rarely stops
        -- (Chantedink 225: 2 of 8 drops hit the 40-pass cap and cut 6 and 7
        -- dump trips short, the "Drop-off inaccessible" bursts).
        local load_n = items_at(sh.r[1], sh.r[2], sh.zt)
        local in_flight = load_n > 0 and dump_jobs_in_flight() or 0
        local held = s.hatch_held or 0
        local rotten = load_n > 0 and items_at(sh.r[1], sh.r[2], sh.zt, function(it) return it.flags.rotten end) or 0
        local cap = rotten > 0 and ROTTEN_HOLD or HATCH_HOLD
        -- Past the rotten cap, still wait (up to 3x) for a lull of at most
        -- ROTTEN_LULL trips: the dump stream comes in waves (Chantedink
        -- 261, sampled every ~350 ticks: 5,5,3,1,0,1,2,4,7,8,10 in flight),
        -- and opening blind at the cap cut 13, 11 and 9 trips short.
        -- the old lull wait, used once a drain was tried and given up (a big
        -- rotten wave: 130 kept 3+ carriers out through every drain)
        local long_wait = rotten > 0 and (in_flight > ROTTEN_LULL and held < 3 * ROTTEN_HOLD)
            or (rotten == 0 and in_flight > 1 and held < 3 * HATCH_HOLD)
        local now = abs_tick()
        if s.drain then
            -- a drain whose fast check was lost (reload, error): never leave
            -- the dump switched off
            if now - (s.drain.t or 0) > DRAIN_MAX + DRAIN_NEAR + 100 or now < (s.drain.t or 0) then end_drain(s)
            elseif now - drain_seen > 200 then
                -- a reload kept the drain in site data but not its check
                -- chain (nor the plugin's in-memory hold): pick both up
                plugin_drain(s.drain.zone, DRAIN_MAX + DRAIN_NEAR + 200 - (now - s.drain.t))
                drain_seen = now
                dfhack.timeout(20, 'ticks', drain_check)
            end
        elseif load_n > 0 and in_flight > 0 and held < cap then
            s.hatch_held = held + 1
        elseif s.hatch and load_n > 0 and in_flight > 0 and not s.drain_tried and (s.load_drains or 0) < DRAIN_TRIES then
            -- past the cap: switch the dump off and drop once the trips on
            -- their way have landed; a given-up drain is retried (up to
            -- DRAIN_TRIES per load) before the blind lull drop below
            local zn = dump_zone_at(sh.r[1], sh.r[2], sh.zt)
            if zn and zn.spec_sub_flag.active then
                zn.spec_sub_flag.active = false
                plugin_drain(zn.id, DRAIN_MAX + DRAIN_NEAR + 200)
                s.drain = {zone = zn.id, t = now, fl = in_flight}
                s.drain_tried = true
                s.load_drains = (s.load_drains or 0) + 1
                dfhack.timeout(20, 'ticks', drain_check)
            else
                s.hatch_held = held + 1
            end
        elseif load_n > 0 and in_flight > 0 and long_wait then
            s.hatch_held = held + 1
        elseif s.hatch and load_n > 0 and not units_near(sh.r[1], sh.r[2], sh.zt) and not chute_busy(sh) then
            drop(s, sh, load_n, rotten, in_flight)
        end
        -- crush what lies under the raised bridge: lower it, then raise it again
        local n = items_at(cr[1], cr[2], sh.zb)
        local ours = n > 0 and our_dead_at(cr[1], cr[2], sh.zb)
        local note = ''
        if ours then
            note = (': not crushing, the remains of %s lie there'):format(ours)
        elseif s.bridge and n > 0 and not units_on(cr[1], cr[2], sh.zb, true) and not s.cycling then
            s.cycling = true
            local id = s.bridge
            if s.one_tile then
                trigger(id, false)      -- the old 1-tile kind crushes on the way up
                dfhack.timeout(200, 'ticks', function() trigger(id, true) local st = load() st.cycling = nil save(st) end)
            else
                trigger(id, true)       -- down onto the refuse...
                dfhack.timeout(200, 'ticks', function() trigger(id, false) local st = load() st.cycling = nil save(st) end)   -- ...and back up
            end
            s.crushed = (s.crushed or 0) + n
        end
        local alive = 0
        for _, t in ipairs(pen_tiles(sh)) do
            for _, u in ipairs(df.global.world.units.active) do
                if u.pos.x == t[1] and u.pos.y == t[2] and u.pos.z == zp and not dfhack.units.isDead(u) then alive = alive + 1 end
            end
        end
        return ('running: %d in the pen alive, %d items crushed, %d dropped down the chute%s%s%s%s'):format(alive, s.crushed or 0, s.dropped or 0, note,
            s.reindexed and (', path index refreshed %dx after the hatch shut'):format(s.reindexed) or '',
            s.stair_leak and ('; ' .. s.stair_leak) or '',
            s.foot_unmarked and ('; %d item(s) at the foot unmarked for the dump'):format(s.foot_unmarked) or '')
            .. (s.ours_held and ('; hatch kept shut: the remains of %s lie on it, waiting for burial'):format(s.ours_held) or '')
            .. (s.ours_unmarked and ('; %d of our dead taken off the dump at the hatch'):format(s.ours_unmarked) or '')
    end
    return tostring(s.phase)
end

local function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local ok, res = pcall(step, s)
    s.last = ok and res or ('error: ' .. tostring(res))
    save(s)
end

function status()
    local s = load()
    local o = s.opens and s.opens[#s.opens]
    local tail = o and (' (last drop: %d items, %d dump trip(s) cut short, held %d passes%s)'):format(o.load or 0, o.fl or 0, o.held or 0,
        (o.dr and (', %d trip(s) let land first'):format(o.dr) or '')) or ''
    if s.drains or s.drain_aborts then tail = tail .. (' [dump drained before %d drop(s), %d drain(s) given up]'):format(s.drains or 0, s.drain_aborts or 0) end
    if s.drain then tail = tail .. ' [the dump is switched off while trips land]' end
    if s.drain_abort_last then local a = s.drain_abort_last tail = tail .. (' [last given-up drain: %s trips out%s%s]'):format(tostring(a.fl), a.near and ', someone at the hatch' or '', a.busy and ', someone in the chute' or '') end
    if s.drain_err then tail = tail .. ' [drain error: ' .. s.drain_err .. ']' end
    local f = s.falls and s.falls[#s.falls]
    if f then tail = tail .. (' [last one of ours found below: year %d tick %d, phase %s, %s]'):format(f.y, f.t, tostring(f.phase),
        (f.after_drop or -1) >= 0 and (f.after_drop .. ' ticks after our last drop') or 'no drop of ours this year') end
    return 'pit: ' .. tostring(s.last or 'not checked yet') .. tail
end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 300, 'ticks', tick)
    print('pit: watching')
elseif cmd == 'now' then
    dfhack.timeout(1, 'ticks', tick)
    print('pit: checking on the next tick')
elseif cmd == 'find' then
    local sh = find_shaft()
    if not sh then print('no pit found') return end
    local ok, why = plan_ok(sh)
    print(('pit %d,%d stair %d,%d chute %d,%d top %d bottom %d; spur %d,%d; %s'):format(sh.p[1], sh.p[2], sh.s[1], sh.s[2], sh.r[1], sh.r[2], sh.zt, sh.zb, sh.s[1] + sh.e[1], sh.s[2] + sh.e[2], ok and 'plan fits' or why))
else
    print(status())
end
