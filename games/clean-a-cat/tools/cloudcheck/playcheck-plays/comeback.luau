--!nocheck
-- comeback (issue 5299, switch comeBackReal): players leave, a day passes, and each gets one message that says what
-- their next join then really pays: the helpers' coins, or the daily gift.
local Play = {
	issue = 5299,
	about = "a day after leaving one message comes, and it says what the next join pays",
	seconds = 5,
	selftest = {
		{ off = { "eventTally" }, want = { "our own count is not what happened" } },
		{ off = { "comeBackReal" }, want = { "nothing was queued at the leave" } },
	},
}

local QUEUE, SENT = "CleanACat_DailyQueue", "CleanACat_NotifySent" -- NotifyService
local DAY = 86400
local posts = {} -- user id to the daily messages sent, each what it says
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
		return { Success = true, StatusCode = 200, Body = "{}" }
	end
end

function Play.run()
	local CheckinRules, HelperAwayRules, NotifyRules =
		shared("CheckinRules"), shared("HelperAwayRules"), shared("NotifyRules")
	local queue, sent = Server.store("map " .. QUEUE), Server.store("map " .. SENT)
	local today = os.time() // DAY
	-- a day goes by for a player who is away: in what waits for them and in their save
	local function dayPasses(id)
		queue[id].leftAt -= DAY
		local data = Server.store("CleanACat_Saves")["Player_" .. id].Data
		data.lastSeen -= DAY
		data.createdAt -= DAY
		data.checkin.lastDay = math.max(0, data.checkin.lastDay - 1)
	end
	local function leaves(name, id, changes)
		saved(id, changes)
		local bot = join(name, id)
		bot:leave()
		task.wait(2)
		if queue[tostring(id)] == nil then
			fail("nothing was queued at the leave", name)
			return false
		end
		count("left with a message queued")
		return true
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
	if not all then
		return
	end
	-- back before the day is over: nothing is left to send
	join("Early", 815)
	if queue["815"] then
		fail("a player who came back is still queued")
	end
	task.wait(130)
	if next(posts) then
		fail("a message came before its day")
	end

	for _, id in { "811", "812", "813", "814" } do
		dayPasses(id)
	end
	-- an event's message went out 20 minutes after this one left
	sent["814"] = os.time() - DAY + 1200
	task.wait(130) -- two looks at the queue
	for _, id in { "811", "812", "813" } do
		if posts[id] == nil or #posts[id] ~= 1 then
			fail("not one message a day after the leave", id, posts[id] and #posts[id])
			return
		end
		if queue[id] == nil or queue[id].day ~= 2 then
			fail("the next day's message is not queued", id)
		end
		count("messages")
	end
	if posts["814"] then
		fail("a second message inside a day")
	elseif queue["814"] == nil or queue["814"].day ~= 1 or queue["814"].at == nil then
		fail("the message after an event's was lost")
	else
		sent["814"] -= 2000
		queue["814"].at -= 2000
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
		if queue[id] then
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
			["come_back|sent|gift_ready||"] = 3,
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
	atLeast("messages", 4)
end

return Play
