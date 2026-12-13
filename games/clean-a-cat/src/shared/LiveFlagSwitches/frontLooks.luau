--!strict
-- frontLooks (issue 3033; Derek 2026-12-13: "show the sign outside (style changing also) ... and the decorations for
-- that changing also"): a worn solid wall look (Mint, Peach, Lilac, Disco, Royal) gives the spa's name signs a skin
-- too, its colour with marquee dots round the name (PatternLookRules.FRONT_SIGNS, client Spa/SignPattern), and every
-- wall look paints the awnings' coloured stripes and the flower pots by the door in its stripe colour
-- (ThemeOutsideRules.FRONT_STRIPES, server Util/SpaOutside). Needs outsideLooks, passWear and catPass (spaSign for the
-- sign). Server and client, nothing saved.
return { default = "off" }
