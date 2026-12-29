--!strict
-- StarterHero: the Starter Pack's half of the Shop's Featured big card (switch starterHero, issue 3803; Derek
-- 2026-12-21: "sell the starter pack in the banner better showing the savings and all it gives since its a long empty
-- banner"). UI/ShopLook's hero draws the card, its name and its price button; this draws under the name what is
-- inside, one picture tile a part with its badge ("+1", "x3", Midas's "Bonus"), so it reads from pictures alone, then a
-- green "Save N Robux" chip and the parts' own prices in plain words (StarterViewRules.saved: live prices, never
-- struck, nothing while a price is missing). Client only, no remote: buying stays the Starter Pack window's.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Passes = require(Shared:WaitForChild("Passes"))
local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))

local StarterHero = {}

StarterHero.GAP = 8 -- design px between tiles
StarterHero.MOST = 84 -- the tallest tile
StarterHero.WIDE = 1.5 -- a tile may grow this many times wider than tall, so the row fills the card
StarterHero.LEAST = 40 -- below this beside the big picture, the big picture gives way (a phone)
StarterHero.DOES = 23 -- (shopCheapFirst) design px: the words under a tile, their gap included
local DOES_WORDS = 18
local WORDS = 19 -- design px: the screens' text floor (Kit MIN_TEXT)

local TILE_TOP, TILE_BOTTOM = Color3.fromHex("FFFFFF"), Color3.fromHex("FFE9B0")
local TILE_EDGE = Color3.fromHex("F2B630")
local BADGE_PINK, BADGE_GREEN = Color3.fromHex("FF86B0"), Color3.fromHex("3FB071")
local SAVE_FILL = Color3.fromHex("3FB071")

-- The badge a tile wears: the item's own, and "+1" for the Second Builder (one more build at a time).
local EXTRA_BADGES: { [string]: string } = { SecondBuilder = "+1" }

local function passPrice(key: string): unknown
	return ReplicatedStorage:GetAttribute(Passes.PRICE_PREFIX .. key)
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function measure(text: string, size: number): number
	return math.ceil(TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X)
end

export type Plan = {
	items: { StarterViewRules.Item }, -- what the tiles show, Midas last with starterPet
	total: number?, -- the passes' own prices added up, nil while one is missing
	saved: number?, -- Robux saved against that sum, nil when nothing is saved
}

-- What the card shows now: the pack's parts with their live prices, and the saving against the pack's `pack` price.
function StarterHero.plan(pack: number?, isOn: (flag: string) -> boolean): Plan
	local passes = StarterViewRules.items(passPrice, isOn)
	local total, saved = StarterViewRules.saved(passes, pack)
	local shown = table.clone(passes)
	if isOn(StarterViewRules.PET_FLAG) then
		table.insert(shown, StarterViewRules.petItem())
	end
	return { items = shown, total = total, saved = saved }
end

-- A tile's width and height for `count` tiles across `room` design px, at most `high` tall: square where room is
-- short, up to WIDE times wider than tall where it is not.
function StarterHero.size(count: number, room: number, high: number): (number, number)
	local n = math.max(count, 1)
	local across = math.max(0, math.floor((room - (n - 1) * StarterHero.GAP) / n))
	local tall = math.max(0, math.min(StarterHero.MOST, across, high))
	return math.min(across, math.floor(tall * StarterHero.WIDE)), tall
end

-- Height the plain worth line under the tiles needs, its gap included.
StarterHero.LINE = 6 + WORDS + 6

