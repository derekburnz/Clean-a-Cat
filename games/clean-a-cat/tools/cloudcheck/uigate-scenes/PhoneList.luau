--!nocheck
-- PhoneList (issue 3297, switch phoneList): the wash's tick list on a short screen (a phone held sideways). The scene
-- fails (a script error, which the gate counts) when the list is missing there with the switch on, shows with it
-- off, does not have one row per step, runs off the screen, touches the step line or the wash bar, or when the step
-- line's word went with it.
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

-- (oneList, issue 3496) with that switch on the list keeps its words on a phone and the top line goes: the scene
-- OneList checks that, and these on scenes, which check the older forms, stand down where it is pinned on
local function oneListPinned()
	return game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_oneList") == true
end

local function wash(stage)
	h.hud(true)
	h.flag("oneList", false)
	h.flag("washChecklist", true)
	h.flag("noStepCount", true)
	h.flag("autoTool", true)
	h.flag("kidWords", true)
	h.flag("stepLineRow", true)
	h.UI.setCoins(1240)
	h.UI.setWashPlan({ "bath", "claws" })
	h.UI.setWashStage(stage)
	h.UI.setWashMeter(0.4, nil)
	h.UIShim.advance(0.5)
end

local function isShort()
	local view = workspace.CurrentCamera.ViewportSize
	local scale = math.clamp(math.min(view.X / 1280, view.Y / 720), 0.75, 1.3)
	return view.Y / scale < 560 -- Kit.screenScale's short
end

return {
	scenes = {
		{
			"PhoneListOff",
			function()
				-- in dev's switch state the gate pins every dev switch on: only the on scene runs there
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_phoneList") then
					return
				end
				h.flag("phoneList", false)
				wash("bath")
				local card = find("StepList")
				if isShort() and card and seen(card) then
					error("phoneList: the list shows on a short screen with the switch off")
				end
			end,
		},
		{
			"PhoneListOn",
			function()
				if oneListPinned() then
					return
				end
				h.flag("phoneList", true)
				wash("bath")
				local card = find("StepList")
				if not (card and seen(card)) then
					error("phoneList: the wash has no task list")
				end
				if not isShort() then
					return -- the full card, as before
				end
				local rows, ticks, gold = 0, 0, 0
				for _, row in card:GetChildren() do
					if row:IsA("Frame") then
						rows += 1
						if row.Tick.Visible then
							ticks += 1
						end
						if row.Words.Visible then
							error("phoneList: a compact row shows words")
						end
						if row.IconBox.AbsoluteSize.X < 24 then
							error("phoneList: a step picture is under 24 px")
						end
						if row.BackgroundTransparency == 0 and not row.Tick.Visible then
							gold += 1
						end
					end
				end
				if rows < 3 then
					error("phoneList: " .. rows .. " rows for a wash of at least three steps")
				end
				-- (listTrim, issue 3361) with that switch on a list first drawn mid-wash holds only the steps left, so
				-- it has no ticked row; it is pinned on in dev's switch state. Without a scene before it to draw the
				-- list early (the dev-state sizes build in parts, issue 3311) this scene must not count on one.
				local trimmed = game:GetService("ReplicatedStorage")
					:GetAttribute("LiveFlag_listTrim") == true
				if (ticks < 1 and not trimmed) or gold ~= 1 then
					error(
						string.format("phoneList: %d ticked rows and %d current rows", ticks, gold)
					)
				end
				local view = workspace.CurrentCamera.ViewportSize
				local right = card.AbsolutePosition.X + card.AbsoluteSize.X
				local bottom = card.AbsolutePosition.Y + card.AbsoluteSize.Y
				if card.AbsolutePosition.X < 0 or bottom > view.Y then
					error(string.format("phoneList: the list ends at %.0f of %d", bottom, view.Y))
				end
				local line = find("StepRow")
				if not (line and seen(line)) then
					error("phoneList: the step line's word went with the list")
				end
				for _, name in { "StepRow", "WashMeter" } do
					local piece = find(name)
					if piece and seen(piece) and piece.AbsolutePosition.X < right + 4 then
						local low = piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
						if low > card.AbsolutePosition.Y and piece.AbsolutePosition.Y < bottom then
							error("phoneList: the list touches " .. name)
						end
					end
				end
			end,
		},
		{
			-- (listStays) the list stays up through the bow step, in its small form on every screen
			"ListStaysBow",
			function()
				if oneListPinned() then
					return
				end
				local pinned = game:GetService("ReplicatedStorage")
					:GetAttribute("UIGatePin_listStays")
				for _, on in if pinned then { true } else { false, true } do
					h.flag("phoneList", true)
					h.flag("bowClear", true)
					h.flag("listStays", on)
					wash("fluffed")
					local card = find("StepList")
					local up = card ~= nil and seen(card)
					if up ~= on then
						error(
							string.format(
								"listStays: at the bow step the list shows %s with the switch %s",
								tostring(up),
								tostring(on)
							)
						)
					end
					if on then
						for _, row in card:GetChildren() do
							if row:IsA("Frame") and row.Words.Visible then
								error("listStays: the bow step's list is not the small one")
							end
						end
						local line = find("StepRow")
						if not (line and seen(line)) then
							error("listStays: the bow step's word went with the list")
						end
					end
				end
				h.flag("listStays", false)
				wash("bath")
			end,
		},
	},
}
