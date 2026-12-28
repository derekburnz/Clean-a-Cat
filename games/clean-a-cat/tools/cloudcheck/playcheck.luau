--!nocheck
-- playcheck (issue 4457): what every play of playcheck.mjs stands on: the real server code with the fake Roblox of
-- server-shim.luau, a player to play with, and the words for what went wrong. Each play is a file of its own in
-- playcheck-plays/ (issue 4808) and runs in its own Luau state. It does what players do, in random order from a fixed
-- seed, and works out on its own what should have happened; anything else is a FAIL line. See README.md, "A new play".
local UIShim, Server, play, log, options, loadPlay, env = ...

-- Everything a play may name without asking for it: the game's own globals, and what is put into `kit` further down.
local kit = setmetatable(
	{ UIShim = UIShim, Server = Server, log = log, options = options },
	{ __index = env }
)
local Play = loadPlay(kit)()
if Play.before then
	Play.before() -- before anything of the game loads
end

local RS, WS = game:GetService("ReplicatedStorage"), game:GetService("Workspace")
local function shared(name)
	return UIShim.require("ReplicatedStorage.Shared." .. name)
end
local LiveFlags = shared("LiveFlags")
RS:SetAttribute(LiveFlags.READ_ATTRIBUTE, true)
local SpaLayout = shared("SpaLayout")
local BuildRules = shared("BuildRules")
local CarryRules = shared("CarryRules")
local CrateRules = shared("CrateRules")
local SaveSchema = shared("SaveSchema")
local SpaRules = shared("SpaRules")
local SudsRules = shared("SudsRules")
local SupplyRules = shared("SupplyRules")
local ToolRules = shared("ToolRules")
local WorkerRules = shared("WorkerRules")
local isOn = LiveFlags.isOn

------------------------------------------------------------------------------------------------------------------
-- What went wrong, and how much was done

local lines, counts, failed = {}, {}, {}
local MOST = 3 -- lines printed of one kind of finding
local history = {} -- the last things done, printed under a finding with --verbose
local function did(...)
	local words = { string.format("%.1f", os.clock()) }
	for _, value in { ... } do
		table.insert(words, tostring(value))
	end
	table.insert(history, table.concat(words, " "))
	if #history > 14 then
		table.remove(history, 1)
	end
end
local function fail(kind, ...)
	failed[kind] = (failed[kind] or 0) + 1
	if failed[kind] > MOST then
		return
	end
	local words = {}
	for _, value in { ... } do
		table.insert(words, tostring(value))
	end
	table.insert(lines, `FAIL {play}: {kind}: {table.concat(words, ", ")}`)
	log(`{play}: {kind}: {table.concat(words, ", ")}`)
	for _, line in history do
		log("    " .. line)
	end
end
local function count(kind)
	counts[kind] = (counts[kind] or 0) + 1
end
-- A play that never got to do the thing it is there for has checked nothing: that is a failure of the check itself.
local function atLeast(kind, least)
	if (counts[kind] or 0) < least then
		fail(
			"the check did too little",
			`{kind} {counts[kind] or 0} times, at least {least} wanted`
		)
	end
end

local rng = Random.new(options.seed)
local function roll()
	return rng:NextNumber()
