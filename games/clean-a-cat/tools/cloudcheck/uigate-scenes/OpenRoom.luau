--!nocheck
-- OpenRoom (issue 4006, switch openRoom): the Crates window's wide button stands clear of the round odds button. The
-- first scene holds crates (Open), the second holds none where crates may be bought (Get more). Fails when the two
-- outlines are closer than MIN_CLEAR real px, or when the buttons run past their row.
local h = ...

local LINE = 4 -- Window.button's outline
local MIN_CLEAR = 3 -- real px, counted with the outline at its full size (the strictest reading on a small screen)
local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"openRoom",
}

local function show(counts, canBuy, name)
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
	h.UI.setCrateShelf(
		CrateShelfRules.cards({
			counts = counts,
			owned = { Clover = true, Sprout = true },
			luck = { normal = 4, garden = 1, good = 10 },
			canBuy = canBuy,
			types = true,
			kinds = true,
			isOn = function()
				return true
			end,
		}),
		true
	)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local shelf = gui and gui:FindFirstChild("Shelf", true)
	assert(shelf, "OpenRoom: the Crates window has no shelf")
	local seen = 0
	for _, d in shelf:GetDescendants() do
		local wide = d.Name == "Buttons" and d:FindFirstChild(name)
		local odds = wide and d:FindFirstChild("Odds")
		if odds then
			seen += 1
			local clear = odds.AbsolutePosition.X
				- (wide.AbsolutePosition.X + wide.AbsoluteSize.X)
				- 2 * LINE
			assert(
				clear >= MIN_CLEAR,
				`OpenRoom: {name} is {clear} px from the odds button, under {MIN_CLEAR}`
			)
			assert(
				wide.AbsolutePosition.X >= d.AbsolutePosition.X - 1
					and odds.AbsolutePosition.X + odds.AbsoluteSize.X
						<= d.AbsolutePosition.X + d.AbsoluteSize.X + 1,
				`OpenRoom: {name} and the odds button run past their row`
			)
		end
	end
	assert(seen >= 1, `OpenRoom: no card shows {name} beside an odds button`)
end

return {
	scenes = {
		{
			"OpenRoom",
			function()
				show({ normal = 3, garden = 1, star = 1 }, false, "Open")
			end,
		},
		{
			"OpenRoomBuy",
			function()
				show({}, true, "GetMore")
			end,
		},
	},
	close = function()
		h.UI.close("CrateShelf")
		for _, flag in FLAGS do
			h.flag(flag, false)
		end
	end,
}
