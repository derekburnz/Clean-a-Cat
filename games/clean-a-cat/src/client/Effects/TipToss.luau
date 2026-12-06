--!strict
-- TipToss: a customer's tip is seen going into the tip jar (switch tipToss, issue 1714, the toss half). Derek,
-- 2026-12-04: "instea of collecting tips have them throw it in tip jar". The server decides every tip and keeps the
-- coins on the Player attribute JarCoins (JarRules); this only shows it: each time JarCoins goes up, a gold coin is
-- tossed from the front of the line (SpaLayout's SpotQueue1, where the paying customer stands, at hand height) in a
-- spinning arc into the jar (SpotTipJar), lands with a small sparkle and a soft coin pop, and the jar fills.
--
--   arc      FLIGHT seconds, peaking ARC studs over the higher end; the coin spins about its edge as it flies
--   many     tips that come close together toss at most one coin each GAP seconds, MAX_FLYING in the air at once
--   comfort  Reduced Motion: no flight; the sparkle and the pop at the jar only
--
-- Client only and cosmetic: it never touches the coins. Whether the player still taps to collect is the jar's own
-- rule (Gameplay-Engineer's half of the issue).
--
--   TipToss.at(u, from, to) -> Vector3     pure: the coin's place u (0 to 1) along the toss
--   TipToss.start(isOn)                    binds once
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TipToss = {}

TipToss.FLAG = "tipToss"
TipToss.ATTRIBUTE = "JarCoins" -- JarRules.ATTRIBUTE
TipToss.FROM = "SpotQueue1"
TipToss.TO = "SpotTipJar"
TipToss.HAND = 3 -- studs over the line's spot: a customer's hand
TipToss.INTO = 0.6 -- studs over the jar's spot: just inside its mouth (the old jar, with no Slot)
TipToss.JAR = "CleanACat_Prop_TipJar" -- Model-Agent's jar (PR 1822): its Attachment "Slot" sits at the lid's coin slot
TipToss.SLOT = "Slot"
TipToss.FLIGHT = 0.6
TipToss.ARC = 2.2
TipToss.GAP = 0.25
TipToss.MAX_FLYING = 3
TipToss.SPIN = 14 -- radians a second
TipToss.RANGE = 90 -- studs from the camera
local GOLD = Color3.fromHex("FFC94D")
local NAME = "CleanACat_Fx_TipCoin"

function TipToss.at(u: number, from: Vector3, to: Vector3): Vector3
	local c = math.clamp(u, 0, 1)
	local line = from:Lerp(to, c)
	return line + Vector3.new(0, TipToss.ARC * 4 * c * (1 - c), 0)
end

local flying = 0
local lastToss = -math.huge

local function toss(Effects: any, Audio: any, from: Vector3, to: Vector3)
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - to).Magnitude > TipToss.RANGE then
		return
	end
	local function land()
		Effects.burst("revealSparkle", to + Vector3.new(0, 0.4, 0))
		pcall(function()
			Audio.play("coinPop")
		end)
	end
	if Effects.reducedMotion() then
		land()
		return
	end
	if flying >= TipToss.MAX_FLYING then
		return
	end
	flying += 1
	local coin = Instance.new("Part")
	coin.Name = NAME
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = Vector3.new(0.08, 0.45, 0.45)
	coin.Color = GOLD
	coin.Material = Enum.Material.SmoothPlastic
	coin.Anchored = true
	coin.CanCollide = false
	coin.CanQuery = false
	coin.CanTouch = false
	coin.CastShadow = false
	coin.CFrame = CFrame.new(from)
	coin.Parent = Workspace
	local began = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - began
		local u = t / TipToss.FLIGHT
		if u >= 1 then
			if connection then
				connection:Disconnect()
				connection = nil
			end
			coin:Destroy()
			flying -= 1
			land()
			return
		end
		coin.CFrame = CFrame.new(TipToss.at(u, from, to))
			* CFrame.Angles(0, t * TipToss.SPIN * 0.3, t * TipToss.SPIN)
	end)
end

function TipToss.start(isOn: () -> boolean)
	local player = Players.LocalPlayer
	if player == nil then
		return
	end
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local SpaLayout = require(Shared:WaitForChild("SpaLayout")) :: any
	local Effects = require(script.Parent) :: any
	local Audio = require(script.Parent.Parent:WaitForChild("Audio")) :: any
	local last: number = 0
	local seen = player:GetAttribute(TipToss.ATTRIBUTE)
	if type(seen) == "number" then
		last = seen
	end
	player:GetAttributeChangedSignal(TipToss.ATTRIBUTE):Connect(function()
		local now = player:GetAttribute(TipToss.ATTRIBUTE)
		local coins: number = if type(now) == "number" then now else 0
		local rose = coins > last
		last = coins
		if not rose or not isOn() then
			return
		end
		local clock = os.clock()
		if clock - lastToss < TipToss.GAP then
			return
		end
		lastToss = clock
		local okFrom, fromSpot = pcall(SpaLayout.spot, TipToss.FROM, player)
		local okTo, toSpot = pcall(SpaLayout.spot, TipToss.TO, player)
		if
			not (okFrom and okTo and typeof(fromSpot) == "CFrame" and typeof(toSpot) == "CFrame")
		then
			return
		end
		-- the coin goes into the lid's slot when the jar has one, else just inside the old jar's mouth
		local into = (toSpot :: CFrame).Position + Vector3.new(0, TipToss.INTO, 0)
		local slot = SpaLayout.slotOf(player)
		local plot = if slot then SpaLayout.plotModel(slot) else nil
		local jar = if plot then plot:FindFirstChild(TipToss.JAR, true) else nil
		local mark = if jar then jar:FindFirstChild(TipToss.SLOT, true) else nil
		if mark and mark:IsA("Attachment") then
			into = (mark :: Attachment).WorldPosition
		end
		toss(Effects, Audio, (fromSpot :: CFrame).Position + Vector3.new(0, TipToss.HAND, 0), into)
	end)
end

return TipToss
