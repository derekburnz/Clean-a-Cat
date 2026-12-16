--!nocheck
-- HotelSkip (issue 3371): the card that says joining the group skips the Cat Hotel wait, opened by a tap on the back
-- door's prompt. `close` shuts it again.
local h = ...

return {
	scenes = {
		{
			"HotelSkipCard",
			function()
				h.flag("hotelGroupSkip", true)
				h.UI.showHotelSkip()
			end,
		},
	},
	close = function()
		h.UI.close("HotelSkip")
	end,
}
