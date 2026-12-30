--!nocheck
-- OddsSoft (issue 3505, switch oddsSoft): the Daily card's chances badge in the quiet look. Day 6 waiting (2 Royal
-- Crates) with every crate day's badge white with a pink rim, smaller than the picture's third, and its tap area still
-- at least the size's tap floor (44 real px on touch, 36 with a mouse or gamepad). Fails when a crate day has no
-- badge or the badge is still the deep green.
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
	h.flag("oddsSoft", true)
	h.UI.setCheckin(ready, days, true)
	h.UI.open("Checkin")
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local daysRow = gui and gui:FindFirstChild("Days", true)
	assert(daysRow, "OddsSoft: the card's Days row is missing")
	local seen = 0
	for day = 1, 7 do
		local tile = daysRow:FindFirstChild(`Day{day}`)
		local hit = tile and tile:FindFirstChild("Chances", true)
		if hit then
			seen += 1
			local badge = hit:FindFirstChild("Badge")
			assert(badge, `OddsSoft: day {day}'s chances have no badge`)
			assert(
				badge.BackgroundColor3 == Color3.new(1, 1, 1),
				`OddsSoft: day {day}'s badge is not white`
			)
			local pic = hit.Parent
			assert(
				badge.AbsoluteSize.X <= pic.AbsoluteSize.X * 0.34,
				`OddsSoft: day {day}'s badge {badge.AbsoluteSize.X} px is over a third of its picture {pic.AbsoluteSize.X} px`
			)
			-- (issue 3623) the gate's own tap floor for the size: 44 px on a touch screen, 36 with a mouse or a gamepad
			-- (uigate-checks LIMITS.tapTouch and tapMouse); a console on a TV draws the Daily window a little smaller
			local floor = if game:GetService("UserInputService").TouchEnabled then 44 else 36
			assert(
				hit.AbsoluteSize.X >= floor - 0.5,
				`OddsSoft: day {day}'s tap area is {hit.AbsoluteSize.X} px (badge {badge.AbsoluteSize.X}), under {floor}`
			)
		end
	end
	assert(seen >= 3, `OddsSoft: only {seen} crate days carry the chances badge`)
end

return {
	scenes = {
		{
			"OddsSoft",
			function()
				card(6, 5)
			end,
		},
	},
}
