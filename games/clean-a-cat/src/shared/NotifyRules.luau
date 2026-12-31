--!strict
-- NotifyRules: the pure rules of the build finished notification (#38), behind the LiveFlags switch
-- `longBuildOffer`. The bell ("Tell me when it's done") shows beside a running build of LONG_SECONDS or more;
-- only a tap on it asks Roblox to show the opt-in prompt. When the player leaves with a long build running, the
-- server queues one message for the moment the last of their long builds finishes, and sends at most one a day.
-- Pure, so tests/specs/NotifyRules.spec.luau covers it; NotifyService and BuildBoardController use it.
-- (switch comeBackNotify, issue 2298) The daily come back message: see COMEBACK_FLAG below.
local BuildRules = require(script.Parent.BuildRules)
local DayRules = require(script.Parent.DayRules)
local EventRules = require(script.Parent.EventRules)
local ExpeditionRules = require(script.Parent.ExpeditionRules)
local Wallet = require(script.Parent.Wallet)
local WindowRules = require(script.Parent.WindowRules)

local NotifyRules = {}

NotifyRules.LONG_SECONDS = BuildRules.LONG_SECONDS -- a build this long or longer gets the bell
NotifyRules.DAY_SECONDS = 86400
-- How long a player's last send is kept: longer than canSend (the same UTC day) and ComeBackRules.GAP_SECONDS ask for.
NotifyRules.SENT_SECONDS = 25 * 3600
-- The notification string's asset id per experience (game.GameId). The notify-key workflow's `string` action makes
-- the build_done string and prints its id (or Creator Hub > the game > Engagement > Notifications > ⋯ > Copy Asset
-- ID). Not secret. "" until it is made; NotifyService falls back to the ServerStorage attribute NotifyMessageId,
-- then sends nothing.
NotifyRules.MESSAGE_IDS = table.freeze({
	[10778775478] = "c0b0f489-64ff-6c46-817b-cff6ded5c9c5", -- Clean-a-Cat-Dev: build_done, made 2026-11-26
	[10778773655] = "54c5b8c0-d49c-584b-ad9f-98693c5861cf", -- Clean a Cat: build_done, made 2026-12-15 (Derek's word)
}) :: { [number]: string }
NotifyRules.MAX_WAIT_SECONDS = 30 * 86400 -- a queued message older than this is dropped (MemoryStore keeps 45 days)
-- What the client reports about the opt-in prompt (notify_opt_in): the bell tapped and the prompt shown, the
-- prompt closed, or Roblox would not show the prompt (not eligible, or already opted in): they see the come back
-- line instead.
NotifyRules.RESULTS = table.freeze({ "shown", "closed", "cannot_prompt" })

-- A queued message: the long build `item` that finishes at `endsAt`, or with `kind` HOTEL_KIND the Cat Hotel's guests
-- (item is then HOTEL_ITEM).
export type Due = { item: string, endsAt: number, kind: string? }

-- (switch hotelNotify, issue 1049) "Your hotel guests are ready to check out": queued when the player leaves with
-- guests still asleep, for the moment the last of them is ready. Same queue, same once-a-day cap and same 13 and over
-- opt in as build_done; when both are due, the one that comes first is sent. Needs longBuildOffer and catHotel too.
NotifyRules.HOTEL_FLAG = "hotelNotify"
NotifyRules.HOTEL_KIND = "hotel"
NotifyRules.HOTEL_ITEM = "CatHotel" -- HotelRules.ID
-- The hotel_ready string's id per experience (notify-key workflow, action string, string_name hotel_ready).
NotifyRules.HOTEL_MESSAGE_IDS = table.freeze({
	[10778775478] = "f4123f33-8045-fa43-8ee1-29226d8d5f88", -- Clean-a-Cat-Dev: hotel_ready, made 2026-11-27
	[10778773655] = "59291f45-1c76-3349-9dc8-5ad3bcfbecd9", -- Clean a Cat: hotel_ready, made 2026-12-15 (Derek's word)
}) :: { [number]: string }

-- (switch expeditionNotify, issue 3655) "Your pets are back from their expedition!": queued when the player leaves with
-- a Hard or Extreme crew away (2 h and 8 h; Easy and Medium are back too soon to need one), for the moment the last of
-- those crews is back. Same queue, once a day cap and opt in as hotel_ready; the one that comes first is sent. Needs
-- longBuildOffer and hotelExpeditions too. The item is the expedition's key.
NotifyRules.EXPEDITION_FLAG = "expeditionNotify"
NotifyRules.EXPEDITION_KIND = "expedition"
NotifyRules.EXPEDITION_KEYS = table.freeze({ hard = true, extreme = true }) :: { [string]: boolean }
-- The expedition_back string's id per experience (notify-key workflow, action string, string_name expedition_back).
-- "" until it is made: nothing is sent. Live's waits for Derek's word.
NotifyRules.EXPEDITION_MESSAGE_IDS = table.freeze({
	[10778775478] = "d91771d9-6a2d-e74f-be97-a3de1708a476", -- Clean-a-Cat-Dev: expedition_back, made 2026-12-20
	[10778773655] = "", -- Clean a Cat: waits for Derek's word
}) :: { [number]: string }

-- (switch comeBackNotify, issue 2298) "Your spa earned {coins} coins while you were away!": Derek, 2026-12-08: "send it
-- every single day for you've earned this much, come back to the game". A player who leaves with cats in the display
-- window gets one a day, a day after leaving and each day after, for COMEBACK_DAYS days, then nothing until they come
-- back; coming back removes it. The number is the window cats' tips the player really gets on return
-- (WindowRules.tips, capped at the window's hour, the only coins a spa earns while away since the tip jar went,
-- issue 2311), so it never says more than is paid. A spa with no window cats earns nothing away: no message.
-- Its own queue (NotifyService), the same claim and the same once a day cap as build_done and hotel_ready, so a
-- player never gets two in one day; a day that already had one moves on to the next.
NotifyRules.COMEBACK_FLAG = "comeBackNotify"
NotifyRules.COMEBACK_KIND = "comeBack" -- also the analytics category and the join's launch data
NotifyRules.COMEBACK_DAYS = 7
NotifyRules.STRAYS_FLAG = "strays" -- WindowService's switch: the window cats earn only while it is on
-- The away_coins string's id per experience (notify-key workflow, action string, string_name away_coins). "" until
-- it is made: nothing is sent.
NotifyRules.COMEBACK_MESSAGE_IDS = table.freeze({
	[10778775478] = "2dedb67c-5a01-f542-9837-49c266d3ea04", -- Clean-a-Cat-Dev: away_coins, made 2026-12-29
	[10778773655] = "ede68cdd-0063-1540-a1a9-b5bdb9b8ed36", -- Clean a Cat: away_coins, made 2026-12-29 (Derek's word)
}) :: { [number]: string }

-- (switch comeBackReal, issue 5299) "Your free gift is ready in Clean a Cat: {gift}!": the come back message of a player
-- with no helper (ComeBackRules). Also the launch data and the analytics category. The gift_ready string's id per
-- experience (notify-key workflow, string_name gift_ready); "" until it is made: nothing is queued.
NotifyRules.GIFT_KIND = "gift_ready"
NotifyRules.GIFT_MESSAGE_IDS = table.freeze({
	[10778775478] = "9c47bf42-4f15-df46-923d-240b23193933", -- Clean-a-Cat-Dev: gift_ready, made 2026-12-29
	[10778773655] = "e168579d-e6cf-484c-82b1-667b9d3a44e2", -- Clean a Cat: gift_ready, made 2026-12-29 (Derek's word)
}) :: { [number]: string }

-- A queued come back message: the player left at `leftAt` with `residents` window cats; this is message `day`
-- (1 to COMEBACK_DAYS), due at leftAt + day days.
export type ComeBack = { leftAt: number, residents: number, day: number }

-- (switch eventAsk) The event message: "the next event starts". Its string id per experience (notify-key workflow,
-- string_name event_next). "" until it is made, so Suds's event ask (NotifyAskRules.EVENT_FLAG) is never offered:
-- it must not promise a message nothing can send. NotifyService sets EVENT_READY_ATTRIBUTE once at start.
NotifyRules.EVENT_MESSAGE_IDS = table.freeze({
	[10778775478] = "a9b975ce-176c-cd44-aabb-eb7688c68c8d", -- Clean-a-Cat-Dev: event_next, made 2026-12-16
	[10778773655] = "5672424f-76c9-f940-9f22-ae6358fa7be7", -- Clean a Cat: event_next, made 2026-12-22 (Derek's word)
}) :: { [number]: string }
NotifyRules.EVENT_READY_ATTRIBUTE = "NotifyEventReady"

-- (switch eventNotify, issue 3407) "A new event is starting": queued for a player who saw the event ask when they
-- leave, due when the next event starts. Its own queue (NotifyService), the same claim and once a day cap as the other
-- messages. Roblox delivers only to opted in players; for anyone else the call is refused and the entry dropped.
-- Needs liveEvents (the event list) or eventDing (below) too. An event that started more than EVENT_GRACE_SECONDS ago is dropped unsent.
NotifyRules.EVENT_FLAG = "eventNotify"
NotifyRules.EVENT_KIND = "event" -- also the launch data, the analytics category is event_next
NotifyRules.EVENT_GRACE_SECONDS = 3600
-- (eventDing) `endsAt`: when a day event is over; `leftAt`: when the player left. Neither is set with eventDing off.
export type EventDue = { id: string, startsAt: number, endsAt: number?, leftAt: number? }

-- (switch eventDing, issue 4028) The events players really see. eventNotify read only the parked live events list
-- (liveEvents), so nothing was ever queued. With eventDing on the message is for the next day event (DayRules) or
-- dated event (Winter Bells, the live events list) to start: see eventPick. One message per visit, sent only while
-- that event runs. A message found too late (no server was open), or on a day that already had one, moves to a later
-- event instead of being lost, until EVENT_KEEP_SECONDS after the player left.
NotifyRules.DING_FLAG = "eventDing"
NotifyRules.EVENT_KEEP_SECONDS = 2 * 86400
export type EventStart = { id: string, start: number, ends: number? }

-- (switch bellReal, issue 3052) The bell on a long build's pill promises the build finished message, so it shows only
-- where this server can send one. NotifyService sets the ReplicatedStorage attribute READY_ATTRIBUTE once at start:
-- true when it found a build_done message id for this experience and the Open Cloud key (its experience secret).
-- Live had the bell for days with neither (QA pass, issue 3046): a player said yes to Roblox's prompt and no message
-- ever came. With the switch off the bell shows as before.
NotifyRules.READY_FLAG = "bellReal"
NotifyRules.READY_ATTRIBUTE = "NotifyBuildReady"

-- Whether the server can send the event message: its id and the key both found.
function NotifyRules.canSendEvent(gameId: number, hasKey: boolean): boolean
	local id = NotifyRules.EVENT_MESSAGE_IDS[gameId]
	return hasKey and type(id) == "string" and id ~= ""
end

-- Whether an event message can come at all with the switches as they are: the sender on, and a list of events on that
-- it reads. Suds's event ask needs it (NotifyAskRules.offered), so turning eventDing off also takes back the ask.
function NotifyRules.eventComing(isOn: (flag: string) -> boolean): boolean
	return isOn(NotifyRules.EVENT_FLAG)
		and (isOn(EventRules.FLAG) or (isOn(NotifyRules.DING_FLAG) and isOn(DayRules.FLAG)))
end

-- Whether the server can send a build finished message: a message id and the key both found.
function NotifyRules.canSendBuild(messageId: unknown, hasKey: boolean): boolean
	return hasKey and type(messageId) == "string" and messageId ~= ""
end

-- Whether the pill's bell may show: always with bellReal off (`needs` false), else only once the server said it can
-- send (`ready`: the READY_ATTRIBUTE value, nil until it arrives).
function NotifyRules.bellOffered(needs: boolean, ready: unknown): boolean
	return not needs or ready == true
end

-- (switch notifyReal, issue 3052) The same rule for every other offer of a message: Suds's notification ask
-- (NotifyAskRules.offered, decided on the server in NotifyAskService) and the old Builds board's bell
-- (BuildBoardController, bellOffered with this switch as `needs`). bellReal covered only the pill's bell.
NotifyRules.REAL_FLAG = "notifyReal"

-- The string id for `kind` (nil: build_done) in experience `gameId`, or "" when it is not made yet.
function NotifyRules.messageId(kind: string?, gameId: number): string
	local ids = if kind == NotifyRules.HOTEL_KIND
		then NotifyRules.HOTEL_MESSAGE_IDS
		elseif kind == NotifyRules.EXPEDITION_KIND then NotifyRules.EXPEDITION_MESSAGE_IDS
		elseif kind == NotifyRules.COMEBACK_KIND then NotifyRules.COMEBACK_MESSAGE_IDS
		elseif kind == NotifyRules.GIFT_KIND then NotifyRules.GIFT_MESSAGE_IDS
		elseif kind == NotifyRules.EVENT_KIND then NotifyRules.EVENT_MESSAGE_IDS
		else NotifyRules.MESSAGE_IDS
	return ids[gameId] or ""
end

-- (switch notifySure, issue 4447) A hotel or expedition message only counts when experience `gameId` has its text:
-- before it, an expedition that ended first won over the build in NotifyRules.first, had no text in the live game, and
-- the player got neither message. A build message always counts (its text can also come from a ServerStorage attribute).
NotifyRules.SURE_FLAG = "notifySure"

function NotifyRules.sendable(due: Due?, gameId: number): Due?
	if due == nil or due.kind == nil or NotifyRules.messageId(due.kind, gameId) ~= "" then
		return due
	end
	return nil
end

-- The event message to queue for a player leaving with `asked` (they saw the event ask) when `next` starts after
-- `now`; nil when they never saw the ask or no event is coming.
function NotifyRules.eventAtLeave(
	next: { id: string, start: number }?,
	asked: boolean,
	now: number
): EventDue?
	if next == nil or not asked or not (next.start > now) then
		return nil
	end
	return { id = next.id, startsAt = next.start }
end

local function utcDay(at: number): number
	return math.floor(at / NotifyRules.DAY_SECONDS)
end

-- (eventDing) The event a player who left at `leftAt` is told about, picked at `now`; nil when none is coming or it
-- starts too long after they left. `dayAfter(at)` is the first day event to start after `at` (DayService.nextStart),
-- `dated` the next dated event, `otherAt` when the player's one other message of the day goes out or went out (a
-- finished build, or the last one sent).
--   A player gets one message a day, so a day event on the same UTC day as `otherAt` gives way: the first day event of
--   the day after is picked instead, and both messages arrive.
--   A dated event is the bigger news: it is picked over a day event on its own UTC day.
--   (comeBackReal) `within`: only an event that starts at most this many seconds after the leave, dated ones too.
function NotifyRules.eventPick(
	now: number,
	leftAt: number,
	dayAfter: (after: number) -> EventStart?,
	dated: EventStart?,
	otherAt: number?,
	within: number?
): EventDue?
	if within ~= nil and dated ~= nil and dated.start > leftAt + within then
		dated = nil
	end
	local found = dayAfter(now)
	if found ~= nil and otherAt ~= nil and utcDay(found.start) == utcDay(otherAt) then
		found = dayAfter((utcDay(otherAt) + 1) * NotifyRules.DAY_SECONDS - 1)
	end
	if found ~= nil and found.start > leftAt + (within or NotifyRules.EVENT_KEEP_SECONDS) then
		found = nil
	end
	if
		dated ~= nil
		and dated.start > now
		and (found == nil or utcDay(dated.start) <= utcDay(found.start))
	then
		found = dated
	end
	if found == nil or not (found.start > now) then
		return nil
	end
	return { id = found.id, startsAt = found.start, endsAt = found.ends, leftAt = leftAt }
end

-- How long a queued event message is kept in the MemoryStore from `now`: with `leftAt` long enough to move to a later
-- event (one that starts at most `within` after the leave, as eventPick's), else until the grace after its start is over.
function NotifyRules.eventKeep(entry: EventDue, now: number, within: number?): number
	local last = entry.startsAt + NotifyRules.EVENT_GRACE_SECONDS
	if entry.leftAt ~= nil then
		local longest = if within
			then within + NotifyRules.EVENT_GRACE_SECONDS
			else NotifyRules.EVENT_KEEP_SECONDS
		last = math.max(last, entry.leftAt + longest)
	end
	return math.clamp(last - now, 60, NotifyRules.MAX_WAIT_SECONDS)
end

-- A finite number, or nil.
function NotifyRules.cleanTime(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or math.abs(raw) == math.huge then
		return nil
	end
	return raw
end

-- A queued event message read back from the MemoryStore, checked: a plain event id and a real start time.
function NotifyRules.cleanEvent(raw: unknown): EventDue?
	if type(raw) ~= "table" then
		return nil
	end
	local entry = raw :: { [string]: unknown }
	local id, startsAt = entry.id, entry.startsAt
	if type(id) ~= "string" or #id < 1 or #id > 40 or string.find(id, "^[%w_%-]+$") == nil then
		return nil
	end
	if type(startsAt) ~= "number" or startsAt ~= startsAt or math.abs(startsAt) == math.huge then
		return nil
	end
	return {
		id = id,
		startsAt = startsAt,
		endsAt = NotifyRules.cleanTime(entry.endsAt),
		leftAt = NotifyRules.cleanTime(entry.leftAt),
	}
end

-- Whether a queued event message is sent at `now`: it has started, not more than the grace ago, and is not over.
function NotifyRules.eventSendable(entry: EventDue, now: number): boolean
	return entry.startsAt <= now
		and now - entry.startsAt <= NotifyRules.EVENT_GRACE_SECONDS
		and (entry.endsAt == nil or now < entry.endsAt)
end

-- The first come back message for a player leaving at `now` with `residents` window cats, or nil when the spa earns
-- nothing while they are away.
function NotifyRules.comeBackAtLeave(residents: number, now: number): ComeBack?
	local count = math.min(math.floor(residents), WindowRules.CUSHIONS)
	if not (count > 0) then
		return nil
	end
	return { leftAt = now, residents = count, day = 1 }
end

-- When `entry` is due.
function NotifyRules.comeBackDueAt(entry: ComeBack): number
	return entry.leftAt + entry.day * NotifyRules.DAY_SECONDS
end

-- The message after `entry` (sent or skipped), or nil after the last day.
function NotifyRules.comeBackNext(entry: ComeBack): ComeBack?
	if entry.day >= NotifyRules.COMEBACK_DAYS then
		return nil
	end
	return { leftAt = entry.leftAt, residents = entry.residents, day = entry.day + 1 }
end

-- The coins the player gets if they come back when `entry` is due: what WindowService pays on load.
function NotifyRules.comeBackCoins(entry: ComeBack): number
	return WindowRules.tips(entry.residents, entry.day * NotifyRules.DAY_SECONDS, true)
end

-- The {coins} parameter for `coins`, as the coin pill writes it.
function NotifyRules.coinsText(coins: number): string
	return Wallet.format(coins)
end

-- A queued come back message read back from the MemoryStore, checked: whole numbers in range, a real leave time.
function NotifyRules.cleanComeBack(raw: unknown): ComeBack?
	if type(raw) ~= "table" then
		return nil
	end
	local entry = raw :: { [string]: unknown }
	local leftAt, residents, day = entry.leftAt, entry.residents, entry.day
	if type(leftAt) ~= "number" or leftAt ~= leftAt or math.abs(leftAt) == math.huge then
		return nil
	end
	if
		type(residents) ~= "number"
		or residents % 1 ~= 0
		or residents < 1
		or residents > WindowRules.CUSHIONS
	then
		return nil
	end
	if type(day) ~= "number" or day % 1 ~= 0 or day < 1 or day > NotifyRules.COMEBACK_DAYS then
		return nil
	end
	return { leftAt = leftAt, residents = residents, day = day }
end

-- The hotel message to queue at `now`: when the last stay of `stays` (HotelRules.cleanStays) ends, or nil when no
-- guest is still asleep.
function NotifyRules.hotelDueAtLeave(stays: { [string]: any }, now: number): Due?
	local last: number? = nil
	for _, stay in stays do
		local endsAt: number = stay.endsAt
		if endsAt > now and (last == nil or endsAt > last) then
			last = endsAt
		end
	end
	if last == nil then
		return nil
	end
	return { item = NotifyRules.HOTEL_ITEM, endsAt = last, kind = NotifyRules.HOTEL_KIND }
end

-- The expedition message to queue at `now`: when the last Hard or Extreme crew of `crews` (ExpeditionRules.clean's
-- crews) is back, or nil when none is still away.
function NotifyRules.expeditionDueAtLeave(
	crews: { [string]: ExpeditionRules.Crew },
	now: number
): Due?
	local due: Due? = nil
	for _, crew in crews do
		if NotifyRules.EXPEDITION_KEYS[crew.key] and crew.endsAt > now then
			local current = due
			if current == nil or crew.endsAt > current.endsAt then
				due =
					{ item = crew.key, endsAt = crew.endsAt, kind = NotifyRules.EXPEDITION_KIND } :: Due
			end
		end
	end
	return due
end

-- Of two messages to queue, the one that comes first (only one is queued per player).
function NotifyRules.first(a: Due?, b: Due?): Due?
	if a == nil then
		return b
	end
	if b == nil then
		return a
	end
	return if b.endsAt < a.endsAt then b else a
end

-- True when `item` gets the bell.
function NotifyRules.isLong(item: string): boolean
	local entry = BuildRules.ITEMS[item]
	return entry ~= nil and entry.seconds >= NotifyRules.LONG_SECONDS
end

-- The one message to queue when the player leaves at `now`: the long build that finishes last, or nil when no
-- long build is still running.
function NotifyRules.dueAtLeave(builds: { [string]: BuildRules.Build }, now: number): Due?
	local due: Due? = nil
	for _, build in builds do
		if NotifyRules.isLong(build.item) and build.endsAt > now then
			local current = due
			if current == nil or build.endsAt > current.endsAt then
				due = { item = build.item, endsAt = build.endsAt, kind = nil } :: Due
			end
		end
	end
	return due
end

-- At most one message a day (UTC days): true when nothing was sent on `now`'s day.
function NotifyRules.canSend(lastSent: number?, now: number): boolean
	if lastSent == nil then
		return true
	end
	local day = NotifyRules.DAY_SECONDS
	return math.floor(lastSent / day) ~= math.floor(now / day)
end

-- The line players see instead of the bell when they cannot get notifications: whole hours, rounded up, so it
-- never counts down in front of them. No pressure words.
function NotifyRules.comeBackText(secondsLeft: number): string
	local hours = math.max(1, math.ceil(secondsLeft / 3600))
	return `Ready in {hours} h. Come back to see it!`
end

-- A queued message read back from the MemoryStore, checked: a known long item with a real end time.
function NotifyRules.cleanDue(raw: unknown): Due?
	if type(raw) ~= "table" then
		return nil
	end
	local entry = raw :: { [string]: unknown }
	local item = entry.item
	local endsAt = entry.endsAt
	local kind = entry.kind
	if type(endsAt) ~= "number" or endsAt ~= endsAt or math.abs(endsAt) == math.huge then
		return nil
	end
	if kind == NotifyRules.HOTEL_KIND then
		if item ~= NotifyRules.HOTEL_ITEM then
			return nil
		end
		return { item = NotifyRules.HOTEL_ITEM, endsAt = endsAt, kind = NotifyRules.HOTEL_KIND }
	end
	if kind == NotifyRules.EXPEDITION_KIND then
		if type(item) ~= "string" or not NotifyRules.EXPEDITION_KEYS[item] then
			return nil
		end
		return { item = item, endsAt = endsAt, kind = NotifyRules.EXPEDITION_KIND }
	end
	if kind ~= nil or type(item) ~= "string" or not NotifyRules.isLong(item) then
		return nil
	end
	return { item = item, endsAt = endsAt }
end

return table.freeze(NotifyRules)
