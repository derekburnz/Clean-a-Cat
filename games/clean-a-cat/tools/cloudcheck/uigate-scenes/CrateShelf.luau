--!nocheck
-- CrateShelf: the Crates window (switch crateShelf, issue 2622): one card per crate side by side. First with the
-- crate types on and a Bubble, a Garden and a Star crate held (four cards, the Royal one faded), then the busiest
-- case, every kind held (gold ones too, goldCrates), where the row scrolls sideways on a phone.
local h = ...

local function cards(counts)
	local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
	local function isOn(_flag)
		return true
	end
	return CrateShelfRules.cards({
		counts = counts,
		owned = { Clover = true, Sprout = true, Angler = true },
		luck = { normal = 4, garden = 1, good = 10 },
		canBuy = false,
		types = true,
		kinds = true,
		isOn = isOn,
	})
end

local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"shelfReady",
}

local function flags()
	for _, name in FLAGS do
		h.flag(name, true)
	end
end

return {
	scenes = {
		{
			"CrateShelf",
			function()
				flags()
				h.UI.setCrateShelf(cards({ normal = 3, garden = 1, star = 1 }), true)
			end,
		},
		{
			"CrateShelfAll",
			function()
				flags()
				h.UI.setCrateShelf(
					cards({
						normal = 12,
						garden = 2,
						good = 1,
						goldBubble = 1,
						goldRoyal = 2,
						star = 1,
						gift = 1,
					}),
					true
				)
			end,
		},
	},
	-- the shelf hidden and its switches back off, so no later scene starts with them
	close = function()
		h.UI.close("CrateShelf")
		for _, name in FLAGS do
			h.flag(name, false)
		end
	end,
}
