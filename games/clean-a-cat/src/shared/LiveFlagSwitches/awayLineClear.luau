--!strict
-- awayLineClear (issue 3071): on join the "+N while away" line under the coin pill (switch awayCoins) sat under the
-- goal card on a phone, which covered most of it. With this on, the goal card (UI/HUD/QuestTracker) starts below the
-- line for its ten seconds and goes back up when the line goes; the HUD (UI/HUD/init) tells it where the line ends.
-- Client only, no remote or save field.
return { default = "off" }
