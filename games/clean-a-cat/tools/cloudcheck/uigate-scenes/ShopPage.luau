--!nocheck
-- ShopPage (issue 4752, switch shopPage): the Shop as one page. Fails when a left tab is there, when the first card and
-- its price are not whole on screen before any scroll, when a way in does not land on its section, when a card that
-- grows leaves the page, when the page moves as its data comes again, when the window's height is not the same in every
-- scene, or when a section or a tap is told to the shop's counts wrong.
local h = ...

local AllPassesRules = h.UIShim.require("ReplicatedStorage.Shared.AllPassesRules")
local ShopViewRules = h.UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
local FLAGS = {
	"shopLook",
	"shopRevamp",
	"shopInfo",
	"passInfo",
	"shopTrue",
	"allPasses",
	"passGrid",
	"shopTrim",
	"shopCards",
	"shopOneBar",
	"smallFit",
	"featuredBuys",
	"starterInPasses",
	"starterBuyNow",
	"starterHero",
	"looksPacks",
	"accessoryPacks",
	"packPreview",
	"edgeRoom",
	"shopRoomy",
	"codes",
	"codesTidy",
	"passSales",
	"passPitch",
	"catPassPaid",
	"redStrike",
	"strikeClear",
	"shopTrack",
}
local USED = {
	{ code = "LAUNCH", icon = "Coins" },
	{ code = "CRATES", icon = "Crate" },
	{ code = "BUBBLES", icon = "SupplySoap" },
}
local player = game:GetService("Players").LocalPlayer
local ends = player:GetAttribute("StarterEndsAt")
local shown = false
local listening = false
local heard: { string } = {}
local tall: number? = nil -- the window's height in the first scene at this size

local function fail(why: string)
	error(`ShopPage: {why}`, 0)
end

local function cardsOf(owned: (key: string) -> boolean, sale: boolean)
	local prices = {
		DoubleCoins = if sale then 5 else 25,
		TripleCoins = if sale then 20 else 50,
		QuadCoins = 100,
		GoldenSponge = if sale then 25 else 99,
		Lou = 99,
		SecondPetSlot = if sale then 99 else 199,
	}
	return ShopViewRules.cards(
		function(key)
			return prices[key]
		end,
		owned,
		function(name)
			return name == "passes"
				or (sale and (name == "coinSideBySide" or name == "coinLadder")) -- 3x greyed beside 2x
				or (name == "launchSale" and sale)
		end
	)
end

local function store(pack: boolean, season: boolean, everyOwned: boolean?)
	local _, save = AllPassesRules.words({
		keys = {},
		each = 1071,
		price = 399,
		saves = 672,
		percent = 60,
		regular = true,
	})
	h.UI.setStore(
		{},
		if pack then { price = 99, name = "Spa Starter Pack" } else nil,
		season,
		299,
		25,
		{ price = 399, each = 1071, save = save, owned = everyOwned == true },
		{
			{ key = "StylishPack", price = 199, owned = false },
			{ key = "RoyalPack", price = 199, owned = false },
			{ key = "AdventurePack", price = 199, owned = everyOwned == true },
			{ key = "DreamyPack", price = 199, owned = false },
		}
	)
end

local function pass(level: number, owned: boolean?)
	return {
		season = 1,
		daysLeft = 12,
		points = level * 100 + 40,
		level = level,
		inLevel = 40,
		free = {},
		paid = {},
		owned = owned == true,
		paidOn = true,
	}
end

local PACK_PARTS =
	{ "DoubleCoins", "TripleCoins", "SecondPetSlot", "Lou", "GoldenSponge", "SecondBuilder" }
local partPrices: { [string]: any } = {}
for _, key in PACK_PARTS do
	partPrices[key] = game:GetService("ReplicatedStorage"):GetAttribute(`PassPrice_{key}`)
end
local cheap = false -- shopCheapFirst for the scenes of its own

