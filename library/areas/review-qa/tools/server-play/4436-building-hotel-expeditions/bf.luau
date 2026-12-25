-- random building against an own model: every build bought ends up built, once, at the listed price
rawset(game, "GameId", 10778773655)
pcall(function() game.GameId = 10778773655 end)
local BR, FR, RR, MPS = S("BuildRules"), S("FinishRules"), S("BuildReadyRules"), game:GetService("MarketplaceService")
local Products, HotelRules, SpaTier = S("Products"), S("HotelRules"), S("SpaTierRules")
boot()
local isOn = LiveFlags.isOn
do local o = all.PassService.owns all.PassService.owns = function(p, k) if k == "SecondBuilder" then return mode.second == true end return o(p, k) end end
local s0 = rich({ coins = mode.coins or 5000000 })
s0.stations = {} s0.expansionUnlocked = false
all.DataService.stored[101] = s0
local problems, stat = {}, {}
local function prob(k, ...) problems[k] = (problems[k] or 0) + 1 if problems[k] <= (mode.show or 4) then local t = {} for _, v in { ... } do table.insert(t, tostring(v)) end say("PROBLEM", k, table.concat(t, " | ")) end end
local function count(k) stat[k] = (stat[k] or 0) + 1 end
local a, ev, fin, notes, n0 = nil, nil, {}, {}, 0
local function enter(first)
	a = join("Ann", 101, { first = first })
	a.onEvent = function(n, ...) local x = table.pack(...) if n == "Builds" then ev = x elseif n == "BuildFinished" then table.insert(fin, x[1]) elseif n == "Notice" then table.insert(notes, x[2]) end end
	for _ = 1, 60 do if a:save() then break end task.wait(0.2) end
	task.wait(1.5)
