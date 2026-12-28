--!strict
-- visitSpas: players walk into each other's spas and look around, with no invisible wall in the way (issue 4692). Only
-- a spa nobody has stays shut, at its doors, and the server puts whoever is still inside out on the pavement when its
-- owner leaves. The owner's "Visitors can come in" setting (visiting) still closes a spa. Read by PlotController and
-- VisitService through VisitRules.
return { default = "off" }
