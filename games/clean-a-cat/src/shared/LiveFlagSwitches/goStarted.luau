--!strict
-- goStarted: a build goal's Go arrow goes once that build is started, not when it is done (issue 3356, Derek
-- 2026-12-16). Read by Controllers/GuideController (BuildArrowRules.guideDone).
return { default = "off" }
