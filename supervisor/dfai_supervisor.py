#!/usr/bin/env python3
"""df-ai game manager: keeps an unattended Dwarf Fortress + df-ai session alive.

Runs outside the game and talks to it through DFHack's dfhack-run.
  - crash recovery: DF process gone (or DFHack unresponsive) -> relaunch via
    Steam, load the newest save, re-enable df-ai
  - freeze recovery: game unpaused but the clock stopped -> close popups,
    then restart if it stays frozen
  - stuck-paused alert: paused for a long time while df-ai is on
  - diplomacy: opens and answers diplomat meetings (dfai-diplomacy.lua)
  - a quicksave every 20 min (bounds crash loss) and save backups on a timer
  - alerts via a notify file that a Discord cron job posts

Usage:  python dfai_supervisor.py            # run forever
        python dfai_supervisor.py --once     # print one status line and exit
Stdlib only.
"""
import hashlib, json, os, shutil, subprocess, sys, time
from datetime import datetime
from pathlib import Path

CFG = {
    "df_dir": r"C:\Program Files (x86)\Steam\steamapps\common\Dwarf Fortress",
    "save_dir": os.path.expandvars(r"%APPDATA%\Bay 12 Games\Dwarf Fortress\save"),
    "backup_dir": os.path.expandvars(r"%USERPROFILE%\DFBackups"),
    "notify_file": os.path.expandvars(r"%LOCALAPPDATA%\hermes\cache\dfai_notify.txt"),
    "mention": "",              # e.g. "<@your discord user id>" (set it in supervisor.json)
    "steam_app_id": "975370",
    "poll_s": 20,
    "freeze_s": 180,            # unpaused with no clock progress this long = frozen
    "paused_alert_s": 900,      # paused this long with df-ai on = alert once
    "unresponsive_s": 300,      # DF running but DFHack not answering this long = hung
    "quicksave_every_s": 20 * 60,  # bounds what a crash can lose
    "backup_every_s": 3 * 3600,
    "backups_keep": 6,
    "max_restarts_per_hour": 3,
    "launch_timeout_s": 300,
    "load_timeout_s": 600,
    "auto_new_fort": True,      # a fallen fort is abandoned and a new one embarked nearby (new_fort.py)
    "after_fall": "",           # "new_world": the next fallen fort is followed by a NEW world (one time; then cleared)
    "world_folder": "region58", # the world new forts embark in
    "obs_keeper": False,        # true = restart OBS and start streaming if it closes/crashes (obs_keeper.py)
}
CFG_FILE = Path(__file__).with_name("supervisor.json")
if CFG_FILE.exists():
    CFG.update(json.loads(CFG_FILE.read_text(encoding="utf-8-sig")))

LOG = Path(__file__).with_name("supervisor.log")
DFHACK_RUN = str(Path(CFG["df_dir"]) / "hack" / "dfhack-run.exe")
DF_EXE = "Dwarf Fortress.exe"

STATUS_LUA = r"""
local t = {}
t.focus = dfhack.gui.getCurFocus(true)[1] or '?'
t.map = dfhack.isMapLoaded()
if t.map then
  t.year = df.global.cur_year
  t.tick = df.global.cur_year_tick
  t.paused = df.global.pause_state
  t.popups = #df.global.world.status.popups
  t.save = df.global.world.cur_savegame.save_dir
  local n = 0
  for _, u in ipairs(df.global.world.units.active) do
    if dfhack.units.isCitizen(u) then n = n + 1 end
  end
  t.citizens = n
end
local parts = {}
for k, v in pairs(t) do parts[#parts + 1] = k .. '=' .. tostring(v) end
print('STATUS ' .. table.concat(parts, ';'))
"""

CLOSE_POPUPS_LUA = r"""
local p = df.global.world.status.popups
local n = #p
for i = n - 1, 0, -1 do local m = p[i]; p:erase(i); m:delete() end
print('closed ' .. n)
"""


def log(msg):
    line = f"{datetime.now():%Y-%m-%d %H:%M:%S} {msg}"
    print(line, flush=True)
    with LOG.open("a", encoding="utf-8") as f:
        f.write(line + "\n")


