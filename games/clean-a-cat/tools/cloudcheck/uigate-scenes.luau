--!nocheck
--[[
	uigate-scenes: what the UI gate (uigate.mjs) opens on each screen size. Called with (UIShim) from ui-shim.luau.

	setup() starts the real UI the way Controllers/UIController does. Give it a player chosen to stress the
	layout once the game has state (the longest numbers and names, full lists). Each scene then opens one window
	through the same call the game uses. A new window gets a scene file in uigate-scenes/ (issue 2246, see Scenes.add);
	the gate builds it at every screen size.
	close() puts everything back between scenes.
]]

local UIShim = ...

local Scenes = {}

local UI

-- A switch, as the flags workflow would set it. In dev's switch state (uigate.mjs --devstate, issue 1465) a switch dev
-- has on is pinned and stays on, as it would on a dev server, whatever the scene asks.
local function flag(name, on)
	local storage = game:GetService("ReplicatedStorage")
	if not on and storage:GetAttribute("UIGatePin_" .. name) then
		return
	end
	storage:SetAttribute("LiveFlag_" .. name, on)
end
local function hud(on)
	flag("gameHud", on)
end

-- (helperTabs) The Your tub tab for a save: the Build window's rows drawn as its controller draws them.
local function tubView(built, coins, builds)
	local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local HelperTabRules = UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local function isOn(name)
		return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
	end
	local running = builds or {}
	local rows = BuildViewRules.markShort(BuildViewRules.builds(running, built, 1000, isOn, 2, {}), coins)
	return HelperTabRules.view(rows, built, running, {}, 1000, isOn)
end

-- A Cat Index halfway through: some cats washed, some residents, the rest unseen.
local function indexEntries()
	return {
		Muffin = { washed = true, resident = false },
		Cotton = { washed = true, resident = true },
		Inky = { washed = true, resident = false },
		Tux = { washed = true, resident = true },
		Marble = { washed = false, resident = true },
		LilacCloud = { washed = true, resident = false },
	}
end

-- (indexMilestones) A save with the first `count` cats of the roster washed, and its milestone rows.
local function indexMilestoneEntries(count)
	local CatRules = UIShim.require("ReplicatedStorage.Shared.CatRules")
	local roster = CatRules.roster()
	local entries = {}
	local n = 0
	for _, rarity in { "Common", "Uncommon", "Rare", "Epic", "Legendary" } do
		for _, cat in roster[rarity] or {} do
			if n < count then
				entries[cat] = { washed = true, resident = false }
				n += 1
			end
		end
	end
	return entries
end
local function indexMilestoneRows(entries, claims)
	local CatRules = UIShim.require("ReplicatedStorage.Shared.CatRules")
	local CrateRules = UIShim.require("ReplicatedStorage.Shared.CrateRules")
	local IndexMilestones = UIShim.require("ReplicatedStorage.Shared.IndexMilestones")
	local isOn = function(name)
		return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
	end
	return IndexMilestones.rows(entries, claims, CatRules.roster(), CrateRules.goodName(isOn))
end

