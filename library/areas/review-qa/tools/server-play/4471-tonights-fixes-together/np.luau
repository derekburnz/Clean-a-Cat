-- a player played by the goal card: new (no SAVE) or from a stored save. min= minutes a visit, visits=, wash= seconds, gap= hours between visits, dump
local GuideRules, GuideViewRules, BuildRules, TS = S("GuideRules"), S("GuideViewRules"), S("BuildRules"), S("TownStallRules")
local on = LiveFlags.isOn
math.randomseed(mode.seed or 1)
boot()
local function ser(v) if type(v) == "table" then local o = {} for k, x in v do table.insert(o, "[" .. (if type(k) == "string" then string.format("%q", k) else tostring(k)) .. "]=" .. ser(x)) end return "{" .. table.concat(o, ",") .. "}" elseif type(v) == "string" then return string.format("%q", v) elseif type(v) == "number" then return if v == math.huge then "math.huge" else string.format("%.17g", v) else return tostring(v) end end
if SAVE then local s = SAVE if mode.old then s.lastSeen = os.time() - 40 * 86400 s.createdAt = os.time() - 60 * 86400 end all.DataService.stored[101] = s end
local a, last, lastAt, crumbs
local bad = {}
local function prob(k, ...) bad[k] = (bad[k] or 0) + 1 if bad[k] <= 3 then say("PROBLEM", k, ...) end end
local function line()
	return GuideViewRules.line(a:attr("GuideAt"), a:attr("GuideCount"), on("guideSmall"), a:attr("GuideReady"), on("toolLevels"), on("goalPace"), on("goalLevelWord"), on("firstLoud"), on("goalEnd"), on("crateGoal"))
end
local place0, done = 0, {}
local function card()
	local l = line()
	local s = if l then `{l.place}/{l.total} {l.id} "{l.text}" {l.progress or ""} {if l.ready then "CLAIM" else ""}` else "(no goal)"
	if s ~= last then
		if not mode.q then say("GOAL", s, "coins", a:save().coins, `(+{math.floor(os.clock() - (lastAt or 0))}s)`) end last = s lastAt = os.clock()
		if l and l.place and l.total then if l.place > l.total then prob("place over total", s) end if l.place < place0 and not mode.flip then prob("place went back", place0, s) end place0 = l.place end
	end
	return l
end
local function act(l)
	if l.ready then task.wait(1.5) if mode.noclaim and math.random() < 0.5 then return false end done[l.id] = true a:up("RequestGuideClaim") task.wait(0.3) return true end
	local id, sv = l.id, a:save()
	local c = sv.coins
	local function try(name, ...) local b = a:save().coins a:up(name, ...) task.wait(0.3) return a:save().coins ~= b end
	if id == "hireJo" and c >= 300 then return try("RequestHireWorker", "Jo") end
	if id == "hireSam" and c >= 1200 then return try("RequestHireWorker", "Sam") end
	if id == "playGift" then a:up("RequestPlayGift") task.wait(0.3) return line().ready end
	if (id == "shampooBuy" or id == "shampoo1" and (sv.supplies.BubbleShampoo or 0) == 0) and c >= 360 then return try("RequestBuySupply", "BubbleShampoo") end
	if id == "shampoo1" and (sv.supplies.BubbleShampoo or 0) > 0 and not string.find(a:attr("SupplyReady") or "", "BubbleShampoo") then a:up("RequestReadySupply", "BubbleShampoo", true) return true end
	if id == "sponge2" then return try("RequestBuyTool", "BubbleSoap") end
	if id == "joLevel2" then return try("RequestWorkerLevel", "Jo") end
	if id == "checkin" then a:up("RequestCheckin") task.wait(0.3) return line().ready end
	if id == "indexClaim" then a:up("RequestClaimAll", "index") task.wait(0.3) return line().ready end
	if id == "crate1" or id == "crates3" then for k, n in sv.crates do if n > 0 then a:up("RequestOpenCrate", k) task.wait(0.5) return true end end end
	if id == "petJo" and sv.pets[1] then a:up("RequestPlacePet", sv.pets[1].id, "Jo1") task.wait(0.3) return true end
	if id == "visitStall" then local at = SpaLayout.townAttachment(TS.SPOT) if at then a:near(at.WorldPosition) task.wait(1) a:up("BuyStallItem", TS.FREE_SLOT, TS.windowFor(os.time(), TS.stockOn(on))) task.wait(0.5) return line().ready end end
	if id == "findGift" then local at = a:attr("GoalGiftAt") if at then a:near(at) task.wait(1.5) return line().ready end end
	if string.find(id, "[Ee]xped") or string.find(id, "[Tt]rip") then
		local Exp = S("ExpeditionRules")
		a:near(SpaLayout.spot(S("ExpansionRules").SPOT, a.p).Position)
		local ex = Exp.clean(sv.expeditions)
		for k in ex.crews do a:up(Exp.COLLECT_REMOTE, k) end
		local spare = Exp.spare(sv.pets, Exp.clean(sv.expeditions), nil)
		if spare[1] then a:up(Exp.START_REMOTE, Exp.LIST[1].key, { spare[1].id }) end
		return line().ready
	end
	for _, list in { GuideRules.VARIETY, GuideRules.EARLY_LIST } do for _, step in list do if step.id == id and step.build then
		for _, slot in BuildRules.SLOTS do a:up("RequestCollectBuild", slot) end
		for k in table.clone(sv.readyBuilds or {}) do a:up("RequestCollectBuild", k) end
		if sv.stations[step.build] then return true end
		for _, b in sv.builds do if b.item == step.build then return false end end
		return try("RequestBuild", step.build)
	end end end
	-- anything else a shop could sell: helper levels and tools
	if string.find(id, "Level") then for _, w in S("WorkerRules").IDS do if string.find(string.lower(id), string.lower(w), 1, true) then return try("RequestWorkerLevel", w) end end end
	return false
end
local prev
for v = 1, mode.visits or 1 do
	a = join("Ann", 101, { first = v == 1 })
	a.onEvent = function(n, ...) local x = table.pack(...) if n == "Notice" and not mode.q then say("   notice", x[1], x[2], x[3] or "") end end
	a:open()
	local sv = a:save()
	if prev then for k, n in prev do local now = if k == "coins" then sv.coins else #sv.pets if now < n then prob("less after rejoin", k, n, now) end end end
	local ends, fails = os.clock() + (mode.min or 12) * 60, 0
	while os.clock() < ends do
		local l, tries = card(), 0
		while l and tries < 14 and act(l) do tries += 1 task.wait(1) l = card() end
		if mode.topup and a:save().coins < 3000 then a:save().coins += 3000 end
		if a:wash(mode.wash or 15) then fails = 0 else fails += 1 task.wait(2) if a:carry() == "arms" then a:place() end if fails > 5 then prob("STUCK", l and l.id, a:carry()) break end end
	end
	prev = { coins = a:save().coins, pets = #a:save().pets }
	a:leave(true)
	task.wait(3)
	if (mode.gap or 0) > 0 then UIShim.setDate(os.time() + mode.gap * 3600) task.wait(2) end
end
local s = all.DataService.stored[101]
local st = {} for k in s.stations do table.insert(st, k) end table.sort(st)
say("DONE", "goal", last, "coins", s.coins, "stars", s.stars, "washes", a.washes, "stations", table.concat(st, ","))
for k, n in bad do say("TOTAL", k, n) end
if mode.dump then print("SAVEJSON " .. ser(s)) end
