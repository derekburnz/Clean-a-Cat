--!strict
-- TownGiftRoll: the town gift's roll pop-up (switch townGifts; issues 2562 and 2563). Derek, 2026-12-09: "mainly focus
-- on the reward that they get, make it do a rolling animation into a pop-up with some clean, good-looking visual
-- effects and animations", "They can see the possibilities. If they click info".
--   * Roll: a white and pink card pops in; a strip of reward cards slides fast under a pink marker, slows and clicks
--     onto the reward the server already rolled and paid (TownGiftRules.strip: the cards beside it are never rarer,
--     so there is no near miss). A tap speeds it to the end.
--   * Reveal: the strip gives way to the reward big on turning rays in its rarity's colour, a sparkle burst, its name
--     and rarity, and a green tick button. How many gifts are left today shows at the bottom with a gift picture.
--   * First gift (switch giftFirst, issue 3312): on the pop-up of a player's first gift (the server says so) the
--     odds list shows "First gift: a crate or better" over the chances that gift was rolled with.
--   * Info: the (%) button in the band opens every reward with its picture and chance (TownGiftRules.oddsRows), the
--     same table the server rolls with; X goes back.
-- Opens only after the player's own pickup; closes on the tick, a tap on the dim after the reveal, or by itself
-- AUTO_CLOSE seconds after the reveal while the info is shut. Reduced Motion: no slide and still rays.
-- Switch giftReveal (issue 3303, Derek 2026-12-16: "make the ending bit of the random gift open animation better"):
-- the reveal is GiftRevealRules' ending instead. The prize lifts out of the strip where its card stopped, pops and
-- settles on a soft glow with one ring in its rarity's colour; five stars show the rarity without words; then the
-- name, the rarity pill and the tick pop in one after another, and no tap closes it before the tick is in.
-- Switch giftNoWait (issue 3304): when the next gift is picked up while this pop-up shows, the roll speeds to its end
-- and a shown reward closes after a short look, so the new gift opens soon.
-- Switch giftLand (issue 3810, Derek 2026-12-21: "the finishing animation of gift crate feels a little buggy just make
-- it land smoothly like pet rolls"): the strip ran a quartic ease-out to a spot up to a quarter card off the prize,
-- stopped dead, then slid back to the middle over SETTLE seconds, and a tap jumped it to 0.4 s from the end. Now it
-- moves on the pet roll's curve (CrateFlowRules.at: in from still, out to a stop) straight onto the prize's middle, a
-- slow frame moves its clock at most CrateFlowRules.MAX_STEP, and a tap runs the clock HURRY times as fast.
-- Switch giftTick (issue 3896, Derek 2026-12-22: "presents around map should pop up the checkmark to clear it faster"):
-- a shorter roll at the same card speed, a shorter hold, and the tick comes in with the prize and closes at once
-- (GiftRevealRules.TICK_*); the stars, name and pill still play behind it. A tap
-- anywhere on the pop-up skips the animation: straight to the prize with everything in, and the next tap closes. A tap
-- while the odds list is open does neither.
-- Switch padRolls (issue 4416): on a controller A does what a tap does (and presses the tick), X opens the odds list
-- and B goes back from it or taps; the three buttons wear those buttons' pictures (UI/PadRolls).
-- The white and pink look (issue 2543): cream body, pink band, berry brown outline, no purple. Nothing here buys.
--
--   TownGiftRoll.play(reward, left, first)   queues one pop-up; plays now when none is showing
--   TownGiftRoll.pose(reward, left, pose, first) / TownGiftRoll.clear()   the UI gate's still moments and its close
--     ("lift": giftReveal's prize part way up out of the strip; "tick": giftTick's tick just in, the stars still coming)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateFlowRules = require(Shared:WaitForChild("CrateFlowRules"))
local GiftRevealRules = require(Shared:WaitForChild("GiftRevealRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TownGiftRules = require(Shared:WaitForChild("TownGiftRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PadRolls = require(script.Parent:WaitForChild("PadRolls"))
local Pop = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Pop"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))

local TownGiftRoll = {}

-- design px
local CARD_W, CARD_H = 560, 410
local TOP_ROOM = 62 -- px over the card for Roblox's top bar
local EDGE = 4 -- px kept clear under the card
local SHORT_SCALE = 0.64 -- the smallest scale the card takes on a short screen (issue 2744)
local BUTTON = 60 -- design px: round buttons stay 44 real px at the smallest scale
-- (issue 2744) BUTTON, or larger under a card scaled below the smallest screen scale, so a tap stays 44 real px
local buttonSide = BUTTON
local BAND_H = 66
local WINDOW_W, WINDOW_H = 520, 176
local TILE_W, TILE_H = 124, 152
local GAP = 12
local STRIP = 40 -- cards in the strip
local STOP = 34 -- the card it lands on
local ROLL_SECONDS = 4.2
local SETTLE = 0.3
local AUTO_CLOSE = 8
local RAYS = 12
local SPARKS = 22
local DIM = 0.45
-- (giftReveal) the reveal's places, design px from the reveal's top
local PRIZE = 140 -- the prize card's side
local PRIZE_Y = 96 -- its middle
local STRIP_Y = 22 + WINDOW_H / 2 -- the strip row's middle: where the prize lifts from
local STAR = 24
local STAR_GAP = 4
local STARS_Y = 170
local NAME_Y = 194
local OPEN = 0.35 -- seconds the rays and the glow take to fade in
local LIFT_POSE = 0.16 -- (UI gate) seconds into the lift that the "lift" pose holds
local TWINKLES = { Vector2.new(-104, -52), Vector2.new(102, -60), Vector2.new(-94, 50) }
local DISPLAY_ORDER = 47
local LAND_FLAG = "giftLand"
local HURRY = 5 -- (giftLand) times as fast once tapped
local PAD_KEY = 28 -- design px: (padRolls) a controller button's picture on the pop-up's own buttons

local CREAM = Color3.fromHex("FFF8F3")
local PINK = Color3.fromHex("FF8FB8")
local PINK_DEEP = Color3.fromHex("F2628F")
local BERRY = Color3.fromHex("5A2B36") -- the warm dark outline in place of purple
local GREEN = Color3.fromHex("3FA868")

export type Pose = "roll" | "reveal" | "odds" | "lift" | "tick"

local queue: { { reward: TownGiftRules.Reward, left: number, first: boolean } } = {}
local showing = false
local current: ScreenGui? = nil

local function frame(
	name: string,
	parent: Instance,
	size: UDim2,
	position: UDim2,
	color: Color3?
): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = position
	f.BorderSizePixel = 0
	if color then
		f.BackgroundColor3 = color
	else
		f.BackgroundTransparency = 1
	end
	f.Parent = parent
	return f
end

local function words(
	name: string,
	parent: Instance,
	text: string,
	size: number,
	color: Color3
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.Text = text
	label.TextColor3 = color
	label.TextSize = size
	label.Parent = parent
	return label
end

-- The picture of a reward in `holder`: a pet's portrait, else its HUD icon.
local function picture(pet: string?, icon: string, rarity: string, holder: GuiObject)
	if pet then
		Portraits.draw(pet, rarity, holder, true)
	else
		Icons.draw(icon, holder)
	end
end

local function tile(reward: TownGiftRules.Reward, parent: Instance, index: number): Frame
	local box = frame(
		`Tile{index}`,
		parent,
		UDim2.fromOffset(TILE_W, TILE_H),
		UDim2.fromOffset((index - 1) * (TILE_W + GAP), (WINDOW_H - TILE_H) / 2),
		Kit.WHITE
	)
	Kit.corner(box, UDim.new(0, 16))
	local edge = Kit.stroke(box, 4)
	edge.Color = Kit.RARITY[reward.rarity] or BERRY
	local glow = Instance.new("UIGradient")
	glow.Color =
		ColorSequence.new(Kit.WHITE, (Kit.RARITY[reward.rarity] or Kit.WHITE):Lerp(Kit.WHITE, 0.7))
	glow.Rotation = 90
	glow.Parent = box
	local pic = frame("Pic", box, UDim2.fromOffset(84, 84), UDim2.new(0.5, -42, 0, 12))
	picture(reward.pet, reward.icon, reward.rarity, pic)
	local name = words("Name", box, reward.text, 19, BERRY)
	name.AnchorPoint = Vector2.new(0.5, 1)
	name.Position = UDim2.new(0.5, 0, 1, -10)
	name.Size = UDim2.new(1, -12, 0, 40)
	name.TextWrapped = true
	name.TextScaled = true
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = 19
	fit.MinTextSize = 12
	fit.Parent = name
	return box
end

local function roundButton(name: string, parent: Instance, side: number, fill: Color3): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = true
	button.Size = UDim2.fromOffset(side, side)
	button.BackgroundColor3 = fill
	button.Parent = parent
	Kit.corner(button, UDim.new(1, 0))
	local rim = Kit.stroke(button, 3)
	rim.Color = BERRY
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	return button
end

-- The info card over the pop-up: every reward, its picture and chance. Returns the card (hidden) and its X.
local function oddsCard(card: Frame, first: boolean): (Frame, TextButton)
	local sheet = frame("Odds", card, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), CREAM)
	sheet.ZIndex = 20
	sheet.Visible = false
	Kit.corner(sheet, UDim.new(0, 24))
	local band = frame("Band", sheet, UDim2.new(1, 0, 0, BAND_H), UDim2.fromOffset(0, 0), PINK)
	Kit.corner(band, UDim.new(0, 24))
	local title = Kit.outlined("Title", band)
	title.Text = "What's inside"
	title.TextSize = 32
	title.AnchorPoint = Vector2.new(0, 0.5)
	title.Position = UDim2.new(0, 22, 0.5, 0)
	local outline = title:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if outline then
		outline.Color = BERRY
	end
	local close = roundButton("Close", band, buttonSide, Color3.fromHex("F23D4F"))
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, -14, 0.5, 0)
	local x = Kit.outlined("X", close)
	x.Text = "X"
	x.TextSize = 28
	x.AnchorPoint = Vector2.new(0.5, 0.5)
	x.Position = UDim2.fromScale(0.5, 0.5)
	close.Activated:Connect(function()
		sheet.Visible = false
	end)
	local list =
		frame("List", sheet, UDim2.new(1, -32, 1, -BAND_H - 16), UDim2.fromOffset(16, BAND_H + 8))
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 2)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	-- (giftFirst, issue 3312) a first gift's card: the rule in words over the chances it was rolled with
	local rows: { TownGiftRules.OddsRow } = if first
		then TownGiftRules.firstRows()
		else TownGiftRules.oddsRows()
	local note = if first then TownGiftRules.FIRST_NOTE else nil
	local count = #rows + (if note then 1 else 0)
	local rowH = TownGiftRules.rowHeight(count, CARD_H - BAND_H - 16, 2, 42)
	local picSide = rowH - 6
	if note then
		local line = frame("First", list, UDim2.new(1, 0, 0, rowH), UDim2.fromOffset(0, 0), GREEN)
		line.LayoutOrder = 0
		Kit.corner(line, UDim.new(0, 12))
		local pic = frame("Pic", line, UDim2.fromOffset(picSide, picSide), UDim2.fromOffset(20, 3))
		picture(nil, TownGiftRules.FIRST_ICON, "Rare", pic)
		local name = words("Name", line, note, 22, Kit.WHITE)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Position = UDim2.fromOffset(70, 0)
		name.Size = UDim2.new(1, -84, 1, 0)
	end
	for index, row in rows do
		local line =
			frame(`Row{index}`, list, UDim2.new(1, 0, 0, rowH), UDim2.fromOffset(0, 0), Kit.WHITE)
		line.LayoutOrder = index
		Kit.corner(line, UDim.new(0, 12))
		local edge = Kit.stroke(line, 2)
		edge.Color = Kit.RARITY[row.rarity] or BERRY
		local bar = frame(
			"Bar",
			line,
			UDim2.new(0, 8, 1, -12),
			UDim2.fromOffset(6, 6),
			Kit.RARITY[row.rarity]
		)
		Kit.corner(bar, UDim.new(1, 0))
		local pic = frame("Pic", line, UDim2.fromOffset(picSide, picSide), UDim2.fromOffset(20, 3))
		picture(row.pet, row.icon, row.rarity, pic)
		local name = words("Name", line, row.text, 22, BERRY)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Position = UDim2.fromOffset(70, 0)
		name.Size = UDim2.new(1, -170, 1, 0)
		local chance = words("Chance", line, row.chance, 26, BERRY)
		chance.TextXAlignment = Enum.TextXAlignment.Right
		chance.AnchorPoint = Vector2.new(1, 0)
		chance.Position = UDim2.new(1, -14, 0, 0)
		chance.Size = UDim2.new(0, 90, 1, 0)
	end
	return sheet, close
end

local function tween(
	object: Instance,
	seconds: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?
)
	local t = TweenService:Create(
		object,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		goal
	)
	t:Play()
	return t
end

-- Sparkles fly out from the middle of `holder` (or from `middle` design px down it) and fade.
local function sparkle(holder: Frame, color: Color3, middle: number?)
	if Comfort.lessSparkle() then
		return
	end
	local random = Random.new()
	for index = 1, SPARKS do
		local yScale = if middle then 0 else 0.5
		local yOffset = middle or 0
		local spark = frame(
			`Spark{index}`,
			holder,
			UDim2.fromOffset(12, 12),
			UDim2.new(0.5, 0, yScale, yOffset)
		)
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.BackgroundTransparency = 0
		spark.BackgroundColor3 = if index % 3 == 0
			then Kit.WHITE
			elseif index % 3 == 1 then PINK
			else color
		spark.Rotation = 45
		spark.ZIndex = 12
		local angle = (index / SPARKS) * math.pi * 2 + random:NextNumber() * 0.3
		local reach = 150 + random:NextNumber() * 90
		local side = 6 + random:NextNumber() * 10
		spark.Size = UDim2.fromOffset(side, side)
		tween(spark, 0.7 + random:NextNumber() * 0.3, {
			Position = UDim2.new(
				0.5,
				math.cos(angle) * reach,
				yScale,
				yOffset + math.sin(angle) * reach
			),
			BackgroundTransparency = 1,
			Rotation = 45 + random:NextNumber() * 180,
		})
	end
end

-- `pose` (the UI gate only): "roll", "reveal" or "odds" draws that moment held still, with a fixed strip.
local function play(
	reward: TownGiftRules.Reward,
	left: number,
	finished: () -> (),
	pose: Pose?,
	first: boolean?
)
	local still = pose ~= nil or Comfort.reducedMotion()
	local fancy = LiveFlags.isOn(GiftRevealRules.FLAG)
	local quick = LiveFlags.isOn(TownGiftRules.QUICK_FLAG)
	local early = LiveFlags.isOn(GiftRevealRules.TICK_FLAG)
	local rollSeconds = if early then GiftRevealRules.TICK_ROLL else ROLL_SECONDS
	local screen = Instance.new("ScreenGui")
	screen.Name = "CleanACat_TownGiftRoll"
	screen.DisplayOrder = DISPLAY_ORDER
	screen.IgnoreGuiInset = true
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.ResetOnSpawn = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	current = screen

	local dim = Instance.new("TextButton")
	dim.Name = "Dim"
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 1
	dim.Parent = screen
	tween(dim, 0.2, { BackgroundTransparency = DIM })

	local card =
		frame("Card", screen, UDim2.fromOffset(CARD_W, CARD_H), UDim2.fromScale(0.5, 0.5), CREAM)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	Kit.corner(card, UDim.new(0, 24))
	local rim = Kit.stroke(card, 4)
	rim.Color = BERRY
	local scale = Instance.new("UIScale")
	local fitScale = Kit.screenScale()
	-- the card's middle: the screen's middle, lowered on a short screen so its top clears Roblox's top bar
	local camera = Workspace.CurrentCamera
	local tall = if camera then camera.ViewportSize.Y else 720
	-- (issue 2744) on the shortest phones (705 x 338) the card ran 21 px past the bottom at the smallest screen scale:
	-- it shrinks to the room under the top bar, never under SHORT_SCALE
	fitScale = math.max(
		math.min(fitScale, (tall - TOP_ROOM - EDGE) / CARD_H),
		math.min(fitScale, SHORT_SCALE)
	)
	buttonSide = math.max(BUTTON, math.ceil(44 / fitScale))
	scale.Scale = if pose then fitScale else fitScale * Pop.FROM
	scale.Parent = card
	card.Position = UDim2.new(0.5, 0, 0, math.max(tall / 2, TOP_ROOM + CARD_H * fitScale / 2))

	-- the band: a gift picture and "Gift!", the odds button at the right
	local band = frame("Band", card, UDim2.new(1, 0, 0, BAND_H), UDim2.fromOffset(0, 0), PINK)
	Kit.corner(band, UDim.new(0, 24))
	local shine = Instance.new("UIGradient")
	shine.Color = ColorSequence.new(PINK, PINK_DEEP)
	shine.Rotation = 90
	shine.Parent = band
	local giftPic = frame("Gift", band, UDim2.fromOffset(48, 48), UDim2.fromOffset(16, 9))
	Icons.draw("Gift", giftPic)
	local title = Kit.outlined("Title", band)
	title.Text = "Gift!"
	title.TextSize = 34
	title.AnchorPoint = Vector2.new(0, 0.5)
	title.Position = UDim2.new(0, 74, 0.5, 0)
	local titleRim = title:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if titleRim then
		titleRim.Color = BERRY
	end
	local info = roundButton("Info", band, buttonSide, Kit.WHITE)
	info.AnchorPoint = Vector2.new(1, 0.5)
	info.Position = UDim2.new(1, -14, 0.5, 0)
	local infoPic = frame("Pic", info, UDim2.fromScale(0.72, 0.72), UDim2.fromScale(0.14, 0.14))
	Icons.draw(Icons.oddsIcon(), infoPic)
	local sheet, sheetClose = oddsCard(card, first == true)
	info.Activated:Connect(function()
		sheet.Visible = true
	end)

	-- the strip window, its marker and the strip
	local window = frame(
		"Window",
		card,
		UDim2.fromOffset(WINDOW_W, WINDOW_H),
		UDim2.fromOffset((CARD_W - WINDOW_W) / 2, BAND_H + 22),
		Color3.fromHex("FFE6EF")
	)
	window.ClipsDescendants = true
	Kit.corner(window, UDim.new(0, 18))
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.15, 0),
		NumberSequenceKeypoint.new(0.85, 0),
		NumberSequenceKeypoint.new(1, 0.6),
	})
	fade.Parent = window
	local random = if pose then Random.new(1) else Random.new()
	local ids = TownGiftRules.strip(reward, STRIP, STOP, function()
		return random:NextNumber()
	end)
	local row = frame(
		"Row",
		window,
		UDim2.fromOffset(STRIP * (TILE_W + GAP), WINDOW_H),
		UDim2.fromOffset(0, 0)
	)
	local tiles: { Frame } = {}
	for index, id in ids do
		local entry = TownGiftRules.byId(id) or reward
		tiles[index] = tile(entry, row, index)
	end
	local marker = frame(
		"Marker",
		card,
		UDim2.fromOffset(TILE_W + 14, TILE_H + 14),
		UDim2.new(0.5, 0, 0, BAND_H + 22 + WINDOW_H / 2)
	)
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.ZIndex = 5
	Kit.corner(marker, UDim.new(0, 20))
	local markRim = Kit.stroke(marker, 5)
	markRim.Color = PINK_DEEP
	local markScale = Instance.new("UIScale")
	markScale.Parent = marker
	for _, top in { true, false } do
		local notch = frame(
			if top then "NotchTop" else "NotchBottom",
			marker,
			UDim2.fromOffset(20, 20),
			UDim2.new(0.5, 0, if top then 0 else 1, if top then -6 else 6),
			PINK_DEEP
		)
		notch.AnchorPoint = Vector2.new(0.5, 0.5)
		notch.Rotation = 45
		notch.ZIndex = 6
	end

	-- the reveal (hidden until the strip stops)
	local reveal = frame("Reveal", card, UDim2.new(1, 0, 0, 300), UDim2.fromOffset(0, BAND_H))
	reveal.Visible = false
	reveal.ZIndex = 8
	local color = Kit.RARITY[reward.rarity] or PINK
	local prizeY = if fancy then PRIZE_Y else 108
	local prizeSide = if fancy then PRIZE else 150
	local rays = frame("Rays", reveal, UDim2.fromOffset(300, 300), UDim2.new(0.5, 0, 0, prizeY))
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	local rayList: { Frame } = {}
	for index = 1, RAYS do
		local ray =
			frame(`Ray{index}`, rays, UDim2.fromScale(0.09, 0.5), UDim2.fromScale(0.5, 0.5), color)
		ray.AnchorPoint = Vector2.new(0.5, 1)
		ray.Rotation = (index - 1) * 360 / RAYS
		ray.BackgroundTransparency = 0.55
		rayList[index] = ray
		local taper = Instance.new("UIGradient")
		taper.Transparency = NumberSequence.new(1, 0.1)
		taper.Rotation = 90
		taper.Parent = ray
	end
	local big = frame(
		"Prize",
		reveal,
		UDim2.fromOffset(prizeSide, prizeSide),
		UDim2.new(0.5, 0, 0, prizeY),
		Kit.WHITE
	)
	big.AnchorPoint = Vector2.new(0.5, 0.5)
	big.ZIndex = 10
	Kit.corner(big, UDim.new(0, 26))
	local bigRim = Kit.stroke(big, 6)
	bigRim.Color = color
	local bigPic = frame("Pic", big, UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.1, 0.1))
	bigPic.ZIndex = 11
	picture(reward.pet, reward.icon, reward.rarity, bigPic)
	local bigScale = Instance.new("UIScale")
	bigScale.Parent = big
	local name = Kit.outlined("Name", reveal)
	name.AutomaticSize = Enum.AutomaticSize.None
	name.Text = `{reward.text}!`
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.new(0.5, 0, 0, if fancy then NAME_Y else 190)
	name.Size = UDim2.fromOffset(500, if fancy then 40 else 44)
	name.ZIndex = 12
	Kit.shrinkToFit(name, if fancy then 34 else 38)
	local nameRim = name:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if nameRim then
		nameRim.Color = BERRY
	end
	local chip = Kit.rarityChip(reveal, reward.rarity, 30, 1)
	chip.AnchorPoint = Vector2.new(0.5, 0)
	chip.Position = UDim2.new(0.5, 0, 0, if fancy then 238 else 236)
	chip.ZIndex = 12
	-- the chip's ink outlines in berry brown, not the shared purple ink
	for _, piece in chip:GetDescendants() do
		if piece:IsA("UIStroke") then
			(piece :: UIStroke).Color = BERRY
		end
	end
	local chipRim = chip:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if chipRim then
		chipRim.Color = BERRY
	end

	-- the bottom: gifts left today, and the tick button once revealed
	local leftRow = frame("Left", card, UDim2.fromOffset(220, 40), UDim2.new(0, 20, 1, -54))
	local leftPic = frame("Pic", leftRow, UDim2.fromOffset(36, 36), UDim2.fromOffset(0, 2))
	Icons.draw("Gift", leftPic)
	local leftText = words("Text", leftRow, `{math.max(0, left)} left today`, 22, BERRY)
	leftText.TextXAlignment = Enum.TextXAlignment.Left
	leftText.Position = UDim2.fromOffset(44, 0)
	leftText.Size = UDim2.new(1, -44, 1, 0)
	local ok = Instance.new("TextButton")
	ok.Name = "Ok"
	ok.Text = ""
	ok.Size = UDim2.fromOffset(150, buttonSide)
	ok.AnchorPoint = Vector2.new(1, 1)
	ok.Position = UDim2.new(1, -20, 1, -10)
	ok.BackgroundColor3 = GREEN
	ok.Visible = false
	ok.Parent = card
	Kit.corner(ok, UDim.new(0, 18))
	local okRim = Kit.stroke(ok, 3)
	okRim.Color = BERRY
	okRim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local tickPic = frame("Pic", ok, UDim2.fromOffset(40, 40), UDim2.new(0.5, -20, 0.5, -20))
	Icons.draw("Check", tickPic)

	-- (giftReveal) the glow, the one ring, the stars and each piece's own UIScale; drawFancy(t) places them all
	type Piece = { at: number, gui: GuiObject, scale: UIScale }
	local pieces: { Piece } = {}
	local twinkles: { UIScale } = {}
	local raysScale: UIScale? = nil
	local glow: Frame? = nil
	local halo: Frame? = nil
	local ring: Frame? = nil
	local ringLine: UIStroke? = nil
	local function piece(gui: GuiObject, at: number)
		local own = Instance.new("UIScale")
		own.Name = "Pop"
		own.Parent = gui
		table.insert(pieces, { at = at, gui = gui, scale = own })
	end
	if fancy then
		local grow = Instance.new("UIScale")
		grow.Parent = rays
		raysScale = grow
		local function disc(discName: string, side: number, z: number): Frame
			local round = frame(
				discName,
				reveal,
				UDim2.fromOffset(side, side),
				UDim2.new(0.5, 0, 0, PRIZE_Y),
				color
			)
			round.AnchorPoint = Vector2.new(0.5, 0.5)
			round.ZIndex = z
			Kit.corner(round, UDim.new(1, 0))
			return round
		end
		halo = disc("Halo", 196, 2)
		glow = disc("Glow", 170, 3)
		local hoop = disc("Ring", PRIZE, 4)
		hoop.BackgroundTransparency = 1
		local line = Instance.new("UIStroke")
		line.Color = color
		line.Thickness = 6
		line.Parent = hoop
		ring = hoop
		ringLine = line
		-- five stars: the reward's rarity lit, the rest faded, so the rarity reads without its word
		local lit = GiftRevealRules.stars(reward.rarity)
		local slots = GiftRevealRules.STAR_SLOTS
		local wide = slots * STAR + (slots - 1) * STAR_GAP
		local starRow =
			frame("Stars", reveal, UDim2.fromOffset(wide, STAR), UDim2.new(0.5, 0, 0, STARS_Y))
		starRow.AnchorPoint = Vector2.new(0.5, 0)
		starRow.ZIndex = 12
		piece(starRow, GiftRevealRules.starAt(1))
		for index = 1, slots do
			local slot = frame(
				`Slot{index}`,
				starRow,
				UDim2.fromOffset(STAR, STAR),
				UDim2.fromOffset((index - 1) * (STAR + STAR_GAP), 0)
			)
			local on = index <= lit
			local star = frame(
				if on then "Lit" else "Dim",
				slot,
				UDim2.fromScale(1, 1),
				UDim2.fromScale(0.5, 0.5)
			)
			star.AnchorPoint = Vector2.new(0.5, 0.5)
			Icons.draw("Star", star, not on)
			if on then
				piece(star, GiftRevealRules.starAt(index))
			end
		end
		piece(name, GiftRevealRules.nameAt(reward.rarity))
		piece(chip, GiftRevealRules.chipAt(reward.rarity))
		piece(ok, if early then GiftRevealRules.TICK_AT else GiftRevealRules.okAt(reward.rarity))
		if not still and not Comfort.lessSparkle() and lit >= GiftRevealRules.TWINKLE_RANK then
			for index, offset in TWINKLES do
				local twinkle = frame(
					`Twinkle{index}`,
					reveal,
					UDim2.fromOffset(26, 26),
					UDim2.new(0.5, offset.X, 0, PRIZE_Y + offset.Y)
				)
				twinkle.AnchorPoint = Vector2.new(0.5, 0.5)
				twinkle.ZIndex = 11
				Icons.draw("Sparkle", twinkle)
				local own = Instance.new("UIScale")
				own.Scale = 0
				own.Parent = twinkle
				twinkles[index] = own
			end
		end
	end

	-- (giftReveal) Everything of the new reveal `t` seconds after the lift starts; math.huge is its settled picture.
	local function drawFancy(t: number)
		big.Position = UDim2.new(0.5, 0, 0, STRIP_Y + (PRIZE_Y - STRIP_Y) * GiftRevealRules.lift(t))
		local settled = t - GiftRevealRules.POP_SECONDS
		bigScale.Scale = if settled > 0 and not still
			then GiftRevealRules.breath(settled)
			else GiftRevealRules.prizeScale(t)
		local open = math.clamp(t / OPEN, 0, 1)
		if raysScale then
			raysScale.Scale = 0.6 + 0.4 * open
		end
		for _, ray in rayList do
			ray.BackgroundTransparency = 1 - 0.45 * open
		end
		if glow and halo then
			glow.BackgroundTransparency = 1 - 0.4 * open
			halo.BackgroundTransparency = 1 - 0.2 * open
		end
		if ring and ringLine then
			local size, fade = GiftRevealRules.ring(t)
			local side = PRIZE + 190 * size
			ring.Size = UDim2.fromOffset(side, side)
			ringLine.Transparency = fade
			ring.Visible = fade < 1
		end
		for _, part in pieces do
			local own = t - part.at
			part.gui.Visible = own >= 0
			part.scale.Scale = GiftRevealRules.piece(own)
		end
		local since = t - GiftRevealRules.okAt(reward.rarity)
		for index, own in twinkles do
			local turn = since / GiftRevealRules.TWINKLE_SECONDS + index / #twinkles
			own.Scale = if since > 0 then math.max(0, math.sin(turn * math.pi * 2)) else 0
		end
	end

	-- the roll
	local stepping: RBXScriptConnection? = nil
	local closed = false
	local revealed = false
	local began = os.clock()
	local hurry = false
	local skipped = false -- (giftTick) a tap skipped the animation: the reveal shows with every piece in
	local pitch = TILE_W + GAP
	local jitter = if pose then 0 else (random:NextNumber() - 0.5) * TILE_W * 0.5
	local stopAt = (STOP - 1) * pitch + TILE_W / 2 -- the won card's middle along the strip
	local startAt = TILE_W / 2 -- where along the strip the roll starts
	if early then
		startAt = GiftRevealRules.rollFrom(startAt, stopAt, rollSeconds, ROLL_SECONDS)
	end
	local lastTile = 0
	local smooth = LiveFlags.isOn(LAND_FLAG) -- (giftLand)
	if smooth then
		jitter = 0
	end
	local clock = 0 -- (giftLand) the roll's own clock, stepped per frame
	local padTap: (() -> ())? = nil -- (padRolls) what a controller's A does now: the roll's tap, then the tick

	local function close()
		if closed then
			return
		end
		closed = true
		if stepping then
			stepping:Disconnect()
		end
		tween(dim, 0.15, { BackgroundTransparency = 1 })
		tween(scale, 0.15, { Scale = fitScale * 0.85 })
		task.delay(0.16, function()
			screen:Destroy()
			if current == screen then
				current = nil
			end
			finished()
		end)
	end

	-- (giftReveal) the new ending: see GiftRevealRules
	local function showFancy()
		revealed = true
		window.Visible = false
		marker.Visible = false
		reveal.Visible = true
		local shown = os.clock()
		local function mayClose(onTick: boolean): boolean
			local t = os.clock() - shown
			if still then
				return true
			elseif early then
				return GiftRevealRules.tickMayClose(t, onTick, skipped)
			end
			return GiftRevealRules.mayClose(reward.rarity, t)
		end
		local function tap(onTick: boolean)
			if mayClose(onTick) then
				close()
			elseif early and not onTick then
				skipped = true
			end
		end
		ok.Activated:Connect(function()
			tap(true)
		end)
		dim.Activated:Connect(function()
			if early and sheet.Visible then
				return -- the odds list is being read
			end
			tap(false)
		end)
		padTap = function()
			tap(ok.Visible)
		end
		if pose ~= nil then
			drawFancy(
				if pose == "lift"
					then LIFT_POSE
					elseif pose == "tick" then GiftRevealRules.TICK_AT + GiftRevealRules.PIECE_POP
					else math.huge
			)
			sheet.Visible = pose == "odds"
			return
		end
		-- (giftTick) a skip jumps the reveal's clock past its last piece
		local function clockNow(): number
			local lead = if skipped then GiftRevealRules.settledAt(reward.rarity) else 0
			return os.clock() - shown + lead
		end
		drawFancy(if still then math.huge else clockNow())
		local turning: RBXScriptConnection? = nil
		if not still then
			sparkle(reveal, color, PRIZE_Y)
			turning = RunService.RenderStepped:Connect(function(dt: number)
				rays.Rotation += dt * 24
				drawFancy(clockNow())
			end)
		end
		task.spawn(function()
			while not closed do
				task.wait(0.25)
				local age = os.clock() - shown
				-- (giftNoWait) the next gift waits: this reward closes after a short look
				local look = TownGiftRules.QUEUED_LOOK + GiftRevealRules.okAt(reward.rarity)
				local waiting = quick and #queue > 0 and age >= look
				if not sheet.Visible and (age >= AUTO_CLOSE or waiting) then
					close()
				end
			end
			if turning then
				turning:Disconnect()
			end
		end)
	end

	local function showReveal()
		if fancy then
			showFancy()
			return
		end
		revealed = true
		window.Visible = false
		marker.Visible = false
		reveal.Visible = true
		ok.Visible = true
		bigScale.Scale = 0.3
		if still then
			bigScale.Scale = 1
		else
			tween(bigScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		if pose == nil then
			sparkle(reveal, color)
		end
		local shown = os.clock()
		local turning: RBXScriptConnection? = nil
		if not still then
			turning = RunService.RenderStepped:Connect(function(dt: number)
				rays.Rotation += dt * 24
			end)
		end
		ok.Activated:Connect(close)
		dim.Activated:Connect(close)
		padTap = close
		if pose ~= nil then
			sheet.Visible = pose == "odds"
			return
		end
		task.spawn(function()
			while not closed do
				task.wait(0.5)
				local age = os.clock() - shown
				-- (giftNoWait) the next gift waits: this reward closes after a short look
				local waiting = quick and #queue > 0 and age >= TownGiftRules.QUEUED_LOOK
				if not sheet.Visible and (age >= AUTO_CLOSE or waiting) then
					close()
				end
			end
			if turning then
				turning:Disconnect()
			end
		end)
	end

	local function place(distance: number)
		-- the strip's left edge so that `distance` along it sits under the marker
		row.Position = UDim2.fromOffset(WINDOW_W / 2 - distance, 0)
	end

	local function landed()
		place(stopAt)
		local won = tiles[STOP]
		local wonScale = Instance.new("UIScale")
		wonScale.Parent = won
		if still then
			showReveal()
			return
		end
		tween(wonScale, 0.18, { Scale = 1.1 }, Enum.EasingStyle.Back)
		tween(markRim, 0.18, { Color = color })
		local hold = if fancy then GiftRevealRules.HOLD else 0.55
		if early then
			hold = GiftRevealRules.TICK_HOLD
		end
		task.delay(hold, function()
			if not closed and not revealed then
				showReveal()
			end
		end)
	end

	if PadRolls.showing() then
		PadRolls.badge(Enum.KeyCode.ButtonA, ok, PAD_KEY)
		PadRolls.badge(Enum.KeyCode.ButtonX, info, PAD_KEY)
		PadRolls.badge(Enum.KeyCode.ButtonB, sheetClose, PAD_KEY)
	end
	local function padPress(open: boolean)
		if closed then
			return
		elseif sheet.Visible or open then
			sheet.Visible = open and not sheet.Visible -- the odds list: X opens it, any of the three goes back
		elseif padTap then
			padTap()
		end
	end
	PadRolls.hold(screen, {
		[Enum.KeyCode.ButtonA] = function()
			padPress(false)
		end,
		[Enum.KeyCode.ButtonB] = function()
			padPress(false)
		end,
		[Enum.KeyCode.ButtonX] = function()
			padPress(true)
		end,
	})

	if pose == nil then
		tween(scale, 0.25, { Scale = fitScale }, Enum.EasingStyle.Back)
	else
		dim.BackgroundTransparency = DIM
	end
	if pose == "roll" then
		-- mid roll: the strip a card and a half short of the stop
		place(stopAt - pitch * 1.5)
	elseif still then
		landed()
	else
		place(startAt)
		local function tapRoll()
			if revealed then
				return
			elseif not early then
				hurry = true
			elseif not sheet.Visible then
				skipped = true
				if stepping then
					stepping:Disconnect()
					stepping = nil
				end
				showReveal()
			end
		end
		dim.Activated:Connect(tapRoll)
		padTap = tapRoll
		stepping = RunService.RenderStepped:Connect(function(dt: number)
			if smooth then
				-- (giftLand) the pet roll's curve straight onto the prize; a tap runs the clock fast, never jumps it
				local speed = if hurry or (quick and #queue > 0) then HURRY else 1
				clock += CrateFlowRules.step(dt) * speed
				local share = CrateFlowRules.at(clock, rollSeconds)
				local distance = startAt + (stopAt - startAt) * share
				place(distance)
				local under = math.floor(distance / pitch)
				if under ~= lastTile then
					lastTile = under
					markScale.Scale = 1.06
				else
					markScale.Scale = 1 + (markScale.Scale - 1) * 0.8
				end
				if share >= 1 then
					if stepping then
						stepping:Disconnect()
						stepping = nil
					end
					markScale.Scale = 1
					landed()
				end
				return
			end
			local t = os.clock() - began
			if hurry or (quick and #queue > 0) then
				t = math.max(t, rollSeconds - 0.4)
				began = os.clock() - t
				hurry = false
			end
			local k = math.clamp(t / rollSeconds, 0, 1)
			local eased = 1 - (1 - k) ^ 4
			local distance = startAt + (stopAt + jitter - startAt) * eased
			if k >= 1 then
				-- click into the middle of the won card
				local settle = math.clamp((t - rollSeconds) / SETTLE, 0, 1)
				distance = stopAt + jitter * (1 - settle)
				if settle >= 1 then
					if stepping then
						stepping:Disconnect()
						stepping = nil
					end
					landed()
					return
				end
			end
			place(distance)
			-- the marker bumps as each card passes under it
			local under = math.floor(distance / pitch)
			if under ~= lastTile then
				lastTile = under
				markScale.Scale = 1.06
			else
				markScale.Scale = 1 + (markScale.Scale - 1) * 0.8
			end
		end)
	end
end

local function nextOne()
	local item = table.remove(queue, 1)
	if item == nil then
		showing = false
		return
	end
	showing = true
	play(item.reward, item.left, nextOne, nil, item.first)
end

function TownGiftRoll.play(reward: TownGiftRules.Reward, left: number, first: boolean?)
	table.insert(queue, { reward = reward, left = left, first = first == true })
	if not showing then
		nextOne()
	end
end

-- (UI gate) Draws one moment of the pop-up held still, for the gate's pictures: the roll a card and a half short of
-- the stop, the reveal, or the reveal with the odds list open.
function TownGiftRoll.pose(reward: TownGiftRules.Reward, left: number, pose: Pose, first: boolean?)
	TownGiftRoll.clear()
	showing = true
	play(reward, left, function() end, pose, first)
end

-- Takes away the pop-up showing and any waiting (the gate's close).
function TownGiftRoll.clear()
	table.clear(queue)
	if current then
		current:Destroy()
		current = nil
	end
	showing = false
end

return TownGiftRoll
