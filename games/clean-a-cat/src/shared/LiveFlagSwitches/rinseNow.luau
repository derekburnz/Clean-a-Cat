--!strict
-- rinseNow: (issue 3305, a playtester on live: "Shower doesnt work right away") the rinse answers at once. The puff
-- nearest the water takes at least 60% of it (it was shared by every puff in the wide foamTidy reach, so the first
-- foam washed off about 1.4 s in), the first puff of a rinse takes 0.1 s, the first spray soaks, and the bar counts
-- the soaking, so it moves from the first frame. Numbers in Shared/RinseRules; read by ScrubController. Client only.
-- Needs washMeter, rinseSlow and rinseLocal.
return { default = "off" }
