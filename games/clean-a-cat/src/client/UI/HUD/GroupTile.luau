--!strict
-- GroupTile: the "join our group" tile in the Starter Pack's spot (GroupAskRules, issue 4507, switch groupAsk). A
-- white card with the two things a join gives (the pet crate, 2x coins for 15 minutes), a green "Join group" and a red
-- X. On a tall screen it stands at the right edge under the coins and the goal card, where the pack's ad stands
-- (HUD/StarterAd); on a phone it stands with the offer tiles (HUD/OfferStack), clear of the jump button. While it is
-- wanted the pack's ad and tile stay away, and StarterAd says when the spot may show (never in a wash, under a window
-- or beside Suds's card). Nothing here opens anything or fires a remote.
-- With the switch offerBeside (issue 4579) it stands left of the 2x money button on a phone and a tablet
-- (HUD/OfferStack); on a phone in a small form, the two gifts one under the other, where the whole card but the X is the
-- Join button.
-- With the switch groupGift (issue 4748) the white card is gone: the FREE gift (HUD/GroupGiftTile) stands in the same
-- places instead, and its tap opens the reward card (UI/GroupGiftCard) in place of Roblox's prompt.
--   GroupTile.build(root)      the card, hidden
--   GroupTile.set(view)        what to show, or nil for no tile
--   GroupTile.on(handlers)     seen(): it came on screen; join() and no(): its two buttons; open(): the FREE gift
--   GroupTile.wanted()         whether it has the spot
--   GroupTile.setRoom(on)      whether the spot may show now
--   GroupTile.box()            its card while it is on screen, else nil
--   GroupTile.onChanged(fn)    fn() when wanted() changes
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local FreeRewardRules = require(Shared:WaitForChild("FreeRewardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OfferBesideRules = require(Shared:WaitForChild("OfferBesideRules"))

local Arrive = require(script.Parent.Parent.Parent:WaitForChild("Effects"):WaitForChild("Arrive"))
local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local GroupGiftTile = require(script.Parent:WaitForChild("GroupGiftTile"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent.Parent:WaitForChild("Motion"))
local OfferStack = require(script.Parent:WaitForChild("OfferStack"))
local QuestTracker = require(script.Parent:WaitForChild("QuestTracker"))
local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))

local GroupTile = {}

-- crates: how many a join gives (GroupCratesRules); gift: (groupGift) the FREE gift in place of the card
export type View = { boost: boolean, crates: number?, gift: boolean? }
export type Handlers = { seen: () -> (), join: () -> (), no: () -> (), open: (() -> ())? }

local EDGE, TOP = 22, 108 -- design px: the pack's ad's own place (StarterAd)
local BOTTOM_TOUCH, BOTTOM = 120, 16 -- design px kept clear above the bottom edge, with the jump button and without
local TAP = 46 -- real px: the least tap either way
local PAD = 10
local WORDS = 19 -- design px: the smallest words
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("6BDD5B"), Color3.fromHex("2FA344")
local RED = Color3.fromHex("E0475B")

type Sizes = { width: number, title: number, picture: number }
local FULL: Sizes = { width = 212, title = 30, picture = 64 }
local SHORT: Sizes = { width = 224, title = 0, picture = 50 }

-- (offerBeside, issue 4579) the phone's form beside the 2x money button, design px
local TINY = table.freeze({
	width = 136,
	pad = 6,
	column = 78, -- the gifts' column, left of the X
	picture = 36, -- its word is right under it: on it, it hid the coin's "x2"
	join = 38, -- the green part; the tap is the whole card
	words = 19,
	dot = 30,
	out = 5, -- the X's tap reaches this far past the card's right edge
})

type Piece = { box: Frame, picture: Frame, word: TextLabel }
type Parts = {
	root: GuiObject,
	card: Frame,
	scale: UIScale,
	title: TextLabel,
	pieces: { Piece },
	join: TextButton,
	face: Frame, -- the green part of the Join button
	friends: Frame, -- its picture, in the usual form
	says: TextLabel,
	close: TextButton,
	dot: Frame,
}

local parts: Parts? = nil
local giftTile: GroupGiftTile.Tile? = nil -- (groupGift)
local view: View? = nil
local room = false
local arrived = false
local handlers: Handlers? = nil
local listeners: { () -> () } = {}

local function word(name: string, parent: Instance, size: number, colour: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = colour
	label.TextSize = size
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function tapSize(least: number, scale: number): number
	return math.max(least, math.ceil(TAP / scale))
end

local function besideOn(short: boolean): boolean
	return OfferBesideRules.on(LiveFlags.isOn, short, UserInputService.TouchEnabled)
end

-- Lays the card out in its usual form (FULL or SHORT); returns its height.
local function layUsual(p: Parts, s: Sizes, scale: number, short: boolean): number
	local close = tapSize(40, scale)
	local join = tapSize(46, scale)
	local y = PAD
	p.title.Visible = s.title > 0
	p.title.Position = UDim2.fromOffset(PAD, y)
	p.title.Size = UDim2.fromOffset(s.width - PAD - close, s.title)
	y += s.title
	-- on a phone the pictures share their line with the X
	local across = s.width - PAD * 2 - (if short then close - PAD else 0)
	for index, piece in p.pieces do
		piece.box.Parent = p.card
		piece.box.Position = UDim2.fromOffset(PAD + (index - 1) * across / #p.pieces, y)
		piece.box.Size = UDim2.fromOffset(across / #p.pieces, s.picture + WORDS + 3)
		piece.picture.Size = UDim2.fromOffset(s.picture, s.picture)
		piece.word.Size = UDim2.new(1, 0, 0, WORDS + 3)
		Kit.keepSmall(piece.word, WORDS) -- (bigTextTrue, issue 4512) the two stand side by side
	end
	y += s.picture + WORDS + 3 + 6
	p.join.Position = UDim2.fromOffset(PAD, y)
	p.join.Size = UDim2.fromOffset(s.width - PAD * 2, join)
	p.face.Position = UDim2.fromOffset(0, 0)
	p.face.Size = UDim2.fromScale(1, 1)
	p.friends.Visible = true
	p.says.TextSize = 24
	p.says.Position = UDim2.fromOffset(42, 0)
	p.says.Size = UDim2.new(1, -48, 1, 0)
	y += join + PAD
	p.close.Position = UDim2.fromScale(1, 0)
	p.dot.Position = UDim2.new(1, -8, 0, 8)
	p.close.Size = UDim2.fromOffset(close, close)
	p.card.Size = UDim2.fromOffset(s.width, y)
	return y
end

-- (offerBeside) Lays the card out in the TINY form; returns its height.
local function layTiny(p: Parts, scale: number): number
	local t = TINY
	p.title.Visible = false
	local y = t.pad
	for _, piece in p.pieces do
		piece.box.Parent = p.join
		piece.box.Position = UDim2.fromOffset(t.pad, y)
		piece.box.Size = UDim2.fromOffset(t.column, t.picture + t.words)
		piece.picture.Size = UDim2.fromOffset(t.picture, t.picture)
		Kit.keepSmall(piece.word, t.words) -- (bigTextTrue) no room to grow, as the Join's words
		piece.word.Size = UDim2.new(1, 0, 0, t.words)
		y += t.picture + t.words
	end
	y += 3
	local height = y + t.join + t.pad
	p.join.Position = UDim2.fromOffset(0, 0)
	p.join.Size = UDim2.fromOffset(t.width, height)
	p.face.Position = UDim2.fromOffset(t.pad, y)
	p.face.Size = UDim2.fromOffset(t.width - t.pad * 2, t.join)
	p.friends.Visible = false -- the gifts' pictures are inside the button here
	p.says.TextSize = t.words
	Kit.keepSmall(p.says, t.words)
	p.says.Position = UDim2.fromOffset(0, 0)
	p.says.Size = UDim2.fromScale(1, 1)
	local close = tapSize(40, scale)
	p.close.Position = UDim2.new(1, t.out, 0, -t.out)
	p.close.Size = UDim2.fromOffset(close, close)
	p.dot.Position = UDim2.new(1, -t.out - 5, 0, t.out + 5)
	p.card.Size = UDim2.fromOffset(t.width, height)
	return height
end

-- Puts `card` in its place: with the offer tiles, or at the right edge under the goal card; `high` is its height.
local function place(root: GuiObject, card: Frame, own: UIScale, high: number, stacked: boolean)
	local scale = Kit.screenScale()
	local stack = OfferStack.holder()
	if stacked and stack then
		own.Scale = 1 -- the stack carries the screen's scale
		card.Parent = stack
		OfferStack.place()
		return
	end
	own.Scale = scale
	card.Parent = root
	local top, right = TOP + QuestTracker.reserved(), EDGE
	local clear = if UserInputService.TouchEnabled then BOTTOM_TOUCH else BOTTOM
	if (top + high + clear) * scale > root.AbsoluteSize.Y then
		top, right = TOP, EDGE + QuestTracker.span() -- no room under the goal card: beside it, as the ad
	end
	card.Position = UDim2.new(1, -right * scale, 0, top * scale)
end

local function arrive(button: GuiButton)
	if arrived then
		return
	end
	arrived = true
	Arrive.play(button)
	if handlers then
		handlers.seen()
	end
end

local function redraw()
	local p, g = parts, giftTile
	if p == nil or g == nil then
		return
	end
	local shown = view ~= nil and room
	local scale, short = Kit.screenScale()
	local beside = besideOn(short)
	local stacked = short or beside
	OfferStack.guest(shown and stacked)
	local v = view
	local gift = v ~= nil and v.gift == true
	p.card.Visible = shown and not gift
	g.card.Visible = shown and gift
	if not shown or v == nil then
		return
	end
	if gift then
		place(p.root, g.card, g.scale, GroupGiftTile.lay(g, scale, beside and short), stacked)
		arrive(g.tap)
		return
	end
	local y = if beside and short
		then layTiny(p, scale)
		else layUsual(p, if short then SHORT else FULL, scale, short)

	local crates = v.crates or 1
	p.pieces[1].word.Text = if crates > 1
		then `{crates} crates`
		elseif short then "Crate"
		else "Pet crate"
	Icons.draw(if v.boost then "Boost2x" else "Coins", p.pieces[2].picture)
	p.pieces[2].word.Text = if v.boost then "15 min" else `+{FreeRewardRules.LIKE_COINS}`

	place(p.root, p.card, p.scale, y, stacked)
	arrive(p.join)
end

function GroupTile.set(new: View?)
	local was = view ~= nil
	view = new
	if was ~= (new ~= nil) then
		for _, fn in listeners do
			fn()
		end
	end
	redraw()
end

function GroupTile.wanted(): boolean
	return view ~= nil
end

function GroupTile.setRoom(on: boolean)
	if room ~= on then
		room = on
		redraw()
	end
end

function GroupTile.box(): GuiObject?
	local p, g = parts, giftTile
	if g and g.card.Visible then
		return g.card
	end
	return if p and p.card.Visible then p.card else nil
end

function GroupTile.on(new: Handlers)
	handlers = new
end

function GroupTile.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

function GroupTile.build(root: GuiObject)
	local card = Instance.new("Frame")
	card.Name = "GroupTile"
	card.AnchorPoint = Vector2.new(1, 0)
	card.BackgroundColor3 = Kit.WHITE
	card.LayoutOrder = 9 -- the corner, where the pack's own tile stands
	card.Visible = false
	Kit.corner(card, UDim.new(0, 18))
	Kit.stroke(card, 4)
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = card
	TextRoom.hold(card, true) -- (bigTextTrue, issue 4512) as the offers: grown words hid its picture

	local title = word("Title", card, 25, Kit.INK)
	title.Text = "Free gift!"
	title.TextXAlignment = Enum.TextXAlignment.Left

	local pieces: { Piece } = {}
	for index = 1, 2 do
		local box = Instance.new("Frame")
		box.Name = `Gift{index}`
		box.BackgroundTransparency = 1
		local picture = Instance.new("Frame")
		picture.Name = "Picture"
		picture.BackgroundTransparency = 1
		picture.AnchorPoint = Vector2.new(0.5, 0)
		picture.Position = UDim2.fromScale(0.5, 0)
		picture.Parent = box
		local under = word("Word", box, WORDS, Kit.INK)
		under.AnchorPoint = Vector2.new(0, 1)
		under.Position = UDim2.fromScale(0, 1)
		box.Parent = card
		pieces[index] = { box = box, picture = picture, word = under }
	end
	-- (crateNow, issue 4617) the join gives the gift crate, so it shows that one
	Icons.draw(
		if CrateRules.drawn(CrateRules.PLAIN_ICON) ~= CrateRules.PLAIN_ICON
			then CrateRules.icon(CrateRules.GIFT_KIND)
			else CrateRules.PLAIN_ICON,
		pieces[1].picture
	)

	local join = Instance.new("TextButton")
	join.Name = "Join"
	join.Text = ""
	join.AutoButtonColor = false
	join.BackgroundTransparency = 1
	join:SetAttribute("Says", "Join our group for a free gift")
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.BackgroundColor3 = Kit.WHITE
	Kit.corner(face, UDim.new(0, 14))
	Kit.stroke(face, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
	tint.Parent = face
	face.Parent = join
	local friends = Instance.new("Frame")
	friends.Name = "Friends"
	friends.BackgroundTransparency = 1
	friends.AnchorPoint = Vector2.new(0, 0.5)
	friends.Position = UDim2.new(0, 8, 0.5, 0)
	friends.Size = UDim2.fromOffset(34, 34)
	friends.Parent = face
	Icons.draw("Friends", friends)
	local says = Kit.outlined("Word", face)
	says.Text = "Join group"
	says.TextXAlignment = Enum.TextXAlignment.Center
	join.Parent = card
	Motion.press(join)

	local close = Instance.new("TextButton")
	close.Name = "No"
	close.Text = ""
	close.AutoButtonColor = false
	close.BackgroundTransparency = 1
	close.AnchorPoint = Vector2.new(1, 0)
	close:SetAttribute("Says", "No thanks")
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(1, 0)
	dot.Size = UDim2.fromOffset(30, 30)
	dot.BackgroundColor3 = RED
	Kit.corner(dot, UDim.new(0.5, 0))
	Kit.stroke(dot, 3)
	local mark = word("X", dot, 20, Kit.WHITE)
	mark.Text = "X"
	mark.TextXAlignment = Enum.TextXAlignment.Center
	mark.Size = UDim2.fromScale(1, 1)
	dot.Parent = close
	close.Parent = card
	Motion.press(close)

	join.Activated:Connect(function()
		if handlers then
			handlers.join()
		end
	end)
	close.Activated:Connect(function()
		if handlers then
			handlers.no()
		end
	end)
	local gift = GroupGiftTile.build(function()
		local open = if handlers then handlers.open else nil
		if open then
			open()
		end
	end, function()
		if handlers then
			handlers.no()
		end
	end)
	gift.card.Parent = root
	giftTile = gift
	card.Parent = root
	parts = {
		root = root,
		card = card,
		scale = scale,
		title = title,
		pieces = pieces,
		join = join,
		face = face,
		friends = friends,
		says = says,
		close = close,
		dot = dot,
	}
	QuestTracker.onChanged(redraw)
	Comfort.onTextScaleChanged(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. OfferBesideRules.FLAG)
		:Connect(redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
end

return GroupTile
