--!nocheck
-- FirstWalls (issue 5200, switch firstWalls): the arrow from a new player's wallpaper crate to the wallpaper on, played by
-- FirstWallController's own look with GuideController's beside it, on "Give Jo a pet". Each scene fails on a miss.
--   FirstWallsHud    the HUD's Pets; none with a cat in the arms, with hints off or once its time is up
--   FirstWallsPets   in Pets, its crates row
--   FirstWallsShelf  the Cosmetic Crate's card holds the four wallpapers, the arrow on its Open
--   FirstWallsPop    the roll lands on one, and the arrow is on Equip now over the pop up
--   FirstWallsHud2   the pop up shut without it: the HUD's Upgrade
--   FirstWallsTab    in Upgrades, the Spa decor tab
--   FirstWallsTile   in Spa decor the wallpaper's tile, or Walls first from another tab
--   FirstWallsDone   it is on: every window shut, the arrow gone, one line says where more looks are
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local Arrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local EquipNow = h.UIShim.require(CLIENT .. "UI.EquipNow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local Hints = h.UIShim.require(CLIENT .. "UI.Hints")
local Looks = h.UIShim.require(CLIENT .. "UI.CosmeticsWindow")
local Shelf = h.UIShim.require(CLIENT .. "Controllers.CrateShelfController")
local Tabs = h.UIShim.require(CLIENT .. "UI.WindowTabs")
local Walls = h.UIShim.require(CLIENT .. "Controllers.FirstWallController")
local CarryRules = h.UIShim.require(SHARED .. "CarryRules")
local CrateRules = h.UIShim.require(SHARED .. "CrateRules")
local First = h.UIShim.require(SHARED .. "FirstWallRules")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local PassWearRules = h.UIShim.require(SHARED .. "PassWearRules")
local PatternLookRules = h.UIShim.require(SHARED .. "PatternLookRules")
local Rules = h.UIShim.require(SHARED .. "CosmeticCrateRules")
local View = h.UIShim.require(SHARED .. "CosmeticsViewRules")
local player = game:GetService("Players").LocalPlayer

local WALL = "Hearts"
local NAMES = {
	GuideRules.AT_ATTRIBUTE,
	GuideRules.COUNT_ATTRIBUTE,
	GuideRules.READY_ATTRIBUTE,
	CarryRules.ATTRIBUTE,
	PatternLookRules.SIGN_ATTRIBUTE,
	Rules.ATTRIBUTE,
	Rules.OWNED_ATTRIBUTE,
	Rules.LUCK_ATTRIBUTE,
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
	"mainQuest",
	"goalPath",
	"goArrow",
	"arrowGate",
	"menuOnly",
	"workers",
	"buildWindow",
	"buildTabs",
	"builds",
	"pets",
	"petsWindow",
	"questTen",
	"tabArrow",
	"arrowClear",
	"hintsToggle",
	"questLead",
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
	"cratePics",
	"shelfPages",
	"petRoll",
	"crateFlow",
	"rewardPop",
	"popsWait", -- it stays until it is tapped
	"equipNow",
	"cosmeticsMenu",
	"looksClear",
	"looksEasy",
	"looksSwap",
	"spaDecorTab",
	"decorOwned",
	"windowFit",
	"phoneFill",
	"textSizeFit",
	"edgeRoom",
	First.FLAG,
}

local function check(ok, what)
	if not ok then
		error(`firstWalls: {what}`, 0)
	end
end

local function gui(name)
	return player:FindFirstChildOfClass("PlayerGui"):FindFirstChild(name, true)
end

local function owned(themes)
	local wear = PassWearRules.cleanState({ owned = { outfit = {}, theme = themes }, wear = {} })
	local tiles = {}
	for _, tab in View.tabsNow(false) do
		tiles[tab.kind] = View.tabTiles(tab, wear, false, nil, true)
	end
	h.UI.setCosmetics({ top = View.top(false, 0, wear), tiles = tiles })
	EquipNow.seen(wear)
end

-- One look of both guides, as in play: whichever looks first, the arrow is on the same thing.
local function lit()
	for _ = 1, 3 do
		Guide.check()
		Walls.check(0.2)
		h.UIShim.advance(0.2)
	end
	return Arrow.pointed()
end

local function on(what, button, want)
	check(want, `{what}: nothing to point at`)
	check(button == want, `{what}: the arrow is on {button and button.Name}, not on {want.Name}`)
end

local function start()
	for _, list in { First.NEEDS, FLAGS } do
		for _, name in list do
			h.flag(name, true)
		end
	end
	h.allButtons(true)
	h.hud(true)
	h.UI.closeAll()
	h.UI.closePop()
	h.UI.hideBubble()
	Hints.set(true)
	Arrow.point(nil)
	h.UI.setCoins(300)
	EquipNow.seen(nil)
	owned({})
	for _, kind in CrateRules.KINDS do
		player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, 0)
	end
	for _, name in NAMES do
		player:SetAttribute(name, nil)
	end
	-- the crate in hand on "Give Jo a pet"
	player:SetAttribute(Rules.OWNED_ATTRIBUTE, First.MARK)
	player:SetAttribute(Rules.ATTRIBUTE, 1)
	h.UI.setPetCrates(Rules.KIND, 1)
	Shelf.setPets({ { id = 1, kind = "Clover", star = 1 } })
	for index, step in GuideRules.TEN do
		if step.id == "petJo" then
			player:SetAttribute(GuideRules.AT_ATTRIBUTE, GuideRules.TEN_BASE + index)
		end
	end
	Guide.refresh()
	h.flag(First.FLAG, false)
	Walls.check(0) -- as in a fresh join
	h.flag(First.FLAG, true)
	Walls.won(WALL)
	player:SetAttribute(PatternLookRules.SIGN_ATTRIBUTE, WALL)
	Walls.check(0)
	player:SetAttribute(PatternLookRules.SIGN_ATTRIBUTE, nil)
	h.UIShim.advance(6)
	h.UI.closePop()
