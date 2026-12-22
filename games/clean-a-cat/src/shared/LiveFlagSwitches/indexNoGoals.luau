--!strict
-- indexNoGoals (issue 4001, Derek 2026-12-22: "the 12/24 thing etc is still in this menu"): the Cat Index has no goal
-- boxes ("Common 12/24", "Index 31/32") beside its tabs, finished or not. The tabs share the row, Claim all shows at its
-- right end from the first waiting reward, and each rarity's header in the list says its next reward. Needs indexTabs,
-- indexOneList, indexLegend, claimAll, claimAllMiddle and claimAllTop. Read by UI/IndexTabs. Client only: the server
-- pays as before (ClaimAllService).
return { default = "off" }
