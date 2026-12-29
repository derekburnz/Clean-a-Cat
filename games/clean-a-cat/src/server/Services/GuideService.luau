--!strict
-- GuideService: the guide quest (GuideRules, issue 1581). One step at a time through the game: the save keeps where
-- the player is (save.guide), each hand wash (SpaService.washed) and helper wash (WorkerService.washed) counts for a
-- counting step, and a state step ("Hire Jo") is looked at after every wash and every CHECK_SECONDS, read from the
-- save itself, so no other service has to tell this one. A step done pays its coins at once with a notice, and the
-- next starts. The current step goes to the client as two Player attributes (GuideRules.AT_ATTRIBUTE and
-- COUNT_ATTRIBUTE) for Design's side panel; there is no remote, so nothing a client sends can move the guide.
-- (switch questFinale, issue 4761) The pay of the last of the ten quests also gives a Royal Crate and marks the save for
-- its final scene; the player's device says when that began (QuestFinaleRules).
-- Behind the LiveFlags switch guideQuest.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local ClaimWaitRules = require(Shared:WaitForChild("ClaimWaitRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local FirstLoudRules = require(Shared:WaitForChild("FirstLoudRules"))
local FirstWallRules = require(Shared:WaitForChild("FirstWallRules"))
local GoalAutoRules = require(Shared:WaitForChild("GoalAutoRules"))
local GoalFunnelRules = require(Shared:WaitForChild("GoalFunnelRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MainQuestPayRules = require(Shared:WaitForChild("MainQuestPayRules"))
local QuestClaimRules = require(Shared:WaitForChild("QuestClaimRules"))
local QuestFinaleRules = require(Shared:WaitForChild("QuestFinaleRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local ShampooFirstRules = require(Shared:WaitForChild("ShampooFirstRules"))
local ShampooGoalRules = require(Shared:WaitForChild("ShampooGoalRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local SpaService = require(script.Parent:WaitForChild("SpaService"))
local SupplyService = require(script.Parent:WaitForChild("SupplyService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))
local WorkerService = require(script.Parent:WaitForChild("WorkerService"))

-- How often the state steps are looked at (a hire, a build, a pet given): GoalAutoRules.checkEvery, 2 seconds unless
-- goalAutoClaim or questTapClaim is on.

local GuideService = {}

-- Fires each time a guide step (a Next goal) is paid: (player). For the CatPass points.
GuideService.paid = (require(Shared:WaitForChild("Signal")) :: any).new()

local function show(player: Player, guide: GuideRules.Guide?)
	local at = if guide then guide.at else nil
	local count = if guide then guide.count else nil
	if player:GetAttribute(GuideRules.AT_ATTRIBUTE) ~= at then
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, at)
	end
	if player:GetAttribute(GuideRules.COUNT_ATTRIBUTE) ~= count then
		player:SetAttribute(GuideRules.COUNT_ATTRIBUTE, count)
	end
end

-- (guideClaim) whether the current step waits for the player's Claim, for the side panel
local function showReady(player: Player, ready: boolean)
	local value = if ready then true else nil
	if player:GetAttribute(GuideRules.READY_ATTRIBUTE) ~= value then
		player:SetAttribute(GuideRules.READY_ATTRIBUTE, value)
	end
end

-- (switch claimWait) the finished quest each player has waiting for its Claim, for the event claim_wait
local waits: { [Player]: ClaimWaitRules.Wait } = {}

local function waitFor(player: Player, guide: GuideRules.Guide, ready: boolean)
	local on = LiveFlags.isOn(ClaimWaitRules.FLAG) and QuestClaimRules.on(LiveFlags.isOn)
	local step = if on and ready then GuideRules.stepNow(guide.at, LiveFlags.isOn) else nil
	local wait = ClaimWaitRules.keep(waits[player], if step then step.id else nil, os.clock())
	waits[player] = wait :: any -- nil takes it out
end

local function waitOver(player: Player, how: string)
	local wait = waits[player]
	waits[player] = nil
	if wait then
		local value, fields = ClaimWaitRules.event(wait, how, os.clock())
		Telemetry.event(player, ClaimWaitRules.EVENT, value, fields)
	end
end

-- (issue 2305) the builds the Build window offers now, the same list BuildService takes a start from: a goal never
-- asks for a build that is not there (the hotel wing parks the Garden on the big plots).
local function offeredNow(): GuideRules.Offered
	local set: { [string]: boolean } = {}
	for _, id in BuildRules.offered(LiveFlags.isOn) do
		set[id] = true
	end
	return function(id: string): boolean
		return set[id] == true
	end
end

-- (switch goalAutoClaim, issue 3334) players whose finished step the server will claim when the beat is over
local autoWaiting: { [Player]: boolean } = {}
local autoClaim: (player: Player) -> ()

-- (goalAutoClaim, mainQuestNow) The current step is done: the card shows it done for GoalAutoRules.beat seconds, then
-- the server claims it. One wait a player at a time, so several finished steps pay one after another.
local function autoSoon(player: Player)
	if autoWaiting[player] then
		return
	end
	autoWaiting[player] = true
	task.delay(GoalAutoRules.beat(LiveFlags.isOn), function()
		autoWaiting[player] = nil
		if player.Parent ~= nil then
			autoClaim(player)
		end
	end)
end

-- What the save has done, with (questTapClaim, issue 4297) a goal that waits for its Claim still done. Read whatever the
-- switch says now, so a reward already waiting is kept when the switch goes off.
local function stateOf(save: SaveSchema.Save): GuideRules.State
	return QuestClaimRules.held(GuideRules.state(save :: any), save.guideWait)
end

-- (issue 4612) What this service claims a goal with, for the goals funnel: what the save has done, and the builds
-- offered. Reads only.
function GuideService.progress(save: SaveSchema.Save): (GuideRules.State, GuideRules.Offered)
	return stateOf(save), offeredNow()
end

-- (goalPath) Moves the save to the list the switches say; true when it moved. (questTen, issue 4759) Not on to the ten or
-- off them while a done quest waits for its pay: that is paid on the list it was done on, then the save moves.
local function moveList(
	save: SaveSchema.Save,
	guide: GuideRules.Guide,
	offered: GuideRules.Offered
): boolean
	local base = GuideRules.baseFor(LiveFlags.isOn)
	local _, from = GuideRules.listAt(guide.at)
	if from == base then
		return false
	end
	local ten = base == GuideRules.TEN_BASE
	if
		(ten or from == GuideRules.TEN_BASE)
		and GuideRules.ready(guide, stateOf(save), LiveFlags.isOn, offered)
	then
		return false
	end
	GuideRules.follow(guide, base, LiveFlags.isOn, GuideRules.state(save :: any))
	if ten then
		GoalFunnelRules.closeV3(save.funnel)
	end
	return true
end

-- (questFinale, issue 4761) whether the final scene has still to play, for the player's own device
local function showFinale(player: Player, save: SaveSchema.Save)
	local value = if QuestFinaleRules.due(save.questFinale, LiveFlags.isOn) then true else nil
	if player:GetAttribute(QuestFinaleRules.ATTRIBUTE) ~= value then
		player:SetAttribute(QuestFinaleRules.ATTRIBUTE, value)
	end
end

-- (questFinale) The final scene has begun on the player's screen. No arguments, and it gives nothing: the crate came
-- with the pay, so all a client can do is miss its own scene.
local function onFinale(player: Player, ...: unknown)
	if select("#", ...) > 0 then
		return
	end
	local save = DataService.get(player)
	if save and QuestFinaleRules.due(save.questFinale, LiveFlags.isOn) then
		save.questFinale = QuestFinaleRules.SEEN
		showFinale(player, save)
	end
end

-- Pays `step`, which was the current one at place `at`.
local function pay(player: Player, save: SaveSchema.Save, step: GuideRules.Step, at: number)
	save.coins += step.coins
	if QuestFinaleRules.starts(save.questFinale, step.id, at, LiveFlags.isOn) then
		save.questFinale = QuestFinaleRules.DUE -- first, so nothing can give the crate twice
		PetService.give(player, QuestFinaleRules.CRATE, QuestFinaleRules.CRATES)
		showFinale(player, save)
	end
	Telemetry.economy(player, "coins", "source", step.coins, save.coins, "Gameplay", "guide_reward")
	Telemetry.event(player, "guide_done", 1, { step.id })
	-- (switch cosmeticCrates, issue 4743) two quests bring a Cosmetic Crate too; the goal card says only the coins, so
	-- the crate gets a notice of its own
	-- (firstWalls, issue 5200) "Open a crate" one with a wallpaper in it
	local looks = CosmeticCrateRules.MAIN_QUESTS[step.id]
		or FirstWallRules.questCrates(step.id, CatPassRules.clean((save :: any).catPass).wear)
	if looks and LiveFlags.isOn(CosmeticCrateRules.FLAG) then
		local CosmeticCrateService =
			require(script.Parent:WaitForChild("CosmeticCrateService")) :: any
		if CosmeticCrateService.give(player, looks, "main_quest") then
			NetService.notice(
				player,
				`Main Quest: {CosmeticCrateRules.plusText(looks)}!`,
				"info",
				CosmeticCrateRules.ICON
			)
		end
	end
	GuideService.paid:Fire(player)
end

-- (shampooGoal, issue 4167) The guide moved from `beforeAt` in this call: when the goal it is on now is "Use Bubble
-- Shampoo on a cat", a save with no Bubble Shampoo and too few coins for a pack gets the difference, so a new player
-- can always buy it when the goal comes up (ShampooGoalRules.topUp). A place only moves forward, so once a save.
-- (shampooEarly, issue 4293) the buy goal before it gets the same, whatever is held: a pack has to be bought for it.
-- (shampooFirst, issue 4700) no gift while the cheap first pack is there to buy, or for a pack bought before its quest.
local function arrived(
	player: Player,
	save: SaveSchema.Save,
	guide: GuideRules.Guide,
	beforeAt: number
)
	if guide.at == beforeAt or not ShampooGoalRules.on(LiveFlags.isOn) then
		return
	end
	local now = GuideRules.stepNow(guide.at, LiveFlags.isOn)
	if
		now == nil
		or (
			now.id ~= ShampooGoalRules.STEP
			and now.id ~= ShampooGoalRules.BUY_STEP
			and now.id ~= ShampooGoalRules.USE_STEP -- (questTen)
		)
	then
		return
	end
	if
		ShampooFirstRules.due(save :: any, LiveFlags.isOn)
		or ShampooFirstRules.boughtEarly(save :: any, guide, LiveFlags.isOn)
	then
		return
	end
	local supplies: unknown = (save :: any).supplies
	local held = if type(supplies) == "table"
		then SupplyRules.count(supplies :: { [string]: number }, ShampooGoalRules.ITEM)
		else 0
	if now.id == ShampooGoalRules.BUY_STEP then
		held = 0
	end
	local gift = ShampooGoalRules.topUp(save.coins, held, ShampooGoalRules.price(LiveFlags.isOn))
	if gift <= 0 then
		return
	end
	save.coins += gift
	Telemetry.economy(player, "coins", "source", gift, save.coins, "Gameplay", "shampoo_goal_gift")
	WalletService.show(player)
	NetService.notice(player, ShampooGoalRules.giftText(gift), "info", ShampooGoalRules.PICTURE)
end

-- Brings the player's guide up to date, with one wash's `facts` counted first when given, and pays what is done.
local function update(player: Player, save: SaveSchema.Save, facts: GuideRules.Facts?)
	showFinale(player, save)
	if not LiveFlags.isOn(GuideRules.FLAG) then
		show(player, nil)
		showReady(player, false)
		return
	end
	-- Until the switches are read every one shows its default, and a step whose switch looks off would be skipped
	-- for good: wait for the read (the READ_ATTRIBUTE signal below brings every player up to date).
	if not LiveFlags.read() then
		return
	end
	local fresh = save.guide == nil
	local path = GuideRules.baseFor(LiveFlags.isOn) -- (goalVariety) the list the switches say
	local offered = offeredNow()
	local guide = if fresh then GuideRules.new(path) else GuideRules.clean(save.guide)
	-- (goalPath, issue 2182) the save moves to the list the switch says; its new step counts as just started
	local moved = moveList(save, guide, offered)
	save.guide = guide
	local beforeAt = guide.at -- (shampooGoal) after the move between lists, which is no arrival
	-- (firstLoud, issue 3684) Suds' wash is the first of the first goal's cats, so its bar opens a quarter full; set
	-- before this wash is counted, so the wash adds to it
	local first = GuideRules.stepNow(guide.at, LiveFlags.isOn)
	guide.count = FirstLoudRules.headStart(
		guide.count,
		if first and GuideRules.onPath(guide.at) then first.id else nil,
		SudsRules.cleanStage(save.suds) == SudsRules.DONE,
		-- firstLoud, firstTwo's "Wash 2 cats" (issue 4134), or the ten's
		FirstLoudRules.counted(LiveFlags.isOn) or guide.at > GuideRules.TEN_BASE
	)
	if facts and not fresh then
		-- (questTapClaim) a goal already done and waiting for its tap: this wash counts for the goal after it
		local wait = if QuestClaimRules.on(LiveFlags.isOn)
				and GuideRules.ready(guide, stateOf(save), LiveFlags.isOn, offered)
			then QuestClaimRules.hold(save.guideWait, guide, LiveFlags.isOn)
			else nil
		if wait then
			QuestClaimRules.count(wait, guide, facts, LiveFlags.isOn, offered)
			save.guideWait = wait
		else
			GuideRules.count(guide, facts, LiveFlags.isOn, offered)
		end
	end
	-- (shampooFirst, issue 4700) the pack was bought before its quest came up: the quest is done
	if ShampooFirstRules.boughtEarly(save :: any, guide, LiveFlags.isOn) then
		guide.count = math.max(guide.count, 1)
	end
	if LiveFlags.isOn(GuideRules.CLAIM_FLAG) then
		-- guideClaim (issue 1895): nothing pays by itself; a step done waits for the player's tap
		local ready = GuideRules.ready(guide, stateOf(save), LiveFlags.isOn, offered)
		if ready and QuestClaimRules.on(LiveFlags.isOn) then
			save.guideWait = QuestClaimRules.hold(save.guideWait, guide, LiveFlags.isOn)
		end
		showReady(player, ready)
		waitFor(player, guide, ready)
		show(player, guide)
		arrived(player, save, guide, beforeAt)
		-- (goalAutoClaim, issue 3334) the server claims a finished step itself, a beat after the card shows it done
		if ready and GoalAutoRules.on(LiveFlags.isOn) then
			autoSoon(player)
		end
		return
	end
	showReady(player, false)
	local done = GuideRules.settle(
		guide,
		GuideRules.state(save :: any),
		LiveFlags.isOn,
		fresh or moved,
		offered
	)
	for _, step in done do
		pay(player, save, step, beforeAt)
	end
	if #done > 0 then
		WalletService.show(player)
		local text = GuideRules.noticeText(done)
		if text then
			NetService.notice(player, text) -- one toast for everything that finished together
		end
	end
	show(player, guide)
	arrived(player, save, guide, beforeAt)
end

-- (guideClaim) Pays the current step when it is done and makes the next one current. Everything is read from the
-- save. True when a step was paid.
local function claimNow(player: Player): boolean
	if not (LiveFlags.isOn(GuideRules.FLAG) and LiveFlags.isOn(GuideRules.CLAIM_FLAG)) then
		return false
	end
	if not LiveFlags.read() then
		return false
	end
	local save = DataService.get(player)
	if save == nil or save.guide == nil then
		return false
	end
	local guide = GuideRules.clean(save.guide)
	local offered = offeredNow()
	if moveList(save, guide, offered) then
		save.guide = guide
		update(player, save, nil) -- (goalPath) moved list just now: show the new step before anything is claimed
		return false
	end
	save.guide = guide
	local state = stateOf(save)
	local beforeAt = guide.at
	local step = GuideRules.claim(guide, state, LiveFlags.isOn, offered)
	if step == nil then
		arrived(player, save, guide, beforeAt) -- a goal whose switch is off was passed on the way
		return false
	end
	QuestClaimRules.start(save.guideWait, guide, LiveFlags.isOn, offered) -- (questTapClaim) washes made while it waited
	save.guideWait = nil
	pay(player, save, step, beforeAt)
	waitOver(player, ClaimWaitRules.CLAIMED)
	WalletService.show(player)
	-- (christmasEvent, issue 2051) bells for a Next goal claimed
	local BellService = require(script.Parent:WaitForChild("BellService")) :: any
	BellService.earn(player, "goal", 1)
	if moveList(save, guide, offered) then
		update(player, save, nil) -- (questTen) that was the reward the move waited for
		return true
	end
	local ready = GuideRules.ready(guide, state, LiveFlags.isOn, offered)
	showReady(player, ready)
	waitFor(player, guide, ready)
	show(player, guide)
	arrived(player, save, guide, beforeAt)
	return true
end

-- (guideClaim) The player's tap on Claim. No arguments: everything is read from the save, so a client can only ask.
local function onClaim(player: Player, ...: unknown)
	if select("#", ...) > 0 then
		return
	end
	claimNow(player)
end

-- (goalAutoClaim, issue 3334) The beat is over: the server claims the step if it is still done and the switch still
-- on, then looks again, so the next finished step gets its own beat.
function autoClaim(player: Player)
	if not GoalAutoRules.on(LiveFlags.isOn) then
		return
	end
	if claimNow(player) then
		local save = DataService.get(player)
		if save then
			update(player, save, nil)
		end
	end
end

local function updateAll()
	for _, player in Players:GetPlayers() do
		local save = DataService.get(player)
		if save then
			update(player, save, nil)
		end
	end
end

function GuideService.Init(_services: { [string]: any }) end

function GuideService.Start()
	NetService.on(GuideRules.CLAIM_REMOTE, { perSecond = 4, burst = 6 }, onClaim)
	NetService.on(QuestFinaleRules.REMOTE, { perSecond = 1, burst = 2 }, onFinale)
	Players.PlayerRemoving:Connect(function(player: Player)
		autoWaiting[player] = nil
		waitOver(player, ClaimWaitRules.LEFT)
	end)
	SpaService.washed:Connect(function(player: Player, facts: { [string]: number })
		local save = DataService.get(player)
		if save then
			update(player, save, {
				wash = 1,
				any = 1,
				bow = facts.bow or 0,
				dirty = facts.mud or 0, -- (mudSure) dirt level 2 and up, else 3 and up
				special = facts.special or 0,
				[ShampooGoalRules.FACT] = facts.shampoo or 0, -- (shampooGoal) a use really spent on this wash
			})
		end
	end)
	-- (goalVariety, issue 3365) a crate opened counts for "Open 3 crates"
	PetService.opened:Connect(function(player: Player, count: number?)
		local save = DataService.get(player)
		if save then
			update(player, save, { crate = count or 1 })
		end
	end)
	-- (shampooEarly, issue 4293) a pack of Bubble Shampoo bought in the Supplies tab
	SupplyService.bought:Connect(function(player: Player, item: string)
		local save = DataService.get(player)
		if save and item == ShampooGoalRules.ITEM then
			update(player, save, { [ShampooGoalRules.BUY_FACT] = 1 })
		end
	end)
	WorkerService.washed:Connect(function(player: Player)
		local save = DataService.get(player)
		if save then
			update(player, save, { any = 1 })
		end
	end)
	DataService.onLoaded:Connect(function(player: Player, save)
		update(player, save, nil)
	end)
	-- deferred: the switches are set one after another, and the steps' own switches must all be in before any step
	-- is skipped for being off
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GuideRules.FLAG)
		:Connect(function()
			task.defer(updateAll)
		end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.READ_ATTRIBUTE):Connect(function()
		task.defer(updateAll)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GuideRules.CLAIM_FLAG)
		:Connect(function()
			task.defer(updateAll)
		end)
	-- (goalAutoClaim) steps already waiting for a tap are claimed as the switch goes on
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GoalAutoRules.FLAG)
		:Connect(function()
			task.defer(updateAll)
		end)
	-- goalPath (issue 2182): saves move between the lists as the switch moves; spaTiers moves them too (issue 2305)
	for _, flag in
		{
			GuideRules.PATH_FLAG,
			GuideRules.TIERS_FLAG,
			GuideRules.VARIETY_FLAG,
			GuideRules.TEN_FLAG, -- (issue 4759)
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				task.defer(updateAll)
			end)
	end
	-- guideSmall (issue 1746): a count already at the smaller goal ends its step as the switch goes on; toolLevels
	-- (issue 2915) swaps "Wash 5 cats" for "Upgrade the Brush" in place
	for _, flag in
		{
			GuideRules.SMALL_FLAG,
			GuideRules.LEVELS_FLAG,
			GuideRules.PACE_FLAG,
			MainQuestPayRules.NOW_FLAG, -- (mainQuestNow) quests waiting for the device are paid as it goes on
			QuestClaimRules.FLAG, -- (questTapClaim) off: a goal waiting for its tap is claimed by the server again
			GuideRules.CRATE_FLAG, -- (crateGoal) a count past one crate ends the goal as the switch goes on
			GuideRules.SHAMPOO_FLAG, -- (shampooGoal) the goal in its place changes as the switch moves
			GuideRules.EARLY_FLAG, -- (indexEarly) the Index goal and the gift hunt trade places
			ShampooGoalRules.EARLY_FLAG, -- (shampooEarly) the order of the goals changes
			ShampooGoalRules.FIRST_FLAG, -- (shampooFirst) a pack bought before its quest counts
			-- (issue 4185) a save on a removed goal moves on at once
			GuideRules.GONE.visitBoards,
			GuideRules.GONE.visitBoard,
			GuideRules.GONE.fuse1,
			GuideRules.GONE.special1, -- (issue 4280)
			GuideRules.GONE.dirty1, -- (issue 4291)
			GuideRules.GONE.crates3, -- (issue 4592)
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				task.defer(updateAll)
			end)
	end
	task.spawn(function()
		while true do
			-- (goalAutoClaim, issue 3334) with the switch on a finished state goal is found at once, not 2 s later
			task.wait(GoalAutoRules.checkEvery(LiveFlags.isOn))
			if LiveFlags.isOn(GuideRules.FLAG) then
				updateAll()
			end
		end
	end)
end

return GuideService
