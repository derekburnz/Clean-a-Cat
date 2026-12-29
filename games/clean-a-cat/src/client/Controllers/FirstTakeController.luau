--!strict
-- FirstTakeController: draws the big arrow over a new player's very first cat (switch firstTakeBig, issue 4602;
-- FirstTakeRules has the rules). The cat is the one the Take button and the finger name (CarryController.takePoint),
-- so it points at nothing while that cat is still in its crate (takeSat) or the player is walking up to it.
-- One arrow at a time (UI/ArrowRoom): it waits for the guide's and the screen edge's, and the finger and the small
-- pointer over the cat wait for it. With no clear room for it on the screen it stays away and the finger guides.
-- It runs only while that first cat waits. It only shows: no remote, no tap taken.
-- (switch secondTake, issue 4725, SecondTakeRules) The same arrow once more for the second customer's cat, while a cat
-- is the way on. Taking that cat is told to the server as one more met step, and OpenArrowController leads to it while it
-- is off the screen (FirstTakeController.leadSpot).
-- (switch takeWordsClear, issue 5019) Its words also keep off the coin picture and the idle hint's card, on two lines
-- where one has no clear room.
-- (switch takeNoWords, issue 5133) No words at all: the arrow alone.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local FirstEpicRules = require(Shared:WaitForChild("FirstEpicRules"))
local FirstTakeRules = require(Shared:WaitForChild("FirstTakeRules"))
local GoAffordRules = require(Shared:WaitForChild("GoAffordRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestArrowRules = require(Shared:WaitForChild("QuestArrowRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SecondTakeRules = require(Shared:WaitForChild("SecondTakeRules"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))

local ArrowRoom = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("ArrowRoom"))
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local GoalDo = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("GoalDo"))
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

type Parts = { layer: ScreenGui, arrow: Frame, words: Frame, say: TextLabel, line: string }
local parts: Parts? = nil
local stepping: RBXScriptConnection? = nil
local spot: Vector3? = nil
local lookedAt, zonesAt = -math.huge, -math.huge
local zones: { FirstTakeRules.Box } = {}
local wordZones: { FirstTakeRules.Box } = {} -- (takeWordsClear) and what only the words keep off
local close = false
local second = false -- (secondTake) the arrow running is the second cat's

local function attribute(name: string): unknown
	return player:GetAttribute(name)
end

-- (goAfford) no early quest's target is a Build row
local function neverShort(_kind: string, _id: string): boolean
	return false
end

local function questNow(): string?
	local step = GuideRules.stepNow(attribute(GuideRules.AT_ATTRIBUTE), LiveFlags.isOn)
	return if step then step.id else nil
end

-- (secondTake) Whether a cat is the way on now.
local function secondDue(): boolean
	local id = questNow()
	return SecondTakeRules.due(
		id,
		attribute(GuideRules.READY_ATTRIBUTE) == true,
		QuestArrowRules.wantsCat(attribute, LiveFlags.isOn),
		GoAffordRules.waits(id, attribute, neverShort, LiveFlags.isOn) or GoalDo.waits(id)
	)
end

-- The cat the arrow is for, or nil.
local function catSpot(): Vector3?
	local at: any = nil
	if carry and not second then
		at = carry.takePoint()
	elseif carry and secondDue() then
		at = carry.takePoint(true)
	end
	return if typeof(at) == "Vector3" then at else nil
end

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
	local edge = Kit.stroke(words, 3)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, FirstTakeRules.PAD.X)
	pad.PaddingRight = UDim.new(0, FirstTakeRules.PAD.X)
	pad.PaddingTop = UDim.new(0, FirstTakeRules.PAD.Y)
	pad.PaddingBottom = UDim.new(0, FirstTakeRules.PAD.Y)
	pad.Parent = words
	local say = Instance.new("TextLabel")
	say.Name = "Say"
	say.BackgroundTransparency = 1
	say.AutomaticSize = Enum.AutomaticSize.XY
	say.Size = UDim2.fromOffset(0, 0)
	say.Font = Kit.FONT
	say.TextColor3 = Kit.INK
	-- (firstEpic, issue 4732) a new player's Epic: the words say so, in its colour
	local epic = FirstEpicRules.sayFor(FirstTakeRules.TASK, attribute, LiveFlags.isOn)
	local line = epic or ShowHowRules.TASK_SAY[FirstTakeRules.TASK]
	say.Text = line
	if epic then
		edge.Color = Kit.RARITY[FirstEpicRules.RARITY]
	end
	say.Active = false
	say.Parent = words
	words.Parent = layer
	layer.Parent = playerGui
	parts = { layer = layer, arrow = arrow, words = words, say = say, line = line }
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

