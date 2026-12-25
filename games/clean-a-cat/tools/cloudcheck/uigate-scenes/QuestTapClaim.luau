--!nocheck
-- QuestTapClaim (issue 4297, switch questTapClaim): a finished Main Quest waits for a tap on Claim. The first scene
-- fails when the done goal shows no Claim, when the pill, its coin or its word do not fit, or when the whole card is
-- no tap of 44 px. The second taps the card: one claim is asked, the card shows it taken at once, a second tap asks
-- nothing, the coins fly when the server has paid, and a fast tap after that does not press Go.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function piece(name)
	local root = gui():FindFirstChild("QuestTracker", true)
	for _, found in if root then root:GetDescendants() else {} do
		if found.Name == name and found:IsA("GuiObject") then
			local up, seen = found, true
			while up and up ~= gui() do
				if up:IsA("GuiObject") and not up.Visible then
					seen = false
				end
				up = up.Parent
			end
			if seen then
				return found
			end
		end
	end
	return nil
end

local function line(id, count, ready)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	for index, step in GuideRules.PATH do
		if step.id == id then
			return GuideViewRules.line(GuideRules.PATH_BASE + index, count, false, ready)
		end
	end
	error("questTapClaim: no goal " .. id)
end

local function open()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"goalCardPanel",
			"questTracker",
			"guideQuest",
			"guideGo",
			"guideClaim",
			"goSmall",
			"goalPics",
			"gettingStarted",
			"goalTapAll",
			"goalTouch",
			"goalSnug",
			"hudDeclutter",
			"noDayDots",
			"goalPath",
			"goalCardFill",
			"goalAutoClaim",
			"questTapClaim",
		}
	do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.setCoins(1250)
	h.UI.setGuide(nil)
	h.UI.setGuide(line("wash20", 20, true))
end

local function tapCard()
	h.UIShim.fire(h.UIShim.eventOf(piece("StartedTap"), "Activated"))
end

local function within(inner, outer, what)
	local a0, a1 = inner.AbsolutePosition, inner.AbsolutePosition + inner.AbsoluteSize
	local b0, b1 = outer.AbsolutePosition, outer.AbsolutePosition + outer.AbsoluteSize
	if a0.X < b0.X - 1 or a0.Y < b0.Y - 1 or a1.X > b1.X + 1 or a1.Y > b1.Y + 1 then
		error("questTapClaim: " .. what .. " leaves " .. outer.Name)
	end
end

return {
	scenes = {
		{
			"QuestTapClaimWaits",
			function()
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_mainQuestPays") then
					return -- (issue 4575) dev's state: quests pay by themselves, so there is no Claim to tap
				end
				open()
				h.UIShim.advance(1) -- the two beats are over
				local card, button, coin = piece("Card"), piece("GoalButton"), piece("ClaimCoin")
				if not card or not button or button.Text ~= "Claim" then
					error("questTapClaim: a finished quest shows no Claim")
				end
				if not coin then
					error("questTapClaim: the Claim has no picture")
				end
				within(button, card, "the Claim pill")
				within(coin, button, "the coin")
				-- the word is drawn from the pill's right end, inside its padding
				local pad = button:FindFirstChildOfClass("UIPadding").PaddingRight.Offset
				local scale = card.AbsoluteSize.X / 256
				local wordLeft = button.AbsolutePosition.X
					+ button.AbsoluteSize.X
					- pad * scale
					- button.TextBounds.X
				if wordLeft < coin.AbsolutePosition.X + coin.AbsoluteSize.X then
					error("questTapClaim: the word Claim runs over its coin")
				end
				local tap = piece("StartedTap")
				if not tap or tap.AbsoluteSize.Y < 44 or tap.AbsoluteSize.X < 44 then
					error("questTapClaim: the card is no full tap")
				end
			end,
		},
		{
			"QuestTapClaimTap",
			function()
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_mainQuestPays") then
					return -- (issue 4575) dev's state: quests pay by themselves, so there is no Claim to tap
				end
				open()
				h.UIShim.advance(1)
				local asked = {}
				local QuestTracker = h.UIShim.require(
					"StarterPlayer.StarterPlayerScripts.Client.UI.HUD.QuestTracker"
				)
				QuestTracker.onGuidePress(function(kind)
					table.insert(asked, kind)
				end)
				tapCard()
				if #asked ~= 1 or asked[1] ~= "claim" then
					error("questTapClaim: a tap on the card asks for no claim")
				end
				if
					piece("GoalButton") or not string.find(piece("Count").Text, "Done!", 1, true)
				then
					error("questTapClaim: the card does not show the claim taken at once")
				end
				tapCard()
				if #asked ~= 1 then
					error("questTapClaim: a second tap asks again")
				end
				-- the server paid and moved on
				h.UI.setGuide(line("hireJo", 0, nil))
				local Client = "StarterPlayer.StarterPlayerScripts.Client."
				local Comfort = h.UIShim.require(Client .. "UI.Comfort")
				local CoinFly = h.UIShim.require(Client .. "UI.CoinFly")
				if
					not (Comfort.reducedMotion() or Comfort.lessSparkle())
					and CoinFly.flying() < 3
				then
					error("questTapClaim: no coins fly for the claim")
				end
				tapCard()
				if #asked ~= 1 then
					error("questTapClaim: a double tap presses the next quest's Go")
				end
				h.UIShim.advance(1.5)
				tapCard()
				if asked[2] ~= "go" then
					error("questTapClaim: Go does not answer after the claim")
				end
			end,
		},
	},
	close = function()
		h.UI.setGuide(nil)
	end,
}
