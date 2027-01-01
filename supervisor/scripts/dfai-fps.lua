-- dfai-fps: the game's FPS cap, from the Overseer's Desk, kept across
-- reloads, the ASCII switch and new forts.
-- Dynamic mode (owner: "100 during normal idle work times and then battles
-- drop down to 20fps"): the fort runs at the normal cap, and drops to the
-- battle cap while there is a fight on (invaders on the map, or a hostile
-- creature close to a citizen), so viewers can follow it. Back to normal
-- after a calm spell, so it doesn't flap.
--   dfai-fps                 what it is now
--   dfai-fps set N           normal cap (5-200)
--   dfai-fps battle N        cap during fights (5-200)
--   dfai-fps calm N          game days of quiet before speeding up again (0-7)
--   dfai-fps dynamic on|off  switch between caps by itself, or always normal
--   dfai-fps apply           put the right cap back now
--   dfai-fps start           the watcher (every 50 ticks; onMapLoad)
--@module = true

local json = require('json')
local repeatUtil = require('repeat-util')
local FILE = dfhack.getDFPath() .. '/dfhack-config/dfai-fps.json'
local LO, HI = 5, 200
local KEY = 'dfai-fps'

local function clamp(n, lo, hi) return math.max(lo, math.min(hi, math.floor(n))) end

function config()
    local ok, d = pcall(json.decode_file, FILE)
    d = ok and type(d) == 'table' and d or {}
    return {
        fps = clamp(tonumber(d.fps) or 20, LO, HI),
        battle = clamp(tonumber(d.battle) or 20, LO, HI),
        dynamic = d.dynamic == true,
        calm = clamp(tonumber(d.calm) or 1, 0, 7),
    }
end
local function save(c) json.encode_file(c, FILE) end

F = rawget(_G, 'dfai_fps_state') or {fight = false, quiet_since = nil, why = nil}
rawset(_G, 'dfai_fps_state', F)

local function is_flier(u)
    local cr = df.creature_raw.find(u.race)
    local ca = cr and cr.caste[u.caste]
    return ca and ca.flags.FLIER or false
end

-- Can a hostile in walk group g get at citizen c? A walker in another walk
-- group can't (prisoners dropped into the pit pen: at Chantedink 282 the 27
-- pitted goblins 3 levels under a pit-side room set battle speed and its
-- announcement over and over while nothing fought (241 announcements in the
-- newest 3 MB of gamelog; ralph run 296). Fliers and units on unwalkable
-- tiles (group 0: swimming, in the air) always count, as in df-ai's own
-- AI::shut_in_pocket.
local function can_reach(g, fly, c)
    if fly or g == 0 then return true end
    local cg = dfhack.maps.getWalkableGroup(c.pos)
    return cg == 0 or cg == g
end

-- a fight: an active invader we can see, or something hostile within 15
-- tiles (and 3 levels) of a citizen that can walk to that citizen. Caged,
-- chained and hidden ones don't count.
local function fight_now()
    if not dfhack.isMapLoaded() or df.global.gamemode ~= df.game_mode.DWARF then return nil end
    local cits = dfhack.units.getCitizens(true)
    for _, u in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(u) and not u.flags1.caged and not u.flags1.chained and not dfhack.units.isCitizen(u) then
            local f = dfhack.maps.getTileFlags(u.pos)
            if f and not f.hidden then
                local inv = dfhack.units.isInvader(u)
                if inv and u.flags1.active_invader then return 'invaders: ' .. dfhack.df2utf(dfhack.units.getReadableName(u)) end
                if inv or dfhack.units.isDanger(u) or dfhack.units.isGreatDanger(u) or dfhack.units.isAgitated(u) then
                    local g, fly = dfhack.maps.getWalkableGroup(u.pos), is_flier(u)
                    for _, c in ipairs(cits) do
                        if math.abs(c.pos.z - u.pos.z) <= 3 and math.abs(c.pos.x - u.pos.x) <= 15 and math.abs(c.pos.y - u.pos.y) <= 15
                            and can_reach(g, fly, c) then
                            return dfhack.df2utf(dfhack.units.getReadableName(u)) .. ' near ' .. dfhack.df2utf(dfhack.units.getReadableName(c))
                        end
                    end
                end
            end
        end
    end
end

local function now() return df.global.cur_year * 403200 + df.global.cur_year_tick end

function target(c)
    c = c or config()
    if not c.dynamic then return c.fps end
    return F.fight and c.battle or c.fps
end
wanted = target

function apply(n)
    n = n or target()
    if df.global.enabler.fps ~= n then df.global.enabler.fps = n end
    df.global.init.fps_cap = n
    return n
end

-- Real game speed = game ticks per real second. enabler.calculated_fps is NOT
-- that on DF 53: it counts main-loop frames (frame_timings ~150 ms each) while
-- the simulation runs several ticks per frame, so it read 6 while the clock
-- did 18 ticks a second (run 548). The watcher samples (clock ms, tick) every
-- 50 ticks; the rate is taken over the last ~30 real seconds.
local function sample()
    local s = F.samples or {}
    F.samples = s
    local ms, t = df.global.enabler.clock, now()
    local last = s[#s]
    if last and (ms < last[1] or t < last[2]) then for i = #s, 1, -1 do s[i] = nil end end -- reload / clock reset
    s[#s + 1] = {ms, t}
    while #s > 2 and ms - s[1][1] > 30000 do table.remove(s, 1) end
end

-- ticks per real second, or nil while there are too few samples (watcher off,
-- just loaded) or the newest is stale (watcher stopped / game paused long)
function ticks_per_second()
    local s = F.samples
    if not s or #s < 2 then return nil end
    local a, b = s[1], s[#s]
    local span = b[1] - a[1]
    if span < 3000 then return nil end
    local gap = df.global.enabler.clock - b[1]
    if gap > 60000 then
        if now() > b[2] then return nil end -- the game moves but nobody samples
        return 0 -- paused
    end
    return math.floor((b[2] - a[2]) * 1000 / span + 0.5)
end

local function tick()
    pcall(sample)
    local c = config()
    if not c.dynamic then F.fight = false apply(c.fps) return end
    local why = fight_now()
    if why then
        if not F.fight then dfhack.gui.showAnnouncement('Battle speed: the game slows down so the fight can be watched.', COLOR_LIGHTRED, false) end
        F.fight, F.why, F.quiet_since = true, why, nil
    elseif F.fight then
        F.quiet_since = F.quiet_since or now()
        if now() - F.quiet_since >= c.calm * 1200 then
            F.fight, F.why, F.quiet_since = false, nil, nil
        end
    end
    apply(target(c))
end

function status()
    local c = config()
    local mode = not c.dynamic and ('fixed at %d'):format(c.fps)
        or F.fight and ('BATTLE speed %d (%s); back to %d after %d calm day%s'):format(c.battle, F.why or 'quiet now', c.fps, c.calm, c.calm == 1 and '' or 's')
        or ('normal speed %d; battles drop to %d'):format(c.fps, c.battle)
    local tps = ticks_per_second()
    return ('FPS cap %d, running at %s: %s'):format(df.global.enabler.fps,
        tps and ('%d game ticks a second'):format(tps) or 'an unknown speed (no recent samples)', mode)
end

if dfhack_flags.module then return end
local args = {...}
local c = config()
local function num(i, what, lo, hi)
    local n = tonumber(args[i])
    if not n then qerror(('dfai-fps %s N (a number, %d-%d)'):format(what, lo, hi)) end
    return clamp(n, lo, hi)
end
if args[1] == 'set' then
    c.fps = num(2, 'set', LO, HI) save(c)
    dfhack.timeout(1, 'frames', function() apply() end)
    print(('Normal FPS cap set to %d%s'):format(c.fps, c.dynamic and (' (battles: %d)'):format(c.battle) or ''))
elseif args[1] == 'battle' then
    c.battle = num(2, 'battle', LO, HI) save(c)
    dfhack.timeout(1, 'frames', function() apply() end)
    print(('Battle FPS cap set to %d%s'):format(c.battle, c.dynamic and '' or ' (dynamic speed is off)'))
elseif args[1] == 'calm' then
    c.calm = num(2, 'calm', 0, 7) save(c)
    print(('Back to normal speed after %d calm game day%s'):format(c.calm, c.calm == 1 and '' or 's'))
elseif args[1] == 'dynamic' then
    c.dynamic = args[2] == 'on' or args[2] == 'true' or args[2] == '1'
    save(c)
    dfhack.timeout(1, 'ticks', function() pcall(tick) end)
    print(c.dynamic and ('Dynamic speed on: %d normally, %d in battles'):format(c.fps, c.battle) or ('Dynamic speed off: fixed at %d'):format(c.fps))
elseif args[1] == 'apply' then
    print(('FPS cap: %d'):format(apply()))
elseif args[1] == 'start' then
    repeatUtil.scheduleEvery(KEY, 50, 'ticks', function() pcall(tick) end)
    apply()
    print('dfai-fps: watching for battles (' .. (c.dynamic and 'dynamic on' or 'dynamic off') .. ')')
elseif args[1] == 'json' then
    print(json.encode({fps = c.fps, battle = c.battle, dynamic = c.dynamic, calm = c.calm, fight = F.fight, why = F.why, cap = df.global.enabler.fps, actual = ticks_per_second()}))
else
    print(status())
end
