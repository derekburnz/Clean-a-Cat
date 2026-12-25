--!nocheck
-- LeaveHalves (issue 4580, switch leaveHalves): the leaving screen as two bright halves behind Roblox's menu, with both
-- hooks, with the longest gift, and with the reward alone. Fails when a word runs past its box, or a word or picture
-- stands under Roblox's own buttons or its menu (measured on Derek's phone picture, 2026-12-25), or an old card or the
-- banner shows too.
local h = ...

local BUTTONS, MENU_TOP, MENU_EDGE, MENU_WIDE = 252, 60, 18, 860

local function on(flag)
	return flag == "helperAway" or flag == "workers"
end

local function shown(piece, gui)
	while piece ~= gui do
		if not piece.Visible then
			return false
		end
		piece = piece.Parent
	end
	return true
end

local function show(input, wantWords)
	for _, name in { "pauseSummary", "leaveSell", "leaveOnce", "leaveFit", "leaveHalves" } do
		h.flag(name, true)
	end
	input.checkin, input.plus, input.best = true, true, true
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.LeaveSellRules")
	h.UI.setPauseSummary("+1,284", {})
	h.UI.setLeaveSell(Rules.hooks(input, on))
	h.UI.showPauseSummary(true)
	h.UIShim.advance(0.2)
	local playerGui = game:GetService("Players").LocalPlayer.PlayerGui
	local gui = playerGui.LeaveSell
	local back = gui:FindFirstChild("Halves")
	if not (gui.Enabled and back and back.Visible) then
		error("LeaveHalves: the halves did not show", 0)
	end
	for _, name in { "Reward", "Earn", "Banner" } do
		if gui[name].Visible then
			error(`LeaveHalves: the old {name} shows with the halves`, 0)
		end
	end
	local wide = gui.AbsoluteSize.X
	local inset = playerGui.LeaveSellSafe.AbsolutePosition.X - gui.AbsolutePosition.X
	local beside = (wide - MENU_WIDE) / 2 - 32 >= 110
	local line = back.LineTop
	local lineX = line.AbsolutePosition.X - gui.AbsolutePosition.X
	local words = 0
	for _, piece in back:GetDescendants() do
		local word = piece:IsA("TextLabel") and piece.Text ~= ""
		local pic = piece:IsA("Frame") and string.match(piece.Name, "^Pic%d*$") ~= nil
		if (word or pic) and shown(piece, gui) then
			local at, size = piece.AbsolutePosition, piece.AbsoluteSize
			local x, y = at.X - gui.AbsolutePosition.X, at.Y - gui.AbsolutePosition.Y
			local called = if word then `"{piece.Text}"` else piece.Name
			if word then
				words += 1
				if piece.TextBounds.X > size.X then
					error(`LeaveHalves: {called} is {piece.TextBounds.X} px wide in {size.X}`, 0)
				end
			end
			if line.Visible and y < MENU_TOP and x < lineX + 8 and x + size.X > lineX then
				error(`LeaveHalves: {called} is on the line between the halves`, 0)
			end
			if y < 56 and x < inset + BUTTONS then
				error(`LeaveHalves: {called} is under Roblox's buttons`, 0)
			end
			local menuLeft = if beside then (wide - MENU_WIDE) / 2 else inset + MENU_EDGE
			if y + size.Y > MENU_TOP and x + size.X > menuLeft and x < wide - menuLeft then
				error(`LeaveHalves: {called} is under Roblox's menu`, 0)
			end
		end
	end
	if words < wantWords then
		error(`LeaveHalves: {words} words, {wantWords} wanted`, 0)
	end
end

return {
	scenes = {
		{
			"LeaveHalvesBoth",
			function()
				show({ days = 1, week = 1, windowCats = 4, helperLevels = { 3, 2 } }, 4)
			end,
		},
		{
			"LeaveHalvesLong",
			function()
				show(
					{ ready = 7, days = 6, week = 2.5, windowCats = 4, helperLevels = { 5, 5, 5 } },
					4
				)
			end,
		},
		{
			"LeaveHalvesOne",
			function()
				show({ days = 1, week = 1, windowCats = 0, helperLevels = {} }, 2)
			end,
		},
	},
	close = function()
		h.UI.setLeaveSell(nil)
		h.UI.showPauseSummary(false)
		h.UI.setPauseSummary(nil, {})
	end,
}
