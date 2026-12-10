-- dfai-caravan-watch: log what DF records about each caravan visit.
--
-- Chantedink: every home caravan for 30+ visits arrived with "Overall trade
-- sentiments are terrible", though df-ai's barter gives them 3x what it
-- takes (228: 11633 for 3390). DF's history keeps one MERCHANT event per
-- visit, and every one since 195 reads goods_value_initial = the value df-ai
-- bought (all their goods) and goods_value_end = 0: on DF's books each
-- caravan went home with nothing. df-ai barters by flipping item trader
-- flags directly (trade_manager.cpp), never through DF's trade screen, so
-- whatever DF's own trade writes into the caravan (caravan_state
-- export_value_total / export_value_personal / offer_value / mood) may never
-- be filled in. This watcher records those fields while a caravan is on the
-- map (only when they change), and the MERCHANT event DF writes when it
-- leaves, so the fix can copy DF's real bookkeeping instead of guessing.
-- Read-only: it writes nothing to the game.
--   dfai-caravan-watch start | stop | status | now | log [n]
--@module = true

local repeatUtil = require('repeat-util')
local KEY = 'dfai-caravan-watch'
local LOG = dfhack.getDFPath() .. '/dfhack-config/dfai-caravan-watch.log'

local G = rawget(_G, 'dfai_caravan_watch') or {seen = {}, last = 'idle', events_n = -1, gone = {}}
rawset(_G, 'dfai_caravan_watch', G)

local function stamp()
    return ('%05d-%06d'):format(df.global.cur_year, df.global.cur_year_tick)
end

local function append(line)
    local f = io.open(LOG, 'a')
    if f then
        f:write(stamp() .. ' ' .. line .. '\n')
        f:close()
    end
    G.last = line
end

local function ent_name(id)
    local e = df.historical_entity.find(id)
    if not e then return tostring(id) end
    local ok, s = pcall(dfhack.translation.translateName, e.name, true)
    return ok and s or tostring(id)
end

local function describe(c)
    local fl = {}
    for k, v in pairs(c.flags) do if v == true then fl[#fl + 1] = k end end
    return ('state=%s timer=%d import=%d export_total=%d export_personal=%d offer=%d mood=%d haggle_fail=%d goods=%d animals=%d flags=%s'):format(
        tostring(c.trade_state), c.time_remaining, c.import_value,
        c.export_value_total, c.export_value_personal, c.offer_value, c.mood, c.haggle_fail_count,
        #c.goods, #c.animals, table.concat(fl, ','))
end

-- the newest MERCHANT history events (bounded walk from the end)
local function merchant_events_since(n_from)
    local ev = df.global.world.history.events
    local n = #ev
    local out = {}
    for i = n - 1, math.max(n_from, n - 5000, 0), -1 do
        local e = ev[i]
        if e:getType() == df.history_event_type.MERCHANT then
            local fl = {}
            for k = 0, 5 do if e.flags2[k] then fl[#fl + 1] = df.history_event_merchant_flags[k] end end
            out[#out + 1] = ('MERCHANT event %d from %s site %d flags=%s goods_value_initial=%d goods_value_end=%d'):format(
                e.id, ent_name(e.source), e.site, table.concat(fl, ','), e.goods_value_initial, e.goods_value_end)
        end
    end
    return out, n
end

function tick()
    local ok, err = pcall(function()
        local now = {}
        for _, c in ipairs(df.global.plotinfo.caravans) do
            -- caravan_state has no id; key by entity + import value
            local key = ('%d/%d'):format(c.entity, c.import_value)
            now[key] = true
            local d = describe(c)
            if G.seen[key] ~= d then
                if not G.seen[key] then append(('caravan %s from %s arrived'):format(key, ent_name(c.entity))) end
                G.seen[key] = d
                append(('caravan %s %s'):format(key, d))
                if G.events_n < 0 then G.events_n = #df.global.world.history.events end
            end
        end
        for key in pairs(G.seen) do
            if not now[key] then
                append(('caravan %s gone from the list'):format(key))
                G.seen[key] = nil
                G.gone[#G.gone + 1] = key
            end
        end
        -- after a caravan left, DF writes its MERCHANT event; log any new one
        if G.events_n >= 0 then
            local lines, n = merchant_events_since(G.events_n)
            for i = #lines, 1, -1 do append(lines[i]) end
            if #lines > 0 then
                G.events_n = n
                if not next(G.seen) then G.events_n = -1 end
            elseif not next(G.seen) and #G.gone > 0 then
                -- keep looking a while for the event after the last caravan left
                G.wait = (G.wait or 0) + 1
                if G.wait > 60 then G.events_n = -1 G.wait = 0 G.gone = {} end
            end
        end
        if not next(now) and G.last == 'idle' then G.last = 'no caravan on the map' end
    end)
    if not ok then G.last = 'error: ' .. tostring(err) end
end

function status() return 'caravan watch: ' .. G.last end

if dfhack_flags.module then return end
local args = {...}
local cmd = args[1] or 'status'
if cmd == 'start' then
    repeatUtil.scheduleEvery(KEY, 200, 'ticks', tick)
    print('caravan watch: watching')
elseif cmd == 'stop' then
    repeatUtil.cancel(KEY)
    G.last = 'stopped'
    print('caravan watch: stopped')
elseif cmd == 'now' then
    tick()
    print(status())
elseif cmd == 'log' then
    local n = tonumber(args[2]) or 20
    local f = io.open(LOG, 'r')
    if not f then print('caravan watch: no log yet') return end
    local lines = {}
    for l in f:lines() do lines[#lines + 1] = l end
    f:close()
    for i = math.max(1, #lines - n + 1), #lines do print(lines[i]) end
else
    print(status())
end
