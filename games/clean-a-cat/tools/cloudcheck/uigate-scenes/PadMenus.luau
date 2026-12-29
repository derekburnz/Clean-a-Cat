--!nocheck
-- The controller in the menus, from the Studio look of issue 5113. Each scene fails (a script error, which the gate
-- counts) on a miss.
--   PadOrder     (padOrder, issue 5129) Right from Shop is Build, and no menu button is linked to one of another line
--   PadLost      (padLost, issue 5130) a window closes after its ringed button was destroyed: nothing stays selected
--   PadPopFirst  (padPopFirst, issue 5131) a reward card over an open window: the window takes no selection while it is
--                up, the card shows A, and the ring is back in the window after it
--   PadPopPet    (padPopFirst) the pet card's "Nice!" shows A beside its word
--   PadTidy      (padTidy, issue 5132) no Menu hint while the wash hand shows, and the press rings nothing; a stick held
--                as the hand shows does not move it at once
local h = ...

local GuiService = game:GetService("GuiService")
local UIS = game:GetService("UserInputService")
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local PadMenu = h.UIShim.require(CLIENT .. "UI.PadMenu")
local PadCursor = h.UIShim.require(CLIENT .. "Spa.PadCursor")
local RewardPop = h.UIShim.require(CLIENT .. "UI.RewardPop")
local closePet = nil
local FLAGS = { "padOrder", "padLost", "padPopFirst", "padTidy" }

local function check(ok, what)
	if not ok then
		error(`padMenus: {what}`, 0)
	end
end

local function gamepad(on)
	UIS.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif UIS.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function start(flag)
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"gamepadNav",
			"padMenu",
			"padClear",
			"padKeep",
			"padGaps",
			"padWash",
			flag,
		}
	do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.closeAll()
	h.UI.hideBubble()
	h.UI.setCoins(900)
	GuiService.SelectedObject = nil
	gamepad(true)
	h.UIShim.advance(0.5)
end

return {
	scenes = {
		{
			"PadOrder",
			function()
				start("padOrder")
				local shop, build = h.UI.sideButton("Shop"), h.UI.sideButton("Build")
				check(shop and build and build.Visible, "no Shop or Build on the HUD")
				if shop.Parent == build.Parent then
					check(shop.NextSelectionRight == build, "Right from Shop is not Build")
				end
				for _, button in shop.Parent.Parent:GetDescendants() do
					-- a hidden one keeps its links of before, and nothing selects it
					if button:IsA("GuiButton") and button.Visible then
						for _, to in { button.NextSelectionLeft, button.NextSelectionRight } do
							check(
								to.Parent == button.Parent,
								`{button.Name} is linked to {to.Name} of another line`
							)
						end
					end
				end
			end,
		},
		{
			"PadLost",
			function()
				start("padLost")
				h.UI.open("Settings")
				h.UIShim.advance(0.5)
				local gone = Instance.new("TextButton")
				gone.Size = UDim2.fromOffset(60, 60)
				gone.Parent = h.UI.windowFrame("Settings")
				GuiService.SelectedObject = gone
				gone:Destroy()
				GuiService.SelectedObject = gone -- Roblox keeps the selection on the deleted button
				h.UI.closeAll()
				h.UIShim.advance(0.5)
				check(GuiService.SelectedObject == nil, "the ring stays on a button that is gone")
			end,
		},
		{
			"PadPopFirst",
			function()
				start("padPopFirst")
				h.UI.open("Settings")
				h.UIShim.advance(0.6)
				local frame = h.UI.windowFrame("Settings")
				local at = GuiService.SelectedObject
				check(at and at:IsDescendantOf(frame), "the open window rings nothing")
				local close = RewardPop.show(
					gui(),
					{ title = "A crate!", sub = "From Moonstag", icon = "Gift" }
				)
				h.UIShim.advance(1)
				at = GuiService.SelectedObject
				check(
					at == nil or not at:IsDescendantOf(frame),
					"the window behind the card took the ring back"
				)
				check(
					gui():FindFirstChild("KeyClose", true),
					"the card shows no button that closes it"
				)
				check(h.UIShim.padPress(Enum.KeyCode.ButtonA), "nothing took A with the card up")
				h.UIShim.advance(1.5)
				at = GuiService.SelectedObject
				check(
					at and at:IsDescendantOf(frame),
					"the ring is not back in the window after the card"
				)
			end,
		},
		{
			"PadPopPet",
			function()
				-- the pet card's "Nice!" shows A too, clear of its word; it stays up for the picture
				start("padPopFirst")
				closePet = RewardPop.show(
					gui().HUD.Root,
					{ title = "Mochi", sub = "Rare", icon = "Gift" },
					nil,
					nil,
					{ name = "Mochi", rarity = "Rare", more = "+2% coins" }
				)
				h.UIShim.advance(1)
				local nice = gui():FindFirstChild("Nice", true)
				local key = nice and nice:FindFirstChild("KeyClose")
				check(key, "the pet card's button shows no A")
				check(
					nice.AbsoluteSize.X >= 100 and key.AbsoluteSize.X > 10,
					"the pet card is not drawn"
				)
				local right = key.AbsolutePosition.X + key.AbsoluteSize.X
				local word = nice.AbsolutePosition.X
					+ nice.AbsoluteSize.X / 2
					- nice.TextBounds.X / 2
				check(right <= word, `the A lies {right - word} px over "Nice!"`)
			end,
		},
		{
			"PadTidy",
			function()
				start("padTidy")
				local hint = gui():FindFirstChild("CleanACat_PadMenu")
				check(hint and hint.Enabled, "no Menu hint on the HUD before the wash")
				local screen = workspace.CurrentCamera.ViewportSize
				local cat = Vector2.new(screen.X / 2, screen.Y * 0.5)
				PadCursor.tick(0.016, true, cat)
				local function stick(x)
					h.UIShim.fire(UIS.InputChanged, {
						UserInputType = Enum.UserInputType.Gamepad1,
						KeyCode = Enum.KeyCode.Thumbstick1,
						Position = Vector3.new(x, 0, 0),
					}, false)
				end
				PadCursor.tick(0.016, false, nil)
				stick(1)
				PadCursor.tick(0.016, true, cat)
				PadCursor.tick(0.1, true, cat)
				check(
					(PadCursor.point() - cat).Magnitude < 2,
					"a held stick pushes the hand off the cat at once"
				)
				h.UIShim.advance(0.1)
				check(not hint.Enabled, "the Menu hint shows during a wash")
				check(
					not PadMenu.press() and GuiService.SelectedObject == nil,
					"the menu press rings a button in a wash"
				)
				for _ = 1, 8 do
					PadCursor.tick(0.1, true, cat)
				end
				check(PadCursor.point().X > cat.X + 10, "the held stick never moves the hand")
				stick(0)
			end,
		},
	},
	close = function()
		if closePet then
			closePet()
			closePet = nil
		end
		GuiService.SelectedObject = nil
		PadCursor.tick(0.016, false, nil)
		for _, name in FLAGS do
			h.flag(name, false)
		end
		gamepad(false)
	end,
}
