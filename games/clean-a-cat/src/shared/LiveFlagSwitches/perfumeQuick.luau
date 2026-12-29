--!strict
-- perfumeQuick: issue 5193: the perfume step's first circle comes up as the step starts, not 0.85 s into it (a first
-- timer: 0.45 s, was 1.45 s), and the word "So fluffy!" fades to make way (PerfumeBeatRules.QUICK_LEAD,
-- Spa/PerfumeBeat, WashPops.hush). The bow also comes 0.3 s after the last circle, not 0.55.
-- Off: the old waits. Does nothing with perfumeBeat off.
return { default = "off" }
