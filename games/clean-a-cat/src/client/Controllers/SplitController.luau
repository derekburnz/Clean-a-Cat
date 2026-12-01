--!strict
-- SplitController: the client side of split tests and the holdout (switches splitTests and holdout, issue 1398;
-- SplitRules) and of scene skips (switch sceneSkip; SceneSkips).
-- - Hands LiveFlags a per-player answer (LiveFlags.setOverride): a switch in a running split is on only for its
--   group, and a held-out player sees the holdout's switches as off. The group comes from the user id, so it is
--   right from the first frame; Holdout is the server's attribute (SplitService). With splitTests off, every
--   answer is the store's.
-- - Sends each SceneSkips.skipped to the server (ReportSkip) while sceneSkip is on.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SceneSkips = require(Shared:WaitForChild("SceneSkips"))
local SplitRules = require(Shared:WaitForChild("SplitRules"))

local SplitController = {}

function SplitController.Init(_controllers: { [string]: any }) end

function SplitController.Start()
	local player = Players.LocalPlayer
	local group = SplitRules.group(player.UserId)
	LiveFlags.setOverride(function(key: string, on: boolean): boolean
		local heldOut = player:GetAttribute(SplitRules.HOLDOUT_ATTRIBUTE) == true
		return SplitRules.answer(key, on, group, heldOut, LiveFlags.isOnForAll)
	end)
	SceneSkips.skipped:Connect(function(scene: string, seconds: number, step: number)
		if LiveFlags.isOn(SceneSkips.FLAG) then
			Remotes.event("ReportSkip"):FireServer(scene, seconds, step)
		end
	end)
end

return SplitController
