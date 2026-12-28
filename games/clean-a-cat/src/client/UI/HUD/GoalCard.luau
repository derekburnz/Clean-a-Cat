--!strict
-- GoalCard: the Next goal card's filled look (switch goalCardFill, issue 3335; rules and sizes in
-- shared/GoalCardRules, mockup assets/clean-a-cat/ui/screens/goal-card.html). QuestTracker owns the card, its place
-- and its taps; this draws one goal inside it:
--
--   Goal 2 / 26                 (coin) +25
--   [ picture ]  Hire Jo
--   [  tile   ]  [====      ] 2 / 5  ( Go )
--
-- (switch questBar, issue 4760) A quest of the ten step Main Quest has one size of card at every step:
--
--   Main Quest 1/10             (coin) +25
--   [ picture ]  Wash 2 cats           1/2
--   [  tile   ]  (room for two rows)
--   [##|##|  |  |  |  |  |  |  |  ]   ( Go )     a part for each quest, full once it is done
--
--   GoalCard.build(card, order) -> Pieces     makes the frame once, hidden, as the card's child at `order`
--   GoalCard.draw(pieces, view)               one goal: header, reward, picture, words, bar, count and button
--   pieces.button                             the Go or Claim pill: a sign, not a tap of its own (the card is the tap)
--   pieces.reward                             the coin and "+25" (the coin flight starts here)
--
-- It only shows: it fires nothing and decides nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GoalAutoRules = require(Shared:WaitForChild("GoalAutoRules"))
local GoalCardRules = require(Shared:WaitForChild("GoalCardRules"))
local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RoundFill = require(script.Parent.Parent:WaitForChild("RoundFill"))

local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local PadKey = require(script.Parent.Parent:WaitForChild("PadKey"))
local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))

local GoalCard = {}

