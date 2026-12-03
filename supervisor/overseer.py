"""Overseer console: the fort's commands on one page (user: "an overseer console
type page with overseer commands like im giving you now. fight wars, construct
this or that, order of construction priority...").

Usage: python -u overseer.py        -> http://localhost:8767/

Local only by default: binds 127.0.0.1 and is NOT behind lan_proxy (that
mirror forwards every GET), so nobody else on the network can run the fort.
"desk_lan_clients" in supervisor.json (a list of IP addresses) opens it to
exactly those machines: it then listens on the LAN, and every request from any
other address gets 403. Pair it with a firewall rule for the same addresses. Commands are a fixed
allow-list run through DFHack (game-state changes inside the scripts already wait
for a game tick); nothing here builds a command from what the page sends.
"""
import json
import re
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import dfai_supervisor as sup

PORT = 8767
LAN_CLIENTS = {str(a).strip() for a in (sup.CFG.get("desk_lan_clients") or []) if str(a).strip()}
LOCAL = {"127.0.0.1", "::1", "::ffff:127.0.0.1"}


def client_ok(handler):
    return handler.client_address[0] in LOCAL or handler.client_address[0] in LAN_CLIENTS
HERE = Path(__file__).parent
LOG_FILE = HERE / "logs" / "overseer.json"
log_lock = threading.Lock()

# key -> (group, label, help, dfhack args, timeout)
COMMANDS = {
    # war
    "war.raid":     ("War", "Send a raid now", "The next squad in line leaves at once, the camera follows it out.", ["dfai-war-office", "now", "follow"], 30),
    "war.hold":     ("War", "Hold the army home", "No more raids go out (the one abroad still comes back).", ["dfai-war-office", "hold", "overseer"], 30),
    "war.resume":   ("War", "Resume raids", "One raiding party out at a time, rotating targets.", ["dfai-war-office", "resume"], 30),
    "war.list":     ("War", "Targets", "Every site the war office can reach, nearest first.", ["dfai-war-office", "list"], 60),
    # diplomacy
    "fo.now":       ("Diplomacy", "Send messengers", "Ask the neighbours for trade and visits now.", ["dfai-foreign-office", "now"], 30),
    "fo.list":      ("Diplomacy", "Relations", "Who we know and how they feel about us.", ["dfai-foreign-office", "list"], 60),
    # construction
    "mist.status":  ("Construction", "Mist generator", "Build and run state of the tavern mist generator (pump ring over the tavern, windmills by the entrance).", ["dfai-mist"], 30),
    "dig.now":      ("Construction", "Deep dig: next 10 levels", "The shaft goes down another batch.", ["dfai-deep-dig", "now"], 30),
    "dig.stop":     ("Construction", "Deep dig: stop", "No more shaft levels.", ["dfai-deep-dig", "stop"], 30),
    "ore.start":    ("Construction", "Dig down and scrub for ore", "A staircase N levels down with galleries on every level; every ore vein they expose is marked for mining. Picks the spot with the most ore and never digs near water, magma or caverns.", ["dfai-ore-scrub", "start", "{n}"], 30),
    "ore.stop":     ("Construction", "Stop the ore scrub", "No more veins marked (what is marked stays).", ["dfai-ore-scrub", "stop"], 30),
    "cavore.start": ("Construction", "Mine the caverns' ore", "Once a game day, marks every metal-ore tile showing in the caverns' walls (next to seen, reachable cavern floor; never beside water). As each is dug the next tile of the vein shows and is marked, so the veins get followed into the rock.", ["dfai-cavern-ore", "start"], 30),
    "watchdog.now": ("Fort", "Watchdog", "Catches the silent failures: a big project stuck for 5 days, a work order that hasn't moved in 10, who died in the last 30 days and of what (thirst with drink in stock = no water for the wounded), and a young fort's basics (water, a farm plot by day 60). New problems are announced once in game and on Discord. This checks now.", ["dfai-watchdog", "now"], 30),
    "verify.now":   ("Fort", "Proven features", "Every feature that hasn't yet been seen working in a real fort, ticked off the first time it does (water from the caverns, mist generator, refuse crusher, the pit pen, bunkers, walls...). Kept across forts. This checks now.", ["dfai-verify", "now"], 30),
    "health.now":   ("Construction", "Fort health check", "Once a game day: stone the masons may use, fertilizer vs potash, coffins for the dead, idle workshops and the army. Fixes what it safely can. This runs the check now.", ["dfai-fort-health", "now"], 30),
    "cavore.stop":  ("Construction", "Stop mining the caverns", "No new cavern ore is marked (what is marked stays marked).", ["dfai-cavern-ore", "stop"], 30),
    "smasher":      ("Construction", "Execution pit and refuse crusher: check now", "Any fort: under df-ai's execution pit a sealed 5x5 pen one level down catches whatever is thrown in (splat, survive or fly, nothing gets out). The refuse chute drops onto the floor under a raised 2-tile drawbridge; lowering it crushes the load, then it goes back up. Dwarves dump onto a hatch over the chute, which opens to drop it. Our own dead are never crushed. This checks the next step now.", ["dfai-pit", "now"], 30),
    "projects":     ("Construction", "What's being built", "Read-only: lists every big job the camera's mission mode is following right now (new rooms being dug, a cavern breach, the ore scrub) and how far along each is. The answer shows up in Orders Given on the right.", ["dfai-projects", "list"], 30),
    # camera
    "cam.next":     ("Camera", "Next room", "The tour moves on now.", ["dfai-room-tour", "next"], 30),
    "cam.statue":   ("Camera", "Show a statue", "The statue shown least recently, with its story.", ["dfai-room-tour", "statue"], 30),
    "cam.leaves":   ("Camera", "Look at the trees", "Leaves mode: a breather on the nearest stand of trees.", ["dfai-room-tour", "leaves"], 30),
    "cam.lock":     ("Camera", "Lock the camera here", "Holds the camera on what it shows right now. Spectate, the tour, projects and raid send-offs leave it alone until the time is up or you unlock it (minutes: 0 = until you unlock). A tour stop's \"lock\" link locks on that stop.", ["dfai-camera-lock", "here", "{n}"], 30),
    "cam.locktrees": ("Camera", "Lock on the trees", "Holds the camera on the thickest stand of surface trees. Every year it also locks there by itself from the 6th to the 10th of Limestone, while the leaves turn for autumn (a battle still gets the camera, then it goes back to the trees).", ["dfai-camera-lock", "trees", "{n}"], 30),
    "cam.unlock":   ("Camera", "Unlock the camera", "Back to the tour and spectate. Unlocking during the autumn days ends them for this year.", ["dfai-camera-lock", "off"], 30),
    "cam.threats":  ("Camera", "Threats", "What the battle camera can see.", ["dfai-room-tour", "threats"], 30),
    # the fort
    "holiday.start": ("Fort", "Holiday party mode", "No jobs, no masters: everyone parties for N game days (a minute or two each), then every labor goes back as it was. Squads stay on guard. Give it a name if you like; it goes on the Herald. The Fort Calendar below sets holidays that come round every year.", ["dfai-holiday", "start", "{n}"], 30),
    "holiday.stop":  ("Fort", "End the holiday", "Back to work now.", ["dfai-holiday", "stop"], 30),
    "ghost.watch":   ("Fort", "Ghost watch", "The restless dead: every ghost on the map, and every dwarf who died in the last two years with no memorial slab set and no coffin (they can rise). For each: the slab (none, on order, being carved, engraved and waiting, set) and the body. Once a game day it queues a missing slab (5 a day), orders blank slabs for the engravers and zones loose coffins as tombs; df-ai sets the engraved slabs. This checks now.", ["dfai-ghost-watch", "now"], 30),
    # the game itself
    "game.fps":      ("Game", "Normal speed (FPS cap)", "How fast the game may run when nothing is fighting (frames per second, 5-200). Higher makes the fort move faster; lower is easier on the stream and the PC. Kept across reloads, the ASCII switch and new forts.", ["dfai-fps", "set", "{n}"], 30),
    "game.fpsbattle": ("Game", "Battle speed (FPS cap)", "The speed during a fight, so viewers can follow it (5-200). Used when Dynamic speed is on: invaders on the map, or anything hostile within 15 tiles of a dwarf.", ["dfai-fps", "battle", "{n}"], 30),
    "game.fpscalm":  ("Game", "Calm days before speeding up", "After the last enemy is gone or out of sight, how many game days of quiet before the normal speed comes back (0-7). Stops it flicking between speeds mid-fight.", ["dfai-fps", "calm", "{n}"], 30),
    "game.fpsdyn.on":  ("Game", "Dynamic speed: on", "Run at the normal speed, drop to the battle speed while there is a fight on.", ["dfai-fps", "dynamic", "on"], 30),
    "game.fpsdyn.off": ("Game", "Dynamic speed: off", "Always the normal speed.", ["dfai-fps", "dynamic", "off"], 30),
}
# orders that take a number: key -> (label, min, max, default)
PARAMS = {
    "cam.lock": ("minutes", 0, 240, 0),
    "cam.locktrees": ("minutes", 0, 240, 10),
    "holiday.start": ("days", 1, 28, 7),
    "ore.start": ("levels", 1, 20, 10),
    "game.fps": ("FPS", 5, 200, 100),
    "game.fpsbattle": ("FPS", 5, 200, 20),
    "game.fpscalm": ("days", 0, 7, 1),
}
STATUS = [
    ("War office", ["dfai-war-office"]),
    ("Mist generator", ["dfai-mist"]),
    ("Deep dig", ["dfai-deep-dig"]),
    ("Holiday", ["dfai-holiday"]),
    ("Ghost watch", ["dfai-ghost-watch"]),
    ("Watchdog", ["dfai-watchdog"]),
    ("Proven features", ["dfai-verify"]),
    ("Game speed", ["dfai-fps"]),
    ("Ore scrub", ["dfai-ore-scrub"]),
    ("Building to order", ["dfai-build"]),
    ("Cavern ore", ["dfai-cavern-ore"]),
    ("Archer posts", ["dfai-archer-posts"]),
    ("Catacomb wing", ["dfai-catacomb"]),
]
PLANNED = [
]
status_cache = {"at": 0, "data": []}


