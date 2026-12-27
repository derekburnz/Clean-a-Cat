--!strict
-- tripOnce (issue 4719; Derek 2026-12-27: "this arrow line should never be in the game not even when its first unlocked
-- instead only once on unlock have the yellow arrow pointing to the stand at the end (not the line)"): the first
-- expedition's lesson, in place of tripTeach (issue 4202), which led a floor line to the check-in on every join. Needs
-- expeditionBoard and expeditionDesk (and their hotelExpeditions). In the session that opens the Cat Hotel the yellow
-- arrow stands over the Expedition check-in once, 30 s in all or until the Expeditions window opens; no line, and
-- never on a rejoin. In the window the guide arrow is beside Garden Patrol, Auto fill, Send and later Collect, as
-- before, until the first Collect. The save keeps two marks in the bubbles list ("tripStand", "firstTrip"). Client
-- only (TripTeachRules, TripTeachController). Off: no arrow at all.
return { default = "off" }
