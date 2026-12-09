--!strict
-- skyFade: a gentle fade between looks (issue 2583, Derek 2026-12-09: "the light change from day to night and sky is
-- really aggressive when stepping outside spa bounds into town"). While on, Effects/Sky eases every light, haze,
-- colour and bloom value over Sky.FADE_SECONDS when the look changes (the spa's day and the town's night), with the
-- clock running forward so the sun sets on the way out. Read by EffectsController. Client only. Its go-live line is
-- docs/growth/go-live/skyFade.md.
return { default = "off" }
