--!strict
-- ClaimPointController (switch firstClaimArrow, issue 4475): the yellow arrow (UI/GuideArrow) on the goal card's Claim
-- while a new player's first quest waits for its tap. ClaimPointRules says when; this reads the facts and holds the
-- arrow.
--   * It takes the arrow only while no other caller has it, clears only its own, and lets it go the moment Claim is
--     tapped, a cat is picked up or a window opens.
--   * While it shows, the opening's edge arrow and the task finger wait (UI/ArrowRoom), so one thing is pointed at.
-- Nothing opens by itself and nothing is pressed for the player. With the switch off: no work and no arrow.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local ClaimPointRules = require(Shared:WaitForChild("ClaimPointRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Client = script.Parent.Parent
local Arrow = require(Client:WaitForChild("UI"):WaitForChild("GuideArrow"))
local Hints = require(Client:WaitForChild("UI"):WaitForChild("Hints"))
local UI = require(Client:WaitForChild("UI"))

local ClaimPointController = {}

local CHECK_SECONDS = 0.2

local player = Players.LocalPlayer
local mine: GuiObject? = nil -- the button the arrow points at for us, while the arrow is ours

-- Looks at the facts once and moves the arrow to match. Also the UI gate's way to play a moment (its scenes call it).
function ClaimPointController.check()
	local on = LiveFlags.isOn(ClaimPointRules.FLAG)
	if mine == nil and not on then
		return -- switch off: no work
	end
	local pointed = Arrow.pointed()
	if mine ~= nil and pointed ~= mine then
		mine = nil -- another caller moved or cleared the arrow: it is theirs now
	end
	local at = player:GetAttribute(GuideRules.AT_ATTRIBUTE)
	local want: GuiObject? = nil
	if on and ClaimPointRules.first(at) then
		local button = UI.claimButton()
		local due = ClaimPointRules.due({
			on = on,
			at = at,
			hints = Hints.shown(),
			carrying = player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS,
			busy = UI.recapOpen() or UI.anyWindowOpen(),
			target = button ~= nil,
			free = pointed == nil or pointed == mine,
		})
		want = if due then button else nil
	end
	if want == mine then
		return
	end
	if mine ~= nil or (want ~= nil and pointed == nil) then
		Arrow.point(want, "claim", {
			can = function(): boolean
				return UI.claimButton() ~= nil
			end,
			done = function(): boolean
				return not ClaimPointRules.first(player:GetAttribute(GuideRules.AT_ATTRIBUTE))
			end,
		})
		mine = want
	end
end

-- The arrow goes in the frame of the tap. Once only; Start calls it, and so does the UI gate, which runs no check loop.
local wired = false
function ClaimPointController.wire()
	if wired then
		return
	end
	wired = true
	UI.onGuidePress(function(_kind: string, _id: string?)
		if mine ~= nil then
			ClaimPointController.check()
		end
	end)
end

function ClaimPointController.Init(_controllers: { [string]: any }) end

function ClaimPointController.Start()
	ClaimPointController.wire()
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			ClaimPointController.check()
		end
	end)
end

return ClaimPointController
