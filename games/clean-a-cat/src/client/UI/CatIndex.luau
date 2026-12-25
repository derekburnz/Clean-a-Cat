--!strict
-- CatIndex: the Cat Index window (#238), from Design-Agent's draft (catindex.html, grid and detail). Behind the live
-- switch catIndexWindow, off by default; it opens from the Index button in the HUD row (HUD/SideButtons).
--
--   CatIndex.build(root)                    makes the window once and returns its layer (UI registers "CatIndex")
--   CatIndex.set(entries, newCats, tier, rarer?)  draws the stamps IndexController holds, the New! marks, the star
--                                           tier and the Spa Sign's share (switch doorSign) the chance line uses
--   CatIndex.onClosed(fn)                   fn() each time the window closes (IndexController clears New! then)
--
-- The grid: All and one tab per rarity, the "Wash all 10" bar with the full-set bonus, and one card per cat. A washed
-- cat shows its portrait and name with a tick, and a house mark once it has lived in the window; an unseen cat is a
-- silhouette with the rarity word, never a name, and cannot be pressed. A washed card opens the detail: portrait,
-- name, the rarity chip with New! beside it, the Washed and Resident stamps, the chance at the player's star tier
-- (the chance board's own numbers, IndexViewRules.chanceLine) and where the cat comes from. Back returns to the grid.
-- Only the X closes the window. UI never fires remotes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local HiddenMarkRules = require(Shared:WaitForChild("HiddenMarkRules"))
local IndexMilestones = require(Shared:WaitForChild("IndexMilestones"))
local IndexRules = require(Shared:WaitForChild("IndexRules"))
local IndexScrollRules = require(Shared:WaitForChild("IndexScrollRules"))
local IndexViewRules = require(Shared:WaitForChild("IndexViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PawLess = require(Shared:WaitForChild("PawLess"))

local ClaimAllButton = require(script.Parent:WaitForChild("ClaimAllButton"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local Window = require(script.Parent:WaitForChild("Window"))

local CatIndex = {}

local TABS = { "All", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Special" } -- Special: the visitors' own page
local NEW_PINK = Color3.fromHex("FF86CF")
local SILHOUETTE = Color3.fromHex("4A3560")
local TRACK = Color3.fromHex("F7E9DA")
local BAR_HIGH = 20 -- design px: the "washed them all" bar's track
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local GHOST_TOP, GHOST_BOTTOM = Color3.fromHex("FFFFFF"), Color3.fromHex("F1ECE6")
local TAB_ON = Color3.fromHex("45226B")

-- Switch indexCalm (issues 1873 to 1876, Derek 2026-12-06): the Index keeps one height on every page (room for two
-- rows of cats, more rows scroll), the "Index bonuses" line with its Details button shows on the All page only, each
-- tab with a step to claim wears a red "!", and Special has a pink of its own instead of Legendary's gold.
local CALM_FLAG = "indexCalm"
local CALM_SPECIAL = Color3.fromHex("FF4FA3")
local CALM_ALERT = Color3.fromHex("E83A3A") -- the side buttons' "!" red
local CALM_ROWS = 2
local CAPTION_FLOOR = 16 -- design px: a card caption's smallest words (12 real px at the smallest scale)

-- A rarity's outline in the Index: its rim or colour, with Special's own pink while indexCalm is on.
local function rarityEdge(rarity: string): Color3?
	if rarity == "Special" and LiveFlags.isOn(CALM_FLAG) then
		return CALM_SPECIAL
	end
	return Kit.RARITY_RIM[rarity] or Kit.RARITY[rarity]
end

local TIDY_TOP = 28 -- catIndexTidy: height of the strip above a card's portrait
local TIDY_GLYPH = 22

-- indexScroll (issue 1459): the grid in a scrolling list when its rows are taller than the screen.
local STACK_GAP = 12 -- between the tabs and the grid (the stack's own padding)
local SCROLL_SIDE = 4 -- design px the list is wider than the grid on each side, so it never clips a card's outline
local SCROLL_BOTTOM = 4 -- and under the last row
local SCROLL_TOP = 14 -- over the first row: a New! chip stands half above its card (catIndexTidy keeps it inside)
local SCROLL_BAR = 6

-- indexMilestones (issue 1505): a strip of milestone pills under the tabs, for the page's group (a rarity tab, or the
-- whole Index on All). Reached and not claimed: a deep green "Claim" pill the player taps. Not reached: a white pill
-- with how far along. Claimed steps leave the strip, and the permanent bonuses won so far sit in one line at its end.
local MILESTONE_MAX = 2 -- pills on the strip at once: the reached ones first, then the next to reach
local CLAIM_FILL = Kit.TICK_STRONG -- 1E7A45: white words at 5.4 to 1
local milestoneRows: { IndexMilestones.Row } = {}
local milestoneBonus: { string } = {}
local claimListeners: { (key: string) -> () } = {}
local claimAllListeners: { () -> () } = {} -- (claimAll, issue 2549)
local strip: Frame? = nil
local STRIP_TOP = 6 -- the strip's air at the top of the scrolling list

local SIZES = {
	full = {
		width = 920,
		band = 72,
		title = 38,
		badge = 96,
		pad = 22,
		tab = 60,
		track = 180,
		cardW = 120,
		cardH = 120,
		cardTile = 88,
		cardText = 19,
		gap = 12,
		detailTile = 180,
		name = 34,
		row = 44,
		button = 60,
	},
	short = {
		width = 920,
		band = 56,
		title = 32,
		badge = 80,
		pad = 12,
		tab = 60,
		track = 100,
		cardW = 120, -- room for "Uncommon" at the text floor in the real font (Sync-Agent's iPhone 14 check, #262)
		cardH = 88,
		cardTile = 56,
		cardText = 19,
		gap = 8,
		detailTile = 128,
		name = 30,
		row = 40,
		button = 60,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	stack: Frame,
	barRow: Frame,
	barText: TextLabel,
	barTrack: Frame,
	barFill: Frame,
	barCount: TextLabel,
	barCoin: Frame,
	barBonus: TextLabel,
	tabsRow: Frame,
	tabs: { [string]: TextButton },
	grid: Frame,
	gridLayout: UIGridLayout,
	scrollBox: Frame,
	scroll: ScrollingFrame,
	scrollPad: UIPadding,
	detail: Frame,
	detailTile: Frame,
	right: Frame,
	detailName: TextLabel,
	detailRarity: Frame,
	detailRarityText: TextLabel,
	detailNew: Frame,
	washedChip: Frame,
	washedText: TextLabel,
	residentChip: Frame,
	residentText: TextLabel,
	markChip: Frame, -- (hiddenMarks, issue 3094) the cat's hidden mark stamp
	markText: TextLabel,
	markValue: TextLabel, -- and its chance row
	chanceValue: TextLabel,
	fromValue: TextLabel,
	back: TextButton,
}

local parts: Parts? = nil
local entries: { [string]: IndexRules.Entry } = {}
local newCats: { [string]: boolean } = {}
local marksFound: { [string]: boolean } = {} -- (hiddenMarks) cats whose hidden mark was found
local tier = 1
local rushTimes: number? = nil -- (indexOdds) Lucky Day's or a rare rush's
local rarerShare: number? = nil -- the Spa Sign's share (CatRules.shifted), so the chance line is the rolled one
local filter = "All"
local selected: string? = nil

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, font: Enum.Font, colour: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextColor3 = colour
	label.TextSize = 20
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, 24)
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function hlist(parent: Instance, gap: number): UIListLayout
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, gap)
	list.Parent = parent
	return list
end

-- A rounded chip with words: the rarity tag, New!, the stamps.
local function chip(name: string, parent: Instance, fill: Color3, order: number): (Frame, TextLabel)
	local c = frame(name, parent)
	c.BackgroundTransparency = 0
	c.BackgroundColor3 = fill
	c.AutomaticSize = Enum.AutomaticSize.X
	c.Size = UDim2.fromOffset(0, 32)
	c.LayoutOrder = order
	Kit.corner(c, UDim.new(0.5, 0))
	Kit.stroke(c, 2)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	pad.Parent = c
	local text = Kit.outlined("Text", c)
	text.AnchorPoint = Vector2.new(0, 0.5)
	text.Position = UDim2.fromScale(0, 0.5)
	text.TextSize = 19
	if select(2, Kit.screenScale()) then
		Kit.keepSmall(text, 19) -- (bigTextTrue, issue 4512) a phone's card has no room for a wider pill
	end
	return c, text
end

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else 1280
	return width / scale
end

local function screenHeight(scale: number): number
	local camera = Workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else 720
	return height / scale
end

local scrolledFilter = "" -- the page the scrolling list last showed (indexScroll): a new page starts at its top

local redraw: () -> ()

local function clearCards(grid: Frame)
	for _, child in grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function cornerGlyph(
	name: string,
	parent: Instance,
	glyph: string,
	anchor: Vector2,
	position: UDim2,
	size: number?
)
	local box = Instance.new("TextLabel")
	box.Name = name
	box.BackgroundTransparency = 1
	box.AnchorPoint = anchor
	box.Position = position
	box.Size = UDim2.fromOffset(size or 26, size or 26)
	box.Text = glyph
	box.TextScaled = true -- a stamp mark, not words
	box.ZIndex = 3
	box.Parent = parent
end

-- (issue 2663) A card caption's text size in design px: the card's size when the word fits its width with a tenth
-- to spare (a phone draws a little wider than the gate), else the size that does, never under CAPTION_FLOOR.
local function captionSize(text: string, s: Sizes): number
	local room = s.cardW - 4 - 2 -- the caption's box less a pixel of air at each side
	local wide = game:GetService("TextService")
		:GetTextSize(text, s.cardText, Kit.FONT, Vector2.new(10000, 1000)).X * 1.1
	if wide <= room then
		return s.cardText
	end
	return math.max(CAPTION_FLOOR, math.floor(s.cardText * room / wide))
end

local function drawCard(card: IndexViewRules.Card, grid: Frame, order: number, s: Sizes)
	-- catIndexTidy (issue 1256): a strip along the card's top holds the New! chip and the corner marks, so none
	-- of them sit over the portrait or straddle the card's edge
	local tidy = LiveFlags.isOn("catIndexTidy")
	local holder: GuiObject
	if card.seen then
		local button = Instance.new("TextButton")
		button.Text = ""
		button.AutoButtonColor = true
		button.Activated:Connect(function()
			selected = card.cat
			redraw()
		end)
		holder = button
	else
		holder = Instance.new("Frame")
	end
	holder.Name = card.cat
	holder.LayoutOrder = order
	holder.BackgroundColor3 = Kit.WHITE
	holder.BackgroundTransparency = 0
	Kit.corner(holder, UDim.new(0, 16))
	local edge = Kit.stroke(holder, 4)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = rarityEdge(card.rarity) or Kit.INK
	holder.Parent = grid

	local tileBox = frame("TileBox", holder)
	tileBox.AnchorPoint = Vector2.new(0.5, 0)
	tileBox.Position = UDim2.new(0.5, 0, 0, if tidy then TIDY_TOP else 6)
	tileBox.Size = UDim2.fromOffset(s.cardTile, s.cardTile)
	if card.seen then
		Portraits.draw(card.cat, card.rarity, tileBox)
	else
		-- A silhouette: the rarity's colour around a dark "?" and never the cat's name.
		local tile = frame("Silhouette", tileBox)
		tile.Size = UDim2.fromScale(1, 1)
		tile.BackgroundTransparency = 0
		tile.BackgroundColor3 = (Kit.RARITY[card.rarity] or Kit.RARITY.Common):Lerp(Kit.WHITE, 0.6)
		Kit.corner(tile, UDim.new(0.14, 0))
		Kit.stroke(tile, 4)
		local mark = words("Mark", tile, Kit.FONT, SILHOUETTE)
		mark.AutomaticSize = Enum.AutomaticSize.None
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Size = UDim2.fromScale(1, 1)
		mark.TextSize = math.floor(s.cardTile * 0.6)
		mark.Text = "?"
	end

	local caption = words("Caption", holder, Kit.FONT, Kit.INK)
	caption.AutomaticSize = Enum.AutomaticSize.None
	caption.AnchorPoint = Vector2.new(0.5, 1)
	caption.Position = UDim2.new(0.5, 0, 1, -4)
	caption.Size = UDim2.new(1, -4, 0, s.cardText + 4)
	-- (issue 2663) sized in design px, never TextScaled: a tall Index on a laptop is fitted below the screen scale,
	-- and TextScaled's floor stays in screen px, so "Uncommon" and "Legendary" ended in "..." in a narrower card.
	-- Here the window's own scale shrinks the words with the card; a long word steps down to the caption floor.
	local captionText = if card.seen then card.cat else card.rarity
	caption.TextScaled = false
	caption.TextWrapped = false
	caption.TextTruncate = Enum.TextTruncate.None
	caption.TextSize = captionSize(captionText, s)
	caption.Text = captionText

	if card.washed then
		cornerGlyph(
			"Washed",
			holder,
			"✅",
			Vector2.new(1, 0),
			UDim2.new(1, -2, 0, 2),
			if tidy then TIDY_GLYPH else nil
		)
	end
	if card.resident then
		cornerGlyph(
			"Resident",
			holder,
			"🏠",
			Vector2.new(0, 0),
			UDim2.fromOffset(2, 2),
			if tidy then TIDY_GLYPH else nil
		)
	end
	if card.isNew then
		local newChip, newText = chip("New", holder, NEW_PINK, 0)
		if LiveFlags.isOn(Kit.CHIP_FIT_FLAG) then
			-- (chipFit) "New!" and its outline came 1 px short of clearing the pill's round ends
			local pad = newChip:FindFirstChildOfClass("UIPadding") :: UIPadding?
			if pad then
				pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
			end
		end
		if tidy then
			newChip.AnchorPoint = Vector2.new(0.5, 0)
			newChip.Position = UDim2.new(0.5, 0, 0, 3)
			newChip.Size = UDim2.fromOffset(0, TIDY_TOP - 8)
		else
			newChip.AnchorPoint = Vector2.new(0.5, 0.5)
			newChip.Position = UDim2.fromScale(0.5, 0)
			newChip.Size = UDim2.fromOffset(0, 26)
		end
		newChip.ZIndex = 4
		newText.Text = "New!"
	end
end

-- A stamp the cat has is green with a tick; one it lacks is grey. Words stay white with the ink outline.
local function stampChip(chipFrame: Frame, text: TextLabel, on: boolean, say: string)
	chipFrame.BackgroundColor3 = if on then Color3.fromHex("3FA868") else Color3.fromHex("CFC2B4")
	chipFrame.BackgroundTransparency = 0
	text.Text = if on then `✓ {say}` else say
end

-- (claimAll) how many steps are reached and not claimed, on every page
local function readyCount(): number
	local n = 0
	for _, r in milestoneRows do
		if r.reached and not r.claimed then
			n += 1
		end
	end
	return n
end

-- (claimAllMiddle, issue 3512) the green Claim all row over the banner, the Quests window's look, while two or more
-- steps wait on any page. Its height with the strip's gap, or 0 when it is not shown.
local function drawAllRow(holder: Frame, tap: number, show: boolean): number
	local old = holder:FindFirstChild("ClaimAllRow")
	if old then
		old:Destroy()
	end
	if not show or not ClaimAllButton.isOn() then
		return 0
	end
	local waiting = readyCount()
	if not ClaimAllRules.offer(waiting, LiveFlags.isOn) then
		return 0
	end
	ClaimAllButton.draw(holder, 0, tap, waiting, function()
		for _, listener in claimAllListeners do
			task.spawn(listener)
		end
	end)
	return ClaimAllButton.height(tap) + 6
end

-- (indexNext, issue 1742) The group's one banner: "3 / 5", the reward's pictures and words, and a gold Claim button
-- beside them once the step is reached. A group with every step claimed keeps its banner: "10 / 10", a tick and
-- "All collected".
local function drawBanner(
	parent: Frame,
	banner: IndexMilestones.Banner,
	s: Sizes,
	tap: number,
	high: number
)
	local box = frame("Next", parent)
	box.BackgroundTransparency = 0
	box.BackgroundColor3 = if banner.complete then Kit.CREAM else Kit.WHITE
	box.Size = UDim2.new(1, 0, 0, high)
	Kit.corner(box, UDim.new(0, 16))
	local edge = Kit.stroke(box, 3)
	edge.Color = if banner.ready then Kit.GOLD_INK else Kit.INK
	local inset = 12
	local TextService = game:GetService("TextService")
	local countText = `{banner.have} / {banner.need}`
	local countW = math.ceil(
		TextService:GetTextSize(countText, s.cardText + 4, Kit.FONT, Vector2.new(1000, 100)).X
	) + 4
	local count = words("Count", box, Kit.FONT, Kit.INK)
	count.Text = countText
	count.TextSize = s.cardText + 4
	count.AnchorPoint = Vector2.new(0, 0.5)
	count.Position = UDim2.new(0, inset, 0.5, 0)
	count.Size = UDim2.fromOffset(countW, high - 8)
	local x = inset + countW + 10
	local picture = math.min(high - 12, 40)
	local pictures: { string } = {}
	local row = banner.row
	if banner.complete then
		table.insert(pictures, "Check")
	elseif row then
		if row.crates and row.crates > 0 then
			table.insert(pictures, "Crate")
		end
		if row.coins and row.coins > 0 then
			table.insert(pictures, "Coins")
		end
	end
	for index, name in pictures do
		local holder = frame(`Picture{index}`, box)
		holder.AnchorPoint = Vector2.new(0, 0.5)
		holder.Position = UDim2.new(0, x, 0.5, 0)
		holder.Size = UDim2.fromOffset(picture, picture)
		Icons.draw(name, holder)
		x += picture + 6
	end
	-- (claimAll, issue 2549) two or more steps reached on any page: the gold Claim says "Claim all" and asks for all
	-- (claimAllMiddle) the Claim all has its own green row then, so the banner's button claims its own step
	local ready = readyCount()
	local all = banner.ready
		and not ClaimAllButton.isOn()
		and ClaimAllRules.offer(ready, LiveFlags.isOn)
	local buttonW = if all then 150 elseif banner.ready then 104 else 0
	local say = words("Reward", box, Kit.FONT, Kit.INK)
	say.FontFace = Kit.BODY_FACE
	say.TextXAlignment = Enum.TextXAlignment.Left
	say.TextSize = s.cardText
	say.Text = if banner.complete then "All collected" elseif row then row.text else ""
	say.AnchorPoint = Vector2.new(0, 0.5)
	say.Position = UDim2.new(0, x + 2, 0.5, 0)
	say.Size =
		UDim2.new(1, -(x + 2 + inset + buttonW + (if banner.ready then 8 else 0)), 0, high - 8)
	Kit.shrinkToFit(say, s.cardText)
	if banner.ready and row then
		local claim = Instance.new("TextButton")
		claim.Name = `Step_{row.key}`
		claim.AnchorPoint = Vector2.new(1, 0.5)
		claim.Position = UDim2.new(1, -5, 0.5, 0)
		claim.Size = UDim2.fromOffset(buttonW, tap)
		claim.BackgroundColor3 = Kit.GOLD
		claim.AutoButtonColor = true
		claim.Font = Kit.FONT
		claim.TextSize = s.cardText + 2
		claim.TextColor3 = Kit.INK
		claim.Text = if all then `{ClaimAllRules.LABEL} ({ready})` else "Claim"
		Kit.corner(claim, UDim.new(0.5, 0))
		local rim = Kit.stroke(claim, 3)
		rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		rim.Color = Kit.INK
		local key = row.key
		claim.Activated:Connect(function()
			if all then
				for _, listener in claimAllListeners do
					task.spawn(listener)
				end
				return
			end
			for _, listener in claimListeners do
				task.spawn(listener, key)
			end
		end)
		claim.Parent = box
	end
end

-- (indexMilestones) Draws the strip for the page's group and returns the height it takes, with the gap under it (0
-- when hidden). The strip sits in the stack under the tabs, or at the top of the scrolling list while indexScroll is
-- on, so on a short phone it scrolls away with the cards instead of squeezing them.
local function drawStripBase(s: Sizes, special: boolean): number
	local holder = strip
	if holder == nil then
		return 0
	end
	local pillsRow = holder:FindFirstChild("Pills") :: Frame
	local bonusLine = holder:FindFirstChild("Bonuses") :: TextLabel
	for _, child in pillsRow:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	-- (indexSpecial, issue 1743) the Special page has steps of its own then, so its strip shows too
	local on = LiveFlags.isOn(IndexMilestones.FLAG) and (not special or IndexMilestones.specialOn())
	local group = if filter == "All" then IndexMilestones.WHOLE else filter
	local shown: { IndexMilestones.Row } = {}
	if on then
		for _, row in milestoneRows do
			if
				row.group == group
				and row.reached
				and not row.claimed
				and #shown < MILESTONE_MAX
			then
				table.insert(shown, row)
			end
		end
		for _, row in milestoneRows do
			if row.group == group and not row.reached and #shown < MILESTONE_MAX then
				table.insert(shown, row)
			end
		end
	end
	-- (indexNext) one banner in place of the pills: the numbers, the reward with its picture and Claim beside them
	local banner: IndexMilestones.Banner? = nil
	if on and LiveFlags.isOn(IndexMilestones.NEXT_FLAG) then
		banner = IndexMilestones.banner(milestoneRows, group)
		table.clear(shown)
	end
	-- (indexCalm) the bonuses line is said once, on the All page
	local hasBonus = on
		and #milestoneBonus > 0
		and (filter == "All" or not LiveFlags.isOn(CALM_FLAG))
	if banner then
		local scale = Kit.screenScale()
		local tap = math.max(s.tab - 8, math.ceil(44 / scale))
		local bannerH = tap + 10
		local lineH = s.cardText + 4
		holder.Visible = true
		pillsRow.Visible = true
		pillsRow.Size = UDim2.new(1, 0, 0, bannerH)
		bonusLine.Visible = hasBonus
		bonusLine.Size = UDim2.new(1, 0, 0, lineH)
		bonusLine.TextSize = s.cardText
		bonusLine.Text = if hasBonus
			then `Index bonuses: {table.concat(milestoneBonus, ", ")}`
			else ""
		Kit.shrinkToFit(bonusLine, s.cardText)
		drawBanner(pillsRow, banner, s, tap, bannerH)
		local h = drawAllRow(holder, tap, true) + bannerH + (if hasBonus then lineH + 6 else 0)
		holder.Size = UDim2.new(1, 0, 0, h)
		return h + STACK_GAP
	end
	local scale = Kit.screenScale()
	local pillH = math.max(s.tab - 8, math.ceil(44 / scale)) -- never under 44 real pixels to tap
	local allH = drawAllRow(holder, pillH, on)
	holder.Visible = #shown > 0 or hasBonus or allH > 0
	if not holder.Visible then
		return 0
	end
	local lineH = s.cardText + 4
	pillsRow.Visible = #shown > 0
	pillsRow.Size = UDim2.new(1, 0, 0, pillH)
	bonusLine.Visible = hasBonus
	bonusLine.Size = UDim2.new(1, 0, 0, lineH)
	bonusLine.TextSize = s.cardText
	bonusLine.Text = if hasBonus then `Index bonuses: {table.concat(milestoneBonus, ", ")}` else ""
	Kit.shrinkToFit(bonusLine, s.cardText)
	for index, row in shown do
		local ready = row.reached and not row.claimed
		local pill = Instance.new("TextButton")
		pill.Name = `Step_{row.key}`
		pill.LayoutOrder = index
		pill.AutoButtonColor = ready
		pill.Active = ready
		pill.Size = UDim2.new(1 / MILESTONE_MAX, -4, 1, 0)
		pill.BackgroundColor3 = if ready then CLAIM_FILL else Kit.WHITE
		pill.Font = Kit.FONT
		pill.TextSize = s.cardText
		pill.TextColor3 = if ready then Kit.WHITE else Kit.INK
		pill.Text = if ready then `Claim: {row.text}` else `{row.have} / {row.need}: {row.text}`
		Kit.corner(pill, UDim.new(0.5, 0))
		local edge = Kit.stroke(pill, 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = Kit.INK
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
		pad.Parent = pill
		Kit.shrinkToFit(pill :: any, s.cardText)
		if ready then
			local key = row.key
			pill.Activated:Connect(function()
				for _, listener in claimListeners do
					task.spawn(listener, key)
				end
			end)
		end
		pill.Parent = pillsRow
	end
	local h = (if #shown > 0 then pillH else 0) + (if hasBonus then lineH else 0)
	if #shown > 0 and hasBonus then
		h += 6
	end
	if allH > 0 and #shown == 0 and not hasBonus then
		h += allH - 6 -- no gap under the row when nothing follows it
	else
		h += allH
	end
	holder.Size = UDim2.new(1, 0, 0, h)
	return h + STACK_GAP
end

-- Switch indexBonus (issue 1753, Derek 2026-12-04: "add to index something to click on for details for a simple
-- breakdown of all your permanent bonuses you have currently from index"): a Details button at the end of the "Index
-- bonuses" line. A tap opens a row of five chips under it, one per kind of bonus with its picture and its total
-- (a kind not won yet shows +0%, faded); a second tap closes it. It never opens by itself. The totals are the ones
-- IndexService sends (IndexMilestones.bonusLines), the same numbers the server pays with.
local BONUS_FLAG = "indexBonus"
local BONUS_KINDS: { { say: string, icon: string } } = {
	{ say = "tips", icon = "Coins" },
	{ say = "rare cats", icon = "Star" },
	{ say = "patience", icon = "Heart" },
	{ say = "faster wash", icon = "Sponge" },
	{ say = "faster helpers", icon = "Helpers" },
}
local bonusOpen = false

local function drawStrip(s: Sizes, special: boolean): number
	local h = drawStripBase(s, special)
	local holder = strip
	if holder == nil then
		return h
	end
	for _, name in { "BonusChips" } do
		local old = holder:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local bonusLine = holder:FindFirstChild("Bonuses") :: TextLabel
	local oldButton = bonusLine:FindFirstChild("Details")
	if oldButton then
		oldButton:Destroy()
	end
	if
		h == 0
		or not bonusLine.Visible
		or not LiveFlags.isOn(BONUS_FLAG)
		or #milestoneBonus == 0
	then
		bonusOpen = false
		return h
	end
	local scale = Kit.screenScale()
	local tap = math.ceil(44 / scale)
	local lineH = s.cardText + 4
	local grow = tap + 6 - lineH
	bonusLine.Size = UDim2.new(1, 0, 0, tap + 6)
	bonusLine.Text = "Index bonuses"
	local details = Instance.new("TextButton")
	details.Name = "Details"
	details.AnchorPoint = Vector2.new(0, 0.5)
	local sayW = math.ceil(
		game:GetService("TextService")
			:GetTextSize("Index bonuses", s.cardText, Enum.Font.GothamBold, Vector2.new(1000, 100)).X
	)
	details.Position = UDim2.new(0, sayW + 16, 0.5, 0)
	details.Size = UDim2.fromOffset(112, tap)
	details.BackgroundColor3 = if bonusOpen then Kit.GOLD else Kit.WHITE
	details.AutoButtonColor = true
	details.Font = Kit.FONT
	details.TextSize = s.cardText
	details.TextColor3 = Kit.INK
	details.Text = if bonusOpen then "Hide" else "Details"
	Kit.corner(details, UDim.new(0.5, 0))
	local rim = Kit.stroke(details, 3)
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = Kit.INK
	details.Activated:Connect(function()
		bonusOpen = not bonusOpen
		redraw()
	end)
	details.Parent = bonusLine
	if bonusOpen then
		local chipH = math.max(tap, s.cardText * 2 + 14)
		local chips = frame("BonusChips", holder)
		chips.LayoutOrder = 3
		chips.Size = UDim2.new(1, 0, 0, chipH)
		hlist(chips, 6).VerticalAlignment = Enum.VerticalAlignment.Center
		for index, kind in BONUS_KINDS do
			local amount = "+0%"
			local has = false
			for _, line in milestoneBonus do
				local percent = string.match(line, "^(%+[%d%.]+%%) ")
				if percent and string.sub(line, #percent + 2) == kind.say then
					amount = percent
					has = true
				end
			end
			local chip = frame(`Bonus{index}`, chips)
			chip.LayoutOrder = index
			chip.Size = UDim2.new(1 / #BONUS_KINDS, -5, 1, 0)
			chip.BackgroundTransparency = 0
			chip.BackgroundColor3 = if has then Kit.WHITE else Kit.CREAM
			Kit.corner(chip, UDim.new(0, 12))
			local edge = Kit.stroke(chip, 2)
			edge.Color = if has then Kit.INK else Kit.line()
			local picture = math.min(chipH - 10, 34)
			local pic = frame("Pic", chip)
			pic.AnchorPoint = Vector2.new(0, 0.5)
			pic.Position = UDim2.new(0, 6, 0.5, 0)
			pic.Size = UDim2.fromOffset(picture, picture)
			Icons.draw(kind.icon, pic, not has)
			local number = words("Amount", chip, Kit.FONT, Kit.INK)
			number.TextXAlignment = Enum.TextXAlignment.Left
			number.Position = UDim2.fromOffset(picture + 12, 3)
			number.Size = UDim2.new(1, -(picture + 16), 0.5, -2)
			number.TextSize = s.cardText + 2
			number.TextTransparency = if has then 0 else 0.45
			number.Text = amount
			local name = words("Kind", chip, Kit.FONT, Kit.INK_SOFT)
			name.FontFace = Kit.BODY_FACE
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.Position = UDim2.new(0, picture + 12, 0.5, 0)
			name.Size = UDim2.new(1, -(picture + 16), 0.5, -3)
			name.Text = kind.say
			Kit.shrinkToFit(name, s.cardText - 2)
		end
		grow += chipH + 6
	end
	holder.Size = UDim2.new(1, 0, 0, holder.Size.Y.Offset + grow)
	return h + grow
end

redraw = function()
	local p = parts
	if p == nil then
		return
	end
	-- (indexQuick, issue 3284) every stamp, mark and milestone the controller sent drew this window's whole grid
	-- again while it was shut, three times as the tabbed Index opened and three more as it closed (Derek, 2026-12-16:
	-- "a bit of lag when opening index"). With the switch on a shut window is not drawn: its opening draws it.
	if LiveFlags.isOn("indexQuick") and not p.window.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(s.width, screenWidth(scale) - SCREEN_MARGIN)
	Window.fit(p.window, width, s.band, s.title, s.badge)
	p.pad.PaddingLeft, p.pad.PaddingRight = UDim.new(0, s.pad), UDim.new(0, s.pad)
	p.pad.PaddingTop, p.pad.PaddingBottom = UDim.new(0, s.pad - 6), UDim.new(0, s.pad)

	-- The "Wash all 10" bar, in the title band.
	-- the Special page shows only while special visitors are switched on (SpecialRules.FLAG)
	local specialOn = LiveFlags.isOn("specialVisitors")
	if filter == CatRules.SPECIAL and not specialOn then
		filter = "All"
	end
	-- On the Special page the bar counts the special visitors' cats instead, with no set bonus.
	local special = filter == CatRules.SPECIAL
	local washed, total
	if special then
		washed, total = IndexViewRules.specialProgress(entries)
	else
		washed, total = IndexViewRules.progress(entries)
	end
	p.barRow.Size = UDim2.fromOffset(0, s.band)
	p.barTrack.Size = UDim2.fromOffset(s.track, BAR_HIGH)
	p.barText.Text = if special then "Special cats" else `Wash all {total}`
	-- never narrower than the track is tall once anything is washed: a thinner fill has a tighter corner than its
	-- track and pokes past the rounded end (the gate, with newCoats' 28 cats: 2 of 28 is 10 px of a 15 px track)
	local share = if total > 0 then washed / total else 0
	p.barFill.Size = if share > 0
		then UDim2.fromScale(math.max(share, BAR_HIGH / s.track), 1)
		else UDim2.fromScale(0, 1)
	p.barCount.Text = `{washed} / {total}`
	p.barBonus.Text = if special then "" else `+{IndexRules.BONUS_COINS}`
	-- (indexMilestones) the full-set coins are replaced by the milestones, so the bar shows no coin reward
	local milestonesOn = LiveFlags.isOn(IndexMilestones.FLAG)
	p.barCoin.Visible = not milestonesOn
	p.barBonus.Visible = not milestonesOn

	local cat = selected
	local showDetail = cat ~= nil and entries[cat] ~= nil and entries[cat].washed
	-- indexScroll: the grid moves into the scrolling list while the switch is on, and back when it is off
	local scrolls = LiveFlags.isOn(IndexScrollRules.FLAG)
	local home: Instance = if scrolls then p.scroll else p.stack
	if p.grid.Parent ~= home then
		p.grid.Parent = home
	end
	p.tabsRow.Visible = not showDetail
	p.grid.Visible = not showDetail
	p.scrollBox.Visible = scrolls and not showDetail
	p.detail.Visible = showDetail
	if strip then
		strip.Visible = false -- drawStrip shows it again on the grid
	end

	if not showDetail or cat == nil then
		selected = nil
		p.tabsRow.Size = UDim2.new(1, 0, 0, s.tab)
		for name, tab in p.tabs do
			local on = name == filter
			tab.Visible = name ~= CatRules.SPECIAL or specialOn
			tab.Size = UDim2.fromOffset(0, s.tab)
			-- seven tabs: tighter sides on a short phone so the Special tab stays on screen
			local tabPad = tab:FindFirstChildOfClass("UIPadding") :: UIPadding?
			if tabPad then
				local side = UDim.new(0, if short then 12 else 20)
				tabPad.PaddingLeft, tabPad.PaddingRight = side, side
			end
			if short then
				Kit.keepSmall(tab, 20) -- (bigTextTrue, issue 4512) seven tabs fill a phone's width
			end
			tab.BackgroundColor3 = if on then TAB_ON else Kit.WHITE
			tab.TextColor3 = if on then Kit.WHITE else Kit.INK
			local tabRim = tab:FindFirstChildOfClass("UIStroke") :: UIStroke?
			if tabRim then
				tabRim.Color = if name == "All" then Kit.INK else rarityEdge(name) or Kit.INK
			end
			-- (indexCalm) a red "!" on each tab whose page has a step to claim
			local group = if name == "All" then IndexMilestones.WHOLE else name
			local waits = false
			if
				LiveFlags.isOn(CALM_FLAG)
				and LiveFlags.isOn(IndexMilestones.FLAG)
				and (name ~= CatRules.SPECIAL or IndexMilestones.specialOn())
			then
				for _, row in milestoneRows do
					if row.group == group and row.reached and not row.claimed then
						waits = true
					end
				end
			end
			local alert = tab:FindFirstChild("Alert") :: TextLabel?
			if alert then
				alert.Visible = waits
			end
		end
		local stripH = drawStrip(s, special)
		-- in the list the strip keeps a little air at the top, so its pills' outlines are never clipped
		local stripTop = if scrolls and stripH > 0 then STRIP_TOP else 0
		stripH += stripTop
		if strip then
			local stripHome: Instance = if scrolls then p.scroll else p.stack
			if strip.Parent ~= stripHome then
				strip.Parent = stripHome
			end
			strip.Position = UDim2.fromOffset(0, stripTop)
		end
		-- inside the scrolling list the grid sits under the strip; in the stack the list layout places it
		p.grid.Position = UDim2.fromOffset(0, if scrolls then stripH else 0)
		local tidy = LiveFlags.isOn("catIndexTidy")
		local tidyPad = p.grid:FindFirstChild("TidyPad") :: UIPadding?
		if tidyPad then
			tidyPad.PaddingTop = UDim.new(0, if tidy then 8 else 0)
		end
		p.gridLayout.CellSize =
			UDim2.fromOffset(s.cardW, s.cardH + (if tidy then TIDY_TOP - 6 else 0))
		p.gridLayout.CellPadding = UDim2.fromOffset(s.gap, s.gap + (if tidy then 8 else 4))
		clearCards(p.grid)
		local cards = IndexViewRules.cards(entries, filter, newCats)
		for index, card in cards do
			drawCard(card, p.grid, index, s)
		end
		if scrolls then
			-- as tall as its rows, but never past the room under the top bar and the coin pill; past that it scrolls
			local cellH = s.cardH + (if tidy then TIDY_TOP - 6 else 0)
			local gapY = s.gap + (if tidy then 8 else 4)
			local padTop = if tidy then 8 else SCROLL_TOP -- catIndexTidy's own air (TidyPad) does for the outlines
			local columns = IndexScrollRules.columns(width - s.pad * 2, s.cardW, s.gap)
			local total = IndexScrollRules.total(
				#cards,
				columns,
				cellH,
				gapY,
				padTop,
				SCROLL_BOTTOM
			) + stripH
			local chrome = s.band + (s.pad - 6) + s.tab + STACK_GAP + s.pad
			local room = IndexScrollRules.room(screenHeight(scale), scale, chrome)
			local shown, moves = IndexScrollRules.shown(total, room, padTop + cellH + SCROLL_BOTTOM)
			if LiveFlags.isOn(CALM_FLAG) then
				-- one height on every page: the banner and two rows of cats, or the room there is if that is less
				local bannerH = 0
				if
					LiveFlags.isOn(IndexMilestones.FLAG)
					and LiveFlags.isOn(IndexMilestones.NEXT_FLAG)
				then
					bannerH = math.max(s.tab - 8, math.ceil(44 / scale))
						+ 10
						+ STACK_GAP
						+ STRIP_TOP
				end
				local fixed = bannerH
					+ padTop
					+ CALM_ROWS * cellH
					+ (CALM_ROWS - 1) * gapY
					+ SCROLL_BOTTOM
				shown = math.min(fixed, room)
				moves = total > shown
			end
			p.scrollPad.PaddingTop = UDim.new(0, if tidy then 0 else SCROLL_TOP)
			p.scrollBox.Size = UDim2.new(1, 0, 0, shown)
			p.scroll.CanvasSize = UDim2.fromOffset(0, total)
			p.scroll.ScrollingEnabled = moves
			if not moves or filter ~= scrolledFilter then
				p.scroll.CanvasPosition = Vector2.zero -- a new page starts at its top
			end
			scrolledFilter = filter
		end
		return
	end

	local rarity = CatRules.rarityOf(cat) or "Common"
	local entry = entries[cat]
	p.detailTile.Size = UDim2.fromOffset(s.detailTile, s.detailTile)
	p.right.Size = UDim2.new(1, -s.detailTile - 20, 0, 0)
	Portraits.draw(cat, rarity, p.detailTile)
	p.detailName.TextSize = s.name
	p.detailName.Size = UDim2.fromOffset(0, s.name + 6)
	p.detailName.Text = cat
	p.detailRarity.BackgroundColor3 = Kit.RARITY[rarity] or Kit.RARITY.Common
	Kit.rim(p.detailRarity, rarity, Kit.INK)
	p.detailRarityText.Text = rarity
	-- New! sits beside the rarity chip, never on the portrait (Design-Agent).
	p.detailNew.Visible = newCats[cat] == true
	stampChip(p.washedChip, p.washedText, entry.washed, "Washed")
	stampChip(p.residentChip, p.residentText, entry.resident, "Resident")
	-- (hiddenMarks, issue 3094) the cat's hidden mark: a third stamp, and its chance (washing only, shown all the same)
	local mark = if LiveFlags.isOn(HiddenMarkRules.FLAG)
		then HiddenMarkRules.markOf(cat, CatRules.isSpecial)
		else nil
	local markRow = p.markValue.Parent :: GuiObject
	p.markChip.Visible = mark ~= nil
	markRow.Visible = mark ~= nil
	if mark ~= nil then
		local markName = mark :: string
		local found = marksFound[cat] == true
		stampChip(
			p.markChip,
			p.markText,
			found,
			if found then HiddenMarkRules.words(markName) else "Mark ?"
		)
		p.markValue.Text = if found then "Found!" else HiddenMarkRules.chanceText()
	end
	p.chanceValue.Text = IndexViewRules.chanceLine(rarity, tier, rarerShare, rushTimes)
	p.fromValue.Text = `{rarity} customers at your door`
	p.back.Size = UDim2.fromOffset(s.detailTile, s.button)
end

local function infoRow(
	name: string,
	parent: Instance,
	order: number,
	icon: string,
	say: string
): TextLabel
	local row = frame(name, parent)
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundTransparency = 0
	row.BackgroundColor3 = Kit.WHITE
	Kit.corner(row, UDim.new(0, 12))
	local edge = Kit.stroke(row, 2)
	edge.Color = Kit.line()
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 14)
	pad.Parent = row
	local iconBox = frame("IconBox", row)
	iconBox.AnchorPoint = Vector2.new(0, 0.5)
	iconBox.Position = UDim2.fromScale(0, 0.5)
	iconBox.Size = UDim2.fromOffset(26, 26)
	Icons.draw(icon, iconBox)
	local label = words("Say", row, Kit.FONT, Kit.INK)
	label.FontFace = Kit.BODY_FACE
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.Position = UDim2.new(0, 36, 0.5, 0)
	label.Text = say
	local value = words("Value", row, Kit.FONT, Kit.INK)
	value.FontFace = Kit.BODY_FACE
	value.AnchorPoint = Vector2.new(1, 0.5)
	value.Position = UDim2.fromScale(1, 0.5)
	value.TextXAlignment = Enum.TextXAlignment.Right
	return value
end

function CatIndex.set(
	newEntries: { [string]: IndexRules.Entry },
	marks: { [string]: boolean },
	starTier: number,
	rarer: number?,
	rush: number?
)
	entries = newEntries
	newCats = marks
	tier = starTier
	rarerShare = rarer
	rushTimes = rush
	redraw()
end

-- (hiddenMarks, issue 3094) The cats whose hidden mark was found, as the server last sent them.
function CatIndex.setMarks(found: { [string]: boolean })
	marksFound = found
	redraw()
end

-- (indexMilestones) The milestones as IndexMilestones.rows gives them, and the permanent bonuses won (bonusLines).
function CatIndex.setMilestones(rows: { IndexMilestones.Row }, bonus: { string })
	milestoneRows = rows
	milestoneBonus = bonus
	redraw()
end

-- (indexMilestones) fn(key) when a reached milestone's Claim pill is tapped.
function CatIndex.onClaim(fn: (key: string) -> ())
	table.insert(claimListeners, fn)
end

-- (claimAll, issue 2549) fn() when the banner's Claim all is tapped (two or more steps reached)
function CatIndex.onClaimAll(fn: () -> ())
	table.insert(claimAllListeners, fn)
end

function CatIndex.onClosed(fn: () -> ())
	local p = parts
	if p == nil then
		return
	end
	local layer = p.window.layer
	layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if not layer.Visible then
			fn()
		end
	end)
end

-- A rarity tab's outline: ink for All, else the rarity's rim or colour (kept out of build, whose size is near the
-- type checker's limit)
local function tabEdge(name: string): Color3
	if name == "All" then
		return Kit.INK
	end
	return Kit.RARITY_RIM[name] or Kit.RARITY[name] or Kit.INK
end

function CatIndex.build(root: Instance): Frame
	local window = Window.new("CatIndex", "Cat Index", "Index", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		-- Each opening starts on the grid with every cat.
		if window.layer.Visible then
			selected = nil
			filter = "All"
			scrolledFilter = ""
			redraw()
		end
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = frame("Stack", window.body)
	stack.Size = UDim2.fromScale(1, 0)
	stack.AutomaticSize = Enum.AutomaticSize.Y
	local stackList = Instance.new("UIListLayout")
	stackList.SortOrder = Enum.SortOrder.LayoutOrder
	stackList.Padding = UDim.new(0, STACK_GAP) -- tabs' outlines sit outside their boxes
	stackList.Parent = stack

	-- The "Wash all 10" bar with the full-set bonus, at the right of the title band (clear of the X).
	local barRow = frame("WashAll", window.band)
	barRow.AnchorPoint = Vector2.new(1, 0.5)
	barRow.Position = UDim2.new(1, -64, 0.5, 0)
	barRow.AutomaticSize = Enum.AutomaticSize.X
	barRow.ZIndex = 2
	hlist(barRow, 10)
	local gift = frame("GiftBox", barRow)
	gift.LayoutOrder = 1
	gift.Size = UDim2.fromOffset(30, 30)
	Icons.draw("Gift", gift)
	local barText = words("Say", barRow, Kit.FONT, Kit.INK)
	barText.LayoutOrder = 2
	barText.TextSize = 22
	local barGap = frame("Gap", barRow) -- more air between the words and the bar (Review-QA on #240)
	barGap.LayoutOrder = 3
	barGap.Size = UDim2.fromOffset(4, 1)
	local barTrack = frame("Track", barRow)
	barTrack.LayoutOrder = 4
	barTrack.Size = UDim2.fromOffset(180, BAR_HIGH)
	barTrack.BackgroundTransparency = 0
	barTrack.BackgroundColor3 = TRACK
	barTrack.ClipsDescendants = true
	Kit.corner(barTrack, UDim.new(0.5, 0))
	Kit.stroke(barTrack, 3)
	local barFill = frame("Fill", barTrack)
	barFill.BackgroundTransparency = 0
	barFill.BackgroundColor3 = Kit.GOLD
	Kit.corner(barFill, UDim.new(0.5, 0)) -- round like its track: a corner never clips a child (issue 1062)
	local barCount = words("Count", barRow, Kit.FONT, Kit.INK)
	barCount.LayoutOrder = 5
	barCount.TextSize = 22
	local barCoin = frame("CoinIcon", barRow)
	barCoin.LayoutOrder = 6
	barCoin.Size = UDim2.fromOffset(48, 48) -- model icons are never drawn under 48
	Icons.draw("Coins", barCoin)
	local barBonus = words("Bonus", barRow, Kit.FONT, Kit.GOLD_INK)
	barBonus.LayoutOrder = 7
	barBonus.TextSize = 22

	-- (indexMilestones) the milestone strip, under the tabs
	local stripFrame = frame("Milestones", stack)
	stripFrame.LayoutOrder = 3
	stripFrame.Visible = false
	local stripList = Instance.new("UIListLayout")
	stripList.SortOrder = Enum.SortOrder.LayoutOrder
	stripList.Padding = UDim.new(0, 6)
	stripList.Parent = stripFrame
	local pillsRow = frame("Pills", stripFrame)
	pillsRow.LayoutOrder = 1
	hlist(pillsRow, 8).VerticalAlignment = Enum.VerticalAlignment.Center
	local bonusLine = words("Bonuses", stripFrame, Kit.FONT, Kit.INK)
	bonusLine.LayoutOrder = 2
	bonusLine.FontFace = Kit.BODY_FACE
	bonusLine.TextXAlignment = Enum.TextXAlignment.Left
	strip = stripFrame

	-- Tabs: All and one per rarity.
	local tabsRow = frame("Tabs", stack)
	tabsRow.LayoutOrder = 2
	hlist(tabsRow, 8)
	local tabs: { [string]: TextButton } = {}
	for index, name in TABS do
		local tab = Instance.new("TextButton")
		tab.Name = name
		tab.LayoutOrder = index
		tab.AutoButtonColor = true
		tab.AutomaticSize = Enum.AutomaticSize.X
		tab.Font = Kit.FONT
		tab.TextSize = 20
		tab.Text = name
		Kit.minText(tab)
		Kit.corner(tab, UDim.new(0.5, 0))
		local edge = Kit.stroke(tab, 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = tabEdge(name)
		local tabMin = Instance.new("UISizeConstraint")
		tabMin.MinSize = Vector2.new(64, 0) -- "All" stays a full touch target (64 design px is 48 real at the smallest scale)
		tabMin.Parent = tab
		local tabPad = Instance.new("UIPadding")
		tabPad.PaddingLeft, tabPad.PaddingRight = UDim.new(0, 20), UDim.new(0, 20)
		tabPad.Parent = tab
		local alert = Instance.new("TextLabel")
		alert.Name = "Alert"
		alert.Visible = false
		alert.AnchorPoint = Vector2.new(0.5, 0.5)
		alert.Position = UDim2.new(1, 6, 0, 12)
		alert.Size = UDim2.fromOffset(20, 20)
		alert.BackgroundColor3 = CALM_ALERT
		alert.Font = Kit.FONT
		alert.TextSize = 16
		alert.TextColor3 = Kit.WHITE
		alert.Text = "!"
		alert.ZIndex = tab.ZIndex + 1
		Kit.corner(alert, UDim.new(0.5, 0))
		alert.Parent = tab
		tab.Activated:Connect(function()
			filter = name
			redraw()
		end)
		tab.Parent = tabsRow
		tabs[name] = tab
	end

	local grid = frame("Grid", stack)
	grid.LayoutOrder = 4
	grid.Size = UDim2.fromScale(1, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	gridLayout.Parent = grid
	local gridPad = Instance.new("UIPadding") -- catIndexTidy: a little air under the filter tabs
	gridPad.Name = "TidyPad"
	gridPad.Parent = grid

	-- indexScroll (issue 1459): the scrolling list the grid sits in while the switch is on. It is a little wider than
	-- the grid, so the cards keep their place and the list's edge never clips their outlines. Hidden, and so out of
	-- the stack, while the switch is off.
	local scrollBox = frame("ScrollBox", stack)
	scrollBox.LayoutOrder = 4
	scrollBox.Size = UDim2.fromScale(1, 0)
	scrollBox.Visible = false
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Scroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromOffset(-SCROLL_SIDE, 0)
	-- the bar has its own strip at the right, always kept (Always), so the grid is as wide scrolling as not and
	-- holds the same cards in a row
	scroll.Size = UDim2.new(1, SCROLL_SIDE * 2 + SCROLL_BAR, 1, 0)
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.ScrollBarThickness = SCROLL_BAR
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.Always
	scroll.ScrollBarImageColor3 = Kit.INK_SOFT
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = scrollBox
	local scrollPad = Instance.new("UIPadding")
	scrollPad.PaddingLeft, scrollPad.PaddingRight =
		UDim.new(0, SCROLL_SIDE), UDim.new(0, SCROLL_SIDE)
	scrollPad.PaddingBottom = UDim.new(0, SCROLL_BOTTOM)
	scrollPad.Parent = scroll

	-- The detail: portrait on the left; name, chips, rows and Back on the right.
	local detail = frame("Detail", stack)
	detail.LayoutOrder = 5
	detail.Size = UDim2.fromScale(1, 0)
	detail.AutomaticSize = Enum.AutomaticSize.Y
	detail.Visible = false
	local detailList = hlist(detail, 20)
	detailList.VerticalAlignment = Enum.VerticalAlignment.Top
	local left = frame("Left", detail)
	left.LayoutOrder = 1
	left.AutomaticSize = Enum.AutomaticSize.XY
	local leftList = Instance.new("UIListLayout")
	leftList.SortOrder = Enum.SortOrder.LayoutOrder
	leftList.Padding = UDim.new(0, 12)
	leftList.Parent = left
	local detailTile = frame("TileBox", left)
	detailTile.LayoutOrder = 1
	local right = frame("Right", detail)
	right.LayoutOrder = 2
	right.Size = UDim2.new(1, -220, 0, 0) -- set from the portrait's size in redraw
	right.AutomaticSize = Enum.AutomaticSize.Y
	local rightList = Instance.new("UIListLayout")
	rightList.SortOrder = Enum.SortOrder.LayoutOrder
	rightList.Padding = UDim.new(0, 8)
	rightList.Parent = right
	local nameRow = frame("NameRow", right)
	nameRow.LayoutOrder = 1
	nameRow.Size = UDim2.new(1, 0, 0, 40)
	hlist(nameRow, 10)
	local detailName = words("Name", nameRow, Kit.FONT, Kit.INK)
	detailName.LayoutOrder = 1
	local detailRarity, detailRarityText = chip("Rarity", nameRow, Kit.RARITY.Common, 2)
	local detailNew, detailNewText = chip("New", nameRow, NEW_PINK, 3)
	detailNewText.Text = "New!"
	local stampRow = frame("Stamps", right)
	stampRow.LayoutOrder = 2
	stampRow.Size = UDim2.new(1, 0, 0, 34)
	hlist(stampRow, 10)
	local washedChip, washedText = chip("Washed", stampRow, Kit.CREAM, 1)
	local residentChip, residentText = chip("Resident", stampRow, Kit.CREAM, 2)
	local markChip, markText = chip("Mark", stampRow, Kit.CREAM, 3)
	markChip.Visible = false
	local chanceValue = infoRow("Chance", right, 3, Icons.oddsIcon(), "Chance")
	local fromValue = infoRow("ComesFrom", right, 4, PawLess.icon("from"), "Comes from")
	local markValue = infoRow("HiddenMark", right, 5, "Sparkle", "Hidden mark")
	local markRow = markValue.Parent :: GuiObject
	markRow.Visible = false
	local back = Window.button("Back", "Back", left, GHOST_TOP, GHOST_BOTTOM)
	back.LayoutOrder = 2
	back.TextColor3 = Kit.INK
	back.TextStrokeTransparency = 1
	back.TextSize = 24
	back.Activated:Connect(function()
		selected = nil
		redraw()
	end)

	parts = {
		window = window,
		pad = pad,
		stack = stack,
		barRow = barRow,
		barText = barText,
		barTrack = barTrack,
		barFill = barFill,
		barCount = barCount,
		barCoin = barCoin,
		barBonus = barBonus,
		tabsRow = tabsRow,
		tabs = tabs,
		grid = grid,
		gridLayout = gridLayout,
		scrollBox = scrollBox,
		scroll = scroll,
		scrollPad = scrollPad,
		detail = detail,
		detailTile = detailTile,
		right = right,
		detailName = detailName,
		detailRarity = detailRarity,
		detailRarityText = detailRarityText,
		detailNew = detailNew,
		washedChip = washedChip,
		washedText = washedText,
		residentChip = residentChip,
		residentText = residentText,
		markChip = markChip,
		markText = markText,
		markValue = markValue,
		chanceValue = chanceValue,
		fromValue = fromValue,
		back = back,
	}
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. IndexScrollRules.FLAG)
		:Connect(redraw)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. IndexMilestones.NEXT_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CALM_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HiddenMarkRules.FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BONUS_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. IndexMilestones.FLAG)
		:Connect(redraw)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. IndexMilestones.SPECIAL_FLAG)
		:Connect(redraw)
	redraw()
	return window.layer
end

-- For the UI gate: show one cat's detail as if its card were pressed.
-- (indexBonus) Opens or closes the bonus breakdown, as a tap on Details does (the UI gate's scene).
function CatIndex.showBonus(on: boolean)
	bonusOpen = on
	redraw()
end

function CatIndex.showDetail(cat: string?)
	selected = cat
	redraw()
end

-- For the UI gate: the page `name` ("All", a rarity or "Special") as a tap on its tab shows it.
function CatIndex.showPage(name: string)
	filter = name
	selected = nil
	redraw()
end

return CatIndex