-- The recap card (#224, switch recapCard) at its widest: the longest name, every row, five stars and New!.
local function recap(full)
	flag("recapCard", true)
	hud(true)
	UI.setCoins(999999)
	UI.showRecap({
		cat = "Marshmallow",
		rarity = if full then "Legendary" else "Uncommon",
		coins = 80,
		tip = 15,
		bonus = 12,
		stars = if full then 5 else 1,
		isNew = true,
		full = full,
	})
end

-- Every HUD button on, with hudTidy, coins, two friends, three in the line and the starter pack's prices.
local function allButtons(priced: boolean)
	hud(true)
	flag("hudTidy", true)
	UI.setCoins(999999)
	for _, name in
		{
			"catIndexWindow",
			"petsWindow",
			"helpersWindow",
			"workers",
			"checkinCard",
			"quests",
			"passes",
			"settingsCard",
			"starterPack",
			"queueWindow",
			"friendBonus",
			"buildWindow",
			"builds", -- the Build button needs something to list (issue 1235)
		}
	do
		flag(name, true)
	end
	UI.setFriends(2)
	local player = game:GetService("Players").LocalPlayer
	player:SetAttribute("WorkerLevel_Jo", 1)
	player:SetAttribute("QuestsOpen", true)
	player:SetAttribute("StarterEndsAt", 1)
	local StarterViewRules = UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
	local prices: { [string]: number } = if priced
		then { GoldenSponge = 99, SecondPetSlot = 249, DoubleCoins = 199 }
		else { GoldenSponge = 99, DoubleCoins = 199 }
	UI.setStarter(
		StarterViewRules.items(function(key: string): unknown
			return prices[key]
		end),
		199,
		os.time() + 44 * 3600
	)
	UI.setSideNote("Starter", "1d 20h")
	local QueueViewRules = UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
	local cards = QueueViewRules.cards({ "Muffin", "Cotton", "Patches" }, indexEntries(), {})
	UI.setQueue(cards, QueueViewRules.headline(cards, 1), {})
end

function Scenes.setup()
	UI = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI")
	UI.init()
end

-- (hotelPets, issue 2001) The hotel as HotelController shows it with the switch on: the player's best paying spare
-- pet at the desk, a pet ready in room 1 and one asleep in room 2.
-- (storeTabs) the shop's passes, one on the launch sale and one owned, the crate rows and, with `pack`, the Starter Pack.
local function storeTabsState(pack: boolean)
	flag("passes", true)
	flag("launchSale", true)
	flag("storeTabs", true)
	flag("catPass", true)
	local ShopViewRules = UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
	local CrateViewRules = UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
	local prices: { [string]: number } = {
		DoubleCoins = 25,
		SecondBuilder = 149,
		GoldenSponge = 49,
		Lou = 124,
		SecondPetSlot = 124,
	}
	UI.setShop(ShopViewRules.cards(function(key: string): unknown
		return prices[key]
	end, function(key: string): boolean
		return key == "Lou"
	end, function(name: string): boolean
		return name == "passes" or (name == "launchSale" and pack)
	end))
	local crates = CrateViewRules.shopRows("normal", true, function(key: string): unknown
		return if key == "CrateOne" then 49 else 199
	end)
	UI.setStore(crates, if pack then { price = 199, name = "Spa Starter Pack" } else nil, true)
end

local function hotelPetsState()
	local HotelViewRules = UIShim.require("ReplicatedStorage.Shared.HotelViewRules")
	local t = os.time()
	local state = HotelViewRules.clean({
		open = true,
		rooms = 3,
		stays = {
			["1"] = {
				kind = "Angler",
				rarity = "Rare",
				hours = 1,
				minutes = 60,
				endsAt = t - 10,
				pet = 4,
				star = 2,
			},
			["2"] = {
				kind = "Ooze",
				rarity = "Uncommon",
				hours = 0.5,
				minutes = 30,
				endsAt = t + 12 * 60,
				pet = 5,
				star = 1,
			},
		},
		now = t,
	})
	return HotelViewRules.withPets(state, {
		{ id = 1, kind = "Clover", star = 1, slot = "player" },
		{ id = 2, kind = "Clover", star = 1 },
		{ id = 4, kind = "Angler", star = 2 },
		{ id = 5, kind = "Ooze", star = 1 },
		{ id = 7, kind = "Blaze", star = 3 },
		{ id = 8, kind = "Ghost", star = 1 },
	}, nil)
end

local SCENES = {
	{
		"Example",
		function()
			UI.open("Example")
		end,
	},
	{
		"Toast",
		function()
			UI.toast("This server updates in 10 minutes. Your progress is saved.", "info")
		end,
	},
	-- The game HUD (#210, switch gameHud), at its widest: the longest coin count before it goes short (999,999)
	-- and the longest step line, then a short count on the first step.
	{
		"HudWash",
		function()
			hud(true)
			UI.setCoins(999999)
			UI.setWashStage("styled")
		end,
	},
	{
		"HudScrub",
		function()
			hud(true)
			UI.setCoins(12345678)
			UI.setWashStage("dirty")
		end,
	},
	{
		"RecapFull",
		function()
			recap(true)
		end,
	},
	{
		"RecapStrip",
		function()
			recap(false)
		end,
	},
	-- The card at its tallest in play (issue 991, Sync on an iPhone 13): a quick, early, extra dirty wash with a bow, a
	-- tip, the stations bonus, friends and a pass, so eight coin rows.
	{
		"RecapRows",
		function()
			flag("recapCard", true)
			hud(true)
			UI.setCoins(999999)
			UI.showRecap({
				cat = "Marshmallow",
				rarity = "Legendary",
				coins = 80,
				grade = 3,
				speed = 12,
				early = 6,
				dirt = 20,
				bow = 8,
				bowTier = "Ribbon",
				tip = 15,
				bonus = 12,
				friends = 10,
				pass = 80,
				stars = 5,
				isNew = true,
				full = true,
			})
		end,
	},
	-- The same card at the side with no dim (switch recapSide), so the clean cat stays in view; the touch controls hide.
	{
		"RecapSide",
		function()
			flag("recapSide", true)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Recap").sideOnPhones = true
			recap(true)
		end,
	},
	-- The naming card at the side (switches recapSide and sudsWash).
	{
		"RecapSideSuds",
		function()
			flag("recapSide", true)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Recap").sideOnPhones = true
			flag("recapCard", true)
			hud(true)
			UI.setCoins(0)
			UI.showRecap({
				cat = "Suds",
				rarity = "Common",
				coins = 0,
				tip = 0,
				bonus = 0,
				stars = 3,
				isNew = false,
				full = true,
				mascot = true,
			})
		end,
	},
	-- The opening's kitten's card at his naming (#285, switch sudsWash): his name and three stars, nothing paid.
	{
		"RecapSuds",
		function()
			flag("recapCard", true)
			hud(true)
			UI.setCoins(0)
			UI.showRecap({
				cat = "Suds",
				rarity = "Common",
				coins = 0,
				tip = 0,
				bonus = 0,
				stars = 3,
				isNew = false,
				full = true,
				mascot = true,
			})
		end,
	},
	-- The Settings card (#230, switch settingsCard): as it opens, then with a slider low and a switch on.
	{
		"Settings",
		function()
			flag("settingsCard", true)
			UI.open("Settings")
		end,
	},
	-- Settings with visiting on (issue 520): the "Visitors can come in" row shows; then the HUD's friend chip.
	{
		"SettingsVisitors",
		function()
			flag("settingsCard", true)
			UI.setVisitors(true)
			UI.open("Settings")
		end,
	},
	-- Settings with "Reset my game" (issue 1037): shown only for the dev game, Studio or the group's owner.
	{
		"SettingsReset",
		function()
			flag("settingsCard", true)
			UI.setCanReset(true)
			UI.open("Settings")
		end,
	},
	-- Settings with "Send feedback" (issue 1081, switch feedback), alone and with Reset my game on a dev server; then
	-- after one send ("Sent, thank you! Send more"), the longest words it shows.
	{
		"SettingsFeedback",
		function()
			flag("settingsCard", true)
			flag("feedback", true)
			UI.setFeedback(true, 0, 3)
			UI.open("Settings")
		end,
	},
	{
		"SettingsFeedbackReset",
		function()
			flag("settingsCard", true)
			flag("feedback", true)
			UI.setFeedback(true, 1, 3)
			UI.setCanReset(true)
			UI.setVisitors(true) -- the tallest Settings: every optional row and both buttons
			UI.open("Settings")
		end,
	},
	-- switch settingsGrid (issue 1220): two columns on every screen, Send feedback beside Reset my game along the
	-- bottom; the tallest Settings, then with no buttons.
	{
		"SettingsGrid",
		function()
			flag("settingsCard", true)
			flag("feedback", true)
			flag("menuContrast2", true)
			flag("menuContrast3", true)
			flag("settingsGrid", true)
			UI.setFeedback(true, 1, 3)
			UI.setCanReset(true)
			UI.setVisitors(true)
			UI.open("Settings")
		end,
	},
	{
		"SettingsGridPlain",
		function()
			flag("settingsCard", true)
			flag("menuContrast2", true)
			flag("menuContrast3", true)
			flag("settingsGrid", true)
			UI.open("Settings")
		end,
	},
	-- The Feedback card (issue 1081): as it opens (Send grey), then with "Something is hard" picked and a long note.
	{
		"Feedback",
		function()
			flag("feedback", true)
			UI.open("Feedback")
		end,
	},
	{
		"FeedbackPicked",
		function()
			flag("feedback", true)
			UI.open("Feedback")
			local card = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.FeedbackCard")
			card.pick("hard")
		end,
	},
	-- The Helpers window with menuOnly (issue 1033): Jo and Sam not hired yet, each with a Hire button.
	{
		"HelpersHire",
		function()
			hud(true)
			UI.setCoins(1240)
			flag("helpersWindow", true)
			flag("workers", true)
			flag("menuOnly", true)
			local HelperViewRules = UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
			UI.setHelpers(
				HelperViewRules.rows(function(_name)
					return nil
				end, {}, function(name: string): boolean
					return name == "menuOnly" or name == "workers" or name == "helpersWindow"
				end),
				true,
				true
			)
			UI.open("Helpers")
		end,
	},
	{
		"HudFriends",
		function()
			hud(true)
			UI.setCoins(1240)
			UI.setWashStage(nil)
			UI.setFriends(2)
		end,
	},
	-- inviteChip (issue 1776): the friend chip as the invite button. Nobody here yet, then two friends, then with the
	-- Starter Pack ad under it.
	{
		"HudInvite",
		function()
			hud(true)
			UI.setCoins(1240)
			UI.setWashStage(nil)
			flag("inviteChip", true)
			UI.setFriends(0)
			UI.setInvite(true)
		end,
	},
	{
		"HudInviteFriends",
		function()
			hud(true)
			UI.setCoins(999999)
			UI.setWashStage(nil)
			flag("inviteChip", true)
			UI.setFriends(2)
			UI.setInvite(true)
		end,
	},
	{
		"HudInviteAd",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterFloat", true)
			flag("starterStay", true)
			flag("inviteChip", true)
			UI.setFriends(0)
			UI.setInvite(true)
		end,
	},
	-- (awayCoins, issue 1568) the join's "+N while away" has the friend tag's place under the coin pill, at a long number
	{
		"HudAwayLine",
		function()
			hud(true)
			UI.setCoins(999999)
			UI.setWashStage(nil)
			UI.setFriends(2)
			UI.setAwayLine("+999,999 while away")
		end,
	},
	{
		"SettingsChanged",
		function()
			flag("settingsCard", true)
			UI.showSettings({ music = 0.2, sounds = 0.85, lessShake = true, lessSparkle = false })
			UI.open("Settings")
		end,
	},
	-- The HUD's button row (#232) with the Settings button, in place of the starter Menu.
	{
		"HudButtons",
		function()
			hud(true)
			flag("settingsCard", true)
			UI.setCoins(999999)
			UI.setWashStage("dirty")
		end,
	},
	-- The Cat Index window (#238, switch catIndexWindow): a half-stamped grid, then one cat's detail.
	{
		"CatIndex",
		function()
			flag("catIndexWindow", true)
			UI.setIndex(indexEntries(), { Muffin = true, LilacCloud = true }, 2)
			UI.open("CatIndex")
		end,
	},
	-- The same with the switch windowsHideControls on: the phone's thumbstick and jump button hide while it is open.
	{
		"CatIndexNoControls",
		function()
			flag("catIndexWindow", true)
			flag("windowsHideControls", true)
			UI.setIndex(indexEntries(), { Muffin = true, LilacCloud = true }, 2)
			UI.open("CatIndex")
		end,
	},
	-- catIndexTidy (#1256): the New! chip and corner ticks sit in a strip above each portrait.
	{
		"CatIndexTidy",
		function()
			flag("catIndexWindow", true)
			flag("catIndexTidy", true)
			UI.setIndex(indexEntries(), { Muffin = true, LilacCloud = true }, 2)
			UI.open("CatIndex")
		end,
	},
	-- indexScroll (#1459): the 30 cats of moreCats on the tidy cards, with the HUD's coin pill behind. The All page is
	-- five rows: it scrolls inside the window, the card stays on screen and its X stays off the coin pill.
	{
		"CatIndexScroll",
		function()
			hud(true)
			UI.setCoins(999999)
			flag("catIndexWindow", true)
			flag("catIndexTidy", true)
			flag("moreCats", true)
			flag("indexScroll", true)
			UI.setIndex(indexEntries(), { Muffin = true, LilacCloud = true }, 2)
			UI.open("CatIndex")
		end,
	},
	-- indexMilestones (issue 1505): the milestone strip under the tabs on the scrolling All page. First a reached whole
	-- Index step to claim beside the next one to reach, then a save with permanent bonuses won and every pill claimed
	-- up to the last, so the bonuses line shares the strip.
	{
		"CatIndexMilestones",
		function()
			hud(true)
			UI.setCoins(999999)
			flag("catIndexWindow", true)
			flag("catIndexTidy", true)
			flag("moreCats", true)
			flag("indexScroll", true)
			flag("indexMilestones", true)
			local entries = indexMilestoneEntries(12)
			UI.setIndex(entries, { Muffin = true }, 2)
			UI.setIndexMilestones(indexMilestoneRows(entries, {}), {})
			UI.open("CatIndex")
		end,
	},
	{
		"CatIndexMilestonesBonus",
		function()
			hud(true)
			UI.setCoins(999999)
			flag("catIndexWindow", true)
			flag("catIndexTidy", true)
			flag("moreCats", true)
			flag("indexScroll", true)
			flag("indexMilestones", true)
			local IndexMilestones = UIShim.require("ReplicatedStorage.Shared.IndexMilestones")
			local entries = indexMilestoneEntries(26)
			local claims = {
				["Index.third"] = true,
				["Index.twoThirds"] = true,
				["Common.half"] = true,
				["Common.all"] = true,
				["Uncommon.all"] = true,
			}
			UI.setIndex(entries, {}, 3)
			UI.setIndexMilestones(
				indexMilestoneRows(entries, claims),
				IndexMilestones.bonusLines(claims)
			)
			UI.open("CatIndex")
		end,
	},
	-- indexNext (issue 1742): the strip as one banner. A step to claim (numbers, pictures, Claim), the next step not
	-- reached yet on a rarity page, and a finished section that stays as "N / N".
	{
		"CatIndexNextReady",
		function()
			hud(true)
			UI.setCoins(999999)
			for _, name in
				{
					"catIndexWindow",
					"catIndexTidy",
					"moreCats",
					"indexScroll",
					"indexMilestones",
					"indexNext",
				}
			do
				flag(name, true)
			end
			local entries = indexMilestoneEntries(12)
			UI.setIndex(entries, { Muffin = true }, 2)
			UI.setIndexMilestones(indexMilestoneRows(entries, {}), {})
			UI.open("CatIndex")
		end,
	},
	{
		"CatIndexNextClaimed",
		function()
			hud(true)
			UI.setCoins(999999)
			for _, name in
				{
					"catIndexWindow",
					"catIndexTidy",
					"moreCats",
					"indexScroll",
					"indexMilestones",
					"indexNext",
				}
			do
				flag(name, true)
			end
			local IndexMilestones = UIShim.require("ReplicatedStorage.Shared.IndexMilestones")
			local entries = indexMilestoneEntries(12)
			local claims = { ["Index.third"] = true }
			UI.setIndex(entries, {}, 2)
			UI.setIndexMilestones(
				indexMilestoneRows(entries, claims),
				IndexMilestones.bonusLines(claims)
			)
			UI.open("CatIndex")
		end,
	},
	{
		"CatIndexNextComplete",
		function()
			hud(true)
			UI.setCoins(999999)
			for _, name in
				{
					"catIndexWindow",
					"catIndexTidy",
					"moreCats",
					"indexScroll",
					"indexMilestones",
					"indexNext",
				}
			do
				flag(name, true)
			end
			local IndexMilestones = UIShim.require("ReplicatedStorage.Shared.IndexMilestones")
			local entries = indexMilestoneEntries(999)
			local claims = {}
			for _, row in indexMilestoneRows(entries, {}) do
				if row.group == IndexMilestones.WHOLE then
					claims[row.key] = true
				end
			end
			UI.setIndex(entries, {}, 3)
			UI.setIndexMilestones(
				indexMilestoneRows(entries, claims),
				IndexMilestones.bonusLines(claims)
			)
			UI.open("CatIndex")
		end,
	},
	-- indexSpecial (issue 1743): the Special page with steps of its own. Half the special cats washed, so the first
	-- step is ready to claim: as one banner (indexNext), then as the older pills.
	{
		"CatIndexSpecialNext",
		function()
			hud(true)
			UI.setCoins(999999)
			for _, name in
				{
					"catIndexWindow",
					"catIndexTidy",
					"moreCats",
					"indexScroll",
					"indexMilestones",
					"indexNext",
					"specialVisitors",
					"indexSpecial",
				}
			do
				flag(name, true)
			end
			local CatRules = UIShim.require("ReplicatedStorage.Shared.CatRules")
			local entries = indexMilestoneEntries(12)
			for at = 1, math.ceil(#CatRules.SPECIAL_CATS / 2) do
				entries[CatRules.SPECIAL_CATS[at]] = { washed = true, resident = false }
			end
			UI.setIndex(entries, {}, 2)
			UI.setIndexMilestones(indexMilestoneRows(entries, {}), {})
			UI.open("CatIndex")
			UI.showIndexPage("Special")
		end,
	},
	{
		"CatIndexSpecialPills",
		function()
			hud(true)
			UI.setCoins(999999)
			for _, name in
				{
					"catIndexWindow",
					"catIndexTidy",
					"moreCats",
					"indexScroll",
					"indexMilestones",
					"specialVisitors",
					"indexSpecial",
				}
			do
				flag(name, true)
			end
			local CatRules = UIShim.require("ReplicatedStorage.Shared.CatRules")
			local entries = indexMilestoneEntries(12)
			for at = 1, math.ceil(#CatRules.SPECIAL_CATS / 2) do
				entries[CatRules.SPECIAL_CATS[at]] = { washed = true, resident = false }
			end
			UI.setIndex(entries, {}, 2)
			UI.setIndexMilestones(indexMilestoneRows(entries, {}), {})
			UI.open("CatIndex")
			UI.showIndexPage("Special")
		end,
	},
	-- indexBonus (issue 1753): the Details button on the bonuses line, closed and then open with its five chips
	{
		"CatIndexBonus",
		function()
			hud(true)
			UI.setCoins(999999)
			for _, name in
				{
					"catIndexWindow",
					"catIndexTidy",
					"moreCats",
					"indexScroll",
					"indexMilestones",
					"indexNext",
					"indexBonus",
				}
			do
				flag(name, true)
			end
			local IndexMilestones = UIShim.require("ReplicatedStorage.Shared.IndexMilestones")
			local entries = indexMilestoneEntries(26)
			local claims = {
				["Index.third"] = true,
				["Common.half"] = true,
				["Common.all"] = true,
				["Uncommon.all"] = true,
			}
			UI.setIndex(entries, {}, 3)
			UI.setIndexMilestones(
				indexMilestoneRows(entries, claims),
				IndexMilestones.bonusLines(claims)
			)
			UI.open("CatIndex")
		end,
	},
	{
		"CatIndexBonusOpen",
		function()
			hud(true)
			UI.setCoins(999999)
			for _, name in
				{
					"catIndexWindow",
					"catIndexTidy",
					"moreCats",
					"indexScroll",
					"indexMilestones",
					"indexNext",
					"indexBonus",
				}
			do
				flag(name, true)
			end
			local IndexMilestones = UIShim.require("ReplicatedStorage.Shared.IndexMilestones")
			local entries = indexMilestoneEntries(26)
			local claims = {
				["Index.third"] = true,
				["Common.half"] = true,
				["Common.all"] = true,
				["Uncommon.all"] = true,
			}
			UI.setIndex(entries, {}, 3)
			UI.setIndexMilestones(
				indexMilestoneRows(entries, claims),
				IndexMilestones.bonusLines(claims)
			)
			UI.open("CatIndex")
			UI.showIndexBonus(true)
		end,
	},
	{
		"CatIndexDetail",
		function()
			flag("catIndexWindow", true)
			UI.setIndex(indexEntries(), { LilacCloud = true }, 2)
			UI.open("CatIndex")
			UI.showIndexDetail("LilacCloud")
		end,
	},
	-- "Who's next?" (#246, switch queueWindow): three everyday customers with picks open, then a line with a new Rare
	-- VIP and an Epic one, a Dryer not built yet (locked needs) and picks not open yet. HudWaiting: the HUD's
	-- waiting faces.
	{
		"Queue",
		function()
			flag("queueWindow", true)
			local QueueViewRules = UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
			local cards = QueueViewRules.cards(
				{ "Muffin", "Cotton", "Patches" },
				indexEntries(),
				{ Dryer = true }
			)
			UI.setQueue(cards, QueueViewRules.headline(cards, 1), { [2] = true, [3] = true })
			UI.open("Queue")
		end,
	},
	-- A line of six (benchGrow with tubs built): one row on a wide screen, scrolling sideways on a phone.
	{
		"QueueSix",
		function()
			flag("queueWindow", true)
			local QueueViewRules = UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
			local cards = QueueViewRules.cards(
				{ "Muffin", "Cotton", "Patches", "Inky", "Marble", "Toffee" },
				indexEntries(),
				{}
			)
			UI.setQueue(
				cards,
				QueueViewRules.headline(cards, 1),
				{ [2] = true, [3] = true, [4] = true }
			)
			UI.open("Queue")
		end,
	},
	-- The bench cards with dirt levels and heart bars (dirtLevels, heartBar): a fresh cat in its quick bonus, one half
	-- way, a grumpy one, and a level 4 special visitor's cat.
	{
		"QueueHearts",
		function()
			flag("queueWindow", true)
			local QueueViewRules = UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
			local now = game:GetService("Workspace"):GetServerTimeNow()
			local function heart(left: number)
				return { since = now - 240 * (1 - left), lasts = 240, stops = false, paused = false }
			end
			local DirtRules = UIShim.require("ReplicatedStorage.Shared.DirtRules")
			local cats = { "Muffin", "Patches", "Toffee", "Bathtile" }
			local rolled = {}
			for place, cat in cats do
				rolled[place] = DirtRules.needs(cat, place)
			end
			local cards = QueueViewRules.cards(
				cats,
				indexEntries(),
				{},
				rolled,
				{ [1] = 1, [2] = 2, [3] = 3, [4] = 4 },
				{ [1] = heart(0.97), [2] = heart(0.6), [3] = heart(0.2), [4] = heart(0.8) }
			)
			UI.setQueue(
				cards,
				QueueViewRules.headline(cards, 1),
				{ [2] = true, [3] = true, [4] = true }
			)
			UI.open("Queue")
		end,
	},
	{
		"QueueVip",
		function()
			flag("queueWindow", true)
			local QueueViewRules = UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
			local cards = QueueViewRules.cards(
				{ "Smudge", "Toffee", "LilacCloud" },
				indexEntries(),
				{}
			)
			UI.setQueue(cards, QueueViewRules.headline(cards, 2), {})
			UI.open("Queue")
		end,
	},
	-- The crate window (issue 526, switch crateWindow): the normal crate with three held and two pets owned, then
	-- the day 2 good crate.
	{
		"Crate",
		function()
			flag("crateWindow", true)
			local CrateViewRules = UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
			UI.showCrate(
				"normal",
				3,
				CrateViewRules.rows("normal", { Clover = true, Angler = true })
			)
		end,
	},
	-- Each pet says what it gives (issue 927, switch petLines): "+5% tips or pay" on its chance row.
	{
		"CrateLines",
		function()
			flag("crateWindow", true)
			flag("petLines", true)
			local CrateViewRules = UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
			UI.showCrate(
				"normal",
				3,
				CrateViewRules.rows("normal", { Clover = true, Angler = true })
			)
		end,
	},
	-- The Robux crate rows (issue 514, switch crateShop): under Open crate, with the chance list beside them.
	{
		"CrateShop",
		function()
			flag("crateWindow", true)
			flag("crateShop", true)
			local CrateViewRules = UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
			local prices: { [string]: number } = { CrateOne = 99, CrateFive = 399 } -- the widest prices (issue 650)
			UI.setCrateShop(CrateViewRules.shopRows("normal", true, function(key: string): unknown
				return prices[key]
			end))
			UI.showCrate("normal", 0, CrateViewRules.rows("normal", { Clover = true }))
		end,
	},
	-- With a crate held: Open crate and the Robux rows together, the tallest the window gets (bug hunt B8).
	{
		"CrateShopHeld",
		function()
			flag("crateWindow", true)
			flag("crateShop", true)
			local CrateViewRules = UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
			local prices: { [string]: number } = { CrateOne = 99, CrateFive = 399 }
			UI.setCrateShop(CrateViewRules.shopRows("normal", true, function(key: string): unknown
				return prices[key]
			end))
			UI.showCrate("normal", 1, CrateViewRules.rows("normal", { Clover = true }))
		end,
	},
	-- (crateKinds, issue 1892) The Garden Crate: ten pets whose row says a faster wash in place of tips, one held,
	-- the luck counter under the count. Then the Royal Crate (the good crate): eight pets that bring rare cats.
	-- CrateTypes, the next scene, turns crateKinds off again.
	{
		"CrateKindGarden",
		function()
			flag("crateWindow", true)
			flag("crateTypes", true)
			flag("crateKinds", true)
			flag("petLines", true)
			game:GetService("Players").LocalPlayer:SetAttribute("CrateLuck_garden", 10)
			local CrateViewRules = UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
			UI.setCrateShop({})
			UI.showCrate(
				"garden",
				1,
				CrateViewRules.rows("garden", { Sprout = true, Solstice = true })
			)
		end,
	},
	{
		"CrateKindRoyal",
		function()
			flag("crateWindow", true)
			flag("crateTypes", true)
			flag("crateKinds", true)
			game:GetService("Players").LocalPlayer:SetAttribute("CrateLuck_good", 1)
			local CrateViewRules = UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
			UI.setCrateShop({})
			UI.showCrate("good", 2, CrateViewRules.rows("good", { Princess = true }))
		end,
	},
	-- (crateTypes, issue 1892) The Bubble Crate: ten pets, the luck counter's line under the count and its rule on
	-- the chance list, with Open crate and the Robux rows, the tallest it gets.
	{
		"CrateTypes",
		function()
			flag("crateWindow", true)
			flag("crateShop", true)
			flag("crateTypes", true)
			flag("crateKinds", false)
			game:GetService("Players").LocalPlayer:SetAttribute("CrateLuck_normal", 4)
			local CrateViewRules = UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
			local prices: { [string]: number } = { CrateOne = 99, CrateFive = 399 }
			UI.setCrateShop(CrateViewRules.shopRows("normal", true, function(key: string): unknown
				return prices[key]
			end))
			UI.showCrate(
				"normal",
				3,
				CrateViewRules.rows("normal", { Clover = true, Pearl = true })
			)
		end,
	},
	{
		"CrateGood",
		function()
			flag("crateWindow", true)
			local CrateViewRules = UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
			UI.setCrateShop({}) -- the Robux rows are on the normal crate only (CrateWindowController)
			UI.showCrate("good", 1, CrateViewRules.rows("good", {}))
		end,
	},
	-- The shop's passes (issues 518 and 526, switch passes): four priced, Lou owned; then a phone-wide second pet
	-- slot in the pets window.
	{
		"Shop",
		function()
			flag("passes", true)
			local ShopViewRules = UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
			local prices: { [string]: number } = {
				DoubleCoins = 199,
				SecondBuilder = 299,
				GoldenSponge = 99,
				Lou = 249,
				SecondPetSlot = 249,
			}
			UI.setShop(ShopViewRules.cards(function(key: string): unknown
				return prices[key]
			end, function(key: string): boolean
				return key == "Lou"
			end))
			UI.open("Shop")
		end,
	},
	-- The launch sale (issue 1032, switch launchSale): each card's regular price struck through before the sale price,
	-- and a red "50% off" tag on its picture.
	{
		"ShopSale",
		function()
			flag("passes", true)
			flag("launchSale", true)
			local ShopViewRules = UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
			local prices: { [string]: number } = {
				DoubleCoins = 25,
				SecondBuilder = 149,
				GoldenSponge = 49,
				Lou = 124,
				SecondPetSlot = 124,
			}
			UI.setShop(ShopViewRules.cards(function(key: string): unknown
				return prices[key]
			end, function(key: string): boolean
				return key == "GoldenSponge"
			end, function(name: string): boolean
				return name == "launchSale" or name == "passes"
			end))
			UI.open("Shop")
		end,
	},
	-- The coin ladder (issue 1031, switch coinLadder) once 2x Coins is owned: 3x Coins takes 2x's card, so the shop
	-- still shows five cards (Passes.offered). Review-QA's check on the shop revamp (PR 1107).
	{
		"ShopLadder",
		function()
			flag("passes", true)
			flag("coinLadder", true)
			local ShopViewRules = UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
			local prices: { [string]: number } = {
				DoubleCoins = 50,
				TripleCoins = 100,
				SecondBuilder = 299,
				GoldenSponge = 99,
				Lou = 249,
				SecondPetSlot = 249,
			}
			UI.setShop(ShopViewRules.cards(function(key: string): unknown
				return prices[key]
			end, function(key: string): boolean
				return key == "DoubleCoins"
			end, function(name: string): boolean
				return name == "coinLadder" or name == "passes"
			end))
			UI.open("Shop")
		end,
	},
	-- coinSideBySide (issue 2181): 2x and 3x Coins side by side, 3x greyed with a lock and the 2x picture until 2x is
	-- owned (first scene), then unlocked (second).
	{
		"ShopSideBySide",
		function()
			flag("passes", true)
			flag("coinLadder", true)
			flag("coinSideBySide", true)
			local ShopViewRules = UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
			local prices: { [string]: number } = {
				DoubleCoins = 50,
				TripleCoins = 100,
				SecondBuilder = 299,
				GoldenSponge = 99,
				Lou = 249,
				SecondPetSlot = 249,
			}
			UI.setShop(ShopViewRules.cards(function(key: string): unknown
				return prices[key]
			end, function(_key: string): boolean
				return false
			end, function(name: string): boolean
				return name == "coinLadder" or name == "passes" or name == "coinSideBySide"
			end))
			UI.open("Shop")
		end,
	},
	{
		"ShopSideBySideOwned",
		function()
			flag("passes", true)
			flag("coinLadder", true)
			flag("coinSideBySide", true)
			local ShopViewRules = UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
			local prices: { [string]: number } = {
				DoubleCoins = 50,
				TripleCoins = 100,
				SecondBuilder = 299,
				GoldenSponge = 99,
				Lou = 249,
				SecondPetSlot = 249,
			}
			UI.setShop(ShopViewRules.cards(function(key: string): unknown
				return prices[key]
			end, function(key: string): boolean
				return key == "DoubleCoins"
			end, function(name: string): boolean
				return name == "coinLadder" or name == "passes" or name == "coinSideBySide"
			end))
			UI.open("Shop")
		end,
	},
	{
		"ShopEmpty",
		function()
			flag("passes", true)
			UI.setShop({})
			UI.open("Shop")
		end,
	},
	-- The store as picture tabs (issue 1769, switch storeTabs): Featured with the Starter Pack's wide card, the sale and
	-- the best passes; Passes with one owned card at the end ("Yours"); Crates with the Robux rows; CatPass's one card.
	{
		"StoreTabsFeatured",
		function()
			storeTabsState(true)
			UI.open("Shop")
		end,
	},
	{
		"StoreTabsPasses",
		function()
			storeTabsState(true)
			UI.open("Shop")
			UI.showShopTab("Passes")
		end,
	},
	{
		"StoreTabsCrates",
		function()
			storeTabsState(false)
			UI.open("Shop")
			UI.showShopTab("Crates")
		end,
	},
	{
		"StoreTabsCatPass",
		function()
			storeTabsState(false)
			UI.open("Shop")
			UI.showShopTab("CatPass")
		end,
	},
	-- The Codes tab (issue 1769, switch codes): a code just paid (the green "Yours" line with its picture) and the
	-- player's used codes below.
	{
		"StoreTabsCodes",
		function()
			storeTabsState(false)
			flag("codes", true)
			UI.setCodes(true, "Coins", {
				{ code = "LAUNCH", icon = "Coins" },
				{ code = "CRATES", icon = "Crate" },
				{ code = "SOAPDAY", icon = "Gift" },
			})
			UI.open("Shop")
			UI.showShopTab("Codes")
		end,
	},
	-- The starter pack (issue 519, switch starterPack with passes): every price known with the saving, then the pack's
	-- own price known but one pass price missing, so the struck total and the saving stay out.
	{
		"Starter",
		function()
			flag("passes", true)
			flag("starterPack", true)
			local StarterViewRules = UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
			local prices: { [string]: number } =
				{ GoldenSponge = 99, SecondPetSlot = 249, DoubleCoins = 199 }
			UI.setStarter(
				StarterViewRules.items(function(key: string): unknown
					return prices[key]
				end),
				199,
				os.time() + 44 * 3600 + 14 * 60 + 36
			)
			UI.open("Starter")
		end,
	},
	-- starterPet (issue 1090): a fourth card for Midas, "Bonus" and no price, with the saving from the three passes.
	{
		"StarterPet",
		function()
			flag("passes", true)
			flag("starterPack", true)
			flag("starterPet", true)
			local StarterViewRules = UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
			local prices: { [string]: number } =
				{ GoldenSponge = 99, SecondPetSlot = 249, DoubleCoins = 199 }
			UI.setStarter(
				StarterViewRules.items(function(key: string): unknown
					return prices[key]
				end),
				199,
				os.time() + 44 * 3600
			)
			UI.open("Starter")
		end,
	},
	-- starterBuilder (issue 1097): the Second Builder in place of the Golden Sponge, with Midas, at regular prices.
	{
		"StarterBuilder",
		function()
			flag("passes", true)
			flag("starterPack", true)
			flag("starterPet", true)
			flag("starterBuilder", true)
			local StarterViewRules = UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
			local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
			local prices: { [string]: number } =
				{ SecondPetSlot = 249, DoubleCoins = 50, SecondBuilder = 299 }
			UI.setStarter(
				StarterViewRules.items(function(key: string): unknown
					return prices[key]
				end, LiveFlags.isOn),
				199,
				os.time() + 44 * 3600
			)
			UI.open("Starter")
		end,
	},
	-- starterTidy (issue 1995): the plus signs drawn as centred bars and no fine print line
	{
		"StarterTidy",
		function()
			flag("passes", true)
			flag("starterPack", true)
			flag("starterPet", true)
			flag("starterBuilder", true)
			flag("starterTidy", true)
			local StarterViewRules = UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
			local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
			local prices: { [string]: number } =
				{ SecondPetSlot = 249, DoubleCoins = 50, SecondBuilder = 299 }
			UI.setStarter(
				StarterViewRules.items(function(key: string): unknown
					return prices[key]
				end, LiveFlags.isOn),
				199,
				os.time() + 44 * 3600
			)
			UI.open("Starter")
		end,
	},
	{
		"HudStarterBuilder",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterBuilder", true)
		end,
	},
	-- The Cat Hotel's desk card (issue 1051, switch catHotel): a Lilac Cloud guest waits; room 1 is ready, room 2
	-- asleep, room 3 free, room 4 not built. Then every room full with no guest, two ready to collect.
	{
		"Hotel",
		function()
			flag("catHotel", true)
			local t = os.time()
			UI.setHotel({
				open = true,
				rooms = 3,
				stays = {
					["1"] = { kind = "Marble", rarity = "Rare", hours = 4, endsAt = t - 10 },
					["2"] = {
						kind = "Cotton",
						rarity = "Common",
						hours = 8,
						endsAt = t + 3 * 3600 + 12 * 60,
					},
				},
				guest = { kind = "LilacCloud", rarity = "Epic" },
				now = t,
			}, 0)
			UI.open("Hotel")
		end,
	},
	-- (hotelBig, issue 1860) the four lengths in minutes, each card with the best reward it can bring and every
	-- chance it has; with crateTypes on, which shows the Garden and Royal crates once those crate kinds exist (HotelRules.typesHere); until then
	-- their share is the Bubble Crate's.
	{
		"HotelBig",
		function()
			flag("catHotel", true)
			flag("hotelBig", true)
			flag("crateTypes", true)
			-- the bigger hotel only fits the big and walk-in plots (HotelRules.bigHere)
			game:GetService("ReplicatedStorage"):SetAttribute("SpaBig", true)
			local t = os.time()
			UI.setHotel({
				open = true,
				rooms = 3,
				stays = {
					["2"] = {
						kind = "Cotton",
						rarity = "Common",
						hours = 0.5,
						minutes = 30,
						endsAt = t + 12 * 60,
					},
				},
				guest = { kind = "LilacCloud", rarity = "Epic" },
				now = t,
			}, 0)
			UI.open("Hotel")
		end,
	},
	-- the same four cards with no crateTypes: the typed crates fold into the Bubble Crate, so the list stays true
	{
		"HotelBigPlain",
		function()
			flag("catHotel", true)
			flag("hotelBig", true)
			game:GetService("ReplicatedStorage"):SetAttribute("SpaBig", true)
			local t = os.time()
			UI.setHotel({
				open = true,
				rooms = 4,
				stays = {},
				guest = { kind = "Marble", rarity = "Legendary" },
				now = t,
			}, 0)
			UI.open("Hotel")
		end,
	},
	-- (hotelBig) every room full with no guest and two ready: the four cards, the rooms and Collect all at once, the
	-- tallest the card gets. The scenes run in name order in one state, so this is also what HotelFull showed by
	-- accident before it turned the switch off itself.
	{
		"HotelBigFull",
		function()
			flag("catHotel", true)
			flag("hotelBig", true)
			game:GetService("ReplicatedStorage"):SetAttribute("SpaBig", true)
			local t = os.time()
			UI.setHotel({
				open = true,
				rooms = 4,
				stays = {
					["1"] = {
						kind = "Marble",
						rarity = "Rare",
						hours = 1,
						minutes = 60,
						endsAt = t - 10,
					},
					["2"] = {
						kind = "Starcoat",
						rarity = "Legendary",
						hours = 8,
						minutes = 480,
						endsAt = t - 5,
					},
					["3"] = {
						kind = "Tux",
						rarity = "Uncommon",
						hours = 0.5,
						minutes = 30,
						endsAt = t + 20 * 60,
					},
					["4"] = {
						kind = "Inky",
						rarity = "Common",
						hours = 8,
						minutes = 480,
						endsAt = t + 7 * 3600,
					},
				},
				now = t,
			}, 0)
			UI.open("Hotel")
		end,
	},
	-- hotelRooms (issue 1860): the window as pictures. A guest at the desk with its four stay buttons, then a ready
	-- room, a sleeping one, the free room the guest goes to and one not built. Named to run before HotelFull, which
	-- turns the bigger hotel off again for every scene after it.
	{
		"HotelCards",
		function()
			flag("catHotel", true)
			flag("hotelBig", true)
			flag("crateTypes", true)
			flag("hotelRooms", true)
			game:GetService("ReplicatedStorage"):SetAttribute("SpaBig", true)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HotelRooms")
				.showOdds(false)
			local t = os.time()
			UI.setHotel({
				open = true,
				rooms = 3,
				stays = {
					["1"] = {
						kind = "Marble",
						rarity = "Rare",
						hours = 1,
						minutes = 60,
						endsAt = t - 10,
					},
					["2"] = {
						kind = "Cotton",
						rarity = "Common",
						hours = 0.5,
						minutes = 30,
						endsAt = t + 12 * 60,
					},
				},
				guest = { kind = "LilacCloud", rarity = "Epic" },
				now = t,
			}, 0)
			UI.open("Hotel")
		end,
	},
	-- hotelRooms: every room full, two ready and nobody to book: the line at the desk, the cards and Claim all
	{
		"HotelCardsFull",
		function()
			flag("catHotel", true)
			flag("hotelBig", true)
			flag("crateTypes", true)
			flag("hotelRooms", true)
			game:GetService("ReplicatedStorage"):SetAttribute("SpaBig", true)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HotelRooms")
				.showOdds(false)
			local t = os.time()
			UI.setHotel({
				open = true,
				rooms = 4,
				stays = {
					["1"] = {
						kind = "Marble",
						rarity = "Rare",
						hours = 1,
						minutes = 60,
						endsAt = t - 10,
					},
					["2"] = {
						kind = "Starcoat",
						rarity = "Legendary",
						hours = 8,
						minutes = 480,
						endsAt = t - 5,
					},
					["3"] = {
						kind = "Tux",
						rarity = "Uncommon",
						hours = 0.5,
						minutes = 30,
						endsAt = t + 20 * 60,
					},
					["4"] = {
						kind = "Inky",
						rarity = "Common",
						hours = 8,
						minutes = 480,
						endsAt = t + 7 * 3600,
					},
				},
				now = t,
			}, 0)
			UI.open("Hotel")
		end,
	},
	-- hotelRooms: the odds button pressed, so every stay's list stands where the rooms were
	{
		"HotelCardsOdds",
		function()
			flag("catHotel", true)
			flag("hotelBig", true)
			flag("crateTypes", true)
			flag("hotelRooms", true)
			game:GetService("ReplicatedStorage"):SetAttribute("SpaBig", true)
			local t = os.time()
			UI.setHotel({
				open = true,
				rooms = 4,
				stays = {
					["1"] = {
						kind = "Marble",
						rarity = "Rare",
						hours = 1,
						minutes = 60,
						endsAt = t - 10,
					},
				},
				guest = { kind = "Starcoat", rarity = "Legendary" },
				now = t,
			}, 0)
			UI.open("Hotel")
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HotelRooms").showOdds(true)
		end,
	},
	-- hotelPets (issue 2001): the rooms take the player's own spare pets. The best paying spare pet stands at the
	-- desk with the arrow that shows the next one, the stay buttons pay by its rarity and stars, room 1 holds a pet
	-- that is ready and room 2 one asleep. Named to run before HotelFull like the other card scenes.
	{
		"HotelCardsPets",
		function()
			flag("catHotel", true)
			flag("hotelBig", true)
			flag("crateTypes", true)
			flag("hotelRooms", true)
			game:GetService("ReplicatedStorage"):SetAttribute("SpaBig", true)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HotelRooms")
				.showOdds(false)
			UI.setHotel(hotelPetsState(), 0)
			UI.open("Hotel")
		end,
	},
	-- hotelPets on the card without hotelRooms: the same pet at the desk, its arrow and the four stays
	{
		"HotelCardsPetsPlain",
		function()
			flag("catHotel", true)
			flag("hotelBig", true)
			flag("crateTypes", true)
			flag("hotelRooms", false)
			game:GetService("ReplicatedStorage"):SetAttribute("SpaBig", true)
			UI.setHotel(hotelPetsState(), 0)
			UI.open("Hotel")
		end,
	},
	{
		"HotelFull",
		function()
			flag("catHotel", true)
			-- the three hour stays: the scenes before this one leave the switch and the big plot on, and every scene
			-- after this one would see them too
			flag("hotelBig", false)
			flag("hotelRooms", false)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HotelRooms")
				.showOdds(false)
			game:GetService("ReplicatedStorage"):SetAttribute("SpaBig", nil)
			local t = os.time()
			UI.setHotel({
				open = true,
				rooms = 4,
				stays = {
					["1"] = { kind = "Marble", rarity = "Rare", hours = 4, endsAt = t - 10 },
					["2"] = { kind = "Starcoat", rarity = "Legendary", hours = 8, endsAt = t - 5 },
					["3"] = { kind = "Tux", rarity = "Uncommon", hours = 1, endsAt = t + 40 * 60 },
					["4"] = { kind = "Inky", rarity = "Common", hours = 8, endsAt = t + 7 * 3600 },
				},
				now = t,
			}, 0)
			UI.open("Hotel")
		end,
	},
	-- starterNoClock (issue 1069): the window's band line says "New player offer", no time left.
	{
		"StarterNoClock",
		function()
			flag("passes", true)
			flag("starterPack", true)
			flag("starterNoClock", true)
			local StarterViewRules = UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
			local prices: { [string]: number } =
				{ GoldenSponge = 99, SecondPetSlot = 249, DoubleCoins = 199 }
			UI.setStarter(
				StarterViewRules.items(function(key: string): unknown
					return prices[key]
				end),
				199,
				os.time() + 44 * 3600
			)
			UI.open("Starter")
		end,
	},
	{
		"StarterNoPrice",
		function()
			flag("passes", true)
			flag("starterPack", true)
			local StarterViewRules = UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
			local prices: { [string]: number } = { GoldenSponge = 99, DoubleCoins = 199 }
			UI.setStarter(
				StarterViewRules.items(function(key: string): unknown
					return prices[key]
				end),
				199,
				os.time() + 3 * 3600 + 5
			)
			UI.open("Starter")
		end,
	},
	{
		"PetsSecond",
		function()
			flag("petsWindow", true)
			UI.setPets({
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 2, kind = "Angler", star = 2, slot = "player2" },
				{ id = 3, kind = "Blaze", star = 1, slot = "Jo1" },
				{ id = 4, kind = "Ooze", star = 1 },
			}, { Jo = true, Sam = true }, true)
			UI.open("Pets")
		end,
	},
	-- Staff names (issue 487, switch staffRename): Jo renamed to the longest name, Sam with the default, both with
	-- Rename, Lou locked; then the Rename card for Jo.
	{
		"PetsNames",
		function()
			flag("petsWindow", true)
			flag("staffRename", true)
			UI.setStaffNames({ Jo = "Captain Bubbles" }, true)
			UI.setPets({
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
			}, { Jo = true, Sam = true }, true)
			UI.open("Pets")
		end,
	},
	{
		"Rename",
		function()
			flag("staffRename", true)
			UI.showRename("Jo", "Captain Bubbles", "Jo")
		end,
	},
	{
		"RenameEmpty",
		function()
			flag("staffRename", true)
			UI.showRename("Sam", "Sam", "Sam")
			UI.setStaffNames({}, false)
		end,
	},
	-- The Helpers window (issue 526 item 3, switch helpersWindow): Jo renamed to the longest name at level 4 taking
	-- the longest mode, Sam not hired yet, Lou pointing to his pass; then all three hired, Lou at the top level.
	{
		"Helpers",
		function()
			flag("helpersWindow", true)
			flag("workers", true)
			local HelperViewRules = UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
			local values = { WorkerLevel_Jo = 4, WorkerMode_Jo = "leaving" }
			UI.setHelpers(
				HelperViewRules.rows(function(name)
					return values[name]
				end, { Jo = "Captain Bubbles" }),
				true,
				true
			)
			UI.open("Helpers")
		end,
	},
	-- (helperTabs, issue 2218) The Helpers window with its two tabs: the Helpers tab with the longest name (the strip
	-- in its own row, or in the band on a short screen, three rows still under the coin pill), then the Your tub tab
	-- with Wood and Porcelain built, Marble the look being built and Gold's 40,000 price.
	{
		"HelpersTabs",
		function()
			for _, name in {
				"helpersWindow",
				"workers",
				"helperTabs",
				"builds",
				"tubBuilds",
				"dirtLevels",
				"buildCatalogue",
				"buildLines",
				"tubLook",
				"buildWindow",
			} do
				flag(name, true)
			end
			local HelperViewRules = UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
			local values = { WorkerLevel_Jo = 4, WorkerMode_Jo = "leaving", WorkerLevel_Sam = 2 }
			UI.setHelpers(
				HelperViewRules.rows(function(name)
					return values[name]
				end, { Jo = "Captain Bubbles" }),
				true,
				true
			)
			UI.setHelperTub(tubView({ SecondTub = true, ThirdTub = true, TubLook1 = true }, 50000, nil))
			UI.open("Helpers")
		end,
	},
	{
		"HelpersTabsTub",
		function()
			for _, name in {
				"helpersWindow",
				"workers",
				"helperTabs",
				"builds",
				"tubBuilds",
				"dirtLevels",
				"buildCatalogue",
				"buildLines",
				"tubLook",
				"buildWindow",
			} do
				flag(name, true)
			end
			UI.setHelpers({}, true, true)
			UI.setHelperTub(
				tubView(
					{ SecondTub = true, ThirdTub = true, TubLook1 = true, TubLook2 = true },
					50000,
					{ station = { item = "TubLook3", endsAt = 1000 + 1500 } }
				)
			)
			UI.open("Helpers")
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HelpersWindow").choose("Your tub")
		end,
	},
	{
		"HelpersTabsTubBuy",
		function()
			for _, name in {
				"helpersWindow",
				"workers",
				"helperTabs",
				"builds",
				"tubBuilds",
				"dirtLevels",
				"buildCatalogue",
				"buildLines",
				"tubLook",
				"buildWindow",
			} do
				flag(name, true)
			end
			UI.setHelpers({}, true, true)
			UI.setHelperTub(
				tubView({ SecondTub = true, ThirdTub = true, TubLook1 = true, TubLook2 = true, TubLook3 = true }, 50000, nil)
			)
			UI.open("Helpers")
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HelpersWindow").choose("Your tub")
		end,
	},
	-- (helperLooks, issue 1747) The Helpers window with the outfit button on the hired helper's picture, then the
	-- look card: nine looks (Jo's own picture, the rest drawn as the stand-in in the gate) with Robin's chosen and the
	-- sky smock picked.
	{
		"HelpersLooks",
		function()
			flag("helpersWindow", true)
			flag("workers", true)
			flag("staffRename", true)
			flag("helperLooks", true)
			local HelperViewRules = UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
			local values = { WorkerLevel_Jo = 4, WorkerMode_Jo = "leaving" }
			UI.setHelpers(
				HelperViewRules.rows(function(name)
					return values[name]
				end, { Jo = "Captain Bubbles" }),
				true,
				true
			)
			UI.open("Helpers")
		end,
	},
	{
		"HelperLookCard",
		function()
			flag("helperLooks", true)
			UI.showHelperLook(
				"Jo",
				"Captain Bubbles",
				{ "Jo", "Sam", "Lou", "Ash", "Robin", "Noor", "Wren", "Max", "Remy" },
				"Robin",
				"Sky",
				true
			)
		end,
	},
	-- (helperTen, issue 1886) The Helpers window with ten levels: the widest Level up price (150,000), a top level
	-- helper and one mid way, with the stats lines and the pet boxes on, as dev has them.
	{
		"HelpersTen",
		function()
			hud(true)
			UI.setCoins(1240000)
			flag("helpersWindow", true)
			flag("workers", true)
			flag("pets", true)
			flag("helperPets", true)
			flag("helperStats", true)
			flag("helperTen", true)
			local HelperViewRules = UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
			local values = {
				WorkerLevel_Jo = 9,
				WorkerMode_Jo = "leaving",
				WorkerLevel_Sam = 10,
				WorkerLevel_Lou = 5,
			}
			UI.setPets({
				{ id = 1, kind = "Angler", star = 2, slot = "Jo1" },
			}, { Jo = true, Sam = true, Lou = true })
			UI.setHelpers(
				HelperViewRules.rows(function(name)
					return values[name]
				end, { Jo = "Captain Bubbles" }),
				true,
				true
			)
			UI.open("Helpers")
		end,
	},
	-- The Helpers window with the HUD behind it (issues 873 and 929, switch helperPets): a pet box starts each hired
	-- row (Jo's Angler, Sam's paw), the buttons stand 16 px apart, and the X clears the coin pill.
	{
		"HelpersPets",
		function()
			hud(true)
			UI.setCoins(1240)
			flag("helpersWindow", true)
			flag("workers", true)
			flag("pets", true)
			flag("helperPets", true)
			local HelperViewRules = UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
			local values = { WorkerLevel_Jo = 4, WorkerMode_Jo = "leaving", WorkerLevel_Sam = 1 }
			UI.setPets({
				{ id = 1, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 2, kind = "Ooze", star = 1 },
			}, { Jo = true, Sam = true })
			UI.setHelpers(
				HelperViewRules.rows(function(name)
					return values[name]
				end, { Jo = "Captain Bubbles" }),
				true,
				true
			)
			UI.open("Helpers")
		end,
	},
	-- (helperStats, issue 1248) each hired row says what its level gives and, in green, what the next adds; Lou at
	-- the top says so; the round pictures stay inside their rings.
	{
		"HelperStats",
		function()
			hud(true)
			UI.setCoins(1240)
			flag("helpersWindow", true)
			flag("workers", true)
			flag("pets", true)
			flag("helperPets", true)
			flag("helperStats", true)
			local HelperViewRules = UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
			local values = {
				WorkerLevel_Jo = 2,
				WorkerMode_Jo = "leaving",
				WorkerLevel_Sam = 1,
				WorkerLevel_Lou = 5,
			}
			UI.setPets(
				{ { id = 1, kind = "Angler", star = 2, slot = "Jo1" } },
				{ Jo = true, Sam = true, Lou = true }
			)
			UI.setHelpers(
				HelperViewRules.rows(function(name)
					return values[name]
				end, { Jo = "Captain Bubbles" }),
				true,
				true
			)
			UI.open("Helpers")
		end,
	},
	{
		"HelpersAll",
		function()
			flag("helpersWindow", true)
			flag("workers", true)
			local HelperViewRules = UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
			local values = {
				WorkerLevel_Jo = 2,
				WorkerMode_Jo = "dirtiest",
				WorkerLevel_Sam = 1,
				WorkerLevel_Lou = 5,
				WorkerMode_Lou = "rarest",
			}
			UI.setHelpers(
				HelperViewRules.rows(function(name)
					return values[name]
				end, { Sam = "Mister Whiskers" }),
				false,
				false
			)
			UI.open("Helpers")
		end,
	},
	-- The free gifts card (issue 730, switch freeRewards): the like asked and counting down, favourite done, play
	-- time to go; then the like and play gifts ready to claim.
	{
		"FreeGifts",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			UI.setGift({
				lit = true,
				favourite = true,
				group = false,
				claimed = false,
				free = {
					likeAsked = true,
					likeIn = 8,
					likeClaimed = false,
					played = 1260,
					playClaimed = false,
				},
			})
			UI.open("Gift")
		end,
	},
	{
		"FreeGiftsReady",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			UI.setGift({
				lit = true,
				favourite = false,
				group = false,
				claimed = false,
				free = {
					likeAsked = true,
					likeIn = 0,
					likeClaimed = false,
					played = 4000,
					playClaimed = false,
				},
			})
			UI.open("Gift")
		end,
	},
	-- The free reward board (issue 1111, switch groupVerify): Join, then Verify; the like apart below a divider. Before
	-- any tap, after a "not yet", inside the server's 10 s, with the crate gift, and with both gifts in.
	{
		"GiftVerify",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("groupVerify", true)
			UI.setGift({
				lit = true,
				favourite = false,
				group = false,
				claimed = false,
				free = {
					likeAsked = false,
					likeIn = 0,
					likeClaimed = false,
					played = 1260,
					playClaimed = false,
				},
				verify = "",
				coinsPaid = false,
			})
			UI.open("Gift")
		end,
	},
	-- The gift already theirs from before groupVerify (PR 1120: stage 1, GiftClaimed true, coins unpaid).
	{
		"GiftVerifyOwned",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("groupVerify", true)
			UI.setGift({
				lit = true,
				favourite = false,
				group = false,
				claimed = true,
				stage = 1,
				free = {
					likeAsked = false,
					likeIn = 0,
					likeClaimed = false,
					played = 1260,
					playClaimed = false,
				},
				verify = "",
				coinsPaid = false,
			})
			UI.open("Gift")
		end,
	},
	{
		"GiftVerifyNotYet",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("groupVerify", true)
			UI.setGift({
				lit = true,
				favourite = false,
				group = false,
				claimed = false,
				free = {
					likeAsked = false,
					likeIn = 0,
					likeClaimed = false,
					played = 1260,
					playClaimed = false,
				},
				verify = "notYet",
				coinsPaid = false,
			})
			UI.open("Gift")
		end,
	},
	{
		"GiftVerifyWait",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("groupVerify", true)
			UI.setGift({
				lit = true,
				favourite = false,
				group = true,
				claimed = false,
				free = {
					likeAsked = false,
					likeIn = 0,
					likeClaimed = false,
					played = 1260,
					playClaimed = false,
				},
				verify = "wait",
				coinsPaid = false,
			})
			UI.open("Gift")
		end,
	},
	{
		"GiftVerifyCrate",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("groupVerify", true)
			flag("giftCrate", true)
			UI.setGift({
				lit = true,
				favourite = false,
				group = false,
				claimed = false,
				free = {
					likeAsked = false,
					likeIn = 0,
					likeClaimed = false,
					played = 1260,
					playClaimed = false,
				},
				verify = "",
				coinsPaid = false,
			})
			UI.open("Gift")
		end,
	},
	{
		"GiftVerifyDone",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("groupVerify", true)
			UI.setGift({
				lit = true,
				favourite = false,
				group = true,
				claimed = true,
				free = {
					likeAsked = false,
					likeIn = 0,
					likeClaimed = true,
					played = 1260,
					playClaimed = false,
				},
				verify = "joined",
				coinsPaid = true,
			})
			UI.open("Gift")
		end,
	},
	-- The town stand's card (issues 2175 and 2176, switch townGift): 1 Like the game, 2 Join the group, Claim. Before
	-- any tap; then after a Claim without the group (like and join, then claim again).
	{
		"GiftTown",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("groupVerify", true)
			flag("giftCrate", true)
			flag("townGift", true)
			UI.setGift({
				lit = false,
				favourite = false,
				group = false,
				claimed = false,
				free = {
					likeAsked = false,
					likeIn = 0,
					likeClaimed = false,
					played = 600,
					playClaimed = false,
				},
				verify = "",
				coinsPaid = false,
				town = true,
			})
			UI.open("Gift")
		end,
	},
	{
		"GiftTownNotYet",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("groupVerify", true)
			flag("giftCrate", true)
			flag("townGift", true)
			UI.setGift({
				lit = false,
				favourite = false,
				group = false,
				claimed = false,
				free = {
					likeAsked = false,
					likeIn = 0,
					likeClaimed = false,
					played = 600,
					playClaimed = false,
				},
				verify = "notYet",
				coinsPaid = false,
				town = true,
			})
			UI.open("Gift")
		end,
	},
	-- The gift stand's card giving the gift crate (switch giftCrate, issue 859), with the free rewards rows.
	{
		"GiftCrate",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("giftCrate", true)
			UI.setGift({
				lit = true,
				favourite = true,
				group = true,
				claimed = false,
				free = {
					likeAsked = true,
					likeIn = 0,
					likeClaimed = false,
					played = 4000,
					playClaimed = false,
				},
			})
			UI.open("Gift")
		end,
	},
	-- giftGroupOnly (issue 1068): the welcome gifts need the group join alone; the favourite row is a plain ask.
	{
		"GiftGroupOnly",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("giftCrate", true)
			flag("giftFlow", true)
			flag("giftGroupOnly", true)
			game:GetService("Players").LocalPlayer:SetAttribute("GiftStage", 1)
			UI.setGift({
				lit = true,
				favourite = false,
				group = false,
				claimed = false,
				groupOnly = true,
				free = {
					likeAsked = false,
					likeIn = 0,
					likeClaimed = false,
					played = 500,
					playClaimed = false,
				},
			})
			UI.open("Gift")
		end,
	},
	-- The gift stand in stages (switch giftFlow, issue 968): the welcome gifts with one Claim all, then the playtime gift.
	{
		"GiftWelcome",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("giftCrate", true)
			flag("giftFlow", true)
			game:GetService("Players").LocalPlayer:SetAttribute("GiftStage", 1)
			UI.setGift({
				lit = true,
				favourite = true,
				group = false,
				claimed = false,
				free = {
					likeAsked = false,
					likeIn = 0,
					likeClaimed = false,
					played = 500,
					playClaimed = false,
				},
			})
			UI.open("Gift")
		end,
	},
	{
		"GiftPlaytime",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("giftCrate", true)
			flag("giftFlow", true)
			game:GetService("Players").LocalPlayer:SetAttribute("GiftStage", 2)
			UI.setGift({
				lit = true,
				favourite = true,
				group = true,
				claimed = true,
				free = {
					likeAsked = false,
					likeIn = 0,
					likeClaimed = false,
					played = 1260,
					playClaimed = false,
				},
			})
			UI.open("Gift")
		end,
	},
	-- The like how-to (switch likeHowTo, issue 869): Like was just tapped on the open welcome gifts card.
	{
		"LikeHowTo",
		function()
			flag("giftStand", true)
			flag("pets", true)
			flag("freeRewards", true)
			flag("giftCrate", true)
			flag("giftFlow", true)
			flag("likeHowTo", true)
			game:GetService("Players").LocalPlayer:SetAttribute("GiftStage", 1)
			local function gift(asked: boolean)
				UI.setGift({
					lit = true,
					favourite = true,
					group = false,
					claimed = false,
					free = {
						likeAsked = asked,
						likeIn = 0,
						likeClaimed = false,
						played = 500,
						playClaimed = false,
					},
				})
			end
			gift(false)
			UI.open("Gift")
			gift(true)
		end,
	},
	-- The leave lines (issue 726, switch leaveLines) at their longest, as Roblox's menu opens over the HUD.
	{
		"LeaveLines",
		function()
			hud(true)
			UI.setCoins(1240)
			UI.setLeaveLines(
				"Your helpers fill the tip jar while you're away!",
				"Come back tomorrow for day 2: Good crate!"
			)
			UI.showLeaveLines(true)
		end,
	},
	-- leaveScreen (issue 1569): the clean leave screen, both sides at their longest, then the visit side alone.
	{
		"LeaveScreen",
		function()
			hud(true)
			UI.setCoins(1240)
			UI.setLeaveScreen(true, "+1,234,567", "Tip jar: up to +1,350")
			UI.showLeaveLines(true)
		end,
	},
	{
		"LeaveScreenVisitOnly",
		function()
			hud(true)
			UI.setCoins(1240)
			UI.setLeaveScreen(true, "+820", nil)
			UI.showLeaveLines(true)
		end,
	},
	-- Every HUD button at once, Helpers among them, at its widest: the row must stay on the screen.
	{
		"HudAllButtons",
		function()
			hud(true)
			UI.setCoins(999999)
			for _, name in
				{
					"catIndexWindow",
					"petsWindow",
					"helpersWindow",
					"workers",
					"checkinCard",
					"quests",
					"passes",
				}
			do
				flag(name, true)
			end
			flag("settingsCard", true)
			flag("starterPack", true)
			local player = game:GetService("Players").LocalPlayer
			player:SetAttribute("WorkerLevel_Jo", 1)
			player:SetAttribute("QuestsOpen", true)
			player:SetAttribute("StarterEndsAt", 1)
		end,
	},
	-- The tidy HUD (issues 738 and 739, switch hudTidy): Shop, Pets, Quests and More in a 2 by 2 grid, the coins on
	-- a pill with the friend tag, the waiting faces gone, and the starter pack's side ad with its struck total and
	-- saving. HudTidyMore: the More tray open. HudTidyNoPrice: a pass price missing, so no struck total or saving.
	{
		"HudTidy",
		function()
			allButtons(true)
		end,
	},
	{
		"HudTidyMore",
		function()
			allButtons(true)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
				.openTray()
		end,
	},
	-- (tipTray) the More tray opened while the opening's tip line shows: the tip steps away, so the tray's top row is clear
	{
		"HudTidyMoreTip",
		function()
			allButtons(true)
			flag("tutorialTip", true)
			flag("tipTray", true)
			UI.setTip({ step = 1, total = 3, say = "Open the box" })
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
				.openTray()
		end,
	},
	{
		"HudTidyNoPrice",
		function()
			allButtons(false)
		end,
	},
	-- (hudQuick, issue 2193) the quick menu: Shop, Build, Cats, Helpers and Claim as pictures on the left (3 across on
	-- a short screen, so it stays above the thumbstick), Quests, Daily and the gear as pills in Roblox's top bar row, a
	-- red "!" on Claim and a note dot on Daily. HudQuickTabs: the Shop open with Supplies as its picture tab.
	{
		"HudQuick",
		function()
			allButtons(true)
			flag("hudQuick", true)
			flag("playGifts", true)
			flag("spaSupplies", true)
			local side =
				UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
			side.setOffered("PlayGifts", true)
			side.setAlert("PlayGifts", true)
			side.setNote("Checkin", "Day 3")
		end,
	},
	{
		"HudQuickTabs",
		function()
			allButtons(true)
			flag("hudQuick", true)
			flag("spaSupplies", true)
			UI.open("Shop")
		end,
	},
	-- starterCard (issue 1080): the dark card with one big picture, the price and the round "i"; then with the pack's
	-- own price not known yet ("See the pack", no struck total).
	{
		"HudStarterCard",
		function()
			allButtons(true)
			flag("starterCard", true)
		end,
	},
	{
		"HudStarterCardNoPrice",
		function()
			allButtons(false)
			flag("starterCard", true)
			local StarterViewRules = UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
			UI.setStarter(
				StarterViewRules.items(function(): unknown
					return nil
				end),
				nil,
				os.time() + 44 * 3600
			)
		end,
	},
	-- starterPet (issue 1090): Midas is the card's big picture, with gold rays behind him.
	{
		"HudStarterPet",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
		end,
	},
	-- starterFloat (issue 1119): no card, a bigger floating Midas with outlined words; then with no price known yet.
	{
		"HudStarterFloat",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterFloat", true)
		end,
	},
	-- adInfoClear (issue 1293): the round "i" clears the SAVE tag in each look, with the jump clearance on too.
	{
		"HudStarterInfoClear",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("adInfoClear", true)
			flag("adJumpClear", true)
		end,
	},
	{
		"HudStarterFloatInfoClear",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterFloat", true)
			flag("adInfoClear", true)
			flag("adJumpClear", true)
		end,
	},
	-- starterStrip: a small picture of each item under the big one, card and floating, with the clearances on.
	{
		"HudStarterStrip",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterStrip", true)
			flag("adInfoClear", true)
			flag("adJumpClear", true)
		end,
	},
	{
		"HudStarterFloatStrip",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterFloat", true)
			flag("starterStrip", true)
			flag("adInfoClear", true)
			flag("adJumpClear", true)
		end,
	},
	{
		"HudStarterFloatNoPrice",
		function()
			allButtons(false)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterFloat", true)
		end,
	},
	-- The pack's own price not known (a local Studio place): no ad, never Midas over an empty space.
	{
		"HudStarterFloatNoPack",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterFloat", true)
			local StarterViewRules = UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
			UI.setStarter(
				StarterViewRules.items(function(): unknown
					return nil
				end),
				nil,
				os.time() + 44 * 3600
			)
		end,
	},
	-- A save that owns one of the pack's passes: no ad at all (Derek 2026-11-27: gone for good after purchase).
	{
		"HudStarterFloatOwned",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterFloat", true)
			game:GetService("Players").LocalPlayer:SetAttribute("Pass_DoubleCoins", true)
		end,
	},
	-- With Suds's bubble up: on a short screen the ad steps aside, so the X is never by its price (Sync on 1125).
	{
		"HudStarterFloatBubble",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterFloat", true)
			flag("sudsBubble", true)
			local BubbleRules = UIShim.require("ReplicatedStorage.Shared.BubbleRules")
			UI.showBubble(BubbleRules.get("firstCustomer"))
		end,
	},
	-- buildTrack (issue 1511): the running builds as pills under the side buttons (beside them on a short screen): one
	-- running, two running, and one ready (deep green, "Tap to finish").
	{
		"HudBuildTrack",
		function()
			allButtons(true)
			flag("buildTrack", true)
			UI.setBuildTrack({ station = { item = "ThirdTub", endsAt = os.time() + 130 } }, 0)
		end,
	},
	{
		"HudBuildTrackTwo",
		function()
			allButtons(true)
			flag("buildTrack", true)
			UI.setBuildTrack({
				station = { item = "ThirdTub", endsAt = os.time() + 130 },
				room = { item = "VipRoom", endsAt = os.time() + 5400 },
			}, 0)
		end,
	},
	{
		"HudBuildTrackReady",
		function()
			allButtons(true)
			flag("buildTrack", true)
			UI.setBuildTrack(
				{ room = { item = "VipRoom", endsAt = os.time() + 5400 } },
				0,
				{ "ThirdTub" }
			)
		end,
	},
	-- playGifts (issue 2157): the play gifts present sits clear of the build pills (below them, or beside them when
	-- the screen is too short), and its card opens as a UI window.
	{
		"HudPlayGiftWithPills",
		function()
			allButtons(true)
			flag("buildTrack", true)
			UI.setBuildTrack({
				station = { item = "ThirdTub", endsAt = os.time() + 130 },
				room = { item = "VipRoom", endsAt = os.time() + 5400 },
			}, 0)
			local ladder =
				UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
			ladder.setShown(true)
			ladder.set(400, 0)
		end,
	},
	{
		"PlayGiftsCard",
		function()
			allButtons(true)
			local ladder =
				UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
			ladder.setShown(true)
			ladder.set(400, 0)
			UI.open("PlayGifts")
		end,
	},
	-- buildPin (issue 1591): no pills at the side; the Build button's badge (tools while building, a green tick once
	-- ready), and the Build window with the running builds pinned at its top (one running and one ready).
	{
		"HudBuildPin",
		function()
			allButtons(true)
			flag("buildTrack", true)
			flag("buildPin", true)
			UI.setBuildTrack({ station = { item = "ThirdTub", endsAt = os.time() + 130 } }, 0)
		end,
	},
	{
		"HudBuildPinReady",
		function()
			allButtons(true)
			flag("buildTrack", true)
			flag("buildPin", true)
			UI.setBuildTrack(
				{ room = { item = "VipRoom", endsAt = os.time() + 5400 } },
				0,
				{ "ThirdTub" }
			)
		end,
	},
	-- buildNudge (issue 1744): the Build window open with a finished build pinned: gold edge and the paw.
	{
		"BuildNudge",
		function()
			allButtons(true)
			flag("buildTrack", true)
			flag("buildPin", true)
			flag("buildNudge", true)
			UI.setBuildTrack(
				{ room = { item = "VipRoom", endsAt = os.time() + 5400 } },
				0,
				{ "ThirdTub" }
			)
			UI.open("Build")
		end,
	},
	-- busyOffer (issue 1741): the Build window with a build running and the calm "Your builder is busy" line.
	{
		"BuildBusyOffer",
		function()
			allButtons(true)
			flag("buildTrack", true)
			flag("buildPin", true)
			flag("busyOffer", true)
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds(
				{ station = { item = "ThirdTub", endsAt = 1000 + 1500 } },
				{ SecondTub = true },
				1000,
				isOn
			)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			UI.setBuild(
				builds,
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.setBuildTrack({ station = { item = "ThirdTub", endsAt = os.time() + 130 } }, 0)
			UI.setBuildOffer(BuildViewRules.busyOffer(builds, 1, isOn))
			UI.open("Build")
		end,
	},
	{
		"BuildBusyOfferLine", -- no tabs: the calm line first in the list
		function()
			for _, name in
				{
					"busyOffer",
					"buildWindow",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds(
				{ station = { item = "ThirdTub", endsAt = 1000 + 1500 } },
				{ SecondTub = true },
				1000,
				isOn
			)
			UI.setBuild(
				builds,
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.setBuildOffer(BuildViewRules.busyOffer(builds, 1, isOn))
			UI.open("Build")
		end,
	},
	-- hotelMenu (issue 1717): the Build window opened from the Cat Hotel's door, its row lit in gold.
	{
		"BuildLit",
		function()
			for _, name in
				{
					"hotelMenu",
					"catHotel",
					"expansionDoor",
					"buildWindow",
					"buildTabs",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			UI.setBuild(
				BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn),
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.lightBuild("build", "CatHotel")
		end,
	},
	-- showLit (issue 1811): Show me opens Build on the tool the card is about.
	{
		"BuildLitSoap",
		function()
			for _, name in
				{
					"hotelMenu",
					"catHotel",
					"expansionDoor",
					"buildWindow",
					"buildTabs",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			UI.setBuild(
				BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn),
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "none"
				end, "Ribbon")
			)
			UI.lightBuild("tool", "BubbleSoap")
		end,
	},
	-- buildTabPics (issue 1716): pictures on the tabs and "Buildings", with the busy pill beside them (the widest row).
	{
		"BuildTabPics",
		function()
			allButtons(true)
			flag("buildTrack", true)
			flag("buildPin", true)
			flag("busyOffer", true)
			flag("buildTabPics", true)
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds(
				{ station = { item = "ThirdTub", endsAt = 1000 + 1500 } },
				{ SecondTub = true },
				1000,
				isOn
			)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			builds[#builds].group = "decor"
			UI.setBuild(
				builds,
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.setBuildTrack({ station = { item = "ThirdTub", endsAt = os.time() + 130 } }, 0)
			UI.setBuildOffer(BuildViewRules.busyOffer(builds, 1, isOn))
			UI.open("Build")
		end,
	},
	-- indexCalm (issues 1873 to 1876): one height on every page, the bonuses line on All only, a red "!" on tabs with a
	-- step to claim, and Special in its own pink
	{
		"CatIndexCalmAll",
		function()
			hud(true)
			UI.setCoins(999999)
			for _, name in
				{
					"catIndexWindow",
					"catIndexTidy",
					"moreCats",
					"indexScroll",
					"indexMilestones",
					"indexNext",
					"indexBonus",
					"specialVisitors",
					"indexCalm",
				}
			do
				flag(name, true)
			end
			local IndexMilestones = UIShim.require("ReplicatedStorage.Shared.IndexMilestones")
			local entries = indexMilestoneEntries(26)
			local claims = {
				["Index.third"] = true,
				["Common.half"] = true,
				["Common.all"] = true,
				["Uncommon.all"] = true,
			}
			UI.setIndex(entries, {}, 3)
			UI.setIndexMilestones(
				indexMilestoneRows(entries, claims),
				IndexMilestones.bonusLines(claims)
			)
			UI.open("CatIndex")
			UI.showIndexPage("All")
		end,
	},
	{
		"CatIndexCalmRare",
		function()
			hud(true)
			UI.setCoins(999999)
			for _, name in
				{
					"catIndexWindow",
					"catIndexTidy",
					"moreCats",
					"indexScroll",
					"indexMilestones",
					"indexNext",
					"indexBonus",
					"specialVisitors",
					"indexCalm",
				}
			do
				flag(name, true)
			end
			local IndexMilestones = UIShim.require("ReplicatedStorage.Shared.IndexMilestones")
			local entries = indexMilestoneEntries(26)
			local claims = {
				["Index.third"] = true,
				["Common.half"] = true,
				["Common.all"] = true,
				["Uncommon.all"] = true,
			}
			UI.setIndex(entries, {}, 3)
			UI.setIndexMilestones(
				indexMilestoneRows(entries, claims),
				IndexMilestones.bonusLines(claims)
			)
			UI.open("CatIndex")
			UI.showIndexPage("Rare")
		end,
	},
	-- buildPrice (issue 1888): the coin and the price inside each Build and Buy button
	{
		"BuildPrice",
		function()
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
					"buildRead",
					"buildPrice",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			UI.setCoins(5000)
			UI.setBuild(
				BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn),
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.open("Build")
		end,
	},
	-- slotPics (issues 1893 and 1862): the slot rows say their pets' bonuses as pictures with numbers, and a pet box is
	-- filled with its pet's rarity colour
	{
		"PetsSlotPics",
		function()
			for _, name in
				{
					"petsWindow",
					"petLines",
					"petSingles",
					"petBreakdown",
					"petPerks",
					"bonusPics",
					"slotPics",
				}
			do
				flag(name, true)
			end
			UI.setPets({
				{ id = 1, kind = "Blaze", star = 2, slot = "player" },
				{ id = 2, kind = "Clover", star = 1 },
				{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 5, kind = "Ooze", star = 1, slot = "Sam1" },
				{ id = 8, kind = "Ghost", star = 1 },
			}, { Jo = true, Sam = true })
			UI.open("Pets")
		end,
	},
	-- (crateKinds, issue 1892) Garden and Royal pets in the Pets window: each tile and slot row says the pet's one
	-- power ("+12% wash", "+10% rare") in place of tips, beside the player and beside a helper. The same switches as
	-- PetsSlotPics, so nothing new stays on after it.
	{
		"PetsPower",
		function()
			for _, name in
				{
					"petsWindow",
					"petLines",
					"petSingles",
					"petBreakdown",
					"petPerks",
					"bonusPics",
					"slotPics",
				}
			do
				flag(name, true)
			end
			UI.setPets({
				{ id = 1, kind = "Solstice", star = 2, slot = "player" },
				{ id = 2, kind = "Sprout", star = 1 },
				{ id = 4, kind = "Lotus", star = 1, slot = "Jo1" },
				{ id = 5, kind = "Queen", star = 1, slot = "Sam1" },
				{ id = 8, kind = "Duchess", star = 3 },
				{ id = 9, kind = "Clover", star = 1 },
			}, { Jo = true, Sam = true })
			UI.open("Pets")
		end,
	},
	-- dayLower (issue 1866): the gold day line a little lower in the top bar row
	{
		"DayLineLower",
		function()
			flag("dayEvents", true)
			flag("dayTheme", true)
			flag("dayLower", true)
			allButtons(true)
			hud(true)
			UI.setCoins(999999)
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local now = workspace:GetServerTimeNow()
			ReplicatedStorage:SetAttribute("DayEvent", "BowDay")
			ReplicatedStorage:SetAttribute("DayEventEnds", now + 12 * 60)
			ReplicatedStorage:SetAttribute("DayEventNext", "QuickWash")
			ReplicatedStorage:SetAttribute("DayEventNextAt", now + 17 * 60)
		end,
	},
	-- fuseSoft (issue 1872): the Fuse button as a small cream pill
	{
		"PetsFuseSoft",
		function()
			flag("fuseShow", true)
			flag("fuseSoft", true)
			flag("petsWindow", true)
			flag("petLines", true)
			flag("equipBest", true)
			flag("petsTidy", true)
			UI.setPets({
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 2, kind = "Clover", star = 1 },
				{ id = 3, kind = "Clover", star = 1 },
				{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 7, kind = "Blaze", star = 3 },
			}, { Jo = true })
			UI.open("Pets")
		end,
	},
	-- supplyShop (issue 1884): the new prices, the Silk Ribbon for sale, and Use on a row with none held
	{
		"SuppliesShop",
		function()
			flag("spaSupplies", true)
			flag("supplyRow", true)
			flag("supplyShop", true)
			UI.setSupplies(
				{ BubbleShampoo = 7, SpeedySoap = 99, SilkRibbon = 0, CatnipBomb = 0 },
				"BubbleShampoo",
				{
					{ rarity = "Rare", percent = 71.4 },
					{ rarity = "Epic", percent = 21.4 },
					{ rarity = "Legendary", percent = 7.2 },
				},
				999999
			)
			UI.open("Supplies")
		end,
	},
	-- busyBuy: the pass price on the "2 builders" pill when the row has room
	{
		"BuildBusyPrice",
		function()
			allButtons(true)
			flag("buildTrack", true)
			flag("buildPin", true)
			flag("busyOffer", true)
			flag("buildTabPics", true)
			flag("busyBuy", true)
			game:GetService("ReplicatedStorage"):SetAttribute("PassPrice_SecondBuilder", 149)
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds(
				{ station = { item = "ThirdTub", endsAt = 1000 + 1500 } },
				{ SecondTub = true },
				1000,
				isOn
			)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			builds[#builds].group = "decor"
			UI.setBuild(
				builds,
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.setBuildTrack({ station = { item = "ThirdTub", endsAt = os.time() + 130 } }, 0)
			UI.setBuildOffer(BuildViewRules.busyOffer(builds, 1, isOn))
			UI.open("Build")
		end,
	},
	-- starterStay (issue 1510): with the quest tracker showing, a phone held sideways has no room for the ad under it, so
	-- the ad sits beside the tracker instead of hiding; on a tall screen it stays under the tracker as before.
	{
		"HudStarterStayTracker",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterFloat", true)
			flag("adJumpClear", true)
			flag("questTracker", true)
			flag("starterStay", true)
			local QuestViewRules = UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
			UI.setQuests(
				QuestViewRules.clean({
					{
						id = "wash5",
						text = "Wash 5 customer cats",
						goal = 5,
						progress = 5,
						coins = 50,
						done = true,
					},
					{
						id = "dirty2",
						text = "Wash 2 cats at dirt level 3 or 4",
						goal = 20,
						progress = 12,
						coins = 60,
					},
					{
						id = "threeStars",
						text = "Get 3 stars on 20 customer cats today",
						goal = 20,
						progress = 3,
						coins = 80,
					},
				}),
				false,
				false
			)
		end,
	},
	-- starterStay: over a counter card or its cat the ad is see-through and takes no taps, instead of hiding.
	{
		"HudStarterStayCover",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterFloat", true)
			flag("starterClear", true)
			flag("starterStay", true)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.StarterAd")
				.setCover(true)
		end,
	},
	-- starterSolid (issue 1578): the same counter card under the ad, and the ad stays solid and keeps its tap.
	{
		"HudStarterSolidCover",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterPet", true)
			flag("starterFloat", true)
			flag("starterClear", true)
			flag("starterStay", true)
			flag("starterSolid", true)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.StarterAd")
				.setCover(true)
		end,
	},
	-- coinOffer (issue 1807): the launch coin offer in the side ad spot. 2x Coins as a card with its struck regular
	-- price, 2x Coins floating with no sale, then 3x Coins once 2x is owned.
	{
		"HudCoinOffer",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("coinOffer", true)
			UI.setCoinOffer(true, {
				key = "DoubleCoins",
				icon = "ShopCoins2x",
				title = "2x Coins",
				price = 10,
				was = 50,
			})
		end,
	},
	{
		"HudCoinOfferFloat",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterFloat", true)
			flag("starterStay", true)
			flag("coinOffer", true)
			UI.setCoinOffer(true, {
				key = "DoubleCoins",
				icon = "ShopCoins2x",
				title = "2x Coins",
				price = 10,
			})
		end,
	},
	{
		"HudCoinOfferTriple",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("starterFloat", true)
			flag("starterStay", true)
			flag("coinOffer", true)
			UI.setCoinOffer(true, {
				key = "TripleCoins",
				icon = "ShopCoins3x",
				title = "3x Coins",
				price = 50,
				was = 100,
			})
		end,
	},
	-- coinOffer with nothing left to offer: the side spot is empty, the Starter Pack's ad does not come back.
	{
		"HudCoinOfferNone",
		function()
			allButtons(true)
			flag("starterCard", true)
			flag("coinOffer", true)
			UI.setCoinOffer(true, nil)
		end,
	},
	-- starterNoClock (issue 1069): the starter ad's chip says "New player offer" instead of the time left.
	{
		"HudStarterNoClock",
		function()
			allButtons(true)
			flag("starterNoClock", true)
			UI.setSideNote("Starter", "New player offer")
		end,
	},
	-- Build and upgrades (issue 751, switch buildWindow): a tub built, one building, the rest waiting, then the
	-- tools and the next bow; on a phone the list scrolls.
	{
		"Build",
		function()
			for _, name in
				{ "buildWindow", "builds", "toolsBoard", "bowTiers", "tubBuilds", "dirtLevels" }
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			UI.setBuild(
				BuildViewRules.builds(
					{ station = { item = "ThirdTub", endsAt = 1000 + 1500 } },
					{ SecondTub = true },
					1000,
					isOn
				),
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.open("Build")
		end,
	},
	-- switch tierSlots (issue 1223): the tubs as one "Tub upgrade" slot building its third, the bow as "Bow upgrade"
	{
		"BuildTiers",
		function()
			for _, name in
				{
					"buildWindow",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
					"tierSlots",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			UI.setBuild(
				BuildViewRules.builds({}, { SecondTub = true, BrushTable = true }, 1000, isOn),
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Satin")
			)
			UI.open("Build")
		end,
	},
	-- buildTabs (issue 1392): the Build tab chosen, with a decor row giving a Decor tab; then the Upgrades tab on a
	-- short phone, the dot on each tab with a Buy the player can afford.
	{
		"BuildTabs",
		function()
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds(
				{ station = { item = "ThirdTub", endsAt = 1000 + 1500 } },
				{ SecondTub = true },
				1000,
				isOn
			)
			builds[#builds].group = "decor"
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			UI.setBuild(
				builds,
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.open("Build")
		end,
	},
	-- builtGone (issue 1990): finished rows leave the list; then a tab with everything built shows one card
	{
		"BuildGone",
		function()
			for _, name in
				{ "buildWindow", "buildTabs", "builds", "tubBuilds", "dirtLevels", "builtGone" }
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn)
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			UI.setBuild(builds, {})
			UI.open("Build")
		end,
	},
	{
		"BuildCaughtUp",
		function()
			for _, name in
				{ "buildWindow", "buildTabs", "builds", "tubBuilds", "dirtLevels", "builtGone" }
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn)
			for _, row in builds do
				row.state, row.say, row.action = "done", "Built", nil
			end
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			UI.setBuild(builds, {})
			UI.open("Build")
		end,
	},
	-- buildLines (issue 1864): one row a line with its dots, the Second Tub built so the Rinser is open, and the
	-- Spa Sign and the Cat Hotel locked behind the Counter and the Third Tub (dark, a lock and that build's picture)
	{
		"BuildLines",
		function()
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"buildTabPics",
					"buildRead",
					"buildPrice",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
					"buildCatalogue",
					"tierSlots",
					"bigSteps",
					"doorSign",
					"rinser",
					"catHotel",
					"expansionDoor",
					"buildLines",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local BuildTabRules = UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds(
				{},
				{ SecondTub = true, Rinser1 = true },
				1000,
				isOn
			)
			for _, row in builds do
				if BuildTabRules.DECOR_IDS[row.id] then
					row.group = "decor"
				end
			end
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			UI.setBuild(
				builds,
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.open("Build")
		end,
	},
	-- spaTiers (issue 1989): the tier row leads with its badge, a lock and the pictures of the builds it still waits
	-- for (the Second Tub is built: the Counter and the seats are left), and every later section's row is dark with
	-- a lock and its tier's badge. Scenes.close turns the switch off again.
	{
		"BuildSpaTiers",
		function()
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"buildTabPics",
					"buildRead",
					"buildPrice",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
					"buildCatalogue",
					"tierSlots",
					"bigSteps",
					"doorSign",
					"rinser",
					"waitSeats",
					"catHotel",
					"expansionDoor",
					"buildLines",
					"spaTiers",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local BuildTabRules = UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn)
			for _, row in builds do
				if BuildTabRules.DECOR_IDS[row.id] then
					row.group = "decor"
				end
			end
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			UI.setBuildOld(nil)
			UI.setBuild(
				builds,
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.open("Build")
		end,
	},
	-- tubLook (issue 1864): a tier 2 spa with the Third Tub and Wood Tubs built. The Tub look row offers Porcelain
	-- Tubs with its picture and the coins it adds to every wash; Marble waits behind the tier 3 badge after it.
	{
		"BuildTubLook",
		function()
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"buildTabPics",
					"buildRead",
					"buildPrice",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
					"buildCatalogue",
					"tierSlots",
					"bigSteps",
					"doorSign",
					"rinser",
					"waitSeats",
					"catHotel",
					"expansionDoor",
					"buildLines",
					"spaTiers",
					"tubLook",
					"buildBits",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local BuildTabRules = UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds({}, {
				SecondTub = true,
				Counter1 = true,
				WaitSeats1 = true,
				SpaTier2 = true,
				ThirdTub = true,
				TubLook1 = true,
			}, 5000, isOn)
			for _, row in builds do
				if BuildTabRules.DECOR_IDS[row.id] then
					row.group = "decor"
				end
			end
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			UI.setBuildOld(nil)
			UI.setBuild(
				builds,
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.open("Build")
		end,
	},
	-- counterSteps (issues 1864 and 1890): the Counter row says the cats its next step lets wait. Named to run after
	-- every other Build scene (scenes run in name order in one state), so its switch reaches none of them.
	{
		"BuildWaitCats",
		function()
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"buildTabPics",
					"buildRead",
					"buildPrice",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
					"buildCatalogue",
					"tierSlots",
					"bigSteps",
					"doorSign",
					"rinser",
					"catHotel",
					"expansionDoor",
					"buildLines",
					"counterSteps",
				}
			do
				flag(name, true)
			end
			flag("buildPark", false)
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local BuildTabRules = UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds({}, { Counter1 = true }, 1000, isOn)
			for _, row in builds do
				if BuildTabRules.DECOR_IDS[row.id] then
					row.group = "decor"
				end
			end
			for index, row in builds do
				if row.id == "Counter2" then -- the Counter row first, so it is in view
					table.insert(builds, 1, table.remove(builds, index) :: any)
					break
				end
			end
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			UI.setBuildOld(nil)
			UI.setBuild(
				builds,
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.open("Build")
		end,
	},
	-- buildBits (issue 1864): each row's "what it does" line as pictures with digits: the Counter row a paw with
	-- "4 → 5" and a coin with its tips, a tub its picture with "1 → 2" and a coin "+2", the bow a coin "+2 → +4".
	-- BuildOld, the next scene, turns the switch off again.
	{
		"BuildBits",
		function()
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"buildTabPics",
					"buildRead",
					"buildPrice",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
					"buildCatalogue",
					"tierSlots",
					"bigSteps",
					"doorSign",
					"rinser",
					"catHotel",
					"expansionDoor",
					"buildLines",
					"counterSteps",
					"buildBits",
				}
			do
				flag(name, true)
			end
			flag("buildPark", false)
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local BuildTabRules = UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds({}, { Counter1 = true }, 1000, isOn)
			for _, row in builds do
				if BuildTabRules.DECOR_IDS[row.id] then
					row.group = "decor"
				end
			end
			for index, row in builds do
				if row.id == "Counter2" then -- the Counter row first, so it is in view
					table.insert(builds, 1, table.remove(builds, index) :: any)
					break
				end
			end
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			UI.setBuildOld(nil)
			UI.setBuild(
				builds,
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.open("Build")
		end,
	},
	-- buildPark (issue 1939): the same window for a save that built two parked builds: they are not rows, and one
	-- line under the rows says the bonuses it keeps
	{
		"BuildOld",
		function()
			flag("buildBits", false)
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"buildTabPics",
					"buildRead",
					"buildPrice",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
					"buildCatalogue",
					"tierSlots",
					"bigSteps",
					"doorSign",
					"rinser",
					"catHotel",
					"expansionDoor",
					"buildLines",
					"towelRack",
					"buildPark",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local BuildTabRules = UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			local builds = BuildViewRules.builds(
				{},
				{ SecondTub = true, Rinser1 = true, TowelRack = true, FrontGarden = true },
				1000,
				isOn
			)
			for _, row in builds do
				if BuildTabRules.DECOR_IDS[row.id] then
					row.group = "decor"
				end
			end
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Build")
			UI.setBuildOld(BuildViewRules.oldBuilds({ TowelRack = true, FrontGarden = true }, isOn))
			UI.setBuild(
				{ builds[1] }, -- one row, so the line under the rows is in view
				BuildViewRules.upgrades(isOn, function(id: string): boolean
					return id == "BubbleSoap"
				end, "Ribbon")
			)
			UI.open("Build")
		end,
	},
	{
		"BuildTabsUpgrades",
		function()
			for _, name in
				{
					"buildWindow",
					"buildTabs",
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
				}
			do
				flag(name, true)
			end
			local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
			local function isOn(name: string): boolean
				return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
					== true
			end
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose("Upgrades")
			UI.setBuild(
				BuildViewRules.markShort(
					BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn),
					5000
				),
				BuildViewRules.markShort(
					BuildViewRules.upgrades(isOn, function(id: string): boolean
						return id == "BubbleSoap"
					end, "Ribbon"),
					5000
				)
			)
			UI.open("Build")
		end,
	},
	-- The quest book (issue 516, switch quests): one daily done, the weekly crate one of three, then a short week.
	{
		"Quests",
		function()
			flag("quests", true)
			flag("crateWindow", true)
			local QuestViewRules = UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
			UI.setQuests(
				QuestViewRules.clean({
					{
						id = "wash5",
						text = "Wash 5 customer cats",
						goal = 5,
						progress = 5,
						coins = 50,
						done = true,
					},
					{
						id = "dirty2",
						text = "Wash 2 cats at dirt level 3 or 4",
						goal = 2,
						progress = 1,
						coins = 60,
					},
					{
						id = "wStars20",
						text = "Get 3 stars on 20 cats",
						goal = 20,
						progress = 20,
						coins = 300,
						weekly = true,
						done = true,
					},
					{
						id = "wSpecial2",
						text = "Wash 2 special visitors' cats",
						goal = 2,
						progress = 1,
						coins = 300,
						weekly = true,
					},
					{
						id = "wDirt4x10",
						text = "Wash 10 cats at dirt level 4",
						goal = 10,
						progress = 4,
						coins = 300,
						weekly = true,
					},
				}),
				false,
				true
			)
			UI.open("Quests")
		end,
	},
	{
		"QuestsTaken",
		function()
			flag("quests", true)
			local QuestViewRules = UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
			UI.setQuests(
				QuestViewRules.clean({
					{
						id = "bow3",
						text = "Put a bow on 3 cats",
						goal = 3,
						progress = 0,
						coins = 40,
					},
					{
						id = "early2",
						text = "Take 2 cats early",
						goal = 2,
						progress = 2,
						coins = 40,
						done = true,
					},
					{
						id = "wSpecial2",
						text = "Wash 2 special visitors' cats",
						goal = 2,
						progress = 2,
						coins = 300,
						weekly = true,
						done = true,
					},
				}),
				true,
				false
			)
			UI.open("Quests")
		end,
	},
	-- The check in card (issue 517, switch checkinCard): the first day ready, then day 2's good crate with day 1
	-- ticked, then nothing waiting after day 3.
	{
		"Checkin",
		function()
			flag("checkinCard", true)
			UI.setCheckin(1, 0, true)
			UI.open("Checkin")
		end,
	},
	-- (checkinPlus, issue 1365) Design's new card at week count 1.5 on day 3: "Lucky Hour" in full, and day 7 with
	-- its coins.
	{
		"CheckinPlus",
		function()
			flag("checkinCard", true)
			flag("checkinPlus", true)
			game:GetService("Players").LocalPlayer:SetAttribute("CheckinWeek", 1.5)
			UI.setCheckin(3, 2, true)
			UI.open("Checkin")
		end,
	},
	-- (checkinShow, issue 1737) the card with bigger pictures on a glow, the plain line under each gift, the corner
	-- ticks on the days taken and day 7 as the big prize: day 5 waiting, then a full card
	{
		"CheckinShow",
		function()
			flag("checkinCard", true)
			flag("checkinPlus", true)
			flag("checkinShow", true)
			UI.setCheckin(5, 4, true)
			UI.open("Checkin")
		end,
	},
	-- (checkinBest, issue 1937) the newest list on the same card: supplies and saved Finish nows, day 3 waiting
	{
		"CheckinBest",
		function()
			flag("checkinCard", true)
			flag("checkinShow", true)
			flag("checkinBest", true)
			UI.setCheckin(3, 2, true)
			UI.open("Checkin")
		end,
	},
	-- (checkinToday, issue 1937) today's yellow tile with its tag, the Next tile and the dimmed days taken
	{
		"CheckinToday",
		function()
			flag("checkinCard", true)
			flag("checkinPlus", true)
			flag("checkinShow", true)
			flag("checkinToday", true)
			UI.setCheckin(3, 2, true)
			UI.open("Checkin")
		end,
	},
	{
		"CheckinTodayWait",
		function()
			flag("checkinCard", true)
			flag("checkinPlus", true)
			flag("checkinShow", true)
			flag("checkinToday", true)
			UI.setCheckin(nil, 3, true)
			UI.open("Checkin")
		end,
	},
	{
		"CheckinShowDone",
		function()
			flag("checkinCard", true)
			flag("checkinPlus", true)
			flag("checkinShow", true)
			game:GetService("Players").LocalPlayer:SetAttribute("CheckinWeek", 2.5)
			UI.setCheckin(nil, 7, true)
			UI.open("Checkin")
		end,
	},
	{
		"CheckinDay2",
		function()
			flag("checkinCard", true)
			UI.setCheckin(2, 1, true)
			UI.open("Checkin")
		end,
	},
	{
		"CheckinWait",
		function()
			flag("checkinCard", true)
			UI.setCheckin(nil, 3, true)
			UI.open("Checkin")
		end,
	},
	-- (liveEvents, issue 1399) the live events banner under the coin pill and friend tag, two effects running
	{
		"EventBanner",
		function()
			flag("liveEvents", true)
			hud(true)
			UI.setCoins(999999)
			UI.setFriends(2)
			flag("friendBonus", true)
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local ends = workspace:GetServerTimeNow() + 80 * 60
			ReplicatedStorage:SetAttribute("Event_coins", 2)
			ReplicatedStorage:SetAttribute("Event_coinsEnds", ends)
			ReplicatedStorage:SetAttribute("Event_visitors", 1.5)
			ReplicatedStorage:SetAttribute("Event_visitorsEnds", ends)
		end,
	},
	-- (dayEvents, issue 1576) the day event's line at the top middle, its card open, and a gap with the next event
	{
		"DayLine",
		function()
			flag("dayEvents", true)
			hud(true)
			UI.setCoins(999999)
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local now = workspace:GetServerTimeNow()
			ReplicatedStorage:SetAttribute("DayEvent", "BigTips")
			ReplicatedStorage:SetAttribute("DayEventEnds", now + 80 * 60)
			ReplicatedStorage:SetAttribute("DayEventNext", "QuickWash")
			ReplicatedStorage:SetAttribute("DayEventNextAt", now + 140 * 60)
		end,
	},
	{
		"DayCard",
		function()
			flag("dayEvents", true)
			hud(true)
			UI.setCoins(999999)
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local now = workspace:GetServerTimeNow()
			ReplicatedStorage:SetAttribute("DayEvent", "BigTips")
			ReplicatedStorage:SetAttribute("DayEventEnds", now + 80 * 60)
			ReplicatedStorage:SetAttribute("DayEventNext", "QuickWash")
			ReplicatedStorage:SetAttribute("DayEventNextAt", now + 140 * 60)
			UI.setDayCardOpen(true)
		end,
	},
	{
		"DayGap",
		function()
			flag("dayEvents", true)
			hud(true)
			UI.setCoins(999999)
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			ReplicatedStorage:SetAttribute("DayEvent", nil)
			ReplicatedStorage:SetAttribute("DayEventEnds", nil)
			ReplicatedStorage:SetAttribute("DayEventNext", "LuckyDay")
			ReplicatedStorage:SetAttribute("DayEventNextAt", workspace:GetServerTimeNow() + 41 * 60)
		end,
	},
	-- (dayTheme, issue 1736) the gold line up in the top bar row, its card, the surprise gap and the "started" note
	{
		"DayLineTheme",
		function()
			flag("dayEvents", true)
			flag("dayTheme", true)
			hud(true)
			UI.setCoins(999999)
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local now = workspace:GetServerTimeNow()
			ReplicatedStorage:SetAttribute("DayEvent", "QuickWash")
			ReplicatedStorage:SetAttribute("DayEventEnds", now + 12 * 60)
			ReplicatedStorage:SetAttribute("DayEventNext", "BowDay")
			ReplicatedStorage:SetAttribute("DayEventNextAt", now + 17 * 60)
		end,
	},
	{
		"DayCardTheme",
		function()
			flag("dayEvents", true)
			flag("dayTheme", true)
			hud(true)
			UI.setCoins(999999)
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local now = workspace:GetServerTimeNow()
			ReplicatedStorage:SetAttribute("DayEvent", "QuickWash")
			ReplicatedStorage:SetAttribute("DayEventEnds", now + 12 * 60)
			ReplicatedStorage:SetAttribute("DayEventNext", "BowDay")
			ReplicatedStorage:SetAttribute("DayEventNextAt", now + 17 * 60)
			UI.setDayCardOpen(true)
		end,
	},
	{
		"DayGapTheme",
		function()
			flag("dayEvents", true)
			flag("dayTheme", true)
			hud(true)
			UI.setCoins(999999)
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			ReplicatedStorage:SetAttribute("DayEvent", nil)
			ReplicatedStorage:SetAttribute("DayEventEnds", nil)
			ReplicatedStorage:SetAttribute("DayEventNext", "LuckyDay")
			ReplicatedStorage:SetAttribute("DayEventNextAt", workspace:GetServerTimeNow() + 4 * 60)
			UI.setDayCardOpen(true)
		end,
	},
	{
		"DayStartTheme",
		function()
			flag("dayEvents", true)
			flag("dayTheme", true)
			hud(true)
			UI.setCoins(999999)
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local now = workspace:GetServerTimeNow()
			ReplicatedStorage:SetAttribute("DayEvent", nil)
			ReplicatedStorage:SetAttribute("DayEventEnds", nil)
			ReplicatedStorage:SetAttribute("DayEventNext", "BowDay")
			ReplicatedStorage:SetAttribute("DayEventNextAt", now)
			ReplicatedStorage:SetAttribute("DayEvent", "BowDay")
			ReplicatedStorage:SetAttribute("DayEventEnds", now + 15 * 60)
			ReplicatedStorage:SetAttribute("DayEventNext", "LuckyDay")
			ReplicatedStorage:SetAttribute("DayEventNextAt", now + 20 * 60)
		end,
	},
	-- (spaSupplies, issue 1616) the Supplies window: some held, Bubble Shampoo ready, the bomb's chances at a mid tier
	{
		"Supplies",
		function()
			flag("spaSupplies", true)
			UI.setSupplies(
				{ BubbleShampoo = 7, SpeedySoap = 99, SilkRibbon = 5, CatnipBomb = 0 },
				"BubbleShampoo",
				{
					{ rarity = "Rare", percent = 71.4 },
					{ rarity = "Epic", percent = 21.4 },
					{ rarity = "Legendary", percent = 7.2 },
				},
				999999
			)
			UI.open("Supplies")
		end,
	},
	-- supplyRow (issue 1759): Use at the left edge, "x10" inside Buy, with some held and with none
	{
		"SuppliesRow",
		function()
			flag("spaSupplies", true)
			flag("supplyRow", true)
			UI.setSupplies(
				{ BubbleShampoo = 7, SpeedySoap = 99, SilkRibbon = 5, CatnipBomb = 0 },
				"BubbleShampoo",
				{
					{ rarity = "Rare", percent = 71.4 },
					{ rarity = "Epic", percent = 21.4 },
					{ rarity = "Legendary", percent = 7.2 },
				},
				999999
			)
			UI.open("Supplies")
		end,
	},
	{
		"SuppliesRowEmpty",
		function()
			flag("spaSupplies", true)
			flag("supplyRow", true)
			UI.setSupplies(
				{ BubbleShampoo = 0, SpeedySoap = 0, SilkRibbon = 0, CatnipBomb = 0 },
				nil,
				{},
				40
			)
			UI.open("Supplies")
		end,
	},
	{
		"SuppliesEmpty",
		function()
			flag("spaSupplies", true)
			UI.setSupplies(
				{ BubbleShampoo = 0, SpeedySoap = 0, SilkRibbon = 0, CatnipBomb = 0 },
				nil,
				{},
				40
			)
			UI.open("Supplies")
		end,
	},
	{
		"HudSupplies",
		function()
			allButtons(true)
			flag("spaSupplies", true)
			UI.setSupplies(
				{ BubbleShampoo = 7, SpeedySoap = 0, SilkRibbon = 0, CatnipBomb = 0 },
				"BubbleShampoo",
				{},
				500
			)
		end,
	},
	-- supplyStack (issue 1884): every supply ready at once, so the Supplies button wears four small pictures
	{
		"HudSuppliesStack",
		function()
			allButtons(true)
			flag("spaSupplies", true)
			flag("supplyStack", true)
			UI.setSupplies(
				{ BubbleShampoo = 7, SpeedySoap = 3, SilkRibbon = 2, CatnipBomb = 1 },
				{ "BubbleShampoo", "SpeedySoap", "SilkRibbon", "CatnipBomb" },
				{},
				500
			)
			-- the Supplies button is in the More tray
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
				.openTray()
		end,
	},
	-- and the window with three of the four rows ticked
	{
		"SuppliesStack",
		function()
			flag("spaSupplies", true)
			flag("supplyShop", true)
			flag("supplyRow", true)
			flag("supplyStack", true)
			UI.setSupplies(
				{ BubbleShampoo = 7, SpeedySoap = 99, SilkRibbon = 5, CatnipBomb = 0 },
				{ "BubbleShampoo", "SpeedySoap", "SilkRibbon" },
				{
					{ rarity = "Rare", percent = 71.4 },
					{ rarity = "Epic", percent = 21.4 },
					{ rarity = "Legendary", percent = 7.2 },
				},
				999999
			)
			UI.open("Supplies")
		end,
	},
	-- The pets window (issue 526, switch petsWindow): three Clover ready to fuse, a 2 star Angler with Jo, Sam not hired.
	{
		"Pets",
		function()
			flag("petsWindow", true)
			UI.setPets({
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 2, kind = "Clover", star = 1 },
				{ id = 3, kind = "Clover", star = 1 },
				{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 5, kind = "Ooze", star = 1 },
				{ id = 6, kind = "Ooze", star = 1 },
				{ id = 7, kind = "Blaze", star = 3 },
				{ id = 8, kind = "Ghost", star = 1 },
			}, { Jo = true })
			UI.open("Pets")
		end,
	},
	-- (hotelPets, issue 2001) the same pets with the Angler and one Ooze asleep in the Cat Hotel: "Zzz" on their tiles
	{
		"PetsAsleep",
		function()
			flag("petsWindow", true)
			UI.setPetsAway({ [4] = true, [5] = true })
			UI.setPets({
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 2, kind = "Clover", star = 1 },
				{ id = 3, kind = "Clover", star = 1 },
				{ id = 4, kind = "Angler", star = 2 },
				{ id = 5, kind = "Ooze", star = 1 },
				{ id = 6, kind = "Ooze", star = 1 },
				{ id = 7, kind = "Blaze", star = 3 },
				{ id = 8, kind = "Ghost", star = 1 },
			}, { Jo = true })
			UI.open("Pets")
		end,
	},
	-- (petsTidy, issues 1761 and 1762) shorter tiles while none can fuse, and Equip Best at the top right
	{
		"PetsTidy",
		function()
			flag("petsWindow", true)
			flag("petLines", true)
			flag("equipBest", true)
			flag("petsTidy", true)
			UI.setPets({
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 5, kind = "Ooze", star = 1 },
				{ id = 6, kind = "Ooze", star = 1 },
				{ id = 7, kind = "Blaze", star = 3 },
				{ id = 8, kind = "Ghost", star = 1 },
			}, { Jo = true })
			UI.open("Pets")
		end,
	},
	{
		"PetsTidyFuse",
		function()
			flag("petsWindow", true)
			flag("petLines", true)
			flag("equipBest", true)
			flag("petsTidy", true)
			UI.setPets({
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 2, kind = "Clover", star = 1 },
				{ id = 3, kind = "Clover", star = 1 },
				{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 7, kind = "Blaze", star = 3 },
			}, { Jo = true })
			UI.open("Pets")
		end,
	},
	-- (fuseShow, issue 1760) the gold Fuse button with the trade in pictures
	{
		"PetsFuseShow",
		function()
			flag("petsWindow", true)
			flag("petLines", true)
			flag("equipBest", true)
			flag("petsTidy", true)
			flag("fuseShow", true)
			UI.setPets({
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 2, kind = "Clover", star = 1 },
				{ id = 3, kind = "Clover", star = 1 },
				{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 7, kind = "Blaze", star = 3 },
			}, { Jo = true })
			UI.open("Pets")
		end,
	},
	-- (petBreakdown, issue 1249) each tile says what the pet does with you and with a helper, the rows say it in words,
	-- and the line over the slots adds up what the pets give now.
	{
		"PetsBreakdown",
		function()
			flag("petsWindow", true)
			flag("petLines", true)
			flag("petSingles", true)
			flag("petBreakdown", true)
			UI.setPets({
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 2, kind = "Clover", star = 1 },
				{ id = 3, kind = "Clover", star = 1 },
				{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 5, kind = "Ooze", star = 1 },
				{ id = 7, kind = "Blaze", star = 3 },
				{ id = 8, kind = "Ghost", star = 1 },
			}, { Jo = true, Sam = true })
			UI.open("Pets")
		end,
	},
	-- The same pets, each tile with its line of what it gives at its stars (issue 927, switch petLines).
	{
		"PetsLines",
		function()
			flag("petsWindow", true)
			flag("petLines", true)
			UI.setPets({
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 2, kind = "Clover", star = 1 },
				{ id = 3, kind = "Clover", star = 1 },
				{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 5, kind = "Ooze", star = 1 },
				{ id = 6, kind = "Ooze", star = 1 },
				{ id = 7, kind = "Blaze", star = 3 },
				{ id = 8, kind = "Ghost", star = 1 },
			}, { Jo = true })
			UI.open("Pets")
		end,
	},
	-- The same pets one per tile (issue 1035, switch petSingles): no "x3", no stars on one star pets, one Fuse on the
	-- first of the three Clover.
	{
		"PetsSingles",
		function()
			flag("petsWindow", true)
			flag("petLines", true)
			flag("petSingles", true)
			UI.setPets({
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 2, kind = "Clover", star = 1 },
				{ id = 3, kind = "Clover", star = 1 },
				{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
				{ id = 5, kind = "Ooze", star = 1 },
				{ id = 6, kind = "Ooze", star = 1 },
				{ id = 7, kind = "Blaze", star = 3 },
				{ id = 8, kind = "Ghost", star = 1 },
			}, { Jo = true })
			UI.open("Pets")
		end,
	},
	-- The Helpers window with windowClear (issue 1038): the badge inside the title band, the HUD's buttons aside.
	{
		"HelpersClear",
		function()
			hud(true)
			flag("helpersWindow", true)
			flag("windowClear", true)
			UI.open("Helpers")
		end,
	},
	{
		"PetsEmpty",
		function()
			flag("petsWindow", true)
			UI.setPets({}, {})
			UI.open("Pets")
		end,
	},
	-- A line where cats bring the later needs (#267, switches bubbleBath and pawdicure): five needs on the Legendary
	-- one, so the needs stack over the pay even on a short card and shrink to share the card's width.
	{
		"QueueLater",
		function()
			flag("queueWindow", true)
			local QueueViewRules = UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
			local rolled = {
				[1] = { "mud", "tangles", "wet", "smell" },
				[2] = { "mud", "tangles" },
				[3] = { "mud", "tangles", "wet", "smell", "claws" },
			}
			local cards = QueueViewRules.cards(
				{ "Toffee", "Muffin", "Starcoat" },
				indexEntries(),
				{ Dryer = true },
				rolled
			)
			UI.setQueue(cards, QueueViewRules.headline(cards, 2), { [2] = true, [3] = true })
			UI.open("Queue")
		end,
	},
	{
		"HudWaiting",
		function()
			hud(true)
			flag("queueWindow", true)
			flag("settingsCard", true)
			flag("catIndexWindow", true)
			UI.setCoins(999999)
			UI.setWashStage("dirty")
			local QueueViewRules = UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
			UI.setQueue(QueueViewRules.cards({ "Muffin", "Toffee", "LilacCloud" }, {}, {}), "", {})
		end,
	},
	-- The tutorial's dim step (switch tutorialDim): the screen dims round the Index button and the arrow says tap it.
	{
		"TutorialDim",
		function()
			hud(true)
			flag("catIndexWindow", true)
			flag("tutorialDim", true)
			UI.setCoins(58)
			UI.setWashStage(nil)
			-- the step pill sits over the dim (#425), and the dim's words keep clear of it (#429)
			flag("tutorialTip", true)
			UI.setTip({ step = 3, total = 3, say = "Open your Index" })
			UI.pointAt("CatIndex", "Tap Index")
		end,
	},
	-- The tutorial's tip line (switch tutorialTip) in the step bar's place, while the first cat is washed.
	{
		"TutorialTip",
		function()
			hud(true)
			flag("tutorialTip", true)
			UI.setCoins(0)
			UI.setWashStage("dirty")
			UI.setTip({ step = 2, total = 3, say = "Wash him" })
		end,
	},
	-- The step bar with both later steps (#267): six steps, on the bath.
	{
		"HudLater",
		function()
			hud(true)
			UI.setCoins(999999)
			UI.setWashPlan({ "bath", "claws" })
			UI.setWashStage("bath")
		end,
	},
	-- (stepOrder, issue 1721) the bath and the claws before the brush: the same six steps, on the brush, now fourth.
	{
		"HudLaterBrushLast",
		function()
			hud(true)
			UI.setCoins(999999)
			UI.setWashPlan({ "bath", "claws", "brushLast" })
			UI.setWashStage("clean")
		end,
	},
	-- The same order with one later step: five steps, on the bath, second.
	{
		"HudLaterBrushLastBath",
		function()
			hud(true)
			UI.setCoins(999999)
			UI.setWashPlan({ "bath", "brushLast" })
			UI.setWashStage("bath")
		end,
	},
	-- (rareSteps, issue 1721) an Epic's wash with every step: seven on the bar, on the perfume, sixth.
	{
		"HudPerfume",
		function()
			hud(true)
			UI.setCoins(999999)
			UI.setWashPlan({ "bath", "claws", "perfume" })
			UI.setWashStage("perfume")
		end,
	},
	-- (pickTool, issue 1752) the tools as a row at the bottom, where the table's are off the screen or too small: the
	-- sponge waits to be picked, the paw points at it and the tool tray is away.
	{
		"HudToolRow",
		function()
			hud(true)
			UI.setCoins(1240)
			UI.setWashPlan({ "bath", "claws" })
			UI.setWashStage("dirty")
			UI.setToolRow({
				icons = { "Sponge", "Brush", "Smell" },
				right = 1,
				bright = false,
				paw = true,
				taken = nil,
			})
		end,
	},
	-- (pickTool) after a wrong tap: the last three of five tools, the rinse's glows brighter.
	{
		"HudToolRowBright",
		function()
			hud(true)
			UI.setCoins(999999)
			UI.setWashPlan({ "bath", "claws" })
			UI.setWashStage("bath")
			UI.setToolRow({
				icons = { "Smell", "Wet", "Claws" },
				right = 2,
				bright = true,
				paw = false,
				taken = nil,
			})
		end,
	},
	-- (stepWords, issue 1880) the bath at its rinse: the line reads the rinse's words and the bar is the rinse's.
	{
		"HudRinseWords",
		function()
			hud(true)
			flag("stepWords", true)
			flag("washMeter", true)
			UI.setCoins(1240)
			UI.setWashPlan({ "bath", "claws" })
			UI.setWashStage("bath")
			UI.setWashMeter(0.4, "rinse")
		end,
	},
	-- The kitten's wash (#285): no bows, so three steps, on the brush.
	{
		"HudSuds",
		function()
			hud(true)
			UI.setCoins(0)
			UI.setWashPlan({ "noBows" })
			UI.setWashStage("clean")
		end,
	},
	-- Suds's help bubble (switch sudsBubble) at the bottom, with its longest words, while the player walks.
	{
		"SudsBubble",
		function()
			hud(true)
			flag("sudsBubble", true)
			UI.setCoins(1240)
			UI.setWashStage(nil)
			local BubbleRules = UIShim.require("ReplicatedStorage.Shared.BubbleRules")
			UI.showBubble(BubbleRules.get("longBuild"))
		end,
	},
	-- switch bubbleTitle (issue 1182): the first customer's guide title, "Bring the cat to the tub", wraps to two
	-- lines on a small phone instead of being cut.
	{
		"SudsBubbleTitleWrap",
		function()
			hud(true)
			flag("sudsBubble", true)
			flag("contextAsks", true)
			flag("bubbleTitle", true)
			UI.setWashStage(nil)
			local BubbleRules = UIShim.require("ReplicatedStorage.Shared.BubbleRules")
			UI.showBubble(
				BubbleRules.pick({ firstCustomer = true }, {}, function(name: string): boolean
					return name == BubbleRules.CONTEXT_FLAG
				end)
			)
		end,
	},
	-- A notice at its longest (UI.toast): the old dark bar, then (switch toastCards, issue 877) the small card with
	-- the visitor's portrait, at the top right clear of the wash's meter.
	{
		"Toast",
		function()
			hud(true)
			UI.setCoins(1240)
			UI.toast("859 more coins to hire Sam", "warning")
		end,
	},
	{
		"ToastCard",
		function()
			hud(true)
			flag("toastCards", true)
			UI.setCoins(1240)
			UI.toast("Marshmallow is here! Only you can wash their cat", "info", "Marshmallow")
		end,
	},
	-- (toastMiddle, issue 1385) the notice as a bubble a little above the middle: a short "not yet" and the longest.
	{
		"ToastMiddle",
		function()
			allButtons(true)
			flag("toastCards", true)
			flag("toastMiddle", true)
			UI.toast("859 more coins to hire Sam", "warning")
		end,
	},
	{
		"ToastMiddleLong",
		function()
			hud(true)
			flag("toastCards", true)
			flag("toastMiddle", true)
			UI.setCoins(1240)
			UI.toast("Marshmallow is here! Only you can wash their cat", "info", "Marshmallow")
		end,
	},
	-- (toastTop, issue 1513) the bubble at the top middle: a short one, the longest, and one during a wash, below the
	-- wash meter.
	{
		"ToastTop",
		function()
			allButtons(true)
			flag("toastCards", true)
			flag("toastMiddle", true)
			flag("toastTop", true)
			UI.toast("859 more coins to hire Sam", "warning")
		end,
	},
	-- (inkHoles, issue 1986) the menu buttons' captions with their ink backing
	{
		"HudInkHoles",
		function()
			allButtons(true)
			flag("inkHoles", true)
		end,
	},
	-- (toastNear, issue 1997) the same bubble a quarter of the way down the screen
	{
		"ToastNear",
		function()
			allButtons(true)
			flag("toastCards", true)
			flag("toastMiddle", true)
			flag("toastTop", true)
			flag("toastNear", true)
			UI.toast("3415 more coins", "warning")
		end,
	},
	{
		"ToastTopLong",
		function()
			hud(true)
			flag("toastCards", true)
			flag("toastMiddle", true)
			flag("toastTop", true)
			UI.setCoins(1240)
			UI.toast("Marshmallow is here! Only you can wash their cat", "info", "Marshmallow")
		end,
	},
	{
		"ToastTopWash",
		function()
			hud(true)
			flag("toastCards", true)
			flag("toastMiddle", true)
			flag("toastTop", true)
			flag("washChecklist", true)
			UI.setWashPlan({ "bath", "claws" })
			UI.setWashStage("dirty")
			UI.setWashMeter(0.62, "scrub")
			UI.toast("+40 coins", "info")
		end,
	},
	-- (toastUnderTip) a notice while the tutorial's tip line shows: the bubble sits below the tip's pill, not under it.
	{
		"ToastTopTip",
		function()
			hud(true)
			flag("toastCards", true)
			flag("toastMiddle", true)
			flag("toastTop", true)
			flag("tutorialTip", true)
			flag("toastUnderTip", true)
			UI.setCoins(527)
			UI.setTip({ step = 1, total = 3, say = "Open the box" })
			UI.toast("Speedy Soap is ready for your next wash", "info")
		end,
	},
	-- (issue 1024) every notice with its picture: a crate's icon in the card's tab; then the big reward popup for a
	-- crate pet (its portrait on the sunburst, rarity colour) and for a crate bought (the crate icon).
	{
		"ToastCardIcon",
		function()
			hud(true)
			flag("toastCards", true)
			UI.setCoins(1240)
			UI.toast("Ginger left you a crate!", "info")
		end,
	},
	{
		"RewardPopPet",
		function()
			hud(true)
			flag("toastCards", true)
			flag("rewardPop", true)
			UI.setCoins(1240)
			UI.toast("You got Dragon! Epic, +12% when it sits beside you or a helper", "info")
		end,
	},
	{
		"RewardPopCrate",
		function()
			hud(true)
			flag("toastCards", true)
			flag("rewardPop", true)
			UI.setCoins(1240)
			UI.toast("A crate is yours! Tap it to open", "info")
		end,
	},
	-- (petCard, issue 1748) the pet reveal card: the rarity big in its colour, the picture, the name, what it gives
	-- and "Nice!", on a dark card rimmed in the rarity's colour; the longest line and the gold one.
	{
		"RewardPopPetCard",
		function()
			hud(true)
			flag("toastCards", true)
			flag("rewardPop", true)
			flag("petCard", true)
			UI.setCoins(1240)
			UI.toast("You got Dragon! Epic, +12% when it sits beside you or a helper", "info")
		end,
	},
	{
		"RewardPopPetCardGold",
		function()
			hud(true)
			flag("toastCards", true)
			flag("rewardPop", true)
			flag("petCard", true)
			UI.setCoins(1240)
			UI.toast("You got Blaze! Legendary, +20% on your tips", "info")
		end,
	},
	-- The card beside the starter pack ad (issue 925): with the tidy HUD the ad sits at the top right, so the card
	-- moves left of it and never covers its ribbon.
	{
		"ToastCardAd",
		function()
			allButtons(true)
			flag("toastCards", true)
			UI.setCoins(1240)
			UI.toast("New in the Cat Index: Marshmallow", "info")
		end,
	},
	-- Suds's like ask after a special visitor (switch likeAsk, q2-likeask): his own "Sure!" button, no reward named.
	{
		"LikeAsk",
		function()
			hud(true)
			flag("sudsBubble", true)
			UI.setCoins(1240)
			UI.setWashStage(nil)
			UI.showLikeAsk("special", function() end)
		end,
	},
	-- The gift stand's card (issue 521, switch giftStand): nothing done yet, then the favourite done, then both.
	{
		"Gift",
		function()
			flag("pets", true)
			flag("giftStand", true)
			UI.setGift({ lit = true, favourite = false, group = false, claimed = false })
			UI.open("Gift")
		end,
	},
	{
		"GiftReady",
		function()
			flag("pets", true)
			flag("giftStand", true)
			UI.setGift({ lit = true, favourite = true, group = true, claimed = false })
			UI.open("Gift")
		end,
	},
	-- Suds's tip above the compact recap strip (issue 626): the two never overlap.
	{
		"SudsBubbleStrip",
		function()
			hud(true)
			flag("sudsBubble", true)
			flag("recapCard", true)
			UI.setCoins(1240)
			UI.setWashStage(nil)
			UI.showRecap({
				cat = "Muffin",
				rarity = "Common",
				coins = 12,
				tip = 2,
				bonus = 0,
				stars = 3,
				isNew = false,
				full = false,
			})
			local BubbleRules = UIShim.require("ReplicatedStorage.Shared.BubbleRules")
			UI.showBubble(BubbleRules.get("quests"))
		end,
	},
	-- After Suds's naming card, the tub still empty: customers wait at the door (the HUD's waiting faces).
	{
		"SudsBubbleQueue",
		function()
			hud(true)
			flag("sudsBubble", true)
			flag("queueWindow", true)
			UI.setCoins(0)
			UI.setWashStage(nil)
			local QueueViewRules = UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
			UI.setQueue(QueueViewRules.cards({ "Muffin", "Toffee", "LilacCloud" }, {}, {}), "", {})
			local BubbleRules = UIShim.require("ReplicatedStorage.Shared.BubbleRules")
			UI.showBubble(BubbleRules.get("firstCustomer"))
		end,
	},
	-- The tick list of this cat's steps (switch washChecklist) with both later steps, on the bath: two ticked, the
	-- bath gold, the button row stepped aside. Icons only on a short screen.
	{
		"HudChecklist",
		function()
			hud(true)
			flag("washChecklist", true)
			flag("catIndexWindow", true)
			flag("settingsCard", true)
			UI.setCoins(1240)
			UI.setWashPlan({ "bath", "claws" })
			UI.setWashStage("bath")
		end,
	},
	-- hudRead (issue 1462): the tick list on its last step with the bow guide's long words, which wrap in the wider
	-- rows, and the deeper green ticks on the steps done.
	{
		"HudChecklistRead",
		function()
			hud(true)
			flag("washChecklist", true)
			flag("bowGuide", true)
			flag("hudRead", true)
			UI.setCoins(1240)
			UI.setWashPlan({ "bath", "claws" })
			UI.setWashStage("fluffed")
		end,
	},
	-- The quest tracker under the coins (switch questTracker, issue 1250): three long daily quests with the friend
	-- chip and the starter pack's card under it; then the same HUD with everything paid, which reads Come back tomorrow.
	{
		"QuestTracker",
		function()
			allButtons(true)
			flag("questTracker", true)
			local QuestViewRules = UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
			UI.setQuests(
				QuestViewRules.clean({
					{
						id = "wash5",
						text = "Wash 5 customer cats",
						goal = 5,
						progress = 5,
						coins = 50,
						done = true,
					},
					{
						id = "dirty2",
						text = "Wash 2 cats at dirt level 3 or 4",
						goal = 20,
						progress = 12,
						coins = 60,
					},
					{
						id = "threeStars",
						text = "Get 3 stars on 20 customer cats today",
						goal = 20,
						progress = 3,
						coins = 80,
					},
				}),
				false,
				false
			)
		end,
	},
	{
		"QuestTrackerRest",
		function()
			allButtons(true)
			flag("questTracker", true)
			local QuestViewRules = UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
			UI.setQuests(
				QuestViewRules.clean({
					{
						id = "wash5",
						text = "Wash 5 customer cats",
						goal = 5,
						progress = 5,
						coins = 50,
						done = true,
					},
					{
						id = "wStars20",
						text = "Get 3 stars on 20 cats",
						goal = 20,
						progress = 20,
						coins = 300,
						weekly = true,
						done = true,
					},
				}),
				true,
				false
			)
		end,
	},
	-- The wash meter (switch washMeter) under the step line, part filled, with the tick list on; and under the
	-- tutorial's pill on the first cat.
	{
		"HudMeter",
		function()
			hud(true)
			flag("washChecklist", true)
			UI.setCoins(999999)
			UI.setWashPlan({ "bath", "claws" })
			UI.setWashStage("dirty")
			UI.setWashMeter(0.62, "scrub")
		end,
	},
	{
		"HudMeterTip",
		function()
			hud(true)
			flag("tutorialTip", true)
			UI.setCoins(0)
			UI.setWashStage("dirty")
			UI.setTip({ step = 2, total = 3, say = "Wash him" })
			UI.setWashMeter(1, "scrub")
		end,
	},
	{
		"HudWalking",
		function()
			hud(true)
			UI.setCoins(1240)
			UI.setWashStage(nil)
		end,
	},
}

-- (issue 2246) A new scene is a file of its own in uigate-scenes/ (next to this file), so two pull requests that each
-- add a scene never edit this file: GitHub's merge ignores the union rule and every append here re-broke the other
-- armed pull requests. uigate.mjs loads each file in name order once this whole file has run and calls Scenes.add
-- with what it returns, so its scenes come after every scene here (the switches they turn on reach no older scene)
-- and get none of the variant loops below. A file is called with the helpers table `h` and returns
--   { scenes = { { "Name", function() ... end }, ... }, close = function() ... end }
-- `close` is optional: it puts back what its scenes changed, after the Scenes.close below. Read the UI as h.UI inside
-- a scene (it exists once setup has run). Copy uigate-scenes/Example.luau.
local addedCloses = {}
function Scenes.helpers()
	return setmetatable({
		UIShim = UIShim,
		flag = flag,
		hud = hud,
		indexEntries = indexEntries,
		indexMilestoneEntries = indexMilestoneEntries,
		indexMilestoneRows = indexMilestoneRows,
		recap = recap,
		allButtons = allButtons,
		storeTabsState = storeTabsState,
		hotelPetsState = hotelPetsState,
	}, {
		__index = function(_, key)
			if key == "UI" then
				return UI
			end
			error("uigate scene file: no helper " .. tostring(key))
		end,
	})
end
function Scenes.add(file, entry)
	if type(entry) ~= "table" or type(entry.scenes) ~= "table" then
		error("uigate: " .. tostring(file) .. " must return { scenes = { { name, open }, ... } }")
	end
	for _, scene in entry.scenes do
		for _, other in SCENES do
			if other[1] == scene[1] then
				error("uigate: " .. tostring(file) .. " names scene " .. tostring(scene[1]) .. " a second time")
			end
		end
		table.insert(SCENES, scene)
		table.insert(Scenes.names, scene[1])
	end
	if entry.close then
		if #addedCloses == 0 then
			local base = Scenes.close
			Scenes.close = function()
				base()
				for _, close in addedCloses do
					close()
				end
			end
		end
		table.insert(addedCloses, entry.close)
	end
end

-- The menus with their stronger card edges (issue 928, switch menuContrast): the same scenes, the switch on.
-- Queue (#1460): its "Up next" chip took the card edge's ink round its letters.
for _, name in { "Shop", "Build", "Quests", "Helpers", "Pets", "Crate", "Queue" } do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "Contrast",
				function()
					flag("menuContrast", true)
					open()
				end,
			})
		end
	end
end

-- Light on light no more (issue 1029, switch menuContrast2): every main window with the deeper panel, white cards, ink
-- edges and ink body text.
for _, name in
	{
		"Shop",
		"Build",
		"Quests",
		"Helpers",
		"Pets",
		"Crate",
		"Settings",
		"CatIndex",
		"Checkin",
		"Starter",
	}
do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "Contrast2",
				function()
					flag("menuContrast2", true)
					open()
				end,
			})
		end
	end
end

-- Readable button words (issue 1096, switch menuContrast3, with menuContrast2 as on dev): the windows with the most
-- buttons, their white words drawn again with an ink outline, and the deeper tick green and gold.
for _, name in
	{
		"Shop",
		"Build",
		"Helpers",
		"SettingsFeedbackReset",
		"CatIndex",
		"Checkin",
		"FreeGifts",
		"FreeGiftsReady",
	}
do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "Contrast3",
				function()
					flag("menuContrast2", true)
					flag("menuContrast3", true)
					open()
				end,
			})
		end
	end
end

-- ButtonInk's parked words (Sync on 1124): re-park an outlined button twice, then let the window hide its words with
-- 1. The outline must go too; a leaked write count used to swallow the hide and leave the outline showing.
table.insert(SCENES, {
	"SettingsFeedbackResetInkHide",
	function()
		for _, scene in SCENES do
			if scene[1] == "SettingsFeedbackResetContrast3" then
				scene[2]()
			end
		end
		local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local target: TextButton? = nil
		for _, piece in (gui :: Instance):GetDescendants() do
			if piece:IsA("TextButton") and piece:FindFirstChild("InkWords") then
				target = piece :: TextButton
				break
			end
		end
		assert(target, "no outlined button to test")
		local button = target :: TextButton
		local words = button.Text
		button.Text = words .. " "
		button.Text = words
		button.TextTransparency = 1
		if button:FindFirstChild("InkWords") then
			error("ButtonInk: the outline stayed after the window hid the words")
		end
		button.TextTransparency = 0
		if not button:FindFirstChild("InkWords") then
			error("ButtonInk: the outline did not come back when the words showed again")
		end
	end,
})

-- Fewer words (issue 1027, switch shortText): the windows with the most text, with their long lines cut or hidden.
for _, name in
	{
		"Shop",
		"Helpers",
		"Pets",
		"Crate",
		"Settings",
		"Checkin",
		"Gift",
		"Starter",
	}
do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "Short",
				function()
					flag("shortText", true)
					open()
				end,
			})
		end
	end
end

-- The shop revamp (issue 1030, switch shopRevamp): the featured card and the two by two grid, at full price with one
-- pass owned, in the launch sale, and with 2x Coins owned and the coin ladder on, each also with shortText on.
for _, name in { "Shop", "ShopSale", "ShopLadder" } do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "Revamp",
				function()
					flag("shopRevamp", true)
					open()
				end,
			})
			-- shopInfo (issue 1255): the round "i" on the cards, then each info card open
			table.insert(SCENES, {
				name .. "RevampInfo",
				function()
					flag("shopRevamp", true)
					flag("shopInfo", true)
					open()
				end,
			})
			for _, key in { "GoldenSponge", "SecondPetSlot" } do
				table.insert(SCENES, {
					`{name}RevampInfo{key}`,
					function()
						flag("shopRevamp", true)
						flag("shopInfo", true)
						open()
						UI.showShopInfo(key)
					end,
				})
			end
			table.insert(SCENES, {
				name .. "RevampShort",
				function()
					flag("shopRevamp", true)
					flag("shortText", true)
					open()
				end,
			})
		end
	end
end

-- trackerClear (issue 1289): the quest tracker steps away while the Settings card is open, so its X never sits over
-- the tracker's first line.
for _, scene in table.clone(SCENES) do
	if scene[1] == "QuestTracker" then
		local open = scene[2]
		table.insert(SCENES, {
			"QuestTrackerSettings",
			function()
				open()
				flag("trackerClear", true)
				UI.open("Settings")
			end,
		})
	end
end

-- The ink outline's reach (issue 1463, switch inkReach, with menuContrast2 and 3 as on dev): the buttons that are not
-- on a window card (the recap's "Next cat" on the card and the strip, Suds's "Show me", the shop info card's "Close")
-- and the shop's "Owned".
for _, name in { "RecapFull", "RecapStrip", "SudsBubble", "ShopRevampInfoGoldenSponge", "Shop" } do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "Ink",
				function()
					flag("menuContrast2", true)
					flag("menuContrast3", true)
					flag("inkReach", true)
					open()
				end,
			})
		end
	end
end

-- petsRead (issue 1461): the Pets and Helpers windows as dev shows them (the lilac panel of menuContrast2), with the
-- switch on. On a phone the pet tiles say "+40% tips" and "+30% helper", the line over the slots is ink, the gain
-- lines are the deeper green and the "+" on an empty slot sits on the deeper green.
for _, name in { "PetsBreakdown", "HelperStats" } do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "Read",
				function()
					flag("menuContrast2", true)
					flag("menuContrast3", true)
					flag("petsRead", true)
					open()
				end,
			})
		end
	end
end

-- petOddsRead (issue 1500): the crate's chance list with the switch on, as dev shows it: pictures inside their circle,
-- pets not owned yet as dark shapes, and every boost line says what it gives.
for _, scene in table.clone(SCENES) do
	if scene[1] == "Crate" then
		local open = scene[2]
		table.insert(SCENES, {
			"CrateOddsRead",
			function()
				flag("menuContrast2", true)
				flag("menuContrast3", true)
				flag("petLines", true)
				flag("petOddsRead", true)
				open()
			end,
		})
	end
end

-- oddsCorner (issue 1501): the Quests weekly crate and the check in's crate with the small corner odds badge.
for _, name in { "Quests", "Checkin" } do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "OddsCorner",
				function()
					flag("oddsCorner", true)
					open()
				end,
			})
		end
	end
