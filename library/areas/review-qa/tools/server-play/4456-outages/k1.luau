-- random outages, Ann leaves and comes straight back to the same server again and again: is what she left with what she gets?
math.randomseed(mode.seed or 1)
boot() task.wait(3)
net.jitter = 0.5
net.put(101, rich({ coins = 1000 }))
local stop = false
task.spawn(function() while not stop do net.isDown = true task.wait(math.random(3, 60)) net.isDown = false task.wait(math.random(2, 40)) end end)
local lost, n, kicked, longest = 0, 0, 0, 0
local want = nil
for i = 1, mode.n or 40 do
	local k0 = #UIShim.kicks
	local a = join("Ann", 101) local t = os.clock()
	while not a:save() and #UIShim.kicks == k0 and os.clock() - t < 300 do task.wait(0.1) end
	longest = math.max(longest, os.clock() - t)
	if a:save() then
		n += 1
		if want and a:save().coins < want then lost += 1 end
		task.wait(math.random() * 30)
		if a:save() then a:save().coins += 5000 want = a:save().coins end
	else kicked += 1 end
	a:leave(true) task.wait(math.random() * 12)
end
stop = true net.isDown = false task.wait(60)
say("RESULT joins in", n, "sent off", kicked, "came back with less", lost, "longest", math.floor(longest), "stored", net.stored(101).coins, "want", want)
