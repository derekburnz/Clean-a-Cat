boot()
D = all.DataService D.LOAD = 0.3
D.stored[101] = rich()
local a = join("Ann", 101) task.wait(2)
local b = join("Bob", 102) task.wait(2)
a:up("RequestVisiting", false)
local pv = SpaLayout.slotFrame(a:slot())
local plot = plotOf(a:slot())
for _, n in { "SpaHeartSign", "CleanACat_Prop_FeedbackStand" } do
	local s = plot:FindFirstChild(n, true)
	if s then local p = pv:PointToObjectSpace(s:GetPivot().Position) say(n, p, "reach", S("SpaHeartRules").REACH) end
end
local sp = pv:PointToObjectSpace(SpaLayout.slotSpot("SpotSpawn", a:slot()).Position)
say("spawn", sp)
-- like from outside
local s = plot:FindFirstChild("SpaHeartSign", true)
if s then
	b.root.CFrame = s:GetPivot() * CFrame.new(0, 3, -4)
	task.wait(1)
	b:up("LikeSpa", a:slot())
	task.wait(1)
	say("after like: at", pv:PointToObjectSpace(b.root.Position), "hearts", s:GetAttribute("SpaHeartCount"), a:save().spaHearts and a:save().spaHearts.count)
	b:up("LikeSpa", a:slot()) task.wait(1.2) b:up("LikeSpa", a:slot()) task.wait(1)
	say("twice", a:save().spaHearts.count)
end
-- travel to a closed spa
b:up("TownTravel", "Spa" .. a:slot()) task.wait(1)
say("travel", pv:PointToObjectSpace(b.root.Position)) task.wait(1) say("then", pv:PointToObjectSpace(b.root.Position))
say(table.concat(b.notices, " | "))
