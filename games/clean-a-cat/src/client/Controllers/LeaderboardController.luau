--!strict
-- LeaderboardController: draws the three leaderboards on Bubble Square (issue 2049, LeaderboardRules, switch
-- townBoards). LeaderboardService reads the tops into a ReplicatedStorage attribute and this player's places into
-- a Player attribute; this draws them on each board's Screen part as a SurfaceGui in PlayerGui (so the tab buttons
-- take taps and each player sees their own foot line): the board's picture, a star tab (all time) and a calendar tab
-- (this week), the top 10 and "You: 48th" at the foot. It also puts a small gold crown over the head of every player
-- the server marks as an all time leader. Display only: nothing here is sent back.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaderboardRules = require(Shared:WaitForChild("LeaderboardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownMapRules = require(Shared:WaitForChild("TownMapRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))

local Client = script.Parent.Parent
local Icons = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local UI = require(Client:WaitForChild("UI"))

local LeaderboardController = {}

local PIXELS_PER_STUD = 50 -- a 7 x 8.6 stud screen is 350 x 430 px
local HEADER = 84
local ROW = 29
local FOOT = 44
local FONT = Enum.Font.FredokaOne
local INK = Color3.fromHex("4A3A5A")
local PAPER = Color3.fromHex("FFFDF5")
local GOLD = Color3.fromHex("F5C542")
local MEDALS = { Color3.fromHex("E8B020"), Color3.fromHex("A9B4C2"), Color3.fromHex("C98A4B") }
local CROWN_SIZE = 1.6 -- studs
local CROWN_LIFT = 2.6 -- studs over the head's middle

local player = Players.LocalPlayer
local tabs: { [string]: string } = {} -- board key -> "all" or "week"
local guis: { [string]: SurfaceGui } = {}
local crowns: { [Player]: BillboardGui } = {}

local function on(): boolean
	return LiveFlags.isOn(LeaderboardRules.FLAG) and SpaLayout.ring()
end

local function decode(raw: unknown): unknown
	if type(raw) ~= "string" then
		return nil
	end
	local ok, value = pcall(function(): unknown
		return HttpService:JSONDecode(raw)
	end)
	return if ok then value else nil
end

local function screenOf(index: number): BasePart?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local model = if stations then stations:FindFirstChild(LeaderboardRules.MODEL_NAME) else nil
	local holder = if model
		then model:FindFirstChild(`{LeaderboardRules.SCREEN_MODEL}{index}_Screen`, true)
		else nil
	local screen = if holder then holder:FindFirstChild(LeaderboardRules.SCREEN) else nil
	return if screen and screen:IsA("BasePart") then screen :: BasePart else nil
end

