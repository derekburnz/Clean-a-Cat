--!nocheck
-- RewardsOne (switch rewardsOne, issue 3529; Derek 2026-12-17: "the quests should be in the time reward slot and the
-- swap its spots but merge playgifts/dailygifts ... into one and use red exclamation marks to show
-- rewards ready"): the round row with the Rewards present where Quests stood, Quests in the left quick menu where
-- Claim stood, no Claim button, and the Rewards window's tabs. Each scene fails when Quests still stands in the round
-- row, when Claim still has a button, or when a ready play gift does not light the Rewards button's red "!".
local h = ...

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function menu()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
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
			"inviteTop",
			"inviteChip",
			"windowTabRow",
			"rewardsOne",
		}
	do
		h.flag(name, true)
	end
	local me = game:GetService("Players").LocalPlayer
	me:SetAttribute("QuestsOpen", true)
	side().setOffered("PlayGifts", true)
	side().setAlert("PlayGifts", true) -- a play gift is ready
	h.UI.setCoins(3783)
end

local function check()
	local quests = side().find("Quests")
	if quests == nil or not quests.Visible then
		error("RewardsOne: no Quests button")
	end
	if quests.Parent == nil or quests.Parent.Name == "Pills" or side().stands("Quests") then
		error("RewardsOne: Quests still stands in the round row")
	end
	local rewards = side().find("Checkin")
	if rewards == nil or not rewards.Visible or not side().stands("Checkin") then
		error("RewardsOne: no Rewards button in the round row")
	end
	if side().find("PlayGifts") ~= rewards then
		error("RewardsOne: Claim still has a button of its own")
	end
	local alert = rewards:FindFirstChild("Alert", true)
	if alert == nil or not alert.Visible then
		error("RewardsOne: a ready play gift does not light the Rewards button")
	end
	if side().waiting("Checkin") then
		error("RewardsOne: the Daily tab shows the play gift's red mark")
	end
	if side().rewardsPick(function()
		return true
	end) ~= "PlayGifts" then
		error("RewardsOne: a tap does not open the ready play gifts")
	end
end

local function tabs(window: string)
	local frame = nil
	for _, d in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if d.Name == "Tabs" and d:FindFirstChild(window) and d:FindFirstChild("Checkin") then
			frame = d
		end
	end
	if frame == nil then
		error(`RewardsOne: the {window} window shows no Daily and Gifts tabs`)
	end
end

return {
	scenes = {
		{
			"RewardsOne",
			function()
				menu()
				check()
			end,
		},
		{
			-- the button's tap: the play gifts tab, with the Daily tab beside it
			"RewardsOneGifts",
			function()
				menu()
				h.UI.open("PlayGifts")
				tabs("PlayGifts")
			end,
		},
		{
			"RewardsOneDaily",
			function()
				menu()
				h.UI.open("Checkin")
				tabs("PlayGifts")
			end,
		},
		{
			-- (packAfterGift, issue 5143) the free pet's tab comes into the open window when the server lets it
			"RewardsOneTabComes",
			function()
				menu()
				h.flag("packAfterGift", true)
				h.flag("giftStand", true)
				local me = game:GetService("Players").LocalPlayer
				me:SetAttribute("GiftClaimed", false)
				me:SetAttribute("GiftLit", nil)
				h.UI.open("Checkin")
				h.UIShim.advance(1)
				local row =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.WindowTabs")
				if row.button("PlayGifts") == nil or row.button("Gift") then
					error("RewardsOne: the free pet's tab is there before the server lets it")
				end
				local GuiService = game:GetService("GuiService")
				local ringed = row.button("PlayGifts")
				GuiService.SelectedObject = ringed -- a controller's ring
				me:SetAttribute("GiftLit", true)
				h.UIShim.advance(1)
				local tab = row.button("Gift")
				if tab == nil then
					error("RewardsOne: the free pet's tab did not come into the open window")
				end
				local alert = tab:FindFirstChild("Alert", true)
				if alert == nil or not alert.Visible then
					error('RewardsOne: the free pet\'s tab came without its red "!"')
				end
				local now = row.button("PlayGifts")
				if now == ringed or GuiService.SelectedObject ~= now then
					error("RewardsOne: the controller's ring was lost")
				end
				me:SetAttribute("GiftLit", false)
				me:SetAttribute("GiftLit", true)
				h.UIShim.advance(1)
				if row.button("PlayGifts") ~= now then
					error("RewardsOne: the row was drawn again with no new tab")
				end
				GuiService.SelectedObject = nil
				local rows = 0
				for _, d in me.PlayerGui:GetDescendants() do
					if d.Name == "Tabs" and d:FindFirstChild("PlayGifts") then
						rows += 1
					end
				end
				if rows ~= 1 then
					error(`RewardsOne: {rows} tab rows in the window`)
				end
			end,
		},
	},
	close = function()
		h.flag("packAfterGift", false)
		game:GetService("Players").LocalPlayer:SetAttribute("GiftLit", nil)
		game:GetService("Players").LocalPlayer:SetAttribute("GiftClaimed", nil)
		side().setAlert("PlayGifts", false)
		side().setOffered("PlayGifts", false)
		-- (issue 3561) the Daily window's place and height in its tab group, kept by UI/Window, would set where the
		-- group's next window opens in later scene files (TabRowStillGiftFirst at notchdev): forgotten here
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	end,
}
