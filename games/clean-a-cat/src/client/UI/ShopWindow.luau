--!strict
-- ShopWindow: the shop (issue 518 and 526 item 8), from Design-Agent's shop.html "passes" page. Behind the live switch
-- passes, off by default, the same switch as PassService on the server. Opened only from its HUD button, never by
-- itself.
--
--   ShopWindow.build(root)       makes the window once and returns its layer (UI registers "Shop")
--   ShopWindow.set(cards)        draws the pass cards (ShopViewRules.cards)
--   ShopWindow.onBuy(fn)         fn(key) when a pass's price button is pressed
--
-- One card per game pass: its picture, name, what it does in plain words and its real Robux price on the button,
-- shown before Roblox's own prompt opens. An owned pass says Owned and has no button. No coins are sold and nothing
-- says "hurry".
--
-- Switch shopRevamp (issue 1030, ShopViewRules.arrange): one featured card, bigger, on the left (the best pass not
-- owned), the rest in a two by two grid beside it with their pictures large and one short line each, and every price
-- in white words with an ink outline on the green button, so it reads on a phone. The Crates and Starter Pack pages join when bought crates (issue 514) and the starter pack (issue
-- 519) land. UI never fires remotes: ShopController asks the server, which opens Roblox's prompt.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AllPassesRules = require(Shared:WaitForChild("AllPassesRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LooksPackRules = require(Shared:WaitForChild("LooksPackRules"))
local PassInfoRules = require(Shared:WaitForChild("PassInfoRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))
local SaleRules = require(Shared:WaitForChild("SaleRules"))
local ShopPageRules = require(Shared:WaitForChild("ShopPageRules"))
local ShopTrackRules = require(Shared:WaitForChild("ShopTrackRules"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))
local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))
local StoreTabRules = require(Shared:WaitForChild("StoreTabRules"))

