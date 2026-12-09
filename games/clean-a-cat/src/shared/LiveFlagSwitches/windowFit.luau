--!strict
-- windowFit (issue 2310, Derek's phone test 2026-12-08: "all of them are off-centered and a little too low"; "the little
-- bubbles to tab between things ... change where the menu shows up and how big it shows up ... are sticking out of the
-- banner"; "it's showing my money while I'm in the settings menu"). Every window sits in the middle of the room under
-- the top bar, the coin pill steps away while a window is open, the band shows the coins only where they are spent, the
-- X stands higher on the band, a tab group's windows keep one place and size, and the picture tabs fit inside the band
-- with their 44 px tap kept; since issue 2317 the Looks luck chip stands under its picture. Read by UI/Window,
-- UI/WindowTabs and UI/CosmeticsWindow. Client only. Go-live line:
-- docs/growth/go-live/windowFit.md.
return { default = "off" }
