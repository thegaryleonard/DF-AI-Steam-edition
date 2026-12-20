-- dfai-refuse-yard: an open-air refuse and corpse stockpile near the gate.
--
-- Owner's rule (RALPH Q27, "make a refuse and corpse pile as per the manual
-- fort example"): in the owner's own fort the first thing after the wood pile
-- was ONE stockpile taking corpses AND refuse, on open ground just outside the
-- entrance (4x3 in the first month, later grown to 8x9). Rotting refuse makes
-- miasma only on subterranean tiles (wiki Refuse, "Avoiding Miasma"), so an
-- open-air pile keeps the smell out of the fort, and butcher/kitchen refuse
-- and corpses have somewhere to go besides the garbage pit, which the owner
-- says works worse than the execution pit.
--
-- Once a game day: if no stockpile that takes both corpses and refuse stands
-- on an open-air tile, place one (8x6, smaller if the ground is tight) on
-- open, walkable, unzoned surface floor near the gate (dfai-surface rules:
-- off every project box, the curtain wall ring and df-ai's planned rooms).
-- A pile the player or anyone else made that already does the job counts.
-- One pile per fort; if it is removed, the next pass places another.
-- Owner of the decision and the pile: this script. Note: DF only gathers
-- refuse lying OUTSIDE into any pile while the standing order "Workers
-- gather outdoor refuse" is on (default off; RALPH Q28): the yard collects
-- what the fort makes indoors.
--   dfai-refuse-yard start | stop | status | now | dry
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-refuse-yard'
local SIZES = {{8, 6}, {6, 5}, {5, 4}, {4, 3}}

local function load() return dfhack.persistent.getSiteData(KEY, {}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end

local function open_air(x, y, z)
    local f = dfhack.maps.getTileFlags(x, y, z)
    return f and f.outside and not f.subterranean
end

-- a stockpile taking corpses and refuse with its tiles under the open sky
function existing()
    for _, b in ipairs(df.global.world.buildings.other.STOCKPILE) do
        local f = b.settings.flags
        if f.corpses and f.refuse and open_air((b.x1 + b.x2) // 2, (b.y1 + b.y2) // 2, b.z) then return b end
    end
end

function find_site()
    local okS, S = pcall(reqscript, 'dfai-surface')
    if not okS then return nil, 'dfai-surface not available' end
    local okP, P = pcall(reqscript, 'dfai-plan')
    local function tile_ok(x, y, z)
        if not open_air(x, y, z) or not S.buildable(x, y, z) then return false end
        local zs = dfhack.buildings.findCivzonesAt(xyz2pos(x, y, z))
        if zs and #zs > 0 then return false end
        if okP and P.planned_room_at(x, y, x, y, z) then return false end
        return true
    end
    local why
    for _, wh in ipairs(SIZES) do
        local site, w = S.find_near_gate(wh[1], wh[2], tile_ok, {min_dist = 5, max_dist = 30})
        if site then return site, wh end
        why = w
    end
    return nil, why
end

local function place(site, wh)
    local quickfort = reqscript('quickfort')
    local ok, err = pcall(quickfort.apply_blueprint, {mode = 'place',
        data = ('yr{name="refuse yard"}(%dx%d)'):format(wh[1], wh[2]), pos = xyz2pos(site.x1, site.y1, site.z)})
    if not ok then return nil, tostring(err) end
    local b = dfhack.buildings.findAtTile(xyz2pos(site.x1, site.y1, site.z))
    if not b or b:getType() ~= df.building_type.Stockpile then return nil, 'quickfort placed nothing' end
    return b
end

function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local ok, err = pcall(function()
        local b = existing()
        if b then
            s.id = b.id
            s.last = ('refuse yard: pile %d (%dx%d at %d,%d,%d) takes corpses and refuse under the open sky'):format(
                b.id, b.x2 - b.x1 + 1, b.y2 - b.y1 + 1, b.x1, b.y1, b.z)
            return
        end
        local site, wh = find_site()
        if not site then s.last = 'refuse yard: none yet, ' .. tostring(wh) return end
        local nb, why = place(site, wh)
        if not nb then s.last = 'refuse yard: placing failed, ' .. tostring(why) return end
        s.id, s.placed = nb.id, (s.placed or 0) + 1
        s.last = ('refuse yard: placed pile %d (%dx%d at %d,%d,%d), corpses and refuse'):format(
            nb.id, wh[1], wh[2], site.x1, site.y1, site.z)
        print('[refuse-yard] ' .. s.last)
    end)
    if not ok then s.last = 'refuse yard: error: ' .. tostring(err) end
    save(s)
end

function status() return load().last or 'refuse yard: not checked yet' end

if dfhack_flags.module then return end
local cmd = ({...})[1]
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
    dfhack.timeout(1, 'ticks', tick)
    print('refuse yard: watching (once a game day)')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    print('refuse yard: stopped')
elseif cmd == 'now' then
    dfhack.timeout(1, 'ticks', tick)   -- on a game tick, never from the console mid-save
    print('refuse yard: checking on the next tick; see dfai-refuse-yard status')
elseif cmd == 'dry' then
    local b = existing()
    if b then print(('existing pile %d at %d,%d,%d'):format(b.id, b.x1, b.y1, b.z)) return end
    local site, wh = find_site()
    if site then print(('would place %dx%d at %d,%d,%d'):format(wh[1], wh[2], site.x1, site.y1, site.z))
    else print('no site: ' .. tostring(wh)) end
else
    print(status())
end
