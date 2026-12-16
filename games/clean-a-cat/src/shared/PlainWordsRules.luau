--!strict
-- PlainWordsRules: easier words for a young audience, behind the switch plainWords (issue 1445, off by default). The
-- reading level audit of every player facing line found the copy plain already and these few lines worth changing:
-- a hard word ("Verify"), an idiom ("a heads up"), or a sentence that takes two reads. Each place that shows one of
-- them asks PlainWordsRules.now(text) for the words to draw, so the lines keep their homes in their own modules and
-- turning the switch off puts every one back.
-- Not here on purpose: the passes' long descriptions ("pays triple, in place of double"), which shortText already
-- hides on the cards, and the save service's three "Please rejoin" messages (Services/DataService is not touched).
-- Three words are swapped inside lines too (WORDS below): "Tier" to "Level", "Favourite" to "Favorite" and a
-- helper's "his own" to "their own".
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local PlainWordsRules = {}

PlainWordsRules.FLAG = "plainWords"

-- { the line as its module has it, the easier words }. Longer lines first: a line that holds another is swapped whole.
local SWAPS: { { string } } = {
	{
		"A gift for each day you play. Come back any day, nothing is lost if you miss one.",
		"A gift each day you play. Miss a day? You lose nothing.",
	},
	{
		"Pets you already own are kept. Three of the same can be fused into a star up.",
		"You keep your pets. Fuse three of the same to add a star.",
	},
	{
		"Stacks with 2x and 3x coins. Helpers' pay is not changed.",
		"Adds to 2x and 3x coins. Helpers' pay stays the same.",
	},
	{
		"Two builds run at once instead of one after another.",
		"No waiting for the first build to end.",
	},
	{
		"Your game was reset. Rejoin to start again from the beginning.",
		"Your game was reset. Join again to start over.",
	},
	{ "Three the same fuse into a star up", "Fuse three of the same to add a star" },
	{ "Finish now with your saved finish", "Use your saved Finish now" },
	{ "One moment, then tap Verify again", "One moment, then tap Check again" },
	{ "Join the group, then tap Verify", "Join the group, then tap Check" },
	{ "Tell us more (optional)", "Tell us more if you like" },
	{ "Empty: tap, then a pet", "Empty. Tap here, then tap a pet" },
	{ "Want a heads up?", "Want a reminder?" },
	{ "Verify", "Check" },
}

local WHOLE: { [string]: string } = {}
for _, swap in SWAPS do
	WHOLE[swap[1]] = swap[2]
end

-- Words swapped inside a line, for the lines that are built from parts ("Tier 2 to 3 · 150 coins") or sit in several
-- places: a Lua pattern and its easier words. Only the places that ask PlainWordsRules.wordsNow draw these, so a line
-- another rule matches by its exact words (ShortTextRules) is never changed under it.
local WORDS: { { string } } = {
	{ "%f[%a]Tier (%d)", "Level %1" }, -- helpers say "Level" already: one easy word for both
	{ "%f[%a]Favourite%f[%A]", "Favorite" }, -- as Roblox's own button, which the line tells the player to tap
	{ "%f[%a]his own%f[%A]", "their own" }, -- a helper can be renamed, so "their" fits every name
}

-- How many lines have easier words, and how many words inside lines (for the spec).
PlainWordsRules.COUNT = #SWAPS
PlainWordsRules.WORD_COUNT = #WORDS

-- The words to draw for `text`: with `on`, a line in the list gives its easier words, and a longer line that holds
-- one (the crate's "The chances add up to 100%." before the pets note) has that part swapped. Anything else, and
-- everything while off, comes back as it was. A single word ("Verify") is only swapped as a whole line.
function PlainWordsRules.say(text: string, on: boolean): string
	if not on then
		return text
	end
	local whole = WHOLE[text]
	if whole then
		return whole
	end
	for _, swap in SWAPS do
		if string.find(swap[1], " ", 1, true) then
			local from, to = string.find(text, swap[1], 1, true)
			if from and to then
				return string.sub(text, 1, from - 1) .. swap[2] .. string.sub(text, to + 1)
			end
		end
	end
	return text
end

-- The same, by the switch as it is now.
function PlainWordsRules.now(text: string): string
	return PlainWordsRules.say(text, LiveFlags.isOn(PlainWordsRules.FLAG))
end

-- `text` with the words in WORDS swapped wherever they stand in it: "Tier 2 to 3 · 150 coins" comes back as
-- "Level 2 to 3 · 150 coins". Everything else, and everything while off, comes back as it was.
function PlainWordsRules.words(text: string, on: boolean): string
	if not on then
		return text
	end
	for _, swap in WORDS do
		text = (string.gsub(text, swap[1], swap[2]))
	end
	return text
end

-- The same, by the switch as it is now. (tierClear, issue 3358) With that switch on, spa and helper "Tier N" reads
-- "Level N" here even while plainWords is off: one word for them everywhere.
function PlainWordsRules.wordsNow(text: string): string
	if LiveFlags.isOn("tierClear") and not LiveFlags.isOn(PlainWordsRules.FLAG) then
		return (string.gsub(text, "%f[%a]Tier (%d)", "Level %1"))
	end
	return PlainWordsRules.words(text, LiveFlags.isOn(PlainWordsRules.FLAG))
end

return PlainWordsRules
