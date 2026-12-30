--!strict
-- TipsOfferRules: the one offer to turn the tips off (issue 5194, switch tipsOffer with askQueue, sudsBubble,
-- settingsCard, saveSettings and hintsToggle). Due after AFTER_WASHES hand washes, once a save (save.asks[SAVE_KEY]),
-- never for a player whose tips are off already. Pure, so tests/specs/TipsOfferRules.spec.luau covers it.
local BubbleRules = require(script.Parent:WaitForChild("BubbleRules"))

local TipsOfferRules = {}

TipsOfferRules.FLAG = "tipsOffer"
TipsOfferRules.ASK_ID = "tips" -- AskRules.IDS
TipsOfferRules.ATTRIBUTE = "TipsOfferDue" -- Player attribute: true while the offer is due
TipsOfferRules.SAVE_KEY = "tipsOffer" -- save.asks key: the card went up once
TipsOfferRules.AFTER_WASHES = 5
-- After a result card closes, the offer looks this long for a moment before the next cat is in the tub. Studio, 2026-12-29:
-- a player who went straight from cat to cat never stood free, so the ask line alone never showed it.
TipsOfferRules.LOOK_SECONDS = 15
TipsOfferRules.LOOK_EVERY = 0.25
-- A card the next wash took away sooner than this was hardly read (Studio, 2026-12-30: 3.7 s): it comes again later.
TipsOfferRules.READ_SECONDS = 8

-- Every switch the offer needs: its own, the line and the card it shows in, and the saved setting it turns off.
TipsOfferRules.NEEDS = table.freeze({
	TipsOfferRules.FLAG,
	"askQueue",
	BubbleRules.FLAG,
	"settingsCard",
	"saveSettings",
	"hintsToggle",
}) :: { string }

TipsOfferRules.BUBBLE = table.freeze({
	id = "tips",
	title = "Turn off tips?",
	line = "Settings can turn them back on.",
	showMe = false,
	button = "Turn off",
	picture = "Pointer", -- the pointing hand the tips use
}) :: BubbleRules.Bubble

function TipsOfferRules.on(isOn: (flag: string) -> boolean): boolean
	for _, flag in TipsOfferRules.NEEDS do
		if not isOn(flag) then
			return false
		end
	end
	return true
end

local function number(raw: unknown): number
	return if type(raw) == "number" and raw == raw then raw else 0
end

local function field(raw: unknown, key: string): unknown
	return if type(raw) == "table" then (raw :: { [string]: unknown })[key] else nil
end

-- The hand washes of a save: the most any of its counters has (the profile's and the badges', each kept only while
-- its own switch is on), or this visit's when that is more.
function TipsOfferRules.washes(profile: unknown, badges: unknown, visit: number): number
	return math.max(
		number(field(field(profile, "all"), "washes")),
		number(field(badges, "washes")),
		visit
	)
end

-- Whether the card is over for good as it goes: answered, or up long enough to be read (`seconds`, all its times added).
function TipsOfferRules.over(answered: boolean, seconds: number): boolean
	return answered or seconds >= TipsOfferRules.READ_SECONDS
end

export type State = {
	washes: number,
	asked: boolean, -- the card went up before
	settings: unknown, -- the save's settings; nil until the player changed one
}

function TipsOfferRules.due(state: State): boolean
	return not state.asked
		and field(state.settings, "hints") ~= false
		and state.washes >= TipsOfferRules.AFTER_WASHES
end

return table.freeze(TipsOfferRules)
