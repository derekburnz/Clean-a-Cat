--!strict
-- GroupTile: the "join our group" tile in the Starter Pack's spot (GroupAskRules, issue 4507, switch groupAsk). A
-- white card with the two things a join gives (the pet crate, 2x coins for 15 minutes), a green "Join group" and a red
-- X. On a tall screen it stands at the right edge under the coins and the goal card, where the pack's ad stands
-- (HUD/StarterAd); on a phone it stands with the offer tiles (HUD/OfferStack), clear of the jump button. While it is
-- wanted the pack's ad and tile stay away, and StarterAd says when the spot may show (never in a wash, under a window
-- or beside Suds's card). Nothing here opens anything or fires a remote.
--   GroupTile.build(root)      the card, hidden
--   GroupTile.set(view)        what to show, or nil for no tile
--   GroupTile.on(handlers)     seen(): it came on screen; join() and no(): its two buttons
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

local Arrive = require(script.Parent.Parent.Parent:WaitForChild("Effects"):WaitForChild("Arrive"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent.Parent:WaitForChild("Motion"))
local OfferStack = require(script.Parent:WaitForChild("OfferStack"))
local QuestTracker = require(script.Parent:WaitForChild("QuestTracker"))
local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))

local GroupTile = {}

export type View = { boost: boolean, crates: number? } -- crates: how many a join gives (GroupCratesRules)
export type Handlers = { seen: () -> (), join: () -> (), no: () -> () }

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

type Piece = { box: Frame, picture: Frame, word: TextLabel }
type Parts = {
	root: GuiObject,
	card: Frame,
	scale: UIScale,
	title: TextLabel,
	pieces: { Piece },
	join: TextButton,
	close: TextButton,
}

local parts: Parts? = nil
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

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local shown = view ~= nil and room
	local scale, short = Kit.screenScale()
	OfferStack.guest(shown and short)
	p.card.Visible = shown
	local v = view
	if not shown or v == nil then
		return
	end
	local s = if short then SHORT else FULL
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
		piece.box.Position = UDim2.fromOffset(PAD + (index - 1) * across / #p.pieces, y)
		piece.box.Size = UDim2.fromOffset(across / #p.pieces, s.picture + WORDS + 3)
		piece.picture.Size = UDim2.fromOffset(s.picture, s.picture)
		piece.word.Size = UDim2.new(1, 0, 0, WORDS + 3)
		Kit.keepSmall(piece.word, WORDS) -- (bigTextTrue, issue 4512) the two stand side by side
	end
	y += s.picture + WORDS + 3 + 6
	p.join.Position = UDim2.fromOffset(PAD, y)
	p.join.Size = UDim2.fromOffset(s.width - PAD * 2, join)
	y += join + PAD
	p.close.Size = UDim2.fromOffset(close, close)
	p.card.Size = UDim2.fromOffset(s.width, y)

	local crates = v.crates or 1
	p.pieces[1].word.Text = if crates > 1
		then `{crates} crates`
		elseif short then "Crate"
		else "Pet crate"
	Icons.draw(if v.boost then "Boost2x" else "Coins", p.pieces[2].picture)
	p.pieces[2].word.Text = if v.boost then "15 min" else `+{FreeRewardRules.LIKE_COINS}`

	local stack = OfferStack.holder()
	if short and stack then
		p.scale.Scale = 1 -- the stack carries the screen's scale
		p.card.Parent = stack
		OfferStack.place()
	else
		p.scale.Scale = scale
		p.card.Parent = p.root
		local top, right = TOP + QuestTracker.reserved(), EDGE
		local clear = if UserInputService.TouchEnabled then BOTTOM_TOUCH else BOTTOM
		if (top + y + clear) * scale > p.root.AbsoluteSize.Y then
			top, right = TOP, EDGE + QuestTracker.span() -- no room under the goal card: beside it, as the ad
		end
		p.card.Position = UDim2.new(1, -right * scale, 0, top * scale)
	end
	if not arrived then
		arrived = true
		Arrive.play(p.join)
		if handlers then
			handlers.seen()
		end
	end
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
	local p = parts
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
	join.AutoButtonColor = true
	join.BackgroundColor3 = Kit.WHITE
	join:SetAttribute("Says", "Join our group for a free gift")
	Kit.corner(join, UDim.new(0, 14))
	Kit.stroke(join, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
	tint.Parent = join
	local friends = Instance.new("Frame")
	friends.Name = "Friends"
	friends.BackgroundTransparency = 1
	friends.AnchorPoint = Vector2.new(0, 0.5)
	friends.Position = UDim2.new(0, 8, 0.5, 0)
	friends.Size = UDim2.fromOffset(34, 34)
	friends.Parent = join
	Icons.draw("Friends", friends)
	local says = Kit.outlined("Word", join)
	says.Text = "Join group"
	says.TextSize = 24
	says.TextXAlignment = Enum.TextXAlignment.Center
	says.Position = UDim2.fromOffset(42, 0)
	says.Size = UDim2.new(1, -48, 1, 0)
	join.Parent = card
	Motion.press(join)

	local close = Instance.new("TextButton")
	close.Name = "No"
	close.Text = ""
	close.AutoButtonColor = false
	close.BackgroundTransparency = 1
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close:SetAttribute("Says", "No thanks")
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(1, 0)
	dot.Position = UDim2.new(1, -8, 0, 8)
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
	card.Parent = root
	parts = {
		root = root,
		card = card,
		scale = scale,
		title = title,
		pieces = pieces,
		join = join,
		close = close,
	}
	QuestTracker.onChanged(redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
end

return GroupTile
