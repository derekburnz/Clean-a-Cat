--!strict
-- WatchHand: the hand that shows the game's owner where the player he spectates points and presses in their wash (switch
-- ownerSpectateWash, issue 4754, Spa/WashWatch). The game's pointing hand with its fingertip on the spot: a little
-- below it while nothing is pressed, down on it with a white ring round the fingertip while they press. It only
-- shows, and never takes a touch.
--
--   WatchHand.set(at, pressed)   `at` in the whole window's px (Camera:WorldToViewportPoint), nil takes it away
local Players = game:GetService("Players")

local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))

local WatchHand = {}

WatchHand.NAME = "WatchHand"
WatchHand.HAND = 64 -- design px
WatchHand.RING = 44 -- design px
WatchHand.LIFT = 0.18 -- of the hand: how far it is off the spot while nothing is pressed

type Parts = { layer: ScreenGui, holder: Frame, hand: Frame, ring: Frame }
local parts: Parts? = nil

local function build(): Parts?
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local layer = Instance.new("ScreenGui")
	layer.Name = WatchHand.NAME
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = true
	layer.DisplayOrder = 30 -- over the wash's step list, under the spectate bar
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local holder = Instance.new("Frame")
	holder.Name = "Spot"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Active = false
	holder.Parent = layer
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.BackgroundColor3 = Kit.WHITE
	ring.BackgroundTransparency = 0.45
	ring.Active = false
	Kit.corner(ring, UDim.new(0.5, 0))
	Kit.stroke(ring, 3)
	ring.Parent = holder
	local hand = Instance.new("Frame")
	hand.Name = "Hand"
	hand.BackgroundTransparency = 1
	hand.AnchorPoint = Vector2.new(0.5, 0.5)
	hand.Rotation = 90 -- the left-pointing hand turned to point up, as the show-how hand
	hand.ZIndex = 2
	hand.Active = false
	hand.Parent = holder
	Icons.draw("Pointer", hand)
	layer.Parent = playerGui
	return { layer = layer, holder = holder, hand = hand, ring = ring }
end

function WatchHand.set(at: Vector2?, pressed: boolean)
	local p = parts
	if at == nil then
		parts = nil
		if p then
			p.layer:Destroy()
		end
		return
	end
	if p == nil then
		p = build()
		parts = p
		if p == nil then
			return
		end
	end
	local made = p :: Parts
	local scale = Kit.screenScale()
	local side = WatchHand.HAND * scale * (if pressed then 0.9 else 1)
	local ring = WatchHand.RING * scale
	made.holder.Position = UDim2.fromOffset(at.X, at.Y)
	made.hand.Size = UDim2.fromOffset(side, side)
	made.hand.Position =
		UDim2.fromOffset(0, side / 2 + (if pressed then 0 else side * WatchHand.LIFT))
	made.ring.Size = UDim2.fromOffset(ring, ring)
	made.ring.Visible = pressed
end

return WatchHand
