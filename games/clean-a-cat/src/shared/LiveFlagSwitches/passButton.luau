--!strict
-- passButton (issue 2565, Derek 2026-12-09: "Make the pass its own little bubble and symbol. Don't put it inside the
-- quest menu ... It could be its own menu. Also, I don't like the paw icon"): with hudQuick on, the CatPass gets its
-- own top bar button after Quests (the ticket picture, CatPassTicket) that opens the CatPass window by itself, and
-- the Quests window loses its Pass tab (questPassAwards) and its CatPass picture tab. Its "!" shows on the button
-- while a reward waits. Client only. Read by HUD/SideButtons (quickFlag), QuestBook and UI/init. Go-live line:
-- docs/growth/go-live/passButton.md.
return { default = "off" }
