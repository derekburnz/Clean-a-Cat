--!strict
-- BellIntroController: the Event Booth intro (switch bellIntro, issue 3393; Derek, 2026-12-16: "if they get bells do a
-- quick scene showing the gacha (make sure its quick so people don't get fed up) ... a skip button in bottom right").
-- BellService sets the Player attribute BellIntro while the intro is owed (the opening done, bells held, never seen).
-- When the screen is calm (no window, no wash, no carry), this holds walking, glides the camera to the Event Booth,
-- draws UI/BellIntroCard (a bell line, a Snow Globe line and a Skip whose bar fills over BellIntroRules.times) and
-- tells the server with BellIntroSeen() as the scene begins, so a save sees it once. Skip, the end, a respawn or
-- leaving each give the camera and walking back at once; the player is never stuck. Reduced Motion cuts instead of
-- gliding. (switch introAfterRecap, issue 3879) It also waits for the wash results card: on its way, open, and a beat
-- after it closes, so it never covers the coin rows or Claim. (switch introNoWash, issue 4166) And while a wash is
-- held or on its way in (WashView.wanted) or a scripted shot has the camera: the wash view is not "up" between "Put
-- in tub" and the veil's swap, and the intro started there, over the minigame. (switch introDoorCat, issue 4485) A cat waiting at the counter
-- does not hold it back, only one in the arms, and it waits for the first main quests. No menu opens and nothing is bought or claimed here: the booth is only shown.
-- The camera is this module's own small move, not WashCamera's: the wash scene narrows the view and blurs everything
-- past the tub, and the booth stands 15 studs or more away.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellIntroRules = require(Shared:WaitForChild("BellIntroRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local Client = script.Parent.Parent
local AutoWalk = require(Client:WaitForChild("Spa"):WaitForChild("AutoWalk"))
local BellIntroCard = require(Client:WaitForChild("UI"):WaitForChild("BellIntroCard"))
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))
local ControlHold = require(Client:WaitForChild("Spa"):WaitForChild("ControlHold"))
local UI = require(Client:WaitForChild("UI"))
local WashView = require(Client:WaitForChild("Spa"):WaitForChild("WashView"))

local BellIntroController = {}

local HOLD_REASON = "bellIntro"
local BIND_NAME = "CleanACat_BellIntro"
local STATION = "EventBooth"
local OUT_SKIPPED = 0.25
local POLL = 1 -- seconds between looks for calm
local player = Players.LocalPlayer
local scrub: any = nil
local carry: any = nil
local recaps: any = nil
local resultsAt = -math.huge -- (introAfterRecap) os.clock() when the wash results last held the screen
local playing = false
local played = false -- once a join: the server may be slow to clear the mark, and the scene never repeats

-- Workspace.SpaPlots.Town.Stations.TownEventBooth, or nil while the town ring is not placed
local function boothModel(): Model?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild("Town") else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local booth = if stations
		then stations:FindFirstChild(TownPropRules.NAME_PREFIX .. STATION)
		else nil
	return if booth and booth:IsA("Model") then booth :: Model else nil
end

-- The camera's place: on the player's side of the booth, back far enough for it to fill a good part of the screen,
-- a little above, looking at its middle
local function shotFor(booth: Model, from: Vector3): CFrame
	local box, size = booth:GetBoundingBox()
	local middle = box.Position + Vector3.yAxis * (size.Y * 0.45)
	local flat = Vector3.new(from.X - middle.X, 0, from.Z - middle.Z)
	local away = if flat.Magnitude > 1 then flat.Unit else box.LookVector
	local back = math.max(size.X, size.Z) * 1.4 + 9
	local at = middle + away * back + Vector3.yAxis * (size.Y * 0.5 + 3)
	return CFrame.lookAt(at, middle)
end

local function ease(u: number): number
	local k = math.clamp(u, 0, 1)
	return k * k * (3 - 2 * k)
end

-- (switch introAfterRecap, issue 3879) True while the wash results have the screen, or had it a moment ago. The
-- windows check does not know the recap card; UI.busy does, and the dim step with it.
local function resultsUp(): boolean
	if not LiveFlags.isOn(BellIntroRules.RESULTS_FLAG) then
		return false
	end
	local now = os.clock()
	if
		BellIntroRules.resultsHold(
			UI.busy(),
			recaps ~= nil and recaps.coming(),
			scrub ~= nil and scrub.leaving(),
			AutoWalk.walking() or (carry ~= nil and carry.fetchPending())
		)
	then
		resultsAt = now
	end
	return not BellIntroRules.settled(now - resultsAt)
end

local function calm(): boolean
	local counterCat = LiveFlags.isOn(BellIntroRules.DOOR_FLAG)
	if BellIntroRules.tooSoon(counterCat, player:GetAttribute(GuideRules.AT_ATTRIBUTE)) then
		return false
	end
	local carrying = BellIntroRules.carrying(counterCat, player:GetAttribute(CarryRules.ATTRIBUTE))
	local busy = player:GetAttribute(SudsRules.BOX_ATTRIBUTE) == true or playing
	-- (switch introNoWash, issue 4166) a wash on its way in, or any scripted shot, also keeps the intro waiting
	local camera = Workspace.CurrentCamera
	local washing = BellIntroRules.washing(
		LiveFlags.isOn(BellIntroRules.WASH_FLAG),
		WashView.active(),
		WashView.wanted(),
		camera ~= nil and camera.CameraType == Enum.CameraType.Scriptable
	)
	return BellIntroRules.calm(
		player:GetAttribute(BellIntroRules.ATTRIBUTE),
		UI.anyWindowOpen(),
		washing,
		carrying,
		busy
	) and LiveFlags.isOn(BellIntroRules.FLAG) and not resultsUp()
end

local function play(booth: Model, root: BasePart)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	playing = true
	played = true
	local cam = camera :: Camera
	local savedType = cam.CameraType
	local home = cam.CFrame
	local shot = shotFor(booth, root.Position)
	local reduced = Comfort.reducedMotion()
	local times = BellIntroRules.times(LiveFlags.isOn(BellIntroRules.QUICK_FLAG)) -- (introQuick) 2 seconds in all
	local startedAt = os.clock()
	local over = false
	local leaving = false
	local leaveAt = 0
	local leaveFrom = shot
	local leaveSeconds = times.out
	local card: BellIntroCard.Card? = nil
	local connection: RBXScriptConnection? = nil
	local function finish()
		if over then
			return
		end
		over = true
		RunService:UnbindFromRenderStep(BIND_NAME)
		if connection then
			connection:Disconnect()
		end
		if card then
			card.destroy()
		end
		if cam.CameraType == Enum.CameraType.Scriptable then
			cam.CameraType = savedType
		end
		ControlHold.set(HOLD_REASON, false)
		playing = false
	end
	-- begins the way out: eased back to where the player's camera was, then everything is given back
	local function leave(skipped: boolean)
		if leaving or over then
			return
		end
		leaving = true
		leaveAt = os.clock()
		leaveFrom = cam.CFrame
		leaveSeconds = if skipped then OUT_SKIPPED else times.out
		if reduced then
			finish()
		end
	end

	ControlHold.set(HOLD_REASON, true)
	cam.CameraType = Enum.CameraType.Scriptable
	card = BellIntroCard.new(player:WaitForChild("PlayerGui"), function()
		leave(true)
	end)
	-- the server keeps that this save has seen it (only while it owes it)
	Remotes.event(BellIntroRules.REMOTE):FireServer()
	if reduced then
		cam.CFrame = shot
	end
	RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 1, function()
		if over then
			return
		end
		local now = os.clock()
		if leaving then
			local k = ease((now - leaveAt) / leaveSeconds)
			cam.CFrame = leaveFrom:Lerp(home, k)
			if k >= 1 then
				finish()
			end
			return
		end
		local elapsed = now - startedAt
		if not reduced then
			cam.CFrame = home:Lerp(shot, ease(elapsed / times.glide))
		end
		local current = card
		if current then
			current.setFill(BellIntroRules.fill(elapsed, times.look))
		end
		if BellIntroRules.over(elapsed, times.look) then
			leave(false)
		end
	end)
	-- a respawn or leaving ends it at once
	connection = player.CharacterRemoving:Connect(function()
		finish()
	end)
end

local function tryStart()
	if not calm() then
		return false
	end
	local booth = boothModel()
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if booth == nil or not (root and root:IsA("BasePart")) then
		return false
	end
	play(booth, root :: BasePart)
	return true
end

-- True when the intro would start now if it is owed; the UI gate scene BellIntroRecap reads it too.
BellIntroController.calm = calm

function BellIntroController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	carry = controllers.CarryController
	recaps = controllers.RecapController
end

function BellIntroController.Start()
	task.spawn(function()
		while true do
			-- nothing to do until the server says the intro is owed; one look a second while it waits for calm
			if
				player:GetAttribute(BellIntroRules.ATTRIBUTE) == true
				and not playing
				and not played
			then
				tryStart()
			end
			task.wait(POLL)
		end
	end)
end

return BellIntroController
