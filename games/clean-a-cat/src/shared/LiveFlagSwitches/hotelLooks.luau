--!strict
-- hotelLooks (issue 3619; Derek 2026-12-19: "the sectioned outlines of the spa on the outside and bottom of cat hotel
-- ... look a little odd also so fix how those blend together"): a worn wall look dresses the Cat Hotel annex behind
-- the spa as it dresses the spa's outside: skins on its outer walls, its outside band the walls' colour and, with
-- roofLooks, its roof the roof colour (server Util/SpaOutside, ThemeOutsideRules.ANNEX_FLAG). The hotel's inside stays
-- as it is. Needs outsideLooks, passWear and catPass. Server, nothing saved.
return { default = "off" }
