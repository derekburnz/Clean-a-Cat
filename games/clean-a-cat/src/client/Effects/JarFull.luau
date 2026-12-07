--!strict
-- JarFull: a full tip jar shakes and sparkles (switch jarFullFx, issue 1870, Motion-FX's part; Derek on 2026-12-06:
-- a fill bar over the jar, "shake and sparkle when full"). The server keeps how full the jar is, 0 to 1, on the Player
-- attribute JarFill (JarRules.FILL_ATTRIBUTE, Gameplay-Engineer's switch jarFill; nil while that is off). While
-- JarFill >= 1 the jar in the owner's plot gives a little wobble about its base every CYCLE seconds with a sparkle over its lid,
-- until the player collects it. Reduced Motion: the sparkle only.
-- Collect: when the server pays the jar (Moments.JarCollected(jarPosition, bonus)) a sparkle bursts over the jar with
-- the coin pop, and a full jar's bonus gets a second, bigger burst a beat later with the gift chime. Gameplay's
-- "+N" popup shows the coins.
-- Client only and cosmetic: it moves the jar on this device only and always puts it back where the server drew it.
--
--   JarFull.full(fill) -> boolean         pure: whether the jar is full
--   JarFull.wobble(t) -> number           pure: the jar's tilt in degrees t seconds into a wobble (0 outside it)
--   JarFull.start(isOn)                   binds once
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local JarFull = {}

JarFull.FLAG = "jarFullFx"
JarFull.FILL = "JarFill" -- JarRules.FILL_ATTRIBUTE: 0 to 1, full at 1
JarFull.JAR = "CleanACat_Prop_TipJar"
JarFull.CYCLE = 2.4 -- seconds from one wobble to the next
JarFull.WOBBLE = 0.5 -- seconds a wobble lasts
JarFull.TILT = 7 -- degrees at its start
JarFull.HZ = 7
JarFull.RANGE = 90 -- studs from the camera
JarFull.BONUS_BEAT = 0.25 -- seconds from the collect to the bonus burst

function JarFull.full(fill: unknown): boolean
	return type(fill) == "number" and fill == fill and fill >= 1
end

function JarFull.wobble(t: number): number
	if t <= 0 or t >= JarFull.WOBBLE then
		return 0
	end
	local fade = 1 - t / JarFull.WOBBLE
	return JarFull.TILT * fade * fade * math.sin(2 * math.pi * JarFull.HZ * t)
end

function JarFull.start(isOn: () -> boolean)
	local player = Players.LocalPlayer
	if player == nil then
		return
	end
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local SpaLayout = require(Shared:WaitForChild("SpaLayout")) :: any
	local Effects = require(script.Parent) :: any
	local Audio = require(script.Parent.Parent:WaitForChild("Audio")) :: any
	local Moments = require(Shared:WaitForChild("Moments")) :: any
	if Moments.JarCollected then
		Moments.JarCollected:Connect(function(at: unknown, bonus: unknown)
			if not isOn() or typeof(at) ~= "Vector3" then
				return
			end
			local top = (at :: Vector3) + Vector3.new(0, 1.2, 0)
			Effects.burst("revealSparkle", top)
			pcall(function()
				Audio.play("coinPop")
			end)
			if bonus == true then
				task.delay(JarFull.BONUS_BEAT, function()
					Effects.burst("revealSparkle", top + Vector3.new(0, 0.4, 0))
					Effects.burst("revealSparkle", top + Vector3.new(0, 0.8, 0))
					pcall(function()
						Audio.play("giftClaim")
					end)
				end)
			end
		end)
	end

	local jar: Model? = nil
	local home: CFrame? = nil -- where the server drew it
	local cycleAt = 0

	local function putBack()
		local j, h = jar, home
		if j and h and j.Parent then
			j:PivotTo(h)
		end
		jar, home = nil, nil
	end

	local function find(): Model?
		local slot = SpaLayout.slotOf(player)
		local plot = if slot then SpaLayout.plotModel(slot) else nil
		local found = if plot then plot:FindFirstChild(JarFull.JAR, true) else nil
		return if found and found:IsA("Model") then found :: Model else nil
	end

	RunService.PreRender:Connect(function()
		local on = isOn() and JarFull.full(player:GetAttribute(JarFull.FILL))
		if not on then
			putBack()
			return
		end
		local j = jar
		if j == nil or j.Parent == nil then
			putBack()
			j = find()
			if j == nil then
				return
			end
			jar, home = j, j:GetPivot()
			cycleAt = os.clock()
		end
		local model = j :: Model
		local base = home :: CFrame
		local camera = Workspace.CurrentCamera
		if camera and (camera.CFrame.Position - base.Position).Magnitude > JarFull.RANGE then
			return
		end
		local t = os.clock() - cycleAt
		if t >= JarFull.CYCLE then
			cycleAt = os.clock()
			t = 0
			local box, size = model:GetBoundingBox()
			-- to one side of the lid, clear of Gameplay's coin bar 0.9 studs over the jar
			Effects.burst(
				"revealSparkle",
				box.Position + Vector3.new(size.X * 0.4, size.Y * 0.3, 0)
			)
		end
		if Effects.reducedMotion() then
			model:PivotTo(base)
			return
		end
		-- the tilt is about the jar's base, side to side
		local _, size = model:GetBoundingBox()
		local foot = CFrame.new(0, -size.Y / 2, 0)
		local tilt = math.rad(JarFull.wobble(t))
		model:PivotTo(base * foot * CFrame.Angles(0, 0, tilt) * foot:Inverse())
	end)
end

return JarFull
