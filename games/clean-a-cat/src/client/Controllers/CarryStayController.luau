--!strict
-- CarryStayController (switch carryStay, issue 4701): while a customer's cat is in the player's arms, the walk-in
-- spa's front and back have a wall that only this player's own game has, its glass doors stay shut for them, and at a
-- door they read one short line and the floor arrow leads to their tub. CarryStayRules says when and where.
--
-- Client only: a player's own game moves their character, so a wall there stops them and nobody else (visitors, helpers,
-- customers). It guards nothing: a player who gets past it gains nothing, the server takes a cat only at the tub.
-- The walls are there only while the cat is really held (CarryController.holding), so a carry that ends in any way, or
-- a cat that never came to the arms, leaves the way out open. With the switch off: no walls, no loop.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CarryStayRules = require(Shared:WaitForChild("CarryStayRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local Client = script.Parent.Parent
local FloorTrail = require(Client:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local GlassDoors = require(Client:WaitForChild("Effects"):WaitForChild("GlassDoors"))
local UI = require(Client:WaitForChild("UI"))

local CarryStayController = {}

CarryStayController.FOLDER = "CleanACat_CarryStay" -- in Workspace, on this client only

local player = Players.LocalPlayer
local carry: any = nil -- CarryController: whether the cat is held, and where the tub is
local folder: Folder? = nil
local walls: { Part } = {}
local solid = false
local leaving = false
local saidAt = -math.huge
local trail: Vector3? = nil -- where this controller's own floor arrow leads
local looping = false

local function inArms(): boolean
	return player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS
end

local function dropTrail()
	local mine = trail
	trail = nil
	if mine and FloorTrail.target() == mine then
		FloorTrail.hideOwn(mine)
	end
end

local function clear()
	local old = folder
	folder = nil
	table.clear(walls)
	if old then
		old:Destroy()
	end
	if solid then
		player:SetAttribute(GlassDoors.SHUT_ATTRIBUTE, nil)
	end
	solid, leaving = false, false
	dropTrail()
end

-- The walls stand on the player's plot at `frame`, solid or not.
local function stand(frame: CFrame, on: boolean)
	local parent = folder
	if parent == nil then
		local made = Instance.new("Folder")
		made.Name = CarryStayController.FOLDER
		for _, wall in CarryStayRules.walls() do
			local part = Instance.new("Part")
			part.Name = "Wall"
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false -- the camera, taps and the trail's ground rays pass
			part.CanTouch = false
			part.CastShadow = false
			part.Transparency = 1
			part.Size = wall.size
			part.Parent = made
			table.insert(walls, part)
		end
		made.Parent = Workspace
		folder = made
	end
	for index, wall in CarryStayRules.walls() do
		local part = walls[index]
		local at = frame * CFrame.new(wall.at)
		if part.CFrame ~= at then
			part.CFrame = at
		end
		if part.CanCollide ~= on then
			part.CanCollide = on
		end
	end
	if on ~= solid then
		solid = on
		player:SetAttribute(GlassDoors.SHUT_ATTRIBUTE, if on then true else nil)
	end
end

-- The floor arrow to the tub, unless one leads there already. It goes when the cat hops in or leaves the arms.
local function lead()
	local tub = SpaLayout.tubSpot(player).Position
	local shown = FloorTrail.target()
	if shown and (shown - tub).Magnitude < 0.5 then
		return
	end
	trail = tub
	FloorTrail.show(tub, {
		can = function(): boolean
			return carry ~= nil and carry.tubPoint() ~= nil
		end,
		done = function(): boolean
			return not inArms()
		end,
	}, nil, true)
end

-- One look. The loop runs it while a cat is in the arms, the UI gate's scene by hand.
function CarryStayController.check()
	local slot = SpaLayout.slotOf(player)
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if
		not LiveFlags.isOn(CarryStayRules.FLAG)
		or not inArms()
		or carry == nil
		or not carry.holding()
		or slot == nil
		or not SpaLayout.inside()
		or not SpaLayout.onPlot(player)
		or root == nil
		or not root:IsA("BasePart")
	then
		clear()
		return
	end
	local frame = SpaLayout.slotFrame(slot)
	local at = frame:PointToObjectSpace((root :: BasePart).Position)
	stand(frame, CarryStayRules.solid(at, solid))
	local before = leaving
	leaving = CarryStayRules.leaving(at, before)
	if leaving and not before then
		lead()
	end
	local now = os.clock()
	if CarryStayRules.says(leaving, now, saidAt) then
		saidAt = now
		UI.toast(CarryStayRules.LINE, "warning", CarryStayRules.ICON)
	end
end

local function changed()
	if not (LiveFlags.isOn(CarryStayRules.FLAG) and inArms()) then
		clear()
		return
	end
	if looping then
		return
	end
	looping = true
	task.spawn(function()
		while LiveFlags.isOn(CarryStayRules.FLAG) and inArms() do
			CarryStayController.check()
			task.wait(CarryStayRules.CHECK_SECONDS)
		end
		looping = false
		clear()
	end)
end

function CarryStayController.Init(controllers: { [string]: any })
	carry = controllers.CarryController
end

function CarryStayController.Start()
	local link: RBXScriptConnection? = nil
	-- the carry is followed only while the switch is on
	local function wire()
		local on = LiveFlags.isOn(CarryStayRules.FLAG)
		local had = link
		if on and had == nil then
			link = player:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(changed)
		elseif not on and had then
			had:Disconnect()
			link = nil
		end
		changed()
	end
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CarryStayRules.FLAG)
		:Connect(wire)
	wire()
end

return CarryStayController
