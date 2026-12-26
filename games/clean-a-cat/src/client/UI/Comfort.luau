--!strict
-- Comfort: the player's own Roblox settings that every screen honours (#181), read in one place so a screen gets them
-- by calling these helpers instead of reading GuiService itself.
--
--   Comfort.backdrop(frame, 0.2)  sets a see-through panel background that turns solid for players who ask for less
--                                 see-through UI (GuiService.PreferredTransparency, 1 = Roblox default, 0 = solid).
--                                 Only for backgrounds meant to show: an invisible layout frame (1) would turn solid.
--   Comfort.reducedMotion()       true when the player turned on Reduced Motion in Roblox, or Less screen shake or
--                                 Less sparkle on our Settings card: skip shakes, bobs and long tweens
--   Comfort.lessSparkle()         true with Roblox's Reduced Motion or our Less sparkle: fewer flashes and particles
--   Comfort.setChoices(shake, sparkle)  the Settings card's two toggles (#230); kept for this session only
--   Comfort.input()               the input the player is using now (Touch, KeyboardAndMouse or Gamepad)
--   Comfort.onInputChanged(fn)    calls fn(input) when that changes, for swapping button prompts
--   Comfort.autoHeight(label)     lets a label grow taller when larger text wraps to more lines
--   Comfort.tenFoot()             true on a TV-sized screen (GuiService.ViewportDisplaySize Large, most consoles):
--                                 keep the HUD TV_INSET in from every edge, since TVs often crop it, and draw text and
--                                 buttons bigger for a player 8 to 10 feet away (#209)
--   Comfort.onTenFootChanged(fn)  calls fn(tenFoot) when that changes (the screen, or the switch)
--   Comfort.textScale(size, scale)  how much bigger Roblox draws words of TextSize `size` (nil: 20) under a UIScale of
--                                 `scale` (nil: the screen's) for the player's own text size
--                                 (GuiService.PreferredTextSize), behind the switch textSizeFit (issue 2982); 1 while it
--                                 is off. For a pill sized to its words and for TextInk's outline, which Roblox does
--                                 not grow with the words
--   Comfort.textAdded(scale)      (bigTextTrue, issue 4512) the design px Roblox adds to those words, 0 while either
--                                 switch is off or the setting is the normal one. Never divide a size by textScale to
--                                 keep it: Kit.keepText and Kit.sized do that right
--   Comfort.onFloorChanged(fn)    calls fn() when Kit's least size of words already drawn changed (floorChanged tells it)
--   Comfort.scaleOf(piece)        the product of the UIScales a piece is drawn under
--   Comfort.restScaleOf(piece)    the same once it stands still
--   Comfort.onTextScaleChanged(fn)  calls fn(scale) when that changes (the setting, or the switch)
--
-- backdrop, autoHeight and tenFoot follow the live switch comfortSettings (off by default, LiveFlags). While it is
-- off they leave the design values as they were, and they re-apply within a minute when it is flipped either way.
--
-- Text size mostly needs no helper: Roblox draws fixed-size text bigger itself when the player picks Large, Larger or
-- Largest. A screen only has to leave room for it: AutomaticSize or TextWrapped on labels, no TextScaled on body text,
-- and no MaxTextSize below the words' normal size. The UI gate's phonecomfort run checks that at Largest. What Roblox
-- does not grow is anything sized in code around the words (a pill as wide as its number) and the words' outline
-- (UIStroke): those read Comfort.textScale() (issue 2982).
-- Roblox adds screen px, it does not multiply (measured in Studio, issue 4512): 4, 10 and 14 for Large, Larger and
-- Largest, after any UIScale, so small words grow most: at Largest a 14 px word draws at 28, a 60 px one at 74.
-- TextService:GetTextSize and TextSize do not know the setting; TextBounds does. The switch bigTextTrue turns these
-- numbers on. TEXT_SCALE is the guess from before, used while it is off.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local FLAG = "comfortSettings"

local Comfort = {}

-- pure: the transparency to show for a design value, given the player's preference (kept in 0..1)
function Comfort.backdropValue(base: number, preferred: number?): number
	local p = math.clamp(if preferred == nil then 1 else preferred, 0, 1)
	return math.clamp(base, 0, 1) * p
end

local function enabled(): boolean
	return LiveFlags.isOn(FLAG)
end

local function preferredTransparency(): number?
	if not enabled() then
		return nil
	end
	local ok, value = pcall(function()
		return GuiService.PreferredTransparency
	end)
	return if ok and type(value) == "number" then value else nil
end

-- Strong tables, each entry let go when its object is destroyed: a weak key on an Instance can drop out while the
-- object still exists, and the update would then skip it (Review-QA on #679).
local backdrops: { [GuiObject]: number } = {}
local growers: { [GuiObject]: boolean } = {}
local tracked: { [GuiObject]: boolean } = {}

local function forgetOnDestroy(object: GuiObject)
	if tracked[object] then
		return
	end
	tracked[object] = true
	object.Destroying:Connect(function()
		backdrops[object] = nil
		growers[object] = nil
		tracked[object] = nil
	end)
end
local watching = false

local function reapply()
	local preferred = preferredTransparency()
	for object, base in backdrops do
		object.BackgroundTransparency = Comfort.backdropValue(base, preferred)
	end
	local grow = if enabled() then Enum.AutomaticSize.Y else Enum.AutomaticSize.None
	for object in growers do
		object.AutomaticSize = grow
	end
end

local function watch()
	if watching then
		return
	end
	watching = true
	GuiService:GetPropertyChangedSignal("PreferredTransparency"):Connect(reapply)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG):Connect(reapply)
end

function Comfort.backdrop(object: GuiObject, base: number)
	backdrops[object] = base
	forgetOnDestroy(object)
	object.BackgroundTransparency = Comfort.backdropValue(base, preferredTransparency())
	watch()
end

function Comfort.autoHeight(object: GuiObject)
	growers[object] = true
	forgetOnDestroy(object)
	object.AutomaticSize = if enabled() then Enum.AutomaticSize.Y else Enum.AutomaticSize.None
	watch()
end

local lessShakeChosen = false
local lessSparkleChosen = false

local function robloxReducedMotion(): boolean
	local ok, value = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and value == true
end

function Comfort.setChoices(lessShake: boolean, lessSparkle: boolean)
	lessShakeChosen = lessShake
	lessSparkleChosen = lessSparkle
end

function Comfort.reducedMotion(): boolean
	return robloxReducedMotion() or lessShakeChosen or lessSparkleChosen
end

function Comfort.lessSparkle(): boolean
	return robloxReducedMotion() or lessSparkleChosen
end

Comfort.TV_INSET = 0.05 -- share of the screen kept clear on every edge of a TV

function Comfort.tenFoot(): boolean
	if not enabled() then
		return false
	end
	local ok, value = pcall(function()
		return GuiService.ViewportDisplaySize
	end)
	return ok and value == Enum.DisplaySize.Large
end

function Comfort.onTenFootChanged(fn: (boolean) -> ())
	local function changed()
		fn(Comfort.tenFoot())
	end
	GuiService:GetPropertyChangedSignal("ViewportDisplaySize"):Connect(changed)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG):Connect(changed)
end

Comfort.TEXT_SIZE_FLAG = "textSizeFit"
Comfort.TRUE_FLAG = "bigTextTrue" -- (issue 4512) the measured numbers
local TEXT_SCALE: { [string]: number } = { Medium = 1, Large = 1.15, Larger = 1.3, Largest = 1.5 }
local TEXT_ADDED: { [string]: number } = { Medium = 0, Large = 4, Larger = 10, Largest = 14 } -- screen px
local USUAL = 20 -- the TextSize textScale answers for when the caller names none

-- The screen's UIScale: Kit sets it (Kit requires this module, so it cannot be asked for here).
Comfort.screenScale = function(): number
	return 1
end

-- GuiService.PreferredTextSize's name, or nil where it cannot be read.
local function setting(): string?
	local ok, value = pcall(function()
		return GuiService.PreferredTextSize
	end)
	return if ok and typeof(value) == "EnumItem" then value.Name else nil
end

-- pure: the screen px Roblox adds to words for a PreferredTextSize name (0 for an unknown one)
function Comfort.textAddedOf(name: string?): number
	return if name ~= nil then TEXT_ADDED[name] or 0 else 0
end

-- pure: how much larger words of `size` px draw for a PreferredTextSize name: the measured sum when `size` is given,
-- else the old guess (1 for an unknown name)
function Comfort.textScaleOf(name: string?, size: number?): number
	if size ~= nil and size > 0 then
		return (size + Comfort.textAddedOf(name)) / size
	end
	return if name ~= nil then TEXT_SCALE[name] or 1 else 1
end

-- The player's own setting, whatever textSizeFit says: Roblox grows the words either way.
function Comfort.textGrown(size: number?, scale: number?): number
	if LiveFlags.isOn(Comfort.TRUE_FLAG) then
		return Comfort.textScaleOf(setting(), (size or USUAL) * (scale or Comfort.screenScale()))
	end
	return Comfort.textScaleOf(setting())
end

function Comfort.textScale(size: number?, scale: number?): number
	return if LiveFlags.isOn(Comfort.TEXT_SIZE_FLAG) then Comfort.textGrown(size, scale) else 1
end

function Comfort.textAdded(scale: number?): number
	if not (LiveFlags.isOn(Comfort.TEXT_SIZE_FLAG) and LiveFlags.isOn(Comfort.TRUE_FLAG)) then
		return 0
	end
	return Comfort.textAddedOf(setting()) / math.max(scale or Comfort.screenScale(), 0.01)
end

function Comfort.onTextScaleChanged(fn: (number) -> ())
	local function changed()
		fn(Comfort.textScale())
	end
	pcall(function()
		GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(changed)
	end)
	for _, flag in { Comfort.TEXT_SIZE_FLAG, Comfort.TRUE_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(changed)
	end
end

-- (textFloorTrue, issue 4517) Kit tells it when the least size of words already drawn changed.
local floorHeard: { () -> () } = {}
function Comfort.onFloorChanged(fn: () -> ())
	table.insert(floorHeard, fn)
end

function Comfort.floorChanged()
	for _, fn in floorHeard do
		fn()
	end
end

-- The product of the UIScales `piece` is drawn under; `rest` leaves out Motion's, which ends at 1.
local MOTION = "MotionScale" -- the UIScale UI/Motion pops and presses a piece with
local function scaleUnder(piece: Instance, rest: boolean): number
	local scale = 1
	local at: Instance? = piece
	while at ~= nil and not at:IsA("LayerCollector") do
		local found = at:FindFirstChildOfClass("UIScale") :: UIScale?
		if found and not (rest and found.Name == MOTION) then
			scale *= found.Scale
		end
		at = at.Parent
	end
	return scale
end

function Comfort.scaleOf(piece: Instance): number
	return scaleUnder(piece, false)
end

-- The scale a piece rests at: without the pop it opens with (the pixels Roblox adds are divided by it, so words drawn
-- in the middle of a pop kept another outline than ones drawn after it, issue 4673), and the screen's while another
-- scale is still near 0 (it made words count as hundreds of px tall, issue 4512).
local POPPING = 0.6 -- no window, press or squash rests under this
function Comfort.restScaleOf(piece: Instance): number
	local scale = scaleUnder(piece, true)
	return if scale < POPPING then Comfort.screenScale() else scale
end

function Comfort.input(): Enum.PreferredInput
	return UserInputService.PreferredInput
end

function Comfort.onInputChanged(fn: (Enum.PreferredInput) -> ()): RBXScriptConnection
	return UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		fn(UserInputService.PreferredInput)
	end)
end

return Comfort
