--!strict
-- ringDoorCat: a town stand's walk-up ring (Controllers/WalkUpController, WalkUpRules.carried, issue 3309) opens its
-- window while the next customer's cat waits at the door; only a cat in the player's arms holds it shut. Off, any
-- carry state did, and a cat waits at the door whenever the tub is empty, so no stand opened in a running spa.
-- Client only; off by default.
return { default = "off" }
