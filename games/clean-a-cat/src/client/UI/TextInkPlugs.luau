--!strict
-- TextInkPlugs: fills the letter holes Roblox's outline leaves bare, behind the switch inkPlugs (issue 2715, Derek
-- 2026-12-10: "the inside of letters don't show the proper thickness of lettering bordering ... across my entire
-- game"). Roblox's text outline folds over itself inside a hole thinner than twice the outline and leaves a light dot
-- in the middle (why and the numbers: shared/TextInkViewRules.luau, "Why plugs"). TextInk calls this for every text
-- outline it follows; while the switch is on and the outline folds, the words get three child labels:
--   * two plugs: the same words in the outline's colour with a thin outline of their own, nudged by the rest of the
--     outline's thickness left and right (a UIPadding, so their box stays the words' own box);
--   * a face: the same words in their own colour on top, so the plugs show only where the outline is, and in the holes.
-- The words' own letters and outline stay as they are under them, so nothing moves or changes size, and turning the
-- switch off takes the three away. While the words or their outline fade (any transparency), the three hide, so a fade
-- never draws the letters twice. The plugs and face are TextLabels: code that looks for a TextLabel child of a
-- TextButton by class can find one (Review-QA on PR 2739); find words by name. A gradient tinting the words is copied onto the face and followed. Words with a layout
-- inside them and TextBoxes are left alone.
--
--   TextInkPlugs.update(stroke, words, size, off)  puts in, updates or takes away the plugs of one text outline
--                                              (TextInk); `off` takes them away (a world sign while inkWorld is off)
--   TextInkPlugs.owns(piece)                   whether a label is a plug or face (TextInk leaves their outlines alone)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TextInkViewRules = require(Shared:WaitForChild("TextInkViewRules"))

local TextInkPlugs = {}

TextInkPlugs.FLAG = TextInkViewRules.PLUG_FLAG
TextInkPlugs.PLUG = "TextInkPlug" -- the plugs' name (the UI gate counts them)
TextInkPlugs.COUNT = 2
TextInkPlugs.FACE = "TextInkFace"

type Words = TextLabel | TextButton

-- The properties the plugs and the face copy from their words, so they draw the same letters in the same place.
local MIRROR = {
	"FontFace",
	"TextSize",
	"TextScaled",
	"TextWrapped",
	"TextXAlignment",
	"TextYAlignment",
	"RichText",
	"LineHeight",
	"TextTruncate",
	"MaxVisibleGraphemes",
	"ZIndex",
}
-- two nudges, one each way across: measured to fill every hole as three, four or eight do, with the fewest labels
-- (issue 2715: four per word made the small phone UI gate run past its time)
local SIDES = { Vector2.new(1, 0), Vector2.new(-1, 0) }
-- (inkCover, issue 3297) one more plug, not nudged, with a thick outline of its own: it hides the words' own letters
-- where a device draws them a few px off the copies (TextInkViewRules, "inkCover"). Drawn after the side plugs and
-- under the face. It carries the plugs' name, so everything that finds a plug finds it; its Side is 3.
TextInkPlugs.COVER_FLAG = TextInkViewRules.COVER_FLAG
local COVER = Vector2.new(0, 0)

-- How many plugs a word carries now.
local function count(): number
	return #SIDES + (if LiveFlags.isOn(TextInkPlugs.COVER_FLAG) then 1 else 0)
end

-- Nothing about a word is kept in a table that holds it: its plugs and face are its own children, found by name, and
-- this module listens to nothing of its own but a moving gradient: TextInk, which already follows every outlined word,
-- calls update when the words' letters, size, colour or fade or the outline change. Issue 2715: a
-- table of sets with a dozen links per word leaked every rebuilt window and ran the UI gate out of memory.
local tinted: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Whether a label is one of the plugs' own (its outline is theirs, never followed or plugged again).
function TextInkPlugs.owns(piece: Instance): boolean
	return piece.Name == TextInkPlugs.PLUG or piece.Name == TextInkPlugs.FACE
end

-- The word's plugs, in their side order, and its face.
local function find(words: Instance): ({ TextLabel }, TextLabel?)
	local plugs: { TextLabel } = {}
	local sides: { [TextLabel]: number } = {}
	local face: TextLabel? = nil
	for _, child in words:GetChildren() do
		if not child:IsA("TextLabel") then
			continue
		end
		local label = child :: TextLabel
		if label.Name == TextInkPlugs.PLUG then
			table.insert(plugs, label)
			local side = label:GetAttribute("Side")
			sides[label] = if typeof(side) == "number" then side else 0
		elseif label.Name == TextInkPlugs.FACE then
			face = label
		end
	end
	table.sort(plugs, function(x: TextLabel, y: TextLabel): boolean
		return sides[x] < sides[y]
	end)
	return plugs, face
end

local function remove(words: Instance)
	local plugs, face = find(words)
	for _, plug in plugs do
		plug:Destroy()
	end
	if face then
		face:Destroy()
	end
end

-- Whether the words can carry plugs: a label or button (a TextBox draws its own cursor) with no layout inside that
-- would line the plugs up as items.
local function fits(words: Instance): boolean
	if not (words:IsA("TextLabel") or words:IsA("TextButton")) then
		return false
	end
	return words:FindFirstChildWhichIsA("UIGridStyleLayout") == nil
end

-- The face wears the words' gradient (a ribbon's tint on its white letters), so the letters on top look as before.
local TINT = { "Color", "Transparency", "Rotation", "Offset", "Enabled" }
local function tint(words: Instance, face: TextLabel)
	local theirs = words:FindFirstChildOfClass("UIGradient") :: UIGradient?
	local had = face:FindFirstChildOfClass("UIGradient") :: UIGradient?
	if theirs == nil then
		if had then
			had:Destroy()
		end
		return
	end
	local mine: UIGradient = if had then had else Instance.new("UIGradient")
	mine.Parent = face
	for _, property in TINT do
		local value = (theirs :: any)[property]
		if (mine :: any)[property] ~= value then
			(mine :: any)[property] = value
		end
	end
