--!nocheck
-- NoSkipRewards (issue 4736, switch noSkipRewards): no build skip on any reward. The CatPass window on its first levels
-- with the paid track not bought, bought and at level 12, the Shop's CatPass page at its foot (the 2x coins time of the
-- whole track), and the play gifts with the 20 minute Bubble Bombs next. Each fails when a Finish now is still named or
-- pictured, or when what took its place is missing.
local h = ...

local Icons = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.Icons")

local function pass(points, owned)
	return {
		season = 1,
		daysLeft = 9,
		points = points,
		level = points // 100,
		inLevel = points % 100,
		free = { ["1"] = true },
		paid = if owned then { ["1"] = true } else {},
		owned = owned,
		paidOn = true,
	}
end

local function on()
	for _, key in
		{
			"catPass",
			"catPassPaid",
			"passLayout",
			"passPaidEarly",
			"passShortWords",
			"noSkipRewards",
		}
	do
		h.flag(key, true)
	end
end

-- fails on a Finish now under PlayerGui that shows, and when none of `wants` is on a label that shows
local function check(name, wants, picture)
	h.UIShim.advance(1)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local seen, drawn = {}, false
	for _, piece in gui:GetDescendants() do
		local shown, at = true, piece
		while at and at ~= gui do
			if
				(at:IsA("GuiObject") and not at.Visible) or (at:IsA("ScreenGui") and not at.Enabled)
			then
				shown = false
				break
			end
			at = at.Parent
		end
		-- (issue 4931) only the game's own screen: the preload rows hold every picture, always "shown"
		shown = shown and string.find(piece:GetFullName(), ".HUD.Root.", 1, true) ~= nil
		if
			shown
			and piece:IsA("ImageLabel")
			and piece.Image ~= ""
			and piece.Image == Icons.IMAGES.Finish
		then
			error(`{name}: the build skip's picture still shows`)
		elseif shown and piece:IsA("ImageLabel") and piece.Image == Icons.IMAGES[picture] then
			drawn = true
		elseif shown and (piece:IsA("TextLabel") or piece:IsA("TextButton")) then
			if string.find(piece.Text, "Finish", 1, true) then
				error(`{name}: "{piece.Text}" still shows`)
			end
			seen[(string.gsub(piece.Text, "\n", " "))] = true -- (popSteady) sets a pop-up's line breaks itself
		end
	end
	if not drawn then
		error(`{name}: the {picture} picture is missing`)
	end
	for _, want in wants do
		if not seen[want] then
			error(`{name}: nothing says "{want}"`)
		end
	end
end

local function window(name, points, owned, wants)
	return {
		name,
		function()
			on()
			h.UI.setCatPass(pass(points, owned), if owned then nil else 199, true)
			h.UI.open("CatPass")
			check(name, wants, "ShopCoins2x")
		end,
	}
end

return {
	scenes = {
		window("NoSkipPass", 140, false, { "30 min" }),
		window("NoSkipPassPaid", 140, true, { "30 min" }),
		window("NoSkipPassTwelve", 1140, true, { "60 min" }),
		{
			"NoSkipShop",
			function()
				on()
				for _, key in { "passSales", "passPitch", "shopLook" } do
					h.flag(key, true)
				end
				h.storeTabsState(false)
				h.UI.setCatPass(pass(640, false), 199, true)
				h.UI.setStore({}, nil, true, 199, 25, nil)
				h.UI.open("Shop")
				h.UIShim.advance(2)
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.ShopWindow")
					.showTab("CatPass")
				h.UIShim.advance(3)
				check("NoSkipShop", { "+4 h of 2x coins" }, "ShopCoins2x")
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				for _, piece in gui:GetDescendants() do
					if piece.Name == "Extras" and piece.Parent:IsA("ScrollingFrame") then
						piece.Parent.CanvasPosition = Vector2.new(0, 100000)
					end
				end
				h.UIShim.advance(1)
			end,
		},
		{
			"NoSkipGifts",
			function()
				h.allButtons(true)
				for _, key in
					{ "windowFit", "giftBoard", "playGiftSteps", "claimAll", "noSkipRewards" }
				do
					h.flag(key, true)
				end
				local ladder =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
				ladder.setShown(true)
				ladder.set(1210, 4)
				h.UI.open("PlayGifts")
				-- (cosmeticCrates, issue 4743) the 20 minute gift is a Cosmetic Crate with that switch on, as on dev
				local crate = h.UIShim.require("ReplicatedStorage.Shared.CosmeticCrateRules")
				check("NoSkipGifts", {}, if crate.on() then crate.ICON else "SupplyBomb")
			end,
		},
		{
			-- (issue 4931) the pop-up of a claimed 2x time, with the notice CatPassService sends
			"NoSkipClaimed",
			function()
				on()
				for _, key in { "toastCards", "rewardPop", "rewardBurst", "popsWait", "popRight" } do
					h.flag(key, true)
				end
				local CatPassRules = h.UIShim.require("ReplicatedStorage.Shared.CatPassRules")
				local reward = CatPassRules.rewards(
					CatPassRules.SEASONS[1],
					CatPassRules.PAID,
					true,
					false,
					true
				)[2]
				h.UI.toast(`{reward.text}!`, "info", reward.icon)
				check("NoSkipClaimed", { "30 min of 2x coins!" }, "ShopCoins2x")
			end,
		},
	},
	close = function()
		h.UI.setCatPass(nil, nil, false)
	end,
}
