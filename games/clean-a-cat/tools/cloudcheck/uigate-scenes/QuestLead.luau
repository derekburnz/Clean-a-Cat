--!nocheck
-- QuestLead (issue 5112, switch questLead): Main Quests 3 to 5 lead by themselves, played by GuideController's own look
-- and never with a Go. Each scene fails on a miss.
--   QuestLeadShampoo  arrow on the HUD's Build, on the Supplies tab, on Buy, then on Use; gone once the quest is done.
--                     None with a cat in the arms, none with the switch off, and no window opens by itself
--   QuestLeadTub      no arrow while the Second Tub costs more than the player has, then Build, then its row
--   QuestLeadDaily    arrow on the HUD's way to the daily gift, then on Claim of today's card
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local CarryRules = h.UIShim.require(SHARED .. "CarryRules")
local FloorTrail = h.UIShim.require(CLIENT .. "Spa.FloorTrail")
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local BuildViewRules = h.UIShim.require(SHARED .. "BuildViewRules")
local CheckinRules = h.UIShim.require(SHARED .. "CheckinRules")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local SupplyRules = h.UIShim.require(SHARED .. "SupplyRules")
local Wallet = h.UIShim.require(SHARED .. "Wallet")
local player = game:GetService("Players").LocalPlayer

local COINS = 900
local NAMES = {
	GuideRules.AT_ATTRIBUTE,
	GuideRules.COUNT_ATTRIBUTE,
	GuideRules.READY_ATTRIBUTE,
	SupplyRules.ATTRIBUTE,
	SupplyRules.READY_ATTRIBUTE,
	SupplyRules.FIRST_ATTRIBUTE,
	CheckinRules.READY_ATTRIBUTE,
	Wallet.ATTRIBUTE,
	"WorkerLevel_Jo",
	"Crates_gift",
	CarryRules.ATTRIBUTE,
}
local before = {}
for _, name in NAMES do
	before[name] = player:GetAttribute(name)
end

local FLAGS = {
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
	"goalCardFill",
	"mainQuest",
	"goalPath",
	"goalVariety",
	"goArrow",
	"goAfford",
	"arrowGate",
	"menuOnly",
	"workers",
	"helpersWindow",
	"spaSupplies",
	"supplyRow",
	"supplyShop",
	"supplyStack",
	"shampooGoal",
	"shampooFirst",
	"buildWindow",
	"buildTabs",
	"builds",
	"buildInstant",
	"tubBuilds",
	"dirtLevels",
	"catHotel",
	"expansionDoor",
	"buildLines",
	"spaTiers",
	"spaEarly",
	"hotelEarly",
	"checkinCard",
	"checkinShow",
	"checkinBest",
	"checkinToday",
	"checkinNoSkip",
	"checkinBig",
	"checkinTap",
	"pets",
	"petsWindow",
	"questTen",
	"tabArrow",
	"shopOnly", -- Supplies is a tab of Build
	"arrowHold",
	"questLead",
}

local function check(ok, what)
	if not ok then
		error(`questLead: {what}`, 0)
	end
end

