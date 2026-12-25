--!strict
-- feedbackSender: each Send feedback entry in the DataStore Feedback_v1 also keeps who sent it, the Roblox username
-- and user id as the server knows them (FeedbackService, FeedbackRules.entry, issue 4603, Derek 2026-12-25). Off: an
-- entry keeps no name or id, as before. Never shown in the game, in analytics or in a public log.
return { default = "off" }
