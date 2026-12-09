--!strict
-- townGifts: (issues 2560, 2562, 2563; needs christmasEvent and the town ring) Christmas gift boxes appear on the town
-- ring while Winter Bells runs, each with a red ! marker; walking into one gives a free random reward rolled on the
-- server from TownGiftRules.REWARDS (every chance on the info card), shown in a roll pop-up with effects. At most 2
-- per active player and 6 in a server, none while all are idle, gone after 4 minutes with nobody near (15 at most), 12
-- a player a UTC day (save field townGifts), one each 20 s (TownGiftRules, TownGiftService, TownGiftController,
-- UI/TownGiftRoll, Effects/TownGiftFx); nothing for Robux; off by default.
return { default = "off" }
