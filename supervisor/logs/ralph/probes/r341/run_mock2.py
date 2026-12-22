from lupa.lua53 import LuaRuntime
d = __import__('os').path.dirname(__import__('os').path.abspath(__file__)) + '/'
src0 = open('C:/Users/dad/dfai-stream/df-ai/supervisor/scripts/dfai-wellshaft.lua', encoding='latin-1').read()
src = src0.replace('local function tunnel_step(', 'function tunnel_step(').replace('local function step(', 'function step(')
def fresh(floor_x2, extra=''):
    L = LuaRuntime(unpack_returned_tuples=True)
    L.execute(open(d + 'harness.lua').read())
    L.execute('for x = 40, %d do set(x, 50, 50, "FLOOR") end ' % floor_x2 + '''
      for x = 58, 70 do for y = 44, 56 do set(x, y, 31, 'EMPTY') set(x, y, 30, 'EMPTY') set(x, y, 29, 'EMPTY', 7) end end ''' + extra)
    L.execute('(function(...) ' + src + '\nend)()')
    return L
# 1. regression: corridor runs over the lake -> plain pass finds it, no tunnel
L = fresh(62)
r = L.eval('{find_site()}'); p = r[1]
print('over lake, plain pass:', p and (p.x, p.y, p.top, p.tunnel) or r[2])
# 2. 13-tile rock gap (floor ends at 44, lake from 58): too far
L = fresh(44)
r = L.eval('{find_site_tunnel()}'); print('13-tile gap:', r[1] and (r[1].x, r[1].tunnel.len) or 'none')
# 3. tunnel phase: designates the 3 tiles, then hands over to dig once dug
L = fresh(55)
L.execute('''
  P = find_site_tunnel() P.phase = 'tunnel' S = {current = P}
  tunnel_step(S, P)
  local t = {} for x = 55, 59 do t[#t+1] = x .. ":" .. tostring(dfhack.maps.getTileFlags(x, 50, 50).dig) end
  OUT1 = S.last .. " | dig " .. table.concat(t, " ") .. " | phase " .. P.phase
  for x = 56, 58 do set(x, 50, 50, 'FLOOR') end
  local busy = tunnel_step(S, P)
  OUT2 = "after dug: busy=" .. tostring(busy) .. " phase " .. P.phase
''')
g = L.globals(); print(g.OUT1); print(g.OUT2)
