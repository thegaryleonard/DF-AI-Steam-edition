local utils = require('utils')
-- dfai-watchme: READ-ONLY recorder of a human playing a fort, so df-ai can learn from it.
-- usage: dfai-watchme start | stop | status | mark <note...>
-- Writes JSON lines to OUT_DIR/events.jsonl: UI focus changes (menus visited), worldgen params,
-- embark state, buildings/zones/stockpiles placed/finished/removed, constructions, dig designations
-- per z-level, manager orders, labors and work details, squads, standing orders, and a daily summary
-- (pop, idle, jobs by type, food/drink). It never writes to the game.
--@ module = true

local json = require('json')

OUT_DIR = OUT_DIR or ((os.getenv('USERPROFILE') or '.'):gsub('\\', '/') .. '/dfai-stream/manual-play/' .. os.date('%Y-%m-%d'))
local LOOP_FRAMES = 30          -- focus poll
local SNAP_EVERY = 10           -- full diff every N polls (~5-10 s of real time)

local S = _G.__dfai_watchme or {}
_G.__dfai_watchme = S

local function out_path() return OUT_DIR .. '/events.jsonl' end

local function u8(s)
    if type(s) ~= 'string' then return s end
    local ok, r = pcall(dfhack.df2utf, s)
    return ok and r or s
end

local function gamedate()
    if not dfhack.isWorldLoaded() then return nil end
    local t = df.global.cur_year_tick
    local m = t // 33600
    local d = (t % 33600) // 1200 + 1
    return string.format('%d-%02d-%02d', df.global.cur_year, m + 1, d)
end

local function emit(kind, data)
    data = data or {}
    data.k = kind
    data.t = os.date('%H:%M:%S')
    data.g = gamedate()
    if dfhack.isWorldLoaded() then data.p = df.global.pause_state or nil end
    local ok, line = pcall(json.encode, data, {pretty = false})
    if not ok then line = json.encode({k = kind, t = data.t, err = 'encode: ' .. tostring(line)}, {pretty = false}) end
    line = line:gsub('\n', ' ')
    local f = io.open(out_path(), 'a')
    if f then f:write(line, '\n') f:close() else S.werr = (S.werr or 0) + 1 end
end

local function ename(enum, v)
    local ok, r = pcall(function() return enum[v] end)
    return ok and r or tostring(v)
end

------------------------------------------------------------------ snapshots

