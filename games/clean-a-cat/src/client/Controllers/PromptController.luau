--!strict
-- PromptController: small prompts (switch smallPrompts, off by default). Derek 2026-11-24, on a rival salon game and
-- on ours: "the big black buttons on mobile take up a lot of the screen and block view sometimes (also happens for us
-- in the picking up cat out of box)". With the switch on, every ProximityPrompt in the world is drawn here instead of
-- by Roblox: a small cream pill with an ink edge, the key to press (E on a keyboard, the button on a gamepad, none on
-- a touch screen) and the action ("Pick him up"), standing just to the right of the thing it is for, never over it.
-- A tap on the pill does what the prompt does; keys work as before. Switch off: Roblox's own prompts come back.
--
-- While any window is open (the crate window, the shop, a board's card...), every prompt in the world is off on this
-- device: no pill, no key, no tap goes through the window to a board or a prompt behind it (issue 623, Sync's B5: a
-- tap on the crate window bought the Pro Brush behind it). They come back as the last window closes. This holds with
-- smallPrompts on or off.
--
-- No two pills stand on top of each other (bug hunt B7, issue 648): ten times a second each pill is measured on screen
-- and Spa/PillLayout picks which show. A pill that wins (PillWins, the door's Take cat) comes first, then the nearest;
-- one that would overlap a kept pill hides until they part and takes no tap meanwhile. Its key still works.
--
-- It sets the style on this device only, for every prompt in Workspace (the game's own: the opening, the spa and the
-- boards make theirs there; Roblox's core prompts live elsewhere and are left alone) and every one added later.
--
-- (switch pillJumpClear, issue 5093) On a touch screen a pill that would stand under Roblox's jump button moves up until
-- it is clear of it.
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Kit"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local PadKey = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("PadKey"))
local PawLess = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PawLess"))
local PillLayout = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("PillLayout"))
local PromptIconRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PromptIconRules"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local WashScreenRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WashScreenRules"))
local WashView = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("WashView"))

local FLAG = "smallPrompts"
local FEWER_FLAG = "fewerPills" -- at most two pills, the nearest, within 10 studs (Spa/PillLayout, issue 745)
local HEIGHT = 44 -- real px: a thumb's reach, and no bigger
local TEXT = 20 -- real px
local KEY = 28 -- real px: the key chip
local PAD = 12 -- real px inside the pill, each side
local GAP = 8 -- real px between the key chip and the words
local SIDE = 0.6 -- the pill's own widths right of the thing's edge, so it never covers it
-- (switch counterPills, issue 1263) A prompt with this attribute true has its pill centred over the thing's top as the
-- camera sees it, not beside it: the counter's cats sit close together, so a pill to the right of one stood between
-- two (Derek 2026-11-30: "the take my cat buttons don't line up properly with cats").
local ABOVE_ATTRIBUTE = "PillAbove" -- PromptController.ABOVE_ATTRIBUTE
local ABOVE = 0.7 -- the pill's own heights over the top edge
-- (issue 1922, Derek 2026-12-06: "cat take bubble now overlaps patience bar") A prompt with this attribute (a Vector2:
-- studs over its adornee's middle, then px over that) has its pill's bottom edge rest there, centred: CarryController
-- gives a counter cat's Take pill the top of that cat's heart bar and tag, so the pill stands over them.
local OVER_ATTRIBUTE = "PillOver" -- PromptController.OVER_ATTRIBUTE
-- (switch takePill, issue 1574) A prompt with this attribute true is the take step: a deep green pill with white words,
-- so the next thing to do stands out from the cream pills. CarryController sets it and shortens the words to "Take".
local TAKE_ATTRIBUTE = "PillTake" -- PromptController.TAKE_ATTRIBUTE
local TAKE_FLAG = "takePill"
local TAKE_TEXT = 18 -- real px: the take pill's words, a little smaller than the other pills
local TAKE_PAD = 8 -- real px inside the take pill, each side
local TAKE_HAND = 24 -- real px: the hand picture in front of "Take"
local TAKE_GAP = 6 -- real px between the hand and the words
local TAKE_ICON = "Pointer" -- the pointing hand (UI/HUD/Icons)
-- (switch takeTheme, issue 1684; Derek 2026-12-04: "i dont like the green pickup cat buttons that much maybe redesign it
-- to fit the game theme") with takePill on as well, the take pill wears the HUD buttons' look instead of the deep green:
-- the Shop button's warm gold top to bottom, a thicker ink edge and ink words, led by a white round badge with a paw,
-- so a child sees "the cat" before reading "Take". It still stands out from the cream pills by its colour.
local THEME_FLAG = "takeTheme"
local THEME_TOP = Color3.fromHex("FFE9A8") -- the Shop button's top (HUD/SideButtons)
local THEME_BOTTOM = Color3.fromHex("FFC94D") -- and its bottom
local THEME_EDGE = 3 -- px: the HUD buttons' ink edge
local THEME_ICON = "Paw" -- the cat's paw (UI/HUD/Icons)
-- (switch catBack, issue 1930) A prompt with this attribute (the name of a UI/HUD/Icons picture) has that picture in a
-- white round badge in front of its words, so the step reads without them. Not on the take pill, which has its own.
local ICON_ATTRIBUTE = "PillIcon" -- PromptController.ICON_ATTRIBUTE
-- (switch promptIcons, issue 3839) a pill with no PillIcon of its own gets the picture PromptIconRules picks for its
-- words, in the same white badge, so the opening's "Open!", "Pick up", "Wash him" and the rest read without words.
local ICONS_FLAG = PromptIconRules.FLAG
local HIDDEN_ATTRIBUTE = "PillHidden" -- CarryRules.PILL_HIDDEN: a prompt that works but is never drawn
local SETTLE_SECONDS = 0.1 -- how often overlapping pills are sorted out
local GAMEPAD_NAMES: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.ButtonA] = "A",
	[Enum.KeyCode.ButtonB] = "B",
	[Enum.KeyCode.ButtonX] = "X",
	[Enum.KeyCode.ButtonY] = "Y",
	[Enum.KeyCode.ButtonL1] = "LB",
	[Enum.KeyCode.ButtonR1] = "RB",
	[Enum.KeyCode.ButtonL2] = "LT",
	[Enum.KeyCode.DPadUp] = "Up",
	[Enum.KeyCode.DPadDown] = "Down",
}

