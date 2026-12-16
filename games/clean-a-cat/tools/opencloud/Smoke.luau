-- Engine smoke test for Clean a Cat (issue 1396), run by tools/opencloud/run-luau.sh against a Saved version of the
-- place (.github/workflows/publish.yml, unless the repo variable SMOKE_TEST is "false"). A Luau Execution task runs in a
-- real Roblox server, but the place's own scripts do not run and physics is off. So this does by hand the first thing
-- Main.server.luau does: require every shared and server ModuleScript. Init and Start are never called, so no
-- DataStore session opens and no player is needed. A module that errors, or still waits after WAIT_SECONDS (a
-- WaitForChild with no match, a require cycle), fails the task, and the publish stops before players get the build.
-- Idea from our Cat Cafe project's smoke test.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local WAIT_SECONDS = 5

local started = os.clock()
local loaded = 0
local failures = {}

local function requireOne(item)
	local finished, ok, err = false, false, nil
	task.spawn(function()
		ok, err = pcall(require, item)
		finished = true
	end)
	local deadline = os.clock() + WAIT_SECONDS
	while not finished and os.clock() < deadline do
		task.wait(0.05)
	end
	if not finished then
		return false,
			string.format(
				"still waiting after %d s (a WaitForChild with no match, or a require cycle)",
				WAIT_SECONDS
			)
	end
	return ok, err
end

local function requireAll(root)
	for _, item in root:GetDescendants() do
		if item:IsA("ModuleScript") then
			local ok, err = requireOne(item)
			if ok then
				loaded += 1
			else
				table.insert(failures, string.format("%s: %s", item:GetFullName(), tostring(err)))
			end
		end
	end
end

local Shared = ReplicatedStorage:FindFirstChild("Shared")
local Server = ServerScriptService:FindFirstChild("Server")
local Assets = ReplicatedStorage:FindFirstChild("Assets")
assert(
	Shared ~= nil and Server ~= nil,
	"the place has no ReplicatedStorage.Shared or ServerScriptService.Server"
)
assert(
	Assets ~= nil and #Assets:GetChildren() > 0,
	"the place has no models under ReplicatedStorage.Assets"
)

requireAll(Shared)
requireAll(Server)
if #failures > 0 then
	error(
		string.format(
			"%d of %d modules failed to load:\n%s",
			#failures,
			loaded + #failures,
			table.concat(failures, "\n")
		)
	)
end

local summary = string.format(
	"[CleanACat] engine smoke ok in %.2fs: %d modules, %d asset models",
	os.clock() - started,
	loaded,
	#Assets:GetChildren()
)
print(summary)
return summary
