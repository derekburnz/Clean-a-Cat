--!strict
-- indexPlainBar (issue 4003, Derek 2026-12-22: "scroll bar in index looks weird"): the Cat Index's list shows its own
-- plain scroll bar, 8 px in soft ink as in Pets, Quests, Build and Looks, in place of legendPolish's pink track with a
-- line in its thumb. The legend's white pills stay. Needs indexTabs. Read by UI/IndexTabs. Client only.
return { default = "off" }
