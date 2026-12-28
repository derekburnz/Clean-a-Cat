--!nocheck
-- PutOutView (issue 4914, switch putOutView; the two player look of issue 4692: put out of a shut spa, "player 1 saw
-- only the blue curtain until they turned the camera"): the real RespawnCameraController with a character the server
-- has just put out of a spa at the side of the square, the camera still turned as it was inside. It fails (a script
-- error, which the gate counts) when the camera is not behind them on the street side a moment later, is not given
-- back, turns again after the player turned it, or moves at all with the switch off. No window opens.
local h = ...

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIShim = h.UIShim
local methods = UIShim.world.internals.methods
local RespawnCameraController =
	UIShim.require("StarterPlayer.StarterPlayerScripts.Client.Controllers.RespawnCameraController")
local SpaLayout = UIShim.require("ReplicatedStorage.Shared.SpaLayout")
local VisitRules = UIShim.require("ReplicatedStorage.Shared.VisitRules")

-- The gate puts the switch back after the file.
local function switch(on)
	ReplicatedStorage:SetAttribute("LiveFlag_putOutView", on)
end

local steps = {}
local function unbind(_, name)
	if steps[name] then
		steps[name]:Disconnect()
		steps[name] = nil
	end
end
local function bind(_, name, _priority, fn)
	unbind(nil, name)
	steps[name] = RunService.RenderStepped:Connect(fn)
end

local function fail(what)
	error("putOutView: " .. what, 0)
end

return {
	scenes = {
		{
			"PutOutView",
			function()
				local me = Players.LocalPlayer
				local camera = workspace.CurrentCamera
				local cameraWas, focusWas = camera.CFrame, camera.Focus
				local typeWas, subjectWas = camera.CameraType, camera.CameraSubject
				local characterWas = me.Character
				local before =
					{ bind = methods.BindToRenderStep, unbind = methods.UnbindFromRenderStep }
				methods.BindToRenderStep = bind
				methods.UnbindFromRenderStep = unbind

				local character = Instance.new("Model")
				character.Name = "Visitor"
				local root = Instance.new("Part")
				root.Name = "HumanoidRootPart"
				root.Parent = character
				character.PrimaryPart = root
				local humanoid = Instance.new("Humanoid")
				humanoid.Parent = character
				humanoid.RootPart = root
				humanoid.MoveDirection = Vector3.new(0, 0, 1) -- walking in as they are put out
				character.Parent = workspace

				local pivot = SpaLayout.slotFrame(1) * CFrame.Angles(0, math.pi / 2, 0) -- a spa at the side
				local to = VisitRules.outside(pivot)
				local inside = pivot * CFrame.new(4, 5, -10)
				local at = 0
				-- the player stood in the spa looking out at the street, and is put out
				local function putOut()
					local out = CFrame.lookAt(to.Position, to.Position - to.LookVector)
					root.CFrame = inside
					camera.CameraType = Enum.CameraType.Custom
					camera.CameraSubject = humanoid
					camera.Focus = CFrame.new(to.Position)
					camera.CFrame = out * CFrame.new(0, 3, 12.5)
					at += 1
					me:SetAttribute(VisitRules.PUT_OUT_TO, to)
					me:SetAttribute(VisitRules.PUT_OUT_AT, at)
					UIShim.advance(0.2) -- the word is here before the move is
					if
						(camera.CFrame.Position - (out * CFrame.new(0, 3, 12.5)).Position).Magnitude
						> 0.01
					then
						fail("the camera turned before the player was moved")
					end
					root.CFrame = to
					UIShim.advance(0.5)
				end
				local function onStreet()
					local there = pivot:PointToObjectSpace(camera.CFrame.Position)
					return there.Z < VisitRules.OUTSIDE.Z
						and camera.CFrame.LookVector:Dot(to.LookVector) > 0.8
				end

				local ok, why = pcall(function()
					for _, turn in { 0, math.pi / 2, math.pi, -math.pi / 2 } do -- every side of the square
						local plot = CFrame.new(40, 0, -90) * CFrame.Angles(0, turn, 0)
						local stand = VisitRules.outside(plot)
						local function inSpa(studs)
							local point = stand.Position + stand.LookVector * studs
							return VisitRules.inside(plot:PointToObjectSpace(point), true, true)
						end
						if inSpa(0) or inSpa(-12) or not inSpa(8) then
							fail(
								`put out of a spa turned {math.deg(turn)} degrees, the player does not face it`
							)
						end
					end
					me.Character = character
					switch(true)
					RespawnCameraController.Start()
					UIShim.advance(0.1)
					putOut()
					if not onStreet() then
						fail("the camera is not behind the player on the street side")
					end
					if camera.CameraType ~= Enum.CameraType.Custom then
						fail("the camera was not given back")
					end
					camera.CFrame = inside -- turned by hand, still walking
					UIShim.advance(3)
					if camera.CFrame ~= inside then
						fail("the camera turned again under a player who walks")
					end
					putOut() -- the same spa a second time
					if not onStreet() then
						fail("the camera did not turn the second time")
					end
					switch(false)
					putOut()
					if onStreet() then
						fail("the camera turned with the switch off")
					end
				end)
				me:SetAttribute(VisitRules.PUT_OUT_TO, nil)
				me:SetAttribute(VisitRules.PUT_OUT_AT, nil)
				for name in steps do
					unbind(nil, name)
				end
				methods.BindToRenderStep = before.bind
				methods.UnbindFromRenderStep = before.unbind
				me.Character = characterWas
				character:Destroy()
				camera.CameraType, camera.CameraSubject = typeWas, subjectWas
				camera.CFrame, camera.Focus = cameraWas, focusWas
				if not ok then
					error(why, 0)
				end
			end,
		},
	},
}
