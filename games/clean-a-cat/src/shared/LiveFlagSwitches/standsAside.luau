--!strict
-- standsAside: (with stationLayout and townRing; issue 3307, Derek 2026-12-16: "advent calendar is a little too much
-- in the walkway ... the feedback stand should move also") the advent board and the feedback mailbox leave the spa
-- walk lines for spots beside them on the outer paving (TownPropRules.ASIDE: the board beside the Winter Event booth,
-- the mailbox beside the Pet Stall); the town map Feedback pin goes back beside the Stall pin. Server (TownMapService)
-- and client (TownMapCard); off by default
return { default = "off" }
