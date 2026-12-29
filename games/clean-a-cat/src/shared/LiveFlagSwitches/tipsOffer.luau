--!strict
-- tipsOffer (issue 5194, Derek 2026-12-29: "after player has like 5 washes give them a popup to turn off tips in one
-- click or just close the popup"): once a save, after 5 hand washes, Suds's small card asks "Turn off tips?" between
-- washes. Its button turns the saved Hints setting off at once; the X keeps the tips. With tips off, Suds's own tip
-- cards stay away as well, and the Settings row is named Tips. Read by TipsOfferRules, TipsOfferService,
-- TipsOfferController, BubbleController and UI/Settings.
return { default = "off" }
