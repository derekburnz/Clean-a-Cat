--!strict
-- tabFade (issue 3322, Derek 2026-12-16: "on switching between tabs in menus like looks/pets screen feels like it
-- flashes a little", "make the pets / looks menu transition better as well as other menus that switch between tabs"):
-- a tab tap no longer pops the whole window in again from 85 %; the new tab's body fades in under the band in 0.16 s
-- (none with Reduced Motion). UI.open and UI/Motion. Client only. Off by default.
return { default = "off" }
