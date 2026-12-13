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
--   TextInk.edge(size, own)   the outline words of `size` get: the rule while on, else `own` (room for a pill)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TextInkViewRules = require(Shared:WaitForChild("TextInkViewRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local TextInkPlugs = require(script.Parent:WaitForChild("TextInkPlugs"))

local TextInk = {}

TextInk.FLAG = TextInkViewRules.FLAG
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
local function scaleOf(piece: Instance): number
	local scale = 1
	local at: Instance? = piece
	while at ~= nil and not at:IsA("LayerCollector") do
		local found = at:FindFirstChildOfClass("UIScale") :: UIScale?
		if found then
			scale *= found.Scale
		end
		at = at.Parent
	end
	return scale
end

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
local lettered: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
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
	TextInkPlugs.update(stroke, parent, sizeOf(parent :: any))
end

local function apply(stroke: UIStroke)
	local parent = stroke.Parent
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
		box:GetPropertyChangedSignal("BackgroundTransparency"):Connect(again)
		box:GetPropertyChangedSignal("BackgroundColor3"):Connect(again)
		if solid(box) then
			-- whether the words hang off their box is read from the layout: once more after it settles
			task.defer(again)
		end
	end
end

local function follow(stroke: UIStroke)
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

local function applyAll()
	for stroke in strokes do
		if stroke.Parent ~= nil then
			apply(stroke)
		end
	end
end

-- The outline light words of `size` design px get over the world: TextInk's while the switch is on, else `own`. For a
-- window that leaves room for its words' outline (a pill sized to its number).
function TextInk.edge(size: number, own: number): number
	return if LiveFlags.isOn(TextInk.FLAG)
		then TextInkViewRules.thickness(size * Comfort.textScale())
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
		if piece:IsA("UIStroke") then
			follow(piece :: UIStroke)
		elseif piece:IsA("GuiBase2d") and not looked[piece] and #piece:GetChildren() > 0 then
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
				startAll()
			end
		end
		for _, flag in { TextInk.FLAG, TextInkPlugs.FLAG } do
			ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
				:Connect(flipped)
		end
		-- (textSizeFit) the player's text size or the switch changes how big the words draw
		Comfort.onTextScaleChanged(function()
			if started then
				applyAll()
			end
		end)
	end
	if started then
		start(root)
	else
		startAll()
	end
end

return TextInk
