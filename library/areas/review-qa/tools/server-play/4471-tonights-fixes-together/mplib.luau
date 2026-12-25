--!nocheck
local UIShim = ...
UIShim.headless = not _G.WITHCLIENT and (ARGS == nil or not string.find(ARGS, "client"))
local SV = "ServerScriptService.Server.Services."
local RS, Players, WS = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("Workspace")
local S = function(n) return UIShim.require("ReplicatedStorage.Shared." .. n) end
local LiveFlags = S("LiveFlags")
RS:SetAttribute(LiveFlags.READ_ATTRIBUTE, true)
local SpaLayout, SudsRules, CarryRules, Remotes = S("SpaLayout"), S("SudsRules"), S("CarryRules"), S("Remotes")
local T0 = os.clock()
local function say(...) print(string.format("%6.1f", os.clock() - T0), ...) end
local mode = {}
for w in string.gmatch(ARGS or "", "%S+") do local k, v = string.match(w, "^(%w+)=(.+)$") if k then mode[k] = tonumber(v) or v else mode[w] = true end end
local first = UIShim.player
first.Parent = nil
local all = {}
local function boot()
	for _, m in game:GetService("ServerScriptService").Server.Services:GetChildren() do
		if m:IsA("ModuleScript") and m.Name ~= "LiveFlagService" then
			local ok, r = pcall(UIShim.require, SV .. m.Name)
			if ok then all[m.Name] = r else print("REQ", m.Name, r) end
		end
	end
	for n, s in all do if s.Init then local ok, e = pcall(s.Init, all) if not ok then print("INIT", n, e) end end end
	for n, s in all do if s.Start then task.spawn(function() local ok, e = pcall(s.Start) if not ok then print("START", n, e) end end) end end
	task.wait(1)
end
local Bot = {}
Bot.__index = Bot
local bots = {}
local usedFirst = false
local function character(p, at)
	local ch = Instance.new("Model") ch.Name = p.Name
	local root = Instance.new("Part") root.Name = "HumanoidRootPart" root.Size = Vector3.new(2, 2, 1) root.Anchored = true root.CFrame = CFrame.new(at or Vector3.new(0, 3, 0)) root.Parent = ch
	local hum = Instance.new("Humanoid") hum.HipHeight = 2 hum.Health = 100 hum.Parent = ch
	ch.PrimaryPart = root ch.Parent = WS p.Character = ch
	return ch, root
end
local function join(name, id, opts)
	opts = opts or {}
	local p
	if opts.first then p = first else p = Instance.new("Player") end
	UIShim.state[p].Name = name
	p.DisplayName = opts.display or name
	p.UserId = id
	p.AccountAge = 100 p.CameraMaxZoomDistance = 128 p.CameraMinZoomDistance = 0.5
	p.MembershipType = Enum.MembershipType.None p.LocaleId = "en-us"
	local b = setmetatable({ p = p, name = name, id = id, seq = 0, log = {}, notices = {}, seen = {} }, Bot)
	bots[p] = b
	UIShim.onClient[p] = function(n, ...) b:recv(n, ...) end
	UIShim.I.setParent(p, Players)
	UIShim.fire(Players.PlayerAdded, p)
	b.ch, b.root = character(p)
	UIShim.fire(p.CharacterAdded, b.ch)
	return b
end
function Bot:recv(n, ...)
	self.seen[n] = (self.seen[n] or 0) + 1
	local a = table.pack(...)
	if self.onEvent then self.onEvent(n, ...) end
	if n == "CatReady" then self.cat = { id = a[1], kind = a[2], needs = a[3], locked = a[4], strokes = a[6], dirt = a[7] }
	elseif n == "CatStage" then self.stage = { id = a[1], st = a[3], n = a[4] }
	elseif n == "PhotoPaid" then self.paid = { id = a[1], coins = a[2], total = a[3], recap = a[4] }
	elseif n == "Notice" then table.insert(self.notices, a[2]) if mode.v then say(self.name, "notice", a[2]) end end
end
function Bot:up(n, ...) UIShim.fireAs(self.p, Remotes.event(n), ...) task.wait(0.15) end
function Bot:save() return all.DataService.get(self.p) end
function Bot:slot() return SpaLayout.slotOf(self.p) end
function Bot:near(at) if self.root then self.root.CFrame = CFrame.new(at + Vector3.new(0, 3, 0)) end end
function Bot:tub() return SpaLayout.tubSpot(self.p).Position end
function Bot:attr(n) return self.p:GetAttribute(n) end
function Bot:carry() return self.p:GetAttribute(CarryRules.ATTRIBUTE) end
-- leave: order "after": Roblox's deferred signals run the handlers with the player already out
function Bot:leave(after)
	UIShim.state[self.p].props.gone = true
	if after then UIShim.I.setParent(self.p, nil) end
	UIShim.fire(Players.PlayerRemoving, self.p)
	UIShim.I.setParent(self.p, nil)
	if self.ch then self.ch.Parent = nil self.ch:Destroy() end
	self.p.Character = nil
	bots[self.p] = nil
	self.gone = true
