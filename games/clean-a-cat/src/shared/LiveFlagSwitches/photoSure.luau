--!strict
-- photoSure (issue 4440): the photo of a quick wash is held until the visit is long enough. When its timer ended a hair
-- early by the clock it paid nothing and nothing asked again, so the wash never ended. Now it waits the rest and pays.
-- Read by SpaService (SpaRules.photoLeft).
return { default = "off" }
