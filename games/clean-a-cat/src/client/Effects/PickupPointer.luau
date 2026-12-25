--!strict
-- PickupPointer: a small bouncing pointer over the cat to take (switch pickupPointer, issue 1902; Derek on 2026-12-06:
-- "this arrow for pointing at pickup pet kinda sucks also"). The guide line to the cat waiting at the counter (doorLead,
-- FloorTrail's band and arrowhead) stretched over the floor through the counter and the player. With this switch on,
-- CarryController shows this instead: the game's one pointer (the HUD's Pointer icon, as FloorTrail's goal arrow and
-- the tutorial paws use it) turned to point down, small, bouncing just over the cat, and nothing on the floor. It
-- hides while the player is within NEAR studs of the cat (they have found it) and comes back if they walk off.
-- (switch arrowClear, issue 3884) It also hides while another yellow arrow shows (UI/ArrowRoom).
-- Reduced Motion: it holds still. Client only and cosmetic: it never collides, catches a ray or touches anything.
--
--   PickupPointer.FLAG
--   PickupPointer.show(spot, why)   points at the cat at `spot` until hidden (a second show moves it), or until `why`
--                              says it cannot be taken now or is taken (switch arrowGate, ArrowGateRules)
--   PickupPointer.hide()
--   PickupPointer.target() -> Vector3?   the spot it points at while shown
--   PickupPointer.bob(t, still) -> number      pure: studs over its rest at t seconds
--   PickupPointer.seen(feet, spot) -> boolean  pure: whether the player is near enough that it hides
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local PickupPointer = {}

PickupPointer.FLAG = "pickupPointer"
PickupPointer.SIZE = 64 -- px: the pointer's box (FloorTrail's plain arrow is 72, its goal arrow 110)
PickupPointer.HEIGHT = 3.2 -- studs over the cat's spot: just over a held cat's head
PickupPointer.BOB = 0.45 -- studs
PickupPointer.PERIOD = 0.6 -- seconds a bounce takes
PickupPointer.NEAR = 7 -- studs, flat: nearer than this the player has found the cat
local NAME = "CleanACat_Fx_PickupPointer"

function PickupPointer.bob(t: number, still: boolean): number
	if still then
		return 0
	end
	return PickupPointer.BOB * math.abs(math.sin(t * math.pi / PickupPointer.PERIOD))
end

function PickupPointer.seen(feet: Vector3?, spot: Vector3): boolean
	if feet == nil then
		return false
	end
	return Vector3.new(feet.X - spot.X, 0, feet.Z - spot.Z).Magnitude < PickupPointer.NEAR
end

local anchor: Part? = nil
local gui: BillboardGui? = nil
local spotAt: Vector3? = nil
local stepping: RBXScriptConnection? = nil
local began = 0

function PickupPointer.hide()
	if stepping then
		stepping:Disconnect()
		stepping = nil
	end
	if anchor then
		anchor:Destroy()
	end
	anchor, gui, spotAt = nil, nil, nil
end

function PickupPointer.target(): Vector3?
	return spotAt
end

function PickupPointer.show(spot: Vector3, why: ArrowGateRules.Why)
	PickupPointer.hide()
	if not ArrowGateRules.may(why, LiveFlags.isOn) then
		return
	end
	local stays = ArrowGateRules.watch(why, LiveFlags.isOn)
	local Client = script.Parent.Parent
	local Effects = require(script.Parent) :: any
	local Icons =
		require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons")) :: any
	local ArrowRoom = require(Client:WaitForChild("UI"):WaitForChild("ArrowRoom")) :: any
	local part = Instance.new("Part")
	part.Name = NAME
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.CFrame = CFrame.new(spot)
	local board = Instance.new("BillboardGui")
	board.Name = "Pointer"
	board.Adornee = part
	board.AlwaysOnTop = true -- seen over the counter; it is small and sits over the cat, never over the player
	board.LightInfluence = 0
	board.Size = UDim2.fromOffset(PickupPointer.SIZE, PickupPointer.SIZE)
	board.StudsOffsetWorldSpace = Vector3.new(0, PickupPointer.HEIGHT, 0)
	board.Parent = part
	local box = Instance.new("Frame")
	box.Name = "IconBox"
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(1, 1)
	box.Rotation = -90 -- the left-pointing icon turned to point down at the cat
	box.Parent = board
	Icons.draw("Pointer", box)
	part.Parent = Workspace
	anchor, gui, spotAt = part, board, spot
	began = os.clock()
	stepping = RunService.RenderStepped:Connect(function()
		local g = gui
		if g == nil then
			return
		end
		if not stays(os.clock()) then
			PickupPointer.hide()
			return
		end
		local character = Players.LocalPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local feet = if root and root:IsA("BasePart") then (root :: BasePart).Position else nil
		g.Enabled = not PickupPointer.seen(feet, spot) and ArrowRoom.free("pickup")
		local lift = PickupPointer.bob(os.clock() - began, Effects.reducedMotion())
		g.StudsOffsetWorldSpace = Vector3.new(0, PickupPointer.HEIGHT + lift, 0)
	end)
end

return PickupPointer
