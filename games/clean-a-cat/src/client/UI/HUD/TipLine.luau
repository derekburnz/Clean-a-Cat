--!strict
-- TipLine: the tutorial's step pill at the top centre, from Design-Agent's draft (tutorial.html, state "tip", after the
-- owner's Pet Store Tycoon note of 2026-11-24: "the tutorial steps are very well done. feels easy to follow"). A cream
-- pill with an ink edge and lip holds a gold count chip ("1 / 3") and one short instruction in ink, such as "Wash him".
-- It takes the wash step bar's place while it shows, so there is still one thing at the top centre, and it sits over
-- the tutorial's dim (Spotlight), so the step still reads while the screen dims. Behind the live switch tutorialTip, off
-- by default (rule 16: every first-session change ships behind its own switch), and only with the game HUD (gameHud).
--
--   TipLine.build(root)    makes it once
--   TipLine.set(tip)       shows a tip ({ step, total, say }) or nil to take it away
--   TipLine.isShown()      true while a tip shows (the HUD hides its step bar then)
--   TipLine.onChanged(fn)  fn() when it shows, hides or changes size
--   TipLine.shown()        the pill while it shows, else nil (the tutorial's dim keeps its words clear of it)
--   TipLine.setAside(on)   (switch tipTray) the pill steps away while the More tray is open, and comes back after
--
-- It only shows words; which step comes when, and so the count, is the caller's (the opening's own step list).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local Settle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Settle"))

local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))

local TipLine = {}

