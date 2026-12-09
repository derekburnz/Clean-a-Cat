--!nocheck
-- WarmTheme (issues 2543 and 2566, switches warmTheme and noBandCoins): a spread of windows with the white and soft
-- pink look in place of the purple, and the band coins only where coins are spent (Build keeps them, the Shop shows
-- none). Both switches go back off in close, so every other scene keeps its own colours.
local h = ...

local function on()
	h.flag("warmTheme", true)
	h.flag("noBandCoins", true)
end

return {
	scenes = {
		{
			"WarmShop",
			function()
				on()
				h.UI.open("Shop")
			end,
		},
		{
			"WarmBuild",
			function()
				on()
				h.UI.setBuildTrack({ room = { item = "VipRoom", endsAt = os.time() + 5400 } }, 0, { "ThirdTub" })
				h.UI.open("Build")
			end,
		},
		{
			"WarmCatIndex",
			function()
				on()
				h.flag("catIndexWindow", true)
				h.UI.setIndex(h.indexEntries(), { Muffin = true, LilacCloud = true }, 2)
				h.UI.open("CatIndex")
			end,
		},
		{
			"WarmPlayGifts",
			function()
				on()
				h.allButtons(true)
				local ladder = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
				ladder.setShown(true)
				ladder.set(400, 0)
				h.UI.open("PlayGifts")
			end,
		},
		{
			"WarmCatPass",
			function()
				on()
				h.flag("catPass", true)
				h.flag("catPassPaid", true)
				h.UI.setCatPass({
					season = 1,
					daysLeft = 23,
					points = 340,
					level = 3,
					inLevel = 40,
					free = { ["1"] = true },
					paid = {},
					owned = false,
					paidOn = true,
				}, 199, true)
				h.UI.open("CatPass")
			end,
		},
		{
			"WarmCrate",
			function()
				on()
				h.flag("crateWindow", true)
				local CrateViewRules = h.UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
				h.UI.showCrate("normal", 3, CrateViewRules.rows("normal", { Clover = true, Angler = true }))
			end,
		},
		{
			"WarmPetCard",
			function()
				on()
				h.hud(true)
				h.flag("toastCards", true)
				h.flag("rewardPop", true)
				h.flag("petCard", true)
				h.UI.setCoins(1240)
				h.UI.toast("You got Dragon! Epic, +12% when it sits beside you or a helper", "info")
			end,
		},
	},
	close = function()
		h.flag("warmTheme", false)
		h.flag("noBandCoins", false)
	end,
}
