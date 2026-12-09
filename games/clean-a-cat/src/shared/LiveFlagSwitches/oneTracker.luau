--!strict
-- oneTracker (issue 2485): while the tutorial's tip line shows a step ("1/3 Open the box"), the goal card under the
-- coins waits, so one goal shows at a time; and the tip line's pill draws smaller until it stays clear of the coin
-- pill and the friend chip beside it. Read by client/UI/HUD/QuestTracker.luau and client/UI/HUD/TipLine.luau. Client
-- only, no remote or save.
return { default = "off" }
