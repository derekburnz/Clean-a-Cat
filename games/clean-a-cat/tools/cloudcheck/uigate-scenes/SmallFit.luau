--!nocheck
-- SmallFit (issue 3888, switch smallFit): the five windows Derek's PC bug run found cut off on the smallest phone
-- (705 x 338), and the Christmas Pass on a PC. Each scene fails (a script error, which the gate counts) when:
--   SmallFitGifts      a gift's amount or picture touches the pill under it
--   SmallFitIndex      it leaves a tenth of the height free, or a button runs under the X (small phone)
--   SmallFitQuests     it leaves a tenth of the height free, or a tab or the reset line runs under the X (small phone);
--                      the old window, with questCards held off
--   SmallFitQuestCards the same for the window with questCards: a tab, a column (Daily, Weekly) or its time is missing
--                      or runs under the X; at large text, where one list shows, the Weekly tab and the reset line
--   SmallFitShop       "Save N Robux" touches its price button, or an "i" touches the name beside it (phone)
--   SmallFitShopPass   a reward's name is in letters under 9 px, or its box is narrower than its longest word
--   SmallFitPass       a phone tile's long name has no room for two lines, or the crown covers "Next big reward"
-- The gate draws Kit.minText's words smaller than a phone does (it scales the constraint, Studio does not), so a
-- picture that looks right here is no proof for them: the scenes check the boxes.
local h = ...

local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
local SmallFit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.SmallFit")
local Comfort = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Comfort")
local ChristmasRules = h.UIShim.require("ReplicatedStorage.Shared.ChristmasRules")
local Products = h.UIShim.require("ReplicatedStorage.Shared.Products")
local realGame = game.GameId

local function window(name: string)
	local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece.Parent and piece.Parent.Name == "Root" then
			return piece
		end
	end
	error(`SmallFit: no window {name}`)
end

local function all(root, name: string)
	local found = {}
	for _, piece in root:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			table.insert(found, piece)
		end
	end
	if #found == 0 then
		error(`SmallFit: nothing named {name} in {root.Name}`)
	end
	return found
end

local function apart(what: string, a, b)
	local p, s, q, t = a.AbsolutePosition, a.AbsoluteSize, b.AbsolutePosition, b.AbsoluteSize
	local wide = math.min(p.X + s.X, q.X + t.X) - math.max(p.X, q.X)
	local high = math.min(p.Y + s.Y, q.Y + t.Y) - math.max(p.Y, q.Y)
	if wide > 0.5 and high > 0.5 then
		error(`SmallFit: {what} overlap by {math.round(wide)} x {math.round(high)} px`)
	end
end

local function shown(piece): boolean
	while piece and piece:IsA("GuiObject") do
		if not piece.Visible then
			return false
		end
		piece = piece.Parent
	end
	return true
end

local function size(): (boolean, boolean)
	local _, short, tiny = Kit.screenScale()
	return short, tiny
end

local function entry(id, text, goal, progress, coins, weekly)
	return {
		id = id,
		text = text,
		goal = goal,
		progress = progress,
		coins = coins,
		weekly = weekly,
		done = progress >= goal,
	}
end

local function flags(...)
	for _, key in { "smallFit", ... } do
		h.flag(key, true)
	end
end

-- The Christmas Pass, day 10 of the event whatever today is, so its longest names are on the track.
local function christmas(price: number?, level: number)
	flags("catPass", "passLayout", "catPassPaid", "christmasEvent", "passChristmas")
	workspace:SetAttribute("ChristmasOn", true)
	game.GameId = Products.DEV_GAME_ID -- the event clock only shifts in dev
	workspace:SetAttribute(
		ChristmasRules.SHIFT_ATTRIBUTE,
		ChristmasRules.START + 10 * 86400 - os.time()
	)
	h.UI.setCatPass({
		season = 1,
		daysLeft = 16,
		points = level * 100,
		level = level,
		inLevel = 0,
		free = {},
		paid = {},
		owned = false,
		paidOn = true,
	}, price, true)
end

local function gifts()
	h.allButtons(true)
	flags("windowFit", "giftBoard", "giftTop", "playGiftSteps", "claimAll")
	-- the white tiles with a pill under them: dev has giftBright on, whose coloured cards scene GiftBright checks
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_giftBright", false)
	local ladder = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
	ladder.setShown(true)
	ladder.set(638, 0)
	h.UI.open("PlayGifts")
	h.UIShim.advance(2)
	for _, pill in all(window("PlayGifts"), "Pill") do
		local card = pill.Parent
		apart(`{card.Name}'s picture and pill`, card.Pic, pill)
		apart(`{card.Name}'s amount and pill`, card.What, pill)
		if size() then
			apart(`{card.Name}'s picture and amount`, card.Pic, card.What)
		end
	end
