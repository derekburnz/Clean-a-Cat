-- Headless boot check for Clean a Cat (issue 1437), run by tools/opencloud/run-luau.sh in a real Roblox server of
-- the DEV place (.github/workflows/nightly.yml every night, and publish.yml before a dev upload). It is the part of a
-- Studio playtest that needs no screen: does the server start, with the experience's own switches, and stay quiet?
--
-- A Luau Execution task does not run the place's own scripts, so this does what Main.server.luau does: require every
-- service, Init them all, then Start them all. LiveFlagService reads the experience's real switches, the street is
-- placed, and every service's loops get RUN_SECONDS to tick. Every error and warning the server prints in that time
-- is collected. There is no player, so nothing that needs one is tested (saves, remotes, purchases).
--
-- Dev only. DataStore and MemoryStore calls in a task are real, so the workflows never run this against the live
-- experience, and a service whose Start acts on the outside world by itself is listed in SKIP_START: it is still
-- required and Init is still called, only its Start is left out. A task's changes to the data model are thrown away.
--
-- The task itself always completes; the caller reads BOOT_ERRORS and BOOT_WARNINGS from the output.

local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local SKIP_START = {
	NotifyService = "its loop sends the real comeback notices waiting in the experience's queue",
}
local READ_SECONDS = 20 -- LiveFlagService's first read of the switch store
local PLACE_SECONDS = 20 -- the street; its own wait for Assets is 10
local RUN_SECONDS = 15 -- then every loop gets this long
local LISTED = 40 -- how many different errors or warnings are printed
local STREET_FLAG = "spaPlot"

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local folder = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")

-- Each different message once, with how often it came, in the order first seen.
local function newList()
	return { order = {}, count = {}, total = 0 }
end
local function note(list, text)
	text = string.sub(tostring(text), 1, 400)
	list.total += 1
	if list.count[text] then
		list.count[text] += 1
	else
		list.count[text] = 1
		table.insert(list.order, text)
	end
end
local errors, warnings = newList(), newList()

LogService.MessageOut:Connect(function(message, kind)
	if kind == Enum.MessageType.MessageError then
		note(errors, message)
	elseif kind == Enum.MessageType.MessageWarning then
		note(warnings, message)
	end
end)

-- Self-test: the check is only worth something if this task can hear the server's log. One warning and one error
-- from a spawned thread must both arrive; if either does not, that is reported as an error instead of a clean pass.
local SELF_TEST = "[CleanACat] boot check self-test"
warn(SELF_TEST)
task.spawn(function()
	error(SELF_TEST, 0)
end)
task.wait(1)
local function heard(list)
	for _, text in list.order do
		if string.find(text, SELF_TEST, 1, true) then
			return true
		end
	end
	return false
end
local hearsWarnings, hearsErrors = heard(warnings), heard(errors)
errors, warnings = newList(), newList()
if not (hearsWarnings and hearsErrors) then
	note(
		errors,
		string.format(
			"this task cannot hear the server log (warnings %s, errors %s), so the lists below are not complete",
			if hearsWarnings then "heard" else "NOT heard",
			if hearsErrors then "heard" else "NOT heard"
		)
	)
end

local services, names = {}, {}
for _, module in folder:GetChildren() do
	if module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if ok then
			services[module.Name] = result
			table.insert(names, module.Name)
		else
			note(
				errors,
				string.format("%s could not be required: %s", module.Name, tostring(result))
			)
		end
	end
end
table.sort(names)
for _, name in names do
	local service = services[name]
	if service.Init then
		local ok, err = pcall(service.Init, services)
		if not ok then
			note(errors, string.format("%s.Init: %s", name, tostring(err)))
		end
	end
end
local skipped = {}
for _, name in names do
	local service = services[name]
	if SKIP_START[name] then
		table.insert(skipped, name)
	elseif service.Start then
		task.spawn(function()
			local ok, err = xpcall(service.Start, debug.traceback)
			if not ok then
				note(errors, string.format("%s.Start: %s", name, tostring(err)))
			end
		end)
	end
end

local function waitFor(attribute, seconds)
	local deadline = os.clock() + seconds
	while ReplicatedStorage:GetAttribute(attribute) ~= true and os.clock() < deadline do
		task.wait(0.1)
	end
	return ReplicatedStorage:GetAttribute(attribute) == true
end

local read = waitFor(LiveFlags.READ_ATTRIBUTE, READ_SECONDS)
if not read then
	note(
		errors,
		string.format("the switches were not read within %d s (LiveFlagService)", READ_SECONDS)
	)
end
local on = 0
for _, key in LiveFlags.KEYS do
	if LiveFlags.isOnForAll(key) then
		on += 1
	end
end
local street = "off (switch " .. STREET_FLAG .. ")"
if LiveFlags.isOnForAll(STREET_FLAG) then
	if waitFor(SpaLayout.PLACED_ATTRIBUTE, PLACE_SECONDS) then
		street = "placed"
	else
		street = "NOT placed"
		note(errors, string.format("the street was not placed within %d s", PLACE_SECONDS))
	end
end
task.wait(RUN_SECONDS)

local function report(title, list)
	print(string.format("  %s: %d (%d different)", title, list.total, #list.order))
	for index = 1, math.min(LISTED, #list.order) do
		local text = list.order[index]
		print(string.format("    %dx %s", list.count[text], (string.gsub(text, "\n", "\n       "))))
	end
	if #list.order > LISTED then
		print(string.format("    and %d more", #list.order - LISTED))
	end
end

print(
	string.format(
		"[CleanACat] boot check: %s",
		if errors.total > 0
			then string.format("FAILED with %d errors", errors.total)
			elseif warnings.total > 0 then string.format(
				"passed with %d warnings",
				warnings.total
			)
			else "passed, no errors and no warnings"
	)
)
print(
	string.format(
		"  %d services started in a real server, then %d s of running",
		#names - #skipped,
		RUN_SECONDS
	)
)
if #skipped > 0 then
	print("  Start left out for: " .. table.concat(skipped, ", "))
end
print(
	string.format(
		"  switches: %s, %d of %d on; street: %s",
		if read then "the experience's own" else "NOT read",
		on,
		#LiveFlags.KEYS,
		street
	)
)
report("errors", errors)
report("warnings", warnings)
print(string.format("BOOT_ERRORS=%d", errors.total))
print(string.format("BOOT_WARNINGS=%d", warnings.total))
return errors.total
