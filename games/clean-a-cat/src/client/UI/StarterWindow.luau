--!strict
-- StarterWindow: the Spa Starter Pack (issue 519), from Design-Agent's starterpack.html "bundle" state. Behind the live
-- switch starterPack (with passes on too, since the pack gives passes). It opens only when the player taps the HUD's
-- Starter button, never by itself.
--
--   StarterWindow.build(root)                        makes the window once and returns its layer ("Starter")
--   StarterWindow.set(items, pack, endsAt)           the three cards (StarterViewRules.items), the pack's price or
--                                                    nil, and the end by the server's clock
--   StarterWindow.onBuy(fn)                          fn() when Get pack is pressed
--
-- Three item cards joined by plus signs, each with its own shop price; the total struck through and the saving, both
-- from the live prices and left out if any price is missing; one green Get pack button with the pack's price, shown
-- before Roblox's own prompt; "Nothing random. All three are yours to keep." The title band says when the offer
-- ends in days, hours and minutes (never seconds), and nothing changes near the end: no red, no flash. UI never
-- fires remotes: StarterController asks the server, which opens Roblox's prompt.
--
-- Switch starterPet (issue 1090): a fourth card for Midas, the golden pet only this pack gives, tagged "Bonus" and
-- with no price of his own. The struck total and the saving still come from the three passes only, so they stay true.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))
local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local StarterWindow = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local PLUS_TOP, PLUS_BOTTOM = Color3.fromHex("FFE98F"), Color3.fromHex("FFC94D")
local SAVE_TOP, SAVE_BOTTOM = Color3.fromHex("FFF4B8"), Color3.fromHex("FFD84D")
local STRIKE = "#E0475B"
local PIC_FILLS: { [string]: { Color3 } } = {
	GoldenSponge = { Color3.fromHex("C9F5E5"), Color3.fromHex("A8E6CF") },
	SecondPetSlot = { Color3.fromHex("FFD3DF"), Color3.fromHex("FFB3C7") },
	DoubleCoins = { Color3.fromHex("FFE98F"), Color3.fromHex("FFD35E") },
	Midas = { Color3.fromHex("FFF1B0"), Color3.fromHex("FFC94D") },
	SecondBuilder = { Color3.fromHex("D6ECFF"), Color3.fromHex("A9D3FF") },
	Lou = { Color3.fromHex("D6ECFF"), Color3.fromHex("A9D3FF") }, -- (builderGone) in the builder's place
}
local BADGE_PINK, BADGE_GREEN = Color3.fromHex("FF86B0"), Color3.fromHex("3FB071")
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local SHORT_SHIFT = 8
local PET_WIDER = 120 -- design px added to the window's width for Midas's card (starterPet)
local CLOSE_ROOM = 84 -- design px at the band's right for the X
local MIN_TAP = 44 -- real px
-- (switch starterFit, issue 3706; live bug hunt 2026-12-20 on PC and tablet: "Worth 218 Robux on their own" was cut off
-- at the left and Get pack ran past the right edge) Studio and devices draw words about 15% wider than TextService
-- measures (issue 2483), so the centred buy row ran out of the window at both ends. With the switch on "Worth ..."
-- goes on its own line over the button.
local FIT_FLAG = "starterFit"
local STACK_GAP = 6 -- design px between the "Worth" line and Get pack when stacked
local BUY_PAD, BUY_PAD_TIGHT = 30, 14 -- design px each side inside Get pack; tight when the buy row is short of room
local BUY_GAP = 16 -- design px between the buy row's pieces

