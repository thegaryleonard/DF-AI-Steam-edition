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

-- every outpost df-ai planned: its wall (corridor turn) and target (cavern floor)
local function outposts()
    local f = io.open(dfhack.getDFPath() .. '/df-ai.log', 'rb')
    if not f then return {} end
    local size = f:seek('end')
    f:seek('set', math.max(0, size - 8 * 1024 * 1024))
    local text = f:read('a')
    f:close()
    local out, wall = {}, nil
    for line in text:gmatch('[^\n]+') do
        local x, y, z = line:match('outpost: wall %((%d+), (%d+), (%d+)%)')
        if x then wall = {tonumber(x), tonumber(y), tonumber(z)} end
        local tx, ty, tz = line:match('outpost: target %((%d+), (%d+), (%d+)%)')
        if tx and wall then
            out[('%d,%d,%d'):format(wall[1], wall[2], wall[3])] = {wall = wall, target = {tonumber(tx), tonumber(ty), tonumber(tz)}}
            wall = nil
        end
    end
    return out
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
-- the walk group most citizens stand in (the fort's)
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

C = rawget(_G, 'dfai_cavern_seal') or {last = 'idle'}
rawset(_G, 'dfai_cavern_seal', C)

local function step()
    if not dfhack.isMapLoaded() then return end
    local s = load()
    local notes = {}
    local ops = outposts()
    local gates = 0
    for key, o in pairs(ops) do
        local okw, isgate = pcall(water_gate, s, key, o, notes)
        if not okw then notes[#notes + 1] = 'water gate: ' .. tostring(isgate) elseif isgate then gates = gates + 1 end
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
        if not s.done[key] and not (s.first and s.first.phase ~= 'sealed' and first_cavern(s) == key) then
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
    C.last = #notes > 0 and table.concat(notes, '; ') or 'no open cavern breach'
    save(s)
end

function status()
    local s = load()
    local n = 0
    for _ in pairs(s.done) do n = n + 1 end
    return ('cavern seal: %s; %d breaches sealed'):format(C.last, n)
end

if dfhack_flags.module then return end
local dir = dfhack.getDFPath() .. '/dfhack-config/blueprints/dfai-gen'
dfhack.filesystem.mkdir_recursive(dir)
local f = io.open(dir .. '/seal.csv', 'w') f:write('#build label(seal) start(1;1)\nCw\n') f:close()
f = io.open(dir .. '/seal_door.csv', 'w') f:write('#build label(door) start(1;1)\nd\n') f:close()
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', function() local ok, e = pcall(step) if not ok then C.last = 'error: ' .. tostring(e) end end)
    print('cavern seal: watching')
elseif cmd == 'now' then
    dfhack.timeout(1, 'ticks', function() local ok, e = pcall(step) if not ok then C.last = 'error: ' .. tostring(e) end end)
    print('cavern seal: checking on the next tick')
else
    print(status())
end
