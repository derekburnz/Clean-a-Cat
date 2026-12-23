--!strict
-- toolSteep: (issue 4014, Derek 2026-12-22: "also make tools upgrades (later ones especially more expensive)") the
-- hand tools and bows cost more, the later levels most (ToolRules.STEEP_PRICES, BowRules.STEEP_PRICES, one table each
-- for the server and every screen). The Sponge level 2 stays 30, the first buy of the first session. Tools need
-- toolRows and toolLevels, bows need bowTiers. Owned levels are kept. Off puts the old prices back
return { default = "off" }
