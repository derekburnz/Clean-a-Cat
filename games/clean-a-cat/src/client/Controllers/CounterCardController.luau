--!strict
-- CounterCardController: a CounterCard over each cat waiting on the counter in the player's own spa, and a pale wash
-- of its owner's shirt colour on that cat's mat (issue 745 part 2, switch counterCards with counterLine and heartBar;
-- shared/CounterCardRules says why). FigureService puts each counter cat under its customer's figure as CounterCat
-- (CounterRules), with its place as CounterPlace; the figure carries HeartFill. This only draws: it never asks the
-- server for anything, and the Take prompt on the cat stays the tap.
--
-- (switch rarityMark, issue 1724) With it on each card also carries a RarityTag just over its heart bar: the cat's own
-- face and a gem in its rarity's colour and shape (shared/RarityMarkRules). The cat's kind (CatKind) gives the
-- rarity and its dirt level picks the face; nothing is asked of the server.
--
-- (switch tagSteady, issue 3743, Derek 2026-12-21: "dont move the circles up and down when cat stands/lies down")
-- With it on the card and tag hang from a small invisible part that follows the cat's Body with its idle pose taken
-- off (CatMotion.rest), so a loaf, a sleep or a stretch no longer drags them down and up; a walk along the counter
-- still carries them.
--
-- (switch quietHints, issue 3840) heartLow was sound only: with the switch on, when a waiting cat's heart bar falls to
-- the grumpy line (HeartController fires Moments.HeartLow for the player's own line) that cat's card heart beats
-- with a soft glow behind it (CounterCard.pulse), so the moment shows with the sound off.
--
-- (switch tagLevel, issue 3911) every card and tag hangs in one row, whatever its counter place (rowOf, fitBars).
--
-- (switch tagOneSize, issue 4586) every card and tag is one px size, near or far (oneSize below).
--
-- (switch tagInside, issue 3875) the face tags show only while the player is under their own spa's roof (outside below).
--
-- A card goes when its cat leaves the counter (packed back into the carrier, taken, or the figure goes) or the switch
-- goes off, and the mats go back to their own colour then.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local CounterCardRules = require(Shared:WaitForChild("CounterCardRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local HeartRules = require(Shared:WaitForChild("HeartRules"))
local LineRecord = require(Shared:WaitForChild("LineRecord"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RarityMarkRules = require(Shared:WaitForChild("RarityMarkRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WalkRules = require(Shared:WaitForChild("WalkRules"))

local CounterCard = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("CounterCard"))
-- (cardAfterCrate, issue 1998) the card waits until the cat is out of its crate: Motion-FX's CounterCrate marks it
local CounterCrate =
	require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CounterCrate")) :: any
local RarityTag = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("RarityTag"))
-- (tagInside) whether the own spa's roof is over the player
local OwnRoof = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("OwnRoof"))
-- (tagSteady) the cat's rest frame, its idle pose taken off
local CatMotion =
	require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CatMotion")) :: any

local CounterCardController = {}

type Shown = {
	card: CounterCard.Card,
	tag: RarityTag.Tag?, -- (rarityMark) the cat's face and rarity gem over the bar
	adornee: BasePart,
	slim: boolean,
	ring: boolean, -- (rarityRing) the tag is the face in its ring alone
	scale: number, -- (tagAlways) the tag's size now, by the camera's distance; 1 with the switch off
	barTall: number?, -- (tagOneSize) the heart bar's height in px; nil with the switch off
	figure: Model,
	connections: { RBXScriptConnection },
}

local shown: { [Model]: Shown } = {} -- by counter cat
-- Cats whose card has grown in once (switch counterCardFx, issue 803): a redraw, or CounterPlace arriving late and
-- the card being made again, never grows twice. Cleared when the cat is destroyed.
local grown: { [Model]: boolean } = {}
-- (rarityMark) Cats whose tag has pulsed once: a redraw never pulses again. Weak, so a cat that is gone drops out.
local pulsed: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local FX_FLAG = "counterCardFx"
local matColors: { [BasePart]: Color3 } = {} -- each tinted mat's own colour, to put back
local guiParent: Instance? = nil
local RETRY_SECONDS = { 0.25, 1, 3 } -- timed tries for a newcomer's card that could not show at once (issue 853)

local STEADY_FLAG = "tagSteady"
local QUIET_FLAG = "quietHints"
-- (tagSteady) Each counter cat's steady part and the Body it follows. One per cat for as long as the cat lives, so a
-- card made again (a redraw, a fade out) hangs from the same part. Moved every frame by moveSteady.
type Steady = { part: BasePart, body: BasePart, offAt: number? } -- offAt: when its card went
local STEADY_KEEP = 3 -- seconds a part outlives its card, for the card's fade out and a quick redraw
local steadies: { [Model]: Steady } = {}

local function on(): boolean
	return CounterCardRules.on(LiveFlags.isOn)
end

local function ownPlot(): Model?
	local slot = SpaLayout.slotOf()
	return if slot then SpaLayout.plotModel(slot) else nil
end

local function shirtOf(figure: Model): Color3?
	local torso = figure:FindFirstChild("UpperTorso") or figure:FindFirstChild("Torso")
	return if torso and torso:IsA("BasePart") then (torso :: BasePart).Color else nil
end

-- Place `place`'s mat in the player's plot: the part whose name ends as that place's mat does, on any plot and on
-- the wall counter (issue 2614; the big plot's full name found nothing in the walk-in spa, and a mat's Model has the
-- same name as its part). Kept by place until the part leaves the plot.
local matParts: { [number]: BasePart } = {}
local function mat(place: unknown): BasePart?
	local plot = ownPlot()
	if plot == nil or type(place) ~= "number" or CounterCardRules.matSuffix(place) == nil then
		return nil
	end
	local kept = matParts[place]
	if kept and kept:IsDescendantOf(plot) then
		return kept
	end
	matParts[place] = nil
	for _, descendant in plot:GetDescendants() do
		if descendant:IsA("BasePart") and CounterCardRules.isMat(descendant.Name, place) then
			local part = descendant :: BasePart
			matParts[place] = part
			return part
		end
	end
	return nil
end

local function untintAll()
	for part, color in matColors do
		if part.Parent then
			part.Color = color
		end
	end
	table.clear(matColors)
end

-- Every mat with a cat on it takes its owner's wash; every other one gets its own colour back.
local function tintMats()
	local want: { [BasePart]: Color3 } = {}
	for cat, entry in shown do
		local part = mat(cat:GetAttribute(CounterRules.PLACE_ATTRIBUTE))
		local shirt = shirtOf(entry.figure)
		if part and shirt then
			want[part] = CounterCardRules.matColor(shirt)
		end
	end
	for part, color in matColors do
		local wanted: Color3? = want[part]
		if wanted == nil then
			if part.Parent then
				part.Color = color
			end
			matColors[part] = nil
		end
	end
	for part, color in want do
		local own: Color3? = matColors[part]
		if own == nil then
			matColors[part] = part.Color
		end
		part.Color = color
	end
end

-- (rarityMark) The cat's dirt level for its face: its own (DirtLevel), or its customer's record's (flat customers).
local function dirtOf(cat: Model, figure: Model): number?
	return RarityMarkRules.dirt(cat:GetAttribute(DirtRules.ATTRIBUTE))
		or RarityMarkRules.dirt(figure:GetAttribute(LineRecord.DIRT))
end

-- (rarityMark) The tag for `cat`, or nil with the switch off or for a cat whose kind is not known yet.
local function tagFor(cat: Model, figure: Model, adornee: BasePart): RarityTag.Tag?
	if not RarityMarkRules.on(LiveFlags.isOn) or guiParent == nil then
		return nil
	end
	local kind = cat:GetAttribute(CounterRules.KIND_ATTRIBUTE)
	if type(kind) ~= "string" then
		return nil
	end
	local rarity: string = CatRules.rarityOf(kind) or "Common"
	local tag = RarityTag.new(
		adornee,
		guiParent :: Instance,
		kind,
		rarity,
		dirtOf(cat, figure),
		RarityMarkRules.ring(LiveFlags.isOn),
		RarityMarkRules.always(LiveFlags.isOn)
	)
	if
		RarityMarkRules.pulses(rarity)
		and not pulsed[cat]
		and not RarityMarkRules.oneSize(LiveFlags.isOn)
	then
		pulsed[cat] = true
		tag.pulse()
	end
	return tag
end

local function redraw(cat: Model)
	local entry = shown[cat]
	if entry then
		entry.card.set(
			CounterCardRules.fill(entry.figure:GetAttribute(HeartRules.FILL_ATTRIBUTE)),
			shirtOf(entry.figure)
		)
	end
end

-- (rarityMark) The tags are a fixed size on screen, so how much of each shows goes by the room on screen between the
-- counter cats (RarityMarkRules.mode): from far off on a phone only the gems show, or nothing. Measured a few times
-- a second while any tag is up; a handful of points, so nothing for a phone.
local tagMode: RarityMarkRules.Mode = "full"
local tagClock = 0

-- The counter place whose row `cat`'s card and tag hang in: its own, where every second one is lifted, or with
-- tagLevel none, which is the one unlifted row for all.
local function rowOf(cat: Model): unknown
	if LiveFlags.isOn(CounterCardRules.LEVEL_FLAG) then
		return nil
	end
	return cat:GetAttribute(CounterRules.PLACE_ATTRIBUTE)
end

-- (issue 1922) Tells the Take pill where the top of this cat's heart bar and tag is (RarityMarkRules.over), on the
-- cat itself: CarryController reads it for its prompt. Set on this device only.
local function markTop(cat: Model, entry: Shown)
	local over = RarityMarkRules.over(
		rowOf(cat),
		entry.slim,
		if entry.tag then tagMode else nil,
		entry.ring,
		entry.scale,
		entry.barTall
	)
	if cat:GetAttribute(RarityMarkRules.OVER_ATTRIBUTE) ~= over then
		cat:SetAttribute(RarityMarkRules.OVER_ATTRIBUTE, over)
	end
end

-- (switch tagOneSize, issue 4586) Every tag and slim bar at the one size this screen's height gives. Nothing is
-- touched again until the screen itself changes.
local function oneSize(height: number)
	local scale = RarityMarkRules.oneScale(height)
	local bar = CounterCardRules.oneBar(scale)
	for cat, entry in shown do
		local barTall = if entry.slim then bar.Y else nil
		if entry.scale ~= scale or entry.barTall ~= barTall then
			entry.scale = scale
			entry.barTall = barTall
			entry.card.fixed(bar)
			local tag = entry.tag
			if tag then
				tag.scale(scale)
				tag.place(rowOf(cat), entry.slim, barTall)
			end
			markTop(cat, entry)
		end
	end
end

-- (switch tagAlways, issue 3286) Each tag's size follows how far the camera is from its cat
-- (RarityMarkRules.scaleAt). Every frame while a tag is up: one distance per counter cat, and a tag is touched only
-- when its stepped size changes.
local function sizeTags()
	local camera = Workspace.CurrentCamera
	if camera == nil or not RarityMarkRules.always(LiveFlags.isOn) then
		return
	end
	if RarityMarkRules.oneSize(LiveFlags.isOn) then
		oneSize(camera.ViewportSize.Y)
		return
	end
	local eye = camera.CFrame.Position
	local big = RarityMarkRules.big(LiveFlags.isOn) -- (tagBig, issue 3492) twice the size
	for cat, entry in shown do
		local tag = entry.tag
		if tag then
			local scale = RarityMarkRules.scaleAt((entry.adornee.Position - eye).Magnitude, big)
			if scale ~= entry.scale then
				entry.scale = scale
				tag.scale(scale)
				markTop(cat, entry)
			end
		end
	end
end

-- (switch tagLevel, issue 3911) The slim bars hang in one row, so where the cats are close on screen they are all drawn
-- narrower rather than over each other (CounterCardRules.slimPx). Measured with the tags, a few times a second.
local function fitBars()
	local camera = Workspace.CurrentCamera
	if
		camera == nil
		or not LiveFlags.isOn(CounterCardRules.LEVEL_FLAG)
		or RarityMarkRules.oneSize(LiveFlags.isOn) -- (tagOneSize) never narrower either
	then
		return
	end
	local points: { Vector2 } = {}
	local perStud = 0 -- px a stud is wide at the nearest bar
	local halfTall = math.tan(math.rad(camera.FieldOfView) / 2)
	for _, entry in shown do
		local at, onScreen = camera:WorldToViewportPoint(entry.adornee.Position)
		if entry.slim and onScreen and at.Z > 0 then
			table.insert(points, Vector2.new(at.X, at.Y))
			perStud = math.max(perStud, camera.ViewportSize.Y / (2 * halfTall * at.Z))
		end
	end
	local tall = CounterCardRules.SLIM_SIZE.Y * perStud + CounterCardRules.SLIM_PX.Y
	local px = CounterCardRules.slimPx(CounterCardRules.barRoom(points, tall), perStud)
	for _, entry in shown do
		entry.card.wide(px)
	end
end

-- (switch tagInside, issue 3875) Whether the player is outside their own walk-in spa, where no tag shows. False with
-- the switch off, in the older spas (their counter is out in the open) and with no character to ask about.
local roofedAt = 0 -- os.clock() when the own roof was last over the player
local function outside(): boolean
	if not RarityMarkRules.insideOnly(LiveFlags.isOn) or not SpaLayout.inside() then
		return false
	end
	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local now = os.clock()
	if root == nil or not root:IsA("BasePart") or OwnRoof.over((root :: BasePart).Position) then
		roofedAt = now
		return false
	end
	return RarityMarkRules.hiddenOutside(now - roofedAt)
end

local function fitTags()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local points: { Vector2 } = {}
	local any = false
	local largest = 0 -- (tagAlways) the biggest tag on screen: the room is judged for it
	for _, entry in shown do
		if entry.tag then
			any = true
			largest = math.max(largest, entry.scale)
			local at, onScreen = camera:WorldToViewportPoint(entry.adornee.Position)
			if onScreen then
				table.insert(points, Vector2.new(at.X, at.Y))
			end
		end
	end
	if not any then
		return
	end
	tagMode = if outside()
		then "none"
		elseif RarityMarkRules.oneSize(LiveFlags.isOn) then "full"
		else RarityMarkRules.mode(
			RarityMarkRules.room(points),
			tagMode,
			RarityMarkRules.ring(LiveFlags.isOn),
			RarityMarkRules.always(LiveFlags.isOn),
			largest
		)
	for cat, entry in shown do
		local tag = entry.tag
		if tag then
			tag.mode(tagMode)
			markTop(cat, entry)
		end
	end
end

-- (tagSteady) Where the Body of `cat` would be with no idle pose: its lift and tilt taken off, its walk kept.
local function restOf(cat: Model, body: BasePart): CFrame
	local pivot = cat:GetPivot()
	local rest: CFrame = CatMotion.rest(cat, pivot)
	-- body = pivot * k^-1 with k the pivot in the Body's frame, so the Body at rest is rest * k^-1
	return rest * body.CFrame:ToObjectSpace(pivot):Inverse()
end

-- (tagSteady) The part the card and tag of `cat` hang from: a small invisible one at the Body's rest place.
local function steadyFor(cat: Model, body: BasePart): BasePart
	local had = steadies[cat]
	if had and had.part.Parent ~= nil then
		had.body = body
		had.offAt = nil
		return had.part
	end
	local part = Instance.new("Part")
	part.Name = "TagSteady"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.CFrame = restOf(cat, body)
	part.Parent = Workspace
	steadies[cat] = { part = part, body = body }
	return part
end

-- (tagSteady) Every steady part to its Body's rest place; gone once its cat is.
local function moveSteady()
	local now = os.clock()
	for cat, steady in steadies do
		if shown[cat] == nil and steady.offAt == nil then
			steady.offAt = now
		end
		local offAt = steady.offAt
		if
			cat.Parent == nil
			or steady.body.Parent == nil
			or steady.part.Parent == nil
			or (offAt ~= nil and now - offAt > STEADY_KEEP)
		then
			steadies[cat] = nil
			steady.part:Destroy()
		else
			local at = restOf(cat, steady.body)
			if steady.part.CFrame ~= at then
				steady.part.CFrame = at
			end
		end
	end
end

local function drop(cat: Model)
	local entry = shown[cat]
	if entry == nil then
		return
	end
	shown[cat] = nil
	for _, connection in entry.connections do
		connection:Disconnect()
	end
	entry.card.destroy()
	local tag = entry.tag
	if tag then
		tag.destroy()
	end
	if cat.Parent ~= nil then
		cat:SetAttribute(RarityMarkRules.OVER_ATTRIBUTE, nil)
	end
	tintMats()
end

local function outOfCrate(cat: Instance): boolean
	local readyAt = cat:GetAttribute(CounterRules.READY_ATTRIBUTE)
	return CounterCrate.cardShows(
		LiveFlags.isOn(CounterCrate.CARD_FLAG),
		cat:GetAttribute(CounterCrate.OUT_ATTRIBUTE) == true,
		if type(readyAt) == "number" then readyAt else nil,
		Workspace:GetServerTimeNow()
	)
end

local function onCounter(cat: Instance, figure: Model): boolean
	return cat.Parent == figure
		and cat.Name == CounterRules.CAT_NAME
		and type(cat:GetAttribute(CounterRules.PLACE_ATTRIBUTE)) == "number"
		and outOfCrate(cat)
end

local function add(cat: Instance, figure: Model)
	if shown[cat :: Model] or not cat:IsA("Model") or not onCounter(cat, figure) or not on() then
		return
	end
	local plot = ownPlot()
	if plot == nil or not figure:IsDescendantOf(plot) or guiParent == nil then
		return
	end
	local model = cat :: Model
	local body = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if body == nil then
		return
	end
	local adornee: BasePart = if LiveFlags.isOn(STEADY_FLAG)
		then steadyFor(model, body :: BasePart)
		else body :: BasePart
	local motion: CounterCard.Motion? = nil
	if LiveFlags.isOn(FX_FLAG) then
		for old in grown do
			if not old:IsDescendantOf(game) then
				grown[old] = nil -- packed away or gone without Destroying
			end
		end
		motion = if grown[model] then "ease" else "grow"
		if not grown[model] then
			grown[model] = true
			model.Destroying:Once(function()
				grown[model] = nil
			end)
		end
	end
	local slim = LiveFlags.isOn(CounterCardRules.SLIM_FLAG)
	local entry: Shown = {
		card = CounterCard.new(adornee, guiParent :: Instance, motion, slim),
		tag = tagFor(model, figure, adornee),
		adornee = adornee,
		slim = slim,
		ring = RarityMarkRules.ring(LiveFlags.isOn),
		scale = 1,
		figure = figure,
		connections = {},
	}
	shown[model] = entry
	local function placeTag()
		local tag = entry.tag
		if tag then
			tag.place(rowOf(model), slim, entry.barTall)
		end
		markTop(model, entry)
	end
	local function faceTag()
		local tag = entry.tag
		if tag then
			tag.face(dirtOf(model, figure))
		end
	end
	local function check()
		if onCounter(model, figure) and on() then
			entry.card.place(rowOf(model))
			placeTag()
			redraw(model)
			tintMats()
		else
			drop(model)
		end
	end
	table.insert(
		entry.connections,
		figure:GetAttributeChangedSignal(HeartRules.FILL_ATTRIBUTE):Connect(function()
			redraw(model)
		end)
	)
	table.insert(
		entry.connections,
		model:GetAttributeChangedSignal(CounterRules.PLACE_ATTRIBUTE):Connect(check)
	)
	table.insert(entry.connections, model:GetPropertyChangedSignal("Name"):Connect(check))
	table.insert(entry.connections, model.AncestryChanged:Connect(check))
	if entry.tag then
		-- the cat is trimmed to its dirt level a moment after it is set down: its face follows
		table.insert(
			entry.connections,
			model:GetAttributeChangedSignal(DirtRules.ATTRIBUTE):Connect(faceTag)
		)
		table.insert(
			entry.connections,
			figure:GetAttributeChangedSignal(LineRecord.DIRT):Connect(faceTag)
		)
	end
	entry.card.place(rowOf(model))
	placeTag()
	redraw(model)
	tintMats()
	fitBars()
	sizeTags()
	if entry.tag then
		fitTags()
	end
end

local watched: { [Model]: RBXScriptConnection } = {}

local waiting: { [Instance]: { RBXScriptConnection } } = {} -- figure children that could not take a card yet

local function stopWaiting(child: Instance)
	local connections = waiting[child]
	if connections then
		waiting[child] = nil
		for _, connection in connections do
			connection:Disconnect()
		end
	end
end

-- Adds the card, or keeps trying until it sticks (issue 853): a newcomer's cat can reach this device before its
-- parts, its name or its place, or before its figure is in the plot, and no CounterPlace change may follow for a
-- long while. Every try is cheap, and the waiting ends once the card shows or the child leaves the figure.
local function addOrWait(child: Instance, figure: Model)
	add(child, figure)
	if shown[child :: Model] ~= nil or not child:IsA("Model") or waiting[child] then
		return
	end
	local function retry()
		if child.Parent ~= figure then
			stopWaiting(child)
			return
		end
		add(child, figure)
		if shown[child :: Model] ~= nil then
			stopWaiting(child)
		end
	end
	waiting[child] = {
		child:GetAttributeChangedSignal(CounterRules.PLACE_ATTRIBUTE):Connect(retry),
		child:GetAttributeChangedSignal(CounterCrate.OUT_ATTRIBUTE):Connect(retry),
		child:GetPropertyChangedSignal("Name"):Connect(retry),
		child.DescendantAdded:Connect(function(descendant: Instance)
			if descendant:IsA("BasePart") then
				retry()
			end
		end),
		child.AncestryChanged:Connect(retry),
		figure.AncestryChanged:Connect(retry),
	}
	-- and a few timed tries, for what has no signal here (the plot slot, a switch read late)
	for _, delay in RETRY_SECONDS do
		task.delay(delay, function()
			if waiting[child] then
				retry()
			end
		end)
	end
	-- (cardAfterCrate) and one at the safety net's time, should no crate scene mark the cat
	local readyAt = child:GetAttribute(CounterRules.READY_ATTRIBUTE)
	if type(readyAt) == "number" then
		local wait = readyAt + CounterCrate.CARD_LATEST - Workspace:GetServerTimeNow() + 0.1
		task.delay(math.max(wait, 0), function()
			if waiting[child] then
				retry()
			end
		end)
	end
end

local function watch(instance: Instance)
	if not instance:IsA("Model") or watched[instance :: Model] then
		return
	end
	local figure = instance :: Model
	watched[figure] = figure.ChildAdded:Connect(function(child: Instance)
		addOrWait(child, figure)
	end)
	for _, child in figure:GetChildren() do
		addOrWait(child, figure)
	end
end

local function unwatch(instance: Instance)
	if not instance:IsA("Model") then
		return
	end
	local connection = watched[instance :: Model]
	if connection then
		connection:Disconnect()
		watched[instance :: Model] = nil
	end
end

-- The switch or the plot changed: draw every counter cat again from scratch.
local function rebuild()
	for cat in shown do
		drop(cat)
	end
	untintAll()
	if not on() then
		return
	end
	for figure in watched do
		for _, child in figure:GetChildren() do
			add(child, figure)
		end
	end
end

function CounterCardController.Init(_controllers: { [string]: any }) end

function CounterCardController.Start()
	local player = Players.LocalPlayer
	guiParent = player:WaitForChild("PlayerGui")
	CollectionService:GetInstanceAddedSignal(WalkRules.TAG):Connect(watch)
	CollectionService:GetInstanceRemovedSignal(WalkRules.TAG):Connect(unwatch)
	for _, figure in CollectionService:GetTagged(WalkRules.TAG) do
		watch(figure)
	end
	local flags: { string } = {
		CounterCardRules.FLAG,
		CounterCardRules.SLIM_FLAG,
		CounterCardRules.LEVEL_FLAG,
		RarityMarkRules.FLAG,
		RarityMarkRules.RING_FLAG,
		RarityMarkRules.ALWAYS_FLAG,
		RarityMarkRules.ONE_FLAG,
		CounterCrate.CARD_FLAG :: string,
		STEADY_FLAG,
	}
	for _, flag in CounterCardRules.NEEDS do
		table.insert(flags, flag)
	end
	for _, flag in flags do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(rebuild)
	end
	player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(rebuild)
	-- (quietHints) the heartLow moment as a picture: the card of the customer's cat beats. Hooked only while the
	-- switch is on.
	local Moments = require(Shared:WaitForChild("Moments"))
	local quietHook: any = nil
	local function quietWatch()
		local on = LiveFlags.isOn(QUIET_FLAG)
		if on and quietHook == nil then
			quietHook = Moments.HeartLow:Connect(function(figure: Model)
				for _, entry in shown do
					if entry.figure == figure then
						entry.card.pulse()
					end
				end
			end)
		elseif not on and quietHook ~= nil then
			quietHook:Disconnect()
			quietHook = nil
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. QUIET_FLAG)
		:Connect(quietWatch)
	quietWatch()
	RunService.Heartbeat:Connect(function(dt: number)
		if next(steadies) ~= nil then
			moveSteady()
		end
		if next(shown) ~= nil then
			sizeTags()
		end
		tagClock += dt
		if tagClock >= RarityMarkRules.ROOM_SECONDS then
			tagClock = 0
			if next(shown) ~= nil then
				fitBars()
				fitTags()
			end
		end
	end)
end

return CounterCardController
