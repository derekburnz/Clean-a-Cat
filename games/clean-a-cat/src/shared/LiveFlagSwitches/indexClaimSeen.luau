--!strict
-- indexClaimSeen (issue 3284, Derek 2026-12-16: "index button has red exclamation mark with nothing new or to claim"):
-- an Index step reached in a rarity that is not in view always shows. The goal beside the tabbed Index's tabs is the
-- first rarity with a step to claim when the one in view has none, and with indexLegend that rarity's legend button
-- wears a red "!" (UI/IndexTabs, IndexLegendRules.claimGroup). Client only, nothing saved.
return { default = "off" }
