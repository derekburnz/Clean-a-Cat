--!nocheck
-- DailyRich (issue 4739, switch dailyRich): the Daily card with a sure Epic pet on day 2 and a sure Legendary on day 7,
-- each drawn as the pet itself, and the leaving screen promising that same day 2 on a new save's first day. Fails when
-- a pet's picture or words are not there, when a line runs past its card, or when the two screens disagree.
local h = ...

local Icons = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.Icons")

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function has(root, image)
	for _, piece in root:GetDescendants() do
		if piece:IsA("ImageLabel") and piece.Image == image then
			return true
		end
	end
	return false
end

local function on()
	for _, key in
		{
			"checkinCard",
			"checkinShow",
			"checkinBest",
			"checkinToday",
			"checkinNoSkip",
			"checkinBig",
			"tinyPhone",
			"textSizeFit",
			"bigTextMenus",
			"crateTypes",
			"crateKinds",
			"cratePics",
			"trueWords",
			"dailyRich",
		}
	do
		h.flag(key, true)
	end
end

local function daily(ready, days)
	on()
	h.UI.setCheckin(ready, days, true)
	h.UI.open("Checkin")
	h.UIShim.advance(0.6)
	local row = gui():FindFirstChild("Days", true)
	for day = 1, 7 do
		local card = row:FindFirstChild(`Day{day}`, true)
		for _, name in { "What", "Does" } do
			local line = card:FindFirstChild(name, true) -- (dailyCards) "Does" only where there is room
			if line and line.TextBounds.X > card.AbsoluteSize.X - 2 then
				error(`DailyRich: day {day}'s "{line.Text}" runs past its card`, 0)
			end
		end
	end
	for day, pet in { [2] = "Dragon", [7] = "King" } do
		if not has(row:FindFirstChild(`Day{day}`, true), Icons.IMAGES[`PetWhole_{pet}`]) then
			error(`DailyRich: day {day} does not show {pet}`, 0)
		end
	end
end

return {
	scenes = {
		{
			"DailyRich",
			function()
				daily(2, 1)
			end,
		},
		{
			"DailyRichTomorrow",
			function()
				daily(nil, 1)
			end,
		},
		{
			"DailyRichLeave",
			function()
				on()
				for _, name in
					{ "pauseSummary", "leaveSell", "leaveOnce", "leaveFit", "leaveHalves" }
				do
					h.flag(name, true)
				end
				local Rules = h.UIShim.require("ReplicatedStorage.Shared.LeaveSellRules")
				h.UI.setPauseSummary("+120", {})
				h.UI.setLeaveSell(Rules.hooks({
					checkin = true,
					plus = true,
					best = true,
					days = 1, -- a new save that took day 1 today
					week = 1,
					windowCats = 4,
					helperLevels = {},
				}, function()
					return true
				end))
				h.UI.showPauseSummary(true)
				h.UIShim.advance(0.2)
				local halves = gui().LeaveSell:FindFirstChild("Halves")
				if not (halves and has(halves, Icons.IMAGES.PetWhole_Dragon)) then
					error("DailyRich: the leaving screen does not show day 2's pet", 0)
				end
				local said = false
				for _, piece in halves:GetDescendants() do
					-- a big card breaks the words over two lines
					if piece:IsA("TextLabel") and string.find(piece.Text, "Epic%s+pet") then
						said = true
					end
				end
				if not said then
					error('DailyRich: the leaving screen does not say "Epic pet"', 0)
				end
			end,
		},
	},
	close = function()
		h.UI.setLeaveSell(nil)
		h.UI.showPauseSummary(false)
		h.UI.setPauseSummary(nil, {})
		h.UI.closeAll()
	end,
}
