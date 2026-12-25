---
name: market-free
description: Free first Market item and the Market goal done by taking it (issue 4172, marketFree, PR 4218)
---
- Derek 2026-12-23 8:53 PM ET: "for the go to market goal add a get item from market (make first item a scripted free one)".
- marketFree (needs townStall, stallStock, spaSupplies; goal part needs goalVariety). Thread's picks, not his words: ONE goal, not a second one: the goal id visitStall keeps its place, pay (30) and picture and reads "Get a free Market item", done by the take, not by arriving. The free item is the Wash Kit (fixed, nothing random, so no odds; it can never fail to give). It is a seventh card ahead of the stock, a gift and FREE on a green button, one tap. Every player who has not taken it gets it, also one past the goal.
- Code: TownStallRules (FREE_FLAG, FREE_SLOT "free", FREE_ITEM, freeOn, freeOffer), TownStallService.onFree on the BuyStallItem remote, top level save field marketFree (SaveSchema), GoalVarietyRules.state(raw, isOn, freeTaken), GuideRules.MARKET_FREE and marketed() at the end of stepNow and in GuideViewRules.line, StallCard.buyButton. Event stall_bought with slot "free" (no new event name). Spec MarketFree.spec, gate scene StallFree.
- To change the free item: TownStallRules.FREE_ITEM must be a kit in BUNDLES; a pet or crate needs a new give path in onFree.
- Review-QA sent the first version back: a once-ever mark must be a top level save field, never a new key inside a table an old server rewrites through its own clean (goalMore, bellsGacha; same trap as PR 3782). SaveSchema keeps unknown top level keys.
- Other traps: a spec must require with Shared:WaitForChild(...) (the strict checker cannot follow ReplicatedStorage.Shared). `x.y = v` followed by a line starting with "(" needs a local instead (StyLua drops the semicolon). Merge main and resolve conflicts before editing more.
- prepush --screens on 2026-12-23 was red only in ShopRevampInfoGoldenSponge at the six dev sizes; the same on main 3790504e alone, not from this PR.
- Not yet seen in Studio or on dev.
