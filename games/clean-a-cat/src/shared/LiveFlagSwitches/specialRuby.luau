--!strict
-- specialRuby: the Special rarity is ruby red everywhere instead of a second purple beside Epic (issue 5219, Derek
-- 2026-12-29: "make the coloring for special not look so close to epic its hard to tell"). UI/Kit sets
-- Kit.RARITY.Special from it, and Kit.rarityEdge the outlines; UI/QueueWindow has the special visitor's card. Its
-- go-live line is docs/growth/go-live/specialRuby.md.
return { default = "off" }
