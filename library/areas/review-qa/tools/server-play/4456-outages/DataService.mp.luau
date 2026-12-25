local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local Signal = require(Shared:WaitForChild("Signal"))
local D = {}
D.STORE_NAME = "CleanACat_Saves" D.KEY_PREFIX = "Player_"
D.onLoaded = Signal.new()
D.LOAD = 1.2
local sessions, fin = {}, {}
D.stored = {}
D.sessions = sessions
local function copy(v) if type(v) ~= "table" then return v end local o = {} for k, x in v do o[k] = copy(x) end return o end
D.copy = copy
function D.get(p) local s = sessions[p] return s and s.save end
function D.lastSeenAtLoad(p) local s = sessions[p] return s and s.seen end
function D.beforeRelease(fn) table.insert(fin, fn) end
function D.saveAndConfirm(p, check) task.wait(0.5) return sessions[p] ~= nil and check(sessions[p].save) end
function D.replaceOnRelease(p, fresh, keep) if sessions[p] == nil then return false end sessions[p].fresh, sessions[p].keep = fresh, keep return true end
local function load(p)
	local id = p.UserId
	task.wait(D.LOAD)
	if p.Parent ~= Players then return end
	local save, why = SaveSchema.migrate(copy(D.stored[id]) or SaveSchema.template(0), os.time())
	assert(save, why)
	local now = os.time()
	local seen = if type(save.lastSeen) == "number" then math.min(save.lastSeen, now) else now
	save.lastSeen = now
	if save.createdAt <= 0 then save.createdAt = now end
	sessions[p] = { save = save, joined = now, seen = seen }
	D.onLoaded:Fire(p, save)
end
local function release(p)
	local s = sessions[p]
	if s == nil then return end
	for _, fn in fin do local ok, e = pcall(fn, p, s.save) if not ok then warn("release: " .. tostring(e)) end end
	s.save.playSeconds += os.time() - s.joined
	s.save.lastSeen = os.time()
	if s.fresh then if s.keep then s.keep(s.save, s.fresh) end s.save = s.fresh end
	D.stored[p.UserId] = copy(s.save)
	sessions[p] = nil
end
function D.Init() end
function D.Start()
	Players.PlayerAdded:Connect(load)
	for _, p in Players:GetPlayers() do task.spawn(load, p) end
	Players.PlayerRemoving:Connect(release)
end
return D