local function snap_buildings()
    local r = {}
    for _, b in ipairs(df.global.world.buildings.all) do
        local e = {
            type = ename(df.building_type, b:getType()),
            x1 = b.x1, y1 = b.y1, x2 = b.x2, y2 = b.y2, z = b.z,
        }
        pcall(function() e.stage = b:getBuildStage() .. '/' .. b:getMaxBuildStage() end)
        local st = b:getSubtype()
        if st and st >= 0 then
            local bt = b:getType()
            if bt == df.building_type.Workshop then e.sub = ename(df.workshop_type, st)
            elseif bt == df.building_type.Furnace then e.sub = ename(df.furnace_type, st)
            elseif bt == df.building_type.Civzone then e.sub = ename(df.civzone_type, st)
            elseif bt == df.building_type.Construction then e.sub = ename(df.construction_type, st)
            elseif bt == df.building_type.Trap then e.sub = ename(df.trap_type, st)
            else e.sub = st end
        end
        if b.mat_type >= 0 then pcall(function() e.mat = dfhack.matinfo.decode(b.mat_type, b.mat_index):getToken() end) end
        if df.building_stockpilest:is_instance(b) then
            pcall(function()
                e.sp_flags = b.settings.flags.whole
                e.bins = b.storage.max_bins
                e.barrels = b.storage.max_barrels
                e.wheelbarrows = b.storage.max_wheelbarrows
            end)
        end
        pcall(function() if b.name and #b.name > 0 then e.name = u8(b.name) end end)
        pcall(function() if b.flags.exists == false then e.planned = true end end)
        r[b.id] = e
    end
    return r
end

local function sig(e)
    return table.concat({e.type, tostring(e.sub), e.x1, e.y1, e.x2, e.y2, e.z, tostring(e.stage),
        tostring(e.sp_flags), tostring(e.bins), tostring(e.barrels), tostring(e.name)}, '|')
end

local function snap_designations()
    -- per z, per dig type: count + bbox; plus smoothing/engraving, traffic is skipped
    local r = {}
    for _, blk in ipairs(df.global.world.map.map_blocks) do
        if blk.flags.designated then
            local z = blk.map_pos.z
            local prio
            for _, ev in ipairs(blk.block_events) do
                if ev:getType() == df.block_square_event_type.designation_priority then prio = ev end
            end
            for x = 0, 15 do for y = 0, 15 do
                local d = blk.designation[x][y]
                local kind
                if d.dig ~= df.tile_dig_designation.No then kind = ename(df.tile_dig_designation, d.dig)
                elseif d.smooth == 1 then kind = 'Smooth'
                elseif d.smooth == 2 then kind = 'Engrave' end
                if kind then
                    -- how the owner mines: priority (1-7, default 4), marker/blueprint mode, auto-mine veins,
                    -- and what rock/ore the designation sits in
                    local oc = blk.occupancy[x][y]
                    local pr = prio and prio.priority[x][y] or 0
                    if pr > 0 then kind = kind .. '/p' .. (pr // 1000) end
                    if oc.dig_marked then kind = kind .. '/marked' end
                    if oc.dig_auto then kind = kind .. '/autovein' end
                    if d.dig ~= df.tile_dig_designation.No then
                        local okm, mat = pcall(function()
                            local tt = blk.tiletype[x][y]
                            local m = df.tiletype.attrs[tt].material
                            if m == df.tiletype_material.MINERAL then return 'vein'
                            elseif m == df.tiletype_material.STONE then return 'stone'
                            elseif m == df.tiletype_material.SOIL then return 'soil'
                            elseif m == df.tiletype_material.CONSTRUCTION then return 'constr' end
                            return ename(df.tiletype_material, m)
                        end)
                        if okm and mat then kind = kind .. '/' .. mat end
                    end
                    local key = z .. ':' .. kind
                    local e = r[key]
                    local wx, wy = blk.map_pos.x + x, blk.map_pos.y + y
                    if not e then e = {z = z, kind = kind, n = 0, x1 = wx, y1 = wy, x2 = wx, y2 = wy} r[key] = e end
                    e.n = e.n + 1
                    if wx < e.x1 then e.x1 = wx end if wx > e.x2 then e.x2 = wx end
                    if wy < e.y1 then e.y1 = wy end if wy > e.y2 then e.y2 = wy end
                end
            end end
        end
    end
    return r
end

local function snap_orders()
    local r = {}
    for _, o in ipairs(df.global.world.manager_orders.all) do
        local e = {job = ename(df.job_type, o.job_type), total = o.amount_total, left = o.amount_left,
            freq = ename(df.workquota_frequency_type, o.frequency), conds = #o.item_conditions}
        if o.reaction_name and #o.reaction_name > 0 then e.reaction = o.reaction_name end
        if o.item_subtype >= 0 then e.isub = o.item_subtype end
        if o.mat_type >= 0 then pcall(function() e.mat = dfhack.matinfo.decode(o.mat_type, o.mat_index):getToken() end) end
        pcall(function() e.ws = o.workshop_id end)
        r[o.id] = e
    end
    return r
end

local function citizens()
    local r = {}
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isCitizen(u) and dfhack.units.isAlive(u) then table.insert(r, u) end
    end
    return r
end

local function uname(u)
    local ok, n = pcall(dfhack.units.getReadableName, u)
    return u8(ok and n or tostring(u.id))
end

local function snap_labors()
    local r = {}
    for _, u in ipairs(citizens()) do
        local on = {}
        for i = 0, 93 do if u.status.labors[i] then table.insert(on, ename(df.unit_labor, i)) end end
        r[u.id] = table.concat(on, ',')
    end
    return r
end

local function snap_details()
    local r = {}
    pcall(function()
        for i, wd in ipairs(df.global.plotinfo.labor_info.work_details) do
            local labs = {}
            for l = 0, 93 do if wd.allowed_labors[l] then table.insert(labs, ename(df.unit_labor, l)) end end
            local who = {}
            for _, id in ipairs(wd.assigned_units) do
                local u = df.unit.find(id)
                table.insert(who, u and uname(u) or tostring(id))
            end
            r[i] = {name = u8(wd.name), mode = wd.flags.whole, labors = table.concat(labs, ','), who = table.concat(who, '; ')}
        end
    end)
    return r
end

-- pens/pastures: which animals are assigned to each (counted by creature, plus total)
local function snap_pens()
    local r = {}
    pcall(function()
        for _, z in ipairs(df.global.world.buildings.other.ANY_ZONE) do
            if z.type == df.civzone_type.Pen then
                local by, n = {}, 0
                for _, uid in ipairs(z.assigned_units) do
                    local u = df.unit.find(uid)
                    local c = u and df.creature_raw.find(u.race).creature_id or '?'
                    by[c] = (by[c] or 0) + 1
                    n = n + 1
                end
                local parts = {}
                for c, k in pairs(by) do parts[#parts + 1] = c .. '=' .. k end
                table.sort(parts)
                r[z.id] = {n = n, animals = table.concat(parts, ','), x1 = z.x1, y1 = z.y1, x2 = z.x2, y2 = z.y2, z = z.z,
                    w = z.x2 - z.x1 + 1, h = z.y2 - z.y1 + 1}
            end
        end
    end)
    return r
end

local function snap_squads()
    local r = {}
    pcall(function()
        local ent = df.historical_entity.find(df.global.plotinfo.group_id)
        for _, sid in ipairs(ent.squads) do
            local sq = df.squad.find(sid)
            if sq then
                local filled = 0
                for _, p in ipairs(sq.positions) do if p.occupant ~= -1 then filled = filled + 1 end end
                -- what each order IS (siege watch: kill targets, move points)
                local od = {}
                for _, o in ipairs(sq.orders) do
                    local t = tostring(o._type):match('squad_order_(.-)st') or '?'
                    if df.squad_order_kill_listst:is_instance(o) then
                        local names = {}
                        for _, uid in ipairs(o.units) do
                            local u = df.unit.find(uid)
                            if u then
                                names[#names + 1] = ('%s#%d'):format(df.creature_raw.find(u.race).creature_id, uid)
                            end
                        end
                        t = 'kill[' .. #o.units .. ']:' .. table.concat(names, ' ')
                    elseif df.squad_order_movest:is_instance(o) then
                        t = ('move:%d,%d,%d'):format(o.pos.x, o.pos.y, o.pos.z)
                    end
                    od[#od + 1] = t
                end
                local near = 0
                for _, p in ipairs(sq.positions) do
                    local hf = p.occupant ~= -1 and df.historical_figure.find(p.occupant)
                    local u = hf and df.unit.find(hf.unit_id)
                    if u and dfhack.units.isActive(u) and not dfhack.units.isDead(u) then near = near + 1 end
                end
                r[sid] = {name = u8(dfhack.translation.translateName(sq.name, true)), alias = u8(sq.alias),
                    filled = filled, slots = #sq.positions, routine = sq.cur_routine_idx, orders = #sq.orders,
                    ord = table.concat(od, ' | '), on_map = near}
            end
        end
    end)
    return r
end

local function snap_standing()
    local r = {}
    for _, f in ipairs({'gather_minerals', 'gather_wood', 'gather_food', 'gather_bodies', 'gather_refuse',
        'gather_animals', 'gather_furniture', 'farmer_harvest', 'auto_loom', 'auto_collect_webs',
        'zoneonly_drink', 'zoneonly_fish', 'auto_slaughter', 'auto_butcher', 'auto_tan', 'auto_fishery',
        'auto_kitchen', 'auto_kiln', 'auto_smelter', 'auto_other', 'use_dyed_cloth', 'gather_refuse_outside',
        'dump_corpses', 'forbid_used_ammo', 'forbid_own_dead', 'forbid_own_dead_items'}) do
        pcall(function() r[f] = df.global['standing_orders_' .. f] end)
    end
    return r
end

local function snap_misc()
    local r = {}
    pcall(function() r.constructions = #df.global.world.event.constructions end)
    pcall(function() r.constructions = r.constructions or #df.global.world.constructions end)
    pcall(function() r.burrows = #df.global.plotinfo.burrows.list end)
    pcall(function() r.hauling_routes = #df.global.plotinfo.hauling.routes end)
    pcall(function() r.alert = df.global.plotinfo.alerts.civ_alert_idx end)
    pcall(function() r.nobles = #df.global.plotinfo.main.fortress_entity.positions.assignments end)
    return r
end

local function diff_map(kind, old, new, sigf, extra)
    sigf = sigf or function(e) return json.encode(e) end
    for id, e in pairs(new) do
        local o = old[id]
        if not o then
            local d = {id = id, v = e} if extra then extra(d, e) end
            emit(kind .. '+', d)
        elseif sigf(o) ~= sigf(e) then
            emit(kind .. '~', {id = id, old = o, v = e})
        end
    end
    for id, e in pairs(old) do
        if not new[id] then emit(kind .. '-', {id = id, v = e}) end
    end
end

local function daily()
    local d = {pop = 0, idle = 0, jobs = {}}
    for _, u in ipairs(citizens()) do
        d.pop = d.pop + 1
        if not u.job.current_job then d.idle = d.idle + 1 end
    end
    local link = df.global.world.jobs.list.next
    local n = 0
    while link and n < 5000 do
        local j = link.item
        if j then local k = ename(df.job_type, j.job_type) d.jobs[k] = (d.jobs[k] or 0) + 1 end
        link = link.next n = n + 1
    end
    local function stack(cat)
        local c = 0
        for _, it in ipairs(df.global.world.items.other[cat]) do c = c + it:getStackSize() end
        return c
    end
    pcall(function() d.drink = stack('DRINK') end)
    pcall(function() d.meals = stack('FOOD') end)
    pcall(function() d.plants = stack('PLANT') end)
    pcall(function() d.meat = stack('MEAT') end)
    pcall(function() d.fish = stack('FISH') end)
    pcall(function() d.wood = stack('WOOD') end)
    pcall(function() d.boulders = #df.global.world.items.other.BOULDER end)
    emit('daily', d)
end

local function embark_info()
    local e = {}
    pcall(function() e.world = u8(dfhack.translation.translateName(df.global.world.world_data.name, true)) end)
    pcall(function()
        local p = df.global.world.worldgen.worldgen_parms
        e.worldgen = {title = u8(p.title), seed = p.seed, dim_x = p.dim_x, dim_y = p.dim_y, end_year = p.end_year}
    end)
    pcall(function()
        local site = dfhack.world.getCurrentSite()
        e.site = u8(dfhack.translation.translateName(site.name, true))
        e.site_pos = {site.pos.x, site.pos.y}
    end)
    pcall(function() local x, y, z = dfhack.maps.getTileSize() e.map = {x, y, z} end)
    e.units = {}
    for _, u in ipairs(citizens()) do
        local sk = {}
        pcall(function()
            for _, s in ipairs(u.status.current_soul.skills) do
                if s.rating > 0 then table.insert(sk, ename(df.job_skill, s.id) .. '=' .. s.rating) end
            end
        end)
        table.insert(e.units, {name = uname(u), prof = ename(df.profession, u.profession), skills = table.concat(sk, ',')})
    end
    local items = {}
    for _, it in ipairs(df.global.world.items.all) do
        if it.flags.on_ground or it.flags.in_inventory == false then
            local k = ename(df.item_type, it:getType())
            items[k] = (items[k] or 0) + it:getStackSize()
        end
    end
    e.items = items
    local pets = {}
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isOwnCiv(u) and not dfhack.units.isCitizen(u) and dfhack.units.isAlive(u) then
            local ok, r = pcall(function() return df.creature_raw.find(u.race).creature_id end)
            local k = ok and r or tostring(u.race)
            pets[k] = (pets[k] or 0) + 1
        end
    end
    e.animals = pets
    emit('embark', e)
end

------------------------------------------------------------------ loop

local function focus()
    local ok, f = pcall(dfhack.gui.getCurFocus, true)
    if not ok or type(f) ~= 'table' then return tostring(f) end
    return table.concat(f, ' ; ')
end

-- items being hauled to the trade depot (what the owner chooses to sell): one line per new job
local function depot_jobs()
    local r = {}
    for _, j in utils.listpairs(df.global.world.jobs.list) do
        if j.job_type == df.job_type.BringItemToDepot then
            local it = j.items[0] and j.items[0].item
            r[j.id] = it and u8(dfhack.items.getReadableDescription(it)) or '?'
        end
    end
    return r
end

-- trade screen: log both sides' selected goods whenever the selection changes (side 0 = merchant, 1 = fort)
local function trade_sel()
    local t = df.global.game.main_interface.trade
    if not t.open then return nil end
    local r = {merchant = {}, fort = {}, value = {0, 0}}
    for side = 0, 1 do
        local goods, flags = t.good[side], t.goodflag[side]
        for i = 0, #goods - 1 do
            if flags[i] and flags[i].selected then
                local it = goods[i]
                local amt = (t.good_amount[side][i] or 0)
                local desc = u8(dfhack.items.getReadableDescription(it))
                local ok, v = pcall(dfhack.items.getValue, it, t.mer)
                if ok and v then r.value[side + 1] = r.value[side + 1] + v end
                table.insert(side == 0 and r.merchant or r.fort, amt > 0 and (desc .. ' x' .. amt) or desc)
            end
        end
    end
    pcall(function() r.civ = u8(dfhack.translation.translateName(t.civ.name, true)) end)
    return r
end

local function snapshot(first)
    if not (dfhack.isMapLoaded() and dfhack.world.isFortressMode()) then return end
    local sid = df.global.plotinfo.site_id
    if S.site ~= sid then
        S.site = sid
        S.b, S.d, S.o, S.l, S.w, S.q, S.so, S.m = nil, nil, nil, nil, nil, nil, nil, nil
        S.embarked = S.embarked or {}
        if not S.embarked[sid] then S.embarked[sid] = true embark_info() end
    end
    local b = snap_buildings()
    if S.b then diff_map('bld', S.b, b, sig) end
    S.b = b
    local d = snap_designations()
    if S.d then
        -- only new designations: a count that merely shrank inside the same box is just miners at work
        for key, e in pairs(d) do
            local o = S.d[key]
            if not o then emit('dig+', {id = key, v = e})
            elseif e.n > o.n or e.x1 < o.x1 or e.y1 < o.y1 or e.x2 > o.x2 or e.y2 > o.y2 then
                emit('dig~', {id = key, old = o, v = e})
            end
        end
        for key, o in pairs(S.d) do if not d[key] then emit('dig-', {id = key, v = o}) end end
    end
    S.d = d
    local o = snap_orders()
    if S.o then diff_map('order', S.o, o) end
    S.o = o
    local l = snap_labors()
    if S.l then
        for id, s in pairs(l) do
            if S.l[id] and S.l[id] ~= s then
                local u = df.unit.find(id)
                emit('labor~', {unit = u and uname(u) or id, old = S.l[id], v = s})
            end
        end
    end
    S.l = l
    local w = snap_details()
    if S.w then diff_map('workdetail', S.w, w) end
    S.w = w
    local q = snap_squads()
    if S.q then diff_map('squad', S.q, q) end
    S.q = q
    local pn = snap_pens()
    if S.pn then diff_map('pen', S.pn, pn) end
    S.pn = pn
    local so = snap_standing()
    if S.so then diff_map('standing', S.so, so, tostring) end
    S.so = so
    local m = snap_misc()
    if S.m then diff_map('misc', S.m, m, tostring) end
    S.m = m
    local day = df.global.cur_year * 1000 + df.global.cur_year_tick // 1200
    if S.day ~= day then S.day = day daily() end
end

local function tick(gen)
    if S.gen ~= gen then return end
    S.beat = os.time()
    local ok, err = pcall(function()
        local f = focus()
        if f ~= S.focus then S.focus = f emit('ui', {f = f}) end
        -- quit-to-title / reload: forget the old baseline so the reloaded save isn't diffed against
        -- the abandoned timeline (which would log the whole rewind as fake changes)
        if not dfhack.isMapLoaded() then
            if S.site then S.site = nil S.unloaded = true end
        elseif S.unloaded and dfhack.world.isFortressMode() then
            S.unloaded = nil
            emit('reload', {site = df.global.plotinfo.site_id})
        end
        if f:find('Trade', 1, true) and not f:find('AssignTrade', 1, true) then
            local ok2, r = pcall(trade_sel)
            if ok2 and r then
                local key = json.encode(r)
                if key ~= S.trade then
                    -- a selection that empties while both goods lists changed size = the deal went through
                    local t = df.global.game.main_interface.trade
                    local sizes = #t.good[0] .. '/' .. #t.good[1]
                    if S.trade_r and #r.merchant == 0 and #r.fort == 0
                        and (#S.trade_r.merchant > 0 or #S.trade_r.fort > 0) and S.trade_sizes ~= sizes then
                        emit('trade_done', S.trade_r)
                    end
                    S.trade = key S.trade_r = r S.trade_sizes = sizes
                    emit('trade_sel', r)
                end
            elseif not ok2 then emit('error', {e = 'trade: ' .. tostring(r)}) end
        end
        if not f:find('Trade', 1, true) and not f:find('MessageBox', 1, true) then
            if S.trade_r and (#S.trade_r.merchant > 0 or #S.trade_r.fort > 0) then emit('trade_left', S.trade_r) end
            S.trade = nil S.trade_r = nil S.trade_sizes = nil
        end
        if S.n and S.n % SNAP_EVERY == 0 then
            local okd, dj = pcall(depot_jobs)
            if okd then
                if S.dj then
                    for id, desc in pairs(dj) do if not S.dj[id] then emit('depot+', {job = id, item = desc}) end end
                end
                S.dj = dj
            end
        end
        S.n = (S.n or 0) + 1
        if S.n % SNAP_EVERY == 0 then snapshot() end
    end)
    if not ok then
        S.errs = (S.errs or 0) + 1
        if S.errs < 50 then emit('error', {e = tostring(err)}) end
    end
    dfhack.timeout(LOOP_FRAMES, 'frames', function() tick(gen) end)
end

function start()
    if S.gen and S.beat and os.time() - S.beat < 10 then print('dfai-watchme: already running -> ' .. out_path()) return end
    dfhack.filesystem.mkdir_recursive(OUT_DIR)   -- not os.execute: that spawns cmd and can stall the game thread
    S.gen = (S.gen or 0) + 1
    S.site = nil
    emit('start', {world_loaded = dfhack.isWorldLoaded(), map_loaded = dfhack.isMapLoaded()})
    tick(S.gen)
    print('dfai-watchme: recording -> ' .. out_path())
end

if dfhack_flags and dfhack_flags.module then return end

local args = {...}
local cmd = args[1] or 'status'
if cmd == 'start' then start()
elseif cmd == 'stop' then S.gen = (S.gen or 0) + 1 emit('stop') print('dfai-watchme: stopped')
elseif cmd == 'mark' then table.remove(args, 1) emit('mark', {note = table.concat(args, ' ')}) print('marked')
elseif cmd == 'status' then
    print(('dfai-watchme: gen=%s last beat %ss ago, errors=%s, WRITE FAILURES=%s, out=%s'):format(tostring(S.gen),
        S.beat and (os.time() - S.beat) or '-', tostring(S.errs or 0), tostring(S.werr or 0), out_path()))
else print('usage: dfai-watchme start|stop|status|mark <note>') end
