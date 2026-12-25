"""Start a new fort unattended: end the current fort (retire, or abandon when
it has fallen), go back to the title screen, embark in the same world close
to the old site (river, no aquifer), and hand the new fort to df-ai.

Every step clicks on-screen text with dfai-screen (DF 53 ignores simulated
keys on these screens) and checks the result in data before going on.

    python new_fort.py            retire the current fort, embark nearby
    python new_fort.py --abandon  abandon it instead (a fallen fort)
    python new_fort.py --title    already at the title screen: just embark
    python new_fort.py --new-world  retire, generate a new world, embark in it
    python new_fort.py --new-world --title   at the title screen: new world + embark

A new world is made from the title screen's "Create new world" with whatever
the basic world settings were last time, then "Play now" (which saves it). The
new world's folder becomes supervisor.json's world_folder, so later forts
(and a fallen fort's replacement) embark there.

The Overseer's Desk starts this (POST /future, with the fort's name typed to
confirm) and shows its progress from supervisor.log ("new fort: ..." lines).

Used by dfai_supervisor.py when a fort falls; run it by hand to test.
"""
import argparse
import json
import re
import shutil
import sys
import time
from datetime import datetime
from pathlib import Path

import dfai_supervisor as sup
from dfai_supervisor import CFG, dfhack, log

WORLD = CFG["world_folder"]
STATUS = Path(__file__).with_name("logs") / "new_fort_status.json"


def status(step, **kw):
    """Progress for the Overseer's Desk."""
    try:
        d = json.loads(STATUS.read_text(encoding="utf-8")) if STATUS.exists() else {}
    except ValueError:
        d = {}
    d.update(kw, step=step, at=time.strftime("%H:%M:%S"))
    d.setdefault("steps", []).append(f"{d['at']} {step}")
    d["steps"] = d["steps"][-30:]
    STATUS.write_text(json.dumps(d, indent=1), encoding="utf-8")
    log(f"new fort: {step}")
GEAR_TILE = (-29, 1)       # the main menu gear, top right (tiles from the right edge)
SCREEN = "dfai-screen"


class Failed(Exception):
    pass


def focus():
    out = dfhack("lua", "print(dfhack.gui.getCurFocus(true)[1])") or ""
    return out.strip()


def dump():
    return dfhack(SCREEN, "dump") or ""


def click(text, must=True):
    out = (dfhack(SCREEN, "click", text) or "").strip()
    log(f"new fort: click {text!r}: {out[:60]}")
    if must and "FOUND" not in out.replace("NOTFOUND", ""):
        raise Failed(f"button {text!r} is not on screen (focus {focus()})")
    return "NOTFOUND" not in out


def wait_text(texts, timeout, step=5):
    """Wait until one of texts is on screen; returns it."""
    if isinstance(texts, str):
        texts = [texts]
    end = time.time() + timeout
    while time.time() < end:
        d = dump()
        for t in texts:
            if t in d:
                return t
        time.sleep(step)
    raise Failed(f"waited {timeout}s for {texts} (focus {focus()})")


def wait_focus(prefix, timeout, step=5):
    end = time.time() + timeout
    while time.time() < end:
        f = focus()
        if f.startswith(prefix):
            return f
        time.sleep(step)
    raise Failed(f"waited {timeout}s for screen {prefix} (focus {focus()})")


def lua(code):
    return (dfhack("lua", code, timeout=60) or "").strip()


# --- ending the current fort ------------------------------------------------

def backup(tag):
    save = Path(CFG["save_dir"])
    dst = Path.home() / "DFBackups" / f"pre-{tag}-{datetime.now():%Y%m%d-%H%M}"
    for name in [WORLD, "autosave 1", "autosave 2", "autosave 3"]:
        if (save / name).is_dir():
            shutil.copytree(save / name, dst / name, dirs_exist_ok=True)
    log(f"new fort: backed up {WORLD} and autosaves to {dst}")


def stop_stream_scripts():
    for cmd in (["dfai-room-tour", "stop"], ["dfai-spectate-keeper", "stop"], ["disable", "spectate"],
                ["disable", "df-ai"], ["unload", "df-ai"]):
        dfhack(*cmd)
    lua("df.global.pause_state = true")


def end_fort(abandon):
    site = lua("local s=dfhack.world.getCurrentSite() print(s and dfhack.translation.translateName(s.name,true) or '?')")
    backup(("abandon-" if abandon else "retire-") + ("".join(c for c in site if c.isalnum())[:20] or "fort"))
    stop_stream_scripts()
    time.sleep(3)
    ENDED = ["Save world and return to title menu", "Return to title", "Start new game in existing world"]
    d = dump()
    if any(t in d for t in ENDED):
        log("new fort: the game already offers to leave this fort")
    else:
        dfhack(SCREEN, "tile", str(GEAR_TILE[0]), str(GEAR_TILE[1]))
        time.sleep(2)
        if not focus().startswith("dwarfmode/Options"):
            raise Failed(f"the game menu did not open (focus {focus()})")
        leave(abandon, site)
    wait_text(ENDED, 30 * 60, step=10)
    if click("Save world and return to title menu", must=False) or click("Return to title", must=False):
        log("new fort: saving the world")
        # DF 53 asks which timeline to save to; the recommended one keeps a single save
        time.sleep(3)
        if "Save to this timeline" in dump():
            click("Save to this timeline")
    wait_focus("title", 30 * 60, step=15)


