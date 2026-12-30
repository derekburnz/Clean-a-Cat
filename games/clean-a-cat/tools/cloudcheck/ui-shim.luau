--!nocheck
--[[
	ui-shim: a screen for the UI gate (uigate.mjs). It sits on world-shim.luau, which already has instances,
	properties, Clone, attributes and the value types, and adds what the UI needs to build and lay out its windows
	in the cloud:
	  - a client: Players.LocalPlayer with a PlayerGui, RunService:IsClient(), GuiService, UserInputService,
	    TextService and a camera whose ViewportSize is the screen being checked;
	  - signals that work (Connect, Once, Wait, Fire), property and attribute changed signals, and a virtual clock:
	    task.wait, task.delay and task.defer queue on it, Heartbeat steps with it, and advance(seconds) runs it;
	  - tweens that jump to their goal at once and fire Completed when their time is up;
	  - Roblox's 2D layout: Size and Position in scale and offset, AnchorPoint, UIScale, UIPadding, UIListLayout,
	    UIGridLayout, UISizeConstraint, UIAspectRatioConstraint, AutomaticSize, ScrollingFrame canvases,
	    ClipsDescendants and TextScaled with UITextSizeConstraint. AbsoluteSize, AbsolutePosition,
	    AbsoluteContentSize, AbsoluteCanvasSize, AbsoluteWindowSize and TextBounds read from it.
	Text is measured with average glyph widths per font, not real font files, so a text size is right to about 10%.

	Called with (worldShim, profile). profile = { width, height, touch, inset }.
]]

local World, profile = ...
-- Roblox draws text bigger when the player picks a larger text size, except TextScaled text and past a
-- UITextSizeConstraint's MaxTextSize. Measured in Studio (issue 4512): it adds these screen px to the drawn size, after
-- any UIScale, whatever the size. It is a sum, not a factor: a 14 px word draws at 28, a 60 px one at 74.
local TEXT_ADDED = { Medium = 0, Large = 4, Larger = 10, Largest = 14 }
local TEXT_ADD = TEXT_ADDED[profile.textSize or "Medium"] or 0
local I = World.internals
local state, methods, InstanceMT, isA = I.state, I.methods, I.InstanceMT, I.isA
local env = I.env
local V = I.values
local Vector2, Color3, Font, Enum = V.Vector2, V.Color3, V.Font, V.Enum

local UIShim = {}
UIShim.forever = {} -- (issue 4031) tweens that repeat for ever and still play, kept while UIShim.leakWhere is on
UIShim.errors = {}
UIShim.warnings = {}

local function note(list, text)
	if #list < 400 then
		table.insert(list, text)
	end
end

------------------------------------------------------------------------------------------------------------------
-- Classes the world shim does not know

local SUPER = I.SUPER
for className, super in
	{
		ScrollingFrame = "GuiObject",
		ViewportFrame = "GuiObject",
		CanvasGroup = "GuiObject",
		VideoFrame = "GuiObject",
		UIListLayout = "UIGridStyleLayout",
		UIGridLayout = "UIGridStyleLayout",
		UIPageLayout = "UIGridStyleLayout",
		UITableLayout = "UIGridStyleLayout",
		UIGridStyleLayout = "UILayout",
		UILayout = "UIComponent",
		UIPadding = "UIComponent",
		UIScale = "UIComponent",
		UIGradient = "UIComponent",
		UIFlexItem = "UIComponent",
		UISizeConstraint = "UIConstraint",
		UIAspectRatioConstraint = "UIConstraint",
		UITextSizeConstraint = "UIConstraint",
		UIConstraint = "UIComponent",
		UIDragDetector = "UIComponent",
		PlayerGui = "BasePlayerGui",
		BasePlayerGui = "Instance",
		Player = "Instance",
		Tween = "TweenBase",
		TweenBase = "Instance",
	}
do
	SUPER[className] = super
end
table.clear(I.isAKnown) -- answers from before these classes were known

------------------------------------------------------------------------------------------------------------------
-- Value types the world shim keeps generic

local UDim = {}
local UDimMT = { __type = "UDim" }
UDimMT.__index = UDimMT
function UDim.new(scale, offset)
	return setmetatable({ Scale = scale or 0, Offset = offset or 0 }, UDimMT)
end
UDimMT.__eq = function(a, b)
	return a.Scale == b.Scale and a.Offset == b.Offset
end
UDimMT.__add = function(a, b)
	return UDim.new(a.Scale + b.Scale, a.Offset + b.Offset)
end
UDimMT.__sub = function(a, b)
	return UDim.new(a.Scale - b.Scale, a.Offset - b.Offset)
end
UDimMT.__unm = function(a)
	return UDim.new(-a.Scale, -a.Offset)
end

local UDim2 = {}
local UDim2MT = { __type = "UDim2" }
local udim2methods = {}
UDim2MT.__index = function(self, key)
	if key == "Width" then
		return rawget(self, "X")
	elseif key == "Height" then
		return rawget(self, "Y")
	end
	return udim2methods[key]
end
function UDim2.new(xs, xo, ys, yo)
	if type(xs) == "table" then
		-- UDim2.new(UDim, UDim)
		return setmetatable({ X = UDim.new(xs.Scale, xs.Offset), Y = UDim.new(xo.Scale, xo.Offset) }, UDim2MT)
	end
	return setmetatable({ X = UDim.new(xs, xo), Y = UDim.new(ys, yo) }, UDim2MT)
end
function UDim2.fromScale(x, y)
	return UDim2.new(x, 0, y, 0)
end
function UDim2.fromOffset(x, y)
	return UDim2.new(0, x, 0, y)
end
function udim2methods.Lerp(a, b, t)
	return UDim2.new(
		a.X.Scale + (b.X.Scale - a.X.Scale) * t,
		a.X.Offset + (b.X.Offset - a.X.Offset) * t,
		a.Y.Scale + (b.Y.Scale - a.Y.Scale) * t,
		a.Y.Offset + (b.Y.Offset - a.Y.Offset) * t
	)
end
UDim2MT.__eq = function(a, b)
	return a.X == b.X and a.Y == b.Y
end
UDim2MT.__add = function(a, b)
	return UDim2.new(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset)
end
UDim2MT.__sub = function(a, b)
	return UDim2.new(a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset, a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset)
end
UDim2MT.__tostring = function(u)
	return string.format("{%g, %g}, {%g, %g}", u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset)
end

local Rect = {}
local RectMT = { __type = "Rect" }
RectMT.__index = function(self, key)
	if key == "Width" then
		return self.Max.X - self.Min.X
	elseif key == "Height" then
		return self.Max.Y - self.Min.Y
	end
	return nil
end
function Rect.new(a, b, c, d)
	if type(a) == "number" then
		return setmetatable({ Min = Vector2.new(a, b), Max = Vector2.new(c, d) }, RectMT)
	end
	return setmetatable({ Min = a or Vector2.zero, Max = b or Vector2.zero }, RectMT)
end

local TweenInfo = {}
function TweenInfo.new(time, style, direction, repeatCount, reverses, delayTime)
	return setmetatable({
		Time = time or 1,
		EasingStyle = style or Enum.EasingStyle.Quad,
		EasingDirection = direction or Enum.EasingDirection.Out,
		RepeatCount = repeatCount or 0,
		Reverses = reverses or false,
		DelayTime = delayTime or 0,
	}, { __type = "TweenInfo" })
end

-- Vector2 extras the world shim leaves out
local V2 = getmetatable(Vector2.new(0, 0))
local v2index = V2.__index
local v2extra = {
	Min = function(a, ...)
		local x, y = a.X, a.Y
		for _, b in { ... } do
			x, y = math.min(x, b.X), math.min(y, b.Y)
		end
		return Vector2.new(x, y)
	end,
	Max = function(a, ...)
		local x, y = a.X, a.Y
		for _, b in { ... } do
			x, y = math.max(x, b.X), math.max(y, b.Y)
		end
		return Vector2.new(x, y)
	end,
	Abs = function(a)
		return Vector2.new(math.abs(a.X), math.abs(a.Y))
	end,
	Floor = function(a)
		return Vector2.new(math.floor(a.X), math.floor(a.Y))
	end,
	Ceil = function(a)
		return Vector2.new(math.ceil(a.X), math.ceil(a.Y))
	end,
	Cross = function(a, b)
		return a.X * b.Y - a.Y * b.X
	end,
	FuzzyEq = function(a, b, eps)
		eps = eps or 1e-5
		return math.abs(a.X - b.X) <= eps and math.abs(a.Y - b.Y) <= eps
	end,
}
V2.__index = function(self, key)
	local extra = v2extra[key]
	if extra then
		return extra
	end
	return v2index(self, key)
end
V2.__unm = function(a)
	return Vector2.new(-a.X, -a.Y)
end
V2.__tostring = function(a)
	return string.format("%g, %g", a.X, a.Y)
end

env.UDim = UDim
env.UDim2 = UDim2
env.Rect = Rect
env.TweenInfo = TweenInfo

------------------------------------------------------------------------------------------------------------------
-- The virtual clock and task

local clock = 0
local queue = {}
local seq = 0
local cancelled = setmetatable({}, { __mode = "k" })
-- (issue 4542, "The work count" at the end of this file) looks at and writes to instances so far, and what one takes on
-- os.clock. Both stay 0 unless a check calls UIShim.countWork: then a step's own clock stands still, as ever.
UIShim.work = 0
UIShim.workSeconds = 0
local BASE_TIME = 1793534400 -- 2026-11-01 12:00 UTC, so dates and day counts are the same every run

local function reportError(err, thread)
	local trace = thread and debug.traceback(thread) or ""
	note(UIShim.errors, tostring(err) .. (if trace ~= "" then "\n" .. trace else ""))
end

local function resume(thread, ...)
	if cancelled[thread] or coroutine.status(thread) ~= "suspended" then
		return
	end
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		reportError(err, thread)
	end
end

local whereMade = nil -- set further down (madeAt), for the leak counts
local function schedule(at, thread, ...)
	seq += 1
	local item = { at = at, seq = seq, thread = thread, args = table.pack(...) }
	if UIShim.leakWhere and whereMade then
		item.where = whereMade()
	end
	table.insert(queue, item)
end

local function threadOf(f)
	if type(f) == "thread" then
		return f
	end
	return coroutine.create(f)
end

local task = {}
function task.spawn(f, ...)
	local thread = threadOf(f)
	resume(thread, ...)
	return thread
end
function task.defer(f, ...)
	local thread = threadOf(f)
	schedule(clock, thread, ...)
	return thread
end
function task.delay(seconds, f, ...)
	local thread = threadOf(f)
	seconds = seconds or 0
	if UIShim.workSeconds > 0 then
		seconds = math.max(seconds, 1 / 60) -- never in the frame that asked, as on Roblox (the work count, issue 4542)
	end
	schedule(clock + seconds, thread, ...)
	return thread
end
function task.wait(seconds)
	seconds = math.max(seconds or 0, 1 / 60)
	if not coroutine.isyieldable() then
		clock += seconds
		return seconds
	end
	local start = clock
	schedule(clock + seconds, coroutine.running())
	coroutine.yield()
	return clock - start
end
function task.cancel(thread)
	if type(thread) == "thread" then
		cancelled[thread] = true
	end
end
function task.synchronize() end
function task.desynchronize() end

env.task = task
env.wait = task.wait
env.delay = function(seconds, f)
	return task.delay(seconds, f)
end
env.spawn = function(f)
	return task.defer(f)
end
env.tick = function()
	return BASE_TIME + clock
end
env.time = function()
	return clock
end
env.elapsedTime = env.time
local realOs = os
env.os = setmetatable({
	time = function(t)
		if t ~= nil then
			return realOs.time(t)
		end
		return math.floor(BASE_TIME + clock)
	end,
	clock = function()
		return clock + UIShim.work * UIShim.workSeconds
	end,
}, { __index = realOs })
env.DateTime = {
	now = function()
		local now = BASE_TIME + clock
		return { UnixTimestamp = math.floor(now), UnixTimestampMillis = math.floor(now * 1000) }
	end,
	fromUnixTimestamp = function(t)
		return { UnixTimestamp = t, UnixTimestampMillis = t * 1000 }
	end,
}
env.warn = function(...)
	local parts = {}
	for index = 1, select("#", ...) do
		parts[index] = tostring(select(index, ...))
	end
	note(UIShim.warnings, table.concat(parts, " "))
end
env.print = function() end
math.randomseed(7)

------------------------------------------------------------------------------------------------------------------
-- Signals

local ConnMT = { __type = "RBXScriptConnection" }
ConnMT.__index = ConnMT
-- (issue 4031) A disconnected connection lets go of its function at once, as on a device, and its signal drops it
-- from its list at the next Connect. It used to stay listed until the signal next fired: on a signal that rarely
-- fires (a window's Visible, a badge's Size) every open left one more behind, each holding its function and
-- everything that function names (the destroyed tab row), and the leak counts read that as the game's leak.
function ConnMT:Disconnect()
	if self.Connected then
		self.Connected = false
		self.fn = nil
		local signal = self.signal
		if signal then
			signal.dead += 1
		end
	end
end

local SignalMT = { __type = "RBXScriptSignal" }
SignalMT.__index = SignalMT
local function newSignal()
	return setmetatable({ handlers = {}, waiting = {}, dead = 0 }, SignalMT)
end
-- (issue 4031, the leak counts at the end of this file) the game line a connection or a waiting thread was made on,
-- two frames deep; only read while UIShim.leakWhere is on
local function madeAt()
	local frames = {}
	for level = 3, 12 do
		local source, line = debug.info(level, "sl")
		if source == nil then
			break
		end
		if not string.find(source, "ui-shim", 1, true) and not string.find(source, "world-shim", 1, true) then
			local file = string.gsub(string.match(source, "([^/]+)$") or source, '%.luau"?%]?$', "")
			table.insert(frames, file .. ":" .. tostring(line))
			if #frames == 2 then
				break
			end
		end
	end
	return table.concat(frames, " < ")
end
whereMade = madeAt
function SignalMT:Connect(fn)
	local conn = setmetatable({ Connected = true, fn = fn, signal = self }, ConnMT)
	if UIShim.leakWhere then
		conn.where = madeAt()
	end
	if self.dead > 0 then
		-- a new list, never an edit of the old one: a fire in progress still walks the list it took
		local live = {}
		for _, other in self.handlers do
			if other.Connected then
				table.insert(live, other)
			end
		end
		self.handlers = live
		self.dead = 0
	end
	table.insert(self.handlers, conn)
	return conn
end
SignalMT.ConnectParallel = SignalMT.Connect
function SignalMT:Once(fn)
	local conn
	conn = self:Connect(function(...)
		conn.Connected = false
		fn(...)
	end)
	return conn
end
function SignalMT:Wait()
	local thread = coroutine.running()
	table.insert(self.waiting, thread)
	return coroutine.yield()
end
local function fire(signal, ...)
	if signal == nil then
		return
	end
	local live = {}
	for _, conn in signal.handlers do
		if conn.Connected then
			table.insert(live, conn)
		end
	end
	signal.handlers = live
	signal.dead = 0
	for _, conn in live do
		if conn.Connected then
			if UIShim.deferSignals then -- (tabWords) as with SignalBehavior Deferred; a scene turns it on
				task.defer(conn.fn, ...)
			else
				task.spawn(conn.fn, ...)
			end
		end
	end
	local waiting = signal.waiting
	signal.waiting = {}
	for _, thread in waiting do
		resume(thread, ...)
	end
end
UIShim.newSignal = newSignal
UIShim.fire = fire

