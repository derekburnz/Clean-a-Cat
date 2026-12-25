--!strict
-- passPitch (issue 4616; Derek 2026-12-25: "make it more obvious where to buy the cat pass inside the shop ... put big
-- in the middle, what the cost is ... just only show the paid track, what you're getting, and show actual pictures of
-- what it is and on your cafe or cats, not just little icons"): the Shop's CatPass tab is one big price button in the
-- middle, then every paid reward worn by a cat or standing in the spa, as pictures. No free track there (the CatPass
-- window keeps both). Read by UI/PassSales, drawn by UI/PassPitch, rules in shared/PassPitchRules. Needs passSales.
-- Looks only: no remote, save or price change.
return { default = "off" }
