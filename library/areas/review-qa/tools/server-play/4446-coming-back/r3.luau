-- coins earned while away: many times away, helpers and window cats, a quick rejoin, against own sums
boot()
local H = 3600
local bad, n = 0, 0
local function check(ok, ...) if not ok then bad += 1 print("DIFF", ...) end end
local HR, WR, WK, LS = S("HelperAwayRules"), S("WindowRules"), S("WorkerRules"), S("LeaveSellRules")
local start = 1798221600
local id = 300
for _, lv in { {}, { 1 }, { 1, 3 }, { 5, 5, 5 }, "all5" } do
	UIShim.setDate(start) for _, away in { 5, 59, 60, 61, 600, H, 5 * H, 24 * H, 24 * H + 1, 30 * H, 9 * 24 * H } do
		id += 1 n += 1
		UIShim.setDate(start)
		local s = rich({ coins = 1000 }) s.pets = {} s.stars = 0
		if lv ~= "all5" then
			s.workers = {} for i, l in lv do s.workers[WK.IDS[i]] = { mode = "auto", level = l } end
		end
		all.DataService.stored[id] = s
		local b = join("A" .. id, id) task.wait(3)
		local promise = LS.helperRate({ helperLevels = HR.levels(b:save().workers) }, LiveFlags.isOn)
		task.wait(1)
		b:leave() task.wait(1)
		local st = all.DataService.stored[id]
		local c0, left = st.coins, st.lastSeen
		UIShim.setDate(left + away)
		local c = join("A" .. id, id) for _ = 1, 100 do if c:save() then break end task.wait(0.2) end task.wait(0.6)
		local got = c:save().coins - c0
		local real = os.time() - left
		local want = if away < 60 then 0 else math.floor(promise * math.min(away, 24 * H) / H)
		check(math.abs(got - want) <= math.max(3, want * 0.03), id, "levels", lv == "all5" and lv or table.concat(lv, "+"), "away", away, "got", got, "promised", want, "rate", promise)
		check((c:attr("AwayCoins") or 0) == got, id, "line", c:attr("AwayCoins"), got)
		check(((c:attr("AwayHelpers") == true)) == (want > 0), id, "helpers picture", c:attr("AwayHelpers"), want)
		-- leaves at once and comes back at once: nothing more
		local c1 = c:save().coins
		c:leave() task.wait(0.5)
		c1 = all.DataService.stored[id].coins
		local d = join("A" .. id, id) for _ = 1, 100 do if d:save() then break end task.wait(0.2) end task.wait(0.6)
		check(d:save().coins == c1, id, "paid twice", d:save().coins - c1)
		d:leave() task.wait(0.3)
	end
end
say("DONE cases", n, "bad", bad)
