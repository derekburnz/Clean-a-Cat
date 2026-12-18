--!strict
-- ringFront: (issue 3527, Derek 2026-12-17) with stationLayout on, each town stand's walk-up ring lies on
-- the paving in front of the stand, not round it, its picture in the ring's middle (TownPropRules.FRONT_*,
-- StandRing.ahead, WalkUpController survey). Off, the ring circles the stand with its picture between the front and
-- the rim.
return { default = "off" }
