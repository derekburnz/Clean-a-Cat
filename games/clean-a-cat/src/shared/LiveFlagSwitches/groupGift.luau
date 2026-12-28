--!strict
-- groupGift (issue 4748; Derek 2026-12-27: "the popup for join group thats on screen needs a rework also its jut a
-- terribly ugly looking white box", "make our group join similar to this promise the free reward", "2x coins for 10
-- minutes would be good because then they want to stay for the 10 minutes at least"): the Join group offer is an open
-- gift crate with FREE under it, no box. A tap opens a bright card (UI/GroupGiftCard) with what a join gives and one
-- green Claim, which opens Roblox's join prompt. The join's 2x coins run 10 minutes in place of 15 (Lucky Hour keeps
-- its 15), the time left stands under the coins, and a member is never asked. Needs groupAsk and what groupAsk needs.
-- No price and no save change.
-- Go-live line: docs/growth/go-live/groupGift.md.
return { default = "off" }