end
enter(true)
say("ids", Products.id("FinishTier1"), "price", all.PurchaseService.priced("FinishTier1"))
local rnd = Random.new(mode.seed or 1)
local function R() return rnd:NextNumber() end
local function pick(t) return t[math.clamp(math.floor(R() * #t) + 1, 1, #t)] end
local builders = if mode.second then 2 else 1
-- own model
local bought, bill, credits = {}, 0, {}
local function st() local s = a:save() local run, n = {}, 0 for slot, b in s.builds do run[b.item] = { slot = slot, ends = b.endsAt } n += 1 end return s, run, n, s.readyBuilds or {} end
local function check(what)
	local s, run, n, ready = st()
	if n > builders then prob("more builds than builders", what, n) end
	for id in bought do
		local c = (if s.stations[id] then 1 else 0) + (if run[id] then 1 else 0) + (if ready[id] then 1 else 0)
		if c ~= 1 then prob("a bought build is in " .. c .. " places", what, id, s.stations[id], run[id], ready[id]) end
	end
	for id in s.stations do if not bought[id] then prob("built and never bought", what, id) bought[id] = true end end
	for id in run do if not bought[id] then prob("runs and never bought", what, id) bought[id] = true end end
end
local function evcheck(what)
	do local s, _, n, rd = st() local m, a1, b1 = 0, 0, 0 for _ in (ev or {})[1] or {} do m += 1 end for _ in (ev or {})[5] or {} do a1 += 1 end for _ in rd do b1 += 1 end if m ~= n or a1 ~= b1 then count('event late') task.wait(0.6) end end
	local s, run, n, ready = st()
	local e = ev or {}
	local m = 0 for slot, b in e[1] or {} do m += 1 if not (s.builds[slot] and s.builds[slot].item == b.item and s.builds[slot].endsAt == b.endsAt) then prob("sent build differs", what, slot, b.item) end end
	if m ~= n then prob("sent build count", what, m, n) end
	local bs = {} for _, id in e[2] or {} do bs[id] = true end
	for id in s.stations do if not bs[id] then prob("built not sent", what, id) end end
	local rs, rn = 0, 0 for _ in e[5] or {} do rs += 1 end for _ in ready do rn += 1 end
	if rs ~= rn then prob("ready not sent", what, rs, rn) end
	for i = 1, 5 do local k = tostring(i) if (s.finishCredits[k] or 0) ~= (credits[k] or 0) then prob("credits", what, k, s.finishCredits[k], credits[k]) credits[k] = s.finishCredits[k] end end
	-- what stands in the plot
	local plot = plotOf(a:slot())
	local f = plot:FindFirstChild(S("CatalogueRules").FOLDER)
	return f
end
local rid = 0
local function receipt(tier)
	rid += 1
	local r = MPS.ProcessReceipt({ ProductId = Products.id("FinishTier" .. tier), PlayerId = 101, PurchaseId = "p" .. rid, CurrencyType = Enum.CurrencyType.Robux, CurrencySpent = 5 })
	return tostring(r)
end
local shift = 0
local function skipTime(sec) UIShim.setDate(os.time() + sec) task.wait(1.4) end
local startN = 0
for loop = 1, mode.n or 500 do
	local s, run, n, ready = st()
	local r = R() count("loops")
	local c0, coinsWant = s.coins, s.coins
	local what = string.format("%d r%.2f", loop, r)
	if r < 0.45 then
		task.wait(1)
		s, run, n, ready = st() c0, coinsWant = s.coins, s.coins
		-- start one: mostly one that may start, sometimes anything
		local id
		if R() < 0.7 then
			local list = {}
			for _, x in BR.offered(isOn) do if not s.stations[x] and not run[x] and not ready[x] and BR.canStart({ coins = 1e12, stations = s.stations, builds = {} }, x, isOn, 2) then table.insert(list, x) end end
			id = if #list > 0 then pick(list) else pick(BR.IDS)
		else id = pick(BR.IDS) end
		local item = BR.item(id, isOn)
		local offered = table.find(BR.offered(isOn), id) ~= nil
		local free = n < builders
		if builders == 2 and n == 1 and not isOn("anyTwoBuilds") then free = nil end
		local instant = BR.instant(id, isOn)
		local need = nil
		if item.requires and not s.stations[item.requires] then need = item.requires end
		for _, x in item.needs or {} do if not s.stations[x] then need = need or x end end
		if item.tier and SpaTier.tier(s.stations) < item.tier then need = need or ("tier" .. item.tier) end
		local should = offered and not s.stations[id] and not run[id] and not ready[id] and need == nil and (free or instant) and s.coins >= item.price
		local nn = #notes
		local t0 = os.time()
		a:up("RequestBuild", id)
		local s2, run2, n2, ready2 = st()
		local did = run2[id] ~= nil and not run[id] or (instant and s2.stations[id] and not s.stations[id] == false and false)
		if instant and not bought[id] and s2.stations[id] then did = true end
		if run2[id] and bought[id] then did = false end
		if did and not should then prob("started when it may not", what, id, need, n) end
		if did then
			bought[id] = true count("start") coinsWant -= item.price
			if run2[id] then
				local len = run2[id].ends - t0
				if len > item.seconds + 1 then prob("runs longer than shown", id, len, item.seconds) end
				if len < item.seconds - 1 then count("quicker") end
			end
		elseif should and free then prob("refused when it may", what, id, notes[#notes], n) end
		if not did and #notes == nn and offered then prob("refused in silence", what, id, need) end
		if not did and mode.v then say("no", id, notes[#notes]) end
		if not did and need and ready[need] and not string.find(notes[#notes] or "", "Tap the", 1, true) then prob("ready one not named", what, id, need, notes[#notes]) end
	elseif r < 0.65 then
		local list = {} for id in ready do table.insert(list, id) end
		local id = if #list > 0 then pick(list) elseif R() < 0.5 then pick(BR.IDS) else pick({ "station", "room", "extra", "zz" })
		task.wait(2)
		a:up("RequestCollectBuild", id)
		local s2 = a:save()
		if ready[id] then if not s2.stations[id] then prob("tap did nothing", what, id) else count("collect") end end
		for _ = 1, 3 do a:up("RequestCollectBuild", id) end
	elseif r < 0.80 then
		-- Finish now: ask, then buy, cancel, or buy late
		local slot = pick(BR.SLOTS)
		local b = s.builds[slot]
		local left = b and b.endsAt - os.time()
		local tier = left and FR.tier(left, isOn)
		task.wait(1)
		s, run, n, ready = st() b = s.builds[slot] left = b and b.endsAt - os.time() tier = left and FR.tier(left, isOn)
		local pre = table.clone(credits)
		local cr = tier and FR.creditFor(credits, tier)
		a:up("RequestFinish", slot)
		if cr then
			if not s.stations[b.item] then prob("saved Finish now not used", what, b.item, tier) end
			credits[tostring(cr)] -= 1 if credits[tostring(cr)] == 0 then credits[tostring(cr)] = nil end count("credit used")
		elseif tier then
			if s.stations[b.item] then prob("finished before paying", what, b.item) end
			local x = R()
			if x < 0.25 then UIShim.fire(MPS.PromptProductPurchaseFinished, 101, Products.id("FinishTier" .. tier), false) count("cancel")
			else
				local late = x < 0.55
				if late then skipTime(math.max(left, 1) + 2) end
				local before = table.clone(s.stations)
				local running = {} for _, bb in s.builds do table.insert(running, bb.item) end
				local readyBefore = table.clone(s.readyBuilds or {})
				local res = receipt(tier)
				UIShim.fire(MPS.PromptProductPurchaseFinished, 101, Products.id("FinishTier" .. tier), true)
				task.wait(0.3)
				if not string.find(res, "PurchaseGranted") then prob("receipt not granted", res) end
				local got = {} for id in s.stations do if not before[id] then table.insert(got, id) end end
				if late then
					if #got == 0 then credits[tostring(tier)] = (credits[tostring(tier)] or 0) + 1 count("paid late, saved") else count("paid late, other build") if not table.find(running, got[1]) then prob("late pay built something not running", what, got[1]) end end
				else count("paid") if #got ~= 1 or got[1] ~= b.item then prob("paid finish gave another build", what, b.item, table.concat(got, ",")) end end
				-- the same receipt again
				rid -= 1 local g0 = 0 for _ in s.stations do g0 += 1 end receipt(tier) task.wait(0.2) local g1 = 0 for _ in s.stations do g1 += 1 end
				if g1 ~= g0 or (s.finishCredits[tostring(tier)] or 0) ~= (credits[tostring(tier)] or 0) then prob("receipt counted twice", what) end
			end
		end
	elseif r < 0.92 then
		skipTime(math.floor(R() ^ 3 * 30000)) count("wait")
	else
		task.wait(1)
		a:leave(R() < 0.5) task.wait(1)
		local away = math.floor(R() ^ 3 * 200000)
		UIShim.setDate(os.time() + away)
		fin = {}
		enter(false) count("rejoin")
	end
	local s2 = a:save()
	if s2.coins ~= coinsWant and r < 0.45 then prob("coins", what, s2.coins - c0, coinsWant - c0) end
	check(what)
	if R() < 0.4 then task.wait(1.3) check(what .. " later") task.wait(0.05 + 0.9 * (1 - os.clock() % 1)) evcheck(what) end
end
skipTime(200000)
for id in table.clone(a:save().readyBuilds or {}) do task.wait(0.6) a:up("RequestCollectBuild", id) end
task.wait(3)
check("end") evcheck("end")
local left = {} for _, id in BR.offered(isOn) do if not a:save().stations[id] then table.insert(left, id) end end
local f = evcheck("end")
local stand = {} if f then for _, c in f:GetChildren() do table.insert(stand, c.Name) end end table.sort(stand)
local out = {} for k, v in stat do table.insert(out, k .. "=" .. v) end table.sort(out)
say("DONE", table.concat(out, " ")) say("not built:", table.concat(left, ",")) say("stands:", table.concat(stand, ","))
for k, v in problems do say("TOTAL", k, v) end
