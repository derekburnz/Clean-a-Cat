--!strict
-- BellIntroCard (switch bellIntro, issue 3393; Derek, 2026-12-16: "can have a loading skip button in bottom right so
-- people can see that they can almost skip"). What the Event Booth intro scene draws over the camera shot: a small
-- soft card with two lines, each a picture and a few words (a bell: wash cats to earn bells; the Snow Globe: spin it
-- at the Event Booth), and Skip at the bottom right, drawn as the loading screen's Skip (white pill, pink lip, berry
-- ink, a pink disc with two white arrows). A bar inside Skip fills as the scene runs, so a player sees it is nearly
-- over; Skip works from the first frame, by tap, or B or A on a controller. Nothing here fires a remote or decides
-- anything: BellIntroController owns the scene and calls these.
--
--   BellIntroCard.new(playerGui, onSkip) -> Card   draws it; onSkip() on a tap or B or A (at most once)
--   card.setFill(share)                            the Skip bar, 0 to 1
--   card.destroy()                                 takes it away
--   BellIntroCard.show(playerGui, share?)          frozen for the UI gate; nil share takes it away
--
-- Steady Skip (switch skipSteady, issue 3785; Derek, 2026-12-21: "skip button keep stretching and teleporting across
-- screen"): the bar along Skip's foot was sized as a share of a lip that grew to fit its children, so each frame the
-- lip grew to the bar and the bar to the lip, and Skip, held by its right edge, stretched left over the card. With the
-- switch on Skip's pieces get fixed sizes measured from the word, and the card moves left (or up, on a narrow screen)
-- so it never sits under Skip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellIntroRules = require(Shared:WaitForChild("BellIntroRules"))
local BellViewRules = require(Shared:WaitForChild("BellViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LoadingScreenRules = require(Shared:WaitForChild("LoadingScreenRules"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local BellIntroCard = {}

export type Card = { setFill: (share: number) -> (), destroy: () -> () }

local INK = Color3.fromHex("662E37")
local PINK_TOP = Color3.fromHex("FF8FB4")
local PINK_BOTTOM = Color3.fromHex("EC5F8D")
local PINK_SOFT = Color3.fromHex("FFE3EC")
local PAPER = Color3.fromHex("FFF9F2")
local ORDER = 900 -- over the HUD, under the loading screen (1100)
local EDGE = 22 -- design px from the screen's right and bottom edges, as the HUD's own
local TAP = 64 -- design px: Skip's tap pad, 48 real px at the smallest scale
local PILL = 58
local LIP = 4
local WORD = 28
local DISC = 34
local BAR_H = 6
local ROW = 52 -- design px: a line's height
local PIC = 44
local LINE_WORD = 24
local CARD_W = 400
local NAME = "BellIntro"
local STEADY_FLAG = "skipSteady"
local GAP = 12 -- (skipSteady) design px between the card and Skip

local function frame(name: string, parent: Instance, colour: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = colour
	f.BorderSizePixel = 0
	f.Active = false
	f.Parent = parent
	return f
end

local function round(parent: Instance, radius: UDim?)
	Kit.corner(parent, radius or UDim.new(0.5, 0))
end

-- one line of the card: a picture and a few words
local function line(card: Frame, order: number, icon: string, text: string)
	local row = frame("Line", card, PAPER)
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, ROW)
	local holder = frame("Picture", row, PAPER)
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(PIC, PIC)
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.Position = UDim2.fromScale(0, 0.5)
	Icons.draw(icon, holder)
	local words = Instance.new("TextLabel")
	words.Name = "Words"
	words.BackgroundTransparency = 1
	words.AnchorPoint = Vector2.new(0, 0.5)
	words.Position = UDim2.new(0, PIC + 10, 0.5, 0)
	words.Size = UDim2.new(1, -(PIC + 10), 1, 0)
	words.Font = Kit.FONT
	words.Text = text
	words.TextSize = LINE_WORD
	words.TextColor3 = INK
	words.TextXAlignment = Enum.TextXAlignment.Left
	words.TextWrapped = true
	words.Active = false
	words.Parent = row
	Kit.minText(words)
end

local function disc(parent: Instance)
	local d = frame("Arrows", parent, PINK_BOTTOM)
	d.Size = UDim2.fromOffset(DISC, DISC)
	d.LayoutOrder = 2
	round(d)
	for _, x in { -4, 5 } do
		for i, angle in { 45, -45 } do
			local bar = frame("Bar", d, Kit.WHITE)
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Position = UDim2.new(0.5, x, 0.5, if i == 1 then -3 else 3)
			bar.Size = UDim2.fromOffset(10, 4)
			bar.Rotation = angle
			round(bar)
		end
	end
end

-- Skip: a tap pad around a white pill on a pink lip, with a bar along the pill's foot that fills with the scene
local function skipButton(
	root: Frame,
	onSkip: () -> ()
): ((share: number) -> (), { RBXScriptConnection }, number)
	local steady = LiveFlags.isOn(STEADY_FLAG)
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.Text = ""
	skip.AutoButtonColor = false
	skip.BackgroundTransparency = 1
	skip.AnchorPoint = Vector2.new(1, 1)
	skip.Position = UDim2.new(1, -EDGE, 1, -EDGE)
	skip.Size = UDim2.fromOffset(0, TAP)
	skip.AutomaticSize = Enum.AutomaticSize.X
	skip.Parent = root
	local pillHeight = PILL + 2 * Kit.textGrow(WORD)
	local lip = frame("Lip", skip, PINK_BOTTOM)
	lip.AnchorPoint = Vector2.new(0, 0.5)
	lip.Position = UDim2.fromScale(0, 0.5)
	lip.Size = UDim2.fromOffset(0, pillHeight + LIP)
	lip.AutomaticSize = Enum.AutomaticSize.X
	round(lip, UDim.new(0, pillHeight / 2))
	local rim = Instance.new("UIStroke")
	rim.Thickness = 2
	rim.Color = PINK_BOTTOM
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = lip
	local pill = frame("Pill", lip, Kit.WHITE)
	pill.Size = UDim2.fromOffset(0, pillHeight)
	pill.AutomaticSize = Enum.AutomaticSize.X
	round(pill, UDim.new(0, pillHeight / 2))
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 18)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = pill
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 8)
	row.Parent = pill
	local word = Instance.new("TextLabel")
	word.Name = "Word"
	word.BackgroundTransparency = 1
	word.Font = Kit.FONT
	word.Text = "Skip"
	word.TextSize = Kit.pillText(WORD, pillHeight, 0)
	word.TextColor3 = INK
	word.Size = UDim2.new(0, 0, 1, -10)
	word.AutomaticSize = Enum.AutomaticSize.X
	word.LayoutOrder = 1
	word.Active = false
	word.Parent = pill
	disc(pill)
	-- (skipSteady) fixed sizes from the word's width (with room for a real phone's wider letters), so nothing below
	-- grows to fit a child that is sized from it
	local width = 0
	if steady then
		local wide =
			TextService:GetTextSize(word.Text, word.TextSize, Kit.FONT, Vector2.new(10000, 1000)).X
		local wordWidth = math.ceil(wide * 1.2)
		width = 18 + wordWidth + 8 + DISC + 8
		skip.AutomaticSize = Enum.AutomaticSize.None
		skip.Size = UDim2.fromOffset(width, TAP)
		lip.AutomaticSize = Enum.AutomaticSize.None
		lip.Size = UDim2.fromOffset(width, pillHeight + LIP)
		pill.AutomaticSize = Enum.AutomaticSize.None
		pill.Size = UDim2.fromOffset(width, pillHeight)
		word.AutomaticSize = Enum.AutomaticSize.None
		word.Size = UDim2.new(0, wordWidth, 1, -10)
	end
	-- the bar: along the pill's foot, inside its round ends
	local track = frame("Track", lip, PINK_SOFT)
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.new(0.5, 0, 0, pillHeight - BAR_H - 6)
	track.Size = UDim2.new(1, -(pillHeight * 0.7), 0, BAR_H)
	track.ZIndex = 3
	round(track)
	local fill = frame("Fill", track, PINK_TOP)
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 4
	round(fill)
	local fired = false
	local function press()
		if fired then
			return
		end
		fired = true
		onSkip()
	end
	local hooks: { RBXScriptConnection } = {
		skip.MouseEnter:Connect(function()
			pill.BackgroundColor3 = PINK_SOFT
		end),
		skip.MouseLeave:Connect(function()
			pill.BackgroundColor3 = Kit.WHITE
		end),
		skip.Activated:Connect(press),
		UserInputService.InputBegan:Connect(function(input: InputObject)
			if LoadingScreenRules.padSkips(input.KeyCode.Name) then
				press()
			end
		end),
	}
	local function setFill(share: number)
		RoundFill.set(fill, math.clamp(share, 0, 1)) -- (barRound) inside the round ends
	end
	return setFill, hooks, width