def clean(out):
    return (out or "").replace("\r", "").strip()


def read_log():
    try:
        return json.loads(LOG_FILE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return []


def write_log(entry):
    with log_lock:
        log = read_log()
        log.insert(0, entry)
        LOG_FILE.parent.mkdir(parents=True, exist_ok=True)
        LOG_FILE.write_text(json.dumps(log[:100], ensure_ascii=False), encoding="utf-8")


def status():
    if time.time() - status_cache["at"] > 15:
        rows = []
        for label, args in STATUS:
            out = clean(sup.dfhack(*args, timeout=20))
            rows.append({"label": label, "text": out.splitlines()[0] if out else "no answer from the game"})
        status_cache["at"], status_cache["data"] = time.time(), rows
    return status_cache["data"]


# ---- the fort calendar (dfai-holiday reads dfhack-config/dfai-holidays.json) ----
MONTHS = ["Granite", "Slate", "Felsite", "Hematite", "Malachite", "Galena", "Limestone", "Sandstone", "Timber", "Moonstone", "Opal", "Obsidian"]
HOLIDAYS_CFG = "dfai-holidays.json"


def clean_title(t):
    t = re.sub(r"[^A-Za-z0-9' ,.!-]", "", str(t or "")).strip()
    return re.sub(r"\s+", " ", t)[:40]


def calendar_read():
    c = read_json(df_path(HOLIDAYS_CFG), None)
    return c if isinstance(c, dict) else {"calendar": []}


def calendar_write(c):
    df_path(HOLIDAYS_CFG).write_text(json.dumps(c, indent=1), encoding="utf-8")


# ---- the fort's priority list (dfai-priorities.lua reads dfhack-config/dfai-priorities.json) ----
PRIORITY_KEYS = ["food", "drink", "defense", "housing", "mining", "outreach", "bunkers", "walls", "mist"]
PRIORITIES_CFG = "dfai-priorities.json"


def priorities_state():
    out = sup.dfhack("dfai-priorities", "json", timeout=20) or ""
    try:
        return json.loads(out[out.index("{"):])
    except ValueError:
        order = (read_json(df_path(PRIORITIES_CFG), {}) or {}).get("order") or []
        return {"order": [{"key": k, "label": k, "line": "(the game didn't answer)"} for k in order]}


# ---- tour stops (dfai-room-tour writes the list; the off list is ours) ----
def df_path(name):
    return Path(sup.CFG["df_dir"]) / "dfhack-config" / name


def read_json(path, default):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return default


def stops():
    return read_json(df_path("dfai-tour-stops.json"), [])


# ---- blueprints (quickfort's own list; df-ai's exports and this fort's
# site scripts are left out: they only make sense where they were made) ----
BP_SKIP = re.compile(r"^(df-ai-|dfai-mist/|dfai-deep-camp|dfai-pasture)")
SAFE_FILE = re.compile(r"^[\w./ -]+\.(csv|xlsx)$")
SAFE_LABEL = re.compile(r"^[\w-]+$")
bp_cache = {"at": 0, "data": []}


def blueprints():
    if time.time() - bp_cache["at"] > 60:
        out = sup.dfhack("quickfort", "list", "-u", timeout=30) or ""
        rows = []
        for line in out.replace("\r", "").splitlines():
            m = re.match(r"^\s*(\d+)\) (.+?) -n /(\S+) \((\w+)(?::\s*(.*))?\)\s*$", line)
            if not m or BP_SKIP.match(m.group(2)):
                continue
            f, label, mode, note = m.group(2), m.group(3), m.group(4), (m.group(5) or "").strip()
            if mode == "notes" or not SAFE_FILE.match(f) or not SAFE_LABEL.match(label):
                continue
            rows.append({"file": f, "label": label, "mode": mode, "note": note})
        bp_cache["at"], bp_cache["data"] = time.time(), rows
    return bp_cache["data"]


# ---- blueprint previews: the desk draws the blueprint itself from the file
# (quickfort's own list is the allow-list; the path must stay inside the
# blueprints folder) ----
BP_MODES = ("dig", "build", "place", "zone", "query", "config")
EXPAND = re.compile(r"^(.*?)\((\d+)\s*x\s*(\d+)\)$")


def parse_blueprint_csv(text):
    """Every section of a quickfort .csv as {label, mode, levels: [{z, rows}]}:
    rows are lists of cell codes ('' for empty). '#>' goes down a level,
    '#<' up. Expansions like 'd(3x3)' are spread over the cells they cover."""
    import csv
    import io
    sections, cur = [], None
    for row in csv.reader(io.StringIO(text)):
        first = (row[0] if row else "").strip()
        if first.startswith("#"):
            m = re.match(r"#(\w+)", first)
            word = m.group(1).lower() if m else ""
            if word in BP_MODES:
                lab = re.search(r"label\(([^)]*)\)", first)
                cur = {"label": lab.group(1) if lab else str(len(sections) + 1), "mode": word, "levels": [{"z": 0, "rows": []}]}
                sections.append(cur)
                continue
            if cur and first.startswith("#>") or cur and first.startswith("#<"):
                z = cur["levels"][-1]["z"] + (-1 if first.startswith("#>") else 1) * (first.count(">") + first.count("<"))
                cur["levels"].append({"z": z, "rows": []})
                continue
            if cur and not cur["levels"][-1]["rows"]:
                continue   # comment line at the top of a section
        if cur is None:
            continue
        cells = [c.strip() for c in row]
        cur["levels"][-1]["rows"].append(["" if c.startswith("#") or c == "`" else c for c in cells])
    # spread expansions, trim, size
    for sec in sections:
        for lv in sec["levels"]:
            rows = lv["rows"]
            w = max((len(r) for r in rows), default=0)
            grid = [[""] * w for _ in rows]
            for y, r in enumerate(rows):
                for x, c in enumerate(r):
                    if not c:
                        continue
                    m = EXPAND.match(c)
                    if m:
                        code, ew, eh = m.group(1).strip(), int(m.group(2)), int(m.group(3))
                        for dy in range(min(eh, 200)):
                            for dx in range(min(ew, 200)):
                                if y + dy < len(grid):
                                    if x + dx >= len(grid[y + dy]):
                                        grid[y + dy].extend([""] * (x + dx + 1 - len(grid[y + dy])))
                                    grid[y + dy][x + dx] = code if (dx, dy) == (0, 0) else code + "…"
                    elif not grid[y][x]:
                        grid[y][x] = c
            while grid and not any(grid[-1]):
                grid.pop()
            lv["rows"] = grid
        sec["levels"] = [lv for lv in sec["levels"] if any(any(r) for r in lv["rows"])]
    return [s_ for s_ in sections if s_["levels"] and s_["mode"] in ("dig", "build", "place", "zone")]


def blueprint_preview(f):
    if not any(b["file"] == f for b in blueprints()) or not SAFE_FILE.match(f):
        return {"error": "not a blueprint on the list"}
    if not f.endswith(".csv"):
        return {"error": "only .csv blueprints can be drawn here (this one is a spreadsheet)"}
    root = (Path(sup.CFG["df_dir"]) / "dfhack-config" / "blueprints").resolve()
    path = (root / f).resolve()
    if root not in path.parents or not path.is_file():
        return {"error": "file not found"}
    try:
        secs = parse_blueprint_csv(path.read_text(encoding="utf-8", errors="replace"))
    except Exception as e:   # a malformed file must not break the desk
        return {"error": f"could not read it: {e}"}
    return {"file": f, "sections": secs}


BP_IMPORT_MAX = 512 * 1024


def import_blueprint(req):
    """Save a blueprint the user dropped or pasted on the desk into
    blueprints/imported/. With dry=true only parse it and send back the
    drawing. Never writes outside that folder; never replaces a file unless
    asked to (and only one in imported/); no keystroke (#query/#config)
    blueprints."""
    import base64
    import io
    import zipfile
    name = re.split(r"[\\\\/]", str(req.get("name") or ""))[-1].strip()
    name = re.sub(r"[^\w.-]+", "_", name)[:60]
    if not re.match(r"^[\w][\w.-]*\.(csv|xlsx)$", name):
        return {"error": "the file name must end in .csv or .xlsx"}
    root = (Path(sup.CFG["df_dir"]) / "dfhack-config" / "blueprints").resolve()
    dest = (root / "imported" / name).resolve()
    if (root / "imported") not in [dest.parent]:
        return {"error": "bad file name"}
    if name.endswith(".csv"):
        text = req.get("text")
        if not isinstance(text, str) or not text.strip():
            return {"error": "no blueprint text"}
        data = text.replace("\r\n", "\n").encode("utf-8")
        if len(data) > BP_IMPORT_MAX:
            return {"error": "too big (512 KB at most)"}
        modes = {m.lower() for m in re.findall(r"^\W{0,2}#(\w+)", text, re.M)}
        if modes & {"query", "config"}:
            return {"error": "keystroke blueprints (#query / #config) can't be imported here"}
        try:
            secs = parse_blueprint_csv(text)
        except Exception as e:
            return {"error": f"could not read it: {e}"}
        if not secs:
            return {"error": "no #dig, #build, #place or #zone section found - is this a quickfort blueprint?"}
        preview = {"file": "imported/" + name, "sections": secs}
    else:
        try:
            data = base64.b64decode(str(req.get("b64") or ""), validate=True)
        except ValueError:
            return {"error": "the spreadsheet didn't arrive intact"}
        if len(data) > BP_IMPORT_MAX:
            return {"error": "too big (512 KB at most)"}
        try:
            with zipfile.ZipFile(io.BytesIO(data)) as z:
                if "xl/workbook.xml" not in z.namelist():
                    raise ValueError
        except (zipfile.BadZipFile, ValueError):
            return {"error": "that isn't an Excel .xlsx file"}
        preview = {"file": "imported/" + name, "sections": [], "note": "spreadsheets can't be drawn here; quickfort will read it"}
    exists = dest.exists()
    if req.get("dry"):
        return dict(preview=preview, exists=exists, name=name)
    if exists and not req.get("overwrite"):
        return {"error": f"imported/{name} already exists - tick 'replace it' to overwrite", "exists": True}
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(data)
    bp_cache["at"] = 0
    labels = [b["label"] for b in blueprints() if b["file"] == "imported/" + name]
    return {"ok": True, "file": "imported/" + name, "labels": labels, "replaced": exists}


def camera():
    out = sup.dfhack("lua", "local d=dfhack.gui.getDwarfmodeViewDims() print(df.global.window_x + (d.map_x2 - d.map_x1 + 1) // 2, "
                     "df.global.window_y + (d.map_y2 - d.map_y1 + 1) // 2, df.global.window_z)", timeout=20) or ""
    m = re.search(r"(-?\d+)\s+(-?\d+)\s+(-?\d+)", out)
    return {"x": int(m.group(1)), "y": int(m.group(2)), "z": int(m.group(3))} if m else None


# ---- construction order: df-ai's planned rooms, dug first in the order given ----
import glob, os
DIG_FILE = "dfai-overseer-dig.txt"
ROOM_WORDS = {"stockpile": "storeroom", "nobleroom": "noble room", "cemetery": "catacomb", "dininghall": "dining hall",
              "infirmary": "hospital", "farmplot": "farm plot", "tradedepot": "trade depot", "pitcage": "execution pit",
              "garbagedump": "refuse chute", "location": "", "outpost": "outpost"}


def plan_rooms():
    # only settled saves: a file held open inside the folder DF is saving
    # blocks its final rename (see dfai_poi.settled)
    files = glob.glob(os.path.expandvars(r"%APPDATA%\Bay 12 Games\Dwarf Fortress\save\*\df-ai-plan.dat"))
    try:
        import dfai_poi
        files = [f for f in files if dfai_poi.settled(Path(f).parent)]
    except Exception:
        files = []
    if not files:
        return [], None
    f = max(files, key=os.path.getmtime)
    try:
        plan = json.loads(Path(f).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return [], None
    out = []
    for r in plan.get("r", []):
        if r.get("status") not in ("plan", "dig") or r.get("type") == "corridor":
            continue
        t = r.get("type", "")
        sub = (r.get("stockpile_type") or r.get("nobleroom_type") or r.get("location_type") or r.get("workshop_type")
               or r.get("furnace_type") or r.get("farm_type") or r.get("outpost_type") or r.get("cistern_type") or "")
        word = ROOM_WORDS.get(t, t)
        name = (f"noble {sub}" if t == "nobleroom" else f"{sub} {word}").strip() if sub else word
        name = name.replace("_", " ")
        (x1, y1, z1), (x2, y2, z2) = r["min"], r["max"]
        out.append({"key": f"{x1},{y1},{z1}", "name": name[:1].upper() + name[1:], "type": t, "status": r["status"],
                    "size": f"{x2 - x1 + 1}x{y2 - y1 + 1}", "x": (x1 + x2) // 2, "y": (y1 + y2) // 2, "z": z1,
                    "comment": r.get("comment", "")})
    out.sort(key=lambda r: (r["type"], r["name"], -r["z"]))
    return out, os.path.getmtime(f)


def dig_order():
    try:
        return [l.strip() for l in df_path(DIG_FILE).read_text(encoding="utf-8").splitlines() if l.strip()]
    except OSError:
        return []


# ---- the Audit page: every module behind the fort, and its live values ----
# (user: "a detailed overview of all systems and variables ... label the module
# and its function and if its new or based on the initial df-ai build")
audit_cache = {"at": 0, "data": None}
SECRET = re.compile(r"pass|token|secret|key|webhook|mention|discord|stream|auth", re.I)


def redact(d):
    out = {}
    for k, v in d.items():
        if SECRET.search(k) and v not in ("", None, [], {}):
            out[k] = "(set, hidden)"
        elif isinstance(v, (str, int, float, bool)) or v is None:
            out[k] = v
        elif isinstance(v, list) and len(json.dumps(v)) < 300:
            out[k] = v
        else:
            out[k] = f"({type(v).__name__}, {len(v) if hasattr(v, '__len__') else '?'} entries)"
    return out


def audit_state():
    if audit_cache["data"] and time.time() - audit_cache["at"] < 30:
        return audit_cache["data"]
    try:
        cat = json.loads(Path(__file__).with_name("audit_catalog.json").read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        cat = {"modules": [], "error": f"no catalog: {e}"}
    live = {}
    out = sup.dfhack("dfai-audit", timeout=30) or ""
    try:
        live = json.loads(out[out.index("{"):])
    except ValueError:
        live = {"error": "the game didn't answer: " + out.strip()[:200]}
    scripts = live.get("scripts") or {}
    if isinstance(scripts, list):
        scripts = {}
    for m in cat.get("modules", []):
        if m.get("kind") == "Lua script":
            m["live"] = scripts.get(m["name"])
    try:   # df-ai.json carries // comment lines
        dfai_cfg = json.loads(re.sub(r"^\s*//.*$", "", df_path("df-ai.json").read_text(encoding="utf-8"), flags=re.M))
    except (OSError, ValueError) as e:
        dfai_cfg = {"error": str(e)}
    cat["live"] = {"plugin": live.get("plugin"), "at": live.get("at"), "error": live.get("error"),
                   "dfai_config": dfai_cfg, "supervisor_config": redact(sup.CFG),
                   "scripts_on_disk": len(scripts)}
    audit_cache.update(at=time.time(), data=cat)
    return cat


# ---- a status line on every card (user: "send a raid now: 1 raid out currently") ----
card_cache = {"at": 0, "data": {}}


def card_status():
    if time.time() - card_cache["at"] < 8:
        return card_cache["data"]
    out = sup.dfhack("dfai-overseer-status", timeout=20) or ""
    try:
        st = json.loads(out[out.index("{"):])
    except ValueError:
        return card_cache["data"]
    w = st.get("war") or {}
    abroad = w.get("abroad") or []
    out_now = ("Out now: " + "; ".join(abroad)) if abroad else "No raid out right now."
    held = w.get("hold")
    fo = st.get("foreign") or {}
    proj = st.get("projects") or []
    army = st.get("army") or {}
    army_line = f" Army: {army.get('soldiers', '?')} soldiers in {army.get('squads', '?')} squads, {army.get('citizens', '?')} citizens." if army else ""
    cards = {
        "war.raid": out_now + ("" if not w.get("last") else f" Last: {w['last']}.") + army_line,
        "war.hold": (f"Holding the army home ({held})." if held else "Raids are running: one party out at a time.") + army_line,
        "war.resume": f"Raids are on hold ({held})." if held else "Raids are already running.",
        "war.list": out_now,
        "fo.now": "The foreign office's records are unreadable; needs a look." if fo.get("broken") else f"{fo.get('envoys', 0)} envoy(s) on the road; {fo.get('contacts', 0)} civs contacted.",
        "fo.list": f"{fo.get('contacts', 0)} civs contacted.",
        "mist.status": st.get("mist", "?"),
        "mist.prime": st.get("mist", "?"),
        "dig.now": st.get("dig", "?"),
        "dig.stop": st.get("dig", "?"),
        "ore.start": st.get("ore", "?"),
        "ore.stop": st.get("ore", "?"),
        "smasher": st.get("smasher", "?"),
        "cavore.start": st.get("cavore", "?"),
        "cavore.stop": st.get("cavore", "?"),
        "health.now": st.get("health", "?") + (" | " + st["armory"] if st.get("armory") else "") + (" | " + st["seal"] if st.get("seal") else ""),
        "catacomb": st.get("catacomb", "?"),
        "projects": (f"{len(proj)} under way: " + ", ".join(proj)) if proj else "Nothing big under way.",
        "cam.next": "On camera: " + st.get("camera", "?"),
        "cam.statue": "On camera: " + st.get("camera", "?"),
        "cam.leaves": "On camera: " + st.get("camera", "?"),
        "cam.lock": "Camera " + st.get("camlock", "?"),
        "cam.locktrees": "Camera " + st.get("camlock", "?"),
        "cam.unlock": "Camera " + st.get("camlock", "?"),
        "cam.threats": f"{st.get('threats', 0)} threat(s) in view." if st.get("threats") else "No threats in view.",
        "holiday.start": st.get("holiday", "?"),
        "holiday.stop": st.get("holiday", "?"),
        "ghost.watch": st.get("ghosts", "?"),
        **{k: st.get("fps", "?") for k in ("game.fps", "game.fpsbattle", "game.fpscalm", "game.fpsdyn.on", "game.fpsdyn.off")},
        "watchdog.now": st.get("watchdog", "?"),
        "verify.now": st.get("verify", "?"),
    }
    cards["_at"] = time.time()   # when the game last answered (a busy game can't, mid-battle)
    card_cache["at"], card_cache["data"] = time.time(), cards
    return cards


# ---- the game's Classic ASCII glyphs, live (dfai-ascii.lua clicks the game's own settings) ----
ASCII_CFG = "dfai-ascii.json"


def ascii_state():
    out = sup.dfhack("dfai-ascii", timeout=20) or ""
    line = (out.strip().splitlines() or [""])[0]
    m = re.search(r"game shows (\w+); mode (\w+)", line)
    cfg = read_json(df_path(ASCII_CFG), {"hours": [], "minutes": 5})
    return {"shows": m.group(1) if m else "?", "mode": m.group(2) if m else "?", "hours": cfg.get("hours", []),
            "minutes": cfg.get("minutes", 5), "line": line}


# ---- the fort's future: retire it, start a new fort here or in a new world ----
import subprocess, sys
NF_STATUS = Path(__file__).with_name("logs") / "new_fort_status.json"
nf_proc = {"p": None}


def fort_name():
    out = sup.dfhack("lua", "local s=dfhack.world.getCurrentSite() print(s and dfhack.df2utf(dfhack.translation.translateName(s.name,true)) or '')", timeout=20) or ""
    return out.strip()


def future_state():
    try:
        st = json.loads(NF_STATUS.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        st = {}
    p = nf_proc["p"]
    alive = bool(p and p.poll() is None)
    st["running"] = alive or (st.get("running") and time.time() - NF_STATUS.stat().st_mtime < 4 * 3600 if NF_STATUS.exists() else False)
    st["fort"] = fort_name()
    st["world_folder"] = sup.CFG.get("world_folder")
    return st


# ---- build a room: any kind df-ai builds (dfai-build.lua) ----
kinds_cache = {"at": 0, "data": []}


def build_kinds():
    if time.time() - kinds_cache["at"] < 600 and kinds_cache["data"]:
        return kinds_cache["data"]
    out = sup.dfhack("dfai-build", "kinds", timeout=20) or ""
    try:
        kinds_cache["data"], kinds_cache["at"] = json.loads(out[out.index("["):]), time.time()
    except ValueError:
        pass
    return kinds_cache["data"]


# ---- history for the charts: the fort's vital signs every 5 minutes, 7 days kept ----
HISTORY_FILE = HERE / "logs" / "history.json"
HISTORY_EVERY = 300
history_lock = threading.Lock()


def read_history():
    try:
        return json.loads(HISTORY_FILE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return []


def history_sampler():
    while True:
        try:
            out = sup.dfhack("dfai-metrics", timeout=20) or ""
            m = json.loads(out[out.index("{"):]) if "{" in out else None
            if m and m.get("loaded"):
                m["at"] = int(time.time())
                with history_lock:
                    h = read_history()
                    h.append(m)
                    h = [x for x in h if m["at"] - x.get("at", 0) < 7 * 86400]
                    HISTORY_FILE.parent.mkdir(parents=True, exist_ok=True)
                    HISTORY_FILE.write_text(json.dumps(h, ensure_ascii=False), encoding="utf-8")
        except Exception as e:   # never let the sampler die
            print(f"history: {e}", flush=True)
        time.sleep(HISTORY_EVERY)


class Handler(BaseHTTPRequestHandler):
    def send(self, body, ctype="application/json", code=200):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def relay_game(self, path):
        """The game window from gamefeed.py (127.0.0.1:8766 only), passed
        through to the desk's own clients: /game.mjpg live, /game.jpg a frame."""
        import urllib.request
        try:
            src = urllib.request.urlopen("http://127.0.0.1:8766" + path, timeout=10)
        except OSError:
            self.send_error(503, "the game feed is not running")
            return
        try:
            self.send_response(200)
            self.send_header("Content-Type", src.headers.get("Content-Type", "image/jpeg"))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            while True:
                chunk = src.read1(65536) if hasattr(src, "read1") else src.read(65536)
                if not chunk:
                    break
                self.wfile.write(chunk)
        except OSError:
            pass   # the viewer left
        finally:
            src.close()

    def do_GET(self):
        if not client_ok(self):
            self.send_error(403)
            return
        path = self.path.split("?")[0]
        if path in ("/game.mjpg", "/game.jpg"):
            self.relay_game(path)
            return
        if path in ("/", "/index.html", "/v2"):
            # the redesigned desk (charts, sidebar); the old card stack is at /classic
            self.send((HERE / "overseer_v2.html").read_bytes(), "text/html; charset=utf-8")
        elif path == "/classic":
            self.send((HERE / "overseer.html").read_bytes(), "text/html; charset=utf-8")
        elif path == "/history.json":
            with history_lock:
                self.send(json.dumps(read_history(), ensure_ascii=False).encode())
        elif path == "/commands.json":
            cmds = [{"key": k, "group": g, "label": l, "help": h,
                     "param": dict(zip(("name", "min", "max", "default"), PARAMS[k])) if k in PARAMS else None}
                    for k, (g, l, h, _, _) in COMMANDS.items()]
            planned = [{"group": g, "label": l, "help": h} for g, l, h in PLANNED]
            self.send(json.dumps({"commands": cmds, "planned": planned}).encode())
        elif path == "/status.json":
            self.send(json.dumps(status(), ensure_ascii=False).encode())
        elif path == "/stops.json":
            self.send(json.dumps(stops(), ensure_ascii=False).encode())
        elif path == "/blueprints.json":
            self.send(json.dumps(blueprints(), ensure_ascii=False).encode())
        elif path == "/bppreview.json":
            from urllib.parse import parse_qs, urlparse
            f = (parse_qs(urlparse(self.path).query).get("file") or [""])[0]
            self.send(json.dumps(blueprint_preview(f), ensure_ascii=False).encode())
        elif path == "/buildkinds.json":
            out = sup.dfhack("dfai-build", timeout=20) or ""
            self.send(json.dumps({"kinds": build_kinds(), "status": out.strip().splitlines()[0] if out.strip() else ""}, ensure_ascii=False).encode())
        elif path == "/future.json":
            self.send(json.dumps(future_state(), ensure_ascii=False).encode())
        elif path == "/priorities.json":
            self.send(json.dumps(priorities_state(), ensure_ascii=False).encode())
        elif path == "/calendar.json":
            self.send(json.dumps({"calendar": calendar_read().get("calendar", []), "months": MONTHS}).encode())
        elif path == "/ascii.json":
            self.send(json.dumps(ascii_state()).encode())
        elif path == "/cardstatus.json":
            self.send(json.dumps(card_status(), ensure_ascii=False).encode())
        elif path == "/audit.json":
            self.send(json.dumps(audit_state(), ensure_ascii=False).encode())
        elif path == "/plan.json":
            rooms, at = plan_rooms()
            self.send(json.dumps({"rooms": rooms, "order": dig_order(),
                                  "saved": time.strftime("%H:%M", time.localtime(at)) if at else None}, ensure_ascii=False).encode())
        elif path == "/camera.json":
            self.send(json.dumps(camera()).encode())
        elif path == "/log.json":
            self.send(json.dumps(read_log()[:30], ensure_ascii=False).encode())
        else:
            self.send_error(404)

    def answer(self, label, key, out):
        entry = {"at": time.strftime("%H:%M:%S"), "key": key, "label": label,
                 "ok": out is not None, "out": clean(out)[-2000:] if out is not None else "no answer from the game"}
        write_log(entry)
        status_cache["at"] = card_cache["at"] = 0
        self.send(json.dumps(entry, ensure_ascii=False).encode())

    def do_POST(self):
        if not client_ok(self):
            self.send_error(403)
            return
        path = self.path.split("?")[0]
        # only the desk's own page may post (blocks other sites posting here):
        # localhost, or the address the desk was opened at from an allowed machine
        origin = self.headers.get("Origin") or ""
        own = ["http://localhost:%d" % PORT, "http://127.0.0.1:%d" % PORT]
        if LAN_CLIENTS and self.headers.get("Host"):
            own.append("http://" + self.headers.get("Host"))
        if origin and origin not in own:
            self.send_error(403)
            return
        n = int(self.headers.get("Content-Length", 0) or 0)
        if n > 2 * 1024 * 1024:   # nothing the desk sends is this big
            self.send_error(413)
            return
        try:
            req = json.loads(self.rfile.read(n) or b"{}")
        except ValueError:
            req = {}
        if path == "/bpimport":
            res = import_blueprint(req)
            self.send(json.dumps(res, ensure_ascii=False).encode(), code=200 if res.get("ok") or res.get("preview") else 400)
            return
        if path == "/stop":
            # switch tour stops on or off (one key, or a list); only keys the tour itself listed
            known = {s_["key"]: s_ for s_ in stops()}
            keys = req.get("keys") if isinstance(req.get("keys"), list) else [req.get("key")]
            keys = [k for k in keys if k in known]
            if not keys:
                self.send_error(400)
                return
            off_path = df_path("dfai-tour-off.json")
            off = set(read_json(off_path, []))
            for k in keys:
                if req.get("on"):
                    off.discard(k)
                else:
                    off.add(k)
            off_path.write_text(json.dumps(sorted(off), ensure_ascii=False), encoding="utf-8")
            sup.dfhack("dfai-room-tour", "stops", timeout=20)
            self.send(json.dumps({"ok": True, "off": len(off)}).encode())
            return
        if path == "/build":
            kinds = {k["key"]: k for k in build_kinds()}
            kind = req.get("kind")
            if kind not in kinds:
                self.send_error(400)
                return
            try:
                n = max(1, min(5, int(req.get("n", 1))))
            except (TypeError, ValueError):
                n = 1
            out = sup.dfhack("dfai-build", "new", kind, str(n), timeout=20)
            self.answer(f"Build: {n} x {kinds[kind]['label']}", "build." + kind, out)
            return
        if path == "/future":
            # the biggest order on the desk: only with the fort's name typed back
            mode = req.get("mode")
            st = future_state()
            if mode not in ("fort", "world"):
                self.send_error(400)
                return
            if st.get("running"):
                self.send(json.dumps({"ok": False, "why": "a new fort is already being made"}).encode())
                return
            name = st.get("fort") or ""
            if not name or (req.get("confirm") or "").strip().lower() != name.lower():
                self.send(json.dumps({"ok": False, "why": f"type the fort's name ({name or 'no fort loaded'}) to confirm"}).encode())
                return
            args = [sys.executable, str(Path(__file__).with_name("new_fort.py"))] + (["--new-world"] if mode == "world" else [])
            log_f = open(Path(__file__).with_name("logs") / "new_fort_run.log", "a", encoding="utf-8")
            nf_proc["p"] = subprocess.Popen(args, cwd=str(Path(__file__).parent), stdout=log_f, stderr=subprocess.STDOUT,
                                            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
            label = f"Retire {name}: " + ("a new world and a new fort" if mode == "world" else "a new fort in this world")
            write_log({"at": time.strftime("%H:%M:%S"), "key": "future." + mode, "label": label, "ok": True, "out": "started; progress shows on the desk"})
            self.send(json.dumps({"ok": True}).encode())
            return
        if path == "/ascii":
            mode = req.get("mode")
            if mode not in ("on", "off", "auto"):
                self.send_error(400)
                return
            sup.dfhack("dfai-ascii", mode, timeout=20)
            time.sleep(1.5)
            st = ascii_state()
            write_log({"at": time.strftime("%H:%M:%S"), "key": "game.ascii", "label": {"on": "Game to ASCII", "off": "Game to graphics", "auto": "Game display: follow the ASCII schedule"}[mode],
                       "ok": True, "out": st["line"]})
            self.send(json.dumps(st).encode())
            return
        if path == "/priorities":
            # the whole list, reordered: must be exactly the known keys, each once
            order = req.get("order")
            if not isinstance(order, list) or sorted(order) != sorted(PRIORITY_KEYS):
                self.send_error(400)
                return
            df_path(PRIORITIES_CFG).write_text(json.dumps({"order": order}, indent=1), encoding="utf-8")
            write_log({"at": time.strftime("%H:%M:%S"), "key": "fort.priorities", "label": "Fort priorities", "ok": True, "out": " > ".join(order)})
            self.send(json.dumps(priorities_state(), ensure_ascii=False).encode())
            return
        if path == "/calendar":
            # add / remove a yearly holiday; every field is checked and clamped here
            cal = calendar_read()
            days = cal.setdefault("calendar", [])
            op = req.get("op")
            if op == "add":
                name, month = clean_title(req.get("name")), req.get("month")
                try:
                    day, n = max(1, min(28, int(req.get("day", 1)))), max(1, min(28, int(req.get("days", 3))))
                except (TypeError, ValueError):
                    self.send_error(400)
                    return
                if not name or month not in MONTHS or len(days) >= 24:
                    self.send_error(400)
                    return
                days[:] = [h for h in days if h.get("name") != name]
                days.append({"name": name, "month": month, "day": day, "days": n})
                days.sort(key=lambda h: (MONTHS.index(h["month"]) if h.get("month") in MONTHS else 99, h.get("day", 1)))
                what = f"added {name}: the {day} {month}, {n} days"
            elif op == "del":
                name = req.get("name")
                if not any(h.get("name") == name for h in days):
                    self.send_error(400)
                    return
                days[:] = [h for h in days if h.get("name") != name]
                what = f"removed {name}"
            else:
                self.send_error(400)
                return
            calendar_write(cal)
            write_log({"at": time.strftime("%H:%M:%S"), "key": "holiday.calendar", "label": "Fort calendar", "ok": True, "out": what})
            self.send(json.dumps({"calendar": days, "months": MONTHS}).encode())
            return
        if path == "/ascii_schedule":
            try:
                hours = sorted({int(h) for h in req.get("hours", []) if 0 <= int(h) <= 23})
                minutes = max(1, min(30, int(req.get("minutes", 5))))
            except (TypeError, ValueError):
                self.send_error(400)
                return
            df_path(ASCII_CFG).write_text(json.dumps({"hours": hours, "minutes": minutes}), encoding="utf-8")
            st = ascii_state()
            write_log({"at": time.strftime("%H:%M:%S"), "key": "game.ascii_schedule", "label": "ASCII schedule set", "ok": True,
                       "out": (f"last {minutes} min of " + ", ".join(f"{h}:00" for h in hours) + " hours") if hours else "no scheduled ASCII"})
            self.send(json.dumps(st).encode())
            return
        if path == "/dig":
            # the construction order: add / remove / up / clear; keys must be planned rooms
            rooms = {r["key"]: r for r in plan_rooms()[0]}
            order = dig_order()
            op, k = req.get("op"), req.get("key")
            if op == "clear":
                order = []
            elif k not in rooms and not (op == "remove" and k in order):
                self.send_error(400)
                return
            elif op == "add" and k not in order:
                order.append(k)
            elif op == "remove" and k in order:
                order.remove(k)
            elif op == "up" and k in order and order.index(k) > 0:
                i = order.index(k)
                order[i - 1], order[i] = order[i], order[i - 1]
            df_path(DIG_FILE).write_text("\n".join(order) + ("\n" if order else ""), encoding="utf-8")
            name = rooms.get(k, {}).get("name", k) if k else ""
            write_log({"at": time.strftime("%H:%M:%S"), "key": "dig." + str(op), "label": f"Construction order: {op} {name}".strip(),
                       "ok": True, "out": "order now: " + (", ".join(rooms[o]["name"] if o in rooms else o for o in order) or "empty (df-ai decides)")})
            self.send(json.dumps({"ok": True, "order": order}).encode())
            return
        if path == "/goto":
            # send the camera to a planned room
            rooms = {r["key"]: r for r in plan_rooms()[0]}
            r = rooms.get(req.get("key"))
            if not r:
                self.send_error(400)
                return
            lua = (f"dfhack.timeout(1,'ticks',function() dfhack.run_command_silent('disable','spectate') "
                   f"df.global.plotinfo.follow_unit=-1 dfhack.gui.revealInDwarfmodeMap(xyz2pos({r['x']},{r['y']},{r['z']}),true,true) end)")
            out = sup.dfhack("lua", lua, timeout=20)
            self.answer(f"Camera to the planned {r['name']}", "cam.goto", "camera moved" if out is not None else None)
            return
        if path == "/lock":
            # lock the camera on a tour stop: only coordinates and the name from
            # the game's own stop list reach the game, never page input
            known = {s_["key"]: s_ for s_ in stops()}
            k = req.get("key")
            if k not in known:
                self.send_error(400)
                return
            s_ = known[k]
            try:
                x, y, z = int(s_["x"]), int(s_["y"]), int(s_["z"])
            except (KeyError, TypeError, ValueError):
                self.send_error(400)
                return
            name = re.sub(r"[^\w' -]", "", str(s_.get("name", "")))[:60] or "A tour stop"
            out = sup.dfhack("dfai-camera-lock", "at", str(x), str(y), str(z), "0", name, timeout=20)
            self.answer("Lock the camera on " + name, "cam.lock", out)
            return
        if path == "/show":
            known = {s_["key"]: s_ for s_ in stops()}
            k = req.get("key")
            if k not in known:
                self.send_error(400)
                return
            out = sup.dfhack("dfai-room-tour", "show", k, timeout=20)
            time.sleep(1.5)
            out = sup.dfhack("dfai-room-tour", "last", timeout=20) or out
            self.answer("Show " + known[k]["name"], "cam.show", out)
            return
        if path == "/blueprint":
            known = {(b["file"], b["label"]): b for b in blueprints()}
            f, label = req.get("file"), req.get("label")
            if (f, label) not in known:
                self.send_error(400)
                return
            try:
                x, y, z = (int(req.get(c)) for c in ("x", "y", "z"))
            except (TypeError, ValueError):
                self.send_error(400)
                return
            x, y, z = max(0, min(400, x)), max(0, min(400, y)), max(0, min(400, z))
            if req.get("dry"):
                out = sup.dfhack("quickfort", "run", f, "-n", "/" + label, "-c", f"{x},{y},{z}", "--dry-run", timeout=60)
                self.answer(f"Preview {f} /{label} at {x},{y},{z}", "bp.preview", out)
                return
            # the real thing runs on the game tick (never from the console thread)
            lua = ("dfhack.timeout(1,'ticks',function() _G.dfai_overseer_qf = dfhack.run_command_silent("
                   f"'quickfort','run','{f}','-n','/{label}','-c','{x},{y},{z}') end)")
            sup.dfhack("lua", lua, timeout=20)
            time.sleep(2)
            out = sup.dfhack("lua", "print(_G.dfai_overseer_qf or 'still running')", timeout=20)
            self.answer(f"Build {f} /{label} at {x},{y},{z}", "bp.run", out)
            return
        if path != "/run":
            self.send_error(404)
            return
        key = req.get("key")
        if key not in COMMANDS:
            self.send_error(400)
            return
        group, label, _, args, timeout = COMMANDS[key]
        if key == "holiday.start":
            # an optional name: it goes into the calendar file for the game to pick up,
            # never into the command
            title = clean_title(req.get("title"))
            cal = calendar_read()
            if title:
                cal["next_title"] = title
            else:
                cal.pop("next_title", None)
            calendar_write(cal)
            if title:
                label = f"{label}: {title}"
        if key in PARAMS:
            _, lo, hi, default = PARAMS[key]
            try:
                n = int(req.get("n", default))
            except (TypeError, ValueError):
                n = default
            n = max(lo, min(hi, n))   # only ever a clamped integer reaches the game
            args = [str(n) if a == "{n}" else a for a in args]
            label = f"{label} ({n} {PARAMS[key][0]})"
        out = sup.dfhack(*args, timeout=timeout)
        if out is not None and args[:1] == ["dfai-room-tour"] and args[1:2] in (["statue"], ["leaves"]):
            time.sleep(1.5)   # the camera moves on the next game tick
            out = sup.dfhack("dfai-room-tour", "last", timeout=20) or out
        self.answer(label, key, out)

    def log_message(self, *a):
        pass


if __name__ == "__main__":
    print(f"overseer console on http://localhost:{PORT}/", flush=True)
    threading.Thread(target=history_sampler, daemon=True).start()
    host = "0.0.0.0" if LAN_CLIENTS else "127.0.0.1"
    if LAN_CLIENTS:
        print(f"overseer console also open to {', '.join(sorted(LAN_CLIENTS))} on port {PORT}", flush=True)
    ThreadingHTTPServer((host, PORT), Handler).serve_forever()
