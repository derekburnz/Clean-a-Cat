--!strict
-- ClaimCoins: the wash recap's Claim! pays out where the player can see it (switch claimCoins, issue 3770; Derek
-- 2026-12-21: "have a satisfying 'claim" click instead with sound/vfx of money going into balance after claim is
-- clciekd"). The server paid the wash's coins when it ended, so the timings and the pure parts are ClaimCoinsRules.
--
--   on its way  RecapController calls ClaimCoins.recapComing(recap, wait) as the wash's recap arrives: the coin pill
--               holds the balance less the card's total (Effects/CoinBump.hold) until the card closes
--   Claim!      the click and the reward chime, a gold flash at the card's total, then COUNT gold coins arc from the
--               total into the coin pill one GAP apart; as the first lands the pill lets go and counts up with its
--               bump and coinPop
--   other close the X, a waiting cat's face, the switch going off: the pill lets go at once (it counts up, no flight)
--   comfort     Reduced Motion: no flash and no flight, the click and the count-up only. Less sparkle: half the coins.
--   safety      a recap that never shows lets go SAFETY seconds past its wait
--
-- Client only and cosmetic: it fires no remote and changes no coin.
--
--   ClaimCoins.start(ui, isOn)              binds once; isOn() is read as a recap arrives
--   ClaimCoins.recapComing(recap, wait)     a customer's recap is on its way, shown in about `wait` seconds
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Audio = require(Client:WaitForChild("Audio"))
local CoinBump = require(script.Parent:WaitForChild("CoinBump"))
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local SoundTidy = require(Client:WaitForChild("Audio"):WaitForChild("SoundTidy"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local R = require(Shared:WaitForChild("ClaimCoinsRules"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))

local ClaimCoins = {}

ClaimCoins.FLAG = R.FLAG
ClaimCoins.FLASH = 0.3 -- seconds of the gold flash at the total

local started = false
local ui: any = nil
local isOnNow: () -> boolean = function(): boolean
	return false
end
local holding: RecapRules.Recap? = nil -- the recap whose coins the pill holds back
local stamp = 0

local function release()
	if holding ~= nil then
		holding = nil
		CoinBump.hold(nil)
	end
end

local function balance(): number
	local raw = Players.LocalPlayer:GetAttribute(Wallet.ATTRIBUTE)
	return if type(raw) == "number" and raw == raw then raw else 0
end

local function screenScale(): number
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return math.clamp(math.min(view.X / 1280, view.Y / 720), 0.75, 1.3)
end

-- Where the coins land: the pill's coin, or the top right corner while the pill is still stepping back in.
local function target(): Vector2
	local spot = ui and ui.coinSpot()
	if spot then
		return spot
	end
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return Vector2.new(view.X - 90 * screenScale(), 34 * screenScale())
end

local function fly(from: Vector2, total: number)
	local count = R.count(total)
	if Comfort.lessSparkle() then
		count = math.max(3, math.ceil(count / 2))
	end
	local scale = screenScale()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CleanACat_Fx_ClaimCoins"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60
	gui.IgnoreGuiInset = true -- AbsolutePosition is from the top of the screen, inset and all
	local flash = Instance.new("ImageLabel")
	flash.Name = "Flash"
	flash.BackgroundTransparency = 1
	flash.AnchorPoint = Vector2.new(0.5, 0.5)
	flash.Position = UDim2.fromOffset(from.X, from.Y)
	flash.Image = Icons.IMAGES.Sparkle
	flash.ImageColor3 = Color3.fromHex("FFD95A")
	flash.ScaleType = Enum.ScaleType.Fit
	flash.Parent = gui
	local coins: { ImageLabel } = {}
	for i = 1, count do
		local coin = Instance.new("ImageLabel")
		coin.Name = "Coin" .. i
		coin.BackgroundTransparency = 1
		coin.AnchorPoint = Vector2.new(0.5, 0.5)
		coin.Image = Icons.IMAGES.Coins
		coin.ScaleType = Enum.ScaleType.Fit
		coin.Visible = false
		coin.ZIndex = 2
		coin.Parent = gui
		coins[i] = coin
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local began = os.clock()
	local landed = 0
	local length = R.length(count)
	local connection: RBXScriptConnection? = nil
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - began
		if t >= length + 0.05 or gui.Parent == nil then
			if connection then
				connection:Disconnect()
				connection = nil
			end
			gui:Destroy()
			release()
			return
		end
		local f = math.clamp(t / ClaimCoins.FLASH, 0, 1)
		local flashPx = (40 + 80 * f) * scale
		flash.Size = UDim2.fromOffset(flashPx, flashPx)
		flash.ImageTransparency = f
		flash.Rotation = 45 * f
		local to = target()
		for i, coin in coins do
			local k = R.along(t, i)
			if k >= 1 then
				coin.Visible = false
				if i > landed then
					landed = i
					if i == 1 then
						release() -- the pill bumps, counts up and plays coinPop as the first coin goes in
					end
				end
			elseif k > 0 then
				local at = R.spot(from, to, R.scatter(i, count, R.SPREAD * scale), k)
				local px = R.SIZE * scale * R.scale(k)
				coin.Visible = true
				coin.Position = UDim2.fromOffset(at.X, at.Y)
				coin.Size = UDim2.fromOffset(px, px)
				coin.Rotation = 25 * math.sin((t + i) * 9)
			end
		end
	end)
end

function ClaimCoins.recapComing(recap: RecapRules.Recap, wait: number)
	if not started or recap.mascot or not isOnNow() then
		return
	end
	local total = RecapRules.total(recap)
	if total <= 0 then
		return
	end
	holding = recap
	stamp += 1
	local mine = stamp
	CoinBump.hold(R.held(balance(), total))
	task.delay(math.max(0, wait) + R.SAFETY, function()
		-- a card that never showed (it failed, or the switch went off) lets the coins go
		if stamp == mine and holding == recap and not (ui and ui.recapOpen()) then
			release()
		end
	end)
end

function ClaimCoins.start(uiModule: any, isOn: () -> boolean)
	if started then
		return
	end
	started = true
	ui = uiModule
	isOnNow = isOn
	ui.onRecapClosing(function(how: string?, recap: RecapRules.Recap, from: Vector2?)
		if holding == nil then
			return
		end
		if how ~= "claim" then
			release()
			return
		end
		-- (soundTidy, issue 4394) the tap has its own click already (Audio/UiSounds, switch tapSound)
		if SoundTidy.claimClick(LiveFlags.isOn(SoundTidy.FLAG), LiveFlags.isOn("tapSound")) then
			Audio.play("uiClick")
		end
		Audio.play("giftClaim")
		if from == nil or Comfort.reducedMotion() then
			release()
			return
		end
		fly(from, RecapRules.total(recap))
	end)
end

return ClaimCoins