-- (takeWordsClear) Puts the words, drawn `drawn` px tall, by the arrow clear of everything; false with no room for them.
local function placeWords(
	p: Parts,
	arrowBox: FirstTakeRules.Box,
	room: Vector2,
	drawn: number
): boolean
	local says = { p.line, FirstTakeRules.twoLines(p.line) }
	local pills = {}
	for index, text in says do
		pills[index] = FirstTakeRules.pill(
			TextService:GetTextSize(text, drawn, Kit.FONT, Vector2.new(10000, 1000))
		)
	end
	local which, box = FirstTakeRules.wordsAt(arrowBox, pills, room, wordZones)
	if which == nil or box == nil then
		return false
	end
	p.say.Text = says[which]
	p.words.Position = UDim2.fromOffset((box.min.X + box.max.X) / 2, box.max.Y)
	return true
end

-- Draws the arrow; false when it has no place now.
local function draw(p: Parts): boolean
	local now = os.clock()
	if now - lookedAt >= LOOK_EVERY then
		lookedAt = now
		spot = catSpot()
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
		if LiveFlags.isOn(FirstTakeRules.WORDS_FLAG) then
			wordZones = table.clone(zones)
			local gap = Vector2.one * FirstTakeRules.GAP -- both have an outline round them, as the words do
			for _, zone in ArrowRoom.pictures() do
				table.insert(wordZones, {
					min = zone.min - origin - gap,
					max = zone.max - origin + gap,
				})
			end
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
	local arrowBox =
		FirstTakeRules.place(tip, size, room, zones, LiveFlags.isOn(FirstTakeRules.UNDER_FLAG))
	if arrowBox == nil then
		return false
	end
	local lift = FirstTakeRules.lift(now, size, Comfort.reducedMotion())
	p.arrow.Size = UDim2.fromOffset(size, size)
	p.arrow.Position = UDim2.fromOffset(tip.X, arrowBox.max.Y - lift)
	p.arrow.Visible = true
	if LiveFlags.isOn(FirstTakeRules.NO_WORDS_FLAG) then
		p.words.Visible = false
		return true
	end
	if LiveFlags.isOn(FirstTakeRules.WORDS_FLAG) then
		p.words.Visible =
			placeWords(p, arrowBox, room, if short then say else say * Comfort.textScale(say, 1))
		return true
	end
	p.say.Text = p.line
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

local lastCarry: unknown = nil

local function refresh()
	local saved = ShowHowRules.metList(player:GetAttribute(ShowHowRules.MET_ATTRIBUTE))
	local carried = player:GetAttribute(CarryRules.ATTRIBUTE)
	local waiting = carried == CarryRules.DOOR
	local first = FirstTakeRules.wanted(
		LiveFlags.isOn(FirstTakeRules.FLAG) and LiveFlags.isOn(ShowHowRules.FIRST_FLAG),
		waiting,
		saved
	)
	local isNext = SecondTakeRules.next(
		LiveFlags.isOn(SecondTakeRules.FLAG) and LiveFlags.isOn(ShowHowRules.FIRST_FLAG),
		saved
	)
	if isNext and carried == CarryRules.ARMS and lastCarry ~= CarryRules.ARMS then
		Remotes.event(ShowHowRules.MET_REMOTE):FireServer(SecondTakeRules.TASK)
	end
	lastCarry = carried
	second = isNext and waiting and SecondTakeRules.early(questNow())
	local wanted = first or second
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
		-- the cat is taken: nothing of this is needed until a second one
		if parts then
			parts.layer:Destroy()
			parts = nil
		end
	end
end

-- (secondTake) Where the second cat is while its arrow may show, for the edge arrow (OpenArrowController); else nil.
function FirstTakeController.leadSpot(): Vector3?
	return if second then spot else nil
end

function FirstTakeController.Init(controllers: { [string]: any })
	carry = controllers.CarryController
end

function FirstTakeController.Start()
	player:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(ShowHowRules.MET_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(GuideRules.AT_ATTRIBUTE):Connect(refresh)
	for _, flag in { FirstTakeRules.FLAG, SecondTakeRules.FLAG, ShowHowRules.FIRST_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	refresh()
end

return FirstTakeController
