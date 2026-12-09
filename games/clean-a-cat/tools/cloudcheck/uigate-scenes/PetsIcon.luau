--!nocheck
-- PetsIcon (issue 2577, switch petsIcon): the top row with Pets beside Looks (Pets with a crate "!"), then Cats with
-- the Index alone, as dev has it with hudQuick, hudPolish and topIconRow on.
local h = ...

local scrollWas: boolean? = nil -- indexScroll before PetsIconCats turned it on, put back by close

local function on()
	h.allButtons(true)
	h.flag("hudQuick", true)
	h.flag("hudPolish", true)
	h.flag("topIconRow", true)
	h.flag("petsIcon", true)
	h.flag("petsWindow", true)
	h.flag("cosmeticsMenu", true)
	h.flag("passWear", true)
	h.flag("checkinCard", true)
	local me = game:GetService("Players").LocalPlayer
	me:SetAttribute("QuestsOpen", true)
	local side = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
	side.setAlert("Pets", true)
end

return {
	scenes = {
		{
			"PetsIconRow",
			function()
				on()
			end,
		},
		{
			"PetsIconCats",
			function()
				on()
				h.flag("catIndexWindow", true)
				-- (issue 2663) the Index scrolls as dev and live have it: earlier scenes leave the long rosters
				-- (moreCats, catVariants) on, and without indexScroll 76 cats ran off an iPad mini's bottom
				local storage = game:GetService("ReplicatedStorage")
				scrollWas = storage:GetAttribute("LiveFlag_indexScroll") == true
				h.flag("indexScroll", true)
				h.UI.open("CatIndex")
			end,
		},
	},
	-- only this file's own switch and state (Scenes.close runs every file's close after every scene)
	close = function()
		if game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_petsIcon") then
			local side =
				h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
			side.setAlert("Pets", false)
		end
		h.flag("petsIcon", false)
		if scrollWas ~= nil then
			h.flag("indexScroll", scrollWas)
			scrollWas = nil
		end
	end,
}
