--!strict
-- GiftLeadRules: the quest "Open a play gift" leads by itself (switch giftLead, issue 4726; Derek 2026-12-27: make the
-- steps new players stop at "more obvious", "play gift opened"). As on a hire quest (HireLeadRules), the goal arrow
-- is on the HUD's Gifts button with no Go tap and no time limit, then on the green Claim inside the window, until the
-- quest is done. It waits while no gift is ready (GoalDoRules). No window opens by itself.
-- Pure, so tests/specs/GiftLeadRules.spec.luau covers it; Controllers/GuideController asks.
local GiftLeadRules = {}

GiftLeadRules.FLAG = "giftLead"
GiftLeadRules.WINDOW_FLAG = "goPlayGift" -- the quest's Go opens the play gifts window (GuideViewRules.go)
GiftLeadRules.STEP = "playGift" -- the quest's id in GuideRules

type IsOn = (flag: string) -> boolean

-- Whether the arrow for the quest `id` goes on to Claim inside the window, also after the player's own Go.
function GiftLeadRules.claims(id: string?, isOn: IsOn): boolean
	return id == GiftLeadRules.STEP and isOn(GiftLeadRules.FLAG) and isOn(GiftLeadRules.WINDOW_FLAG)
end

-- Whether the quest `id` leads by itself now; `ready`: it is done and waits for its own Claim.
function GiftLeadRules.leads(id: string?, ready: unknown, isOn: IsOn): boolean
	return ready ~= true and GiftLeadRules.claims(id, isOn)
end

return table.freeze(GiftLeadRules)
