--!nocheck
-- comeback (issue 5299, switch comeBackReal): players leave, a day passes, and each gets one message that says what
-- their next join then really pays: the helpers' coins, or the daily gift. (issue 5408, switch comeBackStore) Who waits is
-- held in a DataStore: a busy day of leavers stays far under what Roblox's shared memory holds, and what an older server
-- left there is still sent, once.
local Play = {
	issue = 5299,
	about = "a day after leaving one message comes, and it says what the next join pays",
	seconds = 5,
	selftest = {
		{ off = { "eventTally" }, want = { "our own count is not what happened" } },
		{ off = { "comeBackReal" }, want = { "nothing was queued at the leave" } },
		{ off = { "comeBackStore" }, want = { "a busy day of leavers fills the shared memory" } },
	},
}

local QUEUE, SENT = "CleanACat_DailyQueue", "CleanACat_NotifySent" -- NotifyService
local DUE, SAID = "CleanACat_DailyDue", "CleanACat_DailySaid"
local DAY = 86400
-- Roblox gives 1.2 KB of shared memory for each player of the busiest moment. Live had 36 leavers for each of them in 21
-- hours (health.yml with memory, 2026-12-31); half of it may go to them, on a day busier than that.
local USER_BYTES, LEAVERS = 1.2 * 1024, 60
local posts = {} -- user id to the daily messages sent, each what it says
local refusing = {} -- user ids Roblox delivers nothing to
local bodies = {} -- the fake JSONEncode gives no real text, so what went in is kept by what came out

function Play.before()
	game.GameId = 10778775478 -- the dev game, before anything loads, so its messages have ids (NotifyRules)
	local methods = UIShim.world.internals.methods
	-- the fake map hands nothing out by itself: here it hands out all it holds, and the server looks at each due time
	local sortedMap = methods.GetSortedMap
	methods.GetSortedMap = function(self, name)
		local map = sortedMap(self, name)
		if name == QUEUE then
			map.GetRangeAsync = function()
				local out = {}
				for key, value in Server.store("map " .. name) do
					table.insert(out, { key = key, value = table.clone(value) })
				end
				return out
			end
		end
		return map
	end
	local ordered = methods.GetOrderedDataStore
	methods.GetOrderedDataStore = function(self, name)
		local store = ordered(self, name)
		if name == DUE then
			store.GetSortedAsync = function(_, _, size, least, most)
				local out = {}
				for key, value in Server.store("ordered " .. name) do
					if value >= least and value <= most then
						table.insert(out, { key = key, value = value })
					end
				end
				table.sort(out, function(a, b)
					return a.value < b.value
				end)
				while #out > size do
					table.remove(out)
				end
				return {
					GetCurrentPage = function()
						return out
					end,
				}
			end
		end
		return store
	end
	local encode = methods.JSONEncode
	methods.JSONEncode = function(self, value)
		local text = encode(self, value)
		bodies[text] = value
		return text
	end
	methods.RequestAsync = function(_, request)
		local id = string.match(request.Url, "/users/(%d+)/notifications")
		local filled = id and bodies[request.Body].payload.parameters
		local said = filled and (filled.coins or filled.gift)
		if said then
			posts[id] = posts[id] or {}
			table.insert(posts[id], said.string_value)
		end
		if id and refusing[id] then
			return { Success = false, StatusCode = 400, Body = "{}" }
		end
		return { Success = true, StatusCode = 200, Body = "{}" }
	end
end

