--!strict
-- HelperTubLabel: the Second, Third and Fourth Tubs are the helpers' tubs (Design 2026-11-30, issue 1335). Standing at
-- one with a cat in their arms, the player saw the carry's "Put in tub" prompt (its reach covers the helper tub) and E
-- sent the cat to their own tub with no word why. With the switch helperTubLabel on, while the player carries a cat
-- and is nearer a built helper tub than their own tub's seat (within REACH of it), the carry prompt is off and a short
-- label over that tub reads "Helper tub", or "Hire a helper to wash here" while no helper is hired. Away from it the
-- prompt comes back as it was. Client only; nothing is sent.
--
-- API
--   HelperTubLabel.start(carryPrompt, carrying)   carryPrompt() -> the carry's prompt or nil; carrying() -> boolean
--   HelperTubLabel.textFor(hired) -> string        pure
--   HelperTubLabel.helperNear(me, ownSeat, tubs) -> number?   the index of the tub to label, or nil; pure
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local HelperTubLabel = {}

HelperTubLabel.FLAG = "helperTubLabel"
HelperTubLabel.REACH = 8 -- studs from a helper tub's middle where its label takes over from the carry prompt
HelperTubLabel.TUBS = table.freeze({ "SecondTub", "ThirdTub", "FourthTub" }) :: { string }
HelperTubLabel.HELPER_TEXT = "Helper tub"
HelperTubLabel.HIRE_TEXT = "Hire a helper to wash here"
local CHECK_SECONDS = 0.2
local TEXT_SIZE = 26 -- real px: a world label read on a phone
local LIFT = 5.5 -- studs over the tub's middle, clear of the player standing at it

function HelperTubLabel.textFor(hired: boolean): string
	return if hired then HelperTubLabel.HELPER_TEXT else HelperTubLabel.HIRE_TEXT
end

-- The helper tub (an index into `tubs`) the player at `me` is nearest, when it is within REACH and nearer than their
-- own tub's seat; nil when none is. Flat distances.
function HelperTubLabel.helperNear(me: Vector3, ownSeat: Vector3?, tubs: { Vector3 }): number?
	local function flat(a: Vector3, b: Vector3): number
		return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local best: number? = nil
	local bestGap = HelperTubLabel.REACH
	for index, at in tubs do
		local gap = flat(me, at)
		if gap <= bestGap then
			best, bestGap = index, gap
		end
	end
	if best and ownSeat and flat(me, ownSeat) <= bestGap then
		return nil -- nearer their own tub: its prompt stays
	end
	return best
end

local function anyHired(player: Player): boolean
	for _, id in WorkerRules.IDS do
		if player:GetAttribute(`WorkerLevel_{id}`) ~= nil then
			return true
		end
	end
	return false
end

local function helperTubs(player: Player): { Model }
	local found: { Model } = {}
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
	if folder == nil then
		return found
	end
	for _, id in HelperTubLabel.TUBS do
		local tub = folder:FindFirstChild(id)
		if tub and tub:IsA("Model") then
			table.insert(found, tub :: Model)
		end
	end
	return found
end

function HelperTubLabel.start(carryPrompt: () -> ProximityPrompt?, carrying: () -> boolean)
	local Kit = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Kit")) :: any
	local player = Players.LocalPlayer
	local gui = Instance.new("BillboardGui")
	gui.Name = "CleanACat_HelperTubLabel"
	gui.Size = UDim2.fromOffset(360, 48)
	gui.StudsOffsetWorldSpace = Vector3.new(0, LIFT, 0)
	gui.MaxDistance = 40
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true -- the player's body stood at the tub must not cover it (iPhone 13, issue 1335)
	gui.Enabled = false
	local label = Kit.outlined("Text", gui) :: TextLabel
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.fromScale(1, 1)
	label.TextSize = TEXT_SIZE
	gui.Parent = player:WaitForChild("PlayerGui")
	local muted: ProximityPrompt? = nil -- the carry prompt this turned off
	local function unmute()
		local p = muted
		muted = nil
		if p and p.Parent then
			p.Enabled = true
		end
	end
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			local character = player.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			local p = carryPrompt()
			if
				not LiveFlags.isOn(HelperTubLabel.FLAG)
				or not carrying()
				or root == nil
				or not root:IsA("BasePart")
			then
				gui.Enabled = false
				unmute()
				continue
			end
			local tubs = helperTubs(player)
			local spots: { Vector3 } = {}
			for _, tub in tubs do
				table.insert(spots, tub:GetPivot().Position)
			end
			local anchor = if p then p.Parent else nil
			local own: Vector3? = if anchor and anchor:IsA("BasePart")
				then (anchor :: BasePart).Position
				else nil
			local index = HelperTubLabel.helperNear((root :: BasePart).Position, own, spots)
			if index == nil then
				gui.Enabled = false
				unmute()
				continue
			end
			local tub = tubs[index]
			local adornee: Instance? = tub.PrimaryPart
				or tub:FindFirstChildWhichIsA("BasePart", true)
			if adornee == nil then
				gui.Enabled = false
				unmute()
				continue
			end
			gui.Adornee = adornee
			label.Text = HelperTubLabel.textFor(anyHired(player))
			gui.Enabled = true
			if p and p ~= muted then
				unmute()
				p.Enabled = false
				muted = p
			end
		end
	end)
end

return HelperTubLabel
