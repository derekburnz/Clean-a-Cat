--!strict
-- lowDirt (issue 3787, Derek 2026-12-21: "on the lower dirt levels its not showing as much so fix that"): a level 1
-- or 2 cat reads clearly dirty. Four front facing mud patches show one level sooner (DirtRules.LOW_PIECES: the cheek
-- and the bib or chest join level 1, the brow splat and the right side join level 2), in the same patch style, and
-- those levels take a little more grime film (GrimeCoat.LOW_LEVEL). Levels 3 and 4 are unchanged, so they stay
-- dirtier. A level 1 or 2 scrub has two more patches. Read by shared/DirtRules (every trim of a dirty cat) and
-- client/Effects/GrimeCoat. Go-live: docs/growth/go-live/lowDirt.md.
return { default = "off" }
