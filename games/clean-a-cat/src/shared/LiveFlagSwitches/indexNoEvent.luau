--!strict
-- indexNoEvent: (issue 4745) the Index has no event chip, colour or word. The old event pets stand in their rarity's
-- list and the old event looks with their kind, found or not, each with the crate that gives it now and its chance. Read
-- by UI/IndexTabs through IndexTabRules.noEvent, which needs cosmeticCrates on too. Client only.
return { default = "off" }
