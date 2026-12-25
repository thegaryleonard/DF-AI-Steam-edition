-- dfai-floodguard: never let the cistern's inlet and outlet stand open together
-- while there is water behind the inlet (that floods the levels above the
-- cistern through the wells). Checks every 50 ticks.
--   dfai-floodguard start | stop | status | shafts
-- Also: squads carry any drink, not water, while drink is in stock (flask guard),
-- and loose items lying in deep water are forbidden (wet-item guard).
local GLOBAL_KEY = 'dfai-floodguard'
local args = {...}
state = state or {on = false, closed = 0, cancelled = 0}

local function gates()
    -- the reserve inlet: the floodgate with water on its outer side; outlet: the other
    local fg = df.global.world.buildings.other.FLOODGATE
    if #fg < 2 then return end
    return fg
end

local function lever_for(gate_id)
    for _, l in ipairs(df.global.world.buildings.other.TRAP) do
        if l.trap_type == df.trap_type.Lever then
            for _, m in ipairs(l.linked_mechanisms) do
                for _, r in ipairs(m.general_refs) do
                    -- a lever's linked mechanisms sit IN the target, so their
                    -- ref is BUILDING_HOLDER (TRIGGERTARGET alone never matched:
                    -- this guard could not find a lever until 190)
                    local t = r:getType()
                    if (t == df.general_ref_type.BUILDING_HOLDER or t == df.general_ref_type.BUILDING_TRIGGERTARGET) and r.building_id == gate_id then return l end
                end
            end
        end
    end
end

-- a gate told to close with something on its tile (a drowned dwarf's bones,
-- clothes) stays at "closing" for ever and lets the water through: that is
-- open, not shut (Chantedink 190: the jammed inlet read as shut and the
-- tavern, infirmary and pump room above the cistern filled to 7/7)
local function jammed(g)
    local f = g.gate_flags
    if not f.closing or f.closed or f.opening then return false end
    local b = dfhack.maps.getTileBlock(g.x1, g.y1, g.z)
    if not b then return false end
    local o = b.occupancy[g.x1 % 16][g.y1 % 16]
    return o.item or o.unit or o.unit_grounded
end

local function is_open(g)
    local f = g.gate_flags
    return f.opening or not (f.closed or (f.closing and not jammed(g)))
end

