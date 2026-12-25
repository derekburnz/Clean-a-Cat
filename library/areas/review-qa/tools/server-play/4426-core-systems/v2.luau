boot()
D = all.DataService D.LOAD = 0.3
D.stored[101] = rich()
local a = join("Ann", 101) task.wait(6)
local plot = plotOf(a:slot())
local pv = plot:GetPivot()
say("pivot", pv.Position, "slotFrame", SpaLayout.slotFrame(a:slot()).Position)
local rows = {}
for _, d in plot:GetDescendants() do
	if d:IsA("BasePart") and d.CanCollide and d.Transparency < 1 and d.Size.Y > 5 and (d.Size.X > 3 or d.Size.Z > 3) then
		local c = pv:ToObjectSpace(d.CFrame)
		local s = d.Size
		local r = c.Rotation * s
		local hx, hz = math.abs(r.X) / 2, math.abs(r.Z) / 2
		table.insert(rows, string.format("%-45s x %.1f..%.1f z %.1f..%.1f y %.1f..%.1f", string.sub(d.Parent.Name .. "/" .. d.Name, 20, 80), c.X - hx, c.X + hx, c.Z - hz, c.Z + hz, c.Y - s.Y / 2, c.Y + s.Y / 2))
	end
end
table.sort(rows)
for _, r in rows do print(r) end
