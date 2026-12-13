--!strict
-- jingleEpic: (issue 2970) the snow globe rolls Jingle as an Epic, as every other place calls it (CrateRules.GIFT_PETS,
-- the shop card), not a Legendary: Epic 20% shared by four items, Legendary 5% the Gingerbread counter alone, a
-- duplicate Jingle gives Epic shards. Read by EventGachaRules.rarityOf, so the odds page and the roll agree. Its
-- go-live line is docs/growth/go-live/jingleEpic.md. Off by default.
return { default = "off" }
