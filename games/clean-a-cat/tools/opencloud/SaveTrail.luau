-- Save trail for Clean a Cat (issue 4721), run by .github/workflows/save-trail.yml through tools/opencloud/run-luau.sh
-- in a real Roblox server of dev or live (or on Studio's own dev saves). It answers one question a replay cannot: did a stored save ever hold less
-- than the copy before it?
--
-- Roblox keeps one copy of a key for each UTC hour it was written in, for 30 days. This reads those copies in order, for the game
-- owner's own save and then for a small sample of others, and compares each copy with the one before:
--   lost      the expedition wins, or the first expedition's mark, went down while play time did not
--   went back play time went down too: the whole save is an older one
--   reset     the save was made again (its created stamp is newer): the player pressed Reset save
-- Loss inside one hour is not seen: a later write in the same UTC hour replaces that hour's copy.
--
-- Read only: it lists and gets, and never writes. The log is public, so it prints words only: never a name, a user
-- id, a key, a count of players or the text of an error (a store's error can name the key).
local DataStoreService = game:GetService("DataStoreService")
local GroupService = game:GetService("GroupService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ExpeditionRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ExpeditionRules"))

local SUFFIX = "" -- save-trail.yml sets it to "_dev" for the saves Studio playtests of the dev game use
local REPORT = 0 -- save-trail.yml sets it: the UTC second of a player's report, so a copy says before or after it
local DAYS = 7
local RUN_SECONDS = 150 -- a task may run 180
local PAUSE = 0.5 -- between two store calls: the running game shares the same allowance
local SAMPLE = 40 -- how many other saves that won or collected are read
local COPIES = 24 -- the newest copies of one save
local RANK: { [string]: number } = { reset = 1, ["went back"] = 2, lost = 3 } -- a save counts once, by its worst

local began = os.clock()

local function timeLeft(): boolean
	return os.clock() - began < RUN_SECONDS
end

-- What one stored copy says, or nil when it is not a save.
local function facts(stored: any): any
	local data = if type(stored) == "table" then stored.Data else nil
	if type(data) ~= "table" then
		return nil
	end
	local trips = if type(data.expeditions) == "table" then data.expeditions else {}
	local wins = 0
	local each: { [string]: number } = {}
	for key, count in if type(trips.wins) == "table" then trips.wins else {} do
		if type(count) == "number" then
			wins += count
			each[key] = count
		end
	end
	local meta = if type(stored.MetaData) == "table" then stored.MetaData else {}
	return {
		wins = wins,
		each = each,
		joins = if type(meta.SessionLoadCount) == "number" then meta.SessionLoadCount else 0,
		out = type(trips.crews) == "table" and next(trips.crews) ~= nil,
		mark = type(data.bubbles) == "table" and data.bubbles.firstTrip == true,
		played = if type(data.playSeconds) == "number" then data.playSeconds else 0,
		made = if type(data.createdAt) == "number" then data.createdAt else 0,
	}
end

-- What happened from the copy `old` to the next one, `new`.
local function step(old: any, new: any): string
	if new.made > old.made and new.played < old.played then
		return "reset"
	elseif new.played < old.played then
		return "went back"
	elseif new.wins < old.wins or (old.mark and not new.mark) then
		return "lost"
	end
	return "kept"
end

-- The copies of `key`, oldest first, as { at, facts }; nil when the store would not answer.
local function trail(store: DataStore, key: string): { any }?
	local out: { any } = {}
	local ok = pcall(function()
		task.wait(PAUSE)
		local since = (os.time() - DAYS * 86400) * 1000
		local pages = store:ListVersionsAsync(key, Enum.SortDirection.Descending, since, 0, COPIES)
		for _, info in pages:GetCurrentPage() do
			if info.IsDeleted or not timeLeft() then
				continue
			end
			task.wait(PAUSE)
			local found = facts((store:GetVersionAsync(key, info.Version)))
			if found then
				table.insert(out, 1, { at = info.CreatedTime // 1000, facts = found })
			end
		end
	end)
	return if ok then out else nil
end

local function word(count: number): string
	return if count == 0
		then "none"
		elseif count == 1 then "one"
		elseif count < 5 then "a few"
		else "many"
end

local function yes(value: boolean): string
	return if value then "yes" else "no"
end

-- The wins of each trip as the board counts them, up to the three that open the next one.
local function board(each: { [string]: number }): string
	local out = {}
	for _, entry in ExpeditionRules.LIST do
		local count = each[entry.key] or 0
		local most = ExpeditionRules.WINS_TO_UNLOCK
		table.insert(out, `{entry.key} {if count >= most then `{most} or more` else count}`)
	end
	return table.concat(out, ", ")
end

local function owner(store: DataStore, prefix: string)
	local id = 0
	pcall(function()
		if game.CreatorType == Enum.CreatorType.Group then
			id = GroupService:GetGroupInfoAsync(game.CreatorId).Owner.Id
		else
			id = game.CreatorId
		end
	end)
	if id == 0 then
		print("Owner's save: Roblox did not say who owns the game")
		return
	end
	local copies = trail(store, prefix .. id)
	if copies == nil then
		print("Owner's save: the store would not answer")
		return
	elseif #copies == 0 then
		print(`Owner's save: no copy from the last {DAYS} days`)
		return
	end
	print(`Owner's save: {word(#copies)} stored copies from the last {DAYS} days, oldest first`)
	for index, copy in copies do
		local now = copy.facts
		local change = if index == 1 then "first copy" else step(copies[index - 1].facts, now)
		-- the log is public: when a copy was made says when one known person played, so only a drop shows its hour
		local when = if change == "kept" or change == "first copy"
			then ""
			else ` ({os.date("!%m-%d %H", copy.at)} h UTC)`
		local side = if REPORT == 0
			then ""
			elseif copy.at <= REPORT then ", before the report"
			else ", after the report"
		local since = ""
		if index > 1 then
			local old = copies[index - 1].facts
			local joins = word(math.max(now.joins - old.joins, 0))
			local new = word(math.max(now.wins - old.wins, 0))
			since = `; since the last copy: joins {joins}, new wins {new}`
		end
		local flags = `crew out {yes(now.out)}, first trip mark {yes(now.mark)}`
		print(`- copy {index}{side}: {change}{when}{since}; wins {board(now.each)}; {flags}`)
	end
end

local function sample(store: DataStore, prefix: string)
	local seen: { [string]: number } = { kept = 0, lost = 0, reset = 0, ["went back"] = 0 }
	local read, nothing = 0, 0
	local lostAt: { string } = {}
	local ok = pcall(function()
		local pages = store:ListKeysAsync(prefix, 50, "", true)
		while timeLeft() and read < SAMPLE do
			for _, key in pages:GetCurrentPage() do
				if not timeLeft() or read >= SAMPLE then
					break
				end
				task.wait(PAUSE)
				local now = facts((store:GetAsync(key.KeyName)))
				if now == nil or now.played < 1800 then
					continue
				end
				local copies = trail(store, key.KeyName) or {}
				-- a save that never won or collected had nothing to lose, so it is no proof that wins are kept
				local had = false
				for _, copy in copies do
					had = had or copy.facts.wins > 0 or copy.facts.mark
				end
				if #copies < 2 or not had then
					nothing += 1
					continue
				end
				read += 1
				local worst = "kept"
				for index = 2, #copies do
					local change = step(copies[index - 1].facts, copies[index].facts)
					if change ~= "kept" then
						if RANK[change] > (RANK[worst] or 0) then
							worst = change
						end
						table.insert(
							lostAt,
							`{change} ({os.date("!%m-%d %H", copies[index].at)} h UTC)`
						)
					end
				end
				seen[worst] += 1
			end
			if pages.IsFinished then
				break
			end
			task.wait(PAUSE)
			pages:AdvanceToNextPageAsync()
		end
	end)
	print(
		`Other saves (a small sample{if ok then "" else ", cut short: the store stopped answering"}): kept {word(
			seen.kept
		)}, lost {word(seen.lost)}, went back {word(seen["went back"])}, reset {word(seen.reset)}, nothing to lose {word(
			nothing
		)}`
	)
	for index = 1, math.min(#lostAt, 12) do
		print(`- {lostAt[index]}`)
	end
end

local DataService = require(
	ServerScriptService:WaitForChild("Server"):WaitForChild("Services"):WaitForChild("DataService")
)
local store = DataStoreService:GetDataStore(DataService.STORE_NAME .. SUFFIX)
owner(store, DataService.KEY_PREFIX)
sample(store, DataService.KEY_PREFIX)
return "read"
