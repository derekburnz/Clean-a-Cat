--!nocheck
-- CoinsBare (issue 4756, switch coinsBare; Derek 2026-12-27: "remove the white border bubble around coins its just not
-- needed and ads more bloat to screen"). Each scene fails (a script error, which the gate counts) when a fill or a rim
-- is drawn round the coins, the number has no dark outline, its ink does not end on the goal card's right edge (within
-- 3 px) or leaves the screen, or the 2x money offer is not 4 to 30 px left of the coin.
--   CoinsBareOne    one digit
--   CoinsBareNine   nine digits
--   CoinsBareFlip   the switch goes off and on while the HUD is up: the pill comes back, then goes again
local h = ...

local HUD = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."
local player = game:GetService("Players").LocalPlayer

local function setUp(coins)
	h.allButtons(true)
	for _, name in
		{
			"hudTidy",
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"topRightClear",
			"hudDeclutter",
			"hudCompact",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"goalEdge",
			"phoneMenu",
			"petsLeft",
			"inviteTop",
			"inviteChip",
			"oneInvite",
			"coinBoostButton",
			"boostPrice",
			"boostBuyNow",
			"boostBeside",
			"boostPriceBelow",
			"textInk",
			"coinsBare",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setCoins(coins)
	h.UI.setCoinBoost({
		key = "DoubleCoins",
		icon = "ShopCoins2x",
		price = 5,
		caption = "5 Robux",
		says = "2x Coins for 5 Robux",
	})
	h.UIShim.advance(1)
end

local function pill()
	return player.PlayerGui:FindFirstChild("Coins", true)
end

local function boxed(coins)
	local rim = coins:FindFirstChildOfClass("UIStroke")
	return coins.BackgroundTransparency < 1 or (rim ~= nil and rim.Enabled)
end

local function check(what)
	local coins = pill()
	if not coins.Visible then
		error(`coinsBare: {what}: no coins on screen`)
	end
	if boxed(coins) then
		error(`coinsBare: {what}: a bubble is drawn round the coins`)
	end
	local number, icon = coins:FindFirstChild("Amount"), coins:FindFirstChild("CoinIcon")
	local ink = number:FindFirstChildOfClass("UIStroke")
	if ink == nil or not ink.Enabled or ink.Thickness < 2 or ink.Color.R + ink.Color.G > 1 then
		error(`coinsBare: {what}: the number has no dark outline`)
	end
	local scale = coins:FindFirstChildOfClass("UIScale").Scale
	local right = number.AbsolutePosition.X + number.AbsoluteSize.X + ink.Thickness * scale
	if right > workspace.CurrentCamera.ViewportSize.X then
		error(`coinsBare: {what}: the number leaves the screen`)
	end
	local card = h.UIShim.require(HUD .. "QuestTracker").box()
	if card == nil then
		error(`coinsBare: {what}: no goal card to line up with`)
	end
	local rim = card:FindFirstChildOfClass("UIStroke")
	local up, cardScale = card, 1
	while up and up:IsA("GuiObject") do
		local s = up:FindFirstChildOfClass("UIScale")
		cardScale *= if s then s.Scale else 1
		up = up.Parent
	end
	local edge = card.AbsolutePosition.X + card.AbsoluteSize.X + rim.Thickness * cardScale
	if math.abs(edge - right) > 3 then
		error(
			string.format("coinsBare: %s: ends at %.1f, the goal card at %.1f", what, right, edge)
		)
	end
	local left, _, offerRight = h.UIShim.require(HUD .. "BoostSpot").box()
	local gap = icon.AbsolutePosition.X - offerRight
	if left == nil or gap < 4 or gap > 30 then
		error(string.format("coinsBare: %s: the offer is %.1f px from the coin", what, gap))
	end
end

return {
	scenes = {
		{
			"CoinsBareOne",
			function()
				setUp(7)
				check("one digit")
			end,
		},
		{
			"CoinsBareNine",
			function()
				setUp(999999999)
				check("nine digits")
			end,
		},
		{
			"CoinsBareFlip",
			function()
				setUp(4500)
				local flag = "LiveFlag_coinsBare"
				local store = game:GetService("ReplicatedStorage")
				store:SetAttribute(flag, false)
				h.UIShim.advance(0.5)
				if not boxed(pill()) then
					error("coinsBare: the switch is off and the pill is not back")
				end
				store:SetAttribute(flag, true)
				h.UIShim.advance(0.5)
				check("after the flip")
			end,
		},
	},
	close = function()
		h.UI.setCoinBoost(nil)
		h.UI.setGuide(nil)
		local side = h.UIShim.require(HUD .. "SideButtons")
		side.setLook("CoinBoost", "ShopCoins2x", "", "")
		local button = side.find("CoinBoost")
		if button then
			button:SetAttribute("Says", nil)
		end
	end,
}
