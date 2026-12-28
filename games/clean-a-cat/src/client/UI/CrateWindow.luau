--!strict
-- CrateWindow: the crate window (issue 526 item 4), from Design-Agent's pets.html "crate" and "goodcrate" states.
-- Behind the live switch crateWindow, off by default; with it on, a tap on the crate by the tub opens this window
-- instead of opening the crate at once (CrateWindowController).
--
--   CrateWindow.build(root)                makes the window once and returns its layer (UI registers "Crate")
--   CrateWindow.set(kind, count, rows)     draws crate `kind` (CrateViewRules.rows), `count` of them held
--   CrateWindow.onOpen(fn)                 fn(kind) when Open crate is pressed
--   CrateWindow.setShop(rows)              the Robux rows (CrateViewRules.shopRows), {} for none
--   CrateWindow.onBuy(fn)                  fn(key) when a Robux row's price button is pressed
--
-- Every pet in the crate with its chance and its boost, before anything is opened: the same list the server rolls
-- from (CrateRules.odds), adding to 100. A pet the player has not got yet draws as a shadow. The good crate (the day
-- 2 gift) has its own title and its own chances, so it is never mixed up with the normal one. Bought crates (issue
-- 514, switch crateShop) sit under Open crate as plain rows ("5 crates", "199 Robux"), on the normal crate only and
-- only where PolicyService allows paid random items; the chance list is beside them on the same screen, seen before
-- any tap, and Roblox's own prompt is the confirm. Open crate closes the window, so the player sees the lid open in
-- the world; a buy leaves it open, so the count goes up in front of them. UI never fires remotes:
-- CrateWindowController sends the open and the buy, and the server rolls.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))

