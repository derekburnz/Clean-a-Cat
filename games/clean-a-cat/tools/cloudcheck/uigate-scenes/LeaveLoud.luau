--!nocheck
-- LeaveLoud (issue 4740, switch leaveLoud): the loud leaving screen on a new save's first day (today's gift waits), with
-- tomorrow's Epic pet over the coins earned offline, with the longest gift beside a play gift's minutes, with a quest
-- almost done, and with one hook alone. Fails when a word runs past its box, when a word or picture stands under
-- Roblox's own buttons or its menu, when the gift's picture is not most of its side, or when an older look shows too.
local h = ...

local BUTTONS, MENU_TOP, MENU_EDGE, MENU_WIDE = 252, 60, 18, 860

local function playerGui()
	return game:GetService("Players").LocalPlayer.PlayerGui
end

local sure = false -- (dayTwoSure) on only in its own scene, so the older words are drawn too
local function on(flag)
	return flag ~= "oddsLook" and (sure or flag ~= "dayTwoSure")
end

local function show(input, wantHooks, wantWords)
	for _, name in
		{
			"pauseSummary",
			"leaveSell",
			"leaveOnce",
			"leaveFit",
			"leaveHalves",
			"leaveLoud",
			"dailyRich",
			"crateTypes",
			"crateKinds",
			"cratePics",
			"trueWords",
			"playGiftSteps",
		}
	do
		h.flag(name, true)
	end
	input.checkin, input.plus, input.best = true, true, true
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.LeaveLoudRules")
	local hooks = Rules.hooks(input, on)
	if #hooks ~= wantHooks then
		error(`LeaveLoud: {#hooks} hooks, {wantHooks} wanted`, 0)
	end
	h.UI.setPauseSummary("+1,284", {})
	h.UI.setLeaveSell(hooks, true)
	h.UI.showPauseSummary(true)
	h.UIShim.advance(0.2)
	local gui = playerGui():FindFirstChild("LeaveLoud")
	if not (gui and gui.Enabled) then
		error("LeaveLoud: it did not show", 0)
	end
	if playerGui().LeaveSell.Enabled then
		error("LeaveLoud: the older leaving screen shows too", 0)
	end
	local wide = gui.AbsoluteSize.X
	local inset = playerGui().LeaveLoudSafe.AbsolutePosition.X - gui.AbsolutePosition.X
	local beside = (wide - MENU_WIDE) / 2 >= 142
	local said = {}
	for _, piece in gui:GetChildren() do
		local word = piece:IsA("TextLabel")
		local pic = string.match(piece.Name, "Pic%d*$") ~= nil
		if (word or pic) and piece.Visible then
			-- the picture's own pulse is not counted: it rests at this size
			local size = Vector2.new(piece.Size.X.Offset, piece.Size.Y.Offset)
			local x = piece.Position.X.Offset - piece.AnchorPoint.X * size.X
			local y = piece.Position.Y.Offset - piece.AnchorPoint.Y * size.Y
			local called = if word then `"{piece.Text}"` else piece.Name
			if word then
				table.insert(said, (string.gsub(piece.Text, "%s+", " ")))
				if piece.TextBounds.X > size.X or piece.TextBounds.Y > size.Y + 2 then
					error(`LeaveLoud: {called} is {piece.TextBounds} in {size}`, 0)
				end
			end
			if y < 56 and x < inset + BUTTONS then
				error(`LeaveLoud: {called} is under Roblox's buttons`, 0)
			end
			local menuLeft = if beside then (wide - MENU_WIDE) / 2 else inset + MENU_EDGE
			if y + size.Y > MENU_TOP and x + size.X > menuLeft and x < wide - menuLeft then
				error(`LeaveLoud: {called} is under Roblox's menu`, 0)
			end
			if beside and piece.Name == "LeftPic" and size.X < menuLeft * 0.65 then
				error(`LeaveLoud: the gift is {size.X} px of a side of {menuLeft}`, 0)
			end
		end
	end
	local all = table.concat(said, " / ")
	for _, want in wantWords do
		if not string.find(all, want, 1, true) then
			error(`LeaveLoud: "{want}" is not in "{all}"`, 0)
		end
	end
end

return {
	scenes = {
		{
			"LeaveLoudFirst",
			function()
				show(
					{ ready = 1, days = 0, week = 1, windowCats = 0 },
					2,
					{ "EPIC PET!", "ROYAL CRATE!", "FREE NOW" }
				)
			end,
		},
		{
			"LeaveLoudSure",
			function()
				-- (dayTwoSure, issue 5297) the same first day: tomorrow's pet with no condition, today's gift beside it
				sure = true
				show(
					{ ready = 1, days = 0, week = 1, windowCats = 0 },
					2,
					{ "TOMORROW", "EPIC PET!", "FREE NOW" }
				)
			end,
		},
		{
			"LeaveLoudTomorrow",
			function()
				show(
					{ days = 1, week = 1, windowCats = 4, helperLevels = { 3, 2 } },
					2,
					{ "TOMORROW", "EPIC PET!", "EARNS OFFLINE" }
				)
			end,
		},
		{
			"LeaveLoudLong",
			function()
				show({
					days = 6,
					week = 2.5,
					windowCats = 4,
					helperLevels = { 5, 5, 5 },
					playSeconds = 27 * 60 + 5,
					playGot = 6,
				}, 2, { "LEGENDARY PET!", "3 MIN", "BUBBLE CRATE!" })
			end,
		},
		{
			"LeaveLoudQuest",
			function()
				show({
					days = 3,
					week = 1,
					windowCats = 0,
					quests = {
						{
							id = "dirty2",
							text = "Wash 2 cats at dirt level 3 or 4",
							goal = 5,
							progress = 4,
							coins = 60,
							done = false,
						},
					},
				}, 2, { "2 STAR CRATES!", "4 / 5" })
			end,
		},
		{
			"LeaveLoudOne",
			function()
				show({ days = 1, week = 1, windowCats = 0 }, 1, { "TOMORROW", "EPIC PET!" })
			end,
		},
		{
			"LeaveLoudStill",
			function()
				-- the pictures pulse, and stand still with Less screen shake (or Roblox's Reduced Motion)
				local Comfort =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Comfort")
				local input = { days = 1, week = 1, windowCats = 4 }
				local function scale()
					h.UI.setLeaveSell(nil)
					show(table.clone(input), 2, { "EPIC PET!" })
					h.UIShim.advance(0.4)
					return playerGui().LeaveLoud.LeftPic:FindFirstChildOfClass("UIScale").Scale
				end
				local moving = scale()
				Comfort.setChoices(true, false)
				local still = scale()
				Comfort.setChoices(false, false)
				if still ~= 1 or moving <= 1 then
					error(`LeaveLoud: the picture is at {moving} moving and {still} still`, 0)
				end
			end,
		},
	},
	close = function()
		sure = false
		h.UI.setLeaveSell(nil)
		h.UI.showPauseSummary(false)
		h.UI.setPauseSummary(nil, {})
		local gui = playerGui():FindFirstChild("LeaveLoud")
		if gui and gui.Enabled then
			error("LeaveLoud: it stays after the menu closes", 0)
		end
	end,
}
