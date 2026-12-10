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
				h.UI.setBuildTrack(
					{ room = { item = "VipRoom", endsAt = os.time() + 5400 } },
					0,
					{ "ThirdTub" }
				)
				h.UI.open("Build")
			end,
		},
		{
			"WarmCatIndex",
			function()
				on()
				-- the tabbed Index as dev has it (a half set of these switches cuts the chip words)
				h.flag("catIndexWindow", true)
				h.flag("indexTabs", true)
				h.flag("indexMilestones", true)
				h.flag("indexNext", true)
				local entries = h.indexMilestoneEntries(4)
				h.UI.setIndex(entries, { Muffin = true }, 2)
				h.UI.setIndexMilestones(h.indexMilestoneRows(entries, {}), {})
				h.UI.open("CatIndex")
			end,
		},
		{
			"WarmPlayGifts",
			function()
				on()
				h.allButtons(true)
				local ladder =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
				ladder.setShown(true)
				ladder.set(400, 0)
				h.UI.open("PlayGifts")
			end,
		},
		{
			"WarmCrate",
			function()
				on()
				h.storeTabsState(false)
				h.UI.open("Shop")
				h.UI.showShopTab("Crates")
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