def leave(abandon, site):
    if abandon:
        # during a siege DF 53 offers "Succumb to the invasion" instead
        if not click("Abandon the fortress to ruin", must=False):
            click("Succumb to the invasion")
        time.sleep(2)
        click("Abandon", must=False) or click("Succumb", must=False) or click("Yes", must=False)
    else:
        click("Retire the fortress (for the time being)")
        time.sleep(2)
        click("Retire")
    log(f"new fort: {'abandoning' if abandon else 'retiring'} {site}; the world simulates")


# --- a new world -------------------------------------------------------------

def new_world():
    """From the title screen: Create new world (basic settings as last used),
    wait for history to finish, Play now. Returns the new world's folder."""
    global WORLD
    save = Path(CFG["save_dir"])
    before = {p.name for p in save.iterdir() if p.is_dir()}
    wait_focus("title", 60)
    time.sleep(3)
    click("Create new world")
    time.sleep(5)
    status("world generation settings open")
    # the basic settings screen: its main button is "Create world" (a returning
    # player may first be asked whether to use the last settings)
    # world size (supervisor.json "world_size", default pocket: a 17x17
    # world generates in minutes, keeps the game fast, and its few sites sit
    # close together, so caravans and migrants arrive)
    sizes = ["pocket", "smaller", "small", "medium", "large"]
    want = str(CFG.get("world_size", "pocket")).lower()
    if want in sizes:
        out = lua("local v=dfhack.gui.getViewscreenByType(df.viewscreen_new_regionst,0) "
                  f"if v then v.simple_world_size={sizes.index(want)} print('SIZE '..v.simple_world_size) else print('NOSCREEN') end")
        time.sleep(2)
        shown = [l for l in dump().splitlines() if "size" in l.lower()]
        log(f"new fort: world size set to {want}: {out} {shown[:2]}")
    # savagery (supervisor.json "world_savagery", default low; owner: new
    # worlds with low savagery). The basic screen shows a row of five
    # choices (Very low, Low, Medium, High, Very high) and simple_savagery
    # is the index, like simple_world_size; the chosen one is marked only
    # by colour, so the value is read back from the screen object.
    levels = ["very low", "low", "medium", "high", "very high"]
    want_sav = str(CFG.get("world_savagery", "low")).lower().replace("_", " ")
    if want_sav in levels:
        i = levels.index(want_sav)
        out = lua("local v=dfhack.gui.getViewscreenByType(df.viewscreen_new_regionst,0) "
                  f"if v then v.simple_savagery={i} print('SAV '..v.simple_savagery) else print('NOSCREEN') end") or ""
        log(f"new fort: world savagery set to {want_sav}: {out.strip()}")
        if f"SAV {i}" not in out:
            raise Failed(f"could not set world savagery to {want_sav} ({out.strip()})")
        time.sleep(1)
    for t in ["Create world", "Create new world", "Generate world"]:
        if click(t, must=False):
            break
    else:
        raise Failed(f"no create-world button on the world generation screen (focus {focus()})")
    status("generating the world (this takes a while)")
    found = wait_text(["Play now", "Play Now", "Use this world"], 3 * 3600, step=30)
    time.sleep(5)
    click(found)
    status("world finished; saving it")
    wait_focus("choose_game_type", 30 * 60, step=10)
    after = [p for p in save.iterdir() if p.is_dir() and p.name not in before and p.name.startswith("region")]
    if not after:
        raise Failed("the new world's folder did not appear in the save directory")
    WORLD = max(after, key=lambda p: p.stat().st_mtime).name
    cfg = json.loads(sup.CFG_FILE.read_text(encoding="utf-8-sig")) if sup.CFG_FILE.exists() else {}
    old = cfg.get("world_folder", CFG["world_folder"])
    cfg["world_folder"] = WORLD
    cfg.setdefault("past_worlds", []).append(old)
    sup.CFG_FILE.write_text(json.dumps(cfg, indent=2), encoding="utf-8")
    CFG["world_folder"] = WORLD
    # a new world has no old fort to embark near
    p = Path(CFG.get("state_dir", Path(__file__).parent)) / "last_site.json"
    if p.exists():
        p.unlink()
    status(f"new world saved as {WORLD}", world=WORLD)
    return WORLD


