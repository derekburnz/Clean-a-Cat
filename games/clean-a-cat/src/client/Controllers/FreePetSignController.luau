--!strict
-- FreePetSignController: the free pet sign's board on this device (switch freePetSign, issue 4054; Derek 2026-12-22:
-- "make the free pet for joining group obvious like this as it pulls lots of group joins"). While the town's TownGift
-- model is CleanACat_Prop_FreePetSign, this draws UI/FreePetSign on its Screen part from the free pet card's own
-- state (GiftCardController.state, FreePetViewRules.gifts, FreePetSignRules.view), with the pet that is popping out
-- of the crate now on its tile (FreePetShowController.showing), and draws it again only when what it says changes.
-- The SurfaceGui lives in the PlayerGui with the Screen as its Adornee, so a tap reaches it: a tap from within
-- FreePetSignRules.TAP_REACH studs opens the free pet card, as walking into the stand's ring does. The big words over
-- the stand are StationTitleController's. Looks only: it fires no remote, and the card's buttons do the asking.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FreePetSignRules = require(Shared:WaitForChild("FreePetSignRules"))
local FreePetViewRules = require(Shared:WaitForChild("FreePetViewRules"))
local GiftFlowRules = require(Shared:WaitForChild("GiftFlowRules"))
local GiftViewRules = require(Shared:WaitForChild("GiftViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local FreePetSign = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("FreePetSign"))

local FreePetSignController = {}

local GUI_NAME = "FreePetSignBoard"
local LOOK_SECONDS = 0.25 -- the tile follows the popping pet within a quarter second
local SEEN_FROM = 160 -- studs: as far as the pets' show runs (FreePetShowRules.NEAR)

local cards: any = nil -- GiftCardController
local show: any = nil -- FreePetShowController
local player = Players.LocalPlayer
local gui: SurfaceGui? = nil
local paper: Frame? = nil
local tapped: RBXScriptConnection? = nil
local stand: Model? = nil -- the sign the board is on
local drawn = "" -- FreePetSignRules.key of what the board shows

local function townStand(): Model?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local found = if stations
		then stations:FindFirstChild(TownPropRules.NAME_PREFIX .. FreePetSignRules.STATION)
		else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function drop()
	if tapped then
		tapped:Disconnect()
		tapped = nil
	end
	if gui then
		gui:Destroy()
	end
	gui, paper, stand, drawn = nil, nil, nil, ""
end

-- The card's state as the card draws it: with the stand's stage, which the server keeps on a Player attribute.
local function stateNow(): GiftViewRules.State
	local card: GiftViewRules.State = cards.state()
	local now = table.clone(card)
	local stage = player:GetAttribute(GiftFlowRules.STAGE_ATTRIBUTE)
	if typeof(stage) == "number" then
		now.stage = stage
	end
	return now
end

-- A tap on the board: the card opens for a player standing near the stand, as its ring opens it.
local function onTap()
	local model = stand
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if model == nil or model.Parent == nil or not (root and root:IsA("BasePart")) then
		return
	end
	local away = ((root :: BasePart).Position - model:GetPivot().Position).Magnitude
	if FreePetSignRules.reach(away) then
		cards.open()
	end
end

local function boardOn(screen: BasePart): Frame
	local made = paper
	if gui and made and gui.Parent then
		gui.Adornee = screen
		return made
	end
	drop()
	local board = Instance.new("SurfaceGui")
	board.Name = GUI_NAME
	board.Face = Enum.NormalId.Front -- the stand's front (-Z) faces the fountain
	board.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	-- the canvas fills the Screen part whatever size the model gives it (7.25 studs across: 80 px a stud)
	board.PixelsPerStud = FreePetSign.SIZE.X / math.max(screen.Size.X, 0.1)
	board.LightInfluence = 0
	board.ResetOnSpawn = false
	board.MaxDistance = SEEN_FROM
	board.Adornee = screen
	local sheet = Instance.new("Frame")
	sheet.Name = "Paper"
	sheet.Size = UDim2.fromScale(1, 1)
	sheet.Parent = board
	board.Parent = player:WaitForChild("PlayerGui")
	gui, paper = board, sheet
	return sheet
end

local function look()
	local model = townStand()
	local screen: Instance? = nil
	if
		model
		and LiveFlags.isOn(FreePetSignRules.FLAG)
		and FreePetSignRules.stands(model:GetAttribute(TownPropRules.ASSET_ATTRIBUTE))
	then
		screen = model:FindFirstChild(FreePetSignRules.SCREEN, true)
	end
	if not (model and screen and screen:IsA("BasePart")) then
		if gui then
			drop()
		end
		return
	end
	local camera = Workspace.CurrentCamera
	local away = if camera
		then (camera.CFrame.Position - model:GetPivot().Position).Magnitude
		else math.huge
	if away > SEEN_FROM and drawn ~= "" then
		return -- too far to see: it keeps what it shows until someone can
	end
	local sheet = boardOn(screen :: BasePart)
	stand = model
	local view = FreePetSignRules.view(
		FreePetViewRules.gifts(stateNow(), LiveFlags.isOn),
		if show then show.showing() else nil
	)
	local key = FreePetSignRules.key(view)
	if view == nil or key == drawn then
		return
	end
	drawn = key
	FreePetSign.draw(sheet, view)
	if tapped == nil then
		tapped = FreePetSign.onTap(sheet, onTap)
	end
end

function FreePetSignController.Init(controllers: { [string]: any })
	cards = controllers.GiftCardController
	show = controllers.FreePetShowController
end

function FreePetSignController.Start()
	if player == nil or cards == nil then
		return
	end
	task.spawn(function()
		while true do
			local ok, problem = pcall(function()
				look()
				return nil :: any
			end)
			if not ok then
				warn(`[FreePetSign] {problem}`)
				pcall(drop)
				task.wait(5) -- try again in a while, not four times a second
			end
			task.wait(LOOK_SECONDS)
		end
	end)
end

return FreePetSignController
