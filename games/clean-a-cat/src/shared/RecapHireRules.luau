--!strict
-- RecapHireRules (switch recapHire, issue 5168; Derek 2026-12-29: "worry more about fully fixing funnel drop offs"):
-- while the Main Quest is "Hire Jo" and the coins are there, the result card itself carries the way to him: one gold
-- button with Jo's picture, "Hire Jo!", in the spot of the waiting cats' faces (recapPick). Those faces took a player
-- who washes on from the card straight to the next cat, so the lit Helpers button (HireSpotRules), which waits while a
-- cat is in the arms or the tub, never came for them.
-- A tap closes the card and opens Helpers, where the guide's arrow is on Hire (hireLead). Claim! and the X stay as they
-- are, and a cat on the counter can still be taken. The faces are back once Jo is hired.
-- (switch recapDaily, issue 5354) "Claim a Daily gift" the same way: "Daily gift!" opens Daily, with the arrow on Claim
-- (questLead). One more quest is one more entry of WAYS, with its own switch.
-- (switch recapHireIn, issue 5168) Beside the card the button was a small round one, on every screen wider than a phone:
-- with it on the big button stands in the card, by Claim!, wherever its words fit there.
-- (switch recapHireNow, issue 5168) The button carries Jo's price, and a tap on it hires him at once, with no window
-- between. Where the price does not fit it opens Helpers as before, so no tap spends coins it did not name.
-- (switch recapShampoo, issue 5416) "Use Bubble Shampoo" too: "Shampoo!" with the pack's price, and a tap buys it, which
-- turns it on (shampooOn). Where the price does not fit it opens Supplies.
-- Pure, so tests/specs/RecapHireRules.spec.luau covers it; UI/Recap draws it, RecapController asks and acts.
local HireSpotRules = require(script.Parent:WaitForChild("HireSpotRules"))
local RecapPickRules = require(script.Parent:WaitForChild("RecapPickRules"))
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))
local ShampooOnRules = require(script.Parent:WaitForChild("ShampooOnRules"))

local RecapHireRules = {}

export type Way = {
	step: string, -- the GuideRules step it is for
	flag: string, -- its switch
	how: string, -- how the card closed (beside RecapPickRules.PICK and RecapClaimRules.CLAIM)
	window: string, -- what a tap opens
	name: string, -- the button's name
	say: string,
	short: string, -- over the small round button beside the card, as narrow as one face
	picture: string, -- an Icons name
	face: RecapPickRules.Face, -- the one entry of the pill beside the card
}

local function way(
	step: string,
	flag: string,
	how: string,
	window: string,
	name: string,
	say: string,
	short: string,
	picture: string,
	place: number -- under 1, where no counter place is, so it is never mistaken for a cat
): Way
	return (
		table.freeze({
			step = step,
			flag = flag,
			how = how,
			window = window,
			name = name,
			say = say,
			short = short,
			picture = picture,
			face = table.freeze({ place = place, cat = name, rarity = "Common", isNew = false }),
		}) :: any
	) :: Way
end

RecapHireRules.DAILY_FLAG = "recapDaily"
RecapHireRules.IN_FLAG = "recapHireIn"
RecapHireRules.NOW_FLAG = "recapHireNow"
RecapHireRules.SHAMPOO_FLAG = "recapShampoo"
RecapHireRules.WORKER = "Jo" -- WorkerRules' id
RecapHireRules.PLACE = "recap" -- the second argument of RequestHireWorker and RequestBuySupply from here, for the count
RecapHireRules.JO = way(
	HireSpotRules.STEP,
	"recapHire",
	"hire",
	HireSpotRules.WINDOW,
	"HireJo",
	"Hire Jo!",
	"Hire Jo!",
	"StaffJo",
	0
)
RecapHireRules.DAILY = way(
	"checkin",
	RecapHireRules.DAILY_FLAG,
	"daily",
	"Checkin",
	"DailyGift",
	"Daily gift!",
	"Daily!",
	"Calendar", -- the quest card's and the Daily tab's picture
	-1
)
RecapHireRules.SHAMPOO = way(
	ShampooGoalRules.USE_STEP,
	RecapHireRules.SHAMPOO_FLAG,
	"shampoo",
	ShampooGoalRules.WINDOW,
	"BuyShampoo",
	"Shampoo!",
	"Shampoo!",
	ShampooGoalRules.PICTURE,
	-2
)
RecapHireRules.WAYS = (
	table.freeze({ RecapHireRules.JO, RecapHireRules.DAILY, RecapHireRules.SHAMPOO }) :: any
) :: { Way }

-- The way the card shows now, or nil. `step`: the guide's step; `ready`: it is done and waits for its pay; `waits`: it
-- cannot be done yet (too few coins for Jo or the shampoo, no Daily gift to claim, shampoo held already).
function RecapHireRules.wanted(
	step: string?,
	ready: unknown,
	waits: boolean,
	isOn: (flag: string) -> boolean
): Way?
	if ready == true or waits then
		return nil
	end
	for _, each in RecapHireRules.WAYS do
		if each.step == step and isOn(each.flag) then
			return each
		end
	end
	return nil
end

-- The way `face` stands for; nil for a waiting cat.
function RecapHireRules.of(face: RecapPickRules.Face): Way?
	for _, each in RecapHireRules.WAYS do
		if each.face.place == face.place then
			return each
		end
	end
	return nil
end

-- The window to open after the card closed `how`; nil when no way was tapped.
function RecapHireRules.opens(how: string?): string?
	for _, each in RecapHireRules.WAYS do
		if each.how == how then
			return each.window
		end
	end
	return nil
end

-- The coins the button names, so that a tap on it may hire; nil: it opens the window.
function RecapHireRules.price(way: Way?, price: number?, isOn: (flag: string) -> boolean): number?
	local buys = way == RecapHireRules.SHAMPOO
		or (way == RecapHireRules.JO and isOn(RecapHireRules.NOW_FLAG))
	return if buys then price else nil
end

-- (recapShampoo) Whether the shampoo is still to be bought and the coins are there: a pack that turns on by itself, and
-- none held. `get` reads a Player attribute.
function RecapHireRules.canBuy(
	get: (name: string) -> unknown,
	isOn: (flag: string) -> boolean
): boolean
	return isOn(ShampooOnRules.FLAG)
		and ShampooGoalRules.stageFor(ShampooGoalRules.USE_STEP, get, isOn)
			== ShampooGoalRules.BUY
end

-- How the card closed by a tap on `way`'s button with the price on it: that tap pays.
function RecapHireRules.now(way: Way): string
	return way.how .. "Now"
end

-- The way whose priced button closed the card, or nil.
function RecapHireRules.paid(how: string?): Way?
	for _, each in RecapHireRules.WAYS do
		if RecapHireRules.now(each) == how then
			return each
		end
	end
	return nil
end

-- Where a hire or a pack was asked for: only the words we know, whatever a client sends.
function RecapHireRules.place(raw: unknown): string
	return if raw == RecapHireRules.PLACE then RecapHireRules.PLACE else "window"
end

-- The width of the button inside the card's foot, design px: `words` (picture and words) where the `room` holds it, else
-- the picture alone (`face`), else nil.
function RecapHireRules.inside(room: number, words: number, face: number): number?
	if words <= room then
		return words
	end
	return if face <= room then face else nil
end

return table.freeze(RecapHireRules)
