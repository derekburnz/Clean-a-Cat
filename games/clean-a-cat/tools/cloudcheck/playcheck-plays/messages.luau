--!nocheck
-- messages: (switch buildInstant, issue 4734) builds take no time, so no message about a finished build is ever queued or
-- sent. A player leaves with a long build still in the save and nothing waits for them; a build message an older server
-- queued goes without being sent. The Cat Hotel's message is the control: it is queued at the leave and sent when due.
local Play = {
	issue = 4734,
	about = "no message about a finished build is queued or sent, and the Cat Hotel's still is",
	seconds = 3,
	selftest = {
		{
			off = { "buildInstant" },
			want = { "a build message was queued at the leave", "a build message was sent" },
		},
	},
}

local QUEUE = "CleanACat_NotifyQueue" -- NotifyService
local posts = {} -- user id to how many messages went out

function Play.before()
	game.GameId = 10778775478 -- the dev game, before anything loads, so its messages have ids (NotifyRules)
	local methods = UIShim.world.internals.methods
	-- the fake queue hands nothing out by itself: here it does, as the real one, everything due by now
	local sortedMap = methods.GetSortedMap
	methods.GetSortedMap = function(self, name)
		local map = sortedMap(self, name)
		if name == QUEUE then
			map.GetRangeAsync = function()
				local out = {}
				for key, value in Server.store("map " .. name) do
					if value.endsAt <= os.time() then
						table.insert(out, { key = key, value = table.clone(value) })
					end
				end
				return out
			end
		end
		return map
	end
	methods.RequestAsync = function(_, request)
		local id = string.match(request.Url, "/users/(%d+)/notifications")
		if id then
			posts[id] = (posts[id] or 0) + 1
		end
		return { Success = true, StatusCode = 200, Body = "{}" }
	end
end

function Play.run()
	local NotifyRules = shared("NotifyRules")
	local queue = Server.store("map " .. QUEUE)
	local long = nil
	for id in BuildRules.ITEMS do
		if NotifyRules.isLong(id) and (long == nil or id < long) then
			long = id
		end
	end
	if long == nil then
		return fail("no build is long enough for a message, so this play proves nothing")
	end

	-- Ann leaves with a long build in the save, put there after the join (which finishes what it finds)
	saved(711, { coins = 5000 })
	local ann = join("Ann", 711)
	ann:save().builds = { room = { item = long, endsAt = os.time() + 7200 } }
	ann:leave()
	-- Ben leaves with a cat in the hotel
	saved(712, { coins = 5000, expansionUnlocked = true, stations = { CatHotel = true } })
	local ben = join("Ben", 712)
	ben:save().hotel.stays = { ["1"] = { kind = "Ginger", hours = 1, endsAt = os.time() + 100 } }
	ben:leave()
	task.wait(3)
	if queue["711"] then
		fail("a build message was queued at the leave", queue["711"].item)
	else
		count("left with no build message")
	end
	if queue["712"] and queue["712"].kind == NotifyRules.HOTEL_KIND then
		count("hotel message queued")
	else
		fail("the hotel message was not queued at the leave")
	end

	-- one an older server queued, due now, for a player who is not here; then the server looks at its queue twice
	queue["713"] = { item = long, endsAt = os.time() - 5 }
	task.wait(200)
	if posts["713"] or posts["711"] then
		fail("a build message was sent", posts["713"], posts["711"])
	end
	if queue["713"] then
		fail("the old build message is still queued")
	else
		count("old build message gone")
	end
	if posts["712"] == 1 and queue["712"] == nil then
		count("hotel message sent")
	else
		fail("the hotel message was not sent once", posts["712"])
	end
	atLeast("hotel message queued", 1)
	atLeast("hotel message sent", 1)
end

return Play
