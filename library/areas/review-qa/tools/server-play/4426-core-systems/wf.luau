local CatRules, FiveStarRules, RecapRules, SupplyRules, ToolRules, SpaRules, DirtRules, SpecialRules =
	S("CatRules"), S("FiveStarRules"), S("RecapRules"), S("SupplyRules"), S("ToolRules"), S("SpaRules"), S("DirtRules"), S("SpecialRules")
local dbg = mode.v ~= nil
boot()
local save = rich({ coins = mode.coins or 20000 })
if mode.nohelp then save.workers = {} end
if mode.new then save.asks = {} else save.asks[SpecialRules.FIRST_DONE] = true end
if mode.poor then save.tools = {} end
all.DataService.stored[101] = save
local a = join("Ann", 101, { first = true })
local problems, stat = {}, {}
local function prob(k, ...) problems[k] = (problems[k] or 0) + 1 if problems[k] <= (mode.show or 3) then local t = {} for _, v in { ... } do table.insert(t, tostring(v)) end say("PROBLEM", k, table.concat(t, " | ")) end end
local function count(k) stat[k] = (stat[k] or 0) + 1 end
local line, hearts, dirts = {}, {}, {}
local tub = nil -- { id, kind, at }
local lastArms = nil
local hist = {}
local function h(...) local t = { string.format("%.1f", os.clock() - T0) } for _, v in { ... } do table.insert(t, tostring(v)) end table.insert(hist, table.concat(t, " ")) if #hist > 14 then table.remove(hist, 1) end if dbg then print(table.concat(t, " ")) end end
local function dump() for _, l in hist do print("        " .. l) end end
local suppliesBefore
local function held() local s = a:save() local o = {} for _, i in SupplyRules.ITEMS do o[i] = SupplyRules.count(s.supplies or {}, i) end return o end
local gaveUp = {}
a.onEvent = function(n, ...)
	local x = table.pack(...)
	if n == "CustomerQueue" then
		line, dirts, hearts = x[1], x[3] or {}, x[4] or {}
		if #line > (a:attr("BenchSize") or 6) then prob("line over bench", #line, a:attr("BenchSize")) dump() end
		if #line ~= #dirts or #line ~= #hearts then prob("lists differ", #line, #dirts, #hearts) end
	elseif n == "CatReady" then
		if tub == nil or tub.id ~= x[1] or tub.fresh then
			tub = { id = x[1], kind = x[2], at = os.clock(), dirt = x[7], needs = x[3], strokes = x[6], again = lastArms and lastArms.again, ready = a:attr("SupplyReady"), soap = a:attr("SupplySpeed") }
			if gaveUp[x[2]] then tub.at = gaveUp[x[2]] tub.again = true count("again") end
		end
		h("CatReady", x[1], x[2], "dirt", x[7], "strokes", x[6])
		if lastArms and lastArms.kind ~= x[2] then prob("tub cat is not the one in arms", lastArms.kind, x[2]) dump() end
	elseif n == "PhotoPaid" then
		count("paid")
		local r = RecapRules.clean(x[4])
		h("PhotoPaid", x[1], x[2])
		if x[4] ~= nil and r == nil then prob("recap refused by client") dump() end
		if r then
			if RecapRules.total(r) ~= x[2] then prob("recap sum", RecapRules.total(r), x[2]) dump() end
			if tub and tub.kind ~= r.cat then prob("recap cat", tub.kind, r.cat) end
			if tub and tub.id == x[1] then
				local steps = DirtRules.timedSteps(tub.needs, LiveFlags.isOn("foamSplit"))
				local secs = math.max((tub.bowAt or os.clock()) - tub.at, 0)
				local e = FiveStarRules.earned(math.max(secs, 2 * steps), steps, tub.heart or 1)
				local got = FiveStarRules.unpack(r.earned)
				if got and secs >= steps then
					for i = 2, 3 do if e[i] ~= got[i] then prob("star " .. i .. " expected " .. tostring(e[i]), "secs", secs, "steps", steps, "retaken", tub.again) dump() break end end
				end
			end
		end
	elseif n == "CustomerLeft" then gaveUp[x[2]] = nil h("CustomerLeft", x[1], x[2])
	elseif n == "CatGaveUp" then if tub and tub.id == x[1] then if x[3] == true then gaveUp[tub.kind] = nil else gaveUp[tub.kind] = tub.at end end h("GaveUp", x[1], x[2], x[3])
	elseif n == "Notice" then h("notice", x[2])
	elseif n == "HelperPaid" then count("helper") end
end
a.p:GetAttributeChangedSignal("CarryCat"):Connect(function() h("carry", a:attr("CarryCat"), a:attr("CarryKind")) end)
a:open()
task.wait(12)
local function folderCount()
	local plot = plotOf(a:slot())
	local n, f = 0, plot:FindFirstChild("CustomerLine") or plot:FindFirstChild("Customers")
	if f == nil then return nil end
	for _, c in f:GetChildren() do if c:GetAttribute("LineLeaving") ~= true then n += 1 end end
	return n