def follow_game_world():
    """Use the world the game has loaded (or last had loaded), not the one in
    supervisor.json: a world made by hand never got there, so "retire, new
    fort here" looked for the previous world (region59) and failed."""
    global WORLD
    out = (lua("print('WF '..tostring(dfhack.world.ReadWorldFolder and dfhack.world.ReadWorldFolder() or ''))") or "")
    name = out.split("WF ", 1)[1].strip() if "WF " in out else ""
    folder = Path(CFG["save_dir"]) / name
    # "autosave N" / "current" are fort saves, not worlds: after the game
    # reloaded "autosave 2" the next fort looked for a world of that name and
    # the title screen's world list (regionNN folders only) had none.
    if name.lower().startswith("autosave") or name.lower() == "current":
        return WORLD
    if not name or name == WORLD or not folder.is_dir() or not any(folder.glob("world.*")):
        return WORLD
    cfg = json.loads(sup.CFG_FILE.read_text(encoding="utf-8-sig")) if sup.CFG_FILE.exists() else {}
    old = cfg.get("world_folder", CFG["world_folder"])
    cfg["world_folder"] = name
    if old and old != name:
        cfg.setdefault("past_worlds", []).append(old)
    sup.CFG_FILE.write_text(json.dumps(cfg, indent=2), encoding="utf-8")
    CFG["world_folder"] = WORLD = name
    log(f"new fort: following the game's world {name} (was {old})")
    return WORLD


def reset_fort_files():
    """The desk's per-fort lists mean nothing in a new fort."""
    cfgdir = Path(CFG["df_dir"]) / "dfhack-config"
    for name in ["dfai-overseer-dig.txt", "dfai-tour-off.json", "dfai-tour-stops.json"]:
        f = cfgdir / name
        if f.exists():
            f.unlink()


# --- the new embark ---------------------------------------------------------

def old_site_pos():
    p = Path(CFG.get("state_dir", Path(__file__).parent)) / "last_site.json"
    try:
        return json.loads(p.read_text())
    except (OSError, ValueError):
        return None


def remember_site():
    out = lua("local s=dfhack.world.getCurrentSite() if s then print(s.pos.x, s.pos.y, s.id) end")
    parts = out.split()
    if len(parts) == 3:
        p = Path(CFG.get("state_dir", Path(__file__).parent)) / "last_site.json"
        p.write_text(json.dumps({"x": int(parts[0]), "y": int(parts[1]), "site_id": int(parts[2])}))


# embark size in region tiles (48x48 map tiles each). User: "try 2x2 and see
# how that works" - a smaller map the stream camera can show more of.
EMBARK = max(1, min(16, int(CFG.get("embark_size", 2))))
LO = 8 - EMBARK // 2
HI = LO + EMBARK - 1

CSS = "local v=dfhack.gui.getViewscreenByType(df.viewscreen_choose_start_sitest,0) or qerror('not on the embark screen'); "


def open_world():
    if focus().startswith("choose_start_site"):
        skip_tutorial()
        return  # already there (a retry)
    if focus().startswith("choose_game_type"):
        pass    # straight from a new world's "Play now"
    elif focus().startswith("title"):
        pick_world()
    wait_focus("choose_game_type", 10 * 60, step=5)   # after loading the world (adopt_region)
    time.sleep(3)
    click("Fortress")
    wait_focus("choose_start_site", 10 * 60, step=10)
    time.sleep(5)
    skip_tutorial()


def skip_tutorial():
    """A new world's first embark opens an "On your own!" tutorial popup over
    the map; it hides the site finder, so 'Begin' never showed up."""
    # two steps: "Skip tutorial", then an "Okay" on the same "On your own!" box
    for _ in range(4):
        d = dump()
        if "On your own!" not in d and "Skip tutorial" not in d:
            return
        click("Skip tutorial" if "Skip tutorial" in d else "Okay", must=False)
        time.sleep(2)


