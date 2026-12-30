--!nocheck
-- QuestLead (issue 5112, switch questLead): Main Quests 3 to 5 lead by themselves, played by GuideController's own look
-- and never with a Go. Each scene fails on a miss.
--   QuestLeadShampoo  arrow on the HUD's Build, on the Supplies tab, on Buy, then on Use; gone once the quest is done.
--                     None with a cat in the arms, none with the switch off, and no window opens by itself
--   QuestLeadTub      no arrow while the Second Tub costs more than the player has, then Build, then its row
--   QuestLeadDaily    arrow on the HUD's way to the daily gift, then on Claim of today's card
-- (switch questLeadLate, issue 5167) Quests 6 to 10 too:
--   QuestLeadCrate    none with no crate held, then the HUD's Pets, then the crate's own button in Pets
--   QuestLeadPet      none with no pet to give, then the HUD's Pets, then a pet to tap for Jo's slot
--   QuestLeadMarket   the floor arrow to the Market with no Go: none with the switch off, with a cat in the arms or on
--                     another quest; it stays past Go's own 120 seconds and gives way to FREE in the open Market
--   QuestLeadSpa      none while Spa Level 2 costs more than the player has, then Build, then its row
--   QuestLeadHotel    the same for the Cat Hotel
--   QuestLeadRing     (arrowRing, issue 5303) tips off, or a guide that is no quest: the arrow stands well beside Build, or
--                     there is none and Build has the ring, with no dim
-- On the HUD the arrow is near its full size, off every other button and off the button itself (with no such place it stays
-- away), and the button is lit as
-- Helpers is on "Hire Jo" (UI/HireSpot): with the dim until its window was opened, then with the ring alone.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local CarryRules = h.UIShim.require(SHARED .. "CarryRules")
local FloorTrail = h.UIShim.require(CLIENT .. "Spa.FloorTrail")
local ArrowRoom = h.UIShim.require(CLIENT .. "UI.ArrowRoom")
local HireSpot = h.UIShim.require(CLIENT .. "UI.HireSpot")
local Hints = h.UIShim.require(CLIENT .. "UI.Hints")
local Kit = h.UIShim.require(CLIENT .. "UI.Kit")
local Spot = h.UIShim.require(CLIENT .. "Controllers.HireSpotController")
local Bubbles = h.UIShim.require(CLIENT .. "Controllers.BubbleController")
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
	"arrowClear",
	"hintsToggle",
	"hireSpot",
	"questLead",
	"calmCards",
	"leadCalm",
}
-- the scenes of quests 6 to 10 alone: Pets with a button of its own takes the room at Build's corner on a phone
local LATE = {
	"questLeadLate",
	"petsLeft",
	"hudDeclutter",
	"noOldCrateArrow",
	"crateMenu",
	"crateGoal",
	"crateWindow",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"crateOpenNow",
	"shelfPages",
	"tutorialTrail",
	"trailLine",
	"goalArrow",
	"goalSlim",
	"goGone",
	"goTub",
	"townStall",
	"stallStock",
	"stallTrim",
	"marketRoom",
	"marketFree",
	"marketLead",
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
	h.UI.hideBubble()
	Hints.set(true)
	GuideArrow.point(nil)
	FloorTrail.hide()
	h.UI.setCoins(COINS)
	player:SetAttribute(Wallet.ATTRIBUTE, COINS)
end

local function startLate()
	start()
	for _, name in LATE do
		h.flag(name, true)
	end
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

-- the HUD's arrow is near its full size, on no button and no words, or not drawn
local function stands(button, what)
	local gui = player.PlayerGui:FindFirstChild("CleanACat_GuideArrow")
	local arrow = gui and gui.Arrow
	if arrow == nil or not arrow.Visible then
		return
	end
	local full = 64 * Kit.screenScale()
	local size = arrow.AbsoluteSize.X
	check(size >= full * 0.74, `{what}: the arrow is {size} px, its full size is {full}`)
	local middle = arrow.AbsolutePosition + arrow.AbsoluteSize / 2
	local half = Vector2.one * size * 0.33 -- the arrow's own body, whichever way it is turned
	local zones, own = ArrowRoom.around(button)
	table.insert(zones, own)
	for _, picture in ArrowRoom.pictures() do -- the coin beside the coin count (leadCalm)
		table.insert(zones, picture)
	end
	for _, zone in zones do
		local wide = math.min(middle.X + half.X, zone.max.X)
			- math.max(middle.X - half.X, zone.min.X)
		local tall = math.min(middle.Y + half.Y, zone.max.Y)
			- math.max(middle.Y - half.Y, zone.min.Y)
		check(wide <= 1 or tall <= 1, `{what}: the arrow lies on a button or on words`)
	end
end

local function look()
	Guide.check()
	Spot.check()
	for tenth = 1, 7 do -- also before the light comes
		h.UIShim.advance(0.1)
		local button = GuideArrow.pointed()
		if button and not h.UI.anyWindowOpen() then
			stands(button, `{tenth} tenths of a second in`)
		end
	end
	Guide.check()
	Spot.check()
	h.UIShim.advance(0.4)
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

-- the HUD's `button` is lit, and the arrow stands well
local function clearly(button, dimmed, what)
	check(HireSpot.isShown(), `{what}: the button is not lit`)
	local dark = HireSpot.dark() < 1
	check(dark == dimmed, `{what}: the screen is {if dark then "" else "not "}dimmed`)
	stands(button, what)
end

local function onHud(window, what, dimmed)
	local button = h.UI.sideButton(window)
	check(button and button.Visible, `no {window} button on the HUD`)
	local arrow = lit()
	check(arrow == button, `{what}: the arrow is on {arrow and arrow.Name}, not on {window}`)
	check(not h.UI.anyWindowOpen(), `{what}: a window opened by itself`)
	clearly(button, dimmed ~= false, what)
end

local function inWindow(window, name)
	local arrow = lit()
	check(
		arrow and arrow.Name == name,
		`in {window} the arrow is on {arrow and arrow.Name}, not on {name}`
	)
	check(arrow:IsDescendantOf(h.UI.windowFrame(window)), `the arrow is outside {window}`)
end

local function money(coins)
	COINS = coins
	h.UI.setCoins(COINS)
	player:SetAttribute(Wallet.ATTRIBUTE, COINS)
end

-- a build quest: no arrow while it costs too much, then the HUD's Build, then its own row
local function build(id, row, built)
	startLate()
	money(1)
	rows(built)
	arrive(id)
	local Build = h.UIShim.require(CLIENT .. "UI.BuildWindow")
	if Build.rowShort("build", row) then -- dev may hold spaTiersFree on, where the level costs nothing
		check(lit() == nil, `{id}: an arrow at a build the player cannot pay for`)
	end
	money(5000)
	rows(built)
	onHud("Build", id)
	h.UI.open("Build")
	local arrow = lit()
	check(arrow and arrow == Build.buttonFor("build", row), `{id}: the arrow is not on its row`)
	h.UI.closeAll()
	look()
	h.flag("questLeadLate", false)
	arrive(id)
	if not LiveFlags.isOn("questLeadLate") then -- dev's switch state holds it on
		check(lit() == nil, `{id}: it leads with the switch off`)
	end
	h.flag("questLeadLate", true)
	arrive(id)
	onHud("Build", `{id} drawn`)
	money(900)
end

local Pets = h.UIShim.require(CLIENT .. "UI.PetsWindow")
local given = nil -- the slot the last tapped pet went to
local heard = false
-- the arrow in Pets is on a pet, and a tap on it gives that pet to `slot`
local function gives(slot, what)
	if not heard then
		heard = true
		Pets.onPlace(function(_, to)
			given = to
		end)
	end
	inWindow("Pets", "Tap")
	given = nil
	h.UIShim.fire(h.UIShim.eventOf(GuideArrow.pointed(), "Activated"))
	h.UIShim.advance(0.1)
	check(given == slot, `{what}: the pet the arrow is on goes to {given}, not to {slot}`)
end

local made = {} -- the Market's stand in the Workspace
local function stand()
	local parent = workspace
	for _, name in { "SpaLayout.PLOTS_FOLDER", "SpaLayout.RING_NAME", "TownPropRules.FOLDER" } do
		local part = string.split(name, ".")
		local folderName = h.UIShim.require(SHARED .. part[1])[part[2]]
		local found = parent:FindFirstChild(folderName)
		if found == nil then
			found = Instance.new("Folder")
			found.Name = folderName
			found.Parent = parent
			table.insert(made, found)
		end
		parent = found
	end
	local name = h.UIShim.require(SHARED .. "TownPropRules").NAME_PREFIX .. "Stall"
	if parent:FindFirstChild(name) == nil then
		local model = Instance.new("Model")
		model.Name = name
		local part = Instance.new("Part")
		part.Position = Vector3.new(60, 1, 60)
		part.Parent = model
		model.PrimaryPart = part
		model.Parent = parent
		table.insert(made, model)
	end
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
				check(Bubbles.waitsForLead("build"), "a guide card may open over the lit Build")
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				check(lit() == nil, "an arrow on the HUD with a cat in the arms")
				check(not HireSpot.isShown(), "a lit button with a cat in the arms")
				check(not Bubbles.waitsForLead("build"), "the cards wait with no quest leading")
				player:SetAttribute(CarryRules.ATTRIBUTE, nil)
				onHud("Build", "the cat put down")
				h.UI.open("Build")
				local tab = lit()
				local Tabs = h.UIShim.require(CLIENT .. "UI.WindowTabs")
				check(
					tab and tab == Tabs.button("Supplies"),
					"in Build the arrow is not on the Supplies tab"
				)
				check(not HireSpot.isShown(), "the light stayed with a window open")
				h.UI.closeAll()
				onHud("Build", "Build closed again", false)
				h.UI.open("Supplies")
				inWindow("Supplies", "Buy")
				supplies(10)
				inWindow("Supplies", "Use")
				player:SetAttribute(GuideRules.READY_ATTRIBUTE, true)
				check(lit() == nil, "the arrow stayed after the quest was done")
				check(not Bubbles.waitsForLead("build"), "the cards wait after the quest was done")
				h.UI.closeAll()
				supplies(0)
				arrive("shampooUse")
				-- a new player has no Quests button yet, so the arrow has room at Build's corner
				local quests = h.UI.sideButton("Quests")
				if quests then
					quests.Visible = false
				end
				arrive("shampooUse")
				onHud("Build", "drawn")
				check(
					player.PlayerGui.CleanACat_GuideArrow.Arrow.Visible,
					"no arrow at Build for a new player"
				)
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
				check(
					lit() == Build.buttonFor("build", "SecondTub"),
					"the arrow is not on the tub's row"
				)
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
				clearly(arrow, true, "Claim a Daily gift")
				h.UI.open("Checkin")
				inWindow("Checkin", "Claim")
				h.UI.closeAll()
				arrive("shampooUse")
				look()
				arrive("checkin")
				clearly(lit(), true, "drawn")
			end,
		},
		{
			"QuestLeadRing",
			function()
				start()
				h.flag("arrowRing", true)
				supplies(0)
				rows({})
				-- the arrow is seen beside Build, or its ring is
				local function shown(what)
					local button = h.UI.sideButton("Build")
					check(lit() == button, `{what}: the arrow is not on Build`)
					stands(button, what)
					local arrow = player.PlayerGui.CleanACat_GuideArrow.Arrow
					check(
						arrow.Visible ~= HireSpot.isShown(),
						`{what}: not one of the arrow and the ring`
					)
					check(HireSpot.dark() == 1, `{what}: the screen is dimmed`)
				end
				local quests = h.UI.sideButton("Quests")
				for _, there in { false, true } do
					if quests then
						quests.Visible = there
					end
					Hints.set(false)
					arrive("shampooUse")
					shown(`tips off, Quests {there}`)
					player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
					look()
					check(not HireSpot.isShown(), "a ring with a cat in the arms")
					player:SetAttribute(CarryRules.ATTRIBUTE, nil)
					Hints.set(true)
					arrive("visitStall")
					GuideArrow.point(h.UI.sideButton("Build"), "bubble", {
						can = function()
							return true
						end,
						done = function()
							return false
						end,
					})
					shown(`a card's arrow, Quests {there}`)
					GuideArrow.clear("bubble")
					look()
					check(not HireSpot.isShown(), "the ring stayed after the arrow went")
				end
				Hints.set(false)
				arrive("shampooUse")
				shown("drawn")
				Hints.set(true)
			end,
		},
		{
			"QuestLeadCrate",
			function()
				startLate()
				player:SetAttribute("Crates_gift", nil)
				h.UI.setPetCrates(nil, 0)
				arrive("crate1")
				check(lit() == nil, "an arrow with no crate held")
				player:SetAttribute("Crates_gift", 1)
				h.UI.setPetCrates("gift", 1)
				onHud("Pets", "Open a crate")
				h.UI.open("Pets")
				inWindow("Pets", "LookInside")
				h.UI.closeAll()
				arrive("shampooUse")
				look()
				arrive("crate1")
				onHud("Pets", "Open a crate drawn")
			end,
		},
		{
			"QuestLeadPet",
			function()
				startLate()
				player:SetAttribute("WorkerLevel_Jo", 1)
				h.UI.setPets({}, { Jo = true }, false)
				arrive("petJo")
				check(lit() == nil, "an arrow with no pet to give")
				h.UI.setPets({ { id = 4, kind = "Ooze", star = 1 } }, { Jo = true }, false)
				onHud("Pets", "Give Jo a pet")
				h.UI.open("Pets")
				gives("Jo1", "opened from the HUD")
				-- the way a player gets here: out of the Crates window, and Pets comes back by itself
				h.UI.open("CrateShelf")
				look()
				h.UI.close("CrateShelf")
				h.UI.open("Pets")
				gives("Jo1", "back from the crates")
				-- the player picks their own slot: the arrow is on Jo's box, and after a tap there on the pet again
				local own = Pets.slotSpot("player")
				h.UIShim.fire(h.UIShim.eventOf(own, "Activated"))
				local box = lit()
				check(
					box and box == Pets.slotSpot("Jo1"),
					"with You picked the arrow is not on Jo's box"
				)
				h.UIShim.fire(h.UIShim.eventOf(box, "Activated"))
				gives("Jo1", "Jo picked by hand")
				h.UI.closeAll()
				arrive("shampooUse")
				look()
				arrive("petJo")
				onHud("Pets", "Give Jo a pet drawn")
			end,
		},
		{
			"QuestLeadMarket",
			function()
				startLate()
				stand()
				h.flag("questLeadLate", false)
				arrive("visitStall")
				look()
				if not LiveFlags.isOn("questLeadLate") then
					check(
						FloorTrail.target() == nil,
						"the floor arrow is there with the switch off"
					)
				end
				h.flag("questLeadLate", true)
				look()
				local spot = FloorTrail.target()
				check(spot ~= nil, "no floor arrow to the Market")
				check(not h.UI.anyWindowOpen(), "the Market opened by itself")
				h.UIShim.advance(130)
				look()
				check(
					FloorTrail.target() == spot,
					"the floor arrow went before the player was there"
				)
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				look()
				check(FloorTrail.target() == nil, "the floor arrow stays with a cat in the arms")
				player:SetAttribute(CarryRules.ATTRIBUTE, nil)
				look()
				check(FloorTrail.target() == spot, "the floor arrow does not come back")
				h.UI.open("Stall")
				look()
				check(FloorTrail.target() == nil, "the floor arrow stays with the Market open")
				h.UI.closeAll()
				look()
				check(
					FloorTrail.target() == spot,
					"the floor arrow does not come back from the Market"
				)
				player:SetAttribute(GuideRules.READY_ATTRIBUTE, true)
				look()
				check(FloorTrail.target() == nil, "the floor arrow stays once the gift is taken")
				arrive("petJo")
				look()
				check(FloorTrail.target() == nil, "a floor arrow on another quest")
				arrive("visitStall")
				look()
			end,
		},
		{
			"QuestLeadSpa",
			function()
				build("spaTier2", "SpaTier2", { SecondTub = true })
			end,
		},
		{
			"QuestLeadHotel",
			function()
				build("hotel", "CatHotel", { SecondTub = true, SpaTier2 = true })
			end,
		},
	},
	close = function()
		for _, name in NAMES do
			player:SetAttribute(name, before[name])
		end
		Guide.refresh()
		look()
		for index = #made, 1, -1 do
			made[index]:Destroy()
		end
		table.clear(made)
		h.UI.setPetCrates(nil, 0)
		HireSpot.hide()
		GuideArrow.point(nil)
		FloorTrail.hide()
		h.UI.setCheckin(nil, 0, true)
		h.UI.closeAll()
		h.UIShim.require(CLIENT .. "UI.Window").forget()
	end,
}
