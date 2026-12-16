--!strict
-- leakQuests (issue 3433): the Quests window (UI/QuestBook) reuses the list layout of its Today and Week columns on
-- redraw instead of adding another each time, so a long session no longer piles up layouts that every open pays for.
-- Client only. Its go-live line is docs/growth/go-live/leakQuests.md.
return { default = "off" }
