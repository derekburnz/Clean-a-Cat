--!strict
-- groupStand: (issue 2341, Derek 2026-12-08: "the group reward stand for the cat on top of it ... make this one even
-- better ... put a red exclamation mark on it like they do, and have it auto open") Model-Agent's group reward stand
-- (CleanACat_Prop_GroupStand, issue 2340) stands at the town's Spot_Gift; with walkUpStands its floor ring opens the
-- Gift card (Join the group, then claim the free pet), walking away closes it. The shared red "!" hangs over it while
-- this player's gift is lit and not claimed (never in the tutorial); once claimed the ring opens nothing and on the
-- claim the pet on top hops to the player and fades back. Same RequestGiftCheck and RequestGiftClaim checks (group
-- asked again on the server), no new remote. Needs giftStand and pets. Server (the stand) and client; off by default
return { default = "off" }
