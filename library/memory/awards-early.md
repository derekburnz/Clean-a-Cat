---
name: awards-early
description: Awards tab missing from Quests before 1 hour of play (issue 4296, awardsEarly)
---
- Derek 2026-12-24 9:55 AM ET: "issue - achievement missing from quests menu", with a live 116 picture showing only Today and This week.
- Cause: not moved, no switch off. Achievements were held back on purpose until 1 hour of play (AchievementRules.OPEN_AT, issue 2184), while Quests opens at 6 minutes. A different cause from awardsFull (3790, rows missing).
- Fix: switch awardsEarly, PR 4308: they open 10 seconds before Quests does. Rewards unchanged. The first tiers can now be claimed inside the first hour.
- Check on dev with a new save: an old save past 1 hour always had the tab.
