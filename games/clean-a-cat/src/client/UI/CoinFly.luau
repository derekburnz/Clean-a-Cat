--!strict
-- CoinFly: coins fly from a reward on screen into the coin balance (switch goalAutoClaim, issue 3334; Derek
-- 2026-12-16: "a money animation going into up into balance"). It only shows a payment the server has already made:
-- it changes no number and sends nothing. The pill's own bump, count up and sound are Effects/CoinBump's.
--
--   CoinFly.play(from, amount)   GoalAutoRules.coins(amount) coins leave `from` one after another and land on the
--                                HUD's coin picture. Nothing with Reduced Motion or Less sparkle (UI/Comfort), or when
--                                either end is not on screen.
--   CoinFly.flying()             how many coins are in the air (for the UI gate)
--
-- The coins are drawn in the coin picture's own ScreenGui, over everything in it, and never take a tap.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local GoalAutoRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GoalAutoRules"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local CoinFly = {}

local TARGET = "CoinIcon" -- the HUD coin pill's picture (HUD/init)
local inAir = 0

local function seen(piece: GuiObject): boolean
	local up: Instance? = piece
	while up do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		if up:IsA("ScreenGui") then
			return up.Enabled
		end
		up = up.Parent
	end
	return false
end

-- The HUD's coin picture while it shows, or nil (the wash screen hides the coins).
local function target(): GuiObject?
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if gui == nil then
		return nil
	end
	for _, piece in gui:GetDescendants() do
		if piece.Name == TARGET and piece:IsA("GuiObject") then
			local found = piece :: GuiObject
			if seen(found) and found.AbsoluteSize.X > 0 then
				return found
			end
		end
	end
	return nil
end

local function middle(piece: GuiObject): Vector2
	return piece.AbsolutePosition + piece.AbsoluteSize / 2
end

function CoinFly.flying(): number
	return inAir
end

function CoinFly.play(from: GuiObject, amount: number)
	local count = GoalAutoRules.coins(amount)
	if count == 0 or Comfort.reducedMotion() or Comfort.lessSparkle() or not seen(from) then
		return
	end
	local goal = target()
	local screen = if goal then goal:FindFirstAncestorWhichIsA("ScreenGui") else nil
	if goal == nil or screen == nil then
		return
	end
	local layer = Instance.new("Frame")
	layer.Name = "CoinFly"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 200
	layer.Active = false
	layer.Parent = screen
	local size = GoalAutoRules.SIZE * Kit.screenScale()
	local coins: { Frame } = {}
	for index = 1, count do
		local coin = Instance.new("Frame")
		coin.Name = `Coin{index}`
		coin.BackgroundTransparency = 1
		coin.AnchorPoint = Vector2.new(0.5, 0.5)
		coin.Size = UDim2.fromOffset(size, size)
		coin.Visible = false
		coin.ZIndex = 200
		coin.Parent = layer
		Icons.draw("Coins", coin)
		coins[index] = coin
	end
	inAir += count
	local start = os.clock()
	local total = GoalAutoRules.total(count)
	local stepping: RBXScriptConnection? = nil
	local function finish()
		if stepping then
			stepping:Disconnect()
			stepping = nil
			inAir -= count
			layer:Destroy()
		end
	end
	stepping = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t >= total or goal.Parent == nil or from.Parent == nil then
			finish()
			return
		end
		-- both ends are read each frame: the card and the pill may move (a phone turned, the away line going)
		local origin = layer.AbsolutePosition
		local a, b = middle(from) - origin, middle(goal) - origin
		local way = b - a
		local across = Vector2.new(-way.Y, way.X) -- a quarter turn of the path: the side a coin bows to
		for index, coin in coins do
			local along, bow, shows = GoalAutoRules.at(t, index)
			coin.Visible = shows > 0
			if shows > 0 then
				local at = a + way * along + across * bow
				coin.Position = UDim2.fromOffset(at.X, at.Y)
				local icon = coin:FindFirstChild("Icon")
				if icon and icon:IsA("ImageLabel") then
					(icon :: ImageLabel).ImageTransparency = 1 - shows
				end
			end
		end
	end)
end

return CoinFly
