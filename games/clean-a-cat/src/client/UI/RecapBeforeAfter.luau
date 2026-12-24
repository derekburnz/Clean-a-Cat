--!strict
-- RecapBeforeAfter (switch recapBeforeAfter, issue 3093): the recap's portrait as a pair, the cat as he came in
-- (muddy) beside how he leaves (clean), with an ink arrow between and one short wipe that scrubs the after picture
-- clean when the recap shows. No words: the mud mark on the before picture and the sparkle on the after one say it.
-- Looks only: the level he came in at is the client's own note (ScrubController, RecapRules.Recap.arrived).
--
--   RecapBeforeAfter.isOn()                  the switch
--   RecapBeforeAfter.width(side)             design px across a pair of `side` px pictures
--   RecapBeforeAfter.draw(box, recap, side, wipe)
--                                            the pair inside `box` (the recap's TileBox); `wipe` plays the wipe once
--   RecapBeforeAfter.clear(box)              takes the pair out again (the switch went off)
--
-- The before picture is the cat's own muddy portrait at that level (Model-Agent's <Cat>_Dirty<n> renders) when one is
-- uploaded; a cat with none yet gets its clean portrait under a drawn mud coat, so before and after never look the same.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))

local RecapBeforeAfter = {}

RecapBeforeAfter.FLAG = "recapBeforeAfter"

local NAME = "BeforeAfter"
local SPACE = 4 -- design px between a picture and the arrow
local ARROW_SHARE = 0.3 -- the arrow's width, of a picture's side
local MARK_SHARE = 0.36 -- the mud and sparkle marks' side, of a picture's side
local EDGE = 4 -- design px: the portrait tile's outline, kept inside the wipe's clip
local WIPE_DELAY = 0.25 -- seconds: the card's pop-in settles first
local WIPE_TIME = 0.55
local MUD = Color3.fromHex("7A5230")
local MUD_DARK = Color3.fromHex("5A3A20")
-- the drawn coat's splats: x, y (of the tile) and size (of the tile's side)
local SPLATS = { { 0.24, 0.3, 0.3 }, { 0.7, 0.58, 0.36 }, { 0.36, 0.76, 0.24 } }

function RecapBeforeAfter.isOn(): boolean
	return LiveFlags.isOn(RecapBeforeAfter.FLAG)
end

local function arrowWidth(side: number): number
	return math.floor(side * ARROW_SHARE)
end

function RecapBeforeAfter.width(side: number): number
	return 2 * side + arrowWidth(side) + 2 * SPACE
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- A mud coat over a clean portrait tile: a brown film and a few splats, for a cat with no muddy render yet.
local function mudCoat(tile: Frame)
	local film = frame("MudCoat", tile)
	film.Size = UDim2.fromScale(1, 1)
	film.BackgroundTransparency = 0.5
	film.BackgroundColor3 = MUD
	film.ZIndex = 2
	Kit.corner(film, UDim.new(0.14, 0))
	for i, splat in SPLATS do
		local blob = frame(`Splat{i}`, film)
		blob.AnchorPoint = Vector2.new(0.5, 0.5)
		blob.Position = UDim2.fromScale(splat[1], splat[2])
		blob.Size = UDim2.fromScale(splat[3], splat[3] * 0.8)
		blob.BackgroundTransparency = 0.2
		blob.BackgroundColor3 = MUD_DARK
		blob.ZIndex = 2
		Kit.corner(blob, UDim.new(0.5, 0))
	end
end

-- The cat as he came in, drawn into `holder`.
local function muddy(recap: RecapRules.Recap, holder: Frame)
	local level = recap.arrived or DirtRules.LEVELS
	local tile = Portraits.draw(recap.cat, recap.rarity, holder, nil, level)
	if Portraits.imageFor(recap.cat, level) == Portraits.imageFor(recap.cat) then
		mudCoat(tile)
	end
end

