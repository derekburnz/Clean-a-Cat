--!strict
-- CrateNote (switch crateNotes, issue 5137): the small side notes for crates that came: the crate's picture and
-- "+1 Royal Crate" in outlined words with no box, at the right edge under the goal card (and under the Starter Pack, the
-- group tile or one of Suds's cards where they stand there), above a phone's jump button. Nothing in it can be pressed or
-- selected, so it never stops a tap, a walk or a controller. It shows over an open window too: a crate claimed or
-- bought there is told at once.
--
--   CrateNote.setHeld(fn)        fn() true while notes wait (UI/init: the wash, the recap, the final scene, a roll)
--   CrateNote.add(kind, count)   crates that came
--   CrateNote.take(kind, count)  a roll shows these itself; false when none of them waits
--   CrateNote.told()             whether a note waits, shows or showed a moment ago
--   CrateNote.clear()            the UI gate's scenes: none waiting, none shown
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateNoteRules = require(Shared:WaitForChild("CrateNoteRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local DecorCrateRules = require(Shared:WaitForChild("DecorCrateRules"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local OfferStack = require(script.Parent:WaitForChild("HUD"):WaitForChild("OfferStack"))
local QuestTracker = require(script.Parent:WaitForChild("HUD"):WaitForChild("QuestTracker"))
local StarterAd = require(script.Parent:WaitForChild("HUD"):WaitForChild("StarterAd"))
local SudsBubble = require(script.Parent:WaitForChild("SudsBubble"))
local TextRoom = require(script.Parent:WaitForChild("TextRoom"))

local CrateNote = {}

CrateNote.LAYER = "CrateNoteLayer"

local DISPLAY_ORDER = 44 -- over the windows, under the reward pop up (45)
local HIGH = 46 -- design px: a note's row
local PIC = 44 -- design px
local TEXT = 25 -- design px
local GAP = 6 -- design px between the picture and the words
local WIDE = 260 -- design px: the room a note is given before its words are measured
local EDGE = 20 -- design px from the right edge, as the coins
local UNDER = 10 -- design px under what stands above
local BARE_TOP = 0.3 -- of the screen's height: the highest a note stands with nothing above it
local FOOT = 0.75 -- of the screen's height: the lowest without a jump button
local POP_IN = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local POP_OUT = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

type Row = {
	note: CrateNoteRules.Note,
	frame: Frame,
	scale: UIScale,
	words: TextLabel,
	till: number,
}

local held: () -> boolean = function()
	return false
end
local waiting: { CrateNoteRules.Note } = {}
local rows: { Row } = {}
local running = false
local toldAt = -math.huge
local layer: ScreenGui? = nil
local column: Frame? = nil
local columnScale: UIScale? = nil

local function nameOf(kind: string): string
	if kind == CosmeticCrateRules.KIND then
		return CosmeticCrateRules.NAME
	elseif kind == DecorCrateRules.NAME then
		return DecorCrateRules.NAME
	end
	return CrateViewRules.title(kind)
end

local function iconOf(kind: string): string
	if kind == CosmeticCrateRules.KIND then
		return CosmeticCrateRules.ICON
	elseif kind == DecorCrateRules.NAME then
		return DecorCrateRules.ICON
	end
	return CrateRules.icon(kind)
end

local function build(): (ScreenGui, Frame, UIScale)
	local gui, frame, scale = layer, column, columnScale
	if gui and frame and scale then
		return gui, frame, scale
	end
	local made = Instance.new("ScreenGui")
	made.Name = CrateNote.LAYER
	made.ResetOnSpawn = false
	made.DisplayOrder = DISPLAY_ORDER
	made.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	made.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local list = Instance.new("Frame")
	list.Name = "CrateNotes"
	list.BackgroundTransparency = 1
	list.AnchorPoint = Vector2.new(1, 0)
	list.AutomaticSize = Enum.AutomaticSize.XY
	list.Size = UDim2.fromOffset(0, 0)
	TextRoom.hold(list, true) -- the words stand beside their picture at every text size
	local size = Instance.new("UIScale")
	size.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	list.Parent = made
	made.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	layer, column, columnScale = made, list, size
	return made, list, size
end

local function boxOf(piece: GuiObject): CrateNoteRules.Box
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	return { left = at.X, top = at.Y, right = at.X + size.X, bottom = at.Y + size.Y }
end

-- What stands at the right edge now, in screen px.
local function above(): { CrateNoteRules.Box }
	local out: { CrateNoteRules.Box } = {}
	local card = QuestTracker.box()
	if card then
		table.insert(out, boxOf(card))
	end
	for _, piece in StarterAd.boxes() do
		if piece.Visible and piece.AbsoluteSize.Y > 0 then
			table.insert(out, boxOf(piece))
		end
	end
	local left, top, right, bottom = OfferStack.box()
	if left then
		table.insert(out, { left = left, top = top, right = right, bottom = bottom })
	end
	local min, max = SudsBubble.placed()
	if min and max and SudsBubble.atTopRight() then
		table.insert(out, { left = min.X, top = min.Y, right = max.X, bottom = max.Y })
	end
	return out
end

-- Puts the column in its place; how many notes fit there.
local function place(): number
	local gui, list, size = build()
	local scale = Kit.screenScale()
	size.Scale = scale
	local at, room = gui.AbsolutePosition, gui.AbsoluteSize
	local foot = at.Y + room.Y * FOOT
	if UserInputService.TouchEnabled then
		local jump = ShowHowRules.touchZones(room)[2]
		foot = math.min(foot, at.Y + jump.min.Y)
	end
	local wide, high = math.max(list.AbsoluteSize.X, WIDE * scale), HIGH * scale
	local right, top = CrateNoteRules.spot(
		above(),
		{ right = at.X + room.X - EDGE * scale, top = at.Y + math.floor(room.Y * BARE_TOP) },
		wide,
		high,
		foot,
		UNDER * scale
	)
	list.Position = UDim2.fromOffset(right - at.X, top - at.Y)
	return CrateNoteRules.rows(top, foot, high)
end

local function show(note: CrateNoteRules.Note, now: number)
	local _, list = build()
	toldAt = now
	for _, row in rows do
		if row.note.kind == note.kind then
			row.note.count += note.count -- the same crate again: its note counts up
			row.words.Text = CrateNoteRules.text(row.note.count, nameOf(note.kind))
			row.till = now + CrateNoteRules.HOLD
			return
		end
	end
	local frame = Instance.new("Frame")
	frame.Name = `Note_{note.kind}`
	frame.BackgroundTransparency = 1
	frame.AutomaticSize = Enum.AutomaticSize.X
	frame.Size = UDim2.fromOffset(0, HIGH)
	frame.LayoutOrder = math.floor(now * 10) % 1000000
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, GAP)
	layout.Parent = frame
	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromOffset(PIC, PIC)
	picture.LayoutOrder = 1
	picture.Parent = frame
	Icons.draw(iconOf(note.kind), picture)
	local words = Kit.outlined("Words", frame)
	words.TextSize = TEXT
	words.LayoutOrder = 2
	words.Text = CrateNoteRules.text(note.count, nameOf(note.kind))
	if not Comfort.reducedMotion() then
		scale.Scale = 0.6
		TweenService:Create(scale, POP_IN, { Scale = 1 }):Play()
	end
	frame.Parent = list
	table.insert(rows, {
		note = note,
		frame = frame,
		scale = scale,
		words = words,
		till = now + CrateNoteRules.HOLD,
	})
end

local function drop(row: Row)
	table.remove(rows, table.find(rows, row) :: number)
	if Comfort.reducedMotion() then
		row.frame:Destroy()
		return
	end
	TweenService:Create(row.scale, POP_OUT, { Scale = 0.01 }):Play()
	task.delay(POP_OUT.Time, function()
		row.frame:Destroy()
	end)
end

-- Runs only while a note waits or shows.
local function run()
	if running then
		return
	end
	running = true
	task.spawn(function()
		local freeSince: number? = nil
		while #waiting > 0 or #rows > 0 do
			local now = os.clock()
			if held() then
				freeSince = nil
				-- a wash or a scene began under a note: it comes back after it
				for index = #rows, 1, -1 do
					local row = rows[index]
					CrateNoteRules.join(waiting, row.note.kind, row.note.count)
					row.frame:Destroy()
					table.remove(rows, index)
				end
			else
				local since: number = freeSince or now
				freeSince = since
				local fits = place()
				local early = if #waiting > 0 and #rows >= fits
					then CrateNoteRules.HOLD - CrateNoteRules.HOLD_SHORT
					else 0
				for index = #rows, 1, -1 do
					if now >= rows[index].till - early then
						drop(rows[index])
					end
				end
				if now - since >= CrateNoteRules.BEAT then
					local index = 1
					while index <= #waiting do
						local note = waiting[index]
						local up = false
						for _, row in rows do
							up = up or row.note.kind == note.kind
						end
						if up or #rows < fits then
							table.remove(waiting, index)
							show(note, now)
						else
							index += 1
						end
					end
				end
			end
			task.wait(0.1)
		end
		running = false
	end)
end

function CrateNote.setHeld(fn: () -> boolean)
	held = fn
end

function CrateNote.add(kind: string, count: number)
	if count <= 0 then
		return
	end
	CrateNoteRules.join(waiting, kind, count)
	run()
end

function CrateNote.take(kind: string, count: number): boolean
	return CrateNoteRules.take(waiting, kind, count)
end

function CrateNote.told(): boolean
	return #waiting > 0 or #rows > 0 or os.clock() - toldAt < CrateNoteRules.TOLD
end

function CrateNote.clear()
	table.clear(waiting)
	for _, row in rows do
		row.frame:Destroy()
	end
	table.clear(rows)
	toldAt = -math.huge
end

return CrateNote
