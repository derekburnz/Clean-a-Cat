--!strict
-- WashMusic: an upbeat song while the player washes a cat (issue 4021, switch washMusic). Derek, 2026-12-22: "make a
-- different music track play during the washing minigame not the same spa chill music make it more upbeat like the
-- homepage video". The song (Playlist.WASH_TRACK) is the store page video's tune made into a whole song.
--
-- A wash is while the close-up wash view is up (Spa/WashView). The calm song comes back END_HOLD seconds after the
-- view goes down, so stepping straight to the next cat does not flip the music twice. Audio.setWash does the fades and
-- keeps the player's own music setting. Client only, listens only: no remote, no save field.
--
--   WashMusic.start(Audio)   binds once
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WashMusic = {}

WashMusic.FLAG = "washMusic"
WashMusic.END_HOLD = 1

local started = false

function WashMusic.start(Audio: any)
	if started then
		return
	end
	started = true
	local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
	local WashView = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("WashView"))
	local turn = 0 -- bumped on every look, so a stale hold does nothing

	local function look()
		turn += 1
		if not LiveFlags.isOn(WashMusic.FLAG) then
			Audio.setWash(false)
			return
		end
		if WashView.active() then
			Audio.setWash(true)
			return
		end
		local mine = turn
		task.delay(WashMusic.END_HOLD, function()
			if mine == turn then
				Audio.setWash(false)
			end
		end)
	end

	WashView.onChanged(look)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WashMusic.FLAG)
		:Connect(look)
	look()
end

return WashMusic
