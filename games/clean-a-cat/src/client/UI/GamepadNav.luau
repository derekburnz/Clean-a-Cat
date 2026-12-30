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
--   GamepadNav.focus(button, within)   (padKeep) selects `button` on a gamepad unless the selection is in `within`
--   GamepadNav.release(within)         (padKeep) lets go of a selection inside any of `within`
--
-- (switch padKeep, issue 3294, from the controller run 3259) the selection never dies while a window is open: a
-- button that is destroyed, hidden or left as the window redraws (a Shop tab, the Cats grid, Hire) gives the
-- selection back to the window's first button at once; a pick Roblox refuses ("Cannot set SelectedObject") is passed
-- over for the next; a button that takes no press (Interactable off) is never picked; scroll lists inside a window
-- are not stops of their own, so the stick reaches the buttons in them. The recap card selects Next cat as it opens
-- and lets go as it closes (UI/Recap).
--
-- (switch padLead, issue 5124) when the yellow arrow (UI/GuideArrow) moves onto a button in the open window (Hire, Buy,
-- Use, Claim) the ring goes there, once for each button, so A is always the next step. Never onto a Robux buy, and a
-- player who then moves the ring keeps it where they put it.
--
-- (switch padLost, issue 5130) a window that closes lets go of a selection left on a button that is gone (Hire redraws its
-- list and the window closes by itself), so the menu's guide (UI/PadMenu) comes back.
-- (switch padPopFirst, issue 5131) while a card is up over an open window (UI/RewardPop) the window takes no selection, so
-- A is the card's; after it the ring comes back:
--   GamepadNav.hold(isUp)              isUp(): the card still shows
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GamepadNavViewRules = require(Shared:WaitForChild("GamepadNavViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local GuideArrow = require(script.Parent:WaitForChild("GuideArrow"))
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
GamepadNav.KEEP_FLAG = "padKeep"
GamepadNav.KEEP_EVERY = 0.2 -- seconds: (padKeep) how often an open window's selection is looked at
GamepadNav.LOST_FLAG = "padLost"
GamepadNav.POP_FLAG = "padPopFirst"
GamepadNav.TRIES = 6 -- (padKeep) picks tried before giving up when Roblox refuses one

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

local function keepOn(): boolean
	return LiveFlags.isOn(GamepadNav.KEEP_FLAG)
end

-- (padStart) whether a scroll list in `window` has to move to show `button`
local function far(button: GuiObject, window: GuiObject): boolean
	local function box(o: GuiObject): GamepadNavViewRules.Box
		local at, size = o.AbsolutePosition, o.AbsoluteSize
		return { x = at.X, y = at.Y, w = size.X, h = size.Y }
	end
	local list = button:FindFirstAncestorWhichIsA("ScrollingFrame")
	while list ~= nil and list:IsDescendantOf(window) do
		if GamepadNavViewRules.far(box(button), box(list :: GuiObject)) then
			return true
		end
		list = list:FindFirstAncestorWhichIsA("ScrollingFrame")
	end
	return false
end

-- `skip`: (padKeep) buttons Roblox refused to select a moment ago
function GamepadNav.firstButton(window: GuiObject, skip: { [GuiObject]: boolean }?): GuiObject?
	local found: { GuiObject } = {}
	local boxes: { GamepadNavViewRules.Candidate } = {}
	local safe = LiveFlags.isOn(GamepadNav.SAFE_FLAG)
	local keep = keepOn()
	local start = LiveFlags.isOn(GamepadNavViewRules.START_FLAG)
	for _, item in window:GetDescendants() do
		if item:IsA("GuiButton") then
			local button = item :: GuiButton
			if
				button.Selectable
				and button.Active ~= false
				and button:GetAttribute(GamepadNav.TAB) ~= true
				and showing(button, window)
				and not (
					keep
					and (button.Interactable == false or (skip ~= nil and skip[button] == true))
				)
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
					-- (padStart) not on a tab, a rename or an "i": A there does not get the player on
					aside = start and GamepadNavViewRules.aside(
						button.Name,
						button:FindFirstAncestor("Tabs") ~= nil
					),
					far = start and far(button, window),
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

-- (padKeep) whether `object` can hold the selection inside `window`: still in it, showing and selectable
local function holds(object: GuiObject?, window: GuiObject): boolean
	if object == nil or not inside(object, window) then
		return false
	end
	local held = object :: GuiObject
	return held.Selectable and held.Interactable ~= false and showing(held, window)
end

-- (padKeep) selects the window's first button, passing over any Roblox refuses; true once one holds
local function pickIn(window: GuiObject): boolean
	local skip: { [GuiObject]: boolean } = {}
	for _ = 1, GamepadNav.TRIES do
		local first = GamepadNav.firstButton(window, skip)
		if first == nil then
			return false
		end
		local chosen: GuiObject = first
		local ok = pcall(function()
			GuiService.SelectedObject = chosen
		end)
		if ok and GuiService.SelectedObject == chosen then
			return true
		end
		skip[chosen] = true
	end
	return false
end

local heldBy: (() -> boolean)? = nil -- (padPopFirst) says whether the card over the window still shows

function GamepadNav.hold(isUp: () -> boolean)
	heldBy = isUp
end

local function covered(): boolean
	local isUp = heldBy
	if isUp == nil then
		return false
	end
	if isUp() then
		return LiveFlags.isOn(GamepadNav.POP_FLAG)
	end
	heldBy = nil
	return false
end

local ledTo: string? = nil -- (padLead) the arrow's button the ring went to last in this window, by its full name

-- (padLead) the button in `window` the yellow arrow points at, when the ring may go there
local function leadIn(window: GuiObject): GuiObject?
	if not LiveFlags.isOn(PadMenu.LEAD_FLAG) then
		return nil
	end
	local lit = GuideArrow.pointed()
	if
		lit == nil
		or not lit:IsA("GuiButton")
		or not holds(lit, window)
		or GamepadNav.paid(lit :: GuiButton)
	then
		return nil
	end
	return lit
end

local function onPad(): boolean
	return on() and keepOn() and onGamepad()
end

function GamepadNav.focus(button: GuiObject, within: { GuiObject })
	if not onPad() or not button.Visible then
		return
	end
	local now = GuiService.SelectedObject
	for _, holder in within do
		if now ~= nil and holds(now, holder) then
			return
		end
	end
	pcall(function()
		GuiService.SelectedObject = button
	end)
end

function GamepadNav.release(within: { GuiObject })
	if not keepOn() then
		return
	end
	local now = GuiService.SelectedObject
	for _, holder in within do
		if inside(now, holder) then
			GuiService.SelectedObject = nil
			return
		end
	end
end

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
		if not (on() and onGamepad() and window.Visible) or covered() then
			return
		end
		if keepOn() then
			local led = leadIn(window)
			local kept = holds(GuiService.SelectedObject, window)
			if led and (led:GetFullName() ~= ledTo or not kept) then
				local ok = pcall(function()
					GuiService.SelectedObject = led
				end)
				if ok and GuiService.SelectedObject == led then
					ledTo = led:GetFullName()
					return
				end
			end
			-- padKeep: a selection left on a destroyed, hidden or refused button counts as none
			if not kept then
				pickIn(window)
			end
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

	-- (padStart) Down from a Shop card's "i" goes to that card's own price button, and on card by card from there: Roblox
	-- goes straight down, to an "i" two cards below, past 2x Coins and CatPass. A card is drawn again as its price comes.
	local function downToPrice(window: GuiObject)
		if not LiveFlags.isOn(GamepadNavViewRules.START_FLAG) then
			return
		end
		for _, item in window:GetDescendants() do
			if item.Name == "Info" and item:IsA("GuiButton") then
				local spot = item:FindFirstAncestor("Spot")
				local buy = if spot then spot:FindFirstChild("Buy", true) else nil
				if buy and buy:IsA("GuiButton") then
					(item :: GuiButton).NextSelectionDown = buy :: GuiButton
				end
			end
		end
	end

	local function confine(window: GuiObject)
		downToPrice(window)
		if keepOn() then
			-- padKeep: a scroll list is not a stop of its own, so the stick goes on to the buttons in it (Roblox
			-- still scrolls a selected button into view)
			for _, item in window:GetDescendants() do
				if item:IsA("ScrollingFrame") then
					(item :: ScrollingFrame).Selectable = false
				end
			end
		end
		window.SelectionGroup = true
		window.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
		window.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
		window.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
		window.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	end

	local keeps = 0
	local function shown(name: string, window: GuiObject)
		openName = name
		current = window
		ledTo = nil
		bind(on())
		PadMenu.sync() -- (padMenu) the menu guide hides under a window
		if not on() then
			return
		end
		confine(window)
		task.defer(selectIn, window)
		task.delay(GamepadNav.SETTLE, selectIn, window)
		if keepOn() then
			-- padKeep: while this window stays open its selection is looked at a few times a second, as a redraw
			-- can destroy the selected button without telling (the selection is left on a deleted button)
			-- (issue 4031) one loop per open: the same window opened again inside one wait found the old loop still
			-- going and started another
			keeps += 1
			local own = keeps
			task.spawn(function()
				while current == window and window.Visible and own == keeps do
					task.wait(GamepadNav.KEEP_EVERY)
					if current == window and window.Visible and own == keeps and onPad() then
						confine(window)
						selectIn(window)
					end
				end
			end)
		end
	end

	local function hidden(name: string, window: GuiObject)
		if openName == name then
			openName = nil
			current = nil
			bind(false)
			task.defer(PadMenu.sync) -- (padMenu) the menu guide comes back
		end
		local now = GuiService.SelectedObject
		if
			inside(now, window)
			or (
				now ~= nil
				and LiveFlags.isOn(GamepadNav.LOST_FLAG)
				and not now:IsDescendantOf(playerGui)
			)
		then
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
