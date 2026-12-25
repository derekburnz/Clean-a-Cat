--!strict
-- PadPop (switch padPops, issue 4378): a card or list that opens on top of an open window takes a controller's
-- selection while it is up: the selection moves onto it and cannot leave it, B closes it alone (the window under it
-- stays), and the selection goes back to the button that opened it. The Index's popout does the same by itself.
-- Nothing happens on touch or with a mouse, or with the switch off.
--
--   PadPop.open(pop, first, back)   `pop` is up: select `first` in it; back() closes it, called by B
--   PadPop.close(pop, to)           `pop` is gone: B is the window's again, and `to` is selected
--   PadPop.back()                   what B does (the UI gate calls it)
--   PadPop.isOpen(pop)              `pop` holds the selection now
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local GamepadNav = require(script.Parent:WaitForChild("GamepadNav"))

local PadPop = {}

PadPop.FLAG = "padPops"
PadPop.ACTION = "CleanACatPadPop"
PadPop.PRIORITY = GamepadNav.PRIORITY + 10 -- before the window's own B

local up: GuiObject? = nil
local goBack: (() -> ())? = nil

-- What B does: closes what is up; false when nothing is.
function PadPop.back(): boolean
	local back = goBack
	if up == nil or back == nil then
		return false
	end
	back()
	return true
end

local function pressed(
	_action: string,
	state: Enum.UserInputState,
	_input: InputObject
): Enum.ContextActionResult
	return if state == Enum.UserInputState.Begin and PadPop.back()
		then Enum.ContextActionResult.Sink
		else Enum.ContextActionResult.Pass
end

local function choose(button: GuiObject)
	pcall(function()
		GuiService.SelectedObject = button
	end)
end

-- whether `object` and all that holds it show
local function showing(object: GuiObject): boolean
	local at: Instance? = object
	while at and at:IsA("GuiObject") do
		if not (at :: GuiObject).Visible then
			return false
		end
		at = at.Parent
	end
	return at ~= nil
end

function PadPop.open(pop: GuiObject, first: GuiObject, back: () -> ())
	if not LiveFlags.isOn(PadPop.FLAG) or Comfort.input() ~= Enum.PreferredInput.Gamepad then
		return
	end
	if up == nil then
		ContextActionService:BindActionAtPriority(
			PadPop.ACTION,
			pressed,
			false,
			PadPop.PRIORITY,
			Enum.KeyCode.ButtonB
		)
	end
	up, goBack = pop, back
	pop.SelectionGroup = true
	pop.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	pop.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	pop.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	pop.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	choose(first)
end

function PadPop.close(pop: GuiObject, to: GuiObject?)
	if up ~= pop then
		return
	end
	up, goBack = nil, nil
	ContextActionService:UnbindAction(PadPop.ACTION)
	if to and showing(to) and Comfort.input() == Enum.PreferredInput.Gamepad then
		choose(to)
	end
end

function PadPop.isOpen(pop: GuiObject): boolean
	return up == pop
end

return PadPop