end

-- greenWords (issue 1520): green buttons with the dark green outline, as dev draws them (menuContrast3 on).
for _, name in { "Shop", "Quests", "Crate", "Build" } do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "GreenWords",
				function()
					flag("menuContrast2", true)
					flag("menuContrast3", true)
					flag("greenWords", true)
					open()
				end,
			})
		end
	end
end

-- cheerClear (issue 1931): the wash bar's cheer as dark ink on a white pill, at "Almost!" and when full.
for _, case in { { "Almost", 0.85 }, { "Full", 1 } } do
	table.insert(SCENES, {
		`HudMeterCheer{case[1]}`,
		function()
			hud(true)
			flag("cheerClear", true)
			UI.setCoins(999999)
			UI.setWashStage("dirty")
			UI.setWashMeter(case[2], "scrub")
		end,
	})
end

-- petOneLine (issue 1936): a pet tile with its bonus said once.
for _, scene in table.clone(SCENES) do
	if scene[1] == "PetsBreakdown" then
		local open = scene[2]
		table.insert(SCENES, {
			"PetsOneLine",
			function()
				flag("petOneLine", true)
				open()
			end,
		})
	end
end

-- redStrike (issue 1859): the sale shop with a red bar through each old price.
for _, scene in table.clone(SCENES) do
	if scene[1] == "ShopSaleRevamp" then
		local open = scene[2]
		table.insert(SCENES, {
			"ShopSaleRedStrike",
			function()
				flag("redStrike", true)
				open()
			end,
		})
	end
