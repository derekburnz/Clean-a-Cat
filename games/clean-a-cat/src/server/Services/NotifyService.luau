--!strict
-- NotifyService: the build finished notification (#38), behind the LiveFlags switch `longBuildOffer`.
-- - The client's bell only asks Roblox for the opt-in prompt; it reports what happened through ReportOptIn, which
--   is logged as notify_opt_in and changes nothing else.
-- - When a player leaves with a long build running, one message is queued in a MemoryStore sorted map, sorted by
--   the time the last long build finishes (NotifyRules.dueAtLeave). Coming back removes it.
-- - Every server checks the queue each CHECK_SECONDS and sends what is due through Open Cloud user notifications:
--   a claim first (so two servers never send the same one), at most one a day per player (NotifyRules.canSend).
--   Roblox delivers only to players who opted in; for anyone else the call fails and nothing happens.
-- Sending needs two things: the notification string's id (NotifyRules.MESSAGE_IDS for this experience, else the
-- ServerStorage attribute NotifyMessageId) and an Open Cloud key with user notification write access, saved as the
-- experience secret SECRET_NAME (the notify-key workflow saves one of the owner's keys there, never printed).
-- Without them nothing is sent and the log says so once.
-- (hotelNotify, issue 1049) Leaving with Cat Hotel guests asleep queues "Your hotel guests are ready to check out"
-- the same way (NotifyRules.hotelDueAtLeave); only one message is queued, the one that comes first.
-- (expeditionNotify, issue 3655) So does leaving with a Hard or Extreme expedition crew away:
-- "Your pets are back from their expedition!" (NotifyRules.expeditionDueAtLeave).
-- (comeBackNotify, issue 2298) Leaving with window cats also queues the daily come back message in its own map,
-- COMEBACK_QUEUE: due a day after leaving, then each day after for NotifyRules.COMEBACK_DAYS days. Each is claimed
-- like the others and shares the once a day cap (SENT), so a player never gets two in a day: a day that already had
-- one, or a send that failed, moves on to the next day; a player Roblox will not deliver to (not opted in, under 13)
-- is dropped at once. The amount is the window tips they get on return (NotifyRules.comeBackCoins). Offline players
-- cannot be logged, so a join from any of these messages logs notify_join with the message's category, and Creator
-- Hub's notification analytics count the sends.
-- (comeBackReal, issue 5299) The same daily message for every player: their helpers' coins, or the daily gift that
-- waits (ComeBackRules), in a map of its own, DAILY_QUEUE, since a server without this switch would throw its entries
-- away. It takes the place of COMEBACK_QUEUE's while on.
-- (comeBackStore, issue 5408) DAILY_QUEUE held an entry for nearly every player who left in the last day and filled the
-- game's shared memory (64 KB and 1.2 KB for each player), so Roblox refused every new message. With the switch on the
-- wait is one number for each player in DUE_STORE, an ordered DataStore: the second their message is due. What it says
-- is worked out from their save when it is sent (dueEntry), which also shows whether they were back since. What still
-- waits in DAILY_QUEUE is sent from there, so it empties by itself.
-- (eventNotify, issue 3407) Leaving after Suds's event ask queues one event start message in EVENT_QUEUE. With
-- eventDing (issue 4028) it is for the next event players see (nextEvent, NotifyRules.eventPick), and a message no
-- server was open to send moves to a later event. Some server of this experience has to be open when it is due: the
-- one the player left closes when it is empty.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AwayRules = require(Shared:WaitForChild("AwayRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local ComeBackRules = require(Shared:WaitForChild("ComeBackRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local NotifyAskRules = require(Shared:WaitForChild("NotifyAskRules"))
local NotifyRules = require(Shared:WaitForChild("NotifyRules"))
local WindowRules = require(Shared:WaitForChild("WindowRules"))

local CatRules = require(Shared:WaitForChild("CatRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local HelperAwayRules = require(Shared:WaitForChild("HelperAwayRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local DayService = require(script.Parent:WaitForChild("DayService"))
local EventService = require(script.Parent:WaitForChild("EventService"))
local EventTallyService = require(script.Parent:WaitForChild("EventTallyService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local FLAG = "longBuildOffer"
local QUEUE = "CleanACat_NotifyQueue"
local EVENT_QUEUE = "CleanACat_EventQueue" -- (eventNotify) one event start message per player
local COMEBACK_QUEUE = "CleanACat_ComeBackQueue" -- (comeBackNotify) one daily come back message per player
local DAILY_QUEUE = "CleanACat_DailyQueue" -- (comeBackReal) the same, once more: ComeBackRules.Entry
local DUE_STORE = "CleanACat_DailyDue" -- (comeBackStore) user id to the second their daily message is due
local SAID = "CleanACat_DailySaid" -- (comeBackStore) what the last daily message named: ComeBackRules.packSaid
local SENT = "CleanACat_NotifySent" -- last send time per player, kept NotifyRules.SENT_SECONDS
local SECRET_NAME = "CleanACat_NotifyKey"
local MESSAGE_ATTRIBUTE = "NotifyMessageId"
local CHECK_SECONDS = 60
local BATCH = 20
local DUE_BATCH = 10 -- (comeBackStore) each costs up to two of a server's 30 ordered DataStore writes a minute
local FULL_SECONDS = 600 -- no new message goes in the shared memory this long after Roblox said it is full
local PAID_SECONDS = 10 -- after a join: its coins are paid and CheckinService (every 5 s) has looked for the gift
local CLAIM_SECONDS = 300 -- a claimed message expires after this, so one a server failed to send is dropped

local NotifyService = {}

local queue: MemoryStoreSortedMap? = nil
local sent: MemoryStoreSortedMap? = nil
local comeBacks: MemoryStoreSortedMap? = nil
local events: MemoryStoreSortedMap? = nil
local dailies: MemoryStoreSortedMap? = nil
local saids: MemoryStoreSortedMap? = nil
local dues: OrderedDataStore? = nil
local saves: DataStore? = nil
local fullUntil = 0
local warned: { [string]: boolean } = {}

-- What a send came to: sent, refused (Roblox will not deliver to this player: drop it) or retry (anything else).
type Outcome = "sent" | "refused" | "retry"

local function warnOnce(text: string)
	if not warned[text] then
		warned[text] = true
		warn(`[NotifyService] {text}`)
	end
end

local function comeBackMap(): MemoryStoreSortedMap
	if comeBacks == nil then
		comeBacks = MemoryStoreService:GetSortedMap(COMEBACK_QUEUE)
	end
	return comeBacks :: MemoryStoreSortedMap
end

local function eventMap(): MemoryStoreSortedMap
	if events == nil then
		events = MemoryStoreService:GetSortedMap(EVENT_QUEUE)
	end
	return events :: MemoryStoreSortedMap
end

local function dailyMap(): MemoryStoreSortedMap
	if dailies == nil then
		dailies = MemoryStoreService:GetSortedMap(DAILY_QUEUE)
	end
	return dailies :: MemoryStoreSortedMap
end

local function saidMap(): MemoryStoreSortedMap
	if saids == nil then
		saids = MemoryStoreService:GetSortedMap(SAID)
	end
	return saids :: MemoryStoreSortedMap
end

-- Studio playtests of the dev game keep their own, as their saves do (DataService).
local STUDIO = if RunService:IsStudio() then "_dev" else ""

-- Called inside a pcall: Studio without API access refuses it.
local function dueStore(): OrderedDataStore
	if dues == nil then
		dues = DataStoreService:GetOrderedDataStore(DUE_STORE .. STUDIO)
	end
	return dues :: OrderedDataStore
end

local function saveStore(): DataStore
	if saves == nil then
		saves = DataStoreService:GetDataStore(DataService.STORE_NAME .. STUDIO)
	end
	return saves :: DataStore
end

local function stored(): boolean
	return ComeBackRules.stored(LiveFlags.isOn)
end

-- Puts a message in the shared memory. When Roblox says it is full this is said once, and nothing is tried for a while.
local function keep(
	map: MemoryStoreSortedMap,
	key: string,
	value: any,
	seconds: number,
	sortKey: number,
	what: string
): boolean
	if os.time() < fullUntil then
		return false
	end
	local ok, err = pcall(function()
		map:SetAsync(key, value, seconds, sortKey)
	end)
	if not ok then
		if string.find(tostring(err), "would exceed", 1, true) then
			fullUntil = os.time() + FULL_SECONDS
			warnOnce("the shared memory is full, so messages are not queued for a while")
		else
			warn(`[NotifyService] could not queue {what}:`, err)
		end
	end
	return ok
end

local function isCat(name: string): boolean
	return CatRules.rarityOf(name) ~= nil
end

local function maps(): (MemoryStoreSortedMap, MemoryStoreSortedMap)
	if queue == nil or sent == nil then
		queue = MemoryStoreService:GetSortedMap(QUEUE)
		sent = MemoryStoreService:GetSortedMap(SENT)
	end
	return queue :: MemoryStoreSortedMap, sent :: MemoryStoreSortedMap
end

local function onReportOptIn(player: Player, rawResult: unknown)
	local result = Guard.oneOf(rawResult, NotifyRules.RESULTS)
	if result == nil or not LiveFlags.isOn(FLAG) then
		return
	end
	Telemetry.event(player, "notify_opt_in", 1, { result })
end

-- (comeBackReal) Keeps `entry` until it is due: its time alone in DUE_STORE (comeBackStore), else all of it in the
-- queue, a day longer for a server to find it.
local function keepDaily(key: string, entry: ComeBackRules.Entry, now: number)
	local dueAt = ComeBackRules.dueAt(entry)
	if not stored() then
		local seconds = math.max(60, dueAt - now + NotifyRules.DAY_SECONDS)
		keep(dailyMap(), key, entry, seconds, dueAt, "a daily message")
		return
	end
	local ok, err = pcall(function()
		-- a leave waits for this before the save is let go of: with no room for the write now, the message is left out
		local room =
			DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.OrderedWrite)
		if room > 0 then
			dueStore():SetAsync(key, dueAt)
		else
			warnOnce("no room to store when a daily message is due, so some are left out")
		end
	end)
	if not ok then
		warn("[NotifyService] could not store when a daily message is due:", err)
	end
end

-- (comeBackReal) What a player who left at `leftAt` with `save` is told on `day`, when their message comes at `at`.
local function dailyEntry(
	save: SaveSchema.Save,
	leftAt: number,
	day: number,
	at: number,
	played: number
): ComeBackRules.Entry
	return {
		leftAt = leftAt,
		day = day,
		levels = HelperAwayRules.levels(save.workers),
		residents = math.min(
			#WindowRules.validResidents(save.residents, isCat),
			WindowRules.CUSHIONS
		),
		-- the day CheckinService will have waiting when they come back
		gift = CheckinRules.ready(
			save.checkin,
			SaveSchema.day(save, at),
			played,
			CheckinRules.firstAt(LiveFlags.isOn),
			if save.createdAt > 0 and LiveFlags.isOn(CheckinRules.SURE_FLAG)
				then SaveSchema.day(save, save.createdAt)
				else nil
		),
		weeks = save.checkin.weeks or 0,
		at = nil,
	}
end

-- (comeBackReal) Queues the first daily message for a player who leaves, when it has something to say and a text.
local function queueDaily(player: Player, save: SaveSchema.Save)
	local now = os.time()
	local played = Telemetry.played(player) or save.playSeconds
	local entry = dailyEntry(save, now, 1, now + NotifyRules.DAY_SECONDS, played)
	local message = ComeBackRules.message(entry, LiveFlags.isOn)
	if message ~= nil and NotifyRules.messageId(message.kind, game.GameId) ~= "" then
		keepDaily(tostring(player.UserId), entry, now)
	end
end

-- (comeBackNotify) Queues the first come back message for a player leaving with window cats.
local function queueComeBack(player: Player, save: any)
	if
		not LiveFlags.isOn(NotifyRules.COMEBACK_FLAG) or not LiveFlags.isOn(NotifyRules.STRAYS_FLAG)
	then
		return
	end
	local now = os.time()
	local entry =
		NotifyRules.comeBackAtLeave(#WindowRules.validResidents(save.residents, isCat), now)
	if entry == nil then
		return
	end
	local first: NotifyRules.ComeBack = entry
	local dueAt = NotifyRules.comeBackDueAt(first)
	local seconds = dueAt - now + NotifyRules.DAY_SECONDS
	keep(comeBackMap(), tostring(player.UserId), first, seconds, dueAt, "a come back message")
end

-- (eventDing) The next dated event: Winter Bells while its switch is on, or the live events list's (liveEvents).
local function nextDated(now: number): NotifyRules.EventStart?
	local listed = EventService.nextStarting()
	local dated: NotifyRules.EventStart? = nil
	if listed then
		dated = { id = listed.id, start = listed.start } :: NotifyRules.EventStart
	end
	if ChristmasRules.on() then
		-- the dev test clock moves the start with it
		local start = ChristmasRules.START - (ChristmasRules.now() - os.time())
		if start > now and (dated == nil or start < dated.start) then
			dated = { id = "WinterBells", start = start } :: NotifyRules.EventStart
		end
	end
	return dated
end

-- (comeBackReal) How soon after the leave an event has to start to get a message; nil: NotifyRules.EVENT_KEEP_SECONDS.
local function eventWithin(): number?
	return if ComeBackRules.on(LiveFlags.isOn) and ComeBackRules.ready(game.GameId, true)
		then ComeBackRules.EVENT_WITHIN
		else nil
end

-- (eventDing) The event message for a player who left at `leftAt`, picked at `now` (NotifyRules.eventPick).
local function nextEvent(now: number, leftAt: number, otherAt: number?): NotifyRules.EventDue?
	return NotifyRules.eventPick(
		now,
		leftAt,
		DayService.nextStart,
		nextDated(now),
		otherAt,
		eventWithin()
	)
end

-- (eventNotify) Queues the event start message for a player who saw the event ask, due when the next event starts.
-- `other`: the build, hotel or expedition message queued with it.
local function queueEvent(player: Player, save: any, other: NotifyRules.Due?)
	if not LiveFlags.isOn(NotifyRules.EVENT_FLAG) then
		return
	end
	local now = os.time()
	local asked = type(save.asks) == "table" and save.asks[NotifyAskRules.SAVE_KEY] == true
	local ding = LiveFlags.isOn(NotifyRules.DING_FLAG)
	local entry: NotifyRules.EventDue? = nil
	if not ding then
		entry = NotifyRules.eventAtLeave(EventService.nextStarting(), asked, now)
	elseif asked then
		entry = nextEvent(now, now, if other then other.endsAt else nil)
	end
	if entry == nil or not NotifyRules.canSendEvent(game.GameId, true) then
		return
	end
	local due: NotifyRules.EventDue = entry
	local queued = keep(
		eventMap(),
		tostring(player.UserId),
		due,
		NotifyRules.eventKeep(due, now, eventWithin()),
		due.startsAt,
		"an event message"
	)
	if queued and ding then
		print(`[NotifyService] event message queued: {due.id} starts in {due.startsAt - now} s`)
	end
end

-- The build, hotel or expedition message for a save left at `now`: the one that comes first, or nil.
local function dueAtLeave(save: any, now: number): NotifyRules.Due?
	if not LiveFlags.isOn(FLAG) then
		return nil
	end
	-- (notifySure, issue 4447) a message this experience has no text for never takes the place of one it can send
	local function real(found: NotifyRules.Due?): NotifyRules.Due?
		return if LiveFlags.isOn(NotifyRules.SURE_FLAG)
			then NotifyRules.sendable(found, game.GameId)
			else found
	end
	-- (buildInstant, issue 4734) builds take no time: no message about one is queued
	local due: NotifyRules.Due? = if BuildRules.allNow(LiveFlags.isOn)
		then nil
		else NotifyRules.dueAtLeave(BuildRules.cleanBuilds(save.builds), now)
	if
		LiveFlags.isOn(NotifyRules.HOTEL_FLAG)
		and LiveFlags.isOn(HotelRules.FLAG)
		and type(save.hotel) == "table"
	then
		due = NotifyRules.first(
			due,
			real(NotifyRules.hotelDueAtLeave(HotelRules.cleanStays(save.hotel.stays), now))
		)
	end
	if
		LiveFlags.isOn(NotifyRules.EXPEDITION_FLAG)
		and ExpeditionRules.on(LiveFlags.isOn)
		and type(save.expeditions) == "table"
	then
		due = NotifyRules.first(
			due,
			real(
				NotifyRules.expeditionDueAtLeave(ExpeditionRules.clean(save.expeditions).crews, now)
			)
		)
	end
	return due
end

-- Queues the messages for a player who leaves.
local function queueAtLeave(player: Player, save: any)
	local now = os.time()
	local due = dueAtLeave(save, now)
	if ComeBackRules.on(LiveFlags.isOn) then
		queueDaily(player, save)
	else
		queueComeBack(player, save)
	end
	queueEvent(player, save, due)
	if due == nil then
		return
	end
	local queued: NotifyRules.Due = due
	local wait =
		math.clamp(queued.endsAt - now + NotifyRules.DAY_SECONDS, 60, NotifyRules.MAX_WAIT_SECONDS)
	local value = { item = queued.item, endsAt = queued.endsAt, kind = queued.kind }
	keep((maps()), tostring(player.UserId), value, wait, queued.endsAt, "a message")
end

-- The player is back: nothing to tell them.
local function unqueue(player: Player)
	local map = maps()
	pcall(function()
		map:RemoveAsync(tostring(player.UserId))
	end)
end

-- Posts one notification to `userId` through Open Cloud: `category` is the analytics category and the launch data.
local function post(
	userId: number,
	messageId: string,
	category: string,
	parameters: { [string]: any }?
): Outcome
	local okSecret, secret = pcall(function()
		return HttpService:GetSecret(SECRET_NAME)
	end)
	if not okSecret then
		warnOnce(`no Open Cloud key: add the experience secret {SECRET_NAME}`)
		return "retry"
	end
	local payload: { [string]: any } = {
		message_id = messageId,
		type = "MOMENT",
		join_experience = { launch_data = category },
		analytics_data = { category = category },
	}
	if parameters ~= nil then
		payload.parameters = parameters
	end
	local body = HttpService:JSONEncode({
		source = { universe = `universes/{game.GameId}` },
		payload = payload,
	})
	local ok, response = pcall(function()
		return HttpService:RequestAsync({
			Url = `https://apis.roblox.com/cloud/v2/users/{userId}/notifications`,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json", ["x-api-key"] = secret :: any },
			Body = body,
		})
	end)
	if not ok then
		-- (issue 5408) said, never silent: live could not ask at all, with web requests off in the place it was built from
		warnOnce(
			if string.find(tostring(response), "not enabled", 1, true)
				then "web requests are off in this place (HttpEnabled in default.project.json): no message can be sent"
				else "a message got no answer from Roblox: it is tried again later"
		)
		return "retry"
	end
	local reply = response :: any
	if reply.Success == true then
		return "sent"
	end
	local code = reply.StatusCode
	-- 429 is this player's daily limit or a busy API; 401 and 403 are the key's, not the player's.
	if
		type(code) == "number"
		and code >= 400
		and code < 500
		and code ~= 429
		and code ~= 401
		and code ~= 403
	then
		return "refused"
	end
	if code == 401 or code == 403 then
		warnOnce(
			`the Open Cloud key was refused (HTTP {code}): it needs user notification write access`
		)
	end
	return "retry"
end

local function send(userId: number, due: NotifyRules.Due): boolean
	local hotel = due.kind == NotifyRules.HOTEL_KIND
	local expedition = due.kind == NotifyRules.EXPEDITION_KIND
	local listed = NotifyRules.messageId(due.kind, game.GameId)
	local messageId = if listed ~= ""
		then listed
		elseif hotel or expedition then nil
		else ServerStorage:GetAttribute(MESSAGE_ATTRIBUTE)
	if type(messageId) ~= "string" or messageId == "" then
		warnOnce(
			if hotel
				then "no hotel_ready message id in NotifyRules.HOTEL_MESSAGE_IDS"
				elseif
					expedition
				then "no expedition_back message id in NotifyRules.EXPEDITION_MESSAGE_IDS"
				else `no message id: set the ServerStorage attribute {MESSAGE_ATTRIBUTE} to the notification's id`
		)
		return false
	end
	local category = if hotel
		then "hotel_ready"
		elseif expedition then "expedition_back"
		else "build_done"
	local parameters = if hotel or expedition
		then nil
		else { buildName = { string_value = BuildRules.ITEMS[due.item].name } }
	return post(userId, messageId, category, parameters) == "sent"
end

-- Claims one due message, so no other server sends it; true when this server got it. `short`: the claim takes the
-- entry's place, which makes it smaller: a full memory refuses one that grows. Only for an entry that never goes back.
local function claim(
	map: MemoryStoreSortedMap,
	key: string,
	jobId: string,
	short: boolean?
): boolean
	local ok, result = pcall(function()
		return map:UpdateAsync(key, function(value: any, sortKey: any)
			if type(value) ~= "table" or (value.claimedBy ~= nil and value.claimedBy ~= jobId) then
				return nil -- gone, or another server has it
			end
			if short then
				return { claimedBy = jobId }, sortKey
			end
			value.claimedBy = jobId
			return value, sortKey
		end, CLAIM_SECONDS)
	end)
	return ok and type(result) == "table" and (result :: any).claimedBy == jobId
end

-- When the last message to `key` went out (nil: none in NotifyRules.SENT_SECONDS).
local function lastSentOf(sentMap: MemoryStoreSortedMap, key: string): number?
	local okLast, last = pcall(function()
		return sentMap:GetAsync(key)
	end)
	return if okLast and type(last) == "number" then last else nil
end

-- (comeBackNotify) Sends the come back messages that are due, then queues each player's next day.
local function sendComeBacks()
	if not LiveFlags.isOn(NotifyRules.COMEBACK_FLAG) then
		return
	end
	local map = comeBackMap()
	local _, sentMap = maps()
	local now = os.time()
	local ok, items = pcall(function()
		return map:GetRangeAsync(Enum.SortDirection.Ascending, BATCH, nil, { sortKey = now + 1 })
	end)
	if not ok or type(items) ~= "table" then
		return
	end
	local messageId = NotifyRules.messageId(NotifyRules.COMEBACK_KIND, game.GameId)
	for _, item in items :: { any } do
		local key = item.key
		local userId = tonumber(key)
		local entry = NotifyRules.cleanComeBack(item.value)
		if type(key) ~= "string" or userId == nil or entry == nil then
			pcall(function()
				map:RemoveAsync(key)
			end)
			continue
		end
		local current: NotifyRules.ComeBack = entry
		if
			NotifyRules.comeBackDueAt(current) > now
			or Players:GetPlayerByUserId(userId)
			or not claim(map, key, game.JobId)
		then
			continue
		end
		-- WindowService pays the window cats only while strays is on: off, the spa earns nothing and the run ends.
		local coins = if LiveFlags.isOn(NotifyRules.STRAYS_FLAG)
			then NotifyRules.comeBackCoins(current)
			else 0
		local outcome: Outcome = "retry"
		if messageId == "" then
			warnOnce("no away_coins message id in NotifyRules.COMEBACK_MESSAGE_IDS")
		elseif coins > 0 and NotifyRules.canSend(lastSentOf(sentMap, key), now) then
			outcome = post(userId, messageId, NotifyRules.COMEBACK_KIND, {
				coins = { string_value = NotifyRules.coinsText(coins) },
			})
			if outcome == "sent" then
				pcall(function()
					sentMap:SetAsync(key, now, NotifyRules.SENT_SECONDS)
				end)
			end
		end
		local nextEntry = if outcome == "refused" or coins <= 0
			then nil
			else NotifyRules.comeBackNext(current)
		pcall(function()
			if nextEntry == nil then
				map:RemoveAsync(key)
			else
				local dueAt = NotifyRules.comeBackDueAt(nextEntry)
				map:SetAsync(
					key,
					nextEntry,
					math.max(60, dueAt - now + NotifyRules.DAY_SECONDS),
					dueAt
				)
			end
		end)
	end
end

-- (comeBackReal) Sends what `entry` says, when it may go. Returns the player's next message, nil when there is none.
local function sayDaily(
	key: string,
	userId: number,
	entry: ComeBackRules.Entry,
	now: number
): ComeBackRules.Entry?
	local _, sentMap = maps()
	local message = ComeBackRules.message(entry, LiveFlags.isOn)
	local messageId = if message then NotifyRules.messageId(message.kind, game.GameId) else ""
	if message == nil or messageId == "" then
		return nil -- nothing waits for them any more, or it has no text
	end
	local lastSent = lastSentOf(sentMap, key)
	local outcome: Outcome = "retry"
	if lastSent == nil or now >= lastSent + ComeBackRules.GAP_SECONDS then
		outcome = post(userId, messageId, message.kind, {
			[message.parameter] = { string_value = message.value },
		})
		EventTallyService.add("come_back", { outcome :: string, message.kind }, "")
		if outcome == "sent" then
			lastSent = now
			entry.said = message.value
			pcall(function()
				sentMap:SetAsync(key, now, NotifyRules.SENT_SECONDS)
			end)
			if stored() then
				pcall(function()
					saidMap():SetAsync(key, ComeBackRules.packSaid(entry), NotifyRules.SENT_SECONDS)
				end)
			end
		end
		print(`[NotifyService] daily message {outcome}: {message.kind}, day {entry.day}`)
	end
	if outcome == "refused" then
		return nil
	end
	return ComeBackRules.following(entry, now, lastSent, outcome == "retry")
end

-- (comeBackReal) Sends the daily messages in the queue that are due, then keeps each player's next day.
local function sendDailies()
	local map = dailyMap()
	local now = os.time()
	local ok, items = pcall(function()
		return map:GetRangeAsync(Enum.SortDirection.Ascending, BATCH, nil, { sortKey = now + 1 })
	end)
	if not ok or type(items) ~= "table" then
		return
	end
	for _, item in items :: { any } do
		local key = item.key
		local userId = tonumber(key)
		local entry = ComeBackRules.clean(item.value)
		if type(key) ~= "string" or userId == nil or entry == nil then
			pcall(function()
				map:RemoveAsync(key)
			end)
			continue
		end
		if
			ComeBackRules.dueAt(entry) > now
			or Players:GetPlayerByUserId(userId)
			or not claim(map, key, game.JobId, stored())
		then
			continue
		end
		local nextEntry = sayDaily(key, userId, entry, now)
		if nextEntry then
			keepDaily(key, nextEntry, now)
		end
		if nextEntry == nil or stored() then
			pcall(function()
				map:RemoveAsync(key)
			end)
		end
	end
end

-- (comeBackStore) What the player's save says to tell them at `now`. Second: when to look again instead, for one who
-- was back since, or whose save could not be read. Neither: nothing more to tell them.
local function dueEntry(userId: number, now: number): (ComeBackRules.Entry?, number?)
	local ok, raw = pcall(function()
		return (saveStore():GetAsync(DataService.KEY_PREFIX .. userId))
	end)
	if not ok then
		return nil, now + ComeBackRules.RETRY_SECONDS
	end
	local data = if type(raw) == "table" then (raw :: any).Data else nil
	local save = if type(data) == "table" then SaveSchema.migrate(data, now) else nil
	local leftAt = if save then NotifyRules.cleanTime(save.lastSeen) else nil
	if save == nil or leftAt == nil then
		return nil, nil
	end
	local day = math.floor((now - leftAt) / NotifyRules.DAY_SECONDS)
	if day < 1 then
		return nil, math.min(leftAt, now) + NotifyRules.DAY_SECONDS
	elseif day > NotifyRules.COMEBACK_DAYS then
		return nil, nil
	end
	return dailyEntry(save, leftAt, day, now, save.playSeconds), nil
end

-- (comeBackStore) Sends the daily messages that are due. The claim moves a player's time on by a day, and only the
-- server that finds the time it read gets it: one that stops halfway costs that day's message and never sends two.
local function sendStored()
	local now = os.time()
	local ok, items = pcall(function()
		return dueStore():GetSortedAsync(true, DUE_BATCH, 1, now):GetCurrentPage()
	end)
	if not ok or type(items) ~= "table" then
		return
	end
	for _, item in items :: { any } do
		local key: string, dueAt: number = item.key, item.value
		local userId = tonumber(key)
		local mine = false
		local claimed = pcall(function()
			dueStore():UpdateAsync(key, function(held: any)
				mine = held == dueAt
				return (if mine then now + ComeBackRules.GAP_SECONDS else nil) :: any
			end)
		end)
		if not claimed or not mine then
			continue
		end
		local entry: ComeBackRules.Entry?, again: number? = nil, nil
		if userId ~= nil and Players:GetPlayerByUserId(userId) == nil then -- one who is here is queued as they leave
			entry, again = dueEntry(userId, now)
		end
		if entry then
			-- one an older server queued as well would be a second message
			pcall(function()
				dailyMap():RemoveAsync(key)
			end)
		end
		local nextEntry = if entry and userId then sayDaily(key, userId, entry, now) else nil
		local nextAt = if nextEntry then ComeBackRules.dueAt(nextEntry) else again
		pcall(function()
			if nextAt then
				dueStore():SetAsync(key, math.floor(nextAt))
			else
				dueStore():RemoveAsync(key)
			end
		end)
	end
end

-- (comeBackReal) The player is back: their queue entry goes, and what the last message named is held against what this
-- join pays, for our own count (EventTallyRules, come_back).
local function endDaily(player: Player)
	local map, key = dailyMap(), tostring(player.UserId)
	local ok, raw = pcall(function()
		return map:GetAsync(key)
	end)
	pcall(function()
		map:RemoveAsync(key)
	end)
	local entry = if ok then ComeBackRules.clean(raw) else nil
	if stored() then
		pcall(function()
			dueStore():RemoveAsync(key)
		end)
		if entry == nil or entry.said == nil then
			local said: unknown = nil
			pcall(function()
				said = saidMap():GetAsync(key)
			end)
			entry = ComeBackRules.unpackSaid(said)
			if entry then
				pcall(function()
					saidMap():RemoveAsync(key)
				end)
			end
		end
	end
	if entry == nil or entry.said == nil or not LiveFlags.isOn(AwayRules.FLAG) then
		return -- with awayCoins off nothing shows what the helpers paid
	end
	local paid = false
	for _ = 1, PAID_SECONDS do -- looked at each second: a gift taken at once waits no more
		local coins = player:GetAttribute(AwayRules.ATTRIBUTE)
		local ready = player:GetAttribute(CheckinRules.READY_ATTRIBUTE)
		local days = player:GetAttribute(CheckinRules.DAYS_ATTRIBUTE)
		paid = ComeBackRules.keeps(
			entry,
			if type(coins) == "number" then coins else nil,
			if type(ready) == "number" then ready else nil,
			if type(days) == "number" then days else 0,
			LiveFlags.isOn
		)
		if paid or player.Parent ~= Players then
			break
		end
		task.wait(1)
	end
	if paid or player.Parent == Players then
		EventTallyService.add("come_back", { "joined", if paid then "as_said" else "differs" }, "")
	end
end

-- (comeBackNotify) A join from one of these messages: log which kind brought the player back.
local function logJoin(player: Player)
	if not LiveFlags.isOn(NotifyRules.COMEBACK_FLAG) then
		return
	end
	local ok, data = pcall(function()
		return player:GetJoinData()
	end)
	local launch: unknown = if ok and type(data) == "table" then (data :: any).LaunchData else nil
	if
		type(launch) == "string"
		and (
			launch == NotifyRules.COMEBACK_KIND
			or launch == NotifyRules.GIFT_KIND
			or launch == "build_done"
			or launch == "hotel_ready"
			or launch == "expedition_back"
			or launch == NotifyRules.EVENT_KIND
		)
	then
		local category: string = launch
		Telemetry.event(player, "notify_join", 1, { category })
	end
end

-- (eventNotify) Sends the event start messages that are due: claimed first, one a day per player, none more than an
-- hour after the start. A player Roblox will not deliver to (not opted in) is dropped. (eventDing) One that is too
-- late, or whose player had a message today already, moves to a later event.
local function sendEvents()
	if not LiveFlags.isOn(NotifyRules.EVENT_FLAG) then
		return
	end
	local messageId = NotifyRules.messageId(NotifyRules.EVENT_KIND, game.GameId)
	if messageId == "" then
		warnOnce("no event_next message id in NotifyRules.EVENT_MESSAGE_IDS")
		return
	end
	local map = eventMap()
	local _, sentMap = maps()
	local now = os.time()
	local ok, items = pcall(function()
		return map:GetRangeAsync(Enum.SortDirection.Ascending, BATCH, nil, { sortKey = now + 1 })
	end)
	if not ok or type(items) ~= "table" then
		return
	end
	for _, item in items :: { any } do
		local key = item.key
		local userId = tonumber(key)
		local entry = NotifyRules.cleanEvent(item.value)
		if type(key) ~= "string" or userId == nil or entry == nil then
			pcall(function()
				map:RemoveAsync(key)
			end)
			continue
		end
		local due: NotifyRules.EventDue = entry
		if Players:GetPlayerByUserId(userId) or not claim(map, key, game.JobId) then
			continue
		end
		local lastSent = lastSentOf(sentMap, key)
		local outcome: Outcome = "retry"
		local later: NotifyRules.EventDue? = nil
		if NotifyRules.eventSendable(due, now) and NotifyRules.canSend(lastSent, now) then
			outcome = post(userId, messageId, "event_next", nil)
			if outcome == "sent" then
				pcall(function()
					sentMap:SetAsync(key, now, NotifyRules.SENT_SECONDS)
				end)
			end
			if LiveFlags.isOn(NotifyRules.DING_FLAG) then
				print(`[NotifyService] event message {outcome}: {due.id}`)
			end
		elseif LiveFlags.isOn(NotifyRules.DING_FLAG) and due.leftAt ~= nil then
			later = nextEvent(now, due.leftAt, lastSent)
		end
		-- sent, refused or too late: done. A send that failed for Roblox's own daily limit or a busy API is dropped too.
		pcall(function()
			if later == nil then
				map:RemoveAsync(key)
			else
				map:SetAsync(
					key,
					later,
					NotifyRules.eventKeep(later, now, eventWithin()),
					later.startsAt
				)
			end
		end)
	end
end

local function sendDue()
	if ComeBackRules.on(LiveFlags.isOn) then
		sendDailies()
		if stored() then
			sendStored()
		end
	else
		sendComeBacks()
	end
	sendEvents()
	if not LiveFlags.isOn(FLAG) then
		return
	end
	local map, sentMap = maps()
	local now = os.time()
	local ok, items = pcall(function()
		return map:GetRangeAsync(Enum.SortDirection.Ascending, BATCH, nil, { sortKey = now + 1 })
	end)
	if not ok or type(items) ~= "table" then
		return
	end
	for _, entry in items :: { any } do
		local key = entry.key
		local userId = tonumber(key)
		local due = NotifyRules.cleanDue(entry.value)
		if type(key) ~= "string" or userId == nil or due == nil then
			pcall(function()
				map:RemoveAsync(key)
			end)
			continue
		end
		if
			due.endsAt > now
			or Players:GetPlayerByUserId(userId)
			or not claim(map, key, game.JobId)
		then
			continue
		end
		-- (buildInstant, issue 4734) a build's message (no kind) queued before the switch went on is dropped unsent
		local stale = due.kind == nil and BuildRules.allNow(LiveFlags.isOn)
		if
			not stale
			and NotifyRules.canSend(lastSentOf(sentMap, key), now)
			and send(userId, due)
		then
			pcall(function()
				sentMap:SetAsync(key, now, NotifyRules.SENT_SECONDS)
			end)
		end
		pcall(function()
			map:RemoveAsync(key)
		end)
	end
end

function NotifyService.Init(_services: { [string]: any }) end

-- (bellReal, issue 3052) Tells every client once whether this server can send the build finished message: the
-- message id send() would use and the experience secret both found. The pill's bell reads it (NotifyRules.bellOffered).
local function publishReady()
	local listed = NotifyRules.messageId(nil, game.GameId)
	local messageId = if listed ~= "" then listed else ServerStorage:GetAttribute(MESSAGE_ATTRIBUTE)
	local hasKey = pcall(function()
		return HttpService:GetSecret(SECRET_NAME)
	end)
	ReplicatedStorage:SetAttribute(
		NotifyRules.READY_ATTRIBUTE,
		NotifyRules.canSendBuild(messageId, hasKey)
	)
	ReplicatedStorage:SetAttribute(
		NotifyRules.EVENT_READY_ATTRIBUTE,
		NotifyRules.canSendEvent(game.GameId, hasKey)
	)
	ReplicatedStorage:SetAttribute(
		ComeBackRules.READY_ATTRIBUTE,
		ComeBackRules.ready(game.GameId, hasKey)
	)
end

function NotifyService.Start()
	publishReady()
	NetService.on("ReportOptIn", { perSecond = 1, burst = 2 }, onReportOptIn)
	DataService.beforeRelease(queueAtLeave)
	DataService.onLoaded:Connect(function(player: Player)
		if LiveFlags.isOn(FLAG) then
			unqueue(player)
		end
		if LiveFlags.isOn(NotifyRules.EVENT_FLAG) then
			local map = eventMap()
			pcall(function()
				map:RemoveAsync(tostring(player.UserId))
			end)
		end
		if LiveFlags.isOn(NotifyRules.COMEBACK_FLAG) then
			local map = comeBackMap()
			pcall(function()
				map:RemoveAsync(tostring(player.UserId))
			end)
			if ComeBackRules.on(LiveFlags.isOn) then
				task.spawn(endDaily, player)
			end
			logJoin(player)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			sendDue()
		end
	end)
end

return NotifyService
