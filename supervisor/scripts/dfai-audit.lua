-- dfai-audit: live values for the Overseer's Desk "Audit" page, as JSON.
--
-- For every dfai-*.lua script: whether its loop is running (repeat-util),
-- its status line (module scripts with a status() only), and its saved
-- site data (top-level values; tables as a count). Plus df-ai's plugin
-- state. Read-only and cheap: no map scans, only settings and saved data.
--   dfai-audit
--@module = true

local json = require('json')
local repeatUtil = require('repeat-util')

local function short(v, depth)
    local t = type(v)
    if t == 'string' then return #v > 240 and (v:sub(1, 240) .. '...') or v end
    if t == 'number' or t == 'boolean' then return v end
    if t == 'table' then
        local n, keys = 0, {}
        for k in pairs(v) do n = n + 1 if #keys < 6 then keys[#keys + 1] = tostring(k) end end
        if (depth or 0) < 1 and n <= 8 then
            local o = {}
            for k, x in pairs(v) do o[tostring(k)] = short(x, (depth or 0) + 1) end
            return o
        end
        return ('{%d entries%s}'):format(n, #keys > 0 and (': ' .. table.concat(keys, ', ') .. (n > #keys and ', ...' or '')) or '')
    end
    return tostring(v)
end

function collect()
    local out = {scripts = {}, at = {year = df.global.cur_year, tick = df.global.cur_year_tick}}
    local dir = dfhack.getDFPath() .. '/dfhack-config/scripts'
    local files = dfhack.filesystem.listdir(dir) or {}
    for _, f in ipairs(files) do
        local name = f:match('^(dfai%-.+)%.lua$')
        if name and name ~= 'dfai-audit' and not name:find('tmp') then
            local e = {file = f}   -- (never empty: an empty table encodes as a list)
            local fh = io.open(dir .. '/' .. f)
            local text = fh and fh:read('*a') or ''
            if fh then fh:close() end
            local key = text:match("\nlocal%s+KEY%s*=%s*'([^']+)'")
            if key then
                e.key = key
                e.running = repeatUtil.isScheduled(key)
                local ok, d = pcall(dfhack.persistent.getSiteData, key)
                if ok and d ~= nil then
                    local st = {}
                    if type(d) == 'table' then
                        for k, v in pairs(d) do st[tostring(k)] = short(v) end
                    else
                        st.value = short(d)
                    end
                    e.state = st
                end
            end
            if text:find('\n%-%-@module = true') and text:find('\nfunction status%(') then
                local ok, m = pcall(reqscript, name)
                if ok and m and m.status then
                    local ok2, s = pcall(m.status)
                    e.status = ok2 and short(tostring(s)) or ('status error: ' .. tostring(s))
                end
            end
            out.scripts[name] = e
        end
    end
    local okp, P = pcall(require, 'plugins.df-ai')
    out.plugin = {loaded = okp and P ~= nil}
    local en = dfhack.run_command_silent('enable') or ''
    out.plugin.enabled = en:find('df%-ai%s*:%s*on') ~= nil or en:find('on%s+df%-ai') ~= nil
    return out
end

if dfhack_flags.module then return end
print(json.encode(collect()))
