--!strict
-- WashLookDraw: what is on the watched player's cat, on the owner's screen (switch ownerSpectateDirt, issue 4755;
-- WashLookRules has what comes, Spa/WashLookRead is the washer's side). Spa/WashWatch builds the cat and the tub; this
-- puts the mud as it is rubbed, the tangles, the wet coat, the brush's glimmer, the claws, the foam and the bow on
-- them, with the game's own effects, so they look as they do in the washer's own tub. It fires no Moments: a watched
-- wash makes no sound, counts for nothing and never reaches the owner's own wash.
--
--   WashLookDraw.heard(wash)              every wash, shown or not: keeps the foam up to date
--   WashLookDraw.forget(who)              another player, or none
--   WashLookDraw.open(cat, tub, holder, dirt)   takes over a cat just built, before he is in the Workspace; his foam and
--                                         the bow in the hand go in `holder`
--   WashLookDraw.show(wash)               puts him as `wash` says: at once the first time, then with the fades
--   WashLookDraw.step(dt)                 the bow in the hand eases on between two washes
--   WashLookDraw.clip(tool) -> boolean    the clipper `tool` under the next claw, or on the one just cut, as the washer has
--                                         it (switch clipStay); false when the pointer has it
--   WashLookDraw.close()                  lets him go, before he is destroyed
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClawSnipRules = require(Shared:WaitForChild("ClawSnipRules"))
local ClipStayRules = require(Shared:WaitForChild("ClipStayRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ScrubRules = require(Shared:WaitForChild("ScrubRules"))
local WashLookRules = require(Shared:WaitForChild("WashLookRules"))
local WashWatchRules = require(Shared:WaitForChild("WashWatchRules"))

local Client = script.Parent.Parent
local BowDrag = require(script.Parent:WaitForChild("BowDrag"))
local BowFit = require(script.Parent:WaitForChild("BowFit"))
local BrushParts = require(script.Parent:WaitForChild("BrushParts"))
local BrushShine = require(Client:WaitForChild("Effects"):WaitForChild("BrushShine"))
local CatMotion = require(Client:WaitForChild("Effects"):WaitForChild("CatMotion")) :: any
local ClawGlow = require(Client:WaitForChild("Effects"):WaitForChild("ClawGlow"))
local FoamCoat = require(Client:WaitForChild("Effects"):WaitForChild("FoamCoat"))
local GrimeCoat = require(Client:WaitForChild("Effects"):WaitForChild("GrimeCoat"))
local ToolOnCat = require(script.Parent:WaitForChild("ToolOnCat"))
local WashLookRead = require(script.Parent:WaitForChild("WashLookRead"))

local WashLookDraw = {}

-- as ScrubController fades and shortens them
local FADE = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local GROW = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local WET_DARKEN = 0.3
local LOW_WATER = 0.7 -- ScrubController's WATER_SEE_THROUGH

type Drawn = { part: BasePart, size: number }
type Cat = {
	model: Model,
	tub: Model?,
	holder: Instance,
	mud: { WashLookRead.Piece },
	tangles: { WashLookRead.Piece },
	claws: { WashLookRead.Piece },
	paws: { { number } }, -- his claws by the leg they are on, in the order they are cut
	cut: number?, -- the claw the clipper bites, until biteUntil
	biteUntil: number,
	full: { [BasePart]: Vector3 }, -- a mud part's size before it was rubbed
	filmed: { [number]: boolean }, -- the patches whose film is gone too
	anchors: { [number]: BasePart },
	parts: { [string]: { BasePart } }, -- his coat by the part he is brushed in
	foam: { [number]: Drawn },
	was: WashLookRules.Look?, -- the last one shown
	clean: boolean,
	glows: boolean,
	bow: string?,
	held: Model?,
	heldAt: Vector3,
	heldGoal: Vector3,
	heldTurn: CFrame,
}

local cat: Cat? = nil
local washer: Player? = nil -- the player watched, for the foam's colour (shampooOn, issue 5159)
-- the watched player's foam: kept while no cat is up, so one that comes up late has all of it
local known: { [number]: WashLookRules.Clump? } = {}
local knownId: number? = nil

function WashLookDraw.heard(wash: WashWatchRules.Wash)
	if wash.id ~= knownId then
		knownId = wash.id
		table.clear(known)
	end
	if wash.foam then
		WashLookRules.merge(known, wash.foam)
	end
end

function WashLookDraw.forget(who: Player?)
	washer = who
	knownId = nil
	table.clear(known)
end

local function inEye(part: Instance, root: Instance): boolean
	local at = part.Parent
	while at and at ~= root do
		if string.match(at.Name, "_Eye%d*$") then
			return true
		end
		at = at.Parent
	end
	return false
end

-- The fur, as ScrubController picks it: not the mud, the tangles, the eyes or what ships hidden.
local function coatOf(model: Model, pieces: { { WashLookRead.Piece } }): { [BasePart]: Color3 }
	local other: { [BasePart]: boolean } = {}
	for _, list in pieces do
		for _, piece in list do
			for _, part in piece.parts do
				other[part] = true
			end
		end
	end
	local coat: { [BasePart]: Color3 } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			if not other[part] and part.Transparency < 1 and not inEye(part, model) then
				coat[part] = part.Color
			end
		end
	end
	return coat
end

-- The claws by the leg they are on, as ScrubController groups them.
local function pawsOf(claws: { WashLookRead.Piece }): { { number } }
	local paws: { { number } } = {}
	local pawOf: { [Instance]: { number } } = {}
	for index, claw in claws do
		local leg = claw.model.Parent
		if leg then
			local paw = pawOf[leg]
			if paw == nil then
				paw = {}
				pawOf[leg] = paw
				table.insert(paws, paw)
			end
			table.insert(paw, index)
		end
	end
	return paws
end

function WashLookDraw.open(model: Model, tub: Model?, holder: Instance, dirt: number)
	WashLookDraw.close()
	if dirt > 0 then
		model:SetAttribute(DirtRules.ATTRIBUTE, dirt)
	end
	local mud = WashLookRead.pieces(model, "Mud")
	while #mud > ScrubRules.MAX_PATCHES do
		(table.remove(mud) :: WashLookRead.Piece).model:Destroy()
	end
	local tangles, claws = WashLookRead.pieces(model, "Tangle"), WashLookRead.pieces(model, "Claw")
	local coat = coatOf(model, { mud, tangles, claws })
	local darken = model:GetAttribute("WetDarken")
	BrushShine.track(
		model,
		coat,
		if type(darken) == "number" then math.clamp(darken, 0, 1) else WET_DARKEN,
		LiveFlags.isOn("wetShade")
	)
	local parts: { [string]: { BasePart } } = {}
	for _, name in WashLookRules.PARTS do
		parts[name] = {}
	end
	for part in coat do
		local list = parts[BrushParts.partOf(model, part) or "Body"]
		if list then
			table.insert(list, part)
		end
	end
	cat = {
		model = model,
		tub = tub,
		holder = holder,
		mud = mud,
		tangles = tangles,
		claws = claws,
		paws = pawsOf(claws),
		cut = nil,
		biteUntil = 0,
		full = {},
		filmed = {},
		anchors = WashLookRead.anchors(model),
		parts = parts,
		foam = {},
		was = nil,
		clean = false,
		glows = false,
		bow = nil,
		held = nil,
		heldAt = Vector3.zero,
		heldGoal = Vector3.zero,
		heldTurn = CFrame.identity,
	}
end

function WashLookDraw.close()
	local c = cat
	cat = nil
	if c == nil then
		return
	end
	if c.glows then
		ClawGlow.stop()
	end
	BrushShine.untrack(c.model)
end

-- Puts a piece on or takes it off; `rays`: it stops the tool while it is on.
local function put(piece: WashLookRead.Piece, on: boolean, rays: boolean, fade: boolean)
	for _, part in piece.parts do
		part.CanQuery = on and rays
		local see = if on then 0 else 1
		if fade then
			TweenService:Create(part, FADE, { Transparency = see }):Play()
		else
			part.Transparency = see
		end
	end
end

local function showMud(c: Cat, look: WashLookRules.Look, was: WashLookRules.Look?)
	for index, piece in c.mud do
		local now = look.mud[index] or 1
		local before = if was then was.mud[index] or 1 else 0
		if now == before then
			continue
		end
		local gone, wasGone = now >= WashLookRules.GONE, before >= WashLookRules.GONE
		if gone then
			put(piece, false, true, was ~= nil)
			continue
		end
		if wasGone then
			put(piece, true, true, false)
		end
		local see, small = WashLookRules.worn(now)
		for _, part in piece.parts do
			local full = c.full[part] or part.Size
			c.full[part] = full
			part.Transparency = see
			part.Size = full * small
		end
	end
end

-- The film goes with the mud. It is laid on him a moment after he comes, so what is not taken yet is asked again.
local function showFilm(c: Cat, look: WashLookRules.Look, clean: boolean)
	if clean then
		if not c.clean then
			c.clean = true
			GrimeCoat.clean(c.model)
		end
		return
	end
	local left = #c.mud
	for index in c.mud do
		if c.filmed[index] then
			left -= 1
		end
	end
	for index, piece in c.mud do
		if not c.filmed[index] and (look.mud[index] or 1) >= WashLookRules.GONE then
			local box: CFrame = piece.model:GetBoundingBox()
			if not GrimeCoat.cleared(c.model, box.Position, left - 1) then
				return
			end
			c.filmed[index] = true
			left -= 1
		end
	end
end

local function showPieces(list: { WashLookRead.Piece }, off: number, was: number?, rays: boolean)
	for index, piece in list do
		local bit = 2 ^ (index - 1)
		local gone = bit32.btest(off, bit)
		if was == nil or gone ~= bit32.btest(was, bit) then
			put(piece, not gone, rays, was ~= nil)
		end
	end
end

-- The clipper goes onto a claw that was just cut.
local function bite(c: Cat, look: WashLookRules.Look, was: WashLookRules.Look?, stage: string)
	local cut = if was and stage == "claws"
		then bit32.band(look.claws, bit32.bnot(was.claws))
		else 0
	if cut ~= 0 then
		c.cut = bit32.countrz(cut) + 1
		c.biteUntil = 0 -- WashLookDraw.clip closes its jaws and starts the clock
	end
end

local function showCoat(c: Cat, look: WashLookRules.Look, was: WashLookRules.Look?)
	if was == nil or was.wet ~= look.wet then
		BrushShine.setWet(c.model, look.wet)
	end
	if was and was.sparkled ~= look.sparkled then
		BrushShine.done(c.model)
	elseif was and was.swept ~= look.swept then
		BrushShine.sweep(c.model)
	end
	local cued, done = if was then was.brush else 0, if was then was.brushed else 0
	if look.brushed ~= done then
		for index, name in WashLookRules.PARTS do
			if bit32.btest(look.brushed, bit32.bnot(done), 2 ^ (index - 1)) then
				BrushShine.partDone(c.model, c.parts[name])
			end
		end
	end
	if look.brush ~= cued then
		BrushShine.clearCue(c.model)
		for index, name in WashLookRules.PARTS do
			if bit32.btest(look.brush, 2 ^ (index - 1)) then
				BrushShine.cue(c.model, c.parts[name])
			end
		end
	end
	if was and look.shaking and not was.shaking then
		CatMotion.shake(c.model)
	end
end

local function showGlow(c: Cat, look: WashLookRules.Look, was: WashLookRules.Look?, stage: string)
	local want = stage == "claws"
		and (
			LiveFlags.isOn(ClawGlow.FLAG)
			or LiveFlags.isOn(ClawGlow.PICK_FLAG)
			or LiveFlags.isOn(ClawGlow.PARTS_FLAG)
		)
	-- a claw that is cut drops its own glow; one that came back needs a new one
	local back = was ~= nil and bit32.btest(was.claws, bit32.bnot(look.claws))
	if want and (back or not c.glows) then
		c.glows = true
		ClawGlow.show(c.model)
	elseif c.glows and not want then
		c.glows = false
		ClawGlow.stop()
	end
end

-- The tub's water, as ScrubController clears it for the mud on his paws and for his claws.
local function showWater(c: Cat, water: number)
	local tub = c.tub
	if tub == nil then
		return
	end
	local clipping = LiveFlags.isOn(ClawSnipRules.CLIP_WATER_FLAG)
	local blue = LiveFlags.isOn(ClawSnipRules.BLUE_WATER_FLAG)
	local close = water == WashLookRules.WATER.claws
	local all = close and LiveFlags.isOn(ClawSnipRules.CLEAR_FLAG)
	local see = if water == WashLookRules.WATER.full
		then 0
		else ClawSnipRules.waterSeeThrough(
			if close and clipping then ClawSnipRules.CLIP_WATER else LOW_WATER,
			blue
		)
	for _, item in tub:GetDescendants() do
		local holder = item.Parent
		if not item:IsA("BasePart") or holder == nil then
			continue
		end
		local isWater = string.sub(holder.Name, -6) == "_Water"
		if isWater then
			(item :: BasePart).LocalTransparencyModifier = if all and not clipping then 1 else see
		elseif ClawSnipRules.hidesForCloseUp(holder.Name, item.Name) then
			(item :: BasePart).LocalTransparencyModifier = if all then 1 else 0
		end
	end
end

local function showFoam(c: Cat, shaking: boolean)
	local gone: { BasePart } = {}
	local heights: { number } = {}
	for id, drawn in c.foam do
		if known[id] == nil then
			c.foam[id] = nil
			table.insert(gone, drawn.part)
			table.insert(heights, drawn.part.Position.Y)
		end
	end
	local delays = if shaking then FoamCoat.cascade(heights) else {} -- he shakes it off: top first
	for index, part in gone do
		FoamCoat.melt(part, delays[index] or 0)
	end
	for id, clump in known :: { [number]: WashLookRules.Clump } do
		local drawn: Drawn? = c.foam[id]
		if drawn then
			if drawn.size ~= clump.size then
				drawn.size = clump.size
				TweenService:Create(drawn.part, GROW, { Size = Vector3.one * clump.size }):Play()
			end
			continue
		end
		local on = c.anchors[clump.group] or c.anchors[1]
		if on then
			c.foam[id] = {
				part = FoamCoat.clump(on, CFrame.new(clump.at), clump.size, c.holder, washer),
				size = clump.size,
			}
		end
	end
end

local function showBow(c: Cat, wash: WashWatchRules.Wash)
	local at = wash.bowAt
	local worn = if at then nil else wash.bow
	local inHand = if at then wash.bow else nil
	if worn ~= c.bow then
		c.bow = worn
		if worn then
			BowFit.wear(c.model, worn, c.model:GetScale())
		else
			BowFit.remove(c.model)
		end
	end
	local held = c.held
	if held and (inHand == nil or held.Name ~= inHand) then
		held:Destroy()
		held = nil
		c.held = nil
	end
	if inHand == nil or at == nil then
		return
	end
	c.heldGoal = at
	if held then
		return
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(BowFit.assetName(inHand)) else nil
	if not (asset and asset:IsA("Model")) then
		return
	end
	local bow = (asset :: Model):Clone() :: Model
	bow.Name = inHand
	bow:ScaleTo(BowDrag.BUTTON_SCALE)
	for _, item in bow:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		end
	end
	c.heldAt = at
	c.heldTurn = CFrame.lookAt(Vector3.zero, wash.facing) -- it faces out of the tub, as on its stand
	bow:PivotTo(CFrame.new(at) * c.heldTurn)
	bow.Parent = c.holder
	c.held = bow
end

function WashLookDraw.show(wash: WashWatchRules.Wash)
	local c = cat
	local look = wash.looks
	if c == nil or look == nil then
		return
	end
	local was = c.was
	c.was = look
	showMud(c, look, was)
	showFilm(c, look, wash.stage ~= "dirty")
	showPieces(c.tangles, look.tangles, if was then was.tangles else nil, true)
	showPieces(c.claws, look.claws, if was then was.claws else nil, false)
	bite(c, look, was, wash.stage)
	showCoat(c, look, was)
	showGlow(c, look, was, wash.stage)
	if was == nil or was.water ~= look.water then
		showWater(c, look.water)
	end
	if was == nil or wash.foam then
		showFoam(c, look.shaking)
	end
	showBow(c, wash)
end

local function long(c: Cat): number?
	local cut = if c.was then c.was.claws else 0
	local paws: { { boolean } } = {}
	for index, paw in c.paws do
		paws[index] = {}
		for order, claw in paw do
			paws[index][order] = not bit32.btest(cut, 2 ^ (claw - 1))
		end
	end
	local paw, order = ClipStayRules.nextClaw(paws)
	return if paw and order then c.paws[paw][order] else nil
end

function WashLookDraw.clip(tool: string?): boolean
	local c = cat
	local camera = Workspace.CurrentCamera
	if
		c == nil
		or camera == nil
		or c.was == nil
		or not LiveFlags.isOn(ClawSnipRules.FLAG)
		or not LiveFlags.isOn(ClipStayRules.FLAG)
	then
		return false
	end
	local now = os.clock()
	local fresh = c.cut ~= nil and c.biteUntil == 0
	if fresh then
		c.biteUntil = now + ClipStayRules.BITE
	elseif now >= c.biteUntil then
		c.cut = nil
	end
	local claw = c.claws[c.cut or long(c) or 0]
	if claw == nil then
		ToolOnCat.hide() -- it goes with the last claw
		return true
	end
	local tip = (claw.model:GetBoundingBox()).Position
	local held = ClawSnipRules.held(tip, camera.CFrame.Position)
	if ToolOnCat.clip(tool, held, c.cut ~= nil) and fresh then
		ToolOnCat.snip(ClipStayRules.JAW)
	end
	return true
end

function WashLookDraw.step(dt: number)
	local c = cat
	local bow = if c then c.held else nil
	if c and bow then
		c.heldAt = c.heldAt:Lerp(c.heldGoal, WashWatchRules.follow(dt, WashWatchRules.AIM_EASE))
		bow:PivotTo(CFrame.new(c.heldAt) * c.heldTurn)
	end
end

return WashLookDraw