end
local rnd = Random.new(mode.seed or 1)
local function R() return rnd:NextNumber() end
local function pick(t) if #t == 0 then return nil end return t[math.clamp(math.floor(R() * #t) + 1, 1, #t)] end
local ends = os.clock() + (mode.min or 30) * 60
local stuck, lastPaid = 0, 0
while os.clock() < ends do
	local carry = a:carry()
	-- odd things in between
	local r = R()
	if r < 0.08 then local i = pick(SupplyRules.ITEMS) a:up("RequestReadySupply", i, R() < 0.7) h("ready", i)
	elseif r < 0.12 then local i = pick(SupplyRules.ITEMS) a:up("RequestBuySupply", i) h("buy", i)
	elseif r < 0.13 then a:up("RequestBuyTool", pick(ToolRules.IDS)) h("tool")
	elseif r < 0.15 then a:up("RequestCat") h("askcat")
	elseif r < 0.17 then local i = 1 + math.floor(R() * 5) a:up("RequestPickCustomer", i) h("pick", i)
	elseif r < 0.18 then a:up("RequestGiveUp", a.cat and a.cat.id) h("giveup odd")
	elseif r < 0.19 then a:up("RequestCatBack") h("back odd") end
	carry = a:carry()
	if carry == "door" then
		local place = if R() < 0.5 then 1 else 1 + math.floor(R() * math.max(#line, 1))
		local want = line[place]
		local ok, spot = pcall(function() return all.FigureService.counterCatSpot(place, a:slot()).Position end)
		if ok then a:near(spot) end
		local before = #line
		local h0 = hearts[place]
		a:up("RequestTakeCat", place)
		if a:carry() == "arms" then
			count("take") h("took", place, want)
			lastArms = { kind = a:attr("CarryKind"), again = false }
			if a:attr("CarryKind") ~= want and line[place] ~= want then prob("took another cat", place, want, a:attr("CarryKind")) dump() end
			if a:attr("CarryKind") ~= want then count("take raced") end
			tub = nil
			task.wait(R() * 6)
			if R() < 0.25 then
				a:up("RequestCatBack") h("cat back", a:carry()) count("back")
				if a:carry() ~= "door" then task.wait(2) a:up("RequestCatBack") end
			else
				a:near(a:tub()) a:up("RequestPlaceCat") task.wait(0.3)
				if a:carry() == "arms" then task.wait(1) a:up("RequestPlaceCat") end
			end
		else task.wait(0.6) stuck += 1 if stuck > 60 then prob("cannot take", place, want, #line) dump() stuck = 0 task.wait(5) end end
	elseif carry == "arms" then
		a:near(a:tub()) a:up("RequestPlaceCat") task.wait(1)
	elseif a.cat and tub and not tub.done then
		stuck = 0
		local c = a.cat
		local pace = pick({ 1, 3, 6, 10, 25 })
		local quit = if R() < 0.2 then math.floor(R() * 4) else 9
		local steps = DirtRules.timedSteps(tub.needs, LiveFlags.isOn("foamSplit"))
		task.wait(pace * math.max(steps - 1, 0) + 0.6)
		local mine = tub
		if quit > 0 then a.seq += 1 a:up("ReportScrubbed", c.id, a.seq) h("scrubbed") end
		if quit > 1 then for i = 1, c.strokes + 2 do if a.stage and a.stage.st == "fluffed" and a.stage.id == c.id then break end a.seq += 1 a:up("ReportBrushStroke", c.id, a.seq) task.wait(pace / c.strokes + 0.05) end h("brushed", a.stage and a.stage.st) end
		if quit > 2 then a.seq += 1 a:up("RequestPickBow", c.id, a.seq, pick(SpaRules.BOWS)) if a.stage and a.stage.st == "styled" then mine.bowAt = os.clock() - 0.15 end h("bow", a.stage and a.stage.st) end
		if quit < 9 then
			local kind, was = c.kind, #line
			a:up("RequestGiveUp", c.id) h("give up", c.kind, "line", was) count("giveup")
			if a:carry() == nil and tub == mine then task.wait(2.2) a:up("RequestGiveUp", c.id) if a:carry() == nil and tub == mine then prob("give up did nothing", a.stage and a.stage.st) dump() end end
			a.cat = nil
			tub = nil
		else
			local n0 = stat.paid or 0
			local supBefore = held() local readyBefore = a:attr("SupplyReady")
			for i = 1, 20 do a.seq += 1 a:up("RequestPhoto", c.id, a.seq) if (stat.paid or 0) > n0 then break end if a.stage and a.stage.id ~= c.id then break end task.wait(1) end
			if (stat.paid or 0) == n0 then prob("never paid", a.stage and a.stage.st, a.stage and a.stage.id, c.id) dump() end
			mine.done = true gaveUp[mine.kind] = nil
			task.wait(R() * 4)
			a.cat = nil
			a:up("RequestCat") h("next")
		end
	else
		task.wait(1.1) a:up("RequestCat") h("ask") stuck += 1
		if stuck > 60 then prob("no cat", carry) dump() stuck = 0 end
	end
	local fc = folderCount()
	if fc and fc ~= #line then task.wait(1.5) local f2 = folderCount() if f2 ~= #line then prob("figures", f2, "line", #line, a:carry()) dump() end end
end
local out = {} for k, v in stat do table.insert(out, k .. "=" .. v) end table.sort(out)
say("DONE", table.concat(out, " "), "coins", a:save().coins)
for k, v in problems do say("TOTAL", k, v) end
