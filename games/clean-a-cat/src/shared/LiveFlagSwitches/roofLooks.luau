--!strict
-- roofLooks (issue 2998; Derek's page video reshoot list, 2026-12-12: "roof colour changes along with the walls"): a
-- worn wall look paints the spa's roof too, its panels, ridge and ceiling slab a step deeper than the walls
-- (ThemeOutsideRules.roof) and its gable ends the walls' colour (server Util/SpaOutside, PassWearService). The roof
-- gets its own colours back when the look comes off. Needs outsideLooks, passWear and catPass. Server.
return { default = "off" }