end
local function pick(list)
	if #list == 0 then
		return nil
	end
	return list[math.clamp(math.floor(roll() * #list) + 1, 1, #list)]
end

------------------------------------------------------------------------------------------------------------------
-- A player

local services
local Bot = {}
Bot.__index = Bot

-- A save as a player holds it after some days, `changes` on top. Kept in the store before the player joins.
local function saved(userId, changes)
	local save = SaveSchema.template(os.time() - 5 * 86400)
	save.suds = SudsRules.DONE
	save.stars = 4000
	save.playSeconds = 40000
	save.visits = 9
	save.tutorialStep = 99
	save.coins = 20000
	for key, value in changes do
		save[key] = value
	end
	Server.store("CleanACat_Saves")["Player_" .. userId] = {
		Data = save,
		MetaData = { ProfileCreateTime = os.time(), SessionLoadCount = 1 },
		GlobalUpdates = { 0, {} },
	}
end
local function everyBuild()
	local out = {}
	for _, id in BuildRules.offered(isOn) do
		out[id] = true
	end
	return out
end

local function join(name, userId)
	local bot = setmetatable({ name = name, seq = 0, notices = {} }, Bot)
	-- the events of the join itself arrive before join() returns, so they are held for a moment
	bot.player = Server.join(name, userId)
	Server.onEvent[bot.player] = function(event, ...)
		bot:got(event, ...)
	end
	-- (readyFirst, issue 4535) as client/Main does once its controllers listen
	Server.send(bot.player, "ClientReady")
	for _ = 1, 100 do
		if bot:save() then
			break
		end
		task.wait(0.2)
	end
	if bot:save() == nil then
		fail("the save never loaded", name)
	end
	task.wait(1)
	return bot
end
function Bot:got(event, ...)
	local x = table.pack(...)
	if event == "CatReady" then
		self.cat = { id = x[1], kind = x[2], needs = x[3], strokes = x[6] }
	elseif event == "CatStage" then
		self.stage = { id = x[1], name = x[3] }
	elseif event == "PhotoPaid" then
		self.paid = { id = x[1], coins = x[2], recap = x[4] }
	elseif event == "Notice" then
		table.insert(self.notices, x[2])
	end
	if self.onEvent then
		self.onEvent(event, x)
	end
end
function Bot:up(event, ...)
	Server.send(self.player, event, ...)
	task.wait(0.15)
end
function Bot:report(event, ...) -- a wash step: the cat's id and a running number come first
	self.seq += 1
	self:up(event, self.cat.id, self.seq, ...)
end
function Bot:save()
	return services.DataService.get(self.player)
end
function Bot:attr(name)
	return self.player:GetAttribute(name)
end
function Bot:carry()
	return self:attr(CarryRules.ATTRIBUTE)
end
function Bot:near(at)
	local model = self.player.Character
	if model then
		model.HumanoidRootPart.CFrame = CFrame.new(at + Vector3.new(0, 3, 0))
	end
end
function Bot:slot()
	return SpaLayout.slotOf(self.player)
end
function Bot:nearCounter(place)
	local ok, spot = pcall(function()
		return services.FigureService.counterCatSpot(place, self:slot()).Position
	end)
	self:near(if ok then spot else SpaLayout.lineSpot("SpotQueue", 1, self.player).Position)
end
function Bot:nearTub()
	self:near(SpaLayout.tubSpot(self.player).Position)
end
function Bot:leave(late)
	self.gone = true
	Server.leave(self.player, late)
end

------------------------------------------------------------------------------------------------------------------
-- What a player sees in a plot: every part with its place, size, colour and glass

local function round(n)
	return math.floor(n * 50 + 0.5) / 50
end
local function look(root)
	local out = {}
	local function walk(node, path)
		for _, child in node:GetChildren() do
			local name = path .. "/" .. child.Name
			local line = name
			if child:IsA("BasePart") then
				local at, size = child.Position, child.Size
				line ..= ` t{round(child.Transparency)} c{child.Color:ToHex()} col{child.CanCollide}`
				line ..= ` p{round(at.X)},{round(at.Y)},{round(at.Z)} s{round(size.X)},{round(
					size.Y
				)},{round(size.Z)}`
			elseif child:IsA("TextLabel") then
				line ..= " " .. tostring(child.Text)
			end
			out[line] = (out[line] or 0) + 1
			walk(child, name)
		end
	end
	walk(root, "")
	return out
end
-- The lines in one look and not in the other, "+ " new and "- " gone.
local function change(before, after)
	local out = {}
	for line, n in after do
		if (before[line] or 0) < n then
			table.insert(out, "+ " .. line)
		end
	end
	for line, n in before do
		if (after[line] or 0) < n then
			table.insert(out, "- " .. line)
		end
	end
	table.sort(out)
	return out
end
-- The same without the builder and the customers, who move by themselves.
local function changeStill(before, after)
	local out = {}
	for _, line in change(before, after) do
		if
			not string.find(line, "Builder", 1, true)
			and not string.find(line, "/Customer", 1, true)
		then
			table.insert(out, line)
		end
	end
	return out
end

------------------------------------------------------------------------------------------------------------------
-- What a play may name. A helper that two plays need goes above and gets its line here.

for name, value in
	{
		RS = RS,
		WS = WS,
		shared = shared,
		LiveFlags = LiveFlags,
		SpaLayout = SpaLayout,
		BuildRules = BuildRules,
		CarryRules = CarryRules,
		CrateRules = CrateRules,
		SaveSchema = SaveSchema,
		SpaRules = SpaRules,
		SudsRules = SudsRules,
		SupplyRules = SupplyRules,
		ToolRules = ToolRules,
		WorkerRules = WorkerRules,
		isOn = isOn,
		counts = counts,
		did = did,
		fail = fail,
		count = count,
		atLeast = atLeast,
		rng = rng,
		roll = roll,
		pick = pick,
		Bot = Bot,
		saved = saved,
		everyBuild = everyBuild,
		join = join,
		round = round,
		look = look,
		change = change,
		changeStill = changeStill,
	}
do
	kit[name] = value
end

------------------------------------------------------------------------------------------------------------------

log("loading the server")
services = Server.boot()
kit.services = services
log("the server runs")
task.wait(1)
Play.run()

-- every save this play stored went through server-shim's "would Roblox take this" check; the ones still open too
for _, player in game:GetService("Players"):GetPlayers() do
	local save = services.DataService.get(player)
	local why = save and Server.refused(save, "save")
	if why then
		fail("a save Roblox would refuse to store", player.Name, why)
	end
end
local done = {}
for kind, n in counts do
	table.insert(done, `{n} {kind}`)
end
table.sort(done)
table.insert(lines, `DID {table.concat(done, ", ")}`)
for kind, n in failed do
	if n > MOST then
		table.insert(lines, `NOTE {play}: {kind}: {n} times in all`)
	end
end
return table.concat(lines, "\n")
