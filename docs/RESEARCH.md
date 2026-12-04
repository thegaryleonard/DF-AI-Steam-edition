# Research notes (the hourly loop's outside knowledge, see docs/RALPH.md)

One entry per finding: the claim, the source (link), the date, and whether
it was verified on our fort. Newest first. Unverified claims are leads, not
facts.

## Sources that work from here

- DFHack releases and issues: GitHub API (`research.py releases|issues`).
- DF wiki: MediaWiki API (`research.py wiki`). Watch for pre-v50 pages.
- Reddit: only through the PullPush archive (`research.py reddit|comments`).
  Live Reddit blocks scripts and the cloud browser. The archive lags, by
  months at times (newest r/dwarffortress post in it was 2026-03 when
  checked on 2026-12-03).
- YouTube: yt-dlp search and auto-captions (`research.py youtube|transcript`).
- Bay12 forums: plain HTTP fetch works (no helper yet).

## Findings

- 2026-12-03 Raising drawbridges: the raised wall is 1 z tall, 1 tile
  thick along the chosen raise edge, invulnerable to building destroyers;
  a lever signal acts after 100 ticks; a creature of size >= 1,200,000 on
  the bridge stops it working; lowering destroys what is under it.
  https://dwarffortresswiki.org/index.php/Bridge (v53.17 page) - basis of
  dfai-gate; not yet verified on our fort (bridge still being built).
- 2026-12-03 Daily sweep: no DFHack release after 53.17-r1; no open
  DFHack issue about drawbridges (only #5687 drawbridge-tiles tweak, closed).

- 2026-12-03 DFHack 53.17-r1 (2026-11-09) is the newest release; it's what
  we run. https://github.com/DFHack/dfhack/releases/tag/53.17-r1 - verified.
