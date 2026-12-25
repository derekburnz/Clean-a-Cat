--!strict
-- BellPill: the Winter Bells count inside the HUD's coin pill, after the coins (switch christmasEvent, issue 2051,
-- Design-Agent's christmas-bells spec: "a bell picture with a number on the HUD next to the coins, only while the
-- event runs"). Under the number a small bar fills with today's bells to the daily cap and a moon shows when it is
-- full, with no words. A red dot on the bell while the booth's gift or a present waits. The whole piece is the event
-- chip: a tap opens the Event Booth window (UI/EventBoothWindow). Nothing opens by itself.
--
--   BellPill.build(pill, order)   makes it once inside the coin pill (a horizontal list), at LayoutOrder `order`
--   BellPill.set(state)           a BellViewRules.Pill
--   BellPill.fit(icon, scale)     the coin icon's design size and the HUD's screen scale, on every HUD redraw
--   BellPill.onPress(fn)          fn() when the player taps it
--
-- Switch hudDeclutter (issue 2713, Derek on dev 2026-12-10: "the bells don't need to show in money maybe a small popup
-- on side every couple times when gaining separate from money that disappears fast and is gentle and then can see it
-- in event shop menu also"): the bells leave the coin pill. Every second gain a small dark chip with the bell and
-- "+N" (the bells since the last chip) shows at the right side, below the goal card's place, and fades out in about
-- two seconds. It is never pressable and never covers a window's middle; the total is in the Event Booth window.
--
-- Switch bellWait (issue 3507, Derek 2026-12-17: "the bell currency pop ups happen right after minigame finish but gets
-- covered by wash recap menu make it wait until after recap menu is closed then show currency changes"): a gain looks
-- again after a short beat; while the recap card or strip is open, or on its way (BellPill.recapComing), the bells
-- collect, and one chip with every held bell shows a moment after the recap closes (BellWaitRules).
--
--   BellPill.recapComing(seconds)   (bellWait) a recap is on its way and shows within `seconds` (RecapController)
--
-- Switch bellBeside (issue 3759, Derek 2026-12-21: "make the +# bells pop up slightly bigger and move it to be beside
-- the money amount up here"): the chip sits just left of the coin pill, its middle on the pill's middle, and follows
-- the pill on every HUD redraw; drawn a quarter bigger (BESIDE). While the coin pill is hidden it keeps the side place.
-- With boostBeside (issue 4298) the coin boost button stands there, so the chip goes left of it, or under that row where
-- the quick menu's one line leaves no room (BoostBesideRules.popDrops).
--
-- Switch bellQuiet (issue 4585, Derek 2026-12-25: "remove the bell pop-ups from washes. It just adds too much bloat"):
-- the chip never shows. Bells are earned as before and the total stays in the Event Booth window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local BellViewRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BellViewRules"))
local BellWaitRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BellWaitRules"))
local BoostBesideRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BoostBesideRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local RoundFill = require(script.Parent.Parent:WaitForChild("RoundFill"))

local BoostSpot = require(script.Parent:WaitForChild("BoostSpot"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local OfferStack = require(script.Parent:WaitForChild("OfferStack"))
local QuestTracker = require(script.Parent:WaitForChild("QuestTracker"))
local TextInk = require(script.Parent.Parent:WaitForChild("TextInk"))

local BellPill = {}

local ICON_SHARE = 0.86 -- the bell's size against the coin's
local TEXT_SHARE = 0.62 -- the number's size against the coin icon's
local GAP = 6 -- design px between the bell and its number
local LEAD = 10 -- design px between the coins' number and the bell
local BAR = Vector2.new(64, 9) -- design px: today's bar
local MOON = 20 -- design px
local DOT = 14 -- design px
local OUTLINE = 6 -- design px: the number's ink outline, both sides
local MIN_TAP = 44 -- real px
local BAR_FILL = Color3.fromHex("E8463A") -- a Christmas red on the cream
local BAR_FULL = Color3.fromHex("FFC94D") -- gold once full
local DOT_RED = Color3.fromHex("FF4D4D")
local POP = table.freeze({
	flag = "hudDeclutter",
	every = 2, -- gains per chip
	height = 34, -- design px
	pic = 26, -- design px
	text = 20, -- design px
	edge = 22, -- design px from the screen's right edge, as the coins
	at = 0.62, -- of the screen's height: the chip's middle, under the goal card and the Starter ad
	hold = 1.2, -- seconds fully shown
	fade = 0.6, -- seconds to fade out
	fill = Color3.fromRGB(18, 18, 21), -- the round icon row's dark
	see = 0.3,
})
local QUIET_FLAG = "bellQuiet" -- the chip never shows
local MENU_HANG = 6 -- design px the quick menu's words and their outline hang under its frame
local BESIDE = table.freeze({
	flag = "bellBeside",
	gap = 10, -- design px between the chip's right end and the coin pill
	height = 42, -- design px: a quarter bigger than POP's
	pic = 34,
	text = 25,
})

type Parts = {
	frame: Frame,
	icon: Frame,
	amount: TextLabel,
	bar: Frame,
	fill: Frame,
	moon: Frame,
	dot: Frame,
	tap: TextButton,
}

local parts: Parts? = nil
local state: BellViewRules.Pill =
	{ shown = false, text = "0", fill = 0, full = false, ready = false }
local iconSize = 48
local scale = 1
local listeners: { () -> () } = {}
local popGains, popBells = 0, 0 -- (hudDeclutter) gains and bells since the last chip
local popRoot: Instance? = nil -- the coin pill's ScreenGui, where the chip goes
local coinPill: Frame? = nil -- (bellBeside) the coin pill the chip sits beside
local popNow: Frame? = nil
local recapDue = -math.huge -- (bellWait) os.clock() until which a recap is on its way
local waiting = false -- (bellWait) a gain is looking for, or waiting out, a recap

-- "1,240" -> 1240; nil for anything else
local function count(text: string): number?
	return tonumber((string.gsub(text, ",", "")))
end

-- (bellBeside) the coin pill, when the chip goes beside it: the switch on and the pill shown
local function besidePill(): Frame?
	local pill = coinPill
	if pill == nil or not LiveFlags.isOn(BESIDE.flag) or not pill.Visible then
		return nil
	end
	local holder = pill.Parent
	if holder == nil or not holder:IsA("GuiObject") then
		return nil
	end
	return pill
end

-- (bellBeside) the chip just left of the coin pill, middles level; placed in the pill's own holder from the two
-- AbsolutePositions, so the top inset and the TV inset count the same for both. A child's Position starts inside
-- the holder's UIPadding (the HUD Root's 96 px sides on a TV, issue 3830), so that padding comes off first.
local function placeBeside(chip: Frame, pill: Frame)
	local holder = pill.Parent :: GuiObject
	local at = pill.AbsolutePosition - holder.AbsolutePosition
	local middle = pill.AbsoluteSize.Y / 2
	local left, _, right, bottom = BoostSpot.box()
	-- (offerBeside, issue 4579) the Starter Pack or the group tile stands left of it: the pop steps past that too
	local offerLeft, _, offerRight, offerBottom = OfferStack.box()
	if offerLeft then
		left = offerLeft
		right = math.max(right, offerRight)
		bottom = math.max(bottom, offerBottom)
	end
	if left then
		local edge = left
		local menu = holder:FindFirstChild("SideButtons")
		local shown = menu ~= nil and menu:IsA("GuiObject") and menu.Visible
		local menuRight = if shown
			then (menu :: GuiObject).AbsolutePosition.X + (menu :: GuiObject).AbsoluteSize.X
			else nil
		local size = chip.AbsoluteSize
		if BoostBesideRules.popDrops(edge - BESIDE.gap * scale, size.X, menuRight) then
			-- under the button's row, left of the goal card
			local card = QuestTracker.box()
			edge = right
			if card and card.Visible and card.AbsoluteSize.Y > 0 then
				edge = math.min(edge, card.AbsolutePosition.X)
			end
			-- the menu's words hang a little under its frame
			local under = math.max(
				bottom,
				(menu :: GuiObject).AbsolutePosition.Y
					+ (menu :: GuiObject).AbsoluteSize.Y
					+ MENU_HANG * scale
			)
			middle = under - pill.AbsolutePosition.Y + BoostBesideRules.POP_CLEAR + size.Y / 2
		end
		at = Vector2.new(edge - holder.AbsolutePosition.X, at.Y)
	end
	local pad = holder:FindFirstChildOfClass("UIPadding")
	if pad then
		local size = holder.AbsoluteSize
		at -= Vector2.new(
			pad.PaddingLeft.Offset + pad.PaddingLeft.Scale * size.X,
			pad.PaddingTop.Offset + pad.PaddingTop.Scale * size.Y
		)
	end
	chip.Position = UDim2.fromOffset(at.X - BESIDE.gap * scale, at.Y + middle)
end

-- (hudDeclutter) the gentle "+N" chip at the right side, gone in about two seconds
local function pop(bells: number)
	local gui = popRoot
	if gui == nil then
		return
	end
	local pill = besidePill()
	local height = if pill then BESIDE.height else POP.height
	local pic = if pill then BESIDE.pic else POP.pic
	local textSize = if pill then BESIDE.text else POP.text
	local old = popNow
	if old then
		old:Destroy()
	end
	local chip = Instance.new("Frame")
	chip.Name = "BellPop"
	chip.AnchorPoint = Vector2.new(1, 0.5)
	chip.Position = UDim2.new(1, -POP.edge * scale, POP.at, 0)
	chip.AutomaticSize = Enum.AutomaticSize.X
	chip.Size = UDim2.fromOffset(0, height)
	chip.BackgroundColor3 = POP.fill
	chip.BackgroundTransparency = POP.see
	chip.Active = false
	Kit.corner(chip, UDim.new(0.5, 0))
	local chipScale = Instance.new("UIScale")
	chipScale.Scale = scale
	chipScale.Parent = chip
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 12)
	pad.Parent = chip
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = chip
	local bell = Instance.new("Frame")
	bell.Name = "Bell"
	bell.BackgroundTransparency = 1
	bell.Size = UDim2.fromOffset(pic, pic)
	bell.LayoutOrder = 1
	bell.Parent = chip
	Icons.draw(BellViewRules.BELL_ICON, bell)
	local words = Instance.new("TextLabel")
	words.Name = "Gain"
	words.BackgroundTransparency = 1
	words.AutomaticSize = Enum.AutomaticSize.X
	words.Size = UDim2.fromOffset(0, height)
	words.Font = Kit.FONT
	words.TextSize = textSize
	words.TextColor3 = Kit.WHITE
	words.Text = `+{bells}`
	words.LayoutOrder = 2
	words.Parent = chip
	if pill then
		chip:SetAttribute("Beside", true)
		placeBeside(chip, pill)
		chip.Parent = pill.Parent
		-- (boostBeside) again once its width is known: whether it fits beside the button depends on it
		chip:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			placeBeside(chip, pill)
		end)
	else
		chip.Parent = gui
	end
	popNow = chip
	task.delay(POP.hold, function()
		if popNow ~= chip then
			return
		end
		local info = TweenInfo.new(POP.fade, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		TweenService:Create(chip, info, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(words, info, { TextTransparency = 1 }):Play()
		for _, piece in bell:GetDescendants() do
			if piece:IsA("ImageLabel") then
				TweenService:Create(piece, info, { ImageTransparency = 1 }):Play()
			elseif piece:IsA("TextLabel") then
				TweenService:Create(piece, info, { TextTransparency = 1 }):Play()
			end
		end
		task.delay(POP.fade, function()
			if popNow == chip then
				popNow = nil
			end
			chip:Destroy()
		end)
	end)
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local away = LiveFlags.isOn(POP.flag) -- (hudDeclutter) the bells leave the coin pill
	p.frame.Visible = state.shown and not away
	if not state.shown or away then
		return
	end
	local height = iconSize
	local bell = math.floor(iconSize * ICON_SHARE)
	local text = math.floor(iconSize * TEXT_SHARE)
	p.icon.Size = UDim2.fromOffset(bell, bell)
	p.icon.Position = UDim2.fromOffset(LEAD, height / 2)
	p.dot.Size = UDim2.fromOffset(DOT, DOT)
	p.dot.Visible = state.ready
	p.amount.Text = state.text
	p.amount.TextSize = text
	local left = LEAD + bell + GAP
	-- (textInk) a thicker outline reaches higher: the number sits lower by as much, clear of the pill's round end
	local edge = TextInk.edge(text, OUTLINE / 2)
	p.amount.Position = UDim2.fromOffset(left, -2 + math.max(0, edge - OUTLINE / 2))
	p.bar.Position = UDim2.fromOffset(left, height - BAR.Y - 2)
	p.bar.Size = UDim2.fromOffset(BAR.X, BAR.Y)
	RoundFill.set(p.fill, state.fill) -- (barRound) inside the round ends
	p.fill.Visible = state.fill > 0
	p.fill.BackgroundColor3 = if state.full then BAR_FULL else BAR_FILL
	p.moon.Visible = state.full
	p.moon.Size = UDim2.fromOffset(MOON, MOON)
	p.moon.Position = UDim2.fromOffset(left + BAR.X + 4, height - BAR.Y / 2 - 2)
	local words = TextService:GetTextSize(state.text, text, Kit.FONT, Vector2.new(10000, 1000)).X
	-- (textInk) the number's outline grows with its size: room for it both sides
	local right = math.max(words + 2 * edge, BAR.X + (if state.full then MOON + 4 else 0))
	p.frame.Size = UDim2.fromOffset(left + right, height)
	-- a real 44 px tall tap area however small the pill is drawn
	p.tap.Size = UDim2.new(1, 8, 0, math.max(height + 8, math.ceil(MIN_TAP / math.max(scale, 0.1))))
	p.tap:SetAttribute("Says", `{state.text} bells`)
end

-- (bellWait) after a gain: a beat, then wait while a recap is open or on its way, then the chip. Required here, not
-- at the top: UI/Recap is only needed with the switch on.
local function waitForRecap()
	waiting = true
	task.spawn(function()
		local Recap = require(script.Parent.Parent:WaitForChild("Recap")) :: any
		task.wait(BellWaitRules.BEAT)
		local waited, held = 0, false
		while
			BellWaitRules.waits(
				Recap.isOpen(),
				os.clock() < recapDue,
				waited,
				LiveFlags.isOn(BellWaitRules.FLAG)
			)
		do
			held = true
			waited += task.wait(0.1)
		end
		if held then
			task.wait(BellWaitRules.AFTER)
		end
		waiting = false
		if BellWaitRules.shows(popGains, POP.every, held) then
			pop(popBells)
			popGains, popBells = 0, 0
		end
	end)
end

function BellPill.recapComing(seconds: number)
	recapDue = math.max(recapDue, os.clock() + seconds)
end

function BellPill.set(new: BellViewRules.Pill)
	-- (hudDeclutter) every POP.every gains, the chip with the bells since the last one
	local was, now = count(state.text), count(new.text)
	local pops = LiveFlags.isOn(POP.flag) and not LiveFlags.isOn(QUIET_FLAG)
	if state.shown and new.shown and was and now and now > was and pops then
		popGains += 1
		popBells += now - was
		if LiveFlags.isOn(BellWaitRules.FLAG) then
			if not waiting then
				waitForRecap()
			end
		elseif popGains >= POP.every then
			pop(popBells)
			popGains, popBells = 0, 0
		end
	end
	state = new
	redraw()
end

function BellPill.fit(icon: number, screenScale: number)
	iconSize, scale = icon, screenScale
	redraw()
	-- (bellBeside) a live chip follows the pill as the HUD lays out again
	local chip, pill = popNow, coinPill
	if chip and pill and chip:GetAttribute("Beside") and chip.Parent == pill.Parent then
		local scaler = chip:FindFirstChildOfClass("UIScale") :: UIScale?
		if scaler then
			scaler.Scale = scale
		end
		placeBeside(chip, pill)
	end
end

function BellPill.onPress(fn: () -> ())
	table.insert(listeners, fn)
end

function BellPill.build(pill: Frame, order: number)
	local frame = Instance.new("Frame")
	frame.Name = "Bells"
	popRoot = pill:FindFirstAncestorOfClass("ScreenGui")
	coinPill = pill
	frame.BackgroundTransparency = 1
	frame.LayoutOrder = order
	frame.Visible = false
	frame.Parent = pill

	local icon = Instance.new("Frame")
	icon.Name = "BellIcon"
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Parent = frame
	Icons.draw(BellViewRules.BELL_ICON, icon)

	local dot = Instance.new("Frame")
	dot.Name = "Ready"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.9, 0.12)
	dot.BackgroundColor3 = DOT_RED
	dot.Visible = false
	dot.ZIndex = 3
	Kit.corner(dot, UDim.new(0.5, 0))
	Kit.stroke(dot, 2)
	dot.Parent = icon

	local amount = Kit.outlined("Amount", frame)
	amount.TextXAlignment = Enum.TextXAlignment.Left

	local bar = Instance.new("Frame")
	bar.Name = "Today"
	bar.BackgroundColor3 = Kit.WHITE
	Kit.corner(bar, UDim.new(0.5, 0))
	Kit.stroke(bar, 2)
	bar.Parent = frame
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = BAR_FILL
	Kit.corner(fill, UDim.new(0.5, 0))
	fill.Parent = bar

	local moon = Instance.new("Frame")
	moon.Name = "Moon"
	moon.BackgroundTransparency = 1
	moon.AnchorPoint = Vector2.new(0, 0.5)
	moon.Visible = false
	moon.Parent = frame
	Icons.draw(BellViewRules.MOON_ICON, moon)

	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.BackgroundTransparency = 1
	tap.AnchorPoint = Vector2.new(0.5, 0.5)
	tap.Position = UDim2.fromScale(0.5, 0.5)
	tap.ZIndex = 4
	tap.Parent = frame
	tap.Activated:Connect(function()
		if state.shown then
			for _, fn in listeners do
				task.spawn(fn)
			end
		end
	end)

	parts = {
		frame = frame,
		icon = icon,
		amount = amount,
		bar = bar,
		fill = fill,
		moon = moon,
		dot = dot,
		tap = tap,
	}
	redraw()
end

return BellPill
