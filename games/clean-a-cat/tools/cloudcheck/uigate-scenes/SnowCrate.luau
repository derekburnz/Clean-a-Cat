--!nocheck
-- SnowCrate (switch snowCrate, issue 2674): the Event Booth with the Snow Crate row above the shop (2 of 4 bought,
-- the price tapped once), the row with all 4 bought, and the Crates window during the event with the Snow Crate card
-- faded after Royal (its bells price) beside the other cards.
local h = ...

local function booth(bought, arm)
	h.flag("christmasEvent", true)
	h.flag("snowCrate", true)
	h.allButtons(true)
	h.UI.setCoins(1234567)
	h.UI.setWashStage(nil)
	local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")
	local pill = BellViewRules.pill(true, true, 1240, 120, false, false)
	h.UI.setBells(pill, {
		bells = pill.text,
		gift = false,
		rows = BellViewRules.rows({ "SantaHat" }, 1240),
		presents = {},
		snow = BellViewRules.snow(true, true, bought, 1240, "Crate", "12%"),
	})
	h.UI.open("EventBooth")
	if arm then
		local window =
			h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.EventBoothWindow")
		window.arm("SnowCrate")
	end
end

local SHELF = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"snowCrate",
}

return {
	scenes = {
		{
			"SnowCrateBooth",
			function()
				booth(2, true)
			end,
		},
		{
			"SnowCrateBoothFull",
			function()
				booth(4, false)
			end,
		},
		{
			"SnowCrateShelf",
			function()
				for _, name in SHELF do
					h.flag(name, true)
				end
				local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
				h.UI.setCrateShelf(
					CrateShelfRules.cards({
						counts = { normal = 3, garden = 1 },
						owned = { Clover = true, Flurry = true },
						luck = { normal = 4 },
						canBuy = false,
						types = true,
						kinds = true,
						snowEvent = true,
						isOn = function()
							return true
						end,
					}),
					true
				)
			end,
		},
	},
	close = function()
		h.UI.close("CrateShelf")
		for _, name in SHELF do
			h.flag(name, false)
		end
		h.flag("christmasEvent", false)
	end,
}
