--!nocheck
-- BoxSure (issue 5063, switch boxSure): the opening's box on slow devices. Each scene plays the game's own
-- Effects/OpeningScene with its camera shot and fails (a script error) on a miss.
--   BoxSureSlow   from 4.2 down to 1 frame a second the box is down and the camera is back within the limit, counted
--                 from the game being loaded, and nothing of it happens while the game still loads; the arrow's
--                 picture is drawn from the start, so it is ready as the box lands, and goes with the scene
--   BoxSureHitch  one very long frame does not skip the show
--   BoxSureSame   at 10, 20 and 60 frames a second the times are the same with the switch on and off
-- The frame's length goes to advance() as well: without it the stand-in cuts a long frame into short ones.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local TruckDrop = h.UIShim.require(CLIENT .. "Effects.TruckDrop")
local Icons = h.UIShim.require(CLIENT .. "UI.HUD.Icons")
local scene = nil
local loaded = true

local function arrowWarm()
	local name = h.UIShim.require(CLIENT .. "Effects.OpeningScene").WARM_NAME
	return game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild(name)
end

local function finish()
	if scene then
		scene.destroy()
		scene = nil
	end
	rawset(game, "IsLoaded", nil)
end

local function start(on)
	finish()
	h.flag("introFollow", true)
	-- not h.flag: at the dev sizes it leaves a pinned switch on, and "off" would be tested switched on
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_" .. TruckDrop.FLAG_SURE, on)
	h.UIShim.eventNames.MouseClick = true -- the box's own click; the stand-in has no such event
	loaded = true
	rawset(game, "IsLoaded", function()
		return loaded
	end)
	return function()
		scene = h.UIShim
			.require(CLIENT .. "Effects.OpeningScene")
			.play(CFrame.new(0, 0, -12), { shot = true })
	end
end

-- seconds of `frame` long frames until the box is down and the camera is the player's; nil when not in `most`
local function doneAfter(frame, most)
	local waited = 0
	while waited < most do
		h.UIShim.advance(frame, frame)
		waited += frame
		if scene.closedAt() then
			if workspace.CurrentCamera.CameraType ~= Enum.CameraType.Custom then
				error("BoxSure: the box is down but the camera is still held", 0)
			end
			return waited
		end
	end
	return nil
end

return {
	scenes = {
		{
			"BoxSureSlow",
			function()
				h.hud(true)
				for _, rate in { 3.5, 4.2, 2, 1 } do
					local frame = 1 / rate
					local play = start(true)
					loaded = false
					play()
					local layer = arrowWarm()
					if layer == nil or layer.Warm.Image ~= Icons.IMAGES.Pointer then
						error("BoxSure: the arrow's picture is not drawn ahead of the landing", 0)
					end
					if doneAfter(frame, 15) then
						error(`BoxSure: at {rate} fps the box landed before the game had loaded`, 0)
					end
					loaded = true
					local limit = TruckDrop.SURE.seconds + 2 * frame
					if doneAfter(frame, limit) == nil then
						error(`BoxSure: at {rate} fps no box and camera after {limit} s`, 0)
					end
				end
				finish()
				if arrowWarm() then
					error("BoxSure: the arrow's picture stayed after the scene", 0)
				end
			end,
		},
		{
			"BoxSureHitch",
			function()
				h.hud(true)
				start(true)()
				h.UIShim.advance(1, 0.1)
				h.UIShim.advance(60, 60) -- the app was in the background
				local left = doneAfter(0.1, 10)
				if left == nil or left < TruckDrop.followEnd() - 1.2 then
					error(`BoxSure: one long frame cut the show to {left} s`, 0)
				end
				finish()
			end,
		},
		{
			"BoxSureSame",
			function()
				h.hud(true)
				for _, rate in { 10, 20, 60 } do
					start(false)()
					local was = doneAfter(1 / rate, 15)
					start(true)()
					local now = doneAfter(1 / rate, 15)
					if was == nil or now ~= was then
						error(
							`BoxSure: at {rate} fps {was} s without the switch, {now} s with it`,
							0
						)
					end
				end
				finish()
			end,
		},
	},
	close = finish,
}
