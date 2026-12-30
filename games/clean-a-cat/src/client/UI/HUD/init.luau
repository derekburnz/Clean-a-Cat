--!strict
-- HUD: the game's heads-up display, built from Design-Agent's draft screens (assets/clean-a-cat/ui/screens/hud.html
-- and wash.html, drafts, not a locked design). Issue #210. Behind the live switch gameHud, off by default: while it
-- is off nothing here shows and the starter HUD is unchanged.
--
--   HUD.build(root)      makes the pieces once, inside the starter HUD's root (so the #209 TV inset applies)
--   HUD.setCoins(n)      the coin counter, top right: the save's coins as the server mirrored them
--   HUD.coinSpot()       the coin pill's coin in real px while the pill shows, else nil (Effects/ClaimCoins, #3770)
--   HUD.setCoinBump(k, n) the coin pill's bump (its own scale times k) and the number it shows while counting up, or
--                        nil for the coins (Effects/CoinBump, switch coinBump, issue 826); the friend tag stays still
--   HUD.setStage(stage)  the wash step bar (top centre) and tool tray (bottom centre) for a ScrubController stage;
--                        nil, "waiting" or "done" hides them
--   HUD.setPlan(later)   which later steps ("bath", "claws"; #267) this cat's wash takes: only those join the bar;
--                        SudsRules.NO_BOWS in it leaves the bows out (the opening's kitten, #285)
--   HUD.letGo()          the last step is not held for a moment once its stage ends (a watched player's wash, #4754)
--   HUD.setTip(tip)      the tutorial's tip line in the step bar's place (HUD/TipLine, switch tutorialTip), or nil;
--                        HUD.tipShown() is it while it shows, HUD.onTipChanged(fn) when it shows, hides or resizes
--   HUD.setMeter(f, step) the bar that fills while the player works an area step (HUD/WashMeter; ScrubController's
--                        meter, switch washMeter): f from 0 to 1, nil hides it; it sits under the step line or tip pill
--   HUD.listShown()      true while the tick list of this cat's steps shows (HUD/StepList, switch washChecklist), in
--                        the pips' place; HUD.onListChanged(fn) when that flips (the button row steps aside for it)
--
-- The look follows the screens' README: numbers and status are white words with an ink outline and no box, Fredoka
-- One only, and every piece is laid out in design pixels on a 1280 x 720 canvas and scaled like Scale.luau:
-- clamp(min(w / 1280, h / 720), 0.75, 1.3). A screen shorter than 560 design pixels (a phone held sideways) gets the
-- compact sizes. The tray only shows the tool each step uses; it is not pressable yet. UI never fires remotes.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FriendViewRules = require(Shared:WaitForChild("FriendViewRules"))
local KidWordsRules = require(Shared:WaitForChild("KidWordsRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local StepWords = require(Shared:WaitForChild("StepWords"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))
local ToolRow = require(script:WaitForChild("ToolRow"))
local Wallet = require(Shared:WaitForChild("Wallet"))
local WashDraft = require(Shared:WaitForChild("WashDraft"))

local BellPill = require(script:WaitForChild("BellPill"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script:WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PhoneSteps = require(script:WaitForChild("PhoneSteps"))
local QuestTracker = require(script:WaitForChild("QuestTracker"))
local StepList = require(script:WaitForChild("StepList"))
local TextInk = require(script.Parent:WaitForChild("TextInk"))
local TextRoom = require(script.Parent:WaitForChild("TextRoom"))
local TipLine = require(script:WaitForChild("TipLine"))
local WashMeter = require(script:WaitForChild("WashMeter"))

local HUD = {}

HUD.FLAG = "gameHud"
-- With this switch on the tool tray does not show: each step already takes its own tool, so a row of tools read as a
-- menu to pick from (Derek's dev test, 2026-11-24: "should be more like animal salon where it just auto changes to
-- proper tool no need for a selector menu"). The top line says the step and the tick list shows the rest; on a short
-- screen, with no tick list, the step pips come back to show the progress the tray's ticks showed.
HUD.AUTO_TOOL_FLAG = "autoTool"
-- (switch bowClear, issue 1958) the step list's card stands down for the bow step, whose bow and outline are drawn
-- on the cat where the card sits
HUD.BOW_CLEAR_FLAG = "bowClear"
-- Switch hudPolish (issue 2310, Derek's phone test 2026-12-08): on a short screen a smaller coin pill, and the friend
-- chip as a picture and "+10%" left of the pill (FriendViewRules.shortText). Fields, not locals: this module is near
-- Luau's limit of top-level locals.
HUD.POLISH_FLAG = "hudPolish"
-- Switch topRightClear (issue 2533, Derek on dev 2026-12-09: "still ui overlap problems in the top right corner"):
-- the coin pill stays clear of the top bar row's icons, and the friend chip is a white chip tucked under the pill's
-- left end instead of loose words beside it.
HUD.CLEAR_FLAG = "topRightClear"
local BAR_CLEAR = 6 -- real px between the top bar row's bottom and the coin pill
local CHIP_TUCK = 10 -- design px the friend chip runs under the coin pill's left end (inside its 12 px pad)
HUD.POLISH_COIN = table.freeze({ icon = 36, text = 30 }) -- design px on a short screen (was 48 and 40)
-- Switch hudDeclutter (issue 2713, Derek on dev 2026-12-10: "the friend bonus is big also and don't need text"): with
-- hudPolish and hudQuick on, the friend bonus is the friends picture alone in a small dark circle, the look of the top
-- bar's round icons, left of the coin pill; no "+20%" words (the invite tap keeps them as its spoken hint).
HUD.DECLUTTER = table.freeze({
	flag = "hudDeclutter",
	size = 40, -- design px: the circle
	pic = 30, -- design px: the friends picture in it
	fill = Color3.fromRGB(18, 18, 21), -- as Roblox's own top bar buttons and the round icon row
	see = 0.3,
})
-- Switch coinsBare (issue 4756, Derek 2026-12-27: "remove the white border bubble around coins its just not needed and
-- ads more bloat to screen"): no pill, the coin and its outlined number alone. The number's ink ends where the pill's
-- rim did, on the goal card's right edge, and the coin starts the row (BoostSpot stands beside it).
HUD.BARE_FLAG = "coinsBare"
-- (switch noStepCount, issue 2595, Derek 2026-12-09: "just use the chart on the left side checklist and nothing else
-- and remove all the step bubbles/step # of # out of the game") The wash's top line goes while the left checklist
-- shows. Where it has no checklist (a short screen, the bow step) the top line keeps only the step's words: no
-- "Step 2 of 5" and no numbered circles.
HUD.QUIET_FLAG = "noStepCount"
local BOW_CLEAR_FLAG = HUD.BOW_CLEAR_FLAG
local BOW_STAGE = "fluffed" -- the bow step's stage (HUD.STEPS)

local FONT = Kit.FONT
local WHITE = Kit.WHITE
local GOLD_TEXT = Kit.GOLD_TEXT
local EDGE = 22 -- design pixels from the root's edge (the screens' right margin)
-- (kidWords, issue 3146) the step's tool picture at the left of the step line: its side as a share of the line's text
-- size, and the gap to the word
local LINE_ICON = 1.35
local LINE_ICON_GAP = 8
local lineDrawn: string? = nil -- the picture the line's icon shows now
-- (stepLineRow, issue 3226; Derek 2026-12-15: "the text like foam/scrub looks like it has overlapping text on top")
-- the picture and the word stand side by side in a row, and the word's label carries no padding. The padding kidWords
-- put on the label for the picture's room is the one thing that sets the step words apart from every other outlined
-- word on the HUD, and the letter-hole plugs (UI/TextInkPlugs) are copies of the words drawn inside that label.
local LINE_ROW_FLAG = "stepLineRow"
local LIST_STAYS_FLAG = "listStays"
local LINE_ROW = "StepRow" -- the row the step's label stands in
local LINE_ROW_ICON = "RowIcon" -- the picture's place in that row
local AWAY_GAP = 6 -- design px between the away line and the goal card under it (awayLineClear, issue 3071)
local FRIEND_TEXT = 19 -- design px: the friend chip under the coins (issue 520)
-- With hudTidy (issue 738, Derek: the coins looked like they hover) the coins sit on a solid cream pill.
local TIDY_FLAG = "hudTidy"
local PILL_PAD = Vector2.new(18, 4) -- design px inside the pill: right and left (the coin sits near the edge), top
local COIN_OUTLINE = 3 -- design px: the coin number's own outline (Kit.outlined)
local PILL_LIFT = 12 -- design px the pill and the friend tag sit higher than the bare coins (Derek, 2026-11-26)

-- One wash step per stage the player acts in, in order (ScrubController and SpaRules). A `later` step (#267) shows
-- only for a cat whose wash takes it (setPlan).
type Step = { stage: string, icon: string, say: string, later: boolean? }

-- A step's words now: the Bubble Bath reads "Foam up the cat" with switch foamStep (WashDraft.bathSay, issue 888), and
-- the bow step "Drag a bow onto the cat" with bowDrag (issue 889).
local function sayOf(step: Step): string
	-- (kidWords, issue 3146) one short word beside the step's picture, here and on the tick list
	local kid = if LiveFlags.isOn(KidWordsRules.FLAG) then KidWordsRules.WORD[step.stage] else nil
	if kid then
		return kid
	elseif step.stage == "bath" then
		return WashDraft.bathSay(LiveFlags.isOn).bath
	end
	-- (deviceWords, issue 3265) Drag reads Move on a controller; required here, the file is near its 200 locals
	local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
	if
		step.stage == "fluffed"
		and LiveFlags.isOn("bowGuide")
		and not LiveFlags.isOn("calmTips") -- there is no outline then
	then
		return DeviceWords.say("Drag the bow to the yellow outline") -- Spa/BowGuide.SAY (issue 1243)
	elseif step.stage == "fluffed" and LiveFlags.isOn("bowDrag") then
		return DeviceWords.say("Drag a bow onto the cat")
	end
	return DeviceWords.say(step.say)
end
-- A step's picture now: the Bubble Bath shows the soap bar while Foam up is its own step (switch foamSplit, issue
-- 2074; WashDraft.bathIcon).
local function iconOf(step: Step, meterStep: string?): string
	if step.stage == "bath" then
		-- (shampooOn, issue 5159) required here, the file is near its 200 locals
		local ShampooOnRules = require(Shared:WaitForChild("ShampooOnRules"))
		return WashDraft.bathIcon(
			LiveFlags.isOn,
			ShampooOnRules.wears(game:GetService("Players").LocalPlayer)
		)
	end
	-- (dryIcon, issue 3706) the step drying the cat shows the dryer, as its word says Dry!
	if meterStep ~= nil and LiveFlags.isOn(KidWordsRules.DRY_ICON_FLAG) then
		return KidWordsRules.icon(step.icon, meterStep)
	end
	return step.icon
end
HUD.STEPS = {
	{ stage = "dirty", icon = "Sponge", say = "Scrub the mud" },
	{ stage = "clean", icon = "Brush", say = "Brush the fur" },
	{ stage = "bath", icon = "Smell", say = WashDraft.SAY.bath, later = true },
	{ stage = "claws", icon = "Claws", say = WashDraft.SAY.claws, later = true },
	{ stage = "fluffed", icon = "Bow", say = "Pick a bow" },
	-- (rareSteps, issue 1721) the perfume, for Epic, Legendary and special cats only (LaterStepRules.PERFUME)
	{ stage = "perfume", icon = "Perfume", say = "Spritz the perfume", later = true },
	{ stage = "styled", icon = "Camera", say = "Take the photo" },
} :: { Step }

-- Sizes in design pixels: full, then compact for a short screen.
local SIZES = {
	full = {
		coinIcon = 48,
		coinText = 46,
		stepText = 30,
		pip = 30,
		slot = 76,
		slotIcon = 52,
		lift = 10,
	},
	short = {
		coinIcon = 48,
		coinText = 40,
		stepText = 26,
		pip = 26,
		slot = 68,
		slotIcon = 52,
		lift = 8,
	},
}
type Sizes = typeof(SIZES.full)

type Pieces = {
	coins: Frame,
	coinEdge: UIStroke,
	coinPad: UIPadding,
	friends: Frame,
	friendText: TextLabel,
	friendCoin: Frame,
	friendHelpers: Frame,
	friendFace: Frame, -- (inviteChip) the friends picture in front of the words
	friendTap: TextButton, -- (inviteChip) the chip's tap area
	friendChip: Frame,
	friendEdge: UIStroke,
	coinIcon: Frame,
	coinText: TextLabel,
	steps: Frame,
	stepText: TextLabel,
	lineIcon: Frame, -- (kidWords) the step's tool picture at the left of the line
	linePad: UIPadding,
	pipRow: Frame,
	pips: { Frame },
	ticks: { TextLabel },
	tray: Frame,
	slots: { Frame },
	slotTicks: { TextLabel },
	faces: { Frame },
	iconBoxes: { Frame },
	faded: { boolean },
	scales: { UIScale },
	coinsScale: UIScale,
}

local pieces: Pieces? = nil
local coins = 0
local coinBump = 1 -- the pill's bump (issue 826), 1 when still
local coinShown: number? = nil -- the number shown while it counts up, nil for `coins`
local focus = false -- the wash screen (issue 856, switch washScreen): the coin pill and friend tag step away
-- (switch coinBand, issue 1464) an open window's X needs their spot on a short phone: they step away and the
-- window's band shows the coins (Window). `home`: which of the two has a place at the top right right now.
local away = false
local home = { coins = false, friends = false }
local friendsHere: unknown = nil -- the Player attribute FriendsHere (switch friendBonus, issue 520)
-- (switch inviteChip, issue 1776) whether the chip is the invite button now (InviteController decides), and who hears
-- its tap
local invite = { on = false, fn = nil :: (() -> ())? }
-- (switch awayCoins, issue 1568) "+1,240 while away": on join it has the friend tag's place under the coin pill, in
-- green, until HudController takes it away; `awaySeen` is its fade, 0 shown to 1 gone
local awayLine: string? = nil
local awaySeen = 0
local awayHelpers = false -- (helperAway, issue 2785) the helpers' picture leads the line: they earned part of it
local stage: string? = nil
local plan: { string } = {} -- the later steps this wash takes
local listWas = false
local meterFraction: number? = nil
local meterStep: string? = nil
local root: Frame? = nil
local listListeners: { () -> () } = {}
local washWas = false -- a wash under way when last drawn (the side buttons step aside for it, issue 625)
-- Between two steps the stage passes through a moment with no shown step. The wash's look holds through it for up
-- to GAP_HOLD seconds, so the side buttons never pop in over the step line and the meter never jumps (issue 698).
local GAP_HOLD = 1.2
-- (stepPlanWait, #1229) a new wash's first stage reaches the HUD before its plan: the step line waits for the plan,
-- at most PLAN_WAIT seconds, so it never shows the last wash's count for a frame
local PLAN_WAIT_FLAG = "stepPlanWait"
local PLAN_WAIT = 0.5
local planWait = false
local heldStep: number? = nil
local heldUntil = 0
local holdCheck = false

-- The steps this wash shows, as indexes into HUD.STEPS, in order.
local function shownSteps(): { number }
	local out: { number } = {}
	local noBows = table.find(plan, SudsRules.NO_BOWS) ~= nil
	-- (stepOrder, issue 1721) the wash says when its bath and claws come before the brush, and the bar draws that
	-- order; required here, not at the top, where this file is close to Luau's 200 locals
	local LaterStepRules = require(Shared:WaitForChild("LaterStepRules"))
	local stages: { string } = {}
	for _, step in HUD.STEPS do
		table.insert(stages, step.stage)
	end
	local brushLast = table.find(plan, LaterStepRules.BRUSH_LAST) ~= nil
	-- (sprayFirst, issue 3905) the perfume just before the bow, when the wash says so
	local SprayFirstRules = require(Shared:WaitForChild("SprayFirstRules"))
	local order = SprayFirstRules.order(
		LaterStepRules.barOrder(stages, brushLast),
		stages,
		table.find(plan, SprayFirstRules.PLAN) ~= nil
	)
	for _, index in order do
		local step = HUD.STEPS[index]
		if step.stage == "fluffed" and noBows then
			continue
		end
		if not step.later or table.find(plan, step.stage) ~= nil then
			table.insert(out, index)
		end
	end
	return out
end

-- Where `name` falls among the shown steps (1 = first shown), or nil.
local function stepIndex(name: string?, shown: { number }): number?
	for place, index in shown do
		if HUD.STEPS[index].stage == name then
			return place
		end
	end
	return nil
end

local corner = Kit.corner
local stroke = Kit.stroke
local outlined = Kit.outlined

local function holder(
	name: string,
	parent: Instance,
	anchor: Vector2,
	position: UDim2
): (Frame, UIScale)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = anchor
	frame.Position = position
	frame.AutomaticSize = Enum.AutomaticSize.XY
	frame.Size = UDim2.fromOffset(0, 0)
	frame.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = frame
	frame.Parent = parent
	return frame, scale
end

local function list(parent: Instance, horizontal: boolean, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

local screenScale = Kit.screenScale

-- The step line's row (stepLineRow): a see-through holder the size of its content, with the picture's place (hidden
-- until the switch is on) in front of the step's label. Returns the label.
local function stepLine(steps: Frame): TextLabel
	local row = Instance.new("Frame")
	row.Name = LINE_ROW
	row.BackgroundTransparency = 1
	row.AutomaticSize = Enum.AutomaticSize.XY
	row.Size = UDim2.fromOffset(0, 0)
	row.LayoutOrder = 1
	row.Parent = steps
	list(row, true, 0)
	local icon = Instance.new("Frame")
	icon.Name = LINE_ROW_ICON
	icon.BackgroundTransparency = 1
	icon.LayoutOrder = 1
	icon.Visible = false
	icon.Parent = row
	local stepText = outlined("Step", row)
	stepText.LayoutOrder = 2
	return stepText
end

-- (stepLineRow) Shows `name`'s picture `side` px across in the row's own place, or hides that place (nil).
local function stepRowIcon(stepText: TextLabel, name: string?, side: number, redraw: boolean)
	local row = stepText.Parent
	local found = if row then row:FindFirstChild(LINE_ROW_ICON) else nil
	local lined = if row then row:FindFirstChildOfClass("UIListLayout") else nil
	if not (found and found:IsA("Frame") and lined) then
		return
	end
	local icon = found :: Frame
	local layout = lined :: UIListLayout
	icon.Visible = name ~= nil
	icon.Size = UDim2.fromOffset(side, side)
	layout.Padding = UDim.new(0, if name then LINE_ICON_GAP else 0)
	if name and (redraw or icon:FindFirstChild("Icon") == nil) then
		Icons.draw(name, icon)
	end
end

local function on(): boolean
	return LiveFlags.isOn(HUD.FLAG)
end

-- True while the game HUD is switched on; other starter pieces (the Menu) lay out around it.
HUD.active = on

-- Calls fn() when the HUD's switch flips.
function HUD.onActiveChanged(fn: () -> ())
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HUD.FLAG):Connect(fn)
end

-- A child's Position starts inside the root's UIPadding (54 px at the top of a 1080p TV, issue 3830), and a measured
-- screen position does not: take this off it, or the piece stands that far too low (issue 4996).
local function topPad(r: GuiObject): number
	local pad = r:FindFirstChildOfClass("UIPadding")
	return if pad then pad.PaddingTop.Offset + pad.PaddingTop.Scale * r.AbsoluteSize.Y else 0
end

-- The wash meter starts under whichever line shows at the top centre: the tutorial's pill, else the step line.
local function placeMeter()
	local p, r = pieces, root
	if p == nil or r == nil then
		return
	end
	local above: GuiObject? = TipLine.shown()
	if above == nil and p.steps.Visible then
		above = p.steps
	end
	local from = r.AbsolutePosition.Y + topPad(r)
	local top = if above then above.AbsolutePosition.Y + above.AbsoluteSize.Y - from else 6
	-- (meterClear, issue 4445) on the smallest phone with Roblox's largest text a long coin count reached the bar
	local clear: number? = nil
	if p.coins.Visible and LiveFlags.isOn(WashMeter.CLEAR_FLAG) then
		if top < p.coins.AbsolutePosition.Y + p.coins.AbsoluteSize.Y - from then
			clear = p.coins.AbsolutePosition.X - (r.AbsolutePosition.X + r.AbsoluteSize.X / 2)
		end
	end
	WashMeter.place(top, clear)
end

-- (phoneSteps, issue 2383) the step line in Roblox's top bar row on a phone when it fits, else 6 px under it
local function placeSteps()
	local p, r = pieces, root
	if p == nil or r == nil then
		return
	end
	local scale, short = screenScale()
	local at = UDim2.new(0.5, 0, 0, PhoneSteps.lift(p.steps, r, scale, short) or 6)
	if p.steps.Position ~= at then
		p.steps.Position = at
	end
end

-- Sizes, scale and what shows, from the current coins, stage and screen.
local function redraw()
	local p = pieces
	if p == nil then
		return
	end
	local scale, short = screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	for _, uiScale in p.scales do
		uiScale.Scale = scale
	end
	p.coinsScale.Scale = scale * coinBump

	home.coins = on() and not focus
	p.coins.Visible = home.coins and not away
	local pill = LiveFlags.isOn(TIDY_FLAG)
	local lift = if pill then PILL_LIFT * scale else 0
	if LiveFlags.isOn(HUD.CLEAR_FLAG) and LiveFlags.isOn("hudQuick") then
		-- (topRightClear, issue 2533: on a 1920 x 1080 screen the lift, 12 design px times the 1.3 scale, put the
		-- pill's top on the Quests, Daily and gear icons in Roblox's top bar row) never higher than BAR_CLEAR under
		-- that row's bottom; AbsolutePosition counts from under the top inset
		local holder = root
		local rootTop = (if holder then holder.AbsolutePosition.Y else 0)
			+ GuiService:GetGuiInset().Y
		local ok, bar = pcall(function()
			return GuiService.TopbarInset
		end)
		local barBottom = if ok and typeof(bar) == "Rect" and bar.Height > 0 then bar.Max.Y else 58
		lift = math.min(lift, math.max(0, rootTop + 8 - (barBottom + BAR_CLEAR)))
	end
	p.coins.Position = UDim2.new(1, -EDGE, 0, 8 - lift)
	local bare = pill and LiveFlags.isOn(HUD.BARE_FLAG)
	p.coins.BackgroundTransparency = if pill and not bare then 0 else 1
	p.coinEdge.Enabled = pill and not bare
	-- (hudPolish, issue 2310) a smaller coin pill on a phone: Derek, "I don't even think you need as big of text"
	local polish = LiveFlags.isOn(HUD.POLISH_FLAG)
	local slim = polish and short
	p.coinIcon.Size = if slim
		then UDim2.fromOffset(HUD.POLISH_COIN.icon, HUD.POLISH_COIN.icon)
		else UDim2.fromOffset(s.coinIcon, s.coinIcon)
	local coinSize = if slim then HUD.POLISH_COIN.text else s.coinText
	local held = TextRoom.holds(p.coinText)
	p.coinText:SetAttribute(TextRoom.KEPT, if held then true else nil)
	if held then
		-- (bigTextTrue) its outline does not grow either; at once, not when TextRoom looks: the 2x coins offer stands
		-- beside the pill at the width it has now
		coinSize = Kit.keepText(coinSize)
	end
	p.coinText.TextSize = coinSize
	-- (textInk, issue 2313) the number's outline grows with it and inks its holes (a 9 on the cream pill read as a
	-- blob, Derek 2026-12-09): the pill grows by the outline's extra, so it stays inside the pill's rim
	local inkRoom = if pill
		then math.max(0, TextInk.edge(coinSize, COIN_OUTLINE) - COIN_OUTLINE)
		else 0
	p.coinPad.PaddingLeft = UDim.new(0, if pill and not bare then PILL_PAD.Y else 0)
	-- (coinsBare) the pill's rim was drawn 4 px outside it: the ink ends on that line. Top and bottom keep the pill's
	-- room, so the coin stays at its height and nothing under it moves
	p.coinPad.PaddingRight = UDim.new(
		0,
		if bare
			then math.max(0, inkRoom + COIN_OUTLINE - p.coinEdge.Thickness)
			elseif pill then PILL_PAD.X + inkRoom
			else 0
	)
	p.coinPad.PaddingTop = UDim.new(0, if pill then PILL_PAD.Y + inkRoom else 0)
	p.coinPad.PaddingBottom = UDim.new(0, if pill then PILL_PAD.Y + inkRoom else 0)
	p.coinText.Text = Wallet.format(coinShown or coins)
	BellPill.fit(s.coinIcon, scale) -- (christmasEvent) the bells inside the pill
	-- the friend chip under the coins: friends in the server and their bonus, nothing with none
	-- (awayCoins) for its ten seconds the join's "+N while away" is what the tag says; the friends come back after
	-- (inviteTop, issue 3290) while the invite stands in the top bar's round row the chip is not a second way in: it
	-- shows neither the invite nor the friends (required here: this module is near Luau's limit of top-level locals)
	-- (awayTop, issue 3490; Derek 2026-12-17: "don't put it on top of the money just put it top middle of screen") the
	-- line has its own pill at the top middle (HUD/AwayTop), and the chip by the coins stays the chip
	local chipAway: string? = if LiveFlags.isOn("awayTop") then nil else awayLine
	-- (oneInvite, issue 3872) and never beside the coins while the row is its place, whether its button shows yet or not:
	-- the first-wash calm hides the row's button without a redraw here when it lifts, so the chip stayed
	local inviteTop = require(script:WaitForChild("InviteTop"))
	local up = inviteTop.only() or (invite.on and inviteTop.stands())
	local inviting = invite.on and chipAway == nil and not up
	local friendText = chipAway
		or (
			if up
				then nil
				elseif polish then FriendViewRules.shortText(friendsHere, inviting)
				elseif inviting then FriendViewRules.inviteText(friendsHere)
				else FriendViewRules.chipText(friendsHere)
		)
	local fade = if chipAway then awaySeen else 0
	home.friends = on() and friendText ~= nil and not focus
	p.friends.Visible = home.friends and not away
	p.friendText.Text = friendText or ""
	p.friendText.TextSize = FRIEND_TEXT
	-- (hudPolish) no white chip behind the picture and "+10%": white words with an ink outline, as the coins.
	-- Each property is set once, to its final value: redraw runs often, and a value set and then set again in the same
	-- call flickers between the two (the UI gate's jitter at phonecomfort on main, 2026-12-08).
	-- (topRightClear, issue 2533: Derek, "the invite +10% floats loose") a white chip with its ink edge, as the coin
	-- pill, tucked under the pill's left end so the two read as one piece
	-- (hudDeclutter) the friends picture alone in a small dark circle
	local dark = polish
		and chipAway == nil
		and LiveFlags.isOn(HUD.DECLUTTER.flag)
		and LiveFlags.isOn("hudQuick")
	local tucked = polish and chipAway == nil and LiveFlags.isOn(HUD.CLEAR_FLAG) and not dark
	local bareChip = polish and chipAway == nil and not tucked and not dark
	p.friendText.TextColor3 = if chipAway
		then Kit.GAIN_STRONG
		elseif bareChip then Kit.WHITE
		else Kit.INK
	p.friendText.TextTransparency = fade
	p.friendCoin.Visible = chipAway ~= nil and fade < 0.5 -- it goes halfway through the words' fade
	p.friendHelpers.Visible = chipAway ~= nil and awayHelpers and fade < 0.5
	-- (hudPolish) the friends picture always leads the short "+20%", so the chip reads from the picture
	p.friendFace.Visible = inviting or (polish and chipAway == nil)
	p.friendTap.Visible = inviting
	-- a real 44 px tall tap area however small the chip is drawn
	p.friendTap.Size = UDim2.new(1, 48, 0, math.max(FRIEND_TEXT + 14, math.ceil(44 / scale)))
	p.friendTap:SetAttribute("Says", friendText or "")
	p.friendChip.BackgroundTransparency = if bareChip
		then 1
		elseif dark then HUD.DECLUTTER.see
		else fade
	p.friendChip.BackgroundColor3 = if dark then HUD.DECLUTTER.fill else Kit.WHITE
	p.friendChip.Size = UDim2.fromOffset(0, if dark then HUD.DECLUTTER.size else FRIEND_TEXT + 14)
	p.friendEdge.Transparency = if bareChip or dark then 1 else fade
	p.friendText.Visible = not dark
	local facePx = if dark then HUD.DECLUTTER.pic else FRIEND_TEXT + 6
	p.friendFace.Size = UDim2.fromOffset(facePx, facePx)
	local chipPad = p.friendChip:FindFirstChildOfClass("UIPadding") :: UIPadding?
	if chipPad then
		local side = UDim.new(0, if dark then (HUD.DECLUTTER.size - HUD.DECLUTTER.pic) / 2 else 12)
		chipPad.PaddingLeft, chipPad.PaddingRight = side, side
	end
	local wordEdge = p.friendText:FindFirstChild("PolishEdge") :: UIStroke?
	if wordEdge == nil and bareChip then
		local made = Kit.stroke(p.friendText, 2)
		made.Name = "PolishEdge"
		wordEdge = made
	end
	if wordEdge then
		wordEdge.Enabled = bareChip
	end
	-- (groupGift, issue 4748) the 2x coins time left under the pill, through a wash too (required here: this module is
	-- near Luau's limit of top-level locals)
	require(script:WaitForChild("BoostClock")).layout(scale, on() and not away, p.coins)
	p.friends.ZIndex = if tucked then 0 else 1 -- (topRightClear) under the coin pill's end
	if bareChip or tucked or dark then
		-- (hudPolish) on the coin pill's row, just left of it: the card under the coins keeps its column to itself
		local chipHigh = (if dark then HUD.DECLUTTER.size else FRIEND_TEXT + 14) * scale
		p.friends.Position = UDim2.new(
			1,
			-EDGE - p.coins.AbsoluteSize.X + (if tucked and not bare then CHIP_TUCK else -8) * scale,
			0,
			8 - lift + math.max(0, (p.coins.AbsoluteSize.Y - chipHigh) / 2)
		)
	else
		p.friends.Position = UDim2.new(
			1,
			-EDGE,
			0,
			8 - lift + (s.coinIcon + 8 + (if pill then PILL_PAD.Y * 2 + 4 else 0)) * scale
		)
	end
	-- (awayLineClear, issue 3071) the goal card starts under the "+N while away" line while it shows
	local awayBottom: number? = nil
	if chipAway ~= nil and p.friends.Visible then
		local chipHigh = math.max((FRIEND_TEXT + 14) * scale, p.friendChip.AbsoluteSize.Y)
		awayBottom = p.friends.Position.Y.Offset + chipHigh + AWAY_GAP * scale
	end
	local clockFoot = require(script:WaitForChild("BoostClock")).foot()
	if clockFoot then
		awayBottom = math.max(awayBottom or 0, clockFoot) -- (groupGift) and under the 2x coins time left
	end
	QuestTracker.setBelow(awayBottom)

	local shown = shownSteps()
	local current = if planWait then nil else stepIndex(stage, shown)
	local held = heldStep
	if current ~= nil then
		heldStep, heldUntil = current, os.clock() + GAP_HOLD
	elseif held ~= nil and on() and not planWait and os.clock() < heldUntil then
		current = held
		if not holdCheck then
			holdCheck = true
			task.delay(heldUntil - os.clock() + 0.05, function()
				holdCheck = false
				redraw()
			end)
		end
	else
		heldStep = nil
	end
	-- a held step past the end of a plan that has since grown shorter (the wash ended on its bow, then the next plan
	-- has no bath or claws) is no step: the gate's PhoneStepsLong then ShopLookFeatured indexed nil here
	if current ~= nil and shown[current] == nil then
		current, heldStep = nil, nil
	end
	local washing = on() and current ~= nil
	local quiet = LiveFlags.isOn(HUD.QUIET_FLAG) -- (noStepCount) the checklist alone, no counts, no circles
	-- one line at the top centre: a tutorial tip wins. Set once below: a true then false each update flickered it
	-- (UI gate jitter, OneListRinse at the largest text size)
	local stepsShown = washing and not TipLine.isShown()
	-- The tick list (switch washChecklist) shows this cat's steps at the left and takes the pips' place; the top line
	-- keeps its words. Parent, not Visible: a hidden child still counts in the list's gaps in some layouts.
	local listSteps: { StepList.Step } = {}
	-- (switch bowClear, issue 1958; Sync-Agent on dev 2026-12-07: "the step list covers the bow on Epic cats") The bow
	-- step draws the bow and its yellow outline on the cat, and on a big cat they sit behind the card's corner. The
	-- card stands down for that one step, and the pips take its place on the top line, so nothing hides the outline
	-- the player must drag to.
	local bowStep = stage == BOW_STAGE and LiveFlags.isOn(BOW_CLEAR_FLAG)
	-- (listStays, issue 3297; Derek 2026-12-16: "for certain steps like the bow the side menu disappears during it
	-- fix that") the list stays up through the bow step in its small form, pictures alone, clear of the cat
	-- (oneList, issue 3496; Derek 2026-12-17: "just one consistent way of showing") the list is the one step display:
	-- it stays through the bow step in its usual form, and its current row says what the top line said (Rinse!, Dry!)
	local oneList = LiveFlags.isOn(StepList.ONE_FLAG)
	local stays = bowStep and (oneList or LiveFlags.isOn(LIST_STAYS_FLAG))
	StepList.setSmall(stays and not oneList)
	if washing and (stays or not bowStep) then
		for place, index in shown do
			local step = HUD.STEPS[index]
			local word = sayOf(step)
			if oneList and place == current then
				word = if LiveFlags.isOn(KidWordsRules.FLAG)
					then KidWordsRules.say(step.stage, meterStep) or word
					else StepWords.say(step.stage, meterStep, word, LiveFlags.isOn)
			end
			table.insert(listSteps, {
				icon = iconOf(step, if place == current then meterStep else nil),
				say = word,
			})
			-- (washTidy, issue 3893) the dry has a row of its own: the step after it keeps its row under it
			if
				oneList
				and place == current
				and meterStep == "dry"
				and LiveFlags.isOn("washTidy") -- WashTidyRules.FLAG
			then
				table.insert(listSteps, { icon = iconOf(step), say = sayOf(step) })
			end
		end
	end
	StepList.set(listSteps, current or 0)
	local listNow = StepList.isShown()
	-- with the switch on the pips go on every screen: a short one has no card, and the tray's ticks show the progress;
	-- with no tray (switch autoTool) the pips stay where there is no card
	local checklist = StepList.isOn()
	local noTray = LiveFlags.isOn(HUD.AUTO_TOOL_FLAG)
	p.pipRow.Parent = if quiet or (checklist and not (noTray and not listNow)) then nil else p.steps
	if (quiet and listNow and not StepList.isCompact()) or (oneList and listNow) then
		-- (noStepCount) the checklist says the step; (phoneList) its phone form shows pictures alone, so the line
		-- keeps the word; (oneList) the list alone, on every screen
		stepsShown = false
	end
	if p.steps.Visible ~= stepsShown then
		p.steps.Visible = stepsShown
	end
	if listNow ~= listWas or washing ~= washWas then
		listWas, washWas = listNow, washing
		for _, fn in listListeners do
			task.spawn(fn)
		end
	end
	-- (pickTool, issue 1752) while the wash tools show as a row at the bottom, the row has the tray's place
	p.tray.Visible = washing and not noTray and not ToolRow.shown()
	WashMeter.set(if on() then meterFraction else nil, meterStep)
	placeSteps()
	placeMeter()
	-- (awayTop, issue 3490) the "+N while away" pill at the top middle: in Roblox's top bar row when that is free and wide
	-- enough (HUD/AwayTop), else under the step line or the tutorial's tip when one is up there. It steps away with the
	-- coin pill (the wash screen, an open window). Required here: this module is near Luau's limit of top-level locals.
	-- With the switch off and no line nothing is required or made.
	if awayLine ~= nil or LiveFlags.isOn("awayTop") then
		local AwayTop = require(script:WaitForChild("AwayTop"))
		local holderFrame = root
		local text = awayLine
		if
			text ~= nil
			and holderFrame ~= nil
			and LiveFlags.isOn(AwayTop.FLAG)
			and on()
			and not focus
			and not away
		then
			local above: GuiObject? = TipLine.shown()
			if above == nil and p.steps.Visible then
				above = p.steps
			end
			local top = 8
			if above ~= nil then
				local under = above.AbsolutePosition.Y
					+ above.AbsoluteSize.Y
					- holderFrame.AbsolutePosition.Y
					- topPad(holderFrame)
				top = math.max(top, under + AWAY_GAP * scale)
			end
			AwayTop.set(holderFrame, {
				text = text,
				fade = awaySeen,
				helpers = awayHelpers,
				top = top,
				-- the step line stands in the top bar row on a phone while washing (PhoneSteps.lift)
				barFree = above == nil
					or above.AbsolutePosition.Y >= holderFrame.AbsolutePosition.Y,
				scale = scale,
			})
		else
			AwayTop.set(nil, nil)
		end
	end
	if current == nil then
		return
	end
	local step = HUD.STEPS[shown[current]]
	p.stepText.TextSize = s.stepText
	-- (stepWords, issue 1880) the bath's line reads the rinse's words while the bar is the rinse's
	local kid = LiveFlags.isOn(KidWordsRules.FLAG)
	local say = if kid
		then KidWordsRules.say(step.stage, meterStep) or sayOf(step)
		else StepWords.say(step.stage, meterStep, sayOf(step), LiveFlags.isOn)
	-- (kidWords) the word alone, its picture at its left: the pips and the tick list show the count
	p.stepText.Text = if quiet or kid then say else `Step {current} of {#shown} · {say}`
	local stepIcon = if kid then iconOf(step, meterStep) else nil
	-- (stepLineRow, issue 3226) the picture in the row's own place: no padding on the words
	local inRow = LiveFlags.isOn(LINE_ROW_FLAG)
	local lineIcon = if inRow then nil else stepIcon
	local lineSide = math.floor(s.stepText * LINE_ICON + 0.5)
	p.lineIcon.Visible = lineIcon ~= nil
	p.lineIcon.Size = UDim2.fromOffset(lineSide, lineSide)
	-- the padding moves children too: back out of it into the room it keeps
	p.lineIcon.Position = UDim2.new(0, -(lineSide + LINE_ICON_GAP), 0.5, 0)
	p.linePad.PaddingLeft = UDim.new(0, if lineIcon then lineSide + LINE_ICON_GAP else 0)
	local changed = stepIcon ~= lineDrawn
	stepRowIcon(p.stepText, if inRow then stepIcon else nil, lineSide, changed)
	if stepIcon and changed then
		lineDrawn = stepIcon
		Icons.draw(stepIcon, p.lineIcon)
	end
	-- each step's place among the shown ones; a later step this wash skips is hidden
	local placeOf: { [number]: number } = {}
	for place, index in shown do
		placeOf[index] = place
	end
	for index, pip in p.pips do
		local place = placeOf[index]
		pip.Visible = place ~= nil
		p.slots[index].Visible = place ~= nil
		-- (stepOrder) drawn in the wash's own order: a shown step by its place, a hidden one where it always was
		pip.LayoutOrder = place or index
		p.slots[index].LayoutOrder = place or index
		local at = place or 0
		local size = if at == current then s.pip + 8 else s.pip
		pip.Size = UDim2.fromOffset(size, size)
		pip.BackgroundColor3 = if at < current
			then Color3.fromHex("C9F5E5")
			elseif at == current then GOLD_TEXT
			else WHITE
		p.ticks[index].Visible = at < current
		p.ticks[index].TextColor3 = Kit.tick() -- the deeper green with switch hudRead (issue 1462)
		PhoneSteps.number(pip, at, at < current, size) -- (phoneSteps) the step's number until it is done
	end
	for index, slot in p.slots do
		local at = placeOf[index] or 0
		slot.Size = UDim2.fromOffset(s.slot, s.slot + s.lift)
		local face = p.faces[index]
		face.Size = UDim2.fromOffset(s.slot, s.slot)
		face.Position = UDim2.fromOffset(0, if at == current then 0 else s.lift)
		face.BackgroundColor3 = if at == current
			then Color3.fromHex("FFC94D")
			elseif at < current then Color3.fromHex("E7F6EF")
			else WHITE
		-- (oneList) the list alone shows progress: no ticks on the tool tray
		p.slotTicks[index].Visible = checklist and not oneList and at > 0 and at < current
		local iconBox = p.iconBoxes[index]
		iconBox.Size = UDim2.fromOffset(s.slotIcon, s.slotIcon) -- model icons never under 48 (Design-Agent)
		local fade = at < current
		if p.faded[index] ~= fade then
			p.faded[index] = fade
			Icons.draw(iconOf(HUD.STEPS[index]), iconBox, fade)
		end
	end
end

function HUD.build(rootFrame: Frame)
	root = rootFrame
	local scales: { UIScale } = {}

	-- Coin counter, top right: icon then number, no box.
	local coinsFrame, coinsScale =
		holder("Coins", rootFrame, Vector2.new(1, 0), UDim2.new(1, -EDGE, 0, 8))
	table.insert(scales, coinsScale)
	local coinRow = list(coinsFrame, true, 12)
	coinRow.VerticalAlignment = Enum.VerticalAlignment.Center
	-- the pill (switch hudTidy): drawn always, shown only with the switch
	coinsFrame.BackgroundColor3 = Kit.CREAM
	TextRoom.hold(coinsFrame) -- (bigTextTrue) the count and its outline ran over the pill's round ends
	Kit.corner(coinsFrame, UDim.new(0.5, 0))
	local coinEdge = Kit.stroke(coinsFrame, 4)
	coinEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	coinEdge.Enabled = false
	local coinPad = Instance.new("UIPadding")
	coinPad.Name = "PillPad"
	coinPad.Parent = coinsFrame
	local coinIcon = Instance.new("Frame")
	coinIcon.Name = "CoinIcon"
	coinIcon.BackgroundTransparency = 1
	coinIcon.LayoutOrder = 1
	coinIcon.Parent = coinsFrame
	-- (hudReady, issue 3872) a drawn coin until the coin's picture is in
	local PictureReady = require(script:WaitForChild("PictureReady"))
	PictureReady.onChanged(Icons.drawCovered("Coins", coinIcon, PictureReady.late))
	local coinText = outlined("Amount", coinsFrame)
	coinText.LayoutOrder = 2
	-- (christmasEvent, issue 2051) the Winter Bells count and day bar after the coins, only while the event runs
	BellPill.build(coinsFrame, 3)
	-- (groupGift, issue 4748) the 2x coins time left, under the pill; moved with the pill's height
	require(script:WaitForChild("BoostClock")).build(rootFrame, redraw)
	coinsFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		require(script:WaitForChild("BoostClock")).layout(
			screenScale(),
			on() and not away,
			coinsFrame
		)
	end)

	-- Friend chip, under the coins (switch friendBonus): "2 friends · +20%".
	local friendsFrame, friendsScale =
		holder("Friends", rootFrame, Vector2.new(1, 0), UDim2.new(1, -EDGE, 0, 64))
	table.insert(scales, friendsScale)
	local friendChip = Instance.new("Frame")
	friendChip.Name = "Chip"
	friendChip.AutomaticSize = Enum.AutomaticSize.X
	friendChip.Size = UDim2.fromOffset(0, FRIEND_TEXT + 14)
	friendChip.BackgroundColor3 = Kit.WHITE
	Kit.corner(friendChip, UDim.new(0.5, 0))
	local friendEdge = Kit.stroke(friendChip, 3)
	friendEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local friendPad = Instance.new("UIPadding")
	friendPad.PaddingLeft, friendPad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	friendPad.Parent = friendChip
	-- the words and pictures sit in their own row, so the invite tap area over the chip is not laid out with them
	local friendWords = Instance.new("Frame")
	friendWords.Name = "Row"
	friendWords.BackgroundTransparency = 1
	friendWords.AutomaticSize = Enum.AutomaticSize.X
	friendWords.Size = UDim2.fromScale(0, 1)
	friendWords.Parent = friendChip
	local friendText = Instance.new("TextLabel")
	friendText.Name = "Text"
	friendText.BackgroundTransparency = 1
	friendText.AutomaticSize = Enum.AutomaticSize.X
	friendText.Size = UDim2.fromScale(0, 1)
	friendText.Font = Kit.FONT
	friendText.TextColor3 = Kit.INK
	friendText.TextSize = FRIEND_TEXT
	Kit.minText(friendText)
	friendText.LayoutOrder = 2
	friendText.Parent = friendWords
	-- (awayCoins) the tip jar in front of "+1,240 while away": those coins wait in the jar, not in the wallet
	local friendRow = Instance.new("UIListLayout")
	friendRow.FillDirection = Enum.FillDirection.Horizontal
	friendRow.VerticalAlignment = Enum.VerticalAlignment.Center
	friendRow.SortOrder = Enum.SortOrder.LayoutOrder
	friendRow.Padding = UDim.new(0, 6)
	friendRow.Parent = friendWords
	local friendCoin = Instance.new("Frame")
	friendCoin.Name = "Coin"
	friendCoin.BackgroundTransparency = 1
	friendCoin.Size = UDim2.fromOffset(FRIEND_TEXT + 6, FRIEND_TEXT + 6)
	friendCoin.LayoutOrder = 1
	friendCoin.Visible = false
	friendCoin.Parent = friendWords
	Icons.draw("Coins", friendCoin)
	-- (helperAway, issue 2785) the helpers in front of the coin when they washed while the player was away
	local friendHelpers = Instance.new("Frame")
	friendHelpers.Name = "Helpers"
	friendHelpers.BackgroundTransparency = 1
	friendHelpers.Size = UDim2.fromOffset(FRIEND_TEXT + 10, FRIEND_TEXT + 10)
	friendHelpers.LayoutOrder = 0
	friendHelpers.Visible = false
	friendHelpers.Parent = friendWords
	Icons.draw("Helpers", friendHelpers)
	-- (inviteChip) the friends picture, and one see-through button over the chip: a tap opens Roblox's invite window
	local friendFace = Instance.new("Frame")
	friendFace.Name = "Face"
	friendFace.BackgroundTransparency = 1
	friendFace.Size = UDim2.fromOffset(FRIEND_TEXT + 6, FRIEND_TEXT + 6)
	friendFace.LayoutOrder = 1
	friendFace.Visible = false
	friendFace.Parent = friendWords
	Icons.draw(FriendViewRules.INVITE_ICON, friendFace)
	friendChip.Parent = friendsFrame
	local friendTap = Instance.new("TextButton")
	friendTap.Name = "Invite"
	friendTap.Text = ""
	friendTap.AutoButtonColor = false
	friendTap.BackgroundTransparency = 1
	friendTap.AnchorPoint = Vector2.new(0.5, 0.5)
	friendTap.Position = UDim2.fromScale(0.5, 0.5)
	friendTap.ZIndex = 2
	friendTap.Visible = false
	friendTap.Parent = friendChip
	friendTap.Activated:Connect(function()
		local fn = invite.fn
		if invite.on and fn then
			fn()
		end
	end)

	-- Step bar, top centre: "Step 1 of 4 · Scrub the mud" over one pip per step.
	local steps, stepsScale =
		holder("WashSteps", rootFrame, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 6))
	table.insert(scales, stepsScale)
	list(steps, false, 6)
	local stepText = stepLine(steps) -- in its row (stepLineRow), first in the list
	-- (kidWords, issue 3146) the step's tool picture at the line's left, in room the padding keeps for it
	local linePad = Instance.new("UIPadding")
	linePad.Name = "LinePad"
	linePad.Parent = stepText
	local lineIcon = Instance.new("Frame")
	lineIcon.Name = "LineIcon"
	lineIcon.BackgroundTransparency = 1
	lineIcon.AnchorPoint = Vector2.new(0, 0.5)
	lineIcon.Visible = false
	lineIcon.Parent = stepText
	local pipRow = Instance.new("Frame")
	pipRow.Name = "Pips"
	pipRow.BackgroundTransparency = 1
	pipRow.AutomaticSize = Enum.AutomaticSize.XY
	pipRow.Size = UDim2.fromOffset(0, 0)
	pipRow.LayoutOrder = 2
	pipRow.Parent = steps
	list(pipRow, true, 10)
	local pips: { Frame } = {}
	local ticks: { TextLabel } = {}
	for index = 1, #HUD.STEPS do
		local pip = Instance.new("Frame")
		pip.Name = `Pip{index}`
		pip.LayoutOrder = index
		corner(pip, UDim.new(0.5, 0))
		stroke(pip, 3)
		local tick = Instance.new("TextLabel")
		tick.Name = "Tick"
		tick.BackgroundTransparency = 1
		tick.Size = UDim2.fromScale(1, 1)
		tick.Text = "✓"
		tick.TextScaled = true -- a mark, not words
		tick.TextColor3 = Color3.fromHex("3FA868")
		tick.Font = FONT
		tick.Parent = pip
		ticks[index] = tick
		pip.Parent = pipRow
		pips[index] = pip
	end

	-- (pickTool, issue 1752) the wash tools as a row in the tray's place, when the side table cannot be tapped
	table.insert(scales, ToolRow.build(rootFrame, redraw))

	-- Tool tray, bottom centre: one slot per step's tool, the current one raised. Not pressable yet.
	local tray, trayScale =
		holder("ToolTray", rootFrame, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -EDGE))
	table.insert(scales, trayScale)
	tray.BackgroundTransparency = 0
	tray.BackgroundColor3 = Color3.fromHex("FFF6EC")
	Comfort.backdrop(tray, 0.08) -- solid for players who ask for less see-through UI (switch comfortSettings)
	corner(tray, UDim.new(0, 24))
	stroke(tray, 4)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 10)
	pad.Parent = tray
	list(tray, true, 12)
	local slots: { Frame } = {}
	local slotTicks: { TextLabel } = {}
	local faces: { Frame } = {}
	local iconBoxes: { Frame } = {}
	local faded: { boolean } = {}
	for index, step in HUD.STEPS do
		local slot = Instance.new("Frame")
		slot.Name = `Slot{index}`
		slot.BackgroundTransparency = 1
		slot.LayoutOrder = index
		local face = Instance.new("Frame")
		face.Name = "Face"
		corner(face, UDim.new(0, 18))
		stroke(face, 4)
		face.Parent = slot
		local iconBox = Instance.new("Frame")
		iconBox.Name = "IconBox"
		iconBox.BackgroundTransparency = 1
		iconBox.AnchorPoint = Vector2.new(0.5, 0.5)
		iconBox.Position = UDim2.fromScale(0.5, 0.5)
		iconBox.Parent = face
		Icons.draw(iconOf(step), iconBox)
		faded[index] = false
		-- a green tick on a finished step's slot, with the tick list's switch on (washChecklist)
		local slotTick = Instance.new("TextLabel")
		slotTick.Name = "Tick"
		slotTick.BackgroundTransparency = 1
		slotTick.AnchorPoint = Vector2.new(1, 0)
		slotTick.Position = UDim2.new(1, 2, 0, -2)
		slotTick.Size = UDim2.fromOffset(30, 30)
		slotTick.Text = "✓"
		slotTick.TextScaled = true -- a mark, not words
		slotTick.TextColor3 = Color3.fromHex("3FA868")
		slotTick.TextStrokeColor3 = WHITE
		slotTick.TextStrokeTransparency = 0
		slotTick.Font = FONT
		slotTick.Visible = false
		slotTick.Parent = face
		slotTicks[index] = slotTick
		slot.Parent = tray
		slots[index] = slot
		faces[index] = face
		iconBoxes[index] = iconBox
	end

	TipLine.build(rootFrame)
	TipLine.onChanged(redraw)
	WashMeter.build(rootFrame)
	steps:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		placeSteps() -- (phoneSteps) longer words may no longer fit the top bar row
		placeMeter()
	end)
	steps:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeMeter)
	StepList.build(rootFrame)
	StepList.onFlagsChanged(redraw)
	require(script.Parent:WaitForChild("DeviceWords")).onChanged(redraw) -- (deviceWords) the step line names the device
	QuestTracker.build(rootFrame) -- the quest tracker under the coins (switch questTracker, issue 1250)

	pieces = {
		coins = coinsFrame,
		coinEdge = coinEdge,
		coinPad = coinPad,
		friends = friendsFrame,
		friendText = friendText,
		friendCoin = friendCoin,
		friendHelpers = friendHelpers,
		friendFace = friendFace,
		friendTap = friendTap,
		friendChip = friendChip,
		friendEdge = friendEdge,
		coinIcon = coinIcon,
		coinText = coinText,
		steps = steps,
		stepText = stepText,
		lineIcon = lineIcon,
		linePad = linePad,
		pipRow = pipRow,
		pips = pips,
		ticks = ticks,
		tray = tray,
		slots = slots,
		slotTicks = slotTicks,
		faces = faces,
		iconBoxes = iconBoxes,
		faded = faded,
		scales = scales,
		coinsScale = coinsScale,
	}

	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HUD.FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HUD.AUTO_TOOL_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TIDY_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HUD.POLISH_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HUD.BARE_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TextInk.FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HUD.DECLUTTER.flag)
		:Connect(redraw)
	-- (hudPolish) the friend chip sits left of the coin pill, so it follows the pill's width
	local coinWide = coinsFrame.AbsoluteSize.X
	coinsFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if coinsFrame.AbsoluteSize.X ~= coinWide then
			coinWide = coinsFrame.AbsoluteSize.X
			redraw()
		end
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	require(script:WaitForChild("InviteTop")).onChanged(redraw) -- (inviteTop) the chip follows the row button
	redraw()
end

-- Friends in the server (the Player attribute FriendsHere; nil while friendBonus is off).
function HUD.setFriends(value: unknown)
	local joined = invite.on and FriendViewRules.joined(friendsHere, value)
	friendsHere = value
	redraw()
	local p = pieces
	if joined and p and p.friends.Visible then
		-- required here, not at the top: this module is near Luau's limit of top-level locals
		local Motion = require(script.Parent:WaitForChild("Motion"))
		Motion.popIn(p.friendChip) -- (inviteChip) one short pop when a friend joins; still with Reduced Motion
	end
end

-- (switch inviteChip, issue 1776) `on`: the friend chip is the invite button now (FriendViewRules.invites).
function HUD.setInvite(on: boolean)
	invite.on = on
	redraw()
end

-- (pickTool, issue 1752) The wash tools' row at the bottom (PickToolRules.Row), nil for none; a wrong tile's wiggle;
-- and fn(index) when a tile is tapped.
function HUD.setToolRow(row: any)
	ToolRow.set(if on() then row else nil)
end

function HUD.wiggleToolRow(index: number)
	ToolRow.wiggle(index)
end

function HUD.onToolRow(fn: (index: number) -> ())
	ToolRow.onPress(fn)
end

-- (inviteChip) fn() when the invite chip is tapped. The UI opens nothing itself.
function HUD.onInvite(fn: () -> ())
	invite.fn = fn
end

-- (switch awayCoins, issue 1568) The line the tag under the coin pill shows instead of the friends: "+1,240 while
-- away" (AwayRules.text), or nil to give the tag back. `seen` fades it, 0 shown to 1 gone. `helpers` (switch
-- helperAway, issue 2785) puts the helpers' picture in front of the coin: they earned part of it.
function HUD.setAwayLine(text: string?, seen: number?, helpers: boolean?)
	awayLine = text
	awayHelpers = text ~= nil and helpers == true
	awaySeen = if text and seen then math.clamp(seen, 0, 1) else 0
	redraw()
end

function HUD.setCoins(value: unknown)
	coins = if type(value) == "number" then value else 0
	redraw()
end

-- Called each frame while the pill bumps: writes only the pill's scale and number, no full redraw.
-- (switch claimCoins, issue 3770) the middle of the coin pill's coin in real px while the pill shows, else nil
function HUD.coinSpot(): Vector2?
	local p = pieces
	if p == nil or not p.coins.Visible then
		return nil
	end
	local icon = p.coins:FindFirstChild("CoinIcon")
	local at: GuiObject = p.coins
	if icon and icon:IsA("GuiObject") then
		at = icon :: GuiObject
	end
	if at.AbsoluteSize.X <= 0 then
		return nil
	end
	return at.AbsolutePosition + at.AbsoluteSize / 2
end

function HUD.setCoinBump(k: number, shown: number?)
	coinBump, coinShown = k, shown
	local p = pieces
	if p == nil then
		return
	end
	local scale = screenScale()
	p.coinsScale.Scale = scale * k
	p.coinText.Text = Wallet.format(shown or coins)
end

-- The wash screen (issue 856): true hides the coin pill and the friend tag; the step line, meter and tool tray stay.
function HUD.setFocus(on: boolean)
	if focus ~= on then
		focus = on
		QuestTracker.setFocus(on)
		redraw()
	end
end

-- A window is open (trackerClear): the quest tracker steps away so a window's X never sits over it.
function HUD.setWindowOpen(on: boolean)
	QuestTracker.setCovered(on)
end

-- (switch firstCalm, issue 2005) Until the first cat is washed the goal card waits.
function HUD.setCalm(on: boolean)
	QuestTracker.setCalm(on)
end

-- The quest tracker's quests (QuestController, switch questTracker).
function HUD.setQuests(entries: { any })
	QuestTracker.set(entries)
end

-- (guideQuest, issue 1581) The guide quest's step for the tracker (GuideController, GuideViewRules.line), or nil.
function HUD.setGuide(line: any)
	QuestTracker.setGuide(line)
end

-- (firstClaimArrow, issue 4475) the goal card's Claim while it waits for a tap, else nil
function HUD.claimButton(): GuiButton?
	return QuestTracker.claimButton()
end

-- (mainQuestPays, issue 4575) whether the card shows a done quest, and its Claim pressed for the player
function HUD.questWaits(): boolean
	return QuestTracker.questWaits()
end

function HUD.questPaid(): boolean
	return QuestTracker.questPaid()
end

function HUD.payQuest()
	QuestTracker.payQuest()
end

function HUD.onGuidePress(fn: (kind: string, id: string?) -> ())
	QuestTracker.onGuidePress(fn)
end

function HUD.setTip(tip: TipLine.Tip?)
	TipLine.set(tip)
end

-- The tutorial's step pill while it shows, else nil; HUD.onTipChanged(fn) when it shows, hides or changes size.
function HUD.tipShown(): GuiObject?
	return TipLine.shown()
end

function HUD.onTipChanged(fn: () -> ())
	TipLine.onChanged(fn)
end

function HUD.setMeter(fraction: number?, step: string?)
	local reword = StepWords.changed(meterStep, step)
	meterFraction, meterStep = fraction, step
	if
		reword
		and (
			LiveFlags.isOn(StepWords.FLAG)
			or LiveFlags.isOn(KidWordsRules.FLAG)
			or LiveFlags.isOn("dryHold") -- (issue 3327) the dry's words come and go with its bar
		)
	then
		redraw() -- (stepWords) the line's words follow the bar's step; it also sets the bar
	elseif on() then
		WashMeter.set(fraction, step)
		placeMeter()
	else
		WashMeter.set(nil, nil)
	end
end

function HUD.listShown(): boolean
	return StepList.isShown()
end

-- The pieces at the top right (the coin pill and the friend tag), so a notice card can sit clear of them
-- (ToastCard, issue 925). Hidden ones are left out, but not one that only stepped away for an open window
-- (setCoinsAway): its place is still its own, and the window that asked is placed from it.
function HUD.topRight(): { GuiObject }
	local p = pieces
	local out: { GuiObject } = {}
	if p == nil then
		return out
	end
	if home.coins then
		table.insert(out, p.coins)
	end
	if home.friends then
		table.insert(out, p.friends)
	end
	return out
end

-- (switch coinBand, issue 1464) True while an open window's X needs the coin pill's spot: the pill and the friend
-- tag step away, and come back when the window closes. The window shows the coins itself (Window's band).
function HUD.setCoinsAway(on: boolean)
	if away == on then
		return
	end
	away = on
	local p = pieces
	if p then
		p.coins.Visible = home.coins and not away
		p.friends.Visible = home.friends and not away
		require(script:WaitForChild("BoostClock")).layout(
			screenScale(),
			LiveFlags.isOn(HUD.FLAG) and not away,
			p.coins
		)
	end
end

-- The coin pill's number, for a window that shows it while the pill is away (nil before the HUD is built).
function HUD.coinAmount(): TextLabel?
	local p = pieces
	return if p then p.coinText else nil
end

-- True while a wash is under way and the HUD is on: the step line has the top of the screen.
function HUD.washing(): boolean
	return washWas
end

-- fn() when the tick list shows or hides, or a wash starts or ends.
function HUD.onListChanged(fn: () -> ())
	table.insert(listListeners, fn)
end

function HUD.setPlan(later: { string })
	local waited = planWait
	planWait = false
	if table.concat(later, ",") == table.concat(plan, ",") then
		if waited then
			redraw()
		end
		return
	end
	plan = table.clone(later)
	redraw()
end

-- Which step's tool goes under the finger now (UI/HUD/HeldTool): the icon name of a drag step (scrub, brush, the
-- Bubble Bath, the Pawdicure), or nil for a tap step (a bow, the photo) or no wash.
local DRAG_STAGES = { dirty = true, clean = true, bath = true, claws = true, perfume = true }
function HUD.toolIcon(): string?
	local now = stage
	-- (sprayFirst) the hand dry runs in the perfume's place on the list: no bottle under the finger yet
	if now == nil or not DRAG_STAGES[now] or (now == "perfume" and meterStep == "dry") then
		return nil
	end
	for _, step in HUD.STEPS do
		if step.stage == now then
			return iconOf(step)
		end
	end
	return nil
end

-- (ownerSpectateWash, issue 4754) A watched player's wash has left the screen: its last step is not held through
-- GAP_HOLD, so its list never stands over the spa. Call it before the setStage that follows.
function HUD.letGo()
	heldStep = nil
end

function HUD.setStage(value: string?)
	if value == stage then
		return
	end
	if value == "dirty" and LiveFlags.isOn(PLAN_WAIT_FLAG) then
		-- a new wash: its plan follows in the same frame or soon after; never wait past PLAN_WAIT
		planWait = true
		heldStep = nil
		task.delay(PLAN_WAIT, function()
			if planWait then
				planWait = false
				redraw()
			end
		end)
	end
	stage = value
	redraw()
end

return HUD
