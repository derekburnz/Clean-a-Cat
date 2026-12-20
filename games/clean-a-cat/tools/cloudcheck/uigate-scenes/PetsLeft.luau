--!nocheck
-- PetsLeft (switch petsLeft, issue 3290; Derek 2026-12-16: "move the pets menu to be one of the 5 buttons making it
-- 6 on the left side"): the quick menu with Shop, Upgrade, Cats, Helpers, Pets and Claim, the round row without the
-- Pets icon, and the Cats window with no Pets tab (one way in). Each scene fails when Pets is missing from the menu
-- or still stands in the round row; PetsLeftAll adds the coin boost and Starter buttons, the most the menu holds, so
-- the gate's own thumbstick, tap and overlap checks see the fullest menu at every size. ThumbClear's scenes hold
-- the same menu to the thumbstick rule in dev's switch state, where this switch is pinned on.
local h = ...

local scrollWas: boolean? = nil -- indexScroll before PetsLeftCats turned it on, put back by close

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function menu(all: boolean)
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"petsIcon",
			"petsWindow",
			"catsBook",
			"catIndexWindow",
			"cosmeticsMenu",
			"passWear",
			"checkinCard",
			"playGifts",
			"thumbClear",
			"passes",
			"petsLeft",
		}
	do
		h.flag(name, true)
	end
	if all then
		h.flag("coinBoostButton", true)
		side().setOffered("CoinBoost", true)
	end
	local me = game:GetService("Players").LocalPlayer
	me:SetAttribute("QuestsOpen", true)
	side().setOffered("PlayGifts", true)
	h.UI.setCoins(3783)
end

local function check()
	local button = side().find("Pets")
	if button == nil or not button.Visible then
		error("PetsLeft: no Pets button")
	end
	local holder = button.Parent
	if holder == nil or holder.Name == "Pills" then
		error("PetsLeft: Pets still stands in the round row")
	end
	local cats = side().find("CatIndex")
	local word = cats and cats:FindFirstChild("Caption")
	if word == nil or word.Text ~= "Index" then
		error("PetsLeft: the Cats button does not read Index")
	end
	if side().stands("Pets") then
		error("PetsLeft: Pets still counts as a round row button")
	end
end

return {
	scenes = {
		{
			"PetsLeft",
			function()
				menu(false)
				check()
			end,
		},
		{
			"PetsLeftAll",
			function()
				menu(true)
				check()
			end,
		},
		{
			-- Cats opened from the menu: no Pets tab, Pets has its own button
			"PetsLeftCats",
			function()
				menu(false)
				-- (issue 3459) the Index scrolls as dev and live have it: IndexTabsVariants leaves the long rosters
				-- (moreCats, catVariants) and 30 washed cats on, and without indexScroll the card ran 687 px past an
				-- iPad Pro's bottom in a full run (PetsIconCats met the same in issue 2663)
				scrollWas = game:GetService("ReplicatedStorage")
					:GetAttribute("LiveFlag_indexScroll") == true
				h.flag("indexScroll", true)
				h.UI.open("CatIndex")
			end,
		},
		{
			-- Pets opened from its button: Looks is its second tab
			"PetsLeftPets",
			function()
				menu(false)
				h.UI.open("Pets")
			end,
		},
	},
	close = function()
		side().setOffered("CoinBoost", false)
		side().setOffered("PlayGifts", false)
		if scrollWas ~= nil then
			h.flag("indexScroll", scrollWas)
			scrollWas = nil
		end
	end,
}
