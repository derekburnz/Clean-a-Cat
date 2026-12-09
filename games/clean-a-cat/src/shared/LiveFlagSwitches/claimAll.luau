--!strict
-- claimAll (issue 2549, Derek 2026-12-09: "Mixture for places where you can claim a lot of rewards, like playtime
-- gifts, etc. Make claim alls."): one Claim all, with a red count, where two or more rewards wait: Play gifts,
-- Achievements, the Cat Index milestones and the CatPass (and its Christmas look). One tap sends RequestClaimAll;
-- ClaimAllService pays every ready reward with its single Claim's checks and sends one notice, shown as one big pop.
-- Rules in shared/ClaimAllRules. No save field. Go-live line: docs/growth/go-live/claimAll.md.
return { default = "off" }
