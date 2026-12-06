-- dfai-floodguard: never let the cistern's inlet and outlet stand open together
-- while there is water behind the inlet (that floods the levels above the
-- cistern through the wells). Checks every 50 ticks.
--   dfai-floodguard start | stop | status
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

-- each start gets its own generation: a loop from an older copy of this
-- file (still running its old code after a deploy) ends at its next tick
local function loop(gen)
    if not state.on or gen ~= state.gen then return end
    pcall(check)
    dfhack.timeout(50, 'ticks', function() loop(gen) end)
end

if args[1] == 'start' then
    state.on = true
    state.gen = (state.gen or 0) + 1
    loop(state.gen)
    print('floodguard: on')
elseif args[1] == 'stop' then
    state.on = false print('floodguard: off')
else
    print(('floodguard: %s; closed a gate %d times%s'):format(state.on and 'on' or 'off', state.closed, state.last and ('; last: ' .. state.last) or ''))
end
