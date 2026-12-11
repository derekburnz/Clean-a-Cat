--!strict
-- SpaXmas: the holiday spa music (issue 2891; Derek 2026-12-11: "make the default inside spa music a little
-- Christmas themed also for now"). While the switch xmasSpaMusic is on and the clock is inside the Winter Bells
-- dates (ChristmasRules.START to FINISH, the dev test clock included), two soft carols already uploaded under the
-- group (Silent Night, We Wish You a Merry Christmas) join the spa songs (Playlist.LISTS.spaXmas). After FINISH it
-- turns itself off, so the spa goes back to its own songs with no change; the switch stays for rollback.
--
-- Client only, listens only: no remote, no save field. Reads the switch and the clock every CHECK_SECONDS.
--
--   SpaXmas.start(Audio, isOn)   binds once; isOn() reads xmasSpaMusic
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpaXmas = {}

SpaXmas.FLAG = "xmasSpaMusic"
SpaXmas.CHECK_SECONDS = 30

local started = false

function SpaXmas.start(Audio: any, isOn: () -> boolean)
	if started then
		return
	end
	started = true
	local ChristmasRules =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ChristmasRules")) :: any
	task.spawn(function()
		while true do
			local ok, now = pcall(ChristmasRules.now)
			Audio.allowSpaXmas(ok and ChristmasRules.running(isOn(), now) == true)
			task.wait(SpaXmas.CHECK_SECONDS)
		end
	end)
end

return SpaXmas
