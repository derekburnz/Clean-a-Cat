--!strict
-- PlayGiftCard: the Play gifts window's body in the gift card look (issue 2317, switch giftLook), after Derek's Cat
-- Cafe gift card: one dark band with the gift that matters now drawn big, white words with an ink outline and gold
-- for the time, and one big button; under it the day's five gifts float on a track, with no tile behind each.
--
--   PlayGiftCard.build(body, onClaim)       makes the parts once inside the window's body (hidden) and returns them
--   PlayGiftCard.draw(card, seconds, got, short, width)   draws today's state at `width` design px; shows the parts
--   PlayGiftCard.hide(card)
--
-- The band: the next gift's picture, what it is ("50", "6 supplies"), and under it a clock with its countdown, or
-- "Ready!" with a big Claim at the right, or a tick and "More tomorrow!" once all five are taken. The track: each
-- gift's picture over its place, the minutes under it; the track fills toward the next gift; a gift that waits has a
-- gold glow, a taken one is faded with a small tick in its corner. Pictures carry the meaning. The UI never fires a
-- remote: Claim calls onClaim, and PlayGiftController asks the server.
-- (playGiftSteps, issue 2550) Each gift on the track says what it gives under its picture ("25", "4 supplies"), and
-- the pictures shrink to fit the ten gifts of the hour ladder across a small phone.
-- (claimAll, issue 2549) With two or more gifts waiting, the band's Claim says "Claim all" with a red count, and one
-- tap asks for every waiting gift (onClaimAll); one pop names them all.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))
local PlayGiftViewRules = require(Shared:WaitForChild("PlayGiftViewRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local PlayGiftCard = {}

local BAND_TOP, BAND_BOTTOM = Color3.fromHex("6A3A9E"), Color3.fromHex("45226B")
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local TRACK, TRACK_FILL = Color3.fromHex("E9E4DC"), Color3.fromHex("4FCF93")
local GLOW, GLOW_EDGE = Color3.fromHex("FFE98F"), Color3.fromHex("E8A21A")
local MIN_TAP = 44 -- real px
local LADDER_TOP = 8 -- design px between the band and the track's pictures, room for a waiting gift's glow
local TICK_SHARE = 0.38 -- the tick's side as a share of the picture's: it hides under 15% of the picture

-- Design px: full, then short (a phone held sideways).
local SIZES = {
	full = {
		heroH = 132,
		heroPic = 100,
		words = 34,
		status = 40,
		statusIcon = 48,
		claimW = 230,
		claimH = 64,
		claimText = 30,
		gap = 14,
		pic = 66,
		track = 16,
		minutes = 22,
		what = 20,
	},
	short = {
		heroH = 104,
		heroPic = 80,
		words = 28,
		status = 34,
		statusIcon = 40,
		claimW = 200,
		claimH = 56,
		claimText = 26,
		gap = 10,
		pic = 52,
		track = 14,
		minutes = 19,
		what = 17,
	},
}
type Sizes = typeof(SIZES.full)

export type Card = {
	root: Frame,
	hero: Frame,
	heroPic: Frame,
	words: TextLabel,
	status: Frame,
	statusIcon: Frame,
	statusText: TextLabel,
	claim: TextButton,
	claimIcon: Frame,
	claimPad: UIPadding,
	count: Frame,
	countText: TextLabel,
	mode: { all: boolean }, -- (claimAll) whether Claim asks for every waiting gift
	ladder: Frame,
	trackBack: Frame,
	trackFill: Frame,
	steps: Frame,
}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function tapSize(size: number): number
	return math.max(size, math.ceil(MIN_TAP / Kit.screenScale()))
end

function PlayGiftCard.build(body: Instance, onClaim: () -> (), onClaimAll: () -> ()): Card
	local root = frame("GiftLook", body)
	root.LayoutOrder = 0
	root.Visible = false

	-- the band: a dark card, as the Cat Cafe gift card's "Gift added!" band, so the white and gold words stand out
	local hero = frame("Hero", root)
	hero.BackgroundTransparency = 0
	hero.BackgroundColor3 = Kit.WHITE
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new(BAND_TOP, BAND_BOTTOM)
	shade.Parent = hero
	Kit.corner(hero, UDim.new(0, 20))
	Kit.stroke(hero, 3)

	local heroPic = frame("Pic", hero)
	heroPic.AnchorPoint = Vector2.new(0, 0.5)

	local words = Kit.outlined("Words", hero)
	words.AnchorPoint = Vector2.new(0, 0.5)
	words.TextXAlignment = Enum.TextXAlignment.Left

	local status = frame("Status", hero)
	status.AnchorPoint = Vector2.new(1, 0.5)
	status.AutomaticSize = Enum.AutomaticSize.X
	local statusRow = Instance.new("UIListLayout")
	statusRow.FillDirection = Enum.FillDirection.Horizontal
	statusRow.VerticalAlignment = Enum.VerticalAlignment.Center
	statusRow.SortOrder = Enum.SortOrder.LayoutOrder
	statusRow.Padding = UDim.new(0, 8)
	statusRow.Parent = status
	local statusIcon = frame("Icon", status)
	statusIcon.LayoutOrder = 1
	local statusText = Kit.outlined("Text", status)
	statusText.LayoutOrder = 2
	statusText.TextColor3 = Kit.GOLD_TEXT

	local claim = Window.button("Claim", "Claim", hero, GREEN_TOP, GREEN_BOTTOM)
	claim.AnchorPoint = Vector2.new(1, 0.5)
	claim.Visible = false
	local claimPad = Instance.new("UIPadding")
	claimPad.Parent = claim
	local claimIcon = frame("GiftIcon", claim)
	claimIcon.AnchorPoint = Vector2.new(0, 0.5)
	Icons.draw("Gift", claimIcon)
	-- (claimAll) the red count of waiting gifts on Claim all's corner
	local count = frame("Count", claim)
	count.AnchorPoint = Vector2.new(0.5, 0.5)
	-- on the button's top left corner, over the band's dark face: clear of the words and of the band's edge (Derek
	-- 2026-12-09: "claim all buttons for gifts have overlap")
	count.Position = UDim2.fromOffset(4, 4)
	count.Size = UDim2.fromOffset(30, 30)
	count.BackgroundTransparency = 0
	count.BackgroundColor3 = ClaimAllRules.DOT
	count.ZIndex = claim.ZIndex + 2
	count.Visible = false
	Kit.corner(count, UDim.new(0.5, 0))
	Kit.stroke(count, 2).Color = Kit.WHITE
	local countText = Instance.new("TextLabel")
	countText.Name = "Number"
	countText.BackgroundTransparency = 1
	countText.Size = UDim2.fromScale(1, 1)
	countText.Font = Kit.FONT
	countText.TextSize = 19
	Kit.keepSmall(countText, 19) -- (bigTextTrue, issue 4512)
	countText.TextColor3 = Kit.WHITE
	countText.ZIndex = count.ZIndex + 1
	countText.Parent = count
	local mode = { all = false }
	claim.Activated:Connect(function()
		if mode.all then
			onClaimAll()
		else
			onClaim()
		end
	end)

	-- the track and the five gifts floating over it
	local ladder = frame("Ladder", root)
	local trackBack = frame("Track", ladder)
	trackBack.BackgroundTransparency = 0
	trackBack.BackgroundColor3 = TRACK
	Kit.corner(trackBack, UDim.new(0.5, 0))
	Kit.stroke(trackBack, 2)
	local trackFill = frame("Fill", trackBack)
	trackFill.BackgroundTransparency = 0
	trackFill.BackgroundColor3 = TRACK_FILL
	Kit.corner(trackFill, UDim.new(0.5, 0))
	local steps = frame("Steps", ladder)
	steps.Size = UDim2.fromScale(1, 1)

	return {
		root = root,
		hero = hero,
		heroPic = heroPic,
		words = words,
		status = status,
		statusIcon = statusIcon,
		statusText = statusText,
		claim = claim,
		claimIcon = claimIcon,
		claimPad = claimPad,
		count = count,
		countText = countText,
		mode = mode,
		ladder = ladder,
		trackBack = trackBack,
		trackFill = trackFill,
		steps = steps,
	}
end

local function drawHero(c: Card, s: Sizes, width: number, seconds: number, got: number)
	local hero = PlayGiftViewRules.hero(seconds, got)
	c.hero.Size = UDim2.fromOffset(width, s.heroH)
	c.heroPic.Position = UDim2.new(0, s.gap + 4, 0.5, 0)
	c.heroPic.Size = UDim2.fromOffset(s.heroPic, s.heroPic)
	Icons.draw(hero.icon, c.heroPic)

	local ready = hero.state == "ready"
	local claimH = tapSize(s.claimH)
	c.claim.Visible = ready
	if ready then
		c.claim.Size = UDim2.fromOffset(s.claimW, claimH)
		c.claim.Position = UDim2.new(1, -s.gap, 0.5, 0)
		c.claim.TextSize = s.claimText
		local icon = math.floor(claimH * 0.62)
		c.claimIcon.Size = UDim2.fromOffset(icon, icon)
		c.claimIcon.Position = UDim2.new(0, 12, 0.5, 0)
		c.claimPad.PaddingLeft = UDim.new(0, icon + 12)
	end
	-- (claimAll) two or more gifts waiting: Claim all, with their count
	local waiting = PlayGiftRules.waiting(seconds, got)
	local all = ready and ClaimAllRules.offer(waiting, LiveFlags.isOn)
	c.mode.all = all
	c.claim.Text = if all then ClaimAllRules.LABEL else "Claim"
	c.count.Visible = all
	-- (Derek 2026-12-09: "claim all buttons for gifts have overlap") Claim all shows its count at its right end in
	-- place of the gift picture at its left, so the words have the whole button and nothing sits on them
	if ready then
		local icon = math.floor(claimH * 0.62)
		c.claimIcon.Visible = not all
		c.claimPad.PaddingLeft = UDim.new(0, if all then 8 else icon + 12)
	end
	c.countText.Text = tostring(waiting)

	c.words.Text = if hero.state == "done" then "All done!" else hero.words
	c.words.TextSize = s.words
	c.words.Position = UDim2.new(0, s.gap + 4 + s.heroPic + s.gap, 0.5, 0)

	-- the right of the band: Claim, or the clock and its countdown in big gold, or "More tomorrow!"
	c.status.Visible = not ready
	c.status.Position = UDim2.new(1, -s.gap - 6, 0.5, 0)
	c.status.Size = UDim2.fromOffset(0, s.statusIcon)
	c.statusIcon.Size = UDim2.fromOffset(s.statusIcon, s.statusIcon)
	c.statusText.TextSize = s.status
	if hero.state == "wait" then
		Icons.draw("Clock", c.statusIcon)
		c.statusText.Text = hero.clock
	else
		Icons.draw("Calendar", c.statusIcon)
		c.statusText.Text = PlayGiftViewRules.DONE_TEXT
	end
end

-- (playGiftSteps) the words under each picture, and the pictures' side so the whole ladder fits across
local function clear(): boolean
	return LiveFlags.isOn(PlayGiftRules.STEPS_FLAG)
end

local function picSide(s: Sizes, colW: number): number
	return math.floor(math.min(s.pic, colW - 10))
end

local function whatH(s: Sizes): number
	return if clear() then s.what + 4 else 0
end

local function drawStep(
	index: number,
	state: string,
	s: Sizes,
	x: number,
	colW: number,
	parent: Instance
)
	local step = PlayGiftRules.steps()[index]
	local side = picSide(s, colW)
	local under = side + whatH(s)
	local holder = frame(`Gift{index}`, parent)
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.fromOffset(x, 0)
	holder.Size = UDim2.fromOffset(colW, under + s.gap + s.track + 6 + s.minutes + 4)

	if state == "ready" then
		-- the one bright thing on the track: a gold glow behind a gift that waits
		local glow = frame("Glow", holder)
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.new(0.5, 0, 0, side / 2)
		local glowSide = math.min(side + 14, colW - 2)
		glow.Size = UDim2.fromOffset(glowSide, glowSide)
		glow.BackgroundTransparency = 0.15
		glow.BackgroundColor3 = GLOW
		Kit.corner(glow, UDim.new(0.5, 0))
		Kit.stroke(glow, 3).Color = GLOW_EDGE
	end

	local pic = frame("Pic", holder)
	pic.AnchorPoint = Vector2.new(0.5, 0)
	pic.Position = UDim2.fromScale(0.5, 0)
	pic.Size = UDim2.fromOffset(side, side)
	Icons.draw(CheckinViewRules.icon(step.reward), pic, state == "got")

	if state == "got" then
		local tick = frame("Tick", pic)
		local tickSide = math.floor(side * TICK_SHARE)
		tick.AnchorPoint = Vector2.new(1, 1)
		tick.Position = UDim2.fromScale(1, 1)
		tick.Size = UDim2.fromOffset(tickSide, tickSide)
		Icons.draw("Check", tick)
	end

	if clear() then
		local what = Instance.new("TextLabel")
		what.Name = "What"
		what.BackgroundTransparency = 1
		what.AnchorPoint = Vector2.new(0.5, 0)
		what.Position = UDim2.new(0.5, 0, 0, side + 2)
		what.Size = UDim2.new(1, -2, 0, s.what + 2)
		what.Font = Kit.FONT
		what.TextColor3 = if state == "got" then Kit.INK_SOFT else Kit.INK
		what.Text = PlayGiftViewRules.what(index)
		what.Parent = holder
		Kit.shrinkToFit(what, s.what)
	end

	local minutes = Instance.new("TextLabel")
	minutes.Name = "Minutes"
	minutes.BackgroundTransparency = 1
	minutes.AnchorPoint = Vector2.new(0.5, 0)
	minutes.Position = UDim2.new(0.5, 0, 0, under + s.gap + s.track + 6)
	minutes.Size = UDim2.new(1, -4, 0, s.minutes + 4)
	minutes.Font = Kit.FONT
	minutes.TextSize = s.minutes
	minutes.TextColor3 = if state == "got" then Kit.INK_SOFT else Kit.INK
	minutes.Text = PlayGiftRules.minutesText(index)
	Kit.minText(minutes)
	minutes.Parent = holder
end

local function drawLadder(c: Card, s: Sizes, width: number, seconds: number, got: number)
	local count = #PlayGiftRules.steps()
	local colW = width / count
	local under = picSide(s, colW) + whatH(s)
	local height = under + s.gap + s.track + 6 + s.minutes + 4
	c.ladder.Size = UDim2.fromOffset(width, height)
	c.ladder.Position = UDim2.fromOffset(0, s.heroH + s.gap + LADDER_TOP)

	local first, last = colW / 2, width - colW / 2
	local length = last - first
	c.trackBack.Position = UDim2.fromOffset(first, under + s.gap)
	c.trackBack.Size = UDim2.fromOffset(length, s.track)
	local fill = PlayGiftViewRules.trackFill(seconds)
	c.trackFill.Visible = fill > 0
	c.trackFill.Size = UDim2.new(0, math.max(fill * length, s.track), 1, 0)

	for _, child in c.steps:GetChildren() do
		child:Destroy()
	end
	for index, state in PlayGiftRules.tiles(seconds, got) do
		drawStep(index, state, s, colW * (index - 0.5), colW, c.steps)
	end
	return height
end

function PlayGiftCard.draw(c: Card, seconds: number, got: number, short: boolean, width: number)
	local s: Sizes = if short then SIZES.short else SIZES.full
	drawHero(c, s, width, seconds, got)
	local ladderH = drawLadder(c, s, width, seconds, got)
	c.root.Size = UDim2.fromOffset(width, s.heroH + s.gap + LADDER_TOP + ladderH)
	c.root.Visible = true
end

function PlayGiftCard.hide(c: Card)
	c.root.Visible = false
end

return PlayGiftCard