end

-- calmWords (issue 1859): every coloured button's words with a thin dark shade of the button's own colour round
-- them, as dev draws them (menuContrast3 on).
for _, name in { "Shop", "Quests", "Crate", "Build", "Pets", "Supplies" } do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "CalmWords",
				function()
					flag("menuContrast2", true)
					flag("menuContrast3", true)
					flag("greenWords", true)
					flag("calmWords", true)
					open()
				end,
			})
		end
	end
end

-- crateMenu (issue 1518): no crate in the spa. The Pets window with its crates row over the pets, and the HUD with
-- the "!" on Pets (in the More tray with hudTidy, so More shows its dot).
for _, scene in table.clone(SCENES) do
	if scene[1] == "Pets" then
		local open = scene[2]
		table.insert(SCENES, {
			"PetsCrateMenu",
			function()
				flag("pets", true)
				flag("crateMenu", true)
				UI.setPetCrates("normal", 2)
				open()
			end,
		})
	end
end
-- crateOpenNow (issue 1941): the crates row with Open and the round "i"
for _, scene in table.clone(SCENES) do
	if scene[1] == "Pets" then
		local open = scene[2]
		table.insert(SCENES, {
			"PetsCrateOpenNow",
			function()
				flag("pets", true)
				flag("crateMenu", true)
				flag("crateOpenNow", true)
				flag("petFaces", true)
				UI.setPetCrates("normal", 2)
				open()
			end,
		})
	end
