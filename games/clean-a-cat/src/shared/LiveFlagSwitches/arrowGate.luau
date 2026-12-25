--!strict
-- arrowGate: issue 4607: every guide arrow is shown with two answers, "can the player do this now" and "is it done"
-- (ArrowGateRules), and goes the moment either says so; a goal's arrow and the idle hand wait while its window has
-- nothing to do (GoalDoRules); a guide takes away only its own floor arrow. Client only.
return { default = "off" }
