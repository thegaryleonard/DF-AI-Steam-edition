-- dfai-housing: a dormitory when the fort outgrows its bedrooms.
--
-- df-ai's plan has a fixed number of bedrooms (Plan::getbedroom only hands
-- out rooms the blueprint holds, and logs "[ERROR] AI can't getbedroom"
-- when none is left). Nothing else ever adds sleeping space, so a fort that
-- grows past its plan sleeps on the floor for good: Chantedink, 184
-- citizens and 132 planned bedrooms, had 54 dwarves with no bedroom, no
-- dormitory, 78 "lack a bedroom" and 34 "slept on a rough floor" thoughts,
-- and ~17 "can't getbedroom" lines a game month for years.
--
-- Once a game day: dwarves with no Bedroom zone of their own, minus the
-- beds in Dormitory zones (and 17 for a dormitory on order), is the
-- shortfall. At 9 or more, order one dormitory from dfai-build (17 beds;
-- one on order at a time, at most MAX_ORDERED per fort). Civilians use a
-- dormitory first; soldiers when no other bed is free (wiki "Dormitory").
-- Owner of the decision: this script. Builder: dfai-build (it finds the
-- site, digs, places beds from stock, zones it). df-ai's own bedrooms are
-- untouched.
--   dfai-housing start | stop | status | now
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-housing'
local DORM_BEDS = 17
local MIN_SHORT = 9
local MAX_ORDERED = 4

local function load() return dfhack.persistent.getSiteData(KEY, {ordered = 0}) end
local function save(s) dfhack.persistent.saveSiteData(KEY, s) end

local function has_bedroom(u)
    for _, b in ipairs(u.owned_buildings) do
        if df.building_civzonest:is_instance(b) and b.type == df.civzone_type.Bedroom then return true end
    end
    return false
end

function count()
    local homeless = 0
    for _, u in ipairs(df.global.world.units.active) do
        if dfhack.units.isCitizen(u) and dfhack.units.isAlive(u) and not dfhack.units.isBaby(u)
            and not has_bedroom(u) then
            homeless = homeless + 1
        end
    end
    local dorms, dorm_beds = 0, 0
    for _, z in ipairs(df.global.world.buildings.other.ANY_ZONE) do
        if z.type == df.civzone_type.Dormitory then
            dorms = dorms + 1
            for _, b in ipairs(z.contained_buildings) do
                if df.building_bedst:is_instance(b) then dorm_beds = dorm_beds + 1 end
            end
        end
    end
    return homeless, dorms, dorm_beds
end

local function pending()
    local ok, r = pcall(function() return reqscript('dfai-build').pending('dormitory') end)
    return ok and r
end

function tick()
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then return end
    local s = load()
    local ok, err = pcall(function()
        local homeless, dorms, dorm_beds = count()
        local on_order = pending()
        local short = homeless - dorm_beds - (on_order and DORM_BEDS or 0)
        s.homeless, s.dorms, s.dorm_beds = homeless, dorms, dorm_beds
        if short >= MIN_SHORT and not on_order and (s.ordered or 0) < MAX_ORDERED then
            dfhack.run_command_silent('dfai-build', 'new', 'dormitory', '1')
            s.ordered = (s.ordered or 0) + 1
            s.last = ('%d dwarves have no bedroom and %d dormitory beds: ordered dormitory %d of %d'):format(
                homeless, dorm_beds, s.ordered, MAX_ORDERED)
            print('[housing] ' .. s.last)
        elseif on_order then
            s.last = ('%d dwarves have no bedroom, %d dormitory beds; a dormitory is on order'):format(homeless, dorm_beds)
        elseif short >= MIN_SHORT then
            s.last = ('%d dwarves have no bedroom, %d dormitory beds; already ordered %d dormitories (the most)'):format(
                homeless, dorm_beds, s.ordered or 0)
        else
            s.last = ('%d dwarves have no bedroom, %d dormitory beds: enough'):format(homeless, dorm_beds)
        end
    end)
    if not ok then s.last = 'error: ' .. tostring(err) end
    save(s)
end

function status()
    local s = load()
    return 'housing: ' .. (s.last or 'not checked yet')
end

if dfhack_flags.module then return end
local cmd = ({...})[1]
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 1200, 'ticks', tick)
    dfhack.timeout(1, 'ticks', tick)
    print('housing: watching (once a game day)')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    print('housing: stopped')
elseif cmd == 'now' then
    dfhack.timeout(1, 'ticks', tick)   -- on a game tick, never from the console mid-save
    print('housing: checking on the next tick; see dfai-housing status')
else
    print(status())
end
