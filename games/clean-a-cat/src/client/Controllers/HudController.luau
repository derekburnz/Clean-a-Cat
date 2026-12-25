--!strict
-- HudController: feeds the game HUD (UI/HUD, switch gameHud, #210) from the state other code owns. The coins come
-- from the Player attribute the server mirrors (Wallet.ATTRIBUTE, Services/WalletService), and the wash step and its
-- fill bar from ScrubController.stageChanged and meterChanged. It only shows things; it fires no remotes.
-- (switch awayCoins, issue 1568) It also shows the join's "+1,240 while away" under the coin pill once, from the
-- Player attribute the server sets (AwayRules.ATTRIBUTE), for AwayRules.SHOW_SECONDS or until the first tap.
-- (switch awaySeen, issue 4448) Both start once the loading screen and Roblox's pre-roll ad are gone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local AdHold = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AdHold"))
local AwayRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AwayRules"))
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local HelperAwayRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HelperAwayRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local LoadingScreen = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("LoadingScreen"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local Wallet = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Wallet"))

local TAP_GRACE = 0.5 -- seconds the line ignores taps for, so the tap that was already under way does not end it

local HudController = {}

local scrub: any = nil

function HudController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
end

function HudController.Start()
	local player = Players.LocalPlayer
	local function showCoins()
		UI.setCoins(player:GetAttribute(Wallet.ATTRIBUTE))
	end
	player:GetAttributeChangedSignal(Wallet.ATTRIBUTE):Connect(showCoins)
	showCoins()

	-- (switch awayCoins, issue 1568) once a visit: the line shows as the server's total arrives, follows it while it
	-- still grows (the jar's part and the window's come one after the other), and goes after its time or a tap
	local awayState = "waiting" -- "waiting", "showing", "done"
	-- (helperAway, issue 2785) the helpers earned part of it: their picture leads the line
	local function helpersPart(): boolean
		return LiveFlags.isOn(HelperAwayRules.FLAG)
			and player:GetAttribute(HelperAwayRules.ATTRIBUTE) == true
	end
	local function showAway()
		if awayState == "done" or not LiveFlags.isOn(AwayRules.FLAG) then
			return
		end
		local text = AwayRules.text(player:GetAttribute(AwayRules.ATTRIBUTE))
		if text == nil then
			return
		end
		UI.setAwayLine(text, nil, helpersPart())
		if awayState == "showing" then
			return
		end
		awayState = "showing"
		task.spawn(function()
			if not game:IsLoaded() then
				game.Loaded:Wait()
			end
			local covered = os.clock()
			while
				AwayRules.holds(
					LiveFlags.isOn(AwayRules.SEEN_FLAG),
					LoadingScreen.up(),
					AdHold.waiting(player),
					os.clock() - covered
				)
			do
				task.wait(0.1)
			end
			local began = os.clock()
			local tapped = false
			local taps = UserInputService.InputBegan:Connect(function(input: InputObject)
				local kind = input.UserInputType
				if
					os.clock() - began > TAP_GRACE
					and (
						kind == Enum.UserInputType.MouseButton1
						or kind == Enum.UserInputType.Touch
						or kind == Enum.UserInputType.Gamepad1
					)
				then
					tapped = true
				end
			end)
			while not tapped and os.clock() - began < AwayRules.SHOW_SECONDS do
				task.wait(0.1)
			end
			taps:Disconnect()
			awayState = "done"
			if not Comfort.reducedMotion() then
				local fadeFrom = os.clock()
				while os.clock() - fadeFrom < AwayRules.FADE_SECONDS do
					local now = AwayRules.text(player:GetAttribute(AwayRules.ATTRIBUTE))
					UI.setAwayLine(
						now,
						(os.clock() - fadeFrom) / AwayRules.FADE_SECONDS,
						helpersPart()
					)
					RunService.RenderStepped:Wait()
				end
			end
			UI.setAwayLine(nil)
		end)
	end
	player:GetAttributeChangedSignal(AwayRules.ATTRIBUTE):Connect(showAway)
	player:GetAttributeChangedSignal(HelperAwayRules.ATTRIBUTE):Connect(showAway)
	showAway()

	if scrub then
		scrub.stageChanged:Connect(function(stage: string?)
			UI.setWashStage(stage)
		end)
		scrub.planChanged:Connect(function(later: { string })
			UI.setWashPlan(later)
		end)
		UI.setWashPlan(scrub.plan())
		UI.setWashStage(scrub.stage())
		-- the bar that fills while the player works an area step (switch washMeter; ScrubController sends nil while
		-- it is off). Guarded, so this file works before and after ScrubController grows its meter.
		if scrub.meterChanged then
			scrub.meterChanged:Connect(function(fraction: number?, step: string?)
				UI.setWashMeter(fraction, step)
			end)
			UI.setWashMeter(scrub.meter())
		end
		-- the Walk button out of the close-up wash view (switch washView)
		scrub.walkChanged:Connect(function(shown: boolean)
			UI.setWalk(shown)
		end)
		UI.onWalk(function()
			scrub.stepOut()
		end)
		-- the Give up button of a wash (switch giveUp, issue 3363)
		scrub.giveUpChanged:Connect(function(shown: boolean, still: boolean?)
			UI.setGiveUp(shown, still)
		end)
		UI.onGiveUp(function()
			scrub.giveUp()
		end)
		-- the step's tool under the finger (switch toolCursor)
		scrub.pointerMoved:Connect(function(at: Vector2?, centre: Vector2?, head: Vector2?)
			UI.setToolPoint(at, centre, head)
		end)
		-- the "hold to clean" hand where the pointer rests on the cat (switch pressHand, issue 2597)
		if scrub.restingOnCat then
			scrub.restingOnCat:Connect(function(at: Vector2?)
				UI.setRestPoint(at)
			end)
		end
		-- the show-how tap on the next claw (switches washShowHow and clawSnip)
		if scrub.nextClaw then
			UI.setClawSource(scrub.nextClaw)
		end
		-- the hint on the part of the cat each step works on (switch hintOnCat)
		if scrub.hintSpot then
			UI.setHintSpot(scrub.hintSpot)
		end
		-- the hint's bow drag (switch stepHint)
		if scrub.nextBow then
			UI.setBowSource(scrub.nextBow)
		end
	end
end

return HudController
