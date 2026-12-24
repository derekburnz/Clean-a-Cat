--!strict
-- dryOwn: (issue 4284; Derek, 2026-12-24: "blow drying does it for you if you wait too long this shouldnt happen") the
-- blow dry never finishes by itself: the dryer waits beside the cat for as long as it takes and only a press held on
-- or near him fills the bar. Before, 6 s with no press (3 s without drySlow) and it dried him alone. The everyTip
-- finger is the help for a stuck player. Client only, nothing sent or saved. Read by Controllers/ScrubController
-- (Shared.DryStepRules).
return { default = "off" }
