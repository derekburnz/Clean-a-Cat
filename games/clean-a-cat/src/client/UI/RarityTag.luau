--!strict
-- RarityTag: the small tag over a cat waiting on the counter (switch rarityMark, issue 1724; the rules and why are in
-- shared/RarityMarkRules). The cat's round face with a ring in its rarity's colour, and a round gem on the lower
-- right corner with the rarity's shape in white. A fixed screen size, drawn on top, only within CounterCardRules.FAR.
-- Pictures only; nothing on it is pressable.
--
--   local tag = RarityTag.new(adornee, parent, kind, rarity, dirt, ring, always)   `ring` (rarityRing): no gem;
--                            `always` (tagAlways, issue 3286): seen all over the spa, sized by tag.scale
--   tag.place(place, slim, barTall)   its counter place, whether the heart bar under it is the slim one, and
--                            (tagOneSize) that bar's height when it is px alone
--   tag.face(dirt)           the cat's dirt level changed: its face is drawn again
--   tag.mode(mode)           how much shows: "full", "gem" (the gem alone, or with `ring` a smaller face, when cats
--                            are close on screen) or "none"
--   tag.scale(scale)         (tagAlways, a tag made with `always`) its size, 1 the full tag: the camera's distance
--   tag.pulse()              one soft pulse (a Rare or better cat set on the counter); none with Reduced Motion
--   tag.destroy()
--   RarityTag.drawFace(...), RarityTag.drawGem(...)   the face and the gem alone, for another holder
--
-- Phone budget: one BillboardGui of about ten instances per counter cat (four cats at most), no loop but the pulse's
-- 0.3 seconds.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CounterCardRules = require(Shared:WaitForChild("CounterCardRules"))
local RarityMarkRules = require(Shared:WaitForChild("RarityMarkRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))

local RarityTag = {}

RarityTag.NAME = "RarityTag"

export type Tag = {
	place: (place: unknown, slim: boolean?, barTall: number?) -> (),
	face: (dirt: number?) -> (),
	mode: (mode: RarityMarkRules.Mode) -> (),
	scale: (scale: number) -> (),
	pulse: () -> (),
	destroy: () -> (),
}

-- The rarity's shape in white inside `gem`: a picture from the HUD's set, or drawn in code.
local function drawShape(gem: Frame, shape: RarityMarkRules.Shape)
	local icon: string? = RarityMarkRules.ICONS[shape]
	local holder = Instance.new("Frame")
	holder.Name = "Shape"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(0.72, 0.72)
	holder.Parent = gem
	if icon then
		Icons.draw(icon, holder)
		return
	end
	local mark = Instance.new("Frame")
	mark.Name = shape
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.BackgroundColor3 = Kit.WHITE
	mark.BorderSizePixel = 0
	if shape == "diamond" then
		mark.Size = UDim2.fromScale(0.62, 0.62)
		mark.Rotation = 45
		Kit.corner(mark, UDim.new(0.12, 0))
	elseif shape == "leaf" then
		-- a rounded square until Model-Agent's leaf picture is in (issue 1724)
		mark.Size = UDim2.fromScale(0.66, 0.66)
		Kit.corner(mark, UDim.new(0.3, 0))
	else
		mark.Size = UDim2.fromScale(0.5, 0.5)
		Kit.corner(mark, UDim.new(0.5, 0))
	end
	mark.Parent = holder
end

-- The round face of a waiting cat inside `parent`: its portrait at dirt level `dirt` on cream, `side` px across, with a
-- ring `ring` px thick in its rarity's colour. For this tag and for the recap's waiting cats (UI/Recap, switch
-- recapPick), so the two never drift apart.
function RarityTag.drawFace(
	parent: Instance,
	kind: string,
	rarity: string,
	dirt: number?,
	side: number,
	ring: number
): Frame
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromOffset(side, side)
	face.BackgroundColor3 = Kit.CREAM
	Kit.corner(face, UDim.new(0.5, 0))
	local edge = Kit.stroke(face, ring)
	edge.Color = Kit.RARITY[rarity] or Kit.RARITY.Common
	face.Parent = parent
	Portraits.draw(kind, rarity, face, true, dirt)
	return face
end

-- The round gem of `rarity` on `parent`'s lower right corner: the rarity's colour with its shape in white, `side` px
-- across with an ink edge `edge` px thick.
function RarityTag.drawGem(parent: Instance, rarity: string, side: number, edge: number): Frame
	local made = Instance.new("Frame")
	made.Name = "Gem"
	made.AnchorPoint = Vector2.new(1, 1)
	made.Position = UDim2.fromScale(1, 1)
	made.Size = UDim2.fromOffset(side, side)
	made.BackgroundColor3 = Kit.RARITY[rarity] or Kit.RARITY.Common
	made.ZIndex = 3
	Kit.corner(made, UDim.new(0.5, 0))
	Kit.stroke(made, edge)
	Kit.rim(made, rarity, Kit.INK) -- Special keeps its gold rim
	made.Parent = parent
	drawShape(made, RarityMarkRules.shape(rarity))
	for _, d in made:GetDescendants() do
		if d:IsA("GuiObject") then
			(d :: GuiObject).ZIndex = 4
		end
	end
	return made
end

function RarityTag.new(
	adornee: BasePart,
	parent: Instance,
	kind: string,
	rarity: string,
	dirt: number?,
	ring: boolean?,
	always: boolean?
): Tag
	local gui = Instance.new("BillboardGui")
	gui.Name = RarityTag.NAME
	local whole = RarityMarkRules.size(ring)
	gui.Size = UDim2.fromOffset(whole.X, whole.Y) -- px, the same near and far
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = if always then RarityMarkRules.SPA_FAR else CounterCardRules.FAR
	gui.ResetOnSpawn = false
	gui.Active = false
	gui.Adornee = adornee

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Size = UDim2.fromScale(1, 1)
	if always then
		-- the tag at its full px size, standing on the gui's bottom edge: its UIScale shrinks it and the gui is sized
		-- to match (tag.scale), so it keeps resting just over the heart bar
		body.AnchorPoint = Vector2.new(0.5, 1)
		body.Position = UDim2.fromScale(0.5, 1)
		body.Size = UDim2.fromOffset(whole.X, whole.Y)
	end
	body.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = body

	-- the face: the cat's own portrait, round, with the rarity's ring
	local face =
		RarityTag.drawFace(body, kind, rarity, dirt, RarityMarkRules.FACE, RarityMarkRules.RING)
	if ring then
		-- (rarityRing) the face alone, its ring just inside the tag's edge, standing on the tag's bottom edge
		face.AnchorPoint = Vector2.new(0.5, 1)
		face.Position = UDim2.new(0.5, 0, 1, -RarityMarkRules.RING)
	end

	-- the gem: the rarity's colour and shape, on the face's lower right corner; none with rarityRing (issue 1923)
	local gem: Frame? = nil
	if not ring then
		gem = RarityTag.drawGem(body, rarity, RarityMarkRules.GEM, RarityMarkRules.GEM_EDGE)
	end

	local studs, lift = RarityMarkRules.offset(nil, false, ring)
	gui.StudsOffsetWorldSpace = Vector3.new(0, studs, 0)
	gui.SizeOffset = Vector2.new(0, lift)
	gui.Parent = parent

	local tag = {}
	local pulsing: RBXScriptConnection? = nil
	local sized = 1 -- (tagAlways) the tag's scale now
	local placeNow: unknown = nil
	local slimNow: boolean? = false
	local barNow: number? = nil
	local function rest()
		local up, over = RarityMarkRules.offset(placeNow, slimNow, ring, sized, barNow)
		gui.StudsOffsetWorldSpace = Vector3.new(0, up, 0)
		gui.SizeOffset = Vector2.new(0, over)
	end
	function tag.place(place: unknown, slim: boolean?, barTall: number?)
		placeNow = place
		slimNow = slim
		barNow = barTall
		rest()
	end
	function tag.scale(to: number)
		if not always or to == sized or to ~= to or to <= 0 then
			return
		end
		sized = to
		gui.Size = UDim2.fromOffset(whole.X * to, whole.Y * to)
		if pulsing == nil then
			scale.Scale = to
		end
		rest()
	end
	function tag.face(level: number?)
		Portraits.draw(kind, rarity, face, true, level)
	end
	local showing: RarityMarkRules.Mode = "full"
	function tag.mode(mode: RarityMarkRules.Mode)
		if mode == showing then
			return
		end
		showing = mode
		body.Visible = mode ~= "none"
		if gem then
			face.Visible = mode == "full"
			-- alone, the gem sits in the middle just over the heart bar
			gem.AnchorPoint = if mode == "gem" then Vector2.new(0.5, 1) else Vector2.new(1, 1)
			gem.Position = if mode == "gem" then UDim2.fromScale(0.5, 1) else UDim2.fromScale(1, 1)
		else
			-- (rarityRing) close together the face is smaller, still on the tag's bottom edge
			local side = if mode == "gem" then RarityMarkRules.SMALL_FACE else RarityMarkRules.FACE
			face.Size = UDim2.fromOffset(side, side)
		end
	end
	function tag.pulse()
		if Comfort.reducedMotion() or pulsing then
			return
		end
		local began = os.clock()
		pulsing = RunService.RenderStepped:Connect(function()
			local t = os.clock() - began
			scale.Scale = sized * RarityMarkRules.pulse(t)
			if t >= RarityMarkRules.PULSE_SECONDS or gui.Parent == nil then
				local connection = pulsing
				if connection then
					connection:Disconnect()
				end
				pulsing = nil
				scale.Scale = sized
			end
		end)
	end
	function tag.destroy()
		local connection = pulsing
		if connection then
			connection:Disconnect()
			pulsing = nil
		end
		gui:Destroy()
	end
	return tag
end

return RarityTag
