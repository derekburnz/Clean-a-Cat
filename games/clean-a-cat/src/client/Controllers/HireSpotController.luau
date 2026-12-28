--!strict
-- HireSpotController (switch hireSpot, issues 4708 and 4709): reads the facts HireSpotRules asks for five times a second
-- and shows or hides the lit Helpers button (UI/HireSpot). A window that opens and a cat picked up take it away in the
-- same frame. It opens nothing and presses nothing for the player. With the switch off: no work and no light.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local HireSpotRules = require(Shared:WaitForChild("HireSpotRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Client = script.Parent.Parent
local Arrow = require(Client:WaitForChild("UI"):WaitForChild("GuideArrow"))
local Hints = require(Client:WaitForChild("UI"):WaitForChild("Hints"))
local HireSpot = require(Client:WaitForChild("UI"):WaitForChild("HireSpot"))
local LoadingScreen = require(Client:WaitForChild("UI"):WaitForChild("LoadingScreen"))
local UI = require(Client:WaitForChild("UI"))

local HireSpotController = {}

local CHECK_SECONDS = 0.2

local player = Players.LocalPlayer
local scrub: any = nil -- ScrubController: a wash step under way
local opened = false -- Helpers was opened since the quest came up
local since: number? = nil

local wire: () -> () -- defined below

-- One look; Start runs it five times a second, the UI gate's scene by hand.
function HireSpotController.check()
	local on = LiveFlags.isOn(HireSpotRules.FLAG)
	if not on and not HireSpot.isShown() then
		since = nil
		return -- switch off: no work
	end
	wire()
	local step = GuideRules.stepNow(player:GetAttribute(GuideRules.AT_ATTRIBUTE), LiveFlags.isOn)
	local id = if step then step.id else nil
	if id ~= HireSpotRules.STEP then
		opened, since = false, nil
		HireSpot.hide()
		return
	end
	local button = UI.sideButton(HireSpotRules.WINDOW)
	local now = os.clock()
	since = HireSpotRules.track(
		since,
		HireSpotRules.due({
			on = on,
			step = id,
			ready = player:GetAttribute(GuideRules.READY_ATTRIBUTE) == true,
			opened = opened,
			pointed = button ~= nil and Arrow.pointed() == button,
			hints = Hints.shown(),
			carrying = player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS,
			washing = UI.washing()
				or (scrub ~= nil and HireSpotRules.washing(scrub.stage(), scrub.leaving())),
			busy = UI.busy() or UI.bubbleShown() or LoadingScreen.up(),
		}),
		now
	)
	if button and HireSpotRules.shows(since, now) then
		HireSpot.show(button)
	else
		HireSpot.hide()
	end
end

-- What takes it away in the same frame. Once only, from the first look with the switch on.
local wired = false
function wire()
	if wired then
		return
	end
	wired = true
	UI.onOpened(function(name: string)
		if name == HireSpotRules.WINDOW then
			opened = true
		end
	end)
	local function look()
		if HireSpot.isShown() then
			HireSpotController.check()
		end
	end
	UI.onWindowsChanged(look)
	player:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(look)
	player:GetAttributeChangedSignal(GuideRules.AT_ATTRIBUTE):Connect(look)
	player:GetAttributeChangedSignal(GuideRules.READY_ATTRIBUTE):Connect(look)
end

function HireSpotController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
end

function HireSpotController.Start()
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			HireSpotController.check()
		end
	end)
end

return HireSpotController
