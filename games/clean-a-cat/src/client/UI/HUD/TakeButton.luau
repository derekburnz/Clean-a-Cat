--!strict
-- TakeButton: the steady Take button (switch takeButton, issue 3296). Derek on his phone, 2026-12-16: "pickup button
-- is not that easy to click on mobile should be frictionless like a button to take in middle of screen ish like on
-- top of the cat or right below it", then "doesn't need to be bigger just easier to click and see". One gold pill
-- just under the cat it takes, kept inside the middle of the screen and steady (TakeButtonRules.place, follow), while
-- a counter cat waits to be taken within reach: the paw badge and the word "Take", in the take pill's own look
-- (takeTheme). It takes the place of the pill over the cat's heart bar (Controllers/PromptController), which hopped
-- with every camera move and showed only close up. The pill is as tall as that one (44 px); the tap around it is
-- wider and shows nothing.
--
--   TakeButton.build(playerGui, press)        makes it once, hidden; press() runs when it is pressed
--   TakeButton.set(shown, key?, pad?, under?, near?) shows or hides it (CarryController, via UI.setTake); `key`
--                                             and `pad` are the keyboard key and gamepad button that press it too
--                                             and show on it; `under` is the cat's lowest point on the screen
--                                             (Camera:WorldToScreenPoint), nil with the cat out of view; `near`
--                                             (switch takeNear, issue 3491): it shows only while that point is
--                                             seen well inside the screen and stands just under it
--                                             (TakeButtonRules.seen, placeNear)
--   TakeButton.shown() -> boolean
--   TakeButton.pill() -> GuiObject?           the gold pill while it shows (arrowClear: the finger points at it)
--
-- On a keyboard the key stands on the pill in an ink chip; on a gamepad Roblox's own picture of the button for the
-- controller in the player's hands (UserInputService:GetImageForKeyCode) over a dark disc with its letter, which
-- shows until the picture has loaded (UI/PadKey's clear); a touch screen shows neither. UI never fires remotes:
-- press() is CarryController's take, which walks up and asks the server as a tap on the cat does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PawLess = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PawLess"))
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local TakeButtonRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TakeButtonRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent.Parent:WaitForChild("Motion"))
local PadKey = require(script.Parent.Parent:WaitForChild("PadKey"))

local TakeButton = {}

TakeButton.LABEL = "Take"
TakeButton.SAYS = "Take the cat from the counter"
TakeButton.ICON = "Paw"

local TOP = Color3.fromHex("FFE9A8") -- the take pill's warm gold (PromptController's takeTheme, the Shop button's)
local BOTTOM = Color3.fromHex("FFC94D")
local PAD_INK = Color3.fromHex("2E2A33") -- a controller's own dark button (Suds's bubble letters)
local EDGE = 3 -- px: the HUD buttons' ink edge
local SIDE = 10 -- design px inside the pill, each end
local GAP = 6 -- design px between the badge, the words and the key
local BADGE = 0.68 -- the paw badge, as a share of the pill's height
local HINT = 0.64 -- the key chip or button picture, as a share of the pill's height
local WORD_ROOM = 1.15 -- a real phone draws words a little wider than they measure
local PAD_LETTERS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.ButtonA] = "A",
	[Enum.KeyCode.ButtonB] = "B",
	[Enum.KeyCode.ButtonX] = "X",
	[Enum.KeyCode.ButtonY] = "Y",
}

type Parts = {
	gui: ScreenGui,
	tap: TextButton,
	pill: Frame,
	badge: Frame,
	label: TextLabel,
	hint: Frame,
	padding: UIPadding,
	list: UIListLayout,
}

local parts: Parts? = nil
local shown = false
local keyboardKey: Enum.KeyCode? = nil
local padKey: Enum.KeyCode? = nil
local onPress: (() -> ())? = nil
local under: Vector2? = nil -- the cat's lowest point on the screen
local standsAt: Vector2? = nil -- where the pill's middle stands now
local movedAt = 0 -- os.clock of the last move
local pillHeight = TakeButtonRules.MIN_HEIGHT
local near = false -- (takeNear) only close by, just under the cat while it is seen; no fixed middle spot

