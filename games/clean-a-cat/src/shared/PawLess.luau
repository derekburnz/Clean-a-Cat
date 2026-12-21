--!strict
-- PawLess: the pink paw picture only where a paw is meant (switch pawLess, issue 3777). Derek, 2026-12-21, on the
-- CatPass "paws" points picture: "stop using this symbol so often other then expidtion difficuilty it doesn't really
-- explain stuff well so change it". With the switch on the paw stays on an expedition card's difficulty row
-- (UI/ExpeditionBoard), the hidden paw mark on a cat's coat (HiddenMarkRules) and the paw print looks; every other
-- place that drew it draws a picture that says what it is (the PICKS below). Off, every place draws the paw as before.
--
--   PawLess.icon(place)   the UI/HUD/Icons name for `place` (a PICKS key): its pick with the switch on, else "Paw"
--   PawLess.swap(name, place)   `name` as is, unless it is the paw: then PawLess.icon(place) (a table's or a
--                               fallback's "Paw" read at a draw)
--   PawLess.words()       what a CatPass point is called: "pass stars" with the switch on, else "paws"
--
-- Read on the client and the server (CatPassService's notices); LiveFlags answers on both. Pure but for the switch.
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local PawLess = {}

PawLess.FLAG = "pawLess"
PawLess.PAW = "Paw"

-- place -> the picture that says what it is (UI/HUD/Icons IMAGES names). One line per place that drew the paw.
PawLess.PICKS = table.freeze({
	-- the CatPass and its points
	passPoint = "PassStar", -- a CatPass point: the mint token with the gold star (hud_icons.py pass_star)
	pass = "CatPassTicket", -- the CatPass itself: its window, tab, side button, notices and "comes from" badges
	-- washing
	wash = "QuestWash", -- a cat in a bath: a wash's row on the recap, wash quests, "Finish the wash", the queue
	washMarker = "QuestWash", -- the marker bobbing over the cat waiting at the tub
	-- pointing and taking
	point = "Hand", -- the show-how finger: the tool row's pointer, the pick tool's hint over the table
	take = "Hand", -- the Take button and the take pill's badge: pick the cat up
	go = "TownMap", -- the town map card's Go button
	-- cats and pets
	pet = "Pets", -- an empty pet slot (Pets, Helpers) and your own slot's badge in Pets
	cat = "Index", -- a cat: a loading tip about rare cats, a What's new row about cats
	face = "Pets", -- a leaderboard row whose player has no face picture yet: a cat's face (Profile would be yours)
	from = "TownMap", -- the Index card's "Comes from" row
	quests = "Quests", -- the Quests book's Quests tab
	crate = "Crate", -- one crate opened, on the Crates window's luck row
	outfit = "OutfitBowTie", -- a cat outfit from the Snow Globe
	-- the spa
	open = "Home", -- the "open your spa" tip card
	places = "Station", -- a counter build's waiting places
	away = "Coins", -- coins made while away
	tool = "Tools", -- a wash step with no tool picture of its own
}) :: { [string]: string }

-- The picture for `place`: its pick with the switch on, the paw while off. An unknown place keeps the paw.
function PawLess.icon(place: string): string
	if not LiveFlags.isOn(PawLess.FLAG) then
		return PawLess.PAW
	end
	return PawLess.PICKS[place] or PawLess.PAW
end

-- `name` as is, or the pick for `place` when `name` is the paw.
function PawLess.swap(name: string, place: string): string
	return if name == PawLess.PAW then PawLess.icon(place) else name
end

-- What a CatPass point is called in words, to match its picture.
function PawLess.words(): string
	return if LiveFlags.isOn(PawLess.FLAG) then "pass stars" else "paws"
end

return PawLess
