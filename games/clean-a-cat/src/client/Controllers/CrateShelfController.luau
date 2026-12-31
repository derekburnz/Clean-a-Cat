--!strict
-- CrateShelfController: feeds the Crates window (UI/CrateShelf, switch crateShelf, issue 2622). The Pets window's crates
-- row opens it (CrateController.openShelf, the player's own tap); it shows one card per crate with how many are held
-- (the server's Crates_<kind> attributes), the luck counter (CrateLuck_<kind>), the pets inside and which the player
-- owns (the server's Pets list). A card's Open sends RequestOpenCrate(kind) for that very crate; the server checks it
-- is held and rolls, and CrateController plays the roll, which names the crate. A card's odds button (or Get more on
-- an empty Bubble Crate) opens the crate window on that kind (CrateWindowController.show), with every pet's chance and,
-- where PolicyService allows paid random items, the buy rows beside them (neither with crateNoBuy). Client only; behind
-- crateShelf, pets and crateWindow.
-- (snowCrate, issue 2674) The Snow Crate's card shows while its switch is on and the Workspace's ChristmasOn says a
-- winter event runs (faded with its bells price when none is held), and after the event only while one is held.
-- (decorCrates, issue 3582) The Decor Crate's card at the end of the row: how many are held (DecorCrates), its pieces
-- with this player's own chance (DecorCratePool, from the server) and Open, which sends OpenDecorCrate(); the server
-- picks and builds the piece.
-- (decorRoll, issue 4508) Its answer, DecorCrateOpened, plays the crates' roll over the decor pieces, then one prize pop
-- up. The card keeps its pieces as they were until the roll lands, so it never gives the prize away.
-- (crateOpenAll, issue 4589) Open all shows with enough crates held and a pet owned (OpenAllRules.shows). Its tap
-- sends OpenAllCrates(); the answer, AllCratesOpened, shows one summary in the window and no roll. From the tap to the
-- answer the cards stay as they were and no other crate opens.
-- (cosmeticCrates, issue 4743) The Cosmetic Crate's card, right after Royal and always shown: how many are held, its looks
-- with this player's own chances and its luck, from the server's attributes (CosmeticCrateRules). Its Open sends
-- OpenCosmeticCrate(); the answer plays the crates' roll and one prize pop up, as the Decor Crate's does.
-- (oneLookCrate, issue 5171) The Cosmetic Crate's card holds the decor pieces too, and the Decor Crate's shows only while
-- one is still held (the last one opened keeps its place until the window shuts).
-- (crateHeldFirst, issue 4698) The crates held come first (CrateShelfRules.slots). The order is set while the window is
-- shut; while it is open every card keeps its slot, also one that runs out.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateShelfRules = require(Shared:WaitForChild("CrateShelfRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local DecorCrateRules = require(Shared:WaitForChild("DecorCrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OpenAllRules = require(Shared:WaitForChild("OpenAllRules"))
local Products = require(Shared:WaitForChild("Products"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))

local CrateShelf = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("CrateShelf"))
local Kit = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Kit"))
local PetRoll = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("PetRoll"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local CrateShelfController = {}

local WINDOW_FLAG = CrateViewRules.FLAG
local owned: { [string]: boolean } = {}
local ask: ((kind: string) -> ())? = nil -- CrateController.ask, for a card's Open
local decorAt: number? = nil -- (crateOneTap) os.clock() of the last tap that opened a Decor Crate
local decorWaits = false -- (decorRoll) a Decor Crate was tapped and its roll has not ended
local decorPool: unknown = nil -- (decorRoll) the pieces to get as they were at that tap
local lookAt: number? = nil -- (cosmeticCrates) os.clock() of the last tap that opened a Cosmetic Crate
local lookWaits = false -- a Cosmetic Crate was tapped and its roll has not ended
local lookOwned: unknown = nil -- its card's looks and luck as they were at that tap
local lookLuck: unknown = nil
local allAt: number? = nil -- (crateOpenAll) os.clock() of an Open all with no summary yet
local slots: { string } = {} -- (crateHeldFirst) the kinds of the cards last set, left to right
local showCrate: ((kind: string) -> boolean)? = nil -- CrateWindowController.show, for a card's odds

function CrateShelfController.on(): boolean
	return LiveFlags.isOn(CrateShelfRules.FLAG)
		and LiveFlags.isOn(CrateRules.FLAG)
		and LiveFlags.isOn(WINDOW_FLAG)
end

local function count(kind: string): number
	local raw = Players.LocalPlayer:GetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind)
	return if type(raw) == "number" then math.max(0, math.floor(raw)) else 0
end

-- The crate window would show its Robux rows: crateShop on, PolicyService allows this player, a price is known.
local function canBuy(): boolean
	if
		not (
			LiveFlags.isOn(CrateRules.SHOP_FLAG)
			and CrateViewRules.sellsHere(false)
			and Players.LocalPlayer:GetAttribute(CrateRules.SHOP_ATTRIBUTE) == true
		)
	then
		return false
	end
	local rows = CrateViewRules.shopRows(CrateRules.SHOP_KIND, true, function(key: string): unknown
		return ReplicatedStorage:GetAttribute(Products.PRICE_PREFIX .. key)
	end)
	return #rows > 0
end

local function decorCount(): number
	return DecorCrateRules.clean(Players.LocalPlayer:GetAttribute(DecorCrateRules.ATTRIBUTE))
end

-- (decorCrates) The Decor Crate's card, or nil with the switch off.
local function decorCard(): CrateShelfRules.Card?
	if not LiveFlags.isOn(DecorCrateRules.FLAG) then
		return nil
	end
	local held = decorCount()
	local one = CosmeticCrateRules.one()
	if
		one
		and held <= 0
		and not decorWaits
		and not (UI.isOpen(CrateShelfRules.WINDOW) and table.find(slots, DecorCrateRules.KIND))
	then
		return nil
	end
	local open = DecorCrateRules.readPool(
		if decorWaits
			then decorPool
			else Players.LocalPlayer:GetAttribute(DecorCrateRules.POOL_ATTRIBUTE)
	)
	local pieces = DecorCrateRules.pieces(
		TownStallRules.decorCrateShown(LiveFlags.isOn),
		function(id: string): boolean
			return table.find(open, id) ~= nil
		end
	)
	local chance = DecorCrateRules.chanceText(#open)
	return {
		kind = DecorCrateRules.KIND,
		name = DecorCrateRules.NAME,
		icon = DecorCrateRules.ICON,
		count = held,
		top = DecorCrateRules.COLOURS.top,
		bottom = DecorCrateRules.COLOURS.bottom,
		does = "decor",
		doesIcon = "ShopBuildPottedPlants",
		doesText = "New decor",
		fromIcon = if one then "Check" else "TownPinStall",
		fromText = if one then "All opened" else "Market",
		pets = {},
		rare = chance,
		rareLine = if #open > 0 then `Each {chance}` else `{DecorCrateRules.REFUND} coins`,
		luck = nil,
		canOpen = held > 0,
		canBuy = false,
		gold = false,
		decor = pieces,
	}
end

local function cosmeticCount(): number
	return CosmeticCrateRules.clean(Players.LocalPlayer:GetAttribute(CosmeticCrateRules.ATTRIBUTE))
end

-- (cosmeticCrates) The Cosmetic Crate's card, or nil with the switch off. It keeps its looks and luck as they were until
-- the roll lands, so it never gives the prize away.
local function cosmeticCard(): CrateShelfRules.Card?
	if not CosmeticCrateRules.on() then
		return nil
	end
	local player = Players.LocalPlayer
	local has = if lookWaits
		then lookOwned
		else player:GetAttribute(CosmeticCrateRules.OWNED_ATTRIBUTE)
	local left = if lookWaits
		then lookLuck
		else player:GetAttribute(CosmeticCrateRules.LUCK_ATTRIBUTE)
	return CrateShelfRules.cosmeticCard(
		cosmeticCount(),
		CosmeticCrateRules.readOwned(has),
		if type(left) == "number" then left else nil
	)
end

local function cards(): { CrateShelfRules.Card }
	local counts: { [string]: number } = {}
	local luck: { [string]: number } = {}
	for _, kind in CrateRules.KINDS do
		counts[kind] = count(kind)
		local left = Players.LocalPlayer:GetAttribute(CrateRules.LUCK_ATTRIBUTE_PREFIX .. kind)
		if type(left) == "number" then
			luck[kind] = left
		end
	end
	local snowEvent = LiveFlags.isOn(CrateRules.SNOW_FLAG)
		and Workspace:GetAttribute(ChristmasRules.ON_ATTRIBUTE) == true
	local heldFirst = LiveFlags.isOn(CrateShelfRules.HELD_FLAG)
	local was = if heldFirst and UI.isOpen(CrateShelfRules.WINDOW) then slots else nil
	local out = CrateShelfRules.cards({
		counts = counts,
		owned = owned,
		luck = luck,
		canBuy = canBuy(),
		keep = was,
		snowEvent = snowEvent,
	})
	local looks = cosmeticCard()
	if looks then
		out = CrateShelfRules.afterRoyal(out, looks)
	end
	local decor = decorCard()
	if decor then
		table.insert(out, decor)
	end
	if heldFirst then
		out = CrateShelfRules.slots(out, was)
		slots = {}
		for _, card in out do
			table.insert(slots, card.kind)
		end
	end
	return out
end

-- (crateOpenAll) Every crate held: pet crates, and Decor and Cosmetic Crates with their switches on.
local function heldAll(): number
	local total = if LiveFlags.isOn(DecorCrateRules.FLAG) then decorCount() else 0
	if CosmeticCrateRules.on() then
		total += cosmeticCount()
	end
	for _, kind in CrateRules.KINDS do
		total += count(kind)
	end
	return total
end

local function showOpenAll()
	UI.setShelfOpenAll(
		if not LiveFlags.isOn(OpenAllRules.FLAG)
			then "off"
			elseif allAt ~= nil then "wait"
			elseif OpenAllRules.shows(heldAll(), next(owned) ~= nil, LiveFlags.isOn) then "ready"
			else "off"
	)
end

local function refresh()
	if CrateShelfController.on() and allAt == nil then
		showOpenAll()
		UI.setCrateShelf(cards())
	end
end

-- Opens the Crates window. False with the switches off (the caller keeps the old way).
function CrateShelfController.show(): boolean
	if not CrateShelfController.on() then
		return false
	end
	showOpenAll()
	UI.setCrateShelf(cards(), true)
	return true
end

local function cleanOwned(raw: unknown): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, entry in raw :: { any } do
		if type(entry) == "table" and type(entry.kind) == "string" then
			out[entry.kind] = true
		end
	end
	return out
end

-- The player's pets as the server sent them: which kinds they own.
function CrateShelfController.setPets(raw: unknown)
	owned = cleanOwned(raw)
	refresh()
end

function CrateShelfController.Init(controllers: { [string]: any })
	local window = controllers.CrateWindowController
	if window and type(window.show) == "function" then
		showCrate = window.show
	end
	local crates = controllers.CrateController
	if crates and type(crates.ask) == "function" then
		ask = crates.ask
	end
	if crates and crates.openShelf then
		crates.openShelf:Connect(function()
			CrateShelfController.show()
		end)
	end
	-- the server sends the whole list once the save loads and again after each change
	Remotes.event("Pets").OnClientEvent:Connect(CrateShelfController.setPets)
end

-- (decorRoll) The wait of a tapped Decor Crate is over: its card shows the pieces as they are now.
local function decorDone()
	decorAt = nil
	decorWaits = false
	decorPool = nil
	refresh()
end

-- (decorRoll) A tap on the Decor Crate's Open: nothing while a roll plays or the tap before still waits.
local function askDecor(now: number)
	local CrateTapRules = require(Shared:WaitForChild("CrateTapRules"))
	if not CrateTapRules.may(decorAt, now, PetRoll.isPlaying()) then
		return
	end
	decorAt = now
	decorWaits = true
	decorPool = Players.LocalPlayer:GetAttribute(DecorCrateRules.POOL_ATTRIBUTE)
	Remotes.event(DecorCrateRules.REMOTE):FireServer()
	task.delay(CrateTapRules.WAIT, function()
		if decorAt == now then
			decorDone() -- no answer came
		end
	end)
end

-- (decorRoll) The server gave `prize`: the roll lands on it, then the prize pops up once.
function CrateShelfController.decorOpened(prize: unknown, rawPool: unknown)
	if type(prize) ~= "string" or not DecorCrateRules.isPrize(prize) then
		return
	end
	decorAt = nil -- answered: the tap's own time limit no longer counts
	while PetRoll.isPlaying() do
		task.wait(0.1) -- a pet crate opened just before: one roll at a time
	end
	local pool = DecorCrateRules.readPool(rawPool)
	local faces: { [string]: PetRoll.Face } = {}
	for _, id in { prize, table.unpack(pool) } do
		local face = DecorCrateRules.face(id)
		faces[id] = {
			name = face.name,
			icon = face.icon,
			colour = DecorCrateRules.COLOURS.bottom,
			tier = DecorCrateRules.ROLL_TIER,
		}
	end
	local strip = DecorCrateRules.strip(pool, prize, function(): number
		return math.random()
	end)
	PetRoll.play(strip, true, function()
		decorDone()
		UI.toast(DecorCrateRules.prizeText(prize), "info", faces[prize].icon)
	end, `Opening {DecorCrateRules.NAME}`, faces)
end

-- (cosmeticCrates) The wait of a tapped Cosmetic Crate is over: its card shows its looks as they are now.
local function looksDone()
	lookAt = nil
	lookWaits = false
	lookOwned, lookLuck = nil, nil
	refresh()
end

-- (cosmeticCrates) A tap on the Cosmetic Crate's Open: nothing while a roll plays or another open still waits.
local function askCosmetic()
	local CrateTapRules = require(Shared:WaitForChild("CrateTapRules"))
	local now = os.clock()
	if
		not CrateShelfController.on()
		or cosmeticCount() <= 0
		or decorWaits
		or not CrateTapRules.may(lookAt, now, PetRoll.isPlaying())
	then
		return
	end
	local player = Players.LocalPlayer
	lookAt = now
	lookWaits = true
	lookOwned = player:GetAttribute(CosmeticCrateRules.OWNED_ATTRIBUTE)
	lookLuck = player:GetAttribute(CosmeticCrateRules.LUCK_ATTRIBUTE)
	Remotes.event(CosmeticCrateRules.REMOTE):FireServer()
	task.delay(CrateTapRules.WAIT, function()
		if lookAt == now then
			looksDone() -- no answer came
		end
	end)
end

-- (cosmeticCrates) The server gave `prize` to a player who owned `rawOwned`: the roll lands on it, then it pops up once.
function CrateShelfController.cosmeticOpened(prize: unknown, rawOwned: unknown)
	if type(prize) ~= "string" or not CosmeticCrateRules.isPrize(prize) then
		return
	end
	lookAt = nil -- answered: the tap's own time limit no longer counts
	while PetRoll.isPlaying() do
		task.wait(0.1) -- a crate opened just before: one roll at a time
	end
	local had = CosmeticCrateRules.readOwned(rawOwned)
	local strip = CosmeticCrateRules.strip(had, prize, function(): number
		return math.random()
	end)
	local faces: { [string]: PetRoll.Face } = {}
	for _, id in strip do
		local face = CosmeticCrateRules.face(id)
		faces[id] = {
			name = face.name,
			icon = face.icon,
			colour = Kit.RARITY[CosmeticCrateRules.rarityOf(id)]
				or CosmeticCrateRules.COLOURS.bottom,
			tier = CosmeticCrateRules.tier(id),
		}
	end
	PetRoll.play(strip, true, function()
		looksDone()
		UI.toast(CosmeticCrateRules.prizeText(prize), "info", faces[prize].icon)
	end, `Opening {CosmeticCrateRules.NAME}`, faces)
end

-- (crateOpenAll) A tap on Open all: nothing while a roll plays or another open waits for its answer.
function CrateShelfController.askAll()
	if
		not LiveFlags.isOn(OpenAllRules.FLAG)
		or not CrateShelfController.on()
		or allAt ~= nil
		or decorWaits
		or lookWaits
		or PetRoll.isPlaying()
		or heldAll() < ClaimAllRules.least(LiveFlags.isOn)
	then
		return
	end
	local now = os.clock()
	allAt = now
	showOpenAll()
	Remotes.event(OpenAllRules.REMOTE):FireServer()
	task.delay(OpenAllRules.WAIT, function()
		if allAt == now then
			allAt = nil -- no answer came
			refresh()
		end
	end)
end

-- (crateOpenAll) The server opened them: one summary in the window, or one line when the player shut it meanwhile.
function CrateShelfController.allOpened(raw: unknown)
	local haul = OpenAllRules.read(raw)
	if haul then
		while PetRoll.isPlaying() do
			task.wait(0.1) -- a crate opened just before: its roll ends first
		end
		if not UI.showCrateHaul(haul) then
			UI.toast(OpenAllRules.title(haul), "info", CrateShelfRules.BADGE)
		end
	end
	allAt = nil
	refresh()
end

function CrateShelfController.Start()
	-- (crateHeldFirst) the cards take their places for the next open as the window shuts, so that open draws nothing
	CrateShelf.onShut(function()
		if LiveFlags.isOn(CrateShelfRules.HELD_FLAG) then
			refresh()
		end
	end)
	Remotes.event(OpenAllRules.OPENED).OnClientEvent:Connect(CrateShelfController.allOpened)
	UI.onShelfOpenAll(CrateShelfController.askAll)
	Remotes.event(DecorCrateRules.OPENED).OnClientEvent:Connect(CrateShelfController.decorOpened)
	Remotes.event(CosmeticCrateRules.OPENED).OnClientEvent
		:Connect(CrateShelfController.cosmeticOpened)
	UI.onShelfOpen(function(kind: string)
		if allAt ~= nil then
			return -- (crateOpenAll) every crate is being opened
		end
		if lookWaits then
			return -- (cosmeticCrates) a Cosmetic Crate's roll is about to play
		end
		if kind == CosmeticCrateRules.KIND then
			askCosmetic()
			return
		end
		if kind == DecorCrateRules.KIND then
			local CrateTapRules = require(Shared:WaitForChild("CrateTapRules"))
			local now = os.clock()
			if LiveFlags.isOn(DecorCrateRules.ROLL_FLAG) then
				if CrateShelfController.on() and decorCount() > 0 then
					askDecor(now)
				end
				return
			end
			if
				LiveFlags.isOn(CrateTapRules.FLAG)
				and not CrateTapRules.may(decorAt, now, false, CrateTapRules.DECOR_GAP)
			then
				return -- (crateOneTap) the second tap of a double tap
			end
			if CrateShelfController.on() and decorCount() > 0 then
				decorAt = now
				Remotes.event(DecorCrateRules.REMOTE):FireServer()
			end
			return
		end
		-- one at a time: the roll plays over the window, and the server checks the crate is held
		local open = ask
		if
			open
			and CrateShelfController.on()
			and count(kind) > 0
			and not PetRoll.isPlaying()
			and not decorWaits -- (decorRoll) a Decor Crate's roll is about to play
		then
			open(kind)
		end
	end)
	UI.onShelfOdds(function(kind: string)
		local show = showCrate
		if show then
			show(kind)
		end
	end)
	local player = Players.LocalPlayer
	for _, kind in CrateRules.KINDS do
		player:GetAttributeChangedSignal(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind):Connect(refresh)
		player:GetAttributeChangedSignal(CrateRules.LUCK_ATTRIBUTE_PREFIX .. kind):Connect(refresh)
	end
	player:GetAttributeChangedSignal(CrateRules.SHOP_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(DecorCrateRules.ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(DecorCrateRules.POOL_ATTRIBUTE):Connect(refresh)
	for _, attribute in
		{
			CosmeticCrateRules.ATTRIBUTE,
			CosmeticCrateRules.OWNED_ATTRIBUTE,
			CosmeticCrateRules.LUCK_ATTRIBUTE,
		}
	do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	for _, flag in
		{
			ClaimAllRules.ONE_FLAG,
			CosmeticCrateRules.FLAG,
			CosmeticCrateRules.ONE_FLAG,
			CrateShelfRules.FLAG,
			CrateShelfRules.HELD_FLAG,
			CrateRules.TYPES_FLAG,
			CrateRules.KINDS_FLAG,
			CrateRules.PICS_FLAG,
			CrateRules.SHOP_FLAG,
			CrateRules.SNOW_FLAG,
			CrateViewRules.NO_BUY_FLAG,
			DecorCrateRules.FLAG,
			OpenAllRules.FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	Workspace:GetAttributeChangedSignal(ChristmasRules.ON_ATTRIBUTE):Connect(refresh)
	for _, key in CrateRules.SHOP_KEYS do
		ReplicatedStorage:GetAttributeChangedSignal(Products.PRICE_PREFIX .. key):Connect(refresh)
	end
end

return CrateShelfController
