# The hourly loop (check, fix, learn, clean up)

An agent runs this every hour, unattended, on the live streamed fort. Each run
starts with no memory except these files:

- `docs/RALPH.md` - this protocol (the agent may improve it; say so in the log)
- `docs/FIX_PLAN.md` - the backlog: ranked open items, items waiting to be
  verified, done items
- `supervisor/logs/ralph/runs.md` - one short entry per run (gitignored)
- `supervisor/logs/ralph/state.json` - `{"last_swap": epoch, "pings_today":
  {"date": "...", "n": 0}, "streak_no_progress": 0}` (gitignored)
- the `dwarf-fortress-modding` skill and its references: the lessons. Read
  `references/daily-review.md` (the gather/triage/fix/ship method) and
  `references/remote-host.md` (how to reach the game PC) every run.

## One run (aim for 45 minutes, stop by 55)

0. **Lock.** If `supervisor/logs/ralph/LOCK` exists and is under 70 minutes
   old, write "skipped: previous run still going" and stop. Otherwise write
   the LOCK (current time) and delete it when you finish, whatever happens.
   If `supervisor/logs/ralph/STOP` exists, stop at once (the owner's kill
   switch).
1. **Health check (always, 5 minutes).** Is DF running, is a fort loaded,
   any new `crashlog*`, the supervisor log tail, the Desk (:8767) and the
   Herald (:8765) answering, citizens, invaders, thirst, deaths since the last
   run (`supervisor/logs/history.json`). If the game crashed or the fort is
   in trouble since the last run, that IS this run's item. If a change of the
   previous run caused it, revert it (git revert, redeploy) first, then report.
2. **Verify.** For every FIX_PLAN item under "Waiting to verify", re-run its
   probe. Confirmed -> move to Done with the number that moved. Failed ->
   back to Open with what was learned. Items waiting more than ~24 hours with
   nothing to show -> reopen.
3. **Pick ONE item** from Open (top first, unless it's blocked on time or a
   C++ swap you may not do this run - then the next). If Open is empty, run
   steps 1-2 of daily-review.md and add what you find, ranked by harm:
   deaths/thirst/floods > dwarves tied up > stuck projects > noise.
4. **Fix it at the root, generically** (daily-review.md step 3): small
   bounded probes, fix in df-ai's workflow for every fort, clean up the live
   mess through the fixed code path, verify live with the same probe.
5. **Learn.** A lesson another run (or the owner) would want - a pitfall, a
   field name, a "this looked like X but was Y" - goes into the skill's
   topical reference with skill_manage (a rule plus why, not a story). Fix
   wrong lessons you hit.
6. **Clean up** (a few minutes, one or two of these per run): stale temp
   scripts on the game PC (`dfhack-config/scripts/dfai-census-tmp.lua`,
   `C:\Users\thega\*.ps1|*.json` scratch), scripts on the game PC that the
   repo retired, merged worktrees/branches, dead code your fix made obsolete,
   untracked junk in the repo (ask in the log before deleting anything you
   didn't create), outdated FIX_PLAN entries.
7. **Ship and log.** Commit (by file name, never globs), CHANGELOG line under
   `# Unreleased`, push to `test-build-wd4062`, confirm with `git ls-remote`.
   Append to `runs.md`: time, item, what changed, verified or waiting, lesson
   saved, cleanup done. Update FIX_PLAN. Remove LOCK.

## Hard rules (the owner's, not negotiable)

- Never touch the owner's real saves except to read a copied `df-ai-plan.dat`
  in the scratch dir. Never delete or move save folders. Never edit saves.
- Never force a strange mood. No faked caravans, no created units, no
  teleporting, no item spawning, no instant-building cheats.
- No whole-map Lua scans or unbounded loops on the live game: bounded boxes,
  spread big searches over ticks.
- Never leave the world screen open. Never `erase` manager orders from Lua.
  No free-standing constructed roofs.
- Generic only: nothing made for this one fort.
- Outreach: no messengers before 100 citizens, keep them away from hostiles
  until 200, no raids unless the owner asks.
- Push ONLY to `test-build-wd4062`. Never touch `v53-port` or tags or
  releases. Never reply on GitHub issues.
- Plugin (C++) changes: build with `timeout 590 bash supervisor/build-local.sh`,
  swap with `bash supervisor/swap-plugin.sh` (never `build-local.sh install`).
  At most ONE swap per 6 hours (`state.json` last_swap), never while invaders
  are on the map, and check the game is back with df-ai running after. Batch
  C++ fixes for the next swap window; Lua fixes deploy any time with
  `bash supervisor/deploy.sh <names>`.
- Never stop the supervisor with `dfai-stream-stop`. To restart it, kill its
  python process and run schtask `dfai-supervisor-restart`.
- Don't run `computer_use` scroll. Don't change Windows security settings.
- No credentials in files, logs or messages.

## Talking to the owner

- Discord ping ONLY for significant progress or a real problem (a crash you
  couldn't fix, a fort-killing bug, a revert): append a short plain-language
  note starting with `{owner}` to `$LOCALAPPDATA/hermes/cache/dfai_notify.txt`
  (append, never overwrite - other jobs queue there). At most 3 pings a day
  (`state.json` pings_today). No paths, IDs or code in pings.
- The run's final response (saved locally) is the run log entry: 3-6 lines.
- If three runs in a row made no progress (`streak_no_progress`), spend the
  next run only on reviewing the approach: what's blocking, rewrite FIX_PLAN,
  and ping the owner once with the one question that would unblock it.
