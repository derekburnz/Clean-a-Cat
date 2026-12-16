--!strict
-- takeButton: (issue 3296; Derek 2026-12-16: "pickup button is not that easy to click on mobile should be
-- frictionless like a button to take in middle of screen ish like on top of the cat or right below it", then "doesn't
-- need to be bigger just easier to click and see") taking a counter cat is one steady Take button on the screen, in
-- the lower middle, in place of the small pill over the cat that moved with the camera and showed only close up
-- (UI/HUD/TakeButton, shared/TakeButtonRules, Controllers/CarryController). Needs takeSteady, counterLine and
-- counterPills. First session, client only: the server's take checks are unchanged. Off: the pill as before.
return { default = "off" }
