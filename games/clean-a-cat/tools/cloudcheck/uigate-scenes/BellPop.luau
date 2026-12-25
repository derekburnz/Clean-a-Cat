--!nocheck
-- BellPop (issue 3058, switches christmasEvent and hudDeclutter): the Winter Bells "+N" chip that pops at the right
-- side every second bell gain, over the busiest HUD a player has while the event runs: every button, the goal card,
-- two builds on the track, the starter pack ad and the "while away" line. With hudDeclutter on (dev and live since
-- 2026-12-11) the bells are not in the coin pill, so this chip is the only bell count the plain HUD ever shows. It
-- holds 1.2 s and fades in 0.6 s, so the two gains come 1.4 s into the scene: the chip is new when the gate's settle
-- ends and still fully shown when the picture is taken (the gate's clock is virtual, so this is the same every run).
local h = ...

local function gains(goal: boolean)
	h.allButtons(true)
	-- (issue 4585) bellQuiet hides the chip this scene checks; h.flag cannot turn off a switch dev's state pins
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_bellQuiet", false)
	for _, name in { "christmasEvent", "hudDeclutter", "buildTrack" } do
		h.flag(name, true)
	end
	workspace:SetAttribute("ChristmasOn", true)
	h.UI.setFriends(2)
	h.UI.setAwayLine("+999,999 while away")
	h.UI.setBuildTrack({
		station = { item = "ThirdTub", endsAt = os.time() + 130 },
		room = { item = "VipRoom", endsAt = os.time() + 5400 },
	}, 0)
	if goal then
		h.flag("guideQuest", true)
		h.flag("goalCardPanel", true)
		local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
		local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
		h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	end
	-- counts above the 12,345 that Scenes.close sets in dev's switch state, so the step back down is no gain
	local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")
	local function bells(n: number)
		local pill = BellViewRules.pill(true, true, n, 350, true, false)
		h.UI.setBells(
			pill,
			{ bells = pill.text, gift = true, rows = BellViewRules.rows({}, n), presents = {} }
		)
	end
	bells(20000)
	task.delay(1.4, function()
		bells(20450)
		bells(29999) -- the second gain: the chip shows "+9999", its widest likely number
	end)
end

return {
	scenes = {
		{
			"BellPop",
			function()
				gains(false)
			end,
		},
		{
			"BellPopGoal",
			function()
				gains(true)
			end,
		},
	},
}
