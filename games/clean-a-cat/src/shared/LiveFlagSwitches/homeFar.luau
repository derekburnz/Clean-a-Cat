--!strict
-- homeFar: (issue 3767; Derek 2026-12-21: "add a spa teleport back button on bottom of screen if player is too far
-- from spa ... disapear when close enough to spa") the map's Home button at the bottom middle becomes a pill with the
-- house picture and the word "Spa", and shows only once the player is TownMapRules.FAR studs out from their own plot
-- (along the floor), going again inside NEAR. Read by Controllers/TownMapController and UI/TownMapCard. Needs townMap
-- (and townRing). Client only; the trip is the server's TownTravel "Home" as before. Off: the bare round house button
-- from 6 studs out, as before.
return { default = "off" }
