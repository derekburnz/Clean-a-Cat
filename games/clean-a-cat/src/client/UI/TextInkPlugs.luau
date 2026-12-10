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
--   TextInkPlugs.update(stroke, words, size)   puts in, updates or takes away the plugs of one text outline (TextInk)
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

type Set = { plugs: { TextLabel }, face: TextLabel, links: { RBXScriptConnection }, size: number }
local sets: { [Instance]: Set } = setmetatable({}, { __mode = "k" }) :: any

-- Whether a label is one of the plugs' own (its outline is theirs, never followed or plugged again).
function TextInkPlugs.owns(piece: Instance): boolean
	return piece.Name == TextInkPlugs.PLUG or piece.Name == TextInkPlugs.FACE
end

local function remove(words: Instance)
	local set = sets[words]
	if set == nil then
		return
	end
	sets[words] = nil
	for _, link in set.links do
		link:Disconnect()
	end
	for _, plug in set.plugs do
		plug:Destroy()
	end
	set.face:Destroy()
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

-- Draws the set as the words and their outline are now.
local function draw(set: Set, stroke: UIStroke, words: Words, edge: number, reach: number)
	local shown = words.TextTransparency < 0.01 and stroke.Transparency < 0.01 and words.Text ~= ""
	local ink = stroke.Color
	local text = if words.RichText
		then TextInkViewRules.plugText(words.Text, hexOf(ink))
		else words.Text
	for index, plug in set.plugs do
		put(plug, "Visible", shown)
		if not shown then
			continue -- hidden plugs are brought up to date when they show again
		end
		mirror(words, plug)
		put(plug, "Text", text)
		put(plug, "TextColor3", ink)
		-- a window fading every TextLabel under it (RewardPop, CounterCard) reaches the plugs too: shown, they are solid
		put(plug, "TextTransparency", 0)
		local line = plug:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if line then
			put(line, "Color", ink)
			put(line, "Thickness", edge)
		end
		local pad = plug:FindFirstChildOfClass("UIPadding") :: UIPadding?
		if pad then
			local x = SIDES[index].X * reach
			put(pad, "PaddingLeft", UDim.new(0, x))
			put(pad, "PaddingRight", UDim.new(0, -x))
		end
	end
	local face = set.face
	put(face, "Visible", shown)
	if shown then
		mirror(words, face)
		put(face, "Text", words.Text)
		put(face, "TextColor3", words.TextColor3)
		put(face, "TextTransparency", 0)
		tint(words, face)
	end
end

local function build(words: Words): Set
	local set: Set = { plugs = {}, face = newLabel(TextInkPlugs.FACE, words), links = {}, size = 0 }
	for _ = 1, #SIDES do
		local plug = newLabel(TextInkPlugs.PLUG, words)
		local line = Instance.new("UIStroke")
		line.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		line.LineJoinMode = Enum.LineJoinMode.Round
		line.Parent = plug
		local pad = Instance.new("UIPadding")
		pad.Parent = plug
		plug.Parent = words
		table.insert(set.plugs, plug)
	end
	-- after the plugs, so it draws over them (siblings at one ZIndex draw in tree order)
	set.face.Parent = words
	return set
end

local function needs(stroke: UIStroke, words: Instance, size: number): (boolean, number, number)
	if not LiveFlags.isOn(TextInkPlugs.FLAG) or not stroke.Enabled or not fits(words) then
		return false, 0, 0
	end
	if stroke.ApplyStrokeMode ~= Enum.ApplyStrokeMode.Contextual then
		return false, 0, 0
	end
	return TextInkViewRules.plugs(stroke.Thickness, size)
end

function TextInkPlugs.update(stroke: UIStroke, words: Instance, size: number)
	local ok, edge, reach = needs(stroke, words, size)
	local set = sets[words]
	if not ok then
		remove(words)
		return
	end
	local label = (words :: any) :: Words
	if set == nil then
		set = build(label)
		sets[words] = set
		local function again()
			local now = sets[words]
			if now == nil then
				return
			end
			local still, e, r = needs(stroke, words, now.size)
			if still then
				draw(now, stroke, label, e, r)
			else
				remove(words)
			end
		end
		-- what TextInk does not listen to: the words' letters and fades, and the outline's colour and fade
		for _, property in
			{
				"Text",
				"TextTransparency",
				"RichText",
				"FontFace",
				"TextXAlignment",
				"TextYAlignment",
			}
		do
			table.insert(set.links, words:GetPropertyChangedSignal(property):Connect(again))
		end
		for _, property in
			{ "TextWrapped", "LineHeight", "TextTruncate", "MaxVisibleGraphemes", "ZIndex" }
		do
			table.insert(set.links, words:GetPropertyChangedSignal(property):Connect(again))
		end
		for _, property in { "Transparency", "Enabled" } do
			table.insert(set.links, stroke:GetPropertyChangedSignal(property):Connect(again))
		end
		table.insert(
			set.links,
			stroke:GetPropertyChangedSignal("Parent"):Connect(function()
				if stroke.Parent ~= words then
					remove(words)
				end
			end)
		)
		table.insert(
			set.links,
			words.ChildAdded:Connect(function(child)
				if child:IsA("UIGridStyleLayout") then
					remove(words)
				elseif child:IsA("UIGradient") then
					again()
				end
			end)
		)
		table.insert(
			set.links,
			words.ChildRemoved:Connect(function(child)
				if child:IsA("UIGradient") then
					again()
				end
			end)
		)
		-- a gradient that moves (a shine sweeping the words) moves on the face too
		local theirs = words:FindFirstChildOfClass("UIGradient")
		if theirs then
			table.insert(
				set.links,
				theirs.Changed:Connect(function()
					local now = sets[words]
					if now then
						tint(words, now.face)
					end
				end)
			)
		end
	end
	set.size = size
	draw(set, stroke, label, edge, reach)
end

return TextInkPlugs
