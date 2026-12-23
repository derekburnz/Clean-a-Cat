--!strict
-- spaClearCard: (issue 4110; the Studio check after the live push of 2026-12-23: on a phone in town the Teleport Spa
-- button sat on Suds's "A new helper, hooray!" card, over its words and part of its Sure! button) the town's Home
-- button (the Teleport Spa pill, or the round house) steps away while one of Suds's cards stands on its place at the
-- bottom of the screen, and comes back when the card goes; a card at the top right leaves it be. Read by
-- shared/TownMapRules (cardOver) and UI/TownMapCard (setCard), told by UI/SudsBubble (onPlaced). Needs townMap; made
-- for homeFar and teleportSpa. Client only. Off: the button shows over the card, as before.
return { default = "off" }
