-- offline mock harness for dfai-wellshaft's tunnel fallback (no DF)
local T = {}            -- "x,y,z" -> tile
local function k(x, y, z) return x .. ',' .. y .. ',' .. z end
local SH = {WALL = 1, FLOOR = 2, EMPTY = 3, STAIR_UPDOWN = 4, STAIR_UP = 5, STAIR_DOWN = 6, RAMP_TOP = 7}
local MAT = {STONE = 1, MINERAL = 2, SOIL = 3, CONSTRUCTION = 4}
local function tile(x, y, z)
    local t = T[k(x, y, z)]
    if not t then t = {shape = 'WALL', flags = {flow_size = 0, liquid_type = false, water_table = false, dig = 0, hidden = true}} T[k(x, y, z)] = t end
    return t
end
function set(x, y, z, shape, flow)
    local t = tile(x, y, z) t.shape = shape t.flags.flow_size = flow or 0 t.flags.hidden = false
end
df = {
    tiletype_shape = SH, tiletype_material = MAT,
    tiletype = {attrs = setmetatable({}, {__index = function(_, id) return {shape = SH[id], material = MAT.STONE} end})},
    tile_dig_designation = {No = 0, Default = 1, DownStair = 2, UpStair = 3, UpDownStair = 4, Channel = 5},
    global = {world = {jobs = {list = {next = nil}}, buildings = {other = {WELL = {}, ACTIVITY_ZONE = {}, ANY_ZONE = {}, CHAIN = {}}},
        units = {active = {}}, map = {z_count = 100}}, plotinfo = {main = {fortress_site = {buildings = {}}}}},
    abstract_building_type = {HOSPITAL = 99}, civzone_type = {}, building_type = {}, construction_type = {}, item_type = {}, job_item_vector_id = {},
}
dfhack = {
    maps = {getTileType = function(x, y, z) return tile(x, y, z).shape end,
        getTileFlags = function(x, y, z) return tile(x, y, z).flags end,
        getTileSize = function() return 144, 144 end,
        getTileBlock = function() return {flags = {}} end},
    buildings = {findAtTile = function() return nil end},
    units = {getCitizens = function() return {{pos = {x = 45, y = 50, z = 50}}} end},
    persistent = {getSiteData = function(_, d) return d end, saveSiteData = function() end},
    run_command_silent = function() end,
}
function xyz2pos(x, y, z) return {x = x, y = y, z = z} end
local SURF = {walkable = function(x, y, z) return tile(x, y, z).shape == 'FLOOR' end, entrance = function() return {x = 45, y = 50, z = 50} end}
local PLAN = {planned_room_at = function() return nil end, planned_column = function() return false end}
function reqscript(n) if n == 'dfai-surface' then return SURF end return PLAN end
package.loaded['repeat-util'] = {}
require = function(n) if n == 'repeat-util' then return {} end error('no ' .. n) end
dfhack_flags = {module = true}
