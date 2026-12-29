--!strict
-- CatPassXmas: the CatPass window's Christmas look (switch christmasEvent, issue 2177; Derek's style reference
-- ref-13-pass.png, used for style only). UI/CatPassWindow builds these pieces once, hidden, and turns them on while
-- the Winter Bells event runs (CatPassViewRules.festive):
--   * the window's band turns night blue and says Christmas Pass; the body becomes a red panel;
--   * a winter scene on top (bigger screens only): a night sky with the moon, snow hills, lit trees, a snowy roof and
--     presents, with the level in a big gold badge on the left, the days left in a pill and the next big reward in a
--     box on the right (a crown beside its level when it is on the paid row);
--   * the row labels become a green Free box with a gift and a gold paid box with a crown, so the rows read from
--     pictures alone;
--   * Claim all gets a red dot with how many rewards wait.
-- Looks only: the rewards, prices, odds and claims are CatPassRules' and the server's, and `apply(parts, false, ...)`
-- puts every piece back as it was.
--
--   CatPassXmas.build(window, labels, claimAll) -> Parts
--   CatPassXmas.apply(parts, on, look)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local CatPassKeepRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CatPassKeepRules"))
local CatPassViewRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CatPassViewRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local Window = require(script.Parent:WaitForChild("Window"))

local CatPassXmas = {}

