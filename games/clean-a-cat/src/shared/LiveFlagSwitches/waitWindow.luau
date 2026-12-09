--!strict
-- waitWindow: (issue 2535, Derek 2026-12-09) in the walk-in spa the white window seat with its four pink cushions left
-- of the door (the old strays display window) is taken out, a wainscot strip finishes the wall under the window, and
-- the waiting area moves there: the WaitSeats builds stand under the left front window and Suds's bed moves right of
-- the door where they stood; a WaitSeats model with a seat for the player and each hired helper (2 to 4 seats) always
-- stands, tips only from the built tier (WaitWindowRules, PlotService, CatalogueService); needs spaInside, and
-- waitSeats for the seats; the room is made over when the plots are placed, so it takes effect on the next server;
-- server only; off by default
return { default = "off" }
