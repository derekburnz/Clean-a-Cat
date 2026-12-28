--!nocheck
-- QuestTen (issue 4759, switch questTen): the ten step Main Quest with GuideController's own Go. Each scene fails on a
-- miss.
--   QuestTenGo     Go on each quest that has a window opens that window with the arrow on its button; drawn: Hire Jo
--   QuestTenDaily  "Claim a Daily gift": the Daily page with the arrow on Claim of today's card
--   QuestTenEnd    each of the ten has its card, quest 1 to 10 of 10; past the last one the card is gone
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local FloorTrail = h.UIShim.require(CLIENT .. "Spa.FloorTrail")
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local BuildViewRules = h.UIShim.require(SHARED .. "BuildViewRules")
local CheckinRules = h.UIShim.require(SHARED .. "CheckinRules")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local GuideViewRules = h.UIShim.require(SHARED .. "GuideViewRules")
local HelperViewRules = h.UIShim.require(SHARED .. "HelperViewRules")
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
}

local function check(ok, what)
	if not ok then
		error(`questTen: {what}`, 0)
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

-- What stands in the save when the quest comes up, as the player's screen is told
local READY = {
	hireJo = function()
		player:SetAttribute("WorkerLevel_Jo", nil)
		h.UI.setHelpers(
			HelperViewRules.rows(function()
				return nil
			end, {}, LiveFlags.isOn),
			true,
			true
		)
	end,
	shampooUse = function()
		supplies(0)
	end,
	secondTub = function()
		rows({})
	end,
	checkin = daily,
	petJo = function()
		player:SetAttribute("WorkerLevel_Jo", 1)
		h.UI.setPets({ { id = 4, kind = "Ooze", star = 1 } }, { Jo = true }, true)
	end,
	spaTier2 = function()
		rows({ SecondTub = true })
	end,
	hotel = function()
		rows({ SecondTub = true, SpaTier2 = true })
	end,
}
local WINDOWS = {
	hireJo = { "Helpers", "Hire" },
	shampooUse = { "Supplies", "Buy" },
	secondTub = { "Build" },
	checkin = { "Checkin", "Claim" },
	petJo = { "Pets", "Tap" },
	spaTier2 = { "Build" },
	hotel = { "Build" },
}

local function go(id)
	h.UI.closeAll()
	GuideArrow.point(nil)
	h.UIShim.advance(0.3)
	READY[id]()
	on(id)
	Guide.go(id)
	look()
	local window, button = WINDOWS[id][1], WINDOWS[id][2]
	check(h.UI.isOpen(window), `Go on {id} does not open {window}`)
	local arrow = GuideArrow.pointed()
	check(arrow, `no arrow after Go on {id}`)
	check(
		arrow:IsDescendantOf(h.UI.windowFrame(window)),
		`the arrow of {id} is outside {window}, on {arrow.Name}`
	)
	check(button == nil or arrow.Name == button, `the arrow of {id} is on {arrow.Name}`)
	return arrow
end

return {
	scenes = {
		{
			"QuestTenGo",
			function()
				start()
				for _, step in GuideRules.TEN do
					local where = WINDOWS[step.id]
					if where == nil then
						continue -- a cat, a crate (scene file ShelfPages) or the Market stand
					end
					local arrow = go(step.id)
					if where[1] == "Build" then
						local Build = h.UIShim.require(CLIENT .. "UI.BuildWindow")
						local target = GuideViewRules.target(step.id)
						check(
							target.row == step.build
								and arrow == Build.buttonFor(target.kind, target.row),
							`the arrow of {step.id} is not on its row`
						)
					elseif step.id == "shampooUse" then
						supplies(10) -- bought: the same quest goes on to Use
						look()
						local use = GuideArrow.pointed()
						check(use and use.Name == "Use", "the arrow does not go on to Use")
					end
				end
				go("hireJo")
			end,
		},
		{
			"QuestTenDaily",
			function()
				start()
				go("checkin")
			end,
		},
		{
			"QuestTenEnd",
			function()
				start()
				local tracker = player:FindFirstChildOfClass("PlayerGui")
				tracker = tracker and tracker:FindFirstChild("QuestTracker", true)
				check(tracker, "no quest card on the HUD")
				player:SetAttribute(GuideRules.AT_ATTRIBUTE, GuideRules.TEN_BASE + 11)
				Guide.refresh()
				h.UIShim.advance(0.5)
				check(not tracker.Visible, "a card is left after the last quest")
				for index, step in GuideRules.TEN do
					on(step.id)
					h.UIShim.advance(0.2)
					local head = tracker:FindFirstChild("Header", true)
						or tracker:FindFirstChild("Title", true)
					check(tracker.Visible and head, `no card for {step.id}`)
					check(
						string.sub(head.Text, 1, 10) == "Main Quest",
						`the card of {step.id} says {head.Text}`
					)
					local line = GuideViewRules.line(GuideRules.TEN_BASE + index, 0)
					check(
						line and line.place == index and line.total == 10,
						`{step.id} is not quest {index} of 10`
					)
				end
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