local function setup(pack: boolean, sale: boolean?, owned: boolean?)
	shown = true
	h.storeTabsState(pack)
	for _, key in FLAGS do
		h.flag(key, true)
	end
	h.flag("launchSale", sale == true)
	h.flag("shopPage", true)
	-- the attribute itself: under dev's switches h.flag cannot turn one off
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_shopCheapFirst", cheap)
	h.UIShim.setLastInput(nil)
	h.UI.setShop(cardsOf(function(key)
		return owned == true or key == "Lou"
	end, sale == true))
	h.UI.setCatPass(pass(6, owned), 299, true)
	h.UI.setCodes(nil, nil, {})
	store(pack, true, owned)
	h.UI.open("Shop")
	h.UIShim.advance(0.5)
end

local function page(): any
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local found = nil
	for _, piece in gui:GetDescendants() do
		if
			piece.Name == "Rail"
			and piece.AbsoluteSize.X > 0
			and piece:IsDescendantOf(gui.Shop or gui)
		then
			fail("a column of tabs is there")
		end
		if
			piece.Name == "Cards"
			and piece:IsA("ScrollingFrame")
			and piece:FindFirstChild("Codes")
		then
			found = piece
		end
	end
	return found or fail("the page is not there")
end

local function box(piece): (number, number, number, number)
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	return at.X, at.Y, at.X + size.X, at.Y + size.Y
end

local function whole(piece, list, what: string)
	local l, t, r, b = box(piece)
	local pl, pt, pr, pb = box(list)
	if l < pl - 0.5 or t < pt - 0.5 or r > pr + 0.5 or b > pb + 0.5 then
		fail(`{what} is not whole on the page ({l},{t} to {r},{b} in {pl},{pt} to {pr},{pb})`)
	end
end

-- The window keeps one height whatever the page shows.
local function oneHeight(list)
	local card = list
	while card and card.Name ~= "Card" do
		card = card.Parent
	end
	local high = (card or list).AbsoluteSize.Y
	if tall and math.abs(tall - high) > 1.5 then
		fail(`the window is {high} px tall, not {tall}`)
	end
	tall = tall or high
end

local function first(list)
	for _, piece in list:GetChildren() do
		if
			piece:IsA("Frame")
			and piece:FindFirstChild("Title")
			and piece.Position.Y.Offset < 20
		then
			return piece
		end
	end
	return fail("no first section")
end

local function landed(list, id: string)
	h.UIShim.advance(0.3)
	local one = list:FindFirstChild(id) or fail(`no {id} section`)
	local _, t = box(one)
	local _, pt, _, pb = box(list)
	local last = list.Codes
	if t < pt - 1 or t > pt + 14 then
		-- the foot of the page: the last section cannot go to its top
		local _, _, _, end_ = box(last)
		if end_ > pb or t > pb - 40 or t < pt then
			fail(`{id} stands {t - pt} px under the page's top`)
		end
	end
end

-- A card and its button as they stand while picked: inside the page's sides, and their words inside them.
local function grows(list)
	h.UIShim.setLastInput(Enum.UserInputType.MouseMovement) -- a finger that scrolls grows no card
	local count = 0
	for _, spot in list:GetDescendants() do
		if spot.Name == "Spot" then
			local card = spot:FindFirstChildWhichIsA("Frame")
			local before = card.AbsoluteSize.X
			h.UIShim.fire(h.UIShim.eventOf(card, "MouseEnter"))
			local buy = card:FindFirstChild("Buy", true)
			if buy then
				h.UIShim.fire(h.UIShim.eventOf(buy, "SelectionGained"))
			end
			h.UIShim.advance(0.3)
			if card.AbsoluteSize.X <= before then
				fail(`{card.Name} does not grow when picked`)
			end
			local l, _, r = box(card)
			local pl, _, pr = box(list)
			if l < pl + 2 or r > pr - 2 then
				fail(`{card.Name} is cut by the page's side while it is picked`)
			end
			if buy then
				local bl, bt, br, bb = box(buy)
				local cl, ct, cr, cb = box(card)
				if bl < cl or bt < ct or br > cr or bb > cb then
					fail(`{card.Name}'s price button leaves its card while it is picked`)
				end
				h.UIShim.fire(h.UIShim.eventOf(buy, "SelectionLost"))
			end
			h.UIShim.fire(h.UIShim.eventOf(card, "MouseLeave"))
			h.UIShim.advance(0.3)
			if math.abs(card.AbsoluteSize.X - before) > 0.6 then
				fail(`{card.Name} does not go back to its size`)
			end
			count += 1
		end
	end
	h.UIShim.setLastInput(nil)
	if count < 9 then
		fail(`{count} cards on the page`)
	end
