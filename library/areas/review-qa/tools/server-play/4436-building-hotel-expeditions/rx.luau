-- issue 4441: the refund of the hotel's extra rooms, in every state a save can be in when the switch goes on
rawset(game, "GameId", 10778773655) pcall(function() game.GameId = 10778773655 end)
local Products, MPS = S("Products"), game:GetService("MarketplaceService")
boot()
local FL = LiveFlags.ATTRIBUTE_PREFIX .. "roomsGone"
local function flag(v) RS:SetAttribute("UIGatePin_roomsGone", v) RS:SetAttribute(FL, v) end
local id = 200
local bad = 0 local BASE = 0
local function case(name, edit, want, opts)
	opts = opts or {}
	flag(opts.on == true)
	id += 1
	local s = rich({ coins = 1000 })
	s.oldRefunds = { BrushTable = true, Dryer = true, VipRoom = true, BubbleBath = true, Pawdicure = true }
	s.stations.HotelRoom3, s.stations.HotelRoom4 = nil, nil
	edit(s)
	all.DataService.stored[id] = s
	local a = join("P" .. id, id, {})
	local fin = {}
	a.onEvent = function(n, x) if n == "BuildFinished" then table.insert(fin, x) end end
	for _ = 1, 60 do if a:save() then break end task.wait(0.2) end task.wait(2)
	if opts.before then opts.before(a) end
	if not opts.on then flag(true) end
	task.wait(2.5)
	if opts.after then opts.after(a) end
	local got = a:save().coins - 1000 - (BASE or 0)
	a:leave(true) task.wait(1)
	local b = join("P" .. id, id, {}) for _ = 1, 60 do if b:save() then break end task.wait(0.2) end task.wait(3)
	local again = b:save().coins - 1000 - (BASE or 0)
	local run = 0 for _ in b:save().builds do run += 1 end
	local ready = 0 for _ in b:save().readyBuilds or {} do ready += 1 end
	local lines = {} for _, l in a.notices do if string.find(l, "back") or string.find(l, "ready") then table.insert(lines, l) end end
	local ok = got == want and again == want and run == (opts.run or 0) and ready == 0 and #fin == (opts.fin or 0)
	if not ok then bad += 1 end
	say("INFO", ok and "ok " or "BAD", name, "back", got, "after rejoin", again, "running", run, "ready", ready, "scenes", #fin, "|", table.concat(lines, " / "), opts.note and opts.note(b) or "")
	b:leave(true) task.wait(1)
end
local far = function() return os.time() + 5000 end

case("no rooms (the away pay)", function() end, 9159) BASE = 9159
case("room 3 built, in game", function(s) s.stations.HotelRoom3 = true end, 3000)
case("both built, in game", function(s) s.stations.HotelRoom3 = true s.stations.HotelRoom4 = true end, 11000)
case("both built, joins after", function(s) s.stations.HotelRoom3 = true s.stations.HotelRoom4 = true end, 11000, { on = true })
case("room 3 building", function(s) s.builds = { room = { item = "HotelRoom3", endsAt = far() } } end, 3000)
case("room 3 building, joins after", function(s) s.builds = { room = { item = "HotelRoom3", endsAt = far() } } end, 3000, { on = true })
case("room 3 building in the extra slot", function(s) s.stations.Garden = nil s.builds = { room = { item = "Garden", endsAt = far() }, extra = { item = "HotelRoom3", endsAt = far() } } end, 3000, { run = 1 })
case("room 4 waits for its tap", function(s) s.stations.HotelRoom3 = true s.readyBuilds = { HotelRoom4 = os.time() - 50 } end, 11000)
case("room 4 waits, joins after", function(s) s.stations.HotelRoom3 = true s.readyBuilds = { HotelRoom4 = os.time() - 50 } end, 11000, { on = true })
case("room 4 finished while away", function(s) s.stations.HotelRoom3 = true s.builds = { room = { item = "HotelRoom4", endsAt = os.time() - 50 } } end, 11000, { on = true })
case("a room and an old station", function(s) s.stations.HotelRoom3 = true s.stations.BrushTable = true s.oldRefunds.BrushTable = nil end, 3040, { on = true })
case("Finish now open as it goes on", function(s) s.builds = { room = { item = "HotelRoom3", endsAt = os.time() + 1000 } } end, 3000, {
	before = function(a) a:up("RequestFinish", "room") end,
	after = function(a) say("INFO receipt", tostring(MPS.ProcessReceipt({ ProductId = Products.id("FinishTier2"), PlayerId = a.id, PurchaseId = "x1", CurrencyType = Enum.CurrencyType.Robux, CurrencySpent = 15 }))) end,
	note = function(b) return "saved Finish now tier 2: " .. tostring(b:save().finishCredits["2"]) end })
case("tries to buy a room after", function(s) end, 0, { on = true, before = function(a) a:save().coins += 0 a:up("RequestBuild", "HotelRoom3") end })
-- expeditions off: rooms are back as they were
flag(true) RS:SetAttribute("UIGatePin_hotelExpeditions", false) RS:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. "hotelExpeditions", false)
case("expeditions off", function(s) s.stations.HotelRoom3 = true end, 0, { on = true })
say("DONE bad", bad)
