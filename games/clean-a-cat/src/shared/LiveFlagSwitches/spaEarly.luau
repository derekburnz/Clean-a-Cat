--!strict
-- spaEarly: Spa Level 2 is the one big unlock of the first session, at about 5:30 of play (issue 4765, from 4707;
-- docs/design/clean-a-cat/features/main-quest-ten.md). It costs 250 coins and needs the Second Tub alone, not 2,500
-- coins, the tub, the Wood Counter and the Waiting Chairs; the Cat Hotel it opens costs 400, not 1,500. The counter and
-- the chairs stay Spa Level 1 builds at their own prices, and Spa Level 3 still needs their second steps. spaTiersFree
-- wins over the lower price. Nothing saved and nothing paid back: a level built with it on stays when it goes off.
-- Read by SpaTierRules (EARLY, now), BuildRules and BuildViewRules, server and client. Needs spaTiers, buildLines,
-- catHotel and hotelEarly; off by default
return { default = "off" }
