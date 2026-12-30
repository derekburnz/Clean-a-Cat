--!strict
-- FuseCheer: the Pets window's fuse moment (switch fuseCheer, issue 3886; the bug run of 2026-12-22: "Three pets vanish
-- and the new one lands at the bottom of the list, off screen. Nothing was seen at 0.25 s or 1.5 s after the tap").
-- The server's own PetFused played only on the pet's model in the world, behind the open window, and not at all for a
-- pet that is with nobody. Here the window itself shows it, over its two lists and inside its own body (never a
-- pop-up on top of the window): the new pet's round picture pops in with a gold burst behind it, its row of stars
-- stands under it and the new star lands on the end, the star up sound plays once, and the moment goes by itself in
-- about 1.4 s. A tap anywhere on it ends it at once. Fuse all shows ONE moment with the best pets it made side by
-- side (FuseCheerRules.pick, at most four), never one after the other.
--
--   pop      each card swings in a little past its size and settles (FuseCheerRules.cardAt), one STAGGER apart
--   burst    Effects/FuseBurst behind the first picture: a soft round gold glow, thin rays and three sparkles
--   star     the new star lands from big onto the end of the row (FuseCheerRules.starAt)
--   ring     after the moment the list stands at the new pet's tile (FuseCheerRules.scrollFor) and the tile wears a
--            gold ring that deepens twice and fades (FuseCheerRules.ringAt), so the pet is found again in the list
--   comfort  Reduced Motion: everything stands still at full size, glow only, then goes; the list is set at the
--            tile with no glide and the ring does not beat. Less sparkle: the glow only
--
--   FuseCheer.show(body, pets)     plays one moment for `pets` (best first) over the window's `body` (made on the
--                                  first call); one still showing is replaced
--   FuseCheer.hide()               ends the moment at once (the ring starts)
--   FuseCheer.isOpen()             whether a moment shows
--   FuseCheer.marked()             the pet whose tile the window should hand to mark(), nil once its ring is off
--   FuseCheer.mark(list, tile)     `tile` in `list` is that pet's: the list stands at it (once) and it wears the ring
--   FuseCheer.unmark()             takes the ring off and forgets the pet (the window shut)
--   FuseCheer.sound()              the star up sound alone (a fuse that landed with the window shut)
-- Nothing here decides a fuse or fires a remote. Nothing is made, hooked or stepped until the first moment.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local FuseCheerRules = require(Shared:WaitForChild("FuseCheerRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))

local FuseCheer = {}

local VEIL = Color3.fromHex("FFF8EC") -- the sheet's colour where the window's own paper is not found (Kit.CREAM's kin)
local PAD = 12 -- design px kept clear inside the stage
local LEAST = 40 -- design px: no picture is drawn smaller
local RING = Color3.fromHex("FFC94D") -- Kit.GOLD, the Fuse pill's own gold
local RING_DEEP = RING:Lerp(Color3.fromHex("8F5A00"), 0.4) -- at the top of a beat: toward Kit.GOLD_INK
local RING_EDGE = 4 -- design px: the ring's line, one width all its time (a line that changes width shimmers)
local RING_IN = 7 -- design px from the tile's own edge to the ring's frame, so its line stays inside the tile

type Sizes = { pic: number, star: number, name: number, gap: number }
local FULL: Sizes = { pic = 150, star = 34, name = 26, gap = 26 }
local SHORT: Sizes = { pic = 104, star = 24, name = 20, gap = 16 } -- a short screen; the room trims it further

type Card = { scale: UIScale, land: UIScale?, landIn: GuiObject? }
type Stage = { frame: Frame, veil: Frame, row: Frame, rowScale: UIScale }

local stage: Stage? = nil
local cards: { Card } = {}
local stepping: RBXScriptConnection? = nil
-- the pet the last moment was for (its best), the tile the window found for it, and its ring
local markPet: FuseCheerRules.Pet? = nil
local markTile: GuiObject? = nil
local markRing: Frame? = nil
local ringFrom: number? = nil -- os.clock() when the ring went on; nil while the moment still shows
local ringStep: RBXScriptConnection? = nil
local stood = false -- the list was set at the tile for this pet (once: a later redraw never moves it again)

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- screen px per design px at `gui`: every UIScale over it (the window's own and its open's pop)
local function scaleOver(gui: Instance): number
	local scale = 1
	local at: Instance? = gui
	while at do
		local own = at:FindFirstChildOfClass("UIScale") :: UIScale?
		if own and own.Scale > 0 then
			scale *= own.Scale
		end
		at = at.Parent
	end
	return scale
end

-- The colour of the paper `body` stands on: the nearest filled piece over it (the window's card, as the theme has
-- it now). The sheet takes it, so the lists seem to step aside for the pet, not a panel to drop over them.
local function paperOf(body: GuiObject): Color3
	local at: Instance? = body
	while at do
		if at:IsA("GuiObject") and at.BackgroundTransparency < 0.5 then
			return at.BackgroundColor3
		end
		at = at.Parent
	end
	return VEIL
end

-- The star up cue. A pet that is with someone also gets the world's PetStarUp moment, whose sound
-- (Controllers/AudioController) plays the same cue a moment earlier: the cue's own minGap (0.8 s, one voice) keeps it
-- to one play for the fuse, and for a whole Fuse all.
function FuseCheer.sound()
	local client = (script.Parent :: Instance).Parent
	local audio = if client then client:FindFirstChild("Audio") else nil
	if audio == nil or not audio:IsA("ModuleScript") then
		return
	end
	local ok, Audio = pcall(require, audio)
	if ok and type(Audio) == "table" and type((Audio :: any).play) == "function" then
		(Audio :: any).play("starUp")
	end
end

local function build(body: Instance): Stage
	local holder = frame("FuseCheer", body)
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 30 -- over the Fuse all confirm (20), which has closed by now
	holder.ClipsDescendants = true -- the burst's rays end at the body's edge, as the roll's end at its band
	holder.Visible = false
	-- a blank button over the lists, so a tap on the moment ends it and never reaches a pet tile under it
	local sink = Instance.new("TextButton")
	sink.Name = "Sink"
	sink.BackgroundTransparency = 1
	sink.Text = ""
	sink.AutoButtonColor = false
	sink.Selectable = false
	sink.Size = UDim2.fromScale(1, 1)
	sink:SetAttribute("Says", "Tap to go on")
	sink.Parent = holder
	sink.Activated:Connect(function()
		FuseCheer.hide()
	end)
	local veil = frame("Veil", holder)
	veil.Size = UDim2.fromScale(1, 1)
	veil.BackgroundColor3 = VEIL
	veil.BackgroundTransparency = 0 -- whole: words of the lists showing through would run into the pets' names
	Kit.corner(veil, UDim.new(0, 18))
	-- the cards stand IN the sheet, not beside it: every word of the moment then has the whole sheet under it,
	-- whatever the list behind has in view (the gate's coverpic asks for an opaque parent under a word on a picture)
	local row = frame("Row", veil)
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.fromScale(0.5, 0.5)
	row.AutomaticSize = Enum.AutomaticSize.XY
	row.ZIndex = 2
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row
	local rowScale = Instance.new("UIScale")
	rowScale.Name = "CheerOut"
	rowScale.Parent = row
	return { frame = holder, veil = veil, row = row, rowScale = rowScale }
end

-- One pet's card: its round picture, its stars with the new one at the end, its name.
local function drawCard(
	pet: FuseCheerRules.Pet,
	index: number,
	s: Sizes,
	pic: number,
	row: Frame
): Card
	local rarity = CrateRules.rarityOf(pet.kind) or "Common"
	local under = 6 + s.star + 4 + s.name + 6
	local slot = frame(`Card{index}`, row)
	slot.LayoutOrder = index
	slot.Size = UDim2.fromOffset(pic + s.gap, pic + under)
	slot:SetAttribute("Says", `{pet.kind} is now star {pet.star}`)
	-- the pop scales this inner piece about its middle, so the row's layout never moves
	local inner = frame("Inner", slot)
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(1, 1)
	inner.ZIndex = 3 -- over the burst's glow and rays (Effects/FuseBurst UNDER), under its sparkles (OVER)
	local scale = Instance.new("UIScale")
	scale.Name = "CheerPop"
	scale.Parent = inner
	local picture = frame("Pic", inner)
	picture.Position = UDim2.fromOffset(s.gap / 2, 0)
	picture.Size = UDim2.fromOffset(pic, pic)
	picture.ZIndex = 3
	picture:SetAttribute("Shows", pet.kind)
	Portraits.draw(pet.kind, rarity, picture, true)
	local stars = frame("Stars", inner)
	stars.AnchorPoint = Vector2.new(0.5, 0)
	stars.Position = UDim2.new(0.5, 0, 0, pic + 6)
	stars.Size = UDim2.fromOffset(pic + s.gap, s.star)
	stars.ZIndex = 4
	local starList = Instance.new("UIListLayout")
	starList.FillDirection = Enum.FillDirection.Horizontal
	starList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	starList.SortOrder = Enum.SortOrder.LayoutOrder
	starList.Parent = stars
	-- every star fits the card's width, however many
	local starSize = math.min(s.star, math.floor((pic + s.gap) / math.max(pet.star, 1)))
	local land: UIScale? = nil
	local landIn: GuiObject? = nil
	for star = 1, pet.star do
		local one = frame(`Star{star}`, stars)
		one.LayoutOrder = star
		one.Size = UDim2.fromOffset(starSize, starSize)
		one.ZIndex = 4
		local seat = frame("Seat", one)
		seat.AnchorPoint = Vector2.new(0.5, 0.5)
		seat.Position = UDim2.fromScale(0.5, 0.5)
		seat.Size = UDim2.fromScale(1, 1)
		seat.ZIndex = 4
		Icons.draw("Star", seat)
		if star == pet.star then
			local landScale = Instance.new("UIScale")
			landScale.Name = "CheerLand"
			landScale.Parent = seat
			land, landIn = landScale, seat
		end
	end
	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.BackgroundTransparency = 1
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.new(0.5, 0, 0, pic + 6 + s.star + 4)
	name.Size = UDim2.fromOffset(pic + s.gap, s.name + 6)
	name.Font = Kit.FONT
	name.TextColor3 = Kit.INK
	name.TextSize = s.name
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = pet.kind
	name.ZIndex = 4
	Kit.minText(name)
	name.Parent = inner
	return { scale = scale, land = land, landIn = landIn }
end

local function stop()
	local running = stepping
	if running then
		running:Disconnect()
		stepping = nil
	end
end

local function dropRing()
	local running = ringStep
	if running then
		running:Disconnect()
		ringStep = nil
	end
	local ring = markRing
	if ring then
		ring:Destroy()
		markRing = nil
	end
end

function FuseCheer.unmark()
	dropRing()
	markPet, markTile, ringFrom = nil, nil, nil
end

-- The gold ring on the marked tile, on the clock that started when the moment went.
local function putRing()
	local tile, from = markTile, ringFrom
	if tile == nil or from == nil or tile.Parent == nil then
		return
	end
	dropRing()
	local ring = frame("FusedRing", tile)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	-- inside the tile's own edge: a ring round the tile would run over its neighbours and be cut by the list
	ring.Size = UDim2.new(1, -2 * RING_IN, 1, -2 * RING_IN)
	ring.ZIndex = 0 -- under the tile's own picture and words (its stack is 1): the ring never covers them
	ring:SetAttribute("Says", "The pet your fuse made")
	Kit.corner(ring, UDim.new(0, 10))
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = RING
	stroke.Thickness = RING_EDGE
	stroke.Parent = ring
	markRing = ring
	local still = Comfort.reducedMotion()
	local function step()
		local seen, beat = FuseCheerRules.ringAt(os.clock() - from, still)
		if seen <= 0 or ring.Parent == nil or not LiveFlags.isOn(FuseCheerRules.FLAG) then
			FuseCheer.unmark()
			return
		end
		stroke.Transparency = 1 - seen
		stroke.Color = RING:Lerp(RING_DEEP, beat)
	end
	step()
	if markRing == ring then
		ringStep = RunService.RenderStepped:Connect(step)
	end
end

-- Sets `list` so the marked tile is in its view, gliding there unless Reduced Motion is on.
local function stand(list: ScrollingFrame)
	local tile = markTile
	if tile == nil or not tile:IsDescendantOf(list) then
		stood = false -- the tile went meanwhile: the window's next mark() stands the list
		return
	end
	local per = scaleOver(list)
	local at = list.CanvasPosition
	local top = (tile.AbsolutePosition.Y - list.AbsolutePosition.Y) / per + at.Y
	local target = FuseCheerRules.scrollFor(
		top,
		tile.AbsoluteSize.Y / per,
		list.AbsoluteWindowSize.Y / per,
		list.AbsoluteCanvasSize.Y / per,
		at.Y
	)
	if math.abs(target - at.Y) < 0.5 then
		return
	end
	local goal = Vector2.new(at.X, target)
	if Comfort.reducedMotion() then
		list.CanvasPosition = goal
	else
		TweenService:Create(
			list,
			TweenInfo.new(FuseCheerRules.SCROLL, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CanvasPosition = goal }
		):Play()
	end
end

function FuseCheer.marked(): FuseCheerRules.Pet?
	return markPet
end

function FuseCheer.mark(list: ScrollingFrame, tile: GuiObject)
	if markPet == nil then
		return
	end
	if markTile ~= tile then
		markTile = tile
		putRing() -- (nothing while the moment still shows: the ring goes on when it ends)
	end
	if not stood then
		stood = true
		if LiveFlags.isOn(FuseCheerRules.CALM_FLAG) then
			return -- (fuseCalm) the list stays where the player has it
		end
		-- once the grid has laid the new drawing's tiles (it reads the marked tile then, should this one be replaced)
		task.defer(stand, list)
	end
end

function FuseCheer.isOpen(): boolean
	local s = stage
	return s ~= nil and s.frame.Visible
end

function FuseCheer.hide()
	stop()
	local s = stage
	if s and s.frame.Visible then
		s.frame.Visible = false
		for _, child in s.row:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy() -- the burst goes with its card
			end
		end
		cards = {}
		-- the moment is over: the ring's time starts, on the tile if the window has found it
		if markPet ~= nil and ringFrom == nil then
			ringFrom = os.clock()
			putRing()
		end
	end
end

function FuseCheer.show(body: GuiObject, pets: { FuseCheerRules.Pet })
	if #pets == 0 then
		return
	end
	-- one moment at a time: this one takes the place of one still showing, and of its ring
	FuseCheer.hide()
	FuseCheer.unmark()
	local had = stage
	if had and had.frame.Parent ~= body then
		had.frame:Destroy()
		had = nil
	end
	local shown: Stage = had or build(body)
	stage = shown
	markPet, stood = pets[1], false
	local count = #pets
	-- the stage's room in design px, as the window stands now
	local per = scaleOver(body)
	local roomW = body.AbsoluteSize.X / per - 2 * PAD
	local roomH = body.AbsoluteSize.Y / per - 2 * PAD
	local _, short = Kit.screenScale()
	local sizes = if short then SHORT else FULL
	local under = 6 + sizes.star + 4 + sizes.name + 6
	local pic = FuseCheerRules.picSize(count, roomW, roomH, sizes.pic, sizes.gap, under, LEAST)
	cards = {}
	for index, pet in pets do
		table.insert(cards, drawCard(pet, index, sizes, pic, shown.row))
	end
	local still = Comfort.reducedMotion()
	shown.veil.BackgroundColor3 = paperOf(body)
	shown.veil.BackgroundTransparency = 0
	shown.rowScale.Scale = 1
	shown.frame.Visible = true
	FuseCheer.sound()
	-- the gold burst behind the best pet's picture (gold whatever the rarity: it is the star that is new). It is
	-- drawn in the card itself, beside the piece that pops, so it stands still while the picture swings in
	local first = shown.row:FindFirstChild("Card1")
	if first and first:IsA("GuiObject") then
		local FuseBurst =
			require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("FuseBurst")) :: any
		FuseBurst.play(first, Vector2.new((pic + sizes.gap) / 2, pic / 2), pic, function(): boolean
			return LiveFlags.isOn(FuseCheerRules.FLAG)
		end)
	end
	local began = os.clock()
	local function step()
		local t = os.clock() - began
		if t >= FuseCheerRules.total(count) or not LiveFlags.isOn(FuseCheerRules.FLAG) then
			FuseCheer.hide()
			return
		end
		if still then
			return -- Reduced Motion: everything stands at full size until the moment goes
		end
		for index, card in cards do
			local size = FuseCheerRules.cardAt(t, index)
			card.scale.Scale = math.max(size, 0.01)
			local land, landIn = card.land, card.landIn
			if land and landIn then
				local starSize, landed = FuseCheerRules.starAt(t, index)
				landIn.Visible = landed
				land.Scale = starSize
			end
		end
		-- the fade: the sheet clears and the cards shrink away into the list
		local seen = FuseCheerRules.seenAt(t, count)
		shown.veil.BackgroundTransparency = 1 - seen
		shown.rowScale.Scale = math.max(seen * seen, 0.02)
	end
	step()
	if shown.frame.Visible then
		stepping = RunService.RenderStepped:Connect(step)
	end
end

return FuseCheer