-- Sizes in design pixels: full, then compact for a short screen (a phone held sideways).
local SIZES = {
	full = {
		width = 900,
		band = 72,
		title = 34,
		badge = 96,
		pad = 18,
		gap = 14,
		itemW = 230,
		picH = 160,
		picIcon = 104,
		tag = 30,
		name = 24,
		what = 16,
		each = 20,
		plus = 52,
		buyH = 80,
		buyText = 34,
		was = 26,
		save = 20,
		fine = 16,
		timer = 20,
	},
	short = {
		width = 760,
		band = 56,
		title = 28,
		badge = 80,
		pad = 10,
		gap = 10,
		itemW = 196,
		picH = 104,
		picIcon = 70,
		tag = 24,
		name = 21,
		what = 0, -- no "what" line on a short screen
		each = 19,
		plus = 44,
		buyH = 64,
		buyText = 28,
		was = 22,
		save = 17,
		fine = 0,
		timer = 18,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	stack: UIListLayout,
	items: Frame,
	buyRow: Frame,
	was: TextLabel,
	buy: TextButton,
	buyPad: UIPadding,
	save: Frame,
	saveLabel: TextLabel,
	fine: TextLabel,
	timer: TextLabel,
}

local parts: Parts? = nil
local items: { StarterViewRules.Item } = {}
local pack: number? = nil
local endsAt: number? = nil
local buyListeners: { () -> () } = {}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = size
	Kit.minText(label)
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

local function gradient(parent: Instance, top: Color3, bottom: Color3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = parent
end

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else 1280
	return width / scale
end

-- Words drawn at the player's text size, in design px across (textSizeFit; design size while it is off).
local function drawnWide(text: string, size: number): number
	return TextService:GetTextSize(text, Kit.drawnSize(size), Kit.FONT, Vector2.new(10000, 1000)).X
end

-- (textSizeFit, issue 3056) the buy row on one line inside the window: with Largest text on a small phone the struck
-- total and Get pack ran 39 px past the screen. When the row is short of room, Get pack's padding goes tight first,
-- then both sets of words give up the same share of their growth (never smaller than their design size).
local function fitBuyRow(p: Parts, s: Sizes, inner: number, wasText: string, saveText: string)
	if Kit.textGrow(s.buyText) <= 0 then
		p.buyPad.PaddingLeft, p.buyPad.PaddingRight = UDim.new(0, BUY_PAD), UDim.new(0, BUY_PAD)
		return -- the switch is off or the player's text is the normal size: the row as it always was
	end
	local wasW = if p.was.Visible then drawnWide(wasText, s.was) else 0
	local buyW = drawnWide(p.buy.Text, s.buyText)
	local fixed = 8 -- Get pack's edge, both sides
	local pieces = 1
	if p.was.Visible then
		pieces += 1
	end
	if p.save.Visible then
		pieces += 1
		fixed += drawnWide(saveText, s.save) + 20 + 6
	end
	fixed += (pieces - 1) * BUY_GAP
	local pad = BUY_PAD
	if wasW + buyW + fixed + 2 * pad > inner then
		pad = BUY_PAD_TIGHT
	end
	p.buyPad.PaddingLeft, p.buyPad.PaddingRight = UDim.new(0, pad), UDim.new(0, pad)
	local share = (inner - fixed - 2 * pad) / math.max(wasW + buyW, 1)
	if share >= 1 then
		return
	end
	if p.was.Visible then
		p.was.TextSize = Kit.fitWide(wasText, s.was, wasW * share)
	end
	p.buy.TextSize = Kit.fitWide(p.buy.Text, s.buyText, buyW * share)
end

-- (starterFit) With the switch on and the "Worth" words shown (no saving tag), they stand on their own line over Get pack, each centred
-- in the window's whole width, so neither runs out of the window however wide a device draws the words. With the switch
-- off the row stays side by side as before.
local function stackBuyRow(p: Parts)
	local rowList = p.buyRow:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	if rowList == nil then
		return
	end
	if LiveFlags.isOn(FIT_FLAG) and p.was.Visible and not p.save.Visible then
		local buyH = p.buy.Size.Y.Offset
		rowList.FillDirection = Enum.FillDirection.Vertical
		rowList.Padding = UDim.new(0, STACK_GAP)
		p.was.Size = UDim2.fromOffset(0, p.was.TextSize + 6)
		p.buyRow.Size = UDim2.new(1, 0, 0, p.was.TextSize + 6 + STACK_GAP + buyH + 8)
	elseif rowList.FillDirection ~= Enum.FillDirection.Horizontal then
		rowList.FillDirection = Enum.FillDirection.Horizontal
		rowList.Padding = UDim.new(0, BUY_GAP)
	end
end

local function clear(holder: Instance)
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function drawItem(
	item: StarterViewRules.Item,
	order: number,
	s: Sizes,
	width: number,
	parent: Frame
)
	local card = frame(item.key, parent)
	card.LayoutOrder = order
	card.Size = UDim2.fromOffset(width, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	Kit.corner(card, UDim.new(0, 18))
	Kit.stroke(card, 4)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 10)
	pad.Parent = card
	local column = list(card, false, 4)
	column.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local pic = frame("Pic", card)
	pic.LayoutOrder = 1
	pic.Size = UDim2.new(1, 0, 0, s.picH)
	pic.BackgroundTransparency = 0
	pic.BackgroundColor3 = Kit.WHITE
	local fills = PIC_FILLS[item.key] or { Kit.CREAM, Kit.CREAM }
	gradient(pic, fills[1], fills[2])
	Kit.corner(pic, UDim.new(0, 16))
	Kit.stroke(pic, 3)
	local icon = frame("Icon", pic)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromOffset(s.picIcon, s.picIcon)
	Icons.draw(item.icon, icon)
	local badge = item.badge
	if badge then
		-- (issue 2398) a sticker across the picture panel's top right edge, above the picture: on the panel's foot
		-- "Bonus" hid part of the item
		local tag = frame("Tag", pic)
		tag.AnchorPoint = Vector2.new(1, 0.3)
		tag.Position = UDim2.new(1, -6, 0, 0)
		tag.AutomaticSize = Enum.AutomaticSize.X
		tag.Size = UDim2.fromOffset(0, s.tag + 8)
		tag.Rotation = -8
		tag.BackgroundTransparency = 0
		tag.BackgroundColor3 = if badge == "+1" then BADGE_GREEN else BADGE_PINK
		tag.ZIndex = 3
		Kit.corner(tag, UDim.new(0, 12))
		local ring = Kit.stroke(tag, 3)
		ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local tagPad = Instance.new("UIPadding")
		tagPad.PaddingLeft, tagPad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
		tagPad.Parent = tag
		local label = Kit.outlined("Text", tag)
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = UDim2.fromScale(0, 0.5)
		label.TextSize = s.tag
		Kit.keepSmall(label, s.tag) -- (bigTextTrue, issue 4512) the sticker stands on the picture
		label.ZIndex = 3
		label.Text = badge
	end

	local name = words("Name", card, s.name)
	name.LayoutOrder = 2
	name.Size = UDim2.new(1, 0, 0, s.name + 4)
	Kit.shrinkToFit(name, s.name)
	name.Text = item.name
	if s.what > 0 then
		local what = words("What", card, s.what)
		what.LayoutOrder = 3
		what.FontFace = Kit.BODY_FACE
		what.TextColor3 = Kit.INK_SOFT
		what.TextWrapped = true
		what.Size = UDim2.new(1, 0, 0, s.what * 2 + 4)
		what.AutomaticSize = Enum.AutomaticSize.Y -- a narrow card needs a third line (Sync's B6 on the iPad)
		what.Text = item.what
	end
	local price = item.price
	local line = if price then `{price} Robux` else item.note
	if line then
		local each = words("Each", card, s.each)
		each.LayoutOrder = 4
		each.TextColor3 = Kit.INK_SOFT
		each.Size = UDim2.new(1, 0, 0, s.each + 4)
		Kit.shrinkToFit(each, s.each)
		each.Text = line
	end
end

-- (switch starterTidy, issue 1995, Derek 2026-12-07: "the +'s inside the bubbles are a little off centered" and
-- "remove this text nothing random not needed remember no bloat text") the plus is drawn as two bars, so it sits
-- dead centre whatever the font does with the glyph, and the fine print line under the cards is gone.
local TIDY_FLAG = "starterTidy"

local function bar(
	name: string,
	parent: Frame,
	wide: number,
	tall: number,
	colour: Color3,
	z: number
)
	local b = frame(name, parent)
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromScale(0.5, 0.5)
	b.Size = UDim2.fromOffset(wide, tall)
	b.BackgroundTransparency = 0
	b.BackgroundColor3 = colour
	b.ZIndex = z
	Kit.corner(b, UDim.new(0.5, 0))
end

local function drawPlus(order: number, s: Sizes, parent: Frame)
	local plus = frame(`Plus{order}`, parent)
	plus.LayoutOrder = order
	plus.Size = UDim2.fromOffset(s.plus, s.plus)
	plus.BackgroundTransparency = 0
	plus.BackgroundColor3 = Kit.WHITE
	gradient(plus, PLUS_TOP, PLUS_BOTTOM)
	Kit.corner(plus, UDim.new(0.5, 0))
	Kit.stroke(plus, 4)
	if LiveFlags.isOn(TIDY_FLAG) then
		-- even numbers of pixels, so both bars share one centre
		local long = math.floor(s.plus * 0.5 / 2) * 2
		local thick = math.max(4, math.floor(s.plus * 0.16 / 2) * 2)
		local edge = 4
		bar("InkAcross", plus, long + edge, thick + edge, Kit.INK, 1)
		bar("InkDown", plus, thick + edge, long + edge, Kit.INK, 1)
		bar("Across", plus, long, thick, Kit.WHITE, 2)
		bar("Down", plus, thick, long, Kit.WHITE, 2)
		return
	end
	local mark = Kit.outlined("Mark", plus)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.TextSize = math.floor(s.plus * 0.7)
	mark.Text = "+"
end

local function tick()
	local p = parts
	local ends = endsAt
	if p == nil then
		return
	end
	p.timer.Visible = ends ~= nil
	if ends then
		p.timer.Text = StarterViewRules.windowNote(
			StarterViewRules.left(ends, Workspace:GetServerTimeNow()),
			LiveFlags.isOn(StarterViewRules.NO_CLOCK_FLAG),
			LiveFlags.isOn(StarterRules.TWENTY_FLAG)
		)
	end
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local withPet = LiveFlags.isOn(StarterViewRules.PET_FLAG)
	-- a fourth card needs a wider window, so every name still fits on one line on a phone
	local width =
		math.min(s.width + (if withPet then PET_WIDER else 0), screenWidth(scale) - SCREEN_MARGIN)
	width = Window.phoneWidth(p.window, width) -- (phoneFill, issue 3239) the room's whole width on a phone
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad + 4), pad
	p.stack.Padding = UDim.new(0, s.gap)
	p.timer.TextSize = s.timer
	p.timer.Size = UDim2.fromOffset(0, s.timer + 8)
	p.timer.Position = UDim2.new(1, -CLOSE_ROOM, 0.5, 0)

	-- the three cards (four with Midas) with plus signs between them, fitted to the window
	clear(p.items)
	local shown = table.clone(items)
	if withPet then
		table.insert(shown, StarterViewRules.petItem())
	end
	local count = math.max(#shown, 1)
	local inner = width - 2 * s.pad
	local itemW =
		math.min(s.itemW, math.floor((inner - (count - 1) * s.plus - (2 * count - 2) * 10) / count))
	for index, item in shown do
		if index > 1 then
			drawPlus(index * 2 - 1, s, p.items)
		end
		drawItem(item, index * 2, s, itemW, p.items)
	end

	-- the struck total, Get pack and the saving: the saving only when every price is known and it is real (the
	-- three passes only: Midas has no price of his own)
	local total, percent = StarterViewRules.saving(items, pack)
	-- (starterTriple, issue 2360) the sum of the parts in plain words, never struck, and no saving tag
	local plain = StarterViewRules.plain(LiveFlags.isOn)
	if plain then
		percent = nil
	end
	p.was.Visible = total ~= nil
	p.was.TextSize = s.was
	p.was.Size = UDim2.fromOffset(0, s.buyH)
	p.was.Text = if total == nil
		then ""
		elseif plain then StarterViewRules.worthText(total)
		else `<s><font color="{STRIKE}">{total} Robux</font></s>`
	local price = pack
	p.buy.Visible = price ~= nil
	p.buy.Text = if price then StarterViewRules.buyText(price) else ""
	p.buy.TextSize = s.buyText
	p.buy.Size = UDim2.fromOffset(0, math.max(s.buyH, math.ceil(MIN_TAP / scale)))
	p.save.Visible = percent ~= nil
	p.saveLabel.TextSize = s.save
	p.saveLabel.Text = if percent then StarterViewRules.saveText(percent) else ""
	p.save.Size = UDim2.fromOffset(0, s.save + 10)
	p.buyRow.Size = UDim2.new(1, 0, 0, s.buyH + 8)

	fitBuyRow(
		p,
		s,
		inner,
		if total == nil
			then ""
			elseif plain then StarterViewRules.worthText(total)
			else `{total} Robux`,
		p.saveLabel.Text
	)

	stackBuyRow(p)

	p.fine.Visible = s.fine > 0 and not LiveFlags.isOn(TIDY_FLAG)
	p.fine.TextSize = math.max(s.fine, 14)
	p.fine.Size = UDim2.new(1, 0, 0, s.fine + 6)
	p.fine.Text = StarterViewRules.fine(withPet)
	tick()
end

function StarterWindow.set(
	newItems: { StarterViewRules.Item },
	newPack: number?,
	newEndsAt: number?
)
	items, pack, endsAt = newItems, newPack, newEndsAt
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

function StarterWindow.onBuy(fn: () -> ())
	table.insert(buyListeners, fn)
end

function StarterWindow.build(root: Instance): Frame
	local window = Window.new(StarterViewRules.WINDOW, StarterViewRules.TITLE, "Gift", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)

	-- "Ends in 1d 20h" in the title band, right of the title: never seconds
	local timer = words("Timer", window.band, 20)
	timer.AnchorPoint = Vector2.new(1, 0.5)
	timer.AutomaticSize = Enum.AutomaticSize.X
	timer.BackgroundTransparency = 0
	timer.BackgroundColor3 = Kit.WHITE
	Kit.corner(timer, UDim.new(0, 12))
	local timerEdge = Kit.stroke(timer, 3)
	timerEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	timerEdge.Color = Kit.line()
	local timerPad = Instance.new("UIPadding")
	timerPad.PaddingLeft, timerPad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	timerPad.Parent = timer

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = list(window.body, false, 14)
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local itemRow = frame("Items", window.body)
	itemRow.LayoutOrder = 1
	itemRow.AutomaticSize = Enum.AutomaticSize.XY
	local itemList = list(itemRow, true, 10)
	itemList.VerticalAlignment = Enum.VerticalAlignment.Center

	local buyRow = frame("BuyRow", window.body)
	buyRow.LayoutOrder = 2
	local buyList = list(buyRow, true, 16)
	buyList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	buyList.VerticalAlignment = Enum.VerticalAlignment.Center
	local was = words("Was", buyRow, 26)
	was.LayoutOrder = 1
	was.RichText = true
	was.TextColor3 = Kit.INK_SOFT
	was.AutomaticSize = Enum.AutomaticSize.X
	local buy = Window.button("Buy", "", buyRow, GREEN_TOP, GREEN_BOTTOM)
	buy.LayoutOrder = 2
	buy.AutomaticSize = Enum.AutomaticSize.X
	buy:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
	local buyPad = Instance.new("UIPadding")
	buyPad.PaddingLeft, buyPad.PaddingRight = UDim.new(0, BUY_PAD), UDim.new(0, BUY_PAD)
	buyPad.Parent = buy
	buy.Activated:Connect(function()
		if pack == nil then
			return
		end
		window.layer.Visible = false
		for _, listener in buyListeners do
			task.spawn(listener)
		end
	end)
	local save = frame("Save", buyRow)
	save.LayoutOrder = 3
	save.AutomaticSize = Enum.AutomaticSize.X
	save.Rotation = 6
	save.BackgroundTransparency = 0
	save.BackgroundColor3 = Kit.WHITE
	gradient(save, SAVE_TOP, SAVE_BOTTOM)
	Kit.corner(save, UDim.new(0, 12))
	local saveEdge = Kit.stroke(save, 3)
	saveEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local savePad = Instance.new("UIPadding")
	savePad.PaddingLeft, savePad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	savePad.Parent = save
	local saveLabel = words("Text", save, 20)
	saveLabel.AutomaticSize = Enum.AutomaticSize.X
	saveLabel.Size = UDim2.fromScale(0, 1)

	local fine = words("Fine", window.body, 16)
	fine.LayoutOrder = 3
	fine.FontFace = Kit.BODY_FACE
	fine.TextColor3 = Kit.INK_SOFT
	fine.Text = StarterViewRules.FINE

	parts = {
		window = window,
		pad = pad,
		stack = stack,
		items = itemRow,
		buyRow = buyRow,
		was = was,
		buy = buy,
		buyPad = buyPad,
		save = save,
		saveLabel = saveLabel,
		fine = fine,
		timer = timer,
	}
	local opens = 0
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			redraw()
			-- the window's "Ends in" line is read while it is open, and stops when it closes
			-- (issue 4031) one loop per open: shut and opened again inside a tick, the old loop went on beside the new
			opens += 1
			local own = opens
			task.spawn(function()
				while window.layer.Visible and own == opens do
					tick()
					-- at each whole second of the server's clock, in step with the HUD's time (issues 636, 4747)
					task.wait(StarterViewRules.untilNext(endsAt, Workspace:GetServerTimeNow()))
				end
			end)
		end
	end)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. StarterViewRules.PET_FLAG)
		:Connect(function()
			if window.layer.Visible then
				redraw()
			end
		end)
	for _, flag in { StarterRules.FLAG, "passes" } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				if not LiveFlags.isOn(flag) then
					window.layer.Visible = false
				end
			end)
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

return StarterWindow
