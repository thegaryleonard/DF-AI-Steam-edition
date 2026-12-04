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

- 2026-12-03 DFHack 53.17-r1 (2026-11-09) is the newest release; it's what
  we run. https://github.com/DFHack/dfhack/releases/tag/53.17-r1 - verified.
