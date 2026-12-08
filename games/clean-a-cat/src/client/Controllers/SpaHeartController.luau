--!strict
-- SpaHeartController: the heart sign at each spa's gate (SpaHeartRules, issue 2187, switch spaHearts). SpaHeartService
-- places the signs and keeps each one's heart count in an attribute; this draws a SurfaceGui on the sign's HeartFace:
-- a heart picture over the count. The heart is filled on this player's own spa and on every spa they already liked
-- (SpaHeartLiked, sent to them alone), an empty heart elsewhere. A tap on the sign's prompt asks the server to like that
-- spa (LikeSpa); the server decides. A tap on a spa already liked only pops the heart and sends nothing. The own spa's
-- sign has no prompt. Nothing here names a player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaHeartRules = require(Shared:WaitForChild("SpaHeartRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local Client = script.Parent.Parent
local Icons = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))

local SpaHeartController = {}

local GUI_NAME = "CleanACat_SpaHeart"
local PROMPT_NAME = "SpaHeartPrompt"
local PIXELS_PER_STUD = 80
local INK = Color3.fromHex("2F3E5C") -- pants_navy, as the name sign
local HEART_SIZE = 0.62 -- the heart's share of the face's height
local POP = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local liked: { [number]: boolean } = {}
local drawn: { [BasePart]: string } = {} -- what each face shows now ("filled:12"), so a redraw only runs on a change
local hooked: { [Model]: boolean } = {}

local function on(): boolean
	return LiveFlags.isOn(SpaHeartRules.FLAG)
end

local function mySlot(): number?
	return SpaLayout.slotOf(Players.LocalPlayer)
end

local function slotOf(sign: Model): number?
	local slot = sign:GetAttribute(SpaHeartRules.SLOT_ATTRIBUTE)
	return if type(slot) == "number" then slot else nil
end

local function countOf(sign: Model): number
	local count = sign:GetAttribute(SpaHeartRules.COUNT_ATTRIBUTE)
	return if type(count) == "number" then count else 0
end

local function faceOf(sign: Model): BasePart?
	local face = sign:FindFirstChild(SpaHeartRules.FACE, true)
	return if face and face:IsA("BasePart") then face :: BasePart else nil
end

local function filledFor(slot: number): boolean
	return slot == mySlot() or liked[slot] == true
end

local function build(face: BasePart): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = GUI_NAME
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Brightness = 1
	local heart = Instance.new("Frame")
	heart.Name = "Heart"
	heart.BackgroundTransparency = 1
	heart.AnchorPoint = Vector2.new(0.5, 0.5)
	heart.Position = UDim2.fromScale(0.5, 0.4)
	heart.Size = UDim2.fromScale(HEART_SIZE, HEART_SIZE)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = heart
	heart.Parent = gui
	local count = Instance.new("TextLabel")
	count.Name = "Count"
	count.BackgroundTransparency = 1
	count.AnchorPoint = Vector2.new(0.5, 0)
	count.Position = UDim2.fromScale(0.5, 0.74)
	count.Size = UDim2.fromScale(0.8, 0.22)
	count.Font = Enum.Font.FredokaOne
	count.TextColor3 = INK
	count.TextWrapped = false
	count.TextScaled = true
	count.Parent = gui
	gui.Parent = face
	drawn[face] = nil
	face.Destroying:Once(function()
		drawn[face] = nil
	end)
	return gui
end

local function draw(sign: Model)
	local face = faceOf(sign)
	local slot = slotOf(sign)
	if face == nil or slot == nil then
		return
	end
	local filled = filledFor(slot)
	local count = countOf(sign)
	local want = `{if filled then "filled" else "empty"}:{count}`
	local gui = face:FindFirstChild(GUI_NAME)
	if gui and drawn[face] == want then
		return
	end
	if gui == nil or not gui:IsA("SurfaceGui") then
		if gui then
			gui:Destroy()
		end
		gui = build(face)
	end
	local surface = gui :: SurfaceGui
	local heart = surface:FindFirstChild("Heart") :: Frame
	local label = surface:FindFirstChild("Count") :: TextLabel
	local old = string.split(drawn[face] or "", ":")[1]
	if old ~= (if filled then "filled" else "empty") then
		Icons.draw(if filled then "HeartFilled" else "HeartOutline", heart)
	end
	label.Text = SpaHeartRules.shown(count)
	drawn[face] = want
