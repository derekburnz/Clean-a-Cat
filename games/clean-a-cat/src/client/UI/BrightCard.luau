--!strict
-- BrightCard: the look the Daily page's cards share with the Gifts page's (issues 4749 and 5166): a card in a strong
-- colour with light rays or a neon grid behind a big prize, white words with a dark outline, and a plate at the foot.
-- Derek, 2026-12-29: "I really like the theme of this daily rewards page with the coloring on the outside having good
-- contrast into the middle". Used by UI/DailyCards and UI/PlayGiftBright. It only draws, and nothing moves.
--
--   BrightCard.look(index, last, fade)         a card's colours, `fade` (0 to 1) of the way to grey once it is taken
--   BrightCard.paint(card, look, area)         its colours, round corners, rim, and rays (or the neon grid)
--   BrightCard.rays(card, width, tall, x, y, faint)   the rays alone, for a card with colours of its own
--   BrightCard.outlined, put, fits, choose     white words with a dark outline, at a size that fits their room
--   BrightCard.plate(card, style, text, box)   the plate at the foot; returns its words, their room and its picture
local TextService = game:GetService("TextService")

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local BrightCard = {}

-- A card's colours: top, bottom, rim.
export type Look = { Color3 }
-- The card's size in design px, and where its prize's middle is: the rays start there.
export type Area = {
	width: number,
	tall: number,
	x: number,
	y: number,
	rim: number, -- how thick the rim is
	grid: boolean, -- the neon grid in place of the rays
	faint: boolean,
	corner: number?, -- its round corners, CORNER when not given
}
-- A plate from `x`, `y` (its top) in the card. `measure` is the longest text its picture must leave room for.
export type Box = {
	x: number,
	y: UDim,
	wide: number,
	tall: number,
	size: number,
	measure: string?,
}
-- claim: the green button. claimed: dark green, a tick. clock: white with ink words, news and not a button. ready:
-- gold. plain: dark ink.
export type Style = "claim" | "claimed" | "clock" | "ready" | "plain"

local function hex(top: string, bottom: string, rim: string): Look
	return { Color3.fromHex(top), Color3.fromHex(bottom), Color3.fromHex(rim) }
end

-- No green, so the green Claim and Claimed never sit on their own colour, and no purple (issue 2543).
local LOOKS: { Look } = {
	hex("FFE066", "FFB52E", "C97F0A"), -- sunny yellow
	hex("6FC8FF", "2E8BF0", "1A5FB4"), -- blue
	hex("7FEBF0", "1FB4C6", "0E7C8C"), -- teal
	hex("FFB36B", "F9742B", "B84A10"), -- orange
	hex("FF9CC6", "F0508F", "AE2A60"), -- pink
	hex("FF8A80", "E0393E", "9C1C24"), -- red
}
local NIGHT = hex("2B3044", "10131F", "FFC94D") -- the last and best one, a gold rim
local GOT = Color3.fromHex("D9D2CC") -- a taken card's colours go most of the way to this grey
local NEON = { Color3.fromHex("35E0FF"), Color3.fromHex("FFE98F"), Color3.fromHex("FF5FA8") }
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local GOLD_PLATE = Color3.fromHex("FFD97A")
local CLAIMED = Color3.fromHex("2E8B3A")

BrightCard.GOT_SHARE = 0.55
BrightCard.TODAY_RIM = Color3.fromHex("E8A21A") -- the rim of the one to take now
BrightCard.PAD = 8 -- kept clear inside the card's edge
BrightCard.EDGE = 3 -- a plate's words keep this far from its ends
BrightCard.WIDE = 1.45 -- a card this many times wider than tall has its picture beside its words
BrightCard.TUCK = 10 -- a stacked card's picture may reach this far behind its foot

local CORNER = 16
local CLIP = 5 -- the rays stop this far inside the edge, where the round corners cannot show them
local BARS = 6 -- each crosses the whole card, so twice as many rays
local WIDER = 1.12 -- Roblox draws words a little wider than it measures them

