--!strict
-- FirstTakeController: draws the big arrow over a new player's very first cat (switch firstTakeBig, issue 4602;
-- FirstTakeRules has the rules). The cat is the one the Take button and the finger name (CarryController.takePoint),
-- so it points at nothing while that cat is still in its crate (takeSat) or the player is walking up to it.
-- One arrow at a time (UI/ArrowRoom): it waits for the guide's and the screen edge's, and the finger and the small
-- pointer over the cat wait for it. With no clear room for it on the screen it stays away and the finger guides.
-- It runs only while that first cat waits. It only shows: no remote, no tap taken.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local FirstTakeRules = require(Shared:WaitForChild("FirstTakeRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))

local ArrowRoom = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("ArrowRoom"))
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Kit"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local FirstTakeController = {}

local ORDER = 28 -- over the HUD, under the edge arrow's layer (29) and the windows
local LOOK_EVERY = 0.1 -- seconds between two looks for the cat's spot
local TEXT, MIN_TEXT = 24, 18 -- the words' size: design px, and the least real px

local player = Players.LocalPlayer
local carry: any = nil

type Parts = { layer: ScreenGui, arrow: Frame, words: Frame, say: TextLabel }
local parts: Parts? = nil
local stepping: RBXScriptConnection? = nil
local spot: Vector3? = nil
local lookedAt, zonesAt = -math.huge, -math.huge
local zones: { FirstTakeRules.Box } = {}
local close = false

local function build(): Parts?
	if parts then
		return parts
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local layer = Instance.new("ScreenGui")
	layer.Name = "CleanACat_FirstTake"
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = true -- viewport pixels, as the camera gives them
	layer.DisplayOrder = ORDER
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local arrow = Instance.new("Frame")
	arrow.Name = "Arrow"
	arrow.AnchorPoint = Vector2.new(0.5, 1)
	arrow.BackgroundTransparency = 1
	arrow.Active = false
	arrow.Visible = false
	arrow.Parent = layer
	local picture = Icons.draw("Pointer", arrow)
	if picture then
		picture.Rotation = -90 -- the picture points left: turned to point down at the cat
	end
	-- the words: a cream pill with ink text, as the finger's (UI/HUD/ShowHow)
	local words = Instance.new("Frame")
	words.Name = "Words"
	words.AnchorPoint = Vector2.new(0.5, 1)
	words.AutomaticSize = Enum.AutomaticSize.XY
	words.Size = UDim2.fromOffset(0, 0)
	words.BackgroundColor3 = Kit.CREAM
	words.Active = false
	words.Visible = false
	Kit.corner(words, UDim.new(0, 14))
	Kit.stroke(words, 3)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = words
	local say = Instance.new("TextLabel")
	say.Name = "Say"
	say.BackgroundTransparency = 1
	say.AutomaticSize = Enum.AutomaticSize.XY
	say.Size = UDim2.fromOffset(0, 0)
	say.Font = Kit.FONT
	say.TextColor3 = Kit.INK
	say.Text = ShowHowRules.TASK_SAY[FirstTakeRules.TASK]
	say.Active = false
	say.Parent = words
	words.Parent = layer
	layer.Parent = playerGui
	parts = { layer = layer, arrow = arrow, words = words, say = say }
	return parts
end

local function hide()
	if parts then
		parts.arrow.Visible = false
		parts.words.Visible = false
	end
	ArrowRoom.take("take", false)
end

-- How far the player is from `at` along the floor.
local function away(at: Vector3): number
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return math.huge
	end
	local gap = (root :: BasePart).Position - at
	return Vector3.new(gap.X, 0, gap.Z).Magnitude
end

-- Draws the arrow; false when it has no place now.
local function draw(p: Parts): boolean
	local now = os.clock()
	if now - lookedAt >= LOOK_EVERY then
		lookedAt = now
		local at: any = if carry then carry.takePoint() else nil
		spot = if typeof(at) == "Vector3" then at else nil
	end
	local camera = Workspace.CurrentCamera
	local at = spot
	if at == nil or camera == nil or UI.anyWindowOpen() or not ArrowRoom.free("take") then
		return false
	end
	close = FirstTakeRules.near(away(at), close)
	if close then
		return false -- the finger on the Take button
	end
	local seen, onScreen = camera:WorldToViewportPoint(at + Vector3.new(0, FirstTakeRules.UP, 0))
	if not onScreen then
		return false -- the screen edge's arrow
	end
	local origin = ArrowRoom.origin(p.layer)
	if now - zonesAt >= ArrowRoom.EVERY then
		zonesAt = now
		zones = {}
		for _, zone in ArrowRoom.hud() do
			table.insert(zones, { min = zone.min - origin, max = zone.max - origin })
		end
	end
	local scale, short = Kit.screenScale()
	local size = FirstTakeRules.size(scale)
	local say = math.max(MIN_TEXT, math.floor(TEXT * scale + 0.5))
	-- (bigTextTrue, issue 4673) on a phone the words keep this size with Roblox's bigger text: grown, they found no
	-- clear room and stayed away
	p.say.TextSize = if short then Kit.keepText(say, 1) else say
	-- the camera's px start at the screen's corner, the layer's where the notch ends
	local tip = Vector2.new(seen.X, seen.Y) - (origin + GuiService:GetGuiInset())
	local room = p.layer.AbsoluteSize
	local arrowBox = FirstTakeRules.arrowBox(tip, size)
	if not FirstTakeRules.fits(arrowBox, room, zones) then
		return false
	end
	local lift = FirstTakeRules.lift(now, size, Comfort.reducedMotion())
	p.arrow.Size = UDim2.fromOffset(size, size)
	p.arrow.Position = UDim2.fromOffset(tip.X, arrowBox.max.Y - lift)
	p.arrow.Visible = true
	local clear = false
	for _, box in FirstTakeRules.wordBoxes(arrowBox, p.words.AbsoluteSize) do
		if FirstTakeRules.fits(box, room, zones) then
			p.words.Position = UDim2.fromOffset((box.min.X + box.max.X) / 2, box.max.Y)
			clear = true
			break
		end
	end
	p.words.Visible = clear
	return true
end

local function step()
	local p = parts
	if p == nil then
		return
	end
	if draw(p) then
		ArrowRoom.take("take", true)
	else
		hide()
	end
end

local function refresh()
	local wanted = FirstTakeRules.wanted(
		LiveFlags.isOn(FirstTakeRules.FLAG) and LiveFlags.isOn(ShowHowRules.FIRST_FLAG),
		player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.DOOR,
		ShowHowRules.metList(player:GetAttribute(ShowHowRules.MET_ATTRIBUTE))
	)
	if wanted and stepping == nil then
		if build() == nil then
			return
		end
		spot, close = nil, false
		lookedAt, zonesAt = -math.huge, -math.huge
		stepping = RunService.RenderStepped:Connect(step)
	elseif not wanted and stepping then
		stepping:Disconnect()
		stepping = nil
		hide()
		-- the first cat is taken: nothing of this is needed again
		if parts then
			parts.layer:Destroy()
			parts = nil
		end
	end
end

function FirstTakeController.Init(controllers: { [string]: any })
	carry = controllers.CarryController
end

function FirstTakeController.Start()
	player:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(ShowHowRules.MET_ATTRIBUTE):Connect(refresh)
	for _, flag in { FirstTakeRules.FLAG, ShowHowRules.FIRST_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	refresh()
end

return FirstTakeController
