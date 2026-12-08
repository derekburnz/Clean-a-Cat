--!strict
-- hudPolish (issue 2310, Derek's phone test 2026-12-08: "Daily and quests can just be quick symbols ... I don't even
-- think you need as big of text as you do"; "Invite a friend is a little too aggressive. Can just be a quick symbol in
-- the top right with a plus 10%"). With hudQuick on: Quests, Daily and the gear are bare pictures in the top bar row
-- with no dark pill and no word; the red dots sit inside each picture's box; the quick menu's words are smaller where
-- the screen allows; the coin pill is smaller on a phone; and the friend chip is a small picture with "+10%" left of
-- the coin pill, so it never meets the Getting Started card under the coins; that card and the chip lose their white backing (white words with an ink outline). Read by UI/HUD/SideButtons, UI/HUD and UI/HUD/QuestTracker.
-- Client only. Its go-live line is docs/growth/go-live/hudPolish.md.
return { default = "off" }