local BonusPic = require(script.Parent:WaitForChild("BonusPic"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local ShopMotion = require(script.Parent:WaitForChild("ShopMotion"))
local TextRoom = require(script.Parent:WaitForChild("TextRoom"))
local Window = require(script.Parent:WaitForChild("Window"))

local CrateWindow = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local BOX_TOP, BOX_EDGE = Color3.fromHex("FFF6D6"), Color3.fromHex("F0CF6B")
local BUY_TOP, BUY_BOTTOM = Color3.fromHex("8FD8FF"), Color3.fromHex("4FB3F0") -- quieter than Open crate's green
local MIN_TAP = 44 -- real px
local BUY_TIDY_FLAG = "crateBuyTidy"
local BIG_ROWS_FLAG = "bigTextRows" -- (issue 4459) rows with Roblox's bigger text sizes on the smallest phone
local LABEL_GAP = 2 -- design px between a Robux row's label and its price button
local BUY_PIC = 36 -- design px: the crate picture on a Robux row (crateBuyRow, issue 1801)
local BUY_PIC_MIN = 26 -- real px: its least on a small phone
local BUY_PIC_TINY = 22 -- real px: on the very shortest screens, where Open crate and both rows must still fit
local TEXT_FLOOR = 19 -- Kit's MIN_TEXT: no text is drawn smaller
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local SHORT_SHIFT = 4 -- design px below the middle on a short screen (Window's default is 33)
local SHORT_LINES = 4 -- lines of pets a short screen shows before the list scrolls (crateTypes' ten pets are five)
local FULL_LINES = 5 -- the same on a bigger screen (cosmeticCrates: the Bubble Crate's 19 pets are ten)
local GRID_EDGE = 4 -- design px kept clear inside the pet list, for the rows' outlines
local SCROLL_BAR = 8 -- design px: the pet list's scroll bar, beside the rows

-- Sizes in design pixels: full, then compact for a short screen (a phone held sideways).
local SIZES = {
	full = {
		width = 1040,
		band = 72,
		title = 38,
		badge = 96,
		pad = 20,
		gap = 18,
		boxW = 220,
		gift = 110,
		have = 20,
		open = 60,
		openText = 26,
		rowH = 80,
		rowGap = 8,
		pic = 64, -- 48 real px at the smallest scale (Portraits' floor)
		name = 24,
		chip = 26,
		boost = 19,
		chance = 30,
		sum = 19,
		buyH = 52,
		buyText = 20,
		buyLabel = 20,
	},
	short = {
		width = 980,
		band = 56,
		title = 32,
		badge = 80,
		pad = 12,
		gap = 12,
		boxW = 170, -- 20 px narrower than before so a Legendary row keeps its boost clear of the chance (issue 836)
		gift = 72,
		have = 19,
		open = 60,
		openText = 24,
		rowH = 64, -- the picture's own height: the short window fits a 332 px phone screen (issue 658)
		rowGap = 4,
		pic = 64,
		name = 21,
		chip = 24,
		boost = 19,
		chance = 26,
		sum = 19,
		buyH = 46,
		buyText = 17,
		buyLabel = 18,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	columns: UIListLayout,
	box: Frame,
	boxList: UIListLayout,
	gift: Frame,
	have: TextLabel,
	luck: Frame,
	open: TextButton,
	shop: Frame,
	shopTitle: TextLabel,
	right: Frame,
	rightList: UIListLayout,
	grid: Frame,
	scroll: ScrollingFrame,
	scrollLayout: UIGridLayout,
	gridLayout: UIGridLayout,
	sum: TextLabel,
}

local parts: Parts? = nil
local shownKind = "normal"
local held = 0
local rows: { CrateViewRules.Row } = {}
local openListeners: { (kind: string) -> () } = {}
local shopRows: { CrateViewRules.ShopRow } = {}
local buyListeners: { (key: string) -> () } = {}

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

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else 1280
	return width / scale
end

-- The rarity tag beside a pet's name.
-- Width in design px of `text` drawn in Kit.FONT at `size` (never under the text floor, which Kit.minText keeps).
-- design px spare on a pet's line: measured text is right to about 10%, and the boost is drawn in the body face,
-- wider than Kit.FONT measures, so a line that only just fits ran into the chance on a small phone (issue 836)
local FIT_SLACK = 14
-- (issue 2838) design px between a rarity pill and the boost beside it. Studio draws a pill's word about 15% wider than
-- it is measured (issue 2483), so with 6 px "Uncommon" reached over "+15% tips" on an iPhone 14.
local PILL_GAP = 10
-- (issue 2838) design px the pill's word keeps clear of its rim each side: past that it shrinks, never spills
local PILL_INSET = 5

local function measure(text: string, size: number): number
	local drawn = math.max(size, TEXT_FLOOR)
	return math.ceil(TextService:GetTextSize(text, drawn, Kit.FONT, Vector2.new(10000, 1000)).X)
end

-- Design px for the name's column in a card `cellW` wide: what the picture and the chance leave.
-- (crateRowSlots) the list's widest name and widest chance, so every row puts its tag and its words in one place;
-- nil while the switch is off
local slots: { name: number, chance: number, beside: boolean }? = nil

local function whoWidth(row: CrateViewRules.Row, s: Sizes, cellW: number): number
	local inset = math.floor((s.rowH - s.pic) / 2)
	local chanceW = if slots then slots.chance else measure(row.chance, s.chance)
	return cellW - inset - 12 - (s.pic + 10) - chanceW - 10
end

-- The boost in its fewest words: "+5% tips" with petOddsRead, else the row's own "+5%".
local function shortBoost(row: CrateViewRules.Row): string
	if row.powerShort then
		return row.powerShort -- (crateKinds) a Garden or Royal pet's one thing: "+8% wash"
	end
	return if LiveFlags.isOn(CrateViewRules.ODDS_READ_FLAG)
		then CrateViewRules.effectShort(row.share)
		else row.boost
end

-- (crateRowFit) True when a row's rarity pill, packed as tight as it goes, and its shortest boost cannot share the
-- line under the name. On a small phone that is most rows ("Uncommon" beside "+15% tips" needs a third more than
-- the column has), and the boost ran over the chance and past the card.
local function crowded(row: CrateViewRules.Row, s: Sizes, cellW: number): boolean
	local whoW = whoWidth(row, s, cellW)
	local nameW = if slots then slots.name else measure(row.pet, s.name)
	local mixed = LiveFlags.isOn(CrateRules.MIXED_FLAG)
	-- (cosmeticCrates) with one row's pill under its name every row's is (crateRowSlots), so this one's needs room there
	local under = mixed and slots ~= nil and not slots.beside
	if not under and nameW + 8 + Kit.chipWidth(row.rarity) + FIT_SLACK <= whoW then
		return false -- the pill sits beside the name
	end
	-- and the coin picture in front of the boost: without it "Uncommon" stood 1.6 px over its rim on an iPhone 14
	local picRoom = if mixed then BonusPic.room(row.power or shortBoost(row), s.boost) else 0
	return Kit.chipTightWidth(row.rarity)
			+ picRoom
			+ PILL_GAP
			+ measure(shortBoost(row), s.boost)
			+ FIT_SLACK
		> whoW
end

-- (crateRowFit) The rarity as a round gem in its colour, for the lists whose pills do not fit: the picture's frame
-- has the same colour, so the row still shows how rare the pet is.
local function rarityGem(parent: Instance, rarity: string, size: number, order: number): Frame
	local gem = frame("Rarity", parent)
	gem.BackgroundTransparency = 0
	gem.BackgroundColor3 = Kit.RARITY[rarity] or Kit.RARITY.Common
	gem.LayoutOrder = order
	gem.Size = UDim2.fromOffset(size, size)
	Kit.corner(gem, UDim.new(0.5, 0))
	Kit.stroke(gem, 2)
	Kit.rim(gem, rarity, Kit.INK)
	return gem
end

-- Draws one pet's card. `gems` (crateRowFit): this list shows each rarity as a gem, not a pill.
local ALSO_ROW = 76 -- design px: a chance row this tall has room for a third line, the pet's other perks
local perkListeners: { (text: string) -> () } = {}

local function drawRow(
	row: CrateViewRules.Row,
	grid: GuiObject,
	order: number,
	s: Sizes,
	cellW: number,
	gems: boolean
)
	local rowFit = LiveFlags.isOn(CrateViewRules.ROW_FIT_FLAG)
	local card = frame(`Pet{order}`, grid)
	card.LayoutOrder = order
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	Kit.corner(card, UDim.new(0, 16))
	local edge = Kit.stroke(card, 3)
	edge.Color = Kit.line()
	local inset = math.floor((s.rowH - s.pic) / 2)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, inset), UDim.new(0, 12)
	pad.Parent = card

	local pic = frame("Pic", card)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.fromScale(0, 0.5)
	pic.Size = UDim2.fromOffset(s.pic, s.pic)
	local portrait = Portraits.draw(row.pet, row.rarity, pic, true)
	local oddsRead = LiveFlags.isOn(CrateViewRules.ODDS_READ_FLAG)
	local found = portrait:FindFirstChild("Image")
	local face: ImageLabel? = if found and found:IsA("ImageLabel") then found :: ImageLabel else nil
	if oddsRead and face then
		-- (petOddsRead, issue 1500) inside the circle; a pet not owned yet is a dark shape of itself, so it gives
		-- less away (Derek 2026-12-02: "a black darker shade of the character")
		face.Size = UDim2.fromScale(CrateViewRules.ODDS_PIC_FIT, CrateViewRules.ODDS_PIC_FIT)
		if not row.owned then
			face.ImageColor3 = CrateViewRules.SHAPE_INK
		end
	end
	if not row.owned and not (oddsRead and face) then
		-- not got yet: a shadow over the face, the same as the Index's unseen cats
		local shade = frame("Shade", pic)
		shade.Size = UDim2.fromScale(1, 1)
		shade.BackgroundTransparency = 0.35
		shade.BackgroundColor3 = Kit.INK
		shade:SetAttribute("WarmDim", true) -- (warmTheme, issue 2543) a plain charcoal shade, not a purple one
		shade.ZIndex = 3
		Kit.corner(shade, UDim.new(0.5, 0))
	end

	local chance = words("Chance", card, s.chance)
	chance.AnchorPoint = Vector2.new(1, 0.5)
	chance.Position = UDim2.fromScale(1, 0.5)
	chance.AutomaticSize = Enum.AutomaticSize.X
	chance.Size = UDim2.fromOffset(0, s.rowH - 8)
	chance.TextXAlignment = Enum.TextXAlignment.Right
	chance.Text = row.chance

	local whoX = s.pic + 10
	local whoW = whoWidth(row, s, cellW)
	local who = frame("Who", card)
	who.Position = UDim2.fromOffset(whoX, 0)
	who.Size = UDim2.new(0, whoW, 1, 0)
	local whoList = list(who, false, 2)
	whoList.VerticalAlignment = Enum.VerticalAlignment.Center
	local alsoLine = CrateViewRules.alsoLine(row.pet, 1, LiveFlags.isOn)
	if slots and s.rowH >= ALSO_ROW then
		-- (crateRowSlots) the lines start at one height in every row: the room of name, boost and perk line is kept
		-- whether this pet has a perk line or not, so a row without one does not centre its two lines lower
		whoList.VerticalAlignment = Enum.VerticalAlignment.Top
		local used = math.max(s.name + 4, s.chip) + 2 + (s.boost + 4) + 2 + (s.boost + 2)
		local top = Instance.new("UIPadding")
		top.PaddingTop = UDim.new(0, math.max(0, math.floor((s.rowH - used) / 2)))
		top.Parent = who
	end
	local top = frame("Top", who)
	top.LayoutOrder = 1
	top.Size = UDim2.new(1, 0, 0, math.max(s.name + 4, s.chip))
	local topList = list(top, true, 8)
	topList.VerticalAlignment = Enum.VerticalAlignment.Center
	local name = words("Name", top, s.name)
	name.LayoutOrder = 1
	name.AutomaticSize = Enum.AutomaticSize.X
	name.Size = UDim2.fromOffset(0, s.name + 4)
	name.Text = row.pet
	-- the pill goes beside the name when both fit, else under it beside the boost, so it never reaches the chance
	-- (crateRowFit) a gem always sits under the name, in front of the boost
	-- (crateRowSlots) the name takes the widest name's room, so every pill starts at one x
	local nameW = if slots then slots.name else measure(row.pet, s.name)
	local chipW = if gems then s.chip else Kit.chipWidth(row.rarity)
	local besideName = not gems
		and nameW + 8 + chipW + FIT_SLACK <= whoW
		and (slots == nil or slots.beside) -- (crateRowSlots) every pill beside its name, or every one under it
	if slots and besideName then
		name.AutomaticSize = Enum.AutomaticSize.None
		name.Size = UDim2.fromOffset(nameW, s.name + 4)
		name.TextXAlignment = Enum.TextXAlignment.Left
	end
	local second: Frame = who
	if not besideName then
		second = frame("Bottom", who)
		second.LayoutOrder = 2
		second.Size = UDim2.new(1, 0, 0, math.max(s.boost + 4, s.chip))
		list(second, true, PILL_GAP).VerticalAlignment = Enum.VerticalAlignment.Center
		top.Size = UDim2.new(1, 0, 0, s.name + 4)
	end
	-- under the pill on a narrow phone the full "+5% boost" ran into the chance (issue 836): it drops the word (the
	-- rows that fit still say "boost", and a line under the grid would push the window off a large text phone); the
	-- pill packs tighter if even that is too wide
	-- "+5% tips or pay" with petLines (issue 927); with petOddsRead always those words, never "+5% boost"
	-- (crateKinds) a Garden or Royal pet says its one thing here: "+8% faster wash"
	local full = row.power
		or CrateViewRules.effectText(
			row.share,
			if oddsRead
				then function(flag: string): boolean
					return flag == CrateViewRules.LINES_FLAG or LiveFlags.isOn(flag)
				end
				else LiveFlags.isOn
		)
	-- (bonusPics, issue 1587) the coin picture in front of the boost's words takes room on the line too
	local picRoom = BonusPic.room(full, s.boost)
	local fits = besideName
		or chipW + PILL_GAP + picRoom + measure(full, s.boost) + FIT_SLACK <= whoW
	-- (petOddsRead) the fallback still says what the boost gives: "+5% tips", never a bare "+5%"
	local short = shortBoost(row)
	local chipRoom = if besideName
		then nil
		else whoW - PILL_GAP - picRoom - measure(short, s.boost) - FIT_SLACK
	local rarityChip = if gems
		then rarityGem(second, row.rarity, s.chip, 1)
		else Kit.rarityChip(
			if besideName then top else second,
			row.rarity,
			s.chip,
			if besideName then 2 else 1,
			if fits then nil else chipRoom
		)
	if not gems then
		-- (issue 2838) the pill's word stays inside its pill, shrinking a little where Studio draws it wider than
		-- measured, and the pill's line is as tall as the pill (chipFit makes it taller than s.chip), so neither runs
		-- over the boost's words
		local found = rarityChip:FindFirstChild("Text")
		if found and found:IsA("TextLabel") then
			local label = found :: TextLabel
			-- (textSizeFit) a pill Kit already held to its room keeps the room Kit gave its words
			if not label.TextScaled then
				label.Size = UDim2.new(1, -2 * PILL_INSET, 1, 0)
			end
			Kit.shrinkToFit(label, label.TextSize)
			label.TextTruncate = Enum.TextTruncate.None
		end
		local line = if besideName then top else second
		local tall = rarityChip.Size.Y.Offset
		if line.Size.Y.Offset < tall then
			line.Size = UDim2.new(1, 0, 0, tall)
		end
	end
	local boost = words("Boost", second, s.boost)
	boost.LayoutOrder = 2
	boost.FontFace = Kit.BODY_FACE
	boost.TextColor3 = Kit.INK_SOFT
	boost.TextXAlignment = Enum.TextXAlignment.Left
	if besideName then
		boost.Size = UDim2.new(1, 0, 0, s.boost + 4)
	else
		boost.AutomaticSize = Enum.AutomaticSize.X
		boost.Size = UDim2.fromOffset(0, s.boost + 4)
	end
	local said = if fits then full else short
	boost.Text = said
	if oddsRead and not fits then
		Kit.shrinkToFit(boost, s.boost)
	end
	if not besideName and picRoom > 0 then
		boost.AutomaticSize = Enum.AutomaticSize.None
		boost.Size =
			UDim2.fromOffset(picRoom + measure(boost.Text, s.boost) + FIT_SLACK, s.boost + 4)
	end
	-- by the words asked for: ShortText may have cut the label's to "+10%" already, which names no picture
	BonusPic.decorate(boost, said, s.boost)
	-- (petPerks, issue 1503) what the pet does beyond tips: its own line where the row has room for it (in full, or
	-- in the fewest words), else "+20% tips, 2 more" on the boost line; a tap on the row shows them all in a notice
	local also = alsoLine
	if also then
		local few = table.concat(CrateViewRules.alsoShort(row.pet, 1, LiveFlags.isOn), ", ")
		local roomy = s.rowH >= ALSO_ROW
		local say = if measure(also, s.boost) + FIT_SLACK <= whoW
			then also
			elseif measure(few, s.boost) + FIT_SLACK <= whoW then few
			else nil
		if roomy and say then
			local line = words("Also", who, s.boost)
			line.LayoutOrder = 3
			line.FontFace = Kit.BODY_FACE
			line.TextColor3 = Kit.GAIN_STRONG
			line.TextXAlignment = Enum.TextXAlignment.Left
			line.Size = UDim2.new(1, 0, 0, s.boost + 2)
			line.Text = say
			if not string.find(say, ",", 1, true) then
				BonusPic.decorate(line, say, s.boost) -- one perk on the line: its own picture
			end
		else
			local count = #CrateViewRules.alsoShort(row.pet, 1, LiveFlags.isOn)
			-- (crateRowFit) the room beside the pill as it was drawn (it packs tighter on a narrow phone)
			local room = if besideName
				then whoW
				elseif rowFit then whoW - PILL_GAP - rarityChip.Size.X.Offset
				else whoW - PILL_GAP - Kit.chipWidth(row.rarity)
			local more = CrateViewRules.moreText(row.share, count)
			-- (crateRowFit) On a small phone "+10% tips, 1 more" under the name ran over the chance and past the
			-- card: there the line keeps the boost alone, and the tap on the row still shows every perk.
			if not rowFit or besideName or measure(more, s.boost) + FIT_SLACK <= room then
				boost.Text = more
			end
			Kit.shrinkToFit(boost, s.boost)
			-- (bonusPics) the longer words get the picture only where both fit beside the pill; else words alone
			if picRoom + measure(boost.Text, s.boost) + FIT_SLACK <= room then
				if not besideName and picRoom > 0 then
					boost.Size = UDim2.fromOffset(
						picRoom + measure(boost.Text, s.boost) + FIT_SLACK,
						s.boost + 4
					)
				end
				BonusPic.decorate(boost, boost.Text, s.boost)
			else
				BonusPic.decorate(boost, "", s.boost) -- takes off the picture put on above
				local pad = boost:FindFirstChildOfClass("UIPadding")
				if pad then
					pad:Destroy()
				end
				if not besideName and rowFit then
					-- never wider than the room beside the pill, so it cannot reach the chance
					boost.AutomaticSize = Enum.AutomaticSize.None
					boost.Size = UDim2.fromOffset(
						math.min(measure(boost.Text, s.boost) + FIT_SLACK, math.max(room, 0)),
						s.boost + 4
					)
				elseif not besideName then
					boost.AutomaticSize = Enum.AutomaticSize.X
					boost.Size = UDim2.fromOffset(0, s.boost + 4)
				end
			end
		end
		local pet = row.pet
		local tap = Instance.new("TextButton")
		tap.Name = "PerksTap"
		tap.Text = ""
		tap.BackgroundTransparency = 1
		tap.Size = UDim2.fromScale(1, 1)
		tap.ZIndex = 4
		tap:SetAttribute("Says", CrateViewRules.perkNotice(pet, 1, LiveFlags.isOn))
		tap.Activated:Connect(function()
			for _, listener in perkListeners do
				task.spawn(listener, CrateViewRules.perkNotice(pet, 1, LiveFlags.isOn))
			end
		end)
		tap.Parent = card
	end
end

-- One Robux row: "5 crates" over its price on a button the width of the box.
local function drawBuy(
	row: CrateViewRules.ShopRow,
	order: number,
	s: Sizes,
	scale: number,
	parent: Frame,
	tiny: boolean
)
	local line = frame(row.key, parent)
	line.LayoutOrder = order
	if LiveFlags.isOn(BUY_TIDY_FLAG) then
		-- (crateBuyTidy, issue 1859, Derek 2026-12-06: "the buying crates below the images for crates look off
		-- centered and colliding with other buttons", and the button colour showing through outlined letters) one
		-- button a row: the crate picture inside its left end, then "5 crates: 99 Robux" in plain ink words with no
		-- outline, centred in the rest
		local lineH = math.max(s.buyText, TEXT_FLOOR) + 4
		local high = math.max(s.buyH, math.ceil(MIN_TAP / scale), 2 * lineH + 10)
		line.Size = UDim2.new(1, 0, 0, high)
		local one = Window.button("Buy", "", line, BUY_TOP, BUY_BOTTOM)
		one.Size = UDim2.fromScale(1, 1)
		one:SetAttribute("Says", `{row.label}, {row.price} Robux`)
		one:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
		-- top line: the crate and how many, as one group in the middle; bottom line: the price
		local many = `x{row.crates or 1}`
		local manyW = math.ceil(measure(many, s.buyText)) + 2
		local top = frame("Top", one)
		top.AnchorPoint = Vector2.new(0.5, 0)
		top.Position = UDim2.new(0.5, 0, 0, 4)
		top.Size = UDim2.fromOffset(lineH + 4 + manyW, lineH)
		local art = frame("Pic", top)
		art.Size = UDim2.fromOffset(lineH, lineH)
		Icons.draw(CrateRules.icon(shownKind), art) -- (cratePics) this crate type's picture
		local count = words("Count", top, s.buyText)
		count.Position = UDim2.fromOffset(lineH + 4, 0)
		count.Size = UDim2.fromOffset(manyW, lineH)
		count.TextColor3 = Kit.INK
		count.Text = many
		local say = words("Words", one, s.buyText)
		say.AnchorPoint = Vector2.new(0.5, 1)
		say.Position = UDim2.new(0.5, 0, 1, -4)
		say.Size = UDim2.new(1, -12, 0, lineH)
		say.TextXAlignment = Enum.TextXAlignment.Center
		say.TextColor3 = Kit.INK
		Kit.shrinkToFit(say, s.buyText)
		say.Text = `{row.price} Robux`
		local tidyKey = row.key
		one.Activated:Connect(function()
			for _, listener in buyListeners do
				task.spawn(listener, tidyKey)
			end
		end)
		return
	end
	-- the label sits over its price button and the button takes the box's whole width, so "399 Robux" fits (bug hunt
	-- B7, issue 650: side by side the button was 68 px on a phone and the price 81)
	local labelH = math.max(s.buyLabel, TEXT_FLOOR) + 4
	local height = math.max(s.buyH, math.ceil(MIN_TAP / scale))
	-- (crateBuyRow, issue 1801) the crate's picture beside the label, with how many the row gives on its corner
	local picH = if LiveFlags.isOn(CrateViewRules.BUY_FLAG)
		then math.max(
			labelH,
			if tiny then math.ceil(BUY_PIC_TINY / scale) else BUY_PIC,
			if tiny then 0 else math.ceil(BUY_PIC_MIN / scale)
		)
		else 0
	local topH = math.max(labelH, picH)
	line.Size = UDim2.new(1, 0, 0, topH + LABEL_GAP + height)
	local label = words("Label", line, s.buyLabel)
	label.Size = UDim2.new(1, 0, 0, labelH)
	label.TextXAlignment = Enum.TextXAlignment.Left
	if picH > 0 then
		local pic = frame("Pic", line)
		pic.Size = UDim2.fromOffset(picH, picH)
		Icons.draw(CrateRules.icon(shownKind), pic) -- (cratePics)
		local crates = row.crates
		local countW = 0
		if crates and crates > 1 then
			-- (issue 2398) "x5" beside the crate's foot, not on it: the label moves over to make room
			local many = Kit.outlined("Count", line)
			many.AutomaticSize = Enum.AutomaticSize.None
			many.AnchorPoint = Vector2.new(0, 1)
			many.Position = UDim2.fromOffset(picH + 2, picH + 2)
			many.TextXAlignment = Enum.TextXAlignment.Left
			many.TextSize = TEXT_FLOOR
			many.Text = `x{crates}`
			countW = math.ceil(
				TextService:GetTextSize(many.Text, TEXT_FLOOR, Kit.FONT, Vector2.new(1000, 100)).X
			) + 2
			many.Size = UDim2.fromOffset(countW, TEXT_FLOOR + 2)
			many.ZIndex = pic.ZIndex + 2
		end
		label.Position = UDim2.fromOffset(picH + 4 + countW, 0)
		label.Size = UDim2.new(1, -(picH + 4 + countW), 0, topH)
	end
	Kit.shrinkToFit(label, s.buyLabel)
	label.Text = row.label
	local button = Window.button("Buy", `{row.price} Robux`, line, BUY_TOP, BUY_BOTTOM)
	button:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
	button.AnchorPoint = Vector2.new(0, 1)
	button.Position = UDim2.fromScale(0, 1)
	button.Size = UDim2.new(1, 0, 0, height)
	button.TextSize = s.buyText
	local key = row.key
	button.Activated:Connect(function()
		for _, listener in buyListeners do
			task.spawn(listener, key)
		end
	end)
end

local function clearGrid(grid: GuiObject)
	for _, child in grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- (luckBar, issue 2548) The luck counter as a bar: its line ("Epic or better in 6 crates") over a track that fills as
-- crates open, with the Epic prize at its end (a lilac circle with a star, the Epic colour of the chance list). When
-- the next crate is the sure one the track is full, the prize gets its gold rim and gently pulses (not with Reduce
-- Motion or low graphics).
local LUCK_LIGHT = Color3.fromHex("F1E8FA") -- the empty track
local function drawLuckBar(p: Parts, s: Sizes, marks: CrateViewRules.LuckMarks)
	local inner = s.boxW - 20
	local prize = if s.have >= 20 then 40 else 34
	local trackH = math.max(14, math.floor(prize * 0.45))
	-- (UI gate: "Epic or better in 10 crates" was cut in the box) one line where it fits; on a wide screen two
	-- lines where it does not; on a phone, where the box has no height to spare, the fewest words ("Epic in 4")
	local full = CrateViewRules.luckWords(marks)
	local fullW = measure(full, s.have) + 4
	local text, lines = full, 1
	if fullW > inner then
		if s.have >= 20 and fullW <= 2 * (inner - 12) then
			lines = 2
		else
			text = CrateViewRules.luckWordsShort(marks)
		end
	end
	local lineH = lines * (s.have + 4)
	p.luck.Size = UDim2.new(1, 0, 0, lineH + 2 + prize)
	local say = words("LuckLine", p.luck, s.have)
	say.LayoutOrder = 1
	say.Size = UDim2.new(1, 0, 0, lineH)
	say.TextXAlignment = Enum.TextXAlignment.Center
	say.Text = text
	if lines == 1 then
		Kit.shrinkToFit(say, s.have)
	else
		say.TextWrapped = true
	end
	local row = frame("LuckRow", p.luck)
	row.LayoutOrder = 2
	row.Size = UDim2.fromOffset(inner, prize)
	local track = frame("Track", row)
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.Position = UDim2.fromScale(0, 0.5)
	-- the track runs under the prize's left half, so the prize reads as the bar's end
	track.Size = UDim2.fromOffset(inner - math.floor(prize / 2), trackH)
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = LUCK_LIGHT
	Kit.corner(track, UDim.new(0.5, 0))
	Kit.stroke(track, 2).Color = Kit.INK
	local fill = frame("Fill", track)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = if marks.sure then Kit.GOLD else Kit.RARITY.Epic
	RoundFill.set(fill, CrateViewRules.luckFill(marks)) -- (barRound) inside the round ends
	fill.Visible = CrateViewRules.luckFill(marks) > 0
	Kit.corner(fill, UDim.new(0.5, 0))
	local gem = frame("Prize", row)
	gem.AnchorPoint = Vector2.new(1, 0.5)
	gem.Position = UDim2.fromScale(1, 0.5)
	gem.Size = UDim2.fromOffset(prize, prize)
	gem.BackgroundTransparency = 0
	gem.BackgroundColor3 = Kit.RARITY.Epic
	gem.ZIndex = track.ZIndex + 2
	Kit.corner(gem, UDim.new(0.5, 0))
	local rim = Kit.stroke(gem, 3)
	rim.Color = if marks.sure then Kit.GOLD else Kit.INK
	local star = frame("Star", gem)
	star.AnchorPoint = Vector2.new(0.5, 0.5)
	star.Position = UDim2.fromScale(0.5, 0.5)
	star.Size = UDim2.fromScale(0.68, 0.68)
	star.ZIndex = gem.ZIndex + 1
	Icons.draw("Star", star)
	if marks.sure then
		ShopMotion.pulse(gem)
	end
end

-- (crateLuck, issue 2056) The luck counter as pictures under the count: a paw mark per crate, the opened ones lit,
-- then the Epic gem, lit when the next crate is the sure one. Sized to the box's inner width.
local function drawLuck(p: Parts, s: Sizes, marks: CrateViewRules.LuckMarks?)
	for _, child in p.luck:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	p.luck.Visible = marks ~= nil
	local layout = p.luck:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	local bar = LiveFlags.isOn(CrateViewRules.LUCK_BAR_FLAG)
	if layout then
		layout.FillDirection = if bar
			then Enum.FillDirection.Vertical
			else Enum.FillDirection.Horizontal
	end
	if marks == nil then
		return
	end
	if bar then
		drawLuckBar(p, s, marks)
		return
	end
	local gap = 2
	local gemSize = math.min(s.have, 20)
	local inner = s.boxW - 20 - gemSize - gap
	local size = math.clamp(math.floor(inner / marks.total) - gap, 8, 18)
	p.luck.Size = UDim2.new(1, 0, 0, math.max(size, gemSize))
	for index = 1, marks.total do
		local mark = frame("Paw", p.luck)
		mark.LayoutOrder = index
		mark.Size = UDim2.fromOffset(size, size)
		-- an unopened crate's paw stays faint, so the row reads as how far along it is
		Icons.draw(PawLess.icon("crate"), mark, index > marks.filled)
	end
	local gem = rarityGem(p.luck, "Epic", gemSize, marks.total + 1)
	gem.BackgroundTransparency = if marks.sure then 0 else 0.45
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short, tiny = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(Window.wide(s.width, p.window), screenWidth(scale) - SCREEN_MARGIN)
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	p.window.title.Text = CrateViewRules.title(shownKind)
	local pad = UDim.new(0, s.pad)
	-- a very short screen: tighter edges and gaps, so the chances line keeps on screen (issue 988)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, if tiny then 4 else s.pad - 4), UDim.new(0, if tiny then 4 else s.pad)
	p.rightList.Padding = UDim.new(0, if tiny then 4 else 8)
	p.columns.Padding = UDim.new(0, s.gap)

	-- the crate, how many the player holds and Open crate
	p.box.Size = UDim2.fromOffset(s.boxW, 0)
	-- (crateBuyRow) on the very shortest screens the rows' pictures take the gaps' room
	local tight = tiny and #shopRows > 0 and LiveFlags.isOn(CrateViewRules.BUY_FLAG)
	p.boxList.Padding = UDim.new(0, if tight then 2 elseif short then 6 else 10)
	p.gift.Size = UDim2.fromOffset(s.gift, s.gift)
	-- on a short screen the Robux rows take the crate picture's place, so the window stays on screen (bug hunt B8,
	-- issue 658: with Open crate and both rows it was 360 px tall on a 332 px phone screen)
	-- on a very short screen with no Robux rows, the chances note moves under Open crate in the crate picture's place,
	-- so the window keeps its whole bottom edge and the note shows whole beside the odds (issue 988)
	-- (windowBig, issue 2744) a wide window has the room for the long chances line under the list, where it is wide; in
	-- the narrow box it wrapped into a column taller than the shortest phones
	local sumInBox = tiny and #shopRows == 0 and not LiveFlags.isOn(Window.BIG_FLAG)
	p.gift.Visible = not ((short and #shopRows > 0) or sumInBox)
	p.have.TextSize = s.have
	p.have.Size = UDim2.new(1, 0, 0, s.have + 6) -- AutomaticSize grows it when larger text wraps
	p.have.Text = CrateViewRules.haveLine(shownKind, held)
	-- (crateTypes) the luck counter under the count: "Epic or better in 4"
	local left = Players.LocalPlayer:GetAttribute(CrateRules.LUCK_ATTRIBUTE_PREFIX .. shownKind)
	-- (crateLuck) as paw marks with the Epic gem, and the count "6 / 10" in place of "Epic in 4"
	local marks = CrateViewRules.luckMarks(shownKind, left)
	local luck = if marks then marks.text else CrateViewRules.luckText(shownKind, left)
	if marks and LiveFlags.isOn(CrateViewRules.LUCK_BAR_FLAG) then
		luck = nil -- (luckBar) the bar has its own line over it
	end
	-- On a short screen with the Robux rows the box holds Open crate and both rows already, and the count wraps to
	-- two lines there: a luck line of any kind pushes the last row off the bottom (UI gate, phonecomfort). The
	-- chance list's own sum line carries the same rule in full, so nothing is lost by leaving it out here.
	local roomy = not (short and #shopRows > 0)
	if luck and roomy then
		p.have.Text ..= if short then ` \u{00B7} {luck}` else `\n{luck}`
	end
	drawLuck(p, s, if roomy then marks else nil)
	p.open.Visible = held > 0
	p.open.Size = UDim2.new(1, 0, 0, s.open)
	p.open.TextSize = s.openText

	-- the Robux rows, only when the controller passed some (normal crate, allowed, priced)
	for _, child in p.shop:GetChildren() do
		if child:IsA("Frame") then -- the rows; the title is a TextLabel and stays
			child:Destroy()
		end
	end
	p.shop.Visible = #shopRows > 0
	p.shopTitle.TextSize = s.have
	p.shopTitle.Size = UDim2.new(1, 0, 0, s.have + 6)
	p.shopTitle.Visible = not short -- the rows' own "1 crate" and "5 crates" say it on a short screen (issue 658)
	for index, row in shopRows do
		drawBuy(row, index + 1, s, scale, p.shop, tiny)
	end

	-- every pet with its chance, two to a line
	local rightW = width - 2 * s.pad - s.boxW - s.gap
	p.right.Size = UDim2.fromOffset(rightW, 0)
	-- (crateTypes, issue 1892) on a short screen a list longer than SHORT_LINES lines (one less with the luck
	-- counter's longer rule under it) scrolls in its own frame, so the window stays on a phone's screen; the bar at
	-- its right shows there is more. That frame keeps GRID_EDGE clear on every side inside it, so no row's outline is
	-- cut by its edge. Every other list draws as before.
	local lines = math.ceil(#rows / 2)
	local luck = CrateRules.luckLine(shownKind) ~= nil -- its rule makes the line under the list longer
	local shown = if short
		then math.min(lines, if luck then SHORT_LINES - 1 else SHORT_LINES)
		else math.min(lines, FULL_LINES)
	local scrolls = shown < lines
	local holder: GuiObject = if scrolls then p.scroll else p.grid
	local layout = if scrolls then p.scrollLayout else p.gridLayout
	p.grid.Visible, p.scroll.Visible = not scrolls, scrolls
	local cellW = if scrolls
		then math.floor((rightW - 2 * GRID_EDGE - SCROLL_BAR - s.rowGap) / 2)
		else math.floor((rightW - s.rowGap) / 2)
	layout.CellSize = UDim2.fromOffset(cellW, s.rowH)
	local rowGap = if tiny then 2 else s.rowGap
	layout.CellPadding = UDim2.fromOffset(s.rowGap, rowGap)
	clearGrid(p.grid)
	clearGrid(p.scroll)
	-- (crateRowSlots) one name width and one chance width for the whole list
	slots = nil
	if LiveFlags.isOn(CrateViewRules.ROW_SLOTS_FLAG) then
		local nameMost, chanceMost = 0, 0
		for _, row in rows do
			nameMost = math.max(nameMost, measure(row.pet, s.name))
			chanceMost = math.max(chanceMost, measure(row.chance, s.chance))
		end
		local listed = { name = nameMost, chance = chanceMost, beside = true }
		slots = listed
		for _, row in rows do
			if nameMost + 8 + Kit.chipWidth(row.rarity) + FIT_SLACK > whoWidth(row, s, cellW) then
				listed.beside = false
			end
		end
	end
	-- (crateRowFit) one look for the whole list: gems for every row as soon as one row's pill cannot fit
	local gems = false
	if LiveFlags.isOn(CrateViewRules.ROW_FIT_FLAG) then
		for _, row in rows do
			gems = gems or crowded(row, s, cellW)
		end
	end
	local rowSizes = s
	if gems and LiveFlags.isOn(BIG_ROWS_FLAG) and Comfort.textScale() > 1 then
		-- (bigTextRows) where the pills already gave way to gems, a chance grown by Roblox's bigger text still cut
		-- "+15% tips" beside it: the chances draw at the size they have for everyone else
		rowSizes = table.clone(s)
		rowSizes.chance = Kit.keepText(s.chance)
		if slots then
			slots.chance = 0
			for _, row in rows do
				slots.chance = math.max(slots.chance, measure(row.chance, rowSizes.chance))
			end
		end
	end
	for index, row in rows do
		drawRow(row, holder, index, rowSizes, cellW, gems)
	end
	p.grid.Size = UDim2.new(1, 0, 0, lines * s.rowH + math.max(lines - 1, 0) * rowGap)
	p.scroll.Size =
		UDim2.new(1, 0, 0, shown * s.rowH + math.max(shown - 1, 0) * rowGap + 2 * GRID_EDGE)
	p.scroll.CanvasSize =
		UDim2.fromOffset(0, lines * s.rowH + math.max(lines - 1, 0) * rowGap + 2 * GRID_EDGE)
	p.sum.TextSize = s.sum
	p.sum.Text = PlainWordsRules.now(CrateViewRules.sumLine(shownKind))
	p.sum.Parent = if sumInBox then p.box else p.right
	p.sum.LayoutOrder = if sumInBox then 6 else 2
	p.sum.TextXAlignment = if sumInBox then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	local sumPad = p.sum:FindFirstChildOfClass("UIPadding") :: UIPadding?
	if sumPad then
		sumPad.PaddingRight = UDim.new(0, if sumInBox then 0 else 10)
	end
end

function CrateWindow.set(kind: string, count: number, newRows: { CrateViewRules.Row })
	shownKind, held, rows = kind, count, newRows
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

function CrateWindow.onOpen(fn: (kind: string) -> ())
	table.insert(openListeners, fn)
end

function CrateWindow.setShop(newRows: { CrateViewRules.ShopRow })
	shopRows = newRows
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

-- (petPerks) fn(text) when a chance row is tapped: everything that pet does, for a notice.
function CrateWindow.onPerks(fn: (text: string) -> ())
	table.insert(perkListeners, fn)
end

function CrateWindow.onBuy(fn: (key: string) -> ())
	table.insert(buyListeners, fn)
end

function CrateWindow.build(root: Instance): Frame
	local window = Window.new("Crate", "Crate", "Crate", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			redraw()
		end
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local row = frame("Columns", window.body)
	row.Size = UDim2.fromScale(1, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	local columns = list(row, true, 18)
	columns.VerticalAlignment = Enum.VerticalAlignment.Top

	local box = frame("Box", row)
	box.LayoutOrder = 1
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.BackgroundTransparency = 0
	box.BackgroundColor3 = Kit.WHITE
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new(BOX_TOP, Kit.WHITE)
	tint.Parent = box
	Kit.corner(box, UDim.new(0, 18))
	local edge = Kit.stroke(box, 3)
	edge.Color = BOX_EDGE
	local boxPad = Instance.new("UIPadding")
	boxPad.PaddingLeft, boxPad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	boxPad.PaddingTop, boxPad.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
	boxPad.Parent = box
	local boxList = list(box, false, 10)
	boxList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local gift = frame("Gift", box)
	gift.LayoutOrder = 1
	Icons.draw("Gift", gift)
	local have = words("Have", box, 20)
	TextRoom.hold(have) -- (bigTextTrue, issue 4512) grown lines pushed a phone's window past the screen
	have.LayoutOrder = 2
	have.FontFace = Kit.BODY_FACE
	have.TextColor3 = Kit.INK_SOFT
	have.TextWrapped = true
	have.AutomaticSize = Enum.AutomaticSize.Y
	-- (crateLuck) the paw marks and the Epic gem, drawn by drawLuck
	local luck = frame("Luck", box)
	luck.LayoutOrder = 3
	luck.Visible = false
	local luckList = list(luck, true, 2)
	luckList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	luckList.VerticalAlignment = Enum.VerticalAlignment.Center
	local open = Window.button("Open", "Open crate", box, GREEN_TOP, GREEN_BOTTOM)
	open.LayoutOrder = 4
	open.Activated:Connect(function()
		if held <= 0 then
			return
		end
		window.layer.Visible = false
		for _, listener in openListeners do
			task.spawn(listener, shownKind)
		end
	end)

	local shop = frame("Shop", box)
	shop.LayoutOrder = 5
	shop.Size = UDim2.fromScale(1, 0)
	shop.AutomaticSize = Enum.AutomaticSize.Y
	shop.Visible = false
	list(shop, false, 6)
	local shopTitle = words("Title", shop, 20)
	shopTitle.LayoutOrder = 1
	shopTitle.Text = CrateViewRules.SHOP_TITLE

	local right = frame("Chances", row)
	right.LayoutOrder = 2
	right.AutomaticSize = Enum.AutomaticSize.Y
	local rightList = list(right, false, 8)
	local grid = frame("Pets", right)
	grid.LayoutOrder = 1
	-- (crateTypes) the list's scrolling holder, shown in the grid's place only when the list scrolls
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "PetsScroll"
	scroll.LayoutOrder = 1
	scroll.Visible = false
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = SCROLL_BAR
	scroll.ScrollBarImageColor3 = Kit.LINE_STRONG
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	local scrollPad = Instance.new("UIPadding")
	scrollPad.PaddingLeft, scrollPad.PaddingRight = UDim.new(0, GRID_EDGE), UDim.new(0, GRID_EDGE)
	scrollPad.PaddingTop, scrollPad.PaddingBottom = UDim.new(0, GRID_EDGE), UDim.new(0, GRID_EDGE)
	scrollPad.Parent = scroll
	local scrollLayout = Instance.new("UIGridLayout")
	scrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
	scrollLayout.FillDirection = Enum.FillDirection.Horizontal
	scrollLayout.Parent = scroll
	scroll.Parent = right
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.FillDirection = Enum.FillDirection.Horizontal
	gridLayout.Parent = grid
	local sum = words("Sum", right, 19)
	TextRoom.hold(sum)
	sum.LayoutOrder = 2
	sum.FontFace = Kit.BODY_FACE
	sum.TextColor3 = Kit.INK_SOFT
	sum.TextWrapped = true
	sum.TextXAlignment = Enum.TextXAlignment.Left
	sum.Size = UDim2.fromScale(1, 0)
	sum.AutomaticSize = Enum.AutomaticSize.Y
	local sumPad = Instance.new("UIPadding")
	sumPad.PaddingRight = UDim.new(0, 10) -- the words keep clear of the window's edge
	sumPad.Parent = sum

	parts = {
		window = window,
		pad = pad,
		columns = columns,
		box = box,
		boxList = boxList,
		gift = gift,
		have = have,
		luck = luck,
		open = open,
		shop = shop,
		shopTitle = shopTitle,
		right = right,
		rightList = rightList,
		grid = grid,
		scroll = scroll,
		scrollLayout = scrollLayout,
		gridLayout = gridLayout,
		sum = sum,
	}
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CrateViewRules.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(CrateViewRules.FLAG) then
				window.layer.Visible = false
			end
		end)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CrateViewRules.LUCK_FLAG)
		:Connect(function()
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

return CrateWindow
