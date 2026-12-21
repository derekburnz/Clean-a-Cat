--!strict
-- emptyWalls: a back wall with one door on a spa nobody has (issue 3727; Derek 2026-12-21: "empty spa's still have
-- the 2 old entrance format at back of spa", "only 1 goes to hotel so fill that gap properly"). A plot nobody has
-- draws no stations, so its back wall showed both doorways open: the VIP Room's (closed by CleanACat_Area_VipDoorFill
-- once a player has the plot) and the back door's (the Cat Hotel's door). On, every plot nobody has gets the VIP fill
-- (wall) at SpotVipDoor and CleanACat_Area_BackDoorShut (the hotel door, shut) at SpotGardenDoor on each client; they
-- go when a player gets the plot. Client only and a look: nothing is saved or sent. Read by StreetDressRules
-- (StreetDressController). Needs spaPlot. Off: both doorways open as before.
return { default = "off" }
