--!strict
-- RecapPad: B on the wash recap card's X (switch padGaps, issue 3707, from the live bug hunt in Studio's Controller
-- Emulator: "the reward card's close X has no B badge (other windows show it)"). Every window's X wears B's picture
-- on a gamepad and B closes it (UI/Window padBack, UI/GamepadNav), but the recap card is not one of those windows, so
-- its X showed no button and B did nothing. With the switch and gamepadNav on and a gamepad in the player's hands the
-- X wears the same small B badge (UI/PadKey) on its lower left corner, and B closes the card as the X does. Mouse
-- and touch never see it. Client only.
--
--   RecapPad.attach(close, isOpen, onBack)   `close` the card's X; `isOpen()` whether the full card shows now;
--                                            `onBack()` closes it as the X does
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local PadKey = require(script.Parent:WaitForChild("PadKey"))

local RecapPad = {}

RecapPad.FLAG = "padGaps"
RecapPad.NAV_FLAG = "gamepadNav" -- B closes windows only with it on, so the recap follows it
RecapPad.ACTION = "CleanACat_RecapBack"
RecapPad.BADGE = 26 -- design px, as Window.PAD_BACK
-- over GamepadNav's B (High + 10); it passes the press on whenever the card is not open
RecapPad.PRIORITY = Enum.ContextActionPriority.High.Value + 15

local function on(): boolean
	return LiveFlags.isOn(RecapPad.FLAG) and LiveFlags.isOn(RecapPad.NAV_FLAG)
end

function RecapPad.attach(close: GuiObject, isOpen: () -> boolean, onBack: () -> ())
	local badge = PadKey.new(Enum.KeyCode.ButtonB, RecapPad.BADGE, "PadBack")
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(0, 5, 1, -5)
	badge.ZIndex = close.ZIndex + 1
	badge.Visible = false
	badge.Parent = close

	local function back(
		_action: string,
		state: Enum.UserInputState,
		_input: InputObject
	): Enum.ContextActionResult
		if state ~= Enum.UserInputState.Begin or not on() or not isOpen() then
			return Enum.ContextActionResult.Pass
		end
		onBack()
		return Enum.ContextActionResult.Sink
	end

	local bound = false
	local function sync()
		local want = on()
		badge.Visible = want and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		if want == bound then
			return
		end
		bound = want
		if want then
			ContextActionService:BindActionAtPriority(
				RecapPad.ACTION,
				back,
				false,
				RecapPad.PRIORITY,
				Enum.KeyCode.ButtonB
			)
		else
			ContextActionService:UnbindAction(RecapPad.ACTION)
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(sync)
	for _, flag in { RecapPad.FLAG, RecapPad.NAV_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(sync)
	end
	sync()
end

return RecapPad
