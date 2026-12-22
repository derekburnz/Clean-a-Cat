--!strict
-- TreatsBoardController: the daily treats board on the spa wall (TreatsBoardRules, switch treatsBoard with
-- checkinCard, issue 1772). This device places Model-Agent's CleanACat_Prop_TreatsBoard at its own player's plot's
-- TreatsBoardSpot (no other spa shows one here, and the server places nothing) once the Check in card has started,
-- and draws the card's seven days on its Card1 to Card7 parts from the same tiles the card draws: one picture and one
-- count a day with its digit in a corner, today tilted with the gold edge and a gentle bob, the next day with the lilac
-- edge, taken days dimmed with the Stamp part shown. While a day waits a present floats over the board. Reduced Motion
-- (Comfort) stops the bob and the float. Its hand prompt claims today through the card's RequestCheckin, or opens the
-- card when nothing waits. Nothing opens by itself and nothing new goes over the network.
-- (switch treatsSnappy, issue 3871) A claim shows on the board at the tap, before the server's answer, and only the
-- cards that changed are drawn again.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TreatsBoardRules = require(Shared:WaitForChild("TreatsBoardRules"))

local Client = script.Parent.Parent
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(Client:WaitForChild("UI"):WaitForChild("Kit"))
local UI = require(Client:WaitForChild("UI"))

local TreatsBoardController = {}

local CHECK_SECONDS = 2
local PIXELS_PER_STUD = 60
local TILT = -6 -- degrees, today's card
local NOW_FILL, NOW_EDGE = Color3.fromHex("FFE98F"), Color3.fromHex("E8A21A") -- the card's checkinToday colours
local NEXT_EDGE = Color3.fromHex("9B6BE0")
local DONE_FILL = Color3.fromHex("E9E4DC")
local PAPER = Color3.fromHex("FFFDF5")

local player = Players.LocalPlayer
local board: Model? = nil
local drawnKey: string? = nil
local cardKeys: { [number]: string } = {} -- (treatsSnappy) day -> what its card was drawn from
local presentKey: string? = nil -- (treatsSnappy) the same for the present
local pending: number? = nil -- (treatsSnappy) the day tapped and sent, until the server's days have it
local claims = 0 -- counts the taps sent, so an old tap's give up never ends a newer one

local function serverState(): (number?, number)
	return CheckinViewRules.read(
		player:GetAttribute(CheckinRules.READY_ATTRIBUTE),
		player:GetAttribute(CheckinRules.DAYS_ATTRIBUTE)
	)
end

-- What the board shows: the server's state, with a claim still on its way counted as taken (treatsSnappy).
local function state(): (number?, number)
	local ready, days = serverState()
	return TreatsBoardRules.drawn(ready, days, pending)
end

local function ownPlot(): Model?
	local slot = player:GetAttribute(SpaLayout.SLOT_ATTRIBUTE)
	return if type(slot) == "number" then SpaLayout.plotModel(slot) else nil
end

local function remove()
	if board then
		board:Destroy()
	end
	board = nil
	drawnKey = nil
	table.clear(cardKeys)
	presentKey = nil
end

-- The board in the player's own plot, placed when missing; nil when it should not show or cannot be placed.
local function place(): Model?
	local ready, days = state()
	local plot = ownPlot()
	if plot == nil or not TreatsBoardRules.shown(LiveFlags.isOn, ready, days) then
		remove()
		return nil
	end
	local current = board
	if current and current.Parent == plot then
		return current
	end
	remove()
	local spot = plot:FindFirstChild(TreatsBoardRules.SPOT, true)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(TreatsBoardRules.ASSET) else nil
	if not (spot and spot:IsA("Attachment") and asset and asset:IsA("Model")) then
		return nil
	end
	local made = (asset :: Model):Clone() :: Model
	made.Name = TreatsBoardRules.MODEL_NAME
	made:PivotTo((spot :: Attachment).WorldCFrame)
	for _, part in made:GetDescendants() do
		if part:IsA("BasePart") then
			local p = part :: BasePart
			p.Anchored = true
			p.CanCollide = false
		end
	end
	made.Parent = plot
	board = made
	return made
end

