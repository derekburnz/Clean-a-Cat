--!nocheck
-- HelperPetTwo (issue 3928, switch helperPetTwo): the Helpers window with the Second pet slot pass. Jo (a long name) and
-- Lou have two pets and show two boxes, Sam has one and shows one. HelperPetTwoNoPass: the same pets without the
-- pass, one box each. Fails when a row has the wrong boxes, or a second box is not beside the first.
local h = ...

local function open(pass)
	h.hud(true)
	h.UI.setCoins(7498)
	for _, name in
		{
			"helpersWindow",
			"workers",
			"pets",
			"helperPets",
			"helperStats",
			"helperLooks",
			"helperShort",
			"helperTen",
			"slotPics",
			"helperPetTwo",
		}
	do
		h.flag(name, true)
	end
	local HelperViewRules = h.UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
	local values = {
		WorkerLevel_Jo = 9,
		WorkerMode_Jo = "leaving",
		WorkerLevel_Sam = 4,
		WorkerLevel_Lou = 4,
	}
	h.UI.setPets({
		{ id = 1, kind = "Angler", star = 2, slot = "Jo1" },
		{ id = 2, kind = "Dragon", star = 1, slot = "Jo2" },
		{ id = 3, kind = "Ooze", star = 1, slot = "Sam1" },
		{ id = 4, kind = "Clover", star = 1, slot = "Lou1" },
		{ id = 5, kind = "Blaze", star = 1, slot = "Lou2" },
	}, { Jo = true, Sam = true, Lou = true }, pass)
	h.UI.setHelpers(
		HelperViewRules.markShort(
			HelperViewRules.rows(function(name)
				return values[name]
			end, { Jo = "Captain Bubbles" }),
			7498
		),
		true,
		true
	)
	h.UI.open("Helpers")
	h.UIShim.advance(1)
end

-- Each row has the boxes it should: `two` lists the helpers with a second one, right of their first.
local function check(two)
	local window = game:GetService("Players").LocalPlayer
		:FindFirstChildOfClass("PlayerGui").HUD.Root.Helpers
	for _, id in { "Jo", "Sam", "Lou" } do
		local row = window:FindFirstChild(id, true)
		local buttons = row and row:FindFirstChild("Buttons")
		local first = buttons and buttons:FindFirstChild("Pet")
		local second = buttons and buttons:FindFirstChild("Pet2")
		if first == nil then
			error(`helperPetTwo: {id} has no pet box`, 0)
		end
		if (second ~= nil) ~= (two[id] == true) then
			error(`helperPetTwo: {id} {if second then "has" else "has no"} second pet box`, 0)
		end
		if
			second
			and second.AbsolutePosition.X < first.AbsolutePosition.X + first.AbsoluteSize.X
		then
			error(`helperPetTwo: {id}'s second pet box is not right of the first`, 0)
		end
	end
end

return {
	scenes = {
		{
			"HelperPetTwo",
			function()
				open(true)
				check({ Jo = true, Lou = true })
			end,
		},
		{
			"HelperPetTwoNoPass",
			function()
				open(false)
				check({})
			end,
		},
	},
	close = function()
		h.UI.setPets({}, {}, false)
	end,
}