local function text(
	parent: Instance,
	name: string,
	value: string,
	size: UDim2,
	position: UDim2,
	align: Enum.TextXAlignment
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = FONT
	label.TextColor3 = INK
	label.TextSize = 22
	label.TextXAlignment = align
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = value
	label.Size = size
	label.Position = position
	label.Parent = parent
	return label
end

local function corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

local draw: () -> ()

-- A board's SurfaceGui, made once: paper, the picture, the two tabs, an empty list and the foot.
local function guiFor(board: LeaderboardRules.Board): SurfaceGui
	local made = guis[board.key]
	if made then
		return made
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = `TownBoard{board.key}`
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.MaxDistance = 120
	local paper = Instance.new("Frame")
	paper.Name = "Paper"
	paper.BackgroundColor3 = PAPER
	paper.Size = UDim2.fromScale(1, 1)
	paper.Parent = gui
	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromOffset(72, 72)
	picture.Position = UDim2.fromOffset(12, 6)
	picture.Parent = paper
	Icons.draw(board.picture, picture)
	for i, period in LeaderboardRules.PERIODS do
		local tab = Instance.new("ImageButton")
		tab.Name = `Tab_{period}`
		tab.AutoButtonColor = true
		tab.BackgroundColor3 = PAPER
		tab.Size = UDim2.fromOffset(64, 64)
		tab.AnchorPoint = Vector2.new(1, 0)
		tab.Position = UDim2.new(1, -12 - (2 - i) * 74, 0, 10)
		tab.Parent = paper
		corner(tab, 14)
		local stroke = Instance.new("UIStroke")
		stroke.Name = "Ring"
		stroke.Thickness = 4
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = tab
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.new(1, -12, 1, -12)
		holder.Position = UDim2.fromOffset(6, 6)
		holder.Parent = tab
		Icons.draw(if period == "all" then "Star" else "Calendar", holder)
		for _, d in holder:GetDescendants() do
			if d:IsA("GuiObject") then
				(d :: GuiObject).Active = false
			end
		end
		tab.Activated:Connect(function()
			tabs[board.key] = period
			draw()
		end)
	end
	local list = Instance.new("Frame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(0, HEADER)
	list.Size = UDim2.new(1, 0, 1, -HEADER - FOOT)
	list.Parent = paper
	local foot = Instance.new("Frame")
	foot.Name = "Foot"
	foot.BackgroundColor3 = GOLD
	foot.BackgroundTransparency = 0.35
	foot.AnchorPoint = Vector2.new(0, 1)
	foot.Position = UDim2.fromScale(0, 1)
	foot.Size = UDim2.new(1, 0, 0, FOOT)
	foot.Parent = paper
	text(
		foot,
		"Place",
		"You",
		UDim2.new(0.6, -12, 1, 0),
		UDim2.fromOffset(12, 0),
		Enum.TextXAlignment.Left
	)
	text(
		foot,
		"Score",
		"",
		UDim2.new(0.4, -12, 1, 0),
		UDim2.fromScale(0.6, 0),
		Enum.TextXAlignment.Right
	)
	gui.Parent = player:WaitForChild("PlayerGui")
	guis[board.key] = gui
	return gui
end

local function clearBoards()
	for key, gui in guis do
		gui:Destroy()
		guis[key] = nil
	end
end

-- The map card's Leaderboards pin: the washers board's top three faces. Empty with the switch off or an empty board.
local function pushMap(tops: LeaderboardRules.Tops?)
	local faces: { { name: string, userId: number } } = {}
	local washers = if tops ~= nil and on() then tops.Washers else nil
	local rows: { LeaderboardRules.Row } = if washers ~= nil then washers.all else {}
	for _, row in rows do
		local id = row.userId
		if id ~= nil and #faces < TownMapRules.TOP_FACES then
			table.insert(faces, { name = row.name, userId = id })
		end
	end
	UI.setTownTops(faces)
end

draw = function()
	if not on() then
		clearBoards()
		pushMap(nil)
		return
	end
	local tops = LeaderboardRules.decodeTops(
		decode(ReplicatedStorage:GetAttribute(LeaderboardRules.ATTRIBUTE))
	)
	pushMap(tops)
	local places = LeaderboardRules.decodePlaces(
		decode(player:GetAttribute(LeaderboardRules.PLACES_ATTRIBUTE))
	)
	for index, board in LeaderboardRules.BOARDS do
		local screen = screenOf(index)
		if screen == nil then
			local old = guis[board.key]
			if old then
				old:Destroy()
				guis[board.key] = nil
			end
			continue
		end
		local period = tabs[board.key] or "all"
		local gui = guiFor(board)
		gui.Adornee = screen
		local paper = gui:FindFirstChild("Paper") :: Frame
		for _, p in LeaderboardRules.PERIODS do
			local tab = paper:FindFirstChild(`Tab_{p}`) :: ImageButton
			local ring = tab:FindFirstChild("Ring") :: UIStroke
			ring.Color = if p == period then GOLD else Color3.fromHex("D9D2C3")
			tab.BackgroundColor3 = if p == period then Color3.fromHex("FFF1C2") else PAPER
		end
		local list = paper:FindFirstChild("List") :: Frame
		list:ClearAllChildren()
		for i, row in tops[board.key][period] do
			local line = Instance.new("Frame")
			line.Name = `Row{i}`
			line.BackgroundTransparency = if i % 2 == 0 then 1 else 0.85
			line.BackgroundColor3 = Color3.fromHex("EDE4D3")
			line.BorderSizePixel = 0
			line.Size = UDim2.new(1, 0, 0, ROW)
			line.Position = UDim2.fromOffset(0, (i - 1) * ROW)
			line.Parent = list
			local place = text(
				line,
				"Place",
				tostring(i),
				UDim2.fromOffset(40, ROW),
				UDim2.fromOffset(10, 0),
				Enum.TextXAlignment.Center
			)
			if MEDALS[i] then
				place.TextColor3 = MEDALS[i]
			end
			text(
				line,
				"Name",
				row.name,
				UDim2.new(1, -170, 1, 0),
				UDim2.fromOffset(56, 0),
				Enum.TextXAlignment.Left
			)
			text(
				line,
				"Score",
				Wallet.format(row.score),
				UDim2.fromOffset(100, ROW),
				UDim2.new(1, -112, 0, 0),
				Enum.TextXAlignment.Right
			)
		end
		local byPeriod: { [string]: LeaderboardRules.Place }? = places[board.key]
		local mine: LeaderboardRules.Place? = if byPeriod then byPeriod[period] else nil
		local foot = paper:FindFirstChild("Foot") :: Frame
		local footPlace = foot:FindFirstChild("Place") :: TextLabel
		local footScore = foot:FindFirstChild("Score") :: TextLabel
		footPlace.Text = LeaderboardRules.footText(mine)
		footScore.Text = if mine and mine.score > 0 then Wallet.format(mine.score) else ""
	end
end

-- A crown over each all time leader's head (the server's crown attribute), none with the switch off.
local function drawCrowns()
	local shown = on()
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local head = if character then character:FindFirstChild("Head") else nil
		local wants = shown
			and other:GetAttribute(LeaderboardRules.CROWN_ATTRIBUTE) == true
			and head ~= nil
		local crown: BillboardGui? = crowns[other]
		if not wants then
			if crown then
				crown:Destroy()
				crowns[other] = nil
			end
			continue
		end
		if crown == nil then
			local made = Instance.new("BillboardGui")
			made.Name = "TownBoardCrown"
			made.Size = UDim2.fromScale(CROWN_SIZE, CROWN_SIZE)
			made.StudsOffsetWorldSpace = Vector3.new(0, CROWN_LIFT, 0)
			made.LightInfluence = 0
			made.MaxDistance = 80
			made.ResetOnSpawn = false
			local holder = Instance.new("Frame")
			holder.BackgroundTransparency = 1
			holder.Size = UDim2.fromScale(1, 1)
			holder.Parent = made
			Icons.draw("Crown", holder)
			made.Parent = player:WaitForChild("PlayerGui")
			crowns[other] = made
			crown = made
		end
		if crown ~= nil then
			crown.Adornee = head :: Instance
		end
	end
	for other, crown in crowns do
		if other.Parent ~= Players then
			crown:Destroy()
			crowns[other] = nil
		end
	end
end

function LeaderboardController.Init(_controllers: { [string]: any }) end

function LeaderboardController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LeaderboardRules.ATTRIBUTE):Connect(draw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. LeaderboardRules.FLAG)
		:Connect(draw)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.RING_ATTRIBUTE):Connect(draw)
	player:GetAttributeChangedSignal(LeaderboardRules.PLACES_ATTRIBUTE):Connect(draw)
	-- the boards stream in with the town; look now and then until each screen is drawn, and keep the crowns on heads
	task.spawn(function()
		local drawnOn: { [string]: BasePart? } = {}
		while true do
			if on() then
				for index, board in LeaderboardRules.BOARDS do
					local screen = screenOf(index)
					if screen ~= drawnOn[board.key] then
						drawnOn[board.key] = screen
						draw()
					end
				end
			elseif next(guis) ~= nil then
				drawnOn = {}
				clearBoards()
			end
			drawCrowns()
			task.wait(2)
		end
	end)
end

return LeaderboardController
