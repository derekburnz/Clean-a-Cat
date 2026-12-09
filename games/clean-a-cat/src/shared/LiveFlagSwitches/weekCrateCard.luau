--!strict
-- weekCrateCard (issue 2549 thread, Derek 2026-12-09: the weekly crate's "image is glitched out ... I can't even tell
-- what's inside it because the bar is overlapping"): the Quests window's Weekly crate card keeps its picture, its
-- words and bar, and its chances button in three separate slots; the chances badge no longer sits on the picture's
-- corner half under the bar. The chances button opens the crate's list of what is inside. Read by UI/QuestBook.
-- Client only. Go-live line: docs/growth/go-live/weekCrateCard.md.
return { default = "off" }