end

function BellIntroCard.new(playerGui: Instance, onSkip: () -> ()): Card
	local old = playerGui:FindFirstChild(NAME)
	if old then
		old:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = NAME
	gui.ResetOnSpawn = false
	gui.DisplayOrder = ORDER
	gui.IgnoreGuiInset = false
	gui.Parent = playerGui
	local root = frame("Root", gui, PAPER)
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	local scale = Instance.new("UIScale")
	root.Parent = gui
	local function fit()
		local s = Kit.screenScale()
		scale.Scale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	scale.Parent = root
	local camera = workspace.CurrentCamera
	local resized: RBXScriptConnection? = nil

	-- the card, bottom centre, clear of Skip on the right
	local card = frame("Card", root, PAPER)
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -EDGE)
	card.Size = UDim2.fromOffset(CARD_W, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundTransparency = 0.05
	round(card, UDim.new(0, 20))
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = PINK_TOP
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = card
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = card
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = card
	line(card, 1, BellViewRules.BELL_ICON, BellIntroRules.LINE_BELLS)
	line(card, 2, "GachaGlobe", BellIntroRules.LINE_GLOBE)

	local setFill, hooks, skipWidth = skipButton(root, onSkip)
	-- (skipSteady) the card's place: centred when it clears Skip, else moved left, else lifted over Skip's row
	local function place()
		if skipWidth <= 0 then
			return
		end
		local s = scale.Scale
		local view = if gui.AbsoluteSize.X > 0
			then gui.AbsoluteSize.X
			elseif camera then camera.ViewportSize.X
			else 0
		local wide = view / math.max(s, 0.01)
		local limit = wide - EDGE - skipWidth - GAP -- the card's right edge must stay left of this
		local x = math.min(wide / 2, limit - CARD_W / 2)
		if x - CARD_W / 2 >= EDGE then
			card.AnchorPoint = Vector2.new(0.5, 1)
			card.Position = UDim2.new(0, x, 1, -EDGE)
		else
			card.AnchorPoint = Vector2.new(0.5, 1)
			card.Position = UDim2.new(0.5, 0, 1, -(EDGE + TAP + GAP))
		end
	end
	local function refit()
		fit()
		place()
	end
	refit()
	if camera then
		resized = camera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
	end
	local handle: Card = {
		setFill = setFill,
		destroy = function()
			for _, hook in hooks do
				hook:Disconnect()
			end
			if resized then
				resized:Disconnect()
			end
			gui:Destroy()
		end,
	}
	if Comfort.reducedMotion() then
		setFill(0)
	end
	return handle
end

-- frozen at `share` for the UI gate; nil takes it away
local shown: Card? = nil
function BellIntroCard.show(playerGui: Instance, share: number?)
	local was = shown
	if was then
		was.destroy()
		shown = nil
	end
	if share == nil then
		return
	end
	local card = BellIntroCard.new(playerGui, function() end)
	card.setFill(share)
	shown = card
end

return BellIntroCard
