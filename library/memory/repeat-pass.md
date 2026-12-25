---
name: repeat-pass
description: Weekly repeat pass (issue 4245): Derek's ask, how it runs, first pass results, what to check next
---
- Derek 2026-12-23 11:58 PM ET: "make a thread/issue to go through repeating issues having and save them to memory/instructions/issues where needed (can search through all my chats I mentioned for repeating things to help with this) basically mini recursive improvement is what we are tryna implement (maybe make a skill for this and instruction/memory to repeat it), can also look for any other skills that are actually useful (not just adding bloat)".
- Standing (our reading of "repeat it"): every 7 days the coordinator starts one thread, brief "Routine upkeep: repeat pass, skill repeat-pass". No issue for the pass (routine upkeep). Due when the newest repo file docs/reviews/*-repeat-pass.md is over a week old. Next due 2026-12-31.
- Repo: skill `.claude/skills/repeat-pass/SKILL.md` (name-only), routine-upkeep section 5, coordinator guide section 6b, tool `library/_tools/chatwords.py` (keeps only Derek's lines from saved chat pages). First pass: issue 4245, PR 4251, write up docs/reviews/2026-12-24-repeat-pass.md.
- First pass found 9 repeats. Biggest: the nightly vault run saw only 15 of 47 review verdicts for ten days (wording drift plus a page limit), fixed in PR 4251. New vault pages: pop-up-shown-twice, save-mark-in-cleaned-table. New check: fix every copy.
- Follow-up issues: 4247 (one line with dev, live, Studio versions), 4248 (keep a full check pass ready so a live push takes minutes), 4249 (two script check ideas), 4250 (root cause part of the outside skill systematic-debugging, obra/superpowers, MIT).
- Skills looked at and skipped, do not search again: verification-before-completion (have it), self-improvement by pskoett (a second log beside the vault).
- Next pass checks: did "go with your recommendations", "same version" and "make issues" stop showing in his chat; any new case of the two new pages means a script is due; verdicts fell from about 37 in the week to 12-21 to 3 in the next three days, find out if reviews are posted another way.
- Method that saved tokens: a chat page too big to show is saved to a file by the session; parse it with chatwords.py. A day of Derek's lines is 2 to 3 KB instead of 50 KB a page. Do not call list_threads with a since date for a wide window: it returns every thread.
- What only the coordinator can change: note repeats-for-coordinator.
