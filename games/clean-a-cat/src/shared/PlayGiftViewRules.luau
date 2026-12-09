--!strict
-- PlayGiftViewRules: what the Play gifts window shows in its gift card look (issue 2317, switch giftLook). Pure, so
-- tests/specs/PlayGiftViewRules.spec.luau covers it; UI/PlayGiftCard draws it.
--   hero(seconds, got) -> Hero     the band's gift: the next one to take (waiting or counting down), or done
--   trackFill(seconds) -> number   how far along the track (0 at the first gift, 1 at the last) today's play has come
--   what(index) -> string          (playGiftSteps, issue 2550) the words under a gift on the track: "25", "4 supplies"
local CheckinViewRules = require(script.Parent:WaitForChild("CheckinViewRules"))
local PlayGiftRules = require(script.Parent:WaitForChild("PlayGiftRules"))

local PlayGiftViewRules = {}

PlayGiftViewRules.FLAG = "giftLook"
PlayGiftViewRules.DONE_TEXT = "More tomorrow!"

export type Hero = {
	state: "ready" | "wait" | "done",
	index: number?, -- the step, 1 to #STEPS; nil once all are taken
	icon: string, -- UI/HUD/Icons name
	words: string, -- what the gift is, short: "50", "6 supplies", "Finish now", "Bubble crate"
	clock: string, -- "3:20" while it counts down, else ""
}

function PlayGiftViewRules.hero(seconds: number, got: number): Hero
	local index = got + 1
	local step = PlayGiftRules.steps()[index]
	if step == nil then
		return {
			state = "done",
			index = nil,
			icon = "Check",
			words = PlayGiftViewRules.DONE_TEXT,
			clock = "",
		}
	end
	local ready = seconds >= step.at
	return {
		state = if ready then "ready" else "wait",
		index = index,
		icon = CheckinViewRules.icon(step.reward),
		words = CheckinViewRules.what(step.reward),
		clock = if ready then "" else PlayGiftRules.clock(step.at - seconds),
	}
end

-- The gifts sit evenly along the track, so the fill goes from one gift's place to the next at the pace of its own
-- minutes: halfway between the 10 and 20 minute gifts at 15 minutes.
function PlayGiftViewRules.trackFill(seconds: number): number
	local steps = PlayGiftRules.steps()
	local count = #steps
	if count < 2 or seconds ~= seconds or seconds <= steps[1].at then
		return 0
	end
	for index = 2, count do
		local from, to = steps[index - 1].at, steps[index].at
		if seconds < to then
			return ((index - 2) + (seconds - from) / (to - from)) / (count - 1)
		end
	end
	return 1
end

-- (playGiftSteps, issue 2550) Derek: the gifts "are not very clear as to what they actually are". Each gift on the
-- track says what it gives under its picture: the coin count beside the coin, else the reward's short words.
function PlayGiftViewRules.what(index: number): string
	local step = PlayGiftRules.steps()[index]
	return if step then CheckinViewRules.what(step.reward) else ""
end

return table.freeze(PlayGiftViewRules)
