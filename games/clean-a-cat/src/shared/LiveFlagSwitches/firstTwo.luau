--!strict
-- firstTwo: the first goal after the tutorial is Wash 2 cats, not 4 (issue 4134; Derek 2026-12-23). Suds' wash counts
-- as the first, so the goal card opens at 1 / 2 and one customer's cat finishes it; the pay stays 25 coins. Works with
-- or without firstLoud (GuideRules.TWO_FIRST, FirstLoudRules.counted, server GuideService.update; GuideViewRules.line
-- reads the switch for the card).
return { default = "off" }
