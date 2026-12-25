--!strict
-- introDoorCat: the Event Booth intro (bellIntro) plays with a customer's cat waiting at the counter (issue 4485; the
-- ad players' funnels of 2026-12-25). It waited while any cat was there, and one is in nearly every running spa, so
-- since introNoWash closed the gap at the tub it almost never played. Only a cat in the player's arms holds it back
-- now, and the first two main quests come first. Rules: BellIntroRules.carrying and tooSoon; read by
-- Controllers/BellIntroController. Needs bellIntro and introNoWash.
return { default = "off" }
