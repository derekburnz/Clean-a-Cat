--!nocheck
-- BellIntro (switch bellIntro, issue 3393): the Event Booth intro's card at every size, with Skip's bar part filled and
-- full. It fails (a script error) when Skip is missing or its tap pad is under 44 px, when the card and Skip overlap,
-- or when either leaves the screen. (skipSteady, issue 3785) It also fails when Skip changes size between frames or
-- is wider than a third of the screen: its bar once grew it every frame until it covered the card.
-- BellIntroRecap (switch introAfterRecap, issue 3879) opens a customer's results card with the intro owed and fails when
-- the intro would start while the card is up, or would still not start once the card has closed.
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

local function overRecap()
	local Recap = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Recap")
	local Intro = h.UIShim.require(
		"StarterPlayer.StarterPlayerScripts.Client.Controllers.BellIntroController"
	)
	local player = Players.LocalPlayer
	for _, name in { "bellIntro", "introAfterRecap", "recapCard", "recapMiddle", "recapClaim" } do
		h.flag(name, true)
	end
	h.UI.showBellIntro(nil)
	Recap.close()
	h.UI.closeAll()
	player:SetAttribute("BellIntro", true)
	h.UIShim.advance(2)
	if not Intro.calm() then
		error("bellIntro: the intro does not start on a calm screen", 0)
	end
	h.UI.showRecap({
		cat = "Cotton",
		rarity = "Common",
		coins = 8,
		tip = 2,
		bonus = 0,
		stars = 2,
		score = 2,
		isNew = false,
		full = true,
		arrived = 1,
	})
	h.UIShim.advance(3)
	if Intro.calm() then
		error("bellIntro: the intro would start over the results card", 0)
	end
	Recap.close()
	if Intro.calm() then
		error("bellIntro: the intro would start the moment the results card closes", 0)
	end
	h.UIShim.advance(2)
	if not Intro.calm() then
		error("bellIntro: the intro does not start after the results card closed", 0)
	end
	player:SetAttribute("BellIntro", nil)
end

return {
	scenes = {
		{ "BellIntroRecap", overRecap },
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