end

local function hexOf(colour: Color3): string
	return colour:ToHex()
end

-- Writes a property only when it differs: a write that changes nothing still costs a relayout on a phone.
local function put(piece: Instance, property: string, value: any)
	if (piece :: any)[property] ~= value then
		(piece :: any)[property] = value
	end
end

local function mirror(words: Words, label: TextLabel)
	for _, property in MIRROR do
		put(label, property, (words :: any)[property])
	end
	local floor = words:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint?
	local mine = label:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint?
	if floor and mine then
		put(mine, "MinTextSize", floor.MinTextSize)
		put(mine, "MaxTextSize", floor.MaxTextSize)
	elseif floor then
		floor:Clone().Parent = label
	elseif mine then
		mine:Destroy()
	end
end

local function newLabel(name: string, words: Words): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Size = UDim2.fromScale(1, 1)
	label.Position = UDim2.fromScale(0, 0)
	label.AnchorPoint = Vector2.zero
	label.TextStrokeTransparency = 1
	label.Active = false
	label.Selectable = false
	label.AutoLocalize = words.AutoLocalize
	return label
end

-- Draws the plugs and face as the words and their outline are now.
local function draw(
	plugs: { TextLabel },
	face: TextLabel,
	stroke: UIStroke,
	words: Words,
	edge: number,
	reach: number
)
	local shown = words.TextTransparency < 0.01 and stroke.Transparency < 0.01 and words.Text ~= ""
	local ink = stroke.Color
	local text = if words.RichText
		then TextInkViewRules.plugText(words.Text, hexOf(ink))
		else words.Text
	for index, plug in plugs do
		put(plug, "Visible", shown)
		if not shown then
			continue -- hidden plugs are brought up to date when they show again
		end
		mirror(words, plug)
		put(plug, "Text", text)
		put(plug, "TextColor3", ink)
		-- a window fading every TextLabel under it (RewardPop, CounterCard) reaches the plugs too: shown, they are solid
		put(plug, "TextTransparency", 0)
		local side = SIDES[index] or COVER
		local line = plug:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if line then
			put(line, "Color", ink)
			put(
				line,
				"Thickness",
				if side == COVER then TextInkViewRules.cover(stroke.Thickness) else edge
			)
		end
		local pad = plug:FindFirstChildOfClass("UIPadding") :: UIPadding?
		if pad then
			local x = side.X * reach
			put(pad, "PaddingLeft", UDim.new(0, x))
			put(pad, "PaddingRight", UDim.new(0, -x))
		end
	end
	put(face, "Visible", shown)
	if shown then
		mirror(words, face)
		put(face, "Text", words.Text)
		put(face, "TextColor3", words.TextColor3)
		put(face, "TextTransparency", 0)
		tint(words, face)
	end
end

local function build(words: Words): ({ TextLabel }, TextLabel)
	local plugs: { TextLabel } = {}
	for side = 1, count() do
		local plug = newLabel(TextInkPlugs.PLUG, words)
		plug:SetAttribute("Side", side)
		local line = Instance.new("UIStroke")
		line.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		line.LineJoinMode = Enum.LineJoinMode.Round
		line.Parent = plug
		local pad = Instance.new("UIPadding")
		pad.Parent = plug
		plug.Parent = words
		table.insert(plugs, plug)
	end
	-- after the plugs, so it draws over them (siblings at one ZIndex draw in tree order)
	local face = newLabel(TextInkPlugs.FACE, words)
	face.Parent = words
	return plugs, face
end

local function needs(stroke: UIStroke, words: Instance, size: number): (boolean, number, number)
	if not LiveFlags.isOn(TextInkPlugs.FLAG) or not stroke.Enabled or not fits(words) then
		return false, 0, 0
	end
	if stroke.ApplyStrokeMode ~= Enum.ApplyStrokeMode.Contextual or stroke.Parent ~= words then
		return false, 0, 0
	end
	return TextInkViewRules.plugs(stroke.Thickness, size)
end

-- (issue 4876) The outline that draws the letters, for a border on the same label (the 2x coins price: outlined words in
-- a pill with a rim). The plugs are that outline's: the border's turn took them away and the next turn built them
-- again, on every change.
local function lettersBeside(stroke: UIStroke, words: Instance): UIStroke?
	if stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
		return nil
	end
	for _, child in words:GetChildren() do
		if
			child:IsA("UIStroke")
			and (child :: UIStroke).ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual
		then
			return child :: UIStroke
		end
	end
	return nil
end

-- A gradient on the words that moves (a shine sweeping them) moves on the face too.
local function followTint(words: Instance)
	local theirs = words:FindFirstChildOfClass("UIGradient")
	if theirs == nil or tinted[theirs] then
		return
	end
	tinted[theirs] = true
	theirs.Changed:Connect(function()
		local _, face = find(words)
		if face then
			tint(words, face)
		end
	end)
end

function TextInkPlugs.update(from: UIStroke, words: Instance, size: number, off: boolean?)
	local stroke = lettersBeside(from, words) or from
	local ok, edge, reach = needs(stroke, words, size)
	if off then
		ok = false
	end
	local plugs, face = find(words)
	if not ok then
		if face or #plugs > 0 then
			remove(words)
		end
		return
	end
	local label = (words :: any) :: Words
	if face == nil or #plugs ~= count() then
		remove(words)
		plugs, face = build(label)
	end
	followTint(words)
	draw(plugs, face :: TextLabel, stroke, label, edge, reach)
end

return TextInkPlugs
