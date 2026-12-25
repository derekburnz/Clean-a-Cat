--!strict
-- Main: loads every Controller, runs Init on all of them, then Start on all of them (the client twin of the
-- server's Main). Controllers hold client state; UI modules read it and never fire remotes themselves.
local controllersFolder = (script.Parent :: Instance):WaitForChild("Controllers")
local controllers: { [string]: any } = {}

for _, module in controllersFolder:GetChildren() do
	if module:IsA("ModuleScript") then
		controllers[module.Name] = require(module) :: any
	end
end
-- (switch joinBreath, issue 4514) The UI is built first and one frame passes before the rest: building it and starting
-- everything in one go stood slow devices still. Only here: once one controller listens to a remote, a frame's wait
-- would hand that remote's first event to it alone, and the later listeners would miss it.
local LiveFlags =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LiveFlags"))
local first = controllers.UIController
if first and LiveFlags.isOn("joinBreath") then
	task.wait()
	first.Init(controllers)
	task.wait()
else
	first = nil
end
for _, controller in controllers do
	if controller.Init and controller ~= first then
		controller.Init(controllers)
	end
end
for _, controller in controllers do
	if controller.Start then
		task.spawn(controller.Start)
	end
end
-- (switch readyFirst, issue 4535) Every controller listens now, so the server may send what it kept for this player. An
-- event that arrives before anyone listens goes to the first listener alone.
local Remotes =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Remotes"))
Remotes.event("ClientReady"):FireServer()
-- (switch loadWhole, issue 4555) the loading screen waits for this too
require((script.Parent :: Instance):WaitForChild("UI"):WaitForChild("JoinReady")).started()
