--!strict
-- boxSure: the opening's first box is down and the camera is back with the player at most 10 s after the game has
-- loaded, also on a device that draws fewer than 4 frames a second, where the scene's clock stood still for good
-- (issue 5063). Faster devices see the same scene. The arrow's picture is fetched as the scene
-- starts, so it shows with the box. Read by Effects/OpeningScene, numbers in Effects/TruckDrop (SURE).
-- Client only. First session change.
return { default = "off" }
