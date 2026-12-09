--!strict
-- goldCrates (issue 2628): the Gold Bubble, Gold Garden and Gold Royal Crates, the plain crates' pets at Epic 75% and
-- Legendary 25% (CrateRules.GOLD_OF). Earned only, never sold: the 10th, 15th and 20th tiers of a Trophies track give
-- one in place of the normal crate (AchievementRules.reward). The kinds are known with the switch off, so a held one
-- is never lost; the switch only decides whether they are given. Read by AchievementRules (server claim and card).
return { default = "off" }
