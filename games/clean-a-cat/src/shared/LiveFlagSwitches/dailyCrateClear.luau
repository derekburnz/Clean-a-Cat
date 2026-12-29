--!strict
-- dailyCrateClear (issue 5197, Derek 2026-12-29: "instead of showing daily crate done just clear the area when done"):
-- in the Quests window the Daily crate's card goes once the crate is earned and the quests move up; the next day's
-- quests bring it back. Read by UI/QuestBook. Client only; needs questCards and cosmeticCrates.
return { default = "off" }
