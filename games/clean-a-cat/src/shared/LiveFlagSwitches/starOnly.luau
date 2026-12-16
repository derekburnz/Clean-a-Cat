--!strict
-- starOnly: a special visitor's arrival shows no pop up (the notice card "A special visitor brought X! Only you can
-- wash them" and Suds's guide card "A special visitor!" are cut). The gold star over the visitor's head says it, and
-- it carries a small red "!" until the save has washed its first visitor's cat (SpecialRules.announces and firstMark,
-- SpaService, BubbleController, Effects/VisitorArrival; issue 3281, Derek 2026-12-16). Needs specialVisitors on.
return { default = "off" }