local function bob(target: GuiObject, rise: number)
	if Comfort.reducedMotion() then
		return
	end
	local start = target.Position
	local tween = TweenService:Create(
		target,
		TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = start - UDim2.fromOffset(0, rise) }
	)
	tween:Play()
	target.Destroying:Connect(function()
		tween:Cancel()
	end)
end

local function drawCard(part: BasePart, tile: CheckinViewRules.Tile, look: string)
	local old = part:FindFirstChild("DayGui")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "DayGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Parent = part

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromScale(0.9, 0.9)
	card.BackgroundColor3 = if look == "today"
		then NOW_FILL
		elseif look == "got" then DONE_FILL
		else PAPER
	card.Rotation = if look == "today" then TILT else 0
	card.Parent = gui
	Kit.corner(card, UDim.new(0, 10))
	local edge = Kit.stroke(card, if look == "today" then 6 elseif look == "next" then 4 else 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = if look == "today"
		then NOW_EDGE
		elseif look == "next" then NEXT_EDGE
		else Kit.LINE_STRONG

	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.45)
	pic.Size = UDim2.fromScale(0.62, 0.62)
	pic.Parent = card
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = pic
	Icons.draw(tile.icon, pic, look == "got")

	local count = TreatsBoardRules.count(tile.what)
	if count ~= "" then
		local label = Instance.new("TextLabel")
		label.Name = "Count"
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = UDim2.fromScale(0.5, 0.97)
		label.Size = UDim2.fromScale(0.9, 0.22)
		label.Font = Kit.FONT
		label.TextScaled = true
		label.TextColor3 = Kit.INK
		label.TextTransparency = if look == "got" then 0.45 else 0
		label.Text = count
		label.Parent = card
	end

	local digit = Instance.new("TextLabel")
	digit.Name = "Day"
	digit.BackgroundColor3 = if look == "today" then NOW_EDGE else Kit.WHITE
	digit.Position = UDim2.fromOffset(4, 4)
	digit.Size = UDim2.fromScale(0.24, 0.2)
	digit.Font = Kit.FONT
	digit.TextScaled = true
	digit.TextColor3 = Kit.INK
	digit.Text = tostring(tile.day)
	digit.Parent = card
	Kit.corner(digit, UDim.new(0.5, 0))

	if look == "got" and LiveFlags.isOn(TreatsBoardRules.TIDY_FLAG) then
		local paw = Instance.new("Frame")
		paw.Name = "Paw"
		paw.BackgroundTransparency = 1
		paw.AnchorPoint = Vector2.new(1, 0)
		paw.Position = UDim2.new(1, -4, 0, 4)
		paw.Size = UDim2.fromScale(0.3, 0.3)
		paw.Parent = card
		local pawRatio = Instance.new("UIAspectRatioConstraint")
		pawRatio.Parent = paw
		Icons.draw("Paw", paw)
	end

	if look == "today" then
		bob(card, 6)
	end
end

local function drawPresent(model: Model, ready: number?)
	local anchor = model:FindFirstChild(TreatsBoardRules.PROMPT, true)
	if not (anchor and anchor:IsA("Attachment")) then
		return
	end
	local old = anchor:FindFirstChild("Present")
	if old then
		old:Destroy()
	end
	if ready == nil then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Present"
	gui.Size = UDim2.fromScale(2.4, 2.4)
	if LiveFlags.isOn(TreatsBoardRules.TIDY_FLAG) then
		-- Out from the wall along the board's front (the Prompt attachment faces the room), so the camera-facing
		-- picture never cuts into the wall behind it.
		gui.StudsOffsetWorldSpace = (anchor :: Attachment).WorldCFrame.LookVector
				* TreatsBoardRules.PRESENT_OUT
			+ Vector3.new(0, TreatsBoardRules.PRESENT_UP, 0)
	else
		gui.StudsOffset = Vector3.new(0, 3.2, 0)
	end
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	gui.Adornee = anchor
	gui.Parent = anchor
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.Size = UDim2.fromScale(1, 1)
	pic.Parent = gui
	Icons.draw("Gift", pic)
	bob(pic, 10)
end

local sync: () -> ()

