--!strict
-- TextInk: the one way an outlined word is drawn, behind the switch textInk (issue 2313). Every window still makes
-- its words its own way (Kit.outlined, Kit.stroke on a label, ButtonInk's InkWords, the HUD pills); while the switch
-- is on this module gives each text outline it sees under the PlayerGui (a UIStroke in Contextual mode on a
-- TextLabel, TextButton or TextBox) the same thickness for the same text size (TextInkViewRules: 0.2 of the size)
-- and round joins. So the holes of o, p, d, 8, 6, 9, 0, A, B and U are ink at every size and scale: no digit half
-- filled, no world showing through a letter, the same look in every window. It replaces what the switch inkHoles
-- did for the menu buttons' captions only (a second copy of each caption behind it).
-- Roblox's outline itself leaves a light dot in a hole it is thicker than (issue 2715): with the switch inkPlugs on,
-- TextInkPlugs fills those holes for every text outline followed here, inked or the window's own.
-- Words on a solid coloured box (a chip, a green button) and dark words with a pale halo are left as their window
-- drew them: their holes show the box's own colour, not the world (decision 1859, calmWords). Words on a box as pale
-- as they are (white on the cream coin pill) get the rule: there a hole shows nothing and a 9 reads as a blob.
-- A window that changes its outline later (a thicker picked tab, a calm dark green on a green button) keeps its
-- colour; its thickness is kept as its own and comes back when the switch goes off. A border stroke (a button's or a
-- card's edge, ApplyStrokeMode Border) is never touched.
--
--   TextInk.watch(root)       follows every text outline under root once the switch is first on (UI.init: PlayerGui)
--   TextInk.watchWorld()      (switch inkWorld, issue 2991) the same for the words in the world: every BillboardGui and
--                             SurfaceGui under Workspace (signs, boards, rarity tags, bubbles). And words drawn with
--                             Roblox's old thin TextStroke, on screen or in the world, get a UIStroke of the same
--                             colour instead, so the rule and the plugs reach them. Off: the world's outlines go back
--                             to their own and the old strokes come back, within a minute.
--   TextInk.edge(size, own)   the outline words of `size` get: the rule while on, else `own` (room for a pill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FrameShare = require(Shared:WaitForChild("FrameShare"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TextInkViewRules = require(Shared:WaitForChild("TextInkViewRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LookTurns = require(script.Parent:WaitForChild("LookTurns"))
local TextInkPlugs = require(script.Parent:WaitForChild("TextInkPlugs"))

local TextInk = {}

TextInk.FLAG = TextInkViewRules.FLAG
TextInk.WORLD_FLAG = "inkWorld"
local MADE = "TextInk_FromOldStroke" -- attribute on a UIStroke made from old TextStroke: that stroke's transparency
TextInk.OWN = "TextInk_Own" -- attribute on the UIStroke: the thickness its window gave it
local JOIN = "TextInk_Join" -- its window's own line join, by name
local SET = "TextInk_Set" -- our last thickness write, so its change signal is told from the window's own writes

type Words = TextLabel | TextButton | TextBox

-- Every stroke followed, weakly: a destroyed window's strokes go with it.
local strokes: { [UIStroke]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local labels: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local looked: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- pieces already looked inside

local function isWords(piece: Instance?): boolean
	return piece ~= nil
		and (piece:IsA("TextLabel") or piece:IsA("TextButton") or piece:IsA("TextBox"))
		and not TextInkPlugs.owns(piece)
end

-- The screen scale of a piece: every UIScale on its way up (a window's fit, a press squash).
local scaleOf = Comfort.scaleOf

-- Whether a GuiObject draws a solid box (a pill, a chip, a button's face): words on it show its colour through their
-- holes, not the world, so they keep the outline their window chose (a calm button colour framed, decision 1859).
local function solid(piece: Instance?): boolean
	return piece ~= nil
		and piece:IsA("GuiObject")
		and (piece :: GuiObject).BackgroundTransparency < TextInkViewRules.SOLID
end

local function luminance(colour: Color3): number
	return 0.2126 * colour.R + 0.7152 * colour.G + 0.0722 * colour.B
end

-- Whether the outline is an ink edge round light words over the world: the look TextInk evens out. Dark words with a
-- pale halo (a step number in its circle) and words on a solid box are left as their window drew them.
-- Whether the middle of the words lies on their parent's box (a button's own words), not hanging off it over the world
-- (a menu button's caption under it). Before the first layout the box has no size: counted as on it.
local function onBox(words: Words, box: GuiObject): boolean
	local size = box.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return true
	end
	local at = box.AbsolutePosition
	local middle = words.AbsolutePosition + words.AbsoluteSize / 2
	return middle.X >= at.X
		and middle.X <= at.X + size.X
		and middle.Y >= at.Y
		and middle.Y <= at.Y + size.Y
end

-- Whether a solid box keeps its words' holes visible: its colour differs enough from the words'. A pale box (white
-- words on a cream pill, the coin count) shows no hole at all, so its words get the rule as over the world.
local function showsHoles(box: GuiObject, words: Words): boolean
	local b, t = box.BackgroundColor3, words.TextColor3
	return not TextInkViewRules.hidesHoles(
		TextInkViewRules.luminance(t.R, t.G, t.B),
		TextInkViewRules.luminance(b.R, b.G, b.B)
	)
end

local function inked(stroke: UIStroke, words: Words): boolean
	if solid(words) and showsHoles(words, words) then
		return false
	end
	local box = words.Parent
	if
		box ~= nil
		and solid(box)
		and onBox(words, box :: GuiObject)
		and showsHoles(box :: GuiObject, words)
	then
		return false
	end
	return luminance(stroke.Color) < luminance(words.TextColor3)
end

local function sizeOf(words: Words): number
	local scaled = words.TextScaled
	-- (textSizeFit, issues 2980, 2982) fixed-size words as Roblox draws them: grown by the player's text size and held
	-- by their size constraint, so the outline is 0.2 of the words seen, not of TextSize
	if not scaled and LiveFlags.isOn(Comfort.TEXT_SIZE_FLAG) then
		local limit = words:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint?
		if Comfort.textAdded(1) > 0 or LiveFlags.isOn("textFloorTrue") then
			-- (bigTextTrue, issue 4512; textFloorTrue, issue 4517) Roblox adds screen px and a constraint is in screen px: counted there
			local scale = Comfort.restScaleOf(words)
			return TextInkViewRules.drawn(
				words.TextSize * scale + Comfort.textAdded(1),
				1,
				if limit then limit.MinTextSize else nil,
				if limit then limit.MaxTextSize else nil
			) / scale
		end
		return TextInkViewRules.drawn(
			words.TextSize,
			Comfort.textScale(),
			if limit then limit.MinTextSize else nil,
			if limit then limit.MaxTextSize else nil
		)
	end
	local bounds = if scaled then words.TextBounds.Y else nil
	return TextInkViewRules.size(
		words.TextSize,
		scaled,
		bounds,
		if scaled then scaleOf(words) else 1
	)
end

local function write(stroke: UIStroke, thickness: number)
	if stroke:GetAttribute(SET) ~= thickness then
		stroke:SetAttribute(SET, thickness)
	end
	if math.abs(stroke.Thickness - thickness) > 1e-3 then
		stroke.Thickness = thickness
	end
end

local function restore(stroke: UIStroke)
	local own = stroke:GetAttribute(TextInk.OWN)
	if typeof(own) ~= "number" then
		return
	end
	local join = stroke:GetAttribute(JOIN)
	-- cleared first, so the change signal below reads the write as the window's own and stops there
	stroke:SetAttribute(SET, nil)
	stroke:SetAttribute(TextInk.OWN, nil)
	stroke:SetAttribute(JOIN, nil)
	stroke.Thickness = own
	if join == "Bevel" then
		stroke.LineJoinMode = Enum.LineJoinMode.Bevel
	elseif join == "Miter" then
		stroke.LineJoinMode = Enum.LineJoinMode.Miter
	elseif join == "Round" then
		stroke.LineJoinMode = Enum.LineJoinMode.Round
	end
end

-- (inkPlugs, issue 2715) every text outline, inked or the window's own: its holes are filled where it folds in them.
-- The plugs copy the words' letters and hide while they fade, so those are followed too, from the first time a word is
-- seen with the switch on (nothing more is listened to while it is off).
local applyWords: (words: Instance) -> ()
local PLACE =
	{ "TextXAlignment", "TextYAlignment", "TextWrapped", "LineHeight", "TextTruncate", "ZIndex" }
local lettered: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local placed: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function plug(stroke: UIStroke)
	local parent = stroke.Parent
	if not (parent and isWords(parent)) then
		return
	end
	if LiveFlags.isOn(TextInkPlugs.FLAG) and not lettered[parent] then
		lettered[parent] = true
		local function again()
			applyWords(parent)
		end
		for _, property in { "Text", "TextTransparency", "FontFace", "RichText" } do
			parent:GetPropertyChangedSignal(property):Connect(again)
		end
	end
	-- (inkCover, issue 3297) where the letters sit in their box: a window that sets these after its words were first
	-- drawn left the plugs and face where the old values put them
	if LiveFlags.isOn(TextInkPlugs.COVER_FLAG) and not placed[parent] then
		placed[parent] = true
		for _, property in PLACE do
			parent:GetPropertyChangedSignal(property):Connect(function()
				applyWords(parent)
			end)
		end
	end
	TextInkPlugs.update(stroke, parent, sizeOf(parent :: any))
end

-- (inkWorld) an outline outside the PlayerGui: a sign or tag in the world
local function inWorld(stroke: UIStroke): boolean
	return stroke:FindFirstAncestorWhichIsA("PlayerGui") == nil
end

local function apply(stroke: UIStroke)
	local parent = stroke.Parent
	if
		parent
		and isWords(parent)
		and inWorld(stroke)
		and not LiveFlags.isOn(TextInk.WORLD_FLAG)
	then
		restore(stroke)
		TextInkPlugs.update(stroke, parent, 0, true)
		return
	end
	local outlinesWords = isWords(parent)
		and stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual
		and inked(stroke, parent :: any)
	if not (outlinesWords and LiveFlags.isOn(TextInk.FLAG)) then
		restore(stroke)
		plug(stroke)
		return
	end
	if typeof(stroke:GetAttribute(TextInk.OWN)) ~= "number" then
		stroke:SetAttribute(TextInk.OWN, stroke.Thickness)
		stroke:SetAttribute(JOIN, stroke.LineJoinMode.Name)
	end
	write(stroke, TextInkViewRules.thickness(sizeOf(parent :: any)))
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	plug(stroke)
end

applyWords = function(words: Instance)
	for _, child in words:GetChildren() do
		if child:IsA("UIStroke") then
			apply(child :: UIStroke)
		end
	end
end

-- A label's words change size: its outline follows.
local function followWords(words: Instance)
	if labels[words] then
		return
	end
	labels[words] = true
	local function again()
		applyWords(words)
	end
	-- plain properties only: a computed one (TextBounds, AbsolutePosition) is listened to only where it matters
	for _, property in
		{
			"TextSize",
			"TextScaled",
			"TextColor3",
			"BackgroundTransparency",
			"BackgroundColor3",
			"Position",
			"AnchorPoint",
			"Size",
		}
	do
		words:GetPropertyChangedSignal(property):Connect(again)
	end
	words:GetAttributeChangedSignal(Kit.KEPT_SMALL):Connect(again) -- held at a size, or let go (issue 4673)
	-- (issue 4109) An outline taken off its words (destroyed, or moved away) took nothing with it: the plugs and face
	-- stayed, in the outline's ink, behind words that had gone back to that same ink (the Supplies prices a player
	-- could pay were dark blobs). They go with the last outline. On the words, so it goes when they do.
	words.ChildRemoved:Connect(function(child: Instance)
		if not child:IsA("UIStroke") then
			return
		end
		if words:FindFirstChildOfClass("UIStroke") then
			applyWords(words)
		else
			TextInkPlugs.update(child :: UIStroke, words, 0, true)
		end
	end)

	local label = words :: TextLabel
	local bounds: { RBXScriptConnection } = {}
	local function measure()
		-- TextScaled words: their drawn size is read from TextBounds, so it is followed while they scale
		if label.TextScaled and #bounds == 0 then
			table.insert(bounds, label:GetPropertyChangedSignal("TextBounds"):Connect(again))
		elseif not label.TextScaled and #bounds > 0 then
			local gone = table.remove(bounds) :: RBXScriptConnection
			gone:Disconnect()
		end
	end
	measure()
	label:GetPropertyChangedSignal("TextScaled"):Connect(measure)
	local box = words.Parent
	if box and box:IsA("GuiObject") then
		-- (issue 4031) These two listen on the box, not on the words, so Roblox does not drop them when the words are
		-- destroyed: a row of tab words redrawn inside a box that stays (the HUD's waiting faces, a window's tabs, the
		-- town map's places) left two more behind on every redraw, each holding its destroyed words, for the whole
		-- session. They go with the words.
		local onBox = {
			box:GetPropertyChangedSignal("BackgroundTransparency"):Connect(again),
			box:GetPropertyChangedSignal("BackgroundColor3"):Connect(again),
		}
		words.Destroying:Connect(function()
			for _, connection in onBox do
				connection:Disconnect()
			end
		end)
		if solid(box) then
			-- whether the words hang off their box is read from the layout: once more after it settles
			task.defer(again)
		end
	end
end

local function followNow(stroke: UIStroke)
	if strokes[stroke] then
		return
	end
	strokes[stroke] = true
	stroke:GetPropertyChangedSignal("Thickness"):Connect(function()
		local set = stroke:GetAttribute(SET)
		if typeof(set) == "number" and math.abs(stroke.Thickness - set) < 1e-3 then
			return -- our own write
		end
		-- the window set its own thickness: kept for when the switch goes off, and the rule again while on
		if typeof(stroke:GetAttribute(TextInk.OWN)) == "number" then
			stroke:SetAttribute(TextInk.OWN, stroke.Thickness)
		end
		apply(stroke)
	end)
	-- Kit.stroke parents the stroke, then the caller makes it a border: that one is put back as it was
	for _, property in { "ApplyStrokeMode", "Color", "Transparency", "Enabled" } do
		stroke:GetPropertyChangedSignal(property):Connect(function()
			apply(stroke)
		end)
	end
	stroke:GetPropertyChangedSignal("Parent"):Connect(function()
		local parent = stroke.Parent
		if parent and isWords(parent) then
			followWords(parent)
		end
		apply(stroke)
	end)
	local parent = stroke.Parent
	if parent and isWords(parent) then
		followWords(parent)
	end
	apply(stroke)
end

-- (inkSpread, issue 4514) Following one outline is up to a hundred reads and writes and four labels, and the HUD
-- arrives at a join with hundreds of outlines at once: all in one go it stood slow devices still for seconds. While a
-- frame has room an outline is followed at once, as before; past that it waits for the next frames, words on screen
-- first. An outline that waits needs no listeners: it is read as it is when its turn comes, once, however often its
-- window or the warm theme changed it in between.
local share = FrameShare.new()
local waiting: { [UIStroke]: boolean } = setmetatable({}, { __mode = "k" }) :: any
type Line = { from: number, list: { UIStroke } }
local shownLine: Line = { from = 1, list = {} }
local hiddenLine: Line = { from = 1, list = {} }
local turnSet = false

local function onScreen(piece: Instance): boolean
	if LookTurns.on() then
		return LookTurns.coverOf(piece) == nil -- one answer for a box, not a walk up for every outline in it
	end
	local at = piece.Parent
	while at and at:IsA("GuiObject") do
		if not (at :: GuiObject).Visible then
			return false
		end
		at = at.Parent
	end
	return true
end

local function nextIn(line: Line): UIStroke?
	if line.from > #line.list then
		line.from = 1
		table.clear(line.list)
		return nil
	end
	line.from += 1
	return line.list[line.from - 1]
end

local work: () -> ()
local function timed(stroke: UIStroke)
	-- booked before the work, so an outline that errors never leaves the ones behind it waiting
	if not turnSet then
		turnSet = true
		task.delay(0, function()
			turnSet = false
			share.nextFrame()
			work()
		end)
	end
	local began = os.clock()
	followNow(stroke)
	share.took(os.clock() - began)
end

work = function()
	while share.room() do
		local stroke = nextIn(shownLine) or nextIn(hiddenLine)
		if stroke == nil then
			return
		end
		waiting[stroke] = nil
		if stroke.Parent ~= nil then -- taken away while it waited: it is seen again if it comes back
			timed(stroke)
		end
	end
end

local function follow(stroke: UIStroke)
	if strokes[stroke] or waiting[stroke] then
		return
	elseif not LiveFlags.isOn(FrameShare.FLAG) then
		followNow(stroke)
	elseif share.room() then
		timed(stroke)
	else
		waiting[stroke] = true
		table.insert((if onScreen(stroke) then shownLine else hiddenLine).list, stroke)
	end
end

-- The outlines are copied out first: applying one can follow new ones (inkCover's plug outlines), and adding keys to
-- `strokes` while walking it lets Luau skip keys when the table grows. Whether it grows there depends on when the
-- collector last cleared the weak table, so a word could keep its old plugs on one machine and not another (main's
-- full check, 2026-12-18: InkCoverOn red on GitHub's desktop size only).
local function applyAll()
	local list: { UIStroke } = {}
	for stroke in strokes do
		table.insert(list, stroke)
	end
	for _, stroke in list do
		if stroke.Parent ~= nil then
			apply(stroke)
		end
	end
end

-- The outline light words of `size` design px get over the world: TextInk's while the switch is on, else `own`. For a
-- window that leaves room for its words' outline (a pill sized to its number).
function TextInk.edge(size: number, own: number): number
	return if LiveFlags.isOn(TextInk.FLAG)
		then TextInkViewRules.thickness(size * Comfort.textScale(size))
		else own
end

-- Follow every text outline under root, now and as windows are drawn.
local function start(root: Instance)
	for _, piece in root:GetDescendants() do
		if piece:IsA("UIStroke") then
			follow(piece :: UIStroke)
		end
	end
	root.DescendantAdded:Connect(function(piece: Instance)
		if looked[piece] then
			return
		elseif piece:IsA("UIStroke") then
			follow(piece :: UIStroke)
		elseif piece:IsA("GuiBase2d") and #piece:GetChildren() > 0 then
			-- a window built whole and then parented: Roblox names each piece in it, but look inside once as well, so
			-- no outline is missed wherever the signal stops (the cloud UI gate names only the top piece). Each piece
			-- looked through is marked, so the signals for the pieces inside it do not look again.
			for _, inside in piece:GetDescendants() do
				if inside:IsA("UIStroke") then
					follow(inside :: UIStroke)
				elseif inside:IsA("GuiBase2d") then
					looked[inside] = true
				end
			end
		end
	end)
end

-- Nothing is walked or listened to until a switch is first on (textInk, or inkPlugs for the holes): both off, the
-- PlayerGui costs nothing and nothing here can fail. Once started it keeps following, so turning a switch off puts
-- every outline back.
local roots: { Instance } = {}
local started = false
local heard = false
local function anyOn(): boolean
	return LiveFlags.isOn(TextInk.FLAG) or LiveFlags.isOn(TextInkPlugs.FLAG)
end
local function startAll()
	if started or not anyOn() then
		return
	end
	started = true
	for _, root in roots do
		start(root)
	end
end

function TextInk.watch(root: Instance)
	table.insert(roots, root)
	if not heard then
		heard = true
		local function flipped()
			if started then
				applyAll()
			else
				-- on a server that had not read its switches at the join they all arrive together: start once the
				-- last is in, so inkSpread counts whichever comes first
				task.defer(startAll)
			end
		end
		for _, flag in { TextInk.FLAG, TextInkPlugs.FLAG, TextInkPlugs.COVER_FLAG } do
			ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
				:Connect(flipped)
		end
		-- (textSizeFit) the player's text size or the switch changes how big the words draw
		local function sizes()
			if started then
				applyAll()
			end
		end
		-- (textFloorTrue) so does another least size: the plugs hold a copy of it. A step later, as a window that
		-- changed size may still get its scale, and an open one holds its words anew after this (issue 4673)
		local function later()
			task.defer(sizes)
		end
		Comfort.onTextScaleChanged(later)
		Comfort.onFloorChanged(later)
	end
	if started then
		start(root)
	else
		startAll()
	end
end

-- (inkWorld) Words drawn with Roblox's old TextStroke: a thin 1 px edge that leaves every hole open. While the switch is
-- on they get a UIStroke of the same colour and see-through (TextInk then gives it the rule and the plugs) and the old
-- edge is hidden; a later write to the old edge (a fade) moves to the new one. Off: the old edge comes back.
local oldWords: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function made(words: Instance): UIStroke?
	for _, child in words:GetChildren() do
		if child:IsA("UIStroke") and typeof(child:GetAttribute(MADE)) == "number" then
			return child :: UIStroke
		end
	end
	return nil
end
local function convert(words: Instance)
	if not (words:IsA("TextLabel") or words:IsA("TextButton")) or TextInkPlugs.owns(words) then
		return
	end
	local label = words :: TextLabel
	local mine = made(words)
	if not LiveFlags.isOn(TextInk.WORLD_FLAG) then
		if mine then
			label.TextStrokeTransparency = mine:GetAttribute(MADE) :: number
			restore(mine)
			TextInkPlugs.update(mine, words, 0, true)
			mine:Destroy()
		end
		return
	end
	if mine then
		if label.TextStrokeTransparency < 1 then
			-- the window faded its old edge: the new one follows and the old stays hidden
			mine:SetAttribute(MADE, label.TextStrokeTransparency)
			mine.Transparency = label.TextStrokeTransparency
			mine.Color = label.TextStrokeColor3
			label.TextStrokeTransparency = 1
		end
		return
	end
	if label.TextStrokeTransparency >= 1 or label:FindFirstChildOfClass("UIStroke") ~= nil then
		return
	end
	local stroke = Instance.new("UIStroke")
	stroke.Name = "TextInkStroke"
	stroke:SetAttribute(MADE, label.TextStrokeTransparency)
	stroke.Color = label.TextStrokeColor3
	stroke.Transparency = label.TextStrokeTransparency
	stroke.Thickness = 1
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	label.TextStrokeTransparency = 1
	stroke.Parent = label
end
local function seeNow(words: Instance)
	if oldWords[words] then
		return
	end
	oldWords[words] = true
	(words :: TextLabel):GetPropertyChangedSignal("TextStrokeTransparency"):Connect(function()
		convert(words)
	end)
	convert(words)
end
-- (lookSpread, issue 4685) hidden words that arrive when the frame is full are looked at in a later frame or when they
-- are shown
local turns = LookTurns.new(seeNow)
local function seeOld(words: Instance)
	if oldWords[words] or not (words:IsA("TextLabel") or words:IsA("TextButton")) then
		return
	elseif LookTurns.on() then
		turns.add(words)
	else
		seeNow(words)
	end
end

local worldWatched = false
local function startWorld()
	if worldWatched or not LiveFlags.isOn(TextInk.WORLD_FLAG) or not anyOn() then
		return
	end
	worldWatched = true
	-- screen words with an old edge too
	for _, root in roots do
		for _, piece in root:GetDescendants() do
			seeOld(piece)
		end
		root.DescendantAdded:Connect(seeOld)
	end
	-- the world: only what sits in a BillboardGui or SurfaceGui is looked at
	local function worldPiece(piece: Instance)
		if
			(piece:IsA("TextLabel") or piece:IsA("TextButton"))
			and piece:FindFirstAncestorWhichIsA("LayerCollector") ~= nil
		then
			seeOld(piece)
		end
	end
	for _, piece in Workspace:GetDescendants() do
		worldPiece(piece)
	end
	Workspace.DescendantAdded:Connect(worldPiece)
	TextInk.watch(Workspace)
end

function TextInk.watchWorld()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TextInk.WORLD_FLAG)
		:Connect(function()
			if worldWatched then
				applyAll()
				-- copied first, as in applyAll: a convert can follow new words
				local list: { Instance } = {}
				for words in oldWords do
					table.insert(list, words)
				end
				for _, words in list do
					convert(words)
				end
			else
				startWorld()
			end
		end)
	for _, flag in { TextInk.FLAG, TextInkPlugs.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(startWorld)
	end
	startWorld()
end

return TextInk
