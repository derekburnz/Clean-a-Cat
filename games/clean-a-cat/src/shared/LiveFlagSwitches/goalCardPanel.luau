--!strict
-- goalCardPanel (issue 2533, Derek on dev 2026-12-09: "it looks like text overlapping from goals here"): with hudPolish,
-- the goal card under the coins keeps its cream card with ink words, instead of white words with an ink edge straight
-- on the world, which read as smeared, overlapping text. Read by client/UI/HUD/QuestTracker.luau. Client only.
return { default = "off" }
