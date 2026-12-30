"""Flag calls to a file-level `local function X` / `local X = function`
that appear ABOVE its definition (Lua then reads the nil global X at run
time: "attempt to call a nil value (global 'X')"). Heuristic, static.

usage: python supervisor/tools/lua_use_before_local.py file.lua [...]
Exit 1 when something is found. Forward declarations (`local X` alone on a
line before the uses) are honoured.
"""
import re
import sys


def scan(path):
    lines = open(path, encoding="latin-1").read().split("\n")
    defs, fwd = {}, {}
    for i, ln in enumerate(lines):
        m = re.match(r"local\s+function\s+([A-Za-z_]\w*)", ln)
        if not m:
            m = re.match(r"local\s+([A-Za-z_]\w*)\s*=\s*function\b", ln)
        if m:
            defs.setdefault(m.group(1), i)
        m = re.match(r"local\s+([A-Za-z_][\w, ]*)\s*$", ln)
        if m:
            for n in m.group(1).split(","):
                fwd.setdefault(n.strip(), i)
    bad = []
    for name, d in defs.items():
        start = fwd.get(name, d)
        pat = re.compile(r"(?<![\w.:])" + re.escape(name) + r"\s*\(")
        for i in range(0, start):
            code = lines[i].split("--", 1)[0]
            if pat.search(code):
                bad.append((i + 1, name, d + 1))
    return bad


if __name__ == "__main__":
    found = False
    for p in sys.argv[1:]:
        for ln, name, d in scan(p):
            found = True
            print(f"{p}:{ln}: calls {name}() defined below at line {d}")
    sys.exit(1 if found else 0)
