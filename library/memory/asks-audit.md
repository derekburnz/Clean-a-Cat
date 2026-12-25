---
name: asks-audit
description: Audit of Derek's asks vs dev and live (issue 4002, 2026-12-22): table, gaps, method
---
- Table: repo docs/reviews/2026-12-22-asks-audit.md (PR 4034), copy in the shared folder work/4002-asks-audit/asks-audit.md. 340 asks since live 95 (2026-12-16), one row each: issue, PR, switch, on dev, on live.
- Result: every ask had an issue and no finished switch was off in dev without a reason. What made it feel unfinished to Derek: live's code behind dev, two switches turned off that day (hudReady, hudStaged), 14 asks whose earlier fix did not hold in the real game, PRs never seen in the running game.
- Gaps filed: 4028 (event start notification never sends), 4029 (final test run on the PC after the day's fixes), 4030 (codesTabFirst, crateShop, crateBuyTidy on live, as the coordinator told Derek 2026-12-22 9:58 AM ET), 4031 (menu lag over time: Pets, Index, Build never probed after PR 3452).
- Where gaps hide, check these first next time: steps parked in memory "for the next live push" that never became issues; a PR's "Limits" or "not done" lines with no follow-up issue; a promise made to Derek in chat with no issue; a switch that is on but needs a held switch (grep the switch files and go-live lines for the held keys).
- Method: read the coordinator chat by day with read_project_chat. A cursor is "<unix microseconds>.<uuid>": a uuid copied from any real cursor works with a new time, an all-zero uuid is refused. 100 messages a page at most. Match his messages to issues by the quoted words in each issue's "Owner's words" (3 word shingles), then list issue titles by number range for the rest.
- flags.yml compare, show and new-show with target dev are read only. Check that no flags run is queued before dispatching: the group keeps one pending run and a new one cancels it.
