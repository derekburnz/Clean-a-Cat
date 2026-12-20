--!strict
-- giftClear: (issue 3628; needs townGifts) no town gift spawns within TownGiftRules.STAND_CLEAR (20) studs of a town
-- stand's body, so a stop at the Ideas Board or a stand's walk-up ring opens one window, never that window and the
-- gift card on top of it. Read by TownGiftService (findSpot). Gifts already on the ground stay until they go as
-- before. No new remote, no save field. Off: gifts may spawn beside stands, as now. Off by default.
return { default = "off" }
