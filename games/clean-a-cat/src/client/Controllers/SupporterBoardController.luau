--!strict
-- SupporterBoardController: draws the Top Supporters board on Bubble Square (issue 2351, SupporterRules, switch
-- topSupporters). SupporterService reads the top into a ReplicatedStorage attribute (names and places only) and this
-- player's own place, thank you and hidden marks into Player attributes; this draws them on board 4 of the
-- leaderboards' four board row (issue 2415), else on SupporterService's placeholder stand, as a SurfaceGui in PlayerGui (so the face button takes taps and each player sees their own foot):
-- a heart, the top 10 by place and name, and at the foot the player's own face and "You: 3rd", "Thank you!" or
-- "Hidden". The face is the hide switch: tap it to leave the board (the face fades), tap again to come back. No
-- Robux amounts, no buy button, and nothing opens by itself. The only thing sent is RequestSupporterHide.
-- (issue 2885) With the switch boardLook on, the board takes the clean look of the other leaderboards (UI/BoardScreen):
-- a dark board, cream row pills with round rank badges and faces, the player's own row ringed in sky blue, and a
-- sky foot bar reading "You: #3" with the same face button. A face is a player in this server with that name, else a
-- paw: no user id leaves the server for this board.
-- (issue 4712) With the switch supporterAmounts on as well, a row shows the player's total with Roblox's Robux sign on
-- the right and their own character by the user id the server sends, as the other leaderboards do, and the foot bar
-- shows this player's own total (the remote SupporterTotal). The server sends the rows again after each purchase.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaderboardRules = require(Shared:WaitForChild("LeaderboardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SupporterRules = require(Shared:WaitForChild("SupporterRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))

local Client = script.Parent.Parent
local BoardScreen = require(Client:WaitForChild("UI"):WaitForChild("BoardScreen"))
local Icons = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))

local SupporterBoardController = {}

local PIXELS_PER_STUD = 50 -- the 7 x 8.6 stud screen is 350 x 430 px, as a leaderboard's
local HEADER = 84
local ROW = 29
local FOOT = 52
local FONT = Enum.Font.FredokaOne
local INK = Color3.fromHex("4A3A5A")
local PAPER = Color3.fromHex("FFFDF5")
local GOLD = Color3.fromHex("F5C542")
local MEDALS = { Color3.fromHex("E8B020"), Color3.fromHex("A9B4C2"), Color3.fromHex("C98A4B") }

local LOOK_FLAG = "boardLook" -- LiveFlagSwitches/boardLook.luau (issues 2883, 2885)
local CLEAN = BoardScreen.CLEAN
local SCORE_WIDE = 90 -- (issue 4712) a total's box: "888,888" at 18 px on a real phone; the name ends where it starts
local FOOT_PLACE = 142 -- the foot's words beside a total: "Thank you!" at 22 px

local player = Players.LocalPlayer
local gui: SurfaceGui? = nil
local guiClean = false -- the look `gui` was made in
local sentAt = -math.huge
local myTotal = 0 -- (issue 4712) this player's own total, as the server last sent it

local function on(): boolean
	return LiveFlags.isOn(SupporterRules.FLAG) and SpaLayout.ring()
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

-- Board 4 of the leaderboards' row (its Ranks is "Supporters"), else the placeholder stand's screen.
local function screen(): BasePart?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local onRow = LeaderboardRules.screenIn(
		LeaderboardRules.rowIn(town, TownPropRules.FOLDER),
		SupporterRules.RANKS
	)
	if onRow then
		return onRow
	end
	local model = if town then town:FindFirstChild(SupporterRules.MODEL_NAME) else nil
	local found = if model then model:FindFirstChild(SupporterRules.SCREEN) else nil
	return if found and found:IsA("BasePart") then found :: BasePart else nil
end

local function hidden(): boolean
	return player:GetAttribute(SupporterRules.HIDDEN_ATTRIBUTE) == true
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

-- A player in this server whose display name is `name`: their face (clean look), else nil for a paw.
local function faceOf(name: string): string?
	for _, other in Players:GetPlayers() do
		if other.DisplayName == name then
			return `rbxthumb://type=AvatarHeadShot&id={other.UserId}&w=48&h=48`
		end
	end
	return nil
end

-- A row's face: by the user id the server sent (issue 4712), else by name.
local function faceFor(row: SupporterRules.Row): string?
	if row.id ~= nil then
		return `rbxthumb://type=AvatarHeadShot&id={row.id}&w=48&h=48`
	end
	return faceOf(row.name)
