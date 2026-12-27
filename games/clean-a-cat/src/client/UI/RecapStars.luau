--!strict
-- RecapStars (switch recapStars, issue 4762): the wash card's big score. Five empty grey stars stand in a row and the
-- earned ones fill with gold from the left, one after another, each with a chime a little higher than the last; five
-- of five ends in a short burst of small stars. UI/Recap places the row; the numbers are RecapStarsRules.
--
--   RecapStars.draw(holder, score, side)   five stars of `side` design px in `holder` (it has the list layout), as they
--                                          stand when the pops are over; a show still running ends
--   RecapStars.play(holder, score)         plays the pops on the stars just drawn. Reduced Motion: none of it, the
--                                          stars stand there. Less sparkle: a smaller burst.
--   RecapStars.stop()                      ends a running show; the stars stand as drawn
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local FiveStarRules = require(Shared:WaitForChild("FiveStarRules"))
local RecapStarsRules = require(Shared:WaitForChild("RecapStarsRules"))

local RecapStars = {}

RecapStars.GOLD = "StarBig"
RecapStars.EMPTY = "StarEmpty"
local CUE = "scoreStar"
local FILL = 1.1 -- the pictures keep a little clear edge: drawn this much larger, a star fills its place
local BITS, BITS_LESS = 12, 5 -- small stars in the burst

local beat: RBXScriptConnection? = nil
local burst: Frame? = nil
local playing: Frame? = nil -- the holder whose stars are popping in

-- client/Audio is required on the first chime: the UI modules load before it (as in PetRoll)
local function chime(index: number)
	local client = (script.Parent :: Instance).Parent
	local audio = if client then client:FindFirstChild("Audio") else nil
	if audio == nil or not audio:IsA("ModuleScript") then
		return
	end
	local ok, Audio = pcall(require, audio)
	if ok and type(Audio) == "table" and type((Audio :: any).play) == "function" then
		(Audio :: any).play(CUE, { pitch = RecapStarsRules.pitch(index) })
	end
end

local function clear(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- Star `index` as it stands: its gold at `scale`, and the empty star under it only while the gold does not cover it.
local function set(holder: Frame, index: number, scale: number)
	local box = holder:FindFirstChild(`Star{index}`)
	local gold = if box then box:FindFirstChild("Gold") else nil
	local empty = if box then box:FindFirstChild("Empty") else nil
	local size = if gold then gold:FindFirstChildOfClass("UIScale") :: UIScale? else nil
	if gold and size then
		size.Scale = math.max(scale, 0.01);
		(gold :: GuiObject).Visible = scale > 0
	end
	if empty then
		(empty :: GuiObject).Visible = scale < 1
	end
end

function RecapStars.stop()
	if beat then
		beat:Disconnect()
		beat = nil
	end
	if burst then
		burst:Destroy()
		burst = nil
	end
	local holder = playing
	playing = nil
	if holder then
		for index = 1, FiveStarRules.MAX do
			set(holder, index, 1)
		end
	end
end

function RecapStars.draw(holder: Frame, score: number, side: number)
	RecapStars.stop()
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for index = 1, FiveStarRules.MAX do
		local earned = index <= score
		local box = clear(if earned then `Star{index}` else `Missed{index}`, holder)
		box.LayoutOrder = index
		box.Size = UDim2.fromOffset(side, side)
		local empty = clear("Empty", box)
		empty.AnchorPoint = Vector2.new(0.5, 0.5)
		empty.Position = UDim2.fromScale(0.5, 0.5)
		empty.Size = UDim2.fromScale(FILL, FILL)
		Icons.draw(RecapStars.EMPTY, empty)
		if earned then
			empty.Visible = false
			local gold = clear("Gold", box)
			gold.AnchorPoint = Vector2.new(0.5, 0.5)
			gold.Position = UDim2.fromScale(0.5, 0.5)
			gold.Size = UDim2.fromScale(FILL, FILL)
			gold.ZIndex = 2
			local scale = Instance.new("UIScale")
			scale.Parent = gold
			Icons.draw(RecapStars.GOLD, gold)
		end
	end
end

type Bit = { box: Frame, image: ImageLabel?, angle: number, far: number, spin: number }

-- The small stars of the burst, at the last star's spot, flying out over the row. They take no press.
local function makeBits(holder: Frame): { Bit }
	local layer = holder.Parent
	local last = holder:FindFirstChild(`Star{FiveStarRules.MAX}`)
	if layer == nil or last == nil or not last:IsA("GuiObject") then
		return {}
	end
	local root = clear("Burst", last)
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 1
	burst = root
	local bits: { Bit } = {}
	local count = if Comfort.lessSparkle() then BITS_LESS else BITS
	for index = 1, count do
		local box = clear(`Bit{index}`, root)
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		box.Position = UDim2.fromScale(0.5, 0.5)
		local small = if index % 2 == 0 then 0.4 else 0.28
		box.Size = UDim2.fromScale(small, small)
		local image = Icons.draw(RecapStars.GOLD, box)
		table.insert(bits, {
			box = box,
			image = if image:IsA("ImageLabel") then image :: ImageLabel else nil,
			angle = (index - 1) / count * 2 * math.pi,
			far = if index % 2 == 0 then 1.4 else 1,
			spin = if index % 2 == 0 then 160 else -160,
		})
	end
	return bits
end

function RecapStars.play(holder: Frame, score: number)
	RecapStars.stop()
	if Comfort.reducedMotion() then
		return
	end
	playing = holder
	for index = 1, score do
		set(holder, index, 0)
	end
	local t = 0
	local chimed = 0
	local popsEnd = RecapStarsRules.popsEnd(score)
	local all = score >= FiveStarRules.MAX
	local bits: { Bit }? = nil
	beat = RunService.Heartbeat:Connect(function(dt: number)
		t += dt
		if holder.Parent == nil then
			RecapStars.stop()
			return
		end
		for index = 1, score do
			set(holder, index, RecapStarsRules.popScale(t - RecapStarsRules.popAt(index)))
			if index > chimed and t >= RecapStarsRules.popAt(index) then
				chimed = index
				chime(index)
			end
		end
		if t < popsEnd then
			return
		end
		local k = (t - popsEnd) / RecapStarsRules.BURST
		if not all or k >= 1 then
			RecapStars.stop()
			return
		end
		local flying = bits
		if flying == nil then
			flying = makeBits(holder)
			bits = flying
		end
		local out = 1 - (1 - k) * (1 - k)
		for _, bit in flying :: { Bit } do
			bit.box.Position = UDim2.fromScale(
				0.5 + math.cos(bit.angle) * bit.far * out,
				0.5 + math.sin(bit.angle) * bit.far * out
			)
			bit.box.Rotation = bit.spin * out
			if bit.image then
				bit.image.ImageTransparency = k * k
			end
		end
	end)
end

return RecapStars
