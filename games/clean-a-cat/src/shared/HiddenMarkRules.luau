--!strict
-- HiddenMarkRules (switch hiddenMarks, issue 3094): some cats hide a small mark under their mud (a heart, a star, a
-- paw or a leaf) that only shows once the mud is scrubbed off. Each cat of the main roster has one mark of its own,
-- picked from its name so it never changes; a special visitor's cat has none (it has its own Index page). The server
-- rolls the chance when the cat sits in the tub (SpaService), tells the client once the mud is off and stamps the
-- mark in the save (save.indexMarks, IndexService) when the wash is paid. Washing is the only way to find one: no
-- Robux, item or pass changes the chance, so there is nothing paid and random here (monetization-policy). The chance
-- is shown in the Cat Index all the same. Pure, so tests/specs/HiddenMarkRules.spec.luau covers it.

local HiddenMarkRules = {}

HiddenMarkRules.FLAG = "hiddenMarks"

-- Switch markPop (issue 3390; Derek on dev, 2026-12-16: "random text showing up behind the tub that I can see slip
-- in"). The reveal's "Hidden mark!" words were a world label hung on the cat where the mud was, 3.8 studs wide and
-- not drawn on top. The mud is often low on the cat or on its far side, so the tub's rim, the cat and the foam hid
-- most of it and only the letter tops slid in behind the tub. With the switch the world label keeps no words: the
-- words pop once on the screen over the cat, in the look of the wash's other words (Effects/WashPops), SAY_DELAY
-- seconds after the mud is off so the step's own done word ("Squeaky clean!") has gone first. The mark on the coat is
-- as before.
HiddenMarkRules.SAY_FLAG = "markPop"
HiddenMarkRules.SAY = "Hidden mark!"
HiddenMarkRules.SAY_DELAY = 1.2

-- (markPop) Whether the words hang in the world on the cat (the old label) with the switch `on` or off.
function HiddenMarkRules.worldWords(on: boolean): boolean
	return not on
end

-- (markPop) Whether the screen pop is still due after its delay: the switch is on, and the player's attribute still
-- reads the mark it was started for (`now`: the attribute's value now; the next cat clears it).
function HiddenMarkRules.popDue(on: boolean, mark: string, now: unknown): boolean
	return on and now == mark
end

-- The chance one wash of a cat hides its mark: 1 in 5 (draft tuning).
HiddenMarkRules.CHANCE_IN = 5

-- The marks, each an Icons.IMAGES name the Index and the reveal draw (placeholders until the model area's decals).
HiddenMarkRules.MARKS = table.freeze({ "HeartFilled", "Star", "Paw", "Leaf" }) :: { string }

-- Short words for each mark, for the Index and the reveal.
HiddenMarkRules.WORDS = table.freeze({
	HeartFilled = "Heart",
	Star = "Star",
	Paw = "Paw",
	Leaf = "Leaf",
}) :: { [string]: string }

-- Switch heartGone (issue 3675; Derek on dev, 2026-12-20: "random heart on cats faces when washing"). The mark was
-- laid where the first mud patch was, often the face, so a heart mark read as a stray heart on the face. With the
-- switch the client lays it on the cat's flank (the side toward the camera), never on the head or a hat, and draws no
-- floating icon when it cannot lie on the body. Only where it is drawn: the server's roll and the Index are the same.
HiddenMarkRules.GONE_FLAG = "heartGone"

-- The player attribute the server sets to the mark's name once the mud of a cat that hides one is off, and clears
-- for the next cat. The client only draws it.
HiddenMarkRules.ATTRIBUTE = "CleanACat_HiddenMark"

-- The one mark `cat` can hide, or nil for no cat or a special visitor's cat. The same name always gives the same mark.
function HiddenMarkRules.markOf(cat: unknown, isSpecial: (name: string) -> boolean): string?
	if type(cat) ~= "string" or cat == "" or isSpecial(cat) then
		return nil
	end
	local sum = 0
	for i = 1, #cat do
		sum += string.byte(cat, i) * i
	end
	return HiddenMarkRules.MARKS[sum % #HiddenMarkRules.MARKS + 1]
end

-- The words for a mark ("Heart"), or "" for an unknown one.
function HiddenMarkRules.words(mark: string?): string
	return if mark then HiddenMarkRules.WORDS[mark] or "" else ""
end

-- One wash's roll: the mark `cat` hides this wash, or nil. `random` gives a number in [0, 1).
function HiddenMarkRules.roll(
	cat: unknown,
	random: () -> number,
	isSpecial: (name: string) -> boolean
): string?
	local mark = HiddenMarkRules.markOf(cat, isSpecial)
	if mark == nil then
		return nil
	end
	if random() * HiddenMarkRules.CHANCE_IN >= 1 then
		return nil
	end
	return mark
end

-- The chance in words, for the Index ("1 in 5 washes").
function HiddenMarkRules.chanceText(): string
	return `1 in {HiddenMarkRules.CHANCE_IN} washes`
end

-- The save's found marks with only well formed entries for cats this server knows (`isCat`): { [cat]: true }.
function HiddenMarkRules.clean(
	raw: unknown,
	isCat: (name: string) -> boolean
): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if type(raw) ~= "table" then
		return out
	end
	for name, found in raw :: { [unknown]: unknown } do
		if type(name) == "string" and found == true and isCat(name) then
			out[name] = true
		end
	end
	return out
end

-- (saveKeep) A found mark for a cat this server does not know (a newer server's): clean leaves it out and the save
-- keeps it as it is.
function HiddenMarkRules.isStranger(
	name: string,
	found: unknown,
	isCat: (name: string) -> boolean
): boolean
	return found == true and not isCat(name)
end

-- Stamps `cat`'s mark in `found`. True only when the stamp is new.
function HiddenMarkRules.stamp(found: { [string]: boolean }, cat: string): boolean
	if found[cat] then
		return false
	end
	found[cat] = true
	return true
end

return table.freeze(HiddenMarkRules)
