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
body = json.dumps(lib, separators=(',', ':'))
assert ']==]' not in body
lua_path = SUP / 'scripts' / 'dfai-standing-orders.lua'
src = lua_path.read_text(encoding='utf-8')
new, n = re.subn(r'(local LIBRARY = \[==\[\n).*?(\n\]==\])', lambda m: m.group(1) + body + m.group(2), src, flags=re.S)
assert n == 1
lua_path.write_text(new, encoding='utf-8', newline='\n')
print(f'{len(lib)} standing orders embedded')
