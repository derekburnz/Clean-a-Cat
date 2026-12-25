--!strict
-- crateOneLine: one pop up for a crate, whoever gave it, and it says Pets (issue 4364; Derek 2026-12-23: "after
-- clicking claim it pops up twice its repetitive only needs 1", 2026-12-24: "just make it one"). After any big notice
-- that gives a pet crate (a buy, the group gift, the 30 minute crate, a Snow Crate, a calendar door) the first crate's
-- line "You got a crate! Open it in Pets" stays away, and so does Suds's "You got a crate!" card. A bought crate says
-- "Open it in Pets" in place of "It's waiting on your spa floor", and the 30 minute crate no longer says "by your tub".
-- ToastRules.crateNotice, crateInPets and popOf, FreeRewardRules.playText; read by Controllers/CrateController,
-- Controllers/BubbleController, UI/ToastCard and FreeRewardService. Needs pets and crateMenu.
return { default = "off" }
