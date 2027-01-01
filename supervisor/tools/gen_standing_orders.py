"""Embed supervisor/standing-orders.json into supervisor/scripts/dfai-standing-orders.lua.

The JSON is the curated set of the user's own standing work orders (taken from
docs/saves/orders: 33.json, orders_region55.json, decently.json). Edit the JSON,
then run:  python supervisor/tools/gen_standing_orders.py
"""
import json
import pathlib
import re

SUP = pathlib.Path(__file__).resolve().parent.parent
lib = json.loads((SUP / 'standing-orders.json').read_text(encoding='utf-8'))
names = [e['name'] for e in lib]
assert len(names) == len(set(names)), 'duplicate entry names'
for e in lib:
    o = e['order']
    assert o.get('frequency') == 'Daily', e['name']
    assert o.get('item_conditions'), e['name'] + ': a standing order needs a stock condition'
# Full-kit bar gates (wiki "Work orders", Make Full Suits of Armor: "adjust the
# trigger amount to at least cover a full kit; this will avoid cancellation
# spam"). DF checks each Daily order's gate on its own, so with per-item gates
# one fresh steel bar activated all ten gear orders at once and ~170 forge
# jobs cancelled "Needs N steel bars" (run 161). An entry's `bar_need` is the
# bars ONE item takes; every gear order of that metal gates on the sum.
kit = {}
for e in lib:
    if 'bar_need' in e:
        kit[e['order']['material']] = kit.get(e['order']['material'], 0) + e['bar_need']
for e in lib:
    if 'bar_need' not in e:
        continue
    gates = [c for c in e['order']['item_conditions']
             if c.get('item_type') == 'BAR' and c.get('condition') == 'AtLeast'
             and c.get('material') == e['order']['material']]
    assert len(gates) == 1, e['name'] + ': bar_need needs exactly one AtLeast BAR gate of its metal'
    gates[0]['value'] = kit[e['order']['material']]
    # The gate covers ONE kit, so each gear order may post only one job per
    # daily check. With amount 10 a passing gate let the forges post ~44 gear
    # jobs for 14 bars and ~36 cancelled "Needs N steel bars" (run 532). The
    # "keep 10" is the LessThan 10 condition; one a day still gets there.
    e['order']['amount_total'] = 1
    e['order']['amount_left'] = 1
# A producer capped below the kit (steel making "AtMost 10 steel bars") would
# stop before the gear orders' kit gate ever passes: raise such caps to the kit.
for e in lib:
    if 'bar_need' in e:
        continue
    for c in e['order']['item_conditions']:
        if (c.get('item_type') == 'BAR' and c.get('condition') in ('AtMost', 'LessThan')
                and c.get('material') in kit):
            need = kit[c['material']] + (1 if c['condition'] == 'LessThan' else 0)
            c['value'] = max(c['value'], need)
body = json.dumps(lib, separators=(',', ':'))
assert ']==]' not in body
lua_path = SUP / 'scripts' / 'dfai-standing-orders.lua'
src = lua_path.read_text(encoding='utf-8')
new, n = re.subn(r'(local LIBRARY = \[==\[\n).*?(\n\]==\])', lambda m: m.group(1) + body + m.group(2), src, flags=re.S)
assert n == 1
lua_path.write_text(new, encoding='utf-8', newline='\n')
print(f'{len(lib)} standing orders embedded')
