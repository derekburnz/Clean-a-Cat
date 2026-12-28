--!strict
-- WashLookRead: what is on the cat in this device's wash, for the owner who watches it (switch ownerSpectateDirt,
-- issue 4755; WashLookRules has what is sent, Spa/WashLookDraw puts it on the owner's cat). It only reads: the cat's
-- own model for the mud, tangles, claws and bow, and Effects/BrushShine, FoamCoat and FoamStick for the coat and the
-- foam. Spa/WashShare calls it, only while the owner watches.
--
--   WashLookRead.look(cat, low, shaking) -> Look   `low` and `shaking` as ScrubController.watched says
--   WashLookRead.foam(cat) -> Foam?                what changed since the last call, all of it at the first one for a
--                                                  cat and every FOAM_ALL seconds; nil when nothing did
--   WashLookRead.bow(cat) -> (string?, Vector3?)   the bow he wears, or the one in the hand and where it is
--   WashLookRead.stop()                            forgets the cat: the next foam is all of it
--   WashLookRead.pieces(cat, kind) -> { Piece }    his "Mud", "Tangle" or "Claw" pieces in number order
--   WashLookRead.anchors(cat) -> { [number]: BasePart }  the block of each WashLookRules group the foam is told from
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ScrubRules = require(Shared:WaitForChild("ScrubRules"))
local WashLookRules = require(Shared:WaitForChild("WashLookRules"))

local Client = script.Parent.Parent
local BowDrag = require(script.Parent:WaitForChild("BowDrag"))
local BrushParts = require(script.Parent:WaitForChild("BrushParts"))
local BrushShine = require(Client:WaitForChild("Effects"):WaitForChild("BrushShine"))
local FoamCoat = require(Client:WaitForChild("Effects"):WaitForChild("FoamCoat"))
local FoamStick = require(Client:WaitForChild("Effects"):WaitForChild("FoamStick"))
local WashView = require(script.Parent:WaitForChild("WashView"))

local WashLookRead = {}

export type Piece = { model: Model, parts: { BasePart } }
type Told = { id: number, group: number, size: number, seen: number }
type Cat = {
	model: Model,
	mud: { Piece },
	tangles: { Piece },
	claws: { Piece },
	anchors: { [number]: BasePart },
	groups: { [BasePart]: number },
	parts: { [BasePart]: number }, -- the bit of the part he is brushed in
	told: { [any]: Told }, -- the clumps the owner has
	ids: number,
	look: number, -- counts the looks at the foam
	allAt: number, -- os.clock() all of it was last told
}
local now: Cat? = nil

function WashLookRead.pieces(cat: Model, kind: string): { Piece }
	type Found = { order: number, piece: Piece }
	local found: { Found } = {}
	for _, item in cat:GetDescendants() do
		local order = if item:IsA("Model") then ScrubRules.pieceNumber(item.Name, kind) else nil
		if order then
			local parts: { BasePart } = {}
			for _, part in item:GetDescendants() do
				if part:IsA("BasePart") then
					table.insert(parts, part :: BasePart)
				end
			end
			table.insert(found, { order = order, piece = { model = item :: Model, parts = parts } })
		end
	end
	table.sort(found, function(a: Found, b: Found): boolean
		return a.order < b.order
	end)
	local out: { Piece } = {}
	for index, entry in found do
		out[index] = entry.piece
	end
	return out
end

function WashLookRead.anchors(cat: Model): { [number]: BasePart }
	local blocks: { [number]: { BasePart } } = {}
	for index in WashLookRules.GROUPS do
		blocks[index] = {}
	end
	for _, item in cat:GetChildren() do
		if item:IsA("BasePart") then
			if string.match(item.Name, "_Body$") then
				table.insert(blocks[1], item :: BasePart)
			end
			continue
		end
		local group = WashLookRules.group(item.Name)
		if group > 1 then
			for _, part in item:GetChildren() do
				if part:IsA("BasePart") then
					table.insert(blocks[group], part :: BasePart)
				end
			end
		end
	end
	local middle = cat:GetPivot().Position
	local out: { [number]: BasePart } = {}
	for group, list in blocks do
		local boxes: { { volume: number, away: number } } = {}
		for index, part in list do
			boxes[index] = {
				volume = part.Size.X * part.Size.Y * part.Size.Z,
				away = (part.Position - middle).Magnitude,
			}
		end
		local best = WashLookRules.anchor(boxes)
		if best then
			out[group] = list[best]
		end
	end
	return out
end

local function of(model: Model): Cat
	local had = now
	if had and had.model == model then
		return had
	end
	local made: Cat = {
		model = model,
		mud = WashLookRead.pieces(model, "Mud"),
		tangles = WashLookRead.pieces(model, "Tangle"),
		claws = WashLookRead.pieces(model, "Claw"),
		anchors = WashLookRead.anchors(model),
		groups = {},
		parts = {},
		told = {},
		ids = 0,
		look = 0,
		allAt = -math.huge,
	}
	now = made
	return made
