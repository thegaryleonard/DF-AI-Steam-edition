#!/bin/bash
# Install a freshly built df-ai without hot-reloading it (unload can hang DF
# on a big fort): quicksave, wait for the save, stop DF, copy the plugin, and
# let the supervisor relaunch the game and load that save.
# Usage: bash supervisor/swap-plugin.sh   (run build-local.sh first, no "install")
# DFHACK_ZIP=<path of an official DFHack Windows zip ON THE GAME HOST> also
# installs that DFHack while the game is stopped (backup of hack/ and dfhooks*
# first); build the plugins against the same tag (DFHACK=<tree> build-local.sh).
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
DF="/c/Program Files (x86)/Steam/steamapps/common/Dwarf Fortress"
B="${DFAI_PLUGIN_DIR:-/c/dfbuild/dfhack-5318r1/build/plugins/external/df-ai}"
# Game on another machine: supervisor/remote_host.txt (gitignored) holds
# "<ssh host> <repo path there>", e.g. "gamepc C:/Users/you/dfai-stream/df-ai".
# Then the files go over by scp and this script runs there (Git Bash).
if [ -z "${DFAI_ON_HOST:-}" ] && [ -s "$HERE/remote_host.txt" ]; then
  read -r RH RREPO < "$HERE/remote_host.txt"
  ssh -o BatchMode=yes "$RH" "if not exist \"${RREPO//\//\\}\\build-drop\" mkdir \"${RREPO//\//\\}\\build-drop\"" >/dev/null
  scp -q "$B"/df-ai.plug.dll "$B"/df-ai.plug.pdb "$B"/dfai_missions.plug.dll "$B"/dfai_portrait.plug.dll "$RH:$RREPO/build-drop/" && scp -q "$HERE/df-ai-plugin.lua" "$HERE/swap-plugin.sh" "$RH:$RREPO/supervisor/" || { echo "copy to $RH failed"; exit 1; }
  ZIPSET=""; [ -n "${DFHACK_ZIP:-}" ] && ZIPSET="set DFHACK_ZIP=$DFHACK_ZIP&& "
  [ -n "${DF_DELTA:-}" ] && ZIPSET="${ZIPSET}set DF_DELTA=$DF_DELTA&& "
  exec ssh -o BatchMode=yes "$RH" "set DFAI_ON_HOST=1&& set DFAI_PLUGIN_DIR=$RREPO/build-drop&& $ZIPSET\"C:\\Program Files\\Git\\bin\\bash.exe\" \"$RREPO/supervisor/swap-plugin.sh\""
fi
SUP="$HERE/logs/supervisor.log"
cd "$DF" || exit 1
if [ -n "${DFHACK_ZIP:-}" ]; then
  ZIP="$(cygpath -u "$DFHACK_ZIP" 2>/dev/null || echo "$DFHACK_ZIP")"
  unzip -tq "$ZIP" >/dev/null 2>&1 || { echo "DFHACK_ZIP $ZIP is missing or broken: not swapping"; exit 1; }
  unzip -l "$ZIP" | awk 'NR>3 {print $4}' | grep -v -E '^(hack/|dfhooks|$|-)' | grep -q . && { echo "DFHACK_ZIP holds files outside hack/ and dfhooks*: not swapping"; exit 1; }
fi
# DF_DELTA=<zip ON THE GAME HOST of the files a Dwarf Fortress update changed
# (exe, data/...), paths relative to the DF folder>: installs a new DF without
# opening Steam there (DF is DRM-free; Steam stays closed on the game host).
# Build it from an updated Steam copy by md5-comparing the two installs.
if [ -n "${DF_DELTA:-}" ]; then
  DZIP="$(cygpath -u "$DF_DELTA" 2>/dev/null || echo "$DF_DELTA")"
  unzip -tq "$DZIP" >/dev/null 2>&1 || { echo "DF_DELTA $DZIP is missing or broken: not swapping"; exit 1; }
  unzip -Z1 "$DZIP" | grep -q -E '^(save/|hack/|dfhack-config/|\.\.|/)' && { echo "DF_DELTA holds saves, DFHack or config files: not swapping"; exit 1; }
fi
timeout 60 ./hack/dfhack-run.exe lua "print(dfhack.isMapLoaded() and 'fort loaded' or 'NO MAP')" | grep -q "fort loaded" || { echo "no fort loaded: not swapping"; exit 1; }
# DF writes the save in the background: a 45 s wait once closed the game
# before world.sav was written (85 s on a 110-dwarf fort) and the reload
# lost 5 game days. Wait for a world.sav newer than the request (max 6 min).
SAVES="$(cygpath -u "${APPDATA:-$HOME/AppData/Roaming}" 2>/dev/null || echo "$HOME/AppData/Roaming")/Bay 12 Games/Dwarf Fortress/save"
MARK="$HERE/logs/quicksave-request"
# A quicksave asked for while another save (the supervisor's 20-min one) is
# still being written lands in the SAME slot (run 519: both went to
# autosave 2), so when the swap save then crashes on load (FIX_PLAN 41) the
# fallback is the save before it, 20 minutes older. Wait (max 5 min) until no
# save is in progress, so the swap save gets its own slot.
for i in $(seq 1 30); do
  [ -z "$(ls -A "$SAVES/current" 2>/dev/null)" ] && \
  [ -z "$(find "$SAVES" -mindepth 2 -maxdepth 2 -newermt '-30 seconds' 2>/dev/null | head -1)" ] && break
  [ "$i" = 1 ] && echo "a save is in progress: waiting for it to finish before the swap's quicksave"
  sleep 10
