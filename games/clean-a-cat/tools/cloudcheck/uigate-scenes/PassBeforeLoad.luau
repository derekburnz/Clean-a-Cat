--!nocheck
-- PassBeforeLoad (issue 3856): the CatPass opened before its season has loaded (the short "starts soon" card), closed,
-- then opened again with the season. The scene fails when the second open's card runs past the bottom of the screen:
-- before the fix the short card was measured as spare room and passKeep kept that grow, so the track was drawn about
-- 100 px too tall on a phone.
local h = ...

return {
	scenes = {
		{
			"PassBeforeLoad",
			function()
				h.flag("catPass", true)
				h.flag("catPassPaid", true)
				h.UI.setCatPass(nil, 199, true)
				h.UI.open("CatPass")
				h.UIShim.advance(2)
				h.UI.closeAll()
				h.UIShim.advance(1)
				h.UI.setCatPass({
					season = 1,
					daysLeft = 17,
					points = 328,
					level = 3,
					inLevel = 28,
					free = { ["1"] = true, ["2"] = true, ["3"] = true },
					paid = {},
					owned = false,
					paidOn = true,
				}, 199, true)
				h.UIShim.advance(1)
				h.UI.open("CatPass")
				h.UIShim.advance(2)
			end,
		},
	},
}
