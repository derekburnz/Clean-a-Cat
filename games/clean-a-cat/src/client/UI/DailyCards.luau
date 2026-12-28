--!strict
-- DailyCards: one day's card on the Daily page behind the switch dailyCards (issue 4749), after Derek's picture: a
-- bright card in the day's own colour with light rays behind a big prize, the prize's name on top in white with a dark
-- outline, and a plate at the foot, always inside the card. Day 7 is two cards wide on a dark neon grid.
--
--   DailyCards.draw(tile, parent, room)   draws the card; returns the words that hold the time left, on the next day's
--   DailyCards.say(clock, seconds)        writes the time left into them (only when it changed)
--
-- The foot says Claimed, Claim, the time left or "Day N". Only today's looks like a button; the whole card is its tap.
-- A card as wide as it is tall or less stacks name, picture, foot; a wider, lower one (a phone's, and day 7) has the
-- picture at its left and the words at its right. Nothing moves. UI/CheckinCard places the cards and hears the claim.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local OddsBadge = require(script.Parent:WaitForChild("OddsBadge"))

local DailyCards = {}

local function hex(top: string, bottom: string, rim: string): { Color3 }
	return { Color3.fromHex(top), Color3.fromHex(bottom), Color3.fromHex(rim) }
end

-- Each day's colours: top, bottom, rim. No green, so the green Claim and Claimed never sit on their own colour, and no
-- purple (issue 2543).
local LOOKS: { { Color3 } } = {
	hex("FFE066", "FFB52E", "C97F0A"), -- sunny yellow
	hex("6FC8FF", "2E8BF0", "1A5FB4"), -- blue
	hex("7FEBF0", "1FB4C6", "0E7C8C"), -- teal
	hex("FFB36B", "F9742B", "B84A10"), -- orange
	hex("FF9CC6", "F0508F", "AE2A60"), -- pink
	hex("FF8A80", "E0393E", "9C1C24"), -- red
	hex("2B3044", "10131F", "FFC94D"), -- night, a gold rim
}
local TODAY_RIM = Color3.fromHex("E8A21A")
local GOT = Color3.fromHex("D9D2CC") -- a taken card's colours go most of the way to this grey
local GOT_SHARE = 0.55
local NEON = { Color3.fromHex("35E0FF"), Color3.fromHex("FFE98F"), Color3.fromHex("FF5FA8") }
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local CLAIMED = Color3.fromHex("2E8B3A")

local CORNER = 16
local CLIP = 5 -- the rays stop this far inside the edge, where the round corners cannot show them
local PAD = 8 -- kept clear inside the card's edge
local EDGE = 3 -- the foot's words keep this far from its ends
local BARS = 6 -- each crosses the whole card, so twice as many rays
local WIDE = 1.45 -- a card this many times wider than tall has its picture beside its words
local PIC_LEAST = 0.55 -- the second line goes when the picture would be a smaller share of the card's height
local TUCK = 10 -- the stacked card's picture may reach this far behind its foot
local WIDER = 1.12 -- Roblox draws words a little wider than it measures them

export type Room = {
	width: number,
	tall: number,
	name: number, -- text sizes in design px
	line: number,
	foot: number,
	footTall: number,
	nextDay: number?,
	left: number?, -- seconds until the next gift, nil when not known
	onClaim: (() -> ())?,
	onChances: ((kind: string) -> ())?,
}
export type Clock = { label: TextLabel, room: number, size: number }

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- The room `text` needs at size `drawn`, in design px.
local function needs(text: string, drawn: number): number
	return TextService:GetTextSize(text, drawn, Kit.FONT, Vector2.new(10000, 1000)).X * WIDER + 6
end

local function holds(text: string, drawn: number, room: number): boolean
	return needs(text, drawn) <= room
end

local function fits(text: string, size: number, room: number): boolean
	return holds(text, math.max(Kit.drawnSize(size), Kit.floorSize()), room)
end

-- Writes `text` at the largest size up to `size` that fits `room` px. A label that both shrinks and cuts was cut at
-- its full size on a phone in Studio ("Legendary King...", issue 4749), so its size limit is one that fits already.
local function put(label: TextLabel, text: string, size: number, room: number)
	local fit = size
	while fit > Kit.MIN_TEXT and not holds(text, fit, room) do
		fit = math.max(Kit.MIN_TEXT, fit - 1)
	end
	Kit.shrinkToFit(label, fit)
	label.Text = text
end

-- White words with a dark outline for a box of a set size (`put` writes them).
local function outlined(name: string, parent: Instance): TextLabel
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

-- Light rays from the prize's middle, `x`, `y` in the card.
local function rays(card: Frame, room: Room, x: number, y: number, faint: boolean)
	local clip = frame("Rays", card)
	clip.Position = UDim2.fromOffset(CLIP, CLIP)
	clip.Size = UDim2.new(1, -2 * CLIP, 1, -2 * CLIP)
	clip.ClipsDescendants = true
	local reach = 2 * math.ceil(math.sqrt(room.width ^ 2 + room.tall ^ 2))
	for index = 1, BARS do
		local bar = frame("Ray", clip)
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromOffset(x - CLIP, y - CLIP)
		bar.Size = UDim2.fromOffset(reach, math.floor(room.tall * 0.13))
		bar.Rotation = (index - 1) * 180 / BARS + 10
		bar.BackgroundTransparency = if faint then 0.88 else 0.78
		bar.BackgroundColor3 = Kit.WHITE
	end
end

-- Day 7's neon lines, blue through gold to pink across the card.
local function grid(card: Frame, room: Room, faint: boolean)
	local clip = frame("Grid", card)
	clip.Position = UDim2.fromOffset(CLIP, CLIP)
	clip.Size = UDim2.new(1, -2 * CLIP, 1, -2 * CLIP)
	clip.ClipsDescendants = true
	local wide, tall = room.width - 2 * CLIP, room.tall - 2 * CLIP
	local step = tall / 4
	local function line(name: string): Frame
		local made = frame(name, clip)
		made.BackgroundTransparency = if faint then 0.8 else 0.35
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

local function round(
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
	Kit.corner(disc, UDim.new(0.5, 0))
	return disc
end

-- The prize, `side` px square with its middle at `x`, `y`: on a soft glow, how many on its corner, coins beside it. The
-- foot reaches `lift` px over its bottom.
local function prize(
	card: Frame,
	tile: CheckinViewRules.Tile,
	side: number,
	x: number,
	y: number,
	lift: number
)
	local pic = frame("Pic", card)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromOffset(x, y)
	pic.Size = UDim2.fromOffset(side, side)
	pic.ZIndex = 2
	round(
		"Glow",
		pic,
		0.92,
		if tile.last then Kit.GOLD else Kit.WHITE,
		if tile.got then 0.75 else 0.55
	).ZIndex =
		0
	local art = frame("Art", pic)
	art.Size = UDim2.fromScale(1, 1)
	Icons.draw(tile.icon, art, tile.got)
	if tile.coinsToo then
		local coins = frame("Coins", pic)
		coins.AnchorPoint = Vector2.new(0.5, 1)
		coins.Position = UDim2.fromScale(1.12, 1)
		coins.Size = UDim2.fromScale(0.56, 0.56)
		coins.ZIndex = 3
		Icons.draw("Coins", coins, tile.got)
	end
	if tile.cosmeticToo then
		-- (cosmeticCrates) the crate that comes on top: over the coins, or at the foot where the count is not
		local crate = frame("CosmeticCrate", pic)
		local size = 0.5
		if tile.coinsToo then
			crate.AnchorPoint = Vector2.new(0.5, 0)
			crate.Position = UDim2.fromScale(1.12, -0.04)
		else
			-- off the prize as far as the card has room at its left, and a little smaller, so the prize stays in sight
			local room = math.max(0, x - side / 2 - 6)
			crate.AnchorPoint = Vector2.new(0, 1)
			crate.Position = UDim2.new(0, -math.min(room, math.floor(side * 0.25)), 1, -lift)
			size = 0.42
		end
		crate.Size = UDim2.fromScale(size, size)
		crate.ZIndex = 3
		Icons.draw(tile.cosmeticToo, crate, tile.got)
	end
	if tile.count then
		local size = math.max(19, math.floor(side * 0.2))
		local count = Kit.outlined("Count", pic)
		count.AnchorPoint = Vector2.new(1, 1)
		count.Position = UDim2.new(1, 0, 1, -math.floor(side * 0.04) - lift)
		count.Text = tile.count
		count.TextSize = Kit.keepText(size)
		Kit.keepSmall(count, size)
		count.TextTransparency = if tile.got then 0.3 else 0
		count.ZIndex = 4
	end
end

-- The first of `choices` that fits `room` px, else the last.
local function choose(choices: { string }, size: number, room: number): string
	for _, text in choices do
		if fits(text, size, room) then
			return text
		end
	end
	return choices[#choices]
end

function DailyCards.say(clock: Clock, seconds: number?)
	local left = CheckinViewRules.timeLeft(seconds)
	local text = if left
		then choose({ `Tomorrow {left}`, left }, clock.size, clock.room)
		else choose({ "Tomorrow", "Next" }, clock.size, clock.room)
	if clock.label.Text ~= text then
		put(clock.label, text, clock.size, clock.room)
	end
end

-- The plate at the card's foot, `x` to `x + wide`, wholly inside the card.
local function foot(
	card: Frame,
	tile: CheckinViewRules.Tile,
	room: Room,
	x: number,
	wide: number,
	at: Vector2 -- the prize's middle
): Clock?
	local kind = CheckinViewRules.foot(tile, room.nextDay)
	local plate = frame("FootPlate", card)
	plate.Position = UDim2.new(0, x, 1, -(PAD + room.footTall))
	plate.Size = UDim2.fromOffset(wide, room.footTall)
	plate.BackgroundTransparency = 0
	plate.ZIndex = 3
	Kit.corner(plate, UDim.new(0, 12))
	local pic = math.floor(room.footTall * 0.72)
	local picture: string? = nil
	if kind == "claimed" then
		picture = if fits("Claimed", room.foot, wide - pic - 16) then "Check" else nil
		if picture == nil then
			-- no room beside the word on the smallest phone: the tick stands on the faded prize
			local over = frame("Tick", card)
			over.AnchorPoint = Vector2.new(0.5, 0.5)
			over.Position = UDim2.fromOffset(at.X, at.Y)
			over.Size = UDim2.fromOffset(40, 40)
			over.ZIndex = 4
			round("Badge", over, 1, Kit.WHITE, 0).ZIndex = 0
			Icons.draw("Check", over)
		end
	elseif kind == "next" then
		picture = if fits("23h 59m", room.foot, wide - pic - 16) then "Clock" else nil
	end
	local from = if picture then pic + 10 else EDGE
	local words: TextLabel
	if kind == "next" then
		-- a white plate with ink words: news, not a button
		plate.BackgroundColor3 = Kit.WHITE
		words = Instance.new("TextLabel")
		words.Name = "Words"
		words.BackgroundTransparency = 1
		words.Font = Kit.FONT
		words.TextColor3 = Kit.INK
		words.ZIndex = 4
		words.Parent = plate
	else
		words = outlined("Words", plate)
		local text: string
		if kind == "claim" then
			plate.Name = "ClaimPill"
			shade(plate, GREEN_TOP, GREEN_BOTTOM)
			local rim = Kit.stroke(plate, 3)
			rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			text = CheckinViewRules.BIG_CLAIM
		elseif kind == "claimed" then
			plate.BackgroundColor3 = CLAIMED
			text = "Claimed"
		else
			plate.BackgroundColor3 = Kit.INK
			text = `Day {tile.day}`
		end
		put(words, text, room.foot, wide - from - EDGE)
	end
	words.Position = UDim2.fromOffset(from, 0)
	words.Size = UDim2.new(1, -from - EDGE, 1, 0)
	if picture then
		local box = frame("Pic", plate)
		box.AnchorPoint = Vector2.new(0, 0.5)
		box.Position = UDim2.new(0, 6, 0.5, 0)
		box.Size = UDim2.fromOffset(pic, pic)
		box.ZIndex = 4
		if kind == "claimed" then
			round("Badge", box, 1, Kit.WHITE, 0).ZIndex = 0 -- a green tick needs a white badge on green
		end
		local art = frame("Art", box)
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromScale(0.86, 0.86)
		Icons.draw(picture, art)
	end
	if kind == "next" then
		local clock = { label = words, room = wide - from - EDGE, size = room.foot }
		DailyCards.say(clock, room.left)
		return clock
	end
	return nil
end

function DailyCards.draw(tile: CheckinViewRules.Tile, parent: Frame, room: Room): Clock?
	local width, tall = room.width, room.tall
	local look = LOOKS[tile.day] or LOOKS[1]
	local top, bottom, rim = look[1], look[2], look[3]
	if tile.got then
		top, bottom, rim =
			top:Lerp(GOT, GOT_SHARE), bottom:Lerp(GOT, GOT_SHARE), rim:Lerp(GOT, GOT_SHARE)
	end
	local card = frame(`Day{tile.day}`, parent)
	card.LayoutOrder = tile.day
	card.Size = UDim2.fromOffset(width, tall)
	shade(card, top, bottom)
	Kit.corner(card, UDim.new(0, CORNER))
	local edge = Kit.stroke(card, if tile.today then 6 elseif tile.last then 4 else 3)
	edge.Color = if tile.today then TODAY_RIM else rim

	-- where the prize stands and the words go
	local beside = width >= tall * WIDE
	local side, x, y = 0, 0, 0
	local wordsX, wordsW = PAD, width - 2 * PAD
	local nameH, lineH = math.ceil(room.name * 1.25), math.ceil(room.line * 1.3)
	local second = true
	if beside then
		side = math.floor(math.min(tall - 2 * PAD, width * (if tile.last then 0.4 else 0.46)))
		if not tile.last then
			-- the smallest phone: the picture gives way to a whole "Claimed" beside it
			local words = needs("Claimed", room.foot) + 2 * EDGE
			side = math.floor(math.min(side, width - 2 * PAD - 4 - words))
		end
		x, y = PAD + side / 2, tall / 2
		wordsX = PAD + side + 4
		if tile.coinsToo then
			wordsX += math.floor(side * 0.36)
		end
		wordsW = width - PAD - wordsX
	else
		local from = PAD - 2 + nameH
		local to = tall - PAD - room.footTall + TUCK
		if to - from - lineH < tall * PIC_LEAST then
			second = false
		else
			from += lineH
		end
		side = math.floor(math.min(width - 2 * PAD, to - from))
		x, y = width / 2, (from + to) / 2
	end

	if tile.last then
		grid(card, room, tile.got)
	else
		rays(card, room, x, y, tile.got)
	end

	if tile.today and room.onClaim then
		-- the tap: all of today's card, under its words and picture (which take no taps) and under the odds badge
		local tap = Instance.new("TextButton")
		tap.Name = "Claim"
		tap.BackgroundTransparency = 1
		tap.AutoButtonColor = false
		tap.Text = ""
		tap.Size = UDim2.fromScale(1, 1)
		tap:SetAttribute("Says", "Claim today's gift")
		tap.Parent = card
		local onClaim = room.onClaim
		tap.Activated:Connect(function()
			onClaim()
		end)
	end

	prize(card, tile, side, x, y, if beside then 0 else TUCK)

	local free = tall - 2 * PAD - room.footTall -- the room over the foot
	local lines = nameH + (if second then lineH else 0)
	local nameY = if beside then PAD + math.max(0, math.floor((free - lines) / 2)) else PAD - 2
	local name = outlined("What", card)
	name.Position = UDim2.fromOffset(wordsX, nameY)
	name.Size = UDim2.fromOffset(wordsW, nameH)
	-- day 7's bigger name may shrink some way before its short form is used
	local least = if tile.last then room.name * 0.7 else room.name
	local names = { tile.full, tile.name }
	if tile.last then
		table.insert(names, 2, (string.gsub(tile.full, " pet$", ""))) -- "Legendary King" before "Legendary"
	end
	put(name, choose(names, least, wordsW), room.name, wordsW)
	local says = if tile.coinsToo then `+{tile.coinsToo} coins` else tile.doesShort
	if second and not string.find(name.Text, says, 1, true) then
		local line = outlined("Does", card)
		line.Position = UDim2.fromOffset(wordsX, nameY + nameH)
		line.Size = UDim2.fromOffset(wordsW, lineH)
		put(
			line,
			choose({ says, CheckinViewRules.doesTiny(says) }, room.line, wordsW),
			room.line,
			wordsW
		)
	end

	local kind, onChances = tile.crate, room.onChances
	if kind and onChances then
		-- the odds on every crate day, one tap away: at the right of a stacked card, on the picture's top left corner
		-- of a wide one, the whole tap inside the card
		local hit = OddsBadge.attach(card, 72, "See the chances in the crate")
		if LiveFlags.isOn(OddsBadge.SOFT_FLAG) then
			OddsBadge.soften(hit)
		end
		local half = hit.Size.X.Offset / 2
		hit.ZIndex = 6
		local badge = hit:FindFirstChild("Badge")
		if badge and badge:IsA("TextLabel") then
			Kit.keepSmall(badge :: TextLabel, (badge :: TextLabel).TextSize) -- the sign stays in its round with bigger player text
		end
		if beside and badge and badge:IsA("GuiObject") then
			-- small in the card's corner, clear of the prize; its tap reaches further in
			local mark = badge :: GuiObject
			mark.AnchorPoint = Vector2.zero
			mark.Position = UDim2.fromOffset(5, 5)
		end
		hit.Position = if beside
			then UDim2.fromOffset(half, half)
			else UDim2.fromOffset(width - half, nameY + nameH + half)
		hit.Activated:Connect(function()
			onChances(kind)
		end)
	end

	local footW = if beside then wordsW else width - 2 * PAD
	return foot(card, tile, room, if beside then wordsX else PAD, footW, Vector2.new(x, y))
end

return DailyCards