end

-- A piece the wash took off stops catching the sponge at once and then fades (ScrubController's hidePiece).
local function off(piece: Piece): boolean
	local part: BasePart? = piece.parts[1]
	return part == nil or part.Parent == nil or not part.CanQuery
end

local function bitOf(cat: Cat, part: BasePart): number
	local had = cat.parts[part]
	if had then
		return had
	end
	local index = table.find(WashLookRules.PARTS, BrushParts.partOf(cat.model, part) or "Body")
	local bit = 2 ^ ((index or 1) - 1)
	cat.parts[part] = bit
	return bit
end

local function bits(cat: Cat, parts: { [BasePart]: any }): number
	local out = 0
	for part in parts do
		out = bit32.bor(out, bitOf(cat, part))
	end
	return out
end

function WashLookRead.look(model: Model, low: boolean, shaking: boolean): WashLookRules.Look
	local cat = of(model)
	local mud: { number } = {}
	for index, piece in cat.mud do
		mud[index] = if off(piece) then 1 else math.min(piece.parts[1].Transparency, 0.98)
	end
	local tangles, claws = 0, 0
	for index, piece in cat.tangles do
		if off(piece) then
			tangles += 2 ^ (index - 1)
		end
	end
	for index, piece in cat.claws do
		local part: BasePart? = piece.parts[1]
		if part == nil or part.Transparency > 0.5 then -- cut, it fades in a blink; not this cat's step, it never shows
			claws += 2 ^ (index - 1)
		end
	end
	local coat = BrushShine.state(model)
	return {
		mud = mud,
		tangles = tangles,
		claws = claws,
		wet = if coat then coat.wet else 0,
		swept = if coat then coat.swept % 256 else 0,
		sparkled = if coat then coat.sparkled % 256 else 0,
		brush = if coat then bits(cat, coat.cue) else 0,
		brushed = if coat then bits(cat, coat.doneAt) else 0,
		water = if WashView.closedUp()
			then WashLookRules.WATER.claws
			elseif low then WashLookRules.WATER.low
			else WashLookRules.WATER.full,
		shaking = shaking,
	}
end

local function groupOf(cat: Cat, part: BasePart): number
	local had = cat.groups[part]
	if had then
		return had
	end
	local top: Instance = part
	local up: Instance? = part.Parent
	while up ~= nil and up ~= (cat.model :: Instance) do
		top = up
		up = up.Parent
	end
	local group = WashLookRules.group(top.Name)
	local anchor: BasePart? = cat.anchors[group]
	if anchor == nil then
		group = 1
	end
	cat.groups[part] = group
	return group
end

function WashLookRead.foam(model: Model): WashLookRules.Foam?
	local cat = of(model)
	local all = os.clock() - cat.allAt >= WashLookRules.FOAM_ALL
	cat.look += 1
	local list: { WashLookRules.Clump } = {}
	local function clump(key: any, part: BasePart, at: Vector3, size: number)
		local told: Told? = cat.told[key]
		if told and not all and math.abs(told.size - size) < 0.02 then
			told.seen = cat.look
			return
		end
		local group = if told then told.group else groupOf(cat, part)
		local anchor: BasePart? = cat.anchors[group]
		if anchor == nil then
			return
		end
		local id: number
		if told then
			id = told.id
			told.size, told.seen = size, cat.look
		else
			cat.ids = (cat.ids + 1) % 65536
			id = cat.ids
			cat.told[key] = { id = id, group = group, size = size, seen = cat.look }
		end
		table.insert(list, {
			id = id,
			group = group,
			at = anchor.CFrame:PointToObjectSpace(part.CFrame:PointToWorldSpace(at)),
			size = size,
		})
	end
	FoamCoat.each(model, clump)
	FoamStick.each(model, clump)
	for key, told in cat.told do
		if told.seen ~= cat.look then
			cat.told[key] = nil
			if not all then
				table.insert(
					list,
					{ id = told.id, group = told.group, at = Vector3.zero, size = 0 }
				)
			end
		end
	end
	if all then
		cat.allAt = os.clock()
	elseif #list == 0 then
		return nil
	end
	return { all = all, list = list }
end

function WashLookRead.bow(model: Model): (string?, Vector3?)
	local kind, at = BowDrag.holding()
	if kind then
		return kind, at
	end
	local worn = model:FindFirstChild("WornBow", true)
	local id = if worn then worn:GetAttribute("BowId") else nil
	return if type(id) == "string" then id else nil, nil
end

function WashLookRead.stop()
	now = nil
end

return WashLookRead
