--!strict
-- perfumeBeat: issue 4730: the perfume step is a small rhythm game: 5 circles come one by one on the cat, a ring
-- closes on each, and a tap as it closes is Perfect or Good (PerfumeBeatRules, Spa/PerfumeBeat, UI/HUD/BeatCircles).
-- The hits pay up to 20% of the wash's own coins and win back one missed star; SpaService checks the count
-- (ReportPerfume). Off: the press and hold. Which cats get the step is rareSteps, laterPerfume and dirtSteps as
-- before.
return { default = "off" }
