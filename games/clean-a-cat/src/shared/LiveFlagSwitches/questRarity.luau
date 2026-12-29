--!strict
-- questRarity (issue 5172, Derek 2026-12-29: "sort quests by legendary rarity ones / higher rarity quests at top"):
-- the Quests window's cards in order of their colour, red, gold, blue, then pale; the crate stays first. The order is
-- QuestCardViewRules.byRarity, read by UI/QuestBook. Client only; needs questCards.
return { default = "off" }
