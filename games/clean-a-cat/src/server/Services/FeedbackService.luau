--!strict
-- FeedbackService: "Send feedback" in Settings (FeedbackRules, issue 1081), behind the switch feedback.
-- SendFeedback(choice, note?): FeedbackRules.PER_VISIT times a UTC day on this server; the choice must be one
-- of FeedbackRules.CHOICES and the note, when given, text of at most NOTE_MAX characters (a bad note is dropped, the
-- choice still counts). The note goes through Roblox's text filter before it is kept; when the filter can't be asked
-- only the choice is kept. Then the analytics event "feedback" (fields: the choice, note or no_note) and one entry in
-- the day's key of the DataStore FeedbackRules.STORE, with the sender's username and user id when feedbackSender is on
-- (issue 4603; taken from the Player, never from the client, and never sent to analytics or a log). A thank-you toast either way, and the
-- Player attribute FeedbackSent counts the sends of this visit for Settings.
-- With feedbackText (issue 5033) a send without words is dropped and not counted, and the choice may be NO_CHOICE.
-- With feedbackNoteKept (issue 4710) the filter is asked again when it fails or answers nothing, text that still can't be
-- kept leaves its reason on the entry and in analytics, and the entry is kept though the player leaves meanwhile.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FeedbackRules = require(Shared:WaitForChild("FeedbackRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local FeedbackService = {}

local TRIES = 3

-- sends today by UserId, kept past a leave so a rejoin to this server does not reset PER_VISIT (issue 2946); the
-- whole table starts again when the UTC day changes
local sent: { [number]: number } = {}
local sentDay = ""

local function sentToday(player: Player): number
	local today = FeedbackRules.dayKey(os.time())
	if today ~= sentDay then
		sentDay = today
		table.clear(sent)
	end
	return sent[player.UserId] or 0
end

-- Roblox's filter of `note` typed by `player`; nil when the filter could not be asked. Yields.
local function filter(player: Player, note: string): string?
	local ok, result = pcall(function()
		local filtered =
			TextService:FilterStringAsync(note, player.UserId, Enum.TextFilterContext.PublicChat)
		return filtered:GetNonChatStringForBroadcastAsync()
	end)
	return if ok and type(result) == "string" then result else nil
end

-- (feedbackNoteKept) The note to keep of `typed`, or why there is none. Asks again when the filter fails or answers
-- nothing: Roblox has an open report of empty answers on busy servers. All #s is its real answer, so that is not asked
-- again. FilterStringAsync refuses a player who has left, so then only its last result is read again. Yields.
local function ask(player: Player, typed: string): (string?, FeedbackRules.Lost?)
	local result: TextFilterResult? = nil
	local note: string?, lost: FeedbackRules.Lost? = nil, "error"
	for try = 1, FeedbackRules.FILTER_TRIES do
		if try > 1 then
			task.wait(FeedbackRules.FILTER_WAIT)
		end
		if player.Parent == Players then
			pcall(function()
				result = TextService:FilterStringAsync(
					typed,
					player.UserId,
					Enum.TextFilterContext.PublicChat
				)
			end)
		end
		local held = result
		if held then
			local ok, text = pcall(function()
				return held:GetNonChatStringForBroadcastAsync()
			end)
			note, lost = FeedbackRules.read(if ok and type(text) == "string" then text else nil)
			if note or lost == "hidden" then
				break
			end
		end
	end
	if lost then
		-- the reason only: the text, and an error that may quote it, stay out of the log
		warn(`[FeedbackService] typed feedback text was not kept: {lost}`)
	end
	return note, lost
end

local function store(): DataStore?
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(
			if RunService:IsStudio() then FeedbackRules.STUDIO_STORE else FeedbackRules.STORE
		)
	end)
	return if ok then result else nil
end

-- Adds `entry` to its day's key, a few tries apart. Yields.
local function keep(entry: FeedbackRules.Entry)
	local data = store()
	if data == nil then
		warn("[FeedbackService] the feedback DataStore is not reachable")
		return
	end
	local key = FeedbackRules.dayKey(entry.at)
	for try = 1, TRIES do
		local ok, err = pcall(function()
			(data :: DataStore):UpdateAsync(key, function(old: unknown)
				local list = FeedbackRules.append(old, entry)
				return list
			end)
		end)
		if ok then
			return
		end
		if try == TRIES then
			warn(`[FeedbackService] could not keep feedback: {err}`)
		else
			task.wait(2 * try)
		end
	end
end

local onTheWay = 0 -- (feedbackNoteKept) sends not in the store yet, for a server that closes

-- (feedbackNoteKept) A checked send, from its thanks to the store. The thanks comes first: asking the filter again can
-- take seconds. Yields.
local function take(player: Player, choice: string, typed: string?, sender: FeedbackRules.Sender?)
	onTheWay += 1
	local at = os.time()
	NetService.notice(player, FeedbackRules.THANKS)
	local note: string?, lost: FeedbackRules.Lost? = nil, nil
	if typed then
		note, lost = ask(player, typed)
	end
	if player.Parent == Players then -- analytics takes no event of a player who has left
		Telemetry.event(
			player,
			"feedback",
			1,
			{ choice, if note then "note" else lost or "no_note" }
		)
	end
	keep(FeedbackRules.entry(choice, note, at, game.PlaceVersion, sender, lost))
	onTheWay -= 1
end

local function onSend(player: Player, rawChoice: unknown, rawNote: unknown)
	if not LiveFlags.isOn(FeedbackRules.FLAG) then
		return
	end
	local textFirst = LiveFlags.isOn(FeedbackRules.TEXT_FLAG)
	local choice = Guard.oneOf(rawChoice, FeedbackRules.CHOICES)
	if choice == nil and textFirst and rawChoice == FeedbackRules.NO_CHOICE then
		choice = FeedbackRules.NO_CHOICE
	end
	local typed = FeedbackRules.cleanNote(rawNote, FeedbackRules.noteMax(LiveFlags.isOn))
	if textFirst and typed == nil then
		return
	end
	if choice == nil or sentToday(player) >= FeedbackRules.PER_VISIT then
		return
	end
	local count = sentToday(player) + 1
	sent[player.UserId] = count
	player:SetAttribute(FeedbackRules.SENT_ATTRIBUTE, count)
	local sender: FeedbackRules.Sender? = if LiveFlags.isOn(FeedbackRules.SENDER_FLAG)
		then { Name = player.Name, UserId = player.UserId }
		else nil
	if LiveFlags.isOn(FeedbackRules.KEPT_FLAG) then
		take(player, choice, typed, sender)
		return
	end
	local note = if typed then FeedbackRules.kept(filter(player, typed)) else nil
	if player.Parent ~= Players then
		return
	end
	Telemetry.event(player, "feedback", 1, { choice, if note then "note" else "no_note" })
	NetService.notice(player, FeedbackRules.THANKS)
	keep(FeedbackRules.entry(choice, note, os.time(), game.PlaceVersion, sender))
end

function FeedbackService.Init(_services: { [string]: any }) end

function FeedbackService.Start()
	-- burst: a second thought sent right after the first is kept, not dropped with its text; PER_VISIT is the limit
	NetService.on(
		FeedbackRules.REMOTE,
		{ perSecond = 1 / 30, burst = FeedbackRules.PER_VISIT },
		onSend
	)
	-- (feedbackNoteKept) the last player leaving closes the server: what they just sent still reaches the store
	game:BindToClose(function()
		local waited = 0
		while onTheWay > 0 and waited < FeedbackRules.CLOSE_WAIT do
			waited += task.wait(0.1)
		end
	end)
	-- a rejoin today shows the sends already made, so Settings does not offer a send the server will refuse
	Players.PlayerAdded:Connect(function(player: Player)
		local count = sentToday(player)
		if count > 0 then
			player:SetAttribute(FeedbackRules.SENT_ATTRIBUTE, count)
		end
	end)
end

return FeedbackService
