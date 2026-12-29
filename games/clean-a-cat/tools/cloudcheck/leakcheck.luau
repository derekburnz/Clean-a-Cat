--!nocheck
-- leakcheck: the cases of the leak check (leakcheck.mjs, issue 4031). Called with (UIShim, the scene helpers, Scenes).
-- Each case is { name, setup, round, cap }: `setup` runs once, `round` over and over; what a round leaves alive must not
-- grow from one round to the next. A round does what a player does all session long: opens and closes a window,
-- gets a new pet, a new stamp, a build's next second, more coins.
local UIShim, h, Scenes = ...

local function ui()
	return h.UI
end
local function rest(seconds)
	UIShim.advance(seconds or 0.2)
end
local function isOn(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

-- a window opened and closed
local function openClose(window)
	return function()
		ui().open(window)
		rest(0.3)
		ui().closeAll()
		rest(0.2)
	end
end

local function pets(extra)
	local list = {
		{ id = 1, kind = "Clover", star = 1, slot = "player" },
		{ id = 2, kind = "Clover", star = 1 },
		{ id = 3, kind = "Clover", star = 1 },
		{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
		{ id = 5, kind = "Ooze", star = 1 },
		{ id = 6, kind = "Ooze", star = 1 },
		{ id = 7, kind = "Blaze", star = 3 },
		{ id = 8, kind = "Ghost", star = 1 },
	}
	if extra then
		table.insert(list, { id = 9, kind = "Midas", star = 1 })
	end
	return list
end
local function setPets(extra)
	ui().setPets(pets(extra), { Jo = true })
end

local function index(extra)
	local entries = h.indexMilestoneEntries(if extra then 5 else 4)
	ui().setIndex(entries, { Muffin = true }, 2)
	ui().setIndexMilestones(h.indexMilestoneRows(entries, {}), {})
end

local function build(now)
	local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	ui().setBuild(
		BuildViewRules.builds(
			{ station = { item = "ThirdTub", endsAt = 1000 + 1500 } },
			{ SecondTub = true },
			now,
			isOn
		),
		BuildViewRules.upgrades(isOn, function(id)
			return id == "BubbleSoap"
		end, "Ribbon")
	)
end

-- The build caps (issue 4273). A case's last value is its cap: the most instances one round may build. Making
-- instances is most of what opening or redrawing a window costs, and the number is the same on any machine. Each cap
-- is what main built on 2026-12-24 and a tenth more (at least ten). Over it, build less: keep the drawing and change
-- what changed, as the Looks and CatPass windows do. Raise a cap only for something a player gets for it, with the
-- reason on the pull request, to the new number and a tenth. A window made cheaper gets its cap lowered with it.
local cases = {}
local function case(name, setup, round, cap)
	table.insert(cases, { name, setup, round, cap })
end

local coins = 5000
local function pay()
	coins += 7
	ui().setCoins(coins) -- every wash pays, and every window that shows a price hears of it
end
local buildNow = 1000
local function buildSecond()
	buildNow += 1
	build(buildNow)
end

-- every window shut: what new data, coins and the clock leave behind by themselves
case("Shut", function()
	Scenes.open("Pets")
	Scenes.open("IndexTabsCats")
	Scenes.open("Build")
	ui().closeAll()
end, function()
	setPets(true)
	index(true)
	buildSecond()
	pay()
	rest()
	setPets(false)
	index(false)
	rest()
end, 10)

-- Pets: opened, a new pet and coins while it is open, the pet gone again, closed
case("Pets", function()
	Scenes.open("Pets")
	ui().closeAll()
end, function()
	ui().open("Pets")
	rest(0.3)
	setPets(true)
	pay()
	rest()
	setPets(false)
	rest()
	ui().closeAll()
	rest()
end, 135)

-- Index: opened and closed; a new stamp while it is open; its tabs tapped
case("IndexOpen", function()
	Scenes.open("IndexTabsCats")
	ui().closeAll()
end, openClose("CatIndex"), 10)
case("IndexNewStamp", function()
	Scenes.open("IndexTabsCats")
end, function()
	index(true)
	rest()
	index(false)
	rest()
end, 341) -- (indexBright, issue 5180) the stamped card, its tab and its legend pill have outlined words now: the cap was 210
case("IndexTabTaps", function()
	Scenes.open("IndexTabsPets")
end, function()
	ui().showIndexTab("Pets", "Common", "Clover")
	rest()
	ui().showIndexTab("Cats", "Common", nil)
	rest()
end, 15) -- (indexBright, issue 5180) both looks of a tab are kept: the cap was 50

-- Build: opened and closed (it keeps its drawing, switch buildKeep, issue 4286: 752 before); a build's next second and coins while it is open
case("BuildOpen", function()
	Scenes.open("Build")
	ui().closeAll()
end, openClose("Build"), 50)
case("BuildSecond", function()
	Scenes.open("Build")
end, function()
	buildSecond()
	pay()
	rest()
end, 10)

-- The causes issue 4031 found outside the three windows, each through a gate scene opened and closed, so the fix
-- for each stays: words that follow a box that stays (the HUD's waiting faces, drawn again by every scene with the
-- HUD on), endless tweens on the Shop's cards, the Quests column's layout, one tick loop per Cat Hotel open.
local function sceneRound(name)
	return function()
		Scenes.open(name)
		rest(0.3)
		ui().closeAll()
		rest(0.2)
	end
end
case("HudFaces", nil, sceneRound("HudBuildTrack"), 30)
case("ShopOpen", nil, sceneRound("Shop"), 270)
-- (questCards keeps its cards from one opening to the next, issue 4750: 252 before)
case("QuestsOpen", nil, sceneRound("QuestsTabs"), 70)
-- the Cat Hotel shut and opened again inside one tick, as a tab tap away and back does, counted while it is open:
-- every loop still going draws the window again each second
case("HotelReopen", function()
	Scenes.open("Hotel")
end, function()
	ui().close("Hotel")
	ui().open("Hotel")
	rest(0.1)
end, 10)

-- Every other window, only opened and closed: { window, the gate scene that gives it its data, cap }. No leak counts
-- here; each is opened once to warm up and once to count. A group runs in this order in one process.
local function windows(name, list)
	local entries = {}
	for _, row in list do
		local window, scene, cap = row[1], row[2], row[3]
		table.insert(entries, {
			window,
			function()
				Scenes.open(scene)
				ui().closeAll()
			end,
			function()
				ui().open(window)
				rest(0.3)
				if not ui().isOpen(window) then
					error("leakcheck: the window " .. window .. " did not open")
				end
				ui().closeAll()
				rest(0.2)
			end,
			cap,
		})
	end
	table.insert(cases, { name, nil, nil, nil, entries })
end
windows("WindowsA", {
	{ "Stall", "MarketRoom", 10 }, -- (marketKeep, issue 4288) keeps its cards: it built 553 an open
	{ "Settings", "Settings", 40 },
	{ "Feedback", "Feedback", 10 },
	{ "Helpers", "Helpers", 10 }, -- (helperBright, issue 5179) keeps its rows: it built 208 an open
	{ "Cosmetics", "LooksEasyOutfits", 35 },
	{ "TownMap", "TownMapAllPins", 130 },
})
windows("WindowsB", {
	{ "SnowGlobe", "SnowGlobeEmpty", 10 },
	{ "EventBooth", "Bells", 10 },
	{ "PlayGifts", "PlayGiftsCard", 45 },
	{ "Gift", "Gift", 45 },
	{ "CatPass", "CatPassInfo", 10 },
})
windows("WindowsC", {
	{ "Queue", "Queue", 10 }, -- (queueBright, issue 5207) keeps its cards: it built 249 an open
	{ "Checkin", "Checkin", 10 }, -- (dailyCards, issue 4749) keeps its cards while nothing changed: 230 before
	{ "Starter", "Starter", 175 },
	{ "Supplies", "Supplies", 49 }, -- (supplyBright, issue 5203) keeps its odds: it built 105 an open
	{ "Expeditions", "Hotel", 10 }, -- (tripBright, issue 5208) keeps its drawing: it built 161 an open
	{ "GroupGift", "GroupGiftCard", 130 }, -- (groupGift, issue 4748) keeps its pieces
})

-- The self test (--selftest): each of these piles up on purpose, one per count, and must be reported.
do
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local TweenService = game:GetService("TweenService")
	local layer = nil
	local function root()
		if layer == nil or layer.Parent == nil then
			layer = Instance.new("ScreenGui")
			layer.Name = "LeakSelfTest"
			layer.Parent = playerGui
		end
		return layer
	end
	-- a handler on something that stays, never disconnected
	case("SelfTestConnection", nil, function()
		root():GetPropertyChangedSignal("Enabled"):Connect(function() end)
		rest()
	end)
	-- a piece left in the tree
	case("SelfTestInstance", nil, function()
		Instance.new("Frame").Parent = root()
		rest()
	end)
	-- a destroyed piece a table still names
	local kept = {}
	case("SelfTestHeld", nil, function()
		local frame = Instance.new("Frame")
		frame.Parent = root()
		frame:Destroy()
		table.insert(kept, frame)
		rest()
	end)
	-- a loop that never ends
	case("SelfTestThread", nil, function()
		task.spawn(function()
			while true do
				task.wait(1)
			end
		end)
		rest()
	end)
	-- a round over its build cap: twelve pieces made and destroyed, nothing left behind
	case("SelfTestCap", nil, function()
		for _ = 1, 12 do
			Instance.new("Frame"):Destroy()
		end
		rest()
	end, 5)
	-- a setup that waits for something that never comes, so nothing after it runs (issue 5128)
	case("SelfTestWait", function()
		game:GetService("ReplicatedStorage"):WaitForChild("NeverThere")
	end, rest)
	-- an endless tween on a piece that is then destroyed, never cancelled
	case("SelfTestTween", nil, function()
		local frame = Instance.new("Frame")
		frame.Parent = root()
		TweenService:Create(
			frame,
			TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true),
			{
				BackgroundTransparency = 0.5,
			}
		):Play()
		frame:Destroy()
		rest()
	end)
end

return cases
