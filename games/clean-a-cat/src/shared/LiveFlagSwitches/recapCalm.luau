--!strict
-- recapCalm: (issue 3182, wash loop polish round 4) the "hold to clean" hand stays hidden while the player keeps
-- stroking the cat, a reward popup (a crate, a gift) waits until the recap card closes, Next cat sits in one screen
-- spot on every middle recap card, and Suds's build reminder ask comes only while a build is running
-- (RecapCalmRules; UI/HUD/PressHint, UI/init, UI/Recap, NotifyAskService). Off: as before.
return { default = "off" }