local EVENT_NAMES = {}
for name in I.EVENTS do
	EVENT_NAMES[name] = true
end
for _, name in
	{
		"InputChanged",
		"MouseButton1Up",
		"MouseButton2Click",
		"MouseButton2Down",
		"MouseButton2Up",
		"MouseMoved",
		"MouseWheelForward",
		"MouseWheelBackward",
		"PromptGamePassPurchaseFinished",
		"TouchTap",
		"TouchLongPress",
		"TouchPan",
		"TouchSwipe",
		"TouchStarted",
		"TouchMoved",
		"SelectionGained",
		"SelectionLost",
		"FocusLost",
		"Focused",
		"ReturnPressedFromOnScreenKeyboard",
		"MessageOut",
		"PromptTriggered",
		"PromptTriggerEnded",
		"Triggered", -- a ProximityPrompt's, live so the ring check (ringcheck.luau, issue 3593) can press a stand's prompt
		"TriggerEnded",
		"PromptButtonHoldBegan",
		"PreRender",
		"PostSimulation",
		"LastInputTypeChanged",
		"WindowFocused",
		"WindowFocusReleased",
		"TextBoundsChanged",
		"Idled",
		"OnInvoke",
		"MenuOpened",
		"MenuClosed",
		"DragStart",
		"DragContinue",
		"DragEnd",
		"PageEnter",
		"PageLeave",
		"Stopped",
		"DidLoop",
		"Loaded",
		"Paused",
		"Resumed",
		"GamepadConnected",
		"GamepadDisconnected",
		"JumpRequest",
		"TextBoxFocused",
		"TextBoxFocusReleased",
		"DeviceRotationChanged",
		"PointerAction",
		"ViewportSizeChanged",
	}
do
	EVENT_NAMES[name] = true
end

local eventSignals = setmetatable({}, { __mode = "k" })
local function eventOf(instance, name)
	local map = eventSignals[instance]
	if map == nil then
		map = {}
		eventSignals[instance] = map
	end
	local signal = map[name]
	if signal == nil then
		signal = newSignal()
		map[name] = signal
	end
	return signal
end
UIShim.eventOf = eventOf

local propSignals = setmetatable({}, { __mode = "k" })
local attrSignals = setmetatable({}, { __mode = "k" })
local computedWatch = {} -- instance -> { [prop]: lastValue } for computed props someone listens to

local COMPUTED_PROPS = {
	AbsoluteSize = true,
	AbsolutePosition = true,
	AbsoluteContentSize = true,
	AbsoluteCanvasSize = true,
	AbsoluteWindowSize = true,
	TextBounds = true,
	TextFits = true,
	AbsoluteCellSize = true,
	AbsoluteCellCount = true,
}

function methods.GetPropertyChangedSignal(self, prop)
	local map = propSignals[self]
	if map == nil then
		map = {}
		propSignals[self] = map
	end
	local signal = map[prop]
	if signal == nil then
		signal = newSignal()
		map[prop] = signal
		if COMPUTED_PROPS[prop] then
			local watch = computedWatch[self]
			if watch == nil then
				watch = {}
				computedWatch[self] = watch
			end
			watch[prop] = false -- read on the next settle
		end
	end
	return signal
end
function methods.GetAttributeChangedSignal(self, name)
	local map = attrSignals[self]
	if map == nil then
		map = {}
		attrSignals[self] = map
	end
	local signal = map[name]
	if signal == nil then
		signal = newSignal()
		map[name] = signal
	end
	return signal
end
-- CollectionService's tag signals (the line check, issue 1579: the customers' walk starts from a tag). As in Roblox,
-- Added fires for a tagged instance once it is in the game (tagged while there, or parented in with its tag, alone or
-- under something else), and Removed when its tag comes off or it leaves the game.
local tagAdded, tagRemoved = {}, {}
local function tagSignal(map, tag)
	local signal = map[tag]
	if signal == nil then
		signal = newSignal()
		map[tag] = signal
	end
	return signal
end
local function inGame(instance)
	local node = instance
	while node ~= nil do
		if node == World.game then
			return true
		end
		local s = state[node]
		node = s and s.Parent
	end
	return false
end
local function fireTags(instance, map)
	for tag in state[instance].tags do
		if map[tag] then
			fire(map[tag], instance)
		end
	end
	for _, child in state[instance].children do
		fireTags(child, map)
	end
end
-- `instance` went from parent `old` to `value`: tell the tag signals if that took it into or out of the game
local function tagsMoved(instance, old, value)
	if next(tagAdded) == nil and next(tagRemoved) == nil then
		return
	end
	local was = old ~= nil and inGame(old)
	local is = value ~= nil and inGame(value)
	if was ~= is then
		fireTags(instance, if is then tagAdded else tagRemoved)
	end
end
function methods.GetInstanceAddedSignal(_, tag)
	return tagSignal(tagAdded, tag)
end
function methods.GetInstanceRemovedSignal(_, tag)
	return tagSignal(tagRemoved, tag)
end
local plainAddTag, plainRemoveTag = methods.AddTag, methods.RemoveTag
function methods.AddTag(self, tag, serviceTag)
	local instance, name = self, tag
	if serviceTag ~= nil then
		instance, name = tag, serviceTag
	end
	local had = state[instance].tags[name] == true
	plainAddTag(instance, name)
	if not had and tagAdded[name] and inGame(instance) then
		fire(tagAdded[name], instance)
	end
end
function methods.RemoveTag(self, tag, serviceTag)
	local instance, name = self, tag
	if serviceTag ~= nil then
		instance, name = tag, serviceTag
	end
	local had = state[instance].tags[name] == true
	plainRemoveTag(instance, name)
	if had and tagRemoved[name] and inGame(instance) then
		fire(tagRemoved[name], instance)
	end
end
function methods.SetAttribute(self, name, value)
	local attrs = state[self].attrs
	local old = attrs[name]
	attrs[name] = value
	if old ~= value then
		local map = attrSignals[self]
		if map then
			fire(map[name])
		end
		local events = eventSignals[self]
		if events then
			fire(events.AttributeChanged, name)
		end
	end
end

------------------------------------------------------------------------------------------------------------------
-- Defaults Roblox gives GUI instances

local function enum(t, item)
	return Enum[t][item]
end

local WHITE = Color3.fromRGB(255, 255, 255)
local GUI_DEFAULTS = {
	Size = UDim2.new(0, 100, 0, 100),
	Position = UDim2.new(0, 0, 0, 0),
	AnchorPoint = Vector2.new(0, 0),
	Rotation = 0,
	AutomaticSize = enum("AutomaticSize", "None"),
	BackgroundColor3 = WHITE,
	BorderColor3 = Color3.fromRGB(27, 42, 53),
	BorderSizePixel = 1,
	ClipsDescendants = false,
	Active = false,
	Selectable = false,
	Interactable = true,
	AutoButtonColor = true,
	Modal = false,
	Selected = false,
	SizeConstraint = enum("SizeConstraint", "RelativeXY"),
	TextColor3 = Color3.fromRGB(0, 0, 0),
	TextWrapped = false,
	TextTruncate = enum("TextTruncate", "None"),
	TextXAlignment = enum("TextXAlignment", "Center"),
	TextYAlignment = enum("TextYAlignment", "Center"),
	RichText = false,
	TextStrokeTransparency = 1,
	TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
	LineHeight = 1,
	MaxVisibleGraphemes = -1,
	FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json"),
	PlaceholderText = "",
	PlaceholderColor3 = Color3.fromRGB(178, 178, 178),
	ClearTextOnFocus = true,
	MultiLine = false,
	TextEditable = true,
	ShowNativeInput = true,
	CursorPosition = 1,
	Image = "",
	ImageColor3 = WHITE,
	ImageTransparency = 0,
	ImageRectOffset = Vector2.new(0, 0),
	ImageRectSize = Vector2.new(0, 0),
	ScaleType = enum("ScaleType", "Stretch"),
	SliceCenter = Rect.new(0, 0, 0, 0),
	SliceScale = 1,
	TileSize = UDim2.new(1, 0, 1, 0),
	ResampleMode = enum("ResamplerMode", "Default"),
	CanvasSize = UDim2.new(0, 0, 2, 0),
	CanvasPosition = Vector2.new(0, 0),
	ScrollBarThickness = 12,
	ScrollBarImageColor3 = Color3.fromRGB(0, 0, 0),
	ScrollBarImageTransparency = 0,
	ScrollingDirection = enum("ScrollingDirection", "XY"),
	AutomaticCanvasSize = enum("AutomaticSize", "None"),
	ScrollingEnabled = true,
	ElasticBehavior = enum("ElasticBehavior", "WhenScrollable"),
	VerticalScrollBarInset = enum("ScrollBarInset", "None"),
	HorizontalScrollBarInset = enum("ScrollBarInset", "None"),
	VerticalScrollBarPosition = enum("VerticalScrollBarPosition", "Right"),
	TopImage = "",
	MidImage = "",
	BottomImage = "",
	GroupTransparency = 0,
	GroupColor3 = WHITE,
	Ambient = Color3.fromRGB(200, 200, 200),
	LightColor = Color3.fromRGB(140, 140, 140),
	LightDirection = V.Vector3.new(-1, -1, -1),
	DisplayOrder = 0,
	IgnoreGuiInset = false,
	ResetOnSpawn = true,
	ZIndexBehavior = enum("ZIndexBehavior", "Sibling"),
	ScreenInsets = enum("ScreenInsets", "CoreUISafeInsets"),
	ClipToDeviceSafeArea = true,
	SafeAreaCompatibility = enum("SafeAreaCompatibility", "FullscreenExtension"),
	AlwaysOnTop = false,
	StudsOffset = V.Vector3.new(0, 0, 0),
	ExtentsOffset = V.Vector3.new(0, 0, 0),
	MaxDistance = math.huge,
	LightInfluence = 1,
	Face = enum("NormalId", "Front"),
	SizingMode = enum("SurfaceGuiSizingMode", "FixedSize"),
	CanvasSize2 = nil,
}
local COMPONENT_DEFAULTS = {
	Scale = 1,
	Padding = UDim.new(0, 0),
	SortOrder = enum("SortOrder", "LayoutOrder"),
	HorizontalAlignment = enum("HorizontalAlignment", "Left"),
	VerticalAlignment = enum("VerticalAlignment", "Top"),
	HorizontalFlex = enum("UIFlexAlignment", "None"),
	VerticalFlex = enum("UIFlexAlignment", "None"),
	ItemLineAlignment = enum("ItemLineAlignment", "Automatic"),
	Wraps = false,
	CellSize = UDim2.new(0, 100, 0, 100),
	CellPadding = UDim2.new(0, 5, 0, 5),
	FillDirectionMaxCells = 0,
	StartCorner = enum("StartCorner", "TopLeft"),
	PaddingTop = UDim.new(0, 0),
	PaddingBottom = UDim.new(0, 0),
	PaddingLeft = UDim.new(0, 0),
	PaddingRight = UDim.new(0, 0),
	MinSize = Vector2.new(0, 0),
	MaxSize = Vector2.new(math.huge, math.huge),
	AspectRatio = 1,
	AspectType = enum("AspectType", "FitWithinMaxSize"),
	DominantAxis = enum("DominantAxis", "Width"),
	MaxTextSize = 100,
	MinTextSize = 1,
	Thickness = 1,
	Color = WHITE,
	Transparency = 0,
	ApplyStrokeMode = enum("ApplyStrokeMode", "Contextual"),
	LineJoinMode = enum("LineJoinMode", "Round"),
	CornerRadius = UDim.new(0, 8),
	Offset = Vector2.new(0, 0),
	Rotation = 0,
}

local CLASS_DEFAULTS = {
	UIListLayout = { FillDirection = enum("FillDirection", "Vertical") },
	UIGridLayout = { FillDirection = enum("FillDirection", "Horizontal") },
	UIPageLayout = { FillDirection = enum("FillDirection", "Horizontal") },
	ScrollingFrame = { ClipsDescendants = true, Active = true, Selectable = true },
	CanvasGroup = { ClipsDescendants = true },
	ViewportFrame = { ClipsDescendants = false },
	TextButton = { Active = true, Selectable = true, Text = "Button" },
	ImageButton = { Active = true, Selectable = true },
	TextBox = { Active = true, Selectable = true, Text = "TextBox" },
	TextLabel = { Text = "Label" },
	Camera = {
		FieldOfView = 70,
		CFrame = V.CFrame.new(0, 10, 0),
		CameraType = enum("CameraType", "Custom"),
	},
	UIStroke = { Color = Color3.fromRGB(0, 0, 0) },
}

-- (issue 3999) On a device a picture label reads IsLoaded false until Roblox has fetched and drawn its picture. The
-- gate cannot load pictures, so IsLoaded is not known here (nil) and the game takes every picture as in. A scene that
-- needs the device's order calls UIShim.latePictures(true): from then every picture label reads false until the
-- scene writes its IsLoaded (a silent write, see SILENT below), as if each picture were still coming down.
local picturesLate = false
function UIShim.latePictures(on)
	picturesLate = on == true
end

-- (issue 5166) A label nobody wrote on reads "Label" on a device, a button "Button", a box "TextBox". world-shim's
-- empty Text for every class came first and hid that, so a claimed gift said "Label" on a phone and nothing here.
I.DEFAULTS.Text = nil

local function defaultFor(self, key)
	local className = state[self].ClassName
	if key == "IsLoaded" then
		if picturesLate and (className == "ImageLabel" or className == "ImageButton") then
			return false
		end
		return nil
	end
	local own = CLASS_DEFAULTS[className]
	if own and own[key] ~= nil then
		return own[key]
	end
	if isA(className, "GuiBase2d") then
		return GUI_DEFAULTS[key]
	elseif isA(className, "UIComponent") then
		return COMPONENT_DEFAULTS[key]
	end
	return nil
end

------------------------------------------------------------------------------------------------------------------
-- Layout

-- The layout is incremental: a property change marks the instance and every ancestor (subDirty), and computeAll
-- re-places only what is marked or whose box moved. A full pass per change made the UI's build quadratic.
local layoutDirty = true
-- instance -> true while it or something under it changed since it was last placed. Weak keys (issue 4031): a write
-- to a destroyed instance, as a deferred refit after its window closed makes, marks it here and nothing walks it
-- again, so a plain table kept every such instance for the rest of the run.
local subDirty = setmetatable({}, { __mode = "k" })
local cache = setmetatable({}, { __mode = "k" }) -- GuiObject -> { x, y, w, h, k, clip, ... } in screen pixels
local layoutInfo = setmetatable({}, { __mode = "k" }) -- UILayout -> { w, h, cellW, cellH, count }
local playerGui -- set below
local computeAll -- forward

local function rawProp(self, key)
	local value = state[self].props[key]
	if value == nil then
		value = I.DEFAULTS[key]
		if value == nil then
			value = defaultFor(self, key)
		end
	end
	return value
end

local function childrenOf(self)
	return state[self].children
end

local function classOf(self)
	return state[self].ClassName
end

local function isGuiObject(self)
	return isA(classOf(self), "GuiObject")
end

-- GuiObject children, looking through Folders the way Roblox does
local function guiChildren(self, out)
	out = out or {}
	for _, child in childrenOf(self) do
		local className = classOf(child)
		if isA(className, "GuiObject") then
			table.insert(out, child)
		elseif className == "Folder" then
			guiChildren(child, out)
		end
	end
	return out
end

local function firstChildOf(self, className)
	for _, child in childrenOf(self) do
		if classOf(child) == className then
			return child
		end
	end
	return nil
end

