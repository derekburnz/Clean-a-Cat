--!strict
-- tapOutBack: (issue 4140, Derek 2026-12-23: "if someone clicks off a menu inside store menu (instead of x clicks off
-- screen) it should go back one screen to store like x does") a tap on the dim outside a window opened from inside
-- another (the Starter Pack, the CatPass or a crate's odds from the Shop, and the other children in
-- WindowBackRules.PARENTS) goes back one step to that window, as its X and a gamepad's B do, instead of closing
-- everything; a tap outside a pass's info card closes only that card. Needs windowBack and tapOutClose on. Read by
-- UI/init (WindowBackRules.oneStep) and UI/ShopWindow (drawInfo). Off by default.
return { default = "off" }
