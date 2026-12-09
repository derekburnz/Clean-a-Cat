--!strict
-- CrateOddsStrip: the chances on a Shop crate card (issue 2486, rule 9: odds always show before a purchase). One chip
-- per rarity in the rarity's own colour, Common on the left and Legendary on the right, each with its percent
-- (CrateViewRules.rarityChances, added up from the very list the server rolls from), so a child sees the odds from
-- the colours the crate window and the index use. The strip is a picture only (too short for a 44 px tap): `dot` puts
-- the round "i" on the crate's picture that opens the crate window's full chance list, as the price button does.
-- Client only; it never fires a remote.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))

local Kit = require(script.Parent:WaitForChild("Kit"))

local CrateOddsStrip = {}

CrateOddsStrip.GAP = 3 -- design px between chips
CrateOddsStrip.CHIP_MIN = 40 -- design px: a chip's least width, so "26%" reads at the text floor
CrateOddsStrip.LIGHTEN = 0.5 -- the chip fill: the rarity colour half way to white
CrateOddsStrip.DOT = 30 -- design px: the "i", the same size as a pass card's
local MIN_TAP = 44 -- real px

-- The strip's least width (design px) for crate `kind` (the Shop's crate when nil), so a card can give its picture
-- way first.
function CrateOddsStrip.need(kind: string?): number
	local n = #CrateViewRules.rarityChances(kind or CrateRules.SHOP_KIND)
	return n * CrateOddsStrip.CHIP_MIN + math.max(0, n - 1) * CrateOddsStrip.GAP
end

-- Draws the strip for crate `kind` (the Shop's crate when nil) into `parent`: `width` by `height` design px, the
-- percents at `textSize`. Returns the strip, a Frame named "Odds".
function CrateOddsStrip.draw(
	parent: Instance,
	width: number,
	height: number,
	textSize: number,
	kind: string?
): Frame
	local chances = CrateViewRules.rarityChances(kind or CrateRules.SHOP_KIND)
	-- a picture, not a button: at 20 real px tall it is under the 44 px tap (UI gate), and the "i" and the price
	-- button both open the full list
	local strip = Instance.new("Frame")
	strip.Name = "Odds"
	strip.BackgroundTransparency = 1
	strip.BorderSizePixel = 0
	strip.Size = UDim2.fromOffset(width, height)
	local says: { string } = {}
	for _, chance in chances do
		table.insert(says, `{chance.rarity} {chance.text}`)
	end
	strip:SetAttribute("Says", `Chances: {table.concat(says, ", ")}`)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, CrateOddsStrip.GAP)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = strip
	local n = math.max(1, #chances)
	local chipW = math.floor((width - (n - 1) * CrateOddsStrip.GAP) / n)
	for index, chance in chances do
		local chip = Instance.new("Frame")
		chip.Name = chance.rarity
		chip.LayoutOrder = index
		chip.Size = UDim2.fromOffset(chipW, height)
		local colour = Kit.RARITY[chance.rarity] or Kit.INK_SOFT
		-- a lighter fill inside the rarity's own rim, so the ink percent reads above 4.5 to 1 on every rarity
		-- (full Common grey and Epic lilac are under it)
		chip.BackgroundColor3 = colour:Lerp(Kit.WHITE, CrateOddsStrip.LIGHTEN)
		chip.BorderSizePixel = 0
		Kit.corner(chip, UDim.new(0, 8))
		local edge = Kit.stroke(chip, 3)
		edge.Color = colour
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local label = Instance.new("TextLabel")
		label.Name = "Percent"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Kit.FONT
		label.TextColor3 = Kit.INK
		label.Text = chance.text
		label.Parent = chip
		label.TextXAlignment = Enum.TextXAlignment.Center
		Kit.shrinkToFit(label, textSize)
		chip.Parent = strip
	end
	strip.Parent = parent
	return strip
end

-- The round "i" hung on the crate picture's top right corner (like a pass card's): it opens the full chance list.
-- Its tap area keeps 44 real px.
function CrateOddsStrip.dot(pic: GuiObject, name: string, open: () -> ()): TextButton
	local scale = Kit.screenScale()
	local reach = math.max(CrateOddsStrip.DOT + 8, math.ceil(MIN_TAP / scale))
	local info = Instance.new("TextButton")
	info.Name = "Info"
	info.Text = ""
	info.AutoButtonColor = false
	info.BackgroundTransparency = 1
	info.AnchorPoint = Vector2.new(1, 0)
	info.Position = UDim2.new(1, 6, 0, -12)
	info.Size = UDim2.fromOffset(reach, reach)
	info.ZIndex = 6
	info:SetAttribute("Says", `{name}: see the chances`)
	local dot = Instance.new("TextLabel")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(1, 0)
	dot.Position = UDim2.fromScale(1, 0)
	dot.Size = UDim2.fromOffset(CrateOddsStrip.DOT, CrateOddsStrip.DOT)
	dot.BackgroundColor3 = Kit.WHITE
	dot.Font = Kit.FONT
	dot.Text = "i"
	dot.TextColor3 = Kit.INK
	dot.TextSize = 22
	dot.ZIndex = 7
	Kit.corner(dot, UDim.new(0.5, 0))
	local edge = Kit.stroke(dot, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.GOLD
	dot.Parent = info
	info.Parent = pic
	info.Activated:Connect(function()
		open()
	end)
	return info
end

return CrateOddsStrip
