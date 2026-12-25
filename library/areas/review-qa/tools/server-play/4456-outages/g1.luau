-- random play (washes stopped anywhere, crates, builds, expeditions) with random outages; the player leaves at any moment and
-- comes back to the same server. What he left with must be what he gets: coins, pets, crates, builds, crews.
math.randomseed(mode.seed or 1)
local BR, Exp, CR = S("BuildRules"), S("ExpeditionRules"), S("CrateRules")
local items = {} for _, v in BR do if type(v) == "table" then for k, x in v do local id = if type(x) == "table" and x.price ~= nil then (x.id or k) else nil if type(id) == "string" then table.insert(items, id) end end end end table.sort(items)
boot() task.wait(3) net.jitter = 0.4 say("items", #items)
local r = rich({ coins = 500000 }) r.pets = {} for i = 1, 8 do r.pets[i] = { id = i, kind = "Blaze", star = 1 } end r.nextPetId = 9 r.crates.normal = 200 r.stations = {} r.expeditions = { wins = { easy = 3, medium = 3, hard = 3 }, crews = {} }
net.put(101, r)
local stop, lost, n, acts, off = false, {}, 0, {}, 0
if not mode.fine then task.spawn(function() while not stop do task.wait(math.random(2, 40)) net.isDown = if math.random() < 0.5 then true else function() return math.random() < 0.6 end task.wait(math.random(3, 50)) net.isDown = false end end) end
local function has(s) local o = { coins = s.coins, pets = #s.pets, wins = 0, crews = 0, washes = s.washes or s.totalWashes }
	for k, v in s.crates do if type(v) == "number" then o["crate " .. k] = v end end
	local b = {} for k in s.stations do b[k] = true end for _, x in s.builds do b[x.item] = true end for k in s.readyBuilds or {} do b[k] = true end
	for k in b do o["build " .. k] = 1 end
	for _ in s.expeditions.crews do o.crews += 1 end return o end
local want
for i = 1, mode.n or 25 do
	local k0, t = #UIShim.kicks, os.clock()
	local a = join("Ann", 101)
	while not a:save() and #UIShim.kicks == k0 and os.clock() - t < 300 do task.wait(0.1) end
	local s = a:save()
	if s then
		n += 1
		if want then local h = has(s) for k, v in want do if (h[k] or 0) < v then lost[k] = (lost[k] or 0) + 1 end end end
		task.wait(1)
		local leaveAt = os.clock() + math.random() * 45
		local go = task.spawn(function() while not a.gone and a:save() do
			local x = math.random()
			if x < 0.45 then acts.wash = (acts.wash or 0) + 1 pcall(function() a:wash(6) end)
			elseif x < 0.6 then acts.crate = (acts.crate or 0) + 1 a:up("RequestOpenCrate", "normal")
			elseif x < 0.8 then acts.build = (acts.build or 0) + 1 for id in a:save().readyBuilds or {} do a:up("RequestCollectBuild", id) end a:up("RequestBuild", items[math.random(#items)])
			else acts.trip = (acts.trip or 0) + 1 local sv = a:save() if sv then local spare = Exp.spare(sv.pets, Exp.clean(sv.expeditions), nil) if spare[1] then a:near(SpaLayout.spot(S("ExpansionRules").SPOT, a.p).Position) for k in Exp.clean(sv.expeditions).crews do a:up(Exp.COLLECT_REMOTE, k) end a:up(Exp.START_REMOTE, Exp.LIST[1].key, { spare[1].id }) end end end
			task.wait(math.random() * 2) end end)
		while os.clock() < leaveAt and a:save() do task.wait(0.1) end
		local ref = a:save()
		a:leave(math.random() < 0.7)
		if ref then want = has(ref) end
	else off += 1 a:leave(true) end
	task.wait(math.random() * 15)
end
stop = true net.isDown = false task.wait(60)
local t = {} for k, v in lost do table.insert(t, k .. " x" .. v) end
local ac = {} for k, v in acts do table.insert(ac, k .. " " .. v) end
local w = {} for k, v in want do table.insert(w, k .. "=" .. tostring(v)) end
say("RESULT joins", n, "sent off", off, "less than left with:", if #t == 0 then "nothing" else table.concat(t, ", "), "| did", table.concat(ac, ", "), "| end", table.concat(w, " "))
