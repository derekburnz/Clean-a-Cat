--!strict
-- SupplyWindow: the spa supplies (issue 1616, the UI half of issue 1571; switch spaSupplies, off by default). Opened
-- from its button in the side menu, never by itself.
--
--   SupplyWindow.build(root)                       makes the window once and returns its layer ("Supplies")
--   SupplyWindow.show(held, ready, odds, coins, first)  the uses held per item, the ready items (one at most, or with
--                                                  supplyStack any mix), the Catnip Bubble Bomb's chances and the
--                                                  player's coins; `first` is the first Bubble Shampoo pack's own
--                                                  price while it is there to buy (shampooFirst), else nil
--   SupplyWindow.onReady(fn)                       fn(item or nil, on) when Use or Ready is pressed (nil puts it
--                                                  away; with supplyStack fn(item, true or false) for that row's
--                                                  own tick)
--   SupplyWindow.onBuy(fn)                         fn(item) when a pack's Buy is pressed
--
-- One row per item: its picture, "x7" after its name (with supplyCountByUse right beside Use instead), its name and what one use does, then Use (Ready, green, once it is
-- the one readied; a tap puts it away) and Buy with a coin and the pack's price. One item is ready at a time. The
-- Silk Ribbon comes from rewards only, so its row has no Buy. The bomb's row shows the chances of each rarity it
-- can bring (pictures of the rarity chips with their percentages) before a pack is bought. UI never fires remotes:
-- SupplyController asks the server, which checks every ask.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GapTidyRules = require(Shared:WaitForChild("GapTidyRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MomentOfferRules = require(Shared:WaitForChild("MomentOfferRules"))
local RoomFillRules = require(Shared:WaitForChild("RoomFillRules"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
local SupplyViewRules = require(Shared:WaitForChild("SupplyViewRules"))

local BrightRow = require(script.Parent:WaitForChild("BrightRow"))
local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MomentOffer = require(script.Parent:WaitForChild("MomentOffer"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local ShortLook = require(script.Parent:WaitForChild("ShortLook"))
local Window = require(script.Parent:WaitForChild("Window"))

local SupplyWindow = {}

SupplyWindow.WINDOW = SupplyViewRules.WINDOW

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local SOFT_TOP, SOFT_BOTTOM = Color3.fromHex("FFF6EC"), Color3.fromHex("ECDCCA")
local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFE98F"), Color3.fromHex("FFC94D")
local SCREEN_MARGIN = 64
local BRIGHT_FLAG = "supplyBright" -- (issue 5203) the rows in strong colours: teal in use, blue else
local MIN_TAP = 44 -- real px
local SHORT_SHIFT = 4 -- design px below the middle on a short screen: four rows of full size taps fill it

local SIZES = {
	full = {
		width = 760,
		band = 72,
		title = 34,
		badge = 96,
		pad = 16,
		row = 96,
		pic = 72,
		name = 24,
		text = 19,
		gap = 8,
	},
	short = {
		width = 760,
		band = 56,
		title = 28,
		badge = 80,
		pad = 6,
		row = 64,
		pic = 56,
		name = 22,
		text = 19,
		gap = 3,
	},
}
type Sizes = typeof(SIZES.full)
local USE_W, BUY_W = 118, 128 -- design px
-- Switch supplyRow (issue 1759, Derek 2026-12-04: "the +10 should be more obvious your buying 10 and not outside the
-- box edge", and "use and money bubbles overlapping and I feel like use should be on the very side maybe left side"):
-- Use sits at the row's left edge, in the same place on every row whether it shows or not; the picture and the words
-- follow it; Buy stays at the right with a big "x10" inside it, above the coin and the price. The held
-- count chip stays inside its picture.
local ROW_FLAG = "supplyRow"
local USE_W_LEFT, USE_W_SHORT, BUY_W_WIDE = 104, 96, 108 -- design px
local COIN, PRICE_TEXT = 22, 20 -- design px: the coin and the price on Buy's lower line
local ODDS = 28 -- design px: the bomb's chances line
local COUNT = 24 -- design px: the "x7" chip's height
local COUNT_TEXT = 22 -- design px
local COUNT_EDGE = 3 -- design px: the count's ink outline each side (Kit.outlined)
local COUNT_GAP = 8 -- design px between the name and its count
-- Switch supplyCountByUse (issue 4203, Derek 2026-12-23: "put the amount of supplys beside use"): the "x7" stands
-- right beside the Use button, in a column of its own that is as wide as the widest count shown, so it is in the
-- same place on every row; the name keeps its line to itself.
local COUNT_BY_GAP = 6 -- design px between Use and its count, and between the count and what follows
local COUNT_SPARE = 1.2 -- a device draws words about a fifth wider than TextService says (issue 2483)

type Row = {
	item: string,
	frame: Frame,
	edge: UIStroke,
	pic: Frame,
	count: TextLabel,
	name: TextLabel,
	does: TextLabel,
	odds: Frame?,
	use: TextButton,
	buy: TextButton?,
}

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	stack: UIListLayout,
	rows: { Row },
}

local parts: Parts? = nil
local shownHeld: { [string]: number } = {}
local shownReady: { string } = {}
local shownOdds: { SupplyViewRules.Odd } = {}
local shownCoins = 0
local shownFirst: number? = nil -- (shampooFirst) the Bubble Shampoo row's price while the first pack is there to buy
local readyListeners: { (item: string?, on: boolean?) -> () } = {}
local buyListeners: { (item: string) -> () } = {}
local emptyListeners: { (item: string) -> () } = {}

local function words(name: string, parent: Instance, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function paint(button: TextButton, top: Color3, bottom: Color3)
	local g = button:FindFirstChildOfClass("UIGradient") :: UIGradient?
	if g then
		g.Color = ColorSequence.new(top, bottom)
	end
end

-- The chances line's width across (design px): each rarity pill and its share with `gap` between them; `tight` pills
-- keep only a thin side pad (Kit.chipWidth's room). Issue 2736: an inline line that is too wide ran under the price.
local ODDS_SHARE = 19 -- design px: each share's words
local ODDS_SPARE = 1.2 -- the ui CONTEXT's measure: words need about a fifth more on a device than measured here
local function oddsWidth(gap: number, tight: boolean): number
	local total = 0
	for _, odd in shownOdds do
		local chip = if tight then Kit.chipTightWidth(odd.rarity) else Kit.chipWidth(odd.rarity)
		local share = math.ceil(
			TextService:GetTextSize(
				SupplyViewRules.percent(odd.percent),
				ODDS_SHARE,
				Kit.FONT,
				Vector2.new(1000, 100)
			).X
		)
		total += chip + share + 2 * gap
	end
	return total
end

local function fillOdds(row: Row, height: number, tight: boolean?)
	local box = row.odds
	if box == nil then
		return
	end
	-- (supplyBright) the same odds as last drawn stay, with their outlines
	local parts = { tostring(LiveFlags.isOn(BRIGHT_FLAG)), tostring(height), tostring(tight) }
	for _, odd in shownOdds do
		table.insert(parts, `{odd.rarity}={odd.percent}`)
	end
	local key = table.concat(parts, "|")
	if LiveFlags.isOn(BRIGHT_FLAG) and box:GetAttribute("Drawn") == key then
		return
	end
	box:SetAttribute("Drawn", key)
	for _, child in box:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if #shownOdds == 0 then
		local none = words("None", box, 19)
		none.LayoutOrder = 1
		none.AutomaticSize = Enum.AutomaticSize.X
		none.Size = UDim2.fromOffset(0, height)
		none.Text = "No rare cats yet: earn a star first"
		none.FontFace = Kit.BODY_FACE
		return
	end
	for index, odd in shownOdds do
		-- (issue 4320) held to its tight width, the name whole: with textSizeFit a room of 1 drew a pill 1 px wide
		local room = if tight then Kit.chipTightWidth(odd.rarity) else nil
		Kit.rarityChip(box, odd.rarity, height - 4, index * 2 - 1, room)
		local share = words(`Share{index}`, box, ODDS_SHARE)
		share.LayoutOrder = index * 2
		share.AutomaticSize = Enum.AutomaticSize.X
		share.Size = UDim2.fromOffset(0, height)
		share.Text = SupplyViewRules.percent(odd.percent)
	end
end

-- (gapTidy) a row drawn `grow` times its size, everything in it alike
local GROW_NAME = "Grow"
local function growRow(row: Row, grow: number)
	local scale = row.frame:FindFirstChild(GROW_NAME) :: UIScale?
	if grow <= 1 then
		if scale then
			scale:Destroy()
		end
		return
	end
	local made: UIScale = scale or Instance.new("UIScale")
	made.Name = GROW_NAME
	made.Scale = grow
	made.Parent = row.frame
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(Window.wide(s.width, p.window), Kit.screenWidth(scale) - SCREEN_MARGIN)
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	-- (issue 4283) the rows take the card's real width: its tab group's (tabRowWide) can be wider than this window
	-- asked for, and left a blank strip at their right
	width = math.max(width, p.window.card.Size.X.Offset)
	local tap = math.ceil(MIN_TAP / scale)
	local edge = if short then 2 else 8 -- a short screen keeps only a thin rim around the full size buttons
	local rowH = math.max(s.row, tap + edge)
	-- (roomFill, issue 3646) the rows spread over the room the tab group's frame (the Build tab's) leaves under
	-- them: as much more above, between and below them, so no blank band shows under the last one
	local fill = RoomFill.spare(p.window)
	-- (gapTidy, issue 3895) on a tablet or a PC the rows themselves grow into that room, close together from the top
	local grow = 1
	local share = 0
	local gap = s.gap
	if LiveFlags.isOn(GapTidyRules.FLAG) and not short then
		local held = #p.rows * rowH
		for _, row in p.rows do
			held += if row.odds then ODDS + 4 else 0
		end
		-- (issue 4283) the outlines grow with the rows, so the gaps do too, and keep the rows apart
		local gaps = #p.rows - 1
		grow = GapTidyRules.rowGrow(fill, held + gaps * GapTidyRules.ROW_GAP, width - 2 * s.pad)
		gap = math.floor(GapTidyRules.ROW_GAP * grow)
		Window.filled(p.window, math.ceil(held * (grow - 1)) + gaps * (gap - GapTidyRules.ROW_GAP))
	else
		share = RoomFillRules.gap(fill, #p.rows, rowH)
		Window.filled(p.window, share * (#p.rows + 1))
	end
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad + share), UDim.new(0, s.pad + share)
	p.stack.Padding = UDim.new(0, gap + share)
	local inner = math.floor((width - 2 * s.pad) / grow)
	local byUse = LiveFlags.isOn(SupplyViewRules.COUNT_FLAG)
	local countCol = 0
	if byUse then
		countCol = math.ceil(
			TextService:GetTextSize(
				SupplyViewRules.widestCount(shownHeld, SupplyRules.ITEMS),
				COUNT_TEXT,
				Kit.FONT,
				Vector2.new(1000, 100)
			).X * COUNT_SPARE
		) + 2 * COUNT_EDGE
	end
	local countRoom = if byUse then countCol + COUNT_BY_GAP else 0
	local offer = MomentOffer.now() -- (momentOffer, issue 5142) beside the first price the player is short of coins for
	for _, row in p.rows do
		growRow(row, grow)
		local shop = LiveFlags.isOn(SupplyRules.SHOP_FLAG)
		local info = SupplyRules.info(row.item, shop) :: SupplyRules.Info
		local held = shownHeld[row.item] or 0
		local isReady = table.find(shownReady, row.item) ~= nil and held > 0
		local sideUse = LiveFlags.isOn(ROW_FLAG)
		local useW = if not sideUse then USE_W elseif short then USE_W_SHORT else USE_W_LEFT
		local buyW = if sideUse then BUY_W_WIDE else BUY_W
		-- the same columns on every row, Buy or not
		local buttons = if sideUse then buyW else USE_W + BUY_W + 8
		local picX = if sideUse then 10 + useW + countRoom + (if short then 6 else 12) else 10
		-- (supplyCountByUse) with Use at the right, its count stands on its left and takes that room from the words
		local taken = buttons + (if sideUse then 0 else countRoom)
		local textX = picX + s.pic + (if sideUse and short then 8 else 12)
		-- on a short screen the bomb's chances take the place of its words, so the window fits a phone held sideways;
		-- issue 2736: only when they fit beside the price (with tight pills and gaps if need be), else a line below
		local oddsRoom = inner - textX - taken - 14
		local oddsGap = if sideUse then 3 else 6
		local oddsTight = false
		-- (words are measured with ODDS_SPARE on top: a phone draws them wider than TextService says, issue 2483)
		local oddsInline = short and row.odds ~= nil
		if oddsInline and oddsWidth(oddsGap, false) * ODDS_SPARE > oddsRoom then
			oddsGap, oddsTight = 3, true
			oddsInline = oddsWidth(oddsGap, true) * ODDS_SPARE <= oddsRoom
		end
		local tall = rowH + (if row.odds and not oddsInline then ODDS + 4 else 0)
		row.frame.Size = UDim2.fromOffset(inner, tall)
		row.edge.Color = if isReady then Kit.TICK_STRONG else Kit.INK
		row.edge.Thickness = if isReady then 5 else 3
		row.frame.BackgroundColor3 = if isReady then Color3.fromHex("EAFBE4") else Kit.WHITE
		row.pic.Size = UDim2.fromOffset(s.pic, s.pic)
		row.count.Text = SupplyViewRules.count(held)
		row.count.Size = UDim2.fromOffset(0, COUNT)
		row.pic.Position = UDim2.fromOffset(picX, (rowH - s.pic) / 2)
		local textW = inner - textX - taken - 20
		local price: number = info.price or 0
		local first = shownFirst
		if first ~= nil and row.item == SupplyRules.SHAMPOO then
			price = first :: number
		end
		local room = SupplyRules.count(shownHeld, row.item) + (info.pack or 0) <= SupplyRules.MAX
		local buttonH = math.min(rowH - math.min(edge, 6), math.max(tap, 52))
		local buttonY = (rowH - buttonH) / 2
		-- (momentOffer) left of Buy, in what the words leave: one line of them on a phone, else two
		local wants = info.pack ~= nil and room and shownCoins < price and not oddsInline
		local keeps = math.max(
			TextService:GetTextSize(info.name, s.name, Kit.FONT, Vector2.new(1000, 100)).X,
			TextService:GetTextSize(info.does, s.text, Kit.FONT, Vector2.new(10000, 1000)).X
				* (if short then 1 else 0.6)
		)
		local made = MomentOffer.draw(
			row.frame,
			if wants then offer else nil,
			MomentOfferRules.SUPPLIES,
			buttonH,
			math.floor(textW - keeps - 16)
		)
		if made then
			made.AnchorPoint = Vector2.new(1, 0)
			made.Position = UDim2.fromOffset(textX + textW, buttonY)
			textW -= made.Size.X.Offset + 12
			offer = nil
		end
		-- (issue 2398) the "x7" stands right after the name, not on the picture: a word over a picture hides it
		local countW = math.ceil(
			TextService:GetTextSize(row.count.Text, COUNT_TEXT, Kit.FONT, Vector2.new(1000, 100)).X
		) + 2 * COUNT_EDGE
		local nameW = math.min(
			if byUse then textW else textW - countW - COUNT_GAP,
			math.ceil(
				TextService:GetTextSize(info.name, s.name, Kit.FONT, Vector2.new(1000, 100)).X
			) + 4
		)
		-- (menuTidy, issue 4372) the name and its words stand in the row's middle, level with the picture and the
		-- buttons: on a tablet or a PC they hung at its top
		local nameY = 6
		if LiveFlags.isOn("menuTidy") and not oddsInline then
			local lines = math.max(
				1,
				math.ceil(
					TextService:GetTextSize(info.does, s.text, Kit.FONT, Vector2.new(10000, 1000)).X
						/ math.max(textW, 1)
				)
			)
			nameY = math.max(6, (rowH - (s.name + 4) - lines * s.text * 1.2) // 2)
		end
		row.name.Text = info.name
		row.name.Position = UDim2.fromOffset(textX, nameY)
		row.name.Size = UDim2.fromOffset(nameW, s.name + 4)
		Kit.shrinkToFit(row.name, s.name)
		local useX = if sideUse then 10 else inner - 10 - buttons
		row.count.AnchorPoint = Vector2.new(0, 0)
		if byUse then
			-- beside Use, level with its middle: after it when Use is at the left edge, before it otherwise
			row.count.AutomaticSize = Enum.AutomaticSize.None
			row.count.TextXAlignment = Enum.TextXAlignment.Center
			row.count.Size = UDim2.fromOffset(countCol, COUNT)
			row.count.Position = UDim2.fromOffset(
				if sideUse then useX + useW + COUNT_BY_GAP else useX - COUNT_BY_GAP - countCol,
				buttonY + (buttonH - COUNT) / 2
			)
		else
			row.count.AutomaticSize = Enum.AutomaticSize.X
			row.count.Position =
				UDim2.fromOffset(textX + nameW + COUNT_GAP, nameY + (s.name + 4 - COUNT) / 2)
		end
		row.does.Text = info.does
		row.does.Position = UDim2.fromOffset(textX, nameY + s.name + 4)
		row.does.Size = UDim2.fromOffset(textW, rowH - (nameY + 6 + s.name + 4))
		row.does.TextSize = s.text
		if select(2, Kit.screenScale()) then
			Kit.keepSmall(row.does, math.max(s.text, Kit.MIN_TEXT)) -- (bigTextTrue, issue 4512) a phone's row is set
		end
		local odds = row.odds
		if odds then
			local oddsList = odds:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
			if oddsList then
				oddsList.Padding = UDim.new(0, if oddsInline then oddsGap else 6)
			end
			if oddsInline then
				odds.Position = UDim2.fromOffset(textX, 6 + s.name + 6)
				odds.Size = UDim2.fromOffset(oddsRoom, ODDS)
			else
				odds.Position = UDim2.fromOffset(10, rowH)
				odds.Size = UDim2.fromOffset(inner - 20, ODDS)
			end
			row.does.Visible = not oddsInline
			fillOdds(row, ODDS, oddsInline and oddsTight)
		end
		row.use.Size = UDim2.fromOffset(useW, buttonH)
		row.use.Position = UDim2.fromOffset(useX, buttonY)
		row.use.TextSize = 22
		-- (supplyShop) Use always shows; with none left a tap says "Out of stock"
		row.use.Visible = held > 0 or shop
		-- a tick, so a child who cannot read sees it is on; (supplyUsing, issue 3729, Derek 2026-12-21: "instead of
		-- ready for supply show using") the word says it is in use
		local onWord = if LiveFlags.isOn("supplyUsing") then "✓ Using" else "✓ Ready"
		row.use.Text = if isReady then onWord else "Use"
		-- (supplyPics, issue 4268, off by default) a hand on Use and a tick picture on Using (the word then drops its
		-- typed tick), the words a little smaller where the button is narrow; with no room the words stay alone
		if LiveFlags.isOn("supplyPics") then
			local word = if isReady then (string.gsub(onWord, "^✓ ", "")) else "Use"
			local size, side = ButtonPic.fitSmall(word, 22, ButtonPic.side(buttonH), useW, 16)
			if size then
				row.use.Text = word
				row.use.TextSize = size
			end
			ButtonPic.set(
				row.use,
				if not size then nil elseif isReady then "Check" else "Hand",
				side
			)
		elseif row.use:FindFirstChild(ButtonPic.PIC) then
			ButtonPic.set(row.use, nil, 0) -- the switch went off while the window was built
		end
		if select(2, Kit.screenScale()) then
			Kit.keepSmall(row.use, row.use.TextSize) -- (bigTextTrue, issue 4512) Use has a set width
		end
		if isReady then
			paint(row.use, GREEN_TOP, GREEN_BOTTOM)
			row.use.TextColor3 = Kit.WHITE
			row.use.TextStrokeTransparency = 0
		else
			paint(row.use, SOFT_TOP, SOFT_BOTTOM)
			row.use.TextColor3 = Kit.INK
			row.use.TextStrokeTransparency = 1
		end
		local buy = row.buy
		if buy then
			buy.Visible = info.pack ~= nil -- the Silk Ribbon is sold only with supplyShop
		end
		if buy and info.pack ~= nil then
			buy.Size = UDim2.fromOffset(buyW, buttonH)
			buy.Position = UDim2.fromOffset(inner - 10 - buyW, buttonY)
			buy.TextSize = 22
			-- (shortEvery, issue 4017) too few coins is the clear red; a full shelf stays pale
			local red = room and shownCoins < price and ShortLook.every()
			if red then
				paint(buy, ShortLook.face(SOFT_TOP, SOFT_BOTTOM))
			elseif room and shownCoins >= price then
				paint(buy, GOLD_TOP, GOLD_BOTTOM)
			else
				paint(buy, SOFT_TOP, SOFT_BOTTOM)
			end
			buy.TextColor3 = if red then Kit.WHITE else Kit.INK
			for _, name in { "Amount", "Price" } do
				local label = buy:FindFirstChild(name)
				if label and label:IsA("TextLabel") then
					ShortLook.words(label :: TextLabel, red)
				end
			end
			buy.Text = `    {price}` -- room for the coin in front
			local plus = buy:FindFirstChild("Plus")
			if plus and plus:IsA("TextLabel") then
				local plusLabel = plus :: TextLabel
				plusLabel.Text = `+{info.pack or 0}`
				plusLabel.Visible = not sideUse
			end
			-- (supplyRow) "x10" inside the button, then the coin and the price in the room that is left
			local amount = buy:FindFirstChild("Amount")
			if amount and amount:IsA("TextLabel") then
				local amountLabel = amount :: TextLabel
				amountLabel.Text = `x{info.pack or 0}`
				amountLabel.Visible = sideUse
			end
			local coin = buy:FindFirstChild("Coin")
			local priceLabel = buy:FindFirstChild("Price")
			if coin and coin:IsA("Frame") and priceLabel and priceLabel:IsA("TextLabel") then
				-- the coin and the price as one group in the middle of the button's lower half
				local label = priceLabel :: TextLabel
				local say = tostring(price)
				local sayW = math.ceil(
					TextService:GetTextSize(say, PRICE_TEXT, Kit.FONT, Vector2.new(1000, 100)).X
				) + 2
				local left = math.max(6, (buyW - (COIN + 4 + sayW)) / 2)
				local coinFrame = coin :: Frame
				coinFrame.Size = if sideUse
					then UDim2.fromOffset(COIN, COIN)
					else UDim2.fromOffset(26, 26)
				coinFrame.Position = if sideUse
					then UDim2.new(0, left, 0.72, 0)
					else UDim2.new(0, 12, 0.5, 0)
				label.Visible = sideUse
				label.Text = say
				label.TextSize = PRICE_TEXT
				Kit.keepSmall(label, PRICE_TEXT) -- (bigTextTrue, issue 4512) in the room measured for it
				label.AnchorPoint = Vector2.new(0, 0.5)
				label.Position = UDim2.new(0, left + COIN + 4, 0.72, 0)
				label.Size = UDim2.fromOffset(sayW, COIN + 4)
				if sideUse then
					buy.Text = ""
				end
			end
		end
		if LiveFlags.isOn(BRIGHT_FLAG) then
			BrightRow.paint(row.frame, if isReady then BrightRow.TEAL else BrightRow.BLUE)
			if isReady then
				row.edge.Color = Kit.TICK_STRONG -- the row in use keeps its green ring
			end
			BrightRow.words(row.frame)
			BrightRow.plateUnder(made)
		else
			BrightRow.plain(row.frame)
		end
	end
end

function SupplyWindow.show(
	held: { [string]: number },
	ready: { string },
	odds: { SupplyViewRules.Odd },
	coins: number,
	first: number?
)
	shownHeld, shownReady, shownOdds, shownCoins, shownFirst = held, ready, odds, coins, first
	-- (payLight, issue 5192) every wash's pay comes here: a shut window draws as it opens, not under the photo
	local p = parts
	if p ~= nil and not p.window.layer.Visible and LiveFlags.isOn("payLight") then
		return
	end
	redraw()
end

function SupplyWindow.onReady(fn: (item: string?, on: boolean?) -> ())
	table.insert(readyListeners, fn)
end

function SupplyWindow.onBuy(fn: (item: string) -> ())
	table.insert(buyListeners, fn)
end

-- (supplyShop) fn(item) when Use is pressed on an item the player has none of.
function SupplyWindow.onEmpty(fn: (item: string) -> ())
	table.insert(emptyListeners, fn)
end

local function makeRow(item: string, order: number, parent: Instance): Row
	local frame = Instance.new("Frame")
	frame.Name = item
	frame.LayoutOrder = order
	frame.BackgroundColor3 = Kit.WHITE
	Kit.corner(frame, UDim.new(0, 16))
	local edge = Kit.stroke(frame, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	frame.Parent = parent

	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.Parent = frame
	Icons.draw(SupplyViewRules.PICTURES[item], pic)
	local count = Kit.outlined("Count", frame)
	count.AutomaticSize = Enum.AutomaticSize.X
	count.TextSize = COUNT_TEXT
	Kit.keepSmall(count, COUNT_TEXT) -- (bigTextTrue, issue 4512) on the picture's corner, in a box of set height
	count.ZIndex = 4

	local name = words("Name", frame, 24)
	local does = words("Does", frame, 19)
	does.FontFace = Kit.BODY_FACE
	does.TextWrapped = true
	does.TextYAlignment = Enum.TextYAlignment.Top

	local odds: Frame? = nil
	if item == SupplyRules.BOMB then
		local line = Instance.new("Frame")
		line.Name = "Odds"
		line.BackgroundTransparency = 1
		line.Parent = frame
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, 6)
		list.Parent = line
		odds = line
	end

	local use = Window.button("Use", "Use", frame, SOFT_TOP, SOFT_BOTTOM)
	use.Activated:Connect(function()
		if (shownHeld[item] or 0) <= 0 then
			for _, listener in emptyListeners do
				task.spawn(listener, item)
			end
			return
		end
		local isReady = table.find(shownReady, item) ~= nil
		if LiveFlags.isOn(SupplyRules.STACK_FLAG) then
			-- (supplyStack) each row has its own tick: on or off beside the others
			for _, listener in readyListeners do
				task.spawn(listener, item, not isReady)
			end
			return
		end
		local next: string? = if isReady then nil else item
		for _, listener in readyListeners do
			task.spawn(listener, next, nil)
		end
	end)

	local buy: TextButton? = nil
	if (SupplyRules.info(item, true) :: SupplyRules.Info).pack ~= nil then
		local b = Window.button("Buy", "", frame, GOLD_TOP, GOLD_BOTTOM)
		b.TextColor3 = Kit.INK
		b.TextStrokeTransparency = 1
		local coin = Instance.new("Frame")
		coin.Name = "Coin"
		coin.BackgroundTransparency = 1
		coin.AnchorPoint = Vector2.new(0, 0.5)
		coin.Position = UDim2.new(0, 12, 0.5, 0)
		coin.Size = UDim2.fromOffset(26, 26)
		coin.Parent = b
		Icons.draw("Coins", coin)
		local plus = Kit.outlined("Plus", b)
		plus.AnchorPoint = Vector2.new(1, 0)
		plus.Position = UDim2.new(1, 4, 0, -14)
		plus.AutomaticSize = Enum.AutomaticSize.X
		plus.TextSize = 19
		local amount = words("Amount", b, 24)
		amount.AnchorPoint = Vector2.new(0.5, 0.5)
		amount.Position = UDim2.fromScale(0.5, 0.3)
		amount.Size = UDim2.new(1, -8, 0, 26)
		amount.TextXAlignment = Enum.TextXAlignment.Center
		amount.Visible = false
		local priceLabel = words("Price", b, 22)
		priceLabel.Visible = false
		b.Activated:Connect(function()
			for _, listener in buyListeners do
				task.spawn(listener, item)
			end
		end)
		buy = b
	end

	return {
		item = item,
		frame = frame,
		edge = edge,
		pic = pic,
		count = count,
		name = name,
		does = does,
		odds = odds,
		use = use,
		buy = buy,
	}
end

function SupplyWindow.build(root: Instance): Frame
	local window = Window.new(
		SupplyWindow.WINDOW,
		"Spa supplies",
		SupplyViewRules.PICTURES.BubbleShampoo,
		root
	)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Parent = window.body
	local rows: { Row } = {}
	for index, item in SupplyRules.ITEMS do
		table.insert(rows, makeRow(item, index, window.body))
	end
	parts = { window = window, pad = pad, stack = stack, rows = rows }
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			redraw()
		end
	end)
	-- (roomFill) the room its tab group's frame leaves changed: the rows spread over it
	RoomFill.onFill(window, function()
		if window.layer.Visible and RoomFill.on() then
			redraw()
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ROW_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BRIGHT_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SupplyRules.SHOP_FLAG)
		:Connect(redraw)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SupplyViewRules.COUNT_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SupplyRules.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(SupplyRules.FLAG) then
				window.layer.Visible = false
			end
		end)
	Window.onTextSize(window.layer, redraw)
	MomentOffer.onChanged(function()
		if window.layer.Visible then
			redraw()
		end
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

return SupplyWindow