-- (switch passShortWords, issue 3004: on an iPad in Studio "Next big reward" was cut to "rewar" at its box's edge) the
-- box is as wide as its words drawn at the text floor, with a phone's wider font (issue 2483) and the outline's room
local BIG_FLOOR = 19 -- design px: Kit's text floor, the least the words draw at
local BIG_SLACK = 1.2
local BIG_ROOM = 8 + 8 -- design px: the label's inset in the box and the ink outline's room past the letters
local BIG_MAX_MORE = 48 -- design px the box may grow past its own width, so the scene keeps its picture

local BADGE_WORD = 0.162 -- "Level" in the round badge, as a share of the scene's height: its outline keeps inside the rim

local BAND_TOP, BAND_BOTTOM = Color3.fromHex("2B3C8F"), Color3.fromHex("5468C9")
local PANEL = Color3.fromHex("B8323A")
local SKY_TOP, SKY_BOTTOM = Color3.fromHex("1F2A66"), Color3.fromHex("6C82D6")
local SNOW, SNOW_FAR = Color3.fromHex("FFFFFF"), Color3.fromHex("DCE6FF")
local BADGE_TOP, BADGE_BOTTOM = Color3.fromHex("FFE98F"), Color3.fromHex("F5A623")
local FREE_FILL, PAID_FILL = Color3.fromHex("7BE85A"), Color3.fromHex("FFD666")
local DOT = Color3.fromHex("E53935")

export type Look = {
	scene: number, -- design px tall; 0 hides the scene
	badgeWord: number,
	badgeNum: number,
	bigW: number,
	dot: number,
	tileH: number,
	labelText: number,
	level: number,
	days: string,
	big: CatPassViewRules.Big?,
	bigPicture: string, -- the next big reward's picture, or its kind's when it has none yet
	wardrobe: boolean, -- (passWear) the outfits and themes page shows: its rows are Pets and Spa
	waiting: number,
	freeLabel: Color3?, -- (passBright) the row labels keep their boxes and pictures outside the event, Free in this colour
}

type Label = {
	label: TextLabel,
	pic: Frame,
	word: TextLabel, -- the row's word under the picture; the label's own text hides while it shows
	edge: UIStroke,
	fill: Color3,
}

export type Parts = {
	band: Frame,
	bandTint: UIGradient?,
	bandPlain: ColorSequence?,
	title: TextLabel,
	plainTitle: string,
	body: Frame,
	bodyCorner: UICorner,
	scene: Frame,
	badge: Frame,
	badgeWord: TextLabel,
	badgeNum: TextLabel,
	daysPill: Frame,
	days: TextLabel,
	big: Frame,
	bigWord: TextLabel,
	bigPic: Frame,
	bigLevel: TextLabel,
	bigCrown: Frame,
	free: Label,
	paid: Label,
	dot: Frame,
	dotText: TextLabel,
}

-- (passSteady, issue 3762) Draws picture `name` in `parent` unless it already shows it: drawn again on every draw, a
-- picture was a new image each frame of the window's open and came in late (the Next big reward box stood empty).
local DRAWN = "PassIcon"
local function picture(name: string, parent: GuiObject)
	if
		LiveFlags.isOn(CatPassKeepRules.STEADY_FLAG)
		and parent:GetAttribute(DRAWN) == name
		and parent:FindFirstChild("Icon") ~= nil
	then
		return
	end
	parent:SetAttribute(DRAWN, name)
	Icons.draw(name, parent)
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function filled(name: string, parent: Instance, color: Color3): Frame
	local f = frame(name, parent)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	return f
end

local function tint(parent: Instance, top: Color3, bottom: Color3): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = parent
	return g
end

local function inkWords(name: string, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	Kit.minText(label)
	label.Parent = parent
	return label
end

-- A picture in the scene: `x` across the scene (its centre), `size` a share of the scene's height, standing on `y`.
local function prop(
	name: string,
	parent: Instance,
	icon: string,
	x: number,
	y: number,
	size: number
)
	local pic = frame(name, parent)
	pic.SizeConstraint = Enum.SizeConstraint.RelativeYY
	pic.AnchorPoint = Vector2.new(0.5, 1)
	pic.Position = UDim2.fromScale(x, y)
	pic.Size = UDim2.fromScale(size, size)
	Icons.draw(icon, pic)
end

-- A row of round snow drifts along the scene's bottom, their tops near `top` (a share of the scene's height).
local function snowDrifts(name: string, parent: Instance, color: Color3, top: number, count: number)
	local base = filled(name, parent, color)
	base.AnchorPoint = Vector2.new(0, 1)
	base.Position = UDim2.fromScale(0, 1)
	base.Size = UDim2.fromScale(1, 1 - top - 0.12)
	for index = 0, count do
		local size = if index % 2 == 0 then 0.7 else 0.52
		local drift = filled(`Drift{index}`, base, color)
		drift.SizeConstraint = Enum.SizeConstraint.RelativeYY
		drift.AnchorPoint = Vector2.new(0.5, 0)
		drift.Position = UDim2.fromScale(index / count, 0)
		drift.Size = UDim2.fromScale(size, size)
		Kit.corner(drift, UDim.new(0.5, 0))
	end
end

local function buildScene(body: Instance): (Frame, Frame)
	local scene = filled("Winter", body, Kit.WHITE)
	scene.LayoutOrder = 0
	scene.Visible = false
	scene.ClipsDescendants = true
	tint(scene, SKY_TOP, SKY_BOTTOM)
	Kit.corner(scene, UDim.new(0, 18))
	local rim = Kit.stroke(scene, 3)
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = Kit.INK
	local art = frame("Art", scene) -- the picture alone, under the badge, the days and the next reward
	art.Size = UDim2.fromScale(1, 1)
	for index, x in { 0.27, 0.41, 0.58, 0.69, 0.47, 0.63 } do
		local star = filled(`Star{index}`, art, SNOW)
		star.Position = UDim2.fromScale(x, 0.1 + (index % 3) * 0.12)
		star.Size = UDim2.fromOffset(4, 4)
		Kit.corner(star, UDim.new(0.5, 0))
	end
	prop("Moon", art, "Moon", 0.73, 0.42, 0.34)
	snowDrifts("SnowFar", art, SNOW_FAR, 0.6, 9)
	snowDrifts("SnowNear", art, SNOW, 0.74, 13)
	prop("TreeA", art, "BellsLitTree", 0.24, 0.86, 0.5)
	prop("TreeB", art, "BellsLitTree", 0.33, 0.8, 0.38)
	prop("House", art, "BellsSnowyRoof", 0.5, 0.92, 0.56)
	prop("TreeC", art, "BellsLitTree", 0.66, 0.78, 0.44)
	prop("Wreath", art, "BellsWreath", 0.75, 0.94, 0.3)
	prop("Gift", art, "Gift", 0.41, 0.98, 0.26)
	return scene, art
end

local function buildBadge(scene: Frame): (Frame, TextLabel, TextLabel)
	local badge = filled("LevelBadge", scene, Kit.WHITE)
	badge.SizeConstraint = Enum.SizeConstraint.RelativeYY
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 10, 0.5, 0)
	badge.Size = UDim2.fromScale(0.86, 0.86)
	badge.ZIndex = 2
	tint(badge, BADGE_TOP, BADGE_BOTTOM)
	Kit.corner(badge, UDim.new(0.5, 0))
	local edge = Kit.stroke(badge, 4)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.WHITE
	local word = Kit.outlined("Word", badge)
	word.AnchorPoint = Vector2.new(0.5, 0)
	-- (issue 3028) 0.15 down, not 0.12: at 0.12 the round badge was 0.8 px too narrow for "Level" and its outline on an
	-- iPad mini (UI gate pillfit); the number below sits from 0.41 down, so the two still keep apart
	word.Position = UDim2.fromScale(0.5, 0.15)
	word.ZIndex = 3
	word.Text = "Level"
	-- (issue 4718) no text floor here: the floor is in screen px, so in a window drawn smaller than the screen's scale (a
	-- laptop, an iPad mini) it held the word at its size while the badge shrank, and "Level" crossed the rim. `apply` sizes
	-- it to the badge instead, as large as the floor drew it in a badge at full size
	local floor = word:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint?
	if floor then
		floor.MinTextSize = 1
	end
	local number = Kit.outlined("Number", badge)
	number.AnchorPoint = Vector2.new(0.5, 0.5)
	number.Position = UDim2.fromScale(0.5, 0.6)
	number.ZIndex = 3
	return badge, word, number
