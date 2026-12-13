--!strict
-- createdStamp: (issue 2951) a save whose createdAt is 0 (every new save made from SaveSchema.template(0)) takes
-- ProfileStore's first session time at load, so the return gift waits for the next UTC day and day funnels count from
-- the real first join (DataService.load). Server only.
return { default = "off" }
