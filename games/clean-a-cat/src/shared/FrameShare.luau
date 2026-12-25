--!strict
-- FrameShare (switch inkSpread, issue 4514): how much of one frame a long job may take. A job of many small steps asks
-- before each step whether the frame still has room, says how long the step took, and leaves the rest for later frames.
-- A handful of steps always fits, so small changes still happen at once.
--
--   FrameShare.FLAG             the switch key; its readers ask LiveFlags
--   FrameShare.SECONDS          what one frame gives
--   FrameShare.new(seconds?)    a share for one job
--   share.room()                true while this frame has time left for another step
--   share.took(seconds)         a step took this long
--   share.nextFrame()           a new frame: all of it is free again
local FrameShare = {}

FrameShare.FLAG = "inkSpread"
FrameShare.SECONDS = 0.008 -- half a frame at 60 a second, a quarter at 30

export type Share = {
	room: () -> boolean,
	took: (seconds: number) -> (),
	nextFrame: () -> (),
}

function FrameShare.new(seconds: number?): Share
	local most = seconds or FrameShare.SECONDS
	local spent = 0
	return {
		room = function(): boolean
			return spent < most
		end,
		took = function(took: number)
			spent += math.max(0, took)
		end,
		nextFrame = function()
			spent = 0
		end,
	}
end

return FrameShare
