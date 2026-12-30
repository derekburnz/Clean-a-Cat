--!strict
-- PlayGiftBright: the Gifts page's cards and strip in the look of the Daily page beside it (issue 5166, switch
-- giftBright). Derek, 2026-12-29: "daily rewards menu looks clean update how the timed gifts menu looks". Each gift is
-- a card in its own strong colour with light rays behind a big prize, what it gives in white, and a plate at the foot:
-- Claimed, Claim, Ready, the countdown on the next one, or the minute of play a later one opens at. The last gift is
-- on the dark neon grid. The strip on top wears the colours of the gift it counts down to.
--
--   PlayGiftBright.draw(button, view, room) -> clock?   draws a card in its button, again only when it changed
--   PlayGiftBright.say(clock, seconds)                  writes the countdown (the next gift's card, each second)
--   PlayGiftBright.strip(strip, index, last, done, area)   the strip's colours, behind its parts
--   PlayGiftBright.plain(strip)                         takes them away again
--
-- It only draws. UI/PlayGiftBoard places the cards and hears the taps; UI/BrightCard has the shared look.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local PlayGiftBoardRules = require(Shared:WaitForChild("PlayGiftBoardRules"))
local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))

local BrightCard = require(script.Parent:WaitForChild("BrightCard"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local PlayGiftBright = {}

local PAD, TUCK = BrightCard.PAD, BrightCard.TUCK
local PAINT = "Paint"
local DRAWN = "BrightDrawn" -- attribute: what a card or the strip was last drawn from
local STRIP_CORNER = 18 -- the strip's own (UI/PlayGiftBoard)
local GREY_SHARE = 0.8 -- how far to grey the cards go under "Come back tomorrow"

export type Room = {
	width: number,
	tall: number,
	name: number, -- text sizes in design px
	line: number,
	foot: number,
	footTall: number,
	rim: number,
	claimRim: number,
	grey: boolean, -- every gift is taken and the banner is over them
}
export type Clock = { label: TextLabel, room: number, size: number }
export type Area = { width: number, tall: number, x: number, y: number, side: number }

local function fade(taken: boolean, grey: boolean): number
	return if grey then GREY_SHARE elseif taken then BrightCard.GOT_SHARE else 0
end

function PlayGiftBright.say(clock: Clock, seconds: number)
	local text = PlayGiftRules.clock(seconds)
	if clock.label.Text ~= text then
		BrightCard.put(clock.label, text, clock.size, clock.room)
	end
end

-- The gift's words in a box `room` wide from `x`, `y`: on one line, or how many over what they are.
local function words(
	button: GuiObject,
	index: number,
	room: Room,
	x: number,
	y: number,
	wide: number,
	twoLines: boolean
)
	local says = PlayGiftBoardRules.words(index)
	local nameH = math.ceil(room.name * 1.25)
	local name = BrightCard.outlined("What", button)
	name.Position = UDim2.fromOffset(x, y)
	name.Size = UDim2.fromOffset(wide, nameH)
	if not twoLines then
		-- a word more, a little smaller, before a bare number
		BrightCard.put(name, BrightCard.choose(says.title, room.line, wide), room.name, wide)
		return
	end
	local amount = BrightCard.choose(says.amount, room.line, wide)
	BrightCard.put(name, amount, room.name, wide)
	local thing = BrightCard.choose(says.thing, room.line, wide)
	if thing ~= amount then
		local line = BrightCard.outlined("Does", button)
		line.Position = UDim2.fromOffset(x, y + nameH)
		line.Size = UDim2.fromOffset(wide, math.ceil(room.line * 1.3))
		BrightCard.put(line, thing, room.line, wide)
	end
end

local function build(button: TextButton, view: PlayGiftBoardRules.CardView, room: Room): Clock?
	local index, state = view.index, view.state
	local steps = PlayGiftRules.steps()
	local last, taken = index == #steps, state == "taken"
	local width, tall = room.width, room.tall

	-- a wide, low card (a phone's) has its picture at the left, a tall one under its name
	local beside = width >= tall * BrightCard.WIDE
	local nameH = math.ceil(room.name * 1.25)
	local side, x, y
	local wordsX, wordsW = PAD, width - 2 * PAD
	if beside then
		side = math.floor(math.min(tall - 2 * PAD, width * 0.46))
		x, y = PAD + side / 2, tall / 2
		wordsX = PAD + side + 4
		wordsW = width - PAD - wordsX
	else
		local from, to = PAD - 2 + nameH, tall - PAD - room.footTall + TUCK
		side = math.floor(math.min(width - 2 * PAD, to - from))
		x, y = width / 2, (from + to) / 2
	end

	local look = BrightCard.look(index, last, fade(taken, room.grey))
	local waits = state == "claim" or state == "ready"
	if waits then
		look[3] = BrightCard.TODAY_RIM
	end
	BrightCard.paint(button, look, {
		width = width,
		tall = tall,
		x = x,
		y = y,
		rim = if waits then room.claimRim else room.rim,
		grid = last,
		faint = taken,
	})

	local pic = BrightCard.frame("Pic", button)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromOffset(x, y)
	pic.Size = UDim2.fromOffset(side, side)
	pic.ZIndex = 2
	BrightCard.glow(pic, last, taken)
	local art = BrightCard.frame("Art", pic)
	art.Size = UDim2.fromScale(1, 1)
	Icons.draw(CheckinViewRules.icon(steps[index].reward), art, taken)

	if beside then
		local lines = nameH + math.ceil(room.line * 1.3)
		local free = tall - 2 * PAD - room.footTall
		local top = PAD + math.max(0, math.floor((free - lines) / 2))
		words(button, index, room, wordsX, top, wordsW, true)
	else
		words(button, index, room, wordsX, PAD - 2, wordsW, false)
	end

	local box = {
		x = wordsX,
		y = UDim.new(1, -(PAD + room.footTall)),
		wide = wordsW,
		tall = room.footTall,
		size = room.foot,
		measure = if state == "next" then "00:00" elseif taken then "Claimed" else nil,
	}
	if state == "next" then
		local label, space = BrightCard.plate(button, "clock", "", box)
		return { label = label, room = space, size = room.foot }
	elseif taken then
		-- the smallest phone's plate is too narrow for the word: a tick alone, and none on the prize then
		local fits = BrightCard.fits("Claimed", room.foot, wordsW - 2 * BrightCard.EDGE)
		local _, _, ticked =
			BrightCard.plate(button, "claimed", if fits then "Claimed" else "", box)
		if not fits then
			local mid = tall - PAD - room.footTall / 2
			BrightCard.tick(button, wordsX + wordsW / 2, mid, room.footTall - 6)
		elseif not ticked then
			BrightCard.tick(button, x, y, math.min(40, math.floor(side * 0.6)))
		end
	elseif state == "claim" then
		BrightCard.plate(button, "claim", "Claim", box)
	elseif state == "ready" then
		BrightCard.plate(button, "ready", "Ready", box)
	else
		BrightCard.plate(button, "plain", PlayGiftRules.minutesText(index), box)
	end
	return nil
end

-- Draws `view` in `button`, and nothing when it stands there already. `clock` is what the last draw returned.
function PlayGiftBright.draw(
	button: TextButton,
	view: PlayGiftBoardRules.CardView,
	room: Room,
	clock: Clock?
): Clock?
	local now = table.concat({
		`{view.index} {view.state} {room.width} {room.tall} {room.name} {room.line} {room.foot}`,
		`{room.footTall} {room.rim} {room.claimRim} {tostring(room.grey)}`,
		`{(Kit.screenScale())} {Kit.drawnSize(room.foot)} {Kit.floorSize()}`,
	}, " ")
	local made = clock
	if button:GetAttribute(DRAWN) ~= now then
		button:SetAttribute(DRAWN, now)
		button:ClearAllChildren()
		made = build(button, view, room)
	end
	if made then
		PlayGiftBright.say(made, view.left)
	end
	return made
end

function PlayGiftBright.plain(strip: Frame)
	strip:SetAttribute(DRAWN, nil)
	local old = strip:FindFirstChild(PAINT)
	if old then
		old:Destroy()
	end
end

function PlayGiftBright.strip(strip: Frame, index: number, last: boolean, done: boolean, area: Area)
	local now = `{index} {done} {area.width} {area.tall} {area.x} {area.y} {area.side}`
	if strip:GetAttribute(DRAWN) == now then
		return
	end
	PlayGiftBright.plain(strip)
	strip:SetAttribute(DRAWN, now)
	local paint = BrightCard.frame(PAINT, strip)
	paint.Size = UDim2.fromScale(1, 1)
	paint.ZIndex = strip.ZIndex
	BrightCard.paint(paint, BrightCard.look(index, last, fade(done, false)), {
		width = area.width,
		tall = area.tall,
		x = area.x,
		y = area.y,
		rim = 3,
		grid = last,
		faint = done,
		corner = STRIP_CORNER,
	})
	local behind = BrightCard.frame("PicBack", paint)
	behind.AnchorPoint = Vector2.new(0.5, 0.5)
	behind.Position = UDim2.fromOffset(area.x, area.y)
	behind.Size = UDim2.fromOffset(area.side, area.side)
	BrightCard.glow(behind, last, done)
end

return PlayGiftBright
