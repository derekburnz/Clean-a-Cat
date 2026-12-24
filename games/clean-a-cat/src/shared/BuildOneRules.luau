--!strict
-- BuildOneRules: one progress bar and one finish control for a build in the Build window (switch buildOne, issue
-- 4141; Derek 2026-12-23, on two pictures of the window: "the having 2 build lines and finish liunes seems a bit weird
-- just onl;y use the top one and and make the finish bar the full thing (like how the building in progress bar
-- shows)"). The strip at the window's top is the one place a build's time and its finish tap live. With the switch on:
--   * a running build's own row keeps the hammer and "Building" where its button was, with no second bar or time, and
--     the Spa Level card while the level itself is built says "Building" with no second bar;
--   * a ready build's own row has no Finish button: a tick and "Ready" stand there, and its small line drops
--     "Tap to finish". The yellow guide arrow finds no button in the row, so the strip's own arrow is the only one;
--   * in the strip a ready build is a bar laid out as a running build's card is (picture, name, the words at the far
--     end) that takes its row's spare width, so one ready build fills the row. It is still the button it was.
-- It replaces, while on, the row's bar of buildNow (issue 4023) and the row's Finish button of rowFinish (issue 3355).
-- Pure words and switch reads, so tests/specs/BuildOneRules.spec.luau covers them; UI/BuildNow draws the pieces,
-- UI/HUD/BuildTracker places the bar and UI/BuildWindow the rows. Client only; off by default.
local BuildOneRules = {}

BuildOneRules.FLAG = "buildOne"
BuildOneRules.NEEDS = table.freeze({ "buildNow", "buildPin" }) -- the strip and its cards: without them a row keeps its own
BuildOneRules.READY_WORD = "Ready"
BuildOneRules.READY_ICON = "Check" -- HUD/Icons: the tick a finished thing wears

-- Whether the strip alone carries a build's time and finish tap.
function BuildOneRules.on(isOn: (string) -> boolean): boolean
	if not isOn(BuildOneRules.FLAG) then
		return false
	end
	for _, need in BuildOneRules.NEEDS do
		if not isOn(need) then
			return false
		end
	end
	return true
end

-- A ready row's small line with its finish words taken out, since the row has nothing to tap any more:
-- "2 tubs: Click to finish" reads "2 tubs", "Tap to finish" reads "". The words are matched on any device
-- (Tap, Click, Press: DeviceWordsRules). Any other line comes back as it is.
function BuildOneRules.readySay(say: string): string
	local from: number? = nil
	for _, verb in { "Tap", "Click", "Press" } do
		from = string.find(say, `{verb} to finish%s*$`)
		if from then
			break
		end
	end
	if from == nil then
		return say
	end
	local rest = (string.gsub(string.sub(say, 1, from - 1), "%s+$", ""))
	for _, joint in { ":", "·" } do
		if #rest >= #joint and string.sub(rest, -#joint) == joint then
			rest = (string.gsub(string.sub(rest, 1, #rest - #joint), "%s+$", ""))
			break
		end
	end
	return rest
end

-- Whether a ready bar's name and its finish words stand on one line: both must fit the bar's words room (design px)
-- at SQUEEZE of their full size or more (they shrink alike to share it: BuildNowRules.split). When they do not, the
-- name goes over the words and each has the whole room.
BuildOneRules.SQUEEZE = 0.8

function BuildOneRules.oneLine(room: number, nameNeeds: number, sayNeeds: number): boolean
	if room ~= room or nameNeeds ~= nameNeeds or sayNeeds ~= sayNeeds then
		return false
	end
	return (nameNeeds + sayNeeds) * BuildOneRules.SQUEEZE <= room
end

-- Whether a strip piece takes a share of its row's spare width: a running build's card always did (buildNow), and
-- with this switch a ready build's bar does too.
function BuildOneRules.grows(ready: boolean, one: boolean): boolean
	return not ready or one
end

return table.freeze(BuildOneRules)
