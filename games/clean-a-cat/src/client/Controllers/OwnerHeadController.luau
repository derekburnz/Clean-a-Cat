--!strict
-- OwnerHeadController: (switch ownerHeads, issue 2610) the owner's Roblox headshot in a round frame, with their display
-- name under it, floating high over every spa somebody owns, so players can find their own spa and their friends'
-- from anywhere in town. Your own has a gold ring and a gold name. A BillboardGui (a picture that always faces the
-- camera, fixed to a point in the world) hangs on a see-through anchor part that only this client makes, in
-- Workspace.CleanACat_OwnerHeads, so nothing new goes over the network. The owner of a slot is the player whose
-- attribute SpaLayout.SLOT_ATTRIBUTE holds it (as SpaSignController finds it); display names are Roblox's own and
-- already moderated. A head goes as its player leaves, and all of them when the switch goes off.
-- (switch headsWait, issue 4572) Other players' heads wait until the first goal shows (the server's first-wash mark,
-- SettledRules.WASHED_ATTRIBUTE, which holds the goal card back too); the player's own head never waits.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnerHeadRules = require(Shared:WaitForChild("OwnerHeadRules"))
local SettledRules = require(Shared:WaitForChild("SettledRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local FOLDER_NAME = "CleanACat_OwnerHeads"
local LEAVING_KEEP = 10 -- seconds a leaver stays marked (see SpaSignController)

type Head = {
	part: Part,
	gui: BillboardGui,
	face: ImageLabel,
	ring: UIStroke,
	name: TextLabel,
	base: Vector3,
	bob: Tween?,
}

local OwnerHeadController = {}
local heads: { [number]: Head } = {}
local leaving: { [Player]: boolean } = {}
local watched: { [Player]: RBXScriptConnection } = {}
local folder: Folder? = nil

local function ownerOf(slot: number): Player?
	for _, player in Players:GetPlayers() do
		if not leaving[player] and SpaLayout.slotOf(player) == slot then
			return player
		end
	end
	return nil
end

local function headFolder(): Folder
	local have = folder
	if have and have.Parent == Workspace then
		return have
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER_NAME
	made.Parent = Workspace
	folder = made
	return made
end

-- Where slot's head floats: over the middle of the building, clear of its top once the plot is on this client.
local function spotFor(slot: number): Vector3
	local frame = SpaLayout.slotFrame(slot)
	local top: number? = nil
	local plot = SpaLayout.plotModel(slot)
	if plot then
		local box, size = plot:GetBoundingBox()
		top = box.Position.Y + size.Y / 2 - frame.Position.Y
	end
	return (frame * CFrame.new(0, OwnerHeadRules.lift(top), OwnerHeadRules.CENTRE_Z)).Position
end

local function startBob(head: Head)
	local running = head.bob
	if running then
		running:Cancel()
		head.bob = nil
	end
	head.part.Position = head.base
	if Comfort.reducedMotion() then
		return
	end
	local tween = TweenService:Create(
		head.part,
		TweenInfo.new(
			OwnerHeadRules.BOB_TIME,
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut,
			-1,
			true
		),
		{ Position = head.base + Vector3.new(0, OwnerHeadRules.BOB, 0) }
	)
	head.bob = tween
	tween:Play()
end

local function make(slot: number, base: Vector3): Head
	local part = Instance.new("Part")
	part.Name = `Head{slot}`
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)
	part.Position = base

	local gui = Instance.new("BillboardGui")
	gui.Name = "OwnerHead"
	-- Studs plus pixels: it shrinks with distance but never under HEAD_PIXELS wide.
	gui.Size = UDim2.new(
		OwnerHeadRules.HEAD_STUDS,
		OwnerHeadRules.HEAD_PIXELS,
		OwnerHeadRules.HEAD_STUDS + OwnerHeadRules.NAME_STUDS,
		OwnerHeadRules.HEAD_PIXELS + OwnerHeadRules.NAME_PIXELS
	)
	gui.LightInfluence = 0 -- reads the same at dusk
	gui.MaxDistance = OwnerHeadRules.MAX_DISTANCE
	gui.AlwaysOnTop = false -- a roof or a tree in front hides it, so it never shows through the room you stand in
	gui.ClipsDescendants = false
	gui.ResetOnSpawn = false
	gui.Adornee = part
	gui.Parent = part

	local headShare = OwnerHeadRules.HEAD_STUDS
		/ (OwnerHeadRules.HEAD_STUDS + OwnerHeadRules.NAME_STUDS)
	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.AnchorPoint = Vector2.new(0.5, 0)
	face.Position = UDim2.fromScale(0.5, 0)
	face.Size = UDim2.fromScale(1, headShare)
	face.BackgroundColor3 = Color3.fromHex(OwnerHeadRules.CREAM)
	face.ScaleType = Enum.ScaleType.Fit
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = face
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = face
	local ring = Instance.new("UIStroke")
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Parent = face
	face.Parent = gui

	-- Outlined words with no box, like the HUD numbers.
	local name = Instance.new("TextLabel")
	name.Name = "OwnerName"
	name.AnchorPoint = Vector2.new(0.5, 1)
	name.Position = UDim2.fromScale(0.5, 1)
	name.Size = UDim2.fromScale(2, 1 - headShare)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.FredokaOne
	name.TextWrapped = false -- before TextScaled: turning wrap off turns scaling off (SpaSignController's note)
	name.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = OwnerHeadRules.NAME_MAX_TEXT
	limit.MinTextSize = OwnerHeadRules.NAME_MIN_TEXT
	limit.Parent = name
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromHex(OwnerHeadRules.INK)
	edge.Thickness = 2
	edge.Parent = name
	name.Parent = gui

	part.Parent = headFolder()
	local head: Head =
		{ part = part, gui = gui, face = face, ring = ring, name = name, base = base, bob = nil }
	startBob(head)
	return head
end

local function remove(slot: number)
	local head = heads[slot]
	if head == nil then
		return
	end
	heads[slot] = nil
	local running = head.bob
	if running then
		running:Cancel()
	end
	head.part:Destroy()
end

local function show(slot: number, owner: Player)
	local base = spotFor(slot)
	local head = heads[slot]
	if head == nil then
		head = make(slot, base)
		heads[slot] = head
	elseif (head.base - base).Magnitude > 0.05 then
		head.base = base
		startBob(head)
	end
	local current = head :: Head
	local look = OwnerHeadRules.look(owner == Players.LocalPlayer)
	current.face.Image = OwnerHeadRules.picture(owner.UserId) or ""
	current.ring.Color = Color3.fromHex(look.ring)
	current.ring.Thickness = look.ringWidth
	current.name.Text = OwnerHeadRules.label(owner.DisplayName, owner.Name)
	current.name.TextColor3 = Color3.fromHex(look.name)
end

local function refresh()
	local on = LiveFlags.isOn(OwnerHeadRules.FLAG)
	local placed = ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) == true
	local me = Players.LocalPlayer
	local wait = LiveFlags.isOn(OwnerHeadRules.WAIT_FLAG)
	local calm = wait
		and SettledRules.calm(LiveFlags.isOn, me:GetAttribute(SettledRules.WASHED_ATTRIBUTE))
	for slot = 1, SpaLayout.PLOT_COUNT do
		local owner = if on and placed then ownerOf(slot) else nil
		if
			owner
			and OwnerHeadRules.shows(on, placed, true)
			and not OwnerHeadRules.waits(wait, owner == me, calm)
		then
			show(slot, owner)
		else
			remove(slot)
		end
	end
end

local pending = false
local function refreshSoon()
	if not pending then
		pending = true
		task.defer(function()
			pending = false
			refresh()
		end)
	end
end

local function watch(player: Player)
	local existing: RBXScriptConnection? = watched[player]
	if existing == nil then
		watched[player] =
			player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(refreshSoon)
	end
	refreshSoon()
end

function OwnerHeadController.Init(_controllers: { [string]: any }) end

function OwnerHeadController.Start()
	for _, flag in { OwnerHeadRules.FLAG, OwnerHeadRules.WAIT_FLAG, SettledRules.CALM_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshSoon)
	end
	Players.LocalPlayer
		:GetAttributeChangedSignal(SettledRules.WASHED_ATTRIBUTE)
		:Connect(refreshSoon)
	for _, attribute in
		{
			SpaLayout.PLACED_ATTRIBUTE,
			SpaLayout.RING_ATTRIBUTE,
			SpaLayout.BIG_ATTRIBUTE,
			SpaLayout.WIDE_ATTRIBUTE,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(attribute):Connect(refreshSoon)
	end
	-- A plot that reaches this client late moves its head clear of its roof.
	local function watchPlots(plots: Instance)
		plots.ChildAdded:Connect(refreshSoon)
		refreshSoon()
	end
	Workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == SpaLayout.PLOTS_FOLDER then
			watchPlots(child)
		end
	end)
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	if plots then
		watchPlots(plots)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player: Player)
		leaving[player] = true
		local connection: RBXScriptConnection? = watched[player]
		watched[player] = nil
		if connection then
			connection:Disconnect()
		end
		refresh() -- the leaver's head goes now
		task.delay(LEAVING_KEEP, function()
			leaving[player] = nil
		end)
	end)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return OwnerHeadController
