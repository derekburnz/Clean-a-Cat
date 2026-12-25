boot()
D = all.DataService D.LOAD = 0.3
D.stored[101] = rich()
local a = join("Ann", 101) task.wait(2)
local b = join("Bob", 102) task.wait(2)
say("visiting switch", LiveFlags.isOn("visiting"), a:attr("VisitorsAllowed"), "inside", SpaLayout.inside(), "big", SpaLayout.big(), "ring", SpaLayout.ring())
a:up("RequestVisiting", false)
local pv = SpaLayout.slotFrame(a:slot())
local function loc() local p = pv:PointToObjectSpace(b.root.Position) return string.format("%.1f,%.1f,%.1f", p.X, p.Y, p.Z) end
for _, n in { "SpotTub", "SpotSpawn", "SpotMascot", "SpotCounterCat1", "SpotQueue1", "SpotDoorWay", "SpotBackDoor", "SpotWaitSeats", "SpotBuilder", "SpotVip" } do
	if SpaLayout.plotSpot(n) then
		local at = SpaLayout.slotSpot(n, a:slot())
		b:near(at.Position)
		local before = loc()
		task.wait(1)
		say(n, before, "->", loc())
	end
end
local at = SpaLayout.slotSpot("SpotDoorWay", a:slot())
for _, x in { { -25, -20 }, { -25, 15 }, { 18, 18 }, { 0, 20 }, { 0, -22 }, {0, 0}, {0,30}, {0,-24}, {0,-30} } do
	b.root.CFrame = pv * CFrame.new(x[1], 3, x[2]) local before = loc() task.wait(1) say("x,z", before, "->", loc())
end
say(table.concat(b.notices, " | "))
