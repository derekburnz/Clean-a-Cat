-- several players joining in the same moment, each client listening at its own time (readyFirst, issue 4535)
boot() task.wait(2)
local ids = { 611, 612, 613, 614 }
local ready = { [611] = 0.3, [612] = 2, [613] = 5, [614] = 70 }
for _, id in ids do net.put(id, rich({ coins = id * 10 })) end
net.put(620, rich({ coins = 1 }))
mode.ready = 0.3
local solo = join("Solo", 620) task.wait(8)
local want = {} for n in solo.seen do want[n] = true end
local bots2, early, first = {}, {}, {}
for _, id in ids do
	mode.ready = ready[id]
	local t0 = os.clock()
	local b = join("P" .. id, id)
	b.t0 = t0 bots2[id] = b
	b.onEvent = function(n, ...)
		local t = os.clock() - t0
		if t < math.min(ready[id], 60) then early[id] = (early[id] or 0) + 1 end
		first[id] = first[id] or t
		if n == "Builds" and b.builds == nil then b.builds = (...) end
		if n == "Coins" or n == "CoinsChanged" then b.coinsSeen = (...) end
	end
end
task.wait(80)
for _, id in ids do
	local b, miss = bots2[id], {}
	for n in want do if not b.seen[n] then table.insert(miss, n) end end
	local other = false
	say("RESULT", id, "ready", ready[id], "first event at", first[id], "early", early[id] or 0, "in", b:save() ~= nil, "JoinSent", b.seen.JoinSent, "missing", table.concat(miss, ","), "kinds", (function() local k = 0 for _ in b.seen do k += 1 end return k end)())
end