end

-- (issue 4712) The foot's own total and its Robux sign, at the right end of the bar; none when `total` is nil.
local function drawTotal(foot: Frame, total: number?)
	local place = foot:FindFirstChild("Place") :: TextLabel
	for _, name in { "Total", "Sign" } do
		local old = foot:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	place.Size = if total then UDim2.new(0, FOOT_PLACE, 1, 0) else UDim2.new(1, -68, 1, 0)
	if total == nil then
		return
	end
	local sign = BoardScreen.sign(foot, SupporterRules.SIGN, 20)
	sign.AnchorPoint = Vector2.new(1, 0.5)
	sign.Position = UDim2.new(1, -8, 0.5, 0)
	BoardScreen.outlined(sign, 2)
	local score = text(
		foot,
		"Total",
		Wallet.format(total),
		UDim2.new(1, -(60 + FOOT_PLACE + 32), 1, 0),
		UDim2.fromOffset(60 + FOOT_PLACE, 0),
		Enum.TextXAlignment.Right
	)
	score.TextSize = 20
	BoardScreen.outlined(score, 2)
end

-- The SurfaceGui, made once per look: paper, the heart and title, an empty list and the foot with the face button.
local function made(clean: boolean): SurfaceGui
	if gui and guiClean == clean then
		return gui
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
	guiClean = clean
	local surface = Instance.new("SurfaceGui")
	surface.Name = "TownSupporters"
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = PIXELS_PER_STUD
	surface.LightInfluence = 0
	surface.ResetOnSpawn = false
	surface.MaxDistance = 120
	local paper = Instance.new("Frame")
	paper.Name = "Paper"
	paper.BackgroundColor3 = if clean then CLEAN.board else PAPER
	paper.Size = UDim2.fromScale(1, 1)
	paper.Parent = surface
	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromOffset(72, 72)
	picture.Position = UDim2.fromOffset(12, 6)
	picture.Parent = paper
	Icons.draw("Heart", picture)
	local title = text(
		paper,
		"Title",
		"Top Supporters",
		UDim2.new(1, -108, 0, 72),
		UDim2.fromOffset(96, 6),
		Enum.TextXAlignment.Left
	)
	title.TextSize = 30
	if clean then
		BoardScreen.outlined(title, 2)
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
	if clean then
		-- the sky bar of the clean look, inset like the rows; FOOT tall so the face button keeps 44 px
		local gap = BoardScreen.CLEAN_FOOT_GAP
		foot.BackgroundColor3 = CLEAN.foot
		foot.BackgroundTransparency = 0
		foot.Position = UDim2.new(0, 10, 1, -gap)
		foot.Size = UDim2.new(1, -20, 0, FOOT)
		corner(foot, 12)
		local edge = Instance.new("UIStroke")
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = CLEAN.edge
		edge.Thickness = 2
		edge.Parent = foot
	end
	-- the hide switch: the player's own face, faded while hidden (big enough to tap on a phone up close)
	local face = Instance.new("ImageButton")
	face.Name = "Face"
	face.AutoButtonColor = true
	face.BackgroundColor3 = PAPER
	face.Size = UDim2.fromOffset(44, 44)
	face.Position = UDim2.fromOffset(6, 4)
	face.Parent = foot
	corner(face, 22)
	local ring = Instance.new("UIStroke")
	ring.Name = "Ring"
	ring.Thickness = 3
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Parent = face
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, -6, 1, -6)
	holder.Position = UDim2.fromOffset(3, 3)
	holder.Parent = face
	face.Activated:Connect(function()
		if not on() or os.clock() - sentAt < 1 / SupporterRules.HIDE_PER_SECOND then
			return
		end
		sentAt = os.clock()
		Remotes.event("RequestSupporterHide"):FireServer(not hidden())
	end)
	local footPlace = text(
		foot,
		"Place",
		"You",
		UDim2.new(1, -68, 1, 0),
		UDim2.fromOffset(60, 0),
		Enum.TextXAlignment.Left
	)
	if clean then
		BoardScreen.outlined(footPlace, 2)
	end
	surface.Parent = player:WaitForChild("PlayerGui")
	gui = surface
	return surface
end

local function clear()
	if gui then
		gui:Destroy()
		gui = nil
	end
end