local function tileOf(
	item: StarterViewRules.Item,
	parent: Instance,
	wide: number,
	tall: number,
	order: number,
	tag: number,
	says: boolean
)
	local pic = frame(item.key, parent)
	pic.LayoutOrder = order
	pic.Size = UDim2.fromOffset(wide, tall)
	pic.BackgroundTransparency = 0
	pic.BackgroundColor3 = Kit.WHITE
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new(TILE_TOP, TILE_BOTTOM)
	tint.Parent = pic
	Kit.corner(pic, UDim.new(0, math.floor(tall * 0.22)))
	Kit.stroke(pic, 3).Color = TILE_EDGE
	local badge = if says then nil else item.badge or EXTRA_BADGES[item.key]
	-- the sticker sits on the tile's top edge, so the picture keeps to the part under it (no word over a picture)
	local band = if badge then (tag + 8) // 2 + 2 else 0
	local side = math.max(0, math.min(math.floor(tall * 0.86), tall - band - 3, wide - 6))
	local icon = frame("Icon", pic)
	icon.AnchorPoint = Vector2.new(0.5, 1)
	icon.Position = UDim2.new(0.5, 0, 1, -3)
	icon.Size = UDim2.fromOffset(side, side)
	Icons.draw(item.icon, icon)
	if says then
		local label = Instance.new("TextLabel")
		label.Name = "Does"
		label.BackgroundTransparency = 1
		label.Font = Kit.FONT
		label.TextColor3 = Kit.INK
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(0.5, 0, 1, 2)
		label.Size = UDim2.fromOffset(wide + StarterHero.GAP, StarterHero.DOES - 2)
		label.Text = item.does
		Kit.minText(label)
		label.Parent = pic
		local long = measure(item.does, DOES_WORDS) * 1.15 -- a phone draws words a little wider than they are measured
		SmallFit.hold(label, math.floor(DOES_WORDS * math.min(1, (wide + StarterHero.GAP) / long)))
	end
	if badge then
		-- a sticker across the tile's top right edge, as on the Starter Pack window's cards, shaped like the Shop's tags
		local sticker = frame("Tag", pic)
		sticker.AnchorPoint = Vector2.new(1, 0.5)
		sticker.Position = UDim2.new(1, 4, 0, 0)
		sticker.AutomaticSize = Enum.AutomaticSize.X
		sticker.Size = UDim2.fromOffset(0, tag + 8)
		sticker.BackgroundTransparency = 0
		sticker.BackgroundColor3 = if badge == "+1" then BADGE_GREEN else BADGE_PINK
		sticker.ZIndex = 3
		Kit.corner(sticker, UDim.new(0, 8))
		Kit.stroke(sticker, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local inset = Instance.new("UIPadding")
		inset.PaddingLeft, inset.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
		inset.Parent = sticker
		local label = Kit.outlined("Text", sticker)
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = UDim2.fromScale(0, 0.5)
		label.TextSize = tag
		Kit.keepSmall(label, math.max(tag, Kit.MIN_TEXT)) -- (bigTextTrue, issue 4512) grown, two stickers ran into each other
		label.ZIndex = 3
		label.Text = badge
	end
end

-- Draws the tiles into `middle` (a vertical list under the name, LayoutOrder 2), and under them the parts' own prices
-- in plain words when `withLine` and the line fits `room`: `wide` and `tall` from StarterHero.size. (shopCheapFirst)
-- `says`: each tile has what it does under it, in place of its sticker.
function StarterHero.draw(
	middle: Instance,
	plan: Plan,
	wide: number,
	tall: number,
	room: number,
	tag: number,
	withLine: boolean,
	says: boolean?
)
	local row = frame("Inside", middle)
	row.LayoutOrder = 2
	-- room above for the stickers, which sit across the tiles' top edge
	row.Size = UDim2.new(1, 0, 0, tall + (if says then StarterHero.DOES else (tag + 8) // 2))
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = if says
		then Enum.VerticalAlignment.Top
		else Enum.VerticalAlignment.Bottom
	layout.Padding = UDim.new(0, StarterHero.GAP)
	layout.Parent = row
	for index, item in plan.items do
		tileOf(item, row, wide, tall, index, tag, says == true)
	end
	local total = plan.total
	if not withLine or plan.saved == nil or total == nil then
		return
	end
	local text = StarterViewRules.aloneText(total)
	if measure(text, WORDS) + 4 > room then
		return
	end
	local line = Instance.new("TextLabel")
	line.Name = "Alone"
	line.LayoutOrder = 3
	line.BackgroundTransparency = 1
	line.FontFace = Kit.BODY_FACE
	line.TextColor3 = Kit.INK_SOFT
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.Size = UDim2.new(1, 0, 0, WORDS + 6)
	line.TextSize = WORDS
	line.Text = text
	line.Parent = middle
end

StarterHero.SAVE_GAP = 6 -- (smallFit) design px between the chip and the price button, outlines in it

-- (smallFit, issue 3888) with `clear` the chip stands over the button, not on its edge: on a phone it covered the price.
-- The green "Save N Robux" chip standing on the price button's top edge, in `holder` (the button's box), so the
-- saving sits where the player decides. Nothing while the saving is unknown.
function StarterHero.saveChip(holder: Instance, plan: Plan, tag: number, clear: boolean?)
	local saved = plan.saved
	if saved == nil then
		return
	end
	local chip = frame("Save", holder)
	chip.AnchorPoint = Vector2.new(0.5, 1)
	chip.Position = UDim2.new(0.5, 0, 0, if clear then -StarterHero.SAVE_GAP else 8)
	chip.AutomaticSize = Enum.AutomaticSize.X
	chip.Size = UDim2.fromOffset(0, tag + 8)
	chip.BackgroundTransparency = 0
	chip.BackgroundColor3 = SAVE_FILL
	chip.ZIndex = 5
	Kit.corner(chip, UDim.new(0, 8))
	Kit.stroke(chip, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local inset = Instance.new("UIPadding")
	inset.PaddingLeft, inset.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	inset.Parent = chip
	local says = Kit.outlined("Text", chip)
	says.AutomaticSize = Enum.AutomaticSize.X
	says.Size = UDim2.fromScale(0, 1)
	says.TextSize = tag
	says.ZIndex = 5
	says.Text = StarterViewRules.savedText(saved)
	if clear then
		SmallFit.keep(says, tag)
	end
end

return table.freeze(StarterHero)
