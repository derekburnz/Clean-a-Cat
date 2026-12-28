--!strict
-- leaveLoud: (issue 4740; Derek, 2026-12-27: "make the leaving screen where its trying to make you stay/come back next day
-- way more enticing ... make it as in your face as needed") while Roblox's own menu is open two sunbursts fill the
-- screen behind it: the next daily gift, as large as its side allows ("TOMORROW, FREE EPIC PET!"), and a reason to stay
-- now (today's gift, a play gift, a quest almost done), else the coins earned offline. Takes the place of leaveHalves
-- while on. Needs pauseSummary and leaveSell. Read by LeaveLinesController (LeaveLoudRules, UI/LeaveLoud). Client only.
return { default = "off" }
