--!nocheck
-- DailyGoal (switch dailyGoal, issue 4136; Derek 2026-12-23: "the open daily gift should take you to daily gift page
-- not the timed gifts page and it should let you claim the \"today\" one"): the Next goal is "Claim a check in gift",
-- a play gift is ready and today's daily gift waits. A tap on the Rewards button must open the Daily page with Claim
-- on today's card. The scene fails when the tap opens Play gifts (what it did before the switch) or when today's
-- card has no Claim.
local h = ...

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function menu()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"checkinCard",
			"checkinShow",
			"checkinBest",
			"checkinToday",
			"checkinNoSkip",
			"checkinBig",
			"checkinTap",
			"playGifts",
			"windowTabRow",
			"rewardsOne",
			"guideQuest",
			"guideGo",
			"goalPath",
			"dailyGoal",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local at = nil
	for place, step in GuideRules.PATH do
		if step.id == "checkin" then
			at = GuideRules.PATH_BASE + place
		end
	end
	assert(at, "DailyGoal: the goal list has no check in step")
	local me = game:GetService("Players").LocalPlayer
	me:SetAttribute(GuideRules.AT_ATTRIBUTE, at)
	local now = GuideRules.stepNow(at, function(flag)
		return flag == "goalPath"
	end)
	assert(now and now.id == "checkin", "DailyGoal: the goal is not the check in step")
	side().setOffered("PlayGifts", true)
	side().setAlert("PlayGifts", true) -- a play gift is ready: the first reward ready, with no "!" on Daily
	h.UI.setCoins(120)
	h.UI.setCheckin(1, 0, true) -- day 1 waits from the start (CheckinRules.firstAt)
end

return {
	scenes = {
		{
			"DailyGoal",
			function()
				menu()
				local rewards = side().find("Checkin")
				assert(rewards and rewards.Visible, "DailyGoal: no Rewards button")
				h.UIShim.fire(h.UIShim.eventOf(rewards, "Activated"))
				h.UIShim.advance(0.5)
				if h.UI.isOpen("PlayGifts") then
					error(
						"DailyGoal: the Rewards button opened Play gifts during the check in goal"
					)
				end
				if not h.UI.isOpen("Checkin") then
					error("DailyGoal: the Rewards button did not open the Daily page")
				end
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local days = gui and gui:FindFirstChild("Days", true)
				-- the days stand in one row or two (Row1, Row2), by the room the window has
				local today = days and days:FindFirstChild("Day1", true)
				local claim = today and today:FindFirstChild("Claim", true)
				assert(claim and claim.Visible, "DailyGoal: today's card has no Claim")
			end,
		},
	},
	close = function()
		local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
		game:GetService("Players").LocalPlayer:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		side().setAlert("PlayGifts", false)
		side().setOffered("PlayGifts", false)
		h.UI.setCheckin(nil, 0, true)
		h.UI.closeAll()
		-- (issue 3561) the Daily window's place in its tab group must not set where later scene files open theirs
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	end,
}
