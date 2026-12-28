--!nocheck
-- CheckinBig (issue 3287, switch checkinBig; with checkinNoSkip, issue 3288): the Daily card with Claim on the Today
-- card and pictures that fill their cards. Day 3 waiting (3 Bombs), then day 6 waiting (2 Royal Crates with the
-- chances badge beside Claim), then nothing waiting with day 4 as "Tomorrow". Each scene fails when the look is not
-- there: no foot row, Claim inside today's card, and every picture at least half its card's width.
local h = ...

local function card(ready, days)
	-- (dailyCards, issue 4749) the cards before it: dev has that switch on
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_dailyCards", false)
	h.flag("checkinCard", true)
	h.flag("checkinShow", true)
	h.flag("checkinBest", true)
	h.flag("checkinToday", true)
	h.flag("checkinNoSkip", true)
	h.flag("checkinBig", true)
	h.UI.setCheckin(ready, days, true)
	h.UI.open("Checkin")
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local daysRow = gui and gui:FindFirstChild("Days", true)
	assert(daysRow, "CheckinBig: the card's Days row is missing")
	local foot = daysRow.Parent:FindFirstChild("Foot")
	assert(foot and not foot.Visible, "CheckinBig: the Claim row still shows")
	for day = 1, 7 do
		local tile = daysRow:FindFirstChild(`Day{day}`)
		assert(tile, `CheckinBig: day {day} is missing`)
		local pic = tile:FindFirstChild("Pic")
		assert(pic, `CheckinBig: day {day} has no picture`)
		assert(
			pic.Size.X.Offset >= tile.Size.X.Offset * 0.5,
			`CheckinBig: day {day}'s picture is under half its card`
		)
		local claim = tile:FindFirstChild("Claim", true)
		if day == ready then
			assert(claim and claim.Visible, "CheckinBig: Claim is not on today's card")
		else
			assert(claim == nil, `CheckinBig: Claim sits on day {day}`)
		end
	end
end

return {
	scenes = {
		{
			"CheckinBig",
			function()
				card(3, 2)
			end,
		},
		{
			"CheckinBigCrates",
			function()
				card(6, 5)
			end,
		},
		{
			"CheckinBigTomorrow",
			function()
				card(nil, 3)
			end,
		},
	},
}
