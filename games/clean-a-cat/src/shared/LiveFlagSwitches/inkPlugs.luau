--!strict
-- inkPlugs (issue 2715, Derek 2026-12-10: "the inside of letters don't show the proper thickness of lettering
-- bordering ... across my entire game"): Roblox's text outline leaves a light dot inside any letter hole it is thicker
-- than (a, d, e, o, 9, 0, R). With this on, every outlined word gets three copies in its outline colour, nudged a third of a
-- turn apart under a copy of the words, so each hole is the outline colour all the way through (UI/TextInkPlugs.luau,
-- shared/TextInkViewRules.luau). Client only; off by default. First session text changes too (rule 16).
return { default = "off" }
