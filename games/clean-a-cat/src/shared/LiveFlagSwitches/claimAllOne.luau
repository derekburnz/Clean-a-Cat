--!strict
-- claimAllOne (issue 5173, Derek 2026-12-29: "have an open all button even if there is only 1 reward to claim"): every
-- Claim all and Open all shows from the first thing waiting, not from two: Play gifts, the CatPass, the Cat Index, the
-- Cat Hotel, Quests and the Crates window (there still only once a pet is owned). Read through ClaimAllRules.least.
-- Client only, no save field: the server pays as before.
return { default = "off" }
