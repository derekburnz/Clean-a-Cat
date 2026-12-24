--!strict
-- helperReach: (issues 4194, 4195) a helper takes a waiting cat only at the moment they reach it at the counter: until
-- then the cat and its customer stay in the line as they are, one helper is on the way to the counter at a time, and a
-- helper never comes for a cat whose customer is still stepping up. So no helper cat is put on a spot where another
-- still waits, and the customer walks to the waiting area only once the helper has the cat. If the cat is gone when
-- the helper gets there (the player took it, its customer left) they walk back with nothing and pick again. Read by
-- WorkerService, SpaService.lineForWorkers and HelperFetchController (HelperReachRules); needs helperFetch. Off by
-- default.
return { default = "off" }
