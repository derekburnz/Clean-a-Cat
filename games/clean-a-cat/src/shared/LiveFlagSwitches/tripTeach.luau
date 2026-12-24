--!strict
-- tripTeach (issue 4202; Derek 2026-12-23: "add a context tutorial after cat hotel unlocked showing expiditions"):
-- needs expeditionBoard and expeditionDesk (and their hotelExpeditions). Once the Cat Hotel is open, a save that never
-- brought an expedition crew home is led there one pointer at a time: the floor trail to the Expedition check-in
-- (20 s, at most three times a session), then the yellow guide arrow beside Garden Patrol, Auto fill and Send, and
-- once the crew is back the trail again and the arrow beside Collect. The first Collect saves the mark "firstTrip"
-- (BubbleRules.MARKS) and it never shows again. Nothing opens by itself; Hints off hides it. Client only
-- (TripTeachRules, TripTeachController). Off: no trail and no arrow, as before.
return { default = "off" }
