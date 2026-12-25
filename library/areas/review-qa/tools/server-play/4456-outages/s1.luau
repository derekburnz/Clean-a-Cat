-- Real LiveFlagService. flags=N: the switches' store fails for the first N seconds; saves=N: the saves' store does.
-- Ann joins the moment the server starts. Prints when she gets in or is sent off, and what a rich save is owed.
math.randomseed(mode.seed or 1)
local stored = {}
for k, v in RS:GetAttributes() do if string.sub(k, 1, 9) == "LiveFlag_" and v == true then stored[string.sub(k, 10)] = true RS:SetAttribute(k, nil) end end
RS:SetAttribute(LiveFlags.READ_ATTRIBUTE, nil)
local FLAGS = LiveFlags.STORE
game:GetService("DataStoreService"):GetDataStore(FLAGS) net.data[FLAGS][LiveFlags.ALL_ENTRY] = { v = stored }
local born = os.clock()
net.isDown = function(name) local t = os.clock() - born if name == FLAGS then return t < (mode.flags or 0) end return t < (mode.saves or 0) end
local r = rich({ coins = 1000 }) r.bench = nil r.lastSeen = os.time() - 7200 r.visits = 9 net.put(101, r)
local SSS = game:GetService("ServerScriptService")
boot()
local svc for _, d in SSS:GetDescendants() do if d.Name == "LiveFlagService" then svc = require(d) end end
svc.Init({}) task.spawn(svc.Start)
local n0 = #UIShim.kicks
local a = join("Ann", 101)
local t = os.clock()
while not a:save() and #UIShim.kicks == n0 and os.clock() - t < 200 do task.wait(0.1) end
say("RESULT in", a:save() ~= nil, "after", math.floor((os.clock() - t) * 10) / 10, "kicked", #UIShim.kicks - n0, UIShim.kicks[#UIShim.kicks], "switch on", LiveFlags.isOn("loadingScreen"))
task.wait(40)
if a:save() then local c = 0 for _, n in a:save().crates do if type(n) == "number" then c += n end end say("RESULT coins", a:save().coins, "crates", c, "switch on", LiveFlags.isOn("loadingScreen"), "missed", RS:GetAttribute("LiveFlagsMissed")) end
