--!strict
-- GiftService: the gift stand and its free pet (GiftRules, issue 521). With the switch on, every plot holds Model-Agent's
-- stand (CleanACat_Prop_GiftStand) at its GiftStand spot, with Starcoat sitting on its PetSeat until the plot's owner
-- has the pet. The stand stays unlit until GiftRules.LIGHT_AT of the owner's play (7:00), then its Glow and Lamp turn on
-- (the stand's attribute Lit, for the effects) and the Player attribute GiftLit lets the card open from it.
--
-- The card's three steps (Design's card; GiftController sends these):
--   RequestGiftFavourite(true)   the player's own favourite prompt said yes: saved (save.giftFavourite), GiftFavourite
--                                on the player. The device tells it; the server trusts that for one free pet.
--   RequestGiftCheck()           the server asks Roblox whether the player is in the group: GiftGroup on the player.
--   RequestGiftClaim()           both checked (the group asked again here): Starcoat goes into the save once
--                                (save.giftClaimed), the save is written, then GiftClaimed and the notice.
-- The like is asked on the card and never checked or needed: a game cannot read it.
-- Behind the LiveFlags switch giftStand, with pets on too.
-- (issue 2318) The town's own gift stand (switch townGift) is gone: the gift is claimed from the Gift card in the menu.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local FreeRewardRules = require(Shared:WaitForChild("FreeRewardRules"))
local GiftFlowRules = require(Shared:WaitForChild("GiftFlowRules"))
local GiftRules = require(Shared:WaitForChild("GiftRules"))
local GroupAskRules = require(Shared:WaitForChild("GroupAskRules"))
local GroupCratesRules = require(Shared:WaitForChild("GroupCratesRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))

local CheckinService = require(script.Parent:WaitForChild("CheckinService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local CHECK_SECONDS = 5 -- how often the stands are looked at again (the 7:00 light, a plot changing hands)
local SAVE_WAIT = 10 -- seconds a claim waits for the save holding the pet to be written
local SEAT_PET = "GiftPet" -- Starcoat's copy on the stand's PetSeat
local TEST_GROUP_ATTRIBUTE = "TestInGroup" -- Studio only: the group check's answer for QA (see inGroup)

local GiftService = {}

local claiming: { [Player]: boolean } = {}
local verifiedAt: { [Player]: number } = {} -- (groupVerify) os.clock() of the last answered Verify tap
local promptedAt: { [Player]: number } = {} -- (joinPromptCheck) os.clock() of the last answered after-prompt tap

local function on(): boolean
	return LiveFlags.isOn(GiftRules.FLAG) and LiveFlags.isOn(CrateRules.FLAG)
end

-- (switch giftFlow, issue 919) The save's gift stage, or nil with the switch off.
local function stageOf(save: any): number?
	if save == nil or not LiveFlags.isOn(GiftFlowRules.FLAG) then
		return nil
	end
	-- (groupVerify) the board stays while the verified join's coins are unpaid, so its Verify can still pay them
	local coinsOwed = LiveFlags.isOn(GiftRules.VERIFY_FLAG) and save.freeRewards.like ~= true
	return GiftFlowRules.stage(save.giftClaimed == true, save.freeRewards.play == true, coinsOwed)
end

local function setAttribute(player: Player, name: string, value: boolean)
	local shown = if value then true else nil
	if player:GetAttribute(name) ~= shown then
		player:SetAttribute(name, shown)
	end
end

local function asset(name: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(name) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function anchor(model: Instance)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			(part :: BasePart).Anchored = true
		end
	end
end

local function propsOf(slot: number): Instance?
	local plot = SpaLayout.plotModel(slot)
	return if plot then plot:FindFirstChild(SpaLayout.PROPS_FOLDER) else nil
end

local function ownerOf(slot: number): Player?
	for _, player in Players:GetPlayers() do
		if SpaLayout.slotOf(player) == slot then
			return player
		end
	end
	return nil
end

-- Lights or darkens the stand's Glow and Lamp (every light, particle and beam under them).
local function light(stand: Model, lit: boolean)
	if stand:GetAttribute("Lit") == lit then
		return
	end
	stand:SetAttribute("Lit", lit)
	for _, name in { "Glow", "Lamp" } do
		local piece = stand:FindFirstChild(name, true)
		if piece == nil then
			continue
		end
		for _, child in piece:GetDescendants() do
			if child:IsA("Light") or child:IsA("ParticleEmitter") or child:IsA("Beam") then
				(child :: any).Enabled = lit
			end
		end
	end
end

-- Starcoat on the PetSeat while `show`.
local function seatPet(stand: Model, show: boolean)
	local current = stand:FindFirstChild(SEAT_PET)
	if not show then
		if current then
			current:Destroy()
		end
		return
	end
	if current then
		return
	end
	local seat = stand:FindFirstChild("PetSeat", true)
	local base = asset(`CleanACat_Pet_{GiftRules.PET}`)
	-- PetSeat is an Attachment on Model-Agent's stand (a part's top also works)
	local top: CFrame? = if seat and seat:IsA("Attachment")
		then (seat :: Attachment).WorldCFrame
		elseif seat and seat:IsA("BasePart") then (seat :: BasePart).CFrame * CFrame.new(
			0,
			(seat :: BasePart).Size.Y / 2,
			0
		)
		else nil
	if base == nil or top == nil then
		return
	end
	local pet = base:Clone()
	pet.Name = SEAT_PET
	for _, piece in pet:GetDescendants() do
		local level = piece:GetAttribute("StarLevel")
		local aboveStar = piece:IsA("Model") and type(level) == "number" and level > 1
		if aboveStar or piece:IsA("Script") or piece:IsA("LocalScript") then
			piece:Destroy()
		end
	end
	-- on the stand the pet takes the stand's CatScale (Model-Agent: PetScale is for the one that follows the player)
	local standScale = stand:GetAttribute("CatScale")
	local petScale = pet:GetAttribute("PetScale")
	local scale = if type(standScale) == "number" and standScale > 0
		then standScale
		elseif type(petScale) == "number" and petScale > 0 then petScale
		else 0.7
	pet:ScaleTo(scale)
	pet:PivotTo(top :: CFrame)
	anchor(pet)
	pet.Parent = stand
end

-- Every plot's stand, as it should be now: there with the switch on, lit for an owner past 7:00, the pet on it until
-- the owner has it.
local function drawStands()
	local placed = ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) == true
	local folder = game:GetService("Workspace"):FindFirstChild(SpaLayout.PLOTS_FOLDER)
	if folder == nil then
		return
	end
	for _, plot in folder:GetChildren() do
		local slot = plot:GetAttribute("Slot")
		if type(slot) ~= "number" then
			continue
		end
		local props = propsOf(slot)
		if props == nil then
			continue
		end
		local found = props:FindFirstChild(GiftRules.STAND_NAME)
		if not (on() and placed) or LiveFlags.isOn(GiftRules.GONE_FLAG) then
			if found then
				found:Destroy()
			end
			continue
		end
		local stand: Model? = if found and found:IsA("Model") then found :: Model else nil
		local holder = ownerOf(slot)
		local finished = if holder then stageOf(DataService.get(holder)) else nil
		if stand == nil and finished and not GiftFlowRules.standStays(finished) then
			continue
		end
		if stand == nil then
			local base = asset(GiftRules.STAND_ASSET)
			if base == nil then
				continue
			end
			local made = base:Clone() :: Model
			made.Name = GiftRules.STAND_NAME
			made:PivotTo(SpaLayout.slotSpot(GiftRules.STAND_SPOT, slot))
			anchor(made)
			made:SetAttribute("Lit", true)
			light(made, false) -- every light under Glow and Lamp off until the owner's 7:00
			made.Parent = props
			stand = made
		end
		local owner = ownerOf(slot)
		local save = if owner then DataService.get(owner) else nil
		-- (giftFlow) both gifts claimed: the stand leaves this spa for good, after a moment for the puff
		local stage = stageOf(save)
		if stage and not GiftFlowRules.standStays(stage) then
			local leaving = stand :: Model
			if leaving:GetAttribute(GiftFlowRules.LEAVING_ATTRIBUTE) ~= true then
				leaving:SetAttribute(GiftFlowRules.LEAVING_ATTRIBUTE, true)
				task.delay(GiftFlowRules.LEAVE_SECONDS, function()
					if leaving.Parent then
						leaving:Destroy()
					end
				end)
			end
			continue
		end
		light(stand :: Model, owner ~= nil and owner:GetAttribute(GiftRules.LIT_ATTRIBUTE) == true)
		-- (giftCrate) Starcoat is no longer the gift, only a chance in the crate: he leaves the stand
		seatPet(
			stand :: Model,
			(save == nil or not save.giftClaimed) and not LiveFlags.isOn(CrateRules.GIFT_FLAG)
		)
	end
end

local function show(player: Player)
	local save = DataService.get(player)
	local active = on() and save ~= nil
	local played = Telemetry.played(player) or (if save then save.playSeconds else 0)
	local lit = GiftRules.lit(played)
		or save ~= nil
			and GroupAskRules.lights(LiveFlags.isOn, StarterRules.twentyStarted(save)) -- (packAfterGift)
	setAttribute(player, GiftRules.LIT_ATTRIBUTE, active and lit)
	setAttribute(
		player,
		GiftRules.FAVOURITE_ATTRIBUTE,
		active and save ~= nil and save.giftFavourite
	)
	setAttribute(player, GiftRules.CLAIMED_ATTRIBUTE, active and save ~= nil and save.giftClaimed)
	local stage = if active then stageOf(save) else nil
	if player:GetAttribute(GiftFlowRules.STAGE_ATTRIBUTE) ~= stage then
		player:SetAttribute(GiftFlowRules.STAGE_ATTRIBUTE, stage)
	end
	if not active then
		setAttribute(player, GiftRules.GROUP_ATTRIBUTE, false)
	end
end

-- Asks Roblox whether `player` is in the game's group; false when the check fails. Yields.
-- In Studio only, the Player attribute TEST_GROUP_ATTRIBUTE (true or false, set from the server's command bar)
-- stands in for the answer, so QA can test both sides without joining or leaving the group (Sync-Agent on #1111).
-- Only the server can set a Player attribute that the server sees, and the check never runs in a live game.
local function inGroup(player: Player): boolean
	if RunService:IsStudio() then
		local forced = player:GetAttribute(TEST_GROUP_ATTRIBUTE)
		if type(forced) == "boolean" then
			return forced
		end
	end
	local ok, result = pcall(function()
		return player:IsInGroupAsync(GiftRules.GROUP_ID)
	end)
	return ok and result == true
end

-- (joinPromptCheck) inGroup, then, when that says no, the player's group list read afresh from Roblox: a join made
-- moments ago in the prompt may not be in the first answer yet. Yields.
local function inGroupFresh(player: Player): boolean
	if inGroup(player) then
		return true
	end
	if RunService:IsStudio() and type(player:GetAttribute(TEST_GROUP_ATTRIBUTE)) == "boolean" then
		return false
	end
	local ok, groups = pcall(function()
		return GroupService:GetGroupsAsync(player.UserId)
	end)
	if not ok or type(groups) ~= "table" then
		return false
	end
	for _, group in groups do
		if type(group) == "table" and group.Id == GiftRules.GROUP_ID then
			return true
		end
	end
	return false
end

local function check(player: Player)
	if not on() then
		return
	end
	local member = inGroup(player)
	if player.Parent == Players then
		setAttribute(player, GiftRules.GROUP_ATTRIBUTE, member)
		setAttribute(player, GiftRules.LOOKED_ATTRIBUTE, true) -- (groupGift) GroupAskService waits for it
	end
end

local function onFavourite(player: Player, raw: unknown)
	if not on() or raw ~= true then
		return
	end
	local save = DataService.get(player)
	if save == nil or save.giftFavourite then
		return
	end
	save.giftFavourite = true
	Telemetry.event(player, "gift_step", 1, { "favourite" })
	show(player)
end

-- Gives a player the server found in the group what is left of the join's gift, each part once per save. The caller
-- holds claiming[player]; this lets go of it.
local function payJoin(player: Player, save: SaveSchema.Save)
	local grant = GiftRules.verifyGrant(true, save.giftClaimed, save.freeRewards.like)
	local crate = LiveFlags.isOn(CrateRules.GIFT_FLAG)
	local crates = GroupCratesRules.count(LiveFlags.isOn)
	local given = false
	if grant.pet then
		given = if crate
			then GiftRules.giveCrate(save :: any, CrateRules.GIFT_KIND, crates)
			else GiftRules.give(save :: any, CrateRules.PLAYER_SLOT) ~= nil
		if given then
			GroupCratesRules.mark(save, crates)
			Telemetry.event(player, "gift_claimed", 1, { if crate then "crate" else "pet" })
		end
	end
	if grant.coins then
		save.freeRewards.like = true
		save.coins += FreeRewardRules.LIKE_COINS
		WalletService.show(player)
		Telemetry.economy(
			player,
			"coins",
			"source",
			FreeRewardRules.LIKE_COINS,
			save.coins,
			"Gameplay",
			"group_verify"
		)
		player:SetAttribute(FreeRewardRules.LIKE_CLAIMED_ATTRIBUTE, true)
	end
	-- (groupAsk, issue 4507) 15 minutes of double wash coins come with the gift, so once a save as it does
	local asking = GroupAskRules.on(LiveFlags.isOn)
	-- (groupGift, issue 4748) 10 minutes with the FREE gift
	local seconds = GroupAskRules.boostSeconds(LiveFlags.isOn)
	local boost = given
		and GroupAskRules.boosts(LiveFlags.isOn)
		and CheckinService.boost(player, seconds)
	if asking then
		save.asks[GroupAskRules.WAIT_KEY] = nil
		if given then
			Telemetry.tabOnce(
				player,
				GroupAskRules.FLAG,
				GroupAskRules.FUNNEL,
				GroupAskRules.STEPS,
				3
			)
		end
	end
	if given then
		PetService.show(player)
		DataService.saveAndConfirm(player, function(saved: { [string]: any }): boolean
			return saved.giftClaimed == true
		end, SAVE_WAIT)
	end
	claiming[player] = nil
	if player.Parent ~= Players then
		return
	end
	show(player)
	if given then
		drawStands()
	end
	local gift = if crate then GroupCratesRules.words(crates) else GiftRules.PET
	if asking and (given or grant.coins) then
		NetService.notice(
			player,
			GroupAskRules.paidText(
				if given then gift else nil,
				if grant.coins then FreeRewardRules.LIKE_COINS else 0,
				boost,
				seconds
			)
		)
		return
	end
	NetService.notice(
		player,
		if given and grant.coins
			then `+{FreeRewardRules.LIKE_COINS} coins and {gift}! Thank you for joining us`
			elseif given then if crates > 1
				then `You got {gift}! Thank you for joining us`
				else `{if crate then "A gift crate" else GiftRules.PET} is yours! Thank you for joining us`
			elseif grant.coins then `+{FreeRewardRules.LIKE_COINS} coins! Thank you for joining us`
			else "You're in the group. Thank you for joining us!"
	)
end

local function onClaim(player: Player)
	if not on() or claiming[player] then
		return
	end
	local save = DataService.get(player)
	if save == nil or player:GetAttribute(GiftRules.LIT_ATTRIBUTE) ~= true then
		return
	end
	claiming[player] = true
	local member = inGroup(player) -- asked again: the card's tick may be old
	if player.Parent ~= Players then
		claiming[player] = nil
		return
	end
	setAttribute(player, GiftRules.GROUP_ATTRIBUTE, member)
	local state: GiftRules.State =
		{ favourite = save.giftFavourite, group = member, claimed = save.giftClaimed }
	if not GiftRules.canClaim(state, LiveFlags.isOn) then
		claiming[player] = nil
		if not save.giftClaimed then
			NetService.notice(
				player,
				if not member
					then "Join the group to get Starcoat"
					else PlainWordsRules.wordsNow("Favourite the game to get Starcoat"),
				"warning"
			)
		end
		return
	end
	if GroupAskRules.on(LiveFlags.isOn) then
		payJoin(player, save) -- (groupAsk) the same gift whichever way it is claimed, the boost with it
		return
	end
	-- (switch giftCrate, issue 859) a gift crate to open, with its chances shown, instead of Starcoat straight away
	local crate = LiveFlags.isOn(CrateRules.GIFT_FLAG)
	local crates = GroupCratesRules.count(LiveFlags.isOn)
	local given = if crate
		then GiftRules.giveCrate(save :: any, CrateRules.GIFT_KIND, crates)
		else GiftRules.give(save :: any, CrateRules.PLAYER_SLOT) ~= nil
	if not given then
		claiming[player] = nil
		return
	end
	GroupCratesRules.mark(save, crates)
	Telemetry.event(player, "gift_claimed", 1, { if crate then "crate" else "pet" })
	-- (giftFlow) Claim all: the like row's coins come in the same tap, once, if they were not taken before
	local flow = LiveFlags.isOn(GiftFlowRules.FLAG)
	local likeCoins = flow and not save.freeRewards.like
	if likeCoins then
		save.freeRewards.like = true
		save.coins += FreeRewardRules.LIKE_COINS
		WalletService.show(player)
		Telemetry.economy(
			player,
			"coins",
			"source",
			FreeRewardRules.LIKE_COINS,
			save.coins,
			"Gameplay",
			"free_like"
		)
		player:SetAttribute(FreeRewardRules.LIKE_CLAIMED_ATTRIBUTE, true)
	end
	PetService.show(player)
	-- the pet is the player's from now on; the card hears it once the save holding it is written (or after SAVE_WAIT,
	-- when the next save carries it)
	DataService.saveAndConfirm(player, function(saved: { [string]: any }): boolean
		return saved.giftClaimed == true
	end, SAVE_WAIT)
	claiming[player] = nil
	if player.Parent ~= Players then
		return
	end
	show(player)
	drawStands()
	local gift = if crate then GroupCratesRules.words(crates) else "Starcoat"
	NetService.notice(
		player,
		if likeCoins
			then `+{FreeRewardRules.LIKE_COINS} coins and {gift}! Thank you for joining us`
			elseif crates > 1 then `You got {gift}! Thank you for joining us`
			elseif crate then "Your gift crate is here! Thank you for joining us"
			else "Starcoat is yours! Thank you for joining us"
	)
end

-- (groupAsk, issue 4507) Roblox's join prompt said joined and the server does not see it yet: it looks again at
-- GroupAskRules.LOOKS and pays the moment it does. The save remembers, so the next join looks too.
local looking: { [Player]: boolean } = {}
local function lookAgain(player: Player, save: SaveSchema.Save)
	save.asks[GroupAskRules.WAIT_KEY] = true
	if looking[player] then
		return
	end
	looking[player] = true
	task.spawn(function()
		local waited = 0
		for _, at in GroupAskRules.LOOKS do
			task.wait(at - waited)
			waited = at
			if player.Parent ~= Players or save.giftClaimed then
				break
			end
			if claiming[player] then
				continue
			end
			claiming[player] = true
			local member = inGroupFresh(player)
			if player.Parent ~= Players or not member then
				claiming[player] = nil
				continue
			end
			setAttribute(player, GiftRules.GROUP_ATTRIBUTE, true)
			player:SetAttribute(GiftRules.VERIFY_ATTRIBUTE, "joined")
			payJoin(player, save)
			break
		end
		looking[player] = nil
	end)
end

-- (groupAsk) A join promised its gift on an earlier visit: paid now if the server sees it, else the tile comes back.
local function payPromised(player: Player, save: SaveSchema.Save)
	if not GroupAskRules.on(LiveFlags.isOn) or save.asks[GroupAskRules.WAIT_KEY] ~= true then
		return
	end
	if player:GetAttribute(GiftRules.GROUP_ATTRIBUTE) ~= true then
		save.asks[GroupAskRules.WAIT_KEY] = nil
	elseif player.Parent == Players and not claiming[player] then
		claiming[player] = true
		payJoin(player, save)
	end
end

-- (groupCrates, issue 4511) A save that took the join's one crate before gets the other two, once.
local function topUp(player: Player, save: SaveSchema.Save)
	local more = if on() then GroupCratesRules.topUp(save, LiveFlags.isOn) else 0
	if more > 0 then
		PetService.show(player)
		NetService.notice(player, GroupCratesRules.topUpText(more))
	end
end

-- (groupVerify, issue 1111) The board's Verify: the server asks Roblox about the group on each answered tap and, on a
-- join, gives what is left of the stand's gift and the 150 coins, each once per save. Nothing else is asked for.
-- (joinPromptCheck, issue 2602) `raw` true: sent by the device after Roblox's join prompt closed. Anything else is a
-- plain tap. The after-prompt tap has its own short wait instead of VERIFY_COOLDOWN and reads the group afresh.
local function onVerify(player: Player, raw: unknown)
	if not (on() and LiveFlags.isOn(GiftRules.VERIFY_FLAG)) or claiming[player] then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local saidJoined = raw == GroupAskRules.JOINED and GroupAskRules.on(LiveFlags.isOn)
	local afterPrompt = (raw == true or saidJoined) and LiveFlags.isOn(GiftRules.JOIN_PROMPT_FLAG)
	local now = os.clock()
	if afterPrompt then
		if not GiftRules.promptVerifyReady(promptedAt[player], now) then
			player:SetAttribute(GiftRules.VERIFY_ATTRIBUTE, "wait")
			return
		end
		promptedAt[player] = now
	elseif not GiftRules.verifyReady(verifiedAt[player], now) then
		player:SetAttribute(GiftRules.VERIFY_ATTRIBUTE, "wait")
		return
	end
	verifiedAt[player] = now
	claiming[player] = true
	local member = if afterPrompt then inGroupFresh(player) else inGroup(player)
	if player.Parent ~= Players then
		claiming[player] = nil
		return
	end
	setAttribute(player, GiftRules.GROUP_ATTRIBUTE, member)
	local late = not member and saidJoined and not save.giftClaimed
	player:SetAttribute(
		GiftRules.VERIFY_ATTRIBUTE,
		if member then "joined" elseif late then "wait" else "notYet"
	)
	Telemetry.event(
		player,
		"gift_step",
		1,
		{ if member then "verify_joined" else "verify_not_yet" }
	)
	if not member then
		claiming[player] = nil
		if late then
			lookAgain(player, save)
			NetService.notice(player, GroupAskRules.THANKS)
			return
		end
		-- (groupAsk, issue 4562) the free pet card and the tile have no Check button to name
		local text = if GroupAskRules.on(LiveFlags.isOn)
			then GroupAskRules.NOT_YET
			else PlainWordsRules.now(GiftRules.NOT_YET_TEXT)
		NetService.notice(player, text, "warning")
		return
	end
	payJoin(player, save)
end

function GiftService.Init(_services: { [string]: any }) end

function GiftService.Start()
	NetService.on("RequestGiftFavourite", { perSecond = 1, burst = 2 }, onFavourite)
	NetService.on("RequestGiftCheck", { perSecond = 0.5, burst = 2 }, check)
	NetService.on("RequestGiftClaim", { perSecond = 0.5, burst = 2 }, onClaim)
	NetService.on(GiftRules.VERIFY_REMOTE, { perSecond = 0.5, burst = 2 }, onVerify)
	DataService.onLoaded:Connect(function(player: Player, save: SaveSchema.Save)
		show(player)
		topUp(player, save)
		task.spawn(function()
			check(player)
			payPromised(player, save)
		end)
		drawStands()
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		claiming[player] = nil
		verifiedAt[player] = nil
		promptedAt[player] = nil
		looking[player] = nil
		task.defer(drawStands)
	end)
	for _, flag in
		{
			GiftRules.FLAG,
			CrateRules.FLAG,
			CrateRules.GIFT_FLAG,
			GiftFlowRules.FLAG,
			GiftRules.VERIFY_FLAG,
			GiftRules.GONE_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					show(player)
					task.spawn(check, player)
				end
				drawStands()
			end)
	end
	SpaLayout.changed(drawStands)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.RING_ATTRIBUTE):Connect(drawStands)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for _, player in Players:GetPlayers() do
				show(player)
			end
			drawStands()
		end
	end)
end

return GiftService
