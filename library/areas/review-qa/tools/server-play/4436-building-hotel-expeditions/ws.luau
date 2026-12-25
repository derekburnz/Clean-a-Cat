boot()
local s = rich({ coins = 1e6 }) s.workers = {}
s.stations = { SecondTub = true, Counter1 = true, WaitSeats1 = true, WaitSeats2 = true }
all.DataService.stored[101] = s
local a = join("Ann", 101, {}) task.wait(3)
local function st() local t = {} for _, d in workspace:GetDescendants() do if string.find(d.Name, "WaitSeats") and d.Parent and not string.find(d.Parent.Name, "WaitSeats") then t[#t + 1] = d.Name end end return table.concat(t, ",") end
say("INFO start", st(), "tier", a:save().spaTier)
for _, id in { "WaitSeats3" } do a:up("RequestBuild", id) task.wait(1) end
local b = a:save().builds.station say("INFO running", b and b.item, st())
if b then b.endsAt = os.time() end task.wait(3)
say("INFO ready", (a:save().readyBuilds or {}).WaitSeats3 ~= nil, st(), "built", a:save().stations.WaitSeats3)
say("DONE")
