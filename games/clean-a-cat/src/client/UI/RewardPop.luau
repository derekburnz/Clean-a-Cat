--!strict
-- RewardPop: the big "You got it!" popup (issue 1024, switch rewardPop). Derek, 2026-11-27: "lots of pop ups like got
-- this from crate or found this in crate are missing images and also make it easier to see the popups check how other
-- popular games do it". Popular Roblox games show a reward in the middle of the screen: the item large on a turning
-- sunburst, its name big and outlined, its rarity under it, the screen dimmed behind. This is ours in that shape:
--   * the picture (ToastRules.pictureOf): the pet's or cat's portrait framed in its rarity's colour, else the HUD icon
--     of what it gives on a white round tile, on gold rays that turn slowly (still with Reduced Motion);
--   * the title in big white words with the ink outline ("You got Clover!"), the rest of the notice under it;
--   * "Tap to close": a tap anywhere closes it, and it closes by itself (UI holds it RewardPop.SECONDS).
-- It pops in with the shared pop curve and fades out. Coins, builds and news stay small cards (ToastRules.popOf).
-- Nothing on it buys or asks for anything.
-- (petCard, issue 1748) A crate pet's notice shows as the pet reveal card instead (RevealRules): the same picture and
-- words on a dark card rimmed in the rarity's colour, the rarity big on top and a green "Nice!" button.
-- (petReveal, issue 1889; Derek: "the purple doesn't really fit the popup") the card is light cream with the rim, rays
-- and glow in the rarity's colour, and Effects/CrateReveal opens a crate on it: the crate shakes, bursts open and the
-- pet pops in as the rarity word slams in.
--
--   local close = RewardPop.show(root, pop, picture, onClosed)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local RevealRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RevealRules"))
local ToastRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ToastRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local CrateReveal =
	require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CrateReveal"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local Pop = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Pop"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local Window = require(script.Parent:WaitForChild("Window"))

local RewardPop = {}

RewardPop.SECONDS = 3.5 -- how long it stays when nothing else waits
RewardPop.SHORT = 1.6 -- at least this long when more notices wait
RewardPop.FADE = 0.18

