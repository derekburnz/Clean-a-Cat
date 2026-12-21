--!strict
-- snowNoCap: (issue 3751) no cap on Snow Crate buys at the Event Booth: as many as the player's bells pay for, not
-- ChristmasRules.SNOW_MAX an event (Derek 2026-12-21: "don't put a cap on buying"). The server's check
-- (ChristmasRules.canBuySnow, BellService) and the booth row (BellViewRules.snow: no "N of 4" line, never "All bought")
-- both read it. The save's count bellsSnow keeps counting either way.
return { default = "off" }
