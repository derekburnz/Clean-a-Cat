--!nocheck
-- ShampooFirst (issue 4700, switch shampooFirst): the quest that buys Bubble Shampoo, with GuideController's own Go.
-- ShampooFirstGo: with 12 coins, 4 and none. Fails when Go does not open Supplies with the arrow on Buy, when the
-- price is not the first pack's, or when Go on the next quest leads to a cat while the coins are short.
-- ShampooFirstUse: bought with no Go. Fails when the tab closes over the buy, when the arrow is not on Use at once and
-- once the quest moved on, or when pressing Use leaves the tab open. ShampooFirstQuick: Use pressed before the quest is
-- paid. ShampooFirstShut: the tab is closed before Use; fails when the arrow or Go does not lead back to it.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local FloorTrail = h.UIShim.require(CLIENT .. "Spa.FloorTrail")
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
	SupplyRules.FIRST_ATTRIBUTE,
	Wallet.ATTRIBUTE,
}
local before = {}
for _, name in NAMES do
	before[name] = player:GetAttribute(name)
end

-- What the server sends for the quest `id`: done or not, the coins, the uses held, the shampoo ready, the first pack
-- still there to buy. In the server's own order (SupplyService's mirror, then GuideService).
local function set(id, done, coins, held, ready, first)
	player:SetAttribute(Wallet.ATTRIBUTE, coins)
	player:SetAttribute(
		SupplyRules.ATTRIBUTE,
		if held > 0 then `{SupplyRules.SHAMPOO}:{held}` else ""
	)
	player:SetAttribute(SupplyRules.READY_ATTRIBUTE, if ready then SupplyRules.SHAMPOO else nil)
	player:SetAttribute(SupplyRules.FIRST_ATTRIBUTE, if first then true else nil)
	h.UI.setCoins(coins)
	h.UI.setSupplies(
		{ [SupplyRules.SHAMPOO] = held },
		if ready then { SupplyRules.SHAMPOO } else {},
		{},
		coins,
		if first then SupplyRules.firstPrice(coins) else nil
	)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, if done then true else nil)
	player:SetAttribute(GuideRules.COUNT_ATTRIBUTE, if done then 1 else 0)
	for at = GuideRules.VARIETY_BASE + 1, GuideRules.VARIETY_BASE + #GuideRules.VARIETY do
		local step = GuideRules.stepNow(at, LiveFlags.isOn)
		if step and step.id == id then
			player:SetAttribute(GuideRules.AT_ATTRIBUTE, at)
		end
	end
	Guide.refresh()
end

local function look()
	Guide.check()
	h.UIShim.advance(0.4)
	Guide.check()
end

local function arrowOn(name, when)
	local arrow = GuideArrow.pointed()
	assert(
		arrow and arrow.Name == name,
		`shampooFirst: no arrow on {name} {when} ({if arrow then arrow.Name else "none"})`
	)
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
			"goalTapAll",
			"goalTouch",
			"goalCardFill",
			"goalPath",
			"goalVariety",
			"goalAutoClaim",
			"goArrow",
			"goAfford",
			"arrowGate",
			"spaSupplies",
			"supplyRow",
			"supplyShop",
			"supplyStack",
			"shampooGoal",
			"visitorGoalGone",
			"shampooEarly",
			"shampooFirst",
			"doneClose",
			"questTapClaim",
			"claimClose",
			"mainQuestPays",
			"mainQuestNow",
			"shopOnly",
			"windowTabRow",
			"tabArrow",
		}
	do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.closeAll()
	set("hireJo", true, 12, 0, false, true) -- each scene starts before the quest: its end is seen once a place
	GuideArrow.point(nil)
	FloorTrail.hide()
end

local function priceShown()
	local row = h.UI.windowFrame("Supplies"):FindFirstChild(SupplyRules.SHAMPOO, true)
	return row.Buy.Price.Text
end

-- Supplies opened by the player and the pack bought there, with no Go
local function bought()
	open()
	set("shampooBuy", false, 12, 0, false, true)
	h.UI.open("Supplies")
	look()
	set("shampooBuy", true, 2, 10, false, false)
	look()
	assert(h.UI.isOpen("Supplies"), "shampooFirst: Supplies closed over the buy")
	arrowOn("Use", "right after the buy")
end

return {
	scenes = {
		{
			"ShampooFirstGo",
			function()
				open()
				for _, coins in { 0, 4, 12 } do
					set("shampooBuy", false, coins, 0, false, true)
					h.UI.closeAll()
					Guide.go("shampooBuy")
					look()
					assert(
						h.UI.isOpen("Supplies"),
						`shampooFirst: Go with {coins} coins opens nothing`
					)
					assert(FloorTrail.target() == nil, "shampooFirst: Go points at a cat")
					arrowOn("Buy", `with {coins} coins`)
					local want = tostring(math.min(coins, 10))
					assert(
						priceShown() == want,
						`shampooFirst: Buy says {priceShown()}, not {want}`
					)
				end
				-- the quest after it with none left and too few coins for a full pack
				set("shampoo1", false, 40, 0, false, false)
				h.UI.closeAll()
				Guide.go("shampoo1")
				look()
				assert(h.UI.isOpen("Supplies"), "shampooFirst: Go with too few coins opens nothing")
				assert(FloorTrail.target() == nil, "shampooFirst: Go points at a cat")
				-- drawn: the first pack's price
				set("shampooBuy", false, 12, 0, false, true)
				Guide.go("shampooBuy")
				look()
			end,
		},
		{
			"ShampooFirstUse",
			function()
				bought()
				set("shampoo1", false, 32, 10, false, false) -- paid: the next quest
				look()
				assert(h.UI.isOpen("Supplies"), "shampooFirst: Supplies closed before Use")
				arrowOn("Use", "on the next quest")
				set("shampoo1", false, 32, 10, true, false) -- Use pressed
				look()
				assert(not h.UI.isOpen("Supplies"), "shampooFirst: Supplies stays open after Use")
				-- drawn: the tab as it stands between the two
				bought()
				set("shampoo1", false, 32, 10, false, false)
				look()
			end,
		},
		{
			"ShampooFirstQuick",
			function()
				bought()
				set("shampooBuy", true, 2, 10, true, false) -- Use pressed before the pay
				look()
				assert(
					not h.UI.isOpen("Supplies"),
					"shampooFirst: Supplies stays open after a quick Use"
				)
				set("shampoo1", false, 32, 10, true, false)
				look()
				assert(not h.UI.isOpen("Supplies"), "shampooFirst: Supplies came back after Use")
				assert(
					GuideArrow.pointed() == nil,
					"shampooFirst: an arrow stays on the menu after Use"
				)
			end,
		},
		{
			"ShampooFirstShut",
			function()
				bought()
				h.UI.closeAll()
				set("shampoo1", false, 32, 10, false, false)
				look()
				arrowOn("Build", "with the menu closed before Use")
				Guide.go("shampoo1")
				look()
				assert(h.UI.isOpen("Supplies"), "shampooFirst: Go does not lead back to Use")
				arrowOn("Use", "after Go")
				h.UI.closeAll()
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
		FloorTrail.hide()
		h.UI.setGuide(nil)
	end,
}
