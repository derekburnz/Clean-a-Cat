---
name: main-quest
description: Goals renamed "Main Quest" on screen (issue 4175, switch mainQuest, PR 4219): pick, places, fit
---
- Derek 2026-12-23 8:56 PM ET: "issue - change goal to be called main quest, or storyline", then "whatever you suggest". Pick: "Main Quest" (the game has a Quests window; this reads as the main line above the daily ones). Code names stay (GoalCard, GuideRules, goal switches).
- Issue 4175, PR 4219, switch mainQuest (off by default, words only). Words in shared/MainQuestRules (title, heads); read by UI/HUD/QuestTracker (both card looks) and UI/StuckPointer. Those were the only two places a player read "Goal" or "Next goal": no toast, tip or Quests window text said it.
- New goal wording for players should say "Main Quest", not "goal". Older What's new board lines that say "goal" were left as dated news (a thread's pick).
- Fit: "Main Quest 14 / 26" ran into the coin chip at every gated size. QuestTracker.fitHead picks the first form that ends 8 design px clear of the chip ("... 14 / 26", "... 14/26", plain "Main Quest"), measured with the list's widest count and widest reward so the form never changes from goal to goal. On the filled card every gated size shows plain "Main Quest", so the "5 / 24" place is not shown there (a thread's pick; say so if Derek misses the count).
- Trap: the gate shim mutes print; to see numbers from a scene, stash them in an attribute and error with it.
- Not yet seen in Studio or on dev. Before and after picture: shared folder work/4175-main-quest/.