function Play.run()
	local CheckinRules, HelperAwayRules, NotifyRules =
		shared("CheckinRules"), shared("HelperAwayRules"), shared("NotifyRules")
	local queue, sent = Server.store("map " .. QUEUE), Server.store("map " .. SENT)
	local due, saves = Server.store("ordered " .. DUE), Server.store("CleanACat_Saves")
	local today = os.time() // DAY
	-- a day goes by for a player who is away
	local function dayPasses(id)
		local data = saves["Player_" .. id].Data
		data.lastSeen -= DAY
		data.createdAt -= DAY
		data.checkin.lastDay = math.max(0, data.checkin.lastDay - 1)
	end
	local function leaves(name, id, changes)
		saved(id, changes)
		local bot = join(name, id)
		bot:leave()
		task.wait(2)
		if due[tostring(id)] == nil and queue[tostring(id)] == nil then
			fail("nothing was queued at the leave", name)
			return false
		end
		count("left with a message queued")
		return true
	end
	-- about what the shared memory holds for these players: names, numbers and texts, as JSON has them
	local function bytes(value)
		if type(value) ~= "table" then
			return #tostring(value) + (if type(value) == "string" then 2 else 0)
		end
		local sum = 2
		for key, inside in value do
			sum += (if type(key) == "string" then #key + 3 else 0) + bytes(inside) + 1
		end
		return sum
	end
	local function memory(ids)
		local sum = 0
		for _, name in { QUEUE, SENT, SAID, "CleanACat_NotifyQueue" } do
			for _, id in ids do
				local value = Server.store("map " .. name)[id]
				sum += if value ~= nil then #id + bytes(value) else 0
			end
		end
		return sum / #ids
	end

	local card = { days = 2, lastDay = today, weeks = 0, lucky = 0 }
	local all =
		leaves("Helped", 811, { checkin = table.clone(card), workers = { Jo = { level = 3 } } })
	all = leaves("Alone", 812, { checkin = table.clone(card), workers = {} }) and all
	all = leaves("New", 813, {
		createdAt = os.time(),
		checkin = { days = 0, lastDay = 0, weeks = 0, lucky = 0 },
		workers = {},
	}) and all
	all = leaves("Told", 814, { checkin = table.clone(card), workers = {} }) and all
	all = leaves("Early", 815, { checkin = table.clone(card), workers = {} }) and all
	all = leaves("Elsewhere", 816, { checkin = table.clone(card), workers = {} }) and all
	all = leaves("Older", 817, { checkin = table.clone(card), workers = {} }) and all
	all = leaves("Refused", 818, { checkin = table.clone(card), workers = {} }) and all
	all = leaves("Both", 819, { checkin = table.clone(card), workers = {} }) and all
	if not all then
		return
	end
	local a = memory({ "811", "812", "813", "814", "815", "816", "817", "818", "819" })
	if a * LEAVERS > USER_BYTES / 2 then
		return fail("a busy day of leavers fills the shared memory", `{a // 1} bytes each`)
	end
	-- back before the day is over: nothing is left to send
	join("Early", 815)
	if due["815"] then
		fail("a player who came back is still queued")
	end
	task.wait(130)
	if next(posts) then
		fail("a message came before its day")
	end

	-- 817 left from a server that keeps the queue in the shared memory
	due["817"] = nil
	queue["817"] =
		{ leftAt = os.time() - DAY - 60, day = 1, levels = {}, residents = 0, gift = 3, weeks = 0 }
	for _, id in { "811", "812", "813", "814", "817", "818", "819" } do
		dayPasses(id)
		due[id] = if due[id] then due[id] - DAY else nil
	end
	-- 819 stands in an older server's list too, due in an hour
	queue["819"] = {
		leftAt = os.time() - DAY + 3600,
		day = 1,
		levels = {},
		residents = 0,
		gift = 3,
		weeks = 0,
	}
	-- 816's time has come, but the save says they were here since, on a server that did not take it away
	due["816"] -= DAY
	-- an event's message went out 20 minutes after this one left
	sent["814"] = os.time() - DAY + 1200
	refusing["818"] = true
	task.wait(130) -- two looks at the queue
	for _, id in { "811", "812", "813", "817", "819" } do
		if posts[id] == nil or #posts[id] ~= 1 then
			fail("not one message a day after the leave", id, posts[id] and #posts[id])
			return
		end
		local wait = (due[id] or 0) - os.time()
		if wait < DAY - 300 or wait > DAY + 600 then
			fail("the next day's message is not queued", id, wait)
		end
		count("messages")
	end
	if queue["817"] or queue["819"] then
		fail("an older server's message is still in the shared memory")
	end
	if posts["816"] then
		fail("a message to a player who was here since")
	elseif due["816"] ~= saves["Player_816"].Data.lastSeen + DAY then
		fail("the message of a player who was here since is not a day after that")
	end
	if due["818"] then
		fail("a player Roblox does not deliver to is still queued")
	end
	-- those who get messages: their last send and what it said
	a = memory({ "811", "812", "813" })
	if a > 100 then
		fail("a player who is sent messages takes much of the shared memory", `{a // 1} bytes`)
	end
	if posts["814"] then
		fail("a second message inside a day")
	elseif due["814"] ~= sent["814"] + DAY + 300 then
		fail("the message after an event's was lost")
	else
		sent["814"] -= 2000
		due["814"] -= 2000
		task.wait(130)
		if posts["814"] == nil then
			fail("the message after an event's never came")
		else
			count("messages")
		end
	end

	-- what the messages said is what the join pays
	local helped = join("Helped", 811)
	local paid = helped:attr("AwayCoins")
	local said = NotifyRules.coinsText(paid or 0)
	local helpers = helped:attr(HelperAwayRules.ATTRIBUTE) == true
	if (paid or 0) <= 0 or not helpers or posts["811"][1] ~= said then
		fail("the message named other coins than the join paid", said, posts["811"][1])
	end
	for _, one in { { "Alone", 812, 3 }, { "New", 813, 2 } } do
		local bot = join(one[1], one[2])
		task.wait(6) -- CheckinService looks every 5 s
		local ready = bot:attr(CheckinRules.READY_ATTRIBUTE)
		local list = CheckinRules.rewards(true, isOn(CheckinRules.BEST_FLAG))
		local gift = CheckinRules.textFor(list[one[3]], 1)
		if ready ~= one[3] or posts[tostring(one[2])][1] ~= gift then
			fail(
				"the message named another gift than the one that waits",
				one[1],
				ready,
				gift,
				posts[tostring(one[2])][1]
			)
		end
	end
	for _, id in { "811", "812", "813" } do
		if queue[id] or due[id] then
			fail("a player who came back is still queued")
		end
	end
	-- our own count, which is how live is watched: every send, and that each of the three joins paid what was said
	task.wait(shared("EventTallyRules").FLUSH_SECONDS + 5)
	local held = {}
	for _, entry in Server.store(shared("EventTallyRules").STORE) do
		for row, n in entry.counts do
			if string.match(row, "^come_back|") then
				held[row] = (held[row] or 0) + n
			end
		end
	end
	for row, n in
		{
			["come_back|sent|comeBack||"] = 1,
			["come_back|sent|gift_ready||"] = 5,
			["come_back|refused|gift_ready||"] = 1,
			["come_back|joined|as_said||"] = 3,
		}
	do
		if held[row] ~= n then
			fail("our own count is not what happened", row, `happened {n}, held {held[row] or 0}`)
		end
		held[row] = nil
	end
	if next(held) then
		fail("our own count is not what happened", next(held))
	end
	atLeast("messages", 6)
end

return Play
