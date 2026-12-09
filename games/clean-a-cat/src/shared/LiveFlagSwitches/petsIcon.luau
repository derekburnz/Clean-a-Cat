--!strict
-- petsIcon (issue 2577): with topIconRow on, Pets gets a round icon of its own in the top row before Looks, and the
-- Cats window drops its Pets and Looks tabs (each has its own icon then). Read by UI/HUD/SideButtons and UI init.
-- Client only; off by default.
return { default = "off" }