end

local function top(pack: boolean, sale: boolean?, owned: boolean?)
	setup(pack, sale, owned)
	local list = page()
	oneHeight(list)
	local one = first(list)
	local spot = one:FindFirstChild("Spot") or fail("no first card")
	whole(spot, list, "the first card")
	local buy = one:FindFirstChild("Buy", true)
	if buy then
		whole(buy, list, "the first price")
	elseif not owned then
		fail("the first card has no price")
	end
end

-- (shopCheapFirst, issue 5145) the pack and the lone 2x card with its price stand whole in the first view on every
-- screen, in that order, with nothing cut; each part of the pack says what it does.
local function cheapTop(pack: boolean, sale: boolean?)
	cheap = true
	setup(pack, sale)
	cheap = false
	-- as live: no greyed 3x card (tripleWait), so 2x is alone in its row
	local cards = cardsOf(function(key)
		return key == "Lou"
	end, sale == true)
	for index = #cards, 1, -1 do
		if cards[index].key == "TripleCoins" then
			table.remove(cards, index)
		end
	end
	h.UI.setShop(cards)
	h.UIShim.advance(0.5)
	local list = page()
	oneHeight(list)
	local coins = list.Boosts:FindFirstChild("DoubleCoins", true) or fail("no 2x card")
	whole(coins, list, "the 2x card")
	whole(coins:FindFirstChild("Buy", true) or fail("2x has no price"), list, "the 2x price")
	if
		coins:FindFirstChild("What", true).Text ~= "Every wash pays double"
		and coins:FindFirstChild("What", true).Text ~= "Your washes pay double"
	then
		fail("the 2x card does not say what it does")
	end
	if pack then
		local card = list.Featured:FindFirstChild("StarterPack", true)
		whole(card, list, "the Starter Pack")
		local inside = card:FindFirstChild("Inside", true) or fail("the pack shows no parts")
		for _, part in inside:GetChildren() do
			if part:IsA("Frame") then
				whole(
					part:FindFirstChild("Does") or fail(`{part.Name} says nothing`),
					card,
					part.Name
				)
			end
		end
		for _, name in { "Buy", "Save", "TimeLeft" } do
			local piece = card:FindFirstChild(name, true)
			if piece then
				whole(piece, card, `the pack's {name}`)
			end
		end
	end
	if list.CatPass.Position.Y.Offset < list.Passes.Position.Y.Offset then
		fail("the CatPass stands over the passes")
	end
	-- (starterTitle, issue 5364) on a phone the "i" after STARTER PACK stands clear of the K's outline
	local dot = pack and list.Featured:FindFirstChild("Dot", true)
	local last = pack and list.Featured:FindFirstChild("Pack", true)
	if dot and last and dot:FindFirstAncestor("Name") then
		local gap = dot.AbsolutePosition.X - (last.AbsolutePosition.X + last.AbsoluteSize.X)
		if gap < 6 then
			fail(string.format('the "i" stands %.1f px after STARTER PACK', gap))
		end
	end
	return list
end

local function at(id: string, pack: boolean?, sale: boolean?)
	setup(pack == true, sale)
	h.UI.showShopTab(id)
	local list = page()
	landed(list, id)
	oneHeight(list)
	return list
end

local function expectHeard(want: string)
	local got = table.concat(heard, " ")
	if got ~= want then
		fail(`heard "{got}", not "{want}"`)
	end
end