done
touch "$MARK"
timeout 60 ./hack/dfhack-run.exe quicksave >/dev/null 2>&1
saved=""
# DF 53 writes a save into "current" and moves it into the world's folder
# only when it's finished: a world.sav in "current" is a save in progress.
# Killing the game then lost the fort (Gusilangen, 2026-11-14) or left an
# older save to load. Wait for a finished world.sav outside "current", and
# for "current" to be gone or empty and the files to stop changing.
for i in $(seq 1 54); do
  sleep 10
  done_sav="$(find "$SAVES" -mindepth 2 -maxdepth 2 -name world.sav -newer "$MARK" -not -path "*/current/*" 2>/dev/null | head -1)"
  if [ -n "$done_sav" ] && [ -z "$(ls -A "$SAVES/current" 2>/dev/null)" ] && \
     [ -z "$(find "$(dirname "$done_sav")" -newermt '-15 seconds' 2>/dev/null | head -1)" ]; then saved=1; break; fi
done
[ -n "$saved" ] || { echo "the quicksave was not finished within 9 minutes: not swapping"; exit 1; }
echo "saved: $(basename "$(dirname "$done_sav")")"
sleep 5
touch "$HERE/logs/swap-hold" "$HERE/logs/planned-restart"
powershell.exe -NoProfile -Command "Stop-Process -Name 'Dwarf Fortress' -Force" >/dev/null 2>&1
sleep 5
if [ -n "${DF_DELTA:-}" ]; then
  # keep the files the update replaces, then unzip the new ones over them
  DBK="$HOME/df-backup-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$DBK" && ( cd "$DF" && unzip -Z1 "$DZIP" | grep -v '/$' | while IFS= read -r f; do if [ -f "$f" ]; then mkdir -p "$DBK/$(dirname "$f")" && cp "$f" "$DBK/$f" || exit 1; fi; done ) || { echo "backup of DF files failed: DF not updated"; rm -f "$HERE/logs/swap-hold"; exit 1; }
  unzip -o -q "$DZIP" -d "$DF" || { echo "DF unzip failed: restore from $DBK"; rm -f "$HERE/logs/swap-hold"; exit 1; }
  echo "DF files installed from $(basename "$DZIP") (old copies in $DBK)"
fi
if [ -n "${DFHACK_ZIP:-}" ]; then
  # the game is stopped: keep the old DFHack, then unzip the new one over it
  BK="$HOME/dfhack-backup-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$BK" && cp -r "$DF/hack" "$BK/" && cp "$DF"/dfhooks* "$BK/" || { echo "backup of hack/ failed: DFHack not updated"; rm -f "$HERE/logs/swap-hold"; exit 1; }
  unzip -o -q "$ZIP" -d "$DF" || { echo "unzip failed: restore from $BK"; rm -f "$HERE/logs/swap-hold"; exit 1; }
  echo "DFHack installed from $(basename "$ZIP") (old copy in $BK)"
fi
# retry: a just-scp'd file can be held open for a few seconds (scanner, a
# reset scp); a pdb that won't copy is only a warning (run 376: the pdb copy
# failed "Device or resource busy" after the dll was in, and the old script
# exited without writing dfai_plugin.json or df-ai.lua)
cpr() { for i in 1 2 3 4 5 6; do cp "$1" "$2" && return 0; sleep 5; done; return 1; }
cpr "$B/df-ai.plug.dll" "$DF/hack/plugins/" || { echo "dll copy failed"; rm -f "$HERE/logs/swap-hold"; exit 1; }
cpr "$B/df-ai.plug.pdb" "$DF/hack/plugins/" || echo "WARNING: pdb not copied (busy): crash frames will be mis-symbolized; copy it by hand"
# the helper plugins built alongside (portraits for the broadsheet, missions)
for p in dfai_missions dfai_portrait; do [ -f "$B/$p.plug.dll" ] && cp "$B/$p.plug.dll" "$DF/hack/plugins/"; done
# what was installed, for the supervisor's check before each launch
printf '{"dll": "%s", "dfhack": "%s"}\n' "$(md5sum "$B/df-ai.plug.dll" | cut -c1-32)" "$(md5sum "$DF/hack/dfhack.dll" | cut -c1-32)" > "$HERE/logs/dfai_plugin.json"
cp "$HERE/df-ai-plugin.lua" "$DF/hack/lua/plugins/df-ai.lua"
rm -f "$HERE/logs/swap-hold"   # the supervisor relaunches the game now
sleep 60
for i in $(seq 1 30); do
  sleep 10
  if timeout 20 ./hack/dfhack-run.exe plug df-ai 2>/dev/null | grep -q "enabled" && \
     timeout 20 ./hack/dfhack-run.exe lua "print(dfhack.isMapLoaded() and 'MAPOK' or '')" 2>/dev/null | grep -q MAPOK; then
    echo "swapped; game back up with df-ai running"; exit 0
  fi
  if tail -3 "$SUP" | grep -q "needs a human\|stopping auto-restarts"; then echo "supervisor gave up: run restart-supervisor.ps1"; exit 2; fi
done
echo "game not back after 6 minutes"; exit 3