TipLine.FLAG = "tutorialTip"
-- (switch tipTray, issue 1598) The pill sat over the More tray's top row when More was opened during the opening:
-- "1 / 3 Open the box" covered Pets, Index and Settings on a phone and a desktop (Sync-Agent's Studio run on dev,
-- 2026-12-04). The player has just asked for the tray, so the pill steps away while it is open and comes back when it
-- closes. It still holds the top line (isShown stays true), so the wash step bar does not pop in under the tray.
TipLine.TRAY_FLAG = "tipTray"
-- (switch noStepCount, issue 2595, Derek 2026-12-09: "remove all the step bubbles/step # of # out of the game") the
-- pill shows only its words: the gold "1 / 3" chip goes.
TipLine.QUIET_FLAG = "noStepCount"
local QUIET_PAD = 20 -- design px: the pill's left padding once the chip is gone (the right side's)
-- (switch tipLip, issue 3742; Derek's Studio phone test 2026-12-21: "this looks super buggy on mobile") the lip was a
-- separate ink frame sized from the pill's AbsoluteSize, and on a phone it came out far wider and taller than the pill,
-- a big dark block hanging behind "Open the box". With the switch on the lip is the pill's own ink back: a frame that
-- grows round the pill by AutomaticSize with LIP more at the bottom, so it can never be another size. Nothing is
-- measured for it, and the holder grows round it the same way.
TipLine.LIP_FLAG = "tipLip"
local HUD_FLAG = "gameHud"

-- `hidden` (switch takeTipClear, issue 4802): the pill is not drawn but still holds the top line, so nothing else pops
-- in there; for a tip whose words are on the screen already
export type Tip = { step: number, total: number, say: string, hidden: boolean? }

local CHIP_GOLD = Color3.fromHex("FFD84D") -- the draft's count chip, the same gold as the dim's lit ring
local STROKE = 4 -- design px: the pill's ink edge (the kit's --stroke)
local CHIP_STROKE = 3
local LIP = 4 -- design px: the ink lip under the pill (Design-Agent on #429: the 3 to 4 px it drew on a phone)
local Z = 9 -- over the tutorial's dim (8), under the windows and the recap (10)
-- the widest the pill draws, as a share of the screen's width: centred, it then stays clear of the coin counter at
-- the right and the button row at the left (Review-QA on #429: at 667 x 375 with Largest text it met the coins)
local MAX_SHARE = 0.6
-- (switch oneTracker, issue 2485) the HUD's top right pieces (the coin pill and the friend chip, set by UI from
-- HUD.topRight): with hudPolish the friend chip sits left of the coins, and at 667 x 375 the pill ran over its "+10%".
-- With the switch on the pill draws smaller until it ends AVOID_GAP short of them.
TipLine.CLEAR_FLAG = "oneTracker"
TipLine.avoid = nil :: (() -> { GuiObject })?
local AVOID_GAP = 8 -- real px
-- (switch bigTextHud, issue 4383) with Roblox's largest text the pill grew over the lit button it is about. Its words
-- are the HUD's biggest already, so they stay the size they are at the normal text size, and the pill also ends
-- LEFT_GAP (the lit ring's rim and a little air) short of the menu buttons at its left.
TipLine.BIG_FLAG = "bigTextHud"
local LEFT_GAP = 24 -- real px
local NARROW_MIN = 0.7 -- of the pill's own scale: the words stay big enough to read
local narrowed = math.huge -- the narrowest scale this tip has had

-- Sizes in design pixels: full, then compact for a short screen.
local SIZES = {
	full = { count = 22, say = 30 },
	short = { count = 19, say = 26 },
}

type Parts = {
	holder: Frame,
	scale: UIScale,
	pill: Frame,
	lip: Frame,
	back: Frame,
	backPad: UIPadding,
	backStroke: UIStroke,
	count: TextLabel,
	say: TextLabel,
}

local parts: Parts? = nil
local baseScale = 1 -- the pill's scale before any narrowing (redraw)
local tip: Tip? = nil
local aside = false -- (tipTray) the More tray is open
local listeners: { () -> () } = {}

function TipLine.isShown(): boolean
	return tip ~= nil and LiveFlags.isOn(TipLine.FLAG) and LiveFlags.isOn(HUD_FLAG)
end

-- The holder and the lip follow the pill's own size (it sizes to its words), in design pixels. A pill wider than
-- MAX_SHARE of the screen draws smaller, so its words stay whole.
local function fit()
	local p = parts
	if p == nil then
		return
	end
	local scale = if p.scale.Scale > 0 then p.scale.Scale else 1
	local size = p.pill.AbsoluteSize / scale
	if not LiveFlags.isOn(TipLine.LIP_FLAG) then
		p.lip.Size = UDim2.fromOffset(size.X, size.Y)
		p.holder.Size = UDim2.fromOffset(size.X, size.Y + LIP)
	end
	local camera = Workspace.CurrentCamera
	local limit = if camera then camera.ViewportSize.X * MAX_SHARE else math.huge
	local avoid = TipLine.avoid
	if avoid and LiveFlags.isOn(TipLine.CLEAR_FLAG) then
		-- (oneTracker) the pill, centred, ends AVOID_GAP short of the top right pieces beside it
		local middle = p.holder.AbsolutePosition.X + p.holder.AbsoluteSize.X / 2
		-- the bottom at the pill's own scale, not the narrowed one: else a piece counts, the pill shrinks above it, it
		-- no longer counts and the pill grows again, round and round
		local bottom = p.holder.AbsolutePosition.Y + (size.Y + LIP) * baseScale
		for _, piece in avoid() do
			if piece.Visible and piece.AbsoluteSize.X > 0 and piece.AbsolutePosition.Y < bottom then
				local left = piece.AbsolutePosition.X - AVOID_GAP
				if left > middle then
					limit = math.min(limit, 2 * (left - middle))
				end
			end
		end
		local root = p.holder.Parent
		local menu = if root
				and Comfort.textScale() > 1
				and LiveFlags.isOn(TipLine.BIG_FLAG)
			then root:FindFirstChild("SideButtons")
			else nil
		if menu and menu:IsA("GuiObject") and menu.Visible and menu.AbsolutePosition.Y < bottom then
			local right = menu.AbsolutePosition.X + menu.AbsoluteSize.X + LEFT_GAP
			if right < middle then
				limit = math.min(limit, 2 * (middle - right))
			end
		end
	end
	local want = baseScale
	if size.X > 0 and size.X * want > limit then
		want = limit / size.X
	end
	-- A tip only ever narrows until the next tip. At the player's largest text size the words step a whole pixel, so
	-- the pill's design size does change with its scale: growing back made it shrink again, a new size and a HUD
	-- redraw every frame, on and on (issue 4335).
	want = math.min(want, narrowed)
	if avoid and LiveFlags.isOn(TipLine.CLEAR_FLAG) then
		-- (oneTracker) never under NARROW_MIN of its size: the pieces it keeps clear of are laid out on the same HUD
		-- redraw, so growing back as they moved made it flicker
		want = math.max(want, baseScale * NARROW_MIN)
	end
	narrowed = want
	if math.abs(p.scale.Scale - want) > 0.001 then
		p.scale.Scale = want
	end
end

function TipLine.shown(): GuiObject?
	local p = parts
	return if p and TipLine.isShown() then p.holder else nil
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local shown = TipLine.isShown()
	local current = tip
	p.holder.Visible = shown
		and not (aside and LiveFlags.isOn(TipLine.TRAY_FLAG))
		and not (current ~= nil and current.hidden == true)
	if not shown or current == nil then
		return
	end
	-- (tipLip) the ink back carries the lip, or the old measured lip frame does
	local backed = LiveFlags.isOn(TipLine.LIP_FLAG)
	p.lip.Visible = not backed
	p.back.BackgroundTransparency = if backed then 0 else 1
	p.backPad.PaddingBottom = UDim.new(0, if backed then LIP else 0)
	p.backStroke.Enabled = backed
	p.holder.AutomaticSize = if backed then Enum.AutomaticSize.XY else Enum.AutomaticSize.None
	if backed then
		p.holder.Size = UDim2.fromOffset(0, 0)
	end
	local scale, short = Kit.screenScale()
	local s = if short then SIZES.short else SIZES.full
	-- never drawn smaller than its design size: at the HUD's phone scale (0.75) the words were about 18 px, small
	-- for the one line that says what to do next (Design-Agent on #429: about 26 px on a phone, 30 on a desktop)
	baseScale = math.max(scale, 1)
	if not LiveFlags.isOn(TipLine.CLEAR_FLAG) then
		p.scale.Scale = baseScale
	end
	-- (oneTracker) else fit() alone sets the scale: a reset here on every HUD redraw, then a narrowing in fit(), made
	-- the pill and everything placed under it flicker
	p.count.TextSize = s.count
	p.count.Text = `{current.step} / {current.total}`
	local quiet = LiveFlags.isOn(TipLine.QUIET_FLAG)
	local chip = p.count.Parent
	if chip and chip:IsA("GuiObject") then
		(chip :: GuiObject).Visible = not quiet
	end
	local pad = p.pill:FindFirstChildOfClass("UIPadding") :: UIPadding?
	if pad then
		pad.PaddingLeft = UDim.new(0, if quiet then QUIET_PAD else 8)
	end
	p.say.TextSize = if LiveFlags.isOn(TipLine.BIG_FLAG) then Kit.keepText(s.say) else s.say
	p.say.Text = current.say
	fit()
end

local function changed()
	redraw()
	for _, listener in listeners do
		listener()
	end
end

function TipLine.set(newTip: Tip?)
	tip = newTip
	narrowed = math.huge -- (oneTracker) a new tip starts at its own size
	changed()
end

-- (tipTray) The More tray opened or closed (HUD/SideButtons says so on every redraw).
function TipLine.setAside(on: boolean)
	if aside ~= on then
		aside = on
		changed()
	end
end

function TipLine.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

local function label(name: string, parent: Instance): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Font = Kit.FONT
	text.TextColor3 = Kit.INK
	text.AutomaticSize = Enum.AutomaticSize.XY
	text.Size = UDim2.fromOffset(0, 0)
	text.ZIndex = Z
	Kit.minText(text)
	text.Parent = parent
	return text
end

local function padding(parent: Instance, top: number, right: number, bottom: number, left: number)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, top)
	pad.PaddingRight = UDim.new(0, right)
	pad.PaddingBottom = UDim.new(0, bottom)
	pad.PaddingLeft = UDim.new(0, left)
	pad.Parent = parent
end

function TipLine.build(root: Instance)
	local holder = Instance.new("Frame")
	holder.Name = "TipLine"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 6)
	holder.Size = UDim2.fromOffset(0, 0)
	holder.ZIndex = Z
	holder.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = holder

	-- the lip: an ink copy of the pill's shape, LIP lower and behind it
	local lip = Instance.new("Frame")
	lip.Name = "Lip"
	lip.BackgroundColor3 = Kit.INK
	lip.BorderSizePixel = 0
	lip.Position = UDim2.fromOffset(0, LIP)
	lip.ZIndex = Z
	Kit.corner(lip, UDim.new(0, 22))
	Kit.stroke(lip, STROKE)
	lip.Parent = holder

	-- (tipLip) the pill's ink back: it grows round the pill, LIP deeper, so the lip is the pill's own shape. Clear
	-- and flat with the switch off (the Lip frame above draws it then).
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.BackgroundColor3 = Kit.INK
	back.BackgroundTransparency = 1
	back.BorderSizePixel = 0
	back.AutomaticSize = Enum.AutomaticSize.XY
	back.Size = UDim2.fromOffset(0, 0)
	back.ZIndex = Z
	Kit.corner(back, UDim.new(0, 22))
	local backStroke = Kit.stroke(back, STROKE)
	backStroke.Enabled = false
	local backPad = Instance.new("UIPadding")
	backPad.Parent = back
	back.Parent = holder

	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.BackgroundColor3 = Kit.CREAM
	pill.BorderSizePixel = 0
	pill.AutomaticSize = Enum.AutomaticSize.XY
	pill.Size = UDim2.fromOffset(0, 0)
	pill.ZIndex = Z
	Kit.corner(pill, UDim.new(0, 22))
	Kit.stroke(pill, STROKE)
	padding(pill, 6, 20, 6, 8)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 12)
	list.Parent = pill
	pill.Parent = back

	local chip = Instance.new("Frame")
	chip.Name = "Chip"
	chip.BackgroundColor3 = CHIP_GOLD
	chip.BorderSizePixel = 0
	chip.AutomaticSize = Enum.AutomaticSize.XY
	chip.Size = UDim2.fromOffset(0, 0)
	chip.LayoutOrder = 1
	chip.ZIndex = Z
	Kit.corner(chip, UDim.new(0, 14))
	Kit.stroke(chip, CHIP_STROKE)
	padding(chip, 2, 12, 2, 12)
	chip.Parent = pill
	local count = label("Count", chip)

	local say = label("Say", pill)
	say.LayoutOrder = 2

	parts = {
		holder = holder,
		scale = scale,
		pill = pill,
		lip = lip,
		back = back,
		backPad = backPad,
		backStroke = backStroke,
		count = count,
		say = say,
	}
	-- (settleLoop, issue 4519) fit() scales the pill this listens to
	pill:GetPropertyChangedSignal("AbsoluteSize"):Connect(Settle.wrap(function()
		fit()
		for _, listener in listeners do
			listener()
		end
	end, function(): boolean
		return LiveFlags.isOn(Settle.FLAG)
	end))
	holder.Parent = root
	for _, name in { TipLine.FLAG, HUD_FLAG, TipLine.TRAY_FLAG, TipLine.LIP_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. name)
			:Connect(changed)
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			if not LiveFlags.isOn(TipLine.CLEAR_FLAG) then
				narrowed = math.huge -- another screen, another widest size
			end
			redraw()
		end)
	end
	redraw()
end

return TipLine
