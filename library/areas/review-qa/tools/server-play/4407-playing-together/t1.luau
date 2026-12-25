boot()
say("booted", RS:GetAttribute("SpaPlotPlaced"))
local a = join("Ann", 101, { first = true })
task.wait(0.5)
local b = join("Bob", 102)
a:open() b:open()
say("slots", a:slot(), b:slot())
for i = 1, 3 do
 task.spawn(function() a:wash(10) end)
 b:wash(10)
end
task.wait(5)
say("washes", a.washes, b.washes, a:save().coins, b:save().coins)
for n, c in a.seen do print("  A got", n, c) end
