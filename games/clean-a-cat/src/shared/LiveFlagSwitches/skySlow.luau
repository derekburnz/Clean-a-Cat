--!strict
-- skySlow: a slower change between the spa's day and the town's night (issue 3605, Derek 2026-12-19: "the night to
-- day switch too fast fix that"). While on, Effects/Sky eases the sky and light over SkyFadeRules.SLOW_SECONDS (10 s)
-- instead of 3 s, and fades even with skyFade off. Read by EffectsController. Client only. Its go-live line is
-- docs/growth/go-live/skySlow.md.
return { default = "off" }
