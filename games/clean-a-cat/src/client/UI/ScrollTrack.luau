--!strict
-- ScrollTrack (issue 3513, switch legendPolish, Derek 2026-12-17: "the scroll bar in index menu kinda sucks also make
-- it better"). A themed scroll bar for a ScrollingFrame: a rounded pale pink track with a rounded berry thumb, placed
-- by the caller beside the list (the list's own bar is hidden while it shows). The thumb follows the list; a press on
-- the thumb drags it, a press on the track above or below it jumps there. Frames only, no buttons, so a drag that
-- starts over it on a phone still feels like the list. While nothing overflows the track stays (the window keeps its
-- size) and the thumb hides. Signals are made only when a track is made, so with the switch off nothing runs.
-- Math in shared/ScrollTrackRules.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent:WaitForChild("Kit"))
local ScrollEnd = require(script.Parent:WaitForChild("ScrollEnd"))
local ScrollTrackRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScrollTrackRules"))

local ScrollTrack = {}

ScrollTrack.WIDTH = 12 -- design px
local TRACK = Color3.fromHex("F2D0DC")
local TRACK_LINE = Color3.fromHex("E8B9CA")
local THUMB = Color3.fromHex("D2567F")
local THUMB_SHINE = Color3.fromHex("E98AAA")

export type Track = {
	scroll: ScrollingFrame,
	track: Frame,
	refresh: () -> (),
	destroy: () -> (),
}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function pressed(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

-- A track for `scroll`, parented to `parent` (the caller sizes and orders it). `k` gives the on-screen px per unscaled
-- px of the list (its window's UIScale).
function ScrollTrack.new(scroll: ScrollingFrame, parent: Instance, k: () -> number): Track
	local track = frame("ScrollTrack", parent)
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = TRACK
	track.Size = UDim2.new(0, ScrollTrack.WIDTH, 1, 0)
	Kit.corner(track, UDim.new(0.5, 0))
	local line = Kit.stroke(track, 1)
	line.Color = TRACK_LINE

	local thumb = frame("Thumb", track)
	thumb.BackgroundTransparency = 0
	thumb.BackgroundColor3 = THUMB
	thumb.Visible = false
	Kit.corner(thumb, UDim.new(0.5, 0))
	-- a soft lighter line down the thumb's middle, so it reads as a rounded handle
	local shine = frame("Shine", thumb)
	shine.BackgroundTransparency = 0
	shine.BackgroundColor3 = THUMB_SHINE
	shine.AnchorPoint = Vector2.new(0.5, 0.5)
	shine.Position = UDim2.fromScale(0.5, 0.5)
	shine.Size = UDim2.new(0, 2, 1, -12)
	Kit.corner(shine, UDim.new(0.5, 0))

	local now: ScrollTrackRules.Thumb = { show = false, size = 1, top = 0 }
	-- On-screen px per px of CanvasPosition: 1 as the engine counts today, and set from what is drawn once the list has
	-- scrolled, so a drag puts the list where the thumb is whichever it is (issue 5336).
	local unit = 1
	local function refresh()
		local windowH, canvasH = scroll.AbsoluteWindowSize.Y, scroll.AbsoluteCanvasSize.Y
		local gone = canvasH - windowH - ScrollEnd.left(scroll, k()) -- on-screen px scrolled away
		now = ScrollTrackRules.thumb(windowH, canvasH, gone, 1)
		local set = scroll.CanvasPosition.Y
		if gone > 8 and set > 8 then
			unit = if math.abs(gone / set - 1) <= math.abs(gone / set - k()) then 1 else k()
		end
		thumb.Visible = now.show
		thumb.Size = UDim2.fromScale(1, now.size)
		thumb.Position = UDim2.fromScale(0, now.top)
	end

	local connections: { RBXScriptConnection } = {}
	local dragging: { RBXScriptConnection } = {}
	local function stopDrag()
		for _, c in dragging do
			c:Disconnect()
		end
		table.clear(dragging)
	end
	-- the pointer's place down the track, as a share of its height
	local function shareAt(y: number): number
		local h = track.AbsoluteSize.Y
		if h <= 0 then
			return 0
		end
		return (y - track.AbsolutePosition.Y) / h
	end
	local function scrollTo(top: number)
		scroll.CanvasPosition = Vector2.new(
			scroll.CanvasPosition.X,
			ScrollTrackRules.posFor(
				top,
				now.size,
				scroll.AbsoluteWindowSize.Y,
				scroll.AbsoluteCanvasSize.Y,
				unit
			)
		)
	end

	table.insert(
		connections,
		track.InputBegan:Connect(function(input: InputObject)
			if not pressed(input) or not now.show then
				return
			end
			local at = shareAt(input.Position.Y)
			-- on the thumb: hold the point grabbed; on the track: the thumb's middle jumps to the press
			local grab = if at >= now.top and at <= now.top + now.size
				then at - now.top
				else now.size / 2
			scrollTo(at - grab)
			stopDrag()
			table.insert(
				dragging,
				UserInputService.InputChanged:Connect(function(moved: InputObject)
					if
						moved.UserInputType == Enum.UserInputType.MouseMovement
						or moved.UserInputType == Enum.UserInputType.Touch
					then
						scrollTo(shareAt(moved.Position.Y) - grab)
					end
				end)
			)
			table.insert(
				dragging,
				UserInputService.InputEnded:Connect(function(ended: InputObject)
					if pressed(ended) then
						stopDrag()
					end
				end)
			)
		end)
	)
	for _, connection in ScrollEnd.watch(scroll, refresh) do
		table.insert(connections, connection)
	end
	refresh()

	local function destroy()
		stopDrag()
		for _, c in connections do
			c:Disconnect()
		end
		table.clear(connections)
		track:Destroy()
	end

	return { scroll = scroll, track = track, refresh = refresh, destroy = destroy }
end

return ScrollTrack