def notify(msg, ping=False):
    log("NOTIFY " + msg)
    text = (CFG["mention"] + " " if ping else "") + "**df-ai game manager:** " + msg + "\n"
    try:
        with open(CFG["notify_file"], "a", encoding="utf-8") as f:
            f.write(text)
    except OSError as e:
        log(f"notify write failed: {e}")


def dfhack(*args, timeout=30):
    """Run a DFHack command. Returns its output, or None if DFHack didn't answer."""
    try:
        r = subprocess.run([DFHACK_RUN, *args], capture_output=True, timeout=timeout,
                           cwd=CFG["df_dir"])
    except (subprocess.TimeoutExpired, OSError):
        return None
    out = (r.stdout + r.stderr).decode("utf-8", "replace")
    if r.returncode != 0 and "STATUS" not in out and not out.strip():
        return None
    return out


def status():
    out = dfhack("lua", STATUS_LUA)
    if out is None:
        return None
    for line in out.splitlines():
        if line.startswith("STATUS "):
            d = {}
            for kv in line[7:].strip().split(";"):
                if "=" in kv:
                    k, v = kv.split("=", 1)
                    d[k] = {"true": True, "false": False}.get(v, int(v) if v.lstrip("-").isdigit() else v)
            return d
    return None


def ai_enabled():
    out = dfhack("enable") or ""
    for line in out.splitlines():
        if line.strip().startswith("df-ai:"):
            return line.strip().endswith("on")
    return None


def df_running():
    r = subprocess.run(["tasklist", "/FI", f"IMAGENAME eq {DF_EXE}", "/NH"],
                       capture_output=True, text=True)
    return DF_EXE.lower() in r.stdout.lower()


def kill_df():
    subprocess.run(["taskkill", "/F", "/IM", DF_EXE], capture_output=True)
    for _ in range(30):
        if not df_running():
            return
        time.sleep(1)


def newest_save():
    best = None
    for p in Path(CFG["save_dir"]).iterdir():
        if not p.is_dir() or p.name == "current" or not any(p.glob("world.*")):
            continue
        m = max((f.stat().st_mtime for f in p.iterdir()), default=0)
        if best is None or m > best[0]:
            best = (m, p.name)
    return best[1] if best else None


# Saves that crashed DF while (or soon after) loading. 2026-12-10 the swap's
# quicksave crashed DF 3 times ~17 s into the load and the supervisor kept
# retrying it; an older autosave loaded fine. A save that crashed
# load_crash_limit times is skipped for the next-newest whole save of the
# same fort. Keyed by folder + newest-file mtime, so a fresh save in the same
# slot starts clean.
LOAD_CRASHES = Path(__file__).parent / "logs" / "load_crashes.json"
LOAD_STATE = {"save": None, "at": 0.0, "crashed": False}


def save_mtime(name):
    p = Path(CFG["save_dir"]) / name
    return int(max((f.stat().st_mtime for f in p.iterdir()), default=0))


