--!strict
-- questClaimOne (issue 3910, Derek 2026-12-22: "even if there is only 1 thing to claim in quests show the claim all
-- button"): the Quests window's Claim all shows from one waiting award star, not only from two. Play gifts, the Index
-- and the CatPass keep two or more. Read by UI/QuestTabs through ClaimAllRules.questOffer. Needs claimAll, and
-- questClaimRow for its place in the tab row. Client only, no save field.
return { default = "off" }