function BrightCard.look(index: number, last: boolean, fade: number): Look
	local look = if last then NIGHT else LOOKS[(index - 1) % #LOOKS + 1]
	return { look[1]:Lerp(GOT, fade), look[2]:Lerp(GOT, fade), look[3]:Lerp(GOT, fade) }
end

function BrightCard.frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local frame = BrightCard.frame

-- The room `text` needs at size `drawn`, in design px.
function BrightCard.needs(text: string, drawn: number): number
	return TextService:GetTextSize(text, drawn, Kit.FONT, Vector2.new(10000, 1000)).X * WIDER + 6
end

local function holds(text: string, drawn: number, room: number): boolean
	return BrightCard.needs(text, drawn) <= room
end

function BrightCard.fits(text: string, size: number, room: number): boolean
	return holds(text, math.max(Kit.drawnSize(size), Kit.floorSize()), room)
end

-- The first of `choices` that fits `room` px, else the last.
function BrightCard.choose(choices: { string }, size: number, room: number): string
	for _, text in choices do
		if BrightCard.fits(text, size, room) then
			return text
		end
	end
	return choices[#choices]
end

-- Writes `text` at the largest size up to `size` that fits `room` px. A label that both shrinks and cuts was cut at
-- its full size on a phone in Studio ("Legendary King...", issue 4749), so its size limit is one that fits already.
function BrightCard.put(label: TextLabel, text: string, size: number, room: number)
	local fit = size
	while fit > Kit.MIN_TEXT and not holds(text, fit, room) do
		fit = math.max(Kit.MIN_TEXT, fit - 1)
	end
	Kit.shrinkToFit(label, fit)
	label.Text = text
end

-- White words with a dark outline for a box of a set size (`put` writes them).
function BrightCard.outlined(name: string, parent: Instance): TextLabel
	local label = Kit.outlined(name, parent)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.ZIndex = 4
	return label
end

local function shade(parent: GuiObject, top: Color3, bottom: Color3)
	parent.BackgroundTransparency = 0
	parent.BackgroundColor3 = Kit.WHITE
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new(top, bottom)
	tint.Parent = parent
end

local function clipped(name: string, card: GuiObject): Frame
	local clip = frame(name, card)
	clip.Position = UDim2.fromOffset(CLIP, CLIP)
	clip.Size = UDim2.new(1, -2 * CLIP, 1, -2 * CLIP)
	clip.ClipsDescendants = true
	return clip
end

-- Light rays from `x`, `y` in a card `width` by `tall` design px.
function BrightCard.rays(
	card: GuiObject,
	width: number,
	tall: number,
	x: number,
	y: number,
	faint: boolean
)
	local clip = clipped("Rays", card)
	local reach = 2 * math.ceil(math.sqrt(width ^ 2 + tall ^ 2))
	for index = 1, BARS do
		local bar = frame("Ray", clip)
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromOffset(x - CLIP, y - CLIP)
		bar.Size = UDim2.fromOffset(reach, math.floor(tall * 0.13))
		bar.Rotation = (index - 1) * 180 / BARS + 10
		bar.BackgroundTransparency = if faint then 0.88 else 0.78
		bar.BackgroundColor3 = Kit.WHITE
	end
end

-- The last card's neon lines, blue through gold to pink across it.
local function grid(card: GuiObject, area: Area)
	local clip = clipped("Grid", card)
	local wide, tall = area.width - 2 * CLIP, area.tall - 2 * CLIP
	local step = tall / 4
	local function line(name: string): Frame
		local made = frame(name, clip)
		made.BackgroundTransparency = if area.faint then 0.8 else 0.35
		return made
	end
	for index = 1, 3 do
		local row = line("Row")
		row.Position = UDim2.fromOffset(0, math.floor(index * step))
		row.Size = UDim2.new(1, 0, 0, 2)
		row.BackgroundColor3 = Kit.WHITE
		local tint = Instance.new("UIGradient")
		tint.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, NEON[1]),
			ColorSequenceKeypoint.new(0.5, NEON[2]),
			ColorSequenceKeypoint.new(1, NEON[3]),
		})
		tint.Parent = row
	end
	for index = 1, math.floor((wide - 1) / step) do
		local column = line("Column")
		column.Position = UDim2.fromOffset(math.floor(index * step), 0)
		column.Size = UDim2.new(0, 2, 1, 0)
		local share = index * step / wide
		column.BackgroundColor3 = if share < 0.5
			then NEON[1]:Lerp(NEON[2], share * 2)
			else NEON[2]:Lerp(NEON[3], share * 2 - 1)
	end
end

