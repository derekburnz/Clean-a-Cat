--!nocheck
-- PadLead (issue 5124, switch padLead) and PadSticks (issue 5125, switch padSticks), on a controller.
--   PadLeadHud     the yellow arrow is on Helpers: its button wears the select button's picture, the press rings it, the
--                  picture turns to A, a second press lets go; with no arrow the press rings Shop as before
--   PadLeadOff     the switch off: no picture on the button, and the press rings Shop
--   PadLeadWindow  in an open window the ring goes to the arrow's button once, leaves a ring the player moved alone, and
--                  never goes to a Robux buy
--   PadStart       (switch padStart, issue 5127) Helpers with Jo hired starts on a button that does something, not Rename
--   PadSticks      the right stick moves the wash hand with the switch on and not with it off
-- What a switch's off state shows is only looked at where the gate can turn it off (not in dev's switch state).
-- Each fails (a script error, which the gate counts) on a miss.
local h = ...

local GuiService = game:GetService("GuiService")
local UIS = game:GetService("UserInputService")
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local ArrowGateRules = h.UIShim.require("ReplicatedStorage.Shared.ArrowGateRules")
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local PadMenu = h.UIShim.require(CLIENT .. "UI.PadMenu")
local PadCursor = h.UIShim.require(CLIENT .. "Spa.PadCursor")

local function check(ok, what)
	if not ok then
		error(`padLead: {what}`, 0)
	end
end

local function point(button)
	GuideArrow.point(
		button,
		nil,
		ArrowGateRules.during(function()
			return true
		end)
	)
end

local function gamepad(on)
	UIS.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif UIS.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function start(on)
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"workers",
			"helpersWindow",
			"arrowClear",
			"gamepadNav",
			"padMenu",
			"padClear",
			"padKeep",
		}
	do
		h.flag(name, true)
	end
	h.flag("padLead", on)
	h.hud(true)
	h.UI.closeAll()
	h.UI.hideBubble()
	h.UI.setCoins(900)
	GuiService.SelectedObject = nil
	GuideArrow.point(nil)
	gamepad(true)
	h.UIShim.advance(0.5)
end

local function tag()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer = gui:FindFirstChild("CleanACat_PadLead")
	return if layer and layer.Enabled then layer.Tag else nil
end

local function helpers()
	local button = h.UI.sideButton("Helpers")
	check(button and button.Visible, "no Helpers button on the HUD")
	return button
end

local function near(button, key)
	local low, high = button.AbsolutePosition, button.AbsolutePosition + button.AbsoluteSize
	local at = key.AbsolutePosition + key.AbsoluteSize / 2
	return at.X > low.X - 20 and at.X < high.X + 20 and at.Y > low.Y - 20 and at.Y < high.Y + 20
end

