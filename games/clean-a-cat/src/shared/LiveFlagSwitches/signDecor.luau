--!strict
-- signDecor (issue 2580): each player's spa name sign (the gate sign on the town ring) wears trims from what they
-- own: a flower planter from any Spa Sign upgrade, a neon tube (Neon tier) or a gold frame (Gold tier), and a wreath,
-- string lights, icicles or a lit pine for each Winter Bells look owned. Looks only, no perk, nothing sold. Read by
-- SignDecorService (server, the Player attribute) and SignDecorController (client, the models). Off by default.
return { default = "off" }
