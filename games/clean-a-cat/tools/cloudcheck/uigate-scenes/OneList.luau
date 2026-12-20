--!nocheck
-- OneList (issue 3496, switch oneList): the wash's steps show only in the side task list, the same form on every
-- screen and step. The scene fails (a script error, which the gate counts) when the top step line shows with the
-- list, when the list is missing at a step (the bow included), when a row has no word or a picture under 24 px, when
-- the current row does not say the live word (Rinse! while rinsing), when the list runs off the screen or touches the
-- wash bar, or when the tool tray still wears ticks. With the switch off the top line shows beside the list as before.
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

local function seen(piece)
	local at = piece
	while at and at:IsA("GuiObject") do
		if not at.Visible then
			return false
		end
		at = at.Parent
	end
	return true
end

local function wash(stage, meter, fraction)
	h.hud(true)
	h.flag("washChecklist", true)
	h.flag("noStepCount", true)
	h.flag("autoTool", true)
	h.flag("kidWords", true)
	h.flag("stepLineRow", true)
	h.flag("phoneList", true)
	h.flag("bowClear", true)
	h.UI.setCoins(1240)
	h.UI.setWashStage(stage)
	h.UI.setWashPlan({ "bath", "claws" })
	h.UI.setWashMeter(fraction or 0.4, meter)
	h.UIShim.advance(0.5)
end

local function check(label, word)
	local card = find("StepList")
	if not (card and seen(card)) then
		error("oneList: no task list at " .. label)
	end
	local line = find("WashSteps")
	if line and seen(line) then
		error("oneList: the top step line shows with the list at " .. label)
	end
	local rows, gold = 0, nil
	for _, row in card:GetChildren() do
		if row:IsA("Frame") then
			rows += 1
			if not (row.Words.Visible and row.Words.Text ~= "") then
				error("oneList: a row has no word at " .. label)
			end
			if row.IconBox.AbsoluteSize.X < 24 then
				error("oneList: a step picture is under 24 px at " .. label)
			end
			if row.BackgroundTransparency == 0 and not row.Tick.Visible then
				gold = row
			end
			if row.Words.TextBounds.X > row.Words.AbsoluteSize.X + 1 then
				error("oneList: the word " .. row.Words.Text .. " runs past its row at " .. label)
			end
		end
	end
	if rows < 1 or gold == nil then
		error(string.format("oneList: %d rows and no current row at %s", rows, label))
	end
	if word and gold.Words.Text ~= word then
		error(
			"oneList: the current row reads "
				.. gold.Words.Text
				.. ", not "
				.. word
				.. ", at "
				.. label
		)
	end
	local view = workspace.CurrentCamera.ViewportSize
	local right = card.AbsolutePosition.X + card.AbsoluteSize.X
	local bottom = card.AbsolutePosition.Y + card.AbsoluteSize.Y
	if card.AbsolutePosition.X < 0 or bottom > view.Y or right > view.X / 2 then
		error(
			string.format(
				"oneList: the list reaches %.0f, %.0f of %d x %d",
				right,
				bottom,
				view.X,
				view.Y
			)
		)
	end
	local meter = find("WashMeter")
	if meter and seen(meter) and meter.AbsolutePosition.X < right + 4 then
		local low = meter.AbsolutePosition.Y + meter.AbsoluteSize.Y
		if low > card.AbsolutePosition.Y and meter.AbsolutePosition.Y < bottom then
			error("oneList: the list touches the wash bar at " .. label)
		end
	end
	for _, piece in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if
			piece.Name == "Tick"
			and piece:IsA("GuiObject")
			and piece.Parent
			and piece.Parent.Name == "Face"
			and piece.Parent.Parent
			and string.match(piece.Parent.Parent.Name, "^Slot%d") ~= nil
			and seen(piece)
		then
			error("oneList: the tool tray still shows a tick at " .. label)
		end
	end
end

return {
	scenes = {
		{
			"OneListOff",
			function()
				-- in dev's switch state the gate pins every dev switch on: only the on scenes run there
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_oneList") then
					return
				end
				h.flag("oneList", false)
				h.flag("phoneList", true)
				wash("bath")
				local line = find("WashSteps")
				local view = workspace.CurrentCamera.ViewportSize
				local short = view.Y / math.clamp(math.min(view.X / 1280, view.Y / 720), 0.75, 1.3)
					< 560
				-- off: a phone keeps the top word beside its pictures-alone list, as before
				if short and not (line and seen(line)) then
					error("oneList off: the phone's top step line went")
				end
			end,
		},
		{
			"OneListRinse",
			function()
				h.flag("oneList", true)
				wash("bath", "rinse", 0.4)
				check("the rinse", "Rinse!")
			end,
		},
		{
			"OneListClaws",
			function()
				h.flag("oneList", true)
				wash("claws", "claws", 0.2)
				check("the claws", "Clip!")
			end,
		},
		{
			"OneListBow",
			function()
				h.flag("oneList", true)
				h.flag("listStays", true)
				wash("fluffed", nil, 0)
				check("the bow step", "Bow!")
				h.flag("listStays", false)
			end,
		},
	},
}
