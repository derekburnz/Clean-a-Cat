--!strict
-- goalSnug (issue 4004): the Next goal card under the coins stands at its place's right edge and stays there. Its
-- holder is exactly the card's size, so Roblox can no longer stretch it and leave the card about 50 px left of the coin
-- pill. Works with goalEdge (which sets where that edge is). Read by UI/HUD/QuestTracker (snug). Its go-live line is
-- docs/growth/go-live/goalSnug.md.
return { default = "off" }
