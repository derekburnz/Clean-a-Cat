--!strict
-- PassService: the game passes (shared/Passes, issue 518). A game pass is a one time Robux purchase that stays with
-- the player; Roblox keeps who owns which. This service:
--   - on join, asks Roblox (UserOwnsGamePassAsync) about every created pass and keeps each owned one in save.passes,
--     so a slow or failed check later never takes a pass away;
--   - opens Roblox's purchase prompt only when the player taps a pass's button (RequestPass), never by itself;
--   - gives a pass the moment its purchase completes (PromptGamePassPurchaseFinished on the server), with no rejoin;
--   - keeps the Player attribute Passes.ATTRIBUTE_PREFIX .. key = true for each pass owned, for the client;
--   - reads each created pass's price into the ReplicatedStorage attribute Passes.PRICE_PREFIX .. key for the buttons.
--
--   PassService.owns(player, key)          true while the switch is on and the player owns that pass
--   PassService.changed:Connect(fn)        fn(player, key) when a pass starts to count for a player (bought, found on
--                                          join, or the switch turned on); each feature applies it there
--
-- Every effect but Lou reads owns(), so turning the switch passes off takes them away at once (and back on gives them
-- back): the rollback. Lou is hired into the save the moment his pass counts and stays like any hire, with his level.
-- Coins are never sold. Behind the LiveFlags switch passes.
-- Every Pass (AllPassesRules, issue 2475, switch allPasses): one pass that counts as every pass made here, now and
-- later. owns() answers true for each made pass while the player holds it, so every feature works unchanged, and
-- changed fires for each pass it adds. The switch allPasses only opens its sale; the server refuses it whenever it
-- would save this player nothing (AllPassesRules.value).
-- Owner test mode (switch ownerTest, issue 1397; OwnerTestRules): for a tester, RequestPass gives the pass for this
-- session only, without Roblox's prompt or Robux. It is never written to the save, so a rejoin drops it (Lou, hired
-- when his pass counts, stays hired like any hire).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AllPassesRules = require(Shared:WaitForChild("AllPassesRules"))
local BuilderGoneRules = require(Shared:WaitForChild("BuilderGoneRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MomentOfferRules = require(Shared:WaitForChild("MomentOfferRules"))
local OwnerModeRules = require(Shared:WaitForChild("OwnerModeRules"))
local OwnerTestRules = require(Shared:WaitForChild("OwnerTestRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local PriceReadRules = require(Shared:WaitForChild("PriceReadRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local Signal = require(Shared:WaitForChild("Signal"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local LikeAskService = require(script.Parent:WaitForChild("LikeAskService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local OwnerModeService = require(script.Parent:WaitForChild("OwnerModeService"))
local OwnerTestService = require(script.Parent:WaitForChild("OwnerTestService"))
local ShopTrackService = require(script.Parent:WaitForChild("ShopTrackService"))
local SupporterService = require(script.Parent:WaitForChild("SupporterService"))

local SAVE_WAIT = 15 -- seconds a completed purchase waits for the player's save to load

local PassService = {}

PassService.changed = Signal.new() :: Signal.Signal<Player, string>
PassService.checked = Signal.new() :: Signal.Signal<Player> -- once a join: Roblox was asked about every pass

-- Passes Roblox said the player owns this session, also before the save loads (or if it never writes).
local ownedNow: { [Player]: { [string]: boolean } } = {}

local function on(): boolean
	return LiveFlags.isOn(Passes.FLAG)
end

local function holds(player: Player, key: string): boolean
	local now = ownedNow[player]
	if now and now[key] then
		return true
	end
	local save = DataService.get(player)
	return save ~= nil and save.passes[key] == true
end

local function made(key: string): boolean
	return Passes.id(key) ~= nil
end

local function idOfKey(key: string): boolean
	return if key == AllPassesRules.KEY then AllPassesRules.id() ~= nil else made(key)
end

function PassService.owns(player: Player, key: string): boolean
	if not on() then
		return false
	end
	-- (ownerMode, issue 3385) the owner with owner mode off plays as a normal player; with it on, every pass but Lou counts
	if OwnerModeService.passesOff(player) then
		return false
	end
	if OwnerModeService.grantsAll(player) and OwnerModeRules.grants(key) and idOfKey(key) then
		return true
	end
	if holds(player, key) then
		return true
	end
	-- (allPasses) Every Pass covers every pass made here, also one made after it was bought
	return AllPassesRules.covers(key, made) and holds(player, AllPassesRules.KEY)
end

-- Every key the service sells: the passes, then Every Pass.
local ALL_KEYS: { string } = {}
for _, key in Passes.KEYS do
	table.insert(ALL_KEYS, key)
end
table.insert(ALL_KEYS, AllPassesRules.KEY)
table.freeze(ALL_KEYS)

local function priceOf(key: string): number?
	local price = ReplicatedStorage:GetAttribute(Passes.PRICE_PREFIX .. key)
	return if type(price) == "number" and price > 0 then price else nil
end

local function show(player: Player)
	for _, key in ALL_KEYS do
		local name = Passes.ATTRIBUTE_PREFIX .. key
		local value = if PassService.owns(player, key) then true else nil
		if player:GetAttribute(name) ~= value then
			player:SetAttribute(name, value)
		end
	end
end

-- Marks `key` owned for `player` (in the save when it is loaded) and tells every feature when it is new. Also
-- PassService.grant, for a pass given by another purchase (the starter pack, issue 519).
-- `sessionOnly` (ownerTest): ownedNow only, never the save.
local function give(player: Player, key: string, isNew: boolean?, sessionOnly: boolean?)
	local had = isNew ~= true and PassService.owns(player, key)
	-- (allPasses) the passes Every Pass is about to add, so each feature hears of each
	local before: { [string]: boolean } = {}
	if key == AllPassesRules.KEY then
		for _, other in Passes.KEYS do
			before[other] = PassService.owns(player, other)
		end
	end
	local now = ownedNow[player]
	if now == nil then
		now = {}
		ownedNow[player] = now
	end
	now[key] = true
	local save = DataService.get(player)
	if save and not sessionOnly then
		save.passes[key] = true
	end
	show(player)
	if not had and PassService.owns(player, key) then
		PassService.changed:Fire(player, key)
	end
	if key == AllPassesRules.KEY then
		for _, other in Passes.KEYS do
			if not before[other] and PassService.owns(player, other) then
				PassService.changed:Fire(player, other)
			end
		end
	end
end

-- `isNew`: the caller wrote the pass into the save itself just before (the starter pack's receipt, so it saves with
-- the purchase), so it counts as new and every feature hears of it (issue 1141).
function PassService.grant(player: Player, key: string, isNew: boolean?)
	assert(Passes.IDS[key] ~= nil, `PassService.grant: {key} is not in shared/Passes`)
	give(player, key, isNew)
end

local function idOf(key: string): number?
	return if key == AllPassesRules.KEY then AllPassesRules.id() else Passes.id(key)
end

local function keyOf(id: number): string?
	if id > 0 and id == AllPassesRules.id() then
		return AllPassesRules.KEY
	end
	return Passes.keyOf(id)
end

local function nameOf(key: string): string
	return if key == AllPassesRules.KEY then AllPassesRules.NAME else Passes.INFO[key].name
end

-- (allPasses) Every Pass's saving for this player, or nil when it saves nothing or a price is unknown.
function PassService.allValue(player: Player): AllPassesRules.Value?
	return AllPassesRules.value(Passes.KEYS, made, function(key: string): boolean
		return PassService.owns(player, key)
	end, LiveFlags.isOn, priceOf, priceOf(AllPassesRules.KEY))
end

-- Asks Roblox about every created pass the save does not hold yet. Yields. Returns whether an ask failed.
local function checkOnce(player: Player, save: SaveSchema.Save): boolean
	local failed = false
	for _, key in ALL_KEYS do
		local id = idOf(key)
		if id == nil or save.passes[key] then
			continue
		end
		local ok, owned = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
		end)
		if player.Parent ~= Players then
			return false
		end
		if ok and owned == true then
			give(player, key)
		end
		failed = failed or not ok
	end
	return failed
end

-- (passRetry, issue 4463) A failed ask is tried again after each of these seconds: a pass bought on the game's page
-- would otherwise not count for the whole visit.
local RETRY_SECONDS = { 10, 20, 40, 80 }

local function ask(player: Player, save: SaveSchema.Save)
	local failed = checkOnce(player, save)
	for _, seconds in RETRY_SECONDS do
		if not failed or not LiveFlags.isOn("passRetry") then
			return
		end
		task.wait(seconds)
		if player.Parent ~= Players then
			return
		end
		failed = checkOnce(player, save)
	end
end

local function check(player: Player, save: SaveSchema.Save)
	ask(player, save)
	if player.Parent == Players then
		PassService.checked:Fire(player)
	end
end

local function onRequest(player: Player, rawKey: unknown, rawPlace: unknown)
	if not on() then
		return
	end
	local key = Guard.oneOf(rawKey, ALL_KEYS)
	local save = DataService.get(player)
	if key == nil or save == nil or PassService.owns(player, key) then
		return
	end
	local function owns(other: string): boolean
		return PassService.owns(player, other)
	end
	if key == AllPassesRules.KEY then
		if not LiveFlags.isOn(AllPassesRules.FLAG) or PassService.allValue(player) == nil then
			return -- (allPasses) not on sale, or it would save this player nothing: its card does not show either
		end
	elseif not Passes.offered(key, owns, LiveFlags.isOn) then
		return -- a coin rung before the one below it: 3x before 2x (coinLadder, issue 1031), 4x before 3x or with
		-- quadCoins off (issue 2368); its card does not show either
	end
	if priceOf(key) ~= nil and OwnerTestService.isTester(player) then
		-- (ownerTest) this session only: ownedNow, never the save (onLoaded has already run, so it is not copied in)
		give(player, key, true, true)
		NetService.notice(player, OwnerTestRules.notice(nameOf(key)))
		return
	end
	local id = idOf(key)
	if id == nil or priceOf(key) == nil then
		return -- not created or not priced yet: its button should not have shown
	end
	local ok, err = pcall(function()
		MarketplaceService:PromptGamePassPurchase(player, id)
	end)
	if not ok then
		warn(`PassService: prompt for {key} failed: {err}`)
		return
	end
	-- (momentOffer) where the row stood that asked, for purchase_step only
	local place = if LiveFlags.isOn(MomentOfferRules.FLAG)
		then Guard.oneOf(rawPlace, MomentOfferRules.PLACES)
		else nil
	ShopTrackService.purchase(player, key, "prompt", place)
end

local function onFinished(player: Player, passId: number, bought: boolean)
	local key = keyOf(passId)
	if key == nil then
		return
	end
	if not bought then
		ShopTrackService.purchase(player, key, "cancelled")
		LikeAskService.bad(player)
		return
	end
	-- This signal fires on the server from Roblox itself, so the purchase is real; the save may still be loading.
	local deadline = os.clock() + SAVE_WAIT
	while DataService.get(player) == nil and player.Parent == Players and os.clock() < deadline do
		task.wait(0.2)
	end
	if player.Parent ~= Players then
		return -- Roblox holds the pass; the next join finds it
	end
	local now = ownedNow[player]
	local save = DataService.get(player)
	local had = (now ~= nil and now[key] == true) or (save ~= nil and save.passes[key] == true)
	if save ~= nil and not had then
		BuilderGoneRules.boughtNow(save.passes, key, LiveFlags.isOn)
	end
	give(player, key)
	if save ~= nil and not had then
		-- (topSupporters, issue 2351) a new pass at the price this server read from Roblox; counted once, as it
		-- can be bought once
		SupporterService.count(player, save, priceOf(key))
	end
	ShopTrackService.purchase(player, key, "granted")
	LikeAskService.moment(player, "purchase")
	if on() then
		NetService.notice(player, `{nameOf(key)} is yours. Thank you!`)
	end
end

local priceWarned: { [string]: boolean } = {}
local priceReadAt: { [string]: number } = {} -- os.clock() of each price's last good read

-- Reads every created pass's price into its attribute, then again every ten minutes, so a price changed on
-- Roblox shows in a server that is already running (issue 4396). One Roblox does not give is asked for again each
-- minute, and the last known price stays meanwhile.
local function readPrices()
	while true do
		for _, key in ALL_KEYS do
			-- the dev ids in a local Studio copy, so prices show (issue 1147)
			local id = if key == AllPassesRules.KEY
				then AllPassesRules.priceId()
				else Passes.priceId(key)
			if id == nil or not PriceReadRules.due(priceReadAt[key], os.clock()) then
				continue
			end
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.GamePass)
			end)
			local price = if ok and type(info) == "table" then (info :: any).PriceInRobux else nil
			if type(price) == "number" and price > 0 then
				priceReadAt[key] = os.clock()
				ReplicatedStorage:SetAttribute(Passes.PRICE_PREFIX .. key, price)
			elseif priceOf(key) == nil then
				if not priceWarned[key] then
					-- once per key, so a dev server's console (F9, Server) names why a price is missing (issue 1080)
					priceWarned[key] = true
					warn(
						`[PassService] no price yet for {key} ({id}): {if ok
							then "no PriceInRobux"
							else tostring(info)}`
					)
				end
			end
		end
		task.wait(PriceReadRules.RETRY)
	end
end

function PassService.Init(_services: { [string]: any }) end

function PassService.Start()
	NetService.on("RequestPass", { perSecond = 1, burst = 2 }, onRequest)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onFinished)
	DataService.onLoaded:Connect(function(player: Player, save)
		OwnerModeService.waitReady(player) -- (ownerMode) the owner's saved mode decides which passes count; others pass at once
		local now = ownedNow[player]
		if now then
			for key in now do
				save.passes[key] = true -- bought while the save was loading
			end
		end
		show(player)
		for _, key in Passes.KEYS do
			if PassService.owns(player, key) then
				PassService.changed:Fire(player, key)
			end
		end
		task.spawn(check, player, save)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		task.defer(function()
			ownedNow[player] = nil
		end)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. Passes.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				show(player)
				if on() then
					for _, key in Passes.KEYS do
						if PassService.owns(player, key) then
							PassService.changed:Fire(player, key)
						end
					end
				end
			end
		end)
	task.spawn(readPrices)
end

return PassService
