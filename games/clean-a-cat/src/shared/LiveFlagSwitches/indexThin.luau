--!strict
-- indexThin (issue 4594, Derek 2026-12-25: "Make the top bars for cats, pets, and cosmetics much thinner because it
-- takes up a huge amount of the screen on mobile"): on a phone the Index's Cats, Pets and Cosmetics tabs, the Claim all
-- beside them and the rarity headers are one thin line each, still a full 44 px to tap, and the list of cards gets the
-- room. Tablets and computers are unchanged. Needs indexNoGoals. Read by UI/IndexTabs. Client only.
return { default = "off" }
