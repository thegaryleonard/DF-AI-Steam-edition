"""Build supervisor/audit_catalog.json: every system behind the stream fort,
for the Overseer's Desk "Audit" page.

For each module: what it does, whether it is original df-ai (jj's 2012 Ruby
AI as ported to C++ by Ben Lubar; the last upstream commit is BASE) or new
work from this port, how much of an original file has changed since, the
commits that changed it, and its tunable constants. Live values (each
script's status line, saved state and whether its loop is running; the
df-ai and supervisor settings) are added by overseer.py at request time.

Run from the repo root after changing modules:  python supervisor/tools/audit_catalog.py
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASE = "a53ad0c"            # Ben Lubar, 2022-10-10, "update for r7": the last upstream commit
OURS = ("thegaryleonard", "df-ai port")
OUT = ROOT / "supervisor" / "audit_catalog.json"


def git(*a):
    return subprocess.run(["git", "-C", str(ROOT), *a], capture_output=True, text=True, encoding="utf-8", errors="replace").stdout


# what each C++ module does (the plugin itself)
CPP = {
    "ai": ("Core", "The AI object: owns every module below, runs them each game tick in turn, and the status/report text."),
    "df-ai": ("Core", "The DFHack plugin entry point: the `ai` console commands, enable/disable, and the Lua functions the scripts call (planned_room_at, planned_wells, set_guard_posts, set_defense_box, set_defense_gate, set_keep_open)."),
    "config": ("Core", "df-ai.json settings: logging, camera, labor management, nobles, justice, trade, embark options."),
    "debug": ("Core", "Debug categories and log helpers."),
    "log": ("Core", "df-ai.log writing and the in-game announcements df-ai reads."),
    "event_manager": ("Core", "Schedules df-ai's work: per-tick callbacks and exclusive actions (one at a time)."),
    "exclusive_callback": ("Core", "Exclusive actions: a job that must run alone (assigning nobles, squads, occupations)."),
    "dfhack_shared": ("Core", "Shared DFHack includes and small helpers."),
    "pause": ("Core", "Dismisses the game's pause popups so the fort keeps running unattended."),
    "camera": ("Stream", "Moves the game's view to follow interesting dwarves and events."),
    "embark": ("Embark", "Starting a new fort from the game's own screens (in the port the supervisor's new_fort.py does most of this)."),
    "plan": ("Plan", "The fort plan: every room and corridor, their states, and digging them in order."),
    "plan_assign": ("Plan", "Hands rooms to dwarves (bedrooms, offices, tombs) and zones (pastures, hospitals)."),
    "plan_cistern": ("Plan", "Water: the cistern, its reserve, aqueducts from rivers and lakes, wells."),
    "plan_construct": ("Plan", "Builds furniture and constructions in finished rooms (doors, beds, wells, floodgates, bridges)."),
    "plan_find": ("Plan", "Finds rooms of a kind and free spots in the plan."),
    "plan_persist": ("Plan", "Saves and loads the plan (df-ai-plan.dat in the save)."),
    "plan_priorities": ("Plan", "The order rooms are dug and furnished in."),
    "plan_setup": ("Plan", "Lays out a new fort's plan on the map."),
    "plan_setup_blueprint": ("Plan", "Fits the blueprint rooms to the map at embark (with the half-size fallback)."),
    "plan_smooth": ("Plan", "Smoothing and engraving designations."),
    "plan_task": ("Plan", "The dig/build task queue, with stall detection (rooms no miner can reach are set aside)."),
    "plan_zones": ("Plan", "Activity zones: pastures, ponds, the meeting hall, indoor pastures and their tunnels."),
    "blueprint": ("Plan", "Reads the room blueprints (dfhack-config/df-ai-blueprints)."),
    "blueprint_furniture": ("Plan", "Blueprint furniture entries."),
    "blueprint_merge": ("Plan", "Merges blueprint room templates."),
    "blueprint_room": ("Plan", "Blueprint room entries."),
    "blueprint_template": ("Plan", "Blueprint template files."),
    "room": ("Plan", "Room and furniture objects."),
    "room_describe": ("Plan", "Plain-language descriptions of rooms (in logs and the Desk)."),
    "apply": ("Plan", "Helpers that apply a function to every tile of a room."),
    "variable_string": ("Plan", "Text templates used in blueprints."),
    "population": ("Population", "Citizens: the census, labors, jobs left suspended, caged prisoners, locations (taverns, temples, libraries, hospitals)."),
    "population_death": ("Population", "The dead: burials, ghosts, memorials."),
    "population_justice": ("Population", "Crimes and justice (off by default in the port)."),
    "population_labors": ("Population", "Labor rules for the game's own labor system (miners, woodcutters, hunters kept by df-ai)."),
    "population_military": ("Military", "Squads: drafting, the full-militia rule, training rotation, uniforms, battle stations, the siege muster and hold-the-gate doctrine."),
    "military": ("Military", "Choosing enemies: invaders, marauders, great beasts, fliers, wildlife; who attacks what and when the squads hold."),
    "population_mood": ("Population", "Strange moods: finding the workshop and materials a moody dwarf needs, rescuing stranded ones."),
    "population_nobles": ("Population", "Nobles and administrators: appointments (the chief medical dwarf from the best medics), noble rooms."),
    "population_occupations": ("Population", "Occupations: tavern keepers, performers, scholars, doctors (with their medical labors)."),
    "population_pets": ("Population", "Animals: pets, butchering, pastures and grazing rebalance."),
    "stocks": ("Stocks", "Stock targets: how much of each item the fort keeps (10 of each common item)."),
    "stocks_detect": ("Stocks", "Counting what the fort has."),
    "stocks_equipment": ("Stocks", "Weapons and armor for the squads."),
    "stocks_farm": ("Stocks", "Farm plots and crops."),
    "stocks_find": ("Stocks", "Finding items and materials for orders."),
    "stocks_forge": ("Stocks", "Smelting and forging."),
    "stocks_manager": ("Stocks", "Manager work orders."),
    "stocks_queue": ("Stocks", "Queues the orders that bring stocks up to target."),
    "stocks_trade": ("Stocks", "What to sell and buy."),
    "stocks_update": ("Stocks", "The periodic stock check."),
    "trade": ("Trade", "Trading with caravans."),
    "trade_helpers": ("Trade", "Trade screen helpers."),
    "trade_manager": ("Trade", "Runs a trade at the depot (rewritten as direct data changes in the port)."),
}


def cpp_modules():
    out = {}
    files = sorted(p.name for p in ROOT.iterdir() if p.suffix in (".cpp", ".h") and not p.name.startswith("df-ai-git"))
    for name in files:
        stem = Path(name).stem
        m = out.setdefault(stem, {"name": stem, "kind": "C++ plugin", "files": [], "lines": 0, "added": 0, "removed": 0, "orig_lines": 0})
        m["files"].append(name)
        m["lines"] += sum(1 for _ in open(ROOT / name, encoding="utf-8", errors="replace"))
        orig = git("show", f"{BASE}:{name}")
        if orig:
            m["orig_lines"] += orig.count("\n")
        ns = git("diff", "--numstat", BASE, "HEAD", "--", name).split()
        if len(ns) >= 2 and ns[0].isdigit():
            m["added"] += int(ns[0])
            m["removed"] += int(ns[1])
    for stem, m in out.items():
        area, what = CPP.get(stem, ("Other", ""))
        m["area"], m["what"] = area, what
        if m["orig_lines"] == 0:
            m["origin"] = "new"
        else:
            share = (m["added"] + m["removed"]) / max(1, m["orig_lines"] + m["added"])
            m["origin"] = "original" if share < 0.05 else ("original, heavily changed" if share > 0.5 else "original, changed")
            m["changed_pct"] = round(100 * min(1.0, m["added"] / max(1, m["lines"])))
        m["commits"] = recent_commits(m["files"])
    return list(out.values())


def recent_commits(paths, n=12):
    log = git("log", f"{BASE}..HEAD", "--format=%h\t%ad\t%an\t%s", "--date=short", "--", *paths)
    rows = [l.split("\t", 3) for l in log.splitlines() if l.count("\t") >= 3]
    rows = [r for r in rows if r[2] in OURS]
    return {"count": len(rows), "recent": [{"id": r[0], "date": r[1], "what": r[3]} for r in rows[:n]]}


CONST = re.compile(r"^local\s+([A-Z][A-Z0-9_]{1,})\s*=\s*([^\n]+?)\s*(?:--\s*(.*))?$")


def lua_modules():
    out = []
    started = set()
    init = ROOT / "supervisor" / "onMapLoad.init.installed"
    if init.exists():
        for l in init.read_text(encoding="utf-8", errors="replace").splitlines():
            w = l.split()
            if len(w) >= 2 and w[0].startswith("dfai-"):
                started.add(w[0])
    for p in sorted((ROOT / "supervisor" / "scripts").glob("*.lua")):
        text = p.read_text(encoding="utf-8", errors="replace")
        lines = text.splitlines()
        head = []
        for l in lines:
            if l.startswith("--"):
                if l.startswith("--@"):
                    continue
                head.append(l[2:].strip())
            elif head or l.strip():
                break
        para = []
        for h in head:
            if not h:
                break
            para.append(h)
        first = " ".join(para)
        if first.startswith(p.stem) and ":" in first[:len(p.stem) + 40]:
            first = first.split(":", 1)[1].strip()
        what = first[:1].upper() + first[1:]
        if len(what) > 420:
            cut = what.rfind(". ", 0, 420)
            what = what[:cut + 1] if cut > 80 else what[:420] + "..."
        # the rest of the header, up to the usage line
        detail, usage = [], ""
        for h in head[len(para):]:
            if h.startswith(p.stem + " ") and "|" in h:
                usage = h
                continue
            detail.append(h)
        consts = []
        for l in lines:
            m = CONST.match(l)
            if m and m.group(1) != "KEY" and not m.group(2).startswith(("require", "reqscript", "df.", "dfhack", "{", "function")):
                consts.append({"name": m.group(1), "value": m.group(2)[:60], "note": (m.group(3) or "")[:140]})
        key = re.search(r"^local\s+KEY\s*=\s*'([^']+)'", text, re.M)
        out.append({
            "name": p.stem, "kind": "Lua script", "origin": "new", "area": lua_area(p.stem),
            "what": what, "detail": "\n".join(detail).strip()[:2500], "usage": usage,
            "lines": len(lines), "constants": consts, "key": key.group(1) if key else None,
            "has_status": bool(re.search(r"^function status\(", text, re.M)),
            "started_on_load": p.stem in started,
            "commits": recent_commits([f"supervisor/scripts/{p.name}"], 8),
        })
    return out


AREAS = [
    ("Military", ("guard", "army", "squad", "siege", "military", "bolt", "tantrum", "yardwatch", "watchpost", "turret", "bunker", "archer", "charge", "war")),
    ("Water & health", ("water", "well", "cistern", "mist", "hospital", "pump", "thirst", "aqueduct")),
    ("Building", ("build", "walls", "wall", "roof", "deepfort", "deep-dig", "catacomb", "memorial", "pit", "surface", "stair", "dig", "mine", "ore", "cavern", "projects", "blueprint")),
    ("Workforce", ("labor", "toollabor", "holiday", "mood", "stranded", "jobs", "work")),
    ("Food & stocks", ("food", "farm", "stock", "pasture", "brew", "kitchen", "fish", "trade", "caravan")),
    ("Diplomacy", ("foreign", "diplo", "messenger", "mission")),
    ("Desk & stream", ("overseer", "tour", "camera", "herald", "census", "screen", "status", "report", "poi", "art", "ascii",
                       "dnn", "fps", "hover", "overlay", "portrait", "recap", "spectate", "metrics", "traffic", "instruments")),
    ("Fort brain", ("priorities", "fort-health", "helpers", "assess", "plan", "site", "watchdog", "verify", "ghost", "tavern")),
]


def lua_area(stem):
    s = stem.replace("dfai-", "")
    for area, words in AREAS:
        if any(w in s for w in words):
            return area
    return "Other"


def py_modules():
    out = []
    for p in sorted((ROOT / "supervisor").glob("*.py")) + sorted((ROOT / "supervisor" / "tools").glob("*.py")):
        text = p.read_text(encoding="utf-8", errors="replace")
        m = re.search(r'^\s*(?:#[^\n]*\n)*\s*[rubRUB]*"""(.*?)"""', text, re.S)
        doc = (m.group(1).strip() if m else "")
        if not doc:
            doc = "\n".join(l[1:].strip() for l in text.splitlines()[:12] if l.startswith("#") and not l.startswith("#!"))
        rel = p.relative_to(ROOT / "supervisor").as_posix()
        first, _, rest = doc.partition("\n\n")
        out.append({"name": rel, "kind": "Python (supervisor)", "origin": "new",
                    "area": "Tools" if rel.startswith("tools/") else "Supervisor",
                    "what": " ".join(first.split())[:400], "detail": rest.strip()[:2500],
                    "lines": text.count("\n"), "commits": recent_commits([f"supervisor/{rel}"], 8)})
    for p in sorted((ROOT / "supervisor").glob("*.html")) + sorted((ROOT / "supervisor").glob("*.sh")) + sorted((ROOT / "supervisor").glob("*.ps1")):
        rel = p.name
        text = p.read_text(encoding="utf-8", errors="replace")
        com = [l.lstrip("#").strip() for l in text.splitlines()[:15] if l.startswith("#") and not l.startswith("#!")]
        out.append({"name": rel, "kind": {"html": "Web page", "sh": "Shell script", "ps1": "PowerShell"}[p.suffix[1:]], "origin": "new",
                    "area": "Supervisor", "what": " ".join(com[:3])[:400] or {".html": "A Desk / stream page."}.get(p.suffix, ""),
                    "detail": "\n".join(com[3:])[:1500], "lines": text.count("\n"), "commits": recent_commits([f"supervisor/{rel}"], 6)})
    return out


def main():
    head = git("log", "-1", "--format=%h %ad %s", "--date=short").strip()
    base = git("log", "-1", "--format=%h %ad %an: %s", "--date=short", BASE).strip()
    cat = {
        "generated_from": head, "base": base,
        "origin_note": ("Original = df-ai as it stood at the last upstream commit " + base +
                        " (jj's 2012 AI, C++ port and upkeep by Ben Lubar). New = written for this DF 53 port."),
        "modules": cpp_modules() + lua_modules() + py_modules(),
    }
    OUT.write_text(json.dumps(cat, indent=1, ensure_ascii=False), encoding="utf-8")
    n = {}
    for m in cat["modules"]:
        n[m["origin"]] = n.get(m["origin"], 0) + 1
    print(f"{len(cat['modules'])} modules -> {OUT}: {n}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
