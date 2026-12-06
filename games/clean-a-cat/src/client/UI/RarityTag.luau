--!strict
-- RarityTag: the small tag over a cat waiting on the counter (switch rarityMark, issue 1724; the rules and why are in
-- shared/RarityMarkRules). The cat's round face with a ring in its rarity's colour, and a round gem on the lower
-- right corner with the rarity's shape in white. A fixed screen size, drawn on top, only within CounterCardRules.FAR.
-- Pictures only; nothing on it is pressable.
--
--   local tag = RarityTag.new(adornee, parent, kind, rarity, dirt)
--   tag.place(place, slim)   its counter place and whether the heart bar under it is the slim one
--   tag.face(dirt)           the cat's dirt level changed: its face is drawn again
--   tag.mode(mode)           how much shows: "full", "gem" (the gem alone, when cats are close on screen) or "none"
--   tag.pulse()              one soft pulse (a Rare or better cat set on the counter); none with Reduced Motion
--   tag.destroy()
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
	place: (place: unknown, slim: boolean?) -> (),
	face: (dirt: number?) -> (),
	mode: (mode: RarityMarkRules.Mode) -> (),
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

function RarityTag.new(
	adornee: BasePart,
	parent: Instance,
	kind: string,
	rarity: string,
	dirt: number?
): Tag
	local colour = Kit.RARITY[rarity] or Kit.RARITY.Common
	local gui = Instance.new("BillboardGui")
	gui.Name = RarityTag.NAME
	gui.Size = UDim2.fromOffset(RarityMarkRules.SIZE.X, RarityMarkRules.SIZE.Y) -- px, the same near and far
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = CounterCardRules.FAR
	gui.ResetOnSpawn = false
	gui.Active = false
	gui.Adornee = adornee

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Size = UDim2.fromScale(1, 1)
	body.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = body

	-- the face: the cat's own portrait, round, with the rarity's ring
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromOffset(RarityMarkRules.FACE, RarityMarkRules.FACE)
	face.BackgroundColor3 = Kit.CREAM
	Kit.corner(face, UDim.new(0.5, 0))
	local ring = Kit.stroke(face, RarityMarkRules.RING)
	ring.Color = colour
	face.Parent = body
	Portraits.draw(kind, rarity, face, true, dirt)

	-- the gem: the rarity's colour and shape, on the face's lower right corner
	local gem = Instance.new("Frame")
	gem.Name = "Gem"
	gem.AnchorPoint = Vector2.new(1, 1)
	gem.Position = UDim2.fromScale(1, 1)
	gem.Size = UDim2.fromOffset(RarityMarkRules.GEM, RarityMarkRules.GEM)
	gem.BackgroundColor3 = colour
	gem.ZIndex = 3
	Kit.corner(gem, UDim.new(0.5, 0))
	Kit.stroke(gem, RarityMarkRules.GEM_EDGE)
	Kit.rim(gem, rarity, Kit.INK) -- Special keeps its gold rim
	gem.Parent = body
	drawShape(gem, RarityMarkRules.shape(rarity))
	for _, d in gem:GetDescendants() do
		if d:IsA("GuiObject") then
			(d :: GuiObject).ZIndex = 4
		end
	end

	local studs, lift = RarityMarkRules.offset(nil, false)
	gui.StudsOffsetWorldSpace = Vector3.new(0, studs, 0)
	gui.SizeOffset = Vector2.new(0, lift)
	gui.Parent = parent

	local tag = {}
	local pulsing: RBXScriptConnection? = nil
	function tag.place(place: unknown, slim: boolean?)
		local up, over = RarityMarkRules.offset(place, slim)
		gui.StudsOffsetWorldSpace = Vector3.new(0, up, 0)
		gui.SizeOffset = Vector2.new(0, over)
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
		face.Visible = mode == "full"
		-- alone, the gem sits in the middle just over the heart bar
		gem.AnchorPoint = if mode == "gem" then Vector2.new(0.5, 1) else Vector2.new(1, 1)
		gem.Position = if mode == "gem" then UDim2.fromScale(0.5, 1) else UDim2.fromScale(1, 1)
	end
	function tag.pulse()
		if Comfort.reducedMotion() or pulsing then
			return
		end
		local began = os.clock()
		pulsing = RunService.RenderStepped:Connect(function()
			local t = os.clock() - began
			scale.Scale = RarityMarkRules.pulse(t)
			if t >= RarityMarkRules.PULSE_SECONDS or gui.Parent == nil then
				local connection = pulsing
				if connection then
					connection:Disconnect()
				end
				pulsing = nil
				scale.Scale = 1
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
