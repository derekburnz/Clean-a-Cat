--!strict
-- tripAfterWash (issue 4837): the yellow arrow over the Expedition check-in (switch tripOnce) comes after a finished wash
-- too, and waits only while a wash is under way or the washed cat leaves. Without it a finished wash counts as one until
-- the next cat sits down, so a player who opens the Cat Hotel right after a wash may never see the arrow. Needs
-- tripOnce. Client only (TripTeachController, HireSpotRules.washing). Off: the old reading.
return { default = "off" }
