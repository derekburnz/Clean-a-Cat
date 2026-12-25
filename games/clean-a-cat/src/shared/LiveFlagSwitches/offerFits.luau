--!strict
-- offerFits (issue 4583, Derek 2026-12-25: "The two builders pop-up UI bubble goes off the right side of the menu for
-- build on mobile"): the "2 builders" offer at the end of the Build window's tabs (UI/BuildWindow, drawOfferPill)
-- keeps a set width inside the room the tabs leave and its words shrink to fit, instead of growing past the window's
-- right side around words a phone draws larger than they were measured. Off by default.
return { default = "off" }
