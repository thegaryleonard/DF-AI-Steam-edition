-- dfai-ghost-watch: the fort's restless dead, and the memorial slabs that put
-- them to rest (user: "a 'ghost watch' card on the overseer desk that has a
-- ghost and slab status tracker watcher thing").
--
-- Every game day, for each ghost on the map and EVERY fort dwarf who has
-- died without a memorial slab set (buried or not: user, "you can make slabs
-- for everyone before they are buried just to be safe") it follows the slab:
--   none -> on order -> being carved -> engraved, waiting to be set -> set
-- and the body: in a coffin, unburied, or lost. It fixes the gaps it safely
-- can: a missing EngraveSlab order is queued for that dwarf (the order df-ai
-- makes at a death can be lost or cancelled), blank slabs are ordered when the
-- engravers have none, and unzoned coffins get tomb zones (DFHack burial).
-- df-ai itself sets the engraved slabs on free cemetery floor (stocks
-- update_slabs); once the cemeteries are full this script sets them in
-- memorial halls, and orders another hall when no spot is free.
--   dfai-ghost-watch start | now | status | json
--@module = true

local json = require('json')
local repeatUtil = require('repeat-util')
local KEY = 'dfai-ghost-watch'
local QUEUE_PER_DAY = 10     -- new slab orders a day (each takes a mason a while)
local ENGRAVER_CAP = 6       -- most engravers asked of autolabor while slabs wait

G = rawget(_G, 'dfai_ghost_watch') or {last = 'not checked yet', rows = {}}
rawset(_G, 'dfai_ghost_watch', G)

local function name_of(hf)
    return hf and dfhack.df2utf(dfhack.translation.translateName(hf.name, false)) or '?'
end
local function ours(hf)
    if not hf then return false end
    for _, l in ipairs(hf.entity_links) do
        if l.entity_id == df.global.plotinfo.group_id then return true end
    end
    return false
end

-- slabs, coffins, orders and jobs, indexed by historical figure
local function index()
    local I = {engraved = {}, forbidden = {}, set = {}, ordered = {}, carving = {}, coffin = {}, blank = 0, blank_ordered = 0}
    for _, it in ipairs(df.global.world.items.other.SLAB) do
        if it.engraving_type == df.slab_engraving_type.Memorial then
            local b = dfhack.items.getHolderBuilding(it)
            if b and b:getType() == df.building_type.Slab then I.set[it.topic] = true
            else I.engraved[it.topic] = true if it.flags.forbid then I.forbidden[it.topic] = true end end
        elseif it.engraving_type == df.slab_engraving_type.Slab and not it.flags.in_job and not it.flags.forbid and not it.flags.in_building then
            I.blank = I.blank + 1
        end
    end
    for _, mo in ipairs(df.global.world.manager_orders.all) do
        if mo.job_type == df.job_type.EngraveSlab and mo.amount_left > 0 then I.ordered[mo.specdata.hist_figure_id] = true end
        if mo.job_type == df.job_type.ConstructSlab then I.blank_ordered = I.blank_ordered + mo.amount_left end
    end
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and j.job_type == df.job_type.EngraveSlab then
            local w = dfhack.job.getWorker(j)
            I.carving[j.specdata.hist_figure_id] = w and dfhack.df2utf(dfhack.units.getReadableName(w)) or 'waiting for an engraver'
        end
        l = l.next
    end
    for _, b in ipairs(df.global.world.buildings.other.COFFIN or {}) do
        for _, ci in ipairs(b.contained_items) do
            local it = ci.item
            if df.item_corpsest:is_instance(it) or df.item_corpsepiecest:is_instance(it) then
                local u = df.unit.find(it.unit_id)
                if u then I.coffin[u.hist_figure_id] = true end
            end
        end
    end
    return I
end

local function queue_slab(hfid)
    dfhack.run_command_silent('workorder', '{"job":"EngraveSlab","amount_total":1}')
    local A = df.global.world.manager_orders.all
    local mo = A[#A - 1]
    if mo and mo.job_type == df.job_type.EngraveSlab then mo.specdata.hist_figure_id = hfid return true end
end

-- to the front of its workshop's queue, unless the front job is being worked
local function to_front(j, jump_ok)
    local b = dfhack.job.getHolder(j)
    if not b then return end
    local idx
    for i, bj in ipairs(b.jobs) do if bj == j then idx = i break end end
    local front = b.jobs[0]
    if idx and idx > 0 and jump_ok(front) and not dfhack.job.getWorker(front) then
        b.jobs:erase(idx)
        b.jobs:insert(0, j)
    end
end

-- EngraveSlab jobs: do now and to the front of their workshop's queue (a
-- GHOST's slab in front of other slabs), but only as many unworked ones as
-- there are free blank slabs. The rest are HELD (suspended): marking every
-- one do-now with no blank slab made the fort's few masons take them, cancel
-- "Needs unengraved slab" and take them again (404 of 3000 gamelog lines at
-- Wetpage, 0 blank slabs, 50 do-now slab jobs, 7 ConstructSlab jobs nobody
-- worked), so the blank slabs they needed were never cut. While any are
-- held, ConstructSlab jobs get do-now and the front of the queue instead.
-- Nothing else suspends EngraveSlab jobs, so a suspended one is ours and is
-- released when blanks turn up (also after a reload).
-- A held job must not sit in a workshop, though: a shop takes 10 jobs, and
-- with one order per dead dwarf the held jobs filled every Mason's workshop
-- (Chantedink 276: 9 shops x 10 suspended EngraveSlab jobs, 0 blank slabs),
-- so the ConstructSlab and ConstructCoffin orders could never post a job: no
-- blank slab was ever cut (deadlock) and 51 dead waited for coffins. A job
-- that came from a manager order is therefore taken out of its shop and its
-- ORDER held instead (an AtLeast SLAB_HOLD slabs condition DF never meets,
-- status reset, never erased); held orders are released, ghosts first, as
-- blank slabs turn up.
SLAB_HOLD = 1000003
local function is_slab_hold(c)
    return c.compare_type == df.logic_condition_type.AtLeast and c.compare_val == SLAB_HOLD
end
local function order_hold(mo, hold)
    local idx
    for i, c in ipairs(mo.item_conditions) do if is_slab_hold(c) then idx = i end end
    if hold and not idx then
        local c = df.manager_order_condition_item:new()
        c.compare_type = df.logic_condition_type.AtLeast
        c.compare_val = SLAB_HOLD
        c.item_type = df.item_type.SLAB
        c.item_subtype = -1
        c.mat_type, c.mat_index = -1, -1
        c.metal_ore, c.min_dimension, c.reaction_id = -1, -1, -1
        c.has_tool_use, c.dye_color = -1, -1
        mo.item_conditions:insert('#', c)
    elseif not hold and idx then
        mo.item_conditions[idx]:delete()
        mo.item_conditions:erase(idx)
    end
    mo.status.active = false
    mo.status.validated = false
end
function prioritise_slabs(ghosts, blank)
    ghosts = ghosts or {}
    blank = blank or 0
    local engrave, construct = {}, {}
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and j.job_type == df.job_type.EngraveSlab then engrave[#engrave + 1] = j
        elseif j and j.job_type == df.job_type.ConstructSlab then construct[#construct + 1] = j end
        l = l.next
    end
    local orders = {}
    for _, mo in ipairs(df.global.world.manager_orders.all) do orders[mo.id] = mo end
    -- orders that have a job now (read before any job below is removed)
    local posted = {}
    for _, j in ipairs(engrave) do if j.order_id >= 0 then posted[j.order_id] = true end end
    -- ghosts' slabs first, then oldest job
    table.sort(engrave, function(a, b)
        local ga, gb = ghosts[a.specdata.hist_figure_id] and 1 or 0, ghosts[b.specdata.hist_figure_id] and 1 or 0
        if ga ~= gb then return ga > gb end
        return a.id < b.id
    end)
    local waiting, held, free = 0, 0, blank
    for _, j in ipairs(engrave) do
        local worked = dfhack.job.getWorker(j) ~= nil or #j.items > 0
        if worked or free > 0 then
            if not worked then free = free - 1 waiting = waiting + 1 end
            j.flags.suspend = false
            j.flags.do_now = true
            to_front(j, function(front)
                return front.job_type ~= df.job_type.EngraveSlab or front.flags.suspend or
                    (ghosts[j.specdata.hist_figure_id] and not ghosts[front.specdata.hist_figure_id])
            end)
        else
            local mo = j.order_id >= 0 and orders[j.order_id]
            if mo and mo.amount_left > 0 then
                order_hold(mo, true)
                dfhack.job.removeJob(j)   -- no worker, no items: frees the shop slot
            else
                j.flags.do_now = false
                j.flags.suspend = true
            end
            held = held + 1
        end
    end
    -- orders with no job in a shop (held ones and ones not posted yet): as
    -- many as blank slabs are left over may post, ghosts first, then the
    -- oldest; the rest are held (so new orders don't refill the shops)
    local rest = {}
    for _, mo in ipairs(df.global.world.manager_orders.all) do
        if mo.job_type == df.job_type.EngraveSlab and mo.amount_left > 0 and not posted[mo.id] then
            rest[#rest + 1] = mo
        end
    end
    table.sort(rest, function(a, b)
        local ga, gb = ghosts[a.specdata.hist_figure_id] and 1 or 0, ghosts[b.specdata.hist_figure_id] and 1 or 0
        if ga ~= gb then return ga > gb end
        return a.id < b.id
    end)
    local released = 0
    for _, mo in ipairs(rest) do
        local was = false
        for _, c in ipairs(mo.item_conditions) do if is_slab_hold(c) then was = true end end
        if free > 0 then
            free = free - 1
            if was then order_hold(mo, false) released = released + 1 end
        else
            if not was then order_hold(mo, true) end
            held = held + 1
        end
    end
    G.slab_released = (G.slab_released or 0) + released
    if held > 0 then
        for _, j in ipairs(construct) do
            j.flags.do_now = true
            to_front(j, function(front) return front.job_type ~= df.job_type.ConstructSlab end)
        end
    end
    return waiting, held
end

-- autolabor's ENGRAVER minimum: raised to the waiting slab jobs (capped)
-- while any wait, put back to what it was once none do
function engravers(waiting)
    local st = dfhack.persistent.getSiteData(KEY .. '-labor', {})
    local cur = dfhack.run_command_silent('autolabor', 'list'):match('ENGRAVER:%s+minimum (%d+)')
    cur = tonumber(cur)
    if not cur then return end
    if waiting > 0 then
        local want = math.min(ENGRAVER_CAP, math.max(waiting, cur))
        if st.old == nil then st.old = cur end
        if want > cur then dfhack.run_command_silent('autolabor', 'ENGRAVER', tostring(want), '200') end
    elseif st.old ~= nil then
        dfhack.run_command_silent('autolabor', 'ENGRAVER', tostring(st.old), '200')
        st.old = nil
    end
    dfhack.persistent.saveSiteData(KEY .. '-labor', st)
end

-- Engraved slabs nobody sets: df-ai sets them only on free cemetery floor,
-- and once its cemeteries were full (Wetpage: 216 set, 126 engraved and
-- left in the stockpiles, 27 ghosts walking) nothing did. They go into
-- memorial halls (dfai-build 'memorial'): ghosts' first, up to SET_PER_DAY a
-- day. With slabs waiting and no spot free, one more hall is ordered.
local SET_PER_DAY = 20
-- items lying loose on a tile, other than the ids in `own`: a slab set on a
-- tile where something lies is never built ("Construct building: Item
-- blocking site"), and DF never clears a tile for it
local function blocker_at(x, y, z, own)
    local blk = dfhack.maps.getTileBlock(x, y, z)
    -- (no occupancy.item shortcut: it reads false in the tick a building on
    -- the tile is taken down, with the stone still lying there)
    if not blk then return nil end
    for _, id in ipairs(blk.items) do
        local it = df.item.find(id)
        if it and it.pos.x == x and it.pos.y == y and it.pos.z == z and not (own and own[id])
            and not (it.flags.in_inventory or it.flags.in_building or it.flags.construction) then
            return it
        end
    end
    return nil
end
-- one free open-sky floor tile near the fort entrance for a slab, or nil
function outside_spot()
    local okS, S = pcall(reqscript, 'dfai-surface')
    if not okS or not S.find_near_gate then return nil end
    local p = S.find_near_gate(1, 1, function(x, y, z)
        local a = df.tiletype.attrs[dfhack.maps.getTileType(x, y, z) or 0]
        local d = dfhack.maps.getTileFlags(x, y, z)
        return a and a.shape == df.tiletype_shape.FLOOR and d and d.outside and not d.hidden
            and d.flow_size == 0 and not dfhack.buildings.findAtTile(xyz2pos(x, y, z)) and not blocker_at(x, y, z)
            and not (G.downed and G.downed[('%d,%d,%d'):format(x, y, z)])
    end, {min_dist = 3, max_dist = 12, levels = {0}})
    return p and {p.x1, p.y1, p.z}
end

-- order one memorial hall from dfai-build and put it at the front of the
-- queue (ghosts can't wait behind music halls or a hospital with no site)
local function order_memorial()
    dfhack.run_command_silent('dfai-build', 'new', 'memorial', '1')
    pcall(function()
        local b = dfhack.persistent.getSiteData('dfai-build', {})
        local q = b.queue or {}
        for i = #q, 2, -1 do
            if tostring(q[i]) == 'memorial' then table.insert(q, 1, table.remove(q, i)) break end
        end
        dfhack.persistent.saveSiteData('dfai-build', b)
    end)
end

-- Placed slabs (unbuilt Slab buildings) whose tile holds another item are
-- taken down, so their slab is set again on a clear spot next pass. Chantedink
-- 282 after a siege toppled slabs: 88 of 237 placed slabs stood on a tile
-- where ANOTHER placed slab's stone lay (43 of them suspended, each one's
-- stone blocking the next: none could ever be built), a murderous ghost's
-- slab among them; 592 "Item blocking site" cancels. Any slab placer's.
local UNBLOCK_PER_PASS = 60
local function unblock_slab_sites(ghost_hf)
    ghost_hf = ghost_hf or {}
    local doomed = {}
    for _, b in ipairs(df.global.world.buildings.other.SLAB or {}) do
        if #doomed >= UNBLOCK_PER_PASS then break end
        if b:getBuildStage() == 0 then
            local own, worked, cj = {}, false, nil
            for _, j in ipairs(b.jobs) do
                if j.job_type == df.job_type.ConstructBuilding then cj = j end
                if dfhack.job.getWorker(j) then worked = true end
                for _, r in ipairs(j.items) do if r.item then own[r.item.id] = true end end
            end
            for _, ci in ipairs(b.contained_items) do own[ci.item.id] = true end
            -- df-ai plugins before run 298 set free slabs in their cemetery
            -- rooms with no look at what lies on the tile, straight back onto
            -- the tiles taken down here (37 a pass, live): with such a plugin
            -- only ghosts' slabs are taken down (set_slabs sets them again in
            -- this tick, ghosts first, on a clear spot)
            local ghost = false
            for id in pairs(own) do
                local it = df.item.find(id)
                if it and it:getType() == df.item_type.SLAB and ghost_hf[it.topic] then ghost = true end
            end
            if cj and not worked and (ghost or not G.old_plugin) and blocker_at(b.x1, b.y1, b.z, own) then doomed[#doomed + 1] = b end
        end
    end
    -- a tile taken down here is not offered as a spot for two passes: in
    -- the pass that took it down the stone lying on it did not show yet,
    -- and the next slab went straight back onto it (live: 143 taken down
    -- and re-set onto the same 37 blocked tiles over two passes; the re-setter
    -- was df-ai's own cemetery slab placer, see unblock_slab_sites)
    local now = df.global.cur_year * 403200 + df.global.cur_year_tick
    G.downed = G.downed or {}
    for k, t in pairs(G.downed) do if now - t > 2400 or now < t then G.downed[k] = nil end end
    local n = 0
    for _, b in ipairs(doomed) do
        local k = ('%d,%d,%d'):format(b.x1, b.y1, b.z)
        if pcall(dfhack.buildings.deconstruct, b) then n = n + 1 G.downed[k] = now end
    end
    G.unblocked = (G.unblocked or 0) + n
    return n
end
function unblock_slabs(ghost_hf) return unblock_slab_sites(ghost_hf) end

-- Engraved memorial slabs lying FORBIDDEN on the floor. Raiders topple set
-- slabs, and the toppled slabs lay forbidden (Faintbridges 186-03: 13 slabs
-- toppled by goblins and humans, then 13 engraved slabs forbidden on the
-- floor; no script of ours forbids slabs). Nothing ever freed them: the
-- setters below skip forbidden items, the status still read "engraved,
-- waiting to be set", and a toppled slab's ghost rises: Mestthos came back
-- as a murderous ghost and scared Risen to death 11 days later. A memorial
-- slab has no other use, so a loose forbidden one is freed (a dwarf still
-- carries it) once no hostile is within 20 tiles / 5 z of it, unless it
-- stands in water (dfai-floodguard's hold) or in a cavern.
local RECLAIM_R, RECLAIM_Z = 20, 5
function reclaimable_slabs()
    local foes = {}
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and not u.flags1.inactive and not u.flags1.caged and not u.flags1.chained
            and not dfhack.units.isCitizen(u) and (u.flags1.active_invader or u.flags1.marauder or dfhack.units.isGreatDanger(u) or dfhack.units.isDanger(u)) then
            foes[#foes + 1] = u.pos
        end
    end
    local wet = {}
    pcall(function()
        for _, id in ipairs(dfhack.persistent.getSiteData('dfai-floodguard-wet', {ids = {}}).ids or {}) do wet[id] = true end
    end)
    local out, held = {}, 0
    for _, it in ipairs(df.global.world.items.other.SLAB) do
        local f = it.flags
        if it.engraving_type == df.slab_engraving_type.Memorial and it.topic ~= -1 and f.forbid and f.on_ground
            and not (f.in_building or f.in_job or f.in_inventory or f.construction or f.trader or f.removed) and not wet[it.id] then
            local p = it.pos
            local d = dfhack.maps.getTileFlags(p)
            local near = false
            for _, q in ipairs(foes) do
                if math.abs(q.x - p.x) <= RECLAIM_R and math.abs(q.y - p.y) <= RECLAIM_R and math.abs(q.z - p.z) <= RECLAIM_Z then near = true break end
            end
            if d and d.flow_size == 0 and not d.feature_global and not d.feature_local and not near then out[#out + 1] = it
            else held = held + 1 end
        end
    end
    return out, held
end

local function set_slabs(ghost_hf, unburied)
    unburied = unburied or {}
    local okb, B = pcall(reqscript, 'dfai-build')
    if not okb or not B.memorial_spots then return 0, 0, 'no room builder' end
    local freed, held = reclaimable_slabs()
    for _, it in ipairs(freed) do it.flags.forbid = false end
    G.reclaimed = (G.reclaimed or 0) + #freed
    local rnote = (#freed > 0 and ('; freed %d forbidden (toppled) memorial slab%s'):format(#freed, #freed == 1 and '' or 's') or '')
        .. (held > 0 and ('; %d forbidden memorial slab%s left (foe near, water or cavern)'):format(held, held == 1 and '' or 's') or '')
    local free = {}
    for _, it in ipairs(df.global.world.items.other.SLAB) do
        local f = it.flags
        if it.engraving_type == df.slab_engraving_type.Memorial and it.topic ~= -1
            and not (f.in_building or f.in_job or f.forbid or f.dump or f.garbage_collect or f.construction or f.trader or f.removed) then
            free[#free + 1] = it
        end
    end
    -- ghosts first, then dead lying in no coffin (ghosts in the making),
    -- then the rest: the loop below stops at the first slab with no spot
    local function rank(it) return ghost_hf[it.topic] and 2 or unburied[it.topic] and 1 or 0 end
    table.sort(free, function(a, b) return rank(a) > rank(b) end)
    local spots = {}
    for _, p in ipairs(B.memorial_spots()) do
        local a = df.tiletype.attrs[dfhack.maps.getTileType(p[1], p[2], p[3]) or 0]
        if a and a.shape == df.tiletype_shape.FLOOR and not dfhack.buildings.findAtTile(xyz2pos(p[1], p[2], p[3]))
            and not blocker_at(p[1], p[2], p[3]) and not (G.downed and G.downed[('%d,%d,%d'):format(p[1], p[2], p[3])]) then spots[#spots + 1] = p end
    end
    -- no hall spot free (owner: "slap them engraved slabs outside if
    -- necessary"): a ghost's slab, the slab of anyone whose body lies in no
    -- coffin (they rise if they wait: Chantedink 253, a thirst victim's
    -- ghost scared a swordmaster to death while 13 engraved slabs sat in
    -- storage for a hall still being dug), or any slab during a holiday
    -- (nobody digs a new hall then), is set on open ground near the gate.
    -- Slabs of dwarves already in a coffin wait for a hall.
    local okh, H = pcall(reqscript, 'dfai-holiday')
    local holiday = okh and H.is_active and H.is_active()
    local set, outside = 0, 0
    for i, it in ipairs(free) do
        if i > SET_PER_DAY then break end
        local p = table.remove(spots, 1)
        local out = false
        if not p and (ghost_hf[it.topic] or unburied[it.topic] or holiday) then p = outside_spot() out = p ~= nil end
        if not p then break end
        local ok = pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Slab, pos = xyz2pos(p[1], p[2], p[3]), items = {it}})
        if ok then set = set + 1 if out then outside = outside + 1 end end
    end
    local left = #free - set
    local ordered = outside > 0 and ('; %d set outside by the gate (no hall spot free)'):format(outside) or ''
    if left > 0 and #spots == 0 and not B.pending('memorial') then
        order_memorial()
        dfhack.gui.showAnnouncement(('%d memorial slabs have nowhere to go: a memorial hall will be dug.'):format(left), COLOR_LIGHTCYAN, false)
        ordered = ordered .. '; ordered a memorial hall'
    end
    return set, left, ordered .. rnote
end

-- Placed slabs (ConstructBuilding on a Slab) waiting to be set: while a
-- GHOST's slab waits, only ghosts' slabs are do-now, so builders take them
-- first. Chantedink 282 (767 dead, 14 citizens): 537 slab constructions, all
-- do-now, 7 dwarves setting them in no order, and a murderous ghost's placed
-- slab (job 73 of 537, unworked) waited while its ghost scared a dwarf to
-- death. With no ghost slab waiting, every slab job is do-now again (as
-- df-ai marks construction jobs). df-ai plugins older than run 297 re-mark
-- every construction job do-now each pass; seen that, this step stands down
-- (no tug of war) and says so in the status.
local function ghost_slabs_first(ghost_hf)
    local ghost_jobs, other_jobs = {}, {}
    for _, b in ipairs(df.global.world.buildings.other.SLAB or {}) do
        if b:getBuildStage() < b:getMaxBuildStage() then
            for _, j in ipairs(b.jobs) do
                if j.job_type == df.job_type.ConstructBuilding then
                    local ghost = false
                    for _, r in ipairs(j.items) do
                        local it = r.item
                        if it and it:getType() == df.item_type.SLAB and ghost_hf[it.topic] then ghost = true end
                    end
                    if ghost then ghost_jobs[#ghost_jobs + 1] = j else other_jobs[#other_jobs + 1] = j end
                end
            end
        end
    end
    -- did df-ai put back do-now on the jobs cleared last time?
    if G.cleared and not G.old_plugin then
        local back, seen = 0, 0
        local live = {}
        for _, j in ipairs(other_jobs) do live[j.id] = j end
        for id in pairs(G.cleared) do
            local j = live[id]
            if j then seen = seen + 1 if j.flags.do_now then back = back + 1 end end
        end
        if seen > 0 and back * 2 > seen then G.old_plugin = true end
    end
    G.cleared = nil
    if G.old_plugin then
        return ('; %d ghost slab%s placed (df-ai re-marks every slab job do-now: needs the run-297 plugin)'):format(#ghost_jobs, #ghost_jobs == 1 and '' or 's')
    end
    if #ghost_jobs > 0 then
        G.cleared = {}
        local cleared = 0
        for _, j in ipairs(ghost_jobs) do j.flags.do_now = true end
        for _, j in ipairs(other_jobs) do
            if j.flags.do_now and not dfhack.job.getWorker(j) then
                j.flags.do_now = false
                G.cleared[j.id] = true
                cleared = cleared + 1
            end
        end
        return ('; %d ghost slab%s placed go first (%d other slab job%s wait)'):format(#ghost_jobs, #ghost_jobs == 1 and '' or 's', #other_jobs, #other_jobs == 1 and '' or 's')
    end
    for _, j in ipairs(other_jobs) do j.flags.do_now = true end
    return ''
end
function ghost_slab_jobs_first(ghost_hf) return ghost_slabs_first(ghost_hf or {}) end

local function step()
    if not dfhack.isMapLoaded() or df.global.gamemode ~= df.game_mode.DWARF then return end
    local I = index()
    local rows, seen = {}, {}
    -- the ghosts walking the fort
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isGhost(u) then   -- ghosts count as dead: 'not isDead' hid all of them
            local hf = df.historical_figure.find(u.hist_figure_id)
            seen[u.hist_figure_id] = true
            rows[#rows + 1] = {hf = u.hist_figure_id, name = name_of(hf), ghost = true,
                kind = u.ghost_info and df.ghost_type[u.ghost_info.type] or 'ghost'}
        end
    end
    -- and every fort dwarf who died without a slab set, in a coffin or not:
    -- a slab first, the burial after (a body can still go missing)
    for _, u in ipairs(df.global.world.units.all) do
        if dfhack.units.isDead(u) and dfhack.units.isDwarf(u) and not seen[u.hist_figure_id] then
            local hf = df.historical_figure.find(u.hist_figure_id)
            if hf and ours(hf) and not I.set[u.hist_figure_id] then
                seen[u.hist_figure_id] = true
                rows[#rows + 1] = {hf = u.hist_figure_id, name = name_of(hf), ghost = false}
            end
        end
    end
    -- each one's slab and body, and the fixes
    local queued, need_blank, carving = 0, 0, 0
    for _, r in ipairs(rows) do
        if I.set[r.hf] then r.slab = 'set'
        elseif I.engraved[r.hf] then r.slab = I.forbidden[r.hf] and 'engraved, lying forbidden (toppled?)' or 'engraved, waiting to be set'
        elseif I.carving[r.hf] then r.slab = 'being carved (' .. I.carving[r.hf] .. ')' carving = carving + 1
        elseif I.ordered[r.hf] then r.slab = 'on order' need_blank = need_blank + 1
        elseif queued < QUEUE_PER_DAY and queue_slab(r.hf) then r.slab = 'on order (just queued)' queued = queued + 1 need_blank = need_blank + 1
        else r.slab = 'none' end
        r.body = I.coffin[r.hf] and 'in a coffin' or 'not in a coffin'
    end
    -- stone for the slabs: masons only cut slabs from plain ("non-economic")
    -- stone. Polishring had built every plain boulder into its walls and
    -- had 128 gypsum boulders reserved for plaster, while 64 dead waited for
    -- memorials and 23 of them walked. With dead waiting and no loose plain
    -- stone, the commonest reserved stone that isn't an ore, flux or fuel is
    -- freed for as long as there's more than 20 of it, then reserved again.
    -- (engrave jobs waiting with no blank slab need stone as much as slabs
    -- on order: with every row "being carved", stone was never looked for)
    local need_stone = need_blank + math.max(0, carving - I.blank)
    pcall(function()
        local es = df.global.plotinfo.economic_stone
        G.freed = G.freed or {}
        local plain, econ = 0, {}
        local shop
        for _, w in ipairs(df.global.world.buildings.other.WORKSHOP_MASON or {}) do shop = xyz2pos(w.centerx, w.centery, w.z) break end
        for _, b in ipairs(df.global.world.items.other.BOULDER) do
            local f = b.flags
            if b.mat_type == 0 and not (f.construction or f.in_building or f.in_job or f.forbid or f.dump or f.garbage_collect or f.trader)
                and (not shop or dfhack.maps.canWalkBetween(xyz2pos(dfhack.items.getPosition(b)), shop)) then
                if es[b.mat_index] == 0 and not G.freed[b.mat_index] then plain = plain + 1
                elseif es[b.mat_index] ~= 0 or G.freed[b.mat_index] then econ[b.mat_index] = (econ[b.mat_index] or 0) + 1 end
            end
        end
        -- re-reserve what's run low, or everything once the dead are seen to
        for mi in pairs(G.freed) do
            if need_stone == 0 or (econ[mi] or 0) <= 20 then es[mi] = 1 G.freed[mi] = nil end
        end
        if need_stone > 0 and plain < 5 and not next(G.freed) then
            local best, bn
            for mi, n in pairs(econ) do
                local raw = df.inorganic_raw.find(mi)
                local keep = not raw or #raw.metal_ore.mat_index > 0 or raw.material.flags.IS_METAL
                for _, rc in ipairs(raw and raw.material.reaction_class or {}) do
                    if rc.value == 'FLUX' or rc.value == 'COAL' then keep = true end
                end
                if not keep and n > 20 and (not bn or n > bn) then best, bn = mi, n end
            end
            if best then
                es[best] = 0
                G.freed[best] = true
                dfhack.gui.showAnnouncement(('No plain stone for memorial slabs: %s is freed for them for now.'):format(df.inorganic_raw.find(best).id:lower()), COLOR_LIGHTCYAN, false)
            end
        end
        -- nothing to free either: plain stone only comes from digging, and a
        -- grown fort may dig nothing for seasons (Chantedink 257 after a
        -- siege: 0 dig jobs, 0 free plain boulders in reach, 25 slab orders
        -- and the standing orders cancelling "Needs non-economic hard stone
        -- boulders" 88 times in 75000 gamelog lines). A memorial hall is dug
        -- for its stone: its 45 tiles leave boulders and it holds 16 of the
        -- slabs. One on order at a time, at most one every 28 game days.
        G.quarry = nil
        if need_stone > 0 and plain < 5 and not next(G.freed) then
            local okb, B = pcall(reqscript, 'dfai-build')
            if okb and not B.pending('memorial') then
                local st = dfhack.persistent.getSiteData(KEY .. '-quarry', {})
                local now = df.global.cur_year * 403200 + df.global.cur_year_tick
                if not st.at or now - st.at >= 28 * 1200 or now < st.at then
                    order_memorial()
                    st.at, st.n = now, (st.n or 0) + 1
                    dfhack.persistent.saveSiteData(KEY .. '-quarry', st)
                    G.quarry = ('; no plain stone in reach (%d): a memorial hall is dug for its stone'):format(plain)
                    dfhack.gui.showAnnouncement('No plain stone for memorial slabs: a memorial hall will be dug for its stone.', COLOR_LIGHTCYAN, false)
                end
            elseif okb then
                G.quarry = ('; no plain stone in reach (%d): waiting for the memorial hall on order'):format(plain)
            end
        end
    end)
    -- blank slabs for the engravers
    local short = math.min(need_blank, 10) - I.blank - I.blank_ordered
    if short > 0 then
        dfhack.run_command_silent('workorder', ('{"job":"ConstructSlab","amount_total":%d,"material":"INORGANIC"}'):format(short))
    end
    -- slabs come first (user: "deffo prioritize ghosts"): every slab job is
    -- marked do-now and moved to the front of its workshop's queue (a shop
    -- only posts its front job), and autolabor is asked for more engravers
    -- while slab jobs wait; the old minimum comes back when they're done
    local ghost_hf = {}
    for _, r in ipairs(rows) do if r.ghost then ghost_hf[r.hf] = true end end
    local waiting, held = prioritise_slabs(ghost_hf, I.blank)
    G.held = held
    engravers(waiting)
    local unburied = {}
    for _, r in ipairs(rows) do if not r.ghost and not I.coffin[r.hf] then unburied[r.hf] = true end end
    local okub, nub = pcall(unblock_slab_sites, ghost_hf)
    local okset, nset, nleft, sord = pcall(set_slabs, ghost_hf, unburied)
    local setnote = okset and ((nset > 0 and ('; set %d slab%s in a memorial hall'):format(nset, nset > 1 and 's' or '') or '')
        .. (nleft > 0 and ('; %d engraved slab%s waiting for a spot'):format(nleft, nleft > 1 and 's' or '') or '') .. (sord or ''))
        or ('; slab setting error: ' .. tostring(nset))
    if not okub then setnote = setnote .. '; unblock error: ' .. tostring(nub)
    elseif nub > 0 then setnote = setnote .. ('; took down %d placed slab%s whose tile something else lay on'):format(nub, nub == 1 and '' or 's') end
    local okg, gnote = pcall(ghost_slabs_first, ghost_hf)
    setnote = setnote .. (okg and gnote or ('; ghost slab order error: ' .. tostring(gnote)))
    -- coffins that nobody can be buried in (no tomb zone)
    pcall(dfhack.run_command_silent, 'burial')
    local ghosts = 0
    for _, r in ipairs(rows) do if r.ghost then ghosts = ghosts + 1 end end
    G.rows, G.blank, G.at = rows, I.blank, df.global.cur_year_tick
    if #rows == 0 then
        G.last = 'No ghosts. Every dead dwarf of the fort has a memorial slab set.'
    else
        local parts = {}
        for i, r in ipairs(rows) do
            if i > 6 then parts[#parts + 1] = ('and %d more'):format(#rows - 6) break end
            parts[#parts + 1] = ('%s%s: slab %s, body %s'):format(r.name, r.ghost and (' (' .. r.kind:gsub('(%l)(%u)', '%1 %2'):lower() .. ')') or '', r.slab, r.body)
        end
        G.last = ('%d ghost%s walking; %d dead without a memorial slab set yet; %d blank slabs; %d slab job%s waiting for an engraver%s. %s'):format(ghosts, ghosts == 1 and '' or 's', #rows - ghosts, I.blank, waiting, waiting == 1 and '' or 's',
            (queued > 0 and ('; queued %d slab%s'):format(queued, queued > 1 and 's' or '') or '') .. (short > 0 and ('; ordered %d blank'):format(short) or '') .. ((G.held or 0) > 0 and ('; %d held until blank slabs are cut'):format(G.held) or '') .. setnote .. (G.quarry or ''),
            table.concat(parts, '; '))
    end
end

function status() return 'ghost watch: ' .. G.last end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', function() local ok, e = pcall(step) if not ok then G.last = 'error: ' .. tostring(e) end end)
    dfhack.timeout(1, 'ticks', function() pcall(step) end)
    print('ghost watch: daily')
elseif cmd == 'now' then
    dfhack.timeout(1, 'ticks', function() local ok, e = pcall(step) if not ok then G.last = 'error: ' .. tostring(e) end end)
    print('ghost watch: checking on the next tick')
elseif cmd == 'json' then
    print(json.encode({rows = G.rows, blank = G.blank, last = G.last}))
else
    print(status())
end