local PICTURE = 132 -- design px: the picture's side
local PICTURE_SHORT = 104 -- on a short screen
local RAYS = 12
local RAY_W = 0.09 -- of the rays' circle
local RAYS_OF_PICTURE = 2.3 -- the sunburst's size against the picture
local TURN = 18 -- degrees a second
local TITLE = 34
local SUB = 20
local HINT = 19 -- the 14 real px floor at the smallest scale
local CLOSE = 23 -- "Tap to close": a size above the floor, so it reads on a small phone (Review-QA on #1026)
local DIM = 0.5 -- the backdrop's transparency
local WIDE = 560 -- design px: the words' widest
local LAYER = "RewardPopLayer"
local DISPLAY_ORDER = 45 -- over the HUD, its tutorial hint and windows; under the bubble wipe and claim effects
-- (petCard, issue 1748) the pet reveal card: the same pieces on a dark card with a rim in the rarity's colour
local CARD_WIDE = 400 -- design px: the card's words
local CARD_PAD = 18
local CARD_WORD = 46 -- the big rarity word
local CARD_RAYS = 1.5 -- the sunburst stays nearer the picture, in its own room on the card
local CARD_FILL = 0.06 -- the card's transparency
local NICE = Vector2.new(190, 58)
local NICE_MIN = Vector2.new(150, 48) -- screen px
local NICE_TEXT = 30
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")

-- The rarity a notice names at the start of its second line ("Common, +5% on your tips"), if any.
local function rarityOf(sub: string): string?
	local word = string.match(sub, "^(%a+)")
	local colour: Color3? = if word then Kit.RARITY[word] else nil
	return if colour ~= nil then word else nil
end

local function drawPicture(holder: Frame, picture: ToastRules.Picture?, rarity: string?)
	if picture and picture.kind == "portrait" then
		local tile = Portraits.draw(picture.name, rarity or "Common", holder)
		tile.ZIndex = 3
		for _, d in tile:GetDescendants() do
			if d:IsA("GuiObject") then
				(d :: GuiObject).ZIndex = 3
			end
		end
		return
	end
	local tile = Instance.new("Frame")
	tile.Name = "Tile"
	tile.Size = UDim2.fromScale(1, 1)
	tile.BackgroundColor3 = Kit.WHITE
	tile.ZIndex = 3
	Kit.corner(tile, UDim.new(0.5, 0))
	Kit.stroke(tile, 4).Color = Kit.INK
	tile.Parent = holder
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.BackgroundTransparency = 1
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(0.68, 0.68)
	inner.ZIndex = 3
	inner.Parent = tile
	local drawn = Icons.draw(if picture then picture.name else "Gift", inner)
	drawn.ZIndex = 3
	for _, d in drawn:GetDescendants() do
		if d:IsA("GuiObject") then
			(d :: GuiObject).ZIndex = 3
		end
	end
end

-- Shows the popup over `root` and returns a function that closes it. `onClosed` runs once, when it has gone (by the
-- tap or the close function). With `card` (switch petCard, issue 1748) it is the pet reveal card: the rarity word on
-- top, the pet's name as the title, what it gives under it and a green "Nice!" button; a tap anywhere still closes.
function RewardPop.show(
	root: GuiObject,
	pop: ToastRules.Pop,
	picture: ToastRules.Picture?,
	onClosed: (() -> ())?,
	card: RevealRules.Card?
): () -> ()
	-- its own screen layer over the whole screen (Sync on #1026): the dim reaches under Roblox's top bar, and the
	-- tutorial hint and the starter ad never draw over it
	local host: Instance = root
	local layer: ScreenGui? = nil
	local playerGui = root:FindFirstAncestorOfClass("PlayerGui")
	if playerGui then
		local old = playerGui:FindFirstChild(LAYER)
		if old then
			old:Destroy()
		end
		local made = Instance.new("ScreenGui")
		made.Name = LAYER
		made.IgnoreGuiInset = true
		-- (issue 2275) the whole screen, under the notch too: a cover kept to the safe area leaves a bar at
		-- each side of a notch phone held sideways
		made.ScreenInsets = Enum.ScreenInsets.None
		made.DisplayOrder = DISPLAY_ORDER
		made.ResetOnSpawn = false
		made.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		made.Parent = playerGui
		layer = made
		host = made
	else
		local old = root:FindFirstChild("RewardPop")
		if old then
			old:Destroy()
		end
	end
	local scale, short = Kit.screenScale()
	local reduced = Comfort.reducedMotion()
	local rarity = if card then card.rarity else rarityOf(pop.sub)
	local rim = if rarity then Kit.RARITY[rarity] or Kit.GOLD else Kit.GOLD
	local fresh = card ~= nil and LiveFlags.isOn(CrateReveal.FLAG) -- (petReveal) the light card and the crate

	-- the dimmed screen: a tap anywhere closes
	local back = Instance.new("TextButton")
	back.Name = "RewardPop"
	back.Text = ""
	back.AutoButtonColor = false
	back.BackgroundColor3 = Kit.INK
	back:SetAttribute("WarmDim", true) -- (warmTheme, issue 2543) a plain charcoal dim, not a purple tint
	back.BackgroundTransparency = 1
	back.BorderSizePixel = 0
	back.Size = UDim2.fromScale(1, 1)
	back.ZIndex = 50
	back.Selectable = false
	if card then
		back:SetAttribute("PetCard", card.name) -- (petCard) Effects can find the card by this
	end

	local stack = Instance.new("Frame")
	stack.Name = "Stack"
	stack.BackgroundTransparency = 1
	stack.AnchorPoint = Vector2.new(0.5, 0.5)
	stack.Position = UDim2.fromScale(0.5, 0.5)
	stack.AutomaticSize = Enum.AutomaticSize.XY
	stack.Size = UDim2.fromOffset(0, 0)
	stack.ZIndex = 51
	stack.Parent = back
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, math.floor(6 * scale))
	list.Parent = stack
	local grow = Instance.new("UIScale")
	grow.Scale = if reduced then 1 else Pop.FROM
	grow.Parent = stack
	if card then
		-- the card itself: dark, so the white outlined words read, with a thick rim in the rarity's colour
		stack.BackgroundColor3 = if fresh then Kit.CREAM else Kit.INK
		stack.BackgroundTransparency = CARD_FILL
		Kit.corner(stack, UDim.new(0, math.floor(24 * scale)))
		local edge = Kit.stroke(stack, math.max(3, math.floor(6 * scale)))
		edge.Color = Kit.RARITY_RIM[card.rarity] or rim
		local pad = Instance.new("UIPadding")
		local inset = UDim.new(0, math.floor(CARD_PAD * scale))
		pad.PaddingTop = inset
		pad.PaddingBottom = inset
		pad.PaddingLeft = inset
		pad.PaddingRight = inset
		pad.Parent = stack
	end

	local side = math.floor((if short then PICTURE_SHORT else PICTURE) * scale)
	local holder = Instance.new("Frame")
	holder.Name = "Picture"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(side, side)
	holder.LayoutOrder = 1
	holder.ZIndex = 52
	if card then
		-- (petCard) room round the picture for its glow and rays, so they never run under the words
		local room = Instance.new("Frame")
		room.Name = "PictureRoom"
		room.BackgroundTransparency = 1
		room.Size = UDim2.fromOffset(math.floor(side * CARD_RAYS), math.floor(side * CARD_RAYS))
		room.LayoutOrder = 1
		room.ZIndex = 52
		room.Parent = stack
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.Parent = room
	else
		holder.Parent = stack
	end

	-- the sunburst behind the picture: gold rays turning slowly, a soft glow in the rarity's colour
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	local raysSize = if card then CARD_RAYS else RAYS_OF_PICTURE
	rays.Size = UDim2.fromScale(raysSize, raysSize)
	rays.ZIndex = 1
	rays.Parent = holder
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(1.45, 1.45)
	glow.BackgroundColor3 = rim
	glow.BackgroundTransparency = 0.45
	glow.ZIndex = 2
	Kit.corner(glow, UDim.new(0.5, 0))
	glow.Parent = holder
	for i = 1, RAYS do
		local ray = Instance.new("Frame")
		ray.Name = `Ray{i}`
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(RAY_W, 1)
		ray.Rotation = (i - 1) * 180 / RAYS
		ray.BackgroundColor3 = if fresh
			then (if i % 2 == 0 then rim else rim:Lerp(Kit.WHITE, 0.45))
			else (if i % 2 == 0 then Kit.GOLD_TEXT else Kit.GOLD)
		ray.BackgroundTransparency = 0.25
		ray.BorderSizePixel = 0
		ray.ZIndex = 1
		Kit.corner(ray, UDim.new(0.5, 0))
		ray.Parent = rays
	end
	drawPicture(holder, picture, rarity)

	local wide = math.floor((if card then CARD_WIDE else WIDE) * scale)
	local function words(name: string, text: string, size: number, order: number): TextLabel
		local label = Kit.outlined(name, stack)
		label.Text = text
		label.TextSize = math.floor(math.max(size, HINT) * scale)
		label.TextWrapped = true
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.Size = UDim2.fromOffset(wide, 0)
		label.LayoutOrder = order
		label.ZIndex = 53
		local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
		if limit then
			limit:Destroy() -- sized here already, with its floor
		end
		return label
	end
	local title = words("Title", if card then card.name else pop.title, TITLE, 2)
	title.TextColor3 = Kit.WHITE
	local subText = if card then card.more else pop.sub
	if subText ~= "" then
		local sub = words("Sub", subText, SUB, 3)
		sub.TextColor3 = if fresh
			then Kit.INK
			elseif rarity then rim:Lerp(Kit.WHITE, 0.35)
			else Kit.GOLD_TEXT
		if fresh then
			-- (petReveal) plain ink on the light card, no outline
			local line = sub:FindFirstChildOfClass("UIStroke")
			if line then
				line:Destroy()
			end
		end
	end
	local nice: TextButton? = nil
	local rarityWord: TextLabel? = nil
	if card then
		-- the rarity big and in its colour over the picture, and "Nice!" to close (no buy, no "open another")
		local word = words("Rarity", RevealRules.word(card.rarity), CARD_WORD, 0)
		word.TextColor3 = rim
		rarityWord = word
		local button = Window.button("Nice", "Nice!", stack, GREEN_TOP, GREEN_BOTTOM)
		button.Size = UDim2.fromOffset( -- never under the 44 px tap floor on a small phone
			math.max(NICE_MIN.X, math.floor(NICE.X * scale)),
			math.max(NICE_MIN.Y, math.floor(NICE.Y * scale))
		)
		button.TextSize = math.floor(NICE_TEXT * scale)
		button.LayoutOrder = 4
		button.ZIndex = 53
		nice = button
	else
		local hint = words("Hint", "Tap to close", CLOSE, 4)
		hint.TextColor3 = Kit.CREAM
		hint.TextTransparency = 0.15
	end

	back.Parent = host
	if fresh then
		CrateReveal.play(holder, rarityWord, rarity, rim, reduced, function(frame: GuiObject)
			local drawn = Icons.draw("Crate", frame)
			drawn.ZIndex = 4
		end)
	end

	local spin: RBXScriptConnection? = nil
	local began = os.clock()
	spin = RunService.RenderStepped:Connect(function()
		local t = os.clock() - began
		if not reduced then
			rays.Rotation = (t * TURN) % 360
			grow.Scale = if Pop.done(t) then 1 else Pop.scale(t)
		end
		back.BackgroundTransparency = 1 - (1 - DIM) * math.min(t / RewardPop.FADE, 1)
	end)

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		local turning = spin
		if turning then
			turning:Disconnect()
			spin = nil
		end
		back.Active = false
		local info = TweenInfo.new(RewardPop.FADE)
		TweenService:Create(back, info, { BackgroundTransparency = 1 }):Play()
		if not reduced then
			TweenService:Create(grow, info, { Scale = 0.85 }):Play()
		end
		for _, d in back:GetDescendants() do
			if d:IsA("TextLabel") then
				TweenService:Create(d, info, { TextTransparency = 1 }):Play()
			elseif d:IsA("ImageLabel") then
				TweenService:Create(d, info, { ImageTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, info, { Transparency = 1 }):Play()
			end
			if d:IsA("GuiObject") and d.BackgroundTransparency < 1 then
				TweenService:Create(d, info, { BackgroundTransparency = 1 }):Play()
			end
		end
		task.delay(RewardPop.FADE, function()
			back:Destroy()
			local own = layer
			if own then
				own:Destroy()
			end
			if onClosed then
				onClosed()
			end
		end)
	end
	back.Activated:Connect(close)
	if nice then
		nice.Activated:Connect(close)
	end
	return close
end

return RewardPop