-- A small round picture mark on a corner of a picture (the mud splat or the sparkle).
local function mark(parent: Frame, icon: string, side: number, anchor: Vector2)
	local holder = frame(`{icon}Mark`, parent)
	holder.AnchorPoint = anchor
	holder.Position = UDim2.new(
		anchor.X,
		if anchor.X > 0.5 then 6 else -6,
		anchor.Y,
		if anchor.Y > 0.5 then 6 else -6
	)
	local size = math.floor(side * MARK_SHARE)
	holder.Size = UDim2.fromOffset(size, size)
	holder.ZIndex = 4
	Icons.draw(icon, holder)
end

-- A small ink chevron pointing right, from two bars (as CatPassInfo's): an arrow without a glyph.
local function arrow(parent: Instance, side: number)
	local holder = frame("Arrow", parent)
	holder.LayoutOrder = 2
	holder.Size = UDim2.fromOffset(arrowWidth(side), side)
	local length = math.floor(side * 0.2)
	local thick = math.max(4, math.floor(side * 0.07))
	for i, turn in { 45, -45 } do
		local bar = frame(`Bar{i}`, holder)
		bar.BackgroundTransparency = 0
		bar.BackgroundColor3 = Kit.INK
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size = UDim2.fromOffset(length, thick)
		bar.Rotation = turn
		local reach = length * 0.35
		bar.Position = UDim2.new(0.5, 0, 0.5, if i == 1 then -reach else reach)
		Kit.corner(bar, UDim.new(0.5, 0))
	end
end

function RecapBeforeAfter.clear(box: Instance)
	local old = box:FindFirstChild(NAME)
	if old then
		old:Destroy()
	end
end

function RecapBeforeAfter.draw(box: Frame, recap: RecapRules.Recap, side: number, wipe: boolean)
	RecapBeforeAfter.clear(box)
	local old = box:FindFirstChild("Portrait") -- the single portrait from before the switch went on
	if old then
		old:Destroy()
	end
	local row = frame(NAME, box)
	row.Size = UDim2.fromScale(1, 1)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, SPACE)
	layout.Parent = row

	local before = frame("Before", row)
	before.LayoutOrder = 1
	before.Size = UDim2.fromOffset(side, side)
	muddy(recap, before)
	mark(before, "Mud", side, Vector2.new(0, 1))

	arrow(row, side)

	local after = frame("After", row)
	after.LayoutOrder = 3
	after.Size = UDim2.fromOffset(side, side)
	-- the wipe: the clean picture shows through a clip that sweeps left to right over a muddy copy
	local animate = wipe and not Comfort.reducedMotion()
	local under: Frame? = nil
	if animate then
		local holder = frame("Under", after)
		holder.Size = UDim2.fromScale(1, 1)
		muddy(recap, holder)
		under = holder
	end
	local clip = frame("Wipe", after)
	clip.ZIndex = 2
	clip.Position = UDim2.fromOffset(-EDGE, -EDGE)
	local full = UDim2.fromOffset(side + 2 * EDGE, side + 2 * EDGE)
	local clean = frame("Clean", clip)
	clean.Position = UDim2.fromOffset(EDGE, EDGE)
	clean.Size = UDim2.fromOffset(side, side)
	-- (bowInPictures, issue 4165) the bow tied on in this wash is in the clean picture, on the head's top right; the
	-- sparkle then takes the top left corner, so it never sits on the bow
	local bow =
		Portraits.wear(Portraits.draw(recap.cat, recap.rarity, clean), recap.cat, recap.worn)
	mark(after, "Sparkle", side, Vector2.new(if bow then 0 else 1, 0))
	if not animate then
		clip.Size = full
		return
	end
	clip.ClipsDescendants = true
	clip.Size = UDim2.fromOffset(EDGE, side + 2 * EDGE)
	local tween = TweenService:Create(
		clip,
		TweenInfo.new(
			WIPE_TIME,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.InOut,
			0,
			false,
			WIPE_DELAY
		),
		{ Size = full }
	)
	tween.Completed:Connect(function()
		clip.ClipsDescendants = false
		if under then
			under:Destroy()
		end
	end)
	tween:Play()
end

return RecapBeforeAfter