local PromptController = {}

PromptController.ABOVE_ATTRIBUTE = ABOVE_ATTRIBUTE
PromptController.OVER_ATTRIBUTE = OVER_ATTRIBUTE
PromptController.TAKE_ATTRIBUTE = TAKE_ATTRIBUTE

local player = Players.LocalPlayer
local drawn: { [ProximityPrompt]: BillboardGui } = {}
local lifts: { [BillboardGui]: number } = {} -- (pillJumpClear) px each pill stands higher than its own place

local function style(prompt: ProximityPrompt)
	-- (tubNoPill, issue 2595) a prompt marked hidden is never drawn: custom style, and show() skips it
	prompt.Style = if LiveFlags.isOn(FLAG) or prompt:GetAttribute(HIDDEN_ATTRIBUTE) == true
		then Enum.ProximityPromptStyle.Custom
		else Enum.ProximityPromptStyle.Default
end

local function restyleAll()
	for _, item in Workspace:GetDescendants() do
		if item:IsA("ProximityPrompt") then
			style(item :: ProximityPrompt)
		end
	end
end

-- The key shown on the pill for how the player is playing, or nil on a touch screen (the pill itself is tapped).
-- (switch touchKey, issue 3742; Derek's Studio phone test 2026-12-21) the box's "Open!" pill showed a keyboard "E" on a
-- phone: Roblox passes the last input's type, and a keyboard press (in Studio's phone view, or a phone with a keyboard
-- once used) makes it Keyboard. With the switch on a device with touch and no keyboard never shows a keyboard key.
local TOUCH_KEY_FLAG = "touchKey"
local function keyText(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType): string?
	if input == Enum.ProximityPromptInputType.Touch then
		return nil
	elseif
		input == Enum.ProximityPromptInputType.Keyboard
		and UserInputService.TouchEnabled
		and not UserInputService.KeyboardEnabled
		and LiveFlags.isOn(TOUCH_KEY_FLAG)
	then
		return nil
	elseif input == Enum.ProximityPromptInputType.Gamepad then
		local code = prompt.GamepadKeyCode
		return GAMEPAD_NAMES[code] or UserInputService:GetStringForKeyCode(code)
	end
	return prompt.KeyboardKeyCode.Name
