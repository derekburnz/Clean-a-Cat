--!strict
-- ScrollPlace: sends a list to a place and keeps it there until the list has stopped changing size (issue 5346).
-- A ScrollingFrame's CanvasPosition is on-screen px, not the design px its CanvasSize is set in (measured in Studio
-- under a UIScale of 0.75, issue 5336): a place in design px is times the list's scale. An opening window pops from 85%
-- to full size, so the place is worked out again each frame until that scale stands still (as UI/ShopPage's scrollTo).
--   ScrollPlace.scaleOf(piece)          screen px a design px of `piece` is drawn at
--   ScrollPlace.hold(scroll, want, across?)
--       scrolls so `want()` screen px of the list are above its top (left of its left edge with `across`), now and
--       until the list stands still; `want` gives nil to stop. A later hold of the same list, or a scroll by the
--       player, ends it.
--   ScrollPlace.busy(scroll)            whether a hold of `scroll` still runs
local RunService = game:GetService("RunService")

local ScrollPlace = {}

local LEAST = 0.12 -- seconds a place is kept at least: rows laid out a frame late, or a list still gliding from a flick
local STILL = 0.15 -- seconds the scale stands still before the list counts as opened
local MOST = 1.5

local holds: { [ScrollingFrame]: number } = setmetatable({}, { __mode = "k" }) :: any
local count = 0

function ScrollPlace.scaleOf(piece: Instance): number
	local scale = 1
	local at: Instance? = piece
	while at do
		local own = at:FindFirstChildOfClass("UIScale") :: UIScale?
		if own and own.Scale > 0 then
			scale *= own.Scale
		end
		at = at.Parent
	end
	return scale
end

function ScrollPlace.busy(scroll: ScrollingFrame): boolean
	return holds[scroll] ~= nil
end

function ScrollPlace.hold(scroll: ScrollingFrame, want: () -> number?, across: boolean?)
	count += 1
	local mine = count
	holds[scroll] = mine
	-- moves the list there; false when there is no place to go to any more
	local function set(): boolean
		local to = want()
		if to == nil then
			return false
		end
		local room = scroll.AbsoluteCanvasSize - scroll.AbsoluteWindowSize
		local at = scroll.CanvasPosition
		local now = if across then at.X else at.Y
		local most = if across then room.X else room.Y
		-- a list not laid out yet has no room to read: the engine keeps it within its canvas
		to = math.max(0, if most > 0 then math.min(to, most) else to)
		if math.abs(to - now) > 0.5 then
			scroll.CanvasPosition = if across then Vector2.new(to, at.Y) else Vector2.new(at.X, to)
		end
		return true
	end
	if not set() then
		holds[scroll] = nil
		return
	end
	task.spawn(function()
		local began = os.clock()
		local scale, changed = ScrollPlace.scaleOf(scroll), began
		local left = scroll.CanvasPosition
		repeat
			RunService.Heartbeat:Wait()
			if holds[scroll] ~= mine then
				return
			end
			local clock, scaleNow = os.clock(), ScrollPlace.scaleOf(scroll)
			if math.abs(scaleNow - scale) > scale * 0.001 then
				scale, changed = scaleNow, clock
			elseif clock - began > LEAST and (scroll.CanvasPosition - left).Magnitude > 1.5 then
				break -- the player's own scroll
			end
			if scroll.Parent == nil or not set() then
				break
			end
			left = scroll.CanvasPosition
		until (clock - began >= LEAST and clock - changed >= STILL) or clock - began >= MOST
		if holds[scroll] == mine then
			holds[scroll] = nil
		end
	end)
end

return table.freeze(ScrollPlace)
