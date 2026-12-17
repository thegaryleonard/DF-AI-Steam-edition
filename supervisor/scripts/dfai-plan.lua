-- dfai-plan: what df-ai has planned, for the other scripts (shared helper).
-- Every script that picks a new site in rock asks before it digs: a room laid
-- on ground df-ai planned but hadn't dug yet (a music hall over the hospital
-- and its well shaft) breaks both.
--   reqscript('dfai-plan').planned_room_at(x1, y1, x2, y2, z) -> description or nil
--   dfai-plan at X Y Z      (from the console)
--@module = true

local ok_plugin, DFAI = pcall(require, 'plugins.df-ai')

function planned_room_at(x1, y1, x2, y2, z)
    if not ok_plugin or not DFAI.planned_room_at then return nil end
    local ok, d = pcall(DFAI.planned_room_at, math.min(x1, x2), math.min(y1, y2), math.max(x1, x2), math.max(y1, y2), z)
    if ok and d and d ~= '' then return d end
end

-- Ground another script has picked and is still digging. dfai-build and
-- dfai-catacomb both look for an undug block of solid rock behind a corridor
-- doorway, and a picked site stays solid rock until the miners get there, so
-- each saw the other's site as free: Chantedink 268 got a catacomb wing and a
-- dfai-build stone storeroom on the same 77..81,76..84,171, the storeroom's
-- stone pile laid over the new coffins. Pass the box WITH its wall ring
-- (x1-1..x2+1): a neighbour's dig must not open those walls either. `me` is
-- the caller's own key (its own site is not a rival). Also refuses any tile
-- already marked for digging (other diggers, df-ai's own).
-- -> description or nil
local CLAIMERS = {'dfai-build', 'dfai-catacomb'}
local function cell_in(cx, cy, x1, y1, x2, y2) return cx >= x1 and cx <= x2 and cy >= y1 and cy <= y2 end
function claimed_at(x1, y1, x2, y2, z, me)
    x1, x2 = math.min(x1, x2), math.max(x1, x2)
    y1, y2 = math.min(y1, y2), math.max(y1, y2)
    for _, key in ipairs(CLAIMERS) do
        if key ~= me then
            local ok, s = pcall(dfhack.persistent.getSiteData, key)
            local w = ok and type(s) == 'table' and s.current
            if type(w) == 'table' and w.z == z and type(w.box) == 'table' then
                local b = w.box
                local what = ('%s %s at %d,%d,%d'):format(key, w.kind or 'room', b[1], b[2], z)
                if not (b[3] < x1 or b[1] > x2 or b[4] < y1 or b[2] > y2) then return what end
                if w.door and cell_in(w.door[1], w.door[2], x1, y1, x2, y2) then return what end
                for _, c in ipairs(w.tunnel or {}) do if cell_in(c[1], c[2], x1, y1, x2, y2) then return what end end
            end
        end
    end
    for x = x1, x2 do for y = y1, y2 do
        local f = dfhack.maps.getTileFlags(x, y, z)
        if f and f.dig ~= df.tile_dig_designation.No then return ('marked for digging at %d,%d,%d'):format(x, y, z) end
    end end
end

-- any tile of a vertical column (x, y, zlo..zhi) on planned ground
function planned_column(x, y, zlo, zhi)
    for z = zlo, zhi do
        local d = planned_room_at(x, y, x, y, z)
        if d then return d, z end
    end
end

if dfhack_flags and dfhack_flags.module then return end
local args = {...}
if args[1] == 'at' and #args >= 4 then
    local x, y, z = tonumber(args[2]), tonumber(args[3]), tonumber(args[4])
    print(planned_room_at(x, y, x, y, z) or 'nothing planned there')
else
    print('dfai-plan at X Y Z')
end
