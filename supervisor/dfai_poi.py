"""Points of interest for the stream's room tour, taken from df-ai's plan.

df-ai's plan (df-ai-plan.dat in the loaded save) knows places that have no DF
zone or location: the fort entrance, the execution pit (or an old fort's pitting tower), the
cistern, catacombs, jail, farms, workshops and furnaces. This writes them to
<DF>/dfhack-config/dfai-poi.json, which dfai-room-tour.lua reads.

Usage: python dfai_poi.py [<save dir>]   (default: newest save with a plan)
"""
import json
import os
import sys
import time
from pathlib import Path

def _df_dir():
    # same source as dfai_supervisor's CFG["df_dir"] (supervisor.json beside this file)
    import json as _json
    d = r"C:\Program Files (x86)\Steam\steamapps\common\Dwarf Fortress"
    try:
        d = _json.loads(Path(__file__).with_name("supervisor.json").read_text(encoding="utf-8-sig")).get("df_dir", d)
    except (OSError, ValueError):
        pass
    return Path(d)
DF_DIR = _df_dir()
SAVE_DIRS = [Path(os.path.expandvars(r"%APPDATA%\Bay 12 Games\Dwarf Fortress\save")), DF_DIR / "save"]
OUT = DF_DIR / "dfhack-config" / "dfai-poi.json"

WORKSHOP_NAMES = {
    "Still": "The Still", "Kitchen": "The Kitchen", "MetalsmithsForge": "The Forge",
    "Craftsdwarfs": "The Craftsdwarf's Workshop", "Masons": "The Mason's Workshop",
    "Carpenters": "The Carpenter's Workshop", "Jewelers": "The Jeweler's Workshop",
    "Butchers": "The Butcher's Shop", "Fishery": "The Fishery", "Loom": "The Loom",
    "Farmers": "The Farmer's Workshop", "Bowyers": "The Bowyer's Workshop",
    "Siege": "The Siege Workshop", "Mechanics": "The Mechanic's Workshop",
}
FURNACE_NAMES = {"Smelter": "The Smelter", "MagmaSmelter": "The Magma Smelter", "GlassFurnace": "The Glass Furnace",
                 "WoodFurnace": "The Wood Furnace", "Kiln": "The Kiln"}


def settled(d):
    """A save folder DF has finished writing. Never read inside one DF is
    writing ('autosave 1_tmp', 'current', anything touched in the last 2
    minutes): on Windows an open file blocks DF's final rename of the folder,
    and every later save then copies from a broken folder (2026-12-01: 8 hours
    of 9-file saves after the 00:30 save stuck as 'autosave 1_tmp')."""
    if not d.is_dir() or d.name.endswith("_tmp") or d.name == "current":
        return False
    try:
        # a save under way somewhere (a _tmp folder younger than 10 minutes;
        # an older one is a stuck save and mustn't empty the Desk for good)
        if any(Path(d.parent, x).is_dir() and time.time() - Path(d.parent, x).stat().st_mtime < 600
               for x in os.listdir(d.parent) if x.endswith("_tmp")):
            return False
        return time.time() - d.stat().st_mtime > 120
    except OSError:
        return False


def newest_plan():
    best = None
    for root in SAVE_DIRS:
        if not root.is_dir():
            continue
        for d in root.iterdir():
            if not settled(d):
                continue
            f = d / "df-ai-plan.dat"
            if f.is_file() and (best is None or f.stat().st_mtime > best.stat().st_mtime):
                best = f
    return best