-- The cat's lowest point in the bar's own px (the bar's left edge; WorldToScreenPoint already sits under the inset).
local function local_(p: Parts, point: Vector2?): Vector2?
	if point == nil then
		return nil
	end
	return Vector2.new(point.X - p.gui.AbsolutePosition.X, point.Y)
end

-- Moves the tap after the cat (TakeButtonRules.follow); `fresh` puts it straight where it should stand.
local function move(fresh: boolean)
	local p = parts
	if p == nil or not shown then
		return
	end
	local point = local_(p, under)
	local goal = if near and point
		then TakeButtonRules.placeNear(point, p.gui.AbsoluteSize, pillHeight)
		else TakeButtonRules.place(point, p.gui.AbsoluteSize, pillHeight)
	local now = os.clock()
	local at = TakeButtonRules.follow(if fresh then nil else standsAt, goal, now - movedAt)
	movedAt = now
	if at ~= standsAt then
		standsAt = at
		p.tap.Position = UDim2.fromOffset(math.floor(at.X + 0.5), math.floor(at.Y + 0.5))
	end
end

local function hintFor(p: Parts, side: number): number
	p.hint:ClearAllChildren()
	local kind = TakeButtonRules.hint(Comfort.input().Name)
	local key = if kind == "pad" then padKey elseif kind == "key" then keyboardKey else nil
	if key == nil then
		p.hint.Visible = false
		return 0
	end
	local code = key :: Enum.KeyCode
	local letter = if kind == "pad" then PAD_LETTERS[code] or code.Name else code.Name
	if kind == "pad" and LiveFlags.isOn(PadKey.NAMES_FLAG) and PadKey.letter(code) ~= "" then
		letter = PadKey.letter(code) -- (padNames) the letter on the controller in the player's hands
	end
	local wide = if #letter > 1 then math.ceil(side * 0.5 * #letter) + 8 else side
	p.hint.Visible = true
	p.hint.Size = UDim2.fromOffset(wide, side)
	local chip = Instance.new("TextLabel")
	chip.Name = "Key"
	chip.Size = UDim2.fromScale(1, 1)
	chip.BackgroundColor3 = if kind == "pad" then PAD_INK else Kit.INK
	chip.Font = Kit.FONT
	chip.Text = letter
	chip.TextColor3 = Kit.WHITE
	chip.TextSize = Kit.keepText(math.max(14, math.floor(side * 0.6)), 1)
	Kit.keepSmall(chip, math.max(14, math.floor(side * 0.6)), 1) -- (bigTextTrue, issue 4512)
	chip.Active = false
	Kit.corner(chip, if kind == "pad" then UDim.new(0.5, 0) else UDim.new(0.3, 0))
	chip.Parent = p.hint
	if kind == "pad" then
		local image = PadKey.image(code)
		if image then
			local picture = Instance.new("ImageLabel")
			picture.Name = "Picture"
			picture.BackgroundTransparency = 1
			picture.Size = UDim2.fromScale(1, 1)
			picture.ScaleType = Enum.ScaleType.Fit
			picture.Image = image
			picture.Active = false
			picture.Parent = p.hint
			-- the letter stays until the picture is really there, so the guide is never blank
			PadKey.clear(chip, picture)
		end
	end
	return wide
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	p.tap.Visible = shown
	if not shown then
		return
	end
	local scale = Kit.screenScale()
	local height = TakeButtonRules.height(scale)
	local text = TakeButtonRules.text(scale)
	local gap = math.floor(GAP * scale + 0.5)
	local side = math.floor(SIDE * scale + 0.5)
	local badge = math.floor(height * BADGE + 0.5)
	local drawn = Kit.pillText(text, height, 0, 1)
	local words = TextService:GetTextSize(
		TakeButton.LABEL,
		math.ceil(drawn * Comfort.textScale(drawn, 1)),
		Kit.FONT,
		Vector2.new(1000, height)
	)
	local wordsWide = math.ceil(words.X * WORD_ROOM)
	local hintWide = hintFor(p, math.floor(height * HINT + 0.5))
	local width = side * 2 + badge + gap + wordsWide + (if hintWide > 0 then gap + hintWide else 0)
	p.badge.Size = UDim2.fromOffset(badge, badge)
	p.label.Size = UDim2.new(0, wordsWide, 1, 0)
	p.label.TextSize = drawn
	local pad = TakeButtonRules.PAD
	p.pill.Size = UDim2.fromOffset(width, height)
	p.tap.Size = UDim2.fromOffset(width + pad.X * 2, height + pad.Y * 2)
	pillHeight = height
	move(true)
	p.padding.PaddingLeft = UDim.new(0, side)
	p.padding.PaddingRight = UDim.new(0, side)
	p.list.Padding = UDim.new(0, gap)
end

local function press()
	local fn = onPress
	if shown and fn then
		fn()
	end
end

function TakeButton.shown(): boolean
	return shown
end

function TakeButton.pill(): GuiObject?
	return if shown and parts then parts.pill else nil
end

function TakeButton.set(
	on: boolean,
	key: Enum.KeyCode?,
	pad: Enum.KeyCode?,
	point: Vector2?,
	close: boolean?
)
	under = point
	near = close == true
	local p0 = parts
	if on and near and p0 and not TakeButtonRules.seen(local_(p0, point), p0.gui.AbsoluteSize) then
		on = false -- (takeNear) the cat is behind the camera or at the screen's edge: no button floating on its own
	end
	if shown == on and keyboardKey == key and padKey == pad then
		move(false)
		return
	end
	local fresh = on and not shown
	shown, keyboardKey, padKey = on, key, pad
	redraw()
	local p = parts
	if fresh and p then
		Motion.popIn(p.tap) -- one short pop as it comes; nothing loops (Reduced Motion: none)
	end
end

function TakeButton.build(playerGui: Instance, pressed: () -> ())
	onPress = pressed
	local gui = Instance.new("ScreenGui")
	gui.Name = "TakeBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5 -- with the Drop button: over the HUD, under every window
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- the tap: wider than the pill it holds on every side, and it shows nothing itself
	local tap = Instance.new("TextButton")
	tap.Name = "Take"
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.BackgroundTransparency = 1
	tap.AnchorPoint = Vector2.new(0.5, 0.5)
	tap.Selectable = false -- its own key presses it; the menus keep the select ring
	tap.Visible = false
	tap:SetAttribute("Says", TakeButton.SAYS)

	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.BackgroundColor3 = Kit.WHITE
	pill.Active = false
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(TOP, BOTTOM)
	gradient.Parent = pill
	Kit.corner(pill, UDim.new(0.5, 0))
	local edge = Kit.stroke(pill, EDGE)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local padding = Instance.new("UIPadding")
	padding.Parent = pill
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = pill

	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.LayoutOrder = 1
	badge.BackgroundColor3 = Kit.WHITE
	badge.Active = false
	Kit.corner(badge, UDim.new(0.5, 0))
	Kit.stroke(badge, 2)
	local paw = Instance.new("Frame")
	paw.Name = "Paw"
	paw.BackgroundTransparency = 1
	paw.AnchorPoint = Vector2.new(0.5, 0.5)
	paw.Position = UDim2.fromScale(0.5, 0.5)
	paw.Size = UDim2.fromScale(0.8, 0.8)
	paw.Parent = badge
	Icons.draw(PawLess.swap(TakeButton.ICON, "take"), paw) -- (pawLess)
	badge.Parent = pill

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.LayoutOrder = 2
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.Text = TakeButton.LABEL
	label.TextColor3 = Kit.INK
	label.Active = false
	label.Parent = pill

	local hint = Instance.new("Frame")
	hint.Name = "Hint"
	hint.LayoutOrder = 3
	hint.BackgroundTransparency = 1
	hint.Active = false
	hint.Visible = false
	hint.Parent = pill

	pill.Parent = tap
	tap.Parent = gui
	Motion.press(tap)
	tap.Activated:Connect(press)
	gui.Parent = playerGui
	parts = {
		gui = gui,
		tap = tap,
		pill = pill,
		badge = badge,
		label = label,
		hint = hint,
		padding = padding,
		list = list,
	}

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or not shown then
			return
		end
		local code = input.KeyCode
		if code == keyboardKey or code == padKey then
			press()
		end
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(redraw)
	Comfort.onInputChanged(function()
		redraw()
	end)
	Comfort.onTextScaleChanged(function()
		redraw()
	end)
	redraw()
end

return TakeButton
