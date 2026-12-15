--!strict
-- takeSteady: (issue 3143, the Studio timing run of 2026-12-15: the Take pill flickered 4 times and the take stalled
-- 5.8 s after the counter line moved) with counterLine on, the counter cats Take pill stays on one cat (the nearest,
-- changing only when another is clearly nearer, and never during a walk up), sits on the spot the cat is seated at
-- rather than sliding with the step up, stays on a cat that steps up, and the take asks again every second with the
-- cat current place, waiting for it to sit. CarryController, TakeSteadyRules.
return { default = "off" }
