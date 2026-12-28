--!nocheck
-- (issue 4832) the CatPass levels dragged to the far end: the last level, with the season's pet, stands whole in view.
-- On a phone the list kept wider gaps than the scroll length counted, so the scroll ended at level 29.
local h = ...

local function open()
	for _, key in
		{ "catPass", "catPassPaid", "catPassInfo", "passLayout", "passKeep", "shortMenuFit" }
	do
		h.flag(key, true)
	end
	h.UI.setCatPass({
		season = 1,
		daysLeft = 9,
		points = 640,
		level = 6,
		inLevel = 40,
		free = {},
		paid = {},
		owned = false,
		paidOn = true,
	}, 199, true)
	h.UI.open("CatPass")
	h.UIShim.advance(3)
	for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if
			item.Name == "Track"
			and item:IsA("ScrollingFrame")
			and item:FindFirstChild("Level30")
		then
			return item
		end
	end
	error("PassTrackEnd: the levels did not open")
end

return {
	scenes = {
		{
			"PassTrackEnd",
			function()
				local track = open()
				track.CanvasPosition = Vector2.new(99999, 0)
				h.UIShim.advance(1)
				local last = track:FindFirstChild("Level30")
				local over = last.AbsolutePosition.X
					+ last.AbsoluteSize.X
					- (track.AbsolutePosition.X + track.AbsoluteSize.X)
				if over > 0.5 or last.AbsolutePosition.X < track.AbsolutePosition.X - 0.5 then
					error(
						string.format(
							"PassTrackEnd: level 30 stands %.0f px past the end of the scroll",
							over
						)
					)
				end
			end,
		},
	},
	close = function()
		h.UI.setCatPass(nil, nil, false)
	end,
}