end

-- the wallpaper won and its pop up shut
local function missed()
	start()
	player:SetAttribute(Rules.ATTRIBUTE, 0)
	player:SetAttribute(Rules.OWNED_ATTRIBUTE, "")
	owned({ WALL })
	EquipNow.seen(nil)
	Walls.won(WALL)
	check(lit() == nil or Arrow.pointed().Name ~= "Build", "it looks for another way at once")
	h.UIShim.advance(First.CALM)
end

return {
	scenes = {
		{
			"FirstWallsHud",
			function()
				start()
				on("the HUD", lit(), h.UI.sideButton("Pets"))
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				check(lit() == nil, "an arrow with a cat in the arms")
				player:SetAttribute(CarryRules.ATTRIBUTE, nil)
				Hints.set(false)
				check(lit() == nil, "an arrow with hints off")
				Hints.set(true)
				on("the HUD again", lit(), h.UI.sideButton("Pets"))
			end,
		},
		{
			"FirstWallsPets",
			function()
				start()
				h.UI.open("Pets")
				h.UIShim.advance(0.6)
				local found = lit()
				check(
					found and found.Name == "LookInside",
					`in Pets it is on {found and found.Name}`
				)
			end,
		},
		{
			"FirstWallsShelf",
			function()
				start()
				Shelf.show()
				h.UIShim.advance(1)
				local card = gui(`Card_{Rules.KIND}`)
				check(card, "no Cosmetic Crate card")
				local n = 0
				for _, piece in card:GetDescendants() do
					n += if string.sub(piece.Name, 1, 5) == "Look_" then 1 else 0
				end
				check(n == #First.WALLS, `{n} looks on the card, not four`)
				check(card:FindFirstChild("Luck", true) == nil, "a luck line")
				local found = lit()
				if found and found.Name ~= "Open" then -- the card is on the next page: its side arrow first
					h.UIShim.fire(h.UIShim.eventOf(found, "Activated"))
					h.UIShim.advance(1)
					found = lit()
				end
				on("the shelf", found, card:FindFirstChild("Open", true))
			end,
		},
		{
			"FirstWallsPop",
			function()
				start()
				Shelf.show()
				h.UIShim.advance(1)
				player:SetAttribute(Rules.ATTRIBUTE, 0)
				player:SetAttribute(Rules.OWNED_ATTRIBUTE, "")
				Walls.won(WALL)
				Shelf.cosmeticOpened(WALL, First.MARK)
				local early = lit()
				check(early == nil or early.Name ~= "Build", "the arrow gives the roll away")
				for _ = 1, 200 do
					if h.UI.popShown() then
						break
					end
					h.UIShim.advance(0.05)
				end
				check(h.UI.popShown(), "no prize pop up")
				owned({ WALL })
				h.UIShim.advance(1.2)
				on("the pop up", lit(), gui("RewardPopLayer"):FindFirstChild("EquipNow", true))
				local layer = gui("CleanACat_GuideArrow")
				check(
					layer.DisplayOrder > gui("RewardPopLayer").DisplayOrder,
					"the arrow is under the pop up"
				)
				check(layer.Arrow.Visible, "the arrow has no place beside Equip now")
			end,
		},
		{
			"FirstWallsHud2",
			function()
				missed()
				on("the HUD", lit(), h.UI.sideButton("Build"))
			end,
		},
		{
			"FirstWallsTab",
			function()
				missed()
				h.UI.open("Build")
				h.UIShim.advance(0.6)
				local tab = Tabs.button(View.SPA_WINDOW)
				if tab or LiveFlags.isOn("hudQuick") then
					on("Upgrades", lit(), tab)
				end
			end,
		},
		{
			"FirstWallsTile",
			function()
				missed()
				h.UI.open(View.SPA_WINDOW)
				h.UIShim.advance(0.6)
				local layer = h.UI.windowFrame(View.SPA_WINDOW)
				Looks.showTab(View.DECOR_PREFIX .. View.SHOP_GROUP.key)
				h.UIShim.advance(0.6)
				on(
					"the Shop tab",
					lit(),
					layer:FindFirstChild(`Tab_{View.DECOR_PREFIX}walls`, true)
				)
				Looks.showTab(`{View.DECOR_PREFIX}walls`)
				h.UIShim.advance(0.6)
				on("Walls", lit(), layer:FindFirstChild(`Item_{WALL}`, true))
			end,
		},
		{
			"FirstWallsDone",
			function()
				missed()
				h.UI.open(View.SPA_WINDOW)
				h.UIShim.advance(0.6)
				lit()
				player:SetAttribute(PatternLookRules.SIGN_ATTRIBUTE, WALL)
				Walls.check(0.2)
				check(not h.UI.anyWindowOpen(), "a window stays open over the walls")
				local found = Arrow.pointed()
				check(found == nil or found.Name ~= `Item_{WALL}`, "the arrow stays")
				h.UIShim.advance(0.5)
			end,
		},
	},
	close = function()
		h.flag(First.FLAG, false)
		Walls.check(0)
		h.UIShim.advance(6)
		h.UI.closePop()
		h.UI.closeAll()
		for _, name in NAMES do
			player:SetAttribute(name, before[name])
		end
		for _, kind in CrateRules.KINDS do
			player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, nil)
		end
		h.UI.setPetCrates(nil, 0)
		EquipNow.seen(nil)
		Guide.refresh()
		Arrow.point(nil)
		h.UIShim.require(CLIENT .. "UI.Window").forget()
	end,
}