function BrightCard.paint(card: GuiObject, look: Look, area: Area)
	shade(card, look[1], look[2])
	Kit.corner(card, UDim.new(0, area.corner or CORNER))
	local edge = Kit.stroke(card, area.rim)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = look[3]
	if area.grid then
		grid(card, area)
	else
		BrightCard.rays(card, area.width, area.tall, area.x, area.y, area.faint)
	end
end

-- A round in the middle of `parent`, `size` of its size: the glow behind a prize, the badge behind a tick.
function BrightCard.round(
	name: string,
	parent: Instance,
	size: number,
	color: Color3,
	clear: number
): Frame
	local disc = frame(name, parent)
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.5)
	disc.Size = UDim2.fromScale(size, size)
	disc.BackgroundTransparency = clear
	disc.BackgroundColor3 = color
	disc.ZIndex = 0
	Kit.corner(disc, UDim.new(0.5, 0))
	return disc
end

-- The prize's glow: gold behind the last one's.
function BrightCard.glow(pic: Frame, last: boolean, got: boolean)
	BrightCard.round(
		"Glow",
		pic,
		0.92,
		if last then Kit.GOLD else Kit.WHITE,
		if got then 0.75 else 0.55
	)
end

function BrightCard.plate(
	card: Instance,
	style: Style,
	text: string,
	box: Box
): (TextLabel, number, boolean)
	local plate = frame(if style == "claim" then "ClaimPill" else "FootPlate", card)
	plate.Position = UDim2.new(UDim.new(0, box.x), box.y)
	plate.Size = UDim2.fromOffset(box.wide, box.tall)
	plate.BackgroundTransparency = 0
	plate.ZIndex = 3
	Kit.corner(plate, UDim.new(0, 12))
	local edge = BrightCard.EDGE
	local side = math.floor(box.tall * 0.72)
	local picture = if style == "claimed" then "Check" elseif style == "clock" then "Clock" else nil
	if picture and not BrightCard.fits(box.measure or text, box.size, box.wide - side - 16) then
		picture = nil
	end
	local from = if picture then side + 10 else edge
	local words: TextLabel
	if style == "clock" or style == "ready" then
		plate.BackgroundColor3 = if style == "clock" then Kit.WHITE else GOLD_PLATE
		words = Instance.new("TextLabel")
		words.Name = "Words"
		words.Text = "" -- Roblox writes "Label" on one nobody writes on
		words.BackgroundTransparency = 1
		words.Font = Kit.FONT
		words.TextColor3 = Kit.INK
		words.ZIndex = 4
		words.Parent = plate
	else
		words = BrightCard.outlined("Words", plate)
		if style == "claim" then
			shade(plate, GREEN_TOP, GREEN_BOTTOM)
			local rim = Kit.stroke(plate, 3)
			rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		else
			plate.BackgroundColor3 = if style == "claimed" then CLAIMED else Kit.INK
		end
	end
	words.Position = UDim2.fromOffset(from, 0)
	words.Size = UDim2.new(1, -from - edge, 1, 0)
	local room = box.wide - from - edge
	if text ~= "" then
		BrightCard.put(words, text, box.size, room)
	end
	if picture then
		local holder = frame("Pic", plate)
		holder.AnchorPoint = Vector2.new(0, 0.5)
		holder.Position = UDim2.new(0, 6, 0.5, 0)
		holder.Size = UDim2.fromOffset(side, side)
		holder.ZIndex = 4
		if style == "claimed" then
			BrightCard.round("Badge", holder, 1, Kit.WHITE, 0) -- a green tick needs a white badge on green
		end
		local art = frame("Art", holder)
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromScale(0.86, 0.86)
		Icons.draw(picture, art)
	end
	return words, room, picture ~= nil
end

-- A tick on a white badge over a faded prize, its middle at `x`, `y`: where a plate has no room for one.
function BrightCard.tick(card: Instance, x: number, y: number, side: number)
	local over = frame("Tick", card)
	over.AnchorPoint = Vector2.new(0.5, 0.5)
	over.Position = UDim2.fromOffset(x, y)
	over.Size = UDim2.fromOffset(side, side)
	over.ZIndex = 4
	BrightCard.round("Badge", over, 1, Kit.WHITE, 0)
	Icons.draw("Check", over)
end

return BrightCard
