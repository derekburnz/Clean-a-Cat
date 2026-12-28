--!strict
-- StarterService: the starter pack (StarterRules, issue 519). On each join it counts the visit (save.visits) and, with
-- the switch on, stamps the pack's end once (SaveSchema.stampStarter: 72 hours from first join, or from this join for
-- a save from before the pack). While the pack is offered, the Player attribute StarterEndsAt holds its end on the
-- server's clock for Design's button and window; it goes away at zero, once the player owns any of the three passes,
-- or once it is bought. The button's tap asks RequestStarter and Roblox's purchase prompt opens; nothing opens by
-- itself. PurchaseService grants the product: the three passes go into the save (save.passes) before Roblox hears it
-- went through, and a purchase confirmed just before zero is still honoured after it.
-- (switch starterAfterReset, issue 2780) After "Reset my game" the offer's clock starts again; an owner is never sold
-- the pack twice, and only on dev or in Studio does a reset owner still see the offer (StarterRules.preview).
-- Behind the LiveFlags switch starterPack, with passes on too.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuilderGoneRules = require(Shared:WaitForChild("BuilderGoneRules"))
local CalmRules = require(Shared:WaitForChild("CalmRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LoadingScreenRules = require(Shared:WaitForChild("LoadingScreenRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local Products = require(Shared:WaitForChild("Products"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local GroupAskService = require(script.Parent:WaitForChild("GroupAskService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassService = require(script.Parent:WaitForChild("PassService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local PurchaseService = require(script.Parent:WaitForChild("PurchaseService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WorkerService = require(script.Parent:WaitForChild("WorkerService"))

local CHECK_SECONDS = 15 -- how often the offer is looked at again (the tutorial's end, the clock's zero)
local EXPIRED_ASK = "starterExpired" -- save.asks key: pack_expired was logged
local SHOWN_ASK = "starterShown" -- save.asks key: pack_offer_shown was logged (the button's first show)

local StarterService = {}

-- (switch starterAlways, issue 1258, dev only) Derek, 2026-11-29: "don't put a time limit from player start on dev so
-- that we can make sure its there so I can see how it looks / test". On the dev experience alone, with the switch on,
-- the pack shows from the first second of play and never runs out: an ended clock starts a fresh 72 hours for the
-- server's life. Owning the pack's passes still takes it away. Live never reads it (the game id check).
local ALWAYS_FLAG = "starterAlways"
local freshEnds: { [Player]: number } = {}

local function always(): boolean
	return game.GameId == Products.DEV_GAME_ID and LiveFlags.isOn(ALWAYS_FLAG)
end

-- The offer's end as used: the save's, or on dev with starterAlways a fresh one when the save's has passed.
local function endsOf(player: Player, save: SaveSchema.Save): number
	if not always() or save.starterEndsAt > os.time() then
		return save.starterEndsAt
	end
	local fresh = freshEnds[player]
	if fresh == nil or fresh <= os.time() then
		fresh = os.time() + SaveSchema.STARTER_SECONDS
		freshEnds[player] = fresh
	end
	return fresh
end

local function on(): boolean
	return LiveFlags.isOn(StarterRules.FLAG) and LiveFlags.isOn(Passes.FLAG)
end

-- Whether the player owns this pass now (Roblox's word this session, or the save).
local function ownsPass(player: Player, save: SaveSchema.Save, key: string): boolean
	return PassService.owns(player, key) or save.passes[key] == true
end

-- (starterAfterReset) Ownership set aside for showing the offer to a reset save on dev or in Studio only.
local function preview(save: SaveSchema.Save): boolean
	return StarterRules.preview(
		LiveFlags.isOn(StarterRules.RESET_FLAG),
		save.asks[StarterRules.RESET_ASK] == true,
		RunService:IsStudio() or game.GameId == Products.DEV_GAME_ID
	)
end

local function offered(player: Player, save: SaveSchema.Save): boolean
	-- (switch calmStart, issue 1604) no offer until the first session has settled: the tutorial's time is up and the
	-- first cat is washed. starterAlways (dev) no longer skips it, so a new save on dev waits as one on live does.
	if
		LiveFlags.isOn(CalmRules.FLAG)
		and not CalmRules.settled(
			Telemetry.played(player) or save.playSeconds,
			SudsRules.cleanStage(save.suds) >= SudsRules.DONE or save.stars > 0
		)
	then
		return false
	end
	return StarterRules.offered(
		endsOf(player, save),
		os.time(),
		if always() then math.huge else Telemetry.played(player) or save.playSeconds,
		function(key: string): boolean
			return not preview(save) and ownsPass(player, save, key)
		end,
		StarterRules.contents(LiveFlags.isOn)
	)
end

local function show(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local open = on() and offered(player, save)
	local ends = if open then endsOf(player, save) else nil
	-- (issue 4562) not while the group tile has its spot
	local away = GroupAskService.due(player)
	if open and not away and save.asks[SHOWN_ASK] ~= true then
		save.asks[SHOWN_ASK] = true
		Telemetry.event(player, "pack_offer_shown", 1) -- the button's first show, once per save (Review-QA on #615)
	end
	if player:GetAttribute(StarterRules.ENDS_ATTRIBUTE) ~= ends then
		player:SetAttribute(StarterRules.ENDS_ATTRIBUTE, ends)
	end
	local opened = if on() and save.starterOpened then true else nil
	if player:GetAttribute(StarterRules.OPENED_ATTRIBUTE) ~= opened then
		player:SetAttribute(StarterRules.OPENED_ATTRIBUTE, opened)
	end
	if player:GetAttribute(StarterRules.VISITS_ATTRIBUTE) ~= save.visits then
		player:SetAttribute(StarterRules.VISITS_ATTRIBUTE, save.visits)
	end
	-- the clock reached zero with the pack never bought: logged once for the save
	if
		on()
		and save.starterEndsAt > 0
		and os.time() >= save.starterEndsAt
		and save.asks[EXPIRED_ASK] ~= true
	then
		save.asks[EXPIRED_ASK] = true
		if not StarterRules.boughtBefore(save.passes, LiveFlags.isOn) then
			Telemetry.event(player, "pack_expired", 1)
		end
	end
end

-- Starts the 72 hours once, the first join with the switch on.
local function stamp(_player: Player, save: SaveSchema.Save)
	if not on() or save.starterEndsAt ~= 0 then
		return
	end
	SaveSchema.stampStarter(save, os.time())
end

local function onRequest(player: Player)
	if not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil or not offered(player, save) then
		return
	end
	-- never a second sale: a part owned (a reset keeps the passes) opens no prompt, whatever the offer shows
	local function owns(key: string): boolean
		return ownsPass(player, save, key)
	end
	if StarterRules.ownsAny(owns, StarterRules.contents(LiveFlags.isOn)) then
		NetService.notice(player, StarterRules.OWNED_TEXT)
		return
	end
	PurchaseService.prompt(player, StarterRules.PRODUCT)
end

local function onOpened(player: Player)
	if not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil or save.starterOpened then
		return
	end
	save.starterOpened = true
	Telemetry.event(player, "shop_opened", 1, { "pack_button" })
	show(player)
end

-- (starterPet) The pack's golden pet into the save, once; true when it was given now. No yield.
local function givePet(save: SaveSchema.Save): boolean
	if not LiveFlags.isOn(StarterRules.PET_FLAG) then
		return false
	end
	return StarterRules.givePet(save :: any, CrateRules.PLAYER_SLOT) ~= nil
end

-- (starterPet) A save that bought the pack before the switch: its pet, once, with a thank you.
local function catchUp(player: Player, save: SaveSchema.Save)
	if save.starterPet or not StarterRules.boughtBefore(save.passes, LiveFlags.isOn) then
		return
	end
	if givePet(save) then
		PetService.show(player)
		NetService.notice(
			player,
			`Thanks for getting the starter pack: {StarterRules.PET} is yours too!`
		)
	end
end

-- The pack's grant: all three passes into the save (no yield, nothing to check first: a repeat receipt never gets
-- here). The passes count from the next frame, once PassService hears of them. (starterBuilder) The three are the
-- pack's contents at the moment of the grant.
local function grant(player: Player, save: SaveSchema.Save, _receipt: { [string]: any }): boolean
	local contents = StarterRules.contents(LiveFlags.isOn)
	local fresh: { [string]: boolean } = {}
	for _, key in contents do
		fresh[key] = not PassService.owns(player, key)
		save.passes[key] = true
	end
	local pet = givePet(save)
	Telemetry.event(
		player,
		"pack_bought",
		StarterRules.hoursIn(save.starterEndsAt, os.time(), SaveSchema.STARTER_SECONDS)
	)
	task.defer(function()
		WorkerService.quietly(function() -- (builderGone) the pack's own line names the Extra Worker
			for _, key in contents do
				PassService.grant(player, key, fresh[key]) -- new ones fire PassService.changed (the pet slot follows)
			end
		end)
		show(player)
		if pet then
			PetService.show(player)
		end
		NetService.notice(
			player,
			`Starter pack: {StarterRules.listText(contents, if pet then StarterRules.PET else nil)} are yours!`
		)
	end)
	return true
end

function StarterService.Init(_services: { [string]: any })
	PurchaseService.register(StarterRules.PRODUCT, grant)
end

function StarterService.Start()
	NetService.on("RequestStarter", { perSecond = 1, burst = 2 }, onRequest)
	NetService.on("RequestStarterOpened", { perSecond = 1, burst = 2 }, onOpened)
	Players.PlayerRemoving:Connect(function(player: Player)
		freshEnds[player] = nil
	end)
	DataService.onLoaded:Connect(function(player: Player, save)
		save.visits += 1
		-- (saveCreep, issue 3718) Visits is the client's "save is in" signal for the loading screen: set it before
		-- any other join work, so nothing slow or failing below can hold the screen
		if LiveFlags.isOn(LoadingScreenRules.CREEP_FLAG) then
			player:SetAttribute(StarterRules.VISITS_ATTRIBUTE, save.visits)
		end
		stamp(player, save)
		show(player)
		catchUp(player, save)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. StarterRules.PET_FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				local save = DataService.get(player)
				if save then
					catchUp(player, save)
				end
			end
		end)
	-- a pass bought on its own takes the pack away at once
	PassService.changed:Connect(function(player: Player)
		show(player)
	end)
	for _, flag in
		{
			StarterRules.FLAG,
			Passes.FLAG,
			StarterRules.BUILDER_FLAG,
			StarterRules.RESET_FLAG,
			BuilderGoneRules.FLAG,
			BuilderGoneRules.NEEDS,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					local save = DataService.get(player)
					if save then
						stamp(player, save)
						show(player)
					end
				end
			end)
	end
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for _, player in Players:GetPlayers() do
				show(player)
			end
		end
	end)
end

return StarterService
