-- print an ASCII slice of the map (read-only). usage: aiz-slice x1 x2 y1 y2 z1 z2
local X1, X2, Y1, Y2, Z1, Z2 = table.unpack((function(a) local r = {} for i = 1, 6 do r[i] = tonumber(a[i]) end return r end)({...}))
local M = {WALL='#', FLOOR='.', EMPTY=' ', RAMP='^', RAMP_TOP='v', STAIR_UPDOWN='X', STAIR_UP='<',
  STAIR_DOWN='>', FORTIFICATION='F', BOULDER='.', PEBBLES='.', SHRUB='.', SAPLING='.', TREE='T', BRANCH='t', TWIG='t', TRUNK_BRANCH='t'}
local B = {ArcheryTarget='A', Weaponrack='W', Armorstand='R', Cabinet='C', Door='D', Construction='c', Bed='b',
  Box='x', Chair='h', Table='T', Hatch='H', Bridge='=', Floodgate='G', Statue='S', Well='O'}
for z = Z2, Z1, -1 do
  print('z=' .. z)
  for y = Y1, Y2 do
    local s = {}
    for x = X1, X2 do
      local ch = '?'
      local tt = dfhack.maps.getTileType(x, y, z)
      if tt then ch = M[df.tiletype_shape[df.tiletype.attrs[tt].shape]] or '?' end
      local b = dfhack.buildings.findAtTile(x, y, z)
      if b then ch = B[df.building_type[b:getType()]] or ch end
      local d = dfhack.maps.getTileFlags(x, y, z)
      if d and d.flow_size > 0 then ch = d.liquid_type and '~' or '%' end
      s[#s + 1] = ch
    end
    print(string.format('%3d ', y) .. table.concat(s))
  end
end
