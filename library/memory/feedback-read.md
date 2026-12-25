---
name: feedback-read
description: Daily player feedback read (issue 4274): last run read, live counts per day, notes waiting
---
How: skill routine-upkeep section 6 (PR 4276). The coordinator reads the newest scheduled `feedback` run once a day on its regular check, no scheduled task of its own. Counts only here: never a note's words, a name or an id. Keep two weeks of lines, newest first.

Notes are not in the public log. They are read in Creator Hub > the game > Data Stores > Feedback_v1, or with feedback.sh on the PC with the key set. A cloud thread has no key and cannot read them.

GitHub starts the 10:23 UTC run hours late (about 17:30 UTC on 12-22 and 12-23): go by the newest scheduled run, not the clock.

## Reads, newest first
- 2026-12-24 (first read, by hand, 31 days back, runs 51605690219 live and 51605702246 dev): live 1 entry in all, a `bug` with a note, 2026-12-22 15:05 UTC, build 103. Thread's guess, not checked: it is our own test, sent during Derek's 2026-12-22 bug run, a day before players joined. Note not read yet (1 waiting). Live 12-23 and 12-24 so far: 0. Dev 0, dev Studio store 0. Issues filed: none.
- Last scheduled run read: 51394566582 (2026-12-23).
