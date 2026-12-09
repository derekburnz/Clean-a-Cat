--!strict
-- textInk (issue 2313, Derek 2026-12-08: "if I have an 8 as the last number, the bottom half of the 8 is filled, but
-- the top isn't ... a lot of inconsistencies with UI text or things showing through"): every outlined word in the UI
-- gets one outline, 0.2 of its text size with round joins, so the holes of o, p, d, 8, 6, 9, 0, A, B and U are ink at
-- every size and the world never shows through a letter (UI/TextInk.luau, shared/TextInkViewRules.luau). Client
-- only; off by default. First session text changes too, so it ships behind this switch (rule 16).
return { default = "off" }
