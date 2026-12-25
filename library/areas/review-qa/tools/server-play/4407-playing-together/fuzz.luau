math.randomseed(mode.seed or 1)
if mode.defer then UIShim.deferSignals = true end
boot()
task.wait(5)
local D = all.DataService
local base = {}
local warm = join("Warm", 900) task.wait(5) warm:leave() task.wait(15)
for i = 1, 6 do base[i] = sig(plotOf(i)) end
local BuildRules, WorkerRules, PatternLookRules, CrateRules, ToolRules, SupplyRules, TownStallRules = S("BuildRules"), S("WorkerRules"), S("PatternLookRules"), S("CrateRules"), S("ToolRules"), S("SupplyRules"), S("TownStallRules")
local ChristmasRules = S("ChristmasRules")
local function pick(t) return t[math.random(#t)] end
local ids = {} for _, id in BuildRules.IDS do table.insert(ids, id) end
local acts = {
	build = function(b) b:up("RequestBuild", pick(ids)) end,
	collect = function(b) for _, s in BuildRules.SLOTS do b:up("RequestCollectBuild", s) end end,
	hire = function(b) b:up("RequestHireWorker", pick(WorkerRules.IDS)) end,
	level = function(b) b:up("RequestWorkerLevel", pick(WorkerRules.IDS)) end,
	crate = function(b) b:up("RequestOpenCrate", pick(CrateRules.KINDS)) end,
	pet = function(b) local s = b:save() if s and #s.pets > 0 then b:up("RequestPlacePet", pick(s.pets).id, pick({ "Jo1", "Sam1", "Lou1", "Jo2" })) end end,
	look = function(b) b:up("RequestPatternLook", pick(PatternLookRules.IDS)) end,
	unwear = function(b) b:up("RequestPassWear", "theme", pick({ "none", pick(PatternLookRules.IDS) })) end,
	travel = function(b) b:up("TownTravel", pick({ "Home", "Spa1", "Spa2", "Spa3", "Stall", "EventBooth" })) end,
	stall = function(b) local at = SpaLayout.townAttachment(TownStallRules.SPOT) if at then b:near(at.WorldPosition) b:up("BuyStallItem", pick(TownStallRules.SLOTS), TownStallRules.windowFor(os.time(), TownStallRules.stockOn(LiveFlags.isOn))) end end,
	gift = function(b) b:up("RequestPlayGift") end,
	check = function(b) b:up("RequestCheckin") end,
	goal = function(b) b:up("RequestGuideClaim") end,
	supply = function(b) b:up("RequestBuySupply", pick(SupplyRules.ITEMS)) b:up("RequestReadySupply", pick(SupplyRules.ITEMS), true) end,
	tool = function(b) b:up("RequestBuyTool", pick(ToolRules.IDS)) end,
	giveup = function(b) b:up("RequestGiveUp", b.cat and b.cat.id) end,
	catback = function(b) b:up("RequestCatBack") end,
	pickcust = function(b) b:up("RequestPickCustomer", math.random(2, 5)) end,
	friend = function(b) local o for p, x in bots do if x ~= b then o = x end end if o and o:slot() then b:near(o:tub()) b:up("RequestFriendWash") end end,
	visit = function(b) b:up("RequestVisiting", math.random() < 0.5) end,
	bells = function(b) local at = SpaLayout.townAttachment("Spot_EventBooth") if at then b:near(at.WorldPosition) b:up("ClaimBellGift") b:up("BuySnowCrate") b:up("RollEventGacha", 1) end end,
	advent = function(b) b:up("OpenAdventDoor", 25) b:up("OpenAdventDoor", 24) end,
	like = function(b) for p, x in bots do if x ~= b then b:up("RequestSpaHeart", x.p.UserId) end end end,
	rename = function(b) b:up("RequestRenameStaff", pick(WorkerRules.IDS), "Bubbles") end,
	fuse = function(b) b:up("RequestFuseAll", "x") end,
	decor = function(b) b:up("OpenDecorCrate") end,
	helperlook = function(b) b:up("SetHelperLook", pick(WorkerRules.IDS), pick(S("HelperLookRules").LOOKS), pick(S("HelperLookRules").SMOCKS)) end,
}
local names = {} for n in acts do table.insert(names, n) end table.sort(names)
local wcount, stopAll = 0, false
local problems = {}
local function prob(...) local t = {} for _, v in { ... } do table.insert(t, tostring(v)) end say("PROBLEM", table.concat(t, " ")) end
local function live(n)
	local id = 100 + n
	while not stopAll do
		if D.stored[id] == nil and math.random() < 0.5 then
			local r = rich() local few = {}
			for k in r.stations do if math.random() < 0.6 then few[k] = true end end
			r.stations = few
			if math.random() < 0.5 then r.workers = { Jo = { mode = "auto", level = 3 } } end
			D.stored[id] = r
		end
		local b = join("P" .. n .. "_" .. math.random(999), id)
		local stayFor = pick({ 3, 20, 60, 90, 150 }) + math.random() * 10
		local ends = os.clock() + stayFor
		task.spawn(function()
			task.wait(math.random() * 3)
			while not b.gone and os.clock() < ends and not stopAll do
				if b:save() then
					if math.random() < 0.5 then local an = pick(names) local ok, e = pcall(acts[an], b) if not ok then prob("act", an, e) end
					else
						if b:attr("SudsBox") == true then b:open() end
						local stopAt = pick({ "never", "never", "asked", "door", "arms", "tub", "scrubbed", "brushed", "styled" })
						if b:wash(5, function(s) return s == stopAt or b.gone end) then wcount += 1 end
					end
				end
				task.wait(math.random())
			end
		end)
		while os.clock() < ends and not stopAll do task.wait(0.5) end
		b:leave(math.random() < 0.5)
		task.wait(pick({ 0, 0.05, 0.5, 3, 10 }))
	end
end
local np = mode.n or 5
for n = 1, np do task.spawn(live, n) task.wait(math.random() * 5) end
local endAt = os.clock() + (mode.min or 8) * 60
while os.clock() < endAt do
	task.wait(1)
	-- two players on one slot
	local on = {}
	for p, b in bots do local s = SpaLayout.slotOf(p) if s then if on[s] then prob("two on slot", s, on[s], b.name) end on[s] = b.name end end
end
stopAll = true
task.wait(20)
for i = 1, 6 do local d = sigdiff(base[i], sig(plotOf(i))) if #d > 0 then show("LEFT plot " .. i, d, 12) end end
for _, c in WS:GetChildren() do if c.Name ~= "SpaPlots" and #c:GetChildren() > 0 and c.Name ~= "Camera" then say("ws", c.Name, #c:GetChildren(), c:GetChildren()[1].Name) end end
for _, c in Players:GetPlayers() do say("still here", c.Name) end
say("washes", wcount, "kicks", #UIShim.kicks)
for _, k in UIShim.kicks do say("kick", k[2]) end
local gone = {}
for _, e in UIShim.netlog do if e.dir == "gone" then gone[e.name] = (gone[e.name] or 0) + 1 end end
for n, c in gone do say("sent to a player who left:", n, c) end
