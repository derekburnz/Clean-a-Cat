--!nocheck
-- StepLineRow (issue 3226, switch stepLineRow): the wash step line with kidWords. The scene fails (a script error,
-- which the gate counts) when the step's label carries a padding, when its picture is not shown at the word's left,
-- when the two touch, or when the pair is not in the middle of the screen.
local h = ...

-- (oneList, issue 3496) with that switch on the top line hides while the wash's task list shows; where the gate pins
-- it on (dev's switch state) and the line is hidden there is no line to check
local function lineHidden()
	if not game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_oneList") then
		return false
	end
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "WashSteps" and piece:IsA("GuiObject") then
			return not piece.Visible
		end
	end
	return true
end

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") then
			return piece
		end
	end
	return nil
end

return {
	scenes = {
		{
			"StepLineRowFoam",
			function()
				h.hud(true)
				h.flag("oneList", false)
				h.flag("kidWords", true)
				h.flag("stepLineRow", true)
				h.UI.setCoins(1240)
				h.UI.setWashPlan({ "bath", "claws" })
				h.UI.setWashStage("bath")
				h.UIShim.advance(0.5)
				if lineHidden() then
					return
				end
				local row = find("StepRow")
				local words = row and row:FindFirstChild("Step")
				local icon = row and row:FindFirstChild("RowIcon")
				if not (row and words and icon) then
					error("stepLineRow: the step line has no row, word or picture")
				end
				if words.Text ~= "Foam!" then
					error("stepLineRow: the line reads " .. tostring(words.Text))
				end
				for _, pad in words:GetChildren() do
					if
						pad:IsA("UIPadding")
						and pad.Name == "LinePad"
						and pad.PaddingLeft.Offset ~= 0
					then
						error("stepLineRow: the step's label still carries a padding")
					end
				end
				local old = words:FindFirstChild("LineIcon")
				if old and old.Visible then
					error("stepLineRow: the old picture inside the label still shows")
				end
				if not icon.Visible or icon.AbsoluteSize.X < 16 then
					error("stepLineRow: the picture does not show in the row")
				end
				local iconEnd = icon.AbsolutePosition.X + icon.AbsoluteSize.X
				if iconEnd > words.AbsolutePosition.X - 2 then
					error("stepLineRow: the picture touches the word")
				end
				local view = workspace.CurrentCamera.ViewportSize
				local middle = (
					icon.AbsolutePosition.X
					+ words.AbsolutePosition.X
					+ words.AbsoluteSize.X
				) / 2
				if math.abs(middle - view.X / 2) > 3 then
					error(
						string.format(
							"stepLineRow: the line's middle is at %.1f of %d",
							middle,
							view.X
						)
					)
				end
			end,
		},
		{
			"StepLineRowLift",
			function()
				-- (phoneSteps) on a phone the line stands in Roblox's top bar row: its words' middle on the row's
				-- middle, with the row switch off and on. PhoneSteps.lift finds the words through their row; when it
				-- did not, it took their height as 0 and the line hung half its height low.
				local pinned = game:GetService("ReplicatedStorage")
					:GetAttribute("UIGatePin_stepLineRow")
				for _, on in if pinned then { true } else { false, true } do
					h.hud(true)
					h.flag("kidWords", true)
					h.flag("phoneSteps", true)
					h.flag("stepLineRow", on)
					h.flag("oneList", false)
					h.UI.setCoins(1240)
					h.UI.setWashPlan({ "bath", "claws" })
					h.UI.setWashStage(if on then "bath" else "dirty")
					h.UIShim.advance(0.5)
					if lineHidden() then
						return
					end
					local row = find("StepRow")
					if not row then
						error("stepLineRow: the step line has no row")
					end
					local view = workspace.CurrentCamera.ViewportSize
					local inset = game:GetService("GuiService"):GetGuiInset().Y
					local top = row.AbsolutePosition.Y
					if view.Y < 420 and top < 0 then
						-- lifted into the bar row (a line too wide for the row stays under it: top >= 0)
						local middle = top + row.AbsoluteSize.Y / 2
						if math.abs(middle + inset / 2) > 2 then
							error(
								string.format(
									"stepLineRow: the lifted line's middle is %.1f px from the bar row's (row %s)",
									middle + inset / 2,
									tostring(on)
								)
							)
						end
					elseif view.Y < 420 and view.X >= 660 then
						error(
							"stepLineRow: the one word line is not lifted into the bar row on a phone"
						)
					end
				end
			end,
		},
	},
	close = function()
		h.flag("phoneSteps", false)
		h.flag("stepLineRow", false)
	end,
}
