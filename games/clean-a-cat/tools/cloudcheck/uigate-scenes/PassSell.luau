--!nocheck
-- PassSell (issues 3376 and 3377, switches passBanner, passSales, passOpenFast): the CatPass window's unlock banner
-- (with and without Claim all beside it, and after the buy), the ticket picture in its badge, and the Shop's CatPass
-- tab as a sales page (not bought, bought, no season). The gate's own checks (overlap, cardfit, strokeclip, jitter)
-- judge each picture at every size; the scene adds a script error when the banner is missing while the paid track
-- sells, or the sales page's banner is missing on the Shop's CatPass tab.
-- The three PassSales scenes check the page as it is with passPitch off; with it on (dev) the tab is another page, which
-- the PassPitch scenes check (issue 4705).
local h = ...

local function pass(owned, waiting)
	return {
		season = 1,
		daysLeft = 23,
		points = 640,
		level = if waiting then 6 else 1,
		inLevel = 40,
		free = { ["1"] = true },
		paid = {},
		owned = owned,
		paidOn = true,
	}
end

local function visibleBanner()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Banner" and piece:IsA("GuiButton") and piece.Visible then
			return piece
		end
	end
	return nil
end

local function on()
	h.flag("catPass", true)
	h.flag("catPassPaid", true)
	h.flag("passBanner", true)
	-- the banner stands in the CatPass window only with the sell panel off (issue 4751; its own scenes: PassPanel.luau)
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_passPanel", false)
	h.flag("passSales", true)
	h.flag("passOpenFast", true)
	h.flag("shopLook", true)
	h.storeTabsState(false)
end

-- h.flag cannot turn off a switch dev's state pins
local function oldPage()
	on()
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_passPitch", false)
end

return {
	scenes = {
		{
			"PassBannerWaiting",
			function()
				on()
				h.UI.setCatPass(pass(false, true), 199, true)
				h.UI.open("CatPass")
				h.UIShim.advance(3)
				if visibleBanner() == nil then
					error(
						"PassBannerWaiting: the unlock banner is missing while the paid track sells"
					)
				end
			end,
		},
		{
			"PassBannerAlone",
			function()
				on()
				h.UI.setCatPass(pass(false, false), 199, true)
				h.UI.open("CatPass")
				h.UIShim.advance(3)
				if visibleBanner() == nil then
					error(
						"PassBannerAlone: the unlock banner is missing while the paid track sells"
					)
				end
			end,
		},
		{
			"PassBannerBought",
			function()
				on()
				h.UI.setCatPass(pass(true, true), 199, true)
				h.UI.open("CatPass")
				h.UIShim.advance(3)
				if visibleBanner() ~= nil then
					error(
						"PassBannerBought: the unlock banner shows after the paid track was bought"
					)
				end
			end,
		},
		{
			"PassSalesPage",
			function()
				oldPage()
				h.UI.setCatPass(pass(false, true), 199, true)
				h.UI.setStore({}, nil, true, 199, 25, nil)
				h.UI.open("Shop")
				h.UIShim.advance(2)
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.ShopWindow")
					.showTab("CatPass")
				h.UIShim.advance(3)
				if visibleBanner() == nil then
					error("PassSalesPage: the sales page has no unlock banner")
				end
			end,
		},
		{
			"PassSalesBought",
			function()
				oldPage()
				h.UI.setCatPass(pass(true, true), 199, true)
				h.UI.setStore({}, nil, true, 199, 25, nil)
				h.UI.open("Shop")
				h.UIShim.advance(2)
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.ShopWindow")
					.showTab("CatPass")
				h.UIShim.advance(3)
			end,
		},
		{
			"PassSalesNoSeason",
			function()
				oldPage()
				h.UI.setCatPass(nil, nil, false)
				h.UI.setStore({}, nil, true, 199, 25, nil)
				h.UI.open("Shop")
				h.UIShim.advance(2)
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.ShopWindow")
					.showTab("CatPass")
				h.UIShim.advance(3)
			end,
		},
	},
	close = function()
		h.UI.setCatPass(nil, nil, false)
	end,
}
