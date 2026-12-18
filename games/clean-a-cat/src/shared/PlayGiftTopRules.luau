--!strict
-- PlayGiftTopRules: what the top of the Play gifts window shows (issue 3528, switch giftTop, needs giftBoard). Derek,
-- 2026-12-17: "the top timer/next reward showing/claim of the play gifts menu could use a little improvement". The
-- strip becomes the card of the next gift: its picture and what it gives on the left, a big countdown with the bar
-- in the middle, and one Claim at the right that is gray while the clock runs and green once a gift waits. Pure, so
-- tests/specs/PlayGiftTopRules.spec.luau covers it; UI/PlayGiftBoard draws it. The server stays the only judge of a
-- claim (PlayGiftService); this only says what to show.
--   top(seconds, got, allOn) -> Top   allOn: Claim all is offered (ClaimAllRules.offer with the waiting count)
local ClaimAllRules = require(script.Parent:WaitForChild("ClaimAllRules"))
local PlayGiftBoardRules = require(script.Parent:WaitForChild("PlayGiftBoardRules"))
local PlayGiftRules = require(script.Parent:WaitForChild("PlayGiftRules"))

local PlayGiftTopRules = {}

PlayGiftTopRules.FLAG = "giftTop"
PlayGiftTopRules.WAIT_CAPTION = "Next gift in"
PlayGiftTopRules.READY_HEADLINE = "Ready!"
PlayGiftTopRules.DONE_HEADLINE = "All done!"
PlayGiftTopRules.CLAIM = "Claim"

-- wait: the clock runs toward `index`, Claim is gray. ready: `index` waits, Claim takes it. all: two or more wait and
-- Claim all is offered. done: every gift of today taken, no Claim.
export type Mode = "wait" | "ready" | "all" | "done"

export type Top = {
	mode: Mode,
	index: number?, -- the gift the card shows: the one to take, or the one the clock runs toward
	what: string, -- what that gift gives, short: "250", "Crate"
	caption: string, -- the small words before the big ones
	headline: string, -- the big words: the countdown, "Ready!" or "All done!"
	button: string, -- Claim's words, "" when there is no Claim
	count: number, -- gifts waiting, for the red count on Claim all
	fill: number, -- the bar, 0 to 1
	played: string, -- time played today
}

function PlayGiftTopRules.top(seconds: number, got: number, allOn: boolean): Top
	local strip = PlayGiftBoardRules.strip(seconds, got)
	local played = PlayGiftBoardRules.played(strip.played)
	if strip.done then
		return {
			mode = "done",
			index = nil,
			what = "",
			caption = "", -- the grid's "Come back tomorrow" says the rest (giftsTomorrow)
			headline = PlayGiftTopRules.DONE_HEADLINE,
			button = "",
			count = 0,
			fill = 1,
			played = played,
		}
	end
	if strip.waiting > 0 then
		local all = allOn and strip.waiting >= 2
		local index = math.max(1, got + 1)
		return {
			mode = if all then "all" else "ready",
			index = index,
			what = PlayGiftBoardRules.what(index),
			caption = if all then `{strip.waiting} gifts` else "",
			headline = PlayGiftTopRules.READY_HEADLINE,
			button = if all then ClaimAllRules.LABEL else PlayGiftTopRules.CLAIM,
			count = strip.waiting,
			fill = 1,
			played = played,
		}
	end
	local index: number? = nil
	for _, view in PlayGiftBoardRules.cards(seconds, got) do
		if view.state == "next" then
			index = view.index
			break
		end
	end
	return {
		mode = "wait",
		index = index,
		what = if index then PlayGiftBoardRules.what(index) else "",
		caption = PlayGiftTopRules.WAIT_CAPTION,
		headline = PlayGiftRules.clock(strip.nextIn or 0),
		button = PlayGiftTopRules.CLAIM,
		count = 0,
		fill = math.clamp(strip.fill, 0, 1),
		played = played,
	}
end

return table.freeze(PlayGiftTopRules)