end

-- crateBuyRow (issue 1801): the Robux crate rows with the crate's picture and its count, with no crate and with one
-- held (the tallest the window gets); and the Pets window's crates row with no crate held, the way to those rows.
for _, name in { "CrateShop", "CrateShopHeld" } do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "Pics",
				function()
					flag("crateBuyRow", true)
					open()
				end,
			})
		end
	end
end
-- crateBuyTidy (issue 1859): each Robux row as one button with the picture inside and plain ink words
for _, scene in table.clone(SCENES) do
	if scene[1] == "CrateShopHeld" then
		local open = scene[2]
		table.insert(SCENES, {
			"CrateShopTidy",
			function()
				flag("crateBuyRow", true)
				flag("crateBuyTidy", true)
				flag("menuContrast3", true)
				open()
			end,
		})
	end
end
for _, scene in table.clone(SCENES) do
	if scene[1] == "Pets" then
		local open = scene[2]
		table.insert(SCENES, {
			"PetsCrateBuy",
			function()
				flag("pets", true)
				flag("crateMenu", true)
				flag("crateBuyRow", true)
				UI.setPetCrates("normal", 0)
				open()
			end,
		})
	end
end
table.insert(SCENES, {
	"HudCrateAlert",
	function()
		allButtons(true)
		flag("pets", true)
		flag("crateMenu", true)
		UI.setSideAlert("Pets", true)
	end,
})