end

-- What the pill stands beside: the prompt's part or attachment, or a model's main part.
local function adorneeOf(prompt: ProximityPrompt): Instance?
	local parent = prompt.Parent
	if parent == nil then
		return nil
	end
	if parent:IsA("BasePart") or parent:IsA("Attachment") then
		return parent
	end
	if parent:IsA("Model") then
		return (parent :: Model).PrimaryPart or parent:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function hide(prompt: ProximityPrompt)
	local gui = drawn[prompt]
	drawn[prompt] = nil
	if gui then
		gui:Destroy()
	end
end

local function show(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
	hide(prompt)
	if prompt:GetAttribute(HIDDEN_ATTRIBUTE) == true then
		return
	end
	local adornee = adorneeOf(prompt)
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if adornee == nil or playerGui == nil then
		return
	end
	local key = keyText(prompt, input)
	-- (padNames, issue 4417) on a gamepad the chip is the button's picture for the controller in the player's hands
	local padChip: Frame? = nil
	if
		key
		and input == Enum.ProximityPromptInputType.Gamepad
		and LiveFlags.isOn(PadKey.NAMES_FLAG)
		and PadKey.letter(prompt.GamepadKeyCode) ~= ""
	then
		padChip = PadKey.new(prompt.GamepadKeyCode, KEY, "Key")
	end
	local keyWide = if padChip then padChip.Size.X.Offset else KEY
	-- (takePill) the take pill is a little smaller (words and sides; the height stays the 44 px tap) with a hand
	-- picture in front, so it reads as "take" without words (Review-QA on 1582, Derek's images rule)
	local take = prompt:GetAttribute(TAKE_ATTRIBUTE) == true and LiveFlags.isOn(TAKE_FLAG)
	local iconName = prompt:GetAttribute(ICON_ATTRIBUTE)
	if iconName == nil and LiveFlags.isOn(ICONS_FLAG) then
		iconName = PromptIconRules.pick(prompt.ActionText) -- (promptIcons)
	end
	local icon: string? = if not take
			and type(iconName) == "string"
			and Icons.IMAGES[iconName] ~= nil
		then iconName
		else nil
	local textSize = if take then TAKE_TEXT else TEXT
	local side = if take then TAKE_PAD else PAD
	local words =
		TextService:GetTextSize(prompt.ActionText, textSize, Kit.FONT, Vector2.new(1000, HEIGHT))
	local width = side * 2
		+ math.ceil(words.X)
		+ (if key then keyWide + GAP else 0)
		+ (if take then TAKE_HAND + TAKE_GAP else 0)
		+ (if icon then TAKE_HAND + 4 + GAP else 0)
		+ (if take and LiveFlags.isOn(THEME_FLAG) then 4 else 0) -- (takeTheme) the badge is 4 px wider than the hand

	local gui = Instance.new("BillboardGui")
	gui.Name = "CleanACat_Prompt"
	gui.Adornee = adornee
	gui.AlwaysOnTop = true
	gui.Active = true -- so the pill takes a tap
	gui.ResetOnSpawn = false
	gui.Size = UDim2.fromOffset(width, HEIGHT)
	gui.ExtentsOffset = Vector3.new(1, 0, 0) -- at the thing's right edge, as the camera sees it
	-- and then clear of it; a board row's pill also steps up or down by its PillStep (BoardProp, issue 574)
	local step = prompt:GetAttribute("PillStep")
	gui.SizeOffset = Vector2.new(SIDE, if type(step) == "number" and step == step then step else 0)
	local function stand()
		local up = (lifts[gui] or 0) / HEIGHT
		local over = prompt:GetAttribute(OVER_ATTRIBUTE)
		if typeof(over) == "Vector2" and over.X == over.X and over.Y == over.Y then
			-- (issue 1922) its bottom edge on the top of the cat's heart bar and tag
			gui.ExtentsOffset = Vector3.zero
			gui.StudsOffsetWorldSpace = Vector3.new(0, over.X, 0)
			gui.SizeOffset = Vector2.new(0, 0.5 + over.Y / HEIGHT + up)
		elseif prompt:GetAttribute(ABOVE_ATTRIBUTE) == true then
			gui.StudsOffsetWorldSpace = Vector3.zero
			gui.ExtentsOffset = Vector3.new(0, 1, 0) -- (counterPills) over the thing's top, centred on it
			gui.SizeOffset = Vector2.new(0, ABOVE + up)
		end
	end
	stand()
	local onOver = prompt:GetAttributeChangedSignal(OVER_ATTRIBUTE):Connect(stand)

	local pill = Instance.new("TextButton")
	pill.Name = "Pill"
	pill.Text = ""
	pill.AutoButtonColor = true
	pill.BackgroundColor3 = Kit.WHITE
	pill.Size = UDim2.fromScale(1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Kit.WHITE, Kit.CREAM)
	gradient.Parent = pill
	Kit.corner(pill, UDim.new(0.5, 0))
	local edge = Kit.stroke(pill, 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, side)
	pad.PaddingRight = UDim.new(0, side)
	pad.Parent = pill
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, GAP)
	list.Parent = pill
	if padChip then
		padChip.LayoutOrder = 1
		padChip.Parent = pill
	elseif key then
		local chip = Instance.new("TextLabel")
		chip.Name = "Key"
		chip.LayoutOrder = 1
		chip.Size = UDim2.fromOffset(KEY, KEY)
		chip.BackgroundColor3 = Kit.INK
		chip.Font = Kit.FONT
		chip.Text = key
		chip.TextSize = TEXT - 4
		chip.TextColor3 = Kit.WHITE
		Kit.corner(chip, UDim.new(0, 8))
		chip.Parent = pill
	end
	local label = Instance.new("TextLabel")
	label.Name = "Action"
	label.LayoutOrder = 2
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(0, math.ceil(words.X), 1, 0)
	label.Font = Kit.FONT
	label.Text = prompt.ActionText
	label.TextSize = textSize
	label.TextColor3 = Kit.INK
	label.Parent = pill
	if take and LiveFlags.isOn(THEME_FLAG) then
		-- (takeTheme) the HUD's warm gold with ink words, and a white badge with a paw in front
		pill.BackgroundColor3 = Kit.WHITE
		gradient.Color = ColorSequence.new(THEME_TOP, THEME_BOTTOM)
		edge.Thickness = THEME_EDGE
		label.TextColor3 = Kit.INK
		list.Padding = UDim.new(0, TAKE_GAP)
		local badge = Instance.new("Frame")
		badge.Name = "Hand" -- the same place as the green pill's hand
		badge.LayoutOrder = 0
		badge.BackgroundColor3 = Kit.WHITE
		badge.Size = UDim2.fromOffset(TAKE_HAND + 4, TAKE_HAND + 4)
		Kit.corner(badge, UDim.new(0.5, 0))
		Kit.stroke(badge, 2)
		badge.Parent = pill
		local paw = Instance.new("Frame")
		paw.Name = "Paw"
		paw.BackgroundTransparency = 1
		paw.AnchorPoint = Vector2.new(0.5, 0.5)
		paw.Position = UDim2.fromScale(0.5, 0.5)
		paw.Size = UDim2.fromOffset(TAKE_HAND - 4, TAKE_HAND - 4)
		paw.Parent = badge
		Icons.draw(PawLess.swap(THEME_ICON, "take"), paw) -- (pawLess)
	elseif take then
		pill.BackgroundColor3 = Kit.TICK_STRONG -- 1E7A45: white words at 5.4 to 1
		gradient:Destroy()
		label.TextColor3 = Kit.WHITE
		list.Padding = UDim.new(0, TAKE_GAP)
		local hand = Instance.new("Frame")
		hand.Name = "Hand"
		hand.LayoutOrder = 0
		hand.BackgroundTransparency = 1
		hand.Size = UDim2.fromOffset(TAKE_HAND, TAKE_HAND)
		hand.Parent = pill
		Icons.draw(TAKE_ICON, hand)
	elseif icon then
		local badge = Instance.new("Frame")
		badge.Name = "Icon"
		badge.LayoutOrder = 0
		badge.BackgroundColor3 = Kit.WHITE
		badge.Size = UDim2.fromOffset(TAKE_HAND + 4, TAKE_HAND + 4)
		Kit.corner(badge, UDim.new(0.5, 0))
		Kit.stroke(badge, 2)
		badge.Parent = pill
		local picture = Instance.new("Frame")
		picture.Name = "Picture"
		picture.BackgroundTransparency = 1
		picture.AnchorPoint = Vector2.new(0.5, 0.5)
		picture.Position = UDim2.fromScale(0.5, 0.5)
		picture.Size = UDim2.fromOffset(TAKE_HAND - 4, TAKE_HAND - 4)
		picture.Parent = badge
		Icons.draw(icon, picture)
	end
	pill.Parent = gui
	pill.Activated:Connect(function()
		if not prompt.Enabled or not ProximityPromptService.Enabled or UI.anyWindowOpen() then
			return
		end
		-- a hold prompt is held for its time, as a key would be
		prompt:InputHoldBegin()
		if prompt.HoldDuration > 0 then
			task.delay(prompt.HoldDuration, function()
				if prompt.Parent ~= nil then
					prompt:InputHoldEnd()
				end
			end)
		else
			prompt:InputHoldEnd()
		end
	end)
	gui.Parent = playerGui
	drawn[prompt] = gui
	-- a prompt switched off, moved or removed takes its pill with it (Roblox also sends PromptHidden)
	local function gone()
		if drawn[prompt] == gui and (not prompt.Enabled or prompt.Parent == nil) then
			hide(prompt)
		end
	end
	local onEnabled = prompt:GetPropertyChangedSignal("Enabled"):Connect(gone)
	local onMoved = prompt.AncestryChanged:Connect(gone)
	-- each showing connects afresh, so the pill's end lets go of both
	gui.Destroying:Connect(function()
		onEnabled:Disconnect()
		onMoved:Disconnect()
		onOver:Disconnect()
		lifts[gui] = nil
		if drawn[prompt] == gui then
			drawn[prompt] = nil
		end
	end)
end

-- Where a pill stands on screen, as BillboardGui places it: beside the adornee's right edge as the camera sees it,
-- moved by SizeOffset in its own sizes (up for a positive Y). Nil when it is behind the camera.
local function measure(gui: BillboardGui, camera: Camera): (Vector2?, Vector3?)
	local adornee = gui.Adornee
	-- (counterPills) a pill over the top measures from the top edge, as the camera sees it
	local right = if gui.ExtentsOffset.Y > 0
		then camera.CFrame.UpVector
		else camera.CFrame.RightVector
	local at: Vector3
	if adornee and adornee:IsA("BasePart") and gui.StudsOffsetWorldSpace ~= Vector3.zero then
		at = (adornee :: BasePart).Position + gui.StudsOffsetWorldSpace -- (issue 1922) a pill over a cat's bar
	elseif adornee and adornee:IsA("BasePart") then
		local part = adornee :: BasePart
		local frame, size = part.CFrame, part.Size
		local extent = math.abs(right:Dot(frame.RightVector)) * size.X / 2
			+ math.abs(right:Dot(frame.UpVector)) * size.Y / 2
			+ math.abs(right:Dot(frame.LookVector)) * size.Z / 2
		at = part.Position + right * extent
	elseif adornee and adornee:IsA("Attachment") then
		at = (adornee :: Attachment).WorldPosition
	else
		return nil, nil
	end
	local point, onScreen = camera:WorldToViewportPoint(at)
	if not onScreen then
		return nil, nil
	end
	local width, height = gui.Size.X.Offset, gui.Size.Y.Offset
	local step = gui.SizeOffset
	return Vector2.new(point.X + step.X * width, point.Y - step.Y * height), at
end

-- (pillJumpClear) The corners of Roblox's jump button on the screen, as measure() counts, while it shows.
local function jumpButton(): (Vector2?, Vector2?)
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	local touch = if playerGui then playerGui:FindFirstChild("TouchGui") else nil
	if touch == nil or not touch:IsA("ScreenGui") or not touch.Enabled then
		return nil, nil
	end
	local frame = touch:FindFirstChild("TouchControlFrame")
	local jump = if frame then frame:FindFirstChild("JumpButton") else nil
	if jump == nil or not jump:IsA("GuiObject") or not jump.Visible then
		return nil, nil
	end
	-- a gui's place is counted from under the top bar, a viewport point from the screen's own corner
	local from = jump.AbsolutePosition + GuiService:GetGuiInset()
	return from, from + jump.AbsoluteSize
end

-- (pillJumpClear) Moves each pill up off the jump button, and back down once it would be clear of it.
local function clearJump(dt: number)
	local camera = Workspace.CurrentCamera
	if camera == nil or next(drawn) == nil or not LiveFlags.isOn(PillLayout.JUMP_FLAG) then
		return
	end
	local from, to = jumpButton()
	for _, gui in drawn do
		local center = measure(gui, camera)
		if center == nil then
			continue
		end
		local was = lifts[gui]
		local own = center + Vector2.new(0, was or 0)
		local size = Vector2.new(gui.Size.X.Offset, gui.Size.Y.Offset)
		local goal = if from and to then PillLayout.lift(own, size, from, to) else 0
		local up = PillLayout.ease(was, goal, dt)
		if up ~= (was or 0) then
			gui.SizeOffset += Vector2.new(0, (up - (was or 0)) / HEIGHT)
		end
		lifts[gui] = up
	end
end

local function settle()
	local camera = Workspace.CurrentCamera
	if camera == nil or next(drawn) == nil then
		return
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local from = if root and root:IsA("BasePart")
		then (root :: BasePart).Position
		else camera.CFrame.Position
	local pills: { PillLayout.Pill<ProximityPrompt> } = {}
	for prompt, gui in drawn do
		local center, at = measure(gui, camera)
		if center and at then
			table.insert(pills, {
				key = prompt,
				center = center,
				size = Vector2.new(gui.Size.X.Offset, gui.Size.Y.Offset),
				wins = prompt:GetAttribute(PillLayout.WINS_ATTRIBUTE) == true,
				distance = (at - from).Magnitude,
			})
		end
	end
	local fewer = LiveFlags.isOn(FEWER_FLAG)
	local kept = PillLayout.keep(
		pills,
		if fewer then PillLayout.FEW else nil,
		if fewer then PillLayout.NEAR else nil
	)
	for _, pill in pills do
		local gui = drawn[pill.key]
		local visible = kept[pill.key] == true
		if gui and gui.Enabled ~= visible then
			gui.Enabled = visible
		end
	end
end

function PromptController.Start()
	-- no prompt shows while a window is open, nor in the wash minigame on its own screen (switch washScreen, issue
	-- 856: Derek on dev, "dont show buy ... during minigame"; the Build and Upgrades window sells the tools and bows)
	local windowOpen = false
	local function refresh()
		local washing = WashScreenRules.on(LiveFlags.isOn) and WashView.active()
		local shown = not windowOpen and not washing
		ProximityPromptService.Enabled = shown
		if not shown then
			for prompt in table.clone(drawn) do
				hide(prompt)
			end
		end
	end
	UI.onWindowsChanged(function(open: boolean)
		windowOpen = open
		refresh()
	end)
	WashView.onChanged(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WashScreenRules.FLAG)
		:Connect(refresh)
	Workspace.DescendantAdded:Connect(function(item: Instance)
		if item:IsA("ProximityPrompt") then
			style(item :: ProximityPrompt)
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG)
		:Connect(function()
			restyleAll()
			if not LiveFlags.isOn(FLAG) then
				for prompt in table.clone(drawn) do
					hide(prompt)
				end
			end
		end)
	ProximityPromptService.PromptShown:Connect(
		function(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
			if prompt.Style == Enum.ProximityPromptStyle.Custom then
				show(prompt, input)
			end
		end
	)
	ProximityPromptService.PromptHidden:Connect(hide)
	local since = 0
	RunService.Heartbeat:Connect(function(dt: number)
		clearJump(dt)
		since += dt
		if since >= SETTLE_SECONDS then
			since = 0
			settle()
		end
	end)
	restyleAll()
	-- (promptIcons) fetch the pills' pictures once, so the opening's first pill never draws a blank badge
	if LiveFlags.isOn(ICONS_FLAG) then
		task.spawn(function()
			local labels = {}
			local seen: { [string]: boolean } = {}
			local names = {}
			for _, name in PromptIconRules.PICKS do
				table.insert(names, name)
			end
			for _, start in PromptIconRules.STARTS do
				table.insert(names, start[2])
			end
			for _, name in names do
				local image = Icons.IMAGES[name]
				if type(image) == "string" and image ~= "" and not seen[image] then
					seen[image] = true
					local label = Instance.new("ImageLabel")
					label.Image = image
					table.insert(labels, label)
				end
			end
			pcall(function()
				ContentProvider:PreloadAsync(labels)
			end)
		end)
	end
end

return PromptController