end

local function buildDays(scene: Frame): (Frame, TextLabel)
	local pill = filled("DaysPill", scene, Kit.CREAM)
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.new(0.5, 0, 0, 8)
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.Size = UDim2.fromOffset(0, 34)
	pill.ZIndex = 2
	Kit.corner(pill, UDim.new(0.5, 0))
	local edge = Kit.stroke(pill, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.INK
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 6)
	row.Parent = pill
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 12)
	pad.Parent = pill
	local calendar = frame("Calendar", pill)
	calendar.LayoutOrder = 1
	calendar.Size = UDim2.fromOffset(26, 26)
	calendar.ZIndex = 3
	Icons.draw("Calendar", calendar)
	local days = inkWords("Days", pill)
	days.LayoutOrder = 2
	days.AutomaticSize = Enum.AutomaticSize.X
	days.Size = UDim2.fromOffset(0, 30)
	days.TextSize = 19
	days.ZIndex = 3
	return pill, days
end

local function buildBig(scene: Frame): (Frame, TextLabel, Frame, TextLabel, Frame)
	local box = filled("NextBig", scene, Kit.CREAM)
	box.AnchorPoint = Vector2.new(1, 0.5)
	box.Position = UDim2.new(1, -10, 0.5, 0)
	box.ZIndex = 2
	Kit.corner(box, UDim.new(0, 14))
	local edge = Kit.stroke(box, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.GOLD_INK
	local word = inkWords("Word", box)
	word.AnchorPoint = Vector2.new(0.5, 0)
	word.Position = UDim2.new(0.5, 0, 0, 2)
	word.Size = UDim2.new(1, -8, 0, 20)
	word.TextSize = 14
	word.ZIndex = 3
	word.Text = CatPassViewRules.NEXT_BIG
	local pic = frame("Pic", box)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.ZIndex = 3
	local level = inkWords("Level", box)
	level.AnchorPoint = Vector2.new(0.5, 1)
	level.Position = UDim2.new(0.5, 0, 1, -3)
	level.Size = UDim2.new(1, -8, 0, 22)
	level.TextSize = 17
	level.ZIndex = 3
	local crown = frame("Crown", box)
	crown.AnchorPoint = Vector2.new(1, 0)
	crown.Position = UDim2.new(1, 6, 0, -8)
	crown.Size = UDim2.fromOffset(30, 30)
	crown.ZIndex = 4
	Icons.draw("Crown", crown)
	return box, word, pic, level, crown
end

local function buildLabel(label: TextLabel, icon: string, fill: Color3): Label
	local pic = frame("LabelPic", label)
	pic.AnchorPoint = Vector2.new(0.5, 0)
	pic.Visible = false
	Icons.draw(icon, pic)
	Kit.corner(label, UDim.new(0, 14))
	local edge = Kit.stroke(label, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.INK
	edge.Enabled = false
	local word = inkWords("LabelWord", label)
	word.AnchorPoint = Vector2.new(0.5, 1)
	word.Position = UDim2.new(0.5, 0, 1, -4)
	word.Visible = false
	return { label = label, pic = pic, word = word, edge = edge, fill = fill }
end

local function buildDot(claimAll: TextButton): (Frame, TextLabel)
	local dot = filled("Count", claimAll, DOT)
	dot.AnchorPoint = Vector2.new(1, 0.5)
	dot.Position = UDim2.new(1, -8, 0.5, 0)
	dot.Visible = false
	dot.ZIndex = 2
	Kit.corner(dot, UDim.new(0.5, 0))
	local edge = Kit.stroke(dot, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.WHITE
	local number = Kit.outlined("Number", dot)
	number.AnchorPoint = Vector2.new(0.5, 0.5)
	number.Position = UDim2.fromScale(0.5, 0.5)
	number.ZIndex = 3
	return dot, number
end

function CatPassXmas.build(
	window: Window.Window,
	labels: { free: TextLabel, paid: TextLabel },
	claimAll: TextButton
): Parts
	local scene = buildScene(window.body)
	local badge, badgeWord, badgeNum = buildBadge(scene)
	local daysPill, days = buildDays(scene)
	local big, bigWord, bigPic, bigLevel, bigCrown = buildBig(scene)
	local dot, dotText = buildDot(claimAll)
	local bodyCorner = Instance.new("UICorner")
	bodyCorner.CornerRadius = UDim.new(0, 22)
	local bandTint = window.band:FindFirstChildOfClass("UIGradient") :: UIGradient?
	return {
		band = window.band,
		bandTint = bandTint,
		bandPlain = if bandTint then bandTint.Color else nil,
		title = window.title,
		plainTitle = window.title.Text,
		body = window.body,
		bodyCorner = bodyCorner,
		scene = scene,
		badge = badge,
		badgeWord = badgeWord,
		badgeNum = badgeNum,
		daysPill = daysPill,
		days = days,
		big = big,
		bigWord = bigWord,
		bigPic = bigPic,
		bigLevel = bigLevel,
		bigCrown = bigCrown,
		free = buildLabel(labels.free, "Gift", FREE_FILL),
		paid = buildLabel(labels.paid, "Crown", PAID_FILL),
		dot = dot,
		dotText = dotText,
	}
end

local function drawLabel(part: Label, on: boolean, icon: string, tileH: number, text: number)
	local label = part.label
	label.BackgroundTransparency = if on then 0 else 1
	label.BackgroundColor3 = part.fill
	part.edge.Enabled = on
	part.pic.Visible = on
	label.TextTransparency = if on then 1 else 0
	part.word.Visible = on
	-- the picture on top fills what the words leave of the box; the words sit under it
	if on then
		local size = math.max(math.min(48, tileH - text - 26), 22)
		local room = tileH - 8 - size
		part.pic.Position = UDim2.new(0.5, 0, 0, 8)
		part.pic.Size = UDim2.fromOffset(size, size)
		part.word.Size = UDim2.new(1, -4, 0, room - 4)
		part.word.TextSize = text
		part.word.Text = label.Text
		picture(icon, part.pic)
	end
end

function CatPassXmas.apply(parts: Parts, on: boolean, look: Look)
	local tintBand = parts.bandTint
	if tintBand then
		tintBand.Color = if on
			then ColorSequence.new(BAND_TOP, BAND_BOTTOM)
			else parts.bandPlain or tintBand.Color
	end
	parts.title.Text = if on then CatPassViewRules.EVENT_TITLE else parts.plainTitle
	parts.body.BackgroundTransparency = if on then 0 else 1
	parts.body.BackgroundColor3 = PANEL
	parts.bodyCorner.Parent = if on then parts.body else nil

	local labels = on or look.freeLabel ~= nil
	parts.free.fill = look.freeLabel or FREE_FILL
	drawLabel(
		parts.free,
		labels,
		if look.wardrobe then "Pets" else "Gift",
		look.tileH,
		look.labelText
	)
	drawLabel(
		parts.paid,
		labels,
		if look.wardrobe then "Build" else "Crown",
		look.tileH,
		look.labelText
	)

	-- a round dot for one digit and a pill for "9+", the words well inside the round ends
	local count = CatPassViewRules.countText(look.waiting)
	parts.dot.Visible = on and look.waiting > 0
	parts.dot.Size =
		UDim2.fromOffset(look.dot + (#count - 1) * math.floor(look.dot * 0.6), look.dot)
	-- (textSizeFit, issue 2982) the count keeps its size at a bigger Roblox text size: the dot is sized for it
	parts.dotText.TextSize = Kit.keepText(math.max(math.floor(look.dot * 0.5), 14))
	Kit.keepSmall(parts.dotText, math.max(math.floor(look.dot * 0.5), 14)) -- (bigTextTrue, issue 4512)
	parts.dotText.Text = count

	local showScene = on and look.scene > 0
	parts.scene.Visible = showScene
	if not showScene then
		return
	end
	parts.scene.Size = UDim2.new(1, 0, 0, look.scene)
	-- (bigTextRows, issue 4459) Roblox's bigger text grew the number over "Level" in the round badge, which does not
	-- grow: both draw at the size they have for everyone else
	local kept = LiveFlags.isOn("bigTextRows")
	local word = math.min(look.badgeWord, look.scene * BADGE_WORD)
	parts.badgeWord.TextSize = if kept then Kit.keepText(word) else word
	parts.badgeNum.TextSize = if kept then Kit.keepText(look.badgeNum) else look.badgeNum
	parts.badgeNum.Text = tostring(look.level)
	parts.days.Text = look.days
	local big = look.big
	parts.big.Visible = big ~= nil and not look.wardrobe
	local bigW = look.bigW
	if LiveFlags.isOn(CatPassViewRules.SHORT_WORDS_FLAG) then
		local size = math.max(parts.bigWord.TextSize, BIG_FLOOR)
		local words = TextService:GetTextSize(
			CatPassViewRules.NEXT_BIG,
			size,
			Kit.FONT,
			Vector2.new(4000, 200)
		).X
		bigW =
			math.clamp(math.ceil(words * BIG_SLACK) + BIG_ROOM, look.bigW, look.bigW + BIG_MAX_MORE)
	end
	parts.big.Size = UDim2.fromOffset(bigW, look.scene - 16)
	if big then
		local pic = math.max(look.scene - 16 - 20 - 22 - 6, 24)
		parts.bigPic.Size = UDim2.fromOffset(pic, pic)
		picture(look.bigPicture, parts.bigPic)
		parts.bigLevel.Text = `Level {big.level}`
		parts.bigCrown.Visible = big.paid
		if SmallFit.on() then
			-- (smallFit, issue 3888) at the picture's left, clear of the words: it hid the end of "Next big reward"
			parts.bigCrown.AnchorPoint = Vector2.new(0, 0.5)
			parts.bigCrown.Position = UDim2.new(0, 8, 0.5, 0)
		end
		parts.big:SetAttribute(
			"Says",
			`{CatPassViewRules.NEXT_BIG}: {big.cell.says}, level {big.level}`
		)
	end
end

return CatPassXmas
