-- dfai-fort-health: a daily scrub for the fort-level problems a new world/new
-- fort turned up (user: "this new world new fort has brought up a bunch of
-- bugs. better scrub everything for things like this"). Each check fixes what
-- it safely can and says what it saw; `dfai-fort-health` prints the last
-- report (the desk shows it).
--   1. stone: if every stone is "economic" (Hammerfaiths started that way),
--      masons have nothing to carve - reset to ores, flux, coal and clays
--   2. fertilizer: farm plots asking for potash the fort hasn't got post a
--      job per tile that's cancelled at once (177 of them) - fertilize only
--      as many plots as the free potash covers (sole owner of the flag)
--   3. coffins: unburied citizens (ghosts!) vs empty coffins - order more
--   4. memorial slabs stuck: EngraveSlab jobs that never get posted
--   5. the army: soldiers vs citizens, unarmed soldiers, hungry squads
--   6. labor: idle dwarves next to unworked workshop jobs
--   7. construction jobs DF suspended that no tool will ever unsuspend
--   dfai-fort-health start | now | status
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-fort-health'
H = rawget(_G, 'dfai_fort_health') or {report = {}}
rawset(_G, 'dfai_fort_health', H)

local function citizens() return dfhack.units.getCitizens(true) end

local function check_stone(out)
    local e = df.global.plotinfo.economic_stone
    local all = df.global.world.raws.inorganics.all
    local on, stone = 0, 0
    for i, m in ipairs(all) do
        if m.flags.SEDIMENTARY or m.flags.IGNEOUS_INTRUSIVE or m.flags.IGNEOUS_EXTRUSIVE or m.flags.METAMORPHIC then
            stone = stone + 1
            if e[i] ~= 0 then on = on + 1 end
        end
    end
    if stone > 0 and on >= stone * 0.9 then
        local n = 0
        for i, m in ipairs(all) do
            local econ = #m.metal_ore.mat_index > 0 or #m.thread_metal.mat_index > 0
            for _, rc in ipairs(m.material.reaction_class) do
                local r = rc.value
                if r == 'FLUX' or r == 'COAL' or r == 'GYPSUM' or r == 'KAOLINITE' then econ = true end
            end
            e[i] = econ and 1 or 0
            if econ then n = n + 1 end
        end
        out[#out + 1] = ('stone: every stone was reserved ("economic"), masons had nothing to use - reset, %d kinds reserved'):format(n)
    else
        out[#out + 1] = ('stone: ok (%d of %d stone kinds reserved)'):format(on, stone)
    end
end

-- free potash: not forbidden, dumped, a trader's or already in a job
local function potash()
    local n, held = 0, 0
    for _, i in ipairs(df.global.world.items.other.BAR) do
        if dfhack.matinfo.decode(i):toString():find('potash') then
            if i.flags.in_job then
                held = held + i.stack_size
            elseif not i.flags.forbid and not i.flags.dump and not i.flags.trader then
                n = n + i.stack_size
            end
        end
    end
    return n, held
end

-- Fertilizer budget (sole owner of farm_flags.seasonal_fertilize; df-ai's
-- Stocks::farmplot only switches it OFF below 5 free potash). A plot takes
-- floor(tiles/4)+1 potash (wiki Farming; DF's max_fertilization) and posts a
-- job for every missing unit: switching EVERY plot on whenever 5 potash
-- turned up made 75 of 76 plots' farmers cancel "Fertilize field: Needs
-- potash" (394 in 40000 gamelog lines, bursts of 52-182). Now plots are
-- switched on only while the potash covers their missing units: plots
-- already on keep their place first (no flipping), then the cheapest.
local function check_fertilizer(out)
    local free, held = potash()
    local budget = free + held
    local plots, jobs = {}, {}
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j.job_type == df.job_type.FertilizeField then
            local b = dfhack.job.getHolder(j)
            if b then jobs[b.id] = jobs[b.id] or {} table.insert(jobs[b.id], j) end
        end
        l = l.next
    end
    for _, b in ipairs(df.global.world.buildings.other.FARM_PLOT) do
        local need = math.max(0, (b.max_fertilization or 0) - (b.current_fertilization or 0))
        plots[#plots + 1] = {b = b, need = need, on = b.farm_flags.seasonal_fertilize}
    end
    table.sort(plots, function(a, c)
        if a.on ~= c.on then return a.on end
        if a.need ~= c.need then return a.need < c.need end
        return a.b.id < c.b.id
    end)
    local changed, removed, on, short = 0, 0, 0, 0
    for _, p in ipairs(plots) do
        local want = false
        if free >= 5 and p.need > 0 and p.need <= budget then
            want = true
            budget = budget - p.need
        elseif p.need > 0 then
            short = short + 1
        end
        if p.b.farm_flags.seasonal_fertilize ~= want then
            p.b.farm_flags.seasonal_fertilize = want
            changed = changed + 1
        end
        if want then
            on = on + 1
        else
            for _, j in ipairs(jobs[p.b.id] or {}) do
                if not dfhack.job.getWorker(j) and dfhack.job.removeJob(j) then removed = removed + 1 end
            end
        end
    end
    out[#out + 1] = ('fertilizer: %d free potash; %d plot(s) fertilizing, %d waiting for potash%s%s'):format(free, on, short,
        changed > 0 and (' (%d plots switched)'):format(changed) or '', removed > 0 and (', %d dead-end fertilize jobs cleared'):format(removed) or '')
end

-- a dead dwarf who belonged to this fort (site government member)
local function was_ours(u)
    if not u or not dfhack.units.isDwarf(u) or u.civ_id ~= df.global.plotinfo.civ_id then return false end
    local hf = df.historical_figure.find(u.hist_figure_id)
    if not hf then return false end
    for _, l in ipairs(hf.entity_links) do
        if l.entity_id == df.global.plotinfo.group_id then return true end
    end
    return false
end
local function check_coffins(out)
    -- one per dead fort dwarf whose body (or what's left of it) isn't in a
    -- coffin AND can be carried to one (fort walk group): bodies under water,
    -- on ledges or at the pit bottom never fill a coffin, and each coffin
    -- costs a stone boulder (run 277: 46 "unburied", all out of reach)
    local fg
    do
        local c = dfhack.units.getCitizens(true)[1]
        fg = c and dfhack.maps.getWalkableGroup(c.pos)
    end
    local seen, unburied, out_of_reach = {}, 0, 0
    for _, i in ipairs(df.global.world.items.other.ANY_CORPSE) do
        local uid = i.unit_id
        if uid and uid ~= -1 and not seen[uid] then
            local u = df.unit.find(uid)
            if u and dfhack.units.isDead(u) and was_ours(u) then
                seen[uid] = true
                local b = dfhack.items.getHolderBuilding(i)
                if not b or b:getType() ~= df.building_type.Coffin then
                    local x, y, z = dfhack.items.getPosition(i)
                    if x and fg and dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) == fg then
                        unburied = unburied + 1
                    else
                        out_of_reach = out_of_reach + 1
                    end
                end
            end
        end
    end
    -- empty = BUILT coffins with nothing in them (a planned coffin site still
    -- waiting for its coffin is not one)
    local empty = 0
    for _, b in ipairs(df.global.world.buildings.other.COFFIN) do
        if b:getBuildStage() >= b:getMaxBuildStage() and #b.contained_items <= 1 then empty = empty + 1 end
    end
    local loose = 0
    for _, i in ipairs(df.global.world.items.other.COFFIN) do if not i.flags.in_building and not i.flags.forbid then loose = loose + 1 end end
    local ordered, orders = 0, {}
    for _, mo in ipairs(df.global.world.manager_orders.all) do
        if mo.job_type == df.job_type.ConstructCoffin then ordered = ordered + mo.amount_left orders[#orders + 1] = mo end
    end
    -- at most 10 coffins on order at a time
    local short = math.min(unburied + 2 - empty - loose, 10) - ordered
    if short > 0 then
        dfhack.run_command_silent('workorder', ('{"job":"ConstructCoffin","amount_total":%d,"material":"INORGANIC"}'):format(short))
    end
    local ghosts = 0
    for _, u in ipairs(df.global.world.units.active) do if dfhack.units.isGhost(u) then ghosts = ghosts + 1 end end   -- ghosts count as dead
    out[#out + 1] = ('coffins: %d fort dwarves unburied in reach (%d out of reach), %d ghosts; %d empty coffins, %d made, %d on order%s'):format(unburied, out_of_reach, ghosts, empty, loose, ordered,
        short > 0 and (' - ordered %d more'):format(short) or '')
end

local function posted_ids()
    local p = {}
    for _, x in ipairs(df.global.world.jobs.postings) do if not x.flags.dead and x.job then p[x.job.id] = true end end
    return p
end
local function check_workshops(out)
    local idle = 0
    for _, u in ipairs(citizens()) do
        if not u.job.current_job and u.military.squad_id == -1 and dfhack.units.isAdult(u) then idle = idle + 1 end
    end
    local queued, worked, front_unposted = 0, 0, {}
    local posted = posted_ids()
    for _, b in ipairs(df.global.world.buildings.all) do
        local t = b:getType()
        if (t == df.building_type.Workshop or t == df.building_type.Furnace) and #b.jobs > 0 then
            for _, j in ipairs(b.jobs) do
                queued = queued + 1
                if dfhack.job.getWorker(j) then worked = worked + 1 end
            end
            local j = b.jobs[0]
            if not dfhack.job.getWorker(j) and not posted[j.id] and not j.flags.suspend then
                local k = df.job_type[j.job_type]
                front_unposted[k] = (front_unposted[k] or 0) + 1
            end
        end
    end
    local fu = {}
    for k, n in pairs(front_unposted) do fu[#fu + 1] = ('%s x%d'):format(k, n) end
    out[#out + 1] = ('workshops: %d jobs queued, %d being worked, %d idle civilians%s'):format(queued, worked, idle,
        #fu > 0 and ('; front jobs waiting on materials: ' .. table.concat(fu, ', ')) or '')
end

-- Work orders that "have not moved in 10 days" with stone, leather and cloth
-- in stock: Cloisterbolt (170) had 40 clothier jobs and one clothesmaker,
-- 24 mason jobs and six masons who were all hauling. Legacy autolabor keeps
-- a labor at its minimum however long the queue, so when a workshop labor's
-- unworked jobs pile past 4 per worker, its minimum goes up by 2 (at most a
-- tenth of the fort); it drops back to the old minimum once the queue clears.
local QUEUE_LABORS = {Masons = 'MASON', Clothiers = 'CLOTHESMAKER', Leatherworks = 'LEATHER', Loom = 'WEAVER', Carpenters = 'CARPENTER'}
local function autolabor_minmax(labor, list)
    local mn, mx = list:match('\n' .. labor .. ':%s+minimum (%d+), maximum (%d+)')
    return tonumber(mn), tonumber(mx)
end
local function check_labor_queues(out)
    local ok, list = pcall(dfhack.run_command_silent, 'autolabor', 'list')
    if not ok or type(list) ~= 'string' or not list:find('minimum') then return end
    list = '\n' .. list
    local jobs = {}
    for _, b in ipairs(df.global.world.buildings.other.WORKSHOP_ANY) do
        local lab = QUEUE_LABORS[df.workshop_type[b.type]]
        if lab then
            for _, j in ipairs(b.jobs) do
                if not dfhack.job.getWorker(j) and not j.flags.suspend then jobs[lab] = (jobs[lab] or 0) + 1 end
            end
        end
    end
    local cit = citizens()
    local cap = math.max(2, #cit // 10)
    -- the old minimums are kept with the fort (autolabor's own settings are)
    H.labor_base = dfhack.persistent.getSiteData('dfai-fort-health-labor', {})
    local parts = {}
    for _, lab in pairs(QUEUE_LABORS) do
        local mn, mx = autolabor_minmax(lab, list)
        if mn then
            local workers = 0
            for _, u in ipairs(cit) do
                if u.status.labors[lab] and u.military.squad_id == -1 then workers = workers + 1 end
            end
            local j = jobs[lab] or 0
            local base = H.labor_base[lab]
            if j > 4 * math.max(workers, 1) and mn < cap then
                H.labor_base[lab] = base or mn
                local new = math.min(cap, mn + 2)
                dfhack.run_command_silent('autolabor', lab, tostring(new), tostring(math.max(mx or new, new)))
                parts[#parts + 1] = ('%s %d jobs for %d: minimum %d -> %d'):format(lab:lower(), j, workers, mn, new)
            elseif base and j <= workers and mn > base then
                dfhack.run_command_silent('autolabor', lab, tostring(base), tostring(mx or base))
                H.labor_base[lab] = nil
                parts[#parts + 1] = ('%s queue clear: minimum back to %d'):format(lab:lower(), base)
            elseif j > 0 then
                parts[#parts + 1] = ('%s %d jobs for %d'):format(lab:lower(), j, workers)
            end
        end
    end
    dfhack.persistent.saveSiteData('dfai-fort-health-labor', H.labor_base)
    if #parts > 0 then out[#out + 1] = 'workshop labor: ' .. table.concat(parts, '; ') end
end

local function check_army(out)
    local c = citizens()
    local sol, hungry, unarmed = 0, 0, 0
    for _, u in ipairs(c) do
        if u.military.squad_id ~= -1 then
            sol = sol + 1
            if u.counters2.hunger_timer > 50000 or u.counters2.thirst_timer > 30000 then hungry = hungry + 1 end
            local armed = false
            for _, it in ipairs(u.inventory) do if it.mode == 1 then armed = true end end
            if not armed then unarmed = unarmed + 1 end
        end
    end
    out[#out + 1] = ('army: %d soldiers of %d citizens; %d hungry or thirsty; %d not holding a weapon right now'):format(sol, #c, hungry, unarmed)
end

-- 7. stockpiles nobody can walk to: Twistgravel logged ~140,000 "Store item
-- in bin: Drop-off inaccessible" cancellations - haulers spent their days
-- walking to a pile they couldn't reach, the brewing stalled and most of the
-- fort died of thirst. A pile no citizen can reach is set to take nothing
-- (it's left in place; reachable again -> its settings are put back).
local function check_stockpiles(out)
    local from
    for _, u in ipairs(citizens()) do
        if dfhack.units.isActive(u) and not dfhack.units.isDead(u) then from = u.pos break end
    end
    if not from then return end
    local s = dfhack.persistent.getSiteData(KEY .. '-piles', {closed = {}})
    local shut, reopened = 0, 0
    for _, b in ipairs(df.global.world.buildings.other.STOCKPILE) do
        local reach = false
        for x = b.x1, b.x2 do
            for y = b.y1, b.y2 do
                if dfhack.buildings.containsTile(b, x, y) and dfhack.maps.canWalkBetween(from, xyz2pos(x, y, b.z)) then reach = true break end
            end
            if reach then break end
        end
        local key = tostring(b.id)
        if not reach and not s.closed[key] then
            s.closed[key] = b.settings.flags.whole
            b.settings.flags.whole = 0
            shut = shut + 1
        elseif reach and s.closed[key] then
            b.settings.flags.whole = s.closed[key]
            s.closed[key] = nil
            reopened = reopened + 1
        end
    end
    local closed = 0
    for k in pairs(s.closed) do if df.building.find(tonumber(k)) then closed = closed + 1 else s.closed[k] = nil end end
    dfhack.persistent.saveSiteData(KEY .. '-piles', s)
    out[#out + 1] = ('stockpiles: %d out of reach and closed%s%s'):format(closed, shut > 0 and (' (%d just now)'):format(shut) or '',
        reopened > 0 and ('; %d reachable again, reopened'):format(reopened) or '')
end

-- 8. drink: thirst killed 29 at Twistgravel - say so early, and push brewing
local function check_drink(out)
    local drinks = 0
    for _, i in ipairs(df.global.world.items.other.DRINK) do
        if not i.flags.forbid and not i.flags.rotten and not i.flags.trader then drinks = drinks + i.stack_size end
    end
    local pop = #citizens()
    local wells = 0
    for _, b in ipairs(df.global.world.buildings.other.WELL or {}) do if b:getBuildStage() >= b:getMaxBuildStage() then wells = wells + 1 end end
    local thirsty = 0
    for _, u in ipairs(citizens()) do if u.counters2.thirst_timer > 30000 then thirsty = thirsty + 1 end end
    local note = ''
    if pop > 0 and drinks < pop * 5 then
        local brew = 0
        for _, mo in ipairs(df.global.world.manager_orders.all) do
            if mo.job_type == df.job_type.BrewDrinkPlant or mo.job_type == df.job_type.BrewDrinkFruit then brew = brew + mo.amount_left end
        end
        if brew < 10 then
            dfhack.run_command_silent('workorder', '{"job":"BrewDrinkPlant","amount_total":10}')
            note = ' - LOW: ordered 10 more brews'
        else
            note = ' - LOW'
        end
    end
    -- a well over less than 3/7 water is dry (dfai-hospital-water.well_water)
    local dry = 0
    pcall(function() dry = #reqscript('dfai-hospital-water').dry_wells() end)
    out[#out + 1] = ('drink: %d drinks for %d citizens, %d wells%s, %d thirsty%s'):format(drinks, pop, wells,
        dry > 0 and (' (%d dry)'):format(dry) or '', thirsty, note)
end

-- Stuck caravans (user: "stuck on 12 population because of a stuck merchant
-- caravan"): a caravan whose time is up ("Leaving", 0 left) but whose
-- merchants stand idle on the map for days holds up the next caravans and
-- the migrant waves. After STUCK_DAYS of that they're sent home, as
-- fix/stuck-merchants does (it only catches off-map ones; these are on it).
local STUCK_DAYS = 5
local function check_caravans(out)
    local leaving = false
    for _, c in ipairs(df.global.plotinfo.caravans) do
        if c.trade_state == df.caravan_state.T_trade_state.Leaving and c.time_remaining <= 0 then leaving = true end
    end
    local idle = {}
    for _, u in ipairs(df.global.world.units.active) do
        if u.flags1.merchant and not u.flags1.left and not dfhack.units.isDead(u) and dfhack.units.isActive(u) and not u.job.current_job then
            idle[#idle + 1] = u
        end
    end
    if not leaving or #idle == 0 then H.stuck_days = 0 return end
    H.stuck_days = (H.stuck_days or 0) + 1
    if H.stuck_days < STUCK_DAYS then
        out[#out + 1] = ('caravan: %d merchants idle after leaving time, %d of %d days before they are sent home'):format(#idle, H.stuck_days, STUCK_DAYS)
        return
    end
    for _, u in ipairs(idle) do u.flags1.left = true end
    H.stuck_days = 0
    out[#out + 1] = ('caravan: %d stuck merchants and animals sent home'):format(#idle)
    dfhack.gui.showAnnouncement('The stuck merchants have finally found the road home.', COLOR_YELLOW, false)
end

-- Water (Fortresstome: 10 dwarves died of thirst beside 20,000 drinks - the
-- wounded in bed get WATER, never booze - while a cavern full of water sat
-- open below): in this version dwarves only fetch water from a Water Source
-- zone. When they keep cancelling "No water source", find visible water whose
-- shore a citizen can walk to (surface or caverns, sampled) and zone it.
local function check_water(out)
    local okp, pri = pcall(reqscript, 'dfai-priorities')
    if not (okp and pri.no_water()) then
        out[#out + 1] = 'water: dwarves are finding water'
        return
    end
    if H.water_zone and df.building.find(H.water_zone) then
        out[#out + 1] = 'water: still "No water source" though a water zone exists (just made, or its shore is cut off)'
        return
    end
    -- a well we ordered over water: give it time to be built
    for _, w in ipairs(df.global.world.buildings.other.WELL) do
        if H.water_well == w.id then
            out[#out + 1] = (w:getBuildStage() >= w:getMaxBuildStage()) and 'water: the new well over the water is built; waiting for the dwarves to use it'
                or ('water: a well over the cavern water is being built at %d,%d level %d'):format(w.x1, w.y1, w.z)
            return
        end
    end
    local cit = citizens()[1]
    if not cit then return end
    local okS, S = pcall(reqscript, 'dfai-surface')
    local e = okS and S.entrance() or {x = cit.pos.x, y = cit.pos.y, z = cit.pos.z}
    local mx, my, mz = dfhack.maps.getTileSize()
    local best, well
    local cg = dfhack.maps.getWalkableGroup(cit.pos)
    local okP, PLAN = pcall(reqscript, 'dfai-plan')
    -- dfai-wellshaft's sealed tank is its own (run 393: a well was put in it)
    local okB, SBOX = pcall(function() return reqscript('dfai-wellshaft').sump_box() end)
    if not okB then SBOX = nil end
    for z = math.min(mz - 1, e.z + 10), math.max(0, e.z - 90), -1 do
        for x = 1, mx - 2, 3 do
            for y = 1, my - 2, 3 do
                local f = dfhack.maps.getTileFlags(x, y, z)
                -- not df-ai's own water (aqueduct, cistern) nor a flooded room: a
                -- water zone or well there sends drinkers into a drowning hall (Q9)
                if f and not f.hidden and f.flow_size >= 4 and not f.liquid_type
                    and not (SBOX and x >= SBOX.x1 - 1 and x <= SBOX.x2 + 1 and y >= SBOX.y1 - 1 and y <= SBOX.y2 + 1
                        and z >= SBOX.z1 and z <= SBOX.z2)
                    and not (okP and PLAN.planned_room_at(x, y, x, y, z)) then
                    -- a shore tile beside it that a citizen can reach
                    local d = math.abs(x - e.x) + math.abs(y - e.y) + 3 * math.abs(z - e.z)
                    for dx = -1, 1 do for dy = -1, 1 do
                        local sx, sy = x + dx, y + dy
                        local sf = dfhack.maps.getTileFlags(sx, sy, z)
                        if sf and sf.flow_size <= 2 and dfhack.maps.getWalkableGroup(xyz2pos(sx, sy, z)) == cg then
                            if not best or d < best.d then best = {x = x, y = y, z = z, d = d} end
                        end
                    end end
                    -- no shore (a lake down in a hollow): a well over it, on
                    -- open space 1-4 levels up beside ground the fort walks
                    -- (Fortresstome's cavern lake lay 2 levels below its floor)
                    -- never over df-ai's own aqueduct or cistern: river-fed, under
                    -- pressure, it rises through the well (dfai-wellshaft, Q9)
                    if not best and (not well or d < well.d) and not (okP and PLAN.planned_column(x, y, z, z + 4)) then
                        for zq = z + 1, z + 4 do
                            local a = df.tiletype.attrs[dfhack.maps.getTileType(x, y, zq)]
                            if not a or a.shape ~= df.tiletype_shape.EMPTY then break end
                            if not dfhack.buildings.findAtTile(xyz2pos(x, y, zq)) then
                                local adj = false
                                for ax = -1, 1 do for ay = -1, 1 do
                                    if (ax ~= 0 or ay ~= 0) and dfhack.maps.getWalkableGroup(xyz2pos(x + ax, y + ay, zq)) == cg then adj = true end
                                end end
                                if adj then well = {x = x, y = y, z = zq, d = d} break end
                            end
                        end
                    end
                end
            end
        end
    end
    if not best and well then
        -- a well needs a rope or chain (and a bucket): with none, the order is
        -- silently cancelled (Fortresstome: two wells lost, no rope anywhere,
        -- the only rope order stuck behind 39 clothing jobs). Get one first,
        -- at the front of the queue.
        local ropes = 0
        for _, i in ipairs(df.global.world.items.other.CHAIN) do
            if not (i.flags.forbid or i.flags.in_job or i.flags.in_building or i.flags.trader) then ropes = ropes + 1 end
        end
        if ropes == 0 then
            local queued = false
            for _, mo in ipairs(df.global.world.manager_orders.all) do
                if mo.job_type == df.job_type.MakeChain and mo.amount_left > 0 then queued = true end
            end
            if not queued then
                local cloth = 0
                for _, i in ipairs(df.global.world.items.other.CLOTH) do if not (i.flags.forbid or i.flags.in_job) then cloth = cloth + 1 end end
                dfhack.run_command_silent('workorder', cloth > 0 and '{"job":"MakeChain","material_category":["cloth"],"amount_total":2}'
                    or '{"job":"MakeChain","material_category":["metal"],"amount_total":2}')
            end
            local l = df.global.world.jobs.list.next
            while l do
                local j = l.item
                if j and j.job_type == df.job_type.MakeChain then j.flags.do_now = true j.flags.suspend = false end
                l = l.next
            end
            out[#out + 1] = 'water: a well over the cavern water needs a rope first - rope ordered, at the front of the queue'
            return
        end
        local ok, w = pcall(dfhack.buildings.constructBuilding, {type = df.building_type.Well, pos = xyz2pos(well.x, well.y, well.z)})
        if ok and w then
            H.water_well = w.id
            dfhack.gui.showAnnouncement('Water below! A well is being built over it.', COLOR_LIGHTCYAN, true)
        end
        out[#out + 1] = ('water: no shore anyone can reach - %s a well over the water at %d,%d level %d'):format(ok and w and 'ordered' or 'FAILED to order', well.x, well.y, well.z)
        return
    end
    if not best then
        out[#out + 1] = 'water: NONE reachable anywhere - dig to the caverns (dfai-cavern-seal asks df-ai)'
        return
    end
    local dir = dfhack.getDFPath() .. '/dfhack-config/blueprints/dfai-gen'
    dfhack.filesystem.mkdir_recursive(dir)
    local f = io.open(dir .. '/watersource.csv', 'w') f:write('#zone label(water)\nw(3x3){name="Fresh Water"}\n') f:close()
    dfhack.run_command_silent('quickfort', 'run', 'dfai-gen/watersource.csv', '-c', ('%d,%d,%d'):format(best.x - 1, best.y - 1, best.z))
    for _, zn in ipairs(df.global.world.buildings.other.ACTIVITY_ZONE) do
        if zn.type == df.civzone_type.WaterSource and zn.z == best.z and zn.x1 <= best.x and zn.x2 >= best.x and zn.y1 <= best.y and zn.y2 >= best.y then
            zn.spec_sub_flag.active = true
            H.water_zone = zn.id
        end
    end
    out[#out + 1] = ('water: none was zoned - made a Water Source at %d,%d level %d%s'):format(best.x, best.y, best.z, H.water_zone and '' or ' (FAILED)')
    if H.water_zone then dfhack.gui.showAnnouncement('Fresh water found! The dwarves may fetch it from the new water source.', COLOR_LIGHTCYAN, true) end
end

-- Construction jobs that DF suspended (a creature interrupted the builder,
-- run 76: the pit's floor sat suspended for a third of a game year after two
-- "Interrupted by a agitated raven" cancels) and that nobody will ever
-- unsuspend. A building placed with dfhack.buildings.constructBuilding and no
-- items keeps mat_type -1, which DFHack's suspendmanager reads as "Managed by
-- buildingplan" (an external reason: it never unsuspends those), and
-- buildingplan doesn't own it either. Every script of ours that places
-- buildings that way hits this. Unsuspend them here, with suspendmanager's
-- own water rule, never a job the yard watch holds, and at most 3 tries per
-- job (a job DF keeps suspending is reported, not fought).
local function yard_held()
    local ok, s = pcall(dfhack.persistent.getSiteData, 'dfai-yardwatch', {})
    return ok and type(s) == 'table' and s.held or {}
end
local function check_suspended_builds(out)
    local okbp, bp = pcall(require, 'plugins.buildingplan')
    local held = yard_held()
    H.unsusp = H.unsusp or {}
    local seen, freed, gave_up, wet = {}, 0, 0, 0
    local l = df.global.world.jobs.list.next
    while l do
        local j = l.item
        if j and j.job_type == df.job_type.ConstructBuilding and j.flags.suspend then
            local b = dfhack.job.getHolder(j)
            local planned = okbp and b and bp.isPlannedBuilding and bp.isPlannedBuilding(b)
            if b and b.mat_type == -1 and not planned and not held[tostring(j.id)] then
                local key = tostring(j.id)
                seen[key] = true
                local d = dfhack.maps.getTileFlags(j.pos)
                local r = H.unsusp[key] or {n = 0}
                if d and d.flow_size > 1 then
                    wet = wet + 1
                elseif r.n >= 3 then
                    gave_up = gave_up + 1
                else
                    j.flags.suspend = false
                    r.n, r.at = r.n + 1, df.global.cur_year_tick
                    freed = freed + 1
                end
                H.unsusp[key] = r
            end
        end
        l = l.next
    end
    -- forget jobs that finished or went away (the table only holds live ones)
    local live = {}
    l = df.global.world.jobs.list.next
    while l do if l.item then live[tostring(l.item.id)] = true end l = l.next end
    for k in pairs(H.unsusp) do if not live[k] then H.unsusp[k] = nil end end
    H.unsusp_total = (H.unsusp_total or 0) + freed
    if H.unsusp_total + gave_up + wet > 0 then
        out[#out + 1] = ('suspended builds: %d resumed (%d so far)%s%s'):format(freed, H.unsusp_total,
            gave_up > 0 and (', %d left suspended after 3 tries'):format(gave_up) or '',
            wet > 0 and (', %d under water'):format(wet) or '')
    end
end

-- Seed reserve (sole owner of DFHack seedwatch's targets). seedwatch keeps
-- a crop's seeds and plants out of the kitchen only below its target (default
-- 30, cooking allowed again above target + 20), but cooking destroys seeds
-- and df-ai lays out dozens of plots: Chantedink 276 had 74 underground plots
-- (~660 tiles) on 25-50 seeds per underground crop, 47-67 of 76 plots fallow
-- per season ("no free seeds" every game month) while the cooks put 68
-- underground seeds into 803 meals. Each crop a plot may grow gets a target
-- of its share of those plots' tiles (30..200); surface crops in use get
-- their own tile count. With meals short (< 3 per citizen) every target goes
-- back to 30, so seeds stay cookable when food matters more.
local SEED_MIN, SEED_MAX = 30, 200
-- dye plants (dimple cup: mills to dye, no drink, nothing edible) stay at the
-- default: df-ai grows them only while dye is short, and protecting them once
-- filled every food pile with dimple cups (FIX_PLAN, run 173)
local function dye_only(p)
    if p.flags.DRINK or not p.flags.MILL then return false end
    local m = dfhack.matinfo.decode(p.material_defs.type.mill, p.material_defs.idx.mill)
    return not (m and m.material and (m.material.flags.EDIBLE_RAW or m.material.flags.EDIBLE_COOKED))
end
local function check_seeds(out)
    local ok_sw, swout = pcall(dfhack.run_command_silent, 'seedwatch')
    if not ok_sw or not tostring(swout):find('is enabled') then
        out[#out + 1] = 'seeds: seedwatch is off, targets left alone'
        return
    end
    local raws = df.global.world.raws.plants.all
    local ug_tiles, surf = 0, {}
    for _, b in ipairs(df.global.world.buildings.other.FARM_PLOT) do
        local area = (b.x2 - b.x1 + 1) * (b.y2 - b.y1 + 1)
        local d = dfhack.maps.getTileFlags(xyz2pos(b.centerx, b.centery, b.z))
        if d and d.subterranean then
            ug_tiles = ug_tiles + area
        else
            for s = 0, 3 do
                local p = b.plant_id[s]
                if p >= 0 then surf[p] = math.max(surf[p] or 0, area) end
            end
        end
    end
    local want = {}
    if ug_tiles > 0 then
        local ug = {}
        for i, p in ipairs(raws) do
            if p.flags.BIOME_SUBTERRANEAN_WATER and p.flags.SEED and not p.flags.TREE and not dye_only(p) then ug[#ug + 1] = i end
        end
        local share = #ug > 0 and math.ceil(ug_tiles / #ug) or 0
        for _, i in ipairs(ug) do want[i] = share end
    end
    for p, n in pairs(surf) do want[p] = math.max(want[p] or 0, n) end
    local meals = 0
    for _, f in ipairs(df.global.world.items.other.FOOD) do
        if not f.flags.rotten and not f.flags.forbid then meals = meals + f.stack_size end
    end
    local ncit = #citizens()
    local lean = meals < 3 * ncit
    H.seed_t = H.seed_t or {}
    local set, raised = 0, 0
    for p, n in pairs(want) do
        local t = lean and SEED_MIN or math.max(SEED_MIN, math.min(SEED_MAX, n))
        if t > SEED_MIN then raised = raised + 1 end
        if H.seed_t[p] ~= t then
            local ok = pcall(dfhack.run_command_silent, 'seedwatch', raws[p].id, tostring(t))
            if ok then H.seed_t[p] = t set = set + 1 end
        end
    end
    out[#out + 1] = ('seeds: %d underground plot tiles, %d crops watched above %d%s%s'):format(ug_tiles, raised, SEED_MIN,
        lean and (' (meals short: %d for %d, all at %d)'):format(meals, ncit, SEED_MIN) or '',
        set > 0 and (', %d target(s) set'):format(set) or '')
end

local CHECKS = {check_stone, check_fertilizer, check_seeds, check_coffins, check_workshops, check_labor_queues, check_army, check_stockpiles, check_drink, check_caravans, check_water, check_suspended_builds}
local function step()
    if not dfhack.isMapLoaded() or df.global.gamemode ~= df.game_mode.DWARF then return end
    local out = {}
    for _, f in ipairs(CHECKS) do
        local ok, e = pcall(f, out)
        if not ok then out[#out + 1] = 'error: ' .. tostring(e) end
    end
    H.report, H.at = out, df.global.cur_year_tick
end

function status() return 'fort health: ' .. (#H.report > 0 and table.concat(H.report, ' | ') or 'not checked yet') end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', function() local ok, e = pcall(step) if not ok then H.report = {'error: ' .. tostring(e)} end end)
    dfhack.timeout(1, 'ticks', step)
    print('fort health: checking daily')
elseif cmd == 'now' then
    dfhack.timeout(1, 'ticks', function() local ok, e = pcall(step) if not ok then H.report = {'error: ' .. tostring(e)} end end)
    print('fort health: checking on the next tick')
else
    print(status())
end
