--!nocheck
-- ClaimClose (issue 4370, switch claimClose): a new player buys Bubble Shampoo on the quest that asks for it. Plays
-- GuideController's own Go, the buy and the wait for Claim. Fails when Go's arrow is not on Buy, when the Supplies
-- menu stays open over the done quest (with shampooFirst, issue 4700: when it does not), when the card shows no Claim,
-- or when the next quest's Go is not on Use.
-- ClaimCloseShut (issue 4377, switch tabArrow): the menu is closed before the buy; fails when the arrow is not on the
-- HUD's Build button, then on the Supplies tab with Build open, then on Buy.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local SupplyRules = h.UIShim.require(SHARED .. "SupplyRules")
local Wallet = h.UIShim.require(SHARED .. "Wallet")
local player = game:GetService("Players").LocalPlayer

local NAMES = {
	GuideRules.AT_ATTRIBUTE,
	GuideRules.COUNT_ATTRIBUTE,
	GuideRules.READY_ATTRIBUTE,
	SupplyRules.ATTRIBUTE,
	SupplyRules.READY_ATTRIBUTE,
	Wallet.ATTRIBUTE,
}
local before = {}
for _, name in NAMES do
	before[name] = player:GetAttribute(name)
end

-- The goal card's button while it shows, or nil.
local function cardButton()
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local root = gui and gui:FindFirstChild("QuestTracker", true)
	for _, found in if root then root:GetDescendants() else {} do
		if found.Name == "GoalButton" then
			local up, seen = found, true
			while up and up ~= gui do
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

local function set(id, ready, coins, held)
	for at = GuideRules.VARIETY_BASE + 1, GuideRules.VARIETY_BASE + #GuideRules.VARIETY do
		local step = GuideRules.stepNow(at, LiveFlags.isOn)
		if step and step.id == id then
			player:SetAttribute(GuideRules.AT_ATTRIBUTE, at)
		end
	end
	player:SetAttribute(GuideRules.COUNT_ATTRIBUTE, if ready then 1 else 0)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, if ready then true else nil)
	player:SetAttribute(Wallet.ATTRIBUTE, coins)
	player:SetAttribute(
		SupplyRules.ATTRIBUTE,
		if held > 0 then `{SupplyRules.SHAMPOO}:{held}` else ""
	)
	player:SetAttribute(SupplyRules.READY_ATTRIBUTE, nil)
	h.UI.setCoins(coins)
	h.UI.setSupplies({ [SupplyRules.SHAMPOO] = held }, {}, {}, coins)
	Guide.refresh()
end

local function look()
	Guide.check()
	h.UIShim.advance(0.5)
	Guide.check()
end

local function openSupplies()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"goalCardPanel",
			"questTracker",
			"trackerClear",
			"guideQuest",
			"guideGo",
			"guideClaim",
			"goSmall",
			"goalTapAll",
			"goalTouch",
			"goalCardFill",
			"goalPath",
			"goalVariety",
			"goalAutoClaim",
			"goArrow",
			"spaSupplies",
			"supplyRow",
			"supplyShop",
			"shampooGoal",
			"visitorGoalGone",
			"shampooEarly",
			"doneClose",
			"questTapClaim",
			"claimClose",
			"hudQuick",
			"shopOnly",
			"windowTabRow",
			"tabArrow",
		}
	do
		h.flag(name, true)
	end
	h.hud(true)
	GuideArrow.point(nil)
	set("shampooBuy", false, 360, 0)
	Guide.go("shampooBuy")
	look()
	local arrow = GuideArrow.pointed()
	assert(h.UI.isOpen("Supplies"), "claimClose: Go did not open Supplies")
	assert(arrow and arrow.Name == "Buy", "claimClose: no arrow on Buy")
end

local function buy()
	openSupplies()
	set("shampooBuy", true, 0, 10)
	look()
end

return {
	scenes = {
		{
			"ClaimCloseBought",
			function()
				buy()
				h.UIShim.advance(1)
				if LiveFlags.isOn("shampooFirst") then
					-- (issue 4700) dev's state: the menu stays for Use, then closes (scene file ShampooFirst)
					assert(h.UI.isOpen("Supplies"), "shampooFirst: Supplies closed over the buy")
					return
				end
				assert(
					not h.UI.isOpen("Supplies"),
					"claimClose: Supplies stays open over the done quest"
				)
				local button = cardButton()
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_mainQuestPays") then
					-- (issue 4575) dev's state: the quest pays by itself, so the card shows it done with no button
					assert(
						button == nil or not button.Visible,
						"claimClose: a button on a quest that pays by itself"
					)
					return
				end
				assert(button and button.Text == "Claim", "claimClose: the card shows no Claim")
			end,
		},
		{
			"ClaimCloseNext",
			function()
				buy()
				set("shampoo1", false, 30, 10) -- claimed
				Guide.go("shampoo1")
				look()
				local arrow = GuideArrow.pointed()
				assert(arrow and arrow.Name == "Use", "claimClose: the next Go has no arrow on Use")
			end,
		},
		{
			"ClaimCloseShut",
			function()
				openSupplies()
				h.UI.closeAll()
				look()
				local side = h.UI.sideButton("Build")
				assert(side and side.Visible, "tabArrow: no Build button on the HUD")
				assert(
					GuideArrow.pointed() == side,
					"tabArrow: no arrow on Build with Supplies closed"
				)
				h.UI.open("Build")
				h.UIShim.advance(0.5)
				look()
				local tab = GuideArrow.pointed()
				assert(tab and tab.Name == "Supplies", "tabArrow: no arrow on the Supplies tab")
				h.UI.closeAll()
				h.UI.open("Supplies")
				h.UIShim.advance(0.5)
				look()
				local buyButton = GuideArrow.pointed()
				assert(buyButton and buyButton.Name == "Buy", "tabArrow: no arrow on Buy again")
				h.UI.closeAll()
				h.UI.open("Build")
				h.UIShim.advance(0.5)
				look()
			end,
		},
	},
	close = function()
		h.UI.closeAll()
		for _, name in NAMES do
			player:SetAttribute(name, before[name])
		end
		Guide.check()
		GuideArrow.point(nil)
		h.UI.setGuide(nil)
	end,
}
