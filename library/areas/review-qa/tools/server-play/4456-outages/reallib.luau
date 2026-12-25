pcall(function() game.GameId = 10778773655 end) UIShim.state[game].props = UIShim.state[game].props or {}
-- a faulty DataStore: net.down() true makes every call fail after net.slow seconds; net.failNext[key] = n
local net = { slow = 0.15, isDown = false, jitter = 0, calls = 0, failed = 0, data = {}, hooks = {} }
local function dcopy(v) if type(v) ~= "table" then return v end local o = {} for k, x in v do o[k] = dcopy(x) end return o end
local function bad(v, path, seen) -- what a DataStore would refuse
	local t = type(v)
	if t == "table" then
		local n, s = 0, 0
		for k, x in v do
			if type(k) == "number" then n += 1 elseif type(k) == "string" then s += 1 else return path .. ": key " .. type(k) end
			local b = bad(x, path .. "." .. tostring(k)) if b then return b end
		end
		if n > 0 and s > 0 then return path .. ": mixed" end
		if n > 0 and #v ~= n then return path .. ": holes" end
	elseif t == "number" then if v ~= v or v == math.huge or v == -math.huge then return path .. ": " .. tostring(v) end
	elseif t ~= "string" and t ~= "boolean" and t ~= "nil" then return path .. ": " .. typeof(v) end
	return nil
end
net.bad = bad
local function call(name, kind)
	net.calls += 1
	task.wait(net.slow + math.random() * net.jitter)
	local d = net.isDown
	if type(d) == "function" then d = d(name, kind) end
	if d then net.failed += 1 error("502: API Services rejected request with error. HTTP 502 (Bad Gateway)", 0) end
end
local rstores = {}
UIShim.methods.SetExperimentalFeatures = function() end
local function mk(name)
	net.data[name] = net.data[name] or {}
	local data = net.data[name]
	return {
		GetAsync = function(_, k) call(name, "get") local e = data[k] return dcopy(e and e.v), nil end,
		SetAsync = function(_, k, v) call(name, "set") local b = bad(v, k) if b then print("BADSAVE", b) end data[k] = { v = dcopy(v) } end,
		UpdateAsync = function(_, k, fn)
			call(name, "update")
			local e = data[k]
			local info = { GetMetadata = function() return {} end, GetUserIds = function() return {} end, CreatedTime = 1, UpdatedTime = 1, Version = "1" }
			local v = fn(dcopy(e and e.v), info)
			if v == nil then return nil end
			local b = bad(v, k) if b then print("BADSAVE", b) end
			data[k] = { v = dcopy(v) }
			if net.onWrite then net.onWrite(name, k, data[k].v) end
			return dcopy(v), info
		end,
		RemoveAsync = function(_, k) call(name, "remove") data[k] = nil end,
		IncrementAsync = function(_, k, n) call(name, "inc") data[k] = { v = ((data[k] and data[k].v) or 0) + (n or 1) } return data[k].v end,
		GetSortedAsync = function() call(name, "sorted") return { GetCurrentPage = function() return {} end, IsFinished = true, AdvanceToNextPageAsync = function() end } end,
		GetRangeAsync = function() call(name, "range") return {} end,
	}
end
local M = UIShim.methods
M.GetDataStore = function(_, n) rstores[n] = rstores[n] or mk(n) return rstores[n] end
M.GetOrderedDataStore = function(_, n) n = "o" .. n rstores[n] = rstores[n] or mk(n) return rstores[n] end
M.GetSortedMap = function(_, n) n = "m" .. n rstores[n] = rstores[n] or mk(n) return rstores[n] end
M.GenerateGUID = function() return string.format("%08x%08x", math.random(0, 0x7fffffff), math.random(0, 0x7fffffff)) end
local closers = {}
M.BindToClose = function(_, fn) table.insert(closers, fn) end
net.close = function() local n = #closers for _, f in closers do task.spawn(function() f() n -= 1 end) end local t = os.clock() while n > 0 and os.clock() - t < 30 do task.wait(0.1) end return os.clock() - t, n end
local SAVES = "CleanACat_Saves" .. (if game:GetService("RunService"):IsStudio() then "_dev" else "")
-- puts a save in the store as a server that ended cleanly would
net.put = function(id, save, session) net.data[SAVES] = net.data[SAVES] or {} net.data[SAVES]["Player_" .. id] = { v = { Data = dcopy(save), MetaData = { ProfileCreateTime = os.time() - 86400, SessionLoadCount = 3, ActiveSession = session, LastUpdate = os.time(), MetaTags = {} }, GlobalUpdates = { 0, {} }, UserIds = { id } } } end
net.stored = function(id) local e = net.data[SAVES] and net.data[SAVES]["Player_" .. id] return e and e.v and e.v.Data, e and e.v and e.v.MetaData end