return {
	scenes = {
		{
			"ShopCheapTop",
			function()
				cheapTop(true)
			end,
		},
		{
			"ShopCheapSaleTime",
			function()
				-- the fullest first view: the sale's tags and the pack's 20 minutes
				h.flag("starterTwenty", true)
				local clock = game:GetService("Workspace")
				player:SetAttribute("StarterEndsAt", clock:GetServerTimeNow() + 1175)
				-- the parts' own prices, for the "Save N Robux" chip over the button
				local storage = game:GetService("ReplicatedStorage")
				for _, key in PACK_PARTS do
					storage:SetAttribute(`PassPrice_{key}`, 99)
				end
				local list = cheapTop(true, true)
				if list.Featured:FindFirstChild("Save", true) == nil then
					fail("the pack does not say what it saves")
				end
			end,
		},
		{
			"ShopCheapNoPack",
			function()
				cheapTop(false)
			end,
		},
		{
			"ShopCheapPasses",
			function()
				local list = cheapTop(true, true)
				grows(list)
				h.UI.showShopTab("Passes")
				landed(list, "Passes")
				for _, key in { "GoldenSponge", "SecondPetSlot" } do
					local card = list.Passes:FindFirstChild(key, true)
					whole(
						card:FindFirstChild("What", true) or fail(`{key} says nothing`),
						card,
						key
					)
				end
			end,
		},
		{
			"ShopCheapCatPass",
			function()
				-- the HUD's CatPass and Codes ways in land on their own sections
				local list = cheapTop(true)
				h.UI.showShopTab("Codes")
				landed(list, "Codes")
				h.UI.showShopTab("CatPass")
				landed(list, "CatPass")
			end,
		},
		{
			"ShopPageTop",
			function()
				top(true)
			end,
		},
		{
			"ShopPageNoPack",
			function()
				top(false)
			end,
		},
		{
			"ShopPageTime",
			function()
				-- (starterTwenty, issue 4746) the Starter Pack's card says its time left, clear of the price
				local clock = game:GetService("Workspace")
				h.flag("starterTwenty", true)
				player:SetAttribute("StarterEndsAt", clock:GetServerTimeNow() + 1175)
				top(true)
				local card = page():FindFirstChild("StarterPack", true)
					or fail("no Starter Pack card")
				local pill = card:FindFirstChild("TimeLeft") or fail("no time left on the pack")
				whole(pill, card, "the time left")
				local _, _, _, foot = box(card:FindFirstChild("Buy", true))
				local _, head = box(pill)
				if head < foot + 2 then
					fail(`the time left stands {head - foot} px under the price`)
				end
				local words = pill.Text.Text
				if not words:match("^Ends in 19:%d%d$") then
					fail(`the time left says "{words}"`)
				end
				h.UIShim.advance(2.1)
				if pill.Text.Text == words then
					fail("the time left stands still")
				end
			end,
		},
		{
			"ShopPageEmpty",
			function()
				-- the moment before the prices have come: a note and the codes, in the same window; then the cards
				setup(false)
				h.UI.setShop({})
				h.UI.setStore({}, nil, false)
				h.UIShim.advance(0.5)
				local list = page()
				whole(
					list:FindFirstChild("Empty") or fail("no note on the empty page"),
					list,
					"the note"
				)
				whole(list.Codes:FindFirstChildWhichIsA("TextBox", true), list, "the code box")
				oneHeight(list)
				store(true, true)
				h.UIShim.advance(0.5)
				if list:FindFirstChild("Empty") then
					fail("the note stays beside the cards")
				end
				oneHeight(list)
				h.UI.setStore({}, nil, false)
				h.UIShim.advance(0.5)
			end,
		},
		{
			"ShopPageCoins",
			function()
				at("Boosts", true, true)
			end,
		},
		{
			"ShopPagePasses",
			function()
				at("Passes")
			end,
		},
		{
			"ShopPagePacks",
			function()
				at("Packs")
			end,
		},
		{
			"ShopPageCodes",
			function()
				at("Codes", true)
			end,
		},
		{
			"ShopPageCodesPad",
			function()
				-- from the codes stand with a controller, twice: the page ends on the code box though the window still
				-- pops to full size as it scrolls (issue 4752's Studio look), and the first button picked is on screen
				local input = game:GetService("UserInputService")
				local GuiService = game:GetService("GuiService")
				h.flag("gamepadNav", true)
				h.flag("padKeep", true)
				h.flag("gamepadSafeBuy", true)
				setup(true)
				local before = input.PreferredInput
				input.PreferredInput = Enum.PreferredInput.Gamepad
				h.UIShim.setLastInput(Enum.UserInputType.Gamepad1)
				for opening, screenPx in { false, true, true } do
					h.UIShim.canvasInScreenPx = screenPx
					h.UI.closeAll()
					h.UIShim.advance(0.4)
					h.UI.open("Shop")
					h.UI.showShopTab("Codes")
					h.UIShim.advance(1, 1 / 60) -- a real frame at a time, or the pop is over in a few
					local list = page()
					landed(list, "Codes")
					whole(
						list.Codes:FindFirstChild("Redeem", true),
						list,
						`Redeem, opening {opening}`
					)
					local picked = GuiService.SelectedObject
					if picked == nil or not picked:IsDescendantOf(list) then
						fail(
							`opening {opening} picks {picked and picked.Name or "nothing"} on the page`
						)
					end
					whole(picked, list, `the controller's first button, {picked.Name},`)
				end
				h.UIShim.canvasInScreenPx = nil
				input.PreferredInput = before
				h.UIShim.setLastInput(nil)
			end,
		},
		{
			"ShopPageCodesUsed",
			function()
				local list = at("Codes")
				h.UI.setCodes(true, "Coins", USED)
				h.UIShim.advance(0.3)
				whole(list.Codes:FindFirstChild("Note", true), list, "the answer to a code")
			end,
		},
		{
			"ShopPageOwned",
			function()
				top(false, false, true)
			end,
		},
		{
			"ShopPageGrown",
			function()
				setup(true, true)
				local list = page()
				grows(list)
				-- the picture: a coin card under the mouse
				h.UI.showShopTab("Boosts")
				h.UIShim.advance(0.3)
				local card = list.Boosts:FindFirstChild("DoubleCoins", true)
				h.UIShim.setLastInput(Enum.UserInputType.MouseMovement)
				h.UIShim.fire(h.UIShim.eventOf(card, "MouseEnter"))
				h.UIShim.fire(h.UIShim.eventOf(card:FindFirstChild("Buy", true), "MouseEnter"))
				h.UIShim.setLastInput(nil)
				h.UIShim.advance(0.3)
			end,
		},
		{
			"ShopPageStays",
			function()
				-- the page keeps its place and its cards while its data comes again, and when a window it opened closes
				local list = at("Passes", true)
				local was = list.CanvasPosition.Y
				local card = list.Passes:FindFirstChild("GoldenSponge", true)
				h.UI.setCatPass(pass(7), 299, true)
				store(true, true)
				h.UIShim.advance(0.3)
				if card.Parent == nil or math.abs(list.CanvasPosition.Y - was) > 1 then
					fail("the page is drawn again though its passes did not change")
				end
				store(false, true) -- the Starter Pack's time is over, high above
				h.UIShim.advance(0.3)
				landed(list, "Passes")
				h.UI.open("CatPass")
				h.UIShim.advance(0.3)
				h.UI.open("Shop")
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.ShopWindow")
					.showTab("Passes", true)
				list = page()
				landed(list, "Passes")
				h.UI.showShopTab("CatPass")
				h.UIShim.advance(0.3)
				store(false, false) -- the season ends while the player looks at it: the page's top
				h.UIShim.advance(0.3)
				landed(list, "Boosts")
				oneHeight(list)
			end,
		},
		{
			"ShopPagePad",
			function()
				-- (padStart, issue 5127) with a controller the Shop opens at its top: the ring starts in view, on no Robux buy
				local GuiService = game:GetService("GuiService")
				local UIS = game:GetService("UserInputService")
				local GamepadNav =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GamepadNav")
				local was = UIS.PreferredInput
				for _, key in { "gamepadNav", "padKeep", "gamepadSafeBuy", "padStart" } do
					h.flag(key, true)
				end
				GuiService.SelectedObject = nil
				UIS.PreferredInput = Enum.PreferredInput.Gamepad
				setup(true)
				h.UIShim.advance(0.5)
				local list = page()
				local at = GuiService.SelectedObject
				GuiService.SelectedObject = nil
				UIS.PreferredInput = was
				if at == nil then
					fail("the ring starts nowhere")
				end
				if at:IsA("GuiButton") and GamepadNav.paid(at) then
					fail(`the ring starts on {at.Name}, a Robux buy`)
				end
				if at:IsDescendantOf(list) then
					-- in view as the ring's own rule has it, by its middle: where a button is cut at the page's foot (a Fire
					-- tablet), Roblox moves the page those few px, which the gate does not
					local rules = h.UIShim.require("ReplicatedStorage.Shared.GamepadNavViewRules")
					local l, t, r, b = box(at)
					local pl, pt, pr, pb = box(list)
					if
						rules.far(
							{ x = l, y = t, w = r - l, h = b - t },
							{ x = pl, y = pt, w = pr - pl, h = pb - pt }
						)
					then
						fail(`the ring's first button, {at.Name}, is out of view`)
					end
				end
				for _, info in list:GetDescendants() do
					local spot = info.Name == "Info" and info:FindFirstAncestor("Spot")
					local buy = spot and spot:FindFirstChild("Buy", true)
					if buy and info.NextSelectionDown ~= buy then
						fail(
							`Down from the "i" of {spot:FindFirstChildWhichIsA("Frame").Name} is not its price`
						)
					end
				end
				if list.CanvasPosition.Y > 1 then
					fail("the Shop does not open at its top")
				end
			end,
		},
		{
			"ShopPageTells",
			function()
				if not listening then
					listening = true
					h.UI.onShopTrack(function(what: string, key: string?, how: string?)
						table.insert(heard, `{what}:{key or ""}:{how or ""}`)
					end)
				end
				setup(true)
				h.UI.close("Shop")
				h.UIShim.advance(0.3)
				table.clear(heard)
				h.UI.open("Shop")
				h.UIShim.advance(0.2)
				expectHeard("tab:Featured:")
				local list = page()
				h.UI.showShopTab("Codes")
				h.UIShim.advance(0.2)
				expectHeard("tab:Featured: tab:Codes:")
				-- scrolled past for a moment: not seen; half a section on screen for a second: seen, once
				table.clear(heard)
				local function to(id: string)
					-- screen px, as Studio counts
					list.CanvasPosition = Vector2.new(
						0,
						list[id].AbsolutePosition.Y
							- list.AbsolutePosition.Y
							+ list.CanvasPosition.Y
							- 8
					)
				end
				to("CatPass")
				h.UIShim.advance(0.4)
				to("Packs")
				h.UIShim.advance(1.5)
				to("CatPass")
				h.UIShim.advance(0.2)
				to("Packs")
				h.UIShim.advance(1.5)
				local got = table.concat(heard, " ")
				if not got:find("tab:Packs:", 1, true) or got:find("tab:CatPass:", 1, true) then
					fail(`heard "{got}" for a stop at the looks packs`)
				end
				local _, times = got:gsub("tab:Packs:", "")
				if times ~= 1 then
					fail(`the looks packs were told {times} times`)
				end
				-- a tap counts for its own section, seen before or not
				table.clear(heard)
				to("Boosts")
				h.UIShim.advance(0.1)
				local coins = list.Boosts:FindFirstChild("DoubleCoins", true)
				h.UIShim.fire(h.UIShim.eventOf(coins:FindFirstChild("Buy", true), "Activated"))
				h.UIShim.advance(0.1)
				expectHeard("tab:Boosts: tap:DoubleCoins:buy")
			end,
		},
	},
	close = function()
		if shown then
			shown = false
			tall = nil
			h.flag("shopPage", false)
			h.flag("shopCheapFirst", false)
			for _, key in PACK_PARTS do
				game:GetService("ReplicatedStorage")
					:SetAttribute(`PassPrice_{key}`, partPrices[key])
			end
			h.flag("starterTwenty", false)
			player:SetAttribute("StarterEndsAt", ends)
			h.UI.setCatPass(nil, nil, false)
			h.UI.setCodes(nil, nil, {})
			h.storeTabsState(false)
		end
	end,
}
