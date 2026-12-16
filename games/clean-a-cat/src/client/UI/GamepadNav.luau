--!strict
-- GamepadNav: windows with a gamepad alone (switch gamepadNav, issue 2380; Derek 2026-12-08: "make sure its optimized
-- and playable for all devices for controls and ui / menu navigation"). A console has no cursor, so while the switch
-- is on and the player's last input was a gamepad:
--   * a window that opens selects its first button (GamepadNavViewRules.pick: a button with the attribute
--     GamepadFirst = true, else the top left one, the X last), so A presses it at once;
--   * the selection stays inside the open window (SelectionGroup with every SelectionBehavior Stop), never wandering
--     off to the HUD behind it;
--   * B closes the open window, as its X does (UI.close), and the selection goes back to the game;
--   * the selected button wears a thick gold ring (PlayerGui.SelectionImageObject), easy to see from a sofa.
-- With the switch off nothing here runs and Roblox's own selection is left as it was. The HUD itself is reached with
-- Roblox's own UI selection (the gamepad's select button), unchanged.
--
--   GamepadNav.start(windows, close)   windows: UI's own name -> window frame map; close(name) closes one
--   GamepadNav.firstButton(window)     the button a window selects first, or nil (the UI gate's check reads it)
--   GamepadNav.openWindow()            the window open now, or nil
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GamepadNavViewRules = require(Shared:WaitForChild("GamepadNavViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local PadMenu = require(script.Parent:WaitForChild("PadMenu"))
local WindowTabs = require(script.Parent:WaitForChild("WindowTabs"))

local GamepadNav = {}

GamepadNav.FLAG = "gamepadNav"
GamepadNav.FIRST = "GamepadFirst" -- attribute: true on the button a window wants selected first
-- attribute: true on a window tab (UI/WindowTabs). Never selected first: the tabs are rebuilt as a window opens, so a
-- tab picked then was gone a moment later and nothing stayed selected (issue 2666, windowTabRow)
GamepadNav.TAB = "WindowTab"
-- (switch gamepadSafeBuy, issue 3006: a young player mashing A on the Starter pack landed on Roblox's purchase prompt)
-- a window never selects a Robux buy first: a button with the attribute RobuxBuy = true, or whose Says or text names
-- a Robux price (GamepadNavViewRules.paid), is passed over for the next button or the X
GamepadNav.SAFE_FLAG = "gamepadSafeBuy"
GamepadNav.PAID = "RobuxBuy"
GamepadNav.ACTION = "CleanACat_GamepadBack"
-- (switch padWindow, issue 3263) while a window is open the two bumpers step through its tabs (WindowTabs.step);
-- a window with no tabs passes the press on
GamepadNav.TABS_FLAG = "padWindow"
GamepadNav.TABS_ACTION = "CleanACat_GamepadTabs"
GamepadNav.RING = Color3.fromRGB(255, 196, 46) -- Kit.GOLD's warm yellow
GamepadNav.RING_PX = 4
-- ContextActionService.High is 2000: B closes the window ahead of anything bound at the default priority
GamepadNav.PRIORITY = Enum.ContextActionPriority.High.Value + 10
GamepadNav.SETTLE = 0.15 -- seconds: a second try once the window's rows have filled in

local function on(): boolean
	return LiveFlags.isOn(GamepadNav.FLAG)
end

local function onGamepad(): boolean
	return Comfort.input() == Enum.PreferredInput.Gamepad
end

-- true while `object` and every GuiObject above it up to `top` shows
local function showing(object: GuiObject, top: Instance): boolean
	local at: Instance? = object
	while at ~= nil and at ~= top.Parent do
		if at:IsA("GuiObject") and not (at :: GuiObject).Visible then
			return false
		end
		if at:IsA("ScreenGui") and not (at :: ScreenGui).Enabled then
			return false
		end
		at = at.Parent
	end
	return true
end

-- (gamepadSafeBuy) whether `button` buys with Robux
function GamepadNav.paid(button: GuiButton): boolean
	if button:GetAttribute(GamepadNav.PAID) == true then
		return true
	end
	local says = button:GetAttribute("Says")
	local text = if button:IsA("TextButton") then (button :: TextButton).Text else nil
	return GamepadNavViewRules.paid(if type(says) == "string" then says else nil, text)
end

function GamepadNav.firstButton(window: GuiObject): GuiObject?
	local found: { GuiObject } = {}
	local boxes: { GamepadNavViewRules.Candidate } = {}
	local safe = LiveFlags.isOn(GamepadNav.SAFE_FLAG)
	for _, item in window:GetDescendants() do
		if item:IsA("GuiButton") then
			local button = item :: GuiButton
			if
				button.Selectable
				and button.Active ~= false
				and button:GetAttribute(GamepadNav.TAB) ~= true
				and showing(button, window)
			then
				local at, size = button.AbsolutePosition, button.AbsoluteSize
				table.insert(found, button)
				table.insert(boxes, {
					x = at.X,
					y = at.Y,
					w = size.X,
					h = size.Y,
					marked = button:GetAttribute(GamepadNav.FIRST) == true,
					close = button.Name == "Close",
					paid = safe and GamepadNav.paid(button),
				})
			end
		end
	end
	local at, size = window.AbsolutePosition, window.AbsoluteSize
	local index = GamepadNavViewRules.pick(boxes, { x = at.X, y = at.Y, w = size.X, h = size.Y })
	return if index then found[index] else nil
end

local function inside(object: Instance?, window: Instance): boolean
	return object ~= nil and (object == window or object:IsDescendantOf(window))
end

local ring: Frame? = nil
local current: GuiObject? = nil -- the window open now

function GamepadNav.openWindow(): GuiObject?
	return current
end

local function selectionRing(): Frame
	local made = ring
	if made then
		return made
	end
	local frame = Instance.new("Frame")
	frame.Name = "CleanACat_GamepadRing"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new(1, 8, 1, 8)
	frame.Position = UDim2.fromOffset(-4, -4)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = GamepadNav.RING
	stroke.Thickness = GamepadNav.RING_PX
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	ring = frame
	return frame
end

function GamepadNav.start(windows: { [string]: Frame }, close: (name: string) -> ())
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local openName: string? = nil
	local bound = false

	local function back(
		_action: string,
		state: Enum.UserInputState,
		_input: InputObject
	): Enum.ContextActionResult
		local name = openName
		if state ~= Enum.UserInputState.Begin or name == nil or not on() then
			return Enum.ContextActionResult.Pass
		end
		close(name)
		return Enum.ContextActionResult.Sink
	end

	local function tabs(
		_action: string,
		state: Enum.UserInputState,
		input: InputObject
	): Enum.ContextActionResult
		if state ~= Enum.UserInputState.Begin or openName == nil or not on() then
			return Enum.ContextActionResult.Pass
		end
		local stepped = WindowTabs.step(if input.KeyCode == Enum.KeyCode.ButtonL1 then -1 else 1)
		return if stepped then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
	end

	local tabsBound = false
	local function bindTabs(want: boolean)
		want = want and LiveFlags.isOn(GamepadNav.TABS_FLAG)
		if want == tabsBound then
			return
		end
		tabsBound = want
		if want then
			ContextActionService:BindActionAtPriority(
				GamepadNav.TABS_ACTION,
				tabs,
				false,
				GamepadNav.PRIORITY,
				Enum.KeyCode.ButtonL1,
				Enum.KeyCode.ButtonR1
			)
		else
			ContextActionService:UnbindAction(GamepadNav.TABS_ACTION)
		end
	end

	local function bind(want: boolean)
		bindTabs(want)
		if want == bound then
			return
		end
		bound = want
		if want then
			ContextActionService:BindActionAtPriority(
				GamepadNav.ACTION,
				back,
				false,
				GamepadNav.PRIORITY,
				Enum.KeyCode.ButtonB
			)
		else
			ContextActionService:UnbindAction(GamepadNav.ACTION)
		end
	end

	local function selectIn(window: GuiObject)
		if not (on() and onGamepad() and window.Visible) then
			return
		end
		if inside(GuiService.SelectedObject, window) then
			return
		end
		local first = GamepadNav.firstButton(window)
		if first then
			GuiService.SelectedObject = first
		end
	end

	local function confine(window: GuiObject)
		window.SelectionGroup = true
		window.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
		window.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
		window.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
		window.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	end

	local function shown(name: string, window: GuiObject)
		openName = name
		current = window
		bind(on())
		PadMenu.sync() -- (padMenu) the menu guide hides under a window
		if not on() then
			return
		end
		confine(window)
		task.defer(selectIn, window)
		task.delay(GamepadNav.SETTLE, selectIn, window)
	end

	local function hidden(name: string, window: GuiObject)
		if openName == name then
			openName = nil
			current = nil
			bind(false)
			task.defer(PadMenu.sync) -- (padMenu) the menu guide comes back
		end
		if inside(GuiService.SelectedObject, window) then
			GuiService.SelectedObject = nil
		end
	end

	local function refresh()
		if on() then
			playerGui.SelectionImageObject = selectionRing()
		else
			-- the type list calls it never nil; nil gives Roblox's own selection look back
			(playerGui :: any).SelectionImageObject = nil
		end
		bind(on() and openName ~= nil)
		local name = openName
		local window = if name then windows[name] else nil
		if window and on() then
			confine(window)
			selectIn(window)
		end
	end

	for name, window in windows do
		window:GetPropertyChangedSignal("Visible"):Connect(function()
			if window.Visible then
				shown(name, window)
			else
				hidden(name, window)
			end
		end)
		if window.Visible then
			openName = name
			current = window
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GamepadNav.FLAG)
		:Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GamepadNav.TABS_FLAG)
		:Connect(refresh)
	Comfort.onInputChanged(function()
		local name = openName
		local window = if name then windows[name] else nil
		if window then
			selectIn(window)
		end
	end)
	refresh()
	-- (padMenu, issue 3264) the guide under the quick menu and the select button's first pick
	PadMenu.start(playerGui, function(): boolean
		return openName ~= nil
	end)
end

return GamepadNav
