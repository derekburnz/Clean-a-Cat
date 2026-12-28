--!strict
-- LookTurns (switch lookSpread, issue 4685): when a listener looks at the UI pieces that arrive. The HUD and the menus
-- arrive at a join as thousands of pieces in one step, and every one of them was looked at in that step (WarmTheme's
-- colours, TextInk's old edges): slow devices stood still for over 15 seconds. With the switch on:
--   * a piece on screen is looked at at once, so nothing is ever seen before its look;
--   * so is any piece while the frame has room (shared/FrameShare), so a small change is whole at once as before;
--   * past that a hidden piece waits. A share of each later frame goes to the waiting ones, oldest first, and a hidden
--     window that is shown has all it shows looked at in that same step.
-- All the listeners share one part of the frame. A piece that waits is read as it is when its turn comes.
--
--   LookTurns.on()               the switch lookSpread
--   LookTurns.new(look)          a list for one listener: look(piece) is called once for each add
--   turns.add(piece)             look at it now or when its turn comes; a piece that waits already keeps its place
--   LookTurns.coverOf(piece)     the outermost hidden box above a piece, or nil when it shows (kept for the step)
--   LookTurns.waiting()          how many pieces wait, all lists together (the gate scene)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FrameShare = require(Shared:WaitForChild("FrameShare"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local LookTurns = {}

LookTurns.FLAG = "lookSpread"

-- What hides the pieces that wait under it: the outermost hidden box or switched off gui above them.
type Cover = { box: Instance, list: { Turn }, left: number, shown: RBXScriptConnection? }
type Turn = {
	piece: Instance,
	look: (piece: Instance) -> (),
	done: () -> (),
	cover: Cover?,
	over: boolean,
}
export type Turns = { add: (piece: Instance) -> () }

local share = FrameShare.new()
local line: { Turn } = {}
local from = 1
local count = 0
local covers: { [Instance]: Cover } = {}
local booked = false

function LookTurns.on(): boolean
	return LiveFlags.isOn(LookTurns.FLAG)
end

function LookTurns.waiting(): number
	return count
end

local function hides(box: Instance): boolean
	if box:IsA("GuiObject") then
		return not box.Visible
	elseif box:IsA("LayerCollector") then
		return not box.Enabled
	end
	return false
end

-- The outermost box that hides what is inside `parent`, or nil. Pieces arrive a box at a time, so the answer is kept
-- until the step ends. A box that pieces already wait under needs no second look: its signal wakes them all.
local answers: { [Instance]: { box: Instance? } } = {}
local function coverOf(parent: Instance?): Instance?
	if parent == nil or not (parent:IsA("GuiBase2d") or parent:IsA("UIBase")) then
		return nil
	end
	local kept = answers[parent]
	if kept then
		local box = kept.box
		if box == nil or covers[box] ~= nil or hides(box) then
			return box
		end
	end
	local above = coverOf(parent.Parent)
	local found = if above ~= nil then above elseif hides(parent) then parent else nil
	if next(answers) == nil then
		task.defer(table.clear, answers)
	end
	answers[parent] = { box = found }
	return found
end

function LookTurns.coverOf(piece: Instance): Instance?
	return coverOf(piece.Parent)
end

local work: () -> ()
local function book()
	if booked then
		return
	end
	booked = true
	task.delay(0, function()
		booked = false
		share.nextFrame()
		work()
	end)
end

local function take(turn: Turn)
	turn.over = true
	count -= 1
	turn.done()
	local cover = turn.cover
	if cover then
		cover.left -= 1
		if cover.left == 0 then
			covers[cover.box] = nil
			if cover.shown then
				cover.shown:Disconnect()
			end
		end
	end
end

local function lookNow(look: (piece: Instance) -> (), piece: Instance)
	book() -- before the look, so one that errors never leaves the ones behind it waiting
	local began = os.clock()
	look(piece)
	share.took(os.clock() - began)
end

local place: (turn: Turn, box: Instance) -> ()

-- The box is shown: what it alone hid is on screen now and is looked at; what a box inside it still hides waits there.
local function uncovered(cover: Cover)
	if hides(cover.box) then
		return
	end
	covers[cover.box] = nil
	if cover.shown then
		cover.shown:Disconnect()
	end
	table.clear(answers)
	for _, turn in cover.list do
		if not turn.over then
			turn.cover = nil
			local box = coverOf(turn.piece.Parent)
			if box then
				place(turn, box)
			else
				take(turn)
				if turn.piece.Parent ~= nil then
					lookNow(turn.look, turn.piece)
				end
			end
		end
	end
end

place = function(turn: Turn, box: Instance)
	local cover = covers[box]
	if cover == nil then
		local made: Cover = { box = box, list = {}, left = 0, shown = nil }
		made.shown = box:GetPropertyChangedSignal(
			if box:IsA("LayerCollector") then "Enabled" else "Visible"
		):Connect(function()
			uncovered(made)
		end)
		covers[box] = made
		cover = made
	end
	local under = cover :: Cover
	table.insert(under.list, turn)
	under.left += 1
	turn.cover = under
end

work = function()
	while share.room() do
		local turn = line[from]
		if turn == nil then
			from = 1
			table.clear(line)
			return
		end
		from += 1
		if not turn.over then
			take(turn)
			if turn.piece.Parent ~= nil then -- taken away while it waited: it is seen again if it comes back
				lookNow(turn.look, turn.piece)
			end
		end
	end
	book()
end

function LookTurns.new(look: (piece: Instance) -> ()): Turns
	local waits: { [Instance]: boolean } = {}
	return {
		add = function(piece: Instance)
			if waits[piece] then
				return
			end
			local box = if share.room() then nil else coverOf(piece.Parent)
			if box == nil then
				lookNow(look, piece)
				return
			end
			waits[piece] = true
			count += 1
			local turn: Turn = {
				piece = piece,
				look = look,
				done = function()
					waits[piece] = nil
				end,
				cover = nil,
				over = false,
			}
			table.insert(line, turn)
			place(turn, box)
		end,
	}
end

return LookTurns