local function uiScaleOf(self)
	local scale = firstChildOf(self, "UIScale")
	if scale then
		local value = rawProp(scale, "Scale")
		if type(value) == "number" and value > 0 then
			return value
		end
	end
	return 1
end

local function layoutOf(self)
	for _, child in childrenOf(self) do
		local className = classOf(child)
		if className == "UIListLayout" or className == "UIGridLayout" or className == "UIPageLayout" or className == "UITableLayout" then
			return child
		end
	end
	return nil
end

local function enumName(value)
	if type(value) == "table" then
		return value.Name
	end
	return tostring(value)
end

local function udim(value, size, k)
	return value.Scale * size + value.Offset * k
end

local function padding(self, w, h, k)
	local pad = firstChildOf(self, "UIPadding")
	if not pad then
		return 0, 0, 0, 0
	end
	return udim(rawProp(pad, "PaddingLeft"), w, k),
		udim(rawProp(pad, "PaddingRight"), w, k),
		udim(rawProp(pad, "PaddingTop"), h, k),
		udim(rawProp(pad, "PaddingBottom"), h, k)
end

local function applyConstraints(self, w, h, k)
	for _, child in childrenOf(self) do
		local className = classOf(child)
		if className == "UISizeConstraint" then
			local minS, maxS = rawProp(child, "MinSize"), rawProp(child, "MaxSize")
			w = math.clamp(w, minS.X * k, math.max(minS.X * k, maxS.X * k))
			h = math.clamp(h, minS.Y * k, math.max(minS.Y * k, maxS.Y * k))
		end
	end
	for _, child in childrenOf(self) do
		if classOf(child) == "UIAspectRatioConstraint" then
			local ratio = rawProp(child, "AspectRatio")
			if ratio and ratio > 0 then
				local aspectType = enumName(rawProp(child, "AspectType"))
				local dominant = enumName(rawProp(child, "DominantAxis"))
				if aspectType == "ScaleWithParentSize" then
					if dominant == "Height" then
						w = h * ratio
					else
						h = w / ratio
					end
				elseif h > 0 and w / h > ratio then
					w = h * ratio
				else
					h = w / ratio
				end
			end
		end
	end
	return w, h
end

