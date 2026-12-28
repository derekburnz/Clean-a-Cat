--!strict
-- standsAside: (with stationLayout and townRing; issue 3307, Derek 2026-12-16: "the feedback stand should
-- move also its in the path walkway") the feedback mailbox leaves the spa walk line for a spot beside it on the outer
-- paving (TownPropRules.ASIDE: beside the Pet Stall); the town map Feedback pin goes back beside the Stall pin. Server (TownMapService)
-- and client (TownMapCard); off by default
return { default = "off" }