end
function Bot:open()
	for _ = 1, 40 do if self:save() then break end task.wait(0.2) end
	task.wait(1)
	self:up("RequestCat")
	if self:attr("SudsBox") == true then
		task.wait(8) self:up("RequestOpenBox") task.wait(3) self:near(self:tub()) self:up("RequestPlaceKitten") task.wait(0.4)
	end
end
function Bot:take(place)
	place = place or 1
	for _ = 1, 30 do
		if self.gone then return false end
		local ok, spot = pcall(function() return all.FigureService.counterCatSpot(place, self:slot()).Position end)
		self:near(if ok then spot else SpaLayout.lineSpot("SpotQueue", 1, self.p).Position)
		self:up("RequestTakeCat", place)
		if self:carry() == "arms" then return true end
		task.wait(0.5)
	end
	return false
end
function Bot:place() task.wait(1.5) self:near(self:tub()) self:up("RequestPlaceCat") task.wait(0.4) end
-- one wash; stop(stageName) true ends it there
function Bot:wash(secs, stop)
	secs = secs or 15
	stop = stop or function() return false end
	if self.gone then return false end
	if self.cat == nil or (self.stage and self.stage.id == self.cat.id and self.stage.st == "done") then
		self.cat = nil self:up("RequestCat") task.wait(0.3)
	end
	if stop("asked") then return true end
	if self:carry() == "door" then
		task.wait(3)
		if stop("door") then return true end
		if not self:take(1) then say(self.name, "!! could not take") return false end
		if stop("arms") then return true end
		self:place()
	end
	if self.gone then return false end
	if self.cat == nil then say(self.name, "!! no cat", tostring(self:carry())) return false end
	if stop("tub") then return true end
	local c = self.cat
	self.paid = nil
	task.wait(secs * 0.5)
	self.seq += 1 self:up("ReportScrubbed", c.id, self.seq)
	if stop("scrubbed") then return true end
	for _ = 1, c.strokes + 3 do
		if self.gone then return false end
		self.seq += 1 self:up("ReportBrushStroke", c.id, self.seq)
		if self.stage and self.stage.st == "fluffed" then break end
		task.wait(secs * 0.4 / c.strokes)
	end
	if stop("brushed") then return true end
	if c.kind ~= SudsRules.NAME then self.seq += 1 self:up("RequestPickBow", c.id, self.seq, "BowPink") end
	task.wait(secs * 0.1)
	if stop("styled") then return true end
	for _ = 1, 14 do
		if self.gone then return false end
		self.seq += 1 self:up("RequestPhoto", c.id, self.seq)
		task.wait(1)
		if self.paid then break end
	end
	if not self.paid then say(self.name, "!! not paid", self.stage and self.stage.st, c.kind) return false end
	self.washes = (self.washes or 0) + 1
	self.cat = nil
	task.wait(2.5)
	return true
end
local function plotOf(slot) return SpaLayout.plotModel(slot) end
-- every instance path (with counts) under a plot, for comparing before and after
local function inventory(root)
	local out = {}
	local function walk(node, path)
		for _, c in node:GetChildren() do
			local k = path .. "/" .. c.Name
			out[k] = (out[k] or 0) + 1
			walk(c, k)
		end
	end
	walk(root, "")
	return out
