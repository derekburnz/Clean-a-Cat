--!nocheck
-- StepLineRow (issue 3226, switch stepLineRow): the wash step line with kidWords. The scene fails (a script error,
-- which the gate counts) when the step's label carries a padding, when its picture is not shown at the word's left,
-- when the two touch, or when the pair is not in the middle of the screen.
local h = ...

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
				h.flag("kidWords", true)
				h.flag("stepLineRow", true)
				h.UI.setCoins(1240)
				h.UI.setWashPlan({ "bath", "claws" })
				h.UI.setWashStage("bath")
				h.UIShim.advance(0.5)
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
	},
	close = function()
		h.flag("stepLineRow", false)
	end,
}
