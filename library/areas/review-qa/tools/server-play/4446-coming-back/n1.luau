-- notifications for players who leave: what is queued and what is sent over three days
local only = { DataService = true, NotifyService = true, DayService = true, EventService = true, NetService = true }
game.GameId = mode.dev and 10778775478 or 10778773655
for _, n in { "DataService", "NetService", "DayService", "EventService", "Telemetry", "NotifyService" } do all[n] = UIShim.require(SV .. n) end
for n, s in all do if s.Init then s.Init(all) end end
for n in only do task.spawn(all[n].Start) end
task.wait(1)
local H = 3600
UIShim.setDate(1798221600 + (mode.at or 0) * H) -- Dec 25 1 PM ET
task.wait(2)
print("date", os.date("!%c", os.time()), "secret/ready", RS:GetAttribute("NotifyBuildReady"), RS:GetAttribute("NotifyEventReady"))
local BR, ER = S("BuildRules"), S("ExpeditionRules")
local long
for _, id in BR.IDS do if BR.ITEMS[id].seconds >= 3600 and (long == nil or BR.ITEMS[id].seconds < BR.ITEMS[long].seconds) then long = id end end
print("long item", long, BR.ITEMS[long].seconds, "notify flags", LiveFlags.isOn("expeditionNotify"), LiveFlags.isOn("longBuildOffer"), LiveFlags.isOn("eventDing"))
local host = join("Host", 900, { first = true })
local function mk(name, id, build, exp, asked)
	local now = os.time()
	local s = rich({})
	s.pets = {}
	s.builds = if build then { room = { item = long, startAt = now, endsAt = now + build * H } } else {}
	s.stations.SpaTier3 = nil
	s.expeditions = { wins = {}, crews = if exp then { ["1"] = { key = exp[1], pets = { 1 }, startAt = now, endsAt = now + exp[2] * H } } else {} }
	s.asks = { notifyAsk = asked or nil }
	all.DataService.stored[id] = s
	local b = join(name, id)
	b.what = name
	return b
end
local cases = {
	mk("build4h", 1, 4), mk("build4h+hard2h", 2, 4, { "hard", 2 }), mk("build4h+extreme8h", 3, 4, { "extreme", 8 }),
	mk("extreme8h", 4, nil, { "extreme", 8 }), mk("build4h asked", 5, 4, nil, true), mk("hard2h asked", 6, nil, { "hard", 2 }, true),
	mk("build4h+hard2h asked", 7, 4, { "hard", 2 }, true), mk("nothing asked", 8, nil, nil, true), mk("build30h asked", 9, 30, nil, true),
}
task.wait(3)
for _, b in cases do assert(b:save(), b.name) b:leave() end
task.wait(3)
local left = os.time()
local names = {}
for _, b in cases do names[tostring(b.id)] = b.name end
for name, m in UIShim.maps do for k, e in m.data do print("  queued", name, names[k], e.v.kind or e.v.id or e.v.item, string.format("+%.1f h", (e.s - left) / H)) end end
for _ = 1, 72 * 4 do UIShim.setDate(os.time() + 840) task.wait(60.5) end
for _, r in UIShim.http do local id = string.match(r.url, "users/(%d+)/") print(string.format("  SENT %-24s %-16s +%.1f h", names[id] or id, r.body.payload.analytics_data.category, (r.at - left) / H)) end
for name, m in UIShim.maps do for k, e in m.data do if names[k] then print("  still", name, names[k]) end end end
