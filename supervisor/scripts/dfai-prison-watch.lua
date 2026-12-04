-- dfai-prison-watch: a jailed citizen is never left to die of thirst.
--
-- Wetpage 166: df-ai convicted the bookkeeper of ignoring the mayor's
-- production mandate (manage_justice); with no hammerer the sentence was
-- jail, he was caged ("Drink: Caged") and nobody carried water to him in a
-- fort of bedridden dwarves: "found dead, dehydrated" four months later.
-- The plugin no longer tries petty crimes (population_justice.cpp
-- petty_crime), but sentences already passed, serious crimes and the
-- player's own trials still jail dwarves. A prisoner only drinks what
-- someone brings, so this is the safety net:
--
-- Every 500 ticks, for every punishment with prison time left whose
-- convict is a living citizen: thirst_timer > 25000 (the game's "thirsty")
-- or hunger_timer > 50000 ("hungry") means nobody is feeding him, and the
-- rest of the sentence is commuted, the same write as DFHack's
-- `justice pardon` (prison_counter = 0; beatings are not touched). Logged
-- to the console and kept in the status line. A mild cheat: it undoes a
-- sentence the game passed, only to keep the convict alive.
--   dfai-prison-watch start | stop | status | now
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-prison-watch'
local THIRST, HUNGER = 25000, 50000

local G = rawget(_G, 'dfai_prison_watch') or {last = 'idle', pardoned = 0}
rawset(_G, 'dfai_prison_watch', G)

local function name(u)
    return dfhack.df2utf(dfhack.units.getReadableName(u))
end

function tick()
    local ok, err = pcall(function()
        local serving, freed = 0, {}
        for _, p in ipairs(df.global.plotinfo.punishments) do
            if p.prison_counter > 0 then
                local u = df.unit.find(p.criminal)
                if u and dfhack.units.isAlive(u) and dfhack.units.isCitizen(u) then
                    local th, hu = u.counters2.thirst_timer, u.counters2.hunger_timer
                    if th > THIRST or hu > HUNGER then
                        p.prison_counter = 0
                        G.pardoned = (G.pardoned or 0) + 1
                        local line = ('%s pardoned: thirst %d, hunger %d, nobody is feeding the prisoner'):format(name(u), th, hu)
                        freed[#freed + 1] = line
                        dfhack.printerr('[dfai-prison-watch] ' .. line)
                    else
                        serving = serving + 1
                    end
                end
            end
        end
        if #freed > 0 then G.last_pardon = freed[#freed] end
        G.last = ('%d citizen%s serving prison time, all fed; %d pardoned since load%s'):format(serving,
            serving == 1 and '' or 's', G.pardoned or 0, G.last_pardon and (' (last: ' .. G.last_pardon .. ')') or '')
    end)
    if not ok then G.last = 'error: ' .. tostring(err) end
end

function status() return 'prison watch: ' .. G.last end

if dfhack_flags.module then return end
local cmd = ({...})[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 500, 'ticks', tick)
    print('prison watch: watching')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    G.last = 'stopped'
    print('prison watch: stopped')
elseif cmd == 'now' then
    tick()
    print(status())
else
    print(status())
end
