--!strict
-- BuildSide: the Spa Level checklist as a bar down the left side of the Build window (switch spaSide, issue 4205;
-- Derek 2026-12-23: "put spa level up checklist showing whats needed as a bar along the left side menu of build as
-- its a little too cluttered right now"). It draws the bar's own pieces and nothing else: the level's picture with
-- its number, its name, the "1/3 built" bar, and one line per needed build (picture, name, and a tick once it
-- stands, the hammer while it is built, an empty ring before). UI/BuildWindow gives the bar its place and height and
-- puts the level's own button or word in its foot; the sizes and marks are BuildSideRules'.
-- A view only: it reads what it is given and fires nothing.
--
--   BuildSide.on()                  whether the level stands at the side when there is room
--   BuildSide.fixed(sizes)          design px the bar needs over its checklist
--   BuildSide.draw(holder, spec)    draws the bar in `holder`; returns its pieces and `lay(height)`
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildSideRules = require(Shared:WaitForChild("BuildSideRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaRarerRules = require(Shared:WaitForChild("SpaRarerRules"))

local BrightRow = require(script.Parent:WaitForChild("BrightRow"))
local BuildNow = require(script.Parent:WaitForChild("BuildNow"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local RarerCats = require(script.Parent:WaitForChild("RarerCats"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))

local BuildSide = {}

BuildSide.Rules = BuildSideRules

local CARD_FILL = Color3.fromHex("FFF6CC") -- the Spa Level card's cream
local ICON_FILL = Color3.fromHex("FFF1C2")
local DONE_FILL = Color3.fromHex("E7F6EF")
local NOW_FILL = Color3.fromHex("FFE3EE") -- blush: the piece being built, as BuildNow marks it
local TRACK = Color3.fromHex("F3E8FF")
local GREEN = Color3.fromHex("5CCB45")
local TIER_GOLD = Color3.fromHex("FFC94D")
local PAD = 6 -- design px inside the card
local HEAD_ICON = 46 -- the level's picture
local HEAD_GAP = 6
local MARK = 24 -- a line's tick or ring
local MIN_TEXT = 19 -- design px: Kit's floor for words
local MARK_SMALL = 18 -- on a picture's corner, where the checklist is one row of pictures

export type Sizes = { name: number, say: number }

export type Spec = {
	key: string, -- the card's name, "<kind>_<id>" as a row's
	icon: string,
	tier: number?,
	title: string,
	done: number,
	total: number,
	count: string,
	pieces: { BuildViewRules.Piece },
	brings: { SpaRarerRules.Face }?, -- (spaRarer) the rarer cats the level brings, under the checklist
	must: boolean, -- boxes still to tick: the checklist keeps its room before the cats
	under: number, -- design px kept at the card's foot for the level's own button or word
	sizes: Sizes,
	bright: boolean?, -- (buildBright, issue 5181) the strong colours
}

export type Drawn = {
	card: Frame,
	icon: Frame,
	foot: Frame, -- under the count: the checklist, or the level's own button or word
	lay: (height: number) -> (),
}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

function BuildSide.on(): boolean
	return BuildSideRules.on(LiveFlags.isOn)
end

local function barHigh(s: Sizes): number
	return s.say + 8
end

-- Design px from the card's top to its checklist, and the padding under it.
function BuildSide.fixed(s: Sizes): number
	return PAD + HEAD_ICON + HEAD_GAP + barHigh(s) + PAD
end

-- One checklist line. Its pieces are placed by `lay`.
type Line = { row: Frame, tile: Frame, name: TextLabel, mark: Frame }

local function drawLine(index: number, piece: BuildViewRules.Piece, s: Sizes, parent: Frame): Line
	local building = not piece.done and BuildNow.building(piece.icon)
	local mark = BuildSideRules.mark(piece.done, building)
	local row = frame(`Piece{index}`, parent)
	row:SetAttribute("Says", BuildSideRules.says(piece.name, mark))
	local tile = frame("Tile", row)
	tile.AnchorPoint = Vector2.new(0, 0.5)
	tile.Position = UDim2.fromScale(0, 0.5)
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = if piece.done then DONE_FILL elseif building then NOW_FILL else Kit.WHITE
	Kit.corner(tile, UDim.new(0, 10))
	Kit.stroke(tile, 2)
	local picture = frame("Art", tile)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = UDim2.fromScale(0.86, 0.86)
	Icons.draw(piece.icon, picture)
	local name = words("Name", row, math.max(s.say, MIN_TEXT))
	name.Text = piece.name or ""
	name.FontFace = Kit.BODY_FACE
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local box = frame(if mark == "done" then "Done" else "Todo", row)
	box.AnchorPoint = Vector2.new(1, 0.5)
	box.Position = UDim2.fromScale(1, 0.5)
	box.Size = UDim2.fromOffset(MARK, MARK)
	if mark == "done" then
		Icons.draw("Check", box)
	elseif mark == "building" then
		-- the hammer the strip's card and the build's own row wear (buildNow)
		local hammer = BuildNow.badge(box, MARK)
		hammer.AnchorPoint = Vector2.new(0.5, 0.5)
		hammer.Position = UDim2.fromScale(0.5, 0.5)
		hammer.Size = UDim2.fromScale(1, 1)
	else
		-- an empty ring: a box still to tick
		box.BackgroundTransparency = 0
		box.BackgroundColor3 = Kit.WHITE
		Kit.corner(box, UDim.new(0.5, 0))
		Kit.stroke(box, 2)
	end
	return { row = row, tile = tile, name = name, mark = box }
end

function BuildSide.draw(holder: Frame, spec: Spec): Drawn
	local s = spec.sizes
	local card = frame(spec.key, holder)
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = CARD_FILL
	Kit.corner(card, UDim.new(0, 18))
	Kit.stroke(card, 3)
	if spec.bright then
		BrightRow.paint(card, BrightRow.TEAL)
	end
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, PAD), UDim.new(0, PAD)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, PAD), UDim.new(0, PAD)
	pad.Parent = card

	-- the head: the level's picture with its number, and its name beside it
	local icon = frame("Icon", card)
	icon.Size = UDim2.fromOffset(HEAD_ICON, HEAD_ICON)
	icon.BackgroundTransparency = 0
	icon.BackgroundColor3 = ICON_FILL
	Kit.corner(icon, UDim.new(0, 14))
	Kit.stroke(icon, 3)
	local art = frame("Art", icon)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.9, 0.9)
	Icons.draw(spec.icon, art)
	local tier = spec.tier
	if tier then
		local side = math.max(math.floor(HEAD_ICON * 0.42), 20)
		local badge = frame("Tier", icon)
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, 3, 0, -2) -- its outline inside the card's rim
		badge.Size = UDim2.fromOffset(side, side)
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = TIER_GOLD
		badge.ZIndex = icon.ZIndex + 3
		Kit.corner(badge, UDim.new(0.5, 0))
		Kit.stroke(badge, 3)
		local number = words("Number", badge, s.say)
		number.Size = UDim2.fromScale(1, 1)
		number.Text = tostring(tier)
		number.TextScaled = true
		number.TextXAlignment = Enum.TextXAlignment.Center
		number.ZIndex = badge.ZIndex + 1
		local inset = Instance.new("UIPadding")
		inset.PaddingTop, inset.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.12, 0)
		inset.Parent = number
	end
	local over, step = BuildSideRules.title(spec.title) -- "Spa Level" over "1 → 2"
	local name = words("Name", card, s.name)
	name.Position = UDim2.fromOffset(HEAD_ICON + 8, 0)
	name.Size = UDim2.new(1, -(HEAD_ICON + 8), 0, if step then HEAD_ICON / 2 else HEAD_ICON)
	name.Text = over
	Kit.shrinkToFit(name, s.name)
	if step then
		local second = words("Step", card, s.name)
		second.Position = UDim2.fromOffset(HEAD_ICON + 8, HEAD_ICON / 2)
		second.Size = UDim2.new(1, -(HEAD_ICON + 8), 0, HEAD_ICON / 2)
		second.Text = step
		Kit.shrinkToFit(second, s.name)
	end

	-- the count: "1/3 built" inside a bar that fills
	local high = barHigh(s)
	local track = frame("Progress", card)
	track.Position = UDim2.fromOffset(0, HEAD_ICON + HEAD_GAP)
	track.Size = UDim2.new(1, 0, 0, high)
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = if spec.bright then BrightRow.TRACK else TRACK
	Kit.corner(track, UDim.new(0.5, 0))
	Kit.stroke(track, 2)
	local fill = frame("Fill", track)
	RoundFill.set(fill, if spec.total > 0 then spec.done / spec.total else 0)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = if spec.bright then BrightRow.FILL else GREEN
	fill.Visible = spec.done > 0
	Kit.corner(fill, UDim.new(0.5, 0))
	local count = Kit.outlined("Count", track)
	count.AnchorPoint = Vector2.new(0.5, 0.5)
	count.Position = UDim2.fromScale(0.5, 0.5)
	count.Size = UDim2.fromScale(1, 1)
	count.AutomaticSize = Enum.AutomaticSize.None
	count.TextSize = s.say
	count.TextXAlignment = Enum.TextXAlignment.Center
	count.ZIndex = fill.ZIndex + 1
	count.Text = spec.count

	-- the foot: the checklist, one line per needed build
	local top = HEAD_ICON + HEAD_GAP + high
	local foot = frame("Foot", card)
	foot.Position = UDim2.fromOffset(0, top)
	foot.Size = UDim2.new(1, 0, 1, -top)
	local lines: { Line } = {}
	for index, piece in spec.pieces do
		table.insert(lines, drawLine(index, piece, s, foot))
	end

	local faces = spec.brings
	local cats: Frame? = nil
	local catsAs = "none"

	local function lay(height: number)
		holder.Size = UDim2.new(holder.Size.X.Scale, holder.Size.X.Offset, 0, height)
		local room = height - BuildSide.fixed(s) - spec.under
		if faces then
			-- (spaRarer) the rarer cats stand over the level's own button or word, at the card's foot
			local wide = holder.Size.X.Offset - PAD * 2
			local full, small = RarerCats.high(wide, true), RarerCats.high(wide, false)
			local as, left = BuildSideRules.rarer(room, #lines, spec.must, full, small)
			room = left
			if as ~= catsAs then
				catsAs = as
				if cats then
					cats:Destroy()
					cats = nil
				end
				if as ~= "none" then
					local strip = RarerCats.draw(foot, faces, wide, as == "full")
					strip.AnchorPoint = Vector2.new(0, 1)
					strip.Position = UDim2.new(0, 0, 1, -spec.under)
					if spec.bright then
						BrightRow.words(strip) -- (issue 5334) drawn after the card's own words were made white
					end
					cats = strip
				end
			end
		end
		local mode = BuildSideRules.mode(room, #lines)
		if mode == "tiles" then
			-- no room for a line each: the pictures in one row, each with its mark on its corner
			local wide = holder.Size.X.Offset - PAD * 2
			local side = BuildSideRules.tile(wide, #lines)
			local left = math.floor((wide - (#lines * side + (#lines - 1) * 6)) / 2)
			local top = math.max(6, math.floor((room - side) / 2)) -- in the middle of the room under the count
			for index, line in lines do
				line.row.Visible = true
				line.row.Position = UDim2.fromOffset(left + (index - 1) * (side + 6), top)
				line.row.Size = UDim2.fromOffset(side, side)
				line.tile.Size = UDim2.fromOffset(side, side)
				line.name.Visible = false
				line.mark.AnchorPoint = Vector2.new(0.5, 0.5)
				line.mark.Position = UDim2.fromScale(0.86, 0.86)
				line.mark.Size = UDim2.fromOffset(MARK_SMALL, MARK_SMALL)
				line.mark.ZIndex = line.tile.ZIndex + 3
			end
			return
		end
		local rowHigh, gap = BuildSideRules.rows(room, #lines)
		local tileSide = math.min(rowHigh, BuildSideRules.TILE_MAX)
		for index, line in lines do
			line.row.Visible = mode == "lines"
			line.row.Position = UDim2.fromOffset(0, gap + (index - 1) * (rowHigh + gap))
			line.row.Size = UDim2.new(1, 0, 0, rowHigh)
			line.tile.Size = UDim2.fromOffset(tileSide, tileSide)
			line.name.Visible = true
			line.name.Position = UDim2.fromOffset(tileSide + 6, 0)
			line.name.Size = UDim2.new(1, -(tileSide + 6 + MARK + 4), 1, 0)
			line.name.TextWrapped = true -- a line is never under two lines of words tall (ROW_MIN)
			line.mark.AnchorPoint = Vector2.new(1, 0.5)
			line.mark.Position = UDim2.fromScale(1, 0.5)
			line.mark.Size = UDim2.fromOffset(MARK, MARK)
			line.mark.ZIndex = line.tile.ZIndex -- back from the lift "tiles" gave it: a kept bar is laid out again
		end
	end

	return { card = card, icon = icon, foot = foot, lay = lay }
end

return BuildSide
