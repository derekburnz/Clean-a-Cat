--!nocheck
-- ExpeditionWindow (issues 3414 to 3417, switch hotelExpeditions): the Expedition Desk's card. First a fresh desk with
-- the first expedition and a mixed pen of pets; then Hard open with two crews away (one back) and the Extreme tab.
local h = ...

local function pets()
	return {
		{ id = 1, kind = "Clover", star = 1 },
		{ id = 2, kind = "Ghost", star = 1 },
		{ id = 3, kind = "Ooze", star = 1 },
		{ id = 4, kind = "Glitch", star = 2 },
		{ id = 5, kind = "Angler", star = 1 },
		{ id = 6, kind = "Nebula", star = 1, slot = "player" },
		{ id = 7, kind = "Dragon", star = 1 },
		{ id = 8, kind = "Blaze", star = 1 },
		{ id = 9, kind = "Clover", star = 1 },
		{ id = 10, kind = "Ooze", star = 3 },
	}
end

return {
	scenes = {
		{
			"ExpeditionFresh",
			function()
				h.flag("catHotel", true)
				h.flag("expansionDoor", true)
				h.flag("hotelExpeditions", true)
				h.UI.setExpeditions(
					{ open = true, wins = {}, crews = {}, now = os.time() },
					0,
					pets()
				)
				h.UI.open("Expeditions")
			end,
		},
		{
			"ExpeditionAway",
			function()
				h.flag("catHotel", true)
				h.flag("expansionDoor", true)
				h.flag("hotelExpeditions", true)
				local t = os.time()
				h.UI.setExpeditions({
					open = true,
					wins = { easy = 3, medium = 3 },
					crews = {
						["1"] = {
							key = "medium",
							pets = { 1, 2 },
							startAt = t - 900,
							endsAt = t + 900,
						},
						["2"] = { key = "easy", pets = { 9 }, startAt = t - 700, endsAt = t - 100 },
					},
					now = t,
				}, 0, pets())
				h.UI.open("Expeditions")
			end,
		},
	},
}
