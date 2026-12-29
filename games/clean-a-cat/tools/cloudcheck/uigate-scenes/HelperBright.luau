--!nocheck
-- HelperBright (issue 5179, switch helperBright): the Helpers window's rows in strong colours. HelperBright: a helper
-- with two pets, one who can be hired now and Lou, who comes with his pass. HelperBrightShort: nobody hired and too
-- few coins, then enough: the grey row turns orange in the open window. HelperBrightTeam: all three hired.
-- Fails when a row is as pale as the window behind it, when its colour is not its state's, or when its numbers do not
-- stand dark on a white plate.
local h = ...

local TEAL, ORANGE, GREY = "1BA9BC", "F9742B", "BFCDD0" -- each face's foot

local function rows(values, coins)
	local HelperViewRules = h.UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
	h.UI.setCoins(coins)
	h.UI.setHelpers(
		HelperViewRules.markShort(
			HelperViewRules.rows(function(name)
				return values[name]
			end, { Jo = "Captain Bubbles" }, function(name)
				return name == "menuOnly" or name == "helpersWindow" or name == "helperTen"
			end),
			coins
		),
		true,
		true
	)
end

local function open(values, coins, hired, pets)
	h.hud(true)
	for _, name in
		{
			"helpersWindow",
			"workers",
			"menuOnly",
			"pets",
			"helperPets",
			"helperStats",
			"helperLooks",
			"helperShort",
			"helperTen",
			"slotPics",
			"helperPetTwo",
			"levelSnappy",
			"helperBright",
		}
	do
		h.flag(name, true)
	end
	h.UI.setPets(pets or {}, hired, true)
	rows(values, coins)
	h.UI.open("Helpers")
	h.UIShim.advance(1)
end

local function luminance(c)
	local function part(x)
		return if x <= 0.03928 then x / 12.92 else ((x + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * part(c.R) + 0.7152 * part(c.G) + 0.0722 * part(c.B)
end

local function check(want)
	local window = game:GetService("Players").LocalPlayer
		:FindFirstChildOfClass("PlayerGui").HUD.Root.Helpers
	for id, foot in want do
		local row = window:FindFirstChild(id, true)
		local tint = row and row:FindFirstChild("BrightFace")
		if tint == nil then
			error(`helperBright: {id}'s row has no strong colour`, 0)
		end
		local points = tint.Color.Keypoints
		local at = points[#points].Value
		if at:ToHex():upper() ~= foot then
			error(`helperBright: {id}'s row ends in {at:ToHex()}, not {foot}`, 0)
		end
		if 1.05 / (luminance(at) + 0.05) < 1.6 then
			error(`helperBright: {id}'s row is as pale as the window`, 0)
		end
		local plate = row.Text:FindFirstChild("Plate")
		local says = plate and plate:FindFirstChild("Says")
		if says == nil or luminance(plate.BackgroundColor3) < 0.95 then
			error(`helperBright: {id}'s numbers have no white plate`, 0)
		end
		if 1.05 / (luminance(says.TextColor3) + 0.05) < 7 then
			error(`helperBright: {id}'s numbers are too light on their plate`, 0)
		end
		if
			plate.AbsolutePosition.Y + plate.AbsoluteSize.Y
			> row.AbsolutePosition.Y + row.AbsoluteSize.Y
		then
			error(`helperBright: {id}'s plate hangs out of its row`, 0)
		end
	end
end

return {
	scenes = {
		{
			"HelperBright",
			function()
				open({ WorkerLevel_Jo = 4, WorkerMode_Jo = "leaving" }, 60000, { Jo = true }, {
					{ id = 1, kind = "Angler", star = 2, slot = "Jo1" },
					{ id = 2, kind = "Dragon", star = 1, slot = "Jo2" },
				})
				check({ Jo = TEAL, Sam = ORANGE, Lou = GREY })
			end,
		},
		{
			"HelperBrightShort",
			function()
				open({}, 0, {})
				check({ Jo = GREY })
				rows({}, 60000)
				h.UIShim.advance(0.2)
				check({ Jo = ORANGE })
				rows({}, 0)
				h.UIShim.advance(0.2)
				check({ Jo = GREY })
				-- shut and opened again: the same rows, with what changed while the window was shut
				local hud = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui").HUD
				local before = hud.Root.Helpers:FindFirstChild("Jo", true)
				h.UI.closeAll()
				h.UIShim.advance(0.3)
				rows({}, 60000)
				h.UI.open("Helpers")
				h.UIShim.advance(0.5)
				check({ Jo = ORANGE })
				if hud.Root.Helpers:FindFirstChild("Jo", true) ~= before then
					error("helperBright: opening the window again built its rows again", 0)
				end
				rows({}, 0)
				h.UIShim.advance(0.2)
			end,
		},
		{
			"HelperBrightTeam",
			function()
				open(
					{ WorkerLevel_Jo = 9, WorkerLevel_Sam = 4, WorkerLevel_Lou = 1 },
					7498,
					{ Jo = true, Sam = true, Lou = true }
				)
				check({ Jo = TEAL, Sam = TEAL, Lou = TEAL })
			end,
		},
	},
	close = function()
		h.UI.setPets({}, {}, false)
	end,
}
