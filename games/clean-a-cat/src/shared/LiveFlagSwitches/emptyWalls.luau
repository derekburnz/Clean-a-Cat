--!strict
-- emptyWalls: the back door shut on a spa nobody has (issue 3727; Derek 2026-12-21: "empty spa's still have the 2 old
-- entrance format at back of spa", "only 1 goes to hotel so fill that gap properly"). A plot nobody has draws no
-- stations, so its back door (the Cat Hotel's door) stood open. On, every plot nobody has gets
-- CleanACat_Area_BackDoorShut (the hotel door, shut) at SpotGardenDoor on each client; it goes when a player gets the
-- plot. The second doorway beside it, the old VIP Room's, is wall in the plot models themselves since issue 3962, so
-- no wall piece is laid there any more and the back wall has one door with this switch on or off. Client only and a
-- look: nothing is saved or sent. Read by StreetDressRules (StreetDressController). Needs spaPlot. Off: the hotel
-- doorway stands open on a spa nobody has.
return { default = "off" }
