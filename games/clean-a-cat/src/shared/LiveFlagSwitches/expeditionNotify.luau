--!strict
-- expeditionNotify (issue 3655): a player who leaves with a Hard or Extreme expedition crew away is sent one
-- "Your pets are back from their expedition!" notification when the last of those crews is back (NotifyRules,
-- NotifyService). Needs longBuildOffer and hotelExpeditions. Go-live line docs/growth/go-live/expeditionNotify.md.
return { default = "off" }
