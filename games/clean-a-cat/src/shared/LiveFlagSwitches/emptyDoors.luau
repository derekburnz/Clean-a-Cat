--!strict
-- emptyDoors: a calm look for a spa nobody has (issue 3317; Derek 2026-12-16, of the waiting signpost and the cat on
-- a mat in front of every empty spa: "no need to show this same thing on everystore just maybe have the doors closed
-- with a empty sign"). On, every plot nobody has gets the spa's glass doors (CleanACat_Prop_GlassDoors), shut and
-- still, with a small Empty sign hung on them (CleanACat_Prop_EmptySign) on each client; the closed spa (closedSpa)
-- keeps its drawn curtains but leaves out its half shutter, mat and cat, and the waiting signpost (waitSign) is not
-- placed. They go when a player gets the plot. Client only and a look: nothing collides, takes a tap or stops the
-- camera, nothing is saved or sent. Read by StreetDressRules (StreetDressController) and WaitingSignRules. Needs
-- spaPlot. Off: the signpost and the closed spa as before.
return { default = "off" }
