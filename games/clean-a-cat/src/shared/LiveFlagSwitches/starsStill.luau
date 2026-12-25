--!strict
-- starsStill: no racing stars (issue 4581, Derek 2026-12-25: "The stars in the sky shifting super fast look weird").
-- While on, Effects/Sky hides the stars and moon while a fade between the spa's day and the town's night runs the
-- clock, and brings them out once it stands still. Needs skyFade or skySlow. Read by EffectsController. Client only.
-- Its go-live line is docs/growth/go-live/starsStill.md.
return { default = "off" }
