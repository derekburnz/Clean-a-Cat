--!strict
-- foamTurn: (issue 3736) in Foam up the cat turns a quarter three times over the bar so every side comes round to be
-- foamed, and the coat grows on the side facing the camera first, not on his back while the player rubs his front.
-- Read by Controllers/ScrubController (turnSide) and Effects/FoamCoat (reveal), Shared.FoamTurnRules. Needs washSides
-- and washMeter. Client only.
return { default = "off" }