-- moreArrow (issue 1593): the side menu's arrow at the grid's top right, closed with the first-time "!", and open
-- with a Check in "!" on its button inside the tray.
table.insert(SCENES, {
	"MoreArrowFirst",
	function()
		allButtons(true)
		flag("moreArrow", true)
		UI.setMoreFirst(true)
	end,
})
table.insert(SCENES, {
	"MoreArrowOpenAlert",
	function()
		allButtons(true)
		flag("moreArrow", true)
		UI.setSideAlert("Checkin", true)
		UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons").openTray()
	end,
})
-- The More tray open while a day event's line shows at the top middle (Sync-Agent's run on dev 3bdf1688, small
-- phone: the Bow Day pill lay over the tray's Quests, Gifts and Pets tiles, so a tap on Pets opened Bow Day).
table.insert(SCENES, {
	"MoreTrayDay",
	function()
		allButtons(true)
		flag("moreArrow", true)
		flag("dayEvents", true)
		flag("spaSupplies", true) -- six tiles as on dev: "Settings" and "Supplies" side by side
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local now = workspace:GetServerTimeNow()
		ReplicatedStorage:SetAttribute("DayEvent", "BowDay")
		ReplicatedStorage:SetAttribute("DayEventEnds", now + 80 * 60)
		ReplicatedStorage:SetAttribute("DayEventNext", "LuckyDay")
		ReplicatedStorage:SetAttribute("DayEventNextAt", now + 140 * 60)
		UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons").openTray()
	end,
})
-- (catPass, issue 1883) The CatPass window: level 4 being filled, level 1 claimed, levels 2 and 3 waiting, a crate
-- with its chance badge in view, and the paid track not bought with its button and real price.
local function catPassState(points: number, owned: boolean, paidOn: boolean): { [string]: any }
	return {
		season = 1,
		daysLeft = 23,
		points = points,
		level = points // 100,
		inLevel = points % 100,
		free = { ["1"] = true },
		paid = if owned then { ["1"] = true, ["2"] = true } else {},
		owned = owned,
		paidOn = paidOn,
	}
end
table.insert(SCENES, {
	"CatPass",
	function()
		flag("catPass", true)
		flag("catPassPaid", true)
		UI.setCatPass(catPassState(340, false, true), 199, true)
		UI.open("CatPass")
	end,
})
-- (passLayout, issue 1983) Motion-FX's tidy cards with the row called Paid, and the Buy button naming the track the
-- same way ("Paid" and Roblox's price, Derek 2026-12-07: "change it to paid from plus").
table.insert(SCENES, {
	"CatPassLaid",
	function()
		flag("catPass", true)
		flag("catPassPaid", true)
		flag("passLayout", true)
		UI.setCatPass(catPassState(340, false, true), 199, true)
		UI.open("CatPass")
	end,
})
-- The paid track bought: its level 3 waits beside the free ones, with Claim all, and no buy button.
table.insert(SCENES, {
	"CatPassPaid",
	function()
		flag("catPass", true)
		flag("catPassPaid", true)
		UI.setCatPass(catPassState(340, true, true), nil, true)
		UI.open("CatPass")
	end,
})
-- (passWear, issue 1883) Outfits and a theme the player owns are buttons on their own tiles: the Bow tie is on
-- (gold, "On"), the Flower crown says "Wear" and the Mint walls say "Use". CatPassNone, the next scene, clears it.
table.insert(SCENES, {
	"CatPassWear",
	function()
		flag("catPass", true)
		flag("catPassPaid", true)
		flag("passWear", true)
		local state = catPassState(1050, true, true)
		for level = 1, 10 do
			state.free[tostring(level)] = true
		end
		for level = 1, 5 do
			state.paid[tostring(level)] = true
		end
		UI.setPassWear({
			owned = { outfit = { "BowTie", "FlowerCrown" }, theme = { "Mint" } },
			wear = { outfit = "BowTie" },
		})
		UI.setCatPass(state, nil, true)
		UI.open("CatPass")
	end,
})
-- (passWear, issue 1983) The outfits and themes page: every outfit on top and every theme under it, the owned ones
-- as buttons and the rest with a lock, and the page button showing the paw to come back.
table.insert(SCENES, {
	"CatPassWearPage",
	function()
		flag("catPass", true)
		flag("catPassPaid", true)
		flag("passWear", true)
		UI.setPassWear({
			owned = { outfit = { "BowTie", "FlowerCrown" }, theme = { "Mint" } },
			wear = { outfit = "BowTie", theme = "Mint" },
		})
		UI.setCatPass(catPassState(1050, true, true), nil, true)
		UI.open("CatPass")
		UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CatPassWindow").showWear(true)
	end,
})
-- (christmasEvent, issue 2177) The CatPass in its Christmas look while the event runs: the winter scene with the level
-- badge, the days and the next big reward, the numbers' line between the Free and Paid rows, and Claim all with its
-- count. Then the paid track bought with the laid out cards, the outfits page in the look, and the event over (switch
-- on, ChristmasOn false): the plain look again.
local function catPassXmas(running: boolean)
	flag("catPass", true)
	flag("catPassPaid", true)
	flag("christmasEvent", true)
	workspace:SetAttribute("ChristmasOn", running)
	flag("passWear", false) -- the wear scene sets its own
	UI.setPassWear(nil)
end
table.insert(SCENES, {
	"CatPassXmas",
	function()
		catPassXmas(true)
		UI.setCatPass(catPassState(340, false, true), 199, true)
		UI.open("CatPass")
	end,
})
table.insert(SCENES, {
	"CatPassXmasPaid",
	function()
		catPassXmas(true)
		flag("passLayout", true)
		UI.setCatPass(catPassState(1270, true, true), nil, true)
		UI.open("CatPass")
	end,
})
table.insert(SCENES, {
	"CatPassXmasWear",
	function()
		catPassXmas(true)
		flag("passWear", true)
		UI.setPassWear({
			owned = { outfit = { "BowTie" }, theme = {} },
			wear = { outfit = "BowTie" },
		})
		UI.setCatPass(catPassState(1050, true, true), nil, true)
		UI.open("CatPass")
		UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CatPassWindow").showWear(true)
	end,
})
table.insert(SCENES, {
	"CatPassXmasOver",
	function()
		catPassXmas(false)
		UI.setCatPass(catPassState(340, false, true), 199, true)
		UI.open("CatPass")
	end,
})
-- Between seasons: the window says a new CatPass starts soon.
table.insert(SCENES, {
	"CatPassNone",
	function()
		flag("catPass", true)
		flag("passWear", false)
		UI.setPassWear(nil)
		UI.setCatPass(nil, nil, false)
		UI.open("CatPass")
	end,
})
-- The More tray with the CatPass button and its "!" while a reward waits.
table.insert(SCENES, {
	"MoreTrayCatPass",
	function()
		allButtons(true)
		flag("moreArrow", true)
		flag("spaSupplies", true)
		flag("catPass", true)
		game:GetService("Players").LocalPlayer:SetAttribute("CatPassSeason", 1)
		UI.setSideAlert("CatPass", true)
		UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons").openTray()
	end,
})
-- A wash while a day event's line would show at the top middle (Sync-Agent's new-save run, desktop size: the Bow
-- Day pill lay on the middle of the step line during every wash). The line steps aside for the wash.
table.insert(SCENES, {
	"HudWashDay",
	function()
		hud(true)
		flag("dayEvents", true)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local now = workspace:GetServerTimeNow()
		ReplicatedStorage:SetAttribute("DayEvent", "BowDay")
		ReplicatedStorage:SetAttribute("DayEventEnds", now + 80 * 60)
		ReplicatedStorage:SetAttribute("DayEventNext", "LuckyDay")
		ReplicatedStorage:SetAttribute("DayEventNextAt", now + 140 * 60)
		UI.setWashStage("styled")
	end,
})
table.insert(SCENES, {
	"MoreArrowClosedAlert",
	function()
		allButtons(true)
		flag("moreArrow", true)
		UI.setSideAlert("Checkin", true)
	end,
})