def pick_world():
    global WORLD
    time.sleep(3)
    # the title may already be on the world list (someone clicked in first):
    # only the main menu has the button, so a missing button isn't fatal
    # if the list is up
    if not click("Start new game in existing world", must=False):
        up = lua(sup.TITLE_LUA + "print(#t.region_choice > 0 and 'LIST' or 'NOLIST')")
        if "LIST" not in up or "NOLIST" in up:
            raise Failed(f"button 'Start new game in existing world' is not on screen and no world list is up (focus {focus()})")
        log("new fort: the title is already on the world list")
    time.sleep(3)
    out = lua(sup.TITLE_LUA + f"""
for i,r in ipairs(t.region_choice) do
  if r.filename_noext == '{WORLD}' then t.scroll_position_region_choice = i print('OK') return end
end print('NOWORLD')""")
    if "OK" not in out:
        # the configured world is gone or was never a world: if the list
        # holds exactly one world, that's the one to embark in
        only = lua(sup.TITLE_LUA + """local n,f=0,'' for _,r in ipairs(t.region_choice) do
  if not r.filename_noext:lower():find('^autosave') then n=n+1 f=r.filename_noext end
end print(n==1 and ('ONE '..f) or ('MANY '..n))""") or ""
        if "ONE " in only:
            name = only.split("ONE ", 1)[1].strip()
            log(f"new fort: world {WORLD} is not on the title list; using the only world there, {name}")
            cfg = json.loads(sup.CFG_FILE.read_text(encoding="utf-8-sig")) if sup.CFG_FILE.exists() else {}
            cfg["world_folder"] = name
            sup.CFG_FILE.write_text(json.dumps(cfg, indent=2), encoding="utf-8")
            CFG["world_folder"] = WORLD = name
            out = lua(sup.TITLE_LUA + f"""
for i,r in ipairs(t.region_choice) do
  if r.filename_noext == '{WORLD}' then t.scroll_position_region_choice = i print('OK') return end
end print('NOWORLD')""")
    if "OK" not in out:
        raise Failed(f"world {WORLD} is not in the title screen's list: {out[:100]}")
    click(f"Folder: {WORLD}")
    time.sleep(5)


def min_site_temperature():
    """Below this region temperature the surface water freezes in winter and
    patients in bed die of thirst (Wetpage, temperature 41: 4 dead, all in
    midwinter, no well possible). The default comes from supervisor.json
    `min_site_temperature` (60); every fort that saw its water freeze
    (dfai-hospital-water writes dfhack-config/dfai-freeze.json) raises it to
    5 above that fort's temperature."""
    t = int(CFG.get("min_site_temperature", 60))
    try:
        seen = json.loads((Path(CFG["df_dir"]) / "dfhack-config" / "dfai-freeze.json").read_text(encoding="utf-8"))
        froze = [int(v) for v in (seen.get("froze") or {}).values()]
        if froze:
            t = max(t, max(froze) + 5)
    except (OSError, ValueError, KeyError, TypeError):
        pass
    return t


