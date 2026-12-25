--!strict
-- UIController: starts the UI and passes server notices (toasts) to it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JoinReady = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("JoinReady"))
local LoadWholeRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LoadWholeRules"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local UIController = {}

function UIController.Init(_controllers: { [string]: any })
	UI.init()
end

function UIController.Start()
	Remotes.event("Notice").OnClientEvent
		:Connect(function(kind: unknown, text: unknown, icon: unknown)
			if type(text) ~= "string" then
				return
			end
			UI.toast(
				text,
				if kind == "warning" then "warning" else "info",
				if type(icon) == "string" then icon else nil
			)
		end)
	-- (loadWhole, issue 4555) the server has sent this join's whole first state
	Remotes.event(LoadWholeRules.REMOTE).OnClientEvent:Connect(JoinReady.sent)
end

-- Main calls this once every controller has started (loadWhole).
function UIController.allStarted()
	JoinReady.started()
end

return UIController
