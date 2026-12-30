-- dfai-cavern-seal: breach, then seal (user: "you have to breach and seal the
-- first cavern before cave moss will grow on dirt"). df-ai's "Find Next
-- Cavern" digs an outpost corridor into each cavern; once the cavern is
-- discovered (that's what lets cave moss grow), a constructed wall goes up
-- in the corridor at its turning tile (df-ai logs it as "outpost: wall"), so
-- nothing walks in from the caverns. Waits while any citizen is out in that
-- cavern, so nobody is shut outside.
--   dfai-cavern-seal start | now | status
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-cavern-seal'
local function load() return dfhack.persistent.getSiteData(KEY, {done = {}}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end

-- every outpost df-ai planned: its wall (corridor turn) and target (cavern floor).
-- Run 492: this used to read only the last 8 MB of df-ai.log (one file for
-- every fort, 460 MB at Faintbridges), and that fort's 30 outposts were
-- logged ~20 MB back, so the loop saw none and did nothing for years. Now the
-- outposts are kept in site data (s.ops): the first pass reads back to this
-- fort's last "Planning complete" line (at most 64 MB), later passes read a
-- 2 MB tail and add what is new. Lines before a "Planning complete" in the
-- text belong to an older fort and are skipped.
local function scan_outposts(text, out)
    local p = 1
    while true do
        local a = text:find('Planning complete', p, true)
        if not a then break end
        p = a + 1
    end
    local wall
    local pos = p
    while true do
        local a, b = text:find('outpost: ', pos, true)
        if not a then break end
        local e = text:find('\n', b, true) or #text
        local line = text:sub(a, e)
        local x, y, z = line:match('^outpost: wall %((%d+), (%d+), (%d+)%)')
        if x then wall = {tonumber(x), tonumber(y), tonumber(z)} end
        local tx, ty, tz = line:match('^outpost: target %((%d+), (%d+), (%d+)%)')
        if tx and wall then
            out[('%d,%d,%d'):format(wall[1], wall[2], wall[3])] = {wall = wall, target = {tonumber(tx), tonumber(ty), tonumber(tz)}}
            wall = nil
        end
        pos = e + 1
    end
end
local SEED_MAX, CHUNK = 64 * 1024 * 1024, 4 * 1024 * 1024
local function outposts(s)
    s.ops = s.ops or {}
    local f = io.open(dfhack.getDFPath() .. '/df-ai.log', 'rb')
    if not f then return s.ops end
    local size = f:seek('end')
    local from = math.max(0, size - 2 * 1024 * 1024)
    if not s.ops_seeded then
        -- back to the last "Planning complete" (this fort's start)
        local p, found = size, nil
        while p > 0 and size - p < SEED_MAX and not found do
            local a = math.max(0, p - CHUNK)
            f:seek('set', a)
            local chunk = f:read(p - a + 32) or ''
            local i, last = 1, nil
            while true do
                local k = chunk:find('Planning complete', i, true)
                if not k then break end
                last, i = k, k + 1
            end
            if last then found = a + last - 1 end
            p = a
        end
        from = found or math.max(0, size - SEED_MAX)
    end
    f:seek('set', from)
    local text = f:read('a') or ''
    f:close()
    scan_outposts(text, s.ops)
    s.ops_seeded = true
    return s.ops
end

local function region_of(x, y, z)
    local b = dfhack.maps.getTileBlock(x, y, z)
    return b and b.global_feature ~= -1 and df.world_underground_region.find(b.global_feature)
end
local function citizens_out_in(region)
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        local d = dfhack.maps.getTileFlags(u.pos)
        if d and d.feature_global and region_of(u.pos.x, u.pos.y, u.pos.z) == region then return true end
    end
end
-- the walk group most citizens stand in (the fort's). Defined BEFORE
-- shut_out: a local function is only visible below its definition, and run
-- 489's call from above it read the nil global 'fort_group', so every sealed
-- pass errored before its wall re-check (run 490).
local function fort_group()
    local n, best, bn = {}, 0, 0
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        local g = dfhack.maps.getWalkableGroup(u.pos)
        if g ~= 0 then
            n[g] = (n[g] or 0) + 1
            if n[g] > bn then best, bn = g, n[g] end
        end
    end
    return best
end
-- citizens standing in the cavern floor's walk group (shut out by the wall)
local function shut_out(w)
    local cg = dfhack.maps.getWalkableGroup(xyz2pos(w.cavern[1], w.cavern[2], w.cavern[3]))
    local n, who = 0, nil
    -- an OPEN gate joins the cavern to the fort's walk group: then nobody is
    -- shut out. Run 489: with the wall down every one of 185 citizens read as
    -- "shut out", the gate went to 'door' and freed every forbidden cavern
    -- item, and 11 haulers streamed out past a giant olm.
    if cg == 0 or cg == fort_group() then return 0 end
    for _, u in ipairs(dfhack.units.getCitizens(true)) do
        if dfhack.maps.getWalkableGroup(u.pos) == cg then
            n = n + 1
            who = who or u
        end
    end
    return n, who
end
local function shape(x, y, z)
    local tt = dfhack.maps.getTileType(x, y, z)
    return tt and df.tiletype.attrs[tt].shape
end

-- After the seal: the FIRST cavern is opened again for its ore once the army
-- can clear it (user: "mine the first cavern if its safe after squads can
-- clear it out"). Ready = at least 2 squads of 5+ armed, armored dwarves. The
-- wall comes down, the squads get a kill list of every hostile or wild
-- creature seen out there, and after 3 quiet days dfai-cavern-ore starts.
-- A great danger (forgotten beast, titan, demon...) out there stops the
-- mining and puts the wall back up once nobody is outside.
local READY_SQUADS, QUIET_DAYS = 2, 3

local function armed_armored_squads()
    local n = 0
    for _, sqid in ipairs(df.global.plotinfo.main.fortress_entity.squads) do
        local sq = df.squad.find(sqid)
        local good = 0
        for _, pos in ipairs(sq and sq.positions or {}) do
            if pos.occupant ~= -1 then
                local hf = df.historical_figure.find(pos.occupant)
                local u = hf and df.unit.find(hf.unit_id)
                if u and not dfhack.units.isDead(u) and dfhack.units.isActive(u) then
                    local ok = true
                    for _, cat in ipairs({'weapon', 'body', 'head', 'pants'}) do
                        for _, spec in ipairs(pos.equipment.uniform[cat]) do
                            if #spec.assigned == 0 then ok = false end
                        end
                    end
                    if ok then good = good + 1 end
                end
            end
        end
        if good >= 5 then n = n + 1 end
    end
    return n
end
-- what's out there in that cavern: hostile/wild creatures and great dangers.
-- Only creatures standing in the fort's walk group are foes (ordered and
-- counted against the quiet days); the rest (a bat in the air, a beast across
-- the lake) are returned as `far`. Sculpturebells 114: one giant bat flying
-- over the first cavern was put on all 12 squads' kill lists every game day,
-- df-ai's military pass dropped it again ("out of range" / one squad per
-- ordinary target), and the clearing never got a quiet day, so the cavern
-- was never mined (ralph run 321).
local function cavern_creatures(region)
    local foes, far, great = {}, {}, nil
    local fg = fort_group()
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and dfhack.units.isActive(u) and not dfhack.units.isCitizen(u)
            and not dfhack.units.isTame(u) and not u.flags1.caged and not dfhack.maps.getTileFlags(u.pos).hidden
            and dfhack.maps.getTileFlags(u.pos).feature_global and region_of(u.pos.x, u.pos.y, u.pos.z) == region then
            if dfhack.units.isGreatDanger(u) then great = u end
            if dfhack.units.isDanger(u) or dfhack.units.isWildlife(u) or dfhack.units.isGreatDanger(u) then
                if fg ~= 0 and dfhack.maps.getWalkableGroup(u.pos) == fg then foes[#foes + 1] = u.id else far[#far + 1] = u.id end
            end
        end
    end
    return foes, great, far
end
-- the squad that clears the cavern: ONE squad, the one with the most members
-- on the map who are armored AND hold their weapon now (in hand or strapped;
-- a crossbow only with bolts in the quiver). df-ai gives an ordinary creature
-- to one squad only and stays out while any squad holds it, so a list on
-- every squad was undone daily. A squad off duty (uniform in storage) is
-- never picked: Sculpturebells 124-08/09, a giant cave spider on this list
-- killed 6 dwarves in 25 days while df-ai logged "a squad goes" 4 times and
-- sent nobody (the target was already held); the soldiers it met fought it
-- with fists and teeth. With no such squad the list is cleared, and df-ai's
-- own threat pass (nearest squad that holds its weapons) takes the creature.
local function holds_weapon(u)
    local ranged, bolts, melee = false, 0, false
    for _, inv in ipairs(u.inventory) do
        local it = inv.item
        if (inv.mode == df.inv_item_role_type.Weapon or inv.mode == df.inv_item_role_type.Strapped)
            and df.item_weaponst:is_instance(it) and it.subtype and not it.subtype.flags.TRAINING then
            if it.subtype.skill_ranged ~= -1 then ranged = true else melee = true end
        elseif inv.mode == df.inv_item_role_type.Worn and df.item_quiverst:is_instance(it) then
            for _, c in ipairs(dfhack.items.getContainedItems(it)) do
                if c:getType() == df.item_type.AMMO then bolts = bolts + c.stack_size end
            end
        end
    end
    return melee or (ranged and bolts > 0)
end
local function squad_ready_count(sq)
    local good, onmap = 0, 0
    for _, pos in ipairs(sq.positions) do
        if pos.occupant ~= -1 then
            local hf = df.historical_figure.find(pos.occupant)
            local u = hf and df.unit.find(hf.unit_id)
            if u and not dfhack.units.isDead(u) and dfhack.units.isActive(u) and not u.flags1.inactive then
                onmap = onmap + 1
                local ok = holds_weapon(u)
                for _, cat in ipairs({'body', 'head', 'pants'}) do
                    for _, spec in ipairs(pos.equipment.uniform[cat]) do
                        if #spec.assigned == 0 then ok = false end
                    end
                end
                if ok then good = good + 1 end
            end
        end
    end
    return good, onmap
end
local function clearing_squad()
    local best, bn = nil, 0
    for _, sqid in ipairs(df.global.plotinfo.main.fortress_entity.squads) do
        local sq = df.squad.find(sqid)
        if sq and sq.assigned_army_controller_id == -1 then
            local n, onmap = squad_ready_count(sq)
            -- at least 3, and half of those on the map (df-ai's squad_kitted)
            if n >= 3 and n * 2 >= onmap and n > bn then best, bn = sq, n end
        end
    end
    return best
end
local function same_ids(o, ids)
    if #o.units ~= #ids then return false end
    local want = {}
    for _, id in ipairs(ids) do want[id] = true end
    for _, id in ipairs(o.units) do if not want[id] then return false end end
    return true
end
local function kill_list(ids)
    local pick = #ids > 0 and clearing_squad() or nil
    for _, sqid in ipairs(df.global.plotinfo.main.fortress_entity.squads) do
        local sq = df.squad.find(sqid)
        if sq and sq.assigned_army_controller_id == -1 then
            local kept = false
            for i = #sq.orders - 1, 0, -1 do
                local o = sq.orders[i]
                if df.squad_order_kill_listst:is_instance(o) and o.title == 'Clear the caverns' then
                    -- leave an unchanged order alone (re-making it daily reset it)
                    if sq == pick and not kept and same_ids(o, ids) then kept = true else sq.orders:erase(i) end
                end
            end
            if sq == pick and not kept then
                local o = df.squad_order_kill_listst:new()
                o.title = 'Clear the caverns'
                for _, id in ipairs(ids) do o.units:insert('#', id) end
                o.year, o.year_tick = df.global.cur_year, df.global.cur_year_tick
                sq.orders:insert('#', o)
            end
        end
    end
    return pick
end
local function first_cavern(s)
    -- run 492: kept once chosen (s.first.key). It was recomputed every pass
    -- from the 'sealed' keys, so re-checking those keys could move it.
    if s.first and s.first.key then return s.first.key end
    local best, bz
    for key, st in pairs(s.done) do
        if st == 'sealed' or type(st) == 'table' then
            local w = {key:match('(%d+),(%d+),(%d+)')}
            local z = tonumber(w[3])
            if z and (not bz or z > bz) then best, bz = key, z end
        end
    end
    return best
end
-- the reopen/clear/mine cycle for the first cavern (state in s.first)
local function first_cavern_step(s, notes, ops)
    local key = first_cavern(s)
    if not key then return end
    local o = ops[key]
    if not o then return end
    local w, t = o.wall, o.target
    local region = region_of(t[1], t[2], t[3])
    if not region then return end
    local f = s.first or {phase = 'sealed'}
    s.first = f
    f.key = f.key or key
    local foes, great, far = cavern_creatures(region)
    local far_note = #far > 0 and (', %d more out of reach (ignored)'):format(#far) or ''
    if great and f.phase ~= 'sealed' then
        dfhack.run_command_silent('dfai-cavern-ore', 'stop')
        kill_list({})
        f.phase, f.quiet = 'sealed', 0
        s.done[key] = nil   -- the main loop walls it up again once nobody is out there
        notes[#notes + 1] = ('a great danger is in the first cavern: mining stopped, the wall goes back up')
        dfhack.gui.showAnnouncement('Something terrible lurks in the caverns. The way down is being walled up again.', COLOR_LIGHTRED, true)
        return
    end
    if f.phase == 'sealed' then
        local ready = armed_armored_squads()
        if great or ready < READY_SQUADS then
            notes[#notes + 1] = ('first cavern stays sealed until %d squads are armed and armored (%d now)%s'):format(READY_SQUADS, ready, great and '; a great danger is out there' or '')
            return
        end
        if shape(w[1], w[2], w[3]) == df.tiletype_shape.WALL then dfhack.constructions.designateRemove(xyz2pos(w[1], w[2], w[3])) end
        f.phase, f.quiet = 'clearing', 0
        notes[#notes + 1] = 'the army is ready: opening the first cavern to clear it out'
        dfhack.gui.showAnnouncement('The squads are going down to clear out the caverns.', COLOR_YELLOW, true)
    elseif f.phase == 'clearing' then
        local pick = kill_list(foes)
        local day = df.global.cur_year * 336 + df.global.cur_year_tick // 1200
        if #foes == 0 and shape(w[1], w[2], w[3]) ~= df.tiletype_shape.WALL then
            -- one count per game day (a `now` on top of the loop counted twice)
            if f.quiet_day ~= day then f.quiet, f.quiet_day = (f.quiet or 0) + 1, day end
        else f.quiet = 0 end
        notes[#notes + 1] = ('clearing the first cavern: %d creatures out there%s%s, %d of %d quiet days'):format(#foes,
            pick and (' (squad ' .. pick.id .. ' after them)') or (#foes > 0 and ' (no squad holds its weapons now, left to df-ai)' or ''), far_note, f.quiet, QUIET_DAYS)
        if f.quiet >= QUIET_DAYS then
            f.phase = 'mining'
            dfhack.run_command_silent('dfai-cavern-ore', 'start')
            dfhack.gui.showAnnouncement('The first cavern is clear: the miners go after its ore.', COLOR_LIGHTGREEN, false)
        end
    elseif f.phase == 'mining' then
        local pick = kill_list(foes)   -- an empty list clears old orders
        notes[#notes + 1] = ('first cavern open and mined%s%s'):format(#foes > 0 and (pick and (' (squad %s after %d creatures)'):format(pick.id, #foes) or (' (%d creatures; no squad holds its weapons now, left to df-ai)'):format(#foes)) or '', far_note)
    end
end

-- Water from the caverns (user: "there will often be water in the caverns").
-- A fort with no water on the surface (dwarves cancel "Fill pond: No water
-- source") asks df-ai for a cavern outpost right away instead of at the end of
-- its plan; a breach into a cavern that has water gets a DOOR instead of the
-- wall (a "water gate"), so dwarves can bucket water for the farm ponds and
-- drink. The door is locked while anything dangerous is out in that cavern.
local function no_water()
    local ok, pri = pcall(reqscript, 'dfai-priorities')
    return ok and pri.no_water()
end
-- visible water out in the cavern near the outpost target (sampled, cheap)
local function cavern_water(t, region)
    for dz = 2, -6, -1 do
        local z = t[3] + dz
        for dx = -40, 40, 2 do
            for dy = -40, 40, 2 do
                local x, y = t[1] + dx, t[2] + dy
                if dfhack.maps.isValidTilePos(x, y, z) then
                    local f = dfhack.maps.getTileFlags(x, y, z)
                    if f and not f.hidden and f.flow_size >= 3 and not f.liquid_type and f.feature_global
                        and region_of(x, y, z) == region then
                        return {x, y, z}
                    end
                end
            end
        end
    end
end
local function dangerous_in(region)
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and dfhack.units.isActive(u) and not dfhack.units.isCitizen(u) and not u.flags1.caged
            and (dfhack.units.isDanger(u) or dfhack.units.isGreatDanger(u)) then
            local f = dfhack.maps.getTileFlags(u.pos)
            if f and f.feature_global and not f.hidden and region_of(u.pos.x, u.pos.y, u.pos.z) == region then return u end
        end
    end
end
-- The wood gate's danger test (run 484): a door does not stop a giant cave
-- spider (BUILDINGDESTROYER, climber), and isDanger() is false for cavern
-- predators, so Faintbridges' unlocked gate let two named giant cave spiders
-- in (181-05: 7 dwarves dead). Danger here = any wild, untamed creature that
-- is not BENIGN (predators, ambushers, crundles...) or any isDanger/great
-- danger, hidden or not, standing in the walk group of the cavern floor.
local function wood_danger(w, region)
    local cg = dfhack.maps.getWalkableGroup(xyz2pos(w.cavern[1], w.cavern[2], w.cavern[3]))
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and dfhack.units.isActive(u) and not dfhack.units.isCitizen(u)
            and not dfhack.units.isTame(u) and not u.flags1.caged then
            local bad = dfhack.units.isDanger(u) or dfhack.units.isGreatDanger(u)
            if not bad and dfhack.units.isWildlife(u) then
                local cr = df.creature_raw.find(u.race)
                local c = cr and cr.caste[u.caste]
                bad = not (c and c.flags.BENIGN)
            end
            if bad then
                local f = dfhack.maps.getTileFlags(u.pos)
                if f and f.feature_global and (region == nil or region_of(u.pos.x, u.pos.y, u.pos.z) == region)
                    and (cg == 0 or dfhack.maps.getWalkableGroup(u.pos) == cg) then return u end
            end
        end
    end
end
-- Run 495: closing the gate sends a dwarf TO the gate tile (take the door
-- out, build the wall), and with the predator standing beside it that dwarf
-- is the bait: 184-05-18 two planters in turn got the door's Destroy
-- building job with a drunian 3 tiles off; the second, Kikrost, was killed
-- and the drunian came into the fort. A creature of the same kind as
-- wood_danger (cavern or not: one that already walked in counts too) within
-- GATE_NEAR tiles and 3 levels of the gate holds every gate job.
local GATE_NEAR = 15
local function danger_near_gate(w)
    local g = w.gate
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and dfhack.units.isActive(u) and not dfhack.units.isCitizen(u)
            and not dfhack.units.isTame(u) and not u.flags1.caged
            and math.abs(u.pos.x - g[1]) <= GATE_NEAR and math.abs(u.pos.y - g[2]) <= GATE_NEAR
            and math.abs(u.pos.z - g[3]) <= 3 then
            local bad = dfhack.units.isDanger(u) or dfhack.units.isGreatDanger(u)
            if not bad and dfhack.units.isWildlife(u) then
                local cr = df.creature_raw.find(u.race)
                local c = cr and cr.caste[u.caste]
                bad = not (c and c.flags.BENIGN)
            end
            if bad then return u, math.max(math.abs(u.pos.x - g[1]), math.abs(u.pos.y - g[2])) end
        end
    end
end
local function door_at(w)
    local bld = dfhack.buildings.findAtTile(xyz2pos(w[1], w[2], w[3]))
    return bld and bld:getType() == df.building_type.Door and bld or nil
end
-- one breach: turn it into / keep it as a water gate; returns a note or nil
local function water_gate(s, key, o, notes)
    local w, t = o.wall, o.target
    local region = region_of(t[1], t[2], t[3])
    if not region then return false end
    local st = s.done[key]
    if st ~= 'watergate' and st ~= 'to_watergate' then
        if not no_water() then return false end
        local tf = dfhack.maps.getTileFlags(t[1], t[2], t[3])
        if not (region.feature_init and region.feature_init.flags.Discovered and tf and not tf.hidden) then return false end
        local wat = cavern_water(t, region)
        if not wat then return false end
        s.done[key] = 'to_watergate'
        s.water = s.water or {}
        s.water[key] = wat
        notes[#notes + 1] = ('water found in the cavern at %d,%d,%d: the breach gets a door instead of a wall'):format(wat[1], wat[2], wat[3])
        dfhack.gui.showAnnouncement('Water in the caverns! The way down gets a door so the dwarves can fetch it.', COLOR_LIGHTCYAN, true)
        st = 'to_watergate'
    end
    if st == 'to_watergate' then
        local sh = shape(w[1], w[2], w[3])
        local bld = dfhack.buildings.findAtTile(xyz2pos(w[1], w[2], w[3]))
        if door_at(w) then
            if door_at(w):getBuildStage() >= door_at(w):getMaxBuildStage() then s.done[key] = 'watergate' end
            notes[#notes + 1] = 'water gate: door going in'
        elseif sh == df.tiletype_shape.WALL then
            dfhack.constructions.designateRemove(xyz2pos(w[1], w[2], w[3]))
            notes[#notes + 1] = 'water gate: taking the seal wall down'
        elseif sh == df.tiletype_shape.FLOOR and not bld then
            pcall(dfhack.run_command_silent, 'quickfort', 'run', 'dfai-gen/seal_door.csv', '-c', ('%d,%d,%d'):format(w[1], w[2], w[3]))
            notes[#notes + 1] = 'water gate: door ordered'
        else
            notes[#notes + 1] = 'water gate: waiting on the breach tile'
        end
        return true
    end
    -- a working water gate: locked while something dangerous is out there
    local d = door_at(w)
    if d then
        local foe = dangerous_in(region)
        if (foe ~= nil) ~= d.door_flags.forbidden then
            d.door_flags.forbidden = foe ~= nil
            if foe then dfhack.gui.showAnnouncement('Danger in the caverns: the water gate is locked.', COLOR_YELLOW, false) end
        end
        notes[#notes + 1] = foe and 'water gate locked: danger in the cavern' or 'water gate open: dwarves fetch water from the cavern'
    else
        s.done[key] = 'to_watergate'   -- the door is gone: put it back
    end
    return true
end

-- Wood from the caverns (owner, ralph Q43: "open the caverns for wood"). A
-- fort whose surface is clear-cut (no grown tree the fort can walk to, no free
-- log in reach) gets a gated way down into a cavern that has grown trees:
-- a stair shaft through solid rock from a fort corridor to one tile beside
-- the cavern floor, then that last tile is dug (the breach) and a door goes
-- in it. The gate is walled up again (door out, constructed wall in) once
-- autochop stops cutting (its target reached) or any predator stands in the cavern (a door
-- does not stop building destroyers such as giant cave spiders), and dug
-- open again only when wood is short with no predator out there. df-ai's own outposts only go to UNDISCOVERED caverns,
-- so a cavern the fort already knows (seen from a well shaft) never got one.
-- Layout (side view):     fort floor . v  (down stair dug beside the floor)
--                                      X  (up/down stairs, solid rock round)
--                         cavern   C D ^  (D = door on the breach, ^ = up stair)
-- s.wood = {phase, region, top, bottom, gate, cavern, trees}
local WOOD_TREES, WOOD_LOGS, WOOD_CLIMB, WOOD_ENOUGH = 20, 10, 12, 60
local WOOD_STATS = {}
-- autochop's own view of the log stock: {max=, min=, designating=, logs=}
-- or nil. The gate closes for wood only once autochop has stopped cutting
-- (its stock at target), never at a lower number of its own: closing at 60
-- logs while autochop cut toward 200 kept ~20 woodcutters and haulers in the
-- cavern, so the wall could never go in (run 485).
local function autochop_view()
    local ok, out = pcall(dfhack.run_command_silent, 'autochop', 'status')
    if not ok or not out or not out:find('autochop is enabled', 1, true) then return nil end
    local mn, mx = out:match('between (%d+) and (%d+)')
    return {min = tonumber(mn), max = tonumber(mx), designating = out:find('currently designating', 1, true) ~= nil,
        logs = tonumber(out:match('accessible logs %(usable stock%): (%d+)'))}
end
local function wood_enough(logs, w)
    -- autochop paused by US (target 0 0, old target in w.ac_saved) always
    -- reads "at target": judge by the saved minimum instead (run 490: a wood
    -- closing held for good on its own pause, 41 logs vs a 160 minimum)
    if w and w.ac_saved then
        local min = tonumber(w.ac_saved[2]) or math.floor((tonumber(w.ac_saved[1]) or 200) * 0.8)
        return logs ~= nil and logs >= min, {logs = logs, max = w.ac_saved[1], paused = true}
    end
    local ac = autochop_view()
    if ac then return not ac.designating, ac end
    return logs ~= nil and logs >= 200, nil
end
-- forbid loose items lying out in the cavern (corpses, gear, logs): with a
-- predator there they are bait - haulers and buriers walked out after the
-- dead and were killed (run 484/485). Ids kept in w.forbade, freed on reopen.
local function forbid_cavern_items(w, region_id)
    w.forbade = w.forbade or {}
    if #w.forbade >= 400 then return 0 end
    local z0, n = w.cavern[3], 0
    for _, it in ipairs(df.global.world.items.other.IN_PLAY) do
        -- never logs: forbidden logs drop out of autochop's count, and it then
        -- designated 87 cavern trees and sent woodcutters out to the spider
        -- (logs ARE forbidden while autochop is paused at target 0: then its
        -- count no longer matters, and run 489 found 11 dwarves hauling cavern
        -- logs home through an open gate that could never close behind them)
        if it.flags.on_ground and not it.flags.forbid and not it.flags.in_job and math.abs(it.pos.z - z0) <= 6
            and (it:getType() ~= df.item_type.WOOD or w.ac_saved) then
            local b = dfhack.maps.getTileBlock(it.pos)
            if b and b.global_feature == region_id then
                local f = dfhack.maps.getTileFlags(it.pos)
                if f and f.feature_global then
                    it.flags.forbid = true
                    w.forbade[#w.forbade + 1] = it.id
                    n = n + 1
                    if #w.forbade >= 400 then break end
                end
            end
        end
    end
    return n
end
-- logs forbidden by the first version of forbid_cavern_items: free them
local function release_logs(w)
    local keep, n = {}, 0
    for _, id in ipairs(w.forbade or {}) do
        local it = df.item.find(id)
        if it and it:getType() == df.item_type.WOOD then
            if it.flags.forbid and not it.flags.construction then it.flags.forbid = false n = n + 1 end
        elseif it then keep[#keep + 1] = id end
    end
    if w.forbade then w.forbade = keep end
    return n
end
-- while a predator holds the gate's cavern: autochop cuts nothing (target
-- 0, the old target kept in w.ac_saved and put back once the gate is walled
-- up or the closing ends) and the cavern's chop marks are taken off, so no
-- woodcutter walks out there. Returns the number of marks removed.
local function pause_autochop(w, region_id)
    if not w.ac_saved then
        local ok, out = pcall(dfhack.run_command_silent, 'autochop', 'status')
        local mn, mx
        if ok and out and out:find('autochop is enabled', 1, true) then mn, mx = out:match('between (%d+) and (%d+)') end
        if mx then
            w.ac_saved = {tonumber(mx), tonumber(mn)}
            pcall(dfhack.run_command_silent, 'autochop', 'target', '0', '0')
        end
    end
    local z0, n = w.cavern[3], 0
    for _, pl in ipairs(df.global.world.plants.all) do
        if pl.tree_info and math.abs(pl.pos.z - z0) <= 6 then
            local b = dfhack.maps.getTileBlock(pl.pos)
            if b and b.global_feature == region_id then
                local f = dfhack.maps.getTileFlags(pl.pos)
                if f and f.feature_global and f.dig ~= df.tile_dig_designation.No then
                    f.dig = df.tile_dig_designation.No
                    n = n + 1
                end
            end
        end
    end
    return n
end
local function resume_autochop(w)
    if w.ac_saved then
        pcall(dfhack.run_command_silent, 'autochop', 'target', tostring(w.ac_saved[1]), tostring(w.ac_saved[2] or math.floor(w.ac_saved[1] * 0.8)))
        w.ac_saved = nil
    end
end
local function free_cavern_items(w)
    local n = 0
    for _, id in ipairs(w.forbade or {}) do
        local it = df.item.find(id)
        if it and it.flags.forbid and not it.flags.construction then it.flags.forbid = false n = n + 1 end
    end
    w.forbade = nil
    return n
end
local function natural_wall(x, y, z)
    local tt = dfhack.maps.getTileType(x, y, z)
    if not tt then return false end
    local a = df.tiletype.attrs[tt]
    if a.shape ~= df.tiletype_shape.WALL then return false end
    if a.material ~= df.tiletype_material.STONE and a.material ~= df.tiletype_material.SOIL
        and a.material ~= df.tiletype_material.MINERAL then return false end
    local f = dfhack.maps.getTileFlags(x, y, z)
    if not f or f.water_table or f.flow_size > 0 then return false end
    return not dfhack.buildings.findAtTile(xyz2pos(x, y, z))
end
local function open_shape(x, y, z)
    local s = shape(x, y, z)
    return s ~= nil and s ~= df.tiletype_shape.WALL
end
-- every tile round (x,y,z) (8 neighbours, same level) is closed rock, except `skip`
local function closed_round(x, y, z, skip)
    for dx = -1, 1 do
        for dy = -1, 1 do
            if not (dx == 0 and dy == 0) and not (skip and x + dx == skip[1] and y + dy == skip[2]) then
                local f = dfhack.maps.getTileFlags(x + dx, y + dy, z)
                if not f or f.flow_size > 0 or f.water_table then return false end
                if open_shape(x + dx, y + dy, z) then return false end
            end
        end
    end
    return true
end
-- no water, magma or aquifer on (x,y,z) or round it: the breach must not let
-- a cavern lake in
local function dry_round(x, y, z)
    for dx = -1, 1 do
        for dy = -1, 1 do
            local f = dfhack.maps.getTileFlags(x + dx, y + dy, z)
            if not f or f.flow_size > 0 or f.water_table then return false end
        end
    end
    return true
end
-- a civzone (any kind) on the tile? findCivzonesAt returns nil when none
local function has_zone(p)
    local z = dfhack.buildings.findCivzonesAt(p)
    return z ~= nil and #z > 0
end
-- a floor of the fort's own corridors next to (x,y,z): fort walk group, no
-- building, zone or stockpile on it (so no room loses a wall)
local function fort_floor_beside(x, y, z, fg)
    for _, d in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
        local p = xyz2pos(x + d[1], y + d[2], z)
        if shape(p.x, p.y, p.z) == df.tiletype_shape.FLOOR and dfhack.maps.getWalkableGroup(p) == fg
            and not dfhack.buildings.findAtTile(p) and not has_zone(p) then
            local f = dfhack.maps.getTileFlags(p)
            if f and f.flow_size == 0 and not f.hidden then return {p.x, p.y, p.z} end
        end
    end
end
-- a straight tunnel of up to WOOD_TUNNEL tiles from (x,y,z) through closed
-- rock (rock on both sides) that ends beside a fort corridor floor
local WOOD_TUNNEL = 10
local function is_fort_floor(p, fg)
    if shape(p.x, p.y, p.z) ~= df.tiletype_shape.FLOOR or dfhack.maps.getWalkableGroup(p) ~= fg then return false end
    if dfhack.buildings.findAtTile(p) or has_zone(p) then return false end
    local f = dfhack.maps.getTileFlags(p)
    return f and f.flow_size == 0 and not f.hidden
end
local function tunnel_to_fort(x, y, z, fg)
    for _, d in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
        local tiles = {}
        for k = 1, WOOD_TUNNEL do
            local tx, ty = x + d[1] * k, y + d[2] * k
            local p = xyz2pos(tx, ty, z)
            if k > 1 and is_fort_floor(p, fg) then return {floor = {tx, ty, z}, tiles = tiles} end
            if not natural_wall(tx, ty, z) then break end
            -- the sides must be rock (a tunnel past a room would open its wall)
            local s1, s2 = xyz2pos(tx + d[2], ty + d[1], z), xyz2pos(tx - d[2], ty - d[1], z)
            if open_shape(s1.x, s1.y, z) or open_shape(s2.x, s2.y, z) then break end
            local f = dfhack.maps.getTileFlags(p)
            if not f or f.water_table or f.flow_size > 0 then break end
            tiles[#tiles + 1] = {tx, ty, z}
        end
    end
end
local function tree_group(p)
    for dx = -1, 1 do
        for dy = -1, 1 do
            local g = dfhack.maps.getWalkableGroup(xyz2pos(p.x + dx, p.y + dy, p.z))
            if g ~= 0 then return g end
        end
    end
    return 0
end
-- grown trees by walk group; reachable = those beside the fort group
local function tree_census(fg)
    local reach, groups, t0 = 0, {}, os.clock()
    for _, p in ipairs(df.global.world.plants.all) do
        if p.tree_info ~= nil then
            local g = tree_group(p.pos)
            if g == fg then reach = reach + 1
            elseif g ~= 0 then
                local f = dfhack.maps.getTileFlags(p.pos)
                if f and f.feature_global then
                    local e = groups[g] or {n = 0, x0 = 9999, y0 = 9999, z0 = 9999, x1 = -1, y1 = -1, z1 = -1}
                    groups[g] = e
                    e.n = e.n + 1
                    e.x0, e.y0, e.z0 = math.min(e.x0, p.pos.x), math.min(e.y0, p.pos.y), math.min(e.z0, p.pos.z)
                    e.x1, e.y1, e.z1 = math.max(e.x1, p.pos.x), math.max(e.y1, p.pos.y), math.max(e.z1, p.pos.z)
                    e.region = e.region or region_of(p.pos.x, p.pos.y, p.pos.z)
                end
            end
        end
        if os.clock() - t0 > 2 then return nil end
    end
    return reach, groups
end
local function no_wood(fg)
    local ok, so = pcall(reqscript, 'dfai-standing-orders')
    local logs = ok and so.logs_free and so.logs_free() or nil
    local reach, groups = tree_census(fg)
    if logs == nil or reach == nil then return false, 'out of time', groups end
    return logs < WOOD_LOGS and reach < 5, ('%d log(s) free in reach, %d grown tree(s) in reach'):format(logs, reach), groups
end
-- the gate site for one cavern tree group: cavern floor C (group g), breach D
-- (rock beside C), shaft B (rock beside D, closed round but for D) climbing
-- through closed rock to a level where B sits beside a fort corridor floor.
-- Shortest climb wins, then nearest the trees' middle. Bounded by a clock.
local function find_wood_gate(g, e, fg)
    WOOD_STATS = {edge = 0, spot = 0, open = 0, notrock = 0, nofort = 0}
    local best, bscore
    local t0 = os.clock()
    local mx, my = (e.x0 + e.x1) // 2, (e.y0 + e.y1) // 2
    local dirs = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
    for z = e.z0 - 1, e.z1 + 1 do
        for x = e.x0 - 12, e.x1 + 12 do
            for y = e.y0 - 12, e.y1 + 12 do
                if os.clock() - t0 > 3 then return best, 'search stopped on its time limit' end
                local cp = xyz2pos(x, y, z)
                if dfhack.maps.isValidTilePos(cp) and shape(x, y, z) == df.tiletype_shape.FLOOR
                    and dfhack.maps.getWalkableGroup(cp) == g then
                    for _, d in ipairs(dirs) do
                        local dx, dy = x + d[1], y + d[2]
                        local bx, by = dx + d[1], dy + d[2]
                        local st = WOOD_STATS
                        if natural_wall(dx, dy, z) then st.edge = st.edge + 1 end
                        if natural_wall(dx, dy, z) and natural_wall(bx, by, z) and closed_round(bx, by, z, {dx, dy})
                            and dry_round(dx, dy, z) and dry_round(dx, dy, z + 1) then
                            st.spot = st.spot + 1
                            -- climb from B
                            local top, why = nil, 'nofort'
                            for zz = z + 1, z + WOOD_CLIMB do
                                if not natural_wall(bx, by, zz) or not closed_round(bx, by, zz) then
                                    -- the level where B meets the fort may have its floor beside it
                                    why = natural_wall(bx, by, zz) and 'open' or 'notrock'
                                    if natural_wall(bx, by, zz) then
                                        local ff = fort_floor_beside(bx, by, zz, fg)
                                        if ff then top = {bx, by, zz, ff, {}} end
                                    end
                                    break
                                end
                                -- or a straight tunnel through closed rock to a fort corridor
                                local tun = tunnel_to_fort(bx, by, zz, fg)
                                if tun then top = {bx, by, zz, tun.floor, tun.tiles} break end
                            end
                            if not top then st[why] = st[why] + 1 end
                            -- the tile above D must be rock too (no open cavern roof over the door)
                            if top and natural_wall(dx, dy, z + 1) then
                                local score = (top[3] - z) * 1000 + #top[5] * 50 + math.abs(x - mx) + math.abs(y - my)
                                if not bscore or score < bscore then
                                    best, bscore = {cavern = {x, y, z}, gate = {dx, dy, z}, bottom = {bx, by, z}, top = {top[1], top[2], top[3]}, floor = top[4], tunnel = top[5]}, score
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end
local function wood_dig(x, y, z, kind)
    local f = dfhack.maps.getTileFlags(x, y, z)
    local b = dfhack.maps.getTileBlock(x, y, z)
    if not f or not b then return false end
    if f.dig == df.tile_dig_designation.No then
        f.dig = kind
        f.hidden = false   -- a hidden tile reached only by a stair never gets a dig job
        local ev
        for _, v in ipairs(b.block_events) do
            if v:getType() == df.block_square_event_type.designation_priority then ev = v break end
        end
        if not ev then
            b.block_events:insert('#', {new = df.block_square_event_designation_priorityst})
            ev = b.block_events[#b.block_events - 1]
        end
        ev.priority[x % 16][y % 16] = 1000   -- dig priority 1: far from the miners
        b.flags.designated = true
    end
    return true
end
-- one pass of the wood gate; `dry` only finds and reports
local function wood_gate(s, notes, dry)
    local fg = fort_group()
    if fg == 0 then return end
    local w = s.wood
    if not w or w.phase == 'find' then
        local short, why, groups = no_wood(fg)
        if not short and not dry then
            if w then s.wood = nil end
            return
        end
        local pick, pn
        for g, e in pairs(groups or {}) do
            if e.n >= WOOD_TREES and e.region and e.region.feature_init and e.region.feature_init.flags.Discovered
                and (not pn or e.n > pn) then pick, pn = g, e.n end
        end
        if not pick then
            notes[#notes + 1] = ('no wood (%s), and no known cavern holds %d+ grown trees'):format(why, WOOD_TREES)
            return
        end
        local e = groups[pick]
        local site, lim = find_wood_gate(pick, e, fg)
        if not site then
            local st = WOOD_STATS or {}
            notes[#notes + 1] = ('no wood (%s); the cavern trees (%d, walk group %d, %d,%d..%d,%d z%d..%d) have no gate site%s (cavern edge tiles %d, breach spots %d; shaft stopped: open space %d, not rock %d, no fort floor within %d levels %d)'):format(
                why, e.n, pick, e.x0, e.y0, e.x1, e.y1, e.z0, e.z1, lim and (' (' .. lim .. ')') or '',
                st.edge or 0, st.spot or 0, st.open or 0, st.notrock or 0, WOOD_CLIMB, st.nofort or 0)
            return
        end
        local d = ('gate site for %d cavern trees: stair %d,%d from level %d down to %d (tunnel %d tile(s) to floor %d,%d,%d), door %d,%d,%d onto cavern floor %d,%d,%d'):format(
            e.n, site.top[1], site.top[2], site.top[3], site.bottom[3], #site.tunnel, site.floor[1], site.floor[2], site.floor[3],
            site.gate[1], site.gate[2], site.gate[3], site.cavern[1], site.cavern[2], site.cavern[3])
        if dry then
            notes[#notes + 1] = (short and 'no wood (' or 'wood is fine (') .. why .. '); ' .. d
            return
        end
        s.wood = {phase = 'dig', top = site.top, bottom = site.bottom, gate = site.gate, cavern = site.cavern, tunnel = site.tunnel,
            group = pick, trees = e.n, since = df.global.cur_year * 336 + df.global.cur_year_tick // 1200}
        notes[#notes + 1] = 'no wood (' .. why .. '): digging a way down to the cavern trees; ' .. d
        dfhack.gui.showAnnouncement('No trees left in reach: the miners dig a gated way down to the cavern forest.', COLOR_YELLOW, true)
        return
    end
    if dry then
        notes[#notes + 1] = ('wood gate: %s, stair %d,%d levels %d..%d, door %d,%d,%d'):format(w.phase, w.top[1], w.top[2], w.top[3], w.bottom[3], w.gate[1], w.gate[2], w.gate[3])
        return
    end
    local region = region_of(w.cavern[1], w.cavern[2], w.cavern[3])
    if w.phase == 'dig' then
        local left = 0
        for _, t in ipairs(w.tunnel or {}) do
            if shape(t[1], t[2], t[3]) == df.tiletype_shape.WALL then
                left = left + 1
                wood_dig(t[1], t[2], t[3], df.tile_dig_designation.Default)
            end
        end
        for z = w.top[3], w.bottom[3], -1 do
            local kind = z == w.top[3] and df.tile_dig_designation.DownStair
                or (z == w.bottom[3] and df.tile_dig_designation.UpStair or df.tile_dig_designation.UpDownStair)
            if shape(w.top[1], w.top[2], z) == df.tiletype_shape.WALL then
                left = left + 1
                wood_dig(w.top[1], w.top[2], z, kind)
            end
        end
        if left > 0 then
            notes[#notes + 1] = ('wood gate: digging the way down, %d of %d tiles left'):format(left, w.top[3] - w.bottom[3] + 1 + #(w.tunnel or {}))
            return
        end
        w.phase = 'breach'
    end
    if w.phase == 'breach' then
        local g = w.gate
        if shape(g[1], g[2], g[3]) == df.tiletype_shape.WALL then
            local foe = wood_danger(w, region) or danger_near_gate(w)
            if foe then
                notes[#notes + 1] = 'wood gate: stair dug; the breach waits while a predator is out in that cavern (' .. dfhack.df2utf(dfhack.units.getReadableName(foe)) .. ')'
                return
            end
            wood_dig(g[1], g[2], g[3], df.tile_dig_designation.Default)
            notes[#notes + 1] = 'wood gate: stair dug, breaching into the cavern'
            return
        end
        w.phase = 'door'
        dfhack.gui.showAnnouncement('The way to the cavern forest is open: a door goes in.', COLOR_LIGHTGREEN, false)
    end
    local d = door_at(w.gate)
    local g = w.gate
    local gpos = xyz2pos(g[1], g[2], g[3])
    local okso, so = pcall(reqscript, 'dfai-standing-orders')
    local logs = okso and so.logs_free and so.logs_free() or nil
    local foe = wood_danger(w, region) or danger_near_gate(w)
    local took_down = false   -- our own take-down finished this pass
    if w.phase == 'sealed' then
        -- the wall must still stand: run 486 found the phase 'sealed' (status
        -- "walled up") over a bare floor, the cavern in the fort's walk group,
        -- 10 haulers out fetching items and 2 more dwarves killed by a giant
        -- cave spider. Something else took the wall down; we never looked
        -- again. Guard: a removal job on the gate while a predator is about is
        -- cancelled (and counted), and a missing wall sends the gate back to
        -- 'closing', which keeps the way open for dwarves still out there,
        -- forbids the bait, and orders the wall again once they are home.
        if shape(g[1], g[2], g[3]) == df.tiletype_shape.WALL then
            -- run 487: OUR OWN take-down was the remover. designateRemove sets
            -- the tile's dig designation (DF re-posts the job from it), and a
            -- later pass that found wood no longer short, or a predator about,
            -- said "walled up" and left the designation standing, so the wall
            -- came down anyway (twice: 181-403134, 182-90839; 3 dwarves killed
            -- through the gap). Now any removal not wanted THIS pass is undone:
            -- the designation cleared and the job cancelled.
            local want = not foe and w.removing ~= nil and (no_wood(fg) or shut_out(w) > 0)
            if not want then
                local undone = false
                local b = dfhack.maps.getTileBlock(g[1], g[2], g[3])
                local dsg = b and b.designation[g[1] % 16][g[2] % 16]
                if dsg and dsg.dig ~= df.tile_dig_designation.No then
                    dsg.dig = df.tile_dig_designation.No
                    undone = true
                end
                local link = df.global.world.jobs.list.next
                while link do
                    local j = link.item
                    link = link.next
                    if j and j.job_type == df.job_type.RemoveConstruction and j.pos.x == g[1] and j.pos.y == g[2] and j.pos.z == g[3] then
                        local wk = dfhack.job.getWorker(j)
                        w.blocked_last = ('%d-%d by %s'):format(df.global.cur_year, df.global.cur_year_tick,
                            wk and dfhack.df2utf(dfhack.units.getReadableName(wk)) or 'nobody yet')
                        dfhack.job.removeJob(j)
                        undone = true
                        break
                    end
                end
                if undone then
                    w.blocked = (w.blocked or 0) + 1
                    notes[#notes + 1] = ('wood gate: a take-down of the wall was undone (%s)'):format(foe and 'predator in the cavern' or 'wood not short')
                end
                w.removing = nil
            end
        elseif w.removing then
            -- our own take-down finished (not a loss, even if a predator
            -- turned up meanwhile: run 488 counted those as "lost")
            w.removing = nil
            took_down = true
        else
            w.lost = (w.lost or 0) + 1
            w.lost_last = ('%d-%d'):format(df.global.cur_year, df.global.cur_year_tick)
            w.removing = nil
            w.phase = 'closing'
            w.why = foe and 'predator' or (w.why or 'wood')
            notes[#notes + 1] = ('wood gate: the wall is gone (%d time(s), last %s); closing again'):format(w.lost, w.lost_last)
            dfhack.gui.showAnnouncement('The wall on the cavern forest gate is gone: it is being closed again.', COLOR_YELLOW, true)
        end
    end
    if w.phase == 'sealed' then
        -- reopen only when wood is short again (trees counted with the gate shut),
        -- or to let home a dwarf the wall shut out (run 488: a farmer stood
        -- at the wall's cavern side, cut off, with the gate 'walled up')
        local wood_short = no_wood(fg)
        local nout, who = shut_out(w)
        local short = wood_short or (nout > 0 and not foe)
        local walled = shape(g[1], g[2], g[3]) == df.tiletype_shape.WALL
        if not walled and took_down and not foe and not w.rescue then
            -- our WOOD opening just finished: the gap itself made the cavern
            -- logs reachable, so wood reads "not short" now. Run 490: that
            -- sent the fresh opening straight to a 'rescue' closing, which
            -- forbade the logs and paused autochop, so wood was short again
            -- and the wall came down again (a loop). It becomes the door.
            short = true
        end
        if not walled and (not short or foe) then
            -- our own take-down just finished but the reopen is no longer
            -- wanted (a predator turned up, or the shut-out dwarves walked
            -- home): close again at once. Run 488's version said "walled up"
            -- over the open gap.
            w.phase = 'closing'
            w.why = foe and 'predator' or 'rescue'
            w.rescue = nil
        elseif not short or foe then
            notes[#notes + 1] = ('wood gate walled up (%s)%s'):format(foe and ('predator in the cavern: ' .. dfhack.df2utf(dfhack.units.getReadableName(foe)))
                or ('%s log(s) free'):format(tostring(logs)),
                nout > 0 and (', %d dwarf(s) shut out in the cavern (%s); the wall stays while the predator is about'):format(nout,
                    dfhack.df2utf(dfhack.units.getReadableName(who))) or '')
            return
        else
            if nout > 0 then notes[#notes + 1] = ('wood gate: %d dwarf(s) shut out in the cavern, taking the wall down to let them home'):format(nout) end
            if walled then
                dfhack.constructions.designateRemove(gpos)
                w.removing = w.removing or ('%d-%d'):format(df.global.cur_year, df.global.cur_year_tick)
                -- only letting dwarves home: the gap closes again behind them
                w.rescue = (not wood_short) or nil
                notes[#notes + 1] = wood_short and 'wood gate: wood short and no predator in the cavern, taking the wall down'
                    or 'wood gate: taking the wall down so the shut-out dwarves can come home'
                return
            end
            if w.rescue then
                -- a rescue opening never becomes a door: run 489 found the
                -- gate open with no door, every cavern item unforbidden and
                -- 11 haulers out after one farmer was let home
                w.phase = 'closing'
                w.why = 'rescue'
                w.rescue = nil
            else
                w.phase = 'door'
                w.why = nil
                local freed = free_cavern_items(w)
                if freed > 0 then notes[#notes + 1] = ('wood gate: %d cavern item(s) unforbidden again'):format(freed) end
            end
        end
    end
    local enough, ac = wood_enough(logs, w)
    -- a wood closing (no predator) goes back to open when autochop starts
    -- cutting again before everyone is home; predator and rescue closings stick
    local hold = w.why == 'predator' or w.why == 'rescue'
    if w.phase == 'closing' and not hold and not foe and not enough then
        w.phase = 'open'
        w.why = nil
        resume_autochop(w)
    end
    if (w.phase == 'door' or w.phase == 'open' or w.phase == 'closing')
        and (foe or w.phase == 'closing' or enough) then
        if foe then w.why = 'predator' elseif w.phase ~= 'closing' then w.why = 'wood' end
        if w.phase ~= 'closing' and foe then
            dfhack.gui.showAnnouncement('A predator in the caverns: the forest gate is walled up.', COLOR_YELLOW, true)
        end
        w.phase = 'closing'
        local bld = dfhack.buildings.findAtTile(gpos)
        local near, nd = danger_near_gate(w)
        local near_name = near and dfhack.df2utf(dfhack.units.getReadableName(near)) or nil
        if shape(g[1], g[2], g[3]) == df.tiletype_shape.WALL then
            w.phase = 'sealed'
            w.held_build = nil
            resume_autochop(w)
            notes[#notes + 1] = 'wood gate walled up'
        elseif bld and bld:getType() == df.building_type.Construction then
            -- the builder stands on the gate: hold the job while the
            -- predator is by it, let it go again (only ours) once it left
            for _, j in ipairs(bld.jobs) do
                if near and not j.flags.suspend then
                    j.flags.suspend = true
                    w.held_build = true
                elseif not near and w.held_build and j.flags.suspend then
                    j.flags.suspend = false
                end
            end
            if not near then w.held_build = nil end
            notes[#notes + 1] = near and ('wood gate: the wall waits, predator %s %d tile(s) from the gate (builder held)'):format(near_name, nd)
                or 'wood gate: wall being built'
        elseif citizens_out_in(region) then
            -- never lock the door on dwarves who are outside: run 484 locked it
            -- while a giant cave spider was about and 5 of the 21 dwarves left
            -- out there were killed with no way home (and a spider breaks
            -- doors anyway). Instead the loose items out there are forbidden,
            -- so no new hauling or burial trip starts while the predator lives.
            if d then d.door_flags.forbidden = false end
            local rid = (dfhack.maps.getTileBlock(w.cavern[1], w.cavern[2], w.cavern[3]) or {global_feature = -2}).global_feature
            local hold = w.why == 'predator' or w.why == 'rescue'
            local nt = hold and pause_autochop(w, rid) or 0
            local nl = w.ac_saved and 0 or release_logs(w)
            local nf = (foe or hold) and forbid_cavern_items(w, rid) or 0
            if nl > 0 or nt > 0 then
                notes[#notes + 1] = ('wood gate: %d log(s) unforbidden, %d cavern chop mark(s) removed, autochop paused while the predator is out there'):format(nl, nt)
            end
            notes[#notes + 1] = (foe and ('wood gate: closing (predator %s); door open so the dwarves out in the cavern can come home%s')
                :format(dfhack.df2utf(dfhack.units.getReadableName(foe)), nf > 0 and ('; forbade %d item(s) out there'):format(nf) or '')
                or ('wood gate: closing (%s); door open for the dwarves still out in the cavern to come home'):format(
                    ac and ('autochop at target, %s logs'):format(tostring(ac.logs)) or 'enough wood'))
        elseif near then
            -- nobody is sent to the gate with a predator beside it: the door
            -- stays shut and locked, any queued take-down is cancelled
            local nj = 0
            if d then
                d.door_flags.forbidden = true
                local js = {}
                for _, j in ipairs(d.jobs) do if j.job_type == df.job_type.DestroyBuilding then js[#js + 1] = j end end
                for _, j in ipairs(js) do dfhack.job.removeJob(j); nj = nj + 1 end
            end
            w.near_holds = (w.near_holds or 0) + nj
            notes[#notes + 1] = ('wood gate: closing waits, predator %s %d tile(s) from the gate; %s and nobody is sent to it%s'):format(
                near_name, nd, d and 'the door stays locked' or 'the gate stays as it is', nj > 0 and (' (%d take-down job(s) cancelled)'):format(nj) or '')
        elseif d then
            d.door_flags.forbidden = true
            local queued = false
            for _, j in ipairs(d.jobs) do if j.job_type == df.job_type.DestroyBuilding then queued = true end end
            if not queued then dfhack.buildings.deconstruct(d) end
            notes[#notes + 1] = 'wood gate: closing; the door comes out for a wall'
        elseif not bld and shape(g[1], g[2], g[3]) == df.tiletype_shape.FLOOR then
            local ok = pcall(dfhack.run_command_silent, 'quickfort', 'run', 'dfai-gen/seal.csv', '-c', ('%d,%d,%d'):format(g[1], g[2], g[3]))
            notes[#notes + 1] = 'wood gate: closing; wall ordered' .. (ok and '' or ' (failed)')
        else
            notes[#notes + 1] = 'wood gate: closing; waiting on the gate tile'
        end
        return
    end
    if w.phase == 'door' then
        if d and d:getBuildStage() >= d:getMaxBuildStage() then
            w.phase = 'open'
        else
            if not d and shape(w.gate[1], w.gate[2], w.gate[3]) == df.tiletype_shape.FLOOR
                and not dfhack.buildings.findAtTile(xyz2pos(w.gate[1], w.gate[2], w.gate[3])) then
                pcall(dfhack.run_command_silent, 'quickfort', 'run', 'dfai-gen/seal_door.csv', '-c', ('%d,%d,%d'):format(w.gate[1], w.gate[2], w.gate[3]))
            end
            notes[#notes + 1] = 'wood gate: door going in'
            return
        end
    end
    if w.phase == 'open' then
        if not d then
            w.phase = 'door'   -- the door is gone: put it back
            notes[#notes + 1] = 'wood gate: the door is gone, ordering a new one'
            return
        end
        if d.door_flags.forbidden then d.door_flags.forbidden = false end
        notes[#notes + 1] = ('wood gate open: woodcutters go down to the cavern trees (%s log(s) free; walled up again once autochop reaches its target%s)'):format(
            tostring(logs), ac and (' of ' .. tostring(ac.max)) or ' (200 without autochop)')
    end
end

C = rawget(_G, 'dfai_cavern_seal') or {last = 'idle'}
rawset(_G, 'dfai_cavern_seal', C)

local function step()
    if not dfhack.isMapLoaded() then return end
    local s = load()
    local notes = {}
    local ops = outposts(s)
    -- the first cavern (opened on purpose, cleared and mined) and every other
    -- breach into the same cavern: while it is open, walls or water doors on
    -- its other corridors would only cut the miners' ways (Faintbridges: all
    -- 30 of df-ai's outposts go into that one cavern)
    local fkey = first_cavern(s)
    if fkey and s.first and not s.first.key then s.first.key = fkey end
    local fo = fkey and ops[fkey]
    local fb = fo and dfhack.maps.getTileBlock(fo.target[1], fo.target[2], fo.target[3])
    local first_feature = fb and fb.global_feature ~= -1 and fb.global_feature or nil
    local first_open = first_feature ~= nil and s.first ~= nil and s.first.phase ~= 'sealed'
    local function in_first(o)
        if not first_open then return false end
        local b = dfhack.maps.getTileBlock(o.target[1], o.target[2], o.target[3])
        return b ~= nil and b.global_feature == first_feature
    end
    -- run 492: a breach was marked 'sealed' when its wall tile read WALL,
    -- which a NATURAL rock wall passes (df-ai logs the outpost before digging
    -- it), and never looked at again: 25 of Faintbridges' 27 'sealed' breaches
    -- were open corridors. Each pass re-checks them; an open one goes back to
    -- the loop below, which walls it unless its cavern is the open first one.
    local reopened = 0
    for key, st in pairs(s.done) do
        local o = ops[key]
        if st == 'sealed' and o and key ~= fkey and shape(o.wall[1], o.wall[2], o.wall[3]) ~= df.tiletype_shape.WALL then
            s.done[key] = nil
            reopened = reopened + 1
        end
    end
    if reopened > 0 then notes[#notes + 1] = ('%d breach(es) marked sealed were open again'):format(reopened) end
    local gates, newgates = 0, 0
    for key, o in pairs(ops) do
        if not in_first(o) then
            local before = s.done[key]
            local fresh = before ~= 'watergate' and before ~= 'to_watergate'
            -- at most one NEW water gate a pass (no_water() can be true for
            -- every breach at once)
            if not (fresh and newgates > 0) then
                local okw, isgate = pcall(water_gate, s, key, o, notes)
                if not okw then notes[#notes + 1] = 'water gate: ' .. tostring(isgate) elseif isgate then gates = gates + 1 end
                if fresh and s.done[key] == 'to_watergate' then newgates = newgates + 1 end
            end
        end
    end
    -- no water anywhere: ask df-ai for the next cavern now (every few days)
    if gates == 0 and no_water() then
        local day = df.global.cur_year * 336 + df.global.cur_year_tick // 1200
        if not s.asked or day - s.asked >= 5 then
            s.asked = day
            local out = dfhack.run_command_silent('ai', 'cavern')
            local last = ''
            for l in (out or ''):gmatch('[^%c]+') do last = l end
            s.ask_result = last
        end
        notes[#notes + 1] = 'no water on the map: asked df-ai for the next cavern (' .. tostring(s.ask_result) .. ')'
    end
    for key, o in pairs(ops) do
        -- the first cavern, once reopened, isn't walled up again by this loop
        if not s.done[key] and not in_first(o) and not (s.first and s.first.phase ~= 'sealed' and fkey == key) then
            local w, t = o.wall, o.target
            local region = region_of(t[1], t[2], t[3])
            local tf = dfhack.maps.getTileFlags(t[1], t[2], t[3])
            local wf = dfhack.maps.getTileFlags(w[1], w[2], w[3])
            if region and region.feature_init and region.feature_init.flags.Discovered and tf and not tf.hidden then
                local bld = dfhack.buildings.findAtTile(xyz2pos(w[1], w[2], w[3]))
                if shape(w[1], w[2], w[3]) == df.tiletype_shape.WALL then
                    s.done[key] = 'sealed'
                    notes[#notes + 1] = ('cavern at level %d sealed'):format(t[3])
                elseif bld and bld:getType() == df.building_type.Construction then
                    notes[#notes + 1] = ('sealing the cavern at level %d (wall being built at %d,%d)'):format(t[3], w[1], w[2])
                elseif citizens_out_in(region) then
                    notes[#notes + 1] = ('cavern at level %d is open; waiting for dwarves to come back in before sealing'):format(t[3])
                elseif wf and not wf.hidden and shape(w[1], w[2], w[3]) == df.tiletype_shape.FLOOR and not bld then
                    local ok = pcall(dfhack.run_command_silent, 'quickfort', 'run', 'dfai-gen/seal.csv', '-c', ('%d,%d,%d'):format(w[1], w[2], w[3]))
                    notes[#notes + 1] = ('cavern at level %d is open: walling the outpost corridor at %d,%d%s'):format(t[3], w[1], w[2], ok and '' or ' (failed)')
                    if not s.announced or not s.announced[key] then
                        s.announced = s.announced or {}
                        s.announced[key] = true
                        dfhack.gui.showAnnouncement('The caverns are open: the outpost corridor is being walled up.', COLOR_YELLOW, false)
                    end
                end
            end
        end
    end
    local ok, e = pcall(first_cavern_step, s, notes, ops)
    if not ok then notes[#notes + 1] = 'first cavern: ' .. tostring(e) end
    ok, e = pcall(wood_gate, s, notes, false)
    if not ok then notes[#notes + 1] = 'wood gate: ' .. tostring(e) end
    C.last = #notes > 0 and table.concat(notes, '; ') or 'no open cavern breach'
    save(s)
end

-- Run 497: the full pass runs once a game day, so with the wood gate open a
-- crundle pack had up to a day to walk in among the woodcutters and haulers
-- before anything closed it (184-09-08: the doctor Sazir killed out in the
-- cavern; the gate's "predator" closing came only after she was found). This
-- light watch runs every 100 ticks while the gate stands open (door or
-- open phase) and, the moment a cavern predator or a danger near the gate
-- shows up, runs the full pass at once, which starts the closing.
local function gate_watch()
    local s = dfhack.persistent.getSiteData(KEY, nil)
    local w = s and s.wood
    if not w or (w.phase ~= 'door' and w.phase ~= 'open') or not w.cavern or not w.gate then return end
    local region = region_of(w.cavern[1], w.cavern[2], w.cavern[3])
    local foe = wood_danger(w, region) or danger_near_gate(w)
    if foe then
        C.watch_hits = (C.watch_hits or 0) + 1
        C.watch_last = ('%d-%d %s'):format(df.global.cur_year, df.global.cur_year_tick, dfhack.df2utf(dfhack.units.getReadableName(foe)))
        step()
    end
end

function status()
    local s = load()
    local n = 0
    for _, st in pairs(s.done) do if st == 'sealed' then n = n + 1 end end
    return ('cavern seal: %s; %d breaches sealed%s'):format(C.last, n,
        C.watch_hits and ('; gate watch closed early %d time(s), last %s'):format(C.watch_hits, C.watch_last) or '')
end

-- dry run (run 492): what the loop thinks of every outpost; writes nothing
function audit()
    local s = load()
    local ops = outposts(s)   -- s is a copy here and is not saved
    local fkey = first_cavern(s)
    local fo = fkey and ops[fkey]
    local fb = fo and dfhack.maps.getTileBlock(fo.target[1], fo.target[2], fo.target[3])
    local ff = fb and fb.global_feature ~= -1 and fb.global_feature or nil
    local fopen = ff ~= nil and s.first ~= nil and s.first.phase ~= 'sealed'
    local lines, n = {}, 0
    for key, o in pairs(ops) do
        n = n + 1
        local w = o.wall
        local tt = dfhack.maps.getTileType(w[1], w[2], w[3])
        local a = tt and df.tiletype.attrs[tt]
        local b = dfhack.maps.getTileBlock(o.target[1], o.target[2], o.target[3])
        local inf = fopen and b ~= nil and b.global_feature == ff
        local st = s.done[key]
        local verdict
        if key == fkey then verdict = 'first cavern (' .. tostring(s.first and s.first.phase) .. ')'
        elseif inf then verdict = 'left open: same cavern as the open first one'
        elseif st == 'sealed' and a and a.shape == df.tiletype_shape.WALL then verdict = 'sealed'
        elseif st == 'sealed' then verdict = 'marked sealed but OPEN: would be walled'
        elseif st then verdict = tostring(st)
        else verdict = 'not done: walled once the cavern is discovered and nobody is out there' end
        lines[#lines + 1] = ('%s -> %d,%d,%d: %s %s; %s'):format(key, o.target[1], o.target[2], o.target[3],
            a and df.tiletype_shape[a.shape] or '?', a and df.tiletype_material[a.material] or '?', verdict)
    end
    table.sort(lines)
    print(('%d outposts known (seeded %s), first cavern %s'):format(n, tostring(s.ops_seeded), tostring(fkey)))
    for _, l in ipairs(lines) do print('  ' .. l) end
end

if dfhack_flags.module then return end
local dir = dfhack.getDFPath() .. '/dfhack-config/blueprints/dfai-gen'
dfhack.filesystem.mkdir_recursive(dir)
local f = io.open(dir .. '/seal.csv', 'w') f:write('#build label(seal) start(1;1)\nCw\n') f:close()
f = io.open(dir .. '/seal_door.csv', 'w') f:write('#build label(door) start(1;1)\nd\n') f:close()
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', function() local ok, e = pcall(step) if not ok then C.last = 'error: ' .. tostring(e) end end)
    repeatUtil.scheduleEvery(KEY .. '-watch', 100, 'ticks', function() local ok, e = pcall(gate_watch) if not ok then C.last = 'gate watch error: ' .. tostring(e) end end)
    print('cavern seal: watching')
elseif cmd == 'now' then
    dfhack.timeout(1, 'ticks', function() local ok, e = pcall(step) if not ok then C.last = 'error: ' .. tostring(e) end end)
    print('cavern seal: checking on the next tick')
elseif cmd == 'audit' then
    audit()
elseif cmd == 'wood' then
    -- dry run of the wood gate: no wood? which cavern trees, which gate site
    local notes = {}
    local ok, e = pcall(wood_gate, load(), notes, true)
    print(ok and (#notes > 0 and table.concat(notes, '; ') or 'wood gate: nothing to report') or ('wood gate error: ' .. tostring(e)))
else
    print(status())
end
