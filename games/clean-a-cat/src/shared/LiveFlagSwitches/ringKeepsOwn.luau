--!strict
-- ringKeepsOwn: a town stand's walk-up ring (Controllers/WalkUpController, issue 3113) closes on walk-off only the
-- window it opened while that opening is still up. Off, a player who shut the Codes ring's Shop and opened the Shop
-- again from the HUD while still on the ring lost it the moment they stepped off. Client only; off by default.
return { default = "off" }
