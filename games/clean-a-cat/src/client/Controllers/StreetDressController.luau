--!strict
-- StreetDressController: places the street's dressing on this client (StreetDressRules: switches streetArch, closedSpa
-- and codeStall, issues 1768 and 1769). Every copy lives in one Workspace folder of this client's, checked each
-- CHECK_SECONDS against what should stand: an arch at each street end, a closed spa over each plot nobody has (gone
-- the moment a player takes it) and the code stall, whose hand prompt opens the store on its Codes tab. Nothing opens
-- by itself and nothing goes over the network. A piece whose model or spot is missing is left out. With emptyDoors
-- (issue 3317) a plot nobody has also gets the spa's glass doors, shut and still, and a small Empty sign on them, and
-- its closed spa leaves out its entrance pieces; none of it collides, takes a tap or stops the camera. With emptyWalls
-- (issue 3727) its old VIP doorway is walled in and the hotel's doorway gets a shut door, solid like the wall.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local StreetDressRules = require(Shared:WaitForChild("StreetDressRules"))
local WaitingSignRules = require(Shared:WaitForChild("WaitingSignRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local StreetDressController = {}

local CHECK_SECONDS = 3
local SIGN_GUI = "CleanACat_EmptySign"
local SIGN_INK = Color3.fromHex("2F3E5C") -- pants_navy, as on the spa's own sign
local SIGN_PIXELS_PER_STUD = 100 -- the 2.4 by 0.9 stud face is a 240 by 90 canvas

local function asset(name: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(name) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function street(): Instance?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	return if plots then plots:FindFirstChild("Street") else nil
end

local function streetSpot(name: string): CFrame?
	local found = street()
	local spot = if found then found:FindFirstChild(name, true) else nil
	return if spot and spot:IsA("Attachment") then (spot :: Attachment).WorldCFrame else nil
end

local function freeSlots(): { number }
	local taken: { number } = {}
	for _, player in Players:GetPlayers() do
		local slot = SpaLayout.slotOf(player)
		if slot then
			table.insert(taken, slot)
		end
	end
	return WaitingSignRules.free(taken, SpaLayout.PLOT_COUNT)
end

-- The model, the frame and the look copy `name` stands with now, or nil when it cannot be placed. A copy is made
-- again when its model or its look changes.
local function plan(name: string): (string?, CFrame?, string?)
	local arch = string.match(name, "^Arch_(.+)$")
	if arch then
		return StreetDressRules.ARCH_ASSET, streetSpot(arch), nil
	end
	local slot = tonumber(string.match(name, "^Closed_(%d+)$"))
	if slot then
		local closed = StreetDressRules.closedAsset(
			ReplicatedStorage:GetAttribute(SpaLayout.BIG_ATTRIBUTE) == true,
			ReplicatedStorage:GetAttribute(SpaLayout.INSIDE_ATTRIBUTE) == true
		)
		local look = if StreetDressRules.closedStep(LiveFlags.isOn)
			then closed
			else closed .. " no step"
		return closed, SpaLayout.slotFrame(slot), look
	end
	local doors = tonumber(string.match(name, "^EmptyDoors_(%d+)$"))
	if doors then
		return StreetDressRules.EMPTY_DOORS_ASSET, SpaLayout.slotFrame(doors), nil
	end
	local sign = tonumber(string.match(name, "^EmptySign_(%d+)$"))
	if sign then
		return StreetDressRules.EMPTY_SIGN_ASSET, SpaLayout.slotFrame(sign), nil
	end
	local wallSlot, wallN = string.match(name, "^EmptyWall_(%d+)_(%d+)$")
	if wallSlot and wallN then
		local fill = StreetDressRules.WALL_FILLS[tonumber(wallN) :: number]
		if fill == nil then
			return nil, nil, nil
		end
		return fill.asset, SpaLayout.slotSpot(fill.spot, tonumber(wallSlot) :: number), nil
	end
	if name == "Stall" then
		return StreetDressRules.STALL_ASSET, streetSpot(StreetDressRules.STALL_SPOT), nil
	end
	return nil, nil, nil
end

local function addStallPrompt(stall: Model)
	local anchor = stall:FindFirstChild(StreetDressRules.STALL_PROMPT, true)
	if not (anchor and anchor:IsA("Attachment")) then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CodesPrompt"
	prompt.ActionText = "Codes"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = StreetDressRules.STALL_REACH
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function()
		if StreetDressRules.stallOn(LiveFlags.isOn) then
			UI.open("Shop")
			UI.showShopTab("Codes")
		end
	end)
end

-- The shut doors and their sign are a look only: a walker, a tap and the camera go through them.
local function ghost(model: Model)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
end

local function addEmptyWords(sign: Model)
	local screen = sign:FindFirstChild(StreetDressRules.EMPTY_SCREEN, true)
	if screen == nil or not screen:IsA("BasePart") then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = SIGN_GUI
	gui.Face = Enum.NormalId.Front -- toward the street
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = SIGN_PIXELS_PER_STUD
	gui.LightInfluence = 0 -- reads the same at dusk and in shade
	gui.Brightness = 1
	local label = Instance.new("TextLabel")
	label.Name = "Words"
	label.Position = UDim2.fromScale(0.06, 0.08)
	label.Size = UDim2.fromScale(0.88, 0.84)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = SIGN_INK
	label.Text = StreetDressRules.EMPTY_TEXT
	-- TextWrapped first: turning it off also turns TextScaled off (SpaSignController's note)
	label.TextWrapped = false
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = screen
end

-- The closed spa without its entrance pieces, where the shut doors stand.
local function dropStep(closed: Model)
	for _, child in closed:GetChildren() do
		local name = child.Name
		if
			child:IsA("Model")
			and string.sub(name, -#StreetDressRules.CLOSED_STEP) == StreetDressRules.CLOSED_STEP
		then
			child:Destroy()
		end
	end
end

local function refresh()
	local placed = ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) == true
	local want: { [string]: boolean } = {}
	if placed then
		for _, name in StreetDressRules.wanted(LiveFlags.isOn, freeSlots()) do
			want[name] = true
		end
	end
	local holder = Workspace:FindFirstChild(StreetDressRules.FOLDER)
	if holder == nil then
		if next(want) == nil then
			return
		end
		local made = Instance.new("Folder")
		made.Name = StreetDressRules.FOLDER
		made.Parent = Workspace
		holder = made
	end
	local folder = holder :: Instance
	for _, child in folder:GetChildren() do
		if not want[child.Name] then
			child:Destroy()
		end
	end
	for name in want do
		local assetName, frame, look = plan(name)
		look = look or assetName
		local source = if assetName then asset(assetName) else nil
		local current = folder:FindFirstChild(name)
		if source == nil or frame == nil then
			if current then
				current:Destroy()
			end
			continue
		end
		if current and current:GetAttribute("Asset") ~= look then
			current:Destroy() -- the plots changed (bigSpa, spaInside) or the closed spa's look did (emptyDoors)
			current = nil
		end
		if current == nil then
			local made = (source :: Model):Clone() :: Model
			made.Name = name
			made:SetAttribute("Asset", look)
			for _, item in made:GetDescendants() do
				if item:IsA("BasePart") then
					(item :: BasePart).Anchored = true
				end
			end
			made:PivotTo(frame :: CFrame)
			made.Parent = folder
			if name == "Stall" then
				addStallPrompt(made)
			elseif assetName == StreetDressRules.EMPTY_DOORS_ASSET then
				ghost(made)
			elseif assetName == StreetDressRules.EMPTY_SIGN_ASSET then
				ghost(made)
				addEmptyWords(made)
			elseif look ~= assetName then
				dropStep(made)
			end
		elseif current:IsA("Model") and (current :: Model):GetPivot() ~= frame then
			(current :: Model):PivotTo(frame :: CFrame) -- the street changed (wideStreet)
		end
	end
end

function StreetDressController.Init(_controllers: { [string]: any }) end

function StreetDressController.Start()
	task.spawn(function()
		while true do
			refresh()
			task.wait(CHECK_SECONDS)
		end
	end)
end

return StreetDressController
