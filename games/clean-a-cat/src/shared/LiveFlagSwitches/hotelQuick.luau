--!strict
-- hotelQuick: the Cat Hotel builds in 10 seconds, not 20 minutes, and a hotel build that was already running ends
-- within 10 seconds (issue 4188, Derek 2026-12-23: "lower the cat hotel upgrade to 10 seconds it unlocks a fun part of
-- the game that gets players to stay"). Price and the hotel rooms stay. Needs catHotel and expansionDoor
-- (BuildRules.HOTEL_QUICK_FLAG, shortenQuick, BuildService, BuildWindowController); off by default
return { default = "off" }
