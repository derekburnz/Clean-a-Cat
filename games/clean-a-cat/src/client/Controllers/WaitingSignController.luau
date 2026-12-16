--!strict
-- WaitingSignController: stands a "Waiting for owner" sign in front of every spa nobody has (switch waitSign, issue
-- 1773; Shared/WaitingSignRules has the why and the numbers). Each client keeps its own copies in a Workspace folder
-- of its own, the way SpaSignController draws the window signs: a plot is free while no player's slot attribute
-- holds it. A sign goes the moment a player takes the plot and comes back when they leave. With the switch off, or
-- the street not placed, there are none and the world is exactly as before. With the switch emptyDoors on there are
-- none either: the empty spas show shut doors with a small Empty sign (issue 3317, StreetDressController).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WaitingSignRules = require(Shared:WaitForChild("WaitingSignRules"))

local GUI_NAME = "CleanACat_WaitingSign"
local INK = Color3.fromHex("2F3E5C") -- pants_navy, as on the spa's own sign
local PIXELS_PER_STUD = 100 -- the 2.4 by 0.44 stud strip is a 240 by 44 canvas

local WaitingSignController = {}

local watched: { [Player]: RBXScriptConnection } = {}
-- still listed while they leave (see SpaSignController); cleared once the leaver has gone
local leaving: { [Player]: boolean } = {}
local LEAVING_KEEP = 10

local function folder(make: boolean): Folder?
	local found = Workspace:FindFirstChild(WaitingSignRules.FOLDER)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	if not make then
		return nil
	end
	local made = Instance.new("Folder")
	made.Name = WaitingSignRules.FOLDER
	made.Parent = Workspace
	return made
end

local function asset(): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(WaitingSignRules.ASSET) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function words(sign: Model)
	local screen = sign:FindFirstChild(WaitingSignRules.SCREEN, true)
	if screen == nil or not screen:IsA("BasePart") or screen:FindFirstChild(GUI_NAME) then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = GUI_NAME
	gui.Face = Enum.NormalId.Front -- the board's front faces the street
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0 -- reads the same at dusk and in shade
	gui.Brightness = 1
	local label = Instance.new("TextLabel")
	label.Name = "Words"
	label.Position = UDim2.fromScale(0.03, 0.06)
	label.Size = UDim2.fromScale(0.94, 0.88)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = INK
	label.Text = WaitingSignRules.TEXT
	-- TextWrapped first: turning it off also turns TextScaled off (SpaSignController's note)
	label.TextWrapped = false
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = screen
end

local function takenSlots(): { number }
	local taken: { number } = {}
	for _, player in Players:GetPlayers() do
		local slot = if leaving[player] then nil else SpaLayout.slotOf(player)
		if slot then
			table.insert(taken, slot)
		end
	end
	return taken
end

local function refresh()
	local source = asset()
	local on = WaitingSignRules.on(LiveFlags.isOn)
		and ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) == true
		and source ~= nil
	local holder = folder(on)
	if holder == nil then
		return
	end
	local want: { [string]: number } = {}
	if on then
		for _, slot in WaitingSignRules.free(takenSlots(), SpaLayout.PLOT_COUNT) do
			want[WaitingSignRules.name(slot)] = slot
		end
	end
	for _, child in holder:GetChildren() do
		if want[child.Name] == nil then
			child:Destroy()
		end
	end
	for name, slot in want do
		local spot = SpaLayout.slotFrame(slot) * CFrame.new(WaitingSignRules.OFFSET)
		local sign = holder:FindFirstChild(name)
		if sign == nil and source then
			local made = source:Clone() :: Model
			made.Name = name
			for _, item in made:GetDescendants() do
				if item:IsA("BasePart") then
					local part = item :: BasePart
					part.Anchored = true
					part.CanCollide = false
					part.CanQuery = false -- a tap or a camera ray goes through it
				end
			end
			words(made)
			made:PivotTo(spot)
			made.Parent = holder
		elseif sign and sign:IsA("Model") and sign:GetPivot() ~= spot then
			sign:PivotTo(spot) -- the street changed (bigSpa, wideStreet)
		end
	end
end

local function watch(player: Player)
	local existing: RBXScriptConnection? = watched[player]
	if existing == nil then
		watched[player] =
			player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(refresh)
	end
	refresh()
end

function WaitingSignController.Init(_controllers: { [string]: any }) end

function WaitingSignController.Start()
	for _, name in
		{
			LiveFlags.ATTRIBUTE_PREFIX .. WaitingSignRules.FLAG,
			LiveFlags.ATTRIBUTE_PREFIX .. WaitingSignRules.YIELDS_TO,
			SpaLayout.PLACED_ATTRIBUTE,
			SpaLayout.BIG_ATTRIBUTE,
			SpaLayout.WIDE_ATTRIBUTE,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refresh)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player: Player)
		leaving[player] = true
		local connection: RBXScriptConnection? = watched[player]
		watched[player] = nil
		if connection then
			connection:Disconnect()
		end
		refresh() -- the leaver's plot waits for an owner again
		task.delay(LEAVING_KEEP, function()
			leaving[player] = nil
		end)
	end)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	-- the models can reach this client a moment after the attributes
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if assets then
		assets.ChildAdded:Connect(function(child: Instance)
			if child.Name == WaitingSignRules.ASSET then
				refresh()
			end
		end)
	end
end

return WaitingSignController