local ButtonInk = require(script.Parent:WaitForChild("ButtonInk"))
local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local CodesPage = require(script.Parent:WaitForChild("CodesPage"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local CrateOddsStrip = require(script.Parent:WaitForChild("CrateOddsStrip"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PadPop = require(script.Parent:WaitForChild("PadPop"))
local PassSales = require(script.Parent:WaitForChild("PassSales"))
local ShopLook = require(script.Parent:WaitForChild("ShopLook"))
local ShopPage = require(script.Parent:WaitForChild("ShopPage"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local TextRoom = require(script.Parent:WaitForChild("TextRoom"))
local Window = require(script.Parent:WaitForChild("Window"))

local ShopWindow = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
-- (shopLook) the buy buttons' face: Cat Cafe's gold with the switch on, else green; set on each redraw
local buyTop, buyBottom = GREEN_TOP, GREEN_BOTTOM
local PIC_TOP, PIC_BOTTOM = Color3.fromHex("FFF6D6"), Color3.fromHex("FFE7A8")
local BADGE_PINK = Color3.fromHex("FF7EB0")
local OWNED_GREEN = Color3.fromHex("2F9A63")

-- "Owned" on a white card: 3.6 to 1 in OWNED_GREEN, 5.4 in the windows' deeper tick green (issue 1463, inkReach).
local function ownedInk(): Color3
	return if LiveFlags.isOn(ButtonInk.FLAG) and LiveFlags.isOn(ButtonInk.REACH_FLAG)
		then ButtonInk.TICK_STRONG
		else OWNED_GREEN
end
local SALE_RED = Color3.fromHex("E83A3A") -- the launch sale's tag (issue 1032)
-- (switch redStrike, issue 1859, Derek 2026-12-06: "for the store where you have prices crossed out use a red line to
-- cross it out shows easier") the old price is crossed out by a red bar with a white rim, drawn over the words and
-- thick enough for a phone, in place of the thin line in the words' own pale colour.
local RED_STRIKE_FLAG = "redStrike"
local STRIKE_RED = Color3.fromHex("E0475B")
local STRIKE_THICK = 4 -- design px

-- (redStrike) The red bar over an old price's label.
local function strikeOver(label: GuiObject)
	local bar = Instance.new("Frame")
	bar.Name = "Strike"
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = STRIKE_RED
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.fromScale(0.5, 0.52)
	bar.Size = UDim2.new(1, 6, 0, STRIKE_THICK)
	bar.Rotation = -10
	bar.ZIndex = label.ZIndex + 1
	Kit.corner(bar, UDim.new(1, 0))
	local rim = Kit.stroke(bar, 1)
	rim.Color = Kit.WHITE
	bar.Parent = label
end

-- (smallFit, issue 3888) on a phone a pale number with an ink outline and the bar over it was one dark smudge: plain ink
-- digits with a thin bar and no rim read as the old price they are.
-- (strikeClear, issue 4301) the same on every screen: Derek's PC picture showed the same smudge.
local STRIKE_CLEAR_FLAG = "strikeClear"
local STRIKE_THIN = 2 -- design px
local function readStruck(label: TextLabel)
	label.TextColor3 = Kit.INK
	local outline = label:FindFirstChildOfClass("UIStroke")
	if outline then
		outline:Destroy()
	end
	local bar = label:FindFirstChild("Strike") :: Frame?
	if bar then
		bar.Size = UDim2.new(1, 6, 0, STRIKE_THIN)
		local rim = bar:FindFirstChildOfClass("UIStroke")
		if rim then
			rim:Destroy()
		end
	end
end

local STRUCK = "#DFFFD2" -- the struck regular price on the green button: pale, so the sale price reads first
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local SHORT_SHIFT = 8 -- design px below the middle on a short screen (Window's default is 33)
local MIN_TAP = 44 -- real px

-- Sizes in design pixels: full, then compact for a short screen (a phone held sideways).
local SIZES = {
	full = {
		width = 1080,
		band = 72,
		title = 38,
		badge = 96,
		pad = 20,
		gap = 12,
		cardH = 300,
		pic = 96,
		picIcon = 58,
		tag = 20,
		name = 21,
		text = 16,
		textLines = 3,
		buy = 52,
		buyText = 22,
	},
	short = {
		width = 980,
		band = 56,
		title = 32,
		badge = 80,
		pad = 12,
		gap = 8,
		cardH = 276, -- three full lines of words on a phone (Sync's B6: 250 cut the last word)
		pic = 64,
		picIcon = 40,
		tag = 17,
		name = 19,
		text = 15,
		textLines = 3,
		buy = 52,
		buyText = 20,
	},
}
type Sizes = typeof(SIZES.full)

-- shopRevamp: design pixels, full then short.
local REVAMP = {
	full = {
		width = 1080,
		featured = 0.32,
		rowH = 150,
		gap = 12,
		name = 24,
		bigName = 30,
		line = 17,
		buy = 52,
		buyText = 24,
	},
	short = {
		width = 980,
		featured = 0.30,
		rowH = 126,
		gap = 8,
		name = 20,
		bigName = 26,
		line = 15,
		buy = 48,
		buyText = 22,
	},
}
type Revamp = typeof(REVAMP.full)
local FEATURE_EDGE = Color3.fromHex("FFB020") -- the featured card's gold edge (ink on its white card reads 12.4)

type Parts = {
	holder: Instance,
	window: Window.Window,
	pad: UIPadding,
	grid: Frame,
	gridLayout: UIListLayout,
	empty: TextLabel,
}

local parts: Parts? = nil
local cards: { ShopViewRules.Card } = {}
local buyListeners: { (key: string) -> () } = {}
local infoKey: string? = nil -- shopInfo: the pass whose info card is open
-- storeTabs (issue 1769): the tab shown (Featured each time the window opens), what the other tabs hold and who hears
-- a tap on a card that opens another window (a crate, the Starter Pack, the CatPass)
local storeTab = StoreTabRules.FIRST
local lastTab = StoreTabRules.FIRST -- (windowBack, issue 2771) the tab shown as the window last closed
local storeExtras: {
	crates: { any },
	starter: { price: number?, name: string }?,
	catPass: boolean,
	catPassPrice: number?,
	thankYouPrice: number?,
	everyPass: AllPassesRules.Card?,
	packs: { { key: string, price: number?, owned: boolean } }?,
} =
	{
		crates = {},
		starter = nil,
		catPass = false,
		catPassPrice = nil,
		thankYouPrice = nil,
		everyPass = nil,
	}
local nudgeTab: string? = nil -- (codesWalkUp) a tab to glow on the next draw: Codes, after the stand opened the Shop
local otherListeners: { (kind: string, key: string) -> () } = {}
local useListeners: { (use: string) -> () } = {} -- (shopFunnel, issue 2153) "tab" and "info": what a player did in the window

local function used(use: string)
	for _, fn in useListeners do
		fn(use)
	end
end

-- (shopTrack, issue 4610) who hears which tab shows and what is tapped (ShopWindow.onTrack), and the tab last told
local track: {
	listeners: { (what: string, key: string?, how: string?) -> () },
	tab: string?,
	told: { [string]: boolean }, -- (shopPage) the sections told since the Shop opened
	place: number, -- (shopPage) how far down the page stood as the Shop last closed
} =
	{ listeners = {}, tab = nil, told = {}, place = 0 }

-- (shopPage, issue 4752) the Shop is one page of sections, not tabs: `storeTab` is the section last landed on or seen
local function paged(): boolean
	return ShopPageRules.on(LiveFlags.isOn)
end

local function tell(what: string, key: string?, how: string?)
	if what == "tap" and key and paged() then
		-- a tap counts for the section its card is in, also when it came before that section counted as seen
		local id = ShopPage.sectionOf(key)
		if id and id ~= track.tab then
			track.tab = id
			track.told[id] = true
			tell("tab", id)
		end
	end
	for _, fn in track.listeners do
		fn(what, key, how)
	end
end

-- The tab showing, told once it has settled: a window that goes back to the Shop opens it first and picks its tab next.
local function tellTab()
	task.defer(function()
		local p = parts
		if p and p.window.layer.Visible and track.tab ~= storeTab then
			track.tab = storeTab
			track.told[storeTab] = true
			tell("tab", storeTab)
		end
	end)
end
-- (codes) the Codes tab: what is typed, the last answer and the player's used codes (each with its reward's picture)
local codeText = ""
local codeAnswer: CodesPage.Answer? = nil
local codesUsed: { CodesPage.Used } = {}
local codesDrawn = 0 -- (shopPage) counts what the Codes section has had to show
local redeemListeners: { (text: string) -> () } = {}
local CODE_GOOD = Color3.fromHex("2F9A63")
local CODE_BAD = Color3.fromHex("C8323C")
local redraw: () -> () -- below

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local TEXT_FLOOR = 19 -- Kit's MIN_TEXT: no text is drawn smaller
local ROOMY_INFO = 800 -- (shopRoomy) design px: a phone's info card is this wide, so its sentences take one line each

-- (shopRoomy, issue 4615) on a phone the Shop's words draw at the size their box was measured for: Roblox draws
-- Kit.minText's floor in screen px, a third larger, and the Every Pass info card ran off the screen's top and foot.
local function roomyShort(): boolean
	local _, short = Kit.screenScale()
	return short and LiveFlags.isOn(ShopLook.ROOMY_FLAG)
end

local function words(name: string, parent: Instance, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = size
	Kit.minText(label)
	if roomyShort() then
		SmallFit.keep(label, math.max(size, TEXT_FLOOR))
	end
	label.Parent = parent
	return label
end

local function list(parent: Instance, horizontal: boolean, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

-- (coinSideBySide, issue 2181) A greyed card: 3x Coins before 2x is owned. Grey face, a lock and the 2x picture in
-- place of Buy, and a tap only flashes the 2x card's rim; no prompt opens and nothing is bought.
local LOCK_TOP, LOCK_BOTTOM = Color3.fromHex("C9C9D1"), Color3.fromHex("A5A5B0")
local LOCK_CARD = Color3.fromHex("ECECF0")
local POINT_RIM = Color3.fromHex("FFB52E")

local function pointTo(key: string)
	local p = parts
	local target = if p then p.grid:FindFirstChild(key, true) else nil
	local edge = if target then target:FindFirstChildOfClass("UIStroke") :: UIStroke? else nil
	if edge == nil then
		return
	end
	local thickness, colour = edge.Thickness, edge.Color
	edge.Color = POINT_RIM
	edge.Thickness = thickness + 4
	TweenService:Create(edge, TweenInfo.new(1.2), { Thickness = thickness, Color = colour }):Play()
end

local function lockedButton(
	card: ShopViewRules.Card,
	parent: Instance,
	height: number,
	textSize: number,
	room: number
): GuiObject
	local need = ShopViewRules.NEEDS[card.key]
	local button = Window.button("Locked", "", parent, LOCK_TOP, LOCK_BOTTOM)
	button.Size = UDim2.new(1, 0, 0, height)
	button:SetAttribute("Says", `{card.name} needs 2x Coins first`)
	local row = frame("Needs", button)
	row.Size = UDim2.fromScale(1, 1)
	local rowList = list(row, true, 6)
	rowList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowList.VerticalAlignment = Enum.VerticalAlignment.Center
	local lock = frame("Lock", row)
	lock.LayoutOrder = 1
	lock.Size = UDim2.fromOffset(textSize + 4, textSize + 4)
	Icons.draw("Lock", lock)
	local need2x = frame("Need", row)
	need2x.LayoutOrder = 2
	need2x.Size = UDim2.fromOffset(height - 8, height - 8)
	Icons.draw("ShopCoins2x", need2x)
	if room >= 170 then
		local label = Kit.outlined("Words", row)
		label.LayoutOrder = 3
		label.TextSize = textSize
		label.Text = ShopViewRules.NEEDS_WORDS
	end
	button.Activated:Connect(function()
		if need then
			pointTo(need)
		end
	end)
	return button
end

local function drawCard(
	card: ShopViewRules.Card,
	order: number,
	s: Sizes,
	width: number,
	parent: Frame
)
	local c = frame(card.key, parent)
	c.LayoutOrder = order
	c.Size = UDim2.fromOffset(width, s.cardH)
	c.BackgroundTransparency = 0
	c.BackgroundColor3 = if card.locked then LOCK_CARD else Kit.WHITE
	Kit.corner(c, UDim.new(0, 18))
	local edge = Kit.stroke(c, 3)
	edge.Color = Kit.line()
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 12), UDim.new(0, 10)
	pad.Parent = c
	local column = list(c, false, 6)
	column.HorizontalAlignment = Enum.HorizontalAlignment.Center

	-- the picture on a warm tile, with its x2 or +1 tag
	local pic = frame("Pic", c)
	pic.LayoutOrder = 1
	pic.Size = UDim2.fromOffset(s.pic, s.pic)
	pic.BackgroundTransparency = 0
	pic.BackgroundColor3 = Kit.WHITE
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new(PIC_TOP, PIC_BOTTOM)
	tint.Parent = pic
	Kit.corner(pic, UDim.new(0, 20))
	Kit.stroke(pic, 3)
	local icon = frame("Icon", pic)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromOffset(s.picIcon, s.picIcon)
	Icons.draw(card.icon, icon, card.locked)
	local badge = card.badge
	if badge then
		local tag = frame("Tag", pic)
		tag.AnchorPoint = Vector2.new(1, 1)
		tag.Position = UDim2.new(1, 8, 1, 8)
		tag.AutomaticSize = Enum.AutomaticSize.X
		tag.Size = UDim2.fromOffset(0, s.tag + 8)
		tag.BackgroundTransparency = 0
		tag.BackgroundColor3 = BADGE_PINK
		tag.ZIndex = 3
		Kit.corner(tag, UDim.new(0, 10))
		local ring = Kit.stroke(tag, 3)
		ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local tagPad = Instance.new("UIPadding")
		tagPad.PaddingLeft, tagPad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
		tagPad.Parent = tag
		local label = Kit.outlined("Text", tag)
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = UDim2.fromScale(0, 0.5)
		label.TextSize = s.tag
		label.ZIndex = 3
		label.Text = badge
	end

	local name = words("Name", c, s.name)
	name.LayoutOrder = 2
	name.Size = UDim2.new(1, 0, 0, s.name + 6)
	Kit.shrinkToFit(name, s.name)
	name.Text = card.name

	local what = words("What", c, s.text)
	what.LayoutOrder = 3
	what.FontFace = Kit.BODY_FACE
	what.TextColor3 = Kit.INK_SOFT
	what.TextWrapped = true
	what.TextYAlignment = Enum.TextYAlignment.Top
	local buyH = Kit.tapSize(s.buy)
	-- the words take what is left between the name and the button
	what.Size = UDim2.new(1, 0, 0, s.cardH - 22 - s.pic - (s.name + 6) - buyH - 18)
	what.Text = card.text

	if card.locked then
		local locked = lockedButton(card, c, buyH, s.buyText, width)
		locked.LayoutOrder = 4
	elseif card.owned then
		local owned = frame("Owned", c)
		owned.LayoutOrder = 4
		owned.Size = UDim2.new(1, 0, 0, buyH)
		local ownedList = list(owned, true, 6)
		ownedList.HorizontalAlignment = Enum.HorizontalAlignment.Center
		ownedList.VerticalAlignment = Enum.VerticalAlignment.Center
		local tick = frame("Tick", owned)
		tick.LayoutOrder = 1
		tick.Size = UDim2.fromOffset(s.buyText + 6, s.buyText + 6)
		Icons.draw("Check", tick)
		local label = words("Label", owned, s.buyText)
		label.LayoutOrder = 2
		label.TextColor3 = ownedInk()
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Size = UDim2.fromOffset(0, buyH)
		label.Text = "Owned"
	else
		local buy =
			Window.button("Buy", ShopViewRules.priceText(card.price), c, GREEN_TOP, GREEN_BOTTOM)
		buy.LayoutOrder = 4
		buy.Size = UDim2.new(1, 0, 0, buyH)
		buy.TextSize = s.buyText
		buy:SetAttribute("Says", `Buy {card.name} for {card.price} Robux`)
		buy:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
		local was = card.was
		if was then
			-- launchSale (issue 1032, Derek: "the classic redline cut through old pricing with the new pricing there"):
			-- the true regular price struck through before the sale price, and a red tag on the picture
			buy.RichText = true
			buy.Text =
				`<font color="{STRUCK}"><s>{was}</s></font> {ShopViewRules.priceText(card.price)}`
			buy:SetAttribute("Says", `Buy {card.name} for {card.price} Robux, was {was}`)
			buy.TextSize = s.buyText - 2 -- two prices on one button
			local sale = frame("Sale", pic)
			sale.AnchorPoint = Vector2.new(0, 0)
			sale.Position = UDim2.fromOffset(-8, -8)
			sale.AutomaticSize = Enum.AutomaticSize.X
			sale.Size = UDim2.fromOffset(0, s.tag + 8)
			sale.BackgroundTransparency = 0
			sale.BackgroundColor3 = SALE_RED
			sale.ZIndex = 3
			Kit.corner(sale, UDim.new(0, 10))
			Kit.stroke(sale, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			local salePad = Instance.new("UIPadding")
			salePad.PaddingLeft, salePad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
			salePad.Parent = sale
			local saleText = Kit.outlined("Text", sale)
			saleText.AnchorPoint = Vector2.new(0, 0.5)
			saleText.Position = UDim2.fromScale(0, 0.5)
			saleText.TextSize = s.tag
			Kit.keepSmall(saleText, math.max(s.tag, Kit.MIN_TEXT)) -- (bigTextTrue, issue 4512) on the picture
			saleText.ZIndex = 3
			saleText.Text = card.off or SaleRules.labelOf(LiveFlags.isOn) -- the real saving (issue 2689)
		end
		local key = card.key
		buy.Activated:Connect(function()
			tell("tap", key, "buy")
			for _, listener in buyListeners do
				task.spawn(listener, key)
			end
		end)
	end
end

-- shopRevamp: the price button, its words white with an ink outline (Kit.outlined) so they read on the green.
-- `room` is the button's width in design px: the price row is fitted to it (ShopViewRules.fitPrice, issue 1150).
local function measure(text: string, size: number): number
	return math.ceil(TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X)
end

local function priceButton(
	card: ShopViewRules.Card,
	parent: Instance,
	height: number,
	textSize: number,
	room: number,
	onTap: (() -> ())?
): GuiObject
	if card.locked then
		return lockedButton(card, parent, height, textSize, room)
	end
	if card.owned then
		local owned = frame("Owned", parent)
		owned.Size = UDim2.new(1, 0, 0, height)
		local ownedList = list(owned, true, 6)
		ownedList.HorizontalAlignment = Enum.HorizontalAlignment.Center
		ownedList.VerticalAlignment = Enum.VerticalAlignment.Center
		local tick = frame("Tick", owned)
		tick.LayoutOrder = 1
		tick.Size = UDim2.fromOffset(textSize + 6, textSize + 6)
		Icons.draw("Check", tick)
		local label = words("Label", owned, textSize)
		label.LayoutOrder = 2
		label.TextColor3 = ownedInk()
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Size = UDim2.fromOffset(0, height)
		if roomyShort() then
			-- as the prices below: the row's button side has no room for a larger text size
			SmallFit.hold(label, math.max(textSize, TEXT_FLOOR))
		end
		label.Text = if LiveFlags.isOn(StoreTabRules.FLAG)
			then StoreTabRules.OWNED_WORD
			else "Owned"
		return owned
	end
	local buy = Window.button("Buy", "", parent, buyTop, buyBottom)
	buy:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
	buy.Size = UDim2.new(1, 0, 0, height)
	buy:SetAttribute("Says", `Buy {card.name} for {card.price} Robux`)
	local was = card.was
	local priceSize, wasSize, gap = ShopViewRules.fitPrice(was, card.price, textSize, room, measure)
	-- (bigTextTrue, issue 4512) on a phone the prices keep their normal size with Roblox's bigger text, as the button
	-- has no room for more: grown, the struck price went or the two ran into each other
	local _, short = Kit.screenScale()
	if short and Comfort.textAdded() > 0 then
		priceSize = Kit.keepText(priceSize)
		wasSize = Kit.keepText(wasSize)
	end
	local row = frame("Price", buy)
	row.Size = UDim2.fromScale(1, 1)
	local rowList = list(row, true, gap)
	rowList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowList.VerticalAlignment = Enum.VerticalAlignment.Center
	local struck: TextLabel? = nil
	if was then
		struck = Kit.outlined("Was", row)
		local label = struck :: TextLabel
		label.LayoutOrder = 1
		label.RichText = true
		label.TextSize = wasSize
		label.TextColor3 = Color3.fromHex(string.sub(STRUCK, 2))
		if LiveFlags.isOn(RED_STRIKE_FLAG) then
			label.Text = tostring(was)
			strikeOver(label)
			if SmallFit.short() or LiveFlags.isOn(STRIKE_CLEAR_FLAG) then
				readStruck(label)
			end
		else
			label.Text = `<s>{was}</s>`
		end
		buy:SetAttribute("Says", `Buy {card.name} for {card.price} Robux, was {was}`)
	end
	local price = Kit.outlined("Robux", row)
	price.LayoutOrder = 2
	price.TextSize = priceSize
	if roomyShort() then
		-- before the words go in: TextInkPlugs' copies take the floor along with them
		-- a player's larger text size does not grow them: the button beside the words has no room for it
		-- (bigTextTrue took it off above already)
		local grow = if Comfort.textAdded() > 0 then 1 else SmallFit.grow(priceSize)
		SmallFit.keep(price, math.floor(priceSize / grow))
		priceSize = price.TextSize
		if struck then
			SmallFit.keep(struck, math.floor(wasSize / grow))
		end
	end
	price.Text = ShopViewRules.priceText(card.price)
	-- fitPrice measures with TextService at the design size; the drawn row can still come out a little wider (the
	-- outline, the font's side bearings, Roblox's own text drawing on a phone) and a player who picked a larger text
	-- size gets bigger words (Roblox scales fixed-size text by its own factors). So the row is checked as drawn, one
	-- step per layout change: the gap narrows, then the price steps down to the floor, then the two prices stack (the
	-- struck one above), and only if a stack does not fit either does the struck price go. The sale tag on the
	-- picture still says the price is cut, and the price itself always shows (issues 1150, 1172: on an iPhone 7 the
	-- struck price went on three of four side cards at the default text size).
	if struck then
		local wasLabel = struck
		local stacked = false
		local function fit()
			if not wasLabel.Visible or buy.AbsoluteSize.X <= 0 then
				return
			end
			local scale = Kit.screenScale()
			local content = rowList.AbsoluteContentSize
			local wide = content.X + 2 * ShopViewRules.PAD * scale > buy.AbsoluteSize.X
			local tall = content.Y > buy.AbsoluteSize.Y
			if not wide and not tall then
				return
			end
			local narrow = ShopViewRules.GAPS[#ShopViewRules.GAPS]
			if not stacked and rowList.Padding.Offset > narrow then
				rowList.Padding = UDim.new(0, narrow)
			elseif price.TextSize > ShopViewRules.FLOOR then
				price.TextSize -= 1
			elseif not stacked then
				stacked = true
				rowList.FillDirection = Enum.FillDirection.Vertical
				rowList.Padding = UDim.new(0, 0)
				price.TextSize = priceSize
			else
				wasLabel.Visible = false
			end
		end
		rowList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
		buy:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		task.defer(fit)
	end
	local key = card.key
	buy.Activated:Connect(function()
		if onTap then
			onTap()
			return
		end
		tell("tap", key, "buy")
		for _, listener in buyListeners do
			task.spawn(listener, key)
		end
	end)
	return buy
end

-- shopRevamp: the picture on its warm tile, with the sale tag when on sale.
local function picture(
	card: ShopViewRules.Card,
	parent: Instance,
	size: number,
	tagSize: number
): Frame
	local pic = frame("Pic", parent)
	pic.Size = UDim2.fromOffset(size, size)
	pic.BackgroundTransparency = 0
	pic.BackgroundColor3 = Kit.WHITE
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new(PIC_TOP, PIC_BOTTOM)
	tint.Parent = pic
	Kit.corner(pic, UDim.new(0, 20))
	Kit.stroke(pic, 3)
	local icon = frame("Icon", pic)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.9, 0.9)
	Icons.draw(card.icon, icon, card.locked)
	if card.locked then
		tint.Color = ColorSequence.new(LOCK_TOP, LOCK_BOTTOM)
		local lock = frame("LockMark", pic)
		lock.AnchorPoint = Vector2.new(1, 1)
		lock.Position = UDim2.new(1, 6, 1, 6)
		lock.Size = UDim2.fromOffset(math.max(24, size // 3), math.max(24, size // 3))
		lock.ZIndex = 3
		Icons.draw("Lock", lock)
	end
	if card.was and not card.owned then
		local sale = frame("Sale", pic)
		sale.Position = UDim2.fromOffset(-8, -8)
		sale.AutomaticSize = Enum.AutomaticSize.X
		sale.Size = UDim2.fromOffset(0, tagSize + 8)
		sale.BackgroundTransparency = 0
		sale.BackgroundColor3 = SALE_RED
		sale.ZIndex = 3
		Kit.corner(sale, UDim.new(0, 10))
		Kit.stroke(sale, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local salePad = Instance.new("UIPadding")
		salePad.PaddingLeft, salePad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
		salePad.Parent = sale
		local saleText = Kit.outlined("Text", sale)
		saleText.AnchorPoint = Vector2.new(0, 0.5)
		saleText.Position = UDim2.fromScale(0, 0.5)
		saleText.TextSize = tagSize
		saleText.ZIndex = 3
		saleText.Text = card.off or SaleRules.labelOf(LiveFlags.isOn) -- the real saving (issue 2689)
	end
	return pic
end

local function cardFrame(
	name: string,
	parent: Instance,
	size: UDim2,
	edgeColour: Color3,
	thick: number
): Frame
	local c = frame(name, parent)
	c.Size = size
	c.BackgroundTransparency = 0
	c.BackgroundColor3 = Kit.WHITE
	Kit.corner(c, UDim.new(0, 18))
	local edge = Kit.stroke(c, thick)
	edge.Color = edgeColour
	return c
end

-- shopInfo (issue 1255): the round "i" in a card's top-right corner. It only opens the info card; buying stays on the
-- price button. Its tap area keeps MIN_TAP real px.
local INFO_DOT = 30 -- design px
local function infoDot(card: ShopViewRules.Card, parent: Instance)
	if
		not LiveFlags.isOn(ShopViewRules.INFO_FLAG)
		or ShopViewRules.infoOf(card.key, LiveFlags.isOn) == nil
	then
		return
	end
	local reach = Kit.tapSize(INFO_DOT + 8)
	local info = Instance.new("TextButton")
	info.Name = "Info"
	info.Text = ""
	info.AutoButtonColor = false
	info.BackgroundTransparency = 1
	info.AnchorPoint = Vector2.new(1, 0)
	info.Position = UDim2.new(1, 6, 0, -12) -- hangs on the card's corner, so the name keeps its whole width
	info.Size = UDim2.fromOffset(reach, reach)
	info.ZIndex = 6
	info:SetAttribute("Says", `{card.name}: what it does`)
	info:SetAttribute("InfoOf", card.key) -- (padPops) where a controller's selection goes back to
	local dot = Instance.new("TextLabel")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(1, 0)
	dot.Position = UDim2.fromScale(1, 0)
	dot.Size = UDim2.fromOffset(INFO_DOT, INFO_DOT)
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
	info.Parent = parent
	info.Activated:Connect(function()
		infoKey = card.key
		used("info")
		tell("tap", card.key, "info")
		redraw()
	end)
end

-- shopInfo: the info card over the shop: the pass's name, at most three lines, Close. No price and no Buy.
local function drawInfo(p: Parts, s: Sizes, width: number)
	local old = p.holder:FindFirstChild("InfoCard") :: GuiObject?
	local key = infoKey
	if old then
		local from: GuiObject? = nil
		if key == nil then
			for _, item in p.grid:GetDescendants() do
				if
					item:IsA("GuiObject")
					and item.Name == "Info"
					and item:GetAttribute("InfoOf") == old:GetAttribute("InfoOf")
				then
					from = item :: GuiObject
				end
			end
		end
		PadPop.close(old, from)
		old:Destroy()
	end
	local info = if key then ShopViewRules.infoOf(key, LiveFlags.isOn) else nil
	if key == nil or info == nil or not LiveFlags.isOn(ShopViewRules.INFO_FLAG) then
		infoKey = nil
		return
	end
	local name = key
	for _, card in cards do
		if card.key == key then
			name = card.name
		end
	end
	-- (passInfo) a pack's or Every Pass's name is not on the pass cards
	local pack = LooksPackRules.packOf(key)
	if pack then
		name = pack.name
	elseif key == AllPassesRules.KEY then
		name = AllPassesRules.NAME
	end
	local layer = frame("InfoCard", p.holder)
	TextRoom.hold(layer) -- (bigTextTrue, issue 4512) grown, a phone's card ran off the screen with its Close button
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 20
	layer:SetAttribute("InfoOf", key)
	local dim = frame("Backdrop", layer) -- takes presses so a tap beside the card does not reach the cards below
	-- (shopTrue, issue 4366) three times the holder: the Shop sits low on a phone with a notch, and at one and a half a
	-- lighter band with a hard edge showed along the top of the screen
	local reach = if LiveFlags.isOn(StoreTabRules.TRUE_FLAG) then 3 else 1.5
	dim.Size = UDim2.fromScale(reach, reach)
	dim.AnchorPoint = Vector2.new(0.5, 0.5)
	dim.Position = UDim2.fromScale(0.5, 0.5)
	dim.BackgroundColor3 = Kit.INK
	dim:SetAttribute("WarmDim", true) -- (warmTheme, issue 2543) a plain charcoal dim, not a purple tint
	dim.BackgroundTransparency = 0.5
	dim.Active = true
	dim.ZIndex = 20
	-- (tapOutBack, issue 4140) a tap on the dim beside the info card closes the card, back to the Shop under it, as
	-- its Close does
	local tapBack = LiveFlags.isOn(require(Shared:WaitForChild("WindowBackRules")).DIM_FLAG)
	if tapBack then
		local dimTap = Instance.new("TextButton")
		dimTap.Name = "DimTap"
		dimTap.Size = UDim2.fromScale(1, 1)
		dimTap.BackgroundTransparency = 1
		dimTap.AutoButtonColor = false
		dimTap.Text = ""
		dimTap.Selectable = false
		dimTap.ZIndex = 20
		dimTap.Parent = dim
		dimTap.Activated:Connect(function()
			infoKey = nil
			redraw()
		end)
		-- The dim is `reach` times the window's holder, so it runs past the screen's edges and under Roblox's top bar.
		-- The button keeps to the window's own dim button (the screen below the top bar), else to the holder.
		local windowLayer = p.holder.Parent
		local windowDim = if windowLayer then windowLayer:FindFirstChild("Backdrop") else nil
		local screenTap = if windowDim then windowDim:FindFirstChild("DimTap") else nil
		local function keepOnScreen()
			local own = dim.AbsoluteSize
			if screenTap and screenTap:IsA("GuiObject") and own.X > 0 and own.Y > 0 then
				local at = screenTap.AbsolutePosition - dim.AbsolutePosition
				local size = screenTap.AbsoluteSize
				dimTap.Position = UDim2.fromScale(at.X / own.X, at.Y / own.Y)
				dimTap.Size = UDim2.fromScale(size.X / own.X, size.Y / own.Y)
			else
				local inset = (1 - 1 / reach) / 2
				dimTap.Position = UDim2.fromScale(inset, inset)
				dimTap.Size = UDim2.fromScale(1 / reach, 1 / reach)
			end
		end
		dim:GetPropertyChangedSignal("AbsoluteSize"):Connect(keepOnScreen)
		dim:GetPropertyChangedSignal("AbsolutePosition"):Connect(keepOnScreen)
		if screenTap and screenTap:IsA("GuiObject") then
			screenTap:GetPropertyChangedSignal("AbsoluteSize"):Connect(keepOnScreen)
			screenTap:GetPropertyChangedSignal("AbsolutePosition"):Connect(keepOnScreen)
		end
		keepOnScreen()
	end
	local cardW = math.min(width - 2 * s.pad, if roomyShort() then ROOMY_INFO else 560)
	local card = frame("Card", layer)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(cardW, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	card.ZIndex = 21
	Kit.corner(card, UDim.new(0, 20))
	Kit.stroke(card, 4)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 14), UDim.new(0, 14)
	pad.Parent = card
	local column = list(card, false, 8)
	column.HorizontalAlignment = Enum.HorizontalAlignment.Center
	if tapBack then
		-- (tapOutBack) a blank button behind the card, kept at the card's size, so a tap on the card's own blank
		-- space never reaches the dim's button (a Frame, even an Active one, lets a tap through to a button below)
		local sink = Instance.new("TextButton")
		sink.Name = "Sink"
		sink.AnchorPoint = Vector2.new(0.5, 0.5)
		sink.Position = UDim2.fromScale(0.5, 0.5)
		sink.BackgroundTransparency = 1
		sink.AutoButtonColor = false
		sink.Text = ""
		sink.Selectable = false
		sink.ZIndex = 20
		sink.Parent = layer
		local function follow()
			local room = layer.AbsoluteSize
			if room.X > 0 and room.Y > 0 then
				sink.Size =
					UDim2.fromScale(card.AbsoluteSize.X / room.X, card.AbsoluteSize.Y / room.Y)
			end
		end
		card:GetPropertyChangedSignal("AbsoluteSize"):Connect(follow)
		layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(follow)
		follow()
	end
	local title = words("Title", card, s.name + 4)
	title.LayoutOrder = 1
	title.ZIndex = 22
	title.Size = UDim2.new(1, 0, 0, s.name + 8)
	Kit.shrinkToFit(title, s.name + 4)
	title.Text = name
	-- (passInfo, issue 3388) a row of pictures of what you get, each with its short word under it
	local pics = info.pics
	local lineCap = #info.lines
	-- (bigTextTrue, issue 4512) a card of several pictures has no room left on a phone for words at the text floor
	-- (19 screen px): they draw at the 14 px it stands for there, so the card and its Close stay on the screen
	local tight = pics ~= nil and #pics > 1 and TextRoom.holds(layer)
	if pics and #pics > 0 then
		local shortScreen = (p.holder :: GuiObject).AbsoluteSize.Y < 420
		local gap = 8
		local across = math.min(#pics, if shortScreen then PassInfoRules.MAX_PICS else 4)
		local room = cardW - 32
		local tile = math.clamp(
			(room - (across - 1) * gap) // across,
			if shortScreen then 44 else 52,
			if shortScreen then 56 else 92
		)
		local cellW = (room - (across - 1) * gap) // across
		tile = math.min(tile, cellW)
		local labelSize = s.name - 6
		local labelH = 2 * labelSize + 4 -- a word like "Heart shades" wraps to two lines instead of being cut
		if LiveFlags.isOn(StoreTabRules.TRUE_FLAG) then
			-- (shopTrue, issue 4366) room for two lines as they are drawn, never under the text floor and as big as the
			-- player's text size asks: the second line touched the sentence under it
			labelH = math.max(
				labelH,
				math.ceil(2 * math.max(Kit.drawnSize(labelSize), TEXT_FLOOR) * 1.15) + 4
			)
		end
		if TextRoom.holds(layer) then
			-- (bigTextTrue, issue 4512) held at their normal size the words need less, and one line when all of them fit
			local drawn = math.max(labelSize, if tight then TEXT_FLOOR else Kit.floorSize())
			local lines = 1
			for _, one in pics do
				if measure(one.label, drawn) > cellW then
					lines = 2
				end
			end
			labelH = math.ceil(lines * drawn * 1.15) + 4
		end
		if roomyShort() then
			-- (shopRoomy) one line under the pictures when every word fits on one
			local lines = 1
			for _, one in pics do
				if measure(one.label, TEXT_FLOOR) + 4 > cellW then
					lines = 2
				end
			end
			labelH = math.ceil(lines * TEXT_FLOOR * 1.15) + 4
		end
		local strip = frame("Pics", card)
		strip.LayoutOrder = 2
		strip.ZIndex = 22
		local rows = math.ceil(#pics / across)
		strip.Size = UDim2.new(1, 0, 0, rows * (tile + labelH + 2) + (rows - 1) * gap) -- set, so the words below never ride up
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.fromOffset(cellW, tile + labelH + 2)
		grid.CellPadding = UDim2.fromOffset(gap, gap)
		grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = strip
		for index, one in pics do
			local cell = frame("Pic", strip)
			cell.LayoutOrder = index
			cell.ZIndex = 22
			local box = frame("Box", cell)
			box.AnchorPoint = Vector2.new(0.5, 0)
			box.Position = UDim2.fromScale(0.5, 0)
			box.Size = UDim2.fromOffset(tile, tile)
			box.BackgroundTransparency = 0
			box.BackgroundColor3 = Kit.WHITE
			box.ZIndex = 22
			local tint = Instance.new("UIGradient")
			tint.Rotation = 90
			tint.Color = ColorSequence.new(PIC_TOP, PIC_BOTTOM)
			tint.Parent = box
			Kit.corner(box, UDim.new(0, 14))
			Kit.stroke(box, 2)
			local icon = frame("Icon", box)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5)
			icon.Size = UDim2.fromScale(0.9, 0.9)
			icon.ZIndex = 23
			Icons.draw(one.icon, icon)
			local label = words("Label", cell, labelSize)
			label.Position = UDim2.fromOffset(0, tile + 2)
			label.Size = UDim2.new(1, 0, 0, labelH)
			label.ZIndex = 22
			label.TextWrapped = true
			label.TextYAlignment = Enum.TextYAlignment.Top
			if tight then
				Kit.keepSmall(label, math.max(labelSize, TEXT_FLOOR))
			end
			label.Text = one.label
		end
		if shortScreen then
			lineCap = math.min(lineCap, 3)
		end
	end
	for index, line in info.lines do
		if index > lineCap then
			break
		end
		line = PlainWordsRules.now(line)
		local row = words("Line", card, s.name - 2)
		row.LayoutOrder = 2 + index
		row.ZIndex = 22
		row.FontFace = Kit.BODY_FACE
		row.TextWrapped = true
		row.AutomaticSize = Enum.AutomaticSize.Y
		row.Size = UDim2.fromScale(1, 0)
		if tight then
			Kit.keepSmall(row, math.max(s.name - 2, TEXT_FLOOR))
		end
		row.Text = line
	end
	local close = Window.button("Close", "Close", card, GREEN_TOP, GREEN_BOTTOM)
	close.LayoutOrder = 10
	close.ZIndex = 22
	close.TextSize = s.buyText
	close.Size = UDim2.fromOffset(160, Kit.tapSize(s.buy - 6))
	if LiveFlags.isOn("infoClosePic") then
		-- (infoClosePic, issue 4268, off by default) a tick on the info card's Close: done reading
		ButtonPic.set(close, "Check", ButtonPic.side(Kit.tapSize(s.buy - 6)))
	end
	close.Activated:Connect(function()
		infoKey = nil
		redraw()
	end)
	ButtonInk.watch(card, ButtonInk.REACH_FLAG) -- the info card is not on the window's card (issue 1463)
	-- (padPops, issue 4378) a controller's selection sits on Close, and B closes this card, not the Shop
	PadPop.open(layer, close, function()
		infoKey = nil
		redraw()
	end)
end

-- shopRevamp: the featured card (tall, picture on top) and the small ones (picture on the left).
local function drawRevamp(p: Parts, r: Revamp, s: Sizes, inner: number)
	local featured, rest = ShopViewRules.arrange(cards)
	if #cards > Passes.SHOP_CARDS then
		-- (coinSideBySide) six cards: no featured card, all of them equal in shop order in three columns, so 2x and
		-- 3x Coins sit side by side first and every name still fits a small phone
		featured, rest = nil, cards
	end
	local buyH = Kit.tapSize(r.buy)
	local totalH = 2 * r.rowH + r.gap
	p.grid.Size = UDim2.new(1, 0, 0, totalH + 10)
	p.gridLayout.Padding = UDim.new(0, r.gap)
	local featureW = if featured then math.floor(inner * r.featured) else 0
	if featured then
		local c =
			cardFrame(featured.key, p.grid, UDim2.fromOffset(featureW, totalH), FEATURE_EDGE, 5)
		c.LayoutOrder = 1
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
		pad.Parent = c
		local column = list(c, false, 4)
		column.HorizontalAlignment = Enum.HorizontalAlignment.Center
		local picSize =
			math.min(featureW - 24, totalH - 24 - (r.bigName + 6) - (r.line + 4) - buyH - 12)
		local pic = picture(featured, c, picSize, s.tag)
		pic.LayoutOrder = 1
		local name = words("Name", c, r.bigName)
		name.LayoutOrder = 2
		name.Size = UDim2.new(1, 0, 0, r.bigName + 6)
		Kit.shrinkToFit(name, r.bigName)
		name.Text = featured.name
		local line = words("What", c, r.line)
		line.LayoutOrder = 3
		line.FontFace = Kit.BODY_FACE
		line.Size = UDim2.new(1, 0, 0, r.line + 4)
		Kit.shrinkToFit(line, r.line)
		line.Text = ShopViewRules.lineOf(featured, LiveFlags.isOn)
		local buy = priceButton(featured, c, buyH, r.buyText, featureW - 24)
		buy.LayoutOrder = 4
		infoDot(featured, pic) -- the card itself has a list layout; the picture's corner is free
	end
	local side = frame("Rest", p.grid)
	side.LayoutOrder = 2
	local sideW = inner - featureW - (if featured then r.gap else 0)
	side.Size = UDim2.fromOffset(sideW, totalH)
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.CellPadding = UDim2.fromOffset(r.gap, r.gap)
	-- Two rows always: the shop shows five cards at most (Passes.SHOP_CARDS, one rung of the coin ladder), so the
	-- side holds four in a two by two grid. Should a sixth card ever come, a third column keeps every card's name,
	-- line and Buy inside two rows instead of squeezing a third row under the button (Review-QA, PR 1107).
	local columns = if featured and #rest <= 4 then 2 else math.max(3, math.ceil(#rest / 2))
	local rows = 2
	local cellH = math.floor((totalH - (rows - 1) * r.gap) / rows)
	local cellW = math.floor((sideW - (columns - 1) * r.gap) / columns)
	gridLayout.CellSize = UDim2.fromOffset(cellW, cellH)
	gridLayout.Parent = side
	for index, card in rest do
		local c = cardFrame(card.key, side, UDim2.new(), Kit.INK, 3)
		c.LayoutOrder = index
		if card.locked then
			c.BackgroundColor3 = LOCK_CARD -- coinSideBySide: greyed until 2x is owned
		end
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
		pad.Parent = c
		-- (issue 1598) on a narrow card the picture gives up room before the name or the line ever runs past the edge
		local textNeed = math.max(
			measure(card.name, r.name),
			-- the line is drawn in the body face, which runs about a fifth wider than the measured title font
			math.ceil(measure(ShopViewRules.lineOf(card, LiveFlags.isOn), r.line) * 1.2)
		) + 6
		local picSize =
			math.floor(math.clamp(cellW - 16 - 8 - textNeed, (cellH - 16) * 0.6, cellH - 16))
		local pic = picture(card, c, picSize, s.tag)
		local right = frame("Right", c)
		right.Position = UDim2.fromOffset(picSize + 8, 0)
		right.Size = UDim2.new(1, -(picSize + 8), 1, 0)
		local stack = list(right, false, 2)
		stack.VerticalAlignment = Enum.VerticalAlignment.Center
		local name = words("Name", right, r.name)
		name.LayoutOrder = 1
		name.Size = UDim2.new(1, 0, 0, r.name + 4)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Text = card.name
		Kit.shrinkToFit(name, r.name) -- (issue 1598) after the words are in, so it measures them
		local line = words("What", right, r.line)
		line.LayoutOrder = 2
		line.FontFace = Kit.BODY_FACE
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.Size = UDim2.new(1, 0, 0, r.line + 4)
		line.Text = ShopViewRules.lineOf(card, LiveFlags.isOn)
		Kit.shrinkToFit(line, r.line)
		local buy = priceButton(card, right, buyH, r.buyText, cellW - 16 - (picSize + 8))
		buy.LayoutOrder = 3
		-- (issue 1598) on the picture's corner, as the featured card's: on the card's corner it sat on the name
		infoDot(card, pic)
	end
end

-- storeTabs (issue 1769, StoreTabRules): design px, full then short.
local STORE = {
	full = {
		height = 440,
		tabCol = 92,
		tab = 60,
		tabWord = 16,
		gap = 12,
		cardH = 200,
		name = 20,
		buy = 48,
		buyText = 21,
	},
	-- a phone: every tap is at least 44 real px, about 80 design px, so the tabs scroll when they do not all fit
	short = {
		height = 320,
		tabCol = 72,
		tab = 44,
		tabWord = 0,
		gap = 8,
		cardH = 160,
		name = 18,
		buy = 44,
		buyText = 19,
	},
}
type Store = typeof(STORE.full)
local TAB_ON = Color3.fromHex("FFD34D") -- the picked tab's fill (ink on it reads well above 4.5)

-- An entry as a shop card, for the price button and the picture (a price of 0 when Roblox's is not known yet).
local function asCard(entry: StoreTabRules.Entry): ShopViewRules.Card
	return {
		key = entry.key,
		name = entry.name,
		text = "",
		icon = entry.icon,
		badge = nil,
		price = entry.price or 0,
		owned = entry.owned,
		was = entry.was,
		off = entry.off,
		locked = entry.locked,
	}
end

local function tellOther(kind: string, key: string)
	tell("tap", key, ShopTrackRules.howOf(kind, StarterViewRules.BUY_KIND))
	for _, listener in otherListeners do
		task.spawn(listener, kind, key)
	end
end

-- (starterBuyNow, issue 4139) the "i" on a Starter Pack card: it opens the Starter Pack window, where every item and
-- the worth line are. Nothing is drawn with the switch off.
local function starterDot(entry: StoreTabRules.Entry, pic: GuiObject)
	if not LiveFlags.isOn(StarterViewRules.BUY_NOW_FLAG) then
		return
	end
	local dot = CrateOddsStrip.dot(pic, entry.name, function()
		used("info")
		tellOther(entry.kind, entry.key)
	end)
	dot:SetAttribute("Says", StarterViewRules.INFO_SAYS)
end

-- The card's button: a pass buys (Roblox's prompt), anything else opens its own window. A crate opens the crate
-- window, where its chances show before its buy button (rule 9); the CatPass opens its window (one place to buy).
-- `height` is the button's (already a tap's size), `textSize` its price's words.
local function entryButton(
	entry: StoreTabRules.Entry,
	parent: Instance,
	height: number,
	textSize: number,
	room: number
): GuiObject
	local card = asCard(entry)
	if entry.kind == "pass" or entry.kind == "everypass" then
		if entry.kind == "everypass" then
			-- (allPasses) buys like a pass; the struck number is the real one by one total, only on the button
			card.was = entry.each
		end
		local button = priceButton(card, parent, height, textSize, room)
		local label = button:FindFirstChild("Label") :: TextLabel?
		if entry.filler and label then
			-- (featuredFull) an owned card keeping Featured full: a tick and "Owned" under the item, never a buy
			label.Text = StoreTabRules.FILLER_WORD
			button:SetAttribute("Says", `{entry.name}, owned`)
		end
		return button
	elseif entry.kind == "pack" then
		-- (looksPacks) the price buys (the server opens Roblox's prompt); a bought pack says "Yours"
		return priceButton(card, parent, height, textSize, room, function()
			tellOther(entry.kind, entry.key)
		end)
	end
	local function open()
		tellOther(entry.kind, entry.key)
	end
	if
		entry.kind == "starter"
		and entry.price ~= nil
		and LiveFlags.isOn(StarterViewRules.BUY_NOW_FLAG)
	then
		-- (starterBuyNow, issue 4139) the price asks for Roblox's prompt at once; the "i" opens the window
		local button = priceButton(card, parent, height, textSize, room, function()
			tellOther(StarterViewRules.BUY_KIND, entry.key)
		end)
		button:SetAttribute("Says", StarterViewRules.cardBuySays(entry.name, entry.price))
		return button
	end
	if entry.price ~= nil then
		local button = priceButton(card, parent, height, textSize, room, open)
		button:SetAttribute(
			"Says",
			if entry.kind == "crate"
				then `See the chances of {entry.name}, {entry.price} Robux`
				elseif entry.kind == "thankyou" then `Buy {entry.name}, {entry.price} Robux`
				else `See {entry.name}, {entry.price} Robux`
		)
		return button
	end
	local button = Window.button("Open", "", parent, buyTop, buyBottom)
	button.Size = UDim2.new(1, 0, 0, height)
	button:SetAttribute("Says", `Open {entry.name}`)
	local pic = frame("Pic", button)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.Size = UDim2.fromOffset(height - 12, height - 12)
	Icons.draw(entry.icon, pic)
	button.Activated:Connect(open)
	return button
end

local function storeButton(
	entry: StoreTabRules.Entry,
	parent: Instance,
	st: Store,
	room: number
): GuiObject
	return entryButton(entry, parent, Kit.tapSize(st.buy), st.buyText, room)
end

local function storeCard(
	entry: StoreTabRules.Entry,
	parent: Instance,
	st: Store,
	width: number,
	order: number,
	side: boolean
)
	local c = cardFrame(entry.key, parent, UDim2.fromOffset(width, st.cardH), Kit.INK, 3)
	c.LayoutOrder = order
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = c
	local buyH = Kit.tapSize(st.buy)
	-- (issue 2486, rule 9) a crate card shows its chances per rarity and an "i", both opening the full list
	local crate = entry.kind == "crate"
	local oddsH = st.name + 10
	local function openCrate()
		tellOther(entry.kind, entry.key)
	end
	if entry.owned then
		c.BackgroundColor3 = Color3.fromHex("F2F2F2") -- owned cards dim a little and sit at the end
	elseif entry.locked then
		c.BackgroundColor3 = LOCK_CARD -- coinSideBySide: greyed until 2x is owned
	end
	if entry.wide or side then
		-- the Starter Pack, and every card on a phone: picture on the left, name and button on the right, so the
		-- picture stays big on a short screen
		local picSize = st.cardH - 16
		if crate then
			-- (issue 2486) the chances need the room beside the picture more than the picture needs its size
			picSize = math.max(64, math.min(picSize, width - 16 - 12 - CrateOddsStrip.need()))
		end
		local pic = picture(asCard(entry), c, picSize, 17)
		pic.Position = UDim2.fromOffset(0, 0)
		local right = frame("Right", c)
		right.Position = UDim2.fromOffset(picSize + 12, 0)
		right.Size = UDim2.new(1, -(picSize + 12), 1, 0)
		local stack = list(right, false, 6)
		stack.VerticalAlignment = Enum.VerticalAlignment.Center
		local name = words("Name", right, st.name + 4)
		name.LayoutOrder = 1
		name.Size = UDim2.new(1, 0, 0, st.name + 10)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Text = entry.name
		Kit.shrinkToFit(name, st.name + 4)
		local room = math.min(width - picSize - 28, 320)
		if
			(entry.kind == "pass" and not entry.wide)
			or entry.kind == "pack"
			or entry.kind == "everypass"
		then
			infoDot(asCard(entry), pic)
		elseif entry.kind == "starter" then
			starterDot(entry, pic)
		end
		if entry.save and not entry.owned then
			-- (allPasses) the saving in Robux and percent, under the name
			local save = words("Save", right, st.name - 2)
			save.LayoutOrder = 2
			save.Size = UDim2.new(1, 0, 0, st.name + 4)
			save.TextXAlignment = Enum.TextXAlignment.Left
			save.Text = entry.save
			Kit.shrinkToFit(save, st.name - 2)
		end
		local holder = frame("Button", right)
		holder.LayoutOrder = 3
		holder.Size = UDim2.fromOffset(room, buyH)
		storeButton(entry, holder, st, room)
		if crate then
			CrateOddsStrip.dot(pic, entry.name, openCrate)
			CrateOddsStrip.draw(right, room, oddsH, st.name).LayoutOrder = 3
		end
		return
	end
	local column = list(c, false, 4)
	column.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local picSize =
		math.max(32, st.cardH - 16 - (st.name + 6) - buyH - 8 - (if crate then oddsH + 4 else 0))
	local pic = picture(asCard(entry), c, picSize, 15)
	pic.LayoutOrder = 1
	local name = words("Name", c, st.name)
	name.LayoutOrder = 2
	name.Size = UDim2.new(1, 0, 0, st.name + 6)
	name.Text = entry.name
	Kit.shrinkToFit(name, st.name)
	local holder = frame("Button", c)
	holder.LayoutOrder = 3
	holder.Size = UDim2.new(1, 0, 0, buyH)
	storeButton(entry, holder, st, width - 16)
	if entry.kind == "pass" or entry.kind == "pack" or entry.kind == "everypass" then
		infoDot(asCard(entry), pic)
	elseif crate then
		CrateOddsStrip.dot(pic, entry.name, openCrate)
		CrateOddsStrip.draw(c, width - 16, oddsH, st.name).LayoutOrder = 4
	end
end

local function storeTabButton(tab: StoreTabRules.Tab, parent: Instance, st: Store, order: number)
	local size = Kit.tapSize(st.tab)
	local button = Instance.new("TextButton")
	button.Name = tab.id
	button.Text = ""
	button.AutoButtonColor = false
	button.LayoutOrder = order
	button.BackgroundTransparency = 1
	button.Size = UDim2.fromOffset(st.tabCol, size + (if st.tabWord > 0 then st.tabWord + 4 else 0))
	button:SetAttribute("Says", tab.word)
	button:SetAttribute("Picked", tab.id == storeTab)
	button.Parent = parent
	local circle = frame("Circle", button)
	circle.AnchorPoint = Vector2.new(0.5, 0)
	circle.Position = UDim2.fromScale(0.5, 0)
	circle.Size = UDim2.fromOffset(size, size)
	circle.BackgroundTransparency = 0
	circle.BackgroundColor3 = if tab.id == storeTab then TAB_ON else Kit.WHITE
	Kit.corner(circle, UDim.new(0.5, 0))
	Kit.stroke(circle, if tab.id == storeTab then 4 else 3)
	local icon = frame("Icon", circle)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.72, 0.72)
	Icons.draw(tab.icon, icon)
	if st.tabWord > 0 then
		local word = words("Word", button, st.tabWord)
		word.Position = UDim2.fromOffset(0, size + 2)
		word.Size = UDim2.new(1, 0, 0, st.tabWord + 2)
		word.Text = tab.word
	end
	button.Activated:Connect(function()
		if storeTab ~= tab.id then
			storeTab = tab.id
			infoKey = nil
			used("tab")
			tellTab()
			redraw()
		end
	end)
end

-- (codesTidy, issue 2569) what the tidy Codes page is drawn from
local function codesOpts(st: Store, width: number): CodesPage.Opts
	return {
		width = width,
		short = st == STORE.short,
		name = st.name,
		tap = Kit.tapSize(st.buy),
		text = codeText,
		answer = codeAnswer,
		used = codesUsed,
		onText = function(text: string)
			codeText = text
		end,
		onRedeem = function()
			local typed = codeText
			for _, listener in redeemListeners do
				task.spawn(listener, typed)
			end
		end,
	}
end

-- (codes) the Codes tab: the box, Redeem, the last answer and the used codes. A wrong code shakes the box.
local function drawCodes(scroll: ScrollingFrame, st: Store, width: number)
	if LiveFlags.isOn(CodesPage.FLAG) then
		-- (codesTidy, issue 2569) the tidy page: box and Redeem in one row, a hint line, used codes as tiles
		CodesPage.draw(scroll, codesOpts(st, width - 14))
		return
	end
	local box = Instance.new("TextBox")
	box.Name = "CodeBox"
	box.LayoutOrder = 1
	box.ClearTextOnFocus = false
	box.PlaceholderText = "Type a code"
	box.Text = codeText
	box.Font = Kit.FONT
	box.TextSize = st.name + 4
	box.TextColor3 = Kit.INK
	box.PlaceholderColor3 = Kit.INK_SOFT
	box.BackgroundColor3 = Kit.WHITE
	box.Size = UDim2.fromOffset(math.min(width - 20, 420), Kit.tapSize(st.buy))
	Kit.corner(box, UDim.new(0, 14))
	local edge = Kit.stroke(box, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	box.Parent = scroll
	box:GetPropertyChangedSignal("Text"):Connect(function()
		codeText = string.sub(box.Text, 1, 40)
	end)
	local redeem = Window.button("Redeem", "Redeem", scroll, GREEN_TOP, GREEN_BOTTOM)
	redeem.LayoutOrder = 2
	redeem.Size = UDim2.fromOffset(math.min(width - 20, 260), Kit.tapSize(st.buy))
	redeem:SetAttribute("Says", "Redeem the code")
	redeem.Activated:Connect(function()
		local typed = codeText
		for _, listener in redeemListeners do
			task.spawn(listener, typed)
		end
	end)
	local answer = codeAnswer
	if answer then
		local line = frame("Answer", scroll)
		line.LayoutOrder = 3
		line.Size = UDim2.fromOffset(math.min(width - 20, 420), st.name + 16)
		local row = list(line, true, 8)
		row.HorizontalAlignment = Enum.HorizontalAlignment.Left
		row.VerticalAlignment = Enum.VerticalAlignment.Center
		local icon = answer.icon
		if answer.ok and icon then
			local pic = frame("Pic", line)
			pic.LayoutOrder = 1
			pic.Size = UDim2.fromOffset(st.name + 12, st.name + 12)
			Icons.draw(icon, pic)
		end
		local say = words("Says", line, st.name + 2)
		say.Text = if answer.ok
			then CodesPage.goodWords(answer.got) or StoreTabRules.OWNED_WORD
			else CodesPage.badWords(answer.why)
		say.LayoutOrder = 2
		say.AutomaticSize = Enum.AutomaticSize.X
		say.Size = UDim2.fromOffset(0, st.name + 12)
		say.TextColor3 = if answer.ok then CODE_GOOD else CODE_BAD
		if not answer.ok then
			-- a short shake of the box, the same for every wrong answer
			task.spawn(function()
				local start = box.Position
				for _, dx in { 8, -8, 6, -6, 0 } do
					box.Position = start + UDim2.fromOffset(dx, 0)
					task.wait(0.04)
				end
				box.Position = start
			end)
		end
	end
	for index, used in codesUsed do
		local line = frame(`Used{index}`, scroll)
		line.LayoutOrder = 10 + index
		line.Size = UDim2.fromOffset(math.min(width - 20, 420), st.name + 14)
		local row = list(line, true, 8)
		row.VerticalAlignment = Enum.VerticalAlignment.Center
		local pic = frame("Pic", line)
		pic.LayoutOrder = 1
		pic.Size = UDim2.fromOffset(st.name + 10, st.name + 10)
		Icons.draw(used.icon, pic)
		local tick = frame("Tick", line)
		tick.LayoutOrder = 2
		tick.Size = UDim2.fromOffset(st.name, st.name)
		Icons.draw("Check", tick)
		local code = words("Code", line, st.name)
		code.Text = used.code
		code.LayoutOrder = 3
		code.AutomaticSize = Enum.AutomaticSize.X
		code.Size = UDim2.fromOffset(0, st.name + 10)
	end
end

-- What the cards are made from now.
local function storeInput(): StoreTabRules.Input
	return {
		passes = cards,
		crates = storeExtras.crates :: any,
		starter = storeExtras.starter,
		catPass = storeExtras.catPass,
		catPassPrice = storeExtras.catPassPrice,
		thankYouPrice = storeExtras.thankYouPrice,
		buyersFirst = LiveFlags.isOn(StoreTabRules.BUYS_FLAG),
		everyPass = storeExtras.everyPass,
		fillOwned = LiveFlags.isOn(StoreTabRules.FULL_FLAG),
		packs = storeExtras.packs,
		tidyGrid = LiveFlags.isOn(StoreTabRules.GRID_FLAG),
		boostsInPasses = LiveFlags.isOn(StoreTabRules.TRIM_FLAG),
		starterInPasses = LiveFlags.isOn(StoreTabRules.STARTER_PASSES_FLAG),
	}
end

-- The "i" of a card, on its picture's corner.
local function entryInfo(entry: StoreTabRules.Entry, pic: GuiObject)
	if entry.kind == "crate" then
		-- (issue 2486) a crate's "i" opens its full chance list
		CrateOddsStrip.dot(pic, entry.name, function()
			tellOther(entry.kind, entry.key)
		end)
		return
	elseif entry.kind == "starter" then
		starterDot(entry, pic)
		return
	end
	infoDot(asCard(entry), pic)
end

-- (shopPage, issue 4752) the Shop as one page: UI/ShopPage draws the sections, with this module's own buttons, info
-- dots and code box, so buying works as before. A section that has not changed is left as it stands.
local function drawPage(p: Parts, short: boolean, inner: number)
	local input = storeInput()
	local sections = ShopPageRules.sections(input, LiveFlags.isOn)
	local wanted = ShopPageRules.clean(storeTab, sections)
	local left = wanted ~= storeTab and track.tab == storeTab
	storeTab = wanted
	local _, _, tiny = Kit.screenScale()
	local prices: { string } = {}
	for _, card in cards do
		table.insert(prices, `{card.key}{card.price}`)
	end
	ShopPage.draw(p.grid, {
		sections = sections,
		short = short,
		tiny = tiny,
		inner = inner,
		tap = Kit.tapSize,
		button = entryButton,
		info = entryInfo,
		codes = function(body: Frame, width: number): number
			local o = codesOpts(if short then STORE.short else STORE.full, width)
			o.section = true
			CodesPage.draw(body, o)
			return CodesPage.height(o)
		end,
		codesMark = tostring(codesDrawn),
		starterMark = table.concat(prices, " "),
		isOn = LiveFlags.isOn,
		seen = function(id: string)
			if not p.window.layer.Visible then
				return
			end
			storeTab = id
			if not track.told[id] then
				-- told at once: two short sections can be seen in the same moment (an iPad's tall page)
				used("tab")
				track.tab = id
				track.told[id] = true
				tell("tab", id)
			end
		end,
	})
	if left then
		ShopPage.go(storeTab) -- the section the player was at is gone (a season ended): the page's top
	end
end

-- (shopLook) the Cat Cafe look: UI/ShopLook draws the rail and the cards; the buttons, info dots and code box are
-- this module's own, so buying works as before.
local function drawLook(p: Parts, short: boolean, inner: number)
	local input = storeInput()
	local entries = if storeTab == StoreTabRules.FIRST
		then StoreTabRules.featuredLook(input)
		else StoreTabRules.entries(storeTab, input)
	local _, _, tiny = Kit.screenScale()
	p.gridLayout.Padding = UDim.new(0, ShopLook.sizes(short, tiny).gap)
	local nudge = nudgeTab
	nudgeTab = nil
	ShopLook.draw(p.grid, {
		tabs = StoreTabRules.tabs(LiveFlags.isOn, storeExtras.catPass),
		current = storeTab,
		entries = entries,
		short = short,
		tiny = tiny,
		inner = inner,
		tap = Kit.tapSize,
		least = math.ceil(MIN_TAP / Kit.SCALE_MIN),
		pickTab = function(id: string)
			if storeTab ~= id then
				storeTab = id
				infoKey = nil
				used("tab")
				tellTab()
				redraw()
			end
		end,
		button = entryButton,
		info = entryInfo,
		codes = function(page: ScrollingFrame, width: number)
			drawCodes(page, if short then STORE.short else STORE.full, width)
		end,
		sales = if PassSales.on() then PassSales.draw else nil,
		isOn = LiveFlags.isOn,
		nudge = nudge,
	})
end

local function drawStore(p: Parts, short: boolean, inner: number)
	local st: Store = if short then STORE.short else STORE.full
	p.grid.Size = UDim2.new(1, 0, 0, st.height)
	p.gridLayout.Padding = UDim.new(0, st.gap)
	storeTab = StoreTabRules.clean(storeTab, LiveFlags.isOn, storeExtras.catPass)
	if LiveFlags.isOn(StoreTabRules.LOOK_FLAG) then
		drawLook(p, short, inner)
		return
	end
	local column = Instance.new("ScrollingFrame")
	column.Name = "Tabs"
	column.LayoutOrder = 1
	column.BackgroundTransparency = 1
	column.BorderSizePixel = 0
	column.ScrollBarThickness = 4
	column.ScrollingDirection = Enum.ScrollingDirection.Y
	column.AutomaticCanvasSize = Enum.AutomaticSize.Y
	column.CanvasSize = UDim2.new()
	column.Size = UDim2.fromOffset(st.tabCol, st.height)
	column.Parent = p.grid
	local tabPad = Instance.new("UIPadding")
	tabPad.PaddingTop, tabPad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	tabPad.Parent = column
	local tabList = list(column, false, st.gap)
	tabList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	for index, tab in StoreTabRules.tabs(LiveFlags.isOn, storeExtras.catPass) do
		storeTabButton(tab, column, st, index)
	end
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Cards"
	scroll.LayoutOrder = 2
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	local cardsW = inner - st.tabCol - st.gap
	scroll.Size = UDim2.fromOffset(cardsW, st.height)
	scroll.Parent = p.grid
	local rowsList = list(scroll, false, st.gap)
	rowsList.HorizontalAlignment = Enum.HorizontalAlignment.Left
	local scrollPad = Instance.new("UIPadding")
	scrollPad.PaddingTop, scrollPad.PaddingBottom = UDim.new(0, 12), UDim.new(0, 4)
	scrollPad.PaddingLeft, scrollPad.PaddingRight = UDim.new(0, 4), UDim.new(0, 10)
	scrollPad.Parent = scroll
	local input = storeInput()
	if storeTab == "Codes" then
		drawCodes(scroll, st, cardsW)
		return
	end
	local entries = StoreTabRules.entries(storeTab, input)
	local perRow = StoreTabRules.perRow(short)
	local cellW = math.floor((cardsW - 14 - (perRow - 1) * st.gap) / perRow)
	local tidy = LiveFlags.isOn(StoreTabRules.GRID_FLAG)
	local splitRows: { { StoreTabRules.Entry } } = StoreTabRules.rows(entries, perRow)
	if tidy then
		splitRows = StoreTabRules.tidyRows(entries, perRow)
	end
	for rowIndex, row in splitRows do
		local rowW = cellW
		if tidy and #row > 0 then
			-- (passGrid) the cards of a short row grow to fill it
			rowW = math.floor((cardsW - 14 - (#row - 1) * st.gap) / #row)
		end
		local line = frame(`Row{rowIndex}`, scroll)
		line.LayoutOrder = rowIndex
		line.Size = UDim2.new(1, 0, 0, st.cardH)
		list(line, true, st.gap)
		for index, entry in row do
			-- a wide card has the whole row; (starterInPasses) two that share the top row have half each
			local wideW = math.floor((cardsW - 14 - (#row - 1) * st.gap) / #row)
			storeCard(entry, line, st, if entry.wide then wideW else rowW, index, short)
		end
	end
	if #entries == 0 then
		local empty = words("Empty", scroll, st.name)
		empty.LayoutOrder = 1
		empty.FontFace = Kit.BODY_FACE
		empty.TextColor3 = Kit.INK_SOFT
		empty.Size = UDim2.new(1, 0, 0, st.cardH // 2)
		empty.Text = ShopViewRules.EMPTY
	end
end

redraw = function()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(Window.wide(s.width, p.window), Kit.screenWidth(scale) - SCREEN_MARGIN)
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad - 4), pad

	if paged() then
		buyTop, buyBottom = GREEN_TOP, GREEN_BOTTOM
		drawPage(p, short, width - 2 * s.pad)
		p.grid.Visible = true
		p.empty.Visible = false
		drawInfo(p, s, width)
		return
	end
	for _, child in p.grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local look = LiveFlags.isOn(StoreTabRules.FLAG) and LiveFlags.isOn(StoreTabRules.LOOK_FLAG)
	if look then
		buyTop, buyBottom = ShopLook.BUY_TOP, ShopLook.BUY_BOTTOM
	else
		buyTop, buyBottom = GREEN_TOP, GREEN_BOTTOM
	end
	if LiveFlags.isOn(StoreTabRules.FLAG) then
		drawStore(p, short, width - 2 * s.pad)
		p.grid.Visible = true
		p.empty.Visible = false
		drawInfo(p, s, width)
		return
	end
	-- six cards (coinSideBySide) always take the revamp grid: two rows of three fit a short screen, six in one row do not
	if (LiveFlags.isOn(ShopViewRules.REVAMP_FLAG) or #cards > Passes.SHOP_CARDS) and #cards > 0 then
		local r: Revamp = if short then REVAMP.short else REVAMP.full
		drawRevamp(p, r, s, width - 2 * s.pad)
		p.grid.Visible = true
		p.empty.Visible = false
		drawInfo(p, s, width)
		return
	end
	local columns = Passes.SHOP_CARDS -- 2x and 3x Coins show together only in the revamp grid (coinSideBySide)
	local cardW = math.floor((width - 2 * s.pad - (columns - 1) * s.gap) / columns)
	p.gridLayout.Padding = UDim.new(0, s.gap)
	p.grid.Size = UDim2.new(1, 0, 0, s.cardH + 10) -- the tags hang 8 px out of the pictures
	for index, card in cards do
		drawCard(card, index, s, cardW, p.grid)
	end
	p.grid.Visible = #cards > 0
	p.empty.Visible = #cards == 0
	p.empty.TextSize = s.name
	p.empty.Size = UDim2.new(1, 0, 0, s.cardH // 2)
	p.empty.Text = ShopViewRules.EMPTY
end

function ShopWindow.set(newCards: { ShopViewRules.Card })
	cards = newCards
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

-- Opens a pass's info card (the "i" does the same; the UI gate and tests call this).
function ShopWindow.showInfo(key: string)
	infoKey = key
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

function ShopWindow.onBuy(fn: (key: string) -> ())
	table.insert(buyListeners, fn)
end

-- storeTabs: what the other tabs hold (StoreTabRules.Input's crates, starter and catPass), from ShopController.
-- (thankYouItem) `thankYouPrice` shows the Thank You card on Featured; nil hides it.
function ShopWindow.setStore(
	crates: { any },
	starter: { price: number?, name: string }?,
	catPass: boolean,
	catPassPrice: number?,
	thankYouPrice: number?,
	everyPass: AllPassesRules.Card?,
	packs: { { key: string, price: number?, owned: boolean } }?
)
	storeExtras = {
		crates = crates,
		starter = starter,
		catPass = catPass,
		catPassPrice = catPassPrice,
		thankYouPrice = thankYouPrice,
		everyPass = everyPass,
		packs = packs,
	}
	local p = parts
	if p and p.window.layer.Visible and LiveFlags.isOn(StoreTabRules.FLAG) then
		redraw()
		tellTab() -- (passTabRests) the season ended on the CatPass tab: Featured shows now
	end
end

-- (passSales, issue 3377) The CatPass changed: the sales page on the Shop's CatPass tab is drawn again. The server sends
-- the pass once a minute, so the new page opens where the player had scrolled the old one, not at its top.
function ShopWindow.passChanged()
	local p = parts
	if p and p.window.layer.Visible and paged() then
		redraw() -- only the CatPass's card, when it shows something new
		return
	end
	if not (p and p.window.layer.Visible and storeTab == "CatPass" and PassSales.on()) then
		return
	end
	local before = p.grid:FindFirstChild("Cards")
	local wasAt = if before and before:IsA("ScrollingFrame") then before.CanvasPosition else nil
	redraw()
	local page = p.grid:FindFirstChild("Cards")
	if wasAt == nil or wasAt.Y <= 0 or page == nil or not page:IsA("ScrollingFrame") then
		return
	end
	local scroll = page :: ScrollingFrame
	scroll.CanvasPosition = wasAt
	-- the page's own height is only known once it is laid out, and until then the engine may put it back at its top
	task.spawn(function()
		RunService.Heartbeat:Wait()
		if scroll.Parent ~= nil and scroll.CanvasPosition.Y < 1 then
			scroll.CanvasPosition = wasAt
		end
	end)
end

-- (codes) fn(text) when Redeem is pressed with what is typed.
function ShopWindow.onRedeem(fn: (text: string) -> ())
	table.insert(redeemListeners, fn)
end

-- (codes) the server's answer (ok nil: the used list alone) and the player's used codes.
-- (codeWhy) why: why a false answer paid nothing (CodeRules.WHY), nil when the server did not say.
function ShopWindow.setCodes(
	ok: boolean?,
	icon: string?,
	used: { CodesPage.Used },
	why: string?,
	got: string? -- (codeRewards) what a true answer paid, in words
)
	codesUsed = used
	codesDrawn += 1
	if ok ~= nil then
		codeAnswer = { ok = ok, icon = icon, why = why, got = got }
		if ok then
			codeText = ""
		end
	end
	local p = parts
	if p and p.window.layer.Visible and (storeTab == "Codes" or paged()) then
		redraw()
	end
end

-- storeTabs: fn(kind, key) when a card that opens another window is tapped ("crate", "starter" or "catpass"), or
-- (thankYouItem) the Thank You card's price button ("thankyou"), which asks for Roblox's prompt.
function ShopWindow.onOther(fn: (kind: string, key: string) -> ())
	table.insert(otherListeners, fn)
end

-- (shopFunnel, issue 2153) fn("tab") when a player taps another tab and fn("info") when they open an info card.
function ShopWindow.onUse(fn: (use: string) -> ())
	table.insert(useListeners, fn)
end

-- (shopTrack, issue 4610) fn("tab", id) when a tab shows, fn("tap", item, how) when a card is tapped (how: a
-- ShopTrackRules.HOWS word) and fn("hidden") when the Shop closes.
function ShopWindow.onTrack(fn: (what: string, key: string?, how: string?) -> ())
	table.insert(track.listeners, fn)
end

-- storeTabs: shows tab `id` (the codes stall opens the store on Codes; the UI gate picks tabs). Unknown ids show
-- Featured.
-- (codesWalkUp) the next draw glows tab `id` (the Codes stand opens the Shop on Featured, its Codes tab glowing).
function ShopWindow.nudge(id: string)
	if paged() then
		ShopWindow.showTab(id) -- (shopPage) no tab to glow: the page opens on that section
		return
	end
	nudgeTab = id
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

-- (shopPage) `again`: the player comes back from a window the Shop opened, so the page stands exactly where it was.
function ShopWindow.showTab(id: string, again: boolean?)
	if paged() then
		storeTab = id
		local open = parts
		if open and open.window.layer.Visible then
			redraw()
			if again then
				ShopPage.back(track.place)
			else
				ShopPage.go(storeTab)
			end
			tellTab()
		end
		return
	end
	storeTab = StoreTabRules.clean(id, LiveFlags.isOn, storeExtras.catPass)
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
		tellTab()
	end
end

-- (shopPage) the Shop opened for something in section `id`: the page lands there. Nothing while the Shop has tabs.
function ShopWindow.openedFor(id: string)
	if paged() then
		ShopWindow.showTab(id)
	end
end

-- (windowBack, issue 2771) the tab the Shop showed as it last closed, so a window opened from it (a crate's odds, the
-- CatPass, the Starter Pack) goes back to the same tab
function ShopWindow.lastTab(): string
	return lastTab
end

function ShopWindow.build(root: Instance): Frame
	local window = Window.new(ShopViewRules.WINDOW, "Shop", "Shop", root)
	window.close.Activated:Connect(function()
		infoKey = nil
		window.layer.Visible = false
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			redraw()
			tellTab()
		else
			track.tab = nil
			table.clear(track.told)
			track.place = ShopPage.place()
			ShopPage.closed()
			tell("hidden")
			lastTab = storeTab
			storeTab = StoreTabRules.FIRST -- (storeTabs) it opens on Featured every time
			infoKey = nil -- (tapOutClose) a tap on the dim closes it too, so the X is not the only way out
			if codeAnswer then
				codeAnswer = nil
				codesDrawn += 1
			end
			nudgeTab = nil
			local info = if parts then parts.holder:FindFirstChild("InfoCard") else nil
			if info and info:IsA("GuiObject") then
				PadPop.close(info :: GuiObject, nil)
			end
		end
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local grid = frame("Passes", window.body)
	grid.LayoutOrder = 1
	local gridLayout = list(grid, true, 12)
	gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local empty = words("Empty", window.body, 21)
	empty.LayoutOrder = 2
	empty.FontFace = Kit.BODY_FACE
	empty.TextColor3 = Kit.INK_SOFT

	-- (shopTrack) the CatPass tab's own two buttons, which UI answers
	PassSales.onBuy(function()
		tell("tap", "CatPass", "buy")
	end)
	PassSales.onOpen(function()
		tell("tap", "CatPass", "open")
	end)

	parts = {
		window = window,
		holder = window.card.Parent :: Instance,
		pad = pad,
		grid = grid,
		gridLayout = gridLayout,
		empty = empty,
	}
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ShopViewRules.REVAMP_FLAG)
		:Connect(function()
			if window.layer.Visible then
				redraw()
			end
		end)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ShopViewRules.INFO_FLAG)
		:Connect(function()
			if window.layer.Visible then
				redraw()
			end
		end)
	-- (shopPage) the page is kept between openings, and a switch can change any card
	ReplicatedStorage.AttributeChanged:Connect(function(name: string)
		if string.sub(name, 1, #LiveFlags.ATTRIBUTE_PREFIX) == LiveFlags.ATTRIBUTE_PREFIX then
			ShopPage.forget()
			if window.layer.Visible and paged() then
				redraw()
			end
		end
	end)
	for _, flag in
		{
			StoreTabRules.FLAG,
			StoreTabRules.CODES_FLAG,
			StoreTabRules.CATPASS_FLAG,
			StoreTabRules.LOOK_FLAG,
			PassInfoRules.FLAG,
			"starterTitle", -- (issue 5364) StarterStackRules.TITLE_FLAG: the Starter Pack's name on its big card
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				if window.layer.Visible then
					redraw()
				end
			end)
	end
	-- (shopPage) drawn again while closed too: UI/Window measures what stands in a window as it opens, before this
	-- module draws it, and the one page left there made the tabs' window too tall for an iPad mini
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ShopPageRules.FLAG)
		:Connect(function()
			redraw()
			if not window.layer.Visible then
				storeTab = StoreTabRules.FIRST -- a page with no Featured section put its first one here
			end
		end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. Passes.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(Passes.FLAG) then
				window.layer.Visible = false
			end
		end)
	Window.onTextSize(window.layer, redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

return ShopWindow