-- settingsMain (issue 1754): Settings as the grid's fourth button under Build, with the tray closed and open (five
-- tiles left in the tray).
table.insert(SCENES, {
	"SettingsMain",
	function()
		allButtons(true)
		flag("moreArrow", true)
		flag("settingsMain", true)
	end,
})
table.insert(SCENES, {
	"SettingsMainOpen",
	function()
		allButtons(true)
		flag("moreArrow", true)
		flag("spaSupplies", true)
		flag("settingsMain", true)
		UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons").openTray()
	end,
})

-- questTabs (issue 1519): the Quests window as two tabs, Today and This week (with the weekly crate's bar).
for _, scene in table.clone(SCENES) do
	if scene[1] == "Quests" then
		local open = scene[2]
		table.insert(SCENES, {
			"QuestsTabs",
			function()
				flag("menuContrast2", true)
				flag("menuContrast3", true)
				flag("questTabs", true)
				open()
				UI.questTab("today")
			end,
		})
		table.insert(SCENES, {
			"QuestsTabsWeek",
			function()
				flag("menuContrast2", true)
				flag("menuContrast3", true)
				flag("questTabs", true)
				open()
				UI.questTab("week")
			end,
		})
	end
end

-- crateBanner (issue 1738): the weekly crate as a banner in the tab row, on both tabs.
for _, scene in table.clone(SCENES) do
	if scene[1] == "Quests" or scene[1] == "QuestsTaken" then
		local open = scene[2]
		for _, which in { "today", "week" } do
			table.insert(SCENES, {
				`{scene[1]}Banner{if which == "today" then "" else "Week"}`,
				function()
					flag("menuContrast2", true)
					flag("menuContrast3", true)
					flag("questTabs", true)
					flag("dailyThree", true)
					flag("crateBanner", true)
					open()
					UI.questTab(which)
				end,
			})
		end
	end
end

-- crateWeek (issue 1891): the banner says "Week 1/3"
for _, scene in table.clone(SCENES) do
	if scene[1] == "Quests" then
		local open = scene[2]
		table.insert(SCENES, {
			"QuestsBannerSays",
			function()
				flag("menuContrast2", true)
				flag("menuContrast3", true)
				flag("questTabs", true)
				flag("dailyThree", true)
				flag("crateBanner", true)
				flag("crateWeek", true)
				open()
				UI.questTab("today")
			end,
		})
	end
end

-- builderAd (issue 1991): the 2 builders offer as a gold card at the right end of the tabs row
for _, scene in table.clone(SCENES) do
	if scene[1] == "BuildBusyOffer" then
		local open = scene[2]
		table.insert(SCENES, {
			"BuildBuilderAd",
			function()
				flag("builderAd", true)
				open()
			end,
		})
	end
end

-- crateRow (issue 1985): the weekly crate as one card after the week's quests, and Today with no crate
for _, scene in table.clone(SCENES) do
	if scene[1] == "Quests" then
		local open = scene[2]
		for _, which in { "today", "week" } do
			table.insert(SCENES, {
				`QuestsCrateRow_{which}`,
				function()
					flag("menuContrast2", true)
					flag("menuContrast3", true)
					flag("questTabs", true)
					flag("dailyThree", true)
					flag("crateBanner", true)
					flag("crateWeek", true)
					flag("crateRow", true)
					open()
					UI.questTab(which :: any)
				end,
			})
		end
	end
end

-- questPassAwards (issue 2215): Awards and Pass tabs after Today and This week. Awards: five tracks (one star waiting,
-- one full) and four titles (one worn, one owned, two locked) so the list scrolls; Pass: level 3 of the CatPass with
-- two rewards waiting. Each tab, then the Pass tab alone (no tracks sent yet).
local QUEST_AWARDS = {
	tracks = {
		{
			id = "wash",
			name = "Cat Washer",
			icon = "Paw",
			count = 12,
			target = 50,
			stars = 1,
			tiers = 4,
			reward = "200 coins",
			title = "Rookie Washer",
		},
		{
			id = "fiveStar",
			name = "Perfectionist",
			icon = "Star",
			count = 10,
			target = 10,
			stars = 0,
			tiers = 4,
			reward = "100 coins",
			ready = true,
		},
		{
			id = "bows",
			name = "Bow Master",
			icon = "Bow",
			count = 3,
			target = 10,
			stars = 0,
			tiers = 4,
			reward = "100 coins",
		},
		{
			id = "coins",
			name = "Big Earner",
			icon = "Coins",
			count = 25000,
			target = 100000,
			stars = 2,
			tiers = 5,
			reward = "Crate",
			title = "Rich Spa",
		},
		{
			id = "pets",
			name = "Pet Finder",
			icon = "Gift",
			count = 40,
			target = 40,
			stars = 4,
			tiers = 4,
		},
	},
	titles = {
		{
			id = "rookie",
			name = "Rookie Washer",
			icon = "Paw",
			owned = true,
			worn = true,
			bonus = "Faster scrub",
		},
		{ id = "petPal", name = "Pet Pal", icon = "Gift", owned = true, bonus = "More pet luck" },
		{ id = "pro", name = "Pro Washer", icon = "Paw", owned = false, from = "Cat Washer" },
		{ id = "rich", name = "Rich Spa", icon = "Coins", owned = false, from = "Big Earner" },
	},
}
for _, scene in table.clone(SCENES) do
	if scene[1] == "Quests" then
		local open = scene[2]
		for _, which in { "today", "week", "awards", "pass", "passOnly" } do
			table.insert(SCENES, {
				`QuestsPassAwards_{which}`,
				function()
					flag("menuContrast2", true)
					flag("menuContrast3", true)
					flag("questTabs", true)
					flag("dailyThree", true)
					flag("crateBanner", true)
					flag("crateWeek", true)
					flag("crateRow", true)
					flag("catPass", true)
					flag("questPassAwards", true)
					UI.setCatPass(catPassState(340, false, true), 199, true)
					UI.setAwards(if which == "passOnly" then nil else QUEST_AWARDS)
					open()
					UI.questTab((if which == "passOnly" then "pass" else which) :: any)
				end,
			})
		end
	end
end

-- dailyThree (issue 1580): the Today tab with the three daily quests a new day draws, one done, as dev shows it.
table.insert(SCENES, {
	"QuestsTabsThree",
	function()
		flag("quests", true)
		flag("crateWindow", true)
		flag("menuContrast2", true)
		flag("menuContrast3", true)
		flag("questTabs", true)
		flag("dailyThree", true)
		local QuestViewRules = UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
		UI.setQuests(
			QuestViewRules.clean({
				{
					id = "wash5",
					text = "Wash 5 customer cats",
					goal = 5,
					progress = 5,
					coins = 50,
					done = true,
				},
				{
					id = "dirty2",
					text = "Wash 2 cats at dirt level 3 or 4",
					goal = 2,
					progress = 1,
					coins = 60,
				},
				{
					id = "stars3x4",
					text = "Get 3 stars 4 times",
					goal = 4,
					progress = 0,
					coins = 50,
				},
				{
					id = "wStars20",
					text = "Get 3 stars on 20 cats",
					goal = 20,
					progress = 4,
					coins = 300,
					weekly = true,
				},
			}),
			false,
			false
		)
		UI.open("Quests")
		UI.questTab("today")
	end,
})

-- buildRead (issue 1508): the Build and Upgrades tabs with big pictures on a sky blue tile and a green "what it does"
-- line, with the menu contrast switches dev has on.
for _, scene in table.clone(SCENES) do
	if scene[1] == "BuildTabs" or scene[1] == "BuildTabsUpgrades" or scene[1] == "BuildTiers" then
		local open = scene[2]
		table.insert(SCENES, {
			"BuildRead" .. string.sub(scene[1] :: string, 6),
			function()
				flag("menuContrast2", true)
				flag("menuContrast3", true)
				flag("buildRead", true)
				open()
			end,
		})
	end
end

-- hudCompact (issues 1575 and 1578): the phone scenes with the quest tracker and the Starter Pack ad, with the smaller
-- tracker at the top right and the smaller ad kept under it at the side.
for _, scene in table.clone(SCENES) do
	if scene[1] == "HudStarterStayTracker" or scene[1] == "QuestTracker" then
		local open = scene[2]
		table.insert(SCENES, {
			if scene[1] == "QuestTracker"
				then "HudCompactQuestTracker"
				else "HudCompactStarterStayTracker",
			function()
				flag("hudCompact", true)
				open()
			end,
		})
	end
end

-- chipFit (issue 1586): the Pets window's pills, names and slot taps with the fit switch on.
for _, scene in table.clone(SCENES) do
	if scene[1] == "Pets" or scene[1] == "PetsSecond" or scene[1] == "PetsNames" then
		local open = scene[2]
		table.insert(SCENES, {
			"ChipFit" .. (scene[1] :: string),
			function()
				flag("chipFit", true)
				open()
			end,
		})
	end
end

-- petPerks (issue 1503): the pets' other perks on the crate's chance list, the pet tiles and the player's slot row.
for _, scene in table.clone(SCENES) do
	if scene[1] == "Crate" or scene[1] == "PetsBreakdown" then
		local open = scene[2]
		table.insert(SCENES, {
			if scene[1] == "Crate" then "CratePerks" else "PetsPerks",
			function()
				flag("menuContrast2", true)
				flag("menuContrast3", true)
				flag("petLines", true)
				flag("petOddsRead", true)
				flag("petsRead", true)
				flag("petPerks", true)
				-- "+20% tips, 2 more" under a pill ran past the card on a small phone: crateRowFit is the fix,
				-- and goes on wherever petPerks does (issue 1599)
				flag("crateRowFit", true)
				open()
			end,
		})
	end
end

-- buildPin (issue 1591): the Build window with a running and a ready build pinned at its top.
for _, scene in table.clone(SCENES) do
	if scene[1] == "Build" then
		local open = scene[2]
		table.insert(SCENES, {
			"BuildPinned",
			function()
				flag("buildTrack", true)
				flag("buildPin", true)
				UI.setBuildTrack(
					{ room = { item = "VipRoom", endsAt = os.time() + 5400 } },
					0,
					{ "ThirdTub" }
				)
				open()
			end,
		})
	end
end

-- finishPill (issue 1755): Finish now on a running build's pill. One running build with its price beside a ready one;
-- two running builds, one with a price and one a saved finish covers (a second row where one is too narrow).
for _, scene in table.clone(SCENES) do
	if scene[1] == "Build" then
		local open = scene[2]
		local function finish(credits: { [string]: number })
			for _, name in { "buildTrack", "buildPin", "buildWindow", "finishNow", "finishPill" } do
				flag(name, true)
			end
			local FinishPillRules = UIShim.require("ReplicatedStorage.Shared.FinishPillRules")
			local prices = { FinishTier1 = 5, FinishTier2 = 15, FinishTier3 = 35 }
			UI.useBuildFinish(function(slot: string, left: number)
				return FinishPillRules.offer(slot, left, credits, function(key: string): number?
					return prices[key]
				end)
			end, function() end)
		end
		table.insert(SCENES, {
			"BuildPinnedFinish",
			function()
				finish({})
				UI.setBuildTrack(
					{ room = { item = "VipRoom", endsAt = os.time() + 5400 } },
					0,
					{ "ThirdTub" }
				)
				open()
			end,
		})
		table.insert(SCENES, {
			"BuildPinnedFinishTwo",
			function()
				finish({ ["2"] = 1 })
				UI.setBuildTrack({
					room = { item = "VipRoom", endsAt = os.time() + 5400 },
					station = { item = "ThirdTub", endsAt = os.time() + 1500 },
				}, 0, {})
				open()
			end,
		})
	end
end

-- pillBell (issue 1837): the long build bell beside its pill in the Build window. A long build by itself, then two
-- running builds with Finish now buttons, the bell on the one that finishes last.
for _, scene in table.clone(SCENES) do
	if scene[1] == "Build" then
		local open = scene[2]
		local function bell(slot: string, withFinish: boolean)
			for _, name in { "buildTrack", "buildPin", "buildWindow", "longBuildOffer", "pillBell" } do
				flag(name, true)
			end
			UI.useBuildBell(function()
				return slot
			end, function() end)
			if withFinish then
				flag("finishNow", true)
				flag("finishPill", true)
				local FinishPillRules = UIShim.require("ReplicatedStorage.Shared.FinishPillRules")
				local prices = { FinishTier1 = 5, FinishTier2 = 15, FinishTier3 = 35 }
				UI.useBuildFinish(function(at: string, left: number)
					return FinishPillRules.offer(at, left, {}, function(key: string): number?
						return prices[key]
					end)
				end, function() end)
			end
		end
		table.insert(SCENES, {
			"BuildPinnedBell",
			function()
				bell("room", false)
				UI.setBuildTrack(
					{ room = { item = "VipRoom", endsAt = os.time() + 5400 } },
					0,
					{ "ThirdTub" }
				)
				open()
			end,
		})
		table.insert(SCENES, {
			"BuildPinnedBellFinish",
			function()
				bell("room", true)
				UI.setBuildTrack({
					room = { item = "VipRoom", endsAt = os.time() + 5400 },
					station = { item = "ThirdTub", endsAt = os.time() + 1500 },
				}, 0, {})
				open()
			end,
		})
	end
end

-- bonusPics (issue 1587): a picture in front of every bonus line, on the pet tiles, the slot rows and the crate's
-- chance list, with the perks on (as dev has them) and without.
for _, scene in table.clone(SCENES) do
	local name = scene[1] :: string
	if
		name == "CratePerks"
		or name == "PetsPerks"
		or name == "Crate"
		or name == "PetsBreakdown"
	then
		local open = scene[2]
		table.insert(SCENES, {
			"BonusPics" .. name,
			function()
				flag("bonusPics", true)
				open()
			end,
		})
	end
end

-- equipBest (issue 1585): the Equip Best button under the slots, on the pets screens as dev has them.
for _, scene in table.clone(SCENES) do
	local name = scene[1] :: string
	if
		name == "PetsPerks"
		or name == "PetsBreakdown"
		or name == "Pets"
		or name == "BonusPicsPetsPerks"
	then
		local open = scene[2]
		table.insert(SCENES, {
			"EquipBest" .. name,
			function()
				flag("equipBest", true)
				open()
			end,
		})
	end
end

-- dailyThree (issue 1580): the weekly crate card at the top of the Quests window on both tabs.
for _, scene in table.clone(SCENES) do
	local name = scene[1] :: string
	if name == "QuestsTabs" or name == "QuestsTabsWeek" then
		local open = scene[2]
		table.insert(SCENES, {
			"CrateTop" .. name,
			function()
				flag("dailyThree", true)
				open()
				-- three dailies, as the switch draws them
				local QuestViewRules = UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
				UI.setQuests(
					QuestViewRules.clean({
						{
							id = "wash5",
							text = "Wash 5 customer cats",
							goal = 5,
							progress = 5,
							coins = 50,
							done = true,
						},
						{
							id = "dirty2",
							text = "Wash 2 cats at dirt level 3 or 4",
							goal = 2,
							progress = 1,
							coins = 60,
						},
						{
							id = "bow3",
							text = "Put a bow on 3 cats",
							goal = 3,
							progress = 0,
							coins = 40,
						},
						{
							id = "wStars20",
							text = "Get 3 stars on 20 cats",
							goal = 20,
							progress = 20,
							coins = 300,
							weekly = true,
							done = true,
						},
						{
							id = "wSpecial2",
							text = "Wash 2 special visitors' cats",
							goal = 2,
							progress = 1,
							coins = 300,
							weekly = true,
						},
						{
							id = "wDirt4x10",
							text = "Wash 10 cats at dirt level 4",
							goal = 10,
							progress = 4,
							coins = 300,
							weekly = true,
						},
					}),
					false,
					true
				)
			end,
		})
	end
end

-- guideQuest (issue 1581): the side panel shows the guide quest's one step, with its picture, count and coins, in
-- place of the dailies; a counting step, a step done in one go and a long "Wash N cats" past the chain.
for _, scene in table.clone(SCENES) do
	if scene[1] == "QuestTracker" or scene[1] == "HudCompactQuestTracker" then
		local open = scene[2]
		local GuideViewRules = UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
		for _, case in { { "Count", 1, 2 }, { "Once", 3, 0 }, { "More", 40, 123 } } do
			table.insert(SCENES, {
				`Guide{case[1]}{scene[1]}`,
				function()
					open()
					flag("guideQuest", true)
					UI.setGuide(GuideViewRules.line(case[2], case[3]))
				end,
			})
		end
	end
end

-- guideGo and guideClaim (issues 1894 and 1895): the guide step's one button, gold Go while the step is open and
-- green Claim once it is done.
for _, scene in table.clone(SCENES) do
	if scene[1] == "QuestTracker" or scene[1] == "HudCompactQuestTracker" then
		local open = scene[2]
		local GuideViewRules = UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
		for _, case in { { "Go", 1, 2, false }, { "Claim", 11, 0, true } } do
			table.insert(SCENES, {
				`Guide{case[1]}{scene[1]}`,
				function()
					open()
					flag("guideQuest", true)
					flag("guideGo", true)
					flag("guideClaim", true)
					UI.setGuide(GuideViewRules.line(case[2], case[3], false, case[4]))
				end,
			})
		end
	end
end

-- goSmall (issue 1984): Go as a small pale button at the right end of its row
for _, scene in table.clone(SCENES) do
	if scene[1] == "QuestTracker" or scene[1] == "HudCompactQuestTracker" then
		local open = scene[2]
		local GuideViewRules = UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
		table.insert(SCENES, {
			`GuideGoSmall{scene[1]}`,
			function()
				open()
				flag("guideQuest", true)
				flag("guideGo", true)
				flag("goSmall", true)
				flag("goalPics", true)
				UI.setGuide(GuideViewRules.line(1, 2, false, false))
			end,
		})
	end
end

-- gettingStarted (issue 2210): the guide card as the Getting Started line, with the day row (two days taken, the
-- third waiting), then Claim on a done step, then a long step's words with no day row (first card done)
for _, scene in table.clone(SCENES) do
	if scene[1] == "QuestTracker" or scene[1] == "HudCompactQuestTracker" then
		local open = scene[2]
		local GuideRules = UIShim.require("ReplicatedStorage.Shared.GuideRules")
		local GuideViewRules = UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
		for _, case in { { "Go", 5, false, 3, 2 }, { "Claim", 2, true, 1, 0 }, { "Long", 10, false, nil, 7 } } do
			table.insert(SCENES, {
				`Started{case[1]}{scene[1]}`,
				function()
					open()
					flag("guideQuest", true)
					flag("guideGo", true)
					flag("guideClaim", true)
					flag("goalPics", true)
					flag("checkinCard", true)
					flag("checkinBest", true)
					flag("gettingStarted", true)
					local me = game:GetService("Players").LocalPlayer
					me:SetAttribute("CheckinReady", case[4])
					me:SetAttribute("CheckinDays", case[5])
					UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + case[2], 0, false, case[3]))
				end,
			})
		end
	end
end

-- plainWords (issue 1445): the screens that hold a reworded line, with the switch on: the gift board's "Check", the
-- check in card's lead, the crate's note, the pets' "Empty. Tap here, then tap a pet" and the shop info lines.
for _, name in
	{
		"GiftVerify",
		"GiftVerifyNotYet",
		"GiftVerifyWait",
		"Checkin",
		"Crate",
		"PetsBreakdownRead", -- with petsRead, as dev has it
		"Feedback",
		"ShopRevampInfoGoldenSponge",
	}
do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "Plain",
				function()
					flag("plainWords", true)
					open()
				end,
			})
		end
	end
end
-- the Second Builder's info card, which has no scene of its own to clone
for _, scene in table.clone(SCENES) do
	if scene[1] == "Shop" then
		local open = scene[2]
		table.insert(SCENES, {
			"ShopRevampInfoSecondBuilderPlain",
			function()
				flag("shopRevamp", true)
				flag("shopInfo", true)
				flag("plainWords", true)
				open()
				UI.showShopInfo("SecondBuilder")
			end,
		})
	end
end
-- the words swapped inside lines: the Build window's "Level 2 to 3" and the gift card's "Favorite"
for _, name in { "BuildTiers", "FreeGiftsReady" } do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "Plain",
				function()
					flag("plainWords", true)
					open()
				end,
			})
		end
	end