local HEAD, HEAD_TEXT = 20, 16 -- design px: the header line and its words (as the old card's title line)
local COUNT_TEXT = 16
local BUTTON_TEXT = 18
local TICK_TEXT = 26 -- (questBar) the tick where Go stood
local CHIP_FILL, CHIP_LINE = Color3.fromHex("FFF1C7"), Color3.fromHex("F0CF6B") -- UI/Recap's total chip

-- (questBar) the bar with a part for each quest, made at its first draw
type StepBar = {
	frame: Frame,
	track: Frame,
	parts: { Frame },
	colors: { Color3 }, -- what each part was last drawn in
	tick: TextLabel, -- a done quest's green tick, where Go stood
}

export type Pieces = {
	frame: Frame,
	header: TextLabel,
	reward: Frame,
	rewardText: TextLabel,
	tile: Frame,
	picture: Frame,
	words: TextLabel,
	body: Frame,
	right: Frame,
	foot: Frame,
	steps: StepBar?,
	stepped: boolean, -- laid out for questBar now
	bar: Frame,
	barFill: Frame,
	count: TextLabel,
	button: TextButton,
	coin: Frame, -- (questTapClaim) the coin on the Claim pill
	key: Frame?, -- (padClaim) the controller button's picture in the coin's place
	keyCode: Enum.KeyCode?,
	edge: UIPadding, -- (questTapClaim) keeps the word Claim off the pill's round end
	pop: UIScale, -- (questTapClaim) the pill's two beats as Claim comes up
	drawn: string?,
}

export type View = {
	header: string, -- "Goal 2 / 26" or "Next goal"
	reward: string, -- "+25"
	picture: string, -- an Icons name
	words: string,
	progress: string?, -- "2 / 5", nil for a goal done in one go
	ready: boolean, -- done and waiting to be paid
	tapped: boolean?, -- (questTapClaim, issue 4297) goals wait for a tap: Claim has its coin, a tick stands for the count
	kind: string?, -- the button: "go", "claim" or nil for none
	pad: Enum.KeyCode?, -- (padClaim, issue 4379) the controller button that reaches or presses Claim now
	scale: number, -- the card's drawn scale, to measure the count in design px
	steps: GoalCardRules.Steps?, -- (questBar, issue 4760) how far along the list this quest is; nil for the old look
	pays: boolean?, -- (questBar) a done quest pays by itself, so no Claim ever needs room
}

local function plain(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, size: number, fredoka: boolean): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	if fredoka then
		text.Font = Kit.FONT
	else
		text.FontFace = Kit.BODY_FACE
	end
	text.TextSize = size
	text.TextColor3 = Kit.INK
	Kit.minText(text)
	text.Parent = parent
	return text
end

function GoalCard.build(card: Instance, order: number): Pieces
	local R = GoalCardRules
	local frame = plain("GoalFill", card)
	frame.LayoutOrder = order
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.Size = UDim2.fromScale(1, 0)
	frame.Visible = false
	local column = Instance.new("UIListLayout")
	column.SortOrder = Enum.SortOrder.LayoutOrder
	column.Padding = UDim.new(0, 2)
	column.Parent = frame

	-- the header line: where the goal stands in its list, and the coins it pays at the right end
	local header = words("Header", frame, HEAD_TEXT, false)
	header.LayoutOrder = 1
	header.TextColor3 = Kit.INK_SOFT
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Size = UDim2.new(1, 0, 0, HEAD)
	local reward = plain("Reward", header)
	reward.AnchorPoint = Vector2.new(1, 0)
	reward.Position = UDim2.fromScale(1, 0)
	reward.AutomaticSize = Enum.AutomaticSize.X
	reward.Size = UDim2.fromOffset(0, HEAD)
	-- the prize reads as a prize: a pale gold chip, as the recap card's total
	reward.BackgroundTransparency = 0
	reward.BackgroundColor3 = CHIP_FILL
	Kit.corner(reward, UDim.new(0.5, 0))
	local chipEdge = Kit.stroke(reward, 1.5)
	chipEdge.Color = CHIP_LINE
	local chipPad = Instance.new("UIPadding")
	-- (issue 3623) words grown by a larger Roblox text size reach further up the chip's round end: a little more room
	-- at the right (Kit.textGrow is 0 at the default size and with textSizeFit off)
	local function chipEnds()
		-- (bigTextTrue, issue 4512) a third, as the text floor alone draws them taller on a phone
		local share = if Comfort.textAdded() > 0 then 3 else 4
		chipPad.PaddingLeft, chipPad.PaddingRight =
			UDim.new(0, 5), UDim.new(0, 7 + math.ceil(Kit.textGrow(HEAD_TEXT) / share))
	end
	chipEnds()
	Comfort.onTextScaleChanged(chipEnds)
	chipPad.Parent = reward
	local rewardRow = Instance.new("UIListLayout")
	rewardRow.FillDirection = Enum.FillDirection.Horizontal
	rewardRow.VerticalAlignment = Enum.VerticalAlignment.Center
	rewardRow.SortOrder = Enum.SortOrder.LayoutOrder
	rewardRow.Padding = UDim.new(0, 4)
	rewardRow.Parent = reward
	local coin = plain("Coin", reward)
	coin.Size = UDim2.fromOffset(HEAD_TEXT + 2, HEAD_TEXT + 2)
	coin.LayoutOrder = 1
	Icons.draw("Coins", coin)
	local rewardText = words("Text", reward, HEAD_TEXT, true)
	rewardText.LayoutOrder = 2
	rewardText.TextColor3 = Kit.GOLD_INK
	rewardText.AutomaticSize = Enum.AutomaticSize.X
	rewardText.Size = UDim2.fromOffset(0, HEAD)

	-- the body: the picture's tile at the left over its whole height, the words and the foot beside it
	local body = plain("Body", frame)
	body.LayoutOrder = 2
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Size = UDim2.new(1, 0, 0, R.TILE)
	local tile = plain("Tile", body)
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = Kit.WHITE
	tile.Size = UDim2.fromOffset(R.TILE, R.TILE)
	Kit.corner(tile, UDim.new(0, 12))
	local tileEdge = Kit.stroke(tile, 2)
	tileEdge.Color = Kit.LINE
	local picture = plain("Picture", tile)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = UDim2.fromOffset(R.PICTURE, R.PICTURE)

	local right = plain("Right", body)
	right.Position = UDim2.fromOffset(R.TILE + R.GAP, 0)
	right.AutomaticSize = Enum.AutomaticSize.Y
	right.Size = UDim2.new(1, -(R.TILE + R.GAP), 0, 0)
	local rightColumn = Instance.new("UIListLayout")
	rightColumn.SortOrder = Enum.SortOrder.LayoutOrder
	rightColumn.Padding = UDim.new(0, 2)
	rightColumn.Parent = right
	local goalWords = words("Words", right, R.WORDS, true)
	goalWords.LayoutOrder = 1
	goalWords.TextXAlignment = Enum.TextXAlignment.Left
	goalWords.TextYAlignment = Enum.TextYAlignment.Top
	goalWords.TextWrapped = true -- a long goal takes a second line, never a cut-off word
	goalWords.AutomaticSize = Enum.AutomaticSize.Y
	goalWords.Size = UDim2.new(1, 0, 0, R.WORDS + 2)

	-- the foot: bar, count, button, laid from the left; the button is pinned to the right end
	local foot = plain("Foot", right)
	foot.LayoutOrder = 2
	foot.Size = UDim2.new(1, 0, 0, R.FOOT)
	local bar = plain("Bar", foot)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = Kit.LINE
	bar.AnchorPoint = Vector2.new(0, 0.5)
	bar.Position = UDim2.new(0, 2, 0.5, 0)
	bar.Size = UDim2.fromOffset(60, R.BAR)
	bar.ClipsDescendants = true
	Kit.corner(bar, UDim.new(0.5, 0))
	Kit.stroke(bar, 2)
	local barFill = plain("Fill", bar)
	barFill.BackgroundTransparency = 0
	barFill.BackgroundColor3 = Kit.GOLD
	barFill.Size = UDim2.fromScale(0, 1)
	Kit.corner(barFill, UDim.new(0.5, 0))
	local count = words("Count", foot, COUNT_TEXT, true)
	count.AnchorPoint = Vector2.new(0, 0.5)
	count.TextXAlignment = Enum.TextXAlignment.Left
	count.TextColor3 = Kit.GOLD_INK
	count.Size = UDim2.fromOffset(0, R.FOOT)
	local button = Instance.new("TextButton")
	button.Name = "GoalButton"
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -2, 0.5, 0)
	button.Size = UDim2.fromOffset(R.GO, R.FOOT - 2)
	button.AutoButtonColor = false
	button.Interactable = false -- the whole card is the tap (goalTapAll, which this look stands on): a full tap size
	button.BackgroundColor3 = Kit.GOLD
	button.BorderSizePixel = 0
	button.Font = Kit.FONT
	button.TextSize = BUTTON_TEXT
	button.TextColor3 = Kit.INK
	button.Text = GuideViewRules.GO
	Kit.corner(button, UDim.new(0.5, 0))
	Kit.stroke(button, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	Kit.minText(button)
	button.Parent = foot
	local claimCoin = plain("ClaimCoin", button)
	claimCoin.AnchorPoint = Vector2.new(0, 0.5)
	claimCoin.Position = UDim2.new(0, R.CLAIM_LEFT, 0.5, 0)
	claimCoin.Size = UDim2.fromOffset(R.CLAIM_PICTURE, R.CLAIM_PICTURE)
	claimCoin.Visible = false
	Icons.draw("Coins", claimCoin)
	local edge = Instance.new("UIPadding")
	edge.Parent = button
	local pop = Instance.new("UIScale")
	pop.Name = "ClaimPop"
	pop.Parent = button

	return {
		frame = frame,
		header = header,
		reward = reward,
		rewardText = rewardText,
		tile = tile,
		picture = picture,
		words = goalWords,
		body = body,
		right = right,
		foot = foot,
		steps = nil,
		stepped = false,
		bar = bar,
		barFill = barFill,
		count = count,
		button = button,
		coin = claimCoin,
		key = nil,
		keyCode = nil,
		edge = edge,
		pop = pop,
		drawn = nil,
	}
end

-- (questTapClaim) The Claim pill beats twice as it comes up, so the eye finds it. Still with Reduced Motion.
local POP = 1.05
local POP_INFO = TweenInfo.new(0.16, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 1, true)
local function beat(pop: UIScale)
	pop.Scale = 1
	if not Comfort.reducedMotion() then
		TweenService:Create(pop, POP_INFO, { Scale = POP }):Play()
	end
end

-- (padClaim) The controller button's picture on the Claim pill, made again only when the button changes.
local function drawKey(p: Pieces, code: Enum.KeyCode?): Frame?
	if p.keyCode ~= code then
		p.keyCode = code
		if p.key then
			p.key:Destroy()
			p.key = nil
		end
		if code then
			local key = PadKey.new(code, GoalCardRules.PAD_KEY, "ClaimKey")
			key.AnchorPoint = Vector2.new(0, 0.5)
			key.Position = UDim2.new(0, GoalCardRules.CLAIM_LEFT, 0.5, 0)
			key.Parent = p.button
			p.key = key
		end
	end
	return p.key
end

-- (questBar) Lays the pieces for the card of one size, or back as build made them.
local function layFor(p: Pieces, stepped: boolean)
	local R = GoalCardRules
	p.stepped = stepped
	local auto = if stepped then Enum.AutomaticSize.None else Enum.AutomaticSize.Y
	p.body.AutomaticSize, p.right.AutomaticSize, p.words.AutomaticSize = auto, auto, auto
	p.words.TextYAlignment = if stepped then Enum.TextYAlignment.Center else Enum.TextYAlignment.Top
	p.bar.Visible = not stepped
	-- the foot runs under the picture too, and the count stands beside the words
	p.foot.Parent = if stepped then p.frame else p.right
	p.foot.LayoutOrder = if stepped then 3 else 2
	p.foot.Size = UDim2.new(1, 0, 0, if stepped then R.FOOT + R.STEPS_GAP else R.FOOT)
	p.button.AnchorPoint = Vector2.new(1, if stepped then 1 else 0.5)
	p.button.Position = if stepped then UDim2.new(1, -2, 1, -1) else UDim2.new(1, -2, 0.5, 0)
	p.count.Parent = if stepped then p.words else p.foot
	TextRoom.hold(p.frame, stepped) -- one size with Roblox's bigger text too, on every screen
	if p.steps then
		p.steps.frame.Visible = stepped
	end
	if not stepped then
		p.body.Size = UDim2.new(1, 0, 0, R.TILE)
		p.right.Size = UDim2.new(1, -(R.TILE + R.GAP), 0, 0)
		p.words.Size = UDim2.new(1, 0, 0, R.WORDS + 2)
		p.tile.Position = UDim2.fromOffset(0, 0)
	end
end

local function stepBar(p: Pieces, total: number): StepBar
	local R = GoalCardRules
	local made = p.steps
	if made and #made.parts == total then
		return made
	elseif made then
		made.frame:Destroy()
	end
	local frame = plain("Steps", p.foot)
	frame.Size = UDim2.fromScale(1, 1)
	-- an ink track: what shows between and round the parts is their outline
	local track = plain("StepBar", frame)
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = Kit.INK
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.Position = UDim2.new(0, 0, 1, -R.FOOT / 2)
	Kit.corner(track, UDim.new(0, 6))
	local inside = plain("Inside", track)
	inside.Position = UDim2.fromOffset(R.STEPS_RIM, R.STEPS_RIM)
	inside.Size = UDim2.new(1, -R.STEPS_RIM, 1, -2 * R.STEPS_RIM)
	local parts: { Frame } = {}
	for index = 1, total do
		local part = plain(`Step{index}`, inside)
		part.BackgroundTransparency = 0
		part.Position = UDim2.fromScale((index - 1) / total, 0)
		part.Size = UDim2.new(1 / total, -R.STEPS_RIM, 1, 0)
		Kit.corner(part, UDim.new(0, 4))
		table.insert(parts, part)
	end
	local tick = words("StepTick", frame, TICK_TEXT, true)
	tick.AnchorPoint = Vector2.new(1, 1)
	tick.Position = UDim2.fromScale(1, 1)
	tick.Text = "✓"
	local bar: StepBar = { frame = frame, track = track, parts = parts, colors = {}, tick = tick }
	p.steps = bar
	return bar
end

local STEP_COLOR = { done = Kit.GOLD, now = Kit.WHITE, left = Kit.LINE }
-- (switch questBarGreen, issue 5044) finished is green, in progress is yellow. The light green: Kit.tick()'s deep one
-- sinks into the dark rim round the parts.
local function stepColor(state: string): Color3
	if LiveFlags.isOn(GoalCardRules.GREEN_FLAG) then
		return if state == "done" then Kit.TICK elseif state == "now" then Kit.GOLD else Kit.LINE
	end
	return STEP_COLOR[state]
end
local STEP_INFO = TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

-- (questBar) The words, the count and the bar. No size here asks what the step says, only what the screen is.
local function drawSteps(p: Pieces, view: View, steps: GoalCardRules.Steps, buttonWide: number)
	local R = GoalCardRules
	local scale = math.max(view.scale, 0.01)
	local high = R.stepsBody(Kit.floorPx(), scale)
	p.body.Size = UDim2.new(1, 0, 0, high)
	p.right.Size = UDim2.new(1, -(R.TILE + R.GAP), 0, high)
	p.tile.Position = UDim2.fromOffset(0, math.floor((high - R.TILE) / 2))

	local says = if view.ready then "" else R.count(view.progress)
	p.count.Text = says
	p.count.Visible = says ~= ""
	p.count.TextColor3 = Kit.GOLD_INK
	local countWide = if says == "" then 0 else math.ceil(p.count.TextBounds.X / scale) + 2
	p.count.Size = UDim2.fromOffset(countWide, R.FOOT)
	p.count.Position = UDim2.new(1, R.PIECE_GAP, 0.5, 0)
	p.words.Size = UDim2.new(1, if countWide > 0 then -(countWide + R.PIECE_GAP) else 0, 0, high)

	local bar = stepBar(p, steps.total)
	local side = math.max(R.stepsButton(view.pays == true), buttonWide)
	bar.track.Size = UDim2.new(1, -(side + 2 + R.STEPS_SIDE), 0, R.STEPS_BAR)
	bar.tick.Visible = view.ready and view.kind == nil
	bar.tick.TextColor3 = Kit.tick()
	bar.tick.Size = UDim2.fromOffset(side, R.FOOT)
	for index, part in bar.parts do
		local state = R.part(steps, index)
		local color = stepColor(state)
		local was: Color3? = bar.colors[index]
		if was == color then
			continue
		end
		bar.colors[index] = color
		if was ~= nil and state == "done" and not Comfort.reducedMotion() then
			TweenService:Create(part, STEP_INFO, { BackgroundColor3 = color }):Play()
		else
			part.BackgroundColor3 = color
		end
	end
end

function GoalCard.draw(p: Pieces, view: View)
	local R = GoalCardRules
	p.header.Text = view.header
	p.rewardText.Text = view.reward
	if p.drawn ~= view.picture then
		p.drawn = view.picture
		Icons.draw(view.picture, p.picture)
	end
	p.words.Text = view.words

	-- the button: gold Go, green Claim, or none
	local kind = view.kind
	local pictured = kind == "claim" and view.tapped == true
	local key = drawKey(p, if pictured then view.pad else nil)
	local buttonWide = R.button(kind, pictured)
	if pictured then
		-- the word as drawn: a larger Roblox text size draws it wider than the pill's usual room beside the coin
		p.button.Text = GuideViewRules.CLAIM
		local word = math.ceil(p.button.TextBounds.X / math.max(view.scale, 0.01))
		buttonWide = math.max(buttonWide, R.claimWide(word, if key then key.Size.X.Offset else nil))
	end
	if pictured and not (p.button.Visible and p.button:GetAttribute("Claims") == true) then
		beat(p.pop)
	end
	p.button:SetAttribute("Claims", pictured)
	p.coin.Visible = pictured and key == nil
	p.button.TextXAlignment = if pictured
		then Enum.TextXAlignment.Right
		else Enum.TextXAlignment.Center
	p.edge.PaddingRight = UDim.new(0, if pictured then R.CLAIM_RIGHT else 0)
	p.button.Visible = buttonWide > 0
	if kind == "claim" then
		p.button.Text = GuideViewRules.CLAIM
		p.button.BackgroundColor3 = Kit.tick()
		p.button.TextColor3 = Kit.WHITE
	elseif kind == "go" then
		p.button.Text = GuideViewRules.GO
		p.button.BackgroundColor3 = Kit.GOLD
		p.button.TextColor3 = Kit.INK
	end
	p.button.Size = UDim2.fromOffset(math.max(buttonWide, 1), R.FOOT - 2)

	local steps = view.steps
	if (steps ~= nil) ~= p.stepped then
		layFor(p, steps ~= nil)
	end
	if steps then
		drawSteps(p, view, steps, buttonWide)
		return
	end

	-- the count: "2 / 5", or a tick and "Done!" for a finished goal with no button to tap (it pays by itself)
	local done = view.ready and kind == nil
	local says = if done
		then `✓ {GoalAutoRules.DONE}`
		elseif pictured then "✓"
		else (view.progress or "")
	p.count.Text = says
	p.count.TextColor3 = if view.ready then Kit.tick() else Kit.GOLD_INK
	local scale = math.max(view.scale, 0.01)
	local room = p.foot.AbsoluteSize.X / scale - 4 -- 2 px at each end for the outlines
	-- the drawn width: Roblox's larger text sizes draw the words bigger than a measure says
	local countWide = if says == "" then 0 else math.ceil(p.count.TextBounds.X / scale) + 2
	local barWide = R.bar(room, countWide, buttonWide)
	p.bar.Visible = barWide > 0
	p.bar.Size = UDim2.fromOffset(barWide, R.BAR)
	local fill = R.fill(view.progress, view.ready)
	RoundFill.set(p.barFill, fill) -- (barRound) inside the round ends
	p.barFill.BackgroundColor3 = if view.ready then Kit.tick() else Kit.GOLD
	p.count.Visible = says ~= ""
	p.count.Size = UDim2.fromOffset(countWide, R.FOOT)
	p.count.Position = UDim2.new(0, if barWide > 0 then 2 + barWide + R.PIECE_GAP else 2, 0.5, 0)
end

return GoalCard
