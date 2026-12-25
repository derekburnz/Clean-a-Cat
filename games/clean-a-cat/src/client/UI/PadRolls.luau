--!strict
-- PadRolls: a controller on the two roll pop ups that had none (switch padRolls, issue 4416, from the controller and
-- keyboard check 4412). The crate's pet roll says "Press to skip" and the town gift has a tick, an odds button and an
-- X, but neither is a window (UI/GamepadNav) or a RewardPop, so no button was ever ringed or bound. While such a pop up
-- is up its buttons are held here: each press runs the pop up's own action and goes no further, so A never presses a
-- HUD button behind it and never jumps. Touch, mouse and keyboard see no change. Client only.
--
--   PadRolls.showing() -> boolean            the switch is on and the player's last input was a gamepad: draw pictures
--   PadRolls.hold(layer, keys) -> () -> ()   holds `keys` ({ [KeyCode]: press }) until the returned function is called
--                                            or `layer` is destroyed; with the switch off nothing is held
--   PadRolls.badge(key, button, size)        the button's picture on the lower left corner of `button`, as a window's X
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local PadKey = require(script.Parent:WaitForChild("PadKey"))

local PadRolls = {}

PadRolls.FLAG = "padRolls"
PadRolls.ACTION = "CleanACat_PadRolls"
-- over a window's B (UI/GamepadNav, High + 10) and the recap's (UI/RecapPad, High + 15); the pop that comes up as the
-- pet roll goes (UI/RewardPop, High + 20) wins
PadRolls.PRIORITY = Enum.ContextActionPriority.High.Value + 18

local holds = 0 -- one action name for each hold, so an old one's end never lets go of a new one

function PadRolls.showing(): boolean
	return LiveFlags.isOn(PadRolls.FLAG) and Comfort.input() == Enum.PreferredInput.Gamepad
end

function PadRolls.hold(layer: Instance, keys: { [Enum.KeyCode]: () -> () }): () -> ()
	if not LiveFlags.isOn(PadRolls.FLAG) then
		return function() end
	end
	if PadRolls.showing() then
		-- a button still ringed behind the pop up would take the A
		pcall(function()
			GuiService.SelectedObject = nil
		end)
	end
	holds += 1
	local action = `{PadRolls.ACTION}{holds}`
	local codes: { Enum.KeyCode } = {}
	for code in keys do
		table.insert(codes, code)
	end
	ContextActionService:BindActionAtPriority(
		action,
		function(
			_name: string,
			state: Enum.UserInputState,
			input: InputObject
		): Enum.ContextActionResult
			local press = keys[input.KeyCode]
			if state == Enum.UserInputState.Begin and press then
				press()
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		PadRolls.PRIORITY,
		table.unpack(codes)
	)
	local held = true
	local function letGo()
		if held then
			held = false
			ContextActionService:UnbindAction(action)
		end
	end
	layer.Destroying:Connect(letGo)
	return letGo
end

function PadRolls.badge(key: Enum.KeyCode, button: GuiObject, size: number)
	local badge = PadKey.new(key, size, "PadKey")
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(0, 5, 1, -5)
	badge.ZIndex = button.ZIndex + 5
	badge.Parent = button
end

return PadRolls
