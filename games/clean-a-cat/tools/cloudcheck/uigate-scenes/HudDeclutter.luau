--!nocheck
-- HudDeclutter (switch hudDeclutter): the HUD as Derek saw it on dev, 2026-12-10, with every top right piece showing
-- at once: the round icon row (gear, Quests, CatPass, Daily, Pets, Looks, Trophies, Plus), the coins with two friends
-- online, the bells, the day event with its time left, the starter pack ad and the goal card. Before the switch (Derek's
-- phone shot): seven circles, the day event on the gear, the friend "+10%" tucked under the coins, the bells inside the
-- coin pill, "ShopUpgradeCats" run together and a big Go. After: five circles with the gear last, the friends picture
-- alone in a dark circle, the bells gone from the pill, the event clear of the row, the quick menu's words apart and a
-- small Go pill (the whole card is the tap).
local h = ...

local function pass()
	return {
		season = 1,
		daysLeft = 20,
		points = 340,
		level = 3,
		inLevel = 40,
		free = { ["1"] = true },
		paid = {},
		owned = false,
		paidOn = true,
	}
end

local function all(on: boolean)
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"plusPerks",
			"petsIcon",
			"petsWindow",
			"catPass",
			"passButton",
			"questPassAwards",
			"checkinCard",
			"cosmeticsMenu",
			"passWear",
			"achievements",
			"playGifts",
			"spaSupplies",
			"inviteChip",
			"friendBonus",
			"coinBand",
			"topRightClear",
			"questTracker",
			"guideQuest",
			"guideGo",
			"goalPics",
			"gettingStarted",
			"noDayDots",
			"goalCardPanel",
			"dayEvents",
			"dayTheme",
			"dayLower",
			"buildDay",
			"eventIcons",
			"eventTimeLeft",
			"starterPack",
			"goSmall",
			"goalTapAll",
			"christmasEvent",
		}
	do
		h.flag(name, true)
	end
	h.flag("hudDeclutter", on)
	local me = game:GetService("Players").LocalPlayer
	me:SetAttribute("QuestsOpen", true)
	me:SetAttribute("AchievementsOpen", true)
	me:SetAttribute("CatPassSeason", 1)
	h.UI.setCatPass(pass(), 199, true)
	h.UI.setCoins(3783)
	h.UI.setFriends(2)
	h.UI.setInvite(true)
	local side = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
	side.setOffered("PlayGifts", true)
	side.setAlert("CatPass", true)
	side.setAlert("Pets", true)
	side.setNote("Checkin", "Day 3")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local now = workspace:GetServerTimeNow()
	ReplicatedStorage:SetAttribute("DayEvent", "BigTips")
	ReplicatedStorage:SetAttribute("DayEventEnds", now + 2 * 3600 + 14 * 60)
	ReplicatedStorage:SetAttribute("DayEventNext", "BowDay")
	ReplicatedStorage:SetAttribute("DayEventNextAt", now + 4 * 3600)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
end

return {
	scenes = {
		{
			"HudDeclutter",
			function()
				all(true)
			end,
		},
		{
			-- Pets opened from its round icon: Looks is its second tab
			"HudDeclutterPets",
			function()
				all(true)
				h.UI.open("Pets")
			end,
		},
	},
	close = function()
		h.flag("hudDeclutter", false)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		ReplicatedStorage:SetAttribute("DayEvent", nil)
		ReplicatedStorage:SetAttribute("DayEventEnds", nil)
		ReplicatedStorage:SetAttribute("DayEventNext", nil)
		ReplicatedStorage:SetAttribute("DayEventNextAt", nil)
		local me = game:GetService("Players").LocalPlayer
		me:SetAttribute("CatPassSeason", nil)
	end,
}