local function draw()
	local part = screen()
	if not on() or part == nil then
		clear()
		return
	end
	local clean = LiveFlags.isOn(LOOK_FLAG)
	local surface = made(clean)
	surface.Adornee = part
	local paper = surface:FindFirstChild("Paper") :: Frame
	local list = paper:FindFirstChild("List") :: Frame
	list:ClearAllChildren()
	local rows =
		SupporterRules.decode(decode(ReplicatedStorage:GetAttribute(SupporterRules.ATTRIBUTE)))
	local rawPlace: unknown = player:GetAttribute(SupporterRules.PLACE_ATTRIBUTE)
	local myPlace: number? = if type(rawPlace) == "number" and rawPlace >= 1
		then math.floor(rawPlace)
		else nil
	local isHidden = hidden()
	local amounts = clean and LiveFlags.isOn(SupporterRules.AMOUNTS_FLAG)
	if clean then
		local mine =
			SupporterRules.mineIndex(rows, myPlace, player.DisplayName, isHidden, player.UserId)
		for i, row in rows do
			BoardScreen.cleanRow(list, i, {
				place = row.place,
				name = row.name,
				mine = i == mine,
				image = faceFor(row),
				score = if amounts and row.robux then Wallet.format(row.robux) else nil,
				scoreWide = if amounts and row.robux then SCORE_WIDE else nil,
				sign = if amounts and row.robux then SupporterRules.SIGN else nil,
			})
		end
	else
		for i, row in rows do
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
				tostring(row.place),
				UDim2.fromOffset(40, ROW),
				UDim2.fromOffset(10, 0),
				Enum.TextXAlignment.Center
			)
			local medal = MEDALS[row.place]
			if medal then
				place.TextColor3 = medal
			end
			text(
				line,
				"Name",
				row.name,
				UDim2.new(1, -70, 1, 0),
				UDim2.fromOffset(56, 0),
				Enum.TextXAlignment.Left
			)
		end
	end
	local foot = paper:FindFirstChild("Foot") :: Frame
	local face = foot:FindFirstChild("Face") :: ImageButton
	local ring = face:FindFirstChild("Ring") :: UIStroke
	ring.Color = if isHidden then Color3.fromHex("D9D2C3") else GOLD
	Icons.draw("Profile", face:FindFirstChild("Holder") :: Frame, isHidden)
	for _, d in face:GetDescendants() do
		if d:IsA("GuiObject") then
			(d :: GuiObject).Active = false
		end
	end
	local footPlace = foot:FindFirstChild("Place") :: TextLabel
	local supported = player:GetAttribute(SupporterRules.SUPPORTED_ATTRIBUTE) == true
	footPlace.Text = if clean
		then SupporterRules.footShort(myPlace, supported, isHidden)
		else SupporterRules.footText(myPlace, supported, isHidden)
	drawTotal(foot, if amounts and not isHidden and myTotal > 0 then myTotal else nil)
end

function SupporterBoardController.Init(_controllers: { [string]: any }) end

function SupporterBoardController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(SupporterRules.ATTRIBUTE):Connect(draw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SupporterRules.FLAG)
		:Connect(draw)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.RING_ATTRIBUTE):Connect(draw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. LOOK_FLAG)
		:Connect(draw)
	-- (issue 3306) the tidy rows, UI/BoardScreen's own switch
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BoardScreen.TIDY_FLAG)
		:Connect(draw)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SupporterRules.AMOUNTS_FLAG)
		:Connect(draw)
	Remotes.event(SupporterRules.TOTAL_REMOTE).OnClientEvent:Connect(function(raw: unknown)
		myTotal = SupporterRules.clean({ spent = raw }).spent
		draw()
	end)
	-- (issue 2885) a clean row's face is a player in this server: redraw as players come and go
	Players.PlayerAdded:Connect(function()
		draw()
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(draw)
	end)
	for _, name in
		{
			SupporterRules.PLACE_ATTRIBUTE,
			SupporterRules.SUPPORTED_ATTRIBUTE,
			SupporterRules.HIDDEN_ATTRIBUTE,
		}
	do
		player:GetAttributeChangedSignal(name):Connect(draw)
	end
	-- the board streams in with the town, and moves between the row and the stand: look now and then
	task.spawn(function()
		local drawnOn: BasePart? = nil
		while true do
			local part = if on() then screen() else nil
			if part ~= drawnOn then
				drawnOn = part
				draw()
			end
			task.wait(2)
		end
	end)
end

return SupporterBoardController
