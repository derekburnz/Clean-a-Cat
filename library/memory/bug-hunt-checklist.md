---
name: bug-hunt-checklist
description: Derek's live bug hunt checklist (issue 3699, PR 3701): scope, how built, rebuild
---
- Derek 2026-12-20 6:52 PM ET said yes to a checklist of switch fixes on live never seen on a real device, for his own bug hunt before ads (plays ads, not the Kids and Select goal).
- Scope: switches new from live 95 (8df3043) to main a52b60d = 165 keys, in 54 checks, play order. "New today" = first on live in version 100. firstLoud, hotelLife marked next push. Left off: owner tools, notifications without strings, adHold, gate-only layout fixes, small number tweaks.
- Page (private, Derek only): https://claude.ai/artifact/XXi9JvFh9a6RgTmcaxyAGD. Library copy: library/areas/review-qa/reports/2026-12-20-live-bug-hunt.md.
- Method for a next round: key set per commit = quoted keys in LiveFlags.luau lists plus LiveFlagSwitches/ file names (the 12-18 split re-added every file, so file add dates lie); comm the sets between live commits; words from docs/growth/go-live/<key>.md. Repo clone is shallow: fetch --shallow-since first.
