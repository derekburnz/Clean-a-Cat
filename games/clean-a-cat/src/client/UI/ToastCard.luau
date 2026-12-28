--!strict
-- ToastCard: the look of the short notices (UI.toast, the server's Notice). With the switch toastCards (issue 877;
-- the owner on 2026-11-26: "the long bars across screen suck ... figure out a better ui design for popups and make it
-- look clean") a notice is a small card, not a bar across the screen:
--   * as wide as its words (at most MAX_W design px), at the top right under Roblox's top bar, so it never covers the
--     wash's meter and step line in the middle or the prompts in the world;
--   * cream with the ink outline and ink words, and a coloured tab at its left by type: mint for a reward (a notice
--     that starts with "+" or says "is yours" or "is ready"), peach for a "not yet" (warning), lilac for news;
--   * a picture in the tab (issue 1024): the cat's or pet's round portrait when the notice names one, else the icon of
--     what it gives (a crate, a gift, a bow, coins; ToastRules.pictureOf);
--   * left of anything else at the top right in its band (the coin pill, the friend tag, the starter pack ad), so it
--     never covers them (issue 925).
-- Off, it is the old dark bar. Design-Agent, 2026-11-26.
-- With toastMiddle as well (issue 1385; Derek, 2026-11-30: "the need # coins pop ups ... in top right of screen are off
-- centred and hard to see maybe put them in the middle of screen more with a little bubble") the card is a round
-- bubble centred across the screen a little above the middle, with bigger words, and it pops in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PopSteadyRules = require(Shared:WaitForChild("PopSteadyRules"))
local ToastRules = require(Shared:WaitForChild("ToastRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))

local ToastCard = {}

local DARK = Color3.fromRGB(30, 30, 30)
local DARK_WARNING = Color3.fromRGB(150, 60, 20)
local TAB: { [string]: Color3 } = {
	reward = Color3.fromHex("6FD8A8"),
	warning = Color3.fromHex("FFB38F"),
	news = Color3.fromHex("CDB8FF"),
	rare = Color3.fromHex("FFD23F"), -- (rareShout, issue 2057) gold: someone's Legendary
}
local TEXT_SIZE = 17
local MAX_W = 340 -- design px: the card's widest
local TAB_W = 40 -- px: the coloured tab at the left, the portrait in it
local ICON = 30
local SIDE = 14 -- px of room right of the words
local EDGE = 16 -- px from the screen's right edge
local TOP = 64 -- px from the top: under Roblox's top bar row
local GAP = 10 -- px between the card and a piece it moves left of
ToastCard.MIDDLE_FLAG = "toastMiddle"
local MIDDLE_TEXT = 21 -- px: the bubble's words (toastMiddle)
local MIDDLE_Y = 0.36 -- of the screen's height: the bubble's middle, a little above the player
local MIDDLE_W = 380 -- design px: the bubble's widest; clear of the left buttons on a small phone
local BASE_H = 40 -- px: the label's height as UI/init makes it; the bubble's changes are undone from these
local BASE_RADIUS = 10 -- px: the label's corner as UI/init makes it
local MIDDLE_H = 48 -- px: the bubble's least height; it grows when its words wrap
-- (toastTop, issue 1513; Derek 2026-12-02: "move all bubble popups up on middle of screen and make them briefer not
-- hovering above head") with toastMiddle as well, the bubble sits at the top middle, under Roblox's top bar and below
-- anything already there in its column (the wash meter, the coin pill on a narrow phone), and shows for less time.
ToastCard.TOP_FLAG = "toastTop"
local TOP_SECONDS = 3 -- seconds a notice shows with toastTop
local TOP_SHORT = 1.5 -- seconds before it gives way to a waiting one
-- (shortEvery, issue 4017) A refusal ("700 more coins for the Diamond wallpaper") answers a tap inside a window, but
-- it stood behind the window (Window's layers are at 10), so the tap looked dead: it comes in front. News stays behind.
local OVER_WINDOW = 40
local TOP_NAMES = { "WashMeter" } -- top middle pieces the bubble drops below, found under the root by name
-- (switch toastUnderTip; Sync-Agent's run on dev cbd4d45: "while the 1/3 Open the box pill is up, it covers the supply
-- toast completely") The tutorial's tip line (UI/HUD/TipLine) has the same spot at the top middle and draws over the
-- bubble. With the switch on the bubble drops below the tip's pill while the tip shows.
ToastCard.TIP_FLAG = "toastUnderTip"
local TOP_GAP = 8 -- px from the root's top: the same line as the coin pill
-- (switch toastNear, issue 1997, Derek 2026-12-07: "make these popups closer to the middle of your screen so easier
-- to see") with toastTop the bubble's top sits NEAR_Y down the screen: clear of the top row, above the player's head,
-- and still pushed below anything in its column.
ToastCard.NEAR_FLAG = "toastNear"
local NEAR_Y = 0.24 -- of the screen's height: the bubble's top
-- (switch toastPlain) Derek, 2026-12-22: "fix the popups having this weird plain pink side on the left". A notice with
-- no picture had its tab all the same, an empty block of colour. With the switch on it is only its words, centred.
ToastCard.PLAIN_FLAG = "toastPlain"
local PLAIN_SIDE = 20 -- px of room each side of the words of a notice with no picture
-- (switch popSteady, issue 4757) The bubble's line breaks are set once, from the words as shown ("Press" is wider than
-- the "Tap" that was sent) and as tall as the player's text size draws them, so no word drops to a new line while the
-- bubble grows, and two lines are about as long as each other.
local POP = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- The card's type for a notice (ToastRules, pure and covered by its spec).
ToastCard.lookOf = ToastRules.lookOf
-- The big reward popup's switch and words (UI/RewardPop, issue 1024).
ToastCard.POP_FLAG = ToastRules.POP_FLAG
function ToastCard.popOf(text: string, kind: ("info" | "warning")?): ToastRules.Pop?
	return ToastRules.popOf(text, kind, LiveFlags.isOn)
end

-- True when a cat or pet called `name` has a portrait.
function ToastCard.isPortrait(name: string): boolean
	return Portraits.imageFor(name) ~= ""
end

-- The picture for a notice (issue 1024): the portrait of the cat or pet it names, else the icon of what it gives.
function ToastCard.pictureOf(text: string, icon: string?): ToastRules.Picture?
	local picture = ToastRules.pictureOf(text, icon, ToastCard.isPortrait, LiveFlags.isOn)
	if
		picture
		and picture.kind == "icon"
		and picture.name == icon
		and not Icons.has(picture.name)
	then
		return nil -- (popRight) a cat or pet with no portrait yet: no picture, never a "?" stand-in
	end
	return picture
end

local function child<T>(parent: Instance, name: string, class: string): T
	local found = parent:FindFirstChild(name)
	if found then
		return (found :: any) :: T
	end
	local made = Instance.new(class)
	made.Name = name
	made.Parent = parent
	return (made :: any) :: T
end

-- Px from the screen's right edge the card's right edge sits at: EDGE, or left of the furthest left of `around` (the
-- pieces at the top right) that shares the card's rows from `top` to `bottom` (px within `root`).
local function rightGap(
	root: GuiObject?,
	around: { GuiObject },
	top: number,
	bottom: number
): number
	local gap = EDGE
	if root == nil then
		return gap
	end
	local rootX, rootY = root.AbsolutePosition.X, root.AbsolutePosition.Y
	local rootRight = rootX + root.AbsoluteSize.X
	for _, piece in around do
		local y0 = piece.AbsolutePosition.Y - rootY
		local y1 = y0 + piece.AbsoluteSize.Y
		if piece.Visible and piece.AbsoluteSize.X > 0 and y0 < bottom and y1 > top then
			gap = math.max(gap, rootRight - piece.AbsolutePosition.X + GAP)
		end
	end
	return gap
end

-- How long a notice shows, and how long before it gives way to a waiting one: `seconds` and `short` as given, briefer
-- with toastMiddle and toastTop. A Legendary banner (switch rareShout, `text` given) always shows its 4 s.
function ToastCard.times(seconds: number, short: number, text: string?): (number, number)
	if LiveFlags.isOn(ToastCard.MIDDLE_FLAG) and LiveFlags.isOn(ToastCard.TOP_FLAG) then
		seconds, short = TOP_SECONDS, TOP_SHORT
	end
	if text ~= nil then
		return ToastRules.times(text, seconds, short)
	end
	return seconds, short
end

-- (toastTop) The bubble's top, in px from the root's top: TOP_GAP, pushed down below every visible piece of `pieces` that
-- shares its column (x from `left` to `right`, both from the root's left) and would meet it.
local function topBelow(
	root: GuiObject?,
	pieces: { GuiObject },
	left: number,
	right: number,
	height: number
): number
	local top = TOP_GAP
	if root == nil then
		return top
	end
	local rootX, rootY = root.AbsolutePosition.X, root.AbsolutePosition.Y
	for _ = 1, 3 do -- a piece pushed past can put the bubble against another; three rounds settle it
		local moved = false
		for _, piece in pieces do
			local x0 = piece.AbsolutePosition.X - rootX
			local x1 = x0 + piece.AbsoluteSize.X
			local y0 = piece.AbsolutePosition.Y - rootY
			local y1 = y0 + piece.AbsoluteSize.Y
			if
				piece.Visible
				and piece.AbsoluteSize.X > 0
				and x0 < right
				and x1 > left
				and y0 < top + height
				and y1 + GAP > top
			then
				top = y1 + GAP
				moved = true
			end
		end
		if not moved then
			break
		end
	end
	return top
end

-- Sets `label` (the toast) for one notice of `kind`, about the cat named `icon` when given; `around` are the pieces at
-- the top right it keeps clear of.
function ToastCard.style(
	label: TextLabel,
	text: string,
	kind: ("info" | "warning")?,
	icon: string?,
	around: { GuiObject }?
)
	local on = LiveFlags.isOn(ToastRules.FLAG)
	label.ZIndex = if kind == "warning" and LiveFlags.isOn("shortEvery") then OVER_WINDOW else 1
	local stroke = child(label, "Outline", "UIStroke") :: UIStroke
	local pad = child(label, "Room", "UIPadding") :: UIPadding
	local tab = child(label, "Tab", "Frame") :: Frame
	local face = child(tab, "Icon", "ImageLabel") :: ImageLabel
	local thing = child(tab, "Thing", "Frame") :: Frame -- an icon's holder (Icons.draw fills it)
	local base = label:FindFirstChildOfClass("UICorner") :: UICorner?
	if base then
		base.CornerRadius = UDim.new(0, BASE_RADIUS) -- (toastMiddle off undoes the bubble's round ends)
	end
	label.Size = UDim2.new(label.Size.X.Scale, label.Size.X.Offset, 0, BASE_H)
	local oldPop = label:FindFirstChild("Pop") :: UIScale?
	if oldPop then
		oldPop.Scale = 1
	end
	if not on then
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(0.5, 0, 0, 70)
		label.Size = UDim2.new(0.8, 0, 0, label.Size.Y.Offset)
		label.BackgroundColor3 = if kind == "warning" then DARK_WARNING else DARK
		label.TextColor3 = Kit.WHITE
		label.Font = Enum.Font.GothamMedium
		label.TextSize = 18
		label.TextXAlignment = Enum.TextXAlignment.Center
		stroke.Enabled = false
		tab.Visible = false
		thing.Visible = false
		pad.PaddingLeft = UDim.new(0, 0)
		pad.PaddingRight = UDim.new(0, 0)
		return
	end
	local look: string = ToastCard.lookOf(text, kind)
	local picture = ToastCard.pictureOf(text, icon)
	local image = if picture and picture.kind == "portrait"
		then Portraits.imageFor(picture.name)
		else ""
	local plain = picture == nil and LiveFlags.isOn(ToastCard.PLAIN_FLAG)
	local padLeft = if plain then PLAIN_SIDE else TAB_W + 10
	local padRight = if plain then PLAIN_SIDE else SIDE
	local middle = LiveFlags.isOn(ToastCard.MIDDLE_FLAG)
	local textSize = if middle then MIDDLE_TEXT else TEXT_SIZE
	label.Font = Kit.FONT
	label.TextSize = textSize
	label.TextColor3 = Kit.INK
	label.TextXAlignment = if plain then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	label.BackgroundColor3 = Kit.CREAM
	label.BackgroundTransparency = 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Kit.INK
	stroke.Thickness = 2.5
	stroke.Enabled = true
	-- as wide as the words on one line, wrapping past MAX_W
	local parent = label.Parent
	local root: GuiObject? = if parent and parent:IsA("GuiObject") then parent :: GuiObject else nil
	local widest = MAX_W
	if middle then
		-- the bubble: centred, so it stays as clear of each side as the top right pieces in its row need (a small
		-- phone's starter ad), and never under 220 px
		local screenW = if root then root.AbsoluteSize.X else 0
		local screenH = if root then root.AbsoluteSize.Y else 0
		local rowY = screenH * MIDDLE_Y
		local clear = rightGap(root, around or {}, rowY - MIDDLE_H, rowY + MIDDLE_H)
		widest = if screenW > 0
			then math.max(220, math.min(MIDDLE_W, screenW - 2 * clear))
			else MIDDLE_W
	end
	local said = if label.Text ~= "" then label.Text else text
	-- the words broken into lines in a card at most `most` wide, their size, and the card's width around them
	local function broken(most: number): (string?, Vector2, number)
		local room = most - padLeft - padRight -- the words' own width inside the card's padding
		local words = TextService:GetTextSize(text, textSize, Kit.FONT, Vector2.new(room, 1000))
		local shown: string? = nil
		if middle and LiveFlags.isOn(PopSteadyRules.FLAG) then
			local added = Comfort.textAdded(1)
			local size = PopSteadyRules.measureSize(textSize, added)
			local function measure(line: string): number
				return TextService:GetTextSize(line, size, Kit.FONT, Vector2.new(10000, 1000)).X
			end
			local lines = PopSteadyRules.lines(said, room - 8, measure)
			local longest = 0
			for _, line in lines do
				longest = math.max(longest, measure(line))
			end
			shown = table.concat(lines, "\n")
			words = Vector2.new(longest, #lines * (textSize + added) * PopSteadyRules.LINE)
		end
		-- (a little slack: no early wrap)
		return shown,
			words,
			math.min(words.X + (if middle then 8 else 2), room) + padLeft + padRight
	end
	local shown, words, width = broken(widest)
	local right = rightGap(root, around or {}, TOP, TOP + math.max(label.Size.Y.Offset, 40))
	label.AnchorPoint = Vector2.new(1, 0)
	label.Position = UDim2.new(1, -right, 0, TOP)
	label.Size = UDim2.fromOffset(width, label.Size.Y.Offset)
	local pop = child(label, "Pop", "UIScale") :: UIScale
	local bubble = label:FindFirstChildOfClass("UICorner") :: UICorner?
	if middle then
		-- (toastMiddle) the bubble: centred, a little above the middle, round ends, and a quick pop in
		local height = math.max(MIDDLE_H, math.ceil(words.Y) + 16)
		if LiveFlags.isOn(ToastCard.TOP_FLAG) then
			-- (toastTop) the top middle, below the wash meter and anything at the top right that reaches the column
			local pieces: { GuiObject } = table.clone(around or {})
			if root then
				for _, name in TOP_NAMES do
					local found = root:FindFirstChild(name, true)
					if found and found:IsA("GuiObject") then
						table.insert(pieces, found :: GuiObject)
					end
				end
				if LiveFlags.isOn(ToastCard.TIP_FLAG) then
					-- the tip's holder has no size of its own and hides as a whole, so its pill and the lip under the
					-- pill are the pieces
					local tip = root:FindFirstChild("TipLine", true)
					if tip and tip:IsA("GuiObject") and (tip :: GuiObject).Visible then
						for _, name in { "Pill", "Lip" } do
							local part = tip:FindFirstChild(name)
							if part and part:IsA("GuiObject") then
								table.insert(pieces, part :: GuiObject)
							end
						end
					end
				end
			end
			local screen = if root then root.AbsoluteSize else Vector2.zero
			local start = if LiveFlags.isOn(ToastCard.NEAR_FLAG)
				then math.floor(screen.Y * NEAR_Y)
				else 0
			local function topOf(wide: number, high: number): number
				local middleX = screen.X / 2
				return math.max(
					topBelow(root, pieces, middleX - wide / 2, middleX + wide / 2, high),
					start
				)
			end
			local top = topOf(width, height)
			if root and top > math.max(TOP_GAP, start) then
				-- (issue 5038) made narrow to stand beside the Starter Pack's pile, it still met it and went under it, and
				-- with Roblox's largest text it was too tall to end on the screen: under it there is room for its full width
				local wideShown, wideWords, wide =
					broken(math.max(widest, math.min(MIDDLE_W, screen.X - 2 * EDGE)))
				local wideHigh = math.max(MIDDLE_H, math.ceil(wideWords.Y) + 16)
				local wideTop = topOf(wide, wideHigh)
				if wideTop + wideHigh < top + height then
					shown, width, height, top = wideShown, wide, wideHigh, wideTop
				end
				-- whatever stands in its column, all of it stays on the screen
				top = math.max(TOP_GAP, math.min(top, screen.Y - height - TOP_GAP))
			end
			label.AnchorPoint = Vector2.new(0.5, 0)
			label.Position = UDim2.new(0.5, 0, 0, top)
		else
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.Position = UDim2.fromScale(0.5, MIDDLE_Y)
		end
		label.Size = UDim2.fromOffset(width, height)
		if shown then
			label.Text = shown
		end
		if bubble then
			bubble.CornerRadius = UDim.new(0, 18)
		end
		stroke.Thickness = 3
		if Comfort.reducedMotion() then
			pop.Scale = 1
		else
			pop.Scale = 0.8
			TweenService:Create(pop, POP, { Scale = 1 }):Play()
		end
	else
		pop.Scale = 1
	end
	pad.PaddingLeft = UDim.new(0, padLeft)
	pad.PaddingRight = UDim.new(0, padRight)
	tab.Visible = not plain
	tab.BackgroundColor3 = TAB[look]
	tab.BorderSizePixel = 0
	tab.Position = UDim2.fromOffset(-(TAB_W + 10), 0)
	tab.Size = UDim2.new(0, TAB_W, 1, 0)
	local corner = label:FindFirstChildOfClass("UICorner")
	local round = child(tab, "Round", "UICorner") :: UICorner
	round.CornerRadius = if corner then corner.CornerRadius else UDim.new(0, 10)
	face.Visible = image ~= ""
	face.Image = image
	face.BackgroundColor3 = Kit.WHITE
	face.BorderSizePixel = 0
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.fromOffset(ICON, ICON)
	local faceRound = child(face, "Round", "UICorner") :: UICorner
	faceRound.CornerRadius = UDim.new(0.5, 0)
	thing.BackgroundTransparency = 1
	thing.AnchorPoint = Vector2.new(0.5, 0.5)
	thing.Position = UDim2.fromScale(0.5, 0.5)
	thing.Size = UDim2.fromOffset(ICON, ICON)
	thing.Visible = picture ~= nil and picture.kind == "icon"
	if picture and picture.kind == "icon" then
		Icons.draw(picture.name, thing)
	end
end

return ToastCard