def find_sites(near):
    """Pick embark tiles (user: "you can be in a savage area it just means big
    animals but you want good weather usually and trees and a river/stream is
    a bonus"). DF's site finder only rules out aquifers; then every match is
    scored here: never evil or salty, mild weather, trees, a river/stream as
    a bonus, a little for being near the old fort (a new world: its middle).
    Best first."""
    opt = "df.embark_finder_option"
    lua(CSS + "v.choosing_embark=false v.zoomed_in=false v.doing_site_finder=false print('OK')")
    time.sleep(1)
    if "Clear find results" in dump():
        click("Clear find results", must=False)
        time.sleep(2)
    if not click("Find embark location", must=False):
        raise Failed(f"no site finder button (focus {focus()})")
    time.sleep(2)
    # the finder panel can be slow to open right after the world map loads
    # (Fortresstome -> next fort: "Begin" was not on screen 2 s after the
    # click): wait for it. Click again only if the game says the finder is
    # closed: the button toggles, and a second click on a slow-opening
    # finder shut it again ("Begin is not on screen", 2026-11-04).
    def finder_open():
        return "OPEN true" in (lua(CSS + "print('OPEN '..tostring(v.doing_site_finder))") or "")
    for attempt in range(3):
        for _ in range(20):
            if "Begin" in dump():
                break
            time.sleep(1.5)
        else:
            if attempt < 2 and not finder_open():
                log("new fort: the site finder is closed; clicking 'Find embark location' again")
                click("Find embark location", must=False)
                time.sleep(3)
            elif attempt < 2:
                log("new fort: the site finder is open but 'Begin' isn't drawn yet; waiting")
            continue
        break
    lua(CSS + f"""for i=2,#v.find_param-1 do v.find_param[i]=-1 end
v.find_param[{opt}.DimensionX]={EMBARK} v.find_param[{opt}.DimensionY]={EMBARK}
v.find_param[{opt}.AquiferLight]=0 v.find_param[{opt}.AquiferHeavy]=0 print('OK')""")
    time.sleep(1)
    # what the finder shows for those settings (Twistgravel flooded from an
    # aquifer even so: keep a record of what "0" means on screen)
    log("new fort: finder aquifer settings: " + " | ".join(l.split("\t", 1)[-1].strip() for l in dump().splitlines() if "quifer" in l))
    click("Begin")
    wait_text(["Match found", "No match", "no match"], 10 * 60, step=5)
    # the finder panel hides the Embark button: close it, the results stay
    lua(CSS + "v.doing_site_finder=false print('OK')")
    time.sleep(1)
    if near:
        cx, cy = near["x"], near["y"]   # site pos is in region tiles
    else:
        wh = lua("local wd=df.global.world.world_data print(wd.world_width, wd.world_height)").split()
        cx, cy = (int(wh[0]) // 2, int(wh[1]) // 2) if len(wh) == 2 else (64, 64)
    warm = min_site_temperature()
    out = lua(f"""local wd=df.global.world.world_data
local river={{}}
for _,rv in ipairs(wd.rivers) do for i=0,#rv.path.x-1 do river[rv.path.x[i]*1000+rv.path.y[i]]=true end end
local o={{}}
for x=2,wd.world_width-3 do for y=2,wd.world_height-3 do
  local r=wd.region_map[x]:_displace(y)
  if r.finder_rank>0 and #r.sites==0 and not r.flags.has_site and r.evilness<66 and r.salinity<10 and r.elevation>99 and r.elevation<150 then  -- 150+ is mountain
    local s=0
    s=s-math.abs(r.temperature-55)*2                      -- mild weather
    s=s+math.min(r.vegetation,70)                         -- trees
    if r.evilness>=33 then s=s-40 end                     -- leaning evil
    if r.rainfall<20 then s=s-30 end                      -- desert
    -- water: Twistgravel died of thirst and Fortresstome could never fill its
    -- farm ponds ("No water source"): a river or brook ranks above any dry site
    if river[x*1000+y] or r.flags.has_river or r.flags.is_brook then s=s+200 end
    s=s-math.sqrt((x-{cx})^2+(y-{cy})^2)*0.5
    -- water that freezes in winter: patients die of thirst (refused below,
    -- unless every site freezes)
    if r.temperature<{warm} then s=s-100000 end
    o[#o+1]={{x,y,math.floor(s)}}
  end
end end
table.sort(o,function(a,b) return a[3]>b[3] end)
local t={{}} for i=1,math.min(30,#o) do t[#t+1]=o[i][1]..','..o[i][2]..','..o[i][3] end print(#o, table.concat(t,' '))""")
    parts = out.split()
    scored = [tuple(map(int, p.split(","))) for p in parts[1:] if p.count(",") == 2]
    warm_sites = [(x, y) for x, y, s in scored if s > -50000]
    log(f"new fort: site finder matched {parts[0] if parts else 0} tiles; best: {' '.join(parts[1:6])}")
    if warm_sites:
        if len(warm_sites) < len(scored):
            log(f"new fort: {len(scored) - len(warm_sites)} sites refused: water freezes there in winter (region temperature under {warm})")
        return warm_sites
    log(f"new fort: every site here freezes in winter (region temperature under {warm}); taking the best anyway: "
        "dfai-hospital-water fills an underground reserve before winter")
    return [(x, y) for x, y, s in scored]


# --- placing the embark ------------------------------------------------------
#
# A region tile is 16x16 mid-level tiles; the embark is EMBARK x EMBARK of
# them. Each mid tile takes its biome from its own world tile or one of the 8
# around it (region_details.biome: 1..9 laid out like a keypad, 5 = own). The
# finder ranks whole region tiles, but the old code always put the embark in
# the middle: on a tile at the foot of a mountain that was "Cannot embark
# entirely on water or mountains" every time (16..19,12 in region17, on every
# run since 11-10), and aquifer warnings that another corner of the same tile
# didn't have. So: several placements per tile, the all-mountain/water ones
# ruled out in data, and the game's own warning flags read after each try.

BAD_WARN = ("WATER_TABLE", "HEAVY_WATER_TABLE", "SALT_WATER", "EVIL", "UNDEAD")
PLACE_LUA = CSS + """local x,y,E={x},{y},{e}
local d for _,r in ipairs(df.global.world.world_data.midmap_data.region_details) do if r.pos.x==x and r.pos.y==y then d=r end end
if not d then print('NODETAIL') return end
local cache={{}}
local function bad(dir)
  if cache[dir]==nil then
    local dx,dy=(dir-1)%3-1, 1-(dir-1)//3
    local ok,bt=pcall(dfhack.maps.getBiomeType,x+dx,y+dy)
    local n=ok and df.biome_type[bt] or ''
    cache[dir]=(n:find('MOUNTAIN') or n:find('OCEAN') or n:find('LAKE') or n:find('POOL') or n:find('GLACIER')) and true or false
  end
  return cache[dir]
end
-- midmap rivers: vertical segments active[16][17], horizontal [17][16];
-- mid tile (i,j) holds water when a segment on any of its edges is active
local function river(i,j)
  local ok,w=pcall(function()
    local rv,rh=d.rivers_vertical.active,d.rivers_horizontal.active
    return rv[i][j]~=0 or rv[i][j+1]~=0 or rh[i][j]~=0 or rh[i+1][j]~=0
  end)
  return ok and w
end
local out={{}}
for ox=0,16-E do for oy=0,16-E do
  local land,dirs,seen=0,0,{{}}
  for i=ox,ox+E-1 do for j=oy,oy+E-1 do
    local dir=d.biome[i][j] % 16
    if dir<1 or dir>9 then dir=5 end
    if not bad(dir) then land=land+1 end
    if not seen[dir] then seen[dir]=true dirs=dirs+1 end
  end end
  -- a river or brook through any of its mid tiles (run 409: the region tile
  -- had a river along one edge, the embark went in the middle, the fort got
  -- no surface water at all)
  local wet=0
  for i=ox,ox+E-1 do for j=oy,oy+E-1 do if river(i,j) then wet=1 end end end
  if land>0 then out[#out+1]=ox..','..oy..','..land..','..dirs..','..wet end
end end
print('SF '..d.site_finder_x1..','..d.site_finder_y1..','..d.site_finder_x2..','..d.site_finder_y2)
print('PL '..table.concat(out,' '))"""


def placements(x, y):
    """Offsets (ox, oy) inside region tile (x, y) worth trying, best first:
    all land, the fewest different biomes (an aquifer comes with a biome),
    near the middle. Falls back to the middle and the corners when the
    game hasn't loaded the tile's details."""
    m = 16 - EMBARK
    fallback = [(LO, LO), (0, 0), (m, 0), (0, m), (m, m)]
    out = lua(PLACE_LUA.format(x=x, y=y, e=EMBARK))
    if "PL " not in out:
        return fallback
    full = EMBARK * EMBARK
    cands = []
    for p in out.split("PL ", 1)[1].split():
        try:
            f = list(map(int, p.split(",")))
            ox, oy, land, dirs = f[:4]
        except ValueError:
            continue
        wet = len(f) > 4 and f[4] > 0
        # all land first, then a river/brook on the embark (water first:
        # the owner's rule), then the fewest biomes, then near the middle
        cands.append(((land < full), not wet, dirs, abs(ox - LO) + abs(oy - LO), ox, oy))
    if not cands:
        return []          # all of it is mountain or water: nowhere to embark
    cands.sort()
    any_wet = any(not c[0] and not c[1] for c in cands)
    if any_wet:
        log(f"new fort: ({x},{y}) has a river or brook on {sum(1 for c in cands if not c[0] and not c[1])} placements; trying those first")
    # the site finder's own match inside this tile first (it checked the
    # finder's settings, aquifer included, on exactly that rectangle), unless
    # it is dry and a wet placement exists
    picked = []
    sf = re.search(r"SF (-?\d+),(-?\d+),(-?\d+),(-?\d+)", out)
    if sf:
        fx, fy = int(sf.group(1)), int(sf.group(2))
        ok = {(c[4], c[5]) for c in cands if not c[0] and (c[1] is False or not any_wet)}
        if 0 <= fx <= 16 - EMBARK and 0 <= fy <= 16 - EMBARK and (fx, fy) in ok:
            picked.append((fx, fy))
    # then spread the tries out: skip offsets next to one already picked
    for c in cands:
        if all(abs(c[4] - p[0]) + abs(c[5] - p[1]) >= max(2, EMBARK) for p in picked):
            picked.append((c[4], c[5]))
        if len(picked) >= 4:
            break
    return picked


def warn_flags():
    out = lua(CSS + "local t={} for _,k in ipairs({'GENERIC','WATER_TABLE','HEAVY_WATER_TABLE','SALT_WATER','LARGE','SMALL','DEAD_CIV','SAVAGE','EVIL','UNDEAD'}) do if v.warn_flags[k] then t[#t+1]=k end end print('WF '..table.concat(t,','))")
    if "WF" not in out:
        return None
    return {w for w in out.split("WF", 1)[1].strip().split(",") if w}


def map_click_points():
    """Tiles on the map part of the embark screen. Any map tile will do: the
    screen embarks at its location fields, not where the mouse is."""
    out = lua("local w,h=dfhack.screen.getWindowSize() print('WH',w,h)")
    m = re.search(r"WH (\d+) (\d+)", out or "")
    w, h = (int(m.group(1)), int(m.group(2))) if m else (160, 60)
    return [(120, 40), (w // 2, h // 2), (w // 3, h // 2)]


def set_location(x, y, ox, oy, zoom=False):
    zoom_lua = f"v.doing_site_finder=false v.zoomed_in=true v.zoom_cent_x={x} v.zoom_cent_y={y} v.region_cent_x={x} v.region_cent_y={y} " if zoom else ""
    lua(CSS + f"""local l=v.location l.region_pos.x={x} l.region_pos.y={y} {zoom_lua}
l.embark_pos_min.x={x}*16+{ox} l.embark_pos_min.y={y}*16+{oy} l.embark_pos_max.x={x}*16+{ox + EMBARK - 1} l.embark_pos_max.y={y}*16+{oy + EMBARK - 1} v.embark_dx={EMBARK} v.embark_dy={EMBARK}
print('OK')""")


def try_place(x, y, ox, oy):
    """One placement. Returns "ok", or why it wasn't taken: "aquifer",
    "salt", "evil", "terrain" (all water or mountain), "click" (the map
    click did nothing), "other"."""
    set_location(x, y, ox, oy, zoom=True)
    time.sleep(2)
    d = dump()
    if "Click on the map to embark" not in d:
        if not click_last("Embark"):
            return "other"
        time.sleep(2)
    for cx, cy in map_click_points():
        set_location(x, y, ox, oy)
        dfhack(SCREEN, "tile", str(cx), str(cy))
        time.sleep(4)
        if focus().startswith("setupdwarfgame") or focus().startswith("dwarfmode"):
            return "ok"
        d = dump()
        flags = warn_flags() or set()
        low = d.lower()
        if "entirely on water or mountains" in low:
            return "terrain"
        if flags or "Confirm" in d or "quifer" in d:
            break       # the game answered with a warning
        # still "Click on the map to embark" and nothing else: the click
        # missed the map; try another spot
    else:
        return "click"
    bad = sorted(flags & set(BAD_WARN))
    # text too, in case the flags are not set the way we expect
    if not bad:
        for w, k in (("aquifer", "WATER_TABLE"), ("salt", "SALT_WATER"), ("evil", "EVIL"), ("undead", "UNDEAD")):
            if w in low:
                bad.append(k)
    if not bad and "Confirm" in d:
        # savage land only means big animals; a dead civ or a big/small site
        # is fine too
        click("Confirm", must=False)
        time.sleep(4)
        if focus().startswith("setupdwarfgame") or focus().startswith("dwarfmode"):
            log(f"new fort: ({x},{y}) +{ox},{oy} taken despite warnings {sorted(flags) or 'savage'}")
            return "ok"
        d = dump()
    log(f"new fort: ({x},{y}) +{ox},{oy} not taken: flags {sorted(flags)} {[l.split(chr(9), 1)[-1].strip() for l in d.splitlines()[:2]]}")
    click("Abort", must=False)
    time.sleep(2)
    if any(k in bad for k in ("WATER_TABLE", "HEAVY_WATER_TABLE")):
        return "aquifer"
    if "SALT_WATER" in bad:
        return "salt"
    if bad:
        return "evil"
    return "other"


def try_embark(x, y):
    """Try the good placements of region tile (x, y). Returns None when the
    game took one, else why the whole tile is no good."""
    places = placements(x, y)
    if not places:
        return "all water or mountain"
    why = []
    for ox, oy in places:
        r = try_place(x, y, ox, oy)
        if r == "ok":
            return None
        why.append(r)
        if r in ("salt", "evil"):
            break       # the whole tile shares it
    common = max(set(why), key=why.count)
    return {"aquifer": "an aquifer at every placement tried", "terrain": "all water or mountain",
            "click": "the embark click was never taken", "salt": "salt water", "evil": "evil or undead",
            "other": "the game turned it down"}[common]


def click_last(text):
    out = (dfhack(SCREEN, "clicklast", text) or "").strip()
    log(f"new fort: clicklast {text!r}: {out[:60]}")
    return "NOTFOUND" not in out


REJECTED = Path(__file__).with_name("logs") / "rejected_sites.json"


def rejected():
    try:
        # (x, y) pairs: the reason is kept in the file for people, not compared
        # (with it in the tuple nothing ever matched, and no site was skipped)
        return {(t[1], t[2]) for t in json.loads(REJECTED.read_text(encoding="utf-8")) if t[0] == WORLD}
    except (OSError, ValueError):
        return set()


def reject(x, y, why):
    try:
        lst = json.loads(REJECTED.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        lst = []
    lst.append([WORLD, x, y, why])
    REJECTED.write_text(json.dumps(lst), encoding="utf-8")


class WorldUsedUp(Failed):
    pass


def embark():
    near = old_site_pos()
    open_world()
    bad = rejected()
    found = find_sites(near)
    sites = [t for t in found if tuple(t) not in bad]
    log(f"new fort: {len(sites)} of {len(found)} ranked sites not tried before in {WORLD}")
    if not sites:
        raise WorldUsedUp(f"every good site in {WORLD} has been tried")
    chosen = None
    for x, y in sites[:15]:
        why = try_embark(x, y)
        if why is None:
            log(f"new fort: embarking at region tile ({x},{y})")
            chosen = (x, y)
            break
        # remember it, so the next run doesn't try the same tiles again (the
        # same five failed the same way on every run for four days)
        reject(x, y, why)
        log(f"new fort: ({x},{y}) rejected before embark: {why}")
    if not chosen:
        raise WorldUsedUp(f"the 15 best sites left in {WORLD} could not be embarked on")
    # "Play now" if the preparation screen appears, then the arrival popup
    end = time.time() + 10 * 60
    while time.time() < end:
        f = focus()
        if f.startswith("setupdwarfgame"):
            click("Play now!", must=False)
        elif f.startswith("dwarfmode"):
            break
        time.sleep(5)
    wait_focus("dwarfmode", 60)
    time.sleep(5)
    click("Okay", must=False)
    time.sleep(3)
    return chosen


def to_title():
    """From the embark map back to the title screen: right click (the screen
    says "Right click to abort") until the game asks, or the title shows.
    DF 53 ignores simulated keys here, so this is mouse clicks and buttons."""
    for _ in range(6):
        f = focus()
        if f.startswith("title"):
            return
        for t in ("Abort", "Return to title", "Back", "Yes"):
            if click(t, must=False):
                break
        else:
            dfhack(SCREEN, "rclick", "120", "40")
        time.sleep(3)
    wait_focus("title", 60)


def map_problem():
    """Reasons this map is no good, checked on the real map right after
    embark (the site finder's 'Aquifer: No' let Boardghosts through with an
    aquifer 6 levels down)."""
    out = lua("local n=0 for _,b in ipairs(df.global.world.map.map_blocks) do if b.flags.has_aquifer then n=n+1 end end print('AQ '..n)")
    m = re.search(r"AQ (\d+)", out or "")
    if m and int(m.group(1)) > 0:
        return f"an aquifer ({m.group(1)} map blocks)"
    return None


def start_df_ai():
    dfhack("load", "df-ai")
    dfhack("enable", "df-ai")
    lua("df.global.pause_state = false")
    end = time.time() + 300
    log_path = Path(CFG["df_dir"]) / "df-ai.log"
    start = log_path.stat().st_size if log_path.exists() else 0
    while time.time() < end:
        if log_path.exists() and log_path.stat().st_size > start:
            with log_path.open("rb") as f:
                f.seek(start)
                if b"Planning complete" in f.read():
                    break
        time.sleep(10)
    else:
        log("new fort: df-ai did not report 'Planning complete!' within 5 min")
    for cmd in (["enable", "spectate"], ["dfai-spectate-keeper", "start"], ["dfai-follow-label-only"],
                ["overlay", "enable", "dfai-room-tour.label"], ["dfai-room-tour", "start"],
                ["spectate", "set", "tooltip-follow", "false"],
                ["dfai-fps", "start"]):
        dfhack(*cmd)
    remember_site()
    name = lua("local s=dfhack.world.getCurrentSite() print(dfhack.df2utf(dfhack.translation.translateName(s.name,true))..'	'..dfhack.df2utf(dfhack.translation.translateName(s.name,false)))")
    log(f"new fort: {name} is up; df-ai running")
    return name


def run(mode="retire", world=False):
    try:
        status("starting: " + ("retire, new world, new fort" if world else mode), running=True, error=None, mode=mode, world_mode=world)
        if not world:
            follow_game_world()
        if mode != "title":
            remember_site()
            status("ending the fort")
            end_fort(abandon=(mode == "abandon"))
        if world:
            new_world()
        made_world = world
        attempt = 0
        while attempt < 4:
            status("embarking" if not attempt else f"embarking (try {attempt + 1})")
            reset_fort_files()
            try:
                x, y = embark()
            except WorldUsedUp as e:
                # this world has no embarkable site left: a fresh one, once
                # per run, rather than leaving the stream on the embark map
                if made_world or not CFG.get("auto_new_world", True):
                    raise
                status(f"{e}; making a new world")
                sup.notify(f"{e}, so I'm generating a new world for the next fort (this takes a while).")
                to_title()
                new_world()
                made_world = True
                continue
            why = map_problem()
            if not why:
                status("starting df-ai")
                name = start_df_ai()
                if "disabled" not in (dfhack("plug", "df-ai") or "disabled"):
                    status(f"done: {name}", running=False)
                    return name
                why = "df-ai could not fit its plan to this map"
            log(f"new fort: ({x},{y}) rejected after embark: {why}; abandoning it at once")
            reject(x, y, why)
            if attempt == 3:
                raise Failed(f"four sites in a row were no good (last: {why})")
            end_fort(abandon=True)
            attempt += 1
    except Failed as e:
        status(f"FAILED: {e}", running=False, error=str(e))
        log(f"new fort FAILED: {e}")
        sup.notify(f"starting a new fort failed: {e}. Needs a human (or me) to finish by hand.", ping=True)
        return None


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group()
    g.add_argument("--abandon", action="store_true")
    g.add_argument("--title", action="store_true")
    ap.add_argument("--new-world", action="store_true", help="generate a new world before embarking")
    a = ap.parse_args()
    r = run("abandon" if a.abandon else "title" if a.title else "retire", world=a.new_world)
    sys.exit(0 if r else 1)
