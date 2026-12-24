--!strict
-- takeSat: (issue 4277, Derek 2026-12-24: "don't show the take the cat arrow while its in crate wait until on
-- counter") the take guide (the "Take the cat" finger and words, the screen edge arrow, the pointer over the cat)
-- waits until the cat is out of its crate on the counter. Read by Controllers/CarryController (takePoint,
-- leadToTake). Rules: Shared/TakeSatRules. Client only, first session. Off: it points from the moment the customer
-- sets off, as before.
return { default = "off" }
