--!strict
-- tubNow: (issue 3729, Derek 2026-12-21: "make these type of tub upgrades no timer and remove the timer bar") the tub
-- look steps (Wood, Porcelain, Marble, Gold Tubs) are built the moment they are bought: no build time, no timer bar
-- or clock in the Build window's Tub tab, and they neither wait for nor hold the builder, so no construction stands
-- round the tub. A tub look already building or waiting for its tap is built at once (BuildRules.instant,
-- BuildRules.endInstant, BuildService, BuildViewRules, HelperTabRules); off by default
return { default = "off" }
