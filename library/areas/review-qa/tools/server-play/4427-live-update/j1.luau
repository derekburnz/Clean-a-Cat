-- normal joins on the real save code. step=<name> srv=<job id>; PREV (chain.luau style) seeds the store
UIShim.state[game].props.JobId = mode.srv or "srvA" UIShim.state[game].props.PlaceId = 555
pcall(function() game.JobId = mode.srv or "srvA" end) pcall(function() game.PlaceId = 555 end)
local function ser(v)
	if type(v) == "table" then local o = {} for k, x in v do table.insert(o, "[" .. ser(k) .. "]=" .. ser(x)) end return "{" .. table.concat(o, ",") .. "}" end
	if type(v) == "string" then return string.format("%q", v) end
	return tostring(v)
end
local function cp(v) if type(v) ~= "table" then return v end local o = {} for k, x in v do o[k] = cp(x) end return o end
local function lost(a, b, path, out) -- what `a` had that `b` has not, or less of
	for k, x in a do
		local y = b[k] local p = path .. "." .. tostring(k)
		if type(x) == "table" and type(y) == "table" then lost(x, y, p, out)
		elseif x ~= y then table.insert(out, p .. " " .. string.sub(ser(x), 1, 40) .. "->" .. string.sub(ser(y), 1, 40)) end
	end
	return out
end
local function wait1(a, max) local t, k = os.clock(), #UIShim.kicks while not a:save() and #UIShim.kicks == k and os.clock() - t < (max or 200) do task.wait(0.05) end return math.floor((os.clock() - t) * 100) / 100 end
local STEP = mode.step or "x"
if PREV then net.data[SAVES] = PREV end
boot() task.wait(2)
say("INFO", STEP, "job", game.JobId, "place", game.PlaceId)
if mode.chain then
	for i, name in { "New", "Rich", "Poor" } do
		local id = 400 + i
		if not PREV then
			if name == "Rich" then net.put(id, rich({ coins = 5000 })) elseif name == "Poor" then local s = S("SaveSchema").template(os.time() - 9 * 86400) s.coins = 3 s.visits = 2 net.put(id, s) end
		end
		local before = net.stored(id) before = before and cp(before)
		local a = join(name, id) local t = wait1(a) task.wait(2)
		if a:save() then
			local l = if before then lost(before, a:save(), "", {}) else {}
			say("INFO", STEP, name, "in after", t, "coins", a:save().coins, "visits", a:save().visits, "changed since last leave:", #l, table.concat(l, " | "))
			a:save().coins += 1000
			local c = a:save().coins
			a:leave(true) task.wait(1.5)
			local d, m = net.stored(id)
			say("INFO", STEP, name, "left with", c, "stored", d.coins, "session", m.ActiveSession, if d.coins == c then "OK" else "PROBLEM")
		else say("PROBLEM", STEP, name, "never in", UIShim.kicks[#UIShim.kicks]) end
	end
	print("SAVE " .. ser(net.data[SAVES]))
else
	-- A: 30 joins, leaves and rejoins at once, stores fine
	net.put(500, rich({ coins = 100 })) net.jitter = 0.4
	local worst, bad, want = 0, 0, nil
	for i = 1, 30 do
		local a = join("Ann", 500) local t = wait1(a) worst = math.max(worst, t)
		if not a:save() then bad += 1 say("PROBLEM not in") else
			if want and a:save().coins < want then bad += 1 say("PROBLEM less", a:save().coins, want) end
			task.wait(math.random() * 4) a:save().coins += 100 want = a:save().coins
		end
		a:leave(math.random() < 0.5) task.wait(math.random() * (if i % 3 == 0 then 0 else 1.5))
	end
	say("RESULT A rejoins: worst wait", worst, "faults", bad)
	-- B: another live server still holds the save
	net.put(501, rich({ coins = 100 }), { 555, "srvB", "guid" })
	local b = join("Bob", 501) say("RESULT B held by another server: in after", wait1(b), "in", b:save() ~= nil, "kick", UIShim.kicks[#UIShim.kicks] and "yes")
	-- C: another server takes it over while Bob plays, then he leaves here and comes back here
	if b:save() then
		local function steal() local e = net.data[SAVES]["Player_501"].v e.MetaData.ActiveSession = { 555, "srvB", "g2" } e.MetaData.SessionLoadCount += 1 e.Data.coins = 4242 end
		steal() b:leave(true) task.wait(1)
		local d = net.stored(501) say("RESULT C other server's save kept:", d.coins == 4242)
		b = join("Bob", 501) say("RESULT C back in after", wait1(b), "coins", b:save() and b:save().coins) if b:save() then b:leave(true) end
	end
	-- D: leaves while the save is loading, three times, then comes in
	net.put(502, rich({ coins = 777 }))
	for _, w in { 0, 0.1, 0.3 } do local d = join("Dan", 502) task.wait(w) d:leave(true) task.wait(0.5) end
	local d = join("Dan", 502) say("RESULT D in after", wait1(d), "coins", d:save() and d:save().coins) if d:save() then d:leave(true) end
	-- E: old saves: every field of the save missing in turn, and only the oldest few
	local full = rich({ coins = 6000 }) local n, faults, slow = 0, 0, 0
	local keys = {} for k in full do table.insert(keys, k) end table.sort(keys)
	local function try(label, s)
		n += 1 local id = 600 + n net.put(id, s) local e = join("E" .. n, id) local t = wait1(e, 30) slow = math.max(slow, t)
		if not e:save() then faults += 1 say("PROBLEM", label, "not in", t) e:leave(true) return end
		task.wait(1) if s.coins and e:save().coins < s.coins then faults += 1 say("PROBLEM", label, "coins", e:save().coins) end
		for k, v in s.stations or {} do if v == true and e:save().stations[k] ~= true and not string.find(k, "HotelRoom[34]") then faults += 1 say("PROBLEM", label, "lost", k) end end
		if s.pets and #e:save().pets < #s.pets then faults += 1 say("PROBLEM", label, "pets") end
		e:leave(true) task.wait(0.8)
		if s.coins and net.stored(id).coins < s.coins then faults += 1 say("PROBLEM", label, "stored") end
	end
	for _, k in keys do if k ~= "version" then local s = cp(full) s[k] = nil try("no " .. k, s) end end
	try("oldest", { version = full.version, coins = 6000, stars = 10, stations = cp(full.stations), pets = cp(full.pets), createdAt = full.createdAt, lastSeen = full.lastSeen })
	say("RESULT E old saves", n, "faults", faults, "slowest", slow)
end
