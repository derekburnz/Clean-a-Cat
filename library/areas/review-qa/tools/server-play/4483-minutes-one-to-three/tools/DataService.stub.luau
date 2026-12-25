local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local Signal = require(Shared:WaitForChild("Signal"))
local D = {}
D.STORE_NAME = "CleanACat_Saves" D.KEY_PREFIX = "Player_"
D.onLoaded = Signal.new()
local cur, seen, joined, fin = nil, nil, 0, {}
function D.get(p) return cur end
function D.lastSeenAtLoad(p) return seen end
function D.beforeRelease(fn) table.insert(fin, fn) end
function D.saveAndConfirm() return true end
function D.replaceOnRelease() return true end
function D.Init() end
function D.Start() end
-- the harness
function D.e2eLoad(p, stored)
	local save, why = SaveSchema.migrate(stored or SaveSchema.template(0), os.time())
	assert(save, why)
	local now = os.time()
	seen = if type(save.lastSeen) == "number" then math.min(save.lastSeen, now) else now
	save.lastSeen = now
	if save.createdAt <= 0 then save.createdAt = now end
	cur, joined = save, now
	D.onLoaded:Fire(p, save)
end
function D.e2eRelease(p)
	for _, fn in fin do local ok, e = pcall(fn, p, cur) if not ok then warn("release: " .. tostring(e)) end end
	cur.playSeconds += os.time() - joined
	cur.lastSeen = os.time()
	local s = cur
	cur = nil
	return s
end
return D
