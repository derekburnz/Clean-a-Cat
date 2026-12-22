--!nocheck
-- HudStaged (issue 3838, switch hudStaged; first minute pass, docs/playtests/2026-12-first-minute-android.md finding
-- 3): when the first cat is washed the HUD's buttons arrive one at a time after Suds's naming card closes, and the
-- 2x money and Starter Pack offers wait for the first customer's card. Each scene fails (a script error, which the
-- gate counts) when more than one button arrives per step, when an offer shows before the first customer, or when
-- a button is still missing at the end. The pictures: HudStagedFirst (one button in), HudStagedAll (all but the
-- offers), HudStagedOffers (everything).
local h = ...

local BOOST = {
	key = "DoubleCoins",
	icon = "ShopCoins2x",
	price = 25,
	caption = "25 Robux",
	says = "2x Coins for 25 Robux: see it in the Shop",
}

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

local function rules()
	return h.UIShim.require("ReplicatedStorage.Shared.HudStagedRules")
end

local function player()
	return game:GetService("Players").LocalPlayer
end

local function shownIn(piece)
	local gui = player():FindFirstChildOfClass("PlayerGui")
	local up = piece
	while up and up ~= gui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local MENU = { "Shop", "Build", "CatIndex", "Helpers", "Pets", "Quests" }

local function count()
	local n = 0
	for _, window in MENU do
		local button = side().find(window)
		if button and shownIn(button) then
			n += 1
		end
	end
	return n
end

local function offerShown()
	for _, window in { "CoinBoost", "Starter" } do
		local button = side().find(window)
		if button and shownIn(button) then
			return window
		end
	end
	return nil
end

local function start()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"questTracker",
			"goalCardPanel",
			"starterTile",
			"coinBoostButton",
			"firstCalm",
			"hudStaged",
		}
	do
		h.flag(name, true)
	end
	h.UI.setCoinBoost(BOOST)
	h.UI.setFirstCalm(true)
	-- a first session: the save loads not washed (the mark reads false), then the kitten is washed (joinFast, issue
	-- 3997: a mark that arrives true is a returning player, who gets every button at once; scene file JoinFast)
	player():SetAttribute("FirstCatWashed", false)
	h.UIShim.advance(0.2)
	player():SetAttribute("FirstCatWashed", true)
	h.UI.setFirstCalm(false)
	h.UIShim.advance(0.2)
	local before = count()
	if before ~= 0 then
		error(`hudStaged: {before} buttons showed before Suds's card closed`)
	end
	h.UI.recapClosed(true)
	h.UIShim.advance(0.1)
end

return {
	scenes = {
		{
			"HudStagedFirst",
			function()
				start()
				local n = count()
				if n ~= 1 then
					error(`hudStaged: {n} buttons arrived in the first step, not 1`)
				end
				if offerShown() then
					error(`hudStaged: {offerShown()} showed before the first customer`)
				end
			end,
		},
		{
			"HudStagedAll",
			function()
				start()
				local was = count()
				for _ = 1, 8 do
					h.UIShim.advance(rules().STEP)
					local n = count()
					if n > was + 1 then
						error(`hudStaged: {n - was} buttons arrived in one step`)
					end
					was = n
				end
				if was < 5 then
					error(`hudStaged: only {was} menu buttons after the reveal`)
				end
				if offerShown() then
					error(`hudStaged: {offerShown()} showed before the first customer`)
				end
			end,
		},
		{
			"HudStagedOffers",
			function()
				start()
				h.UIShim.advance(rules().STEP * 9)
				h.UI.recapClosed(false)
				h.UIShim.advance(0.5)
				local button = side().find("CoinBoost")
				if button == nil or not shownIn(button) then
					error("hudStaged: the 2x money button did not show after the first customer")
				end
			end,
		},
	},
	close = function()
		h.UI.recapClosed(false)
		h.UIShim.advance(rules().STEP * 10)
		player():SetAttribute("FirstCatWashed", nil)
		h.UI.setCoinBoost(nil)
		side().setLook("CoinBoost", "ShopCoins2x", "", "")
		local button = side().find("CoinBoost")
		if button then
			button:SetAttribute("Says", nil)
		end
	end,
}
