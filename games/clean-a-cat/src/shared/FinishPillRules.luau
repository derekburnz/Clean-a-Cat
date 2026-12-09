--!strict
-- FinishPillRules: Finish now on a running build's pill in the Build window (switch finishPill, issue 1755). Derek,
-- 2026-12-04, on the pinned pill ("Cat Hotel 19m"): "on outgoing builds this is where you can add skip times for
-- robux", and on the board's floating "E Finish now": "don't use bubbles like this aroudn the shop it adds bloat".
--
-- With the switch on (and finishNow, buildPin and buildWindow, which make the offer and the pill): each running
-- build's pill has one button beside it with a picture, "Finish now" and Roblox's price ("35 Robux"), or "Use
-- saved" when a saved credit covers it. The board's and the hotel door's Finish now prompts are gone, and a running
-- build has no board prompt at all while builds start in the window. The same rules as before decide the offer
-- (FinishRules: by the time left, never under 15 s left, one finish a build, waiting always free). A press asks the
-- server (RequestFinish), which checks everything again and opens Roblox's own purchase prompt; the server no longer
-- asks the player to stand by the board for it. A saved finish is spent only on a second press within
-- CONFIRM_SECONDS, since no Roblox prompt stands between a stray tap and a credit that was paid for. Nothing
-- flashes, counts down or pops up, and a "no" is never asked again.
-- Pure, so tests/specs/FinishPillRules.spec.luau covers it.
local FinishRules = require(script.Parent:WaitForChild("FinishRules"))

local FinishPillRules = {}

FinishPillRules.FLAG = "finishPill"
FinishPillRules.PIN_FLAG = "buildPin"
FinishPillRules.WINDOW_FLAG = "buildWindow"
FinishPillRules.SEEN_REMOTE = "ReportFinishSeen"
FinishPillRules.CONFIRM_SECONDS = 4 -- a saved finish's second press counts this long after the first
-- The button's two short lines (a phone's button is about 130 px wide at the 14 px text floor)
FinishPillRules.TOP = "Finish now"
FinishPillRules.CREDIT = "Use saved" -- under TOP when a saved finish covers it
FinishPillRules.CONFIRM_TOP = "Tap again"
FinishPillRules.CONFIRM = "to use it"
FinishPillRules.ICON = "Finish" -- an Icons name
FinishPillRules.MAX_ROWS = 2 -- rows of pills with buttons before the pills fold into one as before (no button then)

export type Offer = {
	slot: string, -- the build's slot (BuildRules.SLOTS), what RequestFinish names
	credit: boolean, -- a saved finish covers it: no Robux
	tier: number,
	price: number?, -- Roblox's price for the tier's product; nil for a credit
}

type IsOn = (flag: string) -> boolean

-- True when the pill carries Finish now and the world's prompts for it are gone.
function FinishPillRules.active(isOn: IsOn): boolean
	return isOn(FinishPillRules.FLAG)
		and isOn(FinishRules.FLAG)
		and isOn(FinishPillRules.PIN_FLAG)
		and isOn(FinishPillRules.WINDOW_FLAG)
end

-- The offer on the pill of the build in `slot` with `left` seconds to go, or nil for none: under 15 s left, or a
-- tier whose product has no price yet (`priceOf(key)` is Roblox's price for a product key, nil when it has none).
function FinishPillRules.offer(
	slot: string,
	left: number,
	credits: { [string]: number },
	priceOf: (key: string) -> number?,
	isOn: IsOn?
): Offer?
	local tier = FinishRules.tier(left, isOn) -- (buildProgress) none under a minute left
	if tier == nil then
		return nil
	end
	if FinishRules.creditFor(credits, tier) then
		return { slot = slot, credit = true, tier = tier }
	end
	local price = priceOf(FinishRules.TIERS[tier].key)
	if price == nil or price ~= price or price <= 0 or price == math.huge then
		return nil
	end
	return { slot = slot, credit = false, tier = tier, price = math.floor(price) }
end

-- The button's two lines. `confirming`: a saved finish was pressed once and waits for its second press.
function FinishPillRules.words(offer: Offer, confirming: boolean): (string, string)
	if offer.credit then
		if confirming then
			return FinishPillRules.CONFIRM_TOP, FinishPillRules.CONFIRM
		end
		return FinishPillRules.TOP, FinishPillRules.CREDIT
	end
	return FinishPillRules.TOP, `{offer.price} Robux`
end

-- What a screen reader and the UI gate hear for the button.
function FinishPillRules.says(offer: Offer, name: string, confirming: boolean): string
	if offer.credit then
		return if confirming
			then `Tap again to use your saved finish on the {name}`
			else `Use your saved finish on the {name}`
	end
	return `Finish the {name} now for {offer.price} Robux`
end

-- A press on a saved finish's button at `now` (os.clock), the first press having been at `firstAt` (nil for none):
-- true when this press spends it. A Robux offer never waits: Roblox's prompt is its confirm.
function FinishPillRules.spends(offer: Offer, firstAt: number?, now: number): boolean
	if not offer.credit then
		return true
	end
	return firstAt ~= nil
		and now - firstAt >= 0
		and now - firstAt <= FinishPillRules.CONFIRM_SECONDS
end

-- Where the strip's pieces go: piece `i` is `widths[i]` wide (a pill, or a pill with its button), the strip `room`
-- wide, `gap` between pieces. Left to right, a piece that does not fit starts the next row (a row's first piece is
-- placed even when it is wider than the strip). Returns each piece's row (from 1) and left edge, and the row count.
function FinishPillRules.place(
	widths: { number },
	room: number,
	gap: number
): ({ { row: number, x: number } }, number)
	local out: { { row: number, x: number } } = {}
	local row, x = 1, 0
	for _, width in widths do
		if x > 0 and x + width > room then
			row += 1
			x = 0
		end
		table.insert(out, { row = row, x = x })
		x += width + gap
	end
	return out, if #widths > 0 then row else 0
end

return table.freeze(FinishPillRules)
