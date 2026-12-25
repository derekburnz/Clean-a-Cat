---
name: icm-review
description: icm-architect review 2026-12-22 (issue 4075): read cost per area, picks, follow-up issues
---

- Derek 2026-12-22 9:46 PM ET: "go through this repo and see where we can improve our design/process https://github.com/RinDig/icm-architect". Done as issue 4075, PR 4081; review in repo `docs/reviews/2026-12-23-icm-architect.md`.
- Upstream has not changed since 2026-10-23 (commit 8bc2f56), before our 2026-12-08 rework from it. Our `library/_tools/links.py` equals upstream. Nothing new to copy; do not review it again unless its HEAD moves (`git ls-remote`).
- Main finding: a fresh thread reads 55 to 103 KB of rules (14k to 26k tokens) before its issue; ICM's aim is about 8k tokens. 45 KB is read by every thread (CLAUDE.md, AGENTS.md, rules.md, checks.md); ui and design read about 40 KB of preference pages.
- New report scripts (own code, report only, not in prepush): `python3 -I library/_tools/readcost.py` (read size per area) and `library/_tools/paths.py` (backticked repo paths that no longer exist; links.py only checks markdown links).
- Follow-up issues, all merged 2026-12-23: 4077 (PR 4093) tidy pass gets walk test, read budget (80 KB now, 60 later), paths check and old work folders; the coordinator guide now says Sync-Agent or the task thread files issues. 4078 (PR 4095) two always-read preference pages per area, the rest by subject (derek-preferences.md); read cost after: 53 to 71 KB an area (ui 68, design 64, was 89 and 91). 4079 (PR 4094) "Hits / Does not hit" notes for six hot shared files in `library/_shared/code-map/hits-*.md`.
- Sent to the coordinator for the library clean up thread (4073), not done here: AGENTS.md to routing only, split Known traps out of model and ui CONTEXT.md, fix two drifted facts (full check 40 vs 55 to 75 minutes in rules.md section 4; AGENTS.md "same area or files" vs Derek's "same feature files"), check outside referrers before deletes, dated files to past-work, a CONTEXT.md template.
- 2026-12-23: Derek sent the author's pitch reel (instagram.com/reel/DhTDA4SIeI4, lostandlucky; issue 4118). Upstream still 8bc2f56, nothing new taken. The reel has no captions past its first line, so the spoken part was not read: hearing a reel means saving its sound to the PC, which needs Derek's yes.
- Suggestion only, Derek's call: shorten the project instructions to the hard rules plus a pointer to AGENTS.md.
