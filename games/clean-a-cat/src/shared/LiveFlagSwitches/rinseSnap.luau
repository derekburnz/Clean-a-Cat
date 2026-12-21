--!strict
-- rinseSnap: (issue 3736) in the rinse the foam puff nearest the aim pops after RinseRules.SNAP_SOAK of water every
-- time, not only the first, so foam under the stream falls off at once. Read by Controllers/ScrubController (rinseAt).
-- Needs rinseNow. Client only.
return { default = "off" }
