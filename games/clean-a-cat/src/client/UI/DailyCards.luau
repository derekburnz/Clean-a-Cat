--!strict
-- DailyCards: one day's card on the Daily page behind the switch dailyCards (issue 4749), after Derek's picture: a
-- bright card in the day's own colour with light rays behind a big prize, the prize's name on top in white with a dark
-- outline, and a plate at the foot, always inside the card. Day 7 is two cards wide on a dark neon grid. The colours,
-- rays and plates are UI/BrightCard's, shared with the Gifts page.
--
--   DailyCards.draw(tile, parent, room)   draws the card; returns the words that hold the time left, on the next day's
--   DailyCards.say(clock, seconds)        writes the time left into them (only when it changed)
--
-- The foot says Claimed, Claim, the time left or "Day N". Only today's looks like a button; the whole card is its tap.
-- A card as wide as it is tall or less stacks name, picture, foot; a wider, lower one (a phone's, and day 7) has the
-- picture at its left and the words at its right. Nothing moves. UI/CheckinCard places the cards and hears the claim.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BrightCard = require(script.Parent:WaitForChild("BrightCard"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local OddsBadge = require(script.Parent:WaitForChild("OddsBadge"))

local DailyCards = {}

local PAD, EDGE, TUCK = BrightCard.PAD, BrightCard.EDGE, BrightCard.TUCK
local PIC_LEAST = 0.55 -- the second line goes when the picture would be a smaller share of the card's height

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

local frame, outlined = BrightCard.frame, BrightCard.outlined
local put, choose, needs = BrightCard.put, BrightCard.choose, BrightCard.needs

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
	BrightCard.glow(pic, tile.last, tile.got)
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
	local box = {
		x = x,
		y = UDim.new(1, -(PAD + room.footTall)),
		wide = wide,
		tall = room.footTall,
		size = room.foot,
		measure = if kind == "next" then "23h 59m" else nil,
	}
	if kind == "next" then
		local words, space = BrightCard.plate(card, "clock", "", box)
		local clock = { label = words, room = space, size = room.foot }
		DailyCards.say(clock, room.left)
		return clock
	elseif kind == "claimed" then
		local _, _, ticked = BrightCard.plate(card, "claimed", "Claimed", box)
		if not ticked then
			-- no room beside the word on the smallest phone: the tick stands on the faded prize
			BrightCard.tick(card, at.X, at.Y, 40)
		end
	elseif kind == "claim" then
		BrightCard.plate(card, "claim", CheckinViewRules.BIG_CLAIM, box)
	else
		BrightCard.plate(card, "plain", `Day {tile.day}`, box)
	end
	return nil
end

function DailyCards.draw(tile: CheckinViewRules.Tile, parent: Frame, room: Room): Clock?
	local width, tall = room.width, room.tall
	local card = frame(`Day{tile.day}`, parent)
	card.LayoutOrder = tile.day
	card.Size = UDim2.fromOffset(width, tall)
	-- where the prize stands and the words go
	local beside = width >= tall * BrightCard.WIDE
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

	local look = BrightCard.look(tile.day, tile.last, if tile.got then BrightCard.GOT_SHARE else 0)
	if tile.today then
		look[3] = BrightCard.TODAY_RIM
	end
	BrightCard.paint(card, look, {
		width = width,
		tall = tall,
		x = x,
		y = y,
		rim = if tile.today then 6 elseif tile.last then 4 else 3,
		grid = tile.last,
		faint = tile.got,
	})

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
