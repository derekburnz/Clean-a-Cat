--!strict
-- ZCloud: the sleeping Z's over a head, one look for every sleeper (sleepSmooth's cloud from CatMotion, shared with
-- HotelStroll's dozing bed guests by issue 3698, switch zRest). SleepZ holds the numbers; this makes and moves the
-- BillboardGui.
--
--   ZCloud.anchor(head, fallback) -> BasePart  the part the cloud hangs over: the head itself when it is a part, else
--                                              its biggest part (never a dirt Model, an ear or an eye inside it)
--   ZCloud.build(over, radius, name) -> (gui, labels)
--                                              a cloud over `over` for a head `radius` studs round, drawn over the cat
--                                              (AlwaysOnTop) so the head or body never hides it; all clear until drawn
--   ZCloud.draw(gui, labels, seen, t)          moves each Z up its path `t` seconds in, faded by `seen` (0 to 1)
local SleepZ = require(script.Parent:WaitForChild("SleepZ"))

local ZCloud = {}

function ZCloud.anchor(head: Instance?, fallback: BasePart): BasePart
	if head and head:IsA("BasePart") then
		return head :: BasePart
	end
	local best: BasePart? = nil
	local size = 0
	if head then
		for _, child in head:GetChildren() do
			if child:IsA("BasePart") then
				local part = child :: BasePart
				local volume = part.Size.X * part.Size.Y * part.Size.Z
				if volume > size then
					best, size = part, volume
				end
			end
		end
	end
	return best or fallback
end

function ZCloud.build(over: BasePart, radius: number, name: string): (BillboardGui, { TextLabel })
	local w, h, side, up = SleepZ.place(radius)
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = UDim2.fromScale(w, h) -- studs
	gui.StudsOffset = Vector3.new(side, up, 0)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	gui.MaxDistance = SleepZ.MAX_DISTANCE
	gui.Adornee = over
	local labels: { TextLabel } = {}
	for i = 1, SleepZ.COUNT do
		local z = Instance.new("TextLabel")
		z.Name = "Z" .. i
		z.BackgroundTransparency = 1
		z.AnchorPoint = Vector2.new(0.5, 0.5)
		z.Text = if i == SleepZ.COUNT then "Z" else "z"
		z.Font = Enum.Font.FredokaOne
		z.TextColor3 = Color3.fromHex("FFFFFF")
		z.TextStrokeColor3 = Color3.fromHex("5B6B9A")
		z.TextScaled = true
		z.TextTransparency = 1
		z.TextStrokeTransparency = 1
		z.Parent = gui
		labels[i] = z
	end
	gui.Parent = over
	return gui, labels
end

function ZCloud.draw(gui: BillboardGui, labels: { TextLabel }, seen: number, t: number)
	local box = gui.Size
	local aspect = box.X.Scale / math.max(box.Y.Scale, 1e-3)
	for i, z in labels do
		local x, y, size, fade, tilt = SleepZ.at(i, SleepZ.COUNT, t)
		local a = SleepZ.Z_SIZE * size
		z.Position = UDim2.fromScale(x, y)
		z.Size = UDim2.fromScale(a, a * aspect)
		z.Rotation = tilt
		local clear = 1 - (1 - fade) * seen
		z.TextTransparency = clear
		z.TextStrokeTransparency = 0.2 + 0.8 * clear
	end
end

return table.freeze(ZCloud)
