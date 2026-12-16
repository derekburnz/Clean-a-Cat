--!strict
-- LeaderboardController: draws the three leaderboards on Bubble Square (issue 2049, LeaderboardRules, switch
-- townBoards). LeaderboardService reads the tops into a ReplicatedStorage attribute and this player's places into
-- a Player attribute; this draws them on each board's Screen part as a SurfaceGui in PlayerGui (so the tab buttons
-- take taps and each player sees their own foot line). (issue 2322) What a screen shows is UI/BoardScreen's: the
-- board's picture and title in words, one line on what it ranks, a star tab (all time) and a calendar tab (this week),
-- the top 10 as rank, face, name and number with crowns on the top 3, and "You: 48th" at the foot. A row's face is
-- the avatar of a player in this server with that display name, else a paw (the server sends names only). It also
-- puts a small gold crown over the head of every player the server marks as an all time leader. Display only:
-- nothing here is sent back. (issue 2883) With the switch boardLook on, BoardScreen draws the clean Catch a Cat Cafe
-- look: every row's face comes from the user id the server sends, and the player's own row is ringed.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaderboardRules = require(Shared:WaitForChild("LeaderboardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local Client = script.Parent.Parent
local BoardScreen = require(Client:WaitForChild("UI"):WaitForChild("BoardScreen"))
local Icons = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))

local LeaderboardController = {}

local PIXELS_PER_STUD = 50 -- a 7 x 8.6 stud screen is 350 x 430 px (BoardScreen.SIZE)
local PAPER = Color3.fromHex("FFFDF5")
local CROWN_SIZE = 1.6 -- studs
local CROWN_LIFT = 2.6 -- studs over the head's middle
local LOOK_FLAG = "boardLook" -- LiveFlagSwitches/boardLook.luau (issue 2883)
-- (issue 3319) With the switch playBoard on, the Washers screen shows the Playtime board (LeaderboardRules.shownOn).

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

-- The screen of `board` on the placed row, three boards or four (issue 2415): the board whose Ranks is its key.
local function screenOf(board: LeaderboardRules.Board): BasePart?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	return LeaderboardRules.screenIn(LeaderboardRules.rowIn(town, TownPropRules.FOLDER), board.key)
end

local draw: () -> ()

-- The avatar of a player in this server whose display name is `name`, else nil (BoardScreen draws a paw).
local function faceOf(name: string): string?
	for _, other in Players:GetPlayers() do
		if other.DisplayName == name then
			return `rbxthumb://type=AvatarHeadShot&id={other.UserId}&w=48&h=48`
		end
	end
	return nil
end

-- (issue 2883) The avatar of any user id, for the clean look's rows and foot.
local function faceOfId(id: number): string
	return `rbxthumb://type=AvatarHeadShot&id={id}&w=48&h=48`
end

-- A board's SurfaceGui, made once, with its paper; BoardScreen fills the paper on each draw.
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

draw = function()
	if not on() then
		clearBoards()
		return
	end
	local tops = LeaderboardRules.decodeTops(
		decode(ReplicatedStorage:GetAttribute(LeaderboardRules.ATTRIBUTE))
	)
	local places = LeaderboardRules.decodePlaces(
		decode(player:GetAttribute(LeaderboardRules.PLACES_ATTRIBUTE))
	)
	local clean = LiveFlags.isOn(LOOK_FLAG)
	local playOn = LiveFlags.isOn(LeaderboardRules.PLAY_FLAG)
	for _, board in LeaderboardRules.BOARDS do
		local screen = screenOf(board)
		local shown = LeaderboardRules.shownOn(board, playOn)
		if screen == nil or shown == nil then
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
		local key = board.key
		BoardScreen.draw(
			gui:FindFirstChild("Paper") :: Frame,
			LeaderboardRules.screen(shown, period, tops, places, player.UserId),
			{
				faceOf = faceOf,
				clean = clean,
				faceOfId = faceOfId,
				myFace = faceOfId(player.UserId),
				pickTab = function(picked: string)
					tabs[key] = picked
					draw()
				end,
			}
		)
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
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. LOOK_FLAG)
		:Connect(draw)
	ReplicatedStorage:GetAttributeChangedSignal(
		LiveFlags.ATTRIBUTE_PREFIX .. LeaderboardRules.PLAY_FLAG
	)
		:Connect(draw)
	-- (issue 3306) the tidy rows, UI/BoardScreen's own switch
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BoardScreen.TIDY_FLAG)
		:Connect(draw)
	player:GetAttributeChangedSignal(LeaderboardRules.PLACES_ATTRIBUTE):Connect(draw)
	-- (issue 2322) a row's face is a player in this server: redraw as players come and go
	Players.PlayerAdded:Connect(function()
		draw()
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(draw)
	end)
	-- the boards stream in with the town; look now and then until each screen is drawn, and keep the crowns on heads
	task.spawn(function()
		local drawnOn: { [string]: BasePart? } = {}
		while true do
			if on() then
				for _, board in LeaderboardRules.BOARDS do
					local screen = screenOf(board)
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
