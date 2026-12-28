--!strict
-- CatPassService: the CatPass (CatPassRules, issue 1883). The save's part (save.catPass) is brought to the season
-- running now on load and every minute; a daily or weekly quest done (QuestService.done), a Next goal paid
-- (GuideService.paid) and a cat washed by hand (SpaService.washed) add paw points inside the day's and week's limits.
-- No client message gives points. The client asks for one thing, a claim (CLAIM_REMOTE: track and level), and the
-- server checks the level is reached and not claimed before it gives the reward. The paid track (switch catPassPaid)
-- is one developer product a season: BUY_REMOTE opens Roblox's prompt, and the receipt's grant marks the track owned
-- and gives every paid reward already reached at that moment. A season that ended gives what was earned and not
-- claimed by itself. The window's state goes to the client as STATE_REMOTE, and the Player attribute
-- WAITING_ATTRIBUTE counts the rewards that wait, for the HUD button's "!".
-- Behind the LiveFlags switch catPass.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local Products = require(Shared:WaitForChild("Products"))
local QuestRules = require(Shared:WaitForChild("QuestRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

local BellService = require(script.Parent:WaitForChild("BellService"))
local BuildService = require(script.Parent:WaitForChild("BuildService")) :: any
local CosmeticCrateService = require(script.Parent:WaitForChild("CosmeticCrateService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EventGachaService = require(script.Parent:WaitForChild("EventGachaService"))
local GuideService = require(script.Parent:WaitForChild("GuideService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassWearService = require(script.Parent:WaitForChild("PassWearService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local PurchaseService = require(script.Parent:WaitForChild("PurchaseService"))
local QuestService = require(script.Parent:WaitForChild("QuestService"))
local SpaService = require(script.Parent:WaitForChild("SpaService"))
local SupplyService = require(script.Parent:WaitForChild("SupplyService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local CHECK_SECONDS = 60 -- how often a new day or a season's end is looked for

local CatPassService = {}

local function on(): boolean
	return LiveFlags.isOn(CatPassRules.FLAG)
end

-- Whether the paid track sells now: its switch on and the season's product created and priced.
local function paidOn(season: CatPassRules.Season): boolean
	return on()
		and LiveFlags.isOn(CatPassRules.PAID_FLAG)
		and PurchaseService.priced(season.product)
		and CatPassRules.sells(season, CatPassRules.now()) -- not in a season's last minutes (issue 1968)
end

-- (switch passChristmas, issue 2207) The reward a Christmas Pass level really gives now: a Winter Bells item already
-- owned, or bells or an item once the event has ended, give the season's own reward kept as `instead`. A paid track
-- item owned already still gives its `also`, so an owner never loses a level.
local function settle(save: SaveSchema.Save, reward: CatPassRules.Reward): CatPassRules.Reward?
	local fallback = reward.instead
	if reward.kept then
		-- (bellsGone, issue 4744) a winter look with no last day; one owned already pays its rarity's coins
		local owned = ChristmasRules.cleanOwned((save :: any).bellsItems)
		local look = CosmeticCrateRules.lookOf(reward.item)
		if look and table.find(owned, look.id) then
			return CatPassRules.ownedCoins(reward, CosmeticCrateRules.COINS[look.rarity])
		end
		return reward
	end
	if reward.kind == "bells" then
		return if BellService.running() then reward else fallback
	end
	if reward.kind == "roll" then
		-- (issue 2243) free snow globe rolls while the globe takes them; its price in bells while it is switched off
		if not BellService.running() then
			return fallback
		end
		return if EventGachaService.open() then reward else CatPassRules.rollBells(reward)
	end
	if reward.event then
		local owned = ChristmasRules.cleanOwned((save :: any).bellsItems)
		if not BellService.running() or table.find(owned, reward.item or "") then
			return fallback or reward.also
		end
	end
	return reward
end

-- Gives `reward` into the save; returns the coins it paid, to be shown once by the caller. `from` is for analytics.
local function give(
	player: Player,
	save: SaveSchema.Save,
	pass: CatPassRules.Pass,
	reward: CatPassRules.Reward,
	from: string
): number
	local coins = 0
	local passed = 0 -- coins a fallback reward's own give already added to the save: shown, never added again
	if reward.paid then
		from = "catpass_paid" -- a paid-track reward owed at season end (issue 2257)
	end
	local settled = settle(save, reward)
	if settled == nil then
		return 0
	elseif settled ~= reward then
		return give(player, save, pass, settled, from)
	end
	local count = math.max(1, reward.count or 1)
	local kind = reward.kind
	if reward.event and reward.item then
		-- (passChristmas) a Winter Bells outfit or look: into save.bellsItems with its source, where the Christmas Shop
		-- keeps them; "robux" on the paid track, so it adds no collection luck
		local data = save :: any
		local owned = ChristmasRules.cleanOwned(data.bellsItems)
		local entry = ChristmasRules.itemOf(reward.item)
		if
			entry
			and BellService.give(player, data, owned, entry, reward.source or ChristmasRules.PAID)
		then
			NetService.fire(player, "BellItems", owned)
		elseif reward.instead then
			passed += give(player, save, pass, reward.instead, from)
		end
	elseif kind == "roll" then
		-- (issue 2243) free roll tokens, spent at the booth where the odds show; settle has checked the globe is open,
		-- and a refusal pays a roll's bells (or the level's own reward)
		if not EventGachaService.fromPass(player, save, count) then
			passed += give(player, save, pass, CatPassRules.rollBells(reward), from)
		end
	elseif kind == "bells" then
		-- (passChristmas) settle has checked the event runs; a refusal still pays the level's own reward
		if not BellService.fromPass(player, save, count) and reward.instead then
			passed += give(player, save, pass, reward.instead, from)
		end
	elseif kind == "cosmetic" then
		-- (bellsGone) free track only
		if not CosmeticCrateService.give(player, count, from) and reward.instead then
			passed += give(player, save, pass, reward.instead, from)
		end
	elseif kind == "coins" then
		coins += reward.coins or 0
	elseif kind == "supply" and reward.item then
		-- what does not fit is paid in coins by SupplyService; with spaSupplies off, all of it at its worth
		local added, paid = SupplyService.give(player, reward.item, count)
		if added > 0 then
			Telemetry.event(player, "supply_earned", added, { reward.item, from })
		end
		if added <= 0 and paid <= 0 then
			coins += reward.worth or 0
		end
	elseif kind == "crate" and reward.crate then
		if PetService.give(player, reward.crate, count) then
			Telemetry.event(player, "crate_earned", count, { from })
		end
	elseif kind == "credit" and reward.tier then
		-- a saved Finish now; with finishNow off, its worth in coins
		for _ = 1, count do
			if BuildService.giveCredit(player, reward.tier) then
				Telemetry.event(player, "finish_credit_earned", reward.tier, { from })
			else
				coins += (reward.worth or 0) // count
			end
		end
	elseif kind == "boost" and reward.seconds then
		-- (noSkipRewards, issue 4736) 2x coins from washes, added to any running; its worth in coins while the check in
		-- card's boost is switched off. Required here to spare a top level local.
		local CheckinService = require(script.Parent:WaitForChild("CheckinService")) :: any
		if not CheckinService.boost(player, reward.seconds) then
			coins += reward.worth or 0
		end
	elseif kind == "pet" and reward.item then
		PetService.givePet(player, reward.item, reward.star or 1)
	elseif CatPassRules.KEPT[kind] then
		pass.items[CatPassRules.itemKey(reward)] = true
		-- (switch passWear) a first outfit, accessory or theme goes on by itself, and the window's lists are sent again
		PassWearService.given(player, pass, reward)
	end
	if coins > 0 then
		save.coins += coins
		Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", from)
	end
	if reward.also then
		passed += give(player, save, pass, reward.also, from)
	end
	return coins + passed
end

local function giveAll(
	player: Player,
	save: SaveSchema.Save,
	pass: CatPassRules.Pass,
	rewards: { CatPassRules.Reward },
	from: string
)
	local coins = 0
	for _, reward in rewards do
		coins += give(player, save, pass, reward, from)
	end
	if coins > 0 then
		WalletService.show(player)
	end
end

local function show(player: Player, pass: CatPassRules.Pass?, season: CatPassRules.Season?)
	if pass == nil or season == nil then
		if player:GetAttribute(CatPassRules.WAITING_ATTRIBUTE) ~= nil then
			player:SetAttribute(CatPassRules.WAITING_ATTRIBUTE, nil)
		end
		NetService.fire(player, CatPassRules.STATE_REMOTE, nil)
		return
	end
	local waiting = #CatPassRules.waiting(pass)
	local shown = if waiting > 0 then waiting else nil
	if player:GetAttribute(CatPassRules.WAITING_ATTRIBUTE) ~= shown then
		player:SetAttribute(CatPassRules.WAITING_ATTRIBUTE, shown)
	end
	NetService.fire(
		player,
		CatPassRules.STATE_REMOTE,
		CatPassRules.state(pass, season, CatPassRules.now(), paidOn(season))
	)
end

-- The save's own pass record, cleaned. (issue 4976) A look its claimed paid levels gave and the save lost is put back
-- first, before a roll clears those levels; nothing goes on by itself, and the window's lists are sent again.
local function open(player: Player, save: SaveSchema.Save): CatPassRules.Pass
	local pass = CatPassRules.clean((save :: any).catPass)
	local data = save :: any
	data.catPass = pass
	if #CatPassRules.giveBack(pass) > 0 then
		PassWearService.refresh(player)
	end
	return pass
end

-- The player's pass at the season running now, or nil with the switch off or between seasons. A season that ended
-- pays what it still owed first.
local function current(
	player: Player,
	save: SaveSchema.Save
): (CatPassRules.Pass?, CatPassRules.Season?)
	if not on() then
		return nil, nil
	end
	local pass = open(player, save)
	local owed = CatPassRules.roll(pass, CatPassRules.now())
	if #owed > 0 then
		giveAll(player, save, pass, owed, "catpass_season_end")
		NetService.notice(player, `CatPass: {#owed} rewards from last season are yours!`)
		Telemetry.event(player, "catpass_season_end", #owed)
	end
	local season = CatPassRules.seasonAt(CatPassRules.now())
	if season == nil or pass.season ~= season.number then
		return nil, nil
	end
	return pass, season
end

local function refresh(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local pass, season = current(player, save)
	show(player, pass, season)
end

local function refreshAll()
	for _, player in Players:GetPlayers() do
		refresh(player)
	end
end

-- Counts `count` of `source` for the player, and says so when a level fills (no card with switch passQuiet).
local function add(player: Player, source: string, count: number)
	local save = DataService.get(player)
	if save == nil or count <= 0 then
		return
	end
	local pass, season = current(player, save)
	if pass == nil or season == nil then
		return
	end
	local before = CatPassRules.level(pass.points)
	local now = os.time()
	local added = CatPassRules.add(
		pass,
		source,
		count,
		SaveSchema.day(save, now),
		QuestRules.week(now),
		LiveFlags.isOn(CatPassRules.FAST_FLAG)
	)
	if added <= 0 then
		return
	end
	local level = CatPassRules.level(pass.points)
	if CatPassRules.announces(before, level, LiveFlags.isOn(CatPassRules.QUIET_FLAG)) then
		NetService.notice(
			player,
			`CatPass level {level}! A reward waits.`,
			"info",
			PawLess.icon("pass")
		)
	end
	if level > before then
		Telemetry.event(player, "catpass_level", level)
	end
	show(player, pass, season)
end

local function onClaim(player: Player, rawTrack: unknown, rawLevel: unknown, ...: unknown)
	if select("#", ...) > 0 or not on() then
		return
	end
	local track = Guard.id(rawTrack)
	local level = Guard.int(rawLevel, 1, CatPassRules.LEVELS)
	local save = DataService.get(player)
	if track == nil or level == nil or save == nil then
		return
	end
	local pass, season = current(player, save)
	if pass == nil or season == nil then
		return
	end
	local reward = CatPassRules.claim(pass, season, track, level)
	if reward == nil then
		return
	end
	-- (passChristmas) the notice names what the level really gives, read before the give changes what is owned
	local shown = settle(save, reward) or reward
	giveAll(
		player,
		save,
		pass,
		{ reward },
		if track == CatPassRules.PAID then "catpass_paid" else "catpass"
	)
	Telemetry.event(player, "catpass_claim", level, { track })
	NetService.notice(player, `{shown.text}!`, "info", shown.icon)
	show(player, pass, season)
end

-- (claimAll, issue 2549) Every reward that waits on the pass (CatPassRules.waiting: lowest level first, free before
-- paid), each claimed with CatPassRules.claim's checks, into `haul`. ClaimAllService sends the one notice in place of
-- one notice for each level.
function CatPassService.claimAll(player: Player, haul: ClaimAllRules.Haul)
	if not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local pass, season = current(player, save)
	if pass == nil or season == nil then
		return
	end
	local coinsPaid = 0
	for _, wait in CatPassRules.waiting(pass) do
		if haul.count >= ClaimAllRules.MAX then
			break
		end
		local reward = CatPassRules.claim(pass, season, wait.track, wait.level)
		if reward then
			local shown = settle(save, reward) or reward
			local coins = give(
				player,
				save,
				pass,
				reward,
				if wait.track == CatPassRules.PAID then "catpass_paid" else "catpass"
			)
			coinsPaid += coins
			Telemetry.event(player, "catpass_claim", wait.level, { wait.track })
			ClaimAllRules.add(haul, coins, if shown.kind == "coins" then nil else shown.text)
		end
	end
	if coinsPaid > 0 then
		WalletService.show(player)
	end
	if haul.count > 0 then
		show(player, pass, season)
	end
end

local function onBuy(player: Player, ...: unknown)
	if select("#", ...) > 0 or not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local pass, season = current(player, save)
	if pass == nil or season == nil or pass.owned or not paidOn(season) then
		return
	end
	PurchaseService.prompt(player, season.product)
end

-- The receipt's grant for `season`'s paid track. The switches are not asked: a purchase Roblox took is always
-- honoured, and always true (issue 1968: a receipt that came after its season used to be refused for ever, so the
-- player was charged and got nothing). CatPassRules.honour says where the paid track goes: its own season, the
-- season running now, or a credit for the next one.
local function grantPaid(season: CatPassRules.Season): PurchaseService.Grant
	return function(player: Player, save: SaveSchema.Save, _receipt: { [string]: any }): boolean
		local pass = open(player, save)
		local now = CatPassRules.now()
		-- before the roll, so a save still in the receipt's season keeps the points it earned there
		local rewards, how = CatPassRules.honour(pass, season, now)
		if #rewards > 0 then
			giveAll(player, save, pass, rewards, "catpass_paid")
		end
		local owed = CatPassRules.roll(pass, now)
		if #owed > 0 then
			giveAll(player, save, pass, owed, "catpass_season_end")
		end
		Telemetry.event(player, "catpass_paid", #rewards, { how })
		if how ~= "season" then
			warn(`CatPassService: a season {season.number} receipt was honoured as "{how}"`)
		end
		if #rewards > 0 then
			NetService.notice(
				player,
				`CatPass: {#rewards} more rewards are yours!`,
				"info",
				PawLess.icon("pass")
			)
		elseif pass.credit then
			NetService.notice(
				player,
				"Your CatPass is saved for the next season",
				"info",
				PawLess.icon("pass")
			)
		end
		local current = CatPassRules.seasonAt(now)
		if current then
			show(player, pass, current)
		end
		return true
	end
end

function CatPassService.Init(_services: { [string]: any })
	-- in Init, so every grant is in before PurchaseService.Start takes receipts
	for _, season in CatPassRules.SEASONS do
		PurchaseService.register(season.product, grantPaid(season))
	end
end

function CatPassService.Start()
	NetService.on(CatPassRules.CLAIM_REMOTE, { perSecond = 4, burst = 8 }, onClaim)
	NetService.on(CatPassRules.BUY_REMOTE, { perSecond = 1, burst = 2 }, onBuy)
	QuestService.done:Connect(function(player: Player, daily: number, weekly: number)
		add(player, "daily", daily)
		add(player, "weekly", weekly)
	end)
	GuideService.paid:Connect(function(player: Player)
		add(player, "goal", 1)
	end)
	-- (switch achievements, issue 2184) a tier claimed; required here to spare a top level local
	local AchievementService = require(script.Parent:WaitForChild("AchievementService")) :: any
	AchievementService.claimed:Connect(function(player: Player)
		add(player, "achieve", 1)
	end)
	SpaService.washed:Connect(function(player: Player)
		add(player, "wash", 1)
	end)
	DataService.onLoaded:Connect(function(player: Player)
		refresh(player)
	end)
	for _, flag in
		{
			CatPassRules.FLAG,
			CatPassRules.PAID_FLAG,
			CatPassRules.XMAS_FLAG,
			CatPassRules.NO_SKIP_FLAG,
			ChristmasRules.GONE_FLAG,
			ChristmasRules.CRATE_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshAll)
	end
	-- (issue 5028) a new server reads the prices from Roblox a moment after its first players are in: the pass they got
	-- then says nothing is on sale, so it is sent again when a season's price comes
	for _, season in CatPassRules.SEASONS do
		ReplicatedStorage:GetAttributeChangedSignal(Products.PRICE_PREFIX .. season.product)
			:Connect(function()
				if on() then
					refreshAll()
				end
			end)
	end
	-- (passChristmas, issue 2283) the Christmas Pass look changes in the same moment as the snow, the booth and the
	-- town: BellService sets this attribute when the event starts and ends, so the pass need not wait for its loop
	Workspace:GetAttributeChangedSignal(ChristmasRules.ON_ATTRIBUTE):Connect(function()
		if on() then
			refreshAll()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			if on() then
				refreshAll()
			end
		end
	end)
end

return CatPassService
