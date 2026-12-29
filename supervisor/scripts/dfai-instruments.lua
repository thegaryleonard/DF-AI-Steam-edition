-- dfai-instruments: the Instrument Collection (user: "if you ever get musical
-- instruments in caravans or crafted, you can place them in the big taverns
-- and people will play them. collect them all for something special!").
--
-- Every civilization in the world has its own instruments (103 kinds in The
-- Enchanted Planes). The collection counts the kinds the fort owns - made here,
-- bought from caravans, or carried home from raids - by the people who
-- invented them. Once a game day:
--   * new kinds are announced (and noted for the Herald);
--   * the public tavern is asked to keep the whole collection on show (one of
--     each kind, more than df-ai's 5), the other taverns and temples keep 5;
--   * one work order at a time makes the next of our own people's kinds the
--     fort doesn't have yet (pieces and assembly are the game's business);
--   * a people's set complete = "a full orchestra"; the whole world's = the
--     Grand Concert, a 7-day holiday the Herald calls the event of the age.
--
--   dfai-instruments start | now | status | json
--@module = true

local repeatUtil = require('repeat-util')
local json = require('json')
local KEY = 'dfai-instruments'
local NOTIFY = (os.getenv('LOCALAPPDATA') or '') .. '/hermes/cache/dfai_notify.txt'

local function load() return dfhack.persistent.getSiteData(KEY, {kinds = {}, sets = {}, news = {}}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end
local function notify(msg) local f = io.open(NOTIFY, 'a') if f then f:write(msg .. '\n') f:close() end end
local function u8(s) return dfhack.df2utf(s or '') end

-- who invented a kind: its raw id is "ENT<entity id> IN.."
local function people_of(def)
    local id = tonumber((def.id or ''):match('^ENT(%d+)'))
    local e = id and df.historical_entity.find(id)
    return id, e
end
local function people_name(e)
    if not e then return 'a forgotten people' end
    local n = u8(dfhack.translation.translateName(e.name, true))
    local race = df.creature_raw.find(e.race)
    return n ~= '' and n or ((race and race.name[2] or 'unknown') .. ' civilization'), race and race.name[2] or ''
end
local KIND = {PLAY_KEYBOARD_INSTRUMENT = 'keyboard', PLAY_STRINGED_INSTRUMENT = 'strings', PLAY_WIND_INSTRUMENT = 'wind', PLAY_PERCUSSION_INSTRUMENT = 'percussion'}

-- the collection right now
function census()
    local defs = df.global.world.raws.itemdefs.instruments
    local owned, count = {}, {}
    for _, it in ipairs(df.global.world.items.other.INSTRUMENT) do
        if not it.flags.trader and not it.flags.garbage_collect then
            local st = it:getSubtype()
            owned[st] = true
            count[st] = (count[st] or 0) + 1
        end
    end
    local peoples, order = {}, {}
    for _, d in ipairs(defs) do
        local id, e = people_of(d)
        local key = tostring(id or '?')
        if not peoples[key] then
            local name, race = people_name(e)
            peoples[key] = {id = id, name = name, race = race, total = 0, have = 0, kinds = {}, ours = e and e.id == df.global.plotinfo.civ_id}
            order[#order + 1] = key
        end
        local p = peoples[key]
        p.total = p.total + 1
        local st = d.subtype
        if owned[st] then p.have = p.have + 1 end
        p.kinds[#p.kinds + 1] = {name = u8(d.name), kind = KIND[df.job_skill[d.music_skill]] or 'instrument', have = owned[st] and true or false, n = count[st] or 0, st = st}
    end
    local have, total = 0, #defs
    for _ in pairs(owned) do have = have + 1 end
    local out = {have = have, total = total, peoples = {}}
    for _, k in ipairs(order) do out.peoples[#out.peoples + 1] = peoples[k] end
    table.sort(out.peoples, function(a, b) if a.ours ~= b.ours then return a.ours end return a.have / a.total > b.have / b.total end)
    return out
end

-- the public tavern shows the collection, the rest keep 5
local function display(have)
    local site = dfhack.world.getCurrentSite()
    local pub
    for _, loc in ipairs(site and site.buildings or {}) do
        if df.abstract_building_inn_tavernst:is_instance(loc) and not loc.flags.DOES_NOT_EXIST and (not pub or loc.id < pub.id) then pub = loc end
    end
    if pub then
        local want = math.max(5, math.min(have, 60))
        if pub.contents.desired_instruments ~= want then
            pub.contents.desired_instruments = want
            pub.contents.need_more.instruments = true
        end
        return u8(dfhack.translation.translateName(pub.name, true)), pub.contents.count_instruments
    end
end

-- one instrument at a time for the next kind our own people know how to make,
-- through DFHack's "instruments order" (every piece, then the assembly)
--
-- Some pieces need a raw the fort may never get: sand (a glass case:
-- reagent flags3.sand) or clay (a BOULDER with reaction product FIRED_MAT).
-- The Chantedink order for a lashed case cancelled "Needs sand-containing
-- item" ~70 times per 6000 gamelog lines and held the whole collection on
-- that one kind. So: kinds with such a piece are skipped while the fort has
-- none of that raw, and an order already placed for such a piece gets a
-- manager-order item condition (the reagent, at least its quantity), so DF
-- itself holds it until the raw exists (no cancels, nothing erased) and it
-- resumes on its own.
local fired = {}
local function has_product(mi, prod)
    local key = mi .. ':' .. prod
    if fired[key] == nil then
        fired[key] = false
        local inorg = df.global.world.raws.inorganics.all[mi]
        for _, id in ipairs(inorg and inorg.material.reaction_product.id or {}) do
            if id.value == prod then fired[key] = true break end
        end
    end
    return fired[key]
end
function clay_ok(prod)
    if #df.global.world.buildings.other.ZONE_CLAY_COLLECTION > 0 then return true end
    for _, it in ipairs(df.global.world.items.other.BOULDER) do
        if it:getMaterial() == 0 and not it.flags.forbid and not it.flags.trader and has_product(it:getMaterialIndex(), prod) then return true end
    end
    return false
end
local function rare_reagent(rg)
    if not df.reaction_reagent_itemst:is_instance(rg) then return nil end
    if rg.flags3.sand then return 'sand' end
    if rg.item_type == df.item_type.BOULDER and rg.has_material_reaction_product ~= '' then return 'clay' end
    -- stone keyboards and other "non-economic hard stone" pieces: a fort
    -- whose only plain stone lies where nobody can walk (Faintbridges 177:
    -- 38 such boulders, all in the sealed pit pen and a closed pocket)
    -- cancelled "Make razes keyboard: Needs non-economic hard stone
    -- boulders" 28 times per 20000 gamelog lines (run 471). DF's own
    -- order conditions count unreachable boulders, so this one is a reach test.
    if rg.item_type == df.item_type.BOULDER and rg.flags2.non_economic then return 'stone' end
    -- drum heads and other leather pieces: a fort with no tanned hide (no
    -- slaughter yet) cancelled "Make <x> head: Needs tanned hide" ~190 times
    -- per 6000 gamelog lines (run 381), and the order held the collection
    if rg.item_type == df.item_type.SKIN_TANNED then return 'leather' end
    -- strings need COLLECTED thread of one fibre (rith strings: "collected
    -- silk thread", a whole 15000 unit): spider webs still hanging in the
    -- caverns are THREAD items too but don't count. Faintbridges cancelled
    -- "Make rith strings: Needs collected silk thread" 118 times per 20000
    -- gamelog lines with 103 webs and 0 collected silk (run 425)
    if rg.item_type == df.item_type.THREAD then
        if rg.flags2.silk then return 'silk' end
        if rg.flags2.yarn then return 'yarn' end
        if rg.flags2.plant then return 'plantthread' end
    end
end
local THREAD_FLAG = {silk = 'SILK', yarn = 'YARN', plantthread = 'THREAD_PLANT'}
function thread_ok(kind)
    local flag = THREAD_FLAG[kind]
    for _, it in ipairs(df.global.world.items.other.THREAD) do
        local f = it.flags
        if not f.spider_web and not f.forbid and not f.trader and not f.in_job and not f.garbage_collect and not f.dump
            and not f.construction and it.dimension >= 15000 then
            local mi = dfhack.matinfo.decode(it)
            if mi and mi.material.flags[flag] then return true end
        end
    end
    return false
end
function leather_ok()
    for _, it in ipairs(df.global.world.items.other.SKIN_TANNED) do
        local f = it.flags
        if not f.forbid and not f.trader and not f.in_job and not f.garbage_collect and not f.dump then return true end
    end
    return false
end
-- a free non-economic stone boulder some citizen can walk to (hard stone
-- when the reagent asks for it)
function stone_ok(hard)
    local eco = df.global.plotinfo.economic_stone
    local from
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isCitizen(u) and not dfhack.units.isDead(u) and not u.flags1.inactive and not u.flags1.caged then from = xyz2pos(dfhack.units.getPosition(u)) break end
    end
    if not from then return false end
    for _, it in ipairs(df.global.world.items.other.BOULDER) do
        local f = it.flags
        if it.mat_type == 0 and it.mat_index >= 0 and (eco[it.mat_index] or 0) == 0 and f.on_ground and not f.forbid and not f.trader
            and not f.in_job and not f.dump and not f.hidden and not f.garbage_collect and not f.construction then
            local inorg = df.global.world.raws.inorganics.all[it.mat_index]
            local m = inorg and inorg.material.flags
            if m and m.IS_STONE and (not hard or m.ITEMS_HARD) and dfhack.maps.canWalkBetween(from, xyz2pos(dfhack.items.getPosition(it))) then return true end
        end
    end
    return false
end
local function reagent_ok(rg, cache)
    local kind = rare_reagent(rg)
    if not kind then return true end
    local key = kind .. (rg.has_material_reaction_product or '') .. ((kind == 'stone' and rg.flags3.hard) and ':hard' or '')
    if cache[key] == nil then
        if kind == 'sand' then cache[key] = sand_ok()
        elseif kind == 'leather' then cache[key] = leather_ok()
        elseif kind == 'stone' then cache[key] = stone_ok(rg.flags3.hard)
        elseif THREAD_FLAG[kind] then cache[key] = thread_ok(kind)
        else cache[key] = clay_ok(rg.has_material_reaction_product) end
    end
    return cache[key]
end
local function piece_blocked(r, cache)
    for _, rg in ipairs(r.reagents) do
        if not reagent_ok(rg, cache) then return rg end
    end
end
local function reactions_of(d)
    local out = {}
    for _, r in ipairs(df.global.world.raws.reactions.reactions) do
        if r.code:find(d.id, 1, true) then out[#out + 1] = r end
    end
    return out
end
local function kind_blocked(d, cache)
    for _, r in ipairs(reactions_of(d)) do if piece_blocked(r, cache) then return true end end
    return false
end
function sand_ok()
    if #df.global.world.buildings.other.ZONE_SAND_COLLECTION > 0 then return true end
    for _, it in ipairs(df.global.world.items.other.POWDER_MISC) do
        if it:getMaterial() == 0 and not it.flags.forbid and not it.flags.trader then
            local inorg = df.global.world.raws.inorganics.all[it:getMaterialIndex()]
            if inorg and inorg.flags.SOIL_SAND then return true end
        end
    end
    return false
end
local function has_raw_condition(o)
    for _, c in ipairs(o.item_conditions) do if c.flags3.sand or c.has_material_reaction_product ~= '' or c.item_type == df.item_type.SKIN_TANNED or c.item_type == df.item_type.THREAD or (c.item_type == df.item_type.BOULDER and c.flags2.non_economic) then return true end end
    return false
end
-- the stone hold: DF counts every boulder on the map for a condition, the
-- ones nobody can reach too, so a held order's count is stamped above the
-- map's boulder total while no stone is in reach, and set back to 1 (met)
-- once some is. Returns 1 when the order was newly held.
local function hold_stone_order(o, rg, cache)
    local sc
    for _, c in ipairs(o.item_conditions) do
        if c.item_type == df.item_type.BOULDER and c.flags2.non_economic then sc = c break end
    end
    local blocked = not reagent_ok(rg, cache)
    local total = #df.global.world.items.other.BOULDER
    if blocked then
        if not sc then
            sc = df.manager_order_condition_item:new()
            sc.compare_type = df.logic_condition_type.AtLeast
            sc.item_type = df.item_type.BOULDER
            sc.flags2.non_economic = true
            if rg.flags3.hard then sc.flags3.hard = true end
            sc.min_dimension = -1
            sc.reaction_id = -1
            sc.compare_val = total + 500
            o.item_conditions:insert('#', sc)
            o.status.validated = false
            o.status.active = false
            return 1
        end
        -- mining adds boulders: restamp before the count can catch up
        local was_released = sc.compare_val <= 1
        if sc.compare_val <= total + 100 then
            sc.compare_val = total + 500
            o.status.validated = false
            o.status.active = false
        end
        return was_released and 1 or 0
    elseif sc and sc.compare_val ~= 1 then
        sc.compare_val = 1
        o.status.validated = false
        print(('[instruments] stone in reach again: released order %d'):format(o.id))
    end
    return 0
end
-- returns the number of orders newly held
local function hold_raw_orders(cache)
    local n = 0
    local byname = {}
    for _, r in ipairs(df.global.world.raws.reactions.reactions) do byname[r.code] = r end
    for _, o in ipairs(df.global.world.manager_orders.all) do
        local r = o.job_type == df.job_type.CustomReaction and o.amount_left > 0 and byname[o.reaction_name or '']
        local srg
        if r then for _, g in ipairs(r.reagents) do if rare_reagent(g) == 'stone' then srg = g break end end end
        local rg = r and not srg and piece_blocked(r, cache)
        local mine = false
        if srg or rg then
            for _, d in ipairs(df.global.world.raws.itemdefs.instruments) do
                if o.reaction_name:find(d.id, 1, true) then mine = true break end
            end
        end
        if srg and mine then
            n = n + hold_stone_order(o, srg, cache)
        elseif rg and mine and not has_raw_condition(o) then
                local c = df.manager_order_condition_item:new()
                c.compare_type = df.logic_condition_type.AtLeast
                c.compare_val = math.max(1, rg.quantity)
                c.item_type = rg.item_type
                if rg.flags3.sand then c.flags3.sand = true end
                if rg.item_type == df.item_type.THREAD then
                    -- one whole collected thread of the fibre (DF counts
                    -- items here, the reagent's 15000 is the thread's size)
                    c.compare_val = 1
                    c.flags1.collected = true
                    if rg.flags2.silk then c.flags2.silk = true end
                    if rg.flags2.yarn then c.flags2.yarn = true end
                    if rg.flags2.plant then c.flags2.plant = true end
                end
                if rg.has_material_reaction_product ~= '' then c.has_material_reaction_product = rg.has_material_reaction_product end
                c.min_dimension = -1
                c.reaction_id = -1
                o.item_conditions:insert('#', c)
                -- a validated order keeps posting jobs until DF re-checks it:
                -- send it back to the manager so the new condition counts
                o.status.validated = false
                o.status.active = false
                n = n + 1
        end
    end
    return n
end
local function pending_order(cache)
    local skip = {}
    for _, o in ipairs(df.global.world.manager_orders.all) do
        if o.job_type == df.job_type.CustomReaction and o.amount_left > 0 then
            local code = o.reaction_name or ''
            for _, d in ipairs(df.global.world.raws.itemdefs.instruments) do
                if d.source_enid == df.global.plotinfo.civ_id and code:find(d.id, 1, true) then
                    if skip[d.id] == nil then skip[d.id] = kind_blocked(d, cache) end
                    if not skip[d.id] then return u8(d.name) end
                end
            end
        end
    end
end
local function order_next(c)
    local cache = {}
    local busy = pending_order(cache)
    if busy then return busy end
    local owned = {}
    for _, p in ipairs(c.peoples) do for _, k in ipairs(p.kinds) do if k.have then owned[k.st] = true end end end
    for _, d in ipairs(df.global.world.raws.itemdefs.instruments) do
        if d.source_enid == df.global.plotinfo.civ_id and not owned[d.subtype] and not kind_blocked(d, cache) then
            local ok = pcall(dfhack.run_command_silent, 'instruments', 'order', dfhack.toSearchNormalized(d.name), '1', '-q')
            if ok and pending_order(cache) then return u8(d.name) end
        end
    end
end

-- big instruments (a third of all kinds: organs, drums...) are PLACED_AS_BUILDING:
-- like a weapon rack they're installed, not just stored (user: "some instruments
-- are installed like how weapons racks are installed"). Each loose one gets
-- built in the music hall (dfai-build 'music'), else in the public tavern,
-- on every third tile so the patrons can walk between them.
local function free_big_instruments()
    local out = {}
    for _, i in ipairs(df.global.world.items.other.INSTRUMENT) do
        local f = i.flags
        if i.subtype and i.subtype.flags.PLACED_AS_BUILDING and not dfhack.items.getHolderUnit(i)
            and not f.in_job and not f.trader and not f.construction and not f.removed and not f.garbage_collect
            and not f.hostile and not f.owned and not f.forbid then
            -- loose, or just made and still sitting in its workshop
            local r = dfhack.items.getGeneralRef(i, df.general_ref_type.BUILDING_HOLDER)
            local hb = r and df.building.find(r.building_id)
            if not hb or hb:getType() == df.building_type.Workshop or hb:getType() == df.building_type.Furnace then
                out[#out + 1] = i
            end
        end
    end
    return out
end
local function slots()
    local boxes = {}
    local okb, build = pcall(reqscript, 'dfai-build')
    local bs = dfhack.persistent.getSiteData('dfai-build', {built = {}})
    for _, r in ipairs(bs.built or {}) do
        if r.kind == 'music' then boxes[#boxes + 1] = {r.box[1], r.box[2], r.box[3], r.box[4], r.z} end
    end
    if #boxes == 0 and okb and build.public_tavern then
        local _, zones = build.public_tavern()
        for _, z in ipairs(zones or {}) do boxes[#boxes + 1] = {z.x1, z.y1, z.x2, z.y2, z.z} end
    end
    local out = {}
    for _, b in ipairs(boxes) do
        for x = b[1] + 1, b[3] - 1, 3 do for y = b[2] + 1, b[4] - 1, 3 do
            local p = xyz2pos(x, y, b[5])
            local tt = dfhack.maps.getTileType(p)
            local bld = dfhack.buildings.findAtTile(p)
            if tt and df.tiletype.attrs[tt].shape == df.tiletype_shape.FLOOR and not (bld and bld:getType() ~= df.building_type.Civzone
                and bld:getType() ~= df.building_type.Stockpile) and dfhack.maps.getTileFlags(p).flow_size == 0 then
                out[#out + 1] = p
            end
        end end
    end
    return out
end
function install()
    local items, places = free_big_instruments(), slots()
    local n = 0
    for i, it in ipairs(items) do
        local p = places[i]
        if not p then break end
        local b = dfhack.buildings.constructBuilding{type = df.building_type.Instrument, pos = p, items = {it}}
        if b then n = n + 1 end
    end
    return n, #items, #places
end

local function day()
    if not dfhack.isMapLoaded() then return end
    local s = load()
    local c = census()
    local first = next(s.kinds) == nil
    local new = {}
    for _, p in ipairs(c.peoples) do
        for _, k in ipairs(p.kinds) do
            if k.have and not s.kinds[tostring(k.st)] then
                s.kinds[tostring(k.st)] = df.global.cur_year * 403200 + df.global.cur_year_tick
                if not first then new[#new + 1] = ('the %s %s of %s'):format(k.name, k.kind, p.name) end
            end
        end
        local key = tostring(p.id)
        if p.have == p.total and p.total > 0 and not s.sets[key] then
            s.sets[key] = true
            if not first then
                dfhack.gui.showAnnouncement(('A full orchestra! The fort now owns every instrument of %s.'):format(dfhack.utf2df(p.name)), COLOR_LIGHTGREEN, true)
                notify(('**A full orchestra!** %s now owns all %d instruments of %s.'):format((function() local s = dfhack.world.getCurrentSite() return s and dfhack.df2utf(dfhack.translation.translateName(s.name, true)) or 'The fort' end)(), p.total, p.name))
                table.insert(s.news, 1, {what = 'set', text = ('every instrument of %s (%d)'):format(p.name, p.total), at = df.global.cur_year_tick})
            end
        end
    end
    for _, n in ipairs(new) do
        dfhack.gui.showAnnouncement(('New in the instrument collection: %s.'):format(dfhack.utf2df(n)), COLOR_LIGHTCYAN, false)
        table.insert(s.news, 1, {what = 'new', text = n, at = df.global.cur_year_tick, year = df.global.cur_year})
    end
    while #s.news > 12 do table.remove(s.news) end
    if c.have >= c.total and not s.grand then
        s.grand = true
        notify(('**THE GRAND CONCERT!** %s has collected all %d instruments in the world.'):format((function() local s = dfhack.world.getCurrentSite() return s and dfhack.df2utf(dfhack.translation.translateName(s.name, true)) or 'The fort' end)(), c.total))
        dfhack.run_command_silent('dfai-holiday', 'start', '7', 'The Grand Concert')
    end
    s.have, s.total = c.have, c.total
    s.tavern, s.on_show = display(c.have)
    local okh, held = pcall(hold_raw_orders, {})
    if okh and held > 0 then
        s.sand_held = (s.sand_held or 0) + held
        print(('[instruments] %d instrument piece order(s) now wait for sand, clay, leather, thread or stone in reach the fort lacks'):format(held))
    elseif not okh then
        print('[instruments] hold_raw_orders: ' .. tostring(held))
    end
    s.ordering = order_next(c)
    local okn, n = pcall(install)
    if okn and n and n > 0 then s.installed = (s.installed or 0) + n end
    -- every fort gets a music hall beside its public tavern, once (dfai-build
    -- waits for the tavern itself)
    if not s.hall_ordered then
        local okb, build = pcall(reqscript, 'dfai-build')
        if okb and build.public_tavern and build.public_tavern() then
            dfhack.run_command_silent('dfai-build', 'new', 'music')
            s.hall_ordered = df.global.cur_year
        end
    end
    save(s)
end

function report()
    local s = load()
    local c = census()
    c.news, c.tavern, c.on_show, c.ordering, c.grand = s.news or {}, s.tavern, s.on_show, s.ordering, s.grand
    return c
end

function status()
    local s = load()
    local c = census()
    local full = 0
    for _, p in ipairs(c.peoples) do if p.have == p.total then full = full + 1 end end
    return ('instrument collection: %d of %d kinds, from %d peoples (%d full set%s)%s%s%s'):format(c.have, c.total, #c.peoples, full, full == 1 and '' or 's',
        s.tavern and ('; %s shows %d'):format(s.tavern, s.on_show or 0) or '', s.ordering and ('; making a ' .. s.ordering) or '', (s.sand_held or 0) > 0 and ('; %d piece order(s) wait for sand/clay/leather/thread/stone'):format(s.sand_held) or '')
end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', function() pcall(day) end)
    dfhack.timeout(1, 'ticks', function() pcall(day) end)
    print('instruments: collecting')
elseif cmd == 'now' then
    dfhack.timeout(1, 'ticks', function() local ok, e = pcall(day) if not ok then print(e) end end)
    print('instruments: counting on the next tick')
elseif cmd == 'json' then
    if not dfhack.isMapLoaded() then print('no map loaded') return end
    print(json.encode(report()))
else
    print(status())
end
