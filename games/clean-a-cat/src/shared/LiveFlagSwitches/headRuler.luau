--!strict
-- headRuler: (issue 4574) the goal card measures its heading's widest words ("Main Quest 88 / 26") in a label that never
-- draws, not in the heading itself, where they showed for a moment after an early Skip. The coin chip's widest reward
-- the same way. Read by client/UI/HUD/QuestTracker (rulerOf). Off: measured in the card's own words, as before.
return { default = "off" }
