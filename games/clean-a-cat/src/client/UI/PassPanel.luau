--!strict
-- PassPanel (switch passPanel, issue 4751): the tall panel at the CatPass window's left that sells the paid track,
-- laid out after Derek's reference picture: a title, the best paid prize big in front of light rays with its name and
-- level, and one gold button with a crown and the real Robux price. It stands beside the track, so it never scrolls
-- away. After the buy the same panel shows the next paid prize and a tick, no price. What it shows is
-- shared/PassPanelRules. No timer, no pulse, no pressure words, no second dearer tier (we sell one track).
--
--   PassPanel.on()                the switch
--   PassPanel.warm(state)         fetches the pictures it shows now and right after a buy, once each
--   PassPanel.build(card, buy)    makes it once in the window's card, hidden; `buy()` runs when the price is pressed
--   PassPanel.apply(parts, look)  sizes and fills it for the current screen
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PassPanelRules = require(Shared:WaitForChild("PassPanelRules"))
local PassPitchRules = require(Shared:WaitForChild("PassPitchRules"))

local CatPassBright = require(script.Parent:WaitForChild("CatPassBright"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local Window = require(script.Parent:WaitForChild("Window"))

local PassPanel = {}

local SKY_TOP, SKY_BOTTOM = Color3.fromHex("7CC4F2"), Color3.fromHex("BFE6FB")
local SKY = { top = SKY_TOP, bottom = SKY_BOTTOM, rim = Kit.INK }
local TITLE_GOLD = Color3.fromHex("FFE45C")
local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFE24A"), Color3.fromHex("FFAE1A")
local OWN_FILL, OWN_EDGE = Color3.fromHex("E9FBE3"), Color3.fromHex("3DBF3F")
local RAYS = 7 -- bars through the middle, so twice as many rays
local RAY_WIDE = 0.075 -- of the rays' circle
local RAYS_ACROSS = 0.94 -- of the panel's width: a turned piece is not cut at the panel's edge, so it ends inside it
local SLACK = 1.2 -- real phones draw words about 15% wider than measured (ui CONTEXT, issue 2483)
local FRAMED_SHAPE = 1.3 -- a picture with its own background: its width over its height (drawn at 1.5, cropped)
-- (passBright, issue 5182) design px the price button grows by, and its words
local BUY_MORE = { full = 26, short = 12 }
local PAD = 8 -- design px inside the panel's edge
local OVERLAP = 5 -- design px the prize reaches behind the words over and under it

-- Design px: a full window, then a phone held sideways.
local SIZES = {
	full = {
		title = 28,
		name = 21,
		level = 18,
		line = 18,
		button = 84,
		crown = 54,
		buy = 21,
		price = 29,
	},
	short = {
		title = 23,
		name = 18,
		level = 16,
		line = 0,
		button = 66,
		crown = 42,
		buy = 18,
		price = 24,
	},
}

export type Parts = {
	panel: Frame,
	edge: UIStroke,
	title: TextLabel,
	scene: Frame,
	picture: ImageLabel,
	pictureEdge: UIStroke,
	pictureShape: UIAspectRatioConstraint,
	icon: Frame,
	tag: Frame,
	name: TextLabel,
	level: TextLabel,
	line: TextLabel,
	buy: TextButton,
	crown: Frame,
	buyWord: TextLabel,
	price: TextLabel,
	own: Frame,
	tick: Frame,
	ownWord: TextLabel,
}

export type Look = {
	show: PassPanelRules.Look,
	x: number, -- design px from the card's left and top
	y: number,
	width: number,
	below: number, -- design px kept clear under it
	short: boolean,
	bright: boolean, -- (passBright) the dark panel with the gold rim and the bigger button
	price: string, -- "199 Robux"
	buyWord: string, -- "Unlock Paid"
	ownWord: string, -- "Paid unlocked"
	says: string,
}

function PassPanel.on(): boolean
	return LiveFlags.isOn(PassPanelRules.FLAG)
end

local function usable(id: string?): boolean
	return id ~= nil and id ~= "" and not Icons.hasFailed(id)
end

-- The prize's picture, and whether it is a cut-out that stands in front of the rays (the season pet's whole body) or a
-- picture with its own background. "" for none yet: its icon shows.
local function pictureOf(card: PassPitchRules.Card): (string, boolean)
	if card.kind == "pet" then
		local drawn: string? = PassPitchRules.PETS[card.item]
		if drawn and usable(drawn) then
			return drawn, true
		end
		local whole: string? = Portraits.IMAGES[`PetWhole_{card.item}`]
		if whole and usable(whole) then
			return whole, true
		end
	end
	return if usable(card.picture) then card.picture else "", false
end

local warmed: { [string]: boolean } = {}
function PassPanel.warm(state: CatPassRules.State)
	local ids: { string } = {}
	for _, owned in { state.owned, true } do
		local seen = table.clone(state)
		seen.owned = owned
		local look = PassPanelRules.look(seen, true)
		local id = if look then pictureOf(look.card) else ""
		if id ~= "" and not warmed[id] then
			warmed[id] = true
			table.insert(ids, id)
		end
	end
	if #ids > 0 then
		task.spawn(function()
			pcall(ContentProvider.PreloadAsync, ContentProvider, ids)
		end)
	end
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function edge(parent: Instance, thickness: number, color: Color3?): UIStroke
	local s = Kit.stroke(parent, thickness)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if color then
		s.Color = color
	end
	return s
end

local function ink(name: string, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = Kit.FONT
	l.TextColor3 = Kit.INK
	Kit.minText(l)
	l.Parent = parent
	return l
end

local function outlined(name: string, parent: Instance): TextLabel
	local l = Kit.outlined(name, parent)
	l.AutomaticSize = Enum.AutomaticSize.None
	return l
end

-- One line at `size`, or as much smaller as `room` design px across needs. Held there with Roblox's bigger text: every
-- word here stands on a picture or a button of a set size.
local function fit(label: TextLabel, text: string, size: number, room: number)
	local wide = SmallFit.measure(text, size) * SLACK
	SmallFit.hold(label, math.floor(if wide > room then size * room / wide else size))
	label.Text = text
end

function PassPanel.build(card: Frame, buy: () -> ()): Parts
	local panel = frame("PassPanel", card)
	panel.Visible = false
	panel.ZIndex = 2 -- over the window's body
	panel.BackgroundTransparency = 0
	panel.BackgroundColor3 = Kit.WHITE
	CatPassBright.tint(panel, SKY)
	Kit.corner(panel, UDim.new(0, 18))
	local panelEdge = edge(panel, 4)

	local scene = frame("Scene", panel)
	local rays = frame("Rays", scene)
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.SizeConstraint = Enum.SizeConstraint.RelativeXX
	rays.Size = UDim2.fromScale(RAYS_ACROSS, RAYS_ACROSS)
	for index = 1, RAYS do
		local ray = frame(`Ray{index}`, rays)
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(RAY_WIDE, 1)
		ray.Rotation = (index - 1) * 180 / RAYS
		ray.BackgroundTransparency = 0
		ray.BackgroundColor3 = Kit.WHITE
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.45),
			NumberSequenceKeypoint.new(0.7, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = ray
	end
	local picture = Instance.new("ImageLabel")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.BorderSizePixel = 0
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.ZIndex = 2
	Kit.corner(picture, UDim.new(0, 12))
	local pictureEdge = edge(picture, 3, Kit.WHITE)
	local pictureShape = Instance.new("UIAspectRatioConstraint")
	pictureShape.Parent = picture
	picture.Parent = scene
	local icon = frame("Icon", scene)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	icon.Size = UDim2.fromScale(0.8, 0.8)
	icon.ZIndex = 2

	local title = outlined("Title", panel)
	title.TextColor3 = TITLE_GOLD
	title.ZIndex = 3

	local tag = frame("Prize", panel)
	tag.AnchorPoint = Vector2.new(0, 1)
	tag.BackgroundTransparency = 0
	tag.BackgroundColor3 = Kit.CREAM
	tag.ZIndex = 3
	Kit.corner(tag, UDim.new(0, 12))
	edge(tag, 2)
	local name = ink("Name", tag)
	local level = ink("Level", tag)
	level.TextColor3 = Kit.INK_SOFT
	local line = ink("Line", panel)
	line.AnchorPoint = Vector2.new(0, 1)
	line.ZIndex = 3

	local button = Window.button("BuyPaid", "", panel, GOLD_TOP, GOLD_BOTTOM)
	button.AnchorPoint = Vector2.new(0, 1)
	button.ZIndex = 3
	button:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
	button.Activated:Connect(function()
		buy()
	end)
	local crown = frame("Crown", button)
	crown.AnchorPoint = Vector2.new(0, 0.5)
	Icons.draw("Crown", crown)
	local buyWord = outlined("Word", button)
	local price = outlined("Price", button)

	local own = frame("Owned", panel)
	own.AnchorPoint = Vector2.new(0, 1)
	own.BackgroundTransparency = 0
	own.BackgroundColor3 = OWN_FILL
	own.ZIndex = 3
	Kit.corner(own, UDim.new(0, 14))
	edge(own, 3, OWN_EDGE)
	local tick = frame("Tick", own)
	tick.AnchorPoint = Vector2.new(0, 0.5)
	Icons.draw("Check", tick)
	local ownWord = ink("Word", own)
	ownWord.TextXAlignment = Enum.TextXAlignment.Left

	return {
		panel = panel,
		edge = panelEdge,
		title = title,
		scene = scene,
		picture = picture,
		pictureEdge = pictureEdge,
		pictureShape = pictureShape,
		icon = icon,
		tag = tag,
		name = name,
		level = level,
		line = line,
		buy = button,
		crown = crown,
		buyWord = buyWord,
		price = price,
		own = own,
		tick = tick,
		ownWord = ownWord,
	}
end

function PassPanel.apply(p: Parts, look: Look)
	local s = if look.short then SIZES.short else SIZES.full
	local show = look.show
	local room = look.width - 2 * PAD
	p.panel.Visible = true
	local face = if look.bright then CatPassBright.NIGHT else SKY
	CatPassBright.tint(p.panel, face)
	p.edge.Color = face.rim
	p.line.TextColor3 = if look.bright then Kit.WHITE else Kit.INK
	local more = if not look.bright then 0 elseif look.short then BUY_MORE.short else BUY_MORE.full
	local buySize, priceSize = s.buy + math.floor(more / 6), s.price + math.floor(more / 4)
	p.panel.Position = UDim2.fromOffset(look.x, look.y)
	-- as tall as the card holds: every other piece hangs from its top or its foot
	p.panel.Size = UDim2.new(0, look.width, 1, -(look.y + look.below))

	local titleH = math.ceil(s.title * 1.35)
	p.title.Position = UDim2.fromOffset(PAD, 4)
	p.title.Size = UDim2.fromOffset(room, titleH)
	fit(p.title, show.title, s.title, room - 6)

	-- the foot, from the bottom up: the button (or the owner's tick), the plain line, the prize's name and level
	local foot = PAD
	local buttonH = math.max(s.button + more, math.ceil(44 / Kit.screenScale()) + 1)
	p.buy.Visible = not show.owned
	p.own.Visible = show.owned
	p.buy.Position = UDim2.new(0, PAD, 1, -foot)
	p.buy.Size = UDim2.fromOffset(room, buttonH)
	p.buy:SetAttribute("Says", look.says)
	p.crown.Position = UDim2.new(0, 8, 0.5, 0)
	p.crown.Size = UDim2.fromOffset(s.crown, s.crown)
	local left = s.crown + 12
	local wordRoom = room - left - 8
	local wordH, priceH = math.ceil(buySize * 1.25), math.ceil(priceSize * 1.2)
	local top = math.floor((buttonH - wordH - priceH) / 2)
	p.buyWord.Position = UDim2.fromOffset(left, top)
	p.buyWord.Size = UDim2.fromOffset(wordRoom, wordH)
	fit(p.buyWord, look.buyWord, buySize, wordRoom - 6)
	p.price.Position = UDim2.fromOffset(left, top + wordH)
	p.price.Size = UDim2.fromOffset(wordRoom, priceH)
	fit(p.price, look.price, priceSize, wordRoom - 6)

	local ownH = math.floor(buttonH * 0.7)
	p.own.Position = UDim2.new(0, PAD, 1, -foot)
	p.own.Size = UDim2.fromOffset(room, ownH)
	local tickSize = ownH - 16
	p.tick.Position = UDim2.new(0, 10, 0.5, 0)
	p.tick.Size = UDim2.fromOffset(tickSize, tickSize)
	local ownLeft = tickSize + 18
	p.ownWord.Position = UDim2.fromOffset(ownLeft, 0)
	p.ownWord.Size = UDim2.fromOffset(room - ownLeft - 8, ownH)
	fit(p.ownWord, look.ownWord, s.name, room - ownLeft - 10)
	foot += (if show.owned then ownH else buttonH) + PAD

	p.line.Visible = s.line > 0
	if s.line > 0 then
		local lineH = math.ceil(s.line * 1.3)
		p.line.Position = UDim2.new(0, PAD, 1, -foot + 2)
		p.line.Size = UDim2.fromOffset(room, lineH)
		fit(p.line, show.line, s.line, room)
		foot += lineH + 4
	end

	local nameH, levelH = math.ceil(s.name * 1.2), math.ceil(s.level * 1.2)
	local tagH = nameH + levelH + 4
	p.tag.Position = UDim2.new(0, PAD, 1, -foot)
	p.tag.Size = UDim2.fromOffset(room, tagH)
	p.name.Position = UDim2.fromOffset(6, 2)
	p.name.Size = UDim2.fromOffset(room - 12, nameH)
	fit(p.name, show.name, s.name, room - 12)
	p.level.Position = UDim2.fromOffset(6, 2 + nameH)
	p.level.Size = UDim2.fromOffset(room - 12, levelH)
	fit(p.level, show.level, s.level, room - 12)
	foot += tagH + 4

	-- the cut-out has clear air round it: it reaches a little behind the title and the name, so the cat stands bigger
	local sceneTop = titleH - OVERLAP
	p.scene.Position = UDim2.fromOffset(PAD, sceneTop)
	p.scene.Size = UDim2.new(1, -2 * PAD, 1, -(sceneTop + foot - OVERLAP))
	local id, cutOut = pictureOf(show.card)
	p.picture.Visible = id ~= ""
	p.icon.Visible = id == ""
	if id ~= "" then
		if p.picture.Image ~= id then
			p.picture.Image = id
		end
		p.picture.ScaleType = if cutOut then Enum.ScaleType.Fit else Enum.ScaleType.Crop
		p.picture.Size = if cutOut then UDim2.fromScale(1, 1) else UDim2.new(1, -8, 1, -4 * OVERLAP)
		p.pictureShape.AspectRatio = if cutOut then 1 else FRAMED_SHAPE
		p.pictureEdge.Enabled = not cutOut
	elseif p.icon:GetAttribute("PassIcon") ~= show.card.icon then
		p.icon:SetAttribute("PassIcon", show.card.icon)
		Icons.draw(show.card.icon, p.icon)
	end
end

return table.freeze(PassPanel)
