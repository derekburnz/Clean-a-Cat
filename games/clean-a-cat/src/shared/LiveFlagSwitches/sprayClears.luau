--!strict
-- sprayClears: (issue 5404) in the rinse of the longer wash (washThorough) the foam round a place goes as soon as that
-- place is done; foam it shared with the place beside it used to stay until both were, so a short spray looked like it
-- did nothing. And the places of a side lie further apart, so fewer of them. Read by Effects/FoamCoat (sync) and
-- Spa/SideSpots (WashThoroughRules.APART), with spotsFoam. Client only, nothing sent or saved
return { default = "off" }
