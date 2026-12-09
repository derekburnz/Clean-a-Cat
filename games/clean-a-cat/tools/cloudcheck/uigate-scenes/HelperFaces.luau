--!nocheck
-- HelperFaces (issue 2329, switch helperLooks): every picture of a hired helper follows the look and smock colour the
-- server sent back. Two helpers in two looks and two smock colours: Jo as Robin in Sky, Sam as Noor in Butter, Lou
-- as their own self. The gate has no models, so a smock other than the default shows as the round behind the picture.
local h = ...

local LOOKS = {
	Jo = { look = "Robin", smock = "Sky" },
	Sam = { look = "Noor", smock = "Butter" },
	Lou = { look = "Lou", smock = "Mint" },
}

local function helpers()
	h.flag("helpersWindow", true)
	h.flag("workers", true)
	h.flag("staffRename", true)
	h.flag("helperLooks", true)
	h.flag("helperStats", true)
	local HelperViewRules = h.UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
	local values = {
		WorkerLevel_Jo = 4,
		WorkerMode_Jo = "leaving",
		WorkerLevel_Sam = 2,
		WorkerMode_Sam = "leaving",
	}
	h.UI.setHelperLooks(LOOKS)
	h.UI.setHelpers(
		HelperViewRules.rows(function(name)
			return values[name]
		end, { Jo = "Captain Bubbles" }),
		true,
		true
	)
end

return {
	scenes = {
		{
			"HelperFacesRows",
			function()
				helpers()
				h.UI.open("Helpers")
			end,
		},
		{
			"HelperFacesCard",
			function()
				helpers()
				h.UI.showHelperLook(
					"Sam",
					"Sam",
					{ "Jo", "Sam", "Lou", "Ash", "Robin", "Noor", "Wren", "Max", "Remy" },
					"Noor",
					"Butter",
					true
				)
			end,
		},
	},
	close = function()
		h.UI.setHelperLooks({})
	end,
}
