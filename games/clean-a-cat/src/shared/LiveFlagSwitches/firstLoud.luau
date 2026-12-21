--!strict
-- firstLoud: the first minute clicks louder (issue 3684). Suds' scrub needs a third of the rubbing
-- (FirstLoudRules.scrubNeed, client ScrubController.rubAt) and the path's first goal is Wash 4 cats with Suds' wash
-- counted as the first, so the goal card opens a quarter full (GuideRules.LOUD_FIRST, server GuideService.update,
-- FirstLoudRules.headStart).
return { default = "off" }
