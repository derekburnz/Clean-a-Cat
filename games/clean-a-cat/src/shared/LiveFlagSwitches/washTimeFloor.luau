--!strict
-- washTimeFloor: the server's own wash timing floors (issue 3009, research 2949), read by SpaService through
-- WashTimingRules: a wash under 1.0 s a hand step, a scrub under 1.0 s after the tub or brush strokes under 0.15 s a
-- gap over the brushing is paid as a slow one (no speed stars); any other wash keeps its stars however fast, the old 2
-- s a step floor no longer taking one. Not visible to an honest player.
return { default = "off" }
