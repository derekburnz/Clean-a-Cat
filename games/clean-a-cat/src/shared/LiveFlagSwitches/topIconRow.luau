--!strict
-- topIconRow (issue 2532, Derek 2026-12-09: "I also like this small ui style row for things that are not needed
-- often"): with hudQuick on, the top bar buttons (Quests, Daily, Settings, and the Plus + with plusPerks) are small
-- dark round icons with no words, the size and look of Roblox's own top bar buttons, in one row; Looks (Cosmetics) and
-- Trophies (Achievements, while questPassAwards is off) join the row. Read by HUD/SideButtons. Go-live line:
-- docs/growth/go-live/topIconRow.md.
return { default = "off" }
