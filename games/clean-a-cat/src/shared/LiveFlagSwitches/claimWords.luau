--!strict
-- claimWords: (issue 4466) a claim names all it gives: Claim all adds like rewards up ("6 Royal Crates", "+20% rare cats") where it
-- said each once, and an award that gives a crate says so. Words only, nothing paid changes. Read by ClaimAllRules
-- (WORDS_FLAG) and AchievementService.
return { default = "off" }