end

local function index()
	h.hud(true)
	flags(
		"catIndexWindow",
		"indexTabs",
		"indexOneList",
		"indexLegend",
		"legendPolish",
		"moreCats",
		"newCoats",
		"catVariants",
		"specialVisitors",
		"indexMilestones",
		"indexNext"
	)
	local entries = h.indexMilestoneEntries(9)
	h.UI.setIndex(entries, {}, 2)
	h.UI.setIndexMilestones(h.indexMilestoneRows(entries, {}), {})
	h.UI.open("CatIndex")
	h.UIShim.advance(2)
	local _, tiny = size()
	if tiny then
		local root = window("IndexTabs")
		local close = all(root, "Close")[1]
		local card = all(root, "Card")[1]
		-- the window reaches from the top bar to the bottom edge, as Rewards does
		local free = workspace.CurrentCamera.ViewportSize.Y - 58
		if card.AbsoluteSize.Y < free * 0.9 then
			error(`SmallFit: the Index is {card.AbsoluteSize.Y} px of {free}`)
		end
		for _, tab in close.Parent:GetDescendants() do
			if
				tab:IsA("GuiButton")
				and tab ~= close
				and tab.Visible
				and tab.Name ~= "DimTap"
				and tab.Name ~= "Sink"
			then
				apart(`{tab.Name} and the X`, tab, close)
			end
		end
	end
end

-- Dev has questCards on, so a scene of the old window holds it off; `nil` puts it back.
local function questCards(on: boolean?)
	local storage = game:GetService("ReplicatedStorage")
	local pinned = storage:GetAttribute("UIGatePin_questCards") == true
	storage:SetAttribute("LiveFlag_questCards", if on == nil then pinned else on)
end

-- The window with the switch questCards `cards`.
local function quests(cards: boolean)
	questCards(cards)
	flags(
		"quests",
		"crateWindow",
		"questTabs",
		"dailyThree",
		"dailyFive",
		"crateRow",
		"questPassAwards",
		"passButton",
		"questTight"
	)
	local rules = h.UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
	h.UI.setQuests(
		rules.clean({
			entry("wash10", "Wash 10 customer cats", 10, 0, 90),
			entry("bow3", "Put a bow on 3 cats", 3, 0, 40),
			entry("dirty2", "Wash 2 cats at dirt level 3 or 4", 2, 1, 60),
			entry("stars3x4", "Get 3 stars 4 times", 4, 0, 50),
			entry("wash5", "Wash 5 customer cats", 5, 5, 50),
			entry("wStars20", "Get 3 stars on 20 cats", 20, 4, 300, true),
			entry("wSpecial2", "Wash 2 special visitors' cats", 2, 1, 300, true),
			entry("wDirt4x10", "Wash 10 cats at dirt level 4", 10, 3, 300, true),
		}),
		false,
		true
	)
	h.UI.setAwards({
		tracks = {
			{
				id = "wash",
				name = "Wash cats",
				icon = "Paw",
				count = 10,
				target = 10,
				stars = 0,
				tiers = 4,
				reward = "100 coins",
				ready = true,
			},
		},
		titles = {},
	})
	h.UI.open("Quests")
	h.UIShim.advance(2)
	local _, tiny = size()
	local quest = window("Quests")
	if tiny then
		local close = all(quest, "Close")[1]
		local card = all(quest, "Card")[1]
		local free = workspace.CurrentCamera.ViewportSize.Y - 58
		if card.AbsoluteSize.Y < free * 0.9 then
			error(`SmallFit: Quests is {card.AbsoluteSize.Y} px of {free}`)
		end
		for _, name in { "TabToday", "TabAwards" } do
			apart(`{name} and the X`, all(quest, name)[1], close)
		end
		if cards and Comfort.textAdded() == 0 then
			-- Daily and Weekly stand side by side, each with the time to its reset
			for _, name in { "Daily", "Weekly" } do
				local column = all(quest, name)[1]
				apart(`the {name} column and the X`, column, close)
				apart(`{name}'s time and the X`, all(column, "Time")[1], close)
			end
		else
			for _, name in { "TabWeek", "Resets" } do
				apart(`{name} and the X`, all(quest, name)[1], close)
			end
		end
	end
end

