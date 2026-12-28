--!strict
-- RecapMore (issue 4813, part of switch recapStars): what says "there is more below" on the wash card while its rows
-- scroll. Roblox hides a list's own bar on a touch screen until a finger drags it, so the rows get the themed track of
-- UI/ScrollTrack at their side, in view from the card's first frame, and a soft fade over the cut line at the foot
-- that goes at the list's end. Made the first time a card's rows scroll; a card whose rows fit never builds it.
--
--   RecapMore.show(box, scroll, room, row)   `box` holds only `scroll` and is `room` design px tall; `row` is a
--                                            line's height. The rows leave ROOM design px at their right.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent:WaitForChild("Kit"))
local RecapStarsRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RecapStarsRules"))
local ScrollTrack = require(script.Parent:WaitForChild("ScrollTrack"))

local RecapMore = {}

local GAP = 6 -- design px between a row's outline and the track
RecapMore.ROOM = ScrollTrack.WIDTH + GAP + 4 -- and 2 px at each side of the rows for their outline

type Made = { box: Frame, fade: Frame, side: number, refresh: () -> () }
local made: Made? = nil

local function build(box: Frame, scroll: ScrollingFrame): Made
	-- on-screen px per design px, with the card's opening pop in it
	local function k(): number
		local room = box.Size.Y.Offset
		return if room > 0 and box.AbsoluteSize.Y > 0 then box.AbsoluteSize.Y / room else 1
	end
	scroll.ScrollBarThickness = 0
	local track = ScrollTrack.new(scroll, box, k)
	track.track.AnchorPoint = Vector2.new(1, 0)
	track.track.Position = UDim2.fromScale(1, 0)

	-- not Active: a drag that starts on it scrolls the rows
	local fade = Instance.new("Frame")
	fade.Name = "MoreFade"
	fade.BorderSizePixel = 0
	fade.BackgroundColor3 = Kit.CREAM -- the card's own colour
	fade.AnchorPoint = Vector2.new(0, 1)
	fade.Position = UDim2.fromScale(0, 1)
	fade.ZIndex = scroll.ZIndex + 1
	local ramp = Instance.new("UIGradient")
	ramp.Rotation = 90
	ramp.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.8, 0.1),
		NumberSequenceKeypoint.new(1, 0),
	})
	ramp.Parent = fade
	fade.Parent = box

	local out: Made
	local function refresh()
		local left = (scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y) / k()
			- scroll.CanvasPosition.Y
		local shows = RecapStarsRules.fadeShow(left, out.side)
		fade.Visible = shows > 0
		fade.BackgroundTransparency = 1 - shows
		track.refresh()
	end
	out = { box = box, fade = fade, side = 0, refresh = refresh }
	for _, prop in { "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize" } do
		scroll:GetPropertyChangedSignal(prop):Connect(refresh)
	end
	return out
end

function RecapMore.show(box: Frame, scroll: ScrollingFrame, room: number, row: number)
	local now = made
	if now == nil or now.box ~= box then
		now = build(box, scroll)
		made = now
	end
	local more = now :: Made
	more.side = RecapStarsRules.fadeSide(room, row)
	more.fade.Size = UDim2.new(1, -ScrollTrack.WIDTH - GAP, 0, more.side)
	more.refresh()
end

return RecapMore
