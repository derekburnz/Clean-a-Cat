--!strict
-- questCards (issue 4750, Derek 2026-12-27: "make our quest system format like this", with a picture): the Quests
-- window shows Daily and Weekly side by side, each with the time to its reset, and every quest is one coloured card:
-- its words, a thick dark bar, the count under it and a big reward picture with the amount. A screen with no room for
-- two columns keeps Daily and Weekly as tabs with the same cards. Read by UI/QuestBook (drawn by UI/QuestCards, rules
-- in QuestCardViewRules). Client only (the server always sends the day's end); needs questTabs.
return { default = "off" }
