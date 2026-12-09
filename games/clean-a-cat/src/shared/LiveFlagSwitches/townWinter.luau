--!strict
-- townWinter: (issue 2232, with townRing; issue 2331: its own dates, not christmasEvent) from SpaLayout.WINTER_START
-- (2026-12-08 00:00 UTC) to WINTER_FINISH (2027-01-04 00:00 UTC) on the event clock, Model-Agent's snowy town circle
-- CleanACat_Area_TownWinter (snow, lit garlands, the big lit tree over the fountain) lies over the town at the ring's
-- pivot, the fountain's bubble effects stop and Workspace TownWinterOn is true; taken away when the dates end or a
-- switch goes off; none on the street (SpaLayout.winterOn, PlotService); server only; no new remote, save field or
-- number; off by default
return { default = "off" }
