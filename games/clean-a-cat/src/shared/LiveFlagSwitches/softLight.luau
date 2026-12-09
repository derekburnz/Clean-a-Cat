--!strict
-- softLight: the softer, more even day light (issue 2540, Derek 2026-12-09: "the light is a little too aggressive").
-- While on, Effects/Sky uses Sky.SOFT for the day look instead of Sky.LOOK: less sun, more ambient, softer shadows,
-- less contrast and bloom, no sun rays. Read by EffectsController; needs skyDraft (no day look without it). Client
-- only. Its go-live line is docs/growth/go-live/softLight.md.
return { default = "off" }
