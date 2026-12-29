--!strict
-- RarerCats: the rarer cats the next Spa Level brings, on the Build window's Spa Level bar (switch spaRarer, issue
-- 5218; SpaRarerRules.brings gives the cats and their chances). A Rare, an Epic and a Legendary face, each in its
-- rarity's ring, under the words "More rare cats" and over the chance the level brings. A view only.
--
--   RarerCats.draw(parent, faces, wide, full)   draws it, `wide` design px across; with `full` false the faces alone.
--                                               Returns its frame
--   RarerCats.high(wide, full)                  its height in design px
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SpaRarerRules = require(Shared:WaitForChild("SpaRarerRules"))

local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))

local RarerCats = {}

local TITLE = 24 -- design px: the words' line
local CHANCE = 24 -- the chances' line
local TEXT = 19 -- Kit's floor for words
local GAP = 10
local FACE_MAX = 48
local GREEN = Color3.fromHex("2F9E44")

local function side(wide: number): number
	return math.min(FACE_MAX, math.floor((wide - GAP * 2) / 3))
end

function RarerCats.high(wide: number, full: boolean): number
	return side(wide) + 6 + (if full then TITLE + CHANCE else 0)
end

local function words(name: string, parent: Instance, text: string, colour: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = colour
	label.TextSize = TEXT
	label.Text = text
	label.Parent = parent
	return label
end

function RarerCats.draw(
	parent: Instance,
	faces: { SpaRarerRules.Face },
	wide: number,
	full: boolean
): Frame
	local strip = Instance.new("Frame")
	strip.Name = "RarerCats"
	strip.BackgroundTransparency = 1
	strip.Size = UDim2.new(1, 0, 0, RarerCats.high(wide, full))
	strip:SetAttribute("Says", SpaRarerRules.LINE)
	local top = 3
	if full then
		local title = words("Title", strip, SpaRarerRules.SAY, GREEN)
		title.Size = UDim2.new(1, 0, 0, TITLE)
		Kit.shrinkToFit(title, TEXT)
		top += TITLE
	end
	local face = side(wide)
	for index, each in faces do
		local at = (index - 0.5) / #faces
		local tile = Instance.new("Frame")
		tile.Name = `Face{index}`
		tile.BackgroundTransparency = 1
		tile.AnchorPoint = Vector2.new(0.5, 0)
		tile.Position = UDim2.new(at, 0, 0, top)
		tile.Size = UDim2.fromOffset(face, face)
		tile.Parent = strip
		local picture = Portraits.draw(each.cat, each.rarity, tile, true)
		local ring = Kit.stroke(picture, 3)
		ring.Color = Kit.RARITY[each.rarity]
		if full then
			local chance = words("Chance", strip, each.percent, Kit.INK)
			chance.AnchorPoint = Vector2.new(0.5, 0)
			chance.Position = UDim2.new(at, 0, 0, top + face + 3)
			chance.Size = UDim2.new(1 / #faces, -2, 0, CHANCE)
			Kit.shrinkToFit(chance, TEXT)
		end
	end
	strip.Parent = parent
	return strip
end

return RarerCats