local function shop()
	h.storeTabsState(true)
	flags(
		"shopLook",
		"starterHero",
		"featuredBuys",
		"starterPet",
		"starterBuilder",
		"starterTriple"
	)
	local storage = game:GetService("ReplicatedStorage")
	storage:SetAttribute("PassPrice_SecondPetSlot", 99)
	storage:SetAttribute("PassPrice_SecondBuilder", 99)
	storage:SetAttribute("PassPrice_Lou", 99) -- (builderGone) in its place
	storage:SetAttribute("PassPrice_TripleCoins", 20)
	h.UI.setStore({}, { price = 99, name = "Spa Starter Pack" }, true, 299)
	h.UI.open("Shop")
	h.UIShim.advance(2)
	if not size() then
		return
	end
	local store = window("Shop")
	for _, chip in all(store, "Save") do
		for _, button in chip.Parent:GetChildren() do
			if button:IsA("GuiButton") then
				apart("the saving and its price button", chip, button)
			end
		end
	end
	for _, top in all(store, "Top") do
		local info = top:FindFirstChild("Info")
		local right = top:FindFirstChild("Right")
		if info and right then
			apart("the i and the name", info:FindFirstChild("Dot") or info, all(right, "Name")[1])
		end
	end
end

-- Every word of `label` fits its box at its own size.
local function whole(label)
	local size = label.TextSize
	local scale = Kit.screenScale()
	local Comfort = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Comfort")
	local added = Comfort.textAdded()
	if added > 0 then
		-- (bigTextTrue, issue 4512) as Roblox draws it: px added, held by the words' own constraint
		local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
		size += added
		if limit then
			size = math.clamp(size, limit.MinTextSize / scale, limit.MaxTextSize / scale)
		end
	end
	local px = if added > 0 then size * scale else size * scale * SmallFit.grow()
	if px < 9 then
		error(`SmallFit: "{label.Text}" is drawn at {px} px`)
	end
	for word in string.gmatch(label.Text, "%S+") do
		local wide = game:GetService("TextService")
			:GetTextSize(word, size, Kit.FONT, Vector2.new(10000, 1000)).X
		if wide * scale > label.AbsoluteSize.X + 0.5 then
			error(`SmallFit: "{word}" is wider than its box`)
		end
	end
end

local function shopPass()
	h.storeTabsState(true)
	flags("shopLook", "passSales")
	christmas(nil, 0)
	h.UI.setStore({}, nil, true, 299)
	h.UI.open("Shop")
	h.UIShim.advance(2)
	h.UI.showShopTab("CatPass")
	h.UIShim.advance(2)
	if size() then
		for _, label in all(window("Shop"), "Words") do
			if label:IsA("TextLabel") then
				whole(label)
			end
		end
	end
end

local function pass()
	local short = size()
	-- a PC's next big reward is then a paid outfit, with its crown
	local early = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("passPaidEarly")
	christmas(199, if short then 0 elseif early then 7 else 4)
	h.UI.open("CatPass")
	h.UIShim.advance(3)
	local card = window("CatPass")
	local big = card:FindFirstChild("NextBig", true)
	-- a phone and a low tablet have no winter scene, so no next big reward
	if big and shown(big) then
		if big.Crown.Visible then
			apart("the crown and Next big reward", big.Crown, big.Word)
			apart("the crown and the level", big.Crown, big.Level)
		else
			error("SmallFit: no crown on the next big reward")
		end
	end
	if short then
		local seen = false
		for _, label in all(card, "What") do
			if label.Text == "Reindeer antlers" then
				seen = true
				whole(label)
				local high = 2 * label.TextSize * Kit.screenScale()
				if label.AbsoluteSize.Y < high then
					error(`SmallFit: "Reindeer antlers" has {label.AbsoluteSize.Y} px of {high}`)
				end
			end
		end
		if not seen then
			error("SmallFit: no Reindeer antlers on the Christmas Pass")
		end
	end
end

return {
	scenes = {
		{ "SmallFitGifts", gifts },
		{ "SmallFitIndex", index },
		{
			"SmallFitQuests",
			function()
				quests(false)
			end,
		},
		{
			"SmallFitQuestCards",
			function()
				quests(true)
			end,
		},
		{ "SmallFitShop", shop },
		{ "SmallFitShopPass", shopPass },
		{ "SmallFitPass", pass },
	},
	close = function()
		questCards(nil)
		workspace:SetAttribute("ChristmasOn", nil)
		game.GameId = realGame
		workspace:SetAttribute(ChristmasRules.SHIFT_ATTRIBUTE, nil)
		h.UI.setCatPass(nil, nil, false)
	end,
}
