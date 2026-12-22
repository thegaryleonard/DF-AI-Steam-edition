
from lupa.lua53 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True)
d = __import__('os').path.dirname(__import__('os').path.abspath(__file__)) + '/'
src = open('C:/Users/dad/dfai-stream/df-ai/supervisor/scripts/dfai-wellshaft.lua', encoding='latin-1').read()
L.execute(open(d + 'harness.lua').read())
L.execute('''
-- fort corridor y=50, x=40..55 at z=50 (entrance 45,50,50)
for x = 40, 55 do set(x, 50, 50, 'FLOOR') end
-- a cavern-free lake east of it: air z30-31, water z29, x58..70 y44..56
for x = 58, 70 do for y = 44, 56 do
  set(x, y, 31, 'EMPTY') set(x, y, 30, 'EMPTY') set(x, y, 29, 'EMPTY', 7)
end end
''')
L.execute('WS = (function(...) ' + src + '\nend)()')  # module chunk: globals land in _G
g = L.globals()
r = L.eval('{find_site()}')
print('plain pass:', r[1], r[2])
r = L.eval('{find_site_tunnel()}')
p = r[1]
if p is None:
    print('tunnel pass: NONE', r[2])
else:
    print('tunnel pass: well %d,%d top %d stair %d,%d zlo %d wz %d tunnel dx %d dy %d len %d cost %d' % (
        p.x, p.y, p.top, p.sx, p.sy, p.zlo, p.wz, p.tunnel.dx, p.tunnel.dy, p.tunnel.len, p.cost))
    tiles = L.eval('function(p) local t = {} for _, c in ipairs(tunnel_tiles(p)) do t[#t+1] = c[1]..","..c[2] end return table.concat(t, " ") end')(p)
    print('tunnel tiles:', tiles)
    # the tunnel phase designates, then flips to dig once dug
    L.execute('''
        S = {current = nil}
    ''')
    g.S.current = p
    p.phase = 'tunnel'
    step_once = L.eval('''function()
        -- step is local: reach it through tick-free path: emulate via loading fn
        return nil end''')
# a no-lake map gives no site
L.execute('for x = 58, 70 do for y = 44, 56 do set(x, y, 29, "WALL") set(x, y, 30, "WALL") set(x, y, 31, "WALL") end end')
r = L.eval('{find_site_tunnel()}')
print('no lake:', r[1], r[2])
