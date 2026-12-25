--!strict
-- TrueWordsRules (switch trueWords, issue 4398): one name for one thing, the name on the button that opens it. A few
-- lines named a place that is gone ("The gift stand at your spa"), a menu by an old name ("Trophies", "Check in") or a
-- crate two ways ("Star crate", "Star Crate"). Each place that shows one asks TrueWordsRules.now(text) for the words
-- to draw, so the lines keep their homes and the switch off puts every one back (as PlainWordsRules does).
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local PlainWordsRules = require(script.Parent:WaitForChild("PlainWordsRules"))

local TrueWordsRules = {}

TrueWordsRules.FLAG = "trueWords"

export type IsOn = (flag: string) -> boolean

-- A whole line as its module has it, and its true words.
TrueWordsRules.LINES = table.freeze({
	["The gift stand at your spa"] = "The Free Pet stand in town",
	["Check in and gifts"] = "Daily and gifts",
	["Check in"] = "Daily",
	["Free cat"] = "Free pet",
	["Head to the Build board."] = "Pick one in the Build menu.",
}) :: { [string]: string }

-- A crate's name inside a line: "Star crate + 2000 coins" reads "Star Crate + 2000 coins", as the crate shelf says it.
local CRATES = table.freeze({ "Bubble", "Garden", "Royal", "Star", "Gift" })

-- The words to draw for `text`. Anything not listed, and everything while the switch is off, comes back as it was.
-- `isOn` stands in for LiveFlags.isOn in tests.
function TrueWordsRules.now(text: string, isOn: IsOn?): string
	local on = isOn or LiveFlags.isOn
	if not on(TrueWordsRules.FLAG) then
		return text
	end
	local whole = TrueWordsRules.LINES[text]
	if whole then
		return whole
	end
	for _, name in CRATES do
		text = (string.gsub(text, `%f[%a]{name} crate`, `{name} Crate`))
	end
	return text
end

-- A server notice about a build: "Spa Tier 2 is ready!" says "Spa Level 2 is ready!", the word every menu uses.
function TrueWordsRules.notice(text: string): string
	return if LiveFlags.isOn(TrueWordsRules.FLAG) then PlainWordsRules.wordsNow(text) else text
end

return table.freeze(TrueWordsRules)