def centre(r, top=False):
    (x1, y1, z1), (x2, y2, z2) = r["min"], r["max"]
    return [(x1 + x2) // 2, (y1 + y2) // 2, z2 if top else z1]


def build(plan):
    rooms = plan["r"]
    pois, seen = [], set()

    def add(name, kind, pos):
        if name in seen:
            return
        seen.add(name)
        pois.append({"name": name, "kind": kind, "x": pos[0], "y": pos[1], "z": pos[2]})

    for r in rooms:
        if r.get("status") not in ("finished", "dug"):
            continue
        t, c = r.get("type"), r.get("comment", "")
        if t == "corridor" and c == "fort entrance":
            add("The Fort Entrance", "Entrance", centre(r))
        elif t == "pitcage" and r.get("outdoor"):
            add("The Execution Tower", "Prisoners are dropped from here", centre(r))
        elif t == "pitcage":
            # underground pit: caged hostiles drop 11 levels down a sealed shaft
            add("The Execution Pit", "Prisoners are dropped down the shaft", centre(r))
        elif t == "cistern":
            add("The Cistern", "Water reserve", centre(r))
        elif t == "cemetery":
            add("The Catacombs", "Where the fort's dead rest", centre(r))
        elif t == "jail":
            add("The Jail", "Cells for the lawless", centre(r))
        elif t == "garbagedump" and not r.get("outdoor"):
            add("The Refuse Chute", "Refuse goes down the hole", centre(r))
        elif t == "garbagedump":
            add("The Garbage Dump", "Refuse", centre(r))
        elif t == "farmplot" and not r.get("outdoor"):
            add("The Underground Farms", "Farm plots", centre(r))
        elif t == "workshop" and r.get("workshop_type") in WORKSHOP_NAMES:
            add(WORKSHOP_NAMES[r["workshop_type"]], "Workshop", centre(r))
        elif t == "furnace" and r.get("furnace_type") in FURNACE_NAMES:
            add(FURNACE_NAMES[r["furnace_type"]], "Furnace", centre(r))
    return pois


PROJECT_NAMES = {
    "stockpile": "A New Storeroom", "nobleroom": "New Noble Quarters", "barracks": "New Barracks",
    "infirmary": "A New Hospital", "cemetery": "New Catacombs", "cistern": "A New Cistern",
    "jail": "A New Jail", "tradedepot": "The Trade Depot", "pitcage": "The Execution Pit",
    "garbagedump": "A New Refuse Chute", "farmplot": "New Farm Plots", "dininghall": "A New Dining Hall",
}
# finished rooms of these kinds that draw a crowd become tour stops (taverns, farms...)
PROMOTE = {"location", "farmplot", "barracks", "infirmary", "dininghall", "outpost", "pasture", "cemetery", "nobleroom"}
LOCATION_NAMES = {"tavern": "A New Tavern", "library": "A New Library", "temple": "A New Temple",
                  "guildhall": "A New Guildhall", "hospital": "A New Hospital"}


def projects(plan):
    """Rooms df-ai is digging right now, for the stream camera's mission mode
    (dfai-room-tour.lua follows the dwarf working inside the box)."""
    out = []
    for i, r in enumerate(plan["r"]):
        if r.get("status") != "dig":
            continue
        t = r.get("type")
        if t == "workshop" and r.get("workshop_type") in WORKSHOP_NAMES:
            title = "A New " + WORKSHOP_NAMES[r["workshop_type"]].replace("The ", "")
        elif t == "furnace" and r.get("furnace_type") in FURNACE_NAMES:
            title = "A New " + FURNACE_NAMES[r["furnace_type"]].replace("The ", "")
        elif t == "location":
            title = LOCATION_NAMES.get(r.get("location_type"), "A New Hall")
        elif t == "outpost" and r.get("outpost_type") == "cavern":
            title = "A Cavern Outpost"
        elif t == "pasture" and not r.get("outdoor"):
            title = "The Indoor Pasture"
        else:
            title = PROJECT_NAMES.get(t)
        if not title:
            continue        # bedrooms, corridors, ponds, farm plots: too small or too many
        (x1, y1, z1), (x2, y2, z2) = r["min"], r["max"]
        out.append({"key": f"room:{i}", "title": title, "box": [x1, y1, z1, x2, y2, z2],
                    "promote": t in PROMOTE, "kind": t, "location": r.get("location_type")})
    return out


def main():
    f = Path(sys.argv[1]) / "df-ai-plan.dat" if len(sys.argv) > 1 else newest_plan()
    if not f or not f.is_file():
        print("no df-ai plan found")
        return 1
    plan = json.loads(f.read_text(encoding="utf-8"))
    pois = build(plan)
    OUT.write_text(json.dumps({"site_id": plan.get("site_id"), "plan": str(f), "pois": pois, "projects": projects(plan)}, indent=1), encoding="utf-8")
    print(f"{len(pois)} points of interest from {f} -> {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
