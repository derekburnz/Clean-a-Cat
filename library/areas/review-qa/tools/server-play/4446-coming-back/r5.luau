-- timers that ended while the player was away: builds, trips, Lucky Hour, soap; back after many times
boot()
local H = 3600
local ER = S("ExpeditionRules")
local start = 1798221600
local id, bad, n = 900, 0, 0
local function check(ok, ...) if not ok then bad += 1 print("DIFF", ...) end end
for _, away in { 60, 600, H, 3 * H, 9 * H, 26 * H, 9 * 24 * H } do
	for _, key in { "easy", "medium", "hard", "extreme" } do
		id += 1 n += 1
		UIShim.setDate(start)
		local s = rich({ coins = 100 }) s.workers = {} s.quests.tz = -5 s.playSeconds = 40000
		s.pets = { { id = 1, kind = "Blaze", star = 1, slot = "player" }, { id = 2, kind = "Blaze", star = 2 } } s.nextPetId = 3
		s.stations.SpaTier3 = nil s.stations.PottedPlants = nil
		s.builds = { room = { item = "SpaTier3", startAt = start, endsAt = start + 4 * H }, station = { item = "PottedPlants", startAt = start, endsAt = start + 300 } }
		s.checkin = { days = 3, lastDay = (start - 5 * H) // 86400, lucky = 1200 }
		s.supplies = { SpeedySoap = 3 }
		s.expeditions = { wins = {}, crews = {} }
		all.DataService.stored[id] = s
		local b = join("E" .. id, id) task.wait(3)
		b:save().expeditions.crews["1"] = { key = key, pets = { 2 }, startAt = os.time(), endsAt = os.time() + ER.get(key).minutes * 60 }
		task.wait(1)
		local lucky0 = b:save().checkin.lucky
		b:leave() task.wait(1)
		local left = os.time()
		UIShim.setDate(left + away)
		b = join("E" .. id, id) for _ = 1, 50 do if b:save() then break end task.wait(0.2) end task.wait(3)
		local v = b:save()
		local since = os.time() - start
		check(math.abs(v.checkin.lucky - lucky0) <= 8, id, away, "lucky", lucky0, v.checkin.lucky)
		for item, secs in { SpaTier3 = 4 * H, PottedPlants = 300 } do
			local ready = v.readyBuilds ~= nil and v.readyBuilds[item] ~= nil or v.stations[item] == true
			local runs = false for _, r in v.builds do if r.item == item then runs = true end end
			check(ready == (since >= secs) and runs == not ready, id, away, item, "ready", ready, "runs", runs, since)
		end
		check(#v.pets == 2 and v.pets[1].slot == "player", id, "pets", #v.pets, v.pets[1] and v.pets[1].slot)
		check(v.expeditions.crews["1"] ~= nil, id, away, key, "crew gone before its tap")
		local tripOver = since >= 0 and os.time() >= v.expeditions.crews["1"].endsAt local c0 = v.coins
		b:near(SpaLayout.spot(S("ExpansionRules").SPOT, b.p).Position) b:up(ER.COLLECT_REMOTE, 1) task.wait(1) local c1 = v.coins check((c1 > c0) == tripOver or (tripOver and v.expeditions.crews["1"] == nil), id, away, key, "trip pay", c0, c1, tripOver) check((v.expeditions.crews["1"] == nil) == tripOver, id, key, away, "crew after tap") local x = v.coins b:near(SpaLayout.spot(S("ExpansionRules").SPOT, b.p).Position) b:up(ER.COLLECT_REMOTE, 1) task.wait(1) check(v.coins == x, id, "trip paid twice")
		b:leave() task.wait(0.5)
	end
end
say("DONE cases", n, "bad", bad)