local function check()
    local fg = gates()
    if not fg then return end
    local open = {}
    for _, g in ipairs(fg) do if is_open(g) then open[#open + 1] = g end end
    if #open < #fg then return end
    -- a jammed gate can't shut: shut one that can (the outlet), so the
    -- river's pressure stays off the cistern and its wells
    local best, bw
    local jam
    for _, g in ipairs(fg) do if jammed(g) then jam = g end end
    if jam then
        for _, g in ipairs(fg) do if not jammed(g) then best, bw = g, -1 break end end
        if not best then return end
    end
    for _, g in ipairs(fg) do
        if jam then break end
        local w = 0
        for dx = -1, 1 do for dy = -1, 1 do
            local f = dfhack.maps.getTileFlags(g.x1 + dx, g.y1 + dy, g.z)
            if f then w = w + f.flow_size end
        end end
        if not bw or w > bw then best, bw = g, w end
    end
    local l = best and lever_for(best.id)
    if l then
        -- drop queued pulls on that lever, then pull it ourselves
        for i = #l.jobs - 1, 0, -1 do dfhack.job.removeJob(l.jobs[i]) state.cancelled = state.cancelled + 1 end
        dfhack.run_command_silent('lever', 'pull', '--id', tostring(l.id), '--instant')
        state.closed = state.closed + 1
        print(('floodguard: both cistern gates were open%s; closed floodgate %d'):format(jam and (' (floodgate %d jammed open by something on its tile)'):format(jam.id) or '', best.id))
        state.last = ('closed floodgate %d%s'):format(best.id, jam and (', floodgate %d jammed'):format(jam.id) or '')
    end
end

-- Flooded rooms: a door with deep water (4+) on one side and dry floor on
-- the other gets locked (forbidden) while nobody is in the water near it,
-- and unlocked once the water is down. Only doors this script locked are
-- ever unlocked (ids kept in site data, so a reload keeps them).
-- Chantedink 190: the tavern, infirmary and pump room stood 7/7 deep after
-- the cistern flood, the doors into them stayed open to traffic, and one
-- more dwarf drowned under the infirmary well a game month later.
local DEEP = 4
local function walkable(x, y, z)
    local tt = dfhack.maps.getTileType(x, y, z)
    if not tt then return false end
    local sh = df.tiletype.attrs[tt].shape
    return df.tiletype_shape.attrs[sh].walkable
end
local function depth(x, y, z)
    local f = dfhack.maps.getTileFlags(x, y, z)
    if not f or f.liquid_type then return 0 end -- magma: not ours to judge
    return f.flow_size
end
local function door_sides(d)
    local deep, dry
    for _, o in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
        local x, y = d.x1 + o[1], d.y1 + o[2]
        if walkable(x, y, d.z) then
            local w = depth(x, y, d.z)
            if w >= DEEP then deep = true else dry = true end
        end
    end
    return deep, dry
end
local function someone_in_water(d)
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isAlive(u) and math.abs(u.pos.z - d.z) <= 1
            and math.abs(u.pos.x - d.x1) <= 20 and math.abs(u.pos.y - d.y1) <= 20
            and depth(u.pos.x, u.pos.y, u.pos.z) >= DEEP then
            return true
        end
    end
    return false
end
local function seal_flooded_rooms()
    local sd = dfhack.persistent.getSiteData(GLOBAL_KEY, {locked = {}})
    sd.locked = sd.locked or {}
    local changed = false
    for i = #sd.locked, 1, -1 do
        local d = df.building.find(sd.locked[i])
        local deep = d and door_sides(d)
        if not d or not deep then
            if d and d.door_flags.forbidden then
                d.door_flags.forbidden = false
                print(('floodguard: the water is down, unlocked door %d at %d,%d,%d'):format(d.id, d.x1, d.y1, d.z))
                state.last = ('unlocked door %d (water down)'):format(d.id)
            end
            table.remove(sd.locked, i) changed = true
        end
    end
    local mine = {}
    for _, id in ipairs(sd.locked) do mine[id] = true end
    for _, d in ipairs(df.global.world.buildings.other.DOOR) do
        if d:getBuildStage() == d:getMaxBuildStage() and not d.door_flags.forbidden and not mine[d.id] then
            local deep, dry = door_sides(d)
            if deep and dry then
                local occ = dfhack.maps.getTileBlock(d.x1, d.y1, d.z).occupancy[d.x1 % 16][d.y1 % 16]
                if not (occ.unit or occ.unit_grounded) and not someone_in_water(d) then
                    d.door_flags.forbidden = true
                    sd.locked[#sd.locked + 1] = d.id changed = true
                    state.sealed = (state.sealed or 0) + 1
                    print(('floodguard: locked door %d at %d,%d,%d: deep water on the other side'):format(d.id, d.x1, d.y1, d.z))
                    state.last = ('locked door %d (flooded room)'):format(d.id)
                end
            end
        end
    end
    if changed then dfhack.persistent.saveSiteData(GLOBAL_KEY, sd) end
    return #sd.locked
end

-- Shaft guard (Chantedink 201: three farmers drowned in a game month and a
-- half; their bodies were swept down the aqueduct). df-ai's cistern tap is a
-- tunnel and a stair shaft down from a surface brook. Its breach is
-- channelled from above, which leaves a ramp from the shallow brook into
-- the tunnel, so the shaft (dry stairs right above 7-deep water whose level
-- moves) is part of the fort's walkable ground; the locked hatch on the
-- stairhead doesn't cover that way in. Generic rule: a stair column standing
-- on deep water whose dry part opens sideways at only one or two tiles is a
-- dead end into water that serves nobody: vertical bars on those tiles pass
-- the water and stop walkers. A main staircase opens on many tiles and is
-- left alone. One z-level per loop pass, so a sweep never stalls the game.
local function fort_group()
    local count, best, bn = {}, nil, 0
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isCitizen(u) and dfhack.units.isAlive(u) then
            local g = dfhack.maps.getWalkableGroup(u.pos)
            if g ~= 0 then
                count[g] = (count[g] or 0) + 1
                if count[g] > bn then best, bn = g, count[g] end
            end
        end
    end
    return best
end
local function shape(x, y, z)
    local tt = dfhack.maps.getTileType(x, y, z)
    return tt and df.tiletype.attrs[tt].shape
end
local function is_stair(sh)
    local S = df.tiletype_shape
    return sh == S.STAIR_UP or sh == S.STAIR_DOWN or sh == S.STAIR_UPDOWN
end
local function bld_at(x, y, z)
    local b = dfhack.buildings.findAtTile(x, y, z)
    if not b then return nil end
    local t = b:getType()
    if t == df.building_type.Civzone or t == df.building_type.Stockpile then return nil end
    return b
end
-- one dead-end shaft whose bottom dry stair is (x, y, z): its side openings
local function shaft_entries(x, y, z, grp)
    local S = df.tiletype_shape
    local entries, col = {}, {}
    local seen = {}
    for zz = z, z + 30 do
        local sh = shape(x, y, zz)
        if not sh or not is_stair(sh) or depth(x, y, zz) >= DEEP then break end
        local b = bld_at(x, y, zz)
        if b then break end -- a hatch (or anything built) on the shaft caps it
        col[#col + 1] = zz
        for dx = -1, 1 do for dy = -1, 1 do if dx ~= 0 or dy ~= 0 then
            local nx, ny = x + dx, y + dy
            local k = nx .. ',' .. ny .. ',' .. zz
            if not seen[k] and walkable(nx, ny, zz) and depth(nx, ny, zz) < DEEP
                and dfhack.maps.getWalkableGroup(xyz2pos(nx, ny, zz)) == grp then
                seen[k] = true
                entries[#entries + 1] = {nx, ny, zz}
            end
        end end end
        if sh == S.STAIR_DOWN then break end -- the top of the shaft
    end
    return entries, col
end
-- the bars' material: a free METAL bar the fort can walk to. Left to DF
-- (constructBuilding with no items) any BAR goes, and at Chantedink 217 both
-- of the fort's fuel bars (charcoal/coke) were built into these bars while
-- smelting and forging cancelled "Needs refined coal" for months.
local function free_metal_bar(grp)
    for _, it in ipairs(df.global.world.items.other.BAR) do
        local f = it.flags
        if it:getMaterial() == 0 and not (f.forbid or f.in_job or f.in_building or f.construction
                or f.in_inventory or f.dump or f.trader or f.garbage_collect or f.owned or f.removed) then
            local ino = df.global.world.raws.inorganics.all[it:getMaterialIndex()]
            local p = xyz2pos(dfhack.items.getPosition(it))
            if ino and ino.material.flags.IS_METAL and p and p.x >= 0
                    and dfhack.maps.getWalkableGroup(p) == grp then
                return it
            end
        end
    end
end
local function bar_shaft(x, y, z, grp, commit, notes)
    local entries, col = shaft_entries(x, y, z, grp)
    if #entries == 0 or #entries > 2 then return 0 end
    local S = df.tiletype_shape
    for _, e in ipairs(entries) do
        local b = bld_at(e[1], e[2], e[3])
        if b and b:getType() ~= df.building_type.BarsVertical then
            notes[#notes + 1] = ('shaft %d,%d over deep water: entry %d,%d,%d holds a building'):format(x, y, e[1], e[2], e[3])
            return 0
        end
        if not b and shape(e[1], e[2], e[3]) ~= S.FLOOR then
            notes[#notes + 1] = ('shaft %d,%d over deep water: entry %d,%d,%d is not plain floor'):format(x, y, e[1], e[2], e[3])
            return 0
        end
        -- DF won't build on a wet tile ("Building site submerged": seen at
        -- 1-2 water), and the order then sits suspended for ever
        if not b and depth(e[1], e[2], e[3]) > 0 then
            notes[#notes + 1] = ('shaft %d,%d over deep water: entry %d,%d,%d is under water, bars cannot be built'):format(x, y, e[1], e[2], e[3])
            return 0
        end
    end
    local n = 0
    for _, e in ipairs(entries) do
        local ex, ey, ez = e[1], e[2], e[3]
        if not bld_at(ex, ey, ez) then
            local occ = dfhack.maps.getTileBlock(ex, ey, ez).occupancy[ex % 16][ey % 16]
            if not commit then
                notes[#notes + 1] = ('would bar %d,%d,%d (shaft %d,%d,%d-%d over deep water)'):format(ex, ey, ez, x, y, col[1], col[#col])
                n = n + 1
            elseif occ.unit or occ.unit_grounded then
                notes[#notes + 1] = ('someone stands on %d,%d,%d'):format(ex, ey, ez)
            else
                local bar = free_metal_bar(grp)
                local bld, err
                if bar then
                    bld, err = dfhack.buildings.constructBuilding{type = df.building_type.BarsVertical, pos = xyz2pos(ex, ey, ez), items = {bar}}
                else
                    err = 'no free metal bar in reach'
                end
                if bld then
                    n = n + 1
                    print(('floodguard: vertical bars ordered at %d,%d,%d: a dead-end stair shaft (%d,%d,%d-%d) stands on deep water'):format(ex, ey, ez, x, y, col[1], col[#col]))
                    state.last = ('bars ordered at %d,%d,%d (shaft over deep water)'):format(ex, ey, ez)
                else
                    notes[#notes + 1] = ('cannot bar %d,%d,%d: %s'):format(ex, ey, ez, tostring(err))
                end
            end
        end
    end
    return n
end
-- deep water at z under a dry stair at z+1 in the fort's walkable group
local function shafts_at(z, grp, commit, notes)
    local n = 0
    local xmax, ymax = df.global.world.map.x_count - 1, df.global.world.map.y_count - 1
    -- the stair and well column of dfai-wellshaft's sealed sump are its own:
    -- barring the stair's "entry" there cut off the fort's only wet well
    -- (Sculpturebells 136: bars on the well's one standing tile)
    local okS, WS = pcall(reqscript, 'dfai-wellshaft')
    local function sump_col(x, y, zz)
        if not okS or not WS.sump_column then return false end
        local ok, r = pcall(WS.sump_column, x, y, zz)
        return ok and r
    end
    for bx = 0, xmax, 16 do for by = 0, ymax, 16 do
        local blk = dfhack.maps.getTileBlock(bx, by, z)
        if blk then
            for i = 0, 15 do for j = 0, 15 do
                local d = blk.designation[i][j]
                if d.flow_size >= DEEP and not d.liquid_type then
                    local x, y = bx + i, by + j
                    local sh = shape(x, y, z + 1)
                    if sh and is_stair(sh) and depth(x, y, z + 1) < DEEP and not sump_col(x, y, z + 1)
                        and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z + 1)) == grp then
                        n = n + bar_shaft(x, y, z + 1, grp, commit, notes)
                    end
                end
            end end
        end
    end end
    return n
end
-- Wet-item guard (Chantedink 203-204: 7 dwarves drowned in the aqueduct
-- channel, the last three right after "cancels Eat: Dangerous terrain").
-- ~330 unforbidden items lay in 7-deep water there (drowned dwarves' gear,
-- flasks, a prepared roast, 27 corpses): every one is bait for a job (eat,
-- haul, bury), and the dwarf walks to the water's edge, where the moving
-- level takes him. df-ai's yearly "unforbid everything" (Stocks::update)
-- had freed them. Forbid loose items on 4+ water during the shaft sweep
-- (one z per pass, the block's own item list), remember their ids, and
-- unforbid them once their tile is dry again.
local WET_KEY = 'dfai-floodguard-wet'
local WET_MAX = 3000
local function wet_store()
    local sd = dfhack.persistent.getSiteData(WET_KEY, {ids = {}})
    sd.ids = sd.ids or {}
    return sd
end
local function forbid_wet_at(z, sd)
    local n = 0
    local xmax, ymax = df.global.world.map.x_count - 1, df.global.world.map.y_count - 1
    for bx = 0, xmax, 16 do for by = 0, ymax, 16 do
        local blk = dfhack.maps.getTileBlock(bx, by, z)
        if blk and #blk.items > 0 then
            for _, id in ipairs(blk.items) do
                local it = df.item.find(id)
                if it and it.flags.on_ground and not it.flags.forbid and not it.flags.in_job
                    and not it.flags.in_building and not it.flags.construction
                    and not it.flags.trader and it.pos.z == z
                    and depth(it.pos.x, it.pos.y, it.pos.z) >= DEEP
                    and #sd.ids < WET_MAX then
                    it.flags.forbid = true
                    sd.ids[#sd.ids + 1] = id
                    n = n + 1
                end
            end
        end
    end end
    return n
end
-- items we forbade that now lie dry (or are gone/picked up): let them go
local function release_dry(sd)
    local keep, freed = {}, 0
    for _, id in ipairs(sd.ids) do
        local it = df.item.find(id)
        if it and it.flags.on_ground then
            if depth(it.pos.x, it.pos.y, it.pos.z) == 0 then
                if it.flags.forbid then it.flags.forbid = false freed = freed + 1 end
            else
                keep[#keep + 1] = id
            end
        end
    end
    sd.ids = keep
    return freed
end

-- the z range to sweep: around where citizens are
local function sweep_range()
    local lo, hi
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isCitizen(u) and dfhack.units.isAlive(u) then
            lo = math.min(lo or u.pos.z, u.pos.z) hi = math.max(hi or u.pos.z, u.pos.z)
        end
    end
    if not lo then return end
    return math.max(0, lo - 20), math.min(df.global.world.map.z_count - 2, hi + 10)
end
local function sweep_step()
    local sw = state.sweep
    if not sw then return end
    local notes = {}
    -- walk group ids renumber whenever the map changes (a door built, a
    -- wall dug): read the fort's group again on every pass
    sw.grp = fort_group() or sw.grp
    sw.bars = sw.bars + shafts_at(sw.z, sw.grp, true, notes)
    local ok, r = pcall(function()
        local sd = wet_store()
        local n = forbid_wet_at(sw.z, sd)
        if n > 0 then dfhack.persistent.saveSiteData(WET_KEY, sd) end
        return n
    end)
    if ok then sw.wet = (sw.wet or 0) + r else sw.notes[#sw.notes + 1] = 'wet items: ' .. tostring(r) end
    for _, t in ipairs(notes) do sw.notes[#sw.notes + 1] = t end
    sw.z = sw.z + 1
    if sw.z > sw.hi then
        state.tap = ('last sweep z%d-%d: %d bars ordered%s'):format(sw.lo, sw.hi, sw.bars,
            #sw.notes > 0 and ('; ' .. table.concat(sw.notes, '; ', 1, math.min(#sw.notes, 3))) or '')
        local n = #wet_store().ids
        state.wet = ('%d item(s) in deep water forbidden last sweep, %d held, %d let go when dry'):format(
            sw.wet or 0, n, sw.freed or 0)
        if (sw.wet or 0) > 0 then
            print(('floodguard: forbade %d item(s) lying in deep water (bait for eat/haul jobs)'):format(sw.wet))
        end
        state.sweep = nil
    end
end
local function sweep_start()
    local lo, hi = sweep_range()
    local grp = fort_group()
    if not lo or not grp then return end
    local freed = 0
    pcall(function()
        local sd = wet_store()
        freed = release_dry(sd)
        dfhack.persistent.saveSiteData(WET_KEY, sd)
    end)
    state.sweep = {z = lo, lo = lo, hi = hi, grp = grp, bars = 0, notes = {}, wet = 0, freed = freed}
end
-- dry run over the whole range at once (console; a few hundred ms)
local function shafts_dry()
    local lo, hi = sweep_range()
    local grp = fort_group()
    if not lo or not grp then return 'no citizens' end
    local notes, n = {}, 0
    local t0 = os.clock()
    for z = lo, hi do n = n + shafts_at(z, grp, false, notes) end
    return ('z%d-%d, %d would be barred, %.0f ms%s'):format(lo, hi, n, (os.clock() - t0) * 1000,
        #notes > 0 and ('; ' .. table.concat(notes, '; ')) or '')
end

-- Flask guard (Chantedink 202: 8 dwarves drowned in a game year, most of
-- them squad members right after "cancels Fill waterskin: Well dry").
-- Squads set to carry Water fill their flasks at a well or, failing that, at
-- any open water (FillWaterskin, "from drink area"); with the fort's wells
-- dry (a well needs 3/7 water under it) they went for natural water and
-- drowned. With drink in stock, squads carry Any drink instead, so flasks are
-- filled from barrels (FillWaterskinItem). Only Water is changed (any other
-- choice, e.g. No water, is left alone) and never back: Any drink still lets
-- a soldier take water when the drink runs out.
local DRINK_PER_CITIZEN = 2
local function flask_guard()
    local drink = 0
    for _, it in ipairs(df.global.world.items.other.DRINK) do
        if not (it.flags.forbid or it.flags.trader or it.flags.garbage_collect or it.flags.dump) then
            drink = drink + it.stack_size
        end
    end
    local cit = #dfhack.units.getCitizens(true)
    if cit == 0 or drink < DRINK_PER_CITIZEN * cit then
        return ('%d drink for %d citizens: flasks left as they are'):format(drink, cit)
    end
    local n, total, any = 0, 0, 0
    for _, sq in ipairs(df.global.world.squads.all) do
        if sq.entity_id == df.global.plotinfo.group_id then
            total = total + 1
            if sq.supplies.carry_water == df.squad_water_level_type.Water then
                sq.supplies.carry_water = df.squad_water_level_type.AnyDrink
                n = n + 1
            end
            if sq.supplies.carry_water == df.squad_water_level_type.AnyDrink then any = any + 1 end
        end
    end
    state.flasks_set = (state.flasks_set or 0) + n
    return ('%d of %d squads carry any drink (%d switched from water now, %d since load)'):format(
        any, total, n, state.flasks_set)
end

-- each start gets its own generation: a loop from an older copy of this
-- file (still running its old code after a deploy) ends at its next tick
local function loop(gen)
    if not state.on or gen ~= state.gen then return end
    pcall(check)
    state.n = (state.n or 0) + 1
    if state.n % 20 == 1 then -- doors: every 1000 ticks is plenty
        local ok, r = pcall(seal_flooded_rooms)
        if ok then state.doors = r else state.err = tostring(r) end
    end
    if state.n % 20 == 3 then -- flasks: every 1000 ticks
        local ok, r = pcall(flask_guard)
        state.flasks = ok and r or ('error: ' .. tostring(r))
    end
    if state.sweep then -- shaft guard: one z-level per pass
        local ok, r = pcall(sweep_step)
        if not ok then state.tap = 'error: ' .. tostring(r) state.sweep = nil end
    elseif state.n % 200 == 2 then -- a new sweep every 10000 ticks
        pcall(sweep_start)
    end
    dfhack.timeout(50, 'ticks', function() loop(gen) end)
end

if args[1] == 'start' then
    state.on = true
    state.gen = (state.gen or 0) + 1
    state.sweep = nil
    pcall(sweep_start) -- the shaft sweep begins at once on every load
    loop(state.gen)
    print('floodguard: on')
elseif args[1] == 'stop' then
    state.on = false print('floodguard: off')
elseif args[1] == 'shafts' then
    -- dry run: which dead-end stair shafts over deep water would get bars
    local ok, r = pcall(shafts_dry)
    print('floodguard shafts (dry run): ' .. tostring(r))
else
    print(('floodguard: %s; closed a gate %d times; %d door(s) locked off flooded rooms%s%s%s%s%s%s'):format(state.on and 'on' or 'off', state.closed, state.doors or 0, state.last and ('; last: ' .. state.last) or '', state.err and ('; door check error: ' .. state.err) or '', state.tap and ('; shafts: ' .. state.tap) or '', state.flasks and ('; flasks: ' .. state.flasks) or '', state.wet and ('; wet items: ' .. state.wet) or '', state.sweep and (' (sweeping z%d of %d-%d, %d wet so far)'):format(state.sweep.z, state.sweep.lo, state.sweep.hi, state.sweep.wet or 0) or ''))
end
