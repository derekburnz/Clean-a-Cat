--!strict
-- BoothSignController: writes the Event Booth's name on its sign (issue 2484). Model-Agent's CleanACat_Prop_EventBooth
-- stands on Bubble Square as Workspace.SpaPlots.Town.Stations.TownEventBooth (TownPropRules station EventBooth,
-- switch eventBooth) with a blank cream board over its roof, the part named Screen. Nothing drew on it, so the look
-- check (issue 2459) found a blank white sign. This client draws a SurfaceGui on it: a picture on each side of the
-- name, so it reads from the picture alone. While Winter Bells runs (switch christmasEvent) it is a bell and
-- "Winter Bells", the window the booth opens; otherwise a star and "Event Booth". Looks only: no remote, nothing saved.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellViewRules = require(Shared:WaitForChild("BellViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local Client = (script.Parent :: Instance).Parent :: Instance
local UIFolder = Client:WaitForChild("UI")
local Icons = require(UIFolder:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(UIFolder:WaitForChild("Kit"))

local EVENT_FLAG = "christmasEvent"
local STATION = "EventBooth"
local SCREEN_NAME = "Screen"
local GUI_NAME = "CleanACat_BoothSign"
local PIXELS_PER_STUD = 60 -- the 6 by 2.8 stud board is a 360 by 168 canvas
local PLAIN_TEXT = "Event Booth"
local PAPER = Color3.fromHex("FFF9F2") -- the board's own cream

local BoothSignController = {}

local drawnOn: BasePart? = nil
local drawnText = ""

local function screenPart(): BasePart?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild("Town") else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local booth = if stations
		then stations:FindFirstChild(TownPropRules.NAME_PREFIX .. STATION)
		else nil
	local screen = if booth then booth:FindFirstChild(SCREEN_NAME, true) else nil
	return if screen and screen:IsA("BasePart") then screen :: BasePart else nil
end

local function picture(name: string, order: number, parent: Instance)
	local holder = Instance.new("Frame")
	holder.Name = `Pic{order}`
	holder.LayoutOrder = order
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(0.2, 0.8)
	holder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	holder.Parent = parent
	Icons.draw(name, holder)
end

local function draw()
	local screen = screenPart()
	local winter = LiveFlags.isOn(EVENT_FLAG)
	local text = if winter then BellViewRules.TITLE else PLAIN_TEXT
	if screen == drawnOn and text == drawnText then
		return
	end
	drawnOn, drawnText = screen, text
	if screen == nil then
		return
	end
	local old = screen:FindFirstChild(GUI_NAME)
	if old then
		old:Destroy()
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = GUI_NAME
	gui.Face = Enum.NormalId.Front -- the booth's front (-Z) faces the fountain
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Parent = screen
	local paper = Instance.new("Frame")
	paper.Name = "Paper"
	paper.BackgroundColor3 = PAPER
	paper.BorderSizePixel = 0
	paper.Size = UDim2.fromScale(1, 1)
	paper.Parent = gui
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.Padding = UDim.new(0.02, 0)
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Parent = paper
	local pic = if winter then "WinterBell" else "Star"
	picture(pic, 1, paper)
	local label = Instance.new("TextLabel")
	label.Name = "Words"
	label.LayoutOrder = 2
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.56, 0.6)
	label.Font = Kit.FONT
	label.Text = text
	label.TextColor3 = Kit.INK
	label.TextScaled = true
	label.Parent = paper
	picture(pic, 3, paper)
end

function BoothSignController.Init(_controllers: { [string]: any }) end

function BoothSignController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. EVENT_FLAG)
		:Connect(draw)
	-- the booth streams in with the town and is placed again when its switch turns; look now and then
	task.spawn(function()
		while true do
			draw()
			task.wait(5)
		end
	end)
end

return BoothSignController
