--!strict
-- lockWhy: a Build row locked behind another build says what opens it, "Needs Cat Hotel" beside that build's picture,
-- never a bare "Locked" (issue 3308, Derek 2026-12-16: "hotel rooms build just says locked but its not obvious why").
-- Read by BuildViewRules.builds and BuildViewRules.upgrades (words from LockWordsRules.needs).
return { default = "off" }
