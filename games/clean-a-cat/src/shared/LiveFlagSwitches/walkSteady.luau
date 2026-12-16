--!strict
-- walkSteady: (issue 3213, round 6 of the wash loop polish; needs nextCatCarry) the walk a Next cat tap takes the
-- player on always reaches the tub (Shared/WalkSteadyRules). The server says a taken cat's kind before "arms"
-- (SpaService.sayCarry), so a cat picked by its face no longer restarts the carry and drops the walk; a jump (touch
-- auto jump) or a brush of the thumbstick no longer ends the walk, only a real move or a window does, and auto jump is
-- off while the game walks the player (Spa/AutoWalk). The take's second ask goes 0.25 s after the first and the tub's
-- ask 0.2 s before the hop lands (Controllers/CarryController). Off: as before.
return { default = "off" }
