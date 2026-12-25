-- gl: Main Quests from place `from` on. how=order|early (everything done before it is asked)|rejoin|late
boot() task.wait(4)
local D, G, GV, B = all.DataService, S("GuideRules"), S("GuideViewRules"), S("BuildRules")
local on = LiveFlags.isOn
local base = G.baseFor(on)
local sv = rich({ coins = mode.coins or 60000 })
sv.guide = { at = base + (mode.from or 20), count = 0 }
sv.pets = {} sv.workers = { Jo = { mode = "auto", level = 5 } }
for _, id in { mode.from < 25 and "ThirdTub" or "FourthTub", "FourthTub", "Counter2", "Counter3", "WaitSeats2", "WaitSeats3", "SpaTier3", "SpaTier4", "Garden", "GardenPatch" } do sv.stations[id] = nil end
if mode.how ~= "order" then sv.coins = 200000 end
D.stored[600] = sv
local b = join("Gil", 600) b:open()
local paidSum, T0s = 0, os.clock()
local function line() return GV.line(b:attr("GuideAt"), b:attr("GuideCount"), on("guideSmall"), b:attr("GuideReady"), on("toolLevels"), on("goalPace"), on("goalLevelWord"), on("firstLoud"), on("goalEnd"), on("crateGoal")) end
local function rejoin() b:leave() task.wait(25) b = join("Gil", 600) b:open() end
local function stepOf(id) for i = 1, 60 do local s = G.stepNow(base + i, on) if s and s.id == id then return s end end end
local seen, last, since = 0, nil, os.clock()
local function tryBuilds(id)
	for _, slot in B.SLOTS do b:up("RequestCollectBuild", slot) end
	for k in b:save().readyBuilds or {} do b:up("RequestCollectBuild", k) end
	if id and not b:save().stations[id] then b:up("RequestBuild", id) end
end
if mode.how == "early" then for r = 1, 30 do for _, id in B.offered(on) do tryBuilds(id) end b:up("RequestHireWorker", "Sam") for _, x in b:save().builds do x.endsAt = os.time() + 5 end task.wait(10) end local o = {} for k in b:save().stations do table.insert(o, k) end say("DONE early built", #o) end
local stop = os.clock() + (mode.min or 240) * 60
while os.clock() < stop do
	local l = line() if mode.v then say("DONE step", l and l.id, #b:save().builds, b:save().coins, b:save().stations.SpaTier3) end
	if l == nil then say("DONE card empty, all goals paid", seen, "coins paid", paidSum) break end
	if l.id ~= last then say("DONE GOAL", `{l.place}/{l.total}`, l.id, l.text, l.progress or "", l.reward, "ready", l.ready) last = l.id since = os.clock() if mode.how == "rejoin" then rejoin() local m = line() if m == nil or m.id ~= l.id then say("PROBLEM rejoin moved", l.id, m and m.id) end end end
	if l.ready then
		if mode.how == "late" then for _ = 1, 3 do b:wash(12) end end
		if mode.how == "rejoin" then rejoin() local m = line() if m == nil or m.id ~= l.id or not m.ready then say("PROBLEM ready lost on rejoin", l.id) end end
		local got = 0
		all.Telemetry.onEconomy(function(p, c, f, t, sku, a) if sku == "guide_reward" and got >= 0 then got += a end end)
		for _ = 1, 4 do UIShim.fireAs(b.p, Remotes.event("RequestGuideClaim")) end task.wait(0.8)
		paidSum += got seen += 1
		if `+{got}` ~= l.reward then local m = line() say("PROBLEM? paid", got, "shown", l.reward, l.id, "next", m and m.id) end
		got = -1e9
	else
		local st = stepOf(l.id)
		if st and st.build then tryBuilds(st.build) elseif l.id == "hireSam" then b:up("RequestHireWorker", "Sam") end
		if st and st.build and next(b:save().builds) ~= nil then for _, x in b:save().builds do x.endsAt = math.min(x.endsAt, os.time() + 25) end task.wait(30) else b:wash(15) end
	end
	if os.clock() - since > 3600 * 2 then say("PROBLEM stuck two hours", l.id, l.progress, "coins", b:save().coins) break end
end
