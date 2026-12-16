--!strict
-- scrubSpot (issue 3347, Derek 2026-12-16: "the dirt section should not just fully go down whenever someone
-- scrubs anywhere it should be they have to scrub the section"): a rub counts only for the mud patch under the sponge
-- (on one of its parts, or within ScrubSpotRules.MARGIN of the sponge reach of one), not for every patch within the
-- whole reach; a patch then takes ScrubSpotRules.NEED of the rubbing; the grime film on a part of the coat fades with
-- the mud near that part. Read by client/Controllers/ScrubController (rubAt, onSpot, sight) and
-- client/Effects/GrimeCoat. Go-live: docs/growth/go-live/scrubSpot.md.
return { default = "off" }
