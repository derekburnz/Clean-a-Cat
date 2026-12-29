--!strict
-- RewardPop: the big "You got it!" popup (issue 1024, switch rewardPop). Derek, 2026-11-27: "lots of pop ups like got
-- this from crate or found this in crate are missing images and also make it easier to see the popups check how other
-- popular games do it". Popular Roblox games show a reward in the middle of the screen: the item large on a turning
-- sunburst, its name big and outlined, its rarity under it, the screen dimmed behind. This is ours in that shape:
--   * the picture (ToastRules.pictureOf): the pet's or cat's portrait framed in its rarity's colour, else the HUD icon
--     of what it gives on a white round tile, on gold rays that turn slowly (still with Reduced Motion);
--   * the title in big white words with the ink outline ("You got Clover!"), the rest of the notice under it;
--   * "Tap to close": a tap anywhere closes it, and it closes by itself (UI holds it RewardPop.SECONDS).
-- It pops in with the shared pop curve and fades out. Coins, builds and news stay small cards (ToastRules.popOf).
-- Nothing on it buys or asks for anything.
-- (padGaps, issue 3707) On a controller A or B closes it: "Press to close" read right, but A pressed the HUD button
-- that held the gold ring behind it (the event pill) and B did nothing. While it shows, the selection is let go and A
-- and B are bound over every other gamepad action; the selection comes back as it closes.
-- (petCard, issue 1748) A crate pet's notice shows as the pet reveal card instead (RevealRules): the same picture and
-- words on a dark card rimmed in the rarity's colour, the rarity big on top and a green "Nice!" button.
-- (petReveal, issue 1889; Derek: "the purple doesn't really fit the popup") the card is light cream with the rim, rays
-- and glow in the rarity's colour, and Effects/CrateReveal opens a crate on it: the crate shakes, bursts open and the
-- pet pops in as the rarity word slams in.
-- (rewardBurst, issue 2568; Derek: "not such a stale popup vfx/animation") every other pop is a white card rimmed in
-- pink: it bounces in, pink and white rays and a glow grow behind the item, the item pops and settles, sparkles and
-- confetti burst, the numbers count up and a soft sound plays (Effects/RewardBurst, RewardBurstRules). A tap closes it.
-- (equipNow, issue 4186; Derek: "give an equip now button that equips it and closes the pop up") a pop up for a new
-- look that is not on yet has a green "Equip now" button with the look's picture over "Tap to close" (UI/EquipNow):
-- a tap puts the look on and closes the pop up; a tap anywhere else still only closes it. Never on the pet card.
-- (popSteady, issue 4757; Derek: "certain pop up rewards on screen look bad and can twitch a bit when popping up") the
-- lively card and the pet card come in with one smooth grow and stay still (PopSteadyRules says what twitched). Every row
-- has its own room, worked out once before the card shows (layRows): the rarity word lands inside its row, the words'
-- line breaks are set, the numbers do not count. The lively card is cream like the pet card, as wide as its words, with
-- the prize itself big on the glow (no small white disc) and its rim in the rarity's colour when it has one. "Tap to
-- close" stands in a foot whose room opens smoothly when an Equip now button lands late.
--
--   local close = RewardPop.show(root, pop, picture, onClosed, card?, sound?)
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CrateRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CrateRules"))
local PopSteadyRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PopSteadyRules"))
local RevealRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RevealRules"))
local ToastRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ToastRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local CrateFlowRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CrateFlowRules"))
local CrateReveal =
	require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CrateReveal"))
