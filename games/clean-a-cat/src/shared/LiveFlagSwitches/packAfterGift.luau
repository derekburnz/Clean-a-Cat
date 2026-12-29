--!strict
-- packAfterGift: (issue 5143; Derek 2026-12-29: "the monetization in the game needs to be better formatted on how we
-- try to sell it") a group gift offer that stood on the screen for two minutes with no tap is passed over for this
-- visit: it leaves its spot and the Starter Pack starts its 20 minutes there. Before, a player who ignored the gift
-- never saw the pack. Not saved as declined; the gift stays in Rewards and at the gift stand. No price or save shape
-- change. Read by GroupAskRules, GroupAskService and GroupAskController. Go-live line: docs/growth/go-
-- live/packAfterGift.md.
return { default = "off" }
