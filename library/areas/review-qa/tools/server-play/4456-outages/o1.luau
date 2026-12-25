-- outage scenarios on the real DataService + ProfileStore
math.randomseed(mode.seed or 1)
boot() task.wait(3)
say("studio", game:GetService("RunService"):IsStudio(), SAVES)
local r = rich({ coins = 1000 }) net.put(101, r)
local a = join("Ann", 101) task.wait(3)
say("loaded", a:save() ~= nil, a:save() and a:save().coins, "visits", a:attr("Visits"))
a:save().coins = 2000 a:leave(true) task.wait(2)
say("stored after leave", net.stored(101).coins, "session", net.stored(101) and select(2, net.stored(101)).ActiveSession)
say("--- saves down at join, back after 90 s")
net.isDown = true
local n0 = #UIShim.kicks
a = join("Ann", 101)
for i = 1, 9 do task.wait(10) say("wait", i * 10, "save", a:save() ~= nil, "kicks", #UIShim.kicks - n0, "notices", #a.notices, "calls", net.calls) end
a:up("RequestCat")
net.isDown = false
local t = os.clock() while not a:save() and os.clock() - t < 60 do task.wait(0.5) end
say("came in after recovery", os.clock() - t, a:save() and a:save().coins)
say("wash", a:wash(8))
local c = a:save().coins
say("--- down while leaving, rejoin the same server 6 s later, back 10 s after", "coins", c)
a:save().coins = 7777
net.isDown = true a:leave(true) task.wait(6)
a = join("Ann", 101) task.wait(10) net.isDown = false
t = os.clock() while not a:save() and os.clock() - t < 90 do task.wait(0.5) end
say("in after", os.clock() - t, "coins", a:save() and a:save().coins, "(7777 kept?)")
task.wait(30) say("stored", net.stored(101).coins)
if a:save() then a:leave() task.wait(3) end
say("--- shutdown while down for 10 s")
a = join("Ann", 101) task.wait(3) a:save().coins = 8888 net.isDown = true task.delay(10, function() net.isDown = false end)
local s, left = net.close() say("close took", s, "left", left, "stored", net.stored(101).coins, "session", select(2, net.stored(101)).ActiveSession)
