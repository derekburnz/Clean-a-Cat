--!strict
-- freePetOpen: (issue 3592, Derek 2026-12-19: "free pet circle doesn't work") the town's free pet stand (groupStand)
-- ring opens the Gift card whatever the claim, as Cat Cafe's Bellhop stand did: once claimed it opened nothing, the
-- Free cat tab left Rewards and giftFlow's playtime crate had no way in. With it on the tab stays while the stand
-- still holds a gift (GroupStandRules.left), its red "!" and the stand's only while a gift can be claimed now
-- (GroupStandRules.ready), and the board locks the playtime row until the group gift is taken (GiftViewRules
-- playAfter: the server took no claim for it before), naming the good crate it pays. Client only: WalkUpController,
-- UI/init (the tab), GiftCardController. Needs groupStand; off by default
return { default = "off" }
