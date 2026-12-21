--!strict
-- washNoSite: (issue 3729, Derek 2026-12-21: "make sure construction areas never ruin minigame scene") while the
-- close-up wash view is up, the builder's working copy, his build site, his toolbox copy and a copy walking home are
-- hidden on this device, and shown again when the view goes down (Effects/BuilderRounds); client only; off by default
return { default = "off" }
