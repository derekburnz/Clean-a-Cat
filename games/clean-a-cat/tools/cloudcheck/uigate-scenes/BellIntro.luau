--!nocheck
-- BellIntro (switch bellIntro, issue 3393): the Event Booth intro's card at every size, with Skip's bar part filled and
-- full. It fails (a script error) when Skip is missing or its tap pad is under 44 px, when the card and Skip overlap,
-- or when either leaves the screen. (skipSteady, issue 3785) It also fails when Skip changes size between frames or
-- is wider than a third of the screen: its bar once grew it every frame until it covered the card.
local h = ...

local Players = game:GetService("Players")

local function check()
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui"):FindFirstChild("BellIntro")
	local skip = gui and gui:FindFirstChild("Skip", true)
	local card = gui and gui:FindFirstChild("Card", true)
	if skip == nil or card == nil then
		error("bellIntro: the card or Skip is missing", 0)
	end
	if skip.AbsoluteSize.X < 44 or skip.AbsoluteSize.Y < 44 then
		error(
			`bellIntro: Skip's tap pad is {skip.AbsoluteSize.X} x {skip.AbsoluteSize.Y} px, under 44`,
			0
		)
	end
	local view = workspace.CurrentCamera.ViewportSize
	for _, part in { skip, card } do
		local at, size = part.AbsolutePosition, part.AbsoluteSize
		if at.X < 0 or at.Y < 0 or at.X + size.X > view.X + 1 or at.Y + size.Y > view.Y + 1 then
			error(`bellIntro: {part.Name} leaves the screen`, 0)
		end
	end
	local a, b = skip.AbsolutePosition, skip.AbsoluteSize
	local c, d = card.AbsolutePosition, card.AbsoluteSize
	if a.X < c.X + d.X and c.X < a.X + b.X and a.Y < c.Y + d.Y and c.Y < a.Y + b.Y then
		error("bellIntro: the card and Skip overlap", 0)
	end
end

local function steady()
	local skip = Players.LocalPlayer
		:FindFirstChildOfClass("PlayerGui")
		:FindFirstChild("BellIntro")
		:FindFirstChild("Skip", true)
	local first = skip.AbsoluteSize.X
	task.wait(0.2)
	local later = skip.AbsoluteSize.X
	if math.abs(later - first) > 1 then
		error(`bellIntro: Skip grew from {first} to {later} px`, 0)
	end
	if later > workspace.CurrentCamera.ViewportSize.X / 3 then
		error(`bellIntro: Skip is {later} px wide, over a third of the screen`, 0)
	end
end

local function scene(share)
	h.flag("bellIntro", true)
	h.flag("skipSteady", true)
	h.UI.showBellIntro(share)
	task.wait(0.1)
	check()
	steady()
end

return {
	scenes = {
		{
			"BellIntro",
			function()
				scene(0.4)
			end,
		},
		{
			"BellIntroFull",
			function()
				scene(1)
			end,
		},
	},
	close = function()
		h.UI.showBellIntro(nil)
	end,
}