end
-- (christmasEvent, issue 2051) Winter Bells: the bell count and full day bar (with its moon and the gift's red dot)
-- inside the coin pill with the longest coins, then the Event Booth window with the gift, a present to pick, a price
-- tapped once (the tick), owned items and ones the bells do not cover yet.
local function bells(open, gift, present)
	flag("christmasEvent", true)
	allButtons(true)
	UI.setCoins(1234567)
	UI.setWashStage(nil)
	local BellViewRules = UIShim.require("ReplicatedStorage.Shared.BellViewRules")
	local owned = { "SantaHat", "Wreath" }
	local pill = BellViewRules.pill(true, true, 12345, 350, gift, present)
	UI.setBells(pill, {
		bells = pill.text,
		gift = gift,
		rows = BellViewRules.rows(owned, 1000),
		presents = BellViewRules.presents(present, owned),
	})
	if open then
		UI.open("EventBooth")
		local booth =
			UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.EventBoothWindow")
		booth.arm("KnitScarf")
	end
end
table.insert(SCENES, {
	"BellPill",
	function()
		bells(false, true, false)
	end,
})
table.insert(SCENES, {
	"EventBooth",
	function()
		bells(true, true, true)
	end,
})
table.insert(SCENES, {
	"EventBoothTaken",
	function()
		bells(true, false, false)
	end,
})
-- (advent, issue 2178) the advent calendar on 15 December: the doors before the event missed, 12 and 13 opened,
-- 14 missed, today's 15 glowing, the rest to come with the big star on 24. Then the booth with its calendar button.
local function advent(card)
	flag("christmasEvent", true)
	flag("advent", true)
	allButtons(true)
	UI.setWashStage(nil)
	local AdventRules = UIShim.require("ReplicatedStorage.Shared.AdventRules")
	local at = AdventRules.DECEMBER_1 + 14 * 86400 + 9 * 3600
	UI.setAdvent(true, true, {
		doors = AdventRules.doors({ 12, 13 }, at, true),
		nextText = if card then nil else "7:00 PM",
	})
	if card then
		UI.open("Advent")
	else
		local BellViewRules = UIShim.require("ReplicatedStorage.Shared.BellViewRules")
		local pill = BellViewRules.pill(true, true, 12345, 350, true, false)
		UI.setBells(pill, {
			bells = pill.text,
			gift = true,
			rows = BellViewRules.rows({}, 1000),
			presents = {},
		})
		UI.open("EventBooth")
	end
end
table.insert(SCENES, {
	"Advent",
	function()
		advent(true)
	end,
})
table.insert(SCENES, {
	"AdventBooth",
	function()
		advent(false)
	end,
})
-- (cosmeticsMenu, issue 2195) the Looks window: the collection bonus line with its next milestone, both tabs, a
-- worn outfit, owned ones and locked ones from the CatPass and the Winter Bells shop (with prices).
local function looks(kind)
	flag("cosmeticsMenu", true)
	flag("passWear", true)
	flag("collectionBonus", true)
	allButtons(true)
	UI.setCoins(1234567)
	UI.setWashStage(nil)
	local CosmeticsViewRules = UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local wear = {
		owned = {
			outfit = { "BowTie", "SantaHat", "ReindeerAntlers" },
			theme = { "Mint", "SnowyRoof" },
		},
		wear = { outfit = "SantaHat", theme = "Mint" },
	}
	local tiles = {}
	for _, tab in CosmeticsViewRules.TABS do
		tiles[tab.kind] = CosmeticsViewRules.tiles(tab.kind, wear, true)
	end
	UI.setCosmetics({ top = CosmeticsViewRules.top(true, 5, wear), tiles = tiles })
	UI.open("Cosmetics")
	UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow").showTab(kind)
end
table.insert(SCENES, {
	"LooksOutfits",
	function()
		looks("outfit")
	end,
})
table.insert(SCENES, {
	"LooksSpa",
	function()
		looks("theme")
	end,
})
-- (townStall, issue 2050) the Travelling Stall's card: the next restock as a clock time, then three slots: the pet
-- bought this window (a tick), a supply bundle the coins cover (price in gold) and a decor piece already in the spa
-- (a tick, no button).
table.insert(SCENES, {
	"Stall",
	function()
		flag("townStall", true)
		allButtons(true)
		UI.setCoins(4000)
		UI.setWashStage(nil)
		local TownStallRules = UIShim.require("ReplicatedStorage.Shared.TownStallRules")
		UI.setStall({
			next = "Next 15:00",
			tiles = {
				{
					slot = "pet",
					pet = "Clover",
					rarity = "Common",
					priceText = "2,000",
					say = "Clover, a Common pet",
					done = true,
					afford = true,
				},
				{
					slot = "supply",
					icon = (TownStallRules.BUNDLES[1] :: any).icon,
					priceText = "1,500",
					say = "Wash Kit: 20 Bubble Shampoo, 20 Speedy Soap",
					done = false,
					afford = true,
				},
				{
					slot = "decor",
					icon = "ShopBuildChandelier",
					priceText = "8,000",
					say = "Chandelier, built at once",
					done = true,
					afford = false,
				},
			},
		})
		UI.open("Stall")
	end,
})
-- the favourite ask's bubble with "Favorite" in its line and on its button
table.insert(SCENES, {
	"FavouriteAskPlain",
	function()
		hud(true)
		flag("sudsBubble", true)
		flag("plainWords", true)
		UI.setCoins(1240)
		UI.setWashStage(nil)
		local FavouriteAskRules = UIShim.require("ReplicatedStorage.Shared.FavouriteAskRules")
		local PlainWordsRules = UIShim.require("ReplicatedStorage.Shared.PlainWordsRules")
		local bubble = table.clone(FavouriteAskRules.BUBBLE)
		bubble.line = PlainWordsRules.wordsNow(bubble.line)
		bubble.button = PlainWordsRules.wordsNow(bubble.button)
		UI.showBubble(bubble)
	end,
})
-- and the notify ask's bubble with its new title
table.insert(SCENES, {
	"NotifyAskPlain",
	function()
		hud(true)
		flag("sudsBubble", true)
		flag("plainWords", true)
		UI.setCoins(1240)
		UI.setWashStage(nil)
		local NotifyAskRules = UIShim.require("ReplicatedStorage.Shared.NotifyAskRules")
		local PlainWordsRules = UIShim.require("ReplicatedStorage.Shared.PlainWordsRules")
		local bubble = table.clone(NotifyAskRules.BUBBLE)
		bubble.title = PlainWordsRules.now(bubble.title)
		UI.showBubble(bubble)
	end,
})

-- hudRoom (issue 1598, Review-QA's UI gate run on dev): the side buttons step aside for the full recap card in the
-- middle (on a small phone its "Great job!" ran under Build and More), the events banner steps aside for it (its lines
-- ran under the card's X), and the quest tracker's count box grows to fit "123 / 500".
for _, name in { "RecapRows", "GuideMoreQuestTracker", "GuideMoreHudCompactQuestTracker" } do
	for _, scene in table.clone(SCENES) do
		if scene[1] == name then
			local open = scene[2]
			table.insert(SCENES, {
				name .. "Room",
				function()
					flag("hudRoom", true)
					open()
				end,
			})
		end
	end
end
for _, room in { false, true } do
	table.insert(SCENES, {
		if room then "RecapEventsRoom" else "RecapEvents",
		function()
			flag("hudRoom", room)
			flag("liveEvents", true)
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local ends = workspace:GetServerTimeNow() + 76 * 60
			ReplicatedStorage:SetAttribute("Event_coins", 2)
			ReplicatedStorage:SetAttribute("Event_coinsEnds", ends)
			ReplicatedStorage:SetAttribute("Event_visitors", 1.5)
			ReplicatedStorage:SetAttribute("Event_visitorsEnds", ends)
			allButtons(true)
			recap(true)
		end,
	})
end

-- starSplit (issue 1750): a Legendary cat washed to 3 stars gives 7: three stars drawn, a gold "+4" pill beside them
-- and "+7 stars", on the full card, the side card and the strip.
for _, case in { { "", true, false }, { "Side", true, true }, { "Strip", false, false } } do
	table.insert(SCENES, {
		`RecapStarSplit{case[1]}`,
		function()
			flag("starSplit", true)
			flag("recapCard", true)
			flag("recapSide", case[3])
			hud(true)
			UI.setCoins(999999)
			UI.showRecap({
				cat = "Marshmallow",
				rarity = "Legendary",
				coins = 80,
				tip = 15,
				bonus = 12,
				grade = 3,
				stars = 7,
				isNew = true,
				full = case[2],
			})
		end,
	})
end

-- fiveStars (issue 1751): the score out of 5. A Legendary cat washed to 3/5 (three gold stars, the heart and the
-- sparkle faded, "3/5" and the gold "+4" pill) on the full card, the side card and the strip; a 5/5 with its doubled
-- tip; and a slow wash picked up early, 2/5, with the clock, bolt and sparkle faded between and after its stars.
for _, case in
	{
		{ "3", true, false, 3, 7, 7, "Legendary", "Marshmallow" },
		{ "3Side", true, true, 3, 7, 7, "Legendary", "Marshmallow" },
		{ "3Strip", false, false, 3, 7, 7, "Legendary", "Marshmallow" },
		{ "5", true, false, 5, 31, 5, "Common", "Biscuit" },
		{ "5Side", true, true, 5, 31, 5, "Common", "Biscuit" },
		{ "2", true, false, 2, 9, 3, "Uncommon", "Mossy" },
		{ "2Strip", false, false, 2, 9, 3, "Uncommon", "Mossy" },
	}
do
	table.insert(SCENES, {
		`RecapFive{case[1]}`,
		function()
			flag("starSplit", true)
			flag("recapCard", true)
			flag("recapSide", case[3])
			hud(true)
			UI.setCoins(999999)
			UI.showRecap({
				cat = case[8],
				rarity = case[7],
				coins = 80,
				speed = if case[4] > 1 then 8 * case[4] else 0,
				tip = if case[4] == 5 then 30 else 15,
				bonus = 12,
				grade = math.min(case[4], 3),
				score = case[4],
				earned = case[5],
				stars = case[6],
				isNew = false,
				full = case[2],
			})
		end,
	})
end

-- starsPlain (issues 1869 and 1885): five stars, gold or faded, and "3/5", with no "+N" pill: the Legendary 3/5 on
-- the full card and the strip
for _, case in { { "", true }, { "Strip", false } } do
	table.insert(SCENES, {
		`RecapPlain{case[1]}`,
		function()
			flag("starSplit", true)
			flag("recapCard", true)
			flag("starsPlain", true)
			hud(true)
			UI.setCoins(999999)
			UI.showRecap({
				cat = "Marshmallow",
				rarity = "Legendary",
				coins = 80,
				speed = 24,
				tip = 15,
				bonus = 12,
				grade = 3,
				score = 3,
				earned = 7,
				stars = 7,
				isNew = false,
				full = case[2],
			})
		end,
	})
end

-- (dropButton, issue 1981) The Drop button at the bottom middle while a cat is carried, over the full HUD.
table.insert(SCENES, {
	"DropButton",
	function()
		flag("dropButton", true)
		allButtons(true)
		UI.setDrop(true)
	end,
})

-- (townMap, issue 2047) The town map card over the full HUD: five spas taken (the player's own is 3), one empty, a red
-- dot on the stall; then the stall's small card with Go; then Go dimmed while a cat is carried; then the Home button
-- at the bottom middle, raised over the Drop button while carrying.
local function townMap(pick, carry)
	flag("townRing", true)
	flag("townMap", true)
	allButtons(true)
	game:GetService("Players").LocalPlayer:SetAttribute("TutorialDone", true)
	UI.setTownSpas({
		{ slot = 1, userId = 1, own = false },
		{ slot = 2, userId = 2, own = false },
		{ slot = 3, userId = 3, own = true },
		{ slot = 4, userId = 4, own = false },
		{ slot = 5, userId = nil, own = false },
		{ slot = 6, userId = 6, own = false },
	})
	UI.setTownNew("Stall", true)
	UI.setTownCarrying(carry)
	UI.open("TownMap")
	UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownMapCard").pick(pick)
end
table.insert(SCENES, {
	"TownMapCard",
	function()
		townMap(nil, false)
	end,
})
table.insert(SCENES, {
	"TownMapPick",
	function()
		townMap("Stall", false)
	end,
})
table.insert(SCENES, {
	"TownMapCarrying",
	function()
		townMap("Home", true)
	end,
})
table.insert(SCENES, {
	"TownHome",
	function()
		flag("townRing", true)
		flag("townMap", true)
		flag("dropButton", true)
		allButtons(true)
		game:GetService("Players").LocalPlayer:SetAttribute("TutorialDone", true)
		UI.setTownCarrying(true)
		UI.setDrop(true)
		UI.setTownHome(true)
	end,
})

-- (firstCalm, issue 2005) The HUD before the first cat is washed: of the side buttons only Settings shows, with no
-- More button or badge and no goal card, under the opening's tip line.
table.insert(SCENES, {
	"FirstCalm",
	function()
		flag("firstCalm", true)
		allButtons(true)
		flag("tutorialTip", true)
		UI.setTip({ step = 2, total = 3, say = "Carry him to the tub" })
		UI.setFirstCalm(true)
	end,
})

-- stuckPointer (issue 2211): the hand over the Next goal's HUD button with the goal card beside it, and the card alone
-- for a goal with no button (a wash goal). It sits in its own layer (StuckPointer), not in the HUD.
local function stuckShow(withButton)
	flag("stuckPointer", true)
	local StuckPointer = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.StuckPointer")
	local GuideViewRules = UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	local SideButtons = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
	StuckPointer.build(game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"), function() end)
	local line, button = nil, nil
	for at = 1, 60 do
		local candidate = GuideViewRules.line(at, 0, false, false)
		local window = candidate and GuideViewRules.go(candidate.id).window
		if candidate and ((window ~= nil) == withButton) then
			local found = window and SideButtons.find(window)
			if not withButton or (found and found.Visible) then
				line, button = candidate, found
				break
			end
		end
	end
	if line then
		StuckPointer.show(button, { text = line.text, picture = GuideViewRules.pictureOf(line, function()
			return true
		end) })
	end
end
table.insert(SCENES, {
	"StuckPointer",
	function()
		stuckShow(true)
	end,
})
table.insert(SCENES, {
	"StuckPointerCardOnly",
	function()
		stuckShow(false)
	end,
})

-- (eventGacha, issue 2194) the snow globe rolls: the card with its chances, the three rolls with Robux prices, x1 tapped
-- once, sure in 7, shards and the featured items, and the last x10's results; then the full odds page.
local function snowGlobe(odds)
	flag("christmasEvent", true)
	flag("eventGacha", true)
	allButtons(true)
	UI.setWashStage(nil)
	local GachaViewRules = UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
	local raw = {}
	for i, id in
		{
			"SantaHat",
			"KnitScarf",
			"Wreath",
			"ElfHat",
			"SantaHat",
			"StringLights",
			"LitTree",
			"Wreath",
			"Jingle",
			"SnowyRoof",
		}
	do
		table.insert(
			raw,
			{ id = id, new = i ~= 5 and i ~= 8, shards = if i == 5 or i == 8 then 10 else 0 }
		)
	end
	UI.setGacha(true, {
		bells = "1,240",
		sure = GachaViewRules.sureText(7),
		shards = "145",
		rolls = GachaViewRules.rolls(500, { [1] = 49, [5] = 229, [10] = 449 }),
		featured = GachaViewRules.featured({ "LitTree" }, 145),
		results = GachaViewRules.results(raw),
	})
	UI.open("SnowGlobe")
	local window = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GachaWindow")
	window.showOdds(odds)
end
table.insert(SCENES, {
	"SnowGlobe",
	function()
		snowGlobe(false)
	end,
})
table.insert(SCENES, {
	"SnowGlobeOdds",
	function()
		snowGlobe(true)
	end,
})

-- (indexTabs, issue 2189) the tabbed Index; at the end so the switches these scenes turn on reach no older scene.
-- indexTabs (issue 2189): the tabbed Index on the Cats tab. The Common chip with a New! cat, "?" cards and both
-- milestone goals (one to claim), then the Rare chip with a "?" card picked so the side panel shows its chance, then
-- the 24 variants of catVariants on one chip with the HUD's coin pill behind.
table.insert(SCENES, {
	"IndexTabsCats",
	function()
		hud(true)
		UI.setCoins(999999)
		flag("catIndexWindow", true)
		flag("indexTabs", true)
		flag("indexMilestones", true)
		flag("indexNext", true)
		local entries = indexMilestoneEntries(4)
		UI.setIndex(entries, { Muffin = true }, 2)
		UI.setIndexMilestones(indexMilestoneRows(entries, {}), {})
		UI.open("CatIndex")
	end,
})
table.insert(SCENES, {
	"IndexTabsUnknown",
	function()
		hud(true)
		UI.setCoins(999999)
		flag("catIndexWindow", true)
		flag("indexTabs", true)
		UI.setIndex(indexEntries(), {}, 2)
		UI.open("CatIndex")
		local CatRules = UIShim.require("ReplicatedStorage.Shared.CatRules")
		UI.showIndexTab("Cats", "Rare", CatRules.roster().Rare[1])
	end,
})
table.insert(SCENES, {
	"IndexTabsVariants",
	function()
		hud(true)
		UI.setCoins(999999)
		flag("catIndexWindow", true)
		flag("indexTabs", true)
		flag("moreCats", true)
		flag("newCoats", true)
		flag("catVariants", true)
		flag("specialVisitors", true)
		UI.setIndex(indexMilestoneEntries(30), {}, 2)
		UI.open("CatIndex")
	end,
})

-- indexTabs (issue 2189): the Pets tab, with a few pets owned, then during the Winter Bells event on its Event chip.
table.insert(SCENES, {
	"IndexTabsPets",
	function()
		hud(true)
		UI.setCoins(999999)
		flag("catIndexWindow", true)
		flag("indexTabs", true)
		flag("pets", true)
		UI.setIndex(indexEntries(), {}, 2)
		UI.setPets({
			{ id = 1, kind = "Clover", star = 1 },
			{ id = 2, kind = "Angler", star = 2 },
			{ id = 3, kind = "Midas", star = 1 },
		}, {}, false)
		UI.open("CatIndex")
		UI.showIndexTab("Pets", "Common", "Clover")
	end,
})
table.insert(SCENES, {
	"IndexTabsPetsEvent",
	function()
		hud(true)
		UI.setCoins(999999)
		flag("catIndexWindow", true)
		flag("indexTabs", true)
		flag("pets", true)
		workspace:SetAttribute("ChristmasOn", true)
		UI.setIndex(indexEntries(), {}, 2)
		UI.setPets({ { id = 1, kind = "Clover", star = 1 } }, {}, false)
		UI.open("CatIndex")
		UI.showIndexTab("Pets", nil, nil)
	end,
})
-- indexTabs (issue 2189): the Cosmetics tab with two CatPass looks owned, during the Winter Bells event.
table.insert(SCENES, {
	"IndexTabsCosmetics",
	function()
		hud(true)
		UI.setCoins(999999)
		flag("catIndexWindow", true)
		flag("indexTabs", true)
		workspace:SetAttribute("ChristmasOn", true)
		UI.setIndex(indexEntries(), {}, 2)
		UI.setPassWear({ owned = { outfit = { "BowTie", "SantaHat" }, theme = { "Mint" } }, wear = {} })
		UI.open("CatIndex")
		UI.showIndexTab("Cosmetics", "Outfits", "outfit:BowTie")
	end,
})

Scenes.names = {}
for _, scene in SCENES do
	table.insert(Scenes.names, scene[1])
end

function Scenes.open(name)
	for _, scene in SCENES do
		if scene[1] == name then
			scene[2]()
			return
		end
	end
	error("uigate: no scene " .. tostring(name))
end

function Scenes.close()
	UI.closeAll()
	local stuck = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.StuckPointer")
	stuck.hide()
	flag("stuckPointer", false)
	flag("indexTabs", false) -- (indexTabs) the Index button opens the old Cat Index in every other scene
	UI.setDrop(false) -- (dropButton) the Drop button shows only in its own scene
	UI.setTownHome(false) -- (townMap) the Home button, the red dot and the carried look only in their own scenes
	UI.setTownNew("Stall", false)
	UI.setTownCarrying(false)
	game:GetService("Players").LocalPlayer:SetAttribute("TutorialDone", nil)
	flag("townMap", false)
	flag("townRing", false)
	UI.setFirstCalm(false) -- (firstCalm) the held-back HUD shows only in its own scene
	if game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_petCard") then
		UI.closePop() -- (petCard) the pet card stays until tapped, so it goes here
	end
	UI.setPetsAway({}) -- (PetsAsleep) the Zzz marks show only in their own scene
	flag("passLayout", false) -- (CatPassLaid) the laid out pass shows only in its own scene
	flag("tubLook", false) -- (BuildTubLook) the Tub look row shows only in its own scene
	flag("buildBits", false)
	flag("spaTiers", false) -- (BuildSpaTiers) the tier row and tier locks show only in their own scene
	flag("waitSeats", false)
	flag("buildTabs", false)
	do -- (advent) the calendar shows only in its own scenes
		UI.setAdvent(false, false, { doors = {}, nextText = nil })
		flag("advent", false)
	end
	do -- (christmasEvent) the bell pill and the booth show only in their own scenes
		UI.setBells(
			{ shown = false, text = "0", fill = 0, full = false, ready = false },
			{ bells = "0", gift = false, rows = {}, presents = {} }
		)
		flag("christmasEvent", false)
		workspace:SetAttribute("ChristmasOn", nil) -- (CatPassXmas) the event's look only in its own scenes
	end
	UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose("Build")
	UI.setWashStage(nil)
	UI.setWashMeter(nil, nil)
	UI.setWashPlan({})
	hud(false)
	flag("recapCard", false)
	flag("settingsCard", false)
	flag("toastMiddle", false)
	flag("toastTop", false)
	flag("checkinPlus", false) -- (CheckinPlus, issue 1365) back to the first card for the scenes after it
	game:GetService("Players").LocalPlayer:SetAttribute("CheckinWeek", nil)
	flag("catIndexWindow", false)
	flag("queueWindow", false)
	flag("crateWindow", false)
	flag("petsWindow", false)
	flag("helpersWindow", false)
	flag("helperPets", false)
	flag("petLines", false)
	flag("petSingles", false)
	flag("petBreakdown", false) -- PetsBreakdown left it on for PetsLines, PetsSingles and PetsEmpty after it
	flag("launchSale", false)
	flag("menuOnly", false)
	UI.setCanReset(false)
	UI.setFeedback(false, 0, 3)
	flag("feedback", false)
	flag("windowClear", false)
	flag("starterCard", false)
	flag("starterPet", false)
	flag("starterBuilder", false)
	flag("catHotel", false)
	flag("menuContrast2", false)
	flag("menuContrast3", false)
	flag("inkReach", false)
	flag("shortText", false)
	flag("shopRevamp", false)
	flag("shopInfo", false)
	UI.showShopInfo("")
	flag("coinLadder", false)
	flag("giftCrate", false)
	flag("giftFlow", false)
	flag("likeHowTo", false)
	game:GetService("Players").LocalPlayer:SetAttribute("GiftStage", nil)
	flag("giftGroupOnly", false)
	flag("groupVerify", false)
	flag("menuContrast", false)
	UI.showLeaveLines(false)
	UI.setLeaveScreen(false, nil, nil)
	flag("freeRewards", false)
	flag("workers", false)
	flag("checkinCard", false)
	flag("quests", false)
	flag("questTracker", false)
	flag("hudCompact", false)
	flag("bonusPics", false)
	flag("equipBest", false)
	flag("trackerClear", false)
	flag("adInfoClear", false)
	flag("starterStrip", false)
	flag("adJumpClear", false)
	flag("catIndexTidy", false)
	flag("hudRead", false)
	flag("bowGuide", false) -- HudChecklistRead turns it on for its long step words
	flag("indexScroll", false)
	flag("questTabs", false)
	flag("buildRead", false)
	flag("buildTrack", false)
	flag("buildPin", false)
	flag("finishPill", false)
	flag("finishNow", false)
	UI.useBuildFinish(function()
		return nil
	end, function() end)
	flag("pillBell", false)
	flag("longBuildOffer", false)
	flag("coinOffer", false)
	UI.setCoinOffer(false, nil)
	UI.useBuildBell(function()
		return nil
	end, function() end)
	flag("dailyThree", false)
	flag("guideQuest", false)
	flag("guideGo", false)
	flag("goSmall", false)
	flag("gettingStarted", false)
	flag("checkinBest", false)
	game:GetService("Players").LocalPlayer:SetAttribute("CheckinReady", nil)
	game:GetService("Players").LocalPlayer:SetAttribute("CheckinDays", nil)
	flag("petFaces", false)
	flag("builderAd", false)
	flag("goalPics", false)
	flag("crateRow", false)
	flag("inkHoles", false)
	flag("toastNear", false)
	flag("starterTidy", false)
	flag("builtGone", false)
	flag("guideClaim", false)
	flag("hudRoom", false)
	flag("petCard", false)
	-- the live events a scene started end with it, so the banner does not follow into the next scene
	for _, name in { "Event_coins", "Event_coinsEnds", "Event_visitors", "Event_visitorsEnds" } do
		game:GetService("ReplicatedStorage"):SetAttribute(name, nil)
	end
	flag("starSplit", false)
	UI.setGuide(nil)
	UI.setBuildTrack({}, 0)
	UI.setDayCardOpen(false)
	UI.setSupplies({}, nil, {}, 0)
	flag("spaSupplies", false)
	flag("dayEvents", false)
	UI.questTab("today")
	flag("petsRead", false)
	flag("crateMenu", false)
	flag("crateBuyRow", false)
	UI.setPetCrates(nil, 0)
	UI.setSideAlert("Pets", false)
	UI.setSideAlert("Checkin", false)
	UI.setMoreFirst(false)
	flag("moreArrow", false)
	flag("petOddsRead", false)
	flag("chipFit", false)
	flag("petPerks", false)
	flag("indexMilestones", false)
	UI.setIndexMilestones({}, {})
	flag("oddsCorner", false)
	flag("greenWords", false)
	flag("calmWords", false)
	flag("redStrike", false)
	flag("checkinToday", false)
	flag("crateOpenNow", false)
	flag("busyRows", false)
	flag("petOneLine", false)
	flag("cheerClear", false)
	flag("plainWords", false)
	flag("moreCats", false)
	UI.setQuests({}, false, false)
	flag("passes", false)
	flag("starterPack", false)
	flag("hudTidy", false)
	for _, name in { "buildWindow", "builds", "toolsBoard", "bowTiers", "tubBuilds", "dirtLevels" } do
		flag(name, false)
	end
	flag("friendBonus", false)
	UI.setFriends(nil)
	flag("inviteChip", false)
	UI.setInvite(false)
	UI.setAwayLine(nil)
	UI.setSideNote("Starter", nil)
	local tester = game:GetService("Players").LocalPlayer
	for _, name in { "WorkerLevel_Jo", "QuestsOpen", "StarterEndsAt" } do
		tester:SetAttribute(name, nil)
	end
	flag("tutorialDim", false)
	UI.hideBubble()
	flag("sudsBubble", false)
	flag("washChecklist", false)
	flag("recapSide", false)
	UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Recap").sideOnPhones = false
	flag("tutorialTip", false)
	flag("windowsHideControls", false)
	UI.setTip(nil)
	UI.clearPointer()
	UI.setQueue({}, "", {})
	UI.showIndexDetail(nil)
	UI.showSettings({ music = 1, sounds = 1, lessShake = false, lessSparkle = false })
	flag("storeTabs", false)
	flag("codes", false)
	flag("helperLooks", false)
	UI.setCodes(nil, nil, {})
	UI.setStore({}, nil, false)
end

return Scenes