-- Text: average glyph widths in ems per font family, emoji wider. FredokaOne, the game's own font, uses its real
-- advance widths for printable ASCII instead (read from the Fredoka One font file, Google Fonts v15): an average
-- under-measured "Uncommon" by a fifth and the gate passed a label that read "Uncom..." on an iPhone 14 (#262).
local FREDOKA_ONE = { -- ems, character codes 32 (space) to 126 (~)
	0.253, 0.267, 0.429, 0.749, 0.475, 0.838, 0.748, 0.208, 0.384, 0.384, 0.503, 0.527, 0.238, 0.433, 0.237, 0.526,
	0.608, 0.407, 0.609, 0.608, 0.592, 0.53, 0.56, 0.561, 0.582, 0.56, 0.238, 0.237, 0.627, 0.478, 0.627, 0.512,
	0.908, 0.765, 0.646, 0.679, 0.704, 0.638, 0.637, 0.714, 0.699, 0.257, 0.549, 0.639, 0.587, 0.87, 0.72, 0.775,
	0.632, 0.83, 0.631, 0.583, 0.731, 0.726, 0.783, 0.999, 0.741, 0.686, 0.643, 0.348, 0.528, 0.348, 0.526, 0.826,
	0.482, 0.596, 0.592, 0.517, 0.598, 0.573, 0.45, 0.585, 0.605, 0.255, 0.252, 0.536, 0.327, 0.851, 0.606, 0.6,
	0.582, 0.582, 0.457, 0.489, 0.449, 0.606, 0.638, 0.793, 0.567, 0.604, 0.586, 0.381, 0.217, 0.381, 0.651,
}
local NUNITO_BOLD = { -- ems, character codes 32 to 126: Nunito Bold, Google Fonts (the body font, UI/Kit.BODY_FACE)
	0.271, 0.248, 0.448, 0.6, 0.6, 0.945, 0.726, 0.243, 0.358, 0.358, 0.453, 0.6, 0.248, 0.434, 0.248, 0.313,
	0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.248, 0.248, 0.6, 0.6, 0.6, 0.459,
	0.95, 0.744, 0.688, 0.68, 0.762, 0.597, 0.562, 0.736, 0.773, 0.282, 0.354, 0.665, 0.562, 0.868, 0.748, 0.785,
	0.652, 0.785, 0.686, 0.631, 0.621, 0.738, 0.713, 1.113, 0.672, 0.618, 0.605, 0.354, 0.313, 0.354, 0.6, 0.5,
	0.377, 0.547, 0.6, 0.472, 0.6, 0.542, 0.364, 0.604, 0.585, 0.255, 0.259, 0.536, 0.319, 0.877, 0.585, 0.576,
	0.6, 0.6, 0.392, 0.488, 0.384, 0.579, 0.527, 0.853, 0.546, 0.526, 0.474, 0.391, 0.288, 0.391, 0.6,
}
-- a family's entry is its average width in ems, or { avg, ascii } with real widths for codes 32 to 126
local GLYPH = {
	FredokaOne = { avg = 0.62, ascii = FREDOKA_ONE },
	Nunito = { avg = 0.6, ascii = NUNITO_BOLD },
	SourceSansPro = 0.48,
	GothamSSm = 0.58,
	Montserrat = 0.58,
	Arial = 0.5,
	BuilderSans = 0.5,
}
-- (issue 4861) The game's two fonts as Roblox draws them, for TextScaled labels: a TextSize is the height of the font's
-- whole line, not its em, and each letter is rounded to whole pixels. They give the widths measured in Studio (issues
-- 4512 and 4861: four lines of words at 12 to 60 px) to within about 1%. The table above, used for every other label
-- and for GetTextSize, is about 15% wider for FredokaOne and 30% for Nunito.
local DRAWN = {
	FredokaOne = { avg = 0.62, ascii = FREDOKA_ONE, share = 0.82, each = 0.5 },
	Nunito = { avg = 0.6, ascii = NUNITO_BOLD, share = 0.735, each = 0.4 },
}
local function familyName(self)
	local face = rawProp(self, "FontFace")
	local family = face and face.Family or ""
	return string.match(family, "families/([%w]+)%.json") or string.match(tostring(family), "Enum%.Font%.(%w+)") or tostring(family)
end
UIShim.familyName = familyName

local function plainText(self)
	local text = rawProp(self, "Text") or ""
	if text == "" and classOf(self) == "TextBox" then
		text = rawProp(self, "PlaceholderText") or ""
	end
	if rawProp(self, "RichText") then
		text = string.gsub(text, "<[^>]->", "")
		text = string.gsub(text, "&lt;", "<")
		text = string.gsub(text, "&gt;", ">")
		text = string.gsub(text, "&amp;", "&")
	end
	return text
end
UIShim.plainText = plainText

-- `font`: a GLYPH entry, an average width in ems or { avg, ascii }
local function lineWidth(line, size, font)
	local em = if type(font) == "table" then font.avg else font
	local advance = if type(font) == "table" then font.ascii else nil
	local width = 0
	for _, code in utf8.codes(line) do
		if advance and code >= 32 and code <= 126 then
			width += advance[code - 31]
		elseif code >= 0x1F000 then
			width += 1.15 -- emoji
		elseif (code >= 0x2600 and code <= 0x27BF) or (code >= 0x2B00 and code <= 0x2BFF) then
			width += 0.95 -- symbols such as a star or a heart
		elseif code == 0xFE0F or code == 0x200D then
			width += 0
		elseif code == 32 then
			width += 0.28
		elseif code >= 65 and code <= 90 then
			width += em * 1.18
		elseif code == 105 or code == 108 or code == 49 or code == 46 or code == 44 or code == 39 or code == 33 then
			width += em * 0.55
		else
			width += em
		end
	end
	if type(font) == "table" and font.share then
		return width * font.share * size + font.each * #(string.gsub(line, "%s", ""))
	end
	return width * size
end

-- the lines a text breaks into at `size` within `maxWidth` (nil: no wrapping), and the widest line
-- the line count, the widest line's width and the lines themselves (the pictures draw wrapped text line by line)
local function wrapText(text, size, em, maxWidth)
	local lines, widest = 0, 0
	local rows = {}
	for paragraph in string.gmatch(text .. "\n", "(.-)\n") do
		if maxWidth == nil then
			lines += 1
			widest = math.max(widest, lineWidth(paragraph, size, em))
			table.insert(rows, paragraph)
		else
			local current = ""
			for word in string.gmatch(paragraph, "%S+") do
				local candidate = if current == "" then word else current .. " " .. word
				if lineWidth(candidate, size, em) <= maxWidth or current == "" then
					current = candidate
				else
					lines += 1
					widest = math.max(widest, lineWidth(current, size, em))
					table.insert(rows, current)
					current = word
				end
			end
			lines += 1
			widest = math.max(widest, lineWidth(current, size, em))
			table.insert(rows, current)
		end
	end
	return lines, widest, rows
end

local function glyphsOf(self)
	local family = familyName(self)
	return rawProp(self, "TextScaled") and DRAWN[family] or GLYPH[family] or 0.5
end

local function textConstraint(self)
	return firstChildOf(self, "UITextSizeConstraint")
end

-- the size text renders at, in screen pixels, in a box of w x h (screen pixels) under scale k
local function renderedTextSize(self, w, h, k)
	local text = plainText(self)
	local em = glyphsOf(self)
	local constraint = textConstraint(self)
	if rawProp(self, "TextScaled") then
		-- TextScaled sizes the text to the box as drawn on screen, and a UITextSizeConstraint's sizes are screen
		-- pixels too: a UIScale over the label does not scale them. A MinTextSize of 19 under a 0.75 scale draws
		-- 19 px text, not 14.25 (an iPhone 14 showed "Uncomm..." in an 87 px box, #262)
		local maxSize = 100
		local minSize = 1
		if constraint then
			maxSize = math.min(maxSize, rawProp(constraint, "MaxTextSize") or 100)
			minSize = rawProp(constraint, "MinTextSize") or 1
		end
		if text == "" then
			return maxSize
		end
		local wrap = rawProp(self, "TextWrapped")
		local lo, hi = 1, math.max(1, math.floor(maxSize))
		local best = 1
		while lo <= hi do
			local mid = math.floor((lo + hi) / 2)
			local lines, widest = wrapText(text, mid, em, if wrap then w else nil)
			if widest <= w + 0.5 and lines * mid * (rawProp(self, "LineHeight") or 1) <= h + 0.5 then
				best = mid
				lo = mid + 1
			else
				hi = mid - 1
			end
		end
		return math.max(best, minSize)
	end
	local size = (rawProp(self, "TextSize") or 14) * k + TEXT_ADD
	if constraint then
		-- screen px here too: a floor of 19 under a 0.7 scale draws 19, not 13.3 (measured in Studio, issue 4512). The
		-- floor holds the grown size and does not grow itself.
		local least = rawProp(constraint, "MinTextSize") or 1
		size = math.clamp(size, least, math.max(least, rawProp(constraint, "MaxTextSize") or 100))
	end
	-- text draws at whole pixel sizes, so under a UIScale a row's width does not shrink smoothly with the scale. Code
	-- that resizes from its own width can then flip between two sizes every frame (rows that shake)
	-- and the jitter check catches that only if the shim snaps too.
	-- The second value is the size before that snap: a high-density phone draws 19 * 0.75 = 14.25 px text at
	-- 14.25, so a label 0.25 px from fitting is cut off there (#262).
	return math.max(1, math.floor(size + 0.5)), size
end

local function textExtent(self, size, maxWidth)
	local text = plainText(self)
	if text == "" then
		return 0, 0
	end
	local em = glyphsOf(self)
	local lines, widest, rows = wrapText(text, size, em, maxWidth)
	return widest, lines * size * (rawProp(self, "LineHeight") or 1), rows
end

local function isTextObject(self)
	local className = classOf(self)
	return className == "TextLabel" or className == "TextButton" or className == "TextBox"
end

local function autoAxes(self, prop)
	local name = enumName(rawProp(self, prop or "AutomaticSize"))
	return name == "X" or name == "XY", name == "Y" or name == "XY"
end

local measure -- forward
local arrange -- forward

-- what the children (and text) need, in screen pixels, for a box of aw x ah under scale kk, padding included
local function contentExtent(self, aw, ah, kk)
	local pl, pr, pt, pb = padding(self, aw, ah, kk)
	local iw, ih = math.max(0, aw - pl - pr), math.max(0, ah - pt - pb)
	local ex, ey = 0, 0
	if isTextObject(self) then
		local size = renderedTextSize(self, iw, ih, kk)
		local autoX = autoAxes(self)
		local tw, th = textExtent(self, size, if rawProp(self, "TextWrapped") and not autoX then iw else nil)
		ex, ey = math.max(ex, tw), math.max(ey, th)
	end
	local layout = layoutOf(self)
	if layout then
		local _, cw, ch = arrange(self, layout, iw, ih, kk)
		ex, ey = math.max(ex, cw), math.max(ey, ch)
	else
		for _, child in guiChildren(self) do
			if rawProp(child, "Visible") ~= false then
				local cw, ch = measure(child, iw, ih, kk)
				local pos, ap = rawProp(child, "Position"), rawProp(child, "AnchorPoint")
				local right = udim(pos.X, iw, kk) - ap.X * cw + cw
				local bottom = udim(pos.Y, ih, kk) - ap.Y * ch + ch
				ex, ey = math.max(ex, right), math.max(ey, bottom)
			end
		end
	end
	return ex + pl + pr, ey + pt + pb
end

-- a GuiObject's size in screen pixels inside a parent content box of pw x ph under scale k; also the scale its
-- children see (k times its own UIScale)
function measure(self, pw, ph, k, depth)
	depth = (depth or 0) + 1
	local size = rawProp(self, "Size")
	local constraintMode = enumName(rawProp(self, "SizeConstraint"))
	local refW, refH = pw, ph
	if constraintMode == "RelativeXX" then
		refH = pw
	elseif constraintMode == "RelativeYY" then
		refW = ph
	end
	local w = udim(size.X, refW, k)
	local h = udim(size.Y, refH, k)
	w, h = applyConstraints(self, w, h, k)
	local u = uiScaleOf(self)
	local kk = k * u
	local autoX, autoY = autoAxes(self)
	if (autoX or autoY) and depth < 40 then
		local cw, ch = contentExtent(self, w * u, h * u, kk)
		if autoX then
			w = math.max(w, cw / u)
		end
		if autoY then
			h = math.max(h, ch / u)
		end
		w, h = applyConstraints(self, w, h, k)
	end
	return math.max(0, w * u), math.max(0, h * u), kk
end

local function sortedLayoutChildren(self, layout)
	local list = {}
	local index = {}
	for i, child in guiChildren(self) do
		if rawProp(child, "Visible") ~= false then
			table.insert(list, child)
			index[child] = i
		end
	end
	local byName = enumName(rawProp(layout, "SortOrder")) == "Name"
	table.sort(list, function(a, b)
		if byName then
			local na, nb = state[a].Name, state[b].Name
			if na ~= nb then
				return na < nb
			end
		else
			local la, lb = rawProp(a, "LayoutOrder") or 0, rawProp(b, "LayoutOrder") or 0
			if la ~= lb then
				return la < lb
			end
		end
		return index[a] < index[b]
	end)
	return list
end

-- places a layout's children in a content box of iw x ih: { [child] = { x, y, w, h, k } } relative to the box,
-- and the content size
function arrange(self, layout, iw, ih, kk)
	local placed = {}
	local children = sortedLayoutChildren(self, layout)
	local className = classOf(layout)
	local hAlign = enumName(rawProp(layout, "HorizontalAlignment"))
	local vAlign = enumName(rawProp(layout, "VerticalAlignment"))
	local horizontal = enumName(rawProp(layout, "FillDirection")) == "Horizontal"
	if className == "UIGridLayout" then
		local cell, gap = rawProp(layout, "CellSize"), rawProp(layout, "CellPadding")
		local cw, ch = udim(cell.X, iw, kk), udim(cell.Y, ih, kk)
		local gx, gy = udim(gap.X, iw, kk), udim(gap.Y, ih, kk)
		local maxCells = rawProp(layout, "FillDirectionMaxCells") or 0
		local perLine
		if horizontal then
			perLine = math.max(1, math.floor((iw + gx + 0.01) / math.max(1, cw + gx)))
		else
			perLine = math.max(1, math.floor((ih + gy + 0.01) / math.max(1, ch + gy)))
		end
		if maxCells > 0 then
			perLine = math.min(perLine, maxCells)
		end
		local n = #children
		local lines = math.ceil(n / perLine)
		local across = math.min(n, perLine)
		local contentW, contentH
		if horizontal then
			contentW = across * cw + math.max(0, across - 1) * gx
			contentH = lines * ch + math.max(0, lines - 1) * gy
		else
			contentW = lines * cw + math.max(0, lines - 1) * gx
			contentH = across * ch + math.max(0, across - 1) * gy
		end
		local ox = if hAlign == "Center" then (iw - contentW) / 2 elseif hAlign == "Right" then iw - contentW else 0
		local oy = if vAlign == "Center" then (ih - contentH) / 2 elseif vAlign == "Bottom" then ih - contentH else 0
		for i, child in children do
			local a, b = (i - 1) % perLine, math.floor((i - 1) / perLine)
			local col, row = if horizontal then a else b, if horizontal then b else a
			placed[child] = { x = ox + col * (cw + gx), y = oy + row * (ch + gy), w = cw, h = ch, k = kk * uiScaleOf(child) }
		end
		layoutInfo[layout] = { w = contentW, h = contentH, cellW = cw, cellH = ch, count = n, perLine = perLine }
		return placed, contentW, contentH
	end
	-- UIListLayout (and page or table layouts, read as a list)
	local gapUDim = rawProp(layout, "Padding") or UDim.new(0, 0)
	local gap = udim(gapUDim, if horizontal then iw else ih, kk)
	local wraps = rawProp(layout, "Wraps") == true
	local sizes = {}
	for _, child in children do
		local w, h, ck = measure(child, iw, ih, kk)
		sizes[child] = { w = w, h = h, k = ck }
	end
	-- lines (one unless Wraps)
	local lineList = { { items = {}, main = 0, cross = 0 } }
	for _, child in children do
		local s = sizes[child]
		local main, cross = if horizontal then s.w else s.h, if horizontal then s.h else s.w
		local line = lineList[#lineList]
		local limit = if horizontal then iw else ih
		if wraps and #line.items > 0 and line.main + gap + main > limit + 0.5 then
			line = { items = {}, main = 0, cross = 0 }
			table.insert(lineList, line)
		end
		if #line.items > 0 then
			line.main += gap
		end
		table.insert(line.items, child)
		line.main += main
		line.cross = math.max(line.cross, cross)
	end
	local contentMain, contentCross = 0, 0
	for i, line in lineList do
		contentMain = math.max(contentMain, line.main)
		contentCross += line.cross + (if i > 1 then gap else 0)
	end
	local crossCursor = 0
	if horizontal then
		crossCursor = if vAlign == "Center" then (ih - contentCross) / 2 elseif vAlign == "Bottom" then ih - contentCross else 0
	else
		crossCursor = if hAlign == "Center" then (iw - contentCross) / 2 elseif hAlign == "Right" then iw - contentCross else 0
	end
	for _, line in lineList do
		local cursor
		if horizontal then
			cursor = if hAlign == "Center" then (iw - line.main) / 2 elseif hAlign == "Right" then iw - line.main else 0
		else
			cursor = if vAlign == "Center" then (ih - line.main) / 2 elseif vAlign == "Bottom" then ih - line.main else 0
		end
		for _, child in line.items do
			local s = sizes[child]
			local x, y
			if horizontal then
				x = cursor
				local free = (if #lineList == 1 then ih else line.cross) - s.h
				y = crossCursor + (if vAlign == "Center" then free / 2 elseif vAlign == "Bottom" then free else 0)
				if #lineList == 1 then
					y = if vAlign == "Center" then (ih - s.h) / 2 elseif vAlign == "Bottom" then ih - s.h else 0
				end
				cursor += s.w + gap
			else
				y = cursor
				x = if hAlign == "Center" then (iw - s.w) / 2 elseif hAlign == "Right" then iw - s.w else 0
				if #lineList > 1 then
					x = crossCursor
				end
				cursor += s.h + gap
			end
			placed[child] = { x = x, y = y, w = s.w, h = s.h, k = s.k }
		end
		crossCursor += line.cross + gap
	end
	local cw, ch = if horizontal then contentMain else contentCross, if horizontal then contentCross else contentMain
	layoutInfo[layout] = { w = cw, h = ch }
	return placed, cw, ch
end

local function intersect(a, b)
	if a == nil then
		return b
	end
	if b == nil then
		return a
	end
	return { math.max(a[1], b[1]), math.max(a[2], b[2]), math.min(a[3], b[3]), math.min(a[4], b[4]) }
end

local place -- forward
local function placeChildren(self, x, y, aw, ah, kk, clip, inScroll, gui)
	local className = classOf(self)
	local childClip = clip
	if className == "ScrollingFrame" or rawProp(self, "ClipsDescendants") == true then
		childClip = intersect(clip, { x, y, x + aw, y + ah })
	end
	local originX, originY, boxW, boxH = x, y, aw, ah
	local scroll = inScroll
	if className == "ScrollingFrame" then
		scroll = true
		local canvas = rawProp(self, "CanvasSize")
		local cw, ch = udim(canvas.X, aw, kk), udim(canvas.Y, ah, kk)
		local autoX, autoY = autoAxes(self, "AutomaticCanvasSize")
		if autoX or autoY then
			-- children measure against the canvas, which is never smaller than the window
			local ew, eh =
				contentExtent(self, if autoX then 0 else math.max(cw, aw), if autoY then 0 else math.max(ch, ah), kk)
			if autoX then
				cw = math.max(cw, ew)
			end
			if autoY then
				ch = math.max(ch, eh)
			end
		end
		local bar = (rawProp(self, "ScrollBarThickness") or 12) * kk
		local direction = enumName(rawProp(self, "ScrollingDirection"))
		local windowW, windowH = aw, ah
		if ch > ah + 0.5 and direction ~= "X" then
			windowW = aw - bar
			-- the rows are laid out in the window left beside the bar, so the canvas is measured at that width
			-- too (a grid one column narrower there is a row taller)
			if autoY and not autoX then
				local _, eh = contentExtent(self, windowW, 0, kk)
				ch = math.max(ch, eh)
			end
		end
		if cw > aw + 0.5 and direction ~= "Y" then
			windowH = ah - bar
		end
		-- AbsoluteCanvasSize is at least AbsoluteWindowSize: a CanvasSize of 0 still lets a row fill the width
		cw, ch = math.max(cw, windowW), math.max(ch, windowH)
		local canvasPos = rawProp(self, "CanvasPosition") or Vector2.zero
		local maxX, maxY = math.max(0, cw - windowW), math.max(0, ch - windowH)
		-- CanvasPosition is in the frame's own unscaled pixels, like CanvasSize's offset: Roblox applies the ancestors'
		-- UIScale to it, so the UI divides AbsoluteCanvasSize by that scale before it sets one (UpgradeShop._scrollTo).
		-- Subtracting it unscaled put a long scroll a few px off on the laptop size.
		-- UIShim.canvasInScreenPx: it is screen px instead, so a page that grows under it (a window's pop) drifts, as the
		-- Studio look of issue 4752 saw. A check turns it on to prove a scroll ends where it should whichever it is.
		local unit = if UIShim.canvasInScreenPx then 1 else kk
		local sx = math.clamp(canvasPos.X * unit, 0, maxX)
		local sy = math.clamp(canvasPos.Y * unit, 0, maxY)
		local entry = cache[self]
		entry.canvasW, entry.canvasH, entry.windowW, entry.windowH = cw, ch, windowW, windowH
		originX, originY, boxW, boxH = x - sx, y - sy, cw, ch
	end
	local pl, pr, pt, pb = padding(self, boxW, boxH, kk)
	local cx, cy = originX + pl, originY + pt
	local iw, ih = math.max(0, boxW - pl - pr), math.max(0, boxH - pt - pb)
	local layout = layoutOf(self)
	if layout then
		local placed = arrange(self, layout, iw, ih, kk)
		for child, p in placed do
			place(child, cx + p.x, cy + p.y, p.w, p.h, p.k, childClip, scroll, gui)
		end
		-- hidden children still get a box so AbsoluteSize reads something
		for _, child in guiChildren(self) do
			if placed[child] == nil then
				local w, h, ck = measure(child, iw, ih, kk)
				place(child, cx, cy, w, h, ck, childClip, scroll, gui)
			end
		end
	else
		for _, child in guiChildren(self) do
			local w, h, ck = measure(child, iw, ih, kk)
			local pos, ap = rawProp(child, "Position"), rawProp(child, "AnchorPoint")
			local px = cx + udim(pos.X, iw, kk) - ap.X * w
			local py = cy + udim(pos.Y, ih, kk) - ap.Y * h
			place(child, px, py, w, h, ck, childClip, scroll, gui)
		end
	end
end

local function sameClip(a, b)
	if a == b then
		return true
	end
	if a == nil or b == nil then
		return false
	end
	return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and a[4] == b[4]
end

function place(self, x, y, aw, ah, kk, clip, inScroll, gui)
	local old = cache[self]
	if
		old ~= nil
		and not subDirty[self]
		and old.x == x
		and old.y == y
		and old.w == aw
		and old.h == ah
		and old.k == kk
		and old.scroll == inScroll
		and old.gui == gui
		and sameClip(old.clip, clip)
	then
		return -- nothing under it changed and its box is where it was
	end
	subDirty[self] = nil
	cache[self] = { x = x, y = y, w = aw, h = ah, k = kk, clip = clip, scroll = inScroll, gui = gui }
	placeChildren(self, x, y, aw, ah, kk, clip, inScroll, gui)
end

local INSET = profile.inset or 58
-- (issue 2275) a notch phone held sideways keeps a strip at each side out of its safe area (sideInset px, the notch
-- side and its twin): every ScreenGui but one with ScreenInsets None is laid out between them. 0 on other sizes.
local SIDE = profile.sideInset or 0

local function screenRect(gui)
	if enumName(rawProp(gui, "ScreenInsets")) == "None" then
		return 0, 0, profile.width, profile.height
	end
	if rawProp(gui, "IgnoreGuiInset") == true or enumName(rawProp(gui, "ScreenInsets")) == "DeviceSafeInsets" then
		return SIDE, 0, profile.width - 2 * SIDE, profile.height
	end
	return SIDE, INSET, profile.width - 2 * SIDE, profile.height - INSET
end

local function layoutScreenGui(gui)
	local x, y, w, h = screenRect(gui)
	local k = uiScaleOf(gui)
	if cache[gui] ~= nil and not subDirty[gui] then
		return
	end
	subDirty[gui] = nil
	cache[gui] = { x = x, y = y, w = w, h = h, k = k, gui = gui }
	for _, child in guiChildren(gui) do
		local cw, ch, ck = measure(child, w, h, k)
		local pos, ap = rawProp(child, "Position"), rawProp(child, "AnchorPoint")
		place(child, x + udim(pos.X, w, k) - ap.X * cw, y + udim(pos.Y, h, k) - ap.Y * ch, cw, ch, ck, nil, false, gui)
	end
end

-- BillboardGui and SurfaceGui: a canvas of their own size, so code that reads AbsoluteSize there gets numbers
local function layoutWorldGui(gui)
	local size = rawProp(gui, "Size") or UDim2.new(0, 200, 0, 50)
	local w, h = math.max(1, size.X.Offset), math.max(1, size.Y.Offset)
	if classOf(gui) == "SurfaceGui" then
		-- a scene can give the face's real size as a FixedSize CanvasSize (the Thank You board, 486 x 333)
		local canvas = rawProp(gui, "CanvasSize")
		w, h = 800, 600
		local cw = if canvas ~= nil then (canvas :: any).X else nil
		local ch = if canvas ~= nil then (canvas :: any).Y else nil
		if type(cw) == "number" and type(ch) == "number" and cw > 0 and ch > 0 then
			w, h = cw, ch
		end
	end
	if cache[gui] ~= nil and not subDirty[gui] then
		return
	end
	subDirty[gui] = nil
	cache[gui] = { x = 0, y = 0, w = w, h = h, k = 1, gui = gui, world = true }
	placeChildren(gui, 0, 0, w, h, 1, nil, false, gui)
	for _, child in guiChildren(gui) do
		cache[child].world = true
	end
end

local function walkGuis(root, out)
	for _, child in childrenOf(root) do
		if I.LAYERS[classOf(child)] then
			table.insert(out, child)
		end
		walkGuis(child, out)
	end
	return out
end

-- (issue 5075) The list is kept until a layer can have come, gone or moved. A close step reads sizes between writes, up
-- to 1,800 layouts a scene, and walking every piece for this list each time was up to two thirds of the UI gate's time.
local layers, layersAt = {}, -1

function computeAll()
	if not layoutDirty or UIShim.headless then -- headless: server-shim.luau, where nobody looks at a screen
		return
	end
	layoutDirty = false
	-- the client's screens and the world's billboards (not ReplicatedStorage's 464 asset models)
	if layersAt ~= I.layerVersion() then
		layersAt = I.layerVersion()
		layers = walkGuis(playerGui, {})
		walkGuis(World.service("Workspace"), layers)
	end
	for _, gui in layers do
		if classOf(gui) == "ScreenGui" then
			layoutScreenGui(gui)
		else
			layoutWorldGui(gui)
		end
	end
end

local function boxOf(self)
	computeAll()
	local entry = cache[self]
	if entry == nil then
		-- not under any LayerCollector: lay it out on its own against the screen
		local w, h, k = measure(self, profile.width, profile.height, 1)
		entry = { x = 0, y = 0, w = w, h = h, k = k }
	end
	return entry
end
UIShim.boxOf = boxOf

local function computed(self, key)
	local className = classOf(self)
	if key == "AbsoluteSize" or key == "AbsolutePosition" then
		if not (isA(className, "GuiBase2d")) then
			return nil
		end
		local box = boxOf(self)
		if key == "AbsoluteSize" then
			return Vector2.new(box.w, box.h)
		end
		-- GUI space starts under the top bar inset, as in Roblox
		return Vector2.new(box.x, box.y - INSET)
	elseif key == "AbsoluteRotation" then
		return 0
	elseif key == "AbsoluteContentSize" then
		if not isA(className, "UILayout") then
			return nil
		end
		computeAll()
		local info = layoutInfo[self]
		return if info then Vector2.new(info.w, info.h) else Vector2.zero
	elseif key == "AbsoluteCellSize" then
		computeAll()
		local info = layoutInfo[self]
		return if info and info.cellW then Vector2.new(info.cellW, info.cellH) else Vector2.zero
	elseif key == "AbsoluteCellCount" then
		computeAll()
		local info = layoutInfo[self]
		return if info and info.perLine then Vector2.new(info.perLine, math.ceil(info.count / info.perLine)) else Vector2.zero
	elseif key == "AbsoluteCanvasSize" or key == "AbsoluteWindowSize" then
		if className ~= "ScrollingFrame" then
			return nil
		end
		local box = boxOf(self)
		if key == "AbsoluteCanvasSize" then
			return Vector2.new(box.canvasW or box.w, box.canvasH or box.h)
		end
		return Vector2.new(box.windowW or box.w, box.windowH or box.h)
	elseif key == "TextBounds" or key == "TextFits" then
		if not isTextObject(self) then
			return nil
		end
		local box = boxOf(self)
		local pl, pr, pt, pb = padding(self, box.w, box.h, box.k)
		local iw, ih = math.max(0, box.w - pl - pr), math.max(0, box.h - pt - pb)
		local size = renderedTextSize(self, iw, ih, box.k)
		local tw, th = textExtent(self, size, if rawProp(self, "TextWrapped") then iw else nil)
		if key == "TextBounds" then
			local truncate = enumName(rawProp(self, "TextTruncate"))
			if truncate ~= nil and truncate ~= "None" then
				-- Roblox draws only the lines that fit and ends the last with "...", so the drawn words stop
				-- inside the box (at least one line)
				local lineH = size * (rawProp(self, "LineHeight") or 1)
				th = math.min(th, math.max(lineH, math.floor((ih + 0.5) / lineH) * lineH))
				tw = math.min(tw, iw)
			end
			return Vector2.new(tw, th)
		end
		return tw <= iw + 0.5 and th <= ih + 0.5
	end
	return nil
end

------------------------------------------------------------------------------------------------------------------
-- Instance access: computed props, events, defaults, change signals

local GENERIC_EVENTS = {
	Changed = true,
	ChildAdded = true,
	ChildRemoved = true,
	DescendantAdded = true,
	DescendantRemoving = true,
	AncestryChanged = true,
	Destroying = true,
	AttributeChanged = true,
}
local classMethod -- set with the client methods below

local worldIndex = InstanceMT.__index
local worldNewIndex = InstanceMT.__newindex

InstanceMT.__index = function(self, key)
	if COMPUTED_PROPS[key] or key == "AbsoluteRotation" then
		local value = computed(self, key)
		if value ~= nil then
			return value
		end
	end
	local own = classMethod(self, key)
	if own ~= nil then
		return own
	end
	if EVENT_NAMES[key] and methods[key] == nil and (GENERIC_EVENTS[key] or I.findChild(self, key) == nil) then
		return eventOf(self, key)
	end
	local value = worldIndex(self, key)
	if value == nil then
		return defaultFor(self, key)
	end
	return value
end

-- properties that never move a box (the snapshot reads them fresh), so a fade or a colour tween costs nothing
local NO_GEOMETRY = {
	BackgroundColor3 = true,
	BackgroundTransparency = true,
	BorderColor3 = true,
	TextColor3 = true,
	TextTransparency = true,
	TextStrokeColor3 = true,
	TextStrokeTransparency = true,
	ImageColor3 = true,
	ImageTransparency = true,
	ImageRectOffset = true,
	ImageRectSize = true,
	Image = true,
	ZIndex = true,
	Rotation = true,
	Active = true,
	Selectable = true,
	AutoButtonColor = true,
	GroupTransparency = true,
	GroupColor3 = true,
	Color = true,
	Transparency = true,
	Offset = true,
	Thickness = true,
	Enabled = true,
	ScrollBarImageColor3 = true,
	ScrollBarImageTransparency = true,
	PlaybackState = true,
	Interactable = true,
	PlaceholderColor3 = true,
	DisplayOrder = true,
}

-- set while UIShim.watch runs: instance -> property -> { changes, values, distinct, last }
local recording = nil

local function valueKey(value)
	local kind = type(value)
	if kind == "number" then
		return string.format("%.3f", value)
	elseif kind == "table" then
		local mt = getmetatable(value)
		if mt and mt.__tostring then
			return tostring(value)
		end
		local parts = {}
		for _, field in { "X", "Y", "Z", "R", "G", "B", "Scale", "Offset" } do
			local part = rawget(value, field)
			if part == nil then
				local ok, got = pcall(function()
					return value[field]
				end)
				part = if ok then got else nil
			end
			if part ~= nil then
				table.insert(parts, field .. "=" .. valueKey(part))
			end
		end
		return if #parts > 0 then table.concat(parts, ",") else tostring(value)
	end
	return tostring(value)
end

local function markDirty(node)
	layoutDirty = true
	while node ~= nil do
		subDirty[node] = true
		local s = state[node]
		node = s and s.Parent
	end
end

-- Properties Roblox keeps as 32-bit floats, so a write reads back rounded (0.999 reads 0.9990000129) and writing the
-- same number again is no change and fires no signal (Sync on 1124, ButtonInk's parked words; TextSize: PR 4419,
-- UI/TextRoom took its own 12.6666 for a window's write and shrank the word again and again).
local FLOAT32 = { TextTransparency = true, TextSize = true }
-- Properties Roblox changes with no changed signal: an ImageLabel's IsLoaded turns true when its picture lands and
-- neither GetPropertyChangedSignal nor Changed fires (seen in Studio for UI/PadKey, issue 3882, and on dev, issue 3999:
-- the HUD's stand-ins waited on that signal and never left). A scene's write here is as silent, so code that waits on
-- the signal fails in the gate as it does on a device; such code looks at the picture itself until it is in.
local SILENT = { IsLoaded = true }

local insideOf = methods.GetDescendants -- the plain list, before any count is put on it
InstanceMT.__newindex = function(self, key, value)
	if FLOAT32[key] and type(value) == "number" then
		value = string.unpack("<f", string.pack("<f", value))
	end
	local s = state[self]
	local old
	if key == "Parent" then
		old = s.Parent
	elseif key ~= "Name" then
		old = s.props[key]
	end
	worldNewIndex(self, key, value)
	if key == "Font" and value ~= nil then
		-- Roblox keeps Font and FontFace as one setting: writing Font sets FontFace. Before #262 the shim kept them
		-- apart, so every label set through Font measured as the default SourceSansPro, a sixth narrower than Fredoka.
		s.props.FontFace = Font.fromEnum(value)
	elseif key == "TextScaled" and value == true then
		-- (issue 4861, measured in Studio) TextScaled only works on wrapped text, and Roblox keeps the two together:
		-- turning TextScaled on turns TextWrapped on, and turning TextWrapped off turns TextScaled off. Before, the
		-- gate drew a label with TextScaled on and then TextWrapped off shrunk and whole, where Roblox draws it at its
		-- TextSize and cuts it ("Legendary King...").
		if s.props.TextWrapped ~= true then
			self.TextWrapped = true
		end
	elseif key == "TextWrapped" and value == false and s.props.TextScaled then
		self.TextScaled = false
		-- for the cut check: words with a size limit of their own were meant to shrink, and now they do not. "sized" when
		-- the script gave them a TextSize before; without one they stand at the default, whatever their limit says
		s.unshrunk = if (s.props.TextSize or 14) == 14 then "unsized" else "sized"
	end
	if key == "TextScaled" and value == true or key == "TextSize" and s.unshrunk == "unsized" and value ~= 14 then
		s.unshrunk = nil
	end
	if recording and old ~= value then
		local perInstance = recording[self]
		if perInstance == nil then
			perInstance = {}
			recording[self] = perInstance
		end
		local entry = perInstance[key]
		if entry == nil then
			entry = { changes = 0, values = {}, distinct = 0, last = valueKey(old) }
			entry.values[entry.last] = true
			entry.distinct = 1
			perInstance[key] = entry
		end
		local shown = valueKey(value)
		if shown ~= entry.last then
			entry.changes += 1
			entry.last = shown
		end
		if not entry.values[shown] then
			entry.values[shown] = true
			entry.distinct += 1
		end
	end
	if key == "Parent" then
		if old ~= nil then
			markDirty(old)
		end
		markDirty(self)
	elseif not NO_GEOMETRY[key] then
		markDirty(self)
	end
	if old ~= value then
		local map = propSignals[self]
		if map and map[key] and not SILENT[key] then
			fire(map[key])
		end
		local events = eventSignals[self]
		if events and events.Changed and not SILENT[key] then
			-- a NumberValue and its kind hand their new value over, everything else the property's name (issue 4728)
			fire(events.Changed, if key == "Value" then value else key)
		end
		if key == "Parent" then
			if old ~= nil and eventSignals[old] then
				fire(eventSignals[old].ChildRemoved, self)
			end
			if value ~= nil and eventSignals[value] then
				fire(eventSignals[value].ChildAdded, self)
			end
			-- DescendantAdded on every ancestor, as Roblox fires it. Roblox names every piece inside as well; here only the
			-- top piece is named unless a check sets UIShim.everyPiece (issue 4542).
			local hearing = {}
			local above = value
			while above ~= nil do
				local signals = eventSignals[above]
				if signals and signals.DescendantAdded then
					table.insert(hearing, signals.DescendantAdded)
				end
				above = state[above] and state[above].Parent
			end
			if #hearing > 0 then
				local inside = if UIShim.everyPiece then insideOf(self) else {}
				for _, signal in hearing do
					fire(signal, self)
				end
				for _, piece in inside do
					for _, signal in hearing do
						fire(signal, piece)
					end
				end
			end
			if events and events.AncestryChanged then
				fire(events.AncestryChanged, self, value)
			end
			tagsMoved(self, old, value)
		end
	end
end

-- computed props people listen to: fire their changed signals when the layout moves them
local function fireComputed()
	for instance, watch in computedWatch do
		if state[instance] == nil or state[instance].destroyed then
			computedWatch[instance] = nil
			continue
		end
		for prop, last in watch do
			local now = computed(instance, prop)
			local same = false
			if last ~= false and now ~= nil then
				if typeof(now) == "boolean" then
					same = now == last
				else
					same = math.abs(now.X - last.X) < 0.01 and math.abs(now.Y - last.Y) < 0.01
				end
			end
			if not same and now ~= nil then
				watch[prop] = now
				if last ~= false or true then
					local map = propSignals[instance]
					if map then
						fire(map[prop])
					end
				end
			end
		end
	end
end

------------------------------------------------------------------------------------------------------------------
-- Methods the client needs. Most belong to one class (TweenService:Create, Tween:Play); they are moved into
-- CLASS_METHODS below so a child of the same name ("Create" in UI/Components) still resolves on other classes.

function methods.IsClient()
	return true
end
function methods.IsServer()
	return false
end
function methods.IsStudio()
	return false
end
function methods.GetServerTimeNow()
	return BASE_TIME + clock
end
-- BulkMoveTo moves many parts in one call (a posed character in a UI picture uses it)
function methods.BulkMoveTo(_self, parts, frames)
	for i, part in parts do
		part.CFrame = frames[i]
	end
end
function methods.Destroy(self)
	local s = state[self]
	for _, child in table.clone(s.children) do
		methods.Destroy(child)
	end
	if s.Parent ~= nil then
		InstanceMT.__newindex(self, "Parent", nil)
	end
	s.destroyed = true
	local events = eventSignals[self]
	if events and events.Destroying then
		fire(events.Destroying)
	end
	subDirty[self] = nil
	-- (issue 2745) Roblox disconnects an instance's connections when it is destroyed. Here they hung on in the weak
	-- tables: Luau's weak keys are not ephemerons, so a handler that names its own instance kept every closed window
	-- alive, and the gate's heap grew about 5 MB a scene until the dev sizes hit the wasm's 4 GB ceiling.
	eventSignals[self] = nil
	propSignals[self] = nil
	attrSignals[self] = nil
	computedWatch[self] = nil
	-- (issue 4031) the same trap from the other side: a property that names another instance (NextSelectionUp, an
	-- Adornee) is a strong link out of `state`, so two destroyed buttons that name each other kept each other for
	-- the whole run though the game had let go of both. A destroyed instance lets go of what it named.
	for key, value in s.props do
		if type(value) == "table" and state[value] ~= nil then
			s.props[key] = nil
		end
	end
	-- and its placed box names its layer, for a layer itself: every pop-up layer ever shown stayed in `cache`
	local box = cache[self]
	if box then
		box.gui = nil
	end
end
function methods.WaitForChild(self, name, timeout)
	local child = I.findChild(self, name)
	if child ~= nil then
		return child
	end
	if not coroutine.isyieldable() then
		return nil
	end
	-- wait on ChildAdded like Roblox; a timeout gives nil, no timeout waits for good
	local thread = coroutine.running()
	local done = false
	local conn
	conn = eventOf(self, "ChildAdded"):Connect(function(added)
		if not done and state[added].Name == name then
			done = true
			conn:Disconnect()
			resume(thread, added)
		end
	end)
	if timeout then
		task.delay(timeout, function()
			if not done then
				done = true
				conn:Disconnect()
				resume(thread, nil)
			end
		end)
	end
	return coroutine.yield()
end

local function makeTween(instance, info, goals)
	local tween = I.newInstance("Tween")
	state[tween].props.PlaybackState = Enum.PlaybackState.Begin
	state[tween].tween = { instance = instance, info = info or TweenInfo.new(), goals = goals or {} }
	return tween
end
function methods.Create(self, instance, info, goals)
	return makeTween(instance, info, goals)
end
function methods.Play(self)
	local data = state[self].tween
	if data == nil then
		return
	end
	-- jump to the goal: the gate looks at where things end up
	for key, value in data.goals do
		data.instance[key] = value
	end
	state[self].props.PlaybackState = Enum.PlaybackState.Playing
	local info = data.info
	local repeats = info.RepeatCount or 0
	if repeats < 0 then
		-- (issue 4031) a tween that repeats for ever plays on until it is cancelled, whoever still names it: the
		-- leak counts keep it, as TweenService does on a device
		if UIShim.leakWhere then
			UIShim.forever[self] = true
		end
		return
	end
	local total = ((info.Time or 0) + (info.DelayTime or 0)) * (repeats + 1) * (if info.Reverses then 2 else 1)
	task.delay(total, function()
		if state[self].props.PlaybackState == Enum.PlaybackState.Playing then
			state[self].props.PlaybackState = Enum.PlaybackState.Completed
			fire(eventOf(self, "Completed"), Enum.PlaybackState.Completed)
		end
	end)
end
function methods.Cancel(self)
	if state[self].tween then
		state[self].props.PlaybackState = Enum.PlaybackState.Cancelled
		UIShim.forever[self] = nil
	end
end
function methods.Pause(self)
	if state[self].tween then
		state[self].props.PlaybackState = Enum.PlaybackState.Paused
		UIShim.forever[self] = nil
	end
end
function methods.Fire(self, ...)
	local className = classOf(self)
	if className == "BindableEvent" then
		fire(eventOf(self, "Event"), ...)
	end
end
function methods.GetTextSize(_, text, size, font, frameSize)
	-- The font decides the width, as it does in the game: the game sizes pills and rows from this number, and with one
	-- width for every font a FredokaOne word measured a quarter narrower here than the label that then drew it.
	local em = GLYPH[string.match(tostring(font), "Enum%.Font%.(%w+)") or ""] or 0.5
	size = size or 14 -- the player's text size is not in it (measured in Studio, issue 4512); TextBounds has it
	local lines, widest = wrapText(text or "", size or 14, em, frameSize and frameSize.X < 1e6 and frameSize.X or nil)
	return Vector2.new(widest, lines * (size or 14))
end
function methods.GetTextBoundsAsync(_, params)
	local face = params.Font
	local family = face and string.match(face.Family or "", "families/([%w]+)%.json") or ""
	local em = GLYPH[family] or 0.5
	local width = params.Width
	local lines, widest =
		wrapText(params.Text or "", (params.Size or 14) + TEXT_ADD, em, if width and width > 0 then width else nil)
	return Vector2.new(widest, lines * ((params.Size or 14) + TEXT_ADD))
end
function methods.GetGuiInset()
	return Vector2.new(0, INSET), Vector2.new(0, 0)
end
function methods.GetMouseLocation()
	return Vector2.new(profile.width / 2, profile.height / 2)
end
local lastInput = nil -- a scene can play on a gamepad (UIShim.setLastInput)
function methods.GetLastInputType()
	if lastInput ~= nil then
		return lastInput
	end
	return if profile.touch then Enum.UserInputType.Touch else Enum.UserInputType.MouseMovement
end
function UIShim.setLastInput(inputType)
	lastInput = inputType
end
function methods.GetFocusedTextBox()
	return nil
end
function methods.GetConnectedGamepads()
	return {}
end
function methods.GetNavigationGamepads()
	return {}
end
function methods.IsKeyDown()
	return false
end
function methods.IsMouseButtonPressed()
	return false
end
function methods.GetKeysPressed()
	return {}
end
function methods.IsFocused()
	return false
end
function methods.CaptureFocus() end
function methods.ReleaseFocus() end
-- ContextActionService keeps its bindings so a scene can press a controller button (UIShim.padPress): the highest
-- priority first, the newest of equals first, until one does not pass it on. No scene presses anything by itself.
local actions = {}
local actionTurn = 0
local function bindAction(name, press, priority, keys)
	actionTurn += 1
	actions[name] = { press = press, priority = priority, turn = actionTurn, keys = keys, name = name }
end
function methods.BindAction(_, name, press, _touch, ...)
	bindAction(name, press, 2000, { ... })
end
function methods.BindActionAtPriority(_, name, press, _touch, priority, ...)
	bindAction(name, press, priority, { ... })
end
function methods.UnbindAction(_, name)
	actions[name] = nil
end
-- Presses and lets go of `key`; the name of the action that took it, nil when none did.
function UIShim.padPress(key)
	local mine = {}
	for _, action in actions do
		if table.find(action.keys, key) then
			table.insert(mine, action)
		end
	end
	table.sort(mine, function(a, b)
		if a.priority ~= b.priority then
			return a.priority > b.priority
		end
		return a.turn > b.turn
	end)
	local input = {
		KeyCode = key,
		UserInputType = Enum.UserInputType.Gamepad1,
		UserInputState = Enum.UserInputState.Begin,
	}
	for _, action in mine do
		if action.press(action.name, Enum.UserInputState.Begin, input) ~= Enum.ContextActionResult.Pass then
			input.UserInputState = Enum.UserInputState.End
			action.press(action.name, Enum.UserInputState.End, input)
			return action.name
		end
	end
	return nil
end
-- "ps" makes the controller in hand a PlayStation one for UserInputService:GetStringForKeyCode, nil an Xbox one
local padFamily = nil
local PS_NAMES = {
	ButtonA = "ButtonCross",
	ButtonB = "ButtonCircle",
	ButtonX = "ButtonSquare",
	ButtonY = "ButtonTriangle",
}
function UIShim.setPad(family)
	padFamily = family
end
function methods.GetStringForKeyCode(_, key)
	return if padFamily == "ps" then PS_NAMES[key.Name] or key.Name else key.Name
end
function methods.SetTitle() end
function methods.SetImage() end
function methods.SetPosition() end
function methods.GetGuiObjectsAtPosition()
	return {}
end
function methods.GetLogHistory()
	return {}
end
function methods.CanSendGameInviteAsync()
	return false
end
function methods.PromptGameInvite() end
function methods.PromptProductPurchase() end
function methods.PromptGamePassPurchase() end
function methods.UserOwnsGamePassAsync()
	return false
end
function methods.IsInGroup()
	return false
end
function methods.GetRankInGroup()
	return 0
end
function methods.GetMouse()
	return { X = profile.width / 2, Y = profile.height / 2, Hit = V.CFrame.new(), Target = nil, Icon = "" }
end
function methods.GetPlayerByUserId(_, userId)
	if userId == 1 then
		return UIShim.player
	end
	return nil
end
-- every Player under Players: the tester first, then any a scene parents there (F102's players list)
function methods.GetPlayers(self)
	if classOf(self) == "Players" then
		local list = { UIShim.player }
		for _, child in childrenOf(self) do
			if child ~= UIShim.player and classOf(child) == "Player" then
				table.insert(list, child)
			end
		end
		return list
	end
	return {}
end
-- (issue 2385) A pinhole camera for the scenes that put world points on the screen (the wash hints): off unless a
-- scene turns it on with UIShim.setProjecting(true), so every other scene keeps its world points off the screen.
local projecting = false
function UIShim.setProjecting(on)
	projecting = on == true
end
local function toViewport(self, point)
	if not projecting or point == nil then
		return V.Vector3.new(-1000, -1000, -1), false
	end
	local props = state[self].props
	local rel = props.CFrame:PointToObjectSpace(point)
	local depth = -rel.Z
	local size = props.ViewportSize
	if math.abs(depth) < 1e-6 then
		return V.Vector3.new(size.X / 2, size.Y / 2, 0), false
	end
	local f = (size.Y / 2) / math.tan(math.rad(props.FieldOfView) / 2)
	local x = size.X / 2 + rel.X * f / depth
	local y = size.Y / 2 - rel.Y * f / depth
	return V.Vector3.new(x, y, depth), depth > 0 and x >= 0 and x <= size.X and y >= 0 and y <= size.Y
end
methods.WorldToViewportPoint = toViewport
-- (issue 4730) as in Roblox, a screen point is counted from under the top bar, like a press and like a gui's place, and a
-- viewport point from the window's own corner
function methods.WorldToScreenPoint(self, point)
	local at, onScreen = toViewport(self, point)
	return if projecting then V.Vector3.new(at.X, at.Y - INSET, at.Z) else at, onScreen
end
-- (issue 4728) with setProjecting on, the ray through that point of the screen, the way back of WorldToViewportPoint
local function fromViewport(self, x, y)
	if projecting and x ~= nil and y ~= nil then
		local props = state[self].props
		local size = props.ViewportSize
		local f = (size.Y / 2) / math.tan(math.rad(props.FieldOfView) / 2)
		local toward = V.Vector3.new((x - size.X / 2) / f, (size.Y / 2 - y) / f, -1)
		local direction = props.CFrame:VectorToWorldSpace(toward).Unit
		return { Origin = props.CFrame.Position, Direction = direction, Unit = nil }
	end
	return { Origin = V.Vector3.new(0, 0, 0), Direction = V.Vector3.new(0, 0, -1), Unit = nil }
end
methods.ViewportPointToRay = fromViewport
function methods.ScreenPointToRay(self, x, y)
	return fromViewport(self, x, if y == nil then nil else y + INSET)
end
function methods.CreatePath()
	local path = I.newInstance("Path")
	state[path].props.Status = Enum.PathStatus.NoPath
	return path
end
function methods.ComputeAsync() end
function methods.GetWaypoints()
	return {}
end
function methods.InputHoldBegin() end
function methods.InputHoldEnd() end
function methods.GetValue()
	return 0
end
function methods.LoadAnimation()
	local track = I.newInstance("AnimationTrack")
	return track
end
function methods.AdjustSpeed() end
-- (issue 3594) what the game asked to preload, and when: a window's picture that was not preloaded before the window
-- opened comes down while the player watches (the window watch counts those as cold)
local preloadedAt = {}
UIShim.preloadedAt = preloadedAt
function methods.PreloadAsync(_, items)
	if type(items) ~= "table" then
		return
	end
	local function mark(id)
		if type(id) == "string" and id ~= "" and preloadedAt[id] == nil then
			preloadedAt[id] = clock
		end
	end
	local function walk(item)
		if type(item) == "string" then
			mark(item)
		elseif state[item] ~= nil then
			mark(rawProp(item, "Image"))
			for _, kid in childrenOf(item) do
				walk(kid)
			end
		end
	end
	for _, item in items do
		walk(item)
	end
end
function methods.GetPartsInPart()
	return {}
end
function methods.GetPartBoundsInRadius()
	return {}
end

local OWNERS = {
	IsClient = { "RunService" },
	IsServer = { "RunService" },
	IsStudio = { "RunService" },
	GetServerTimeNow = { "Workspace" },
	Create = { "TweenService" },
	GetValue = { "TweenService" },
	Play = { "Tween", "Sound", "AnimationTrack" },
	Cancel = { "Tween" },
	Pause = { "Tween", "Sound" },
	Fire = { "BindableEvent" },
	GetTextSize = { "TextService" },
	GetTextBoundsAsync = { "TextService" },
	GetGuiInset = { "GuiService" },
	GetMouseLocation = { "UserInputService" },
	GetLastInputType = { "UserInputService" },
	GetFocusedTextBox = { "UserInputService" },
	GetConnectedGamepads = { "UserInputService" },
	GetNavigationGamepads = { "UserInputService" },
	IsKeyDown = { "UserInputService" },
	IsMouseButtonPressed = { "UserInputService" },
	GetKeysPressed = { "UserInputService" },
	IsFocused = { "TextBox" },
	CaptureFocus = { "TextBox" },
	ReleaseFocus = { "TextBox" },
	BindAction = { "ContextActionService" },
	BindActionAtPriority = { "ContextActionService" },
	UnbindAction = { "ContextActionService" },
	GetStringForKeyCode = { "UserInputService" },
	SetTitle = { "ContextActionService" },
	SetImage = { "ContextActionService" },
	SetPosition = { "ContextActionService" },
	GetGuiObjectsAtPosition = { "PlayerGui", "StarterGui" },
	GetLogHistory = { "LogService" },
	CanSendGameInviteAsync = { "SocialService" },
	PromptGameInvite = { "SocialService" },
	PromptProductPurchase = { "MarketplaceService" },
	PromptGamePassPurchase = { "MarketplaceService" },
	UserOwnsGamePassAsync = { "MarketplaceService" },
	IsInGroup = { "Player" },
	GetRankInGroup = { "Player" },
	GetMouse = { "Player" },
	GetPlayerByUserId = { "Players" },
	GetPlayers = { "Players", "Team" },
	WorldToViewportPoint = { "Camera" },
	WorldToScreenPoint = { "Camera" },
	ViewportPointToRay = { "Camera" },
	ScreenPointToRay = { "Camera" },
	CreatePath = { "PathfindingService" },
	ComputeAsync = { "Path" },
	GetWaypoints = { "Path" },
	InputHoldBegin = { "ProximityPrompt" },
	InputHoldEnd = { "ProximityPrompt" },
	LoadAnimation = { "Humanoid", "Animator", "AnimationController" },
	AdjustSpeed = { "AnimationTrack" },
	PreloadAsync = { "ContentProvider" },
	GetPartsInPart = { "Workspace", "WorldModel" },
	GetPartBoundsInRadius = { "Workspace", "WorldModel" },
	BulkMoveTo = { "Workspace", "WorldModel" },
}
local CLASS_METHODS = {}
for name, owners in OWNERS do
	CLASS_METHODS[name] = { owners = owners, fn = methods[name] }
	methods[name] = nil -- the world shim's own (a no-op Play, TweenService Create) would shadow children too
end

function classMethod(self, key)
	local entry = CLASS_METHODS[key]
	if entry == nil then
		return nil
	end
	local className = classOf(self)
	for _, owner in entry.owners do
		if className == owner or isA(className, owner) then
			return entry.fn
		end
	end
	return nil
end

-- For server-shim.luau (issue 4457), which turns this client into a server with several players.
UIShim.world = World
UIShim.classMethods = CLASS_METHODS
-- the game has loaded, unless a scene says otherwise (rawset on game): the loading screen asks at start (issue 5062)
CLASS_METHODS.IsLoaded = {
	owners = { "DataModel" },
	fn = function()
		return true
	end,
}
UIShim.eventNames = EVENT_NAMES

------------------------------------------------------------------------------------------------------------------
-- The client: player, PlayerGui, services

local Players = World.service("Players")
local player = I.newInstance("Player")
state[player].Name = "Tester"
state[player].props.DisplayName = "Tester"
state[player].props.UserId = 1
state[player].props.AccountAge = 100
state[player].props.LocaleId = "en-us"
state[player].props.MembershipType = Enum.MembershipType.None
I.setParent(player, Players)
state[Players].props.LocalPlayer = player
state[Players].props.MaxPlayers = 12
playerGui = I.newInstance("PlayerGui")
state[playerGui].Name = "PlayerGui"
I.setParent(playerGui, player)
UIShim.player = player
UIShim.playerGui = playerGui

local camera = World.service("Workspace").CurrentCamera
state[camera].props.ViewportSize = Vector2.new(profile.width, profile.height)

local GuiService = World.service("GuiService")
state[GuiService].props.ReducedMotionEnabled = false
state[GuiService].props.PreferredTextSize = Enum.PreferredTextSize[profile.textSize or "Medium"]
state[GuiService].props.PreferredTransparency = profile.transparency or 1 -- 1 is Roblox's default, 0 asks for solid
state[GuiService].props.MenuIsOpen = false
-- in a DeviceSafeInsets gui's space (Roblox's own example places it in an IgnoreGuiInset gui), so it ends before a
-- notch phone's right strip (issue 2275)
state[GuiService].props.TopbarInset =
	Rect.new(Vector2.new(184, 0), Vector2.new(profile.width - 2 * SIDE - 16, INSET))
state[GuiService].props.ViewportDisplaySize = Enum.DisplaySize[profile.displaySize or "Medium"] -- Large on a TV
state[GuiService].props.TouchControlsEnabled = true -- false hides the phone's thumbstick and jump button

local UserInputService = World.service("UserInputService")
state[UserInputService].props.TouchEnabled = profile.touch == true
state[UserInputService].props.KeyboardEnabled = not profile.touch
state[UserInputService].props.MouseEnabled = not profile.touch
state[UserInputService].props.GamepadEnabled = false
state[UserInputService].props.AccelerometerEnabled = profile.touch == true
state[UserInputService].props.GyroscopeEnabled = false
state[UserInputService].props.VREnabled = false
state[UserInputService].props.MouseIconEnabled = true
state[UserInputService].props.PreferredInput = if profile.touch
	then Enum.PreferredInput.Touch
	else Enum.PreferredInput.KeyboardAndMouse
state[UserInputService].props.OnScreenKeyboardVisible = false
state[UserInputService].props.OnScreenKeyboardSize = Vector2.zero

local RunService = World.service("RunService")
local SoundService = World.service("SoundService")
state[SoundService].props.AmbientReverb = Enum.ReverbType.NoReverb
World.service("TextService")
World.service("ContextActionService")
World.service("SocialService")
World.service("MarketplaceService")
World.service("LogService")
World.service("PathfindingService")
World.service("ProximityPromptService")
World.service("TeleportService")
World.service("StarterGui")
World.service("Debris")

------------------------------------------------------------------------------------------------------------------
-- Running the clock

local FRAME = 1 / 20

-- (issue 3594) the window watch: set by UIShim.windowWatch while a scene opens, run after each frame's layout
local windowWatchFrame = nil
local sceneThread = nil -- the scene's thread while UIShim.run runs it
local sceneSteps = 0 -- bumped each time scene code may have run (before its own advance, and when its run ends)

local function runDue(upTo)
	local guard = 0
	while true do
		local bestIndex, best = nil, nil
		for index, item in queue do
			if item.at <= upTo and (best == nil or item.at < best.at or (item.at == best.at and item.seq < best.seq)) then
				bestIndex, best = index, item
			end
		end
		if best == nil then
			return
		end
		table.remove(queue, bestIndex)
		clock = math.max(clock, best.at)
		resume(best.thread, table.unpack(best.args, 1, best.args.n))
		guard += 1
		if guard > 20000 then
			note(UIShim.errors, "ui-shim: more than 20000 queued resumes in one frame, a loop that never waits")
			table.clear(queue)
			return
		end
	end
end

-- sets the date: os.time() is `unix` from now on. Timers already waiting keep their seconds.
function UIShim.setDate(unix)
	BASE_TIME = unix - clock
end

-- runs the clock forward `seconds`, a frame at a time: due threads, Heartbeat and layout change signals. `frame`
-- (optional, seconds) makes the frames longer: a scene that only waits out a long gap (the tip queue's 150 s) passes it
-- in 1 s frames instead of 3,000 frames of 1/20 s, each a full layout pass (about 1,000 s of the CI's UI gate,)
function UIShim.advance(seconds, frame)
	if sceneThread ~= nil and coroutine.running() == sceneThread then
		sceneSteps += 1 -- the scene's own code ran up to this call and runs again after it
	end
	local target = clock + seconds
	local step = frame or FRAME
	while clock < target - 1e-9 do
		local frameEnd = math.min(target, clock + step)
		-- the whole frame's length, taken before runDue moves the clock to each timer it runs: counted after it, a timer
		-- that was due late in the frame left the frame's springs almost no time, and a window took seconds to pop open
		local dt = frameEnd - clock
		runDue(frameEnd)
		clock = frameEnd
		local events = eventSignals[RunService]
		if events then
			fire(events.PreRender, dt)
			fire(events.RenderStepped, dt)
			fire(events.Stepped, clock, dt)
			fire(events.PreSimulation, dt)
			fire(events.Heartbeat, dt)
			fire(events.PostSimulation, dt)
		end
		local before = UIShim.work
		computeAll()
		UIShim.work = before -- the stand-in's own layout is no work of the game's
		fireComputed()
		if UIShim.frameDone then
			UIShim.frameDone()
		end
		if windowWatchFrame then
			windowWatchFrame()
		end
	end
end

-- runs the clock `seconds` while recording every property write under the PlayerGui, then lists what kept
-- changing back and forth: at least `minChanges` changes between only two or three values. Steady animations
-- (a bob, a countdown, a slow blink) take many values or change rarely, and writing the same value again is no
-- change, so they pass. One line per finding: path TAB property TAB changes TAB distinct values
function UIShim.watch(seconds, minChanges)
	recording = {}
	UIShim.advance(seconds)
	local found = {}
	for instance, props in recording do
		local s = state[instance]
		if s == nil or s.destroyed then
			continue
		end
		local inGui, node, names = false, instance, {}
		while node ~= nil do
			if node == playerGui then
				inGui = true
				break
			end
			table.insert(names, 1, state[node].Name)
			node = state[node].Parent
		end
		if not inGui then
			continue
		end
		for key, entry in props do
			if entry.changes >= (minChanges or 6) and entry.distinct <= 3 then
				table.insert(
					found,
					table.concat(names, "/") .. "\t" .. key .. "\t" .. entry.changes .. "\t" .. entry.distinct
				)
			end
		end
	end
	recording = nil
	table.sort(found)
	return table.concat(found, "\n")
end

function UIShim.now()
	return clock
end

-- runs fn on a thread the clock can pause, then the clock for `settle` seconds. Returns where fn still waits then, or ""
-- once it has returned
function UIShim.run(fn, settle)
	local thread = coroutine.create(fn)
	sceneThread = thread
	resume(thread)
	sceneSteps += 1 -- the scene's code after its last own advance
	sceneThread = nil
	UIShim.advance(settle or 0)
	-- (issue 5128) still waiting: what comes after the wait, checks too, never ran. The trace names the line.
	return if coroutine.status(thread) == "suspended" then debug.traceback(thread) else ""
end

function UIShim.require(path)
	return World.require(World.find(path))
end

------------------------------------------------------------------------------------------------------------------
-- The snapshot: every GuiObject a player would see, as JSON lines for uigate.mjs

local function jsonString(text)
	text = string.gsub(text, '[%c"\\]', function(c)
		if c == '"' then
			return '\\"'
		elseif c == "\\" then
			return "\\\\"
		elseif c == "\n" then
			return "\\n"
		elseif c == "\t" then
			return "\\t"
		end
		return string.format("\\u%04x", string.byte(c))
	end)
	return '"' .. text .. '"'
end

local function hex(color)
	if type(color) ~= "table" or color.R == nil then
		return "000000"
	end
	return string.format(
		"%02X%02X%02X",
		math.clamp(math.round(color.R * 255), 0, 255),
		math.clamp(math.round(color.G * 255), 0, 255),
		math.clamp(math.round(color.B * 255), 0, 255)
	)
end

local function num(x)
	return string.format("%.1f", x)
end

-- the middle of a ColorSequence or NumberSequence as the world shim stores them (the arguments to .new)
local function sequenceMid(value)
	if type(value) ~= "table" then
		return value
	end
	local items = value
	if type(value[1]) == "table" and value[1].R == nil and value[1].type == nil then
		items = {}
		for _, keypoint in value[1] do
			table.insert(items, keypoint[2])
		end
	end
	local first, last = items[1], items[#items]
	if first == nil then
		return nil
	end
	if type(first) == "number" then
		return (first + (last or first)) / 2
	end
	if type(first) == "table" and first.R ~= nil then
		last = last or first
		return Color3.new((first.R + last.R) / 2, (first.G + last.G) / 2, (first.B + last.B) / 2)
	end
	return nil
end

-- what the picture needs from a GuiObject's components: gradient, stroke, corner
local function looks(child, box)
	local out = {}
	for _, part in childrenOf(child) do
		local className = classOf(part)
		if rawProp(part, "Enabled") == false then
			continue
		end
		if className == "UIGradient" then
			out.gradColor = sequenceMid(rawProp(part, "Color"))
			out.gradT = sequenceMid(rawProp(part, "Transparency"))
		elseif className == "UIStroke" then
			out.stroke = rawProp(part, "Color")
			out.strokeT = rawProp(part, "Transparency") or 0
			out.strokeW = (rawProp(part, "Thickness") or 1) * box.k
			out.strokeBorder = enumName(rawProp(part, "ApplyStrokeMode")) == "Border" or not isTextObject(child)
		elseif className == "UICorner" then
			local radius = rawProp(part, "CornerRadius") or UDim.new(0, 8)
			out.corner = math.min(radius.Scale * math.min(box.w, box.h) + radius.Offset * box.k, math.min(box.w, box.h) / 2)
		end
	end
	return out
end

function UIShim.snapshot()
	computeAll()
	local lines = {}
	local guis = {}
	for _, child in childrenOf(playerGui) do
		if classOf(child) == "ScreenGui" then
			table.insert(guis, child)
		end
	end
	for _, gui in guis do
		if rawProp(gui, "Enabled") == false then
			continue
		end
		local order = rawProp(gui, "DisplayOrder") or 0
		local guiName = state[gui].Name
		local seen = 0
		local function walk(node, path, depth, groupAlpha)
			-- siblings draw in ZIndex order, then in tree order (ZIndexBehavior Sibling), as the engine draws them
			local kids = guiChildren(node)
			local at = {}
			for index, kid in kids do
				at[kid] = index
			end
			table.sort(kids, function(a, b)
				local za, zb = rawProp(a, "ZIndex") or 1, rawProp(b, "ZIndex") or 1
				if za ~= zb then
					return za < zb
				end
				return at[a] < at[b]
			end)
			for _, child in kids do
				if rawProp(child, "Visible") == false then
					continue
				end
				-- (inkPlugs, issue 2715) TextInkPlugs' copies of a word draw only its outline's colour into its holes:
				-- counted on the word ("plugs"), not checked as words of their own
				local name = state[child].Name
				if name == "TextInkPlug" or name == "TextInkFace" then
					continue
				end
				local className = classOf(child)
				local alpha = groupAlpha
				if className == "CanvasGroup" then
					alpha = alpha * (1 - (rawProp(child, "GroupTransparency") or 0))
					if alpha <= 0.01 then
						continue
					end
				end
				local box = cache[child]
				if box == nil then
					continue
				end
				seen += 1
				local childPath = path .. "/" .. state[child].Name
				local fields = {
					'"gui":' .. jsonString(guiName),
					'"order":' .. tostring(order),
					'"path":' .. jsonString(childPath),
					'"class":' .. jsonString(className),
					'"x":' .. num(box.x),
					'"y":' .. num(box.y),
					'"w":' .. num(box.w),
					'"h":' .. num(box.h),
					'"depth":' .. tostring(depth),
					'"z":' .. tostring(rawProp(child, "ZIndex") or 1),
				}
				local look = looks(child, box)
				local bg = rawProp(child, "BackgroundColor3")
				local bgT = rawProp(child, "BackgroundTransparency") or 0
				if type(look.gradColor) == "table" and type(bg) == "table" and bg.R then
					bg = Color3.new(bg.R * look.gradColor.R, bg.G * look.gradColor.G, bg.B * look.gradColor.B)
				end
				if type(look.gradT) == "number" then
					bgT = 1 - (1 - bgT) * (1 - look.gradT)
				end
				table.insert(fields, '"bg":"' .. hex(bg) .. '"')
				table.insert(fields, '"bgT":' .. string.format("%.2f", 1 - (1 - bgT) * alpha))
				if look.corner and look.corner > 0.5 then
					table.insert(fields, '"r":' .. num(look.corner))
				end
				if look.stroke and look.strokeT < 0.95 then
					local key = if look.strokeBorder then '"bs"' else '"ts2"'
					table.insert(
						fields,
						key .. ':["' .. hex(look.stroke) .. '",' .. num(look.strokeW) .. "," .. string.format(
							"%.2f",
							(1 - look.strokeT) * alpha
						) .. "]"
					)
				end
				if box.clip then
					table.insert(
						fields,
						'"clip":[' .. num(box.clip[1]) .. "," .. num(box.clip[2]) .. "," .. num(box.clip[3]) .. "," .. num(box.clip[4]) .. "]"
					)
				end
				if box.scroll then
					table.insert(fields, '"scroll":true')
				end
				-- (autoscale, issue 2836) a box grown by AutomaticSize with a shown child sized by Scale on that same
				-- axis: the shim sizes the child from the box before it grows, but Roblox can feed the child's size
				-- back into the box (the Upgrade window's chosen tab, its InkWords and their ink plugs, stretched across
				-- the whole row on every device in Studio). The first such child, by name.
				local autoX, autoY = autoAxes(child)
				if autoX or autoY then
					for _, kid in guiChildren(child) do
						local size = rawProp(kid, "Size")
						local own = state[kid].Name == "TextInkPlug" or state[kid].Name == "TextInkFace" -- the word's own box
						if rawProp(kid, "Visible") ~= false and size ~= nil and not own then
							local axis = if autoX and size.X.Scale ~= 0
								then "X"
								elseif autoY and size.Y.Scale ~= 0 then "Y"
								else nil
							if axis then
								table.insert(fields, '"autoScale":' .. jsonString(axis .. " " .. state[kid].Name))
								break
							end
						end
					end
				end
				if className == "ScrollingFrame" then
					table.insert(fields, '"scroller":true')
					-- whether its rows run past the window, so a row cut at that edge is scrolled, not clipped
					if box.canvasW and box.windowW and box.canvasW > box.windowW + 0.5 then
						table.insert(fields, '"moreX":true')
					end
					if box.canvasH and box.windowH and box.canvasH > box.windowH + 0.5 then
						table.insert(fields, '"moreY":true')
					end
				end
				local pressable = (isA(className, "GuiButton") or className == "TextBox")
					and rawProp(child, "Active") ~= false
					and rawProp(child, "Interactable") ~= false
				if pressable then
					table.insert(fields, '"press":true')
				elseif className ~= "ScrollingFrame" and rawProp(child, "Active") == true then
					-- a frame with Active on takes the presses that land on it (a window's dim backdrop), so what
					-- lies whole under it cannot be pressed
					table.insert(fields, '"sink":true')
				end
				local image = rawProp(child, "Image")
				if (className == "ImageLabel" or className == "ImageButton") and image ~= "" then
					table.insert(fields, '"image":true')
					table.insert(
						fields,
						'"imageT":' .. string.format("%.2f", 1 - (1 - (rawProp(child, "ImageTransparency") or 0)) * alpha)
					)
					table.insert(fields, '"ic":"' .. hex(rawProp(child, "ImageColor3") or Color3.new(1, 1, 1)) .. '"')
				end
				if isTextObject(child) then
					local text = plainText(child)
					local textAlpha = (1 - (rawProp(child, "TextTransparency") or 0)) * alpha
					if text ~= "" and textAlpha > 0.05 then
						local pl, pr, pt, pb = padding(child, box.w, box.h, box.k)
						local iw, ih = math.max(0, box.w - pl - pr), math.max(0, box.h - pt - pb)
						local size, exact = renderedTextSize(child, iw, ih, box.k)
						local tw, th, rows = textExtent(child, size, if rawProp(child, "TextWrapped") then iw else nil)
						table.insert(fields, '"text":' .. jsonString(string.sub(text, 1, 120)))
						table.insert(fields, '"ts":' .. num(size))
						table.insert(fields, '"font":' .. jsonString(familyName(child)))
						table.insert(fields, '"tc":"' .. hex(rawProp(child, "TextColor3")) .. '"')
						table.insert(fields, '"ta":' .. string.format("%.2f", textAlpha))
						table.insert(fields, '"tw":' .. num(tw))
						table.insert(fields, '"th":' .. num(th))
						table.insert(fields, '"tx":' .. jsonString(enumName(rawProp(child, "TextXAlignment"))))
						local plugs = 0
						for _, kid in childrenOf(child) do
							if state[kid].Name == "TextInkPlug" and rawProp(kid, "Visible") ~= false then
								plugs += 1
							end
						end
						if plugs > 0 then
							table.insert(fields, '"plugs":' .. tostring(plugs))
						end
						if pl + pr + pt + pb > 0 then
							-- where the words can go inside a padded label, for the crowd check
							table.insert(
								fields,
								'"pad":[' .. table.concat({ num(pl), num(pr), num(pt), num(pb) }, ",") .. "]"
							)
						end
						if rawProp(child, "TextScaled") then
							table.insert(fields, '"scaled":true')
						end
						local wraps = rawProp(child, "TextWrapped")
						if wraps then
							table.insert(fields, '"wrap":true')
						end
						if wraps or #rows > 1 then
							-- where the text sits and its lines (wrapped, or broken by its own new lines), for the pictures
							table.insert(fields, '"ty":' .. jsonString(enumName(rawProp(child, "TextYAlignment"))))
							if #rows > 1 then
								local quoted = {}
								for _, row in rows do
									table.insert(quoted, jsonString(row))
								end
								table.insert(fields, '"lines":[' .. table.concat(quoted, ",") .. "]")
							end
						end
						local truncate = enumName(rawProp(child, "TextTruncate"))
						local cuts = truncate ~= nil and truncate ~= "None"
						if cuts then
							table.insert(fields, '"trunc":true') -- Roblox ends it with "..." rather than spill
						end
						if rawProp(child, "TextScaled") then
							table.insert(fields, '"ih":' .. num(ih)) -- and the height its lines have, for the same check
						end
						local unshrunk = state[child].unshrunk
						if unshrunk and textConstraint(child) == nil then
							unshrunk = nil
						end
						if unshrunk then
							table.insert(fields, '"unshrunk":' .. jsonString(unshrunk))
						end
						if cuts or unshrunk or rawProp(child, "TextScaled") then
							-- for the cut check: the room inside its padding, and its width at the unsnapped size
							table.insert(fields, '"iw":' .. num(iw))
							table.insert(fields, '"twx":' .. num(tw * (exact or size) / size))
						end
					end
				end
				table.insert(lines, "{" .. table.concat(fields, ",") .. "}")
				walk(child, childPath, depth + 1, alpha)
			end
		end
		walk(gui, guiName, 1, 1)
		local _ = seen
	end
	return table.concat(lines, "\n")
end

------------------------------------------------------------------------------------------------------------------
-- (issue 3594) The window watch: does a window build in front of the player? Derek: "crates menu when opened you can
-- see everything load in quickly". From UIShim.windowWatch(true) to UIShim.windowWatch(false), each window layer
-- (HUD/Root/<name> holding Holder/Card, as UI/Window builds it) that goes from hidden to shown is counted on the first
-- frame it is drawn and again WATCH_LATER seconds on: its shown pieces, its pictures (an Image id set and drawn) and
-- its words. A window whose rows or pictures arrive after that first frame shows them popping in. A layer shown while
-- the scene's own code still ran after it (the scene taps a tab, fills a list) is marked `touched`: the check skips
-- it, as that change is the scene's, not the window's.

local WATCH_LATER = 0.5
local joinPreloads = nil -- what was preloaded by the time the first scene opens

local function countShown(node, alpha, out)
	for _, child in guiChildren(node) do
		if rawProp(child, "Visible") == false then
			continue
		end
		local a = alpha
		if classOf(child) == "CanvasGroup" then
			a = a * (1 - (rawProp(child, "GroupTransparency") or 0))
			if a <= 0.01 then
				continue
			end
		end
		local box = cache[child]
		if box == nil then
			continue
		end
		local name = state[child].Name
		if name == "TextInkPlug" or name == "TextInkFace" then
			continue
		end
		-- only what is on the screen counts: rows filled later past a list's edge (CatPass's far columns) are out of view
		local x1, y1, x2, y2 = math.max(box.x, 0), math.max(box.y, 0), math.min(box.x + box.w, profile.width), math.min(box.y + box.h, profile.height)
		if box.clip then
			x1, y1 = math.max(x1, box.clip[1]), math.max(y1, box.clip[2])
			x2, y2 = math.min(x2, box.clip[3]), math.min(y2, box.clip[4])
		end
		if x2 - x1 <= 0.5 or y2 - y1 <= 0.5 then
			countShown(child, a, out) -- a scrolled out row can still hold a piece that hangs into view
			continue
		end
		out.pieces += 1
		local className = classOf(child)
		if (className == "ImageLabel" or className == "ImageButton") and (rawProp(child, "Image") or "") ~= "" then
			if (1 - (rawProp(child, "ImageTransparency") or 0)) * a > 0.05 then
				out.pictures += 1
				local id = rawProp(child, "Image")
				local at = UIShim.preloadedAt[id]
				if out.since ~= nil and (at == nil or at >= out.since) and not out.coldSeen[id] then
					out.coldSeen[id] = true
					out.cold += 1
				end
			end
		end
		if isTextObject(child) and plainText(child) ~= "" and (1 - (rawProp(child, "TextTransparency") or 0)) * a > 0.05 then
			out.words += 1
		end
		countShown(child, a, out)
	end
end

local function windowLayers()
	local layers = {}
	for _, gui in childrenOf(playerGui) do
		if classOf(gui) ~= "ScreenGui" or state[gui].Name ~= "HUD" or rawProp(gui, "Enabled") == false then
			continue
		end
		for _, root in childrenOf(gui) do
			if state[root].Name ~= "Root" or rawProp(root, "Visible") == false then
				continue
			end
			for _, layer in childrenOf(root) do
				local holder = nil
				for _, kid in childrenOf(layer) do
					if state[kid].Name == "Holder" then
						holder = kid
						break
					end
				end
				local card = nil
				if holder then
					for _, kid in childrenOf(holder) do
						if state[kid].Name == "Card" then
							card = kid
							break
						end
					end
				end
				if card then
					table.insert(layers, { layer = layer, card = card, shown = rawProp(layer, "Visible") ~= false })
				end
			end
		end
	end
	return layers
end

local function countCard(card, since)
	local out = { pieces = 0, pictures = 0, words = 0, cold = 0, coldSeen = {}, since = since }
	countShown(card, 1, out)
	return out
end

function UIShim.windowWatch(on)
	if not on then
		local found = {}
		local watched = windowWatchFrame and windowWatchFrame(true) or {}
		windowWatchFrame = nil
		for _, record in watched do
			table.insert(found, record)
		end
		return table.concat(found, "\n")
	end
	local before = {} -- layers already shown when the watch starts are not counted
	for _, entry in windowLayers() do
		if entry.shown then
			before[entry.layer] = true
		end
	end
	-- every scene is a first open after the join: what the join preloaded (UI/Preload at setup) is warm, what an
	-- earlier scene's window preloaded is not, so a scene reads the same alone and in a full run
	if joinPreloads == nil then
		joinPreloads = table.clone(preloadedAt)
	end
	table.clear(preloadedAt)
	for id, at in joinPreloads do
		preloadedAt[id] = at
	end
	local started = clock -- a picture preloaded at or after this was fetched as the window opened: cold
	local records = {} -- layer -> { name, at, steps, first, later }
	local order = {}
	windowWatchFrame = function(finish)
		for _, entry in windowLayers() do
			if not entry.shown then
				before[entry.layer] = nil
				continue
			end
			if before[entry.layer] then
				continue
			end
			local record = records[entry.layer]
			if record == nil then
				record = { name = state[entry.layer].Name, at = clock, steps = sceneSteps, first = countCard(entry.card, started) }
				records[entry.layer] = record
				table.insert(order, entry.layer)
			elseif record.later == nil and (finish or clock >= record.at + WATCH_LATER - 1e-6) then
				record.later = countCard(entry.card)
				record.dt = clock - record.at
				record.touched = record.steps ~= sceneSteps
			end
		end
		if not finish then
			return nil
		end
		local lines = {}
		for _, layer in order do
			local r = records[layer]
			if r.later == nil then
				continue -- hidden again before it could be counted a second time
			end
			table.insert(
				lines,
				table.concat({
					r.name,
					string.format("%.2f", r.dt),
					tostring(r.first.pieces),
					tostring(r.first.pictures),
					tostring(r.first.words),
					tostring(r.later.pieces),
					tostring(r.later.pictures),
					tostring(r.later.words),
					if r.touched then "1" else "0",
					tostring(r.first.cold),
				}, "\t")
			)
		end
		return lines
	end
	return ""
end

-- the errors and warnings since the last call, one per line pair (kind, text) joined by NUL, and clears them
function UIShim.takeErrors()
	local out = {}
	for _, text in UIShim.errors do
		table.insert(out, "error\0" .. text)
	end
	for _, text in UIShim.warnings do
		table.insert(out, "warn\0" .. text)
	end
	table.clear(UIShim.errors)
	table.clear(UIShim.warnings)
	return table.concat(out, "\0\0")
end

-- whether Roblox's touch controls (thumbstick, jump button) are on screen: a view can hide them with
-- GuiService.TouchControlsEnabled
function UIShim.touchControls()
	return state[GuiService].props.TouchControlsEnabled ~= false
end

-- (issue 4512) The player picks another text size in Roblox's menu while playing (an Enum.PreferredTextSize name). The
-- scene puts the profile's own back: UIShim.setTextSize(nil).
function UIShim.setTextSize(name)
	name = name or profile.textSize or "Medium"
	TEXT_ADD = TEXT_ADDED[name] or 0
	for self in cache do
		subDirty[self] = true
	end
	GuiService.PreferredTextSize = Enum.PreferredTextSize[name]
end

function UIShim.screen()
	return profile.width, profile.height, INSET
end

------------------------------------------------------------------------------------------------------------------
-- The leak counts (issue 4031: "lots of the menus seem to get more laggy overtime"). What stays alive, for a check
-- that does the same thing many times and fails when a count keeps growing. Read them right after a full collection
-- (the host's gcCollect, between two calls into Luau): `state` holds its instances weakly, so what is left there is
-- what something still reaches. An instance taken out of the tree without Destroy counts while a connection of its
-- own names it, as it stays in memory on a device.
--   instances  made, not destroyed and still reached, in the tree or not
--   held       destroyed, and still reached from a table or a waiting thread
--   connections  live connections on the events of instances and services that are not destroyed
--   threads    threads waiting on the clock (task.wait, task.delay, task.defer)
--   tweens     tweens that repeat for ever and were never cancelled

-- where each instance was made (Instance.new or Clone), kept while UIShim.leakWhere is on
local madeBy = setmetatable({}, { __mode = "k" })
-- how many instances the game has made so far (a Clone counts every piece of the copy): the difference over one
-- redraw is how much that redraw builds, a number that does not depend on how fast this machine is
UIShim.made = 0
do
	local new = env.Instance.new
	env.Instance.new = function(...)
		local instance = new(...)
		UIShim.made += 1
		if UIShim.leakWhere then
			madeBy[instance] = madeAt()
		end
		return instance
	end
	local clone = methods.Clone
	methods.Clone = function(...)
		local copy = clone(...)
		if copy ~= nil then
			UIShim.made += 1 + #copy:GetDescendants()
			if UIShim.leakWhere then
				madeBy[copy] = madeAt()
			end
		end
		return copy
	end
end

------------------------------------------------------------------------------------------------------------------
-- The work count (issue 4542: a join that stood slow devices still for over 15 seconds, issue 4514, passed every check
-- here, because only the top piece of an arriving tree was named and no step ever took time). freezecheck.mjs asks for
-- it before the game starts: from then on every piece of an arriving tree fires DescendantAdded, as on Roblox, and
-- UIShim.work counts each read, write or method call on an instance and each piece a GetDescendants or GetChildren
-- hands out. The same join gives the same count on every machine. os.clock moves `seconds` a count, so code that
-- shares a long job over frames (shared/FrameShare) shares it here too.
--   UIShim.countWork(seconds)  starts the count; the work of a frame ends where UIShim.frameDone is called
--   UIShim.takeWorkers()       game file -> its share of the work since the last call, from every 32nd count
local WORK_SAMPLE = 32
local workers = {}
local function counted(n)
	local before = UIShim.work
	UIShim.work = before + n
	local samples = UIShim.work // WORK_SAMPLE - before // WORK_SAMPLE
	if samples > 0 then
		for level = 3, 14 do
			local source = debug.info(level, "s")
			if source == nil then
				break
			end
			if not string.find(source, "-shim", 1, true) and source ~= "[C]" then
				workers[source] = (workers[source] or 0) + samples * WORK_SAMPLE
				break
			end
		end
	end
end
function UIShim.countWork(seconds)
	UIShim.everyPiece = true
	UIShim.workSeconds = seconds
	local index, newIndex = InstanceMT.__index, InstanceMT.__newindex
	InstanceMT.__index = function(self, key)
		counted(1)
		return index(self, key)
	end
	InstanceMT.__newindex = function(self, key, value)
		counted(1)
		newIndex(self, key, value)
	end
	for _, name in { "GetDescendants", "GetChildren" } do
		local list = methods[name]
		methods[name] = function(...)
			local found = list(...)
			counted(#found)
			return found
		end
	end
end
function UIShim.takeWorkers()
	local was = workers
	workers = {}
	return was
end

local function pathOf(instance)
	local names = {}
	local node = instance
	while node ~= nil and node ~= World.game do
		local s = state[node]
		if s == nil then
			break
		end
		table.insert(names, 1, (string.gsub(s.Name, "%d+", "#")))
		node = s.Parent
	end
	if node ~= World.game then
		table.insert(names, 1, "(no parent)")
	end
	return table.concat(names, "/")
end

-- every live connection, as fn(connection, owner, signal name); owner is an instance or a tag's name
local function eachConnection(fn)
	for _, maps in { eventSignals, propSignals, attrSignals } do
		for instance, map in maps do
			local s = state[instance]
			if s ~= nil and not s.destroyed then
				for name, signal in map do
					for _, conn in signal.handlers do
						if conn.Connected then
							fn(conn, instance, name)
						end
					end
				end
			end
		end
	end
	for _, map in { tagAdded, tagRemoved } do
		for tag, signal in map do
			for _, conn in signal.handlers do
				if conn.Connected then
					fn(conn, "tag " .. tostring(tag), "")
				end
			end
		end
	end
end

local function eachTween(fn)
	for tween in UIShim.forever do
		local s = state[tween]
		if s.destroyed or s.props.PlaybackState ~= Enum.PlaybackState.Playing then
			UIShim.forever[tween] = nil
		else
			fn(tween, s.tween)
		end
	end
end

function UIShim.leakCount()
	local instances, held, connections, tweens = 0, 0, 0, 0
	for _, s in state do
		if s.destroyed then
			held += 1
		else
			instances += 1
		end
	end
	eachConnection(function()
		connections += 1
	end)
	eachTween(function()
		tweens += 1
	end)
	return instances, held, connections, #queue, tweens
end

-- UIShim.leakMark() counts everything alive now by what it is (an instance's class and path with the numbers taken
-- out of the names, a connection's signal, a thread's line); UIShim.leakNew() then lists what there is more of than
-- at the mark, most first: "kind TAB count TAB what". A connection and a waiting thread name the game line that made
-- them when UIShim.leakWhere was on at the time.
local function census()
	local counts, from = {}, {}
	local function add(key)
		counts[key] = (counts[key] or 0) + 1
	end
	for instance, s in state do
		local key = (if s.destroyed then "held" else "instance") .. "\t" .. s.ClassName .. " " .. pathOf(instance)
		add(key)
		if madeBy[instance] then
			from[key] = madeBy[instance]
		end
	end
	eachConnection(function(conn, owner, name)
		local key = "connection\t" .. (if type(owner) == "string" then owner else pathOf(owner) .. "." .. tostring(name))
		add(key)
		if conn.where then
			from[key] = conn.where
		end
	end)
	for _, item in queue do
		add("thread\t" .. (item.where or "?"))
	end
	eachTween(function(_, data)
		local target = data.instance
		local t = state[target]
		add("tween\t" .. (if t == nil then "?" else pathOf(target) .. (if t.destroyed then " (destroyed)" else "")))
	end)
	return counts, from
end
local marked = {}
function UIShim.leakMark()
	marked = census()
end
function UIShim.leakNew(limit)
	local counts, from = census()
	local lines = {}
	for key, n in counts do
		local more = n - (marked[key] or 0)
		if more > 0 then
			table.insert(lines, { key = key, n = more })
		end
	end
	table.sort(lines, function(a, b)
		if a.n ~= b.n then
			return a.n > b.n
		end
		return a.key < b.key
	end)
	local out = {}
	for index, line in lines do
		if index > (limit or 40) then
			break
		end
		local kind, what = string.match(line.key, "^(%w+)\t(.*)$")
		local made = from[line.key]
		table.insert(out, kind .. "\t" .. line.n .. "\t" .. what .. (if made then "  from " .. made else ""))
	end
	return table.concat(out, "\n")
end

return UIShim
