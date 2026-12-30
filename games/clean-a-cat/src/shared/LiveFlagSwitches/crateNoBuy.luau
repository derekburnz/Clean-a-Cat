--!strict
-- crateNoBuy (issue 5338; Derek 2026-12-30: "Remove the Get More Crates button ... At least remove it from the crate
-- menu"): the Crates window has no Get more button and the crate window no Robux rows, unless a crate card in the Shop
-- opened it. Read by CrateViewRules.sellsHere. Client only, no save, price or product change.
return { default = "off" }
