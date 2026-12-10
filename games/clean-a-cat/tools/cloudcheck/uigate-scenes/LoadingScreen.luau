--!nocheck
-- LoadingScreen (switch loadingScreen, issue 2719): the quick loading screen at every size, its background over the
-- whole screen (no bars on a phone) and its words and Skip inside the safe area.
local h = ...

return {
	scenes = {
		{
			"LoadingScreen",
			function()
				h.flag("loadingScreen", true)
				h.UI.showLoading(64)
			end,
		},
	},
	close = function()
		h.UI.showLoading(nil)
	end,
}