def load_crash_book():
    try:
        return json.loads(LOAD_CRASHES.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def note_load_crash(save):
    """DF died while loading `save`, or within load_crash_window_s of it."""
    try:
        m = save_mtime(save)
    except OSError:
        return
    book = load_crash_book()
    e = book.get(save) or {}
    n = (e.get("n", 0) if e.get("mtime") == m else 0) + 1
    book[save] = {"mtime": m, "n": n}
    try:
        LOAD_CRASHES.parent.mkdir(exist_ok=True)
        LOAD_CRASHES.write_text(json.dumps(book), encoding="utf-8")
    except OSError as ex:
        log(f"could not write {LOAD_CRASHES}: {ex}")
    log(f"load crash {n} on {save}")


def save_site(p):
    try:
        return json.loads((p / "df-ai-plan.dat").read_text(encoding="utf-8")).get("site_id")
    except (OSError, ValueError, AttributeError):
        return None


def pick_save():
    """The newest save, unless it keeps crashing DF on load: then the newest
    whole save of the same fort (file count >= 80% of that fort's biggest)
    that hasn't. Only called while DF is down (never reads a save DF writes)."""
    newest = newest_save()
    if not newest:
        return None
    book = load_crash_book()
    limit = CFG.get("load_crash_limit", 2)

    def bad(name):
        e = book.get(name)
        try:
            return bool(e) and e.get("mtime") == save_mtime(name) and e.get("n", 0) >= limit
        except OSError:
            return True
    if not bad(newest):
        return newest
    root = Path(CFG["save_dir"])
    site = save_site(root / newest)
    cands = []
    for p in root.iterdir():
        if not p.is_dir() or p.name in ("current", newest) or p.name.endswith("_tmp") or not any(p.glob("world.*")):
            continue
        if site is not None and save_site(p) != site:
            continue
        files = [f for f in p.iterdir() if f.is_file()]
        cands.append((max((f.stat().st_mtime for f in files), default=0), len(files), p.name))
    if not cands:
        return newest
    big = max(c for _, c, _ in cands)
    for _, c, name in sorted(cands, reverse=True):
        if c >= 0.8 * big and not bad(name):
            return name
    return newest


def wait_for(pred, timeout, step=5):
    end = time.time() + timeout
    while time.time() < end:
        v = pred()
        if v:
            return v
        time.sleep(step)
    return None


TITLE_LUA = "local t=dfhack.gui.getViewscreenByType(df.viewscreen_titlest,0) or qerror('no title screen'); "


def load_save(folder):
    """Load a save from the title screen. DFHack's load-save script is broken on
    DF 53 and simulated keys are ignored, so this clicks on-screen text (window
    size independent) after scrolling the lists by data."""
    path = (Path(CFG["save_dir"]) / folder).as_posix()
    out = dfhack("lua", TITLE_LUA + f"""
for _,h in ipairs(t.savegame_header) do
  if h.full_path == '{path}' then print('WORLD '..h.world_name) return end
end
print('NOSAVE')""") or ""
    if "WORLD " not in out:
        log(f"load_save: {folder} not in the title screen's save list: {out.strip()[:200]}")
        return False
    world = out.split("WORLD ", 1)[1].strip()
    steps = [
        ("dfai-screen", "click", "Continue active game"),
        ("lua", TITLE_LUA + f"""
-- match the world by the save's own header (world names carry accents;
-- quoting them into Lua broke on the escapes)
local wn
for _,h in ipairs(t.savegame_header) do if h.full_path == '{path}' then wn = h.world_name end end
for i,h in ipairs(t.savegame_header_world) do
  if wn and h.world_name == wn then t.scroll_position_world_choice=i print('OK') return end
end"""),
        ("dfai-screen", "click", "World: "),          # first visible row = the scrolled-to world
        ("lua", TITLE_LUA + f"""
for i,h in ipairs(t.savegame_header_game) do
  if h.full_path == '{path}' then t.scroll_position_game_choice=i print('OK') return end
end"""),
        ("dfai-screen", "click", "Folder: "),         # first visible row = the scrolled-to save
    ]
    for args in steps:
        out = (dfhack(*args) or "").strip()
        log(f"load_save {args[0]} {args[-1][:40]!r}: {out[:120]}")
        if "NOTFOUND" in out or ("lua" == args[0] and "OK" not in out):
            return False
        time.sleep(3)
    return True


def install_scripts():
    dst = Path(CFG["df_dir"]) / "dfhack-config" / "scripts"
    dst.mkdir(parents=True, exist_ok=True)
    for f in (Path(__file__).parent / "scripts").glob("*.lua"):
        shutil.copy2(f, dst / f.name)


def place_window():
    """Put the DF window where the stream layout expects it (OBS captures it
    there). Size also lives in prefs/init.txt WINDOWEDX/Y; position doesn't."""
    try:
        import ctypes
        x, y, w, h = CFG.get("window_rect", [510, 0, 1412, 1039])
        u = ctypes.windll.user32
        hwnd = None
        for _ in range(20):
            hwnd = u.FindWindowW(None, "Dwarf Fortress")
            if hwnd:
                break
            time.sleep(1)
        if not hwnd:
            log("place_window: DF window not found")
            return
        u.ShowWindow(hwnd, 9)  # SW_RESTORE
        u.SetWindowPos(hwnd, 0, x, y, w, h, 0x0004 | 0x0010)  # NOZORDER | NOACTIVATE
        log(f"DF window placed at {x},{y} {w}x{h}")
    except Exception as e:
        log(f"place_window failed: {e!r}")


PLUGIN_REC = Path(__file__).with_name("logs") / "dfai_plugin.json"   # written by swap-plugin.sh


def md5(p):
    try:
        return hashlib.md5(Path(p).read_bytes()).hexdigest()
    except OSError:
        return ""


def guard_plugin():
    """Before each launch: is the game folder's DFHack the one our df-ai was
    built for, and is the df-ai there the one swap-plugin.sh installed? A
    Steam update of Dwarf Fortress (53.17, 2026-11-09) is followed by a DFHack
    update, and df-ai built for the old one won't load. Says so once each; it
    never swaps files itself (a df-ai installed by hand is left alone)."""
    try:
        rec = json.loads(PLUGIN_REC.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return
    hack = Path(CFG["df_dir"]) / "hack"
    cur_dfhack = md5(hack / "dfhack.dll")
    cur_dll = md5(hack / "plugins" / "df-ai.plug.dll")
    changed = False
    if cur_dfhack and cur_dfhack != rec.get("dfhack") and rec.get("warned_dfhack") != cur_dfhack:
        notify("Steam updated DFHack (usually for a new Dwarf Fortress version). df-ai has to be rebuilt for it "
               "and installed with swap-plugin.sh, or it won't load.", ping=True)
        rec["warned_dfhack"] = cur_dfhack
        changed = True
    if cur_dll and cur_dll != rec.get("dll") and rec.get("warned_dll") != cur_dll:
        log("df-ai: the plugin in the game folder isn't the one swap-plugin.sh last installed")
        rec["warned_dll"] = cur_dll
        changed = True
    if changed:
        PLUGIN_REC.write_text(json.dumps(rec, indent=1), encoding="utf-8")


def unsupported_df():
    """DFHack's own words when the game is a version it doesn't know."""
    try:
        t = (Path(CFG["df_dir"]) / "stderr.log").read_text(encoding="utf-8", errors="replace")
    except OSError:
        return False
    return "Not a supported DF version" in t


def launch_and_load(save=None):
    """Start DF via Steam, load a save, enable df-ai. Returns True on success."""
    newest = newest_save()
    save = save or pick_save()
    LOAD_STATE["crashed"] = False
    if save and newest and save != newest:
        notify(f"The newest save ({newest}) crashed the game every time it loaded, so I'm loading the "
               f"older {save} instead. Play since that save is lost.", ping=True)
    guard_plugin()
    log(f"launching DF, will load {save}")
    os.startfile(f"steam://rungameid/{CFG['steam_app_id']}")
    st = wait_for(lambda: (s := status()) and s.get("focus", "").startswith("title") and s,
                  CFG["launch_timeout_s"])
    if not st:
        log("DF did not reach the title screen")
        if unsupported_df():
            notify("Steam updated Dwarf Fortress to a version this DFHack doesn't support, so DFHack (and df-ai) "
                   "switched off. It needs a DFHack update and a df-ai rebuild.", ping=True)
        return False
    time.sleep(5)
    place_window()
    if not load_save(save):
        if not df_running():
            LOAD_STATE["crashed"] = True
            note_load_crash(save)
        return False

    def loaded():
        if not df_running():
            return "dead"
        s = status()
        return s if s and s.get("map") else None
    st = wait_for(loaded, CFG["load_timeout_s"], step=10)
    if st == "dead" or (not st and not df_running()):
        log(f"DF died while loading {save}")
        LOAD_STATE["crashed"] = True
        note_load_crash(save)
        return False
    if not st:
        log("save did not finish loading")
        return False
    time.sleep(10)
    dfhack("enable", "df-ai")
    log(f"loaded {save}; df-ai enabled")
    LOAD_STATE.update(save=save, at=time.time())
    return True


def relaunch():
    """launch_and_load(), retried while DF dies during the load, so a save
    that crashes on load falls back to an older one (pick_save)."""
    ok = launch_and_load()
    tries = 1
    while not ok and LOAD_STATE["crashed"] and tries < CFG.get("load_crash_limit", 2) + 1:
        tries += 1
        log(f"DF died during the load; relaunching (try {tries})")
        if df_running():
            kill_df()
        ok = launch_and_load()
    return ok


class Supervisor:
    def __init__(self):
        self.restarts = []
        self.restart_held = False      # hit max_restarts_per_hour: waiting, not exiting
        self.needs_human_at = 0        # last time dfai-diplomacy said NEEDS-HUMAN/STUCK
        self.human_wait_alerted = False
        self.last_tick = None          # (year, tick)
        self.last_progress = time.time()
        self.popups_closed_at = None
        self.paused_since = None
        self.paused_alerted = False
        self.unresponsive_since = None
        self.last_backup = time.time()
        self.last_quicksave = time.time()
        self.seen_crashlogs = self.crashlogs()
        log_path = Path(CFG["df_dir"]) / "df-ai.log"
        self.ai_log_pos = log_path.stat().st_size if log_path.exists() else 0

    def crashlogs(self):
        d = Path(CFG["df_dir"]) / "crashlogs"
        return set(p.name for p in d.glob("*.txt")) if d.exists() else set()

    def restart(self, reason):
        now = time.time()
        # swap-plugin.sh holds relaunches while it copies files into the
        # stopped game (a DFHack update unzips ~1800 files): a relaunch 5 s
        # after the stop once started DF on half-copied files
        hold = Path(__file__).parent / "logs" / "swap-hold"
        if hold.exists() and now - hold.stat().st_mtime < 600:
            if not getattr(self, "hold_logged", False):
                log(f"swap in progress ({reason}): not relaunching until it's done")
                self.hold_logged = True
            return
        self.hold_logged = False
        # a planned restart (swap-plugin.sh installing a new build) is not a
        # crash: it doesn't count against the hourly limit and pings nobody.
        # Test it BEFORE the load-crash check: a swap less than 10 min after
        # the last load stopped DF on purpose, and booking that as "load
        # crash 1" let two quick swaps skip a good save (FIX_PLAN 62)
        planned = Path(__file__).parent / "logs" / "planned-restart"
        is_planned = planned.exists() and now - planned.stat().st_mtime < 900
        if (LOAD_STATE["save"] and now - LOAD_STATE["at"] < CFG.get("load_crash_window_s", 600)
                and not df_running()):
            if not is_planned:
                note_load_crash(LOAD_STATE["save"])
            LOAD_STATE["save"] = None
        if is_planned:
            planned.unlink()
            log(f"planned restart ({reason}): relaunching")
            if df_running():
                kill_df()
            ok = relaunch()
            self.last_progress = time.time()
            self.last_tick = None
            self.unresponsive_since = None
            self.paused_since = None
            log("planned restart: " + ("back up" if ok else "FAILED"))
            if not ok:
                notify("Restart after installing a new df-ai FAILED; the game needs a human.", ping=True)
            return
        self.restarts = [t for t in self.restarts if now - t < 3600]
        if len(self.restarts) >= CFG["max_restarts_per_hour"]:
            # hold restarts until the oldest one leaves the hour window, but
            # keep running (quicksaves, helpers, diplomacy, crash watch): on
            # 2026-12-11 an exit here left the fort unwatched for 7 hours
            until = min(self.restarts) + 3600
            if not self.restart_held:
                self.restart_held = True
                notify(f"{reason}. Already restarted {len(self.restarts)} times this hour, so I'm "
                       f"holding restarts until {datetime.fromtimestamp(until):%H:%M} "
                       "(still watching the game).", ping=True)
            elif now - getattr(self, "held_logged", 0) > 600:
                log(f"restart held until {datetime.fromtimestamp(until):%H:%M}: {reason}")
            if now - getattr(self, "held_logged", 0) > 600:
                self.held_logged = now
            return
        self.restart_held = False
        self.restarts.append(now)
        new_logs = self.crashlogs() - self.seen_crashlogs
        self.seen_crashlogs |= new_logs
        extra = f" (crash log: {', '.join(sorted(new_logs))})" if new_logs else ""
        notify(f"{reason}{extra}. Restarting the game...", ping=True)
        if df_running():
            kill_df()
        ok = relaunch()
        self.last_progress = time.time()
        self.last_tick = None
        self.unresponsive_since = None
        self.paused_since = None
        notify("Back up and df-ai is running again." if ok else
               "Restart FAILED; the game needs a human (I keep watching and retry within the hourly limit).",
               ping=not ok)

    def check_save(self):
        """A finished save is a whole folder. 2026-12-01: the 00:30 save stuck as
        'autosave 1_tmp' (a reader held a file open during DF's rename) and
        every save for 8 hours copied from it and came out 9 files of 54."""
        root = Path(CFG["save_dir"])
        try:
            dirs = [d for d in root.iterdir() if d.is_dir() and d.name != "current"]
            stuck = [d.name for d in dirs if d.name.endswith("_tmp") and time.time() - d.stat().st_mtime > 150]
            saves = [d for d in dirs if (d / "df-ai-plan.dat").exists() or d.name.startswith("autosave")]
            newest = max(saves, key=lambda d: d.stat().st_mtime, default=None)
            count = sum(1 for f in newest.iterdir() if f.is_file()) if newest else 0
        except OSError as e:
            log(f"save check failed: {e}")
            return
        site = None
        try:
            site = json.loads((newest / "df-ai-plan.dat").read_text(encoding="utf-8")).get("site_id")
        except (OSError, ValueError, AttributeError):
            pass
        if site != getattr(self, "good_save_site", None):
            self.good_save_site, self.good_save_files = site, 0     # a new fort: new baseline
        good = getattr(self, "good_save_files", 0)
        short = good and count < good * 0.8
        if stuck or short:
            msg = (f"The last save looks broken: " + (f"{', '.join(stuck)} never finished; " if stuck else "")
                   + f"'{newest.name if newest else '?'}' holds {count} files (a whole save had {good}). "
                   "Saves copy from the one before, so they'll stay broken until it's fixed.")
            log("SAVE CHECK: " + msg)
            if not getattr(self, "save_alarmed", False):
                self.save_alarmed = True
                notify(msg, ping=True)
        else:
            self.save_alarmed = False
            self.good_save_files = max(count, int(good * 0.9))
            log(f"save check: {newest.name if newest else '?'} whole ({count} files)")

    def backup(self, st):
        save = st.get("save")
        src = Path(CFG["save_dir"]) / str(save)
        if not save or not src.is_dir():
            return
        # copy only a folder that isn't being written right now
        newest = max((f.stat().st_mtime for f in src.rglob("*") if f.is_file()), default=0)
        if time.time() - newest < 60:
            return
        dst_root = Path(CFG["backup_dir"])
        dst = dst_root / f"{save}-{datetime.now():%Y%m%d-%H%M}"
        shutil.copytree(src, dst)
        backups = sorted((p for p in dst_root.iterdir() if p.is_dir()), key=lambda p: p.stat().st_mtime)
        for old in backups[:-CFG["backups_keep"]]:
            shutil.rmtree(old, ignore_errors=True)
        self.last_backup = time.time()
        log(f"backup -> {dst}")

    def diplomacy(self):
        """Answer diplomat meetings (DF 53 waits for a click on the DIPLOMACY
        alert; unanswered diplomats leave unhappy). A few steps per poll."""
        for _ in range(12):
            out = (dfhack("dfai-diplomacy") or "").strip()
            if not out or out.startswith("IDLE") or out.startswith("WAITING"):
                return
            log(f"diplomacy: {out[:300]}")
            if out.startswith("NEEDS-HUMAN") or out.startswith("STUCK"):
                self.needs_human_at = time.time()
                if not getattr(self, "dip_alerted", False):
                    notify(f"a diplomat meeting needs a human: {out[:200]}", ping=True)
                    self.dip_alerted = True
                return
            self.dip_alerted = False
            time.sleep(2)

    def watch_ai_log(self):
        """Forward notable df-ai log lines (strange moods, deaths) to Discord."""
        path = Path(CFG["df_dir"]) / "df-ai.log"
        if not path.exists():
            return
        size = path.stat().st_size
        if size < self.ai_log_pos:          # log was rotated/truncated
            self.ai_log_pos = 0
        if size == self.ai_log_pos:
            return
        with path.open("rb") as f:
            f.seek(self.ai_log_pos)
            chunk = f.read(size - self.ai_log_pos).decode("utf-8", "replace")
        self.ai_log_pos = size
        for line in chunk.splitlines():
            # strange moods are handled by df-ai and, if one gets stuck, by the
            # mood watchdog (an agent job): log them, don't post them to Discord
            if "[MOOD]" in line and "needs" in line:
                log("mood: " + line.split("[MOOD]", 1)[1].strip()[:300])

    def fort_fell(self, mode):
        """The fort is gone: abandon it (if the game still shows it) and embark
        a new one - in a brand-new world when after_fall says so (one time)."""
        world = CFG.get("after_fall") == "new_world"
        notify("the fort has fallen (no citizens left). " + ("Generating a NEW WORLD and embarking a new fort in it."
               if world else "Abandoning it and embarking a new fort nearby."), ping=True)
        import new_fort
        name = new_fort.run(mode, world=world)
        if world and name:
            try:   # one time only: later falls embark in the new world
                cfg = json.loads(CFG_FILE.read_text(encoding="utf-8-sig")) if CFG_FILE.exists() else {}
                cfg["after_fall"] = ""
                CFG_FILE.write_text(json.dumps(cfg, indent=2), encoding="utf-8")
                CFG["after_fall"] = ""
            except (OSError, ValueError) as e:
                log(f"after_fall: could not clear it: {e}")
        self.last_progress = time.time()
        if name:
            notify(f"new fort {name.split(chr(9))[0]} embarked{' in a new world' if world else ''}; df-ai is running it.", ping=True)

    # the stream's helper pages: port -> (script, args, log). Stopping the
    # helpers to restart the manager alone took them all down for an hour on
    # 2026-11-09 (the broadsheet on the stream went blank, the desk was gone).
    HELPERS = {8765: ("overlay.py", [], "overlay.log"), 8780: ("lan_proxy.py", ["8780"], "lan_proxy.log"),
               8767: ("overseer.py", [], "overseer.log"), 8766: ("gamefeed.py", [], "gamefeed.log"),
               8769: ("dnn.py", [], "dnn.log")}

    def keep_helpers(self):
        """Every few minutes: restart any helper page that isn't listening."""
        import socket
        now = time.time()
        if now - getattr(self, "helpers_checked", 0) < 180:
            return
        self.helpers_checked = now
        here = Path(__file__).parent
        for port, (script, args, logname) in self.HELPERS.items():
            s = socket.socket()
            s.settimeout(2)
            try:
                up = s.connect_ex(("127.0.0.1", port)) == 0
            finally:
                s.close()
            if up:
                continue
            try:
                logf = open(here / "logs" / logname, "a", encoding="utf-8")
                subprocess.Popen([sys.executable, "-u", script] + args, cwd=str(here), stdout=logf, stderr=subprocess.STDOUT,
                                 creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
                log(f"{script} was not running (port {port}); started it")
                notify(f"The {script.replace('.py', '')} page (port {port}) had stopped; started it again.")
            except OSError as e:
                log(f"could not start {script}: {e!r}")

    def step(self):
        now = time.time()
        self.keep_helpers()
        if self.obs:
            try:
                self.obs.step()
            except Exception as e:
                log(f"obs keeper error: {e!r}")
        if not df_running():
            self.restart("Dwarf Fortress is not running (crashed?)")
            return
        # a new fort / new world is being made (new_fort.py, e.g. from the
        # Overseer's Desk): world generation can keep DFHack busy for a long
        # time, so don't take a slow answer for a hang
        try:
            nf = json.loads((Path(__file__).with_name("logs") / "new_fort_status.json").read_text(encoding="utf-8"))
            if nf.get("running") and now - (Path(__file__).with_name("logs") / "new_fort_status.json").stat().st_mtime < 4 * 3600:
                self.unresponsive_since = None
                self.last_progress = now
                return
        except (OSError, ValueError):
            pass
        st = status()
        if st is None:
            self.unresponsive_since = self.unresponsive_since or now
            if now - self.unresponsive_since > CFG["unresponsive_s"]:
                self.restart(f"DFHack hasn't answered for {int(now - self.unresponsive_since)}s (game hung)")
            return
        self.unresponsive_since = None
        if not st.get("map"):
            # a fort that just fell can drop the game straight back to the title
            # screen: the last time we saw it, it had (almost) nobody left
            lc, lc_at = getattr(self, "last_citizens", None), getattr(self, "last_citizens_at", 0)
            if (lc is not None and lc <= 3 and now - lc_at < 3600 and "title" in str(st.get("focus", ""))
                    and CFG.get("auto_new_fort", True)):
                self.title_since = getattr(self, "title_since", None) or now
                if now - self.title_since > 120:
                    self.title_since, self.last_citizens = None, None
                    self.fort_fell(mode="title")
                    return
            else:
                self.title_since = None
            # title screen / menus: a human (or df-ai's embark) is doing something
            self.last_progress = now
            return
        if st.get("citizens") is not None:
            self.last_citizens, self.last_citizens_at = st.get("citizens"), now

        # a fallen fort (no citizens left): abandon it and embark a new one nearby
        if st.get("citizens") == 0 and CFG.get("auto_new_fort", True):
            self.no_citizens_since = getattr(self, "no_citizens_since", None) or now
            if now - self.no_citizens_since > 180:
                self.no_citizens_since = None
                self.fort_fell(mode="abandon")
                return
        else:
            self.no_citizens_since = None

        cur = (st.get("year"), st.get("tick"))
        if cur != self.last_tick:
            self.last_tick = cur
            self.last_progress = now
            self.popups_closed_at = None
            self.human_wait_alerted = False
        if st.get("paused"):
            self.last_progress = now   # paused isn't frozen
            self.paused_since = self.paused_since or now
            if (not self.paused_alerted and ai_enabled() is not False
                    and now - self.paused_since > CFG["paused_alert_s"]):
                notify(f"the game has been paused for {int((now - self.paused_since) / 60)} min "
                       f"(screen: {st.get('focus')}). df-ai may be stuck.", ping=True)
                self.paused_alerted = True
        else:
            self.paused_since = None
            self.paused_alerted = False
            stalled = now - self.last_progress
            if stalled > CFG["freeze_s"]:
                if self.popups_closed_at is None:
                    out = dfhack("lua", CLOSE_POPUPS_LUA) or ""
                    self.popups_closed_at = now
                    log(f"frozen {int(stalled)}s on {st.get('focus')}, popups={st.get('popups')}: {out.strip()}")
                elif now - self.needs_human_at < 120:
                    # a reload brings the same meeting straight back (2026-12-11:
                    # 5 reloads, each losing play, then the restart cap): wait
                    if not self.human_wait_alerted:
                        self.human_wait_alerted = True
                        notify(f"the game is waiting on a screen only a human can answer ({st.get('focus')}); "
                               "not reloading, since the same meeting would come back. Answer it in the game.",
                               ping=True)
                        log(f"frozen on a needs-human screen ({st.get('focus')}): waiting, no restart")
                elif now - self.popups_closed_at > 2 * CFG["freeze_s"]:
                    self.restart(f"game clock frozen for {int(stalled)}s on screen {st.get('focus')}")
                    return

        self.diplomacy()
        self.watch_ai_log()

        # room tour points of interest from df-ai's plan (dfai_poi.py)
        if now - getattr(self, "last_poi", 0) > 600:
            self.last_poi = now
            try:
                import importlib
                import dfai_poi
                importlib.reload(dfai_poi)   # pick up edits without restarting the supervisor
                dfai_poi.main()
            except Exception as e:
                log(f"poi refresh failed: {e!r}")

        if (now - self.last_quicksave > CFG["quicksave_every_s"] and not st.get("paused")
                and now - self.last_progress < CFG["freeze_s"]):
            self.last_quicksave = now
            self.save_checked = False
            out = (dfhack("quicksave", timeout=120) or "").strip()
            log(f"quicksave: {out[:100]}")
        elif not getattr(self, "save_checked", True) and now - self.last_quicksave > 180:
            self.save_checked = True
            self.check_save()

        # never copy a save while DF may be writing one (it holds the folders open)
        if now - self.last_backup > CFG["backup_every_s"] and now - self.last_quicksave > 180:
            try:
                self.backup(st)
            except OSError as e:
                log(f"backup failed: {e}")
                self.last_backup = now

    def run(self):
        self.obs = None
        if CFG.get("obs_keeper"):
            from obs_keeper import ObsKeeper
            self.obs = ObsKeeper(CFG, log, notify)
            log("obs keeper on: OBS will be restarted and set streaming if it closes")
        install_scripts()
        log("started; watching the game.")
        while True:
            try:
                self.step()
            except SystemExit:
                raise
            except Exception as e:   # never die on a transient error
                log(f"error: {e!r}")
            time.sleep(CFG["poll_s"])


if __name__ == "__main__":
    if "--load" in sys.argv:
        install_scripts()
        print("loaded:", load_save(sys.argv[sys.argv.index("--load") + 1]))
    elif "--once" in sys.argv:
        print("running:", df_running(), "status:", status(), "newest save:", newest_save(),
              "would load:", pick_save())
    else:
        Supervisor().run()
