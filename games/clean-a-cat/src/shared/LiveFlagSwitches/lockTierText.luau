--!strict
-- lockTierText (issue 2786): every locked row and card darkened enough for white words, with one short white line
-- over it ("Locked until Tier 3", or the row's own reason such as "Build the Foam Bar first"). Rules in
-- shared/LockWordsRules, drawn by UI/LockLook (BuildWindow, HelperTubTab, CosmeticsWindow). Needs lockDark on. Off: the
-- lockDark look alone. Go-live line: docs/growth/go-live/lockTierText.md.
return { default = "off" }
