--!strict
-- teleportSpa: (issue 4005; Derek 2026-12-22: "sometimes spa button (rename it teleport spa) stays in view when menus
-- are open") the Spa pill in town reads "Teleport Spa", beside the same house picture, and goes the moment a window or
-- the big reward popup opens, where it waited for TownMapController's next look; the names floating over the town
-- stands hide while a window is open too. Read by shared/TownMapRules, UI/TownMapCard and
-- Controllers/StationTitleController. The word needs homeFar (and so townMap and townRing). Client only. Off: "Spa",
-- the button goes at the next look, and the names stay over an open window, as before.
return { default = "off" }