-- Asks the server for today's reward. (treatsSnappy) The board shows the day taken at once; if the server never lists
-- it, the day waits again after PENDING_SECONDS.
local function claim(day: number)
	Remotes.event("RequestCheckin"):FireServer()
	if not LiveFlags.isOn(TreatsBoardRules.SNAPPY_FLAG) then
		return
	end
	pending = day
	claims += 1
	local mine = claims
	sync()
	task.delay(TreatsBoardRules.PENDING_SECONDS, function()
		if pending ~= nil and claims == mine then
			pending = nil
			sync()
		end
	end)
end

local function addPrompt(model: Model)
	local anchor = model:FindFirstChild(TreatsBoardRules.PROMPT, true)
	if not (anchor and anchor:IsA("Attachment")) or anchor:FindFirstChild("TreatsPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TreatsPrompt"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = TreatsBoardRules.REACH
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function()
		local ready, days = state()
		if not TreatsBoardRules.shown(LiveFlags.isOn, ready, days) then
			return
		end
		if pending ~= nil then
			return -- (treatsSnappy) the claim is on its way: a second tap must not open the card before it lands
		end
		if ready ~= nil and TreatsBoardRules.tap(ready) == "claim" then
			claim(ready)
		else
			UI.open("Checkin")
		end
	end)
end

function sync()
	local _, serverDays = serverState()
	if pending ~= nil and not TreatsBoardRules.waits(serverDays, pending) then
		pending = nil -- the server has it
	end
	local model = place()
	if model == nil then
		return
	end
	addPrompt(model)
	local ready, days = state()
	local plus = CheckinRules.plusOn(LiveFlags.isOn)
	local best = LiveFlags.isOn(CheckinRules.BEST_FLAG)
	local week = CheckinViewRules.week(player:GetAttribute(CheckinRules.WEEK_ATTRIBUTE))
	local tidy = LiveFlags.isOn(TreatsBoardRules.TIDY_FLAG)
	local snappy = LiveFlags.isOn(TreatsBoardRules.SNAPPY_FLAG)
	local still = Comfort.reducedMotion()
	local key = `{ready}/{days}/{plus}/{best}/{week}/{still}/{tidy}/{snappy}`
	if key == drawnKey then
		return
	end
	drawnKey = key
	local anchor = model:FindFirstChild(TreatsBoardRules.PROMPT, true)
	local prompt = if anchor then anchor:FindFirstChild("TreatsPrompt") else nil
	if prompt and prompt:IsA("ProximityPrompt") then
		(prompt :: ProximityPrompt).ActionText = if TreatsBoardRules.tap(ready) == "claim"
			then "Claim"
			else "Look"
	end
	for _, tile in CheckinViewRules.tiles(ready, days, plus, week, best) do
		local look: TreatsBoardRules.Look = TreatsBoardRules.look(tile.day, ready, days)
		local part = model:FindFirstChild(`{TreatsBoardRules.CARD}{tile.day}`, true)
		local cardKey = TreatsBoardRules.cardKey(tile.icon, tile.what, look, tidy, still)
		if part and part:IsA("BasePart") and not (snappy and cardKeys[tile.day] == cardKey) then
			drawCard(part :: BasePart, tile, look)
			cardKeys[tile.day] = cardKey
		end
		local stamp = model:FindFirstChild(`{TreatsBoardRules.STAMP}{tile.day}`, true)
		if stamp and stamp:IsA("BasePart") then
			(stamp :: BasePart).Transparency = if look == "got" and not tidy then 0 else 1
		end
	end
	local nextPresent = `{ready ~= nil}/{tidy}/{still}`
	if not (snappy and presentKey == nextPresent) then
		drawPresent(model, ready)
		presentKey = nextPresent
	end
end

function TreatsBoardController.Init(_controllers: { [string]: any }) end

function TreatsBoardController.Start()
	for _, name in
		{
			CheckinRules.READY_ATTRIBUTE,
			CheckinRules.DAYS_ATTRIBUTE,
			CheckinRules.WEEK_ATTRIBUTE,
			SpaLayout.SLOT_ATTRIBUTE,
		}
	do
		player:GetAttributeChangedSignal(name):Connect(sync)
	end
	task.spawn(function()
		while true do
			sync()
			task.wait(CHECK_SECONDS)
		end
	end)
end

return TreatsBoardController