local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local EquipNow = require(script.Parent:WaitForChild("EquipNow"))
local EquipNowRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EquipNowRules"))
local GamepadNav = require(script.Parent:WaitForChild("GamepadNav"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local PadKey = require(script.Parent:WaitForChild("PadKey"))
local PetRoll = require(script.Parent:WaitForChild("PetRoll"))
local Pop = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Pop"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local RewardBurst =
	require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("RewardBurst"))
local TextRoom = require(script.Parent:WaitForChild("TextRoom"))
local Window = require(script.Parent:WaitForChild("Window"))

local RewardPop = {}

RewardPop.SECONDS = 3.5 -- how long it stays when nothing else waits
RewardPop.SHORT = 1.6 -- at least this long when more notices wait
local SOFT_FROM = 0.92 -- (crateFlow) the card after a roll grows from here, with no overshoot
local SOFT_SECONDS = 0.2
RewardPop.FADE = 0.18
RewardPop.PAD_FLAG = "padGaps"
RewardPop.PAD_ACTION = "CleanACat_RewardPopPad"
-- over GamepadNav's B (High + 10) and the wash's buttons, so A and B reach the pop first
local PAD_PRIORITY = Enum.ContextActionPriority.High.Value + 20
local padShows = 0 -- (padGaps) each pop binds under its own action name, so an old one never unbinds a new one

local PICTURE = 132 -- design px: the picture's side
local PICTURE_SHORT = 104 -- on a short screen
local RAYS = 12
local RAY_W = 0.09 -- of the rays' circle
local RAYS_OF_PICTURE = 2.3 -- the sunburst's size against the picture
local TURN = 18 -- degrees a second
local TITLE = 34
local SUB = 20
local HINT = 19 -- the 14 real px floor at the smallest scale
local CLOSE = 23 -- "Tap to close": a size above the floor, so it reads on a small phone (Review-QA on #1026)
local DIM = 0.5 -- the backdrop's transparency
local WIDE = 560 -- design px: the words' widest
local LAYER = "RewardPopLayer"
local DISPLAY_ORDER = 45 -- over the HUD, its tutorial hint and windows; under the bubble wipe and claim effects
-- (petCard, issue 1748) the pet reveal card: the same pieces on a dark card with a rim in the rarity's colour
local CARD_WIDE = 400 -- design px: the card's words
local CARD_PAD = 18
local CARD_WORD = 46 -- the big rarity word
local WORD_MOST = 1.15 -- (bigTextRows, issue 4459) how much bigger than its own size the rarity word may draw
local CARD_RAYS = 1.5 -- the sunburst stays nearer the picture, in its own room on the card
local CARD_FILL = 0.06 -- the card's transparency
RewardPop.openedKind = nil :: string? -- (popRight) the crate kind being opened, for the crate drawn on the pet card
local NICE = Vector2.new(190, 58)
local NICE_MIN = Vector2.new(150, 48) -- screen px
local NICE_TEXT = 30
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
-- (rewardBurst, issue 2568) the lively card
local LIVELY_ROOM = 1.75 -- the rays' room against the picture
local LIVELY_WIDE = 420 -- design px: the card's words
local LIVELY_PAD = 20
local LIVELY_RIM = 6
-- (popSteady, issue 4757) the lively card's sizes, design px
local STEADY_PICTURE, STEADY_PICTURE_SHORT = 164, 128
local STEADY_ROOM = 1.4 -- the rays' room against the picture
local STEADY_TITLE, STEADY_SUB, STEADY_CLOSE = 40, 25, 21
local STEADY_LEAST = 270 -- the narrowest the words' room goes
local STEADY_RAYS = 0.55 -- the rays' transparency: soft
local STEADY_WIDEST = 0.8 -- of the screen's width, for words grown by Roblox's bigger text
local STEADY_EDGE = 10 -- screen px kept clear over and under the card
-- (equipNow, issue 4186) the Equip now button: design px, never under the 44 px tap floor
local EQUIP = Vector2.new(250, 58)
local EQUIP_MIN = Vector2.new(200, 48) -- screen px
local EQUIP_TEXT = 28
local EQUIP_TEXT_MIN = 19 -- screen px

-- The rarity a notice names at the start of its second line ("Common, +5% on your tips"), if any.
local function rarityOf(sub: string): string?
	local word = string.match(sub, "^(%a+)")
	local colour: Color3? = if word then Kit.RARITY[word] else nil
	return if colour ~= nil then word else nil
end

local function drawPicture(
	holder: Frame,
	picture: ToastRules.Picture?,
	rarity: string?,
	bare: boolean -- (popSteady) the icon itself, with no white disc round it
)
	if picture and picture.kind == "portrait" then
		local tile = Portraits.draw(picture.name, rarity or "Common", holder)
		tile.ZIndex = 3
		for _, d in tile:GetDescendants() do
			if d:IsA("GuiObject") then
				(d :: GuiObject).ZIndex = 3
			end
		end
		return
	end
	if bare then
		local icon = Icons.draw(if picture then picture.name else "Gift", holder)
		icon.ZIndex = 3
		for _, d in icon:GetDescendants() do
			if d:IsA("GuiObject") then
				(d :: GuiObject).ZIndex = 3
			end
		end
		return
	end
	local tile = Instance.new("Frame")
	tile.Name = "Tile"
	tile.Size = UDim2.fromScale(1, 1)
	tile.BackgroundColor3 = Kit.WHITE
	tile.ZIndex = 3
	Kit.corner(tile, UDim.new(0.5, 0))
	Kit.stroke(tile, 4).Color = Kit.INK
	tile.Parent = holder
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.BackgroundTransparency = 1
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(0.68, 0.68)
	inner.ZIndex = 3
	inner.Parent = tile
	local drawn = Icons.draw(if picture then picture.name else "Gift", inner)
	drawn.ZIndex = 3
	for _, d in drawn:GetDescendants() do
		if d:IsA("GuiObject") then
			(d :: GuiObject).ZIndex = 3
		end
	end
end

-- Shows the popup over `root` and returns a function that closes it. `onClosed` runs once, when it has gone (by the
-- tap or the close function). With `card` (switch petCard, issue 1748) it is the pet reveal card: the rarity word on
-- top, the pet's name as the title, what it gives under it and a green "Nice!" button; a tap anywhere still closes.
function RewardPop.show(
	root: GuiObject,
	pop: ToastRules.Pop,
	picture: ToastRules.Picture?,
	onClosed: (() -> ())?,
	card: RevealRules.Card?,
	sound: string?
): () -> ()
	-- its own screen layer over the whole screen (Sync on #1026): the dim reaches under Roblox's top bar, and the
	-- tutorial hint and the starter ad never draw over it
	local host: Instance = root
	local layer: ScreenGui? = nil
	local playerGui = root:FindFirstAncestorOfClass("PlayerGui")
	if playerGui then
		local old = playerGui:FindFirstChild(LAYER)
		if old then
			old:Destroy()
		end
		local made = Instance.new("ScreenGui")
		made.Name = LAYER
		made.IgnoreGuiInset = true
		-- (issue 2275) the whole screen, under the notch too: a cover kept to the safe area leaves a bar at
		-- each side of a notch phone held sideways
		made.ScreenInsets = Enum.ScreenInsets.None
		made.DisplayOrder = DISPLAY_ORDER
		made.ResetOnSpawn = false
		made.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		made.Parent = playerGui
		layer = made
		host = made
	else
		local old = root:FindFirstChild("RewardPop")
		if old then
			old:Destroy()
		end
	end
	local scale, short = Kit.screenScale()
	local reduced = Comfort.reducedMotion()
	local rarity = if card then card.rarity else rarityOf(pop.sub)
	local rim = if rarity then Kit.RARITY[rarity] or Kit.GOLD else Kit.GOLD
	local fresh = card ~= nil and LiveFlags.isOn(CrateReveal.FLAG) -- (petReveal) the light card and the crate
	-- (crateFlow, issue 3741) the card right after a pet roll: the roll already opened the crate and showed the pet,
	-- so the card shows it at once and slides up softly as the roll fades, with no crate shake and no second pop
	local rolled = card ~= nil and LiveFlags.isOn(CrateFlowRules.FLAG) and PetRoll.justRolled()
	local lively = card == nil and LiveFlags.isOn(RewardBurst.FLAG) -- (rewardBurst) the lively white and pink card
	local steady = (lively or card ~= nil) and LiveFlags.isOn(PopSteadyRules.FLAG) -- (popSteady)
	local big = steady and lively -- (popSteady) the lively card's new look

	-- the dimmed screen: a tap anywhere closes
	local back = Instance.new("TextButton")
	back.Name = "RewardPop"
	back.Text = ""
	back.AutoButtonColor = false
	back.BackgroundColor3 = Kit.INK
	back:SetAttribute("WarmDim", true) -- (warmTheme, issue 2543) a plain charcoal dim, not a purple tint
	back.BackgroundTransparency = 1
	back.BorderSizePixel = 0
	back.Size = UDim2.fromScale(1, 1)
	back.ZIndex = 50
	back.Selectable = false
	if card then
		back:SetAttribute("PetCard", card.name) -- (petCard) Effects can find the card by this
	end

	local stack = Instance.new("Frame")
	stack.Name = "Stack"
	if card then
		TextRoom.hold(stack) -- (bigTextTrue, issue 4512) the grown card ran off a phone, top and bottom
	end
	stack.BackgroundTransparency = 1
	stack.AnchorPoint = Vector2.new(0.5, 0.5)
	stack.Position = UDim2.fromScale(0.5, 0.5)
	stack.AutomaticSize = Enum.AutomaticSize.XY
	stack.Size = UDim2.fromOffset(0, 0)
	stack.ZIndex = 51
	stack.Parent = back
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, math.floor(6 * scale))
	list.Parent = stack
	local grow = Instance.new("UIScale")
	grow.Scale = if reduced
		then 1
		elseif rolled then SOFT_FROM
		elseif steady then PopSteadyRules.FROM
		else Pop.FROM
	grow.Parent = stack
	if lively then
		-- (rewardBurst) a white card with a soft pink rim; RewardBurst bounces it in
		stack.BackgroundColor3 = if big then Kit.CREAM else RewardBurst.CARD
		stack.BackgroundTransparency = 0
		Kit.corner(stack, UDim.new(0, math.floor(26 * scale)))
		local edge = Kit.stroke(stack, math.max(3, math.floor(LIVELY_RIM * scale)))
		edge.Color = if big and rarity then Kit.RARITY_RIM[rarity] or rim else RewardBurst.RIM
		local pad = Instance.new("UIPadding")
		local inset = UDim.new(0, math.floor(LIVELY_PAD * scale))
		pad.PaddingTop = inset
		pad.PaddingBottom = inset
		pad.PaddingLeft = inset
		pad.PaddingRight = inset
		pad.Parent = stack
	elseif card then
		-- the card itself: dark, so the white outlined words read, with a thick rim in the rarity's colour
		stack.BackgroundColor3 = if fresh then Kit.CREAM else Kit.INK
		-- (popRight, issue 3892) solid, so a menu's words never show through it
		stack.BackgroundTransparency = if LiveFlags.isOn(ToastRules.RIGHT_FLAG)
			then 0
			else CARD_FILL
		Kit.corner(stack, UDim.new(0, math.floor(24 * scale)))
		local edge = Kit.stroke(stack, math.max(3, math.floor(6 * scale)))
		edge.Color = Kit.RARITY_RIM[card.rarity] or rim
		local pad = Instance.new("UIPadding")
		local inset = UDim.new(0, math.floor(CARD_PAD * scale))
		pad.PaddingTop = inset
		pad.PaddingBottom = inset
		pad.PaddingLeft = inset
		pad.PaddingRight = inset
		pad.Parent = stack
	end

	local wantSide = if short then PICTURE_SHORT else PICTURE
	if big then
		wantSide = if short then STEADY_PICTURE_SHORT else STEADY_PICTURE
	end
	local side = math.floor(wantSide * scale)
	local livelyShare = if big then STEADY_ROOM else LIVELY_ROOM
	local holder = Instance.new("Frame")
	holder.Name = "Picture"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(side, side)
	holder.LayoutOrder = 1
	holder.ZIndex = 52
	local room: Frame? = nil
	if card or lively then
		-- (petCard) room round the picture for its glow and rays, so they never run under the words
		local roomSide = if lively then livelyShare else CARD_RAYS
		local made = Instance.new("Frame")
		room = made
		made.Name = "PictureRoom"
		made.BackgroundTransparency = 1
		made.Size = UDim2.fromOffset(math.floor(side * roomSide), math.floor(side * roomSide))
		made.LayoutOrder = 1
		made.ZIndex = 52
		made.Parent = stack
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.Parent = made
	else
		holder.Parent = stack
	end

	-- the sunburst behind the picture: gold rays turning slowly, a soft glow in the rarity's colour
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	local raysSize = if card then CARD_RAYS else RAYS_OF_PICTURE
	rays.Size = UDim2.fromScale(raysSize, raysSize)
	rays.ZIndex = 1
	rays.Parent = holder
	local itemScale: UIScale? = nil
	local glows: { GuiObject } = {}
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(1.45, 1.45)
	glow.BackgroundColor3 = rim
	glow.BackgroundTransparency = 0.45
	glow.ZIndex = 2
	Kit.corner(glow, UDim.new(0.5, 0))
	glow.Parent = holder
	table.insert(glows, glow)
	local livelyRoom = room
	if lively and livelyRoom then
		-- (rewardBurst) the rays and glow sit in the room, not on the item, so the item pops on its own; two soft
		-- pink rings make the glow
		rays.Parent = livelyRoom
		rays.Size = UDim2.fromScale(1, 1)
		glow.Parent = livelyRoom
		local wideGlow = if big then 1.24 else 1.5
		glow.Size = UDim2.fromScale(wideGlow / livelyShare, wideGlow / livelyShare)
		glow.BackgroundColor3 = RewardBurst.RIM
		glow.BackgroundTransparency = 0.6
		local inner = glow:Clone() :: Frame
		inner.Name = "GlowInner"
		local wideInner = if big then 1.04 else 1.18
		inner.Size = UDim2.fromScale(wideInner / livelyShare, wideInner / livelyShare)
		inner.BackgroundColor3 = RewardBurst.PINK_SOFT
		inner.BackgroundTransparency = 0.25
		inner.Parent = livelyRoom
		table.insert(glows, inner)
		local itemPop = Instance.new("UIScale")
		itemPop.Scale = if reduced then 1 elseif steady then PopSteadyRules.ITEM_FROM else 0
		itemPop.Parent = holder
		itemScale = itemPop
	end
	for i = 1, RAYS do
		local ray = Instance.new("Frame")
		ray.Name = `Ray{i}`
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(RAY_W, 1)
		ray.Rotation = (i - 1) * 180 / RAYS
		ray.BackgroundColor3 = if lively
			then (if i % 2 == 0 then RewardBurst.RIM else RewardBurst.PINK_SOFT)
			elseif fresh then (if i % 2 == 0 then rim else rim:Lerp(Kit.WHITE, 0.45))
			else (if i % 2 == 0 then Kit.GOLD_TEXT else Kit.GOLD)
		ray.BackgroundTransparency = if big then STEADY_RAYS else 0.25
		ray.BorderSizePixel = 0
		ray.ZIndex = 1
		Kit.corner(ray, UDim.new(0.5, 0))
		ray.Parent = rays
	end
	drawPicture(holder, picture, rarity, big)
	if lively then
		-- (rewardBurst) no purple ink: the item's outline turns raspberry like the title
		for _, d in holder:GetDescendants() do
			if d:IsA("UIStroke") then
				local line = d :: UIStroke
				if line.Color == Kit.INK then
					line.Color = RewardBurst.RASPBERRY
				end
			end
		end
	end

	local wide =
		math.floor((if card then CARD_WIDE elseif lively then LIVELY_WIDE else WIDE) * scale)
	local function words(name: string, text: string, size: number, order: number): TextLabel
		local label = Kit.outlined(name, stack)
		label.Text = text
		label.TextSize = math.floor(math.max(size, HINT) * scale)
		label.TextWrapped = true
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.Size = UDim2.fromOffset(wide, 0)
		label.LayoutOrder = order
		label.ZIndex = 53
		local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
		if limit then
			limit:Destroy() -- sized here already, with its floor
		end
		return label
	end
	-- (popSteady) the foot: "Tap to close", and over it the room an Equip now button opens
	local foot: Frame? = nil
	-- (deviceWords, issue 3302) a sent line with Tap in it names the device in use
	local title = words(
		"Title",
		if card then card.name else DeviceWords.say(pop.title),
		if big then STEADY_TITLE else TITLE,
		2
	)
	title.TextColor3 = Kit.WHITE
	local subText = if card then card.more else DeviceWords.say(pop.sub)
	local subLabel: TextLabel? = nil
	if subText ~= "" then
		local sub = words("Sub", subText, if big then STEADY_SUB else SUB, 3)
		subLabel = sub
		sub.TextColor3 = if fresh
			then Kit.INK
			elseif rarity then rim:Lerp(Kit.WHITE, 0.35)
			else Kit.GOLD_TEXT
		if fresh then
			-- (petReveal) plain ink on the light card, no outline
			local line = sub:FindFirstChildOfClass("UIStroke")
			if line then
				line:Destroy()
			end
		end
	end
	local nice: TextButton? = nil
	local rarityWord: TextLabel? = nil
	local hintLabel: TextLabel? = nil
	local padKeys = LiveFlags.isOn(GamepadNav.POP_FLAG)
		and LiveFlags.isOn(RewardPop.PAD_FLAG)
		and Comfort.input() == Enum.PreferredInput.Gamepad
	if card then
		-- the rarity big and in its colour over the picture, and "Nice!" to close (no buy, no "open another")
		local word = words("Rarity", RevealRules.word(card.rarity), CARD_WORD, 0)
		word.TextColor3 = rim
		if LiveFlags.isOn("bigTextRows") and Comfort.textScale() > 1 then
			-- (bigTextRows) "LEGENDARY!" grown by Roblox's bigger text ran over both edges of the card
			local size = word.TextSize
			word.TextSize =
				math.floor(Kit.sized(size * math.min(WORD_MOST, Comfort.textScale(size, 1)), 1))
		end
		rarityWord = word
		local button = Window.button("Nice", "Nice!", stack, GREEN_TOP, GREEN_BOTTOM)
		button.Size = UDim2.fromOffset( -- never under the 44 px tap floor on a small phone
			math.max(NICE_MIN.X, math.floor(NICE.X * scale)),
			math.max(NICE_MIN.Y, math.floor(NICE.Y * scale))
		)
		button.TextSize = math.floor(NICE_TEXT * scale)
		button.LayoutOrder = 4
		button.ZIndex = 53
		nice = button
		if padKeys then
			-- (padPopFirst) A closes the pet card too: its picture at the button's left end
			local tall = button.Size.Y.Offset
			local key = PadKey.new(Enum.KeyCode.ButtonA, math.floor(tall * 0.6), "KeyClose")
			key.AnchorPoint = Vector2.new(0, 0.5)
			key.Position = UDim2.new(0, math.floor(tall * 0.2), 0.5, 0)
			key.ZIndex = 54
			key.Parent = button
		end
	else
		local hint = words("Hint", "Tap to close", if big then STEADY_CLOSE else CLOSE, 4)
		DeviceWords.follow(hint) -- (deviceWords) Press to close on a controller, Click with a mouse
		hint.TextColor3 = Kit.CREAM
		hint.TextTransparency = 0.15
		hintLabel = hint
		if padKeys then
			-- (padPopFirst) the button that closes it, left of the words
			local key =
				PadKey.new(Enum.KeyCode.ButtonA, math.max(24, hint.TextSize * 1.3), "KeyClose")
			key.AnchorPoint = Vector2.new(1, 0.5)
			key.ZIndex = hint.ZIndex
			key.Parent = hint
			local function beside()
				key.Position = UDim2.new(0.5, -hint.TextBounds.X / 2 - 8, 0.5, 0)
			end
			hint:GetPropertyChangedSignal("TextBounds"):Connect(beside)
			beside()
		end
	end
	if lively then
		-- (rewardBurst) dark berry words on the white card, no ink outline (high contrast for kids)
		title.TextColor3 = RewardBurst.RASPBERRY
		local plain: { TextLabel? } = { title, subLabel, hintLabel }
		for _, label in plain do
			if label then
				local line = label:FindFirstChildOfClass("UIStroke") :: UIStroke?
				if line and big then
					line:Destroy() -- (popSteady) dark words on cream need no edge, and none is drawn a frame late
				elseif line then
					line.Color = RewardBurst.CARD
				end
			end
		end
		local sub = subLabel
		if sub then
			sub.TextColor3 = RewardBurst.BERRY
		end
		local hint = hintLabel
		if hint then
			hint.TextColor3 = RewardBurst.BERRY_SOFT
		end
	end

	local footRest = 0 -- (popSteady) the foot's height with no button
	local equipTall = math.max(EQUIP_MIN.Y, math.floor(EQUIP.Y * scale))
	local rowGap = list.Padding.Offset
	if steady then
		-- (popSteady) every row's room, from the words as they draw at rest: nothing that moves later changes it
		local camera = Workspace.CurrentCamera
		local view = PopSteadyRules.screen(if camera then camera.ViewportSize else Vector2.zero)
		local rows: { TextLabel } = {}
		local all: { TextLabel? } = { rarityWord, title, subLabel, hintLabel }
		for i = 1, 4 do
			local label = all[i]
			if label then
				table.insert(rows, label)
			end
		end
		local share = if lively then livelyShare else CARD_RAYS
		local pads = 2 * math.floor((if lively then LIVELY_PAD else CARD_PAD) * scale)
		local fixed = pads -- what the card is tall besides its words and picture
		local button = nice
		if button then
			fixed += button.Size.Y.Offset + rowGap
		elseif EquipNow.on() then
			fixed += equipTall + rowGap
		end
		local widest, tall = 0, 0
		local heights: { [TextLabel]: number } = {}
		local texts: { [TextLabel]: string } = {}
		local whole: { [TextLabel]: boolean } = {} -- every line fits its room, so no line may break again
		-- the rows for words that draw `added` px taller than their TextSize
		local function plan(added: number)
			local most = wide
			if big then
				local grown = (title.TextSize + added) / title.TextSize
				most = math.floor(math.min(view.X * STEADY_WIDEST, wide * grown))
			end
			widest = math.floor(STEADY_LEAST * scale)
			tall = fixed
			for _, label in rows do
				local size = PopSteadyRules.measureSize(label.TextSize, added)
				local function measure(line: string): number
					local box = Vector2.new(10000, 10000)
					return TextService:GetTextSize(line, size, Kit.FONT, box).X
				end
				local lines = PopSteadyRules.lines(label.Text, most, measure)
				whole[label] = true
				for _, line in lines do
					local long = math.ceil(measure(line))
					whole[label] = whole[label] and long <= most
					widest = math.max(widest, math.min(most, long))
				end
				texts[label] = table.concat(lines, "\n")
				heights[label] =
					math.ceil(math.max(1, #lines) * (label.TextSize + added) * PopSteadyRules.LINE)
				tall += heights[label] + rowGap
			end
		end
		local screenRoom = view.Y - 2 * STEADY_EDGE
		plan(if TextRoom.holds(stack) then 0 else Comfort.textAdded(1))
		-- the picture gives way when the card would not fit the screen
		local fitted = PopSteadyRules.pictureSide(side, tall + side * share, screenRoom, share)
		if tall + fitted * share > screenRoom then
			-- a long prize at Roblox's biggest text ran off a phone: its words stay at their normal size there
			TextRoom.hold(stack)
			plan(if TextRoom.holds(stack) then 0 else Comfort.textAdded(1))
			fitted = PopSteadyRules.pictureSide(side, tall + side * share, screenRoom, share)
		end
		side = fitted
		holder.Size = UDim2.fromOffset(side, side)
		if room then
			room.Size = UDim2.fromOffset(math.floor(side * share), math.floor(side * share))
		end
		local across = if big then math.max(widest, math.floor(side * share)) else wide
		for _, label in rows do
			label.Text = texts[label]
			label.TextWrapped = not whole[label] -- bigger text does not shrink with the card: it broke lines as it grew
			label.AutomaticSize = Enum.AutomaticSize.None
			label.Size = UDim2.fromOffset(across, heights[label])
			if TextRoom.holds(stack) then
				-- held from the first frame: TextRoom's own look comes a moment later, and the words would shrink then
				label.TextSize = Kit.keepText(label.TextSize, 1)
				label:SetAttribute(TextRoom.KEPT, true)
			end
		end
		local word = rarityWord
		if word then
			-- the word lands inside a row of its own: scaled in the list, it blew the whole card up
			local slot = Instance.new("Frame")
			slot.Name = "RarityRow"
			slot.BackgroundTransparency = 1
			slot.Size = UDim2.fromOffset(across, heights[word])
			slot.LayoutOrder = word.LayoutOrder
			slot.ZIndex = word.ZIndex
			slot.Parent = stack
			word.AnchorPoint = Vector2.new(0.5, 0.5)
			word.Position = UDim2.fromScale(0.5, 0.5)
			word.Parent = slot
		end
		local hint = hintLabel
		if hint then
			footRest = heights[hint]
			local made = Instance.new("Frame")
			made.Name = "Foot"
			made.BackgroundTransparency = 1
			made.Size = UDim2.fromOffset(across, footRest)
			made.LayoutOrder = 4
			made.ZIndex = 53
			made.Parent = stack
			hint.AnchorPoint = Vector2.new(0.5, 1)
			hint.Position = UDim2.fromScale(0.5, 1)
			hint.Parent = made
			foot = made
		end
	end

	back.Parent = host
	if fresh and rolled then
		CrateReveal.wordOnly(rarityWord, reduced, steady)
	elseif fresh then
		CrateReveal.play(holder, rarityWord, rarity, rim, reduced, function(frame: GuiObject)
			local kind = RewardPop.openedKind
			local own = kind ~= nil and LiveFlags.isOn(ToastRules.RIGHT_FLAG)
			local drawn = Icons.draw(if own then CrateRules.icon(kind) else "Crate", frame)
			drawn.ZIndex = 4
		end, steady)
	end

	local stopBurst: (() -> ())? = nil
	local popped = itemScale
	if lively and popped then
		stopBurst = RewardBurst.play({
			back = back,
			cardScale = grow,
			item = holder,
			itemScale = popped,
			rays = rays,
			glow = glows,
			title = title,
			titleText = title.Text,
			sub = subLabel,
			subText = subText,
			hint = hintLabel,
			sound = sound,
			steady = steady,
		})
	end

	-- (popSteady) the foot's room for an Equip now button, `k` open; `openedAt` while it still opens
	local openedAt: number? = nil
	local shown = false -- true once the pop up is drawn whole: a button after that is late
	local equipGrow: UIScale? = nil
	local function openFoot(k: number)
		local frame, own = foot, equipGrow
		if frame and own then
			frame.Size = UDim2.new(
				frame.Size.X.Scale,
				frame.Size.X.Offset,
				0,
				footRest + math.floor(k * (equipTall + rowGap) + 0.5)
			)
			own.Scale = k
		end
	end

	local spin: RBXScriptConnection? = nil
	local began = os.clock()
	spin = RunService.RenderStepped:Connect(function()
		local t = os.clock() - began
		if lively then
			-- (rewardBurst) RewardBurst moves everything until it settles; then only the slow turn
			if not reduced and t >= RewardBurst.SETTLED then
				rays.Rotation = if steady
					then PopSteadyRules.raysTurn(t)
					else RewardBurst.raysTurn(t)
			end
		elseif not reduced then
			rays.Rotation = (t * TURN) % 360
			if rolled then
				local u = math.clamp(t / SOFT_SECONDS, 0, 1)
				grow.Scale = SOFT_FROM + (1 - SOFT_FROM) * (1 - (1 - u) * (1 - u))
			elseif steady then
				grow.Scale = PopSteadyRules.cardScale(t)
			else
				grow.Scale = if Pop.done(t) then 1 else Pop.scale(t)
			end
		end
		back.BackgroundTransparency = 1 - (1 - DIM) * math.min(t / RewardPop.FADE, 1)
		local from = openedAt
		if from then
			local k = PopSteadyRules.open(os.clock() - from)
			openFoot(k)
			if k >= 1 then
				openedAt = nil
			end
		end
	end)
	-- (issue 4031) a newer pop takes this one's layer away without closing it: the turn on every frame goes
	-- with the layer, or each such pop left a frame handler running for the rest of the session
	back.Destroying:Connect(function()
		local turning = spin
		if turning then
			turning:Disconnect()
			spin = nil
		end
	end)

	local closed = false
	local close: () -> ()
	-- (equipNow, issue 4186) the Equip now button for a new look that is not on, over "Tap to close". It is drawn
	-- when the look came just before the pop up, or lands while the pop up is young (a pack's looks come a frame
	-- after its notice). With the switch off nothing here runs past the first check.
	local equipLooks: { EquipNowRules.Look }? = nil
	local equipButton: TextButton? = nil
	local stopEquipWatch: (() -> ())? = nil
	-- on a controller the button holds the selection ring, so A is seen to press it
	local function selectEquip()
		local button = equipButton
		if button and Comfort.input() == Enum.PreferredInput.Gamepad then
			pcall(function()
				GuiService.SelectedObject = button
			end)
		end
	end
	local function addEquip()
		if closed or equipLooks ~= nil or back.Parent == nil then
			return
		end
		local looks = EquipNow.offer()
		if #looks == 0 then
			return
		end
		equipLooks = looks
		local button = EquipNow.button(foot or stack, looks, {
			wide = math.max(EQUIP_MIN.X, math.floor(EQUIP.X * scale)),
			tall = equipTall,
			text = math.max(EQUIP_TEXT_MIN, math.floor(EQUIP_TEXT * scale)),
			picture = math.floor(equipTall * 0.72),
		})
		if foot then
			-- (popSteady) there as the pop up shows, or its room opens smoothly
			button.AnchorPoint = Vector2.new(0.5, 0)
			button.Position = UDim2.fromScale(0.5, 0)
			local own = Instance.new("UIScale")
			own.Parent = button
			equipGrow = own
			local late = shown and not reduced
			openFoot(if late then 0 else 1)
			openedAt = if late then os.clock() else nil
		end
		button.LayoutOrder = 4
		button.ZIndex = 53
		for _, d in button:GetDescendants() do
			if d:IsA("GuiObject") then
				(d :: GuiObject).ZIndex = 54
			end
		end
		local hint = hintLabel
		if hint then
			hint.LayoutOrder = 5
		end
		equipButton = button
		button.Activated:Connect(function()
			if closed then
				return
			end
			equipLooks = nil -- worn, so the close below does not forget them unsent
			EquipNow.wear(looks)
			close()
		end)
		selectEquip()
	end
	if card == nil and EquipNow.on() then
		addEquip()
		shown = true
		stopEquipWatch = EquipNow.watch(function()
			if os.clock() - began <= EquipNowRules.LATE then
				addEquip()
			end
		end)
		back.Destroying:Connect(function()
			local stop = stopEquipWatch
			if stop then
				stopEquipWatch = nil
				stop()
			end
		end)
	end
	-- (padGaps) A and B close it on a controller; the selection behind it is let go so A never presses the HUD
	local padAction: string? = nil
	local function unbindPad()
		local action = padAction
		if action then
			padAction = nil
			ContextActionService:UnbindAction(action)
		end
	end
	if LiveFlags.isOn(RewardPop.PAD_FLAG) then
		padShows += 1
		local action = `{RewardPop.PAD_ACTION}{padShows}`
		padAction = action
		pcall(function()
			GuiService.SelectedObject = nil
		end)
		ContextActionService:BindActionAtPriority(
			action,
			function(
				_name: string,
				state: Enum.UserInputState,
				input: InputObject
			): Enum.ContextActionResult
				if state == Enum.UserInputState.Begin then
					-- (equipNow) A presses the Equip now button when there is one; B only closes
					local button = equipButton
					local looks = equipLooks
					if input.KeyCode == Enum.KeyCode.ButtonA and button and looks then
						equipLooks = nil
						EquipNow.wear(looks)
					end
					close()
				end
				return Enum.ContextActionResult.Sink
			end,
			false,
			PAD_PRIORITY,
			Enum.KeyCode.ButtonA,
			Enum.KeyCode.ButtonB
		)
		-- a newer pop takes this one's layer away without closing it: never leave A and B bound
		back.Destroying:Connect(unbindPad)
		-- (padPopFirst, issue 5131) an open window behind took the selection back, and A pressed it
		GamepadNav.hold(function(): boolean
			return not closed and back.Parent ~= nil
		end)
		selectEquip() -- (equipNow) the selection let go above goes to the Equip now button
	end
	close = function()
		if closed then
			return
		end
		closed = true
		unbindPad()
		-- (equipNow) closed with the plain close: the look stays off and is not offered on the next pop up
		local unworn = equipLooks
		if unworn then
			equipLooks = nil
			EquipNow.drop(unworn)
		end
		local stopWatch = stopEquipWatch
		if stopWatch then
			stopEquipWatch = nil
			stopWatch()
		end
		local equip = equipButton
		if equip then
			equip.Active = false
		end
		local burst = stopBurst
		if burst then
			stopBurst = nil
			burst()
		end
		local turning = spin
		if turning then
			turning:Disconnect()
			spin = nil
		end
		back.Active = false
		local info = TweenInfo.new(RewardPop.FADE)
		TweenService:Create(back, info, { BackgroundTransparency = 1 }):Play()
		if not reduced then
			TweenService:Create(grow, info, { Scale = 0.85 }):Play()
		end
		for _, d in back:GetDescendants() do
			if d:IsA("TextLabel") then
				TweenService:Create(d, info, { TextTransparency = 1 }):Play()
			elseif d:IsA("ImageLabel") then
				TweenService:Create(d, info, { ImageTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, info, { Transparency = 1 }):Play()
			end
			if d:IsA("GuiObject") and d.BackgroundTransparency < 1 then
				TweenService:Create(d, info, { BackgroundTransparency = 1 }):Play()
			end
		end
		task.delay(RewardPop.FADE, function()
			back:Destroy()
			local own = layer
			if own then
				own:Destroy()
			end
			if onClosed then
				onClosed()
			end
		end)
	end
	back.Activated:Connect(close)
	if nice then
		nice.Activated:Connect(close)
	end
	return close
end

return RewardPop