local function start()
	h.allButtons(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.closeAll()
	GuideArrow.point(nil)
	FloorTrail.hide()
	h.UI.setCoins(COINS)
	player:SetAttribute(Wallet.ATTRIBUTE, COINS)
end

-- the quest `id` is the current one, not done
local function on(id)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
	player:SetAttribute(GuideRules.COUNT_ATTRIBUTE, 0)
	for index, step in GuideRules.TEN do
		if step.id == id then
			player:SetAttribute(GuideRules.AT_ATTRIBUTE, GuideRules.TEN_BASE + index)
			Guide.refresh()
			return
		end
	end
	check(false, `no quest {id}`)
end

local function look()
	Guide.check()
	h.UIShim.advance(0.4)
	Guide.check()
end

local function supplies(held)
	player:SetAttribute(
		SupplyRules.ATTRIBUTE,
		if held > 0 then `{SupplyRules.SHAMPOO}:{held}` else ""
	)
	player:SetAttribute(SupplyRules.READY_ATTRIBUTE, nil)
	player:SetAttribute(SupplyRules.FIRST_ATTRIBUTE, if held > 0 then nil else true)
	h.UI.setSupplies(
		{ [SupplyRules.SHAMPOO] = held },
		{},
		{},
		COINS,
		if held > 0 then nil else SupplyRules.firstPrice(COINS)
	)
end

-- the Build window's rows for a spa with these builds
local function rows(built)
	h.UI.setBuild(
		BuildViewRules.markShort(
			BuildViewRules.builds({}, built, 1000, LiveFlags.isOn, 1, {}),
			COINS
		),
		{}
	)
end

local function daily()
	player:SetAttribute(CheckinRules.READY_ATTRIBUTE, 1)
	h.UI.setCheckin(1, 0, true)
end


local function lit()
	look()
	return GuideArrow.pointed()
end

-- a fresh look at quest `id`, nothing open and nothing pointed at yet
local function arrive(id)
	h.UI.closeAll()
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
	look()
	GuideArrow.point(nil)
	h.UIShim.advance(0.3)
	on(id)
end

local function onHud(window, what)
	local button = h.UI.sideButton(window)
	check(button and button.Visible, `no {window} button on the HUD`)
	local arrow = lit()
	check(arrow == button, `{what}: the arrow is on {arrow and arrow.Name}, not on {window}`)
	check(not h.UI.anyWindowOpen(), `{what}: a window opened by itself`)
end

local function inWindow(window, name)
	local arrow = lit()
	check(arrow and arrow.Name == name, `in {window} the arrow is on {arrow and arrow.Name}, not on {name}`)
	check(arrow:IsDescendantOf(h.UI.windowFrame(window)), `the arrow is outside {window}`)
end

return {
	scenes = {
		{
			"QuestLeadShampoo",
			function()
				start()
				h.flag("questLead", false)
				supplies(0)
				rows({})
				arrive("shampooUse")
				if not LiveFlags.isOn("questLead") then -- dev's switch state holds it on
					check(lit() == nil, "it leads with the switch off")
				end
				h.flag("questLead", true)
				onHud("Build", "Use Bubble Shampoo")
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				check(lit() == nil, "an arrow on the HUD with a cat in the arms")
				player:SetAttribute(CarryRules.ATTRIBUTE, nil)
				onHud("Build", "the cat put down")
				h.UI.open("Build")
				local tab = lit()
				local Tabs = h.UIShim.require(CLIENT .. "UI.WindowTabs")
				check(tab and tab == Tabs.button("Supplies"), "in Build the arrow is not on the Supplies tab")
				h.UI.open("Supplies")
				inWindow("Supplies", "Buy")
				supplies(10)
				inWindow("Supplies", "Use")
				player:SetAttribute(GuideRules.READY_ATTRIBUTE, true)
				check(lit() == nil, "the arrow stayed after the quest was done")
				h.UI.closeAll()
				supplies(0)
				arrive("shampooUse")
				onHud("Build", "drawn")
			end,
		},
		{
			"QuestLeadTub",
			function()
				start()
				COINS = 1
				h.UI.setCoins(COINS)
				player:SetAttribute(Wallet.ATTRIBUTE, COINS)
				rows({})
				arrive("secondTub")
				check(lit() == nil, "an arrow at a tub the player cannot pay for")
				COINS = 900
				h.UI.setCoins(COINS)
				player:SetAttribute(Wallet.ATTRIBUTE, COINS)
				rows({})
				onHud("Build", "Build a Second Tub")
				h.UI.open("Build")
				local Build = h.UIShim.require(CLIENT .. "UI.BuildWindow")
				check(lit() == Build.buttonFor("build", "SecondTub"), "the arrow is not on the tub's row")
			end,
		},
		{
			"QuestLeadDaily",
			function()
				start()
				player:SetAttribute(CheckinRules.READY_ATTRIBUTE, nil)
				arrive("checkin")
				check(lit() == nil, "an arrow with no daily gift to claim")
				daily()
				local arrow = lit()
				check(arrow, "no arrow on the way to the daily gift")
				check(not h.UI.anyWindowOpen(), "the daily gift opened by itself")
				h.UI.open("Checkin")
				inWindow("Checkin", "Claim")
				h.UI.closeAll()
				look()
			end,
		},
	},
	close = function()
		for _, name in NAMES do
			player:SetAttribute(name, before[name])
		end
		Guide.refresh()
		look()
		GuideArrow.point(nil)
		FloorTrail.hide()
		h.UI.setCheckin(nil, 0, true)
		h.UI.closeAll()
		h.UIShim.require(CLIENT .. "UI.Window").forget()
	end,
}
