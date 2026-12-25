--!strict
-- AdWordRules (switch adWord, issue 4363): the word an ad campaign puts on its join link (launch data, Ads Manager >
-- Advanced options while the campaign is made), so our funnels can be read one campaign at a time. The word is in the
-- link and anyone can change it: it only picks a chart, never a reward. A save keeps the word of its first join as a
-- mark in save.funnel, so a step reached days later still counts for the campaign that brought the player. A save
-- that was in the funnels before the switch has no word. Pure, so tests/specs/AdWordRules.spec.luau covers it;
-- Telemetry.adFields reads the join.
local TelemetryRules = require(script.Parent:WaitForChild("TelemetryRules"))

local AdWordRules = {}

AdWordRules.FLAG = "adWord"
AdWordRules.WORDS = table.freeze({ "spa", "cats", "style" }) :: { string } -- one for each campaign theme
AdWordRules.OTHER = "other" -- a word that is not on the list
AdWordRules.NONE = "none" -- no word: not from an ad with one
local PREFIX = "ad:"
local STARTS = {
	`{TelemetryRules.ONBOARDING_V3}:1`,
	"onboarding_v4:1", -- (onboardingV4) OnboardingV4Rules.FUNNEL
	`{TelemetryRules.PLAYTIME_V3}:1`,
}

-- The word of a join's launch data, always one of ours.
function AdWordRules.word(launch: unknown): string
	if type(launch) ~= "string" then
		return AdWordRules.NONE
	end
	local clean = string.lower(string.match(launch, "^%s*(.-)%s*$") or "")
	if clean == "" then
		return AdWordRules.NONE
	end
	return if table.find(AdWordRules.WORDS, clean) then clean else AdWordRules.OTHER
end

-- The word the save keeps, or nil.
function AdWordRules.kept(funnel: { [string]: boolean }): string?
	for _, word in AdWordRules.WORDS do
		if funnel[PREFIX .. word] then
			return word
		end
	end
	for _, word in { AdWordRules.OTHER, AdWordRules.NONE } do
		if funnel[PREFIX .. word] then
			return word
		end
	end
	return nil
end

-- The save's word, kept from now on. `launch` is read only for a save that starts its funnels in this join.
function AdWordRules.of(funnel: { [string]: boolean }, launch: () -> unknown): string?
	local kept = AdWordRules.kept(funnel)
	if kept then
		return kept
	end
	for _, start in STARTS do
		if funnel[start] then
			return nil
		end
	end
	local word = AdWordRules.word(launch())
	funnel[PREFIX .. word] = true
	return word
end

return table.freeze(AdWordRules)