end

local function pop(sign: Model)
	local face = faceOf(sign)
	local gui = if face then face:FindFirstChild(GUI_NAME) else nil
	local heart = if gui then gui:FindFirstChild("Heart") else nil
	if heart and heart:IsA("Frame") then
		local frame = heart :: Frame
		frame.Size = UDim2.fromScale(HEART_SIZE * 1.25, HEART_SIZE * 1.25)
		TweenService:Create(frame, POP, { Size = UDim2.fromScale(HEART_SIZE, HEART_SIZE) }):Play()
	end
end

local function fitPrompt(sign: Model)
	local slot = slotOf(sign)
	local pad = sign:FindFirstChild(SpaHeartRules.PAD, true)
	if slot == nil or pad == nil or not pad:IsA("Attachment") then
		return
	end
	local prompt = pad:FindFirstChild(PROMPT_NAME)
	if slot == mySlot() then
		if prompt then
			prompt:Destroy()
		end
		return
	end
	if prompt == nil then
		local made = Instance.new("ProximityPrompt")
		made.Name = PROMPT_NAME
		made.ActionText = "Like"
		made.HoldDuration = 0
		made.MaxActivationDistance = SpaHeartRules.PROMPT_REACH
		made.RequiresLineOfSight = false
		made.Parent = pad
		made.Triggered:Connect(function()
			local at = slotOf(sign)
			if not on() or at == nil or at == mySlot() then
				return
			end
			pop(sign)
			if not liked[at] then
				Remotes.event(SpaHeartRules.REMOTE):FireServer(at)
			end
		end)
	end
end

local function signs(): { Model }
	local out: { Model } = {}
	for slot = 1, SpaLayout.PLOT_COUNT do
		local plot = SpaLayout.plotModel(slot)
		local props = if plot then plot:FindFirstChild(SpaLayout.PROPS_FOLDER) else nil
		local sign = if props then props:FindFirstChild(SpaHeartRules.NAME) else nil
		if sign and sign:IsA("Model") then
			table.insert(out, sign :: Model)
		end
	end
	return out
end

local function refresh()
	if not on() then
		return -- the server takes the signs away with the switch
	end
	for _, sign in signs() do
		if not hooked[sign] then
			hooked[sign] = true
			sign:GetAttributeChangedSignal(SpaHeartRules.COUNT_ATTRIBUTE):Connect(function()
				draw(sign)
			end)
			sign.Destroying:Once(function()
				hooked[sign] = nil
			end)
		end
		draw(sign)
		fitPrompt(sign)
	end
end

local pending = false
local function refreshSoon()
	if pending then
		return
	end
	pending = true
	task.defer(function()
		pending = false
		refresh()
	end)
end

function SpaHeartController.Init(_controllers: { [string]: any }) end

function SpaHeartController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaHeartRules.FLAG)
		:Connect(refreshSoon)
	Players.LocalPlayer:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(refreshSoon)
	-- The remote may not exist yet with the switch off: find it, or wait for it without blocking.
	local function hook(remote: Instance)
		if remote.Name == SpaHeartRules.STATE_REMOTE and remote:IsA("RemoteEvent") then
			(remote :: RemoteEvent).OnClientEvent:Connect(function(slots: unknown)
				table.clear(liked)
				if type(slots) == "table" then
					for _, slot in slots :: { any } do
						if type(slot) == "number" then
							liked[slot] = true
						end
					end
				end
				refreshSoon()
			end)
		end
	end
	task.spawn(function()
		local folder = Remotes.folder()
		local found = folder:FindFirstChild(SpaHeartRules.STATE_REMOTE)
		if found then
			hook(found)
		else
			local connection: RBXScriptConnection? = nil
			connection = folder.ChildAdded:Connect(function(child: Instance)
				if child.Name == SpaHeartRules.STATE_REMOTE then
					hook(child)
					if connection then
						connection:Disconnect()
					end
				end
			end)
		end
	end)
	local function watchPlots(folder: Instance)
		folder.DescendantAdded:Connect(function(descendant: Instance)
			if descendant.Name == SpaHeartRules.NAME or descendant.Name == SpaHeartRules.FACE then
				refreshSoon()
			end
		end)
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
end

return SpaHeartController
