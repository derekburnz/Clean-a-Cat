--!strict
-- doorMarks (issue 3518; Derek 2026-12-17: "make the exclamation marks show up sooner when leaving spa like right
-- after going out doors not leaving entire property"): with softMarks on, the world "!" over a town gift and over a
-- town stand with a reward waiting counts the player as inside their spa only while their own spa's roof or ceiling is
-- over their head (client/Spa/OwnRoof), so the marks show as soon as they step out of the doors. Off: inside is the
-- old SPA_RADIUS (48 studs) round the plot's middle. Read by TownGiftRules.markerShown and ReadyBangViewRules.outside
-- through TownGiftController and WalkUpController. Client only; no remote, save or server change.
return { default = "off" }
