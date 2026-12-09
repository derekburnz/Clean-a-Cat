--!strict
-- LockLook (switch lockDark, issue 2601; Derek 2026-12-09: "make things that are locked darkened more so it actually
-- looks locked and not purchasable"). One look for a locked row or card in any menu, so a kid sees "not yet" from the
-- picture alone: a dark ink shade over the whole card, a big lock on the white round over the item's picture, and
-- what opens it (the pictures, or the spa tier's number on a WHITE disc, never the gold one that read as a coin price)
-- lifted bright above the shade. Off: each menu's own lighter grey, as before.
--
--   LockLook.on()                          the switch
--   LockLook.shade(card, radius)           the dark shade over `card` (under the lifted pieces)
--   LockLook.lift(gui)                     puts a piece above the shade
--   LockLook.bigLock(parent, side, center) the lock on a white round, `side` design px, centred at `center`
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local LockLook = {}

LockLook.FLAG = "lockDark"
LockLook.SHADE = Color3.fromHex("2B1B3D") -- the ink, so it darkens the white and pink theme without greying it
LockLook.SHADE_SEE = 0.42 -- the shade's transparency: the item still shows, plainly not ready
LockLook.TIER_FILL = Color3.fromHex("FFFFFF") -- the "opens at tier N" disc on a locked row
local SHADE_Z = 20
local LIFT_Z = 21

function LockLook.on(): boolean
	return LiveFlags.isOn(LockLook.FLAG)
end

function LockLook.shade(card: GuiObject, radius: number): Frame
	local shade = Instance.new("Frame")
	shade.Name = "LockShade"
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = LockLook.SHADE
	shade.BackgroundTransparency = LockLook.SHADE_SEE
	shade.ZIndex = SHADE_Z
	shade.Active = false
	Kit.corner(shade, UDim.new(0, radius))
	shade.Parent = card
	return shade
end

function LockLook.lift(gui: GuiObject)
	gui.ZIndex = LIFT_Z
end

function LockLook.bigLock(parent: GuiObject, side: number, center: UDim2): Frame
	local round = Instance.new("Frame")
	round.Name = "BigLock"
	round.AnchorPoint = Vector2.new(0.5, 0.5)
	round.Position = center
	round.Size = UDim2.fromOffset(side, side)
	round.BackgroundColor3 = Kit.WHITE
	round.BorderSizePixel = 0
	round.ZIndex = LIFT_Z
	Kit.corner(round, UDim.new(0.5, 0))
	Kit.stroke(round, 3)
	local art = Instance.new("Frame")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.72, 0.72)
	art.Parent = round
	Icons.draw("Lock", art)
	round.Parent = parent
	return round
end

return LockLook
