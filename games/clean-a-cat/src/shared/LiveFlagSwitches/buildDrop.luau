--!strict
-- buildDrop: (issue 2277, Derek 2026-12-08) the build finish moment gets a satisfying version: the build shows as a
-- blue outline, its pieces drop in from the sky one at a time with a puff and a soft thud each, the builder works on
-- two or three different sides, the outline fades as the last piece lands and the glow and sparkle finish it; about
-- 4.5 seconds, a tap skips it, Reduced Motion plays nothing (Effects/BuildMoment, EffectsController); needs
-- buildMoment and buildShow; client only, nothing saved; first session; off by default
return { default = "off" }