end
local function diff(a, b, limit)
	local lines = {}
	for k, n in b do if (a[k] or 0) ~= n then table.insert(lines, `{k} {a[k] or 0}->{n}`) end end
	for k, n in a do if b[k] == nil then table.insert(lines, `{k} {n}->0`) end end
	table.sort(lines)
	-- only the topmost
	local top = {}
	for _, l in lines do
		local path = string.match(l, "^(.-) %d+%->")
		local sub = false
		for t in top do if string.sub(path, 1, #t + 1) == t .. "/" then sub = true break end end
		if not sub then top[path] = l end
	end
	local out = {}
	for _, l in top do table.insert(out, l) end
	table.sort(out)
	return out
end
local function sig(root)
	local out = {}
	local function r(n) return math.floor(n * 50 + 0.5) / 50 end
	local function walk(node, path)
		for _, c in node:GetChildren() do
			local k = path .. "/" .. c.Name
			local extra = ""
			if c:IsA("BasePart") then
				local p = c.Position
				extra = ` t{r(c.Transparency)} c{c.Color:ToHex()} col{tostring(c.CanCollide)} p{r(p.X)},{r(p.Y)},{r(p.Z)} s{r(c.Size.X)},{r(c.Size.Y)},{r(c.Size.Z)}`
			elseif c:IsA("TextLabel") then extra = " " .. tostring(c.Text) end
			local kk = k .. extra
			out[kk] = (out[kk] or 0) + 1
			walk(c, k)
		end
	end
	walk(root, "")
	return out
end
local function sigdiff(a, b)
	local out = {}
	for k, n in b do if (a[k] or 0) < n then table.insert(out, "+ " .. k) end end
	for k, n in a do if (b[k] or 0) < n then table.insert(out, "- " .. k) end end
	table.sort(out, function(x, y) return string.sub(x, 3) < string.sub(y, 3) end)
	return out
end
local function show(title, list, max)
	say(title, #list)
	for i = 1, math.min(#list, max or 25) do print("      " .. list[i]) end
end
local function rich(opts)
	opts = opts or {}
	local SaveSchema, BuildRules, WorkerRules, PassWearRules = S("SaveSchema"), S("BuildRules"), S("WorkerRules"), S("PassWearRules")
	local s = SaveSchema.template(os.time() - 5 * 86400)
	s.suds = SudsRules.DONE
	s.coins = opts.coins or 500000
	s.stars = 4000
	s.playSeconds = 40000
	s.visits = 9
	s.tutorialStep = 99
	for _, id in BuildRules.IDS do if id ~= "BubbleBath" and id ~= "Pawdicure" and id ~= "VipRoom" then s.stations[id] = true end end
	s.expansionUnlocked = true
	for _, id in WorkerRules.IDS do s.workers[id] = { mode = "auto", level = 5 } end
	for i, k in { "Snowpuff", "Biscuit", "Starcoat" } do table.insert(s.pets, { id = i, kind = k, star = 1 }) end
	s.nextPetId = 4
	for _, k in S("CrateRules").KINDS do s.crates[k] = 5 end
	s.receipts = {}
	for k, v in opts.save or {} do s[k] = v end
	return s
end
local ctl = {}
local function bootClient(skip)
	skip = skip or {}
	UIShim.withClient = true
	local sp = string.split rawset(string, "split", function(s, d) if s == "" then return { "" } end return sp(s, d) end)
	local folder = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
	for _, m in folder:GetChildren() do
		if m:IsA("ModuleScript") and not skip[m.Name] then
			local ok, r = pcall(UIShim.require, "StarterPlayer.StarterPlayerScripts.Client.Controllers." .. m.Name)
			if ok then ctl[m.Name] = r else print("CREQ", m.Name, r) end
		end
	end
	for n, s in ctl do if s.Init then local ok, e = pcall(s.Init, ctl) if not ok then print("CINIT", n, e) end end end
	for n, s in ctl do if s.Start then task.spawn(function() local ok, e = pcall(s.Start) if not ok then print("CSTART", n, e) end end) end end
end
-- flip=s: every s seconds one of tonight's switches turns, at random, while players are in
if mode.flip then
	local keys = string.split("awaySeen,bigTextHud,bigTextMenus,bigTextRows,claimClose,claimWords,closedAll,crateOneLine,crateOneTap,crateWalls,fillOnce,indexOdds,leaveFit,leaveKeep,lockCover,menuTidy,meterClear,notifySure,padClaim,padGiveUp,padLetGo,padNames,padPops,padRolls,padWordRoom,passRetry,photoSure,questCount,returnOwnDay,roomsGone,saveSlow,shopTrue,slotTrue,soundTidy,stashBack,stashMore,stuckAfford,tabArrow,tinyPhone,trueWords,washOwn", ",")
	if mode.nokeep then for _, k in { "leaveKeep", "saveSlow" } do table.remove(keys, table.find(keys, k)) end end
	local rnd = Random.new((mode.seed or 1) * 31 + 7)
	local n = 0
	_G.FLIPS = {}
	task.spawn(function()
		task.wait(8)
		while true do
			task.wait(mode.flip * (0.5 + rnd:NextNumber()))
			local k = keys[rnd:NextInteger(1, #keys)]
			local a = LiveFlags.ATTRIBUTE_PREFIX .. k
			RS:SetAttribute(a, not LiveFlags.isOn(k))
			n += 1
			_G.FLIPS[k] = (_G.FLIPS[k] or 0) + 1
			if mode.vf then say("FLIP", k, LiveFlags.isOn(k)) end
		end
	end)
end
