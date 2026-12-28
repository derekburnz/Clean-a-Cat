--!strict
-- QuestService: the quest book (QuestRules, issue 516). Each player's book (save.quests) is brought to their own day
-- and the week on load and every minute; each customer's cat they wash by hand (SpaService.washed) moves the open
-- quests on, and a quest done pays its coins at once with a notice. All three weekly quests done gives one normal
-- crate, once a week. The book goes to the client as Quests for Design's quest book.
-- The book opens at 6:00 of play (QuestRules.OPEN_AT): from then on the Player attribute QuestsOpen is true, which
-- shows Design's Quests button; before it, washes count nothing, so no quest is done before the player has seen it.
-- Behind the LiveFlags switch quests.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestCardViewRules = require(Shared:WaitForChild("QuestCardViewRules"))
local QuestRules = require(Shared:WaitForChild("QuestRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local SpaService = require(script.Parent:WaitForChild("SpaService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local CHECK_SECONDS = 60 -- how often a new day or week is looked for
local OPEN_CHECK_SECONDS = 5 -- how often a closed book looks at the play time again

local QuestService = {}

-- Fires when a wash finished quests: (player, daily quests done, weekly quests done). For the CatPass points.
QuestService.done = (require(Shared:WaitForChild("Signal")) :: any).new()

local random = Random.new()
local function nextNumber(): number
	return random:NextNumber()
end

-- (questCards, issue 4750) The time zone each player was last sent the day's end for: a zone saved after the first send
-- moves that end, so the book goes out again.
local sentZone: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

-- Sends the open quests: { id, text, goal, progress, coins, weekly, done } in book order, the crate's state, and when
-- the player's own day ends (os.time()), for the time beside Daily.
local function send(player: Player, save: SaveSchema.Save)
	local book = save.quests
	local list = {}
	for _, q in QuestRules.open(book, LiveFlags.isOn) do
		table.insert(list, {
			id = q.id,
			text = q.text,
			goal = q.goal,
			progress = book.progress[q.id] or 0,
			coins = q.coins,
			weekly = table.find(book.daily, q.id) == nil,
			done = book.claimed[q.id] == true,
		})
	end
	local zone = book.tz or 0
	sentZone[player] = zone
	local ends = QuestCardViewRules.dayEnds(os.time(), zone)
	NetService.fire(player, "Quests", list, book.weeklyCrate, ends)
end

local function refresh(player: Player, save: SaveSchema.Save, always: boolean)
	local now = os.time()
	local changed = QuestRules.refresh(
		save.quests,
		SaveSchema.day(save, now),
		QuestRules.week(now),
		LiveFlags.isOn,
		nextNumber
	)
	if changed or always or sentZone[player] ~= (save.quests.tz or 0) then
		send(player, save)
	end
end

-- Whether the player's book is open, keeping QuestsOpen up to date (nil while closed or while quests is off).
local function opened(player: Player, save: SaveSchema.Save): boolean
	local open = LiveFlags.isOn(QuestRules.FLAG)
		and QuestRules.isOpen(Telemetry.played(player) or save.playSeconds)
	local shown = if open then true else nil
	if player:GetAttribute(QuestRules.OPEN_ATTRIBUTE) ~= shown then
		player:SetAttribute(QuestRules.OPEN_ATTRIBUTE, shown)
		if open then
			refresh(player, save, true) -- the book's first look, as it opens
		end
	end
	return open
end

local function onWashed(player: Player, facts: QuestRules.Facts)
	if not LiveFlags.isOn(QuestRules.FLAG) then
		return
	end
	local save = DataService.get(player)
	if save == nil or not opened(player, save) then
		return
	end
	refresh(player, save, false)
	local done, crate = QuestRules.count(save.quests, facts, LiveFlags.isOn)
	for _, q in done do
		save.coins += q.coins
		Telemetry.economy(
			player,
			"coins",
			"source",
			q.coins,
			save.coins,
			"Gameplay",
			"quest_reward"
		)
		Telemetry.event(
			player,
			"quest_done",
			1,
			{ if table.find(save.quests.daily, q.id) then "daily" else "weekly" }
		)
	end
	if #done > 0 then
		WalletService.show(player)
		local daily = 0
		for _, q in done do
			if table.find(save.quests.daily, q.id) then
				daily += 1
			end
		end
		QuestService.done:Fire(player, daily, #done - daily)
		-- (christmasEvent, issue 2051) bells for quests done
		local BellService = require(script.Parent:WaitForChild("BellService")) :: any
		BellService.earn(player, "daily", daily)
		BellService.earn(player, "weekly", #done - daily)
	end
	local crateKind = QuestRules.weekCrate(LiveFlags.isOn) -- (crateKinds) a Garden Crate with the switch on
	local crateGiven = crate and PetService.give(player, crateKind, 1)
	if crateGiven then
		Telemetry.event(player, "crate_earned", 1, { "quest" })
	end
	local text = QuestRules.noticeText(
		done,
		crateGiven,
		if crateKind == QuestRules.WEEK_CRATE then nil else CrateRules.nameOf(crateKind)
	)
	-- (switch spaSupplies, issue 1615) spa supplies on top: Bubble Shampoo for the day's last daily quest, Speedy
	-- Soap when every weekly quest is done. Nothing with the switch off.
	local SupplyService = require(script.Parent:WaitForChild("SupplyService"))
	local supplies: { string } = {}
	local function supply(key: string)
		local line: string? = SupplyService.reward(player, key)
		if line then
			table.insert(supplies, line)
		end
	end
	if QuestRules.dailySweep(save.quests, done) then
		supply("dailyAll")
	end
	if crate then
		supply("weeklyAll")
	end
	-- (switch cosmeticCrates, issue 4743) one for the day's third quest, two for the whole week's
	local looks = 0
	if QuestRules.dailyCrate(save.quests, done, CosmeticCrateRules.DAILY_AT) then
		looks += CosmeticCrateRules.DAILY
	end
	if crate then
		looks += CosmeticCrateRules.WEEKLY
	end
	if looks > 0 then
		local CosmeticCrateService =
			require(script.Parent:WaitForChild("CosmeticCrateService")) :: any
		if CosmeticCrateService.give(player, looks, "quest") then
			table.insert(supplies, CosmeticCrateRules.plusText(looks))
		end
	end
	if #supplies > 0 then
		local line = table.concat(supplies, ", ")
		text = if text then `{text}. {line}` else line
	end
	if text then
		NetService.notice(player, text) -- one toast for everything this wash finished
	end
	send(player, save)
end

function QuestService.Init(_services: { [string]: any }) end

function QuestService.Start()
	SpaService.washed:Connect(onWashed)
	DataService.onLoaded:Connect(function(player: Player, save)
		opened(player, save)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. QuestRules.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				local save = DataService.get(player)
				if save then
					opened(player, save)
				end
			end
		end)
	task.spawn(function()
		while true do
			task.wait(OPEN_CHECK_SECONDS)
			if LiveFlags.isOn(QuestRules.FLAG) then
				for _, player in Players:GetPlayers() do
					local save = DataService.get(player)
					if save and player:GetAttribute(QuestRules.OPEN_ATTRIBUTE) == nil then
						opened(player, save)
					end
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			if LiveFlags.isOn(QuestRules.FLAG) then
				for _, player in Players:GetPlayers() do
					local save = DataService.get(player)
					if save and player:GetAttribute(QuestRules.OPEN_ATTRIBUTE) == true then
						refresh(player, save, false)
					end
				end
			end
		end
	end)
end

return QuestService