return {
	scenes = {
		{
			"PadLeadHud",
			function()
				start(true)
				local button = helpers()
				PadMenu.press()
				check(
					GuiService.SelectedObject == PadMenu.first(),
					"with no arrow the press is not on Shop"
				)
				PadMenu.press()
				point(button)
				h.UIShim.advance(0.5)
				local shown = tag()
				check(
					shown and shown.KeyLead.Visible,
					"the arrow's button shows no menu button picture"
				)
				check(near(button, shown.KeyLead), "the picture is not on the arrow's button")
				PadMenu.press()
				check(
					GuiService.SelectedObject == button,
					"the press does not ring the arrow's button"
				)
				h.UIShim.advance(0.3)
				shown = tag()
				check(
					shown and shown.KeyPress.Visible and not shown.KeyLead.Visible,
					"the picture is not A once ringed"
				)
				PadMenu.press()
				check(GuiService.SelectedObject == nil, "a second press does not let go")
				h.UIShim.advance(0.3)
			end,
		},
		{
			"PadLeadOff",
			function()
				start(false)
				if LiveFlags.isOn("padLead") then
					return
				end
				point(helpers())
				h.UIShim.advance(0.5)
				check(tag() == nil, "a picture shows with the switch off")
				PadMenu.press()
				check(
					GuiService.SelectedObject == PadMenu.first(),
					"the press is not on Shop with the switch off"
				)
			end,
		},
		{
			"PadLeadWindow",
			function()
				start(true)
				h.UI.open("Settings")
				h.UIShim.advance(0.6)
				local frame = h.UI.windowFrame("Settings")
				local first = GuiService.SelectedObject
				check(first and first:IsDescendantOf(frame), "the open window rings nothing")
				local lit, other = nil, nil
				for _, item in frame:GetDescendants() do
					if
						item:IsA("GuiButton")
						and item ~= first
						and item.Selectable
						and item.Active
						and item.AbsoluteSize.X > 0
					then
						if lit == nil then
							lit = item
						elseif item:GetFullName() ~= lit:GetFullName() then
							other = item
						end
					end
				end
				check(lit and other, "Settings has too few buttons for this scene")
				lit:SetAttribute("RobuxBuy", true)
				point(lit)
				h.UIShim.advance(0.6)
				check(GuiService.SelectedObject ~= lit, "the ring went to a Robux buy")
				lit:SetAttribute("RobuxBuy", nil)
				h.UIShim.advance(0.6)
				check(GuiService.SelectedObject == lit, "the ring did not go to the arrow's button")
				GuiService.SelectedObject = first
				h.UIShim.advance(0.6)
				check(GuiService.SelectedObject == first, "the ring was taken back from the player")
			end,
		},
		{
			"PadStart",
			function()
				start(false)
				local HelperViewRules = h.UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
				local values = { WorkerLevel_Jo = 1 }
				local function begins(on)
					h.flag("padStart", on)
					h.UI.setHelpers(
						HelperViewRules.rows(function(name)
							return values[name]
						end, { Jo = "Jo" }),
						true,
						true
					)
					h.UI.open("Helpers")
					h.UIShim.advance(0.6)
					local at = GuiService.SelectedObject
					h.UI.closeAll()
					h.UIShim.advance(0.3)
					return at and at.Name
				end
				check(
					begins(false) == "Rename" or LiveFlags.isOn("padStart"),
					"Helpers no longer starts on Rename with padStart off"
				)
				local name = begins(true)
				check(name and name ~= "Rename" and name ~= "Close", `Helpers starts on {name}`)
			end,
		},
		{
			"PadSticks",
			function()
				start(true)
				h.flag("padWash", true)
				local screen = workspace.CurrentCamera.ViewportSize
				local cat = Vector2.new(screen.X / 2, screen.Y * 0.5)
				local function moved(on)
					h.flag("padSticks", on)
					PadCursor.tick(0.016, false, nil)
					PadCursor.tick(0.016, true, cat)
					local from = PadCursor.point()
					h.UIShim.fire(UIS.InputChanged, {
						UserInputType = Enum.UserInputType.Gamepad1,
						KeyCode = Enum.KeyCode.Thumbstick2,
						Position = Vector3.new(1, 0, 0),
					}, false)
					PadCursor.tick(0.1, true, cat)
					h.UIShim.fire(UIS.InputEnded, {
						UserInputType = Enum.UserInputType.Gamepad1,
						KeyCode = Enum.KeyCode.Thumbstick2,
						Position = Vector3.zero,
					}, false)
					return (PadCursor.point() - from).X
				end
				local still = moved(false)
				check(
					still == 0 or LiveFlags.isOn("padSticks"),
					"the right stick moves the hand with padSticks off"
				)
				check(moved(true) > 10, "the right stick does not move the wash hand")
			end,
		},
	},
	close = function()
		GuideArrow.point(nil)
		GuiService.SelectedObject = nil
		PadCursor.tick(0.016, false, nil)
		h.flag("padLead", false)
		h.flag("padSticks", false)
		h.flag("padStart", false)
		gamepad(false)
	end,
}
