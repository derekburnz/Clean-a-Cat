--!strict
-- ringBack: (issue 3598, Derek 2026-12-19) with stationLayout and ringFront on, the ringed town stands stand further
-- back toward the paving's edge and their walk-up rings come with them, a little smaller where the room runs out, so
-- no ring lies on the tan road round the fountain (TownPropRules.BACK_*, frontRing; TownMapService places the stands,
-- WalkUpController draws the rings). Off, the stands keep their ringFront spots and rings.
return { default = "off" }
