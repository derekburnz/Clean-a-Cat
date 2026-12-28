--!nocheck
-- playcheck (issue 4457): the plays playcheck.mjs runs, each in its own Luau state on the real server code with the
-- fake Roblox of server-shim.luau. A play does what players do, in random order from a fixed seed, and works out on
-- its own what should have happened; anything else is a FAIL line. See README.md, "The play check".
local UIShim, Server, play, log, options = ...
if play == "supporters" or play == "prompts" then
	game.GameId = 10778775478 -- the dev game, before anything loads, so its products have ids (Products)
elseif play == "owner" or play == "ownerwash" then
	-- a real server, where only the group's owner is the owner (in Studio everyone is)
	game.CreatorType, game.CreatorId = Enum.CreatorType.Group, 77
	UIShim.world.internals.methods.IsStudio = function()
		return false
	end
	UIShim.world.internals.methods.GetGroupInfoAsync = function()
		return { Owner = { Id = 801 } }
	end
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

local plays = {}

-- wash: one player takes, washes, gives up, puts back and photographs cats at every speed, readying supplies and
-- buying tools in between. Every wash must end and pay, the recap must add up to the pay and name the cat washed, and
-- the time stars must fit the time this cat was in the tub by the player's own watch.
function plays.wash()
	local DirtRules, FiveStarRules = shared("DirtRules"), shared("FiveStarRules")
	local RecapRules, SpecialRules = shared("RecapRules"), shared("SpecialRules")
	saved(
		101,
		{
			stations = everyBuild(),
			expansionUnlocked = true,
			asks = { [SpecialRules.FIRST_DONE] = true },
			tools = {},
		}
	)
	local bot = join("Ann", 101)
	local line = {}
	local tub = nil -- the cat in the tub: { id, kind, at, needs }
	local arms = nil -- the kind last taken up
	local since = {} -- kind -> when it first went into the tub, for a cat given up and taken again (it keeps its clock)
	bot.onEvent = function(event, x)
		if event == "CustomerQueue" then
			line = x[1]
		elseif event == "CatReady" then
			if tub == nil or tub.id ~= x[1] then
				tub = { id = x[1], kind = x[2], at = since[x[2]] or os.clock(), needs = x[3] }
				did("in the tub", x[1], x[2])
			end
			if arms and arms ~= x[2] then
				fail("another cat went into the tub", `{arms} in the arms, {x[2]} in the tub`)
			end
		elseif event == "PhotoPaid" then
			count("paid")
			did("paid", x[2])
			local recap = RecapRules.clean(x[4])
			if recap == nil then
				if x[4] ~= nil then
					fail("the recap is one the screen refuses", x[1])
				end
				return
			end
			if RecapRules.total(recap) ~= x[2] then
				fail("the recap does not add up to the pay", RecapRules.total(recap), x[2])
			end
			if tub == nil or tub.id ~= x[1] then
				return
			end
			if recap.cat ~= tub.kind then
				fail("the recap shows another cat", tub.kind, recap.cat)
			end
			local steps = DirtRules.timedSteps(tub.needs, isOn("foamSplit"))
			local seconds = math.max((tub.styledAt or os.clock()) - tub.at, 0)
			local got = FiveStarRules.unpack(recap.earned)
			-- faster than a second a step is no real wash; the server counts those its own way
			if got and seconds >= steps then
				local want = FiveStarRules.earned(math.max(seconds, 2 * steps), steps, 1)
				for star = 2, 3 do -- the two time stars
					if want[star] ~= got[star] then
						fail(
							"the time stars do not fit the time in the tub",
							string.format("%s, %.1f seconds, %d steps", tub.kind, seconds, steps),
							`star {star} is {got[star]}, not {want[star]}`
						)
						break
					end
				end
			end
		elseif event == "CustomerLeft" then
			since[x[2]] = nil
		elseif event == "CatGaveUp" then -- the customer waits on with the cat, or (x[3]) has gone with it
			if tub and tub.id == x[1] then
				since[tub.kind] = if x[3] == true then nil else tub.at
			end
		end
	end
	bot:up("RequestCat")
	local idle, ends = 0, os.clock() + options.minutes * 60
	while os.clock() < ends do
		local odd = roll()
		if odd < 0.08 then
			bot:up("RequestReadySupply", pick(SupplyRules.ITEMS), roll() < 0.7)
		elseif odd < 0.12 then
			bot:up("RequestBuySupply", pick(SupplyRules.ITEMS))
		elseif odd < 0.14 then
			bot:up("RequestBuyTool", pick(ToolRules.IDS))
		elseif odd < 0.17 then
			bot:up("RequestPickCustomer", 1 + math.floor(roll() * 5))
		elseif odd < 0.19 then
			bot:up("RequestCatBack")
		end
		local carry = bot:carry()
		if carry == "door" then
			local place = if roll() < 0.5 then 1 else 1 + math.floor(roll() * math.max(#line, 1))
			bot:nearCounter(place)
			bot:up("RequestTakeCat", place)
			if bot:carry() == "arms" then
				count("taken")
				idle, tub = 0, nil
				arms = bot:attr("CarryKind")
				did("took", place, arms)
				if roll() < 0.5 then -- half of them go straight on: a wash quicker than the shortest visit
					task.wait(roll() * 4)
				end
				if roll() < 0.15 then
					did("put back")
					count("put back")
					bot:up("RequestCatBack")
					task.wait(2)
				end
			else
				idle += 1
				task.wait(0.6)
			end
		elseif carry == "arms" then
			bot:nearTub()
			bot:up("RequestPlaceCat")
			task.wait(1)
		elseif bot.cat and tub and not tub.done then
			idle = 0
			local mine = tub
			local steps = DirtRules.timedSteps(mine.needs, isOn("foamSplit"))
			local pace = pick({ 1, 1, 1, 2, 4, 10 }) -- seconds a step
			local stopAt = if roll() < 0.3 then math.floor(roll() * 4) else 9 -- give up after this many steps
			task.wait(pace * math.max(steps - 1, 0) + 0.6)
			if stopAt > 0 then
				bot:report("ReportScrubbed")
			end
			if stopAt > 1 then
				for _ = 1, bot.cat.strokes + 2 do
					if bot.stage and bot.stage.name == "fluffed" and bot.stage.id == mine.id then
						break
					end
					bot:report("ReportBrushStroke")
					task.wait(pace / bot.cat.strokes + 0.05)
				end
			end
			if stopAt > 2 then
				bot:report("RequestPickBow", pick(SpaRules.BOWS))
				mine.styledAt = os.clock() - 0.1
			end
			if stopAt < 9 then
				did("give up after", stopAt)
				count("given up")
				bot:up("RequestGiveUp", mine.id)
				if bot:carry() == nil and tub == mine then
					task.wait(2.2) -- it is asked for once in 2 seconds at most
					bot:up("RequestGiveUp", mine.id)
				end
				if bot:carry() == nil and tub == mine then
					fail("Give up did nothing", bot.stage and bot.stage.name)
				end
			else
				did("photo", mine.kind)
				bot.paid = nil
				for _ = 1, 25 do
					bot:report("RequestPhoto")
					if bot.paid then
						break
					end
					task.wait(1)
				end
				if bot.paid == nil then
					fail(
						"a finished wash never paid",
						mine.kind,
						`stage {bot.stage and bot.stage.name}`
					)
				end
				mine.done = true
				since[mine.kind] = nil
				arms = nil
				task.wait(roll() * 3)
			end
			tub, bot.cat = nil, nil
			bot:up("RequestCat")
		else
			idle += 1
			task.wait(1.1)
			bot:up("RequestCat")
		end
		if idle > 60 then
			fail("no cat to be had for a minute", `carry {carry}, {#line} in line`)
			idle = 0
		end
	end
	atLeast("paid", options.minutes / 2)
	atLeast("given up", 2)
end

-- pets: crates opened, pets placed, fused, sent away and equipped at random. No pet twice, none lost, none in two
-- places, the crate's counter right, and every helper's pay the sum of the pets beside it.
function plays.pets()
	local Expeditions, FuseAll, Best =
		shared("ExpeditionRules"), shared("FuseAllRules"), shared("EquipBestRules")
	local ExpansionRules, OpenAll = shared("ExpansionRules"), shared("OpenAllRules")
	local crates, workers = {}, {}
	for _, kind in CrateRules.KINDS do
		crates[kind] = 200
	end
	for _, id in WorkerRules.IDS do
		workers[id] = { mode = "auto", level = 5 }
	end
	saved(
		101,
		{
			stations = everyBuild(),
			expansionUnlocked = true,
			crates = crates,
			workers = workers,
			coins = 100000,
		}
	)
	local bot = join("Ann", 101)
	local PetService = services.PetService
	local shown, opened = {}, {}
	bot.onEvent = function(event, x)
		if event == "Pets" then
			shown = x[1]
		elseif event == "CrateOpened" then
			table.insert(opened, { kind = x[1], pet = x[2] })
		end
	end
	local function away()
		return Expeditions.away(Expeditions.clean(bot:save().expeditions))
	end
	-- what the pets are worth in one star pets of their kind: a fuse makes one of three, so it never changes
	local function worth()
		local out = {}
		for _, pet in bot:save().pets do
			out[pet.kind] = (out[pet.kind] or 0) + 3 ^ (pet.star - 1)
		end
		return out
	end
	local function check(what)
		local save, gone = bot:save(), away()
		local slots, seen, mine = CrateRules.slots(save, false), {}, {}
		for _, pet in save.pets do
			if seen[pet.id] then
				fail("one pet twice in the save", what, pet.id)
			end
			seen[pet.id] = true
			if pet.slot then
				if mine[pet.slot] then
					fail("two pets in one place", what, pet.slot)
				end
				mine[pet.slot] = pet
				if not table.find(slots, pet.slot) then
					fail("a pet in a place the player does not have", what, pet.slot)
				end
				if gone[pet.id] then
					fail("a pet out on a trip also helps in the spa", what, pet.slot)
				end
			end
		end
		for id in gone do
			if not seen[id] then
				fail("a pet lost on a trip", what, id)
			end
		end
		if #shown > 0 and #shown ~= #save.pets then
			fail(
				"the Pets window was told another number of pets",
				what,
				`{#shown}, not {#save.pets}`
			)
		end
		for _, kind in CrateRules.KINDS do
			local told = bot:attr(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind)
			if told ~= (save.crates[kind] or 0) then
				fail(
					"the crate count shown is wrong",
					what,
					`{kind} {told}, not {save.crates[kind]}`
				)
			end
		end
		for id in save.workers do
			local sum = 0
			for _, slot in { id .. "1", id .. "2" } do
				if mine[slot] then
					sum += CrateRules.boost(mine[slot].kind, mine[slot].star)
				end
			end
			sum = math.min(sum, CrateRules.petCap())
			if math.abs(PetService.workerBoost(bot.player, id) - sum) > 1e-9 then
				fail(
					"a helper's pay is not the sum of its pets",
					what,
					id,
					PetService.workerBoost(bot.player, id),
					sum
				)
			end
		end
	end
	check("on joining")
	for _ = 1, options.steps do
		local save, before, what = bot:save(), worth(), roll()
		if what < 0.4 then
			local kind = pick(CrateRules.KINDS)
			local held, pets, seen = save.crates[kind], #save.pets, #opened
			local left = bot:attr(CrateRules.LUCK_ATTRIBUTE_PREFIX .. kind)
			bot:up("RequestOpenCrate", kind)
			if #opened > seen then
				count("opened")
				local last, told = save.pets[#save.pets], opened[#opened].pet
				if save.crates[kind] ~= held - 1 or #save.pets ~= pets + 1 then
					fail(
						"one open is not one crate for one pet",
						kind,
						`{held} to {save.crates[kind]} crates`
					)
				end
				if told.id ~= last.id or told.kind ~= last.kind or told.star ~= last.star then
					fail("the pet shown is not the pet given", told.kind, last.kind)
				end
				local listed = false
				for _, chance in CrateRules.odds(kind) do
					listed = listed or (chance.pet == last.kind and chance.percent > 0)
				end
				if not listed then
					fail("a pet that is not on the crate's list of chances", kind, last.kind)
				end
				local rarity = CrateRules.rarityOf(last.kind)
				local rare = rarity == "Epic" or rarity == "Legendary"
				if left == 1 and not rare then
					fail("the sure crate gave less than Epic", kind, rarity)
				end
				local now = bot:attr(CrateRules.LUCK_ATTRIBUTE_PREFIX .. kind)
				if left and now ~= (if rare then CrateRules.LUCK_COUNT else left - 1) then
					fail(
						"the count to the sure crate is wrong",
						kind,
						`{left} to {now} after a {rarity} pet`
					)
				end
			elseif save.crates[kind] ~= held or #save.pets ~= pets then
				fail("an open that was turned down changed the save", kind)
			end
		elseif what < 0.6 and #save.pets > 0 then
			local pet = pick(save.pets)
			local slot = if roll() < 0.2 then nil else pick(CrateRules.slots(save, true))
			local old, out = pet.slot, away()[pet.id]
			bot:up("RequestPlacePet", pet.id, slot)
			if out and pet.slot ~= old then
				fail("a pet out on a trip was placed", slot)
			end
			count("placed")
		elseif what < 0.68 then
			local home, out = {}, away()
			for _, pet in save.pets do
				if not out[pet.id] then
					table.insert(home, pet)
				end
			end
			local moves = {}
			for _, move in Best.plan(home, CrateRules.slots(save, false)) do
				table.insert(moves, { id = move.id, slot = move.slot })
			end
			task.wait(1)
			bot:up("RequestEquipBest", moves)
			if not Best.done(home, CrateRules.slots(save, false)) then
				fail("Equip Best did not place the best pets", `{#moves} moves`)
			end
			count("best")
		elseif what < 0.84 then
			local plan = FuseAll.plan(save.pets, away())
			if plan.fuses > 0 then
				local filled, pets = {}, #save.pets
				for _, pet in save.pets do
					if pet.slot then
						filled[pet.slot] = true
					end
				end
				task.wait(1)
				if roll() < 0.4 then
					bot:up("RequestFuseAll", plan.sig)
					if #save.pets ~= pets - 2 * #plan.steps then
						fail(
							"Fuse all made another number of pets",
							pets,
							#save.pets,
							`{#plan.steps} fuses`
						)
					end
				else
					local three = pick(plan.steps)
					bot:up("RequestFusePets", three[1], three[2], three[3])
				end
				count("fused")
				local spare, out = 0, away()
				for _, pet in save.pets do
					if pet.slot then
						filled[pet.slot] = nil
					elseif not out[pet.id] then
						spare += 1
					end
				end
				if spare > 0 and next(filled) then
					fail("a fuse left a place empty with a spare pet at hand", next(filled))
				end
			end
		else
			bot:near(SpaLayout.spot(ExpansionRules.SPOT, bot.player).Position)
			local coins, spare =
				save.coins, Expeditions.spare(save.pets, Expeditions.clean(save.expeditions), nil)
			local crew = {}
			for _ = 1, math.floor(roll() * 4) + 1 do
				local pet = pick(spare)
				if pet and not table.find(crew, pet.id) then
					table.insert(crew, pet.id)
				end
			end
			bot:up("StartExpedition", pick(Expeditions.LIST).key, crew)
			for place = 1, 2 do
				bot:up("CollectExpedition", place)
			end
			if save.coins < coins then
				fail("a trip cost coins", coins - save.coins)
			end
			count("trips")
		end
		if what >= 0.4 then -- only a crate brings pets
			local now = worth()
			for kind, n in before do
				if now[kind] ~= n then
					fail(
						"pets were lost or made",
						string.format("step %.2f", what),
						kind,
						n,
						now[kind]
					)
				end
			end
		end
		check(string.format("step %.2f", what))
		task.wait(roll() * 1.5)
		if roll() < 0.03 then
			UIShim.setDate(os.time() + 7200) -- trips end
			task.wait(1.5)
		end
	end
	-- (crateOpenAll, issue 4589) Open all: as many pets as crates, the summary adds up, a cap a tap, the counter kept
	bot:save().decorCrates = 7
	local haul = nil
	local pass = bot.onEvent
	bot.onEvent = function(event, x)
		pass(event, x)
		if event == OpenAll.OPENED then
			haul = x[1]
		end
	end
	local function heldNow()
		local total = bot:save().decorCrates or 0
		for _, n in bot:save().crates do
			total += n
		end
		return total
	end
	for tap = 1, 40 do
		local before, pets, coins, singles = heldNow(), #bot:save().pets, bot:save().coins, #opened
		if before == 0 then
			break
		end
		haul = nil
		task.wait(2.5)
		coins = bot:save().coins
		bot:up(OpenAll.REMOTE)
		if haul == nil then
			fail("Open all gave no summary", tap, before)
			break
		end
		local sum = 0
		for _, got in haul.pets do
			sum += got.count
		end
		local due = math.min(before, OpenAll.MAX)
		if haul.opened ~= due or heldNow() ~= before - due or haul.left ~= heldNow() then
			fail(
				"Open all opened another number of crates",
				tap,
				`{before} held, {haul.opened} opened, {heldNow()} left`
			)
		end
		if #bot:save().pets - pets ~= sum then
			fail(
				"Open all's summary is not the pets given",
				tap,
				`{sum}, not {#bot:save().pets - pets}`
			)
		end
		if sum + #haul.decor + haul.coins / shared("DecorCrateRules").REFUND ~= haul.opened then
			fail(
				"Open all gave another number of prizes than crates",
				tap,
				sum,
				#haul.decor,
				haul.coins
			)
		end
		if haul.coins > 0 and bot:save().coins < coins + haul.coins then
			fail("Open all's coins were not paid", tap, haul.coins)
		end
		if #opened ~= singles then
			fail("Open all played a roll too", tap)
		end
		check(`open all {tap}`)
		count("opened all")
		-- a second tap at once opens nothing more
		local left = heldNow()
		bot:up(OpenAll.REMOTE)
		if heldNow() ~= left then
			fail("a double tap on Open all opened twice", tap)
		end
	end
	if heldNow() ~= 0 then
		fail("Open all left crates over", heldNow())
	end
	atLeast("opened all", 2)
	atLeast("opened", options.steps / 5)
	atLeast("fused", 3)
end

-- shop: every build of the game bought in turn, every Decor Crate piece and hours of Market stock. A build must cost
-- its price once and change something the player can see or use; nothing bought may pay back more than it cost.
function plays.shop()
	local TownStallRules, DecorCrateRules = shared("TownStallRules"), shared("DecorCrateRules")
	saved(101, { coins = 50000000 })
	local bot = join("Ann", 101)
	local plot = SpaLayout.plotModel(bot:slot())
	-- what a build may change besides the plot: the player's own numbers
	local function use()
		local out = look(plot)
		for name, value in bot.player:GetAttributes() do
			if not table.find(options.noise, name) then
				out[`attribute {name} {value}`] = 1
			end
		end
		return out
	end
	local function skip(seconds)
		UIShim.setDate(os.time() + seconds)
		task.wait(1.5)
	end
	while true do
		local save, id = bot:save(), nil
		for _, one in BuildRules.offered(isOn) do
			if
				not save.stations[one]
				and not (save.readyBuilds or {})[one]
				and not options.tried[one]
				and BuildRules.canStart(
					{ coins = save.coins, stations = save.stations, builds = {} },
					one,
					isOn,
					1
				)
			then
				id = one
				break
			end
		end
		if id == nil then
			break
		end
		options.tried[id] = true
		local item = BuildRules.item(id, isOn)
		local coins, before = save.coins, use()
		task.wait(1)
		bot:up("RequestBuild", id)
		if coins - save.coins ~= item.price then
			fail(
				"a build did not cost its price",
				id,
				`{coins - save.coins} coins, not {item.price}`
			)
		end
		if not save.stations[id] and BuildRules.allNow(isOn) then
			fail("a build did not stand the moment it was bought", id)
		elseif not save.stations[id] then
			skip(item.seconds + 2)
			bot:up("RequestCollectBuild", id)
		end
		task.wait(2.5)
		if not save.stations[id] then
			fail("a build that was paid for never stood", id)
		end
		count("built")
		local new = changeStill(before, use())
		log(`{id}: {#new} changes, {if #new < 12 then table.concat(new, " ; ") else new[1]}`)
		if #new == 0 and not options.known[id] then
			fail("a build that changes nothing", id, `{item.price} coins`)
		end
	end
	-- Decor Crates, in a spa with every build but their pieces
	bot:leave()
	task.wait(3)
	local bare = everyBuild()
	for _, id in TownStallRules.decorCrateShown(isOn) do
		bare[id] = nil
	end
	saved(
		102,
		{
			coins = 50000000,
			stations = bare,
			expansionUnlocked = true,
			decorCrates = DecorCrateRules.MAX,
		}
	)
	bot = join("Bea", 102)
	plot = SpaLayout.plotModel(bot:slot())
	task.wait(3) -- the spa is drawn whole before the first look, or its last parts count as the first piece showing
	for _ = 1, 40 do
		if DecorCrateRules.clean(bot:save().decorCrates) == 0 then
			break
		end
		local had, before = table.clone(bot:save().stations), look(plot)
		task.wait(1.1)
		bot:up(DecorCrateRules.REMOTE)
		task.wait(2.5)
		for id in bot:save().stations do
			if not had[id] then
				count("decor")
				local new = changeStill(before, look(plot))
				log(`crate {id}: {#new} changes, {new[1]}`)
				if #new == 0 then
					fail("a Decor Crate's piece never showed", id)
				end
			end
		end
	end
	-- (decorAny, issue 4522) and in a new spa: as many crates as there are pieces give every piece, never coins
	bot:leave()
	task.wait(3)
	local pieces = TownStallRules.decorCrateShown(isOn)
	saved(103, { coins = 50000000, stations = {}, decorCrates = #pieces })
	bot = join("Cal", 103)
	for _ = 1, #pieces do
		task.wait(1.1)
		bot:up(DecorCrateRules.REMOTE)
	end
	task.wait(1)
	for _, id in pieces do
		if not bot:save().stations[id] then
			fail("a new spa's Decor Crates left a piece out", id)
		end
	end
	-- the Market with every supply full: a kit's coins back never beat its price
	local at = SpaLayout.townAttachment(TownStallRules.SPOT)
	bot:near(at.WorldPosition)
	for _ = 1, options.restocks do
		local stocked = TownStallRules.stockOn(isOn)
		local window = TownStallRules.windowFor(os.time(), stocked)
		for _, slot in if stocked then TownStallRules.STOCK_SLOTS else TownStallRules.SLOTS do
			local save = bot:save()
			local offer = TownStallRules.offerFor(window, slot, isOn, stocked)
			if offer == nil then
				continue
			end
			if offer.kind == TownStallRules.SUPPLY or slot == "supply" then
				-- sometimes full, sometimes one short, sometimes empty
				local room = pick({ 0, 0, 1, 3, 100 })
				for _, item in SupplyRules.ITEMS do
					save.supplies = save.supplies or {}
					save.supplies[item] = math.max(0, SupplyRules.MAX - room)
				end
			end
			local coins = save.coins
			task.wait(1.1)
			bot:up("BuyStallItem", slot, window)
			if save.coins > coins then
				fail(
					"the Market paid more back than the price",
					TownStallRules.say(offer),
					`+{save.coins - coins} coins`
				)
			elseif save.coins < coins - offer.price then
				fail(
					"the Market took more than the price",
					TownStallRules.say(offer),
					coins - save.coins,
					offer.price
				)
			end
			if save.coins ~= coins then
				count("market")
				if offer.kind == TownStallRules.SUPPLY then
					count("kits")
				end
			end
		end
		skip(TownStallRules.nextAtFor(window, stocked) - os.time() + 1)
	end
	atLeast("built", 20)
	atLeast("decor", 3)
	atLeast("kits", 3)
end

-- builds: (switch buildInstant, issue 4733) bought is built. A save with one build running and one waiting for its tap
-- gets both at the join, once and for nothing more, with one line and no scenes; builds bought in a row are all built and
-- paid once each, with one finish scene each; and no builder, toolbox or building site stands in the spa at any time.
function plays.builds()
	if not BuildRules.allNow(isOn) then
		return
	end
	local ends = os.time() + 3600
	saved(701, {
		coins = 500000,
		expansionUnlocked = true,
		stations = { SecondTub = true, SpaTier2 = true }, -- the second Spa Level opens several builds at once
		builds = { station = { item = "Counter1", endsAt = ends } },
		readyBuilds = { WaitSeats1 = os.time() - 60 },
	})
	local scenes, lines = {}, {}
	local function listen(bot)
		scenes, lines = {}, {}
		bot.onEvent = function(event, x)
			if event == "BuildFinished" then
				table.insert(scenes, x[1])
			elseif event == "Notice" and string.find(tostring(x[1]) .. tostring(x[2]), "ready!", 1, true) then
				table.insert(lines, tostring(x[1]))
			end
		end
	end
	-- a builder, his toolbox or a piece of the back door's building site in the plot
	local function site(bot)
		for _, d in SpaLayout.plotModel(bot:slot()):GetDescendants() do
			if
				d.Name == "Builder"
				or d.Name == "Toolbox"
				or string.find(d.Name, "BackDoorLocked_Decor", 1, true)
				or string.find(d.Name, "BackDoorBuilding", 1, true)
			then
				return d:GetFullName()
			end
		end
		return nil
	end
	local function clear(bot, when)
		local found = site(bot)
		if found then
			fail("a builder or a building site stands", when, found)
		end
	end
	-- the join's own events come before join() returns, so the listener is set from the first one on
	local was = Bot.got
	function Bot:got(event, ...)
		if self.onEvent == nil then
			listen(self)
		end
		return was(self, event, ...)
	end
	local bot = join("Ann", 701)
	task.wait(3)
	local save = bot:save()
	for _, id in { "Counter1", "WaitSeats1" } do
		if save.stations[id] then
			count("finished at the join")
		else
			fail("a build from before the switch was not finished at the join", id)
		end
	end
	if next(save.builds) ~= nil or save.readyBuilds ~= nil then
		fail("a build still runs or waits after the join", next(save.builds), save.readyBuilds)
	end
	if save.coins ~= 500000 then
		fail("a build paid before the switch cost or paid coins at the join", save.coins - 500000)
	end
	if #scenes > 0 then
		fail("a build from before the switch played a scene at the join", table.concat(scenes, " "))
	end
	if #lines ~= 1 then
		fail("the join did not say once that the builds are ready", #lines)
	end
	clear(bot, "after the join")
	bot:leave()
	task.wait(3)
	bot = join("Ann", 701)
	task.wait(3)
	save = bot:save()
	if #scenes + #lines > 0 or save.coins ~= 500000 then
		fail("the second join finished the builds again", #scenes, #lines, save.coins)
	end
	-- three builds as fast as a player can tap, each tapped twice
	local ids = {}
	for _, id in BuildRules.offered(isOn) do
		if #ids < 3 and BuildRules.canStart({ coins = save.coins, stations = save.stations, builds = {} }, id, isOn, 1) then
			table.insert(ids, id)
		end
	end
	local cost, coins = 0, save.coins
	listen(bot)
	for _, id in ids do
		cost += BuildRules.item(id, isOn).price
		Server.send(bot.player, "RequestBuild", id)
		task.wait(0.05)
		clear(bot, `as {id} is bought`)
	end
	task.wait(1.2)
	for _, id in ids do
		bot:up("RequestBuild", id)
		task.wait(0.5)
		if not save.stations[id] then
			fail("a build bought right after another did not stand", id)
		else
			count("bought in a row")
		end
	end
	if coins - save.coins ~= cost then
		fail("three builds in a row did not cost their prices once", coins - save.coins, cost)
	end
	if table.concat(scenes, " ") ~= table.concat(ids, " ") then
		fail("the finish scenes asked for are not the builds bought", table.concat(scenes, " "))
	end
	-- too few coins: refused, nothing taken
	save.coins = 1
	listen(bot)
	bot:up("RequestBuild", "FishTank")
	if save.stations.FishTank or save.coins ~= 1 or #scenes > 0 then
		fail("a build was bought without the coins", save.coins)
	end
	clear(bot, "at the end")
	atLeast("finished at the join", 2)
	atLeast("bought in a row", 3)
end

-- town: several players come, play anything and leave at any moment, some with their spa closed to visitors. No two on
-- one plot, every plot as it was once its owner has left, nobody left standing in a closed spa, what each player
-- left with is what they come back to, and each leave says where the player stood (leave_where, issue 4763).
function plays.town()
	local TownStallRules, PatternLookRules = shared("TownStallRules"), shared("PatternLookRules")
	task.wait(5)
	local empty = {}
	do -- one player first: some things are made once, with the first owner
		saved(900, { stations = everyBuild() })
		local first = join("First", 900)
		task.wait(4)
		first:leave()
		task.wait(12)
	end
	local SLOTS = options.players + 1
	for slot = 1, SLOTS do
		empty[slot] = look(SpaLayout.plotModel(slot))
	end
	local bots, stop = {}, false
	local acts = {
		function(bot)
			bot:up("RequestBuild", pick(BuildRules.IDS))
		end,
		function(bot)
			for id in bot:save().readyBuilds or {} do
				bot:up("RequestCollectBuild", id)
			end
		end,
		function(bot)
			bot:up("RequestHireWorker", pick(WorkerRules.IDS))
		end,
		function(bot)
			bot:up("RequestOpenCrate", pick(CrateRules.KINDS))
		end,
		function(bot)
			bot:up("OpenAllCrates")
		end,
		function(bot)
			bot:up("RequestPatternLook", pick(PatternLookRules.IDS))
		end,
		function(bot)
			bot:up("TownTravel", pick({ "Home", "Spa1", "Spa2", "Spa3", "Stall", "EventBooth" }))
		end,
		function(bot)
			bot:up("RequestPlayGift")
			bot:up("RequestCheckin")
			bot:up("RequestGuideClaim")
		end,
		function(bot)
			bot:up("RequestBuySupply", pick(SupplyRules.ITEMS))
			bot:up("RequestReadySupply", pick(SupplyRules.ITEMS), true)
		end,
		function(bot)
			bot:up("RequestGiveUp", bot.cat and bot.cat.id)
			bot:up("RequestCatBack")
		end,
		function(bot)
			local other = pick(bots)
			if other and other ~= bot and not other.gone and other:slot() then
				bot:near(SpaLayout.tubSpot(other.player).Position)
				bot:up("RequestFriendWash")
			end
		end,
		function(bot) -- a cat into the arms or the tub, and left there
			if bot:carry() == "door" then
				bot:nearCounter(1)
				bot:up("RequestTakeCat", 1)
			elseif bot:carry() == "arms" then
				bot:nearTub()
				bot:up("RequestPlaceCat")
			else
				bot:up("RequestCat")
			end
		end,
	}
	local function live(n)
		local id = 100 + n
		local stations = {}
		for one in everyBuild() do
			if roll() < 0.6 then
				stations[one] = true
			end
		end
		saved(id, { stations = stations, coins = 500000, crates = { [CrateRules.KINDS[1]] = 5 } })
		local coins = nil
		while not stop do
			local bot = join("P" .. n, id)
			table.insert(bots, bot)
			count("joined")
			if coins and bot:save() and bot:save().coins < coins then
				fail("coins gone since the last visit", bot.name, coins, bot:save().coins)
			end
			local ends = os.clock() + pick({ 2, 15, 40, 80 }) + roll() * 10
			while os.clock() < ends and not stop do
				if bot:save() then
					pick(acts)(bot)
					count("acts")
				end
				task.wait(roll())
			end
			coins = bot:save() and bot:save().coins
			table.remove(bots, table.find(bots, bot))
			bot:leave(roll() < 0.5)
			task.wait(pick({ 1, 3, 8 }))
		end
	end
	for n = 1, options.players do
		task.spawn(live, n)
		task.wait(roll() * 4)
	end
	local ends = os.clock() + options.minutes * 60
	while os.clock() < ends do
		task.wait(1)
		if math.floor(os.clock()) % 30 == 0 then
			log(
				`{math.floor(ends - os.clock())} s of the game to go, {counts.joined} joined, {counts.acts} acts`
			)
		end
		local owner = {}
		for _, bot in bots do
			local slot = bot:slot()
			if slot and owner[slot] then
				fail("two players on one plot", slot, owner[slot], bot.name)
			end
			if slot then
				owner[slot] = bot.name
			end
		end
	end
	stop = true
	task.wait(30)
	for slot = 1, SLOTS do
		local left = change(empty[slot], look(SpaLayout.plotModel(slot)))
		if #left > 0 then
			fail(
				"a plot is not as it was before its owner came",
				`plot {slot}`,
				`{#left} differences`,
				left[1],
				left[2]
			)
		end
	end

	-- a closed spa: a stranger put at every place in it must be out on the pavement a moment later
	saved(301, { stations = everyBuild(), expansionUnlocked = true, visiting = false })
	local owner = join("Owner", 301)
	saved(302, {})
	local visitor = join("Visitor", 302)
	local plot = SpaLayout.plotModel(owner:slot())
	local root = visitor.player.Character.HumanoidRootPart
	for _, spot in
		{
			"SpotTub",
			"SpotQueue1",
			"SpotBuilder",
			"SpotHotelDesk",
			"SpotWorkerJo",
			"SpotWorkerLou",
			"SpotWaitSeats1",
		}
	do
		local ok, at = pcall(function()
			return SpaLayout.spot(spot, owner.player).Position
		end)
		local there = plot:FindFirstChild(spot, true)
		if ok and there then
			visitor:near(at)
			task.wait(1)
			count("kept out")
			if (root.Position - at).Magnitude < 5 then
				fail("a stranger stays in a spa closed to visitors", spot)
			end
		end
	end

	-- (visitSpas, issue 4692) an open spa: a stranger may stand anywhere in it, nothing they ask for there changes the
	-- owner's spa, and they are out on the pavement a moment after the owner leaves the game
	saved(303, { stations = everyBuild(), expansionUnlocked = true, crates = { [CrateRules.KINDS[1]] = 3 } })
	local host = join("Host", 303)
	saved(304, {})
	local guest = join("Guest", 304)
	local body = guest.player.Character.HumanoidRootPart
	local home = SpaLayout.slotFrame(host:slot())
	local hotel = SpaLayout.station(shared("HotelRules").AREA_NAME, host.player)
	local places = {
		tub = SpaLayout.tubSpot(host.player).Position,
		counter = SpaLayout.spot("SpotCounter1", host.player).Position,
		hotel = if hotel then hotel:GetBoundingBox().Position else nil,
	}
	local function plain(value)
		if type(value) ~= "table" then
			return tostring(value)
		end
		local out = {}
		for key, one in value do
			table.insert(out, `{key}={plain(one)}`)
		end
		table.sort(out)
		return "{" .. table.concat(out, " ") .. "}"
	end
	local function waiting()
		return #services.SpaService.lineForWorkers(host.player)
	end
	local function kept()
		local save = host:save()
		local out = { `carry={host:carry()}` }
		for _, key in { "stations", "crates", "pets", "tools", "workers", "expansionUnlocked", "visiting" } do
			table.insert(out, `{key}={plain(save[key])}`)
		end
		return table.concat(out, " ")
	end
	host:up("RequestCat") -- both have a cat at their own door, so a take is refused for where the guest stands
	guest:up("RequestCat")
	for _ = 1, 90 do -- cats on the counter, or there is nothing to take
		if waiting() >= 2 then
			break
		end
		task.wait(1)
	end
	if waiting() < 2 then
		fail("the check did too little", "no cats waited in the open spa", waiting())
	end
	for name, at in places do
		guest:near(at)
		task.wait(1)
		count("looked around")
		if (body.Position - at).Magnitude > 5 then
			fail("a visitor is put out of an open spa", name)
		end
		local coins, before, line = host:save().coins, kept(), waiting()
		guest:up("RequestTakeCat", 1)
		guest:up("RequestPlaceCat")
		guest:up("RequestCatBack")
		guest:up("RequestOpenCrate", CrateRules.KINDS[1])
		guest:up("RequestHireWorker", WorkerRules.IDS[1])
		guest:up("RequestBuild", BuildRules.offered(isOn)[1])
		guest:up("RequestVisiting", false)
		guest:up("RequestFriendWash")
		if kept() ~= before or host:save().coins < coins or waiting() < line then
			fail("a visitor changed the owner's spa", name, before, kept(), line, waiting())
		end
		if guest:carry() ~= "door" then
			fail("a visitor took a cat in another player's spa", name, guest:carry())
		end
	end
	for name, at in places do
		if host.gone then -- the next owner of a plot, the same stranger in another place
			host = join("Host", 303)
			if SpaLayout.slotFrame(host:slot()) ~= home then
				fail("the owner came back to another plot", name)
				break
			end
		end
		guest:near(at)
		task.wait(1)
		host:leave(false)
		task.wait(1)
		count("put out")
		local there = home:PointToObjectSpace(body.Position)
		if shared("VisitRules").inside(there, true, true) then
			fail("a visitor is left in a spa whose owner went", name, tostring(there))
		end
	end
	guest:leave(false)
	task.wait(5)

	-- (leaveWhere, issue 4763) one leave_where a leave, with the place the player stood at and how long they were far
	local LeaveWhereRules = shared("LeaveWhereRules")
	if isOn(LeaveWhereRules.FLAG) then
		local function leaves(player)
			local found = {}
			for _, entry in Server.telemetry do
				if entry.name == LeaveWhereRules.EVENT and entry.player == player then
					table.insert(found, entry)
				end
			end
			return found
		end
		local fountain = SpaLayout.RING_CENTRE
		local function hall(bot)
			local hotel = SpaLayout.station(shared("HotelRules").AREA_NAME, bot.player)
			return if hotel then hotel:GetBoundingBox().Position else nil
		end
		local walks = {
			{ "own_spa", "home", 3, function(bot) return SpaLayout.tubSpot(bot.player).Position end },
			{ "hotel", "home", 3, hall },
			{ "town", "far_under_1m", 5, function() return fountain end },
			{ "town", "far_over_1m", 70, function() return fountain end },
			{ "other_spa", "far_under_1m", 5, function() return SpaLayout.slotFrame(owner:slot()).Position end },
		}
		for n, walk in walks do
			local place, howFar, stay, at = table.unpack(walk)
			saved(310 + n, { stations = everyBuild(), expansionUnlocked = true })
			local bot = join("Leaver" .. n, 310 + n)
			local spot = at(bot)
			if spot == nil then
				fail("no place to leave from", place)
				continue
			end
			for _ = 1, stay do -- again each second: a closed spa puts a stranger out
				bot:near(spot)
				task.wait(1)
			end
			bot:leave(n % 2 == 0)
			task.wait(5)
			local sent = leaves(bot.player)
			local one = sent[1]
			local fields = one and one.fields or {}
			count("leaves")
			if #sent ~= 1 or fields.CustomField01 ~= place or fields.CustomField02 ~= howFar then
				fail(
					"a leave says the wrong place",
					`{#sent} events`,
					`{fields.CustomField01} {fields.CustomField02} {fields.CustomField03}`,
					`wanted {place} {howFar}`
				)
			elseif (howFar == "home") ~= (one.value == 0) then
				fail("a leave counts the wrong seconds away", place, one.value)
			end
		end
		atLeast("leaves", 5)
	end
	atLeast("joined", options.players * 2)
	atLeast("acts", options.minutes * 60)
	atLeast("kept out", 3)
	for _, kick in Server.kicks do
		if not string.find(kick.why or "", "town is full", 1, true) then
			fail("a player was sent off", kick.why)
		end
	end
end

------------------------------------------------------------------------------------------------------------------

-- (issue 4507) The group tile: what a join pays, once, also when Roblox is slow to show the join; and its X.
function plays.group()
	local GroupAskRules = shared("GroupAskRules")
	local FreeRewardRules = shared("FreeRewardRules")
	local GroupCratesRules, LiveFlags = shared("GroupCratesRules"), shared("LiveFlags")
	local boost = GroupAskRules.boostSeconds(LiveFlags.isOn) -- (issue 4748) 10 minutes with groupGift on, else 15
	local each = GroupCratesRules.count(LiveFlags.isOn) -- (issue 4511) three gift crates with groupCrates on
	local function due(bot)
		task.wait(1.5)
		return bot:attr(GroupAskRules.ATTRIBUTE) == true
	end
	local function crates(bot)
		return bot:save().crates[CrateRules.GIFT_KIND] or 0
	end
	local function lucky(bot)
		return bot:save().checkin.lucky or 0
	end
	local function verify(bot, said)
		bot:up("VerifyGroup", said)
		task.wait(1)
	end
	local function expect(ok, what, ...)
		count("checks")
		if not ok then
			fail(what, ...)
		end
	end
	-- `bot` was just paid for joining: its crates, the coins and the whole boost, and the tile goes
	local function paid(bot, coins, what)
		local left = lucky(bot)
		expect(crates(bot) == each, `{what}: {each} gift crates`, crates(bot))
		expect(
			bot:save().coins == coins + FreeRewardRules.LIKE_COINS,
			`{what}: the coins`,
			coins,
			bot:save().coins
		)
		expect(
			left > boost - 45 and left <= boost,
			`{what}: {boost // 60} minutes of 2x coins`,
			left
		)
		expect(not due(bot), `{what}: the tile went`)
	end
	local function start(name, id, changes)
		saved(id, changes)
		return join(name, id)
	end

	local bot = start("Joiner", 401, {})
	expect(due(bot), "the tile is due for a player with no group gift")
	task.wait(16) -- StarterService looks every 15 s
	expect(
		bot:save().asks.starterShown ~= true,
		"the Starter Pack is not counted as seen under the tile"
	)
	local coins = bot:save().coins
	verify(bot, "joined") -- not a member: the device's word alone pays nothing
	expect(
		crates(bot) == 0 and bot:save().coins == coins and lucky(bot) == 0,
		"the prompt's word alone pays nothing"
	)
	expect(not due(bot), "the tile waits while the gift is on its way")
	task.wait(40)
	expect(crates(bot) == 0, "nothing is paid before Roblox says so")
	Server.members[bot.player] = true -- Roblox's answer comes 40 s late
	task.wait(40)
	paid(bot, coins, "a late answer")
	task.wait(11)
	verify(bot, true)
	verify(bot, "joined")
	bot:up("RequestGiftClaim")
	task.wait(3)
	expect(crates(bot) == each, "a second claim pays no crate", crates(bot))
	expect(lucky(bot) <= boost, "a second claim adds no time", lucky(bot))
	bot:leave()
	task.wait(5)
	bot = join("Joiner", 401)
	verify(bot, "joined")
	expect(
		crates(bot) == each and not due(bot),
		"leaving and coming back pays nothing again",
		crates(bot)
	)
	bot:leave()

	bot = start("Quick", 402, {})
	coins = bot:save().coins
	Server.members[bot.player] = true
	verify(bot, "joined")
	paid(bot, coins, "an answer at once")
	bot:leave()

	bot = start("Promised", 403, {})
	coins = bot:save().coins
	verify(bot, "joined")
	bot:leave() -- gone before Roblox's answer
	task.wait(5)
	local player = Server.join("Promised", 403, true)
	bot = setmetatable({ name = "Promised", seq = 0, notices = {}, player = player }, Bot)
	task.wait(10)
	paid(bot, coins, "a promise kept at the next join")
	bot:leave()

	bot = start("Never", 404, { asks = { [GroupAskRules.WAIT_KEY] = true } })
	expect(due(bot), "a promise Roblox never confirmed brings the tile back")
	bot:up(GroupAskRules.REMOTE, "nonsense")
	expect(due(bot), "a wrong report changes nothing")
	bot:up(GroupAskRules.REMOTE, "no")
	expect(not due(bot), "the X takes the tile away")
	task.wait(16)
	expect(bot:save().asks.starterShown == true, "the Starter Pack is counted once it has the spot")
	bot:leave()
	task.wait(5)
	bot = join("Never", 404)
	expect(not due(bot), "the X is remembered")
	Server.members[bot.player] = true
	coins = bot:save().coins
	verify(bot, true) -- from the Rewards window, after a no
	paid(bot, coins, "a join from Rewards after a no")

	-- (issue 4511) a save that took the one crate before gets the rest once, and is never paid the join again
	bot = start("Before", 406, { giftClaimed = true, crates = { [CrateRules.GIFT_KIND] = 1 } })
	task.wait(2)
	expect(crates(bot) == each, "an earlier join is topped up", crates(bot))
	bot:leave()
	task.wait(5)
	bot = join("Before", 406)
	task.wait(2)
	expect(crates(bot) == each, "the top up comes once", crates(bot))
	bot:leave()

	-- (issue 4748) someone already in the group, their gift not taken yet: with groupGift on nobody asks them to join
	saved(407, {})
	player = Server.join("Member", 407, true)
	bot = setmetatable({ name = "Member", seq = 0, notices = {}, player = player }, Bot)
	task.wait(3)
	expect(due(bot) == not GroupAskRules.gifts(LiveFlags.isOn), "a member is not asked to join")
	coins = bot:save().coins
	verify(bot, "joined") -- and the gift is still theirs, from Rewards
	paid(bot, coins, "a member's gift")
	bot:leave()

	bot = join("New", 405) -- no save yet
	expect(
		not due(bot),
		"a new player sees no tile in the first minutes",
		bot:attr("GuideAt"),
		bot:save().playSeconds
	)
	atLeast("checks", 32)
end

-- funnel (issue 4601): a brand new player from the box to the first shampoo wash, and what onboarding_v4 sent for it. The
-- player washes a second cat before hiring: helper_hired must wait for the hire, then the wash's steps go out with it.
function plays.funnel()
	local Rules = shared("OnboardingV4Rules")
	Server.telemetry = {}
	local function sent()
		local steps, old = {}, 0
		for _, entry in Server.telemetry do
			local funnel, step = string.match(entry.name, "^(onboarding_v%d):(%d+)$")
			if funnel == "onboarding_v4" then
				table.insert(steps, tonumber(step))
			elseif funnel then
				old += 1
			end
		end
		return steps, old
	end
	local function expectAt(name, when)
		task.wait(1.3)
		local steps, old = sent()
		count("looks")
		for index, step in steps do
			if index ~= step then
				fail("a step came twice or out of order", when, step)
			end
		end
		local at = Rules.name(#steps) or "none"
		if at ~= name then
			fail("the funnel stands somewhere else", when, `at {at}, not {name}`)
		end
		if old > 0 then
			fail("onboarding_v3 sent too", when, old)
		end
	end

	local bot = join("Fay", 501) -- no save yet
	local function report(...)
		bot:up("ReportStep", ...)
		task.wait(0.5)
	end
	local function wash()
		task.wait(3)
		bot:report("ReportScrubbed")
		task.wait(1)
		report("wash_v2", "foamed")
		report("wash_v2", "rinsed")
		task.wait(4)
		for _ = 1, bot.cat.strokes + 4 do
			if bot.stage and bot.stage.name == "fluffed" and bot.stage.id == bot.cat.id then
				break
			end
			bot:report("ReportBrushStroke")
			task.wait(0.4)
		end
		task.wait(1)
		bot:report("RequestPickBow", pick(SpaRules.BOWS))
		bot.paid = nil
		for _ = 1, 25 do
			task.wait(1)
			bot:report("RequestPhoto")
			if bot.paid then
				return
			end
		end
		fail("a finished wash never paid", bot.stage and bot.stage.name)
	end
	local function take()
		bot.cat = nil
		for _ = 1, 60 do
			if bot:carry() == "arms" then
				break
			end
			bot:up("RequestCat")
			bot:nearCounter(1)
			bot:up("RequestTakeCat", 1)
			task.wait(1)
		end
	end
	local function place()
		for _ = 1, 20 do
			if bot.cat then
				return
			end
			bot:nearTub()
			bot:up("RequestPlaceCat")
			task.wait(1)
		end
		fail("no cat went into the tub")
	end

	report("loaded", "phone")
	report("box_landed")
	expectAt("box_landed", "the box is down")
	bot:up("RequestOpenBox")
	for _ = 1, 20 do
		if bot.cat then
			break
		end
		bot:nearTub()
		bot:up("RequestPlaceKitten")
		task.wait(1)
	end
	wash()
	report("wash_v2", "recap_closed")
	take()
	place()
	expectAt("cat_in_tub", "the first customer's cat is in the tub")
	wash()
	expectAt("first_coins", "the first wash is paid")
	report("wash_v2", "recap_closed")
	task.wait(3)
	task.spawn(
		function() -- as MainQuestPayController does (mainQuestPays): each quest is paid as soon as it is done
			while not bot.gone do
				bot:up("RequestGuideClaim")
				task.wait(0.5)
			end
		end
	)
	expectAt("first_quest_paid", "the first recap is closed")

	take()
	place()
	wash()
	report("wash_v2", "recap_closed")
	expectAt("first_quest_paid", "a second cat washed, nobody hired")
	report("path_window", "nonsense")
	report("path_window", "Helpers")
	expectAt("helpers_opened", "the Helpers window opened")
	bot:save().coins = 0
	bot:up("RequestHireWorker", "Jo")
	expectAt("hire_tapped", "Hire tapped with too few coins")
	bot:save().coins = 5000
	task.wait(1)
	bot:up("RequestHireWorker", "Jo")
	expectAt("cat2_recap_closed", "Jo hired, the second cat done before")
	report("path_window", "PlayGifts")
	expectAt("play_gifts_opened", "the gifts opened")
	bot:leave()
	task.wait(3)
	local left = false
	for _, entry in Server.telemetry do
		left = left or entry.name == "quit_point" and entry.value == 40
	end
	if not left then
		fail("quit_point does not name the last step")
	end
	atLeast("looks", 9)
end

-- shampoo (issue 4700): the quest "Buy Bubble Shampoo" on the real server. The first pack costs 10 coins (or all a
-- poorer player has), once a save: never again for a fast second tap, a rejoin, a save past the quest or one that
-- bought before. Use is still there to press after a rejoin.
function plays.shampoo()
	local GuideRules = shared("GuideRules")
	local FULL = SupplyRules.info(SupplyRules.SHAMPOO, isOn(SupplyRules.SHOP_FLAG)).price
	local BASE = GuideRules.VARIETY_BASE
	local place = {}
	for at = BASE + 1, BASE + #GuideRules.VARIETY do
		place[GuideRules.stepNow(at, isOn).id] = at
	end
	local bots = 0
	local function new(id, coins, more)
		bots += 1
		local changes = { guide = { at = place[id], count = 0 }, coins = coins }
		for key, value in more or {} do
			changes[key] = value
		end
		saved(800 + bots, changes)
		return join("Sham" .. bots, 800 + bots)
	end
	local function held(bot)
		return SupplyRules.count(bot:save().supplies, SupplyRules.SHAMPOO)
	end
	-- what one press on Buy takes, and the uses it gives
	local function press(bot)
		local save = bot:save()
		local coins, packs = save.coins, held(bot)
		Server.send(bot.player, "RequestBuySupply", SupplyRules.SHAMPOO)
		task.wait(0.1) -- before the quest's own pay (GoalAutoRules.beat)
		count("presses")
		return coins - save.coins, held(bot) - packs
	end
	local function expect(what, got, want)
		if got ~= want then
			fail("the first shampoo", what, `{got}, not {want}`)
		end
		count("looks")
	end

	-- plenty of coins, few and none: the pack is bought, then Use is the quest
	for _, coins in { 5000, 85, 10, 4, 0 } do
		local bot = new("shampooBuy", coins)
		expect("shown as the first", bot:attr(SupplyRules.FIRST_ATTRIBUTE), true)
		expect("coins before the buy", bot:save().coins, coins)
		local took, got = press(bot)
		expect(`price with {coins} coins`, took, math.min(10, coins))
		expect("uses in the pack", got, 10)
		expect("shown after the buy", bot:attr(SupplyRules.FIRST_ATTRIBUTE), nil)
		-- a second tap of the same finger buys nothing
		local again, more = press(bot)
		expect("the fast second tap", again + more, 0)
		task.wait(2)
		expect("the quest after the buy", bot:attr("GuideAt"), place.shampoo1)
		-- a rejoin between the buy and Use
		local id = bot.player.UserId
		bot:leave()
		task.wait(5)
		bot = join("Again" .. bots, id)
		expect("the quest after a rejoin", bot:attr("GuideAt"), place.shampoo1)
		expect("the pack after a rejoin", held(bot), 10)
		bot:save().coins = 5000
		task.wait(2)
		expect("the second pack", (press(bot)), FULL)
		Server.send(bot.player, "RequestReadySupply", SupplyRules.SHAMPOO, true)
		task.wait(0.1)
		expect("Use", bot:attr(SupplyRules.READY_ATTRIBUTE), SupplyRules.SHAMPOO)
		bot:leave()
	end
	-- an old save past the quest bought its first pack at the full price
	local old = new("shampoo1", 5000, { supplies = { [SupplyRules.SHAMPOO] = 3 } })
	expect("an old save's price tag", old:attr(SupplyRules.FIRST_ATTRIBUTE), nil)
	expect("an old save's pack", (press(old)), FULL)
	old:leave()
	-- bought before the quest came up: the quest is paid by itself, with no gift of coins and no second cheap pack
	local early = new("hireJo", 90)
	expect("bought early", (press(early)), 10)
	task.wait(2)
	early:save().guide = { at = place.shampooBuy, count = 0 }
	local coins = early:save().coins
	task.wait(1.5)
	expect("the quest of an early buyer", early:attr("GuideAt"), place.shampoo1)
	expect("an early buyer's pay", early:save().coins - coins, GuideRules.BUY_STEP.coins)
	early:save().coins = 5000
	expect("an early buyer's second pack", (press(early)), FULL)
	atLeast("looks", 60)
end

-- quests (issue 4722): Main Quests finished in every way there is, with no device asking for the pay. Each must be paid
-- within half a second of being done, once, and several done before their turn one after another.
function plays.quests()
	local GuideRules = shared("GuideRules")
	local BASE = GuideRules.VARIETY_BASE
	local bots = 0
	local function at(id) -- a player whose current quest is `id`
		for place = BASE + 1, BASE + #GuideRules.VARIETY do
			local step = GuideRules.stepNow(place, isOn)
			if step and step.id == id then
				bots += 1
				saved(700 + bots, { guide = { at = place, count = 0 } })
				return join("Quin" .. bots, 700 + bots), place, step
			end
		end
		return fail("no such quest", id)
	end
	-- seconds until the quest at `place` is paid, 5 at most
	local function paidIn(bot, place)
		local began = os.clock()
		while bot:attr("GuideAt") == place and os.clock() - began < 5 do
			task.wait(0.02)
		end
		return os.clock() - began
	end
	local function finish(id, how)
		local bot, place, step = at(id)
		if bot == nil then
			return
		end
		task.wait(1 + roll())
		if bot:attr("GuideAt") ~= place then
			return fail("the quest was not waiting", id, bot:attr("GuideAt"), place)
		end
		local coins = 0
		local paid = services.GuideService.paid:Connect(function(player)
			coins += if player == bot.player then 1 else 0
		end)
		how(bot, step)
		local took = paidIn(bot, place)
		if took > 0.5 then
			fail("a finished quest is paid late", id, string.format("%.2f s", took))
		end
		task.wait(1)
		if took < 5 and coins ~= 1 then
			fail("a finished quest is not paid once", id, coins)
		end
		paid:Disconnect()
		count("quests")
		bot:leave()
	end
	finish("hireJo", function(bot)
		Server.send(bot.player, "RequestHireWorker", "Jo")
		task.wait(0.05)
	end)
	finish(GuideRules.stepNow(BASE + 1, isOn).id, function(bot, step) -- a count: helpers' and the player's own washes both come this way
		bot:save().guide.count = step.goal - 1
		services.SpaService.washed:Fire(bot.player, {})
	end)
	-- three done before their turn: paid one after another, none twice
	local bot, first = at("sponge2")
	if bot then
		local save, due, ids = bot:save(), 0, {}
		for place = first, first + 2 do
			local step = GuideRules.stepNow(place, isOn)
			due += step.coins
			table.insert(ids, step.id)
			if step.build then
				save.stations[step.build] = true
			end
		end
		if table.concat(ids, ",") ~= "sponge2,secondTub,checkin" then
			fail("the quests moved: pick three others for this check", table.concat(ids, ","))
		end
		save.checkin = save.checkin or {}
		save.checkin.lastDay = 1
		local paid = 0
		local hook = services.GuideService.paid:Connect(function(player)
			paid += if player == bot.player then 1 else 0
		end)
		local before = save.coins
		save.tools.BubbleSoap = true
		task.wait(1.2)
		hook:Disconnect()
		count("quests")
		if paid ~= 3 or bot:attr("GuideAt") ~= first + 3 or save.coins - before < due then
			fail("a finished quest is paid late", "three at once", paid, save.coins - before, due)
		end
	end
	atLeast("quests", 3)
end

-- wait (issue 4633): the player stands idle until a waiting cat's heart bar is almost empty, then takes another cat and
-- keeps washing it. The almost empty one must leave within a few seconds, and the wash must hold the others' bars.
function plays.wait()
	local HeartRules, SpecialRules = shared("HeartRules"), shared("SpecialRules")
	saved(
		601,
		{
			stations = everyBuild(),
			expansionUnlocked = true,
			asks = { [SpecialRules.FIRST_DONE] = true },
		}
	)
	local bot = join("Wes", 601)
	local hearts, line, gone = {}, {}, {}
	bot.onEvent = function(event, x)
		if event == "CustomerQueue" then
			line, hearts = x[1], x[4] or {}
		elseif event == "CustomerLeft" then
			table.insert(gone, x[2])
		end
	end
	local function left(place)
		local h = hearts[place]
		return if h == nil then nil else h[5] or HeartRules.left(h[1], h[2], WS:GetServerTimeNow())
	end
	bot:up("RequestCat")
	for _ = 1, 4 do
		local low = nil
		for _ = 1, 4000 do -- idle until a bar behind the door's cat has 1 to 3% left
			for place = 2, #line do
				local share = left(place)
				if share and share > 0.01 and share < 0.03 then
					low = place
				end
			end
			if low and #line >= 3 and bot:carry() == "door" then
				break
			end
			low = nil
			task.wait(0.1)
		end
		if low == nil then
			fail("no bar ever ran low", `{#line} in line, carry {bot:carry()}`)
			return
		end
		local kind, before = line[low], #gone
		bot:nearCounter(1)
		bot:up("RequestTakeCat", 1)
		bot:nearTub()
		bot:up("RequestPlaceCat")
		task.wait(1)
		local held = 0 -- the bars the wash holds
		for place, h in hearts do
			if (left(place) or 0) > 0.1 and h[5] ~= nil then
				held += 1
			end
		end
		for _ = 1, 10 do
			if bot.cat then
				bot:up("ReportWashBusy", bot.cat.id)
			end
			task.wait(1)
		end
		if table.find(gone, kind, before + 1) == nil then
			fail("a cat stays at an empty heart bar", kind, "10 s into the wash")
		end
		if #gone > before + 1 then
			fail("the wash did not hold the other bars", `{#gone - before} left`)
		end
		count("low bars")
		count(if held > 0 then "washes with others held" else "washes with nobody else")
		if bot.cat then
			bot:up("RequestGiveUp", bot.cat.id)
			bot.cat = nil
		end
		task.wait(3)
		bot:up("RequestCat")
	end
	atLeast("low bars", 4)
	atLeast("washes with others held", 1)
end

-- first (issue 4576): a brand new player on every plot opens the box and washes Suds as fast as the server allows.
-- The first customer must stand at the counter, their cat ready to take, by the time his photo can pay.
function plays.first()
	local function new(index)
		local bot = join("New" .. index, 500 + index)
		bot:up("RequestCat")
		task.wait(1)
		bot:up("RequestOpenBox")
		bot:nearTub()
		bot:up("RequestPlaceKitten")
		local from = os.clock()
		if bot.cat == nil or bot.cat.kind ~= SudsRules.NAME then
			fail("Suds is not in the tub", bot.name)
			return
		end
		while os.clock() - from < 60 do
			if
				#services.FigureService.seatedPlaces(bot.player) > 0
				and services.FigureService.standing(bot.player, 1)
				and services.FigureService.counterSettled(bot.player, 1, true)
			then
				break
			end
			task.wait(0.1)
		end
		local seconds = os.clock() - from
		log(
			string.format(
				"plot %d: the first customer is ready %.1f seconds after Suds is in the tub",
				bot:slot(),
				seconds
			)
		)
		count("first customers")
		if seconds > SpaRules.MIN_VISIT_SECONDS then
			fail(
				"the first customer comes too late",
				string.format("plot %d, %.1f seconds", bot:slot(), seconds)
			)
		end
		task.wait(math.max(SpaRules.MIN_VISIT_SECONDS - seconds, 0))
		bot:report("ReportScrubbed")
		for _ = 1, 30 do
			bot:report("ReportBrushStroke")
		end
		bot:report("RequestPhoto")
		task.wait(3)
		if bot.paid == nil then
			fail("Suds's photo never came", bot.name)
		end
		bot:up("RequestCat")
		if bot:carry() ~= CarryRules.DOOR then
			fail("no cat to take as his card closes", bot.name, bot:carry())
		end
		bot:nearCounter(1)
		bot:up("RequestTakeCat", 1)
		if bot:carry() ~= CarryRules.ARMS then
			fail("the first cat cannot be taken at once", bot.name, bot:carry())
		else
			count("cats taken at once")
		end
	end
	local plots = 6
	for index = 1, plots do
		new(index)
	end
	atLeast("first customers", plots)
	atLeast("cats taken at once", plots)
end

-- epic (issue 4732, switch firstEpic): twenty brand new players. The first cat after Suds must be the Epic, with a common
-- cat's easy wash, paid once as an Epic and counted by the Main Quest; the cats after it are rolled. A player who
-- leaves before washing it, or whose cat was replaced unwashed, still gets it first; one who was served never does.
function plays.epic()
	local Rules, CatRules, GuideRules = shared("FirstEpicRules"), shared("CatRules"), shared("GuideRules")
	local function isEpic(kind)
		return CatRules.rank(CatRules.rarityOf(kind) or "Common") >= CatRules.rank("Epic")
	end
	local function openBox(bot)
		bot:up("RequestCat")
		task.wait(1)
		bot:up("RequestOpenBox")
		bot:nearTub()
		bot:up("RequestPlaceKitten")
	end
	local function wash(bot)
		bot.paid = nil
		task.wait(16)
		bot:report("ReportScrubbed")
		for _ = 1, 30 do
			bot:report("ReportBrushStroke")
		end
		bot:report("RequestPickBow", SpaRules.BOWS[1])
		for _ = 1, 25 do
			bot:report("RequestPhoto")
			task.wait(1)
			if bot.paid then
				return true
			end
		end
		fail("a finished wash never paid", bot.name, bot.stage and bot.stage.name)
		return false
	end
	local function toTub(bot)
		bot.cat = nil
		for _ = 1, 60 do
			if bot:carry() == CarryRules.ARMS then
				break
			end
			bot:up("RequestCat")
			bot:nearCounter(1)
			bot:up("RequestTakeCat", 1)
			task.wait(1)
		end
		for _ = 1, 20 do
			if bot.cat then
				return true
			end
			bot:nearTub()
			bot:up("RequestPlaceCat")
			task.wait(1)
		end
		fail("no cat went into the tub", bot.name)
		return false
	end
	local function checkFirst(bot)
		local cat = bot.cat
		if not isEpic(cat.kind) then
			fail("the first cat after Suds is no Epic", bot.name, cat.kind)
			return
		end
		count("Epic first cats")
		if table.concat(cat.needs, " ") ~= "mud tangles" or cat.dirt ~= 1 then
			fail("its wash is longer than a common cat's", table.concat(cat.needs, " "), cat.dirt)
		end
		if bot:attr(Rules.ATTRIBUTE) ~= cat.kind then
			fail("the device is not told which cat it is", bot.name, bot:attr(Rules.ATTRIBUTE))
		end
	end

	local after = {}
	for index = 1, 20 do
		local bot = join("Epic" .. index, 600 + index)
		local dirtOf = bot.got
		bot.got = function(self, event, ...)
			dirtOf(self, event, ...)
			if event == "CatReady" then
				self.cat.dirt = select(7, ...)
			end
		end
		openBox(bot)
		if not wash(bot) then
			continue
		end
		if index == 1 then -- leaves with the cat still on the counter
			task.wait(3)
			bot:leave()
			task.wait(5)
			local again = join("Epic1", 601)
			again.got = bot.got
			bot = again
		end
		if not toTub(bot) then
			continue
		end
		checkFirst(bot)
		if index == 2 then -- half washed, then replaced after a whole visit's time, with others in the line by now
			bot:report("ReportScrubbed")
			task.wait(170)
			local id = bot.cat.id
			if not toTub(bot) or bot.cat.id == id then
				fail("the cat was not replaced", bot.name)
			end
			checkFirst(bot)
			count("cats replaced")
		end
		local save = bot:save()
		local before = save.coins
		local at = bot:attr(GuideRules.AT_ATTRIBUTE)
		local kind = bot.cat.kind
		if wash(bot) then
			task.wait(0.5)
			local recap = bot.paid.recap
			if recap == nil or recap.cat ~= kind then
				fail("the recap shows another cat", bot.name, recap and recap.cat)
			end
			-- the quest "Wash 2 cats" (Suds is the first) is done by this wash and pays by itself (mainQuestNow)
			local quest = GuideRules.stepNow(at, isOn)
			if bot:attr(GuideRules.AT_ATTRIBUTE) ~= at + 1 then
				fail("the Main Quest did not count it", bot.name, at, bot:attr(GuideRules.AT_ATTRIBUTE))
			elseif save.coins - before ~= bot.paid.coins + quest.coins then
				fail(
					"the wash paid another sum than its recap and the quest",
					save.coins - before,
					bot.paid.coins,
					quest.coins
				)
			end
			if save.coins < WorkerRules.priceOf("Jo", isOn) then
				fail("Jo cannot be hired after the first wash", save.coins)
			end
			if bot:attr(Rules.ATTRIBUTE) ~= nil then
				fail("the mark stays after the pay", bot.name)
			end
			count("paid")
			local coins = save.coins
			bot:report("RequestPhoto")
			task.wait(1)
			if save.coins > coins + 5 then
				fail("it paid twice", save.coins - coins)
			end
		end
		if index <= 6 and toTub(bot) then
			table.insert(after, bot.cat.kind)
		end
		bot:leave()
		task.wait(4)
	end
	local scripted = 0
	for _, kind in after do
		if kind == Rules.KIND then
			scripted += 1
		end
	end
	if scripted > 2 then
		fail("the cat keeps coming after the first customer", scripted, #after)
	end
	-- a save past its first customer
	saved(650, { stars = 5, coins = 50 })
	local old = join("Old", 650)
	toTub(old)
	if old:attr(Rules.ATTRIBUTE) ~= nil then
		fail("a served save is given the first cat", old:attr(Rules.ATTRIBUTE))
	end
	atLeast("Epic first cats", 21)
	atLeast("cats replaced", 1)
	atLeast("paid", 20)
end

-- daily (issue 4739): every day of the Daily card pays what the card and the leaving screen promised for it, once. Each
-- day is a save already in the middle of a card, so a card begun on the older list goes on at its day too.
function plays.daily()
	local CheckinRules, CheckinViewRules = shared("CheckinRules"), shared("CheckinViewRules")
	local LeaveSellRules, LeaveLoudRules = shared("LeaveSellRules"), shared("LeaveLoudRules")
	local best = isOn(CheckinRules.BEST_FLAG)
	if not (isOn(CheckinRules.FLAG) and best and isOn(CheckinRules.RICH_FLAG)) then
		fail("the switches of the richer Daily list are off")
		return
	end
	-- written out here on purpose: a change of the list must be made in both places
	local WANT = {
		{ crate = "good", crates = 1 },
		{ pet = "Dragon", rarity = "Epic" },
		{ crate = "good", crates = 2 },
		{ crate = "star", crates = 2 },
		{ crate = "good", crates = 3 },
		{ crate = "star", crates = 3 },
		{ pet = "King", rarity = "Legendary", coins = 2000 },
	}
	local function expect(ok, what, ...)
		count("checks")
		if not ok then
			fail(what, ...)
		end
	end
	local function held(save)
		local out = { coins = save.coins, pets = #save.pets, crates = {} }
		for _, kind in CrateRules.KINDS do
			out.crates[kind] = save.crates[kind] or 0
		end
		return out
	end
	for day, want in WANT do
		saved(500 + day, { checkin = { days = day - 1, lastDay = 1, weeks = 0, lucky = 0 } })
		local bot = join(`Daily{day}`, 500 + day)
		task.wait(6) -- CheckinService looks every 5 s
		local ready, days = bot:attr(CheckinRules.READY_ATTRIBUTE), bot:attr(CheckinRules.DAYS_ATTRIBUTE)
		expect(ready == day, `day {day}: waits on a card with {day - 1} days taken`, ready, days)
		local tile = CheckinViewRules.tiles(ready, days or 0, true, 1, best)[day]
		local hook = LeaveSellRules.reward({ checkin = true, ready = ready, days = days or 0, best = best, windowCats = 0 }, isOn)
		expect(hook ~= nil and hook.icon == tile.icon, `day {day}: the leaving screen shows the card's picture`)
		-- (leaveLoud, issue 4740) the next day's gift, promised while today's waits and again once it is taken
		local nextDay = day % #WANT + 1
		local promise = CheckinViewRules.tiles(nil, 0, true, 1, best)[nextDay]
		local function promised(when)
			local loud = LeaveLoudRules.tomorrow({
				checkin = true,
				ready = bot:attr(CheckinRules.READY_ATTRIBUTE),
				days = bot:attr(CheckinRules.DAYS_ATTRIBUTE) or 0,
				best = best,
				windowCats = 0,
			}, isOn)
			local rarity = WANT[nextDay].rarity
			expect(
				loud ~= nil
					and loud.icon == promise.icon
					and (rarity == nil or string.find(loud.big, string.upper(rarity), 1, true) ~= nil),
				`day {day}: the loud leaving screen promises day {nextDay} {when}`,
				loud and loud.big
			)
			return loud
		end
		local waits = promised("before the claim")
		expect(waits ~= nil and waits.heading ~= "TOMORROW", `day {day}: it does not say tomorrow while today's waits`)
		local before = held(bot:save())
		-- (dailyCards, issue 4749) the card's time left ends the second the server's own day count turns
		if isOn(CheckinRules.CARDS_FLAG) then
			local SaveSchema = shared("SaveSchema")
			local at, now, save = bot:attr(CheckinRules.NEXT_ATTRIBUTE), os.time(), bot:save()
			expect(
				type(at) == "number"
					and SaveSchema.day(save, at - 1) == SaveSchema.day(save, now)
					and SaveSchema.day(save, at) == SaveSchema.day(save, now) + 1,
				`day {day}: the next gift's time`,
				at,
				now
			)
		end
		bot:up("RequestCheckin")
		task.wait(1)
		local save = bot:save()
		local after = held(save)
		for _, kind in CrateRules.KINDS do
			local more = if kind == want.crate then want.crates else 0
			local got = after.crates[kind] - before.crates[kind]
			expect(got == more, `day {day}: {kind} crates`, got, more)
		end
		expect(tile.crate == want.crate, `day {day}: the card shows its crate`, tile.crate)
		expect(after.coins - before.coins == (want.coins or 0), `day {day}: the coins`, after.coins - before.coins)
		expect(after.pets - before.pets == (if want.pet then 1 else 0), `day {day}: the pets`, after.pets - before.pets)
		if want.pet then
			local pet = save.pets[#save.pets]
			expect(pet ~= nil and pet.kind == want.pet and pet.star == 1, `day {day}: the pet`, pet and pet.kind)
			expect(CrateRules.rarityOf(want.pet) == want.rarity, `day {day}: its rarity`)
			expect(pet ~= nil and pet.slot == CrateRules.PLAYER_SLOT, `day {day}: it walks beside a player with a free slot`)
			expect(string.find(tile.icon, want.pet, 1, true) ~= nil, `day {day}: the card shows the pet`, tile.icon)
		end
		local taken = promised("after the claim")
		expect(taken ~= nil and taken.heading == "TOMORROW", `day {day}: it says tomorrow once today's is taken`)
		bot:up("RequestCheckin")
		task.wait(1.5)
		bot:up("RequestCheckin")
		task.wait(1)
		local again = held(bot:save())
		expect(again.coins == after.coins and again.pets == after.pets, `day {day}: a second claim pays nothing`)
		for _, kind in CrateRules.KINDS do
			expect(again.crates[kind] == after.crates[kind], `day {day}: a second claim gives no {kind} crate`)
		end
		bot:leave()
		task.wait(2)
	end
	atLeast("checks", 7 * 19)
end

-- prompts (issue 4711, switch shopFunnelV2): which of Roblox's purchase prompts the Shop's funnel counts. Only one asked
-- for from the Shop, or a window it opened, in the visit that is open; the x2 coins button after it closed is not one.
function plays.prompts()
	local Rules, Passes, Products = shared("ShopTrackRules"), shared("Passes"), shared("Products")
	local Market = game:GetService("MarketplaceService")
	local bot = join("Pam", 801)
	task.wait(2) -- the prices are read
	-- what went out since the last look: the Shop funnel's steps, and each purchase_step as "item what place"
	local function expect(when, steps, buys)
		task.wait(1)
		local gotSteps, gotBuys = {}, {}
		for _, entry in Server.telemetry do
			local step = string.match(entry.name, "^shop_v%d:%d+$")
			if step then
				table.insert(gotSteps, step)
			elseif entry.name == "purchase_step" then
				local x = entry.fields
				table.insert(gotBuys, `{x.CustomField01} {x.CustomField02} {x.CustomField03 or "?"}`)
			end
		end
		Server.telemetry = {}
		count("looks")
		if table.concat(gotSteps, ", ") ~= steps then
			fail("the Shop's funnel counts wrong", when, `"{table.concat(gotSteps, ", ")}", not "{steps}"`)
		end
		if table.concat(gotBuys, ", ") ~= buys then
			fail("purchase_step says the wrong place", when, `"{table.concat(gotBuys, ", ")}", not "{buys}"`)
		end
	end
	local function shop(...)
		bot:up(Rules.REMOTE, ...)
	end
	local function open()
		bot:up("ReportStep", "shop", "opened") -- what shop_v1 hears
		shop("tab", "Featured")
	end
	local function pass(key)
		bot:up("RequestPass", key)
		task.wait(1)
	end
	local function answer(key, bought)
		UIShim.fire(UIShim.eventOf(Market, "PromptGamePassPurchaseFinished"), bot.player, Passes.id(key), bought)
	end
	Server.telemetry = {}

	open()
	shop("hidden")
	shop("done")
	pass("DoubleCoins")
	answer("DoubleCoins", false)
	expect("the x2 coins button after the Shop closed", "shop_v2:1", "DoubleCoins prompt other, DoubleCoins cancelled other")

	open()
	shop("tap", "DoubleCoins", "buy")
	pass("DoubleCoins")
	answer("DoubleCoins", false)
	shop("tap", "DoubleCoins", "buy")
	pass("DoubleCoins")
	expect(
		"a price tapped twice in the Shop",
		"shop_v2:1, shop_v2:2, shop_v2:3",
		"DoubleCoins prompt shop, DoubleCoins cancelled shop, DoubleCoins prompt shop"
	)
	shop("hidden")
	shop("done")
	answer("DoubleCoins", true)
	expect("a buy after the Shop closed", "shop_v2:4", "DoubleCoins granted shop")

	open()
	shop("hidden")
	shop("away")
	pass("SecondBuilder")
	expect("a prompt in a window that is not the Shop's", "shop_v2:1", "SecondBuilder prompt other")

	shop("tab", "Featured")
	shop("tap", "ThankYou", "buy")
	services.PurchaseService.prompt(bot.player, "ThankYou")
	Market.ProcessReceipt({
		ProductId = Products.id("ThankYou"),
		PlayerId = bot.player.UserId,
		PurchaseId = "prompts-1",
		CurrencyType = Enum.CurrencyType.Robux,
		CurrencySpent = 1,
	})
	expect(
		"a product bought in the Shop",
		"shop_v2:2, shop_v2:3, shop_v2:4",
		"ThankYou prompt shop, ThankYou granted shop"
	)
	bot:leave()
	atLeast("looks", 5)
end

-- supporters (issue 4712, switch supporterAmounts): the Top Supporters board while people play. A purchase must move the
-- board for everyone in the server at once, with each row's total and user id, count once when Roblox sends its receipt
-- twice, and reach the store for the other servers; a player's own total goes to them alone; and nothing of a player
-- who hides is sent, also after they leave while the store still holds their entry.
function plays.supporters()
	local Rules, Products = shared("SupporterRules"), shared("Products")
	local store = Server.store("ordered " .. Rules.STORE)
	store["900"], store["703"] = 150, 500 -- 703 hid themselves; their entry is still there
	saved(701, { supporter = { spent = 100, hidden = false } })
	saved(702, {})
	saved(703, { supporter = { spent = 500, hidden = true } })
	local function rows()
		return Server.decoded(RS:GetAttribute(Rules.ATTRIBUTE)) or {}
	end
	-- the board as "id=total@place id=total@place"
	local function board()
		local out = {}
		for _, row in rows() do
			table.insert(out, `{row.id}={row.robux}@{row.place}`)
		end
		return table.concat(out, " ")
	end
	local function expect(kind, want)
		local got = board()
		if got ~= want then
			fail(kind, `the board says "{got}", not "{want}"`)
		end
		count("looks at the board")
	end
	local function player(name, id)
		local bot = join(name, id)
		bot.totals = {}
		bot.onEvent = function(event, x)
			if event == Rules.TOTAL_REMOTE then
				table.insert(bot.totals, x[1])
			end
		end
		return bot
	end
	local function buy(bot, spent, purchase)
		local answer = game:GetService("MarketplaceService").ProcessReceipt({
			ProductId = Products.id("ThankYou"),
			PlayerId = bot.player.UserId,
			PurchaseId = purchase,
			CurrencyType = Enum.CurrencyType.Robux,
			CurrencySpent = spent,
		})
		if answer ~= Enum.ProductPurchaseDecision.PurchaseGranted then
			fail("a purchase was not granted", bot.name, answer)
		end
		count("purchases")
		task.wait(0.5)
	end
	local ann, hid, bea = player("Ann", 701), player("Hid", 703), player("Bea", 702)
	task.wait(Rules.READ_SECONDS + 5)
	expect("a hidden player or a wrong total", "900=150@1 701=100@2")
	buy(bea, 120, "buy-1")
	expect("the board did not move at a purchase", "900=150@1 702=120@2 701=100@3")
	buy(bea, 120, "buy-1")
	expect("a receipt sent twice counted twice", "900=150@1 702=120@2 701=100@3")
	buy(ann, 60, "buy-2")
	expect("the order did not change", "701=160@1 900=150@2 702=120@3")
	if ann:attr(Rules.PLACE_ATTRIBUTE) ~= 1 or bea:attr(Rules.PLACE_ATTRIBUTE) ~= 3 then
		fail("an own place is wrong", ann:attr(Rules.PLACE_ATTRIBUTE), bea:attr(Rules.PLACE_ATTRIBUTE))
	end
	if ann.totals[#ann.totals] ~= 160 or bea.totals[#bea.totals] ~= 120 or #hid.totals ~= 0 then
		fail("an own total is wrong or went to someone else", #ann.totals, #bea.totals, #hid.totals)
	end
	task.wait(Rules.URGENT_SECONDS + 4)
	if store["701"] ~= 160 or store["702"] ~= 120 or store["703"] ~= nil then
		fail("the store does not hold what other servers read", store["701"], store["702"], store["703"])
	end
	bea:up("RequestSupporterHide", true)
	expect("a hide did not take the row away", "701=160@1 900=150@2")
	bea:leave()
	task.wait(1)
	store["702"] = 120 -- a read soon after can still hold what was taken out
	task.wait(Rules.READ_SECONDS + 5)
	expect("a hidden player who left came back", "701=160@1 900=150@2")
	ann:leave()
	task.wait(1)
	local cy = player("Cy", 704)
	expect("a buyer who left fell back", "701=160@1 900=150@2")
	cy:leave()
	hid:leave()
	atLeast("purchases", 3)
	atLeast("looks at the board", 7)
end

-- feedback (issue 4710, switch feedbackNoteKept; Derek 2026-12-25: "feedback choices being saved but not text"): Send
-- feedback through the real server, with Roblox's text filter answering each way it can. Text the filter allows is
-- kept, also when only a later try answers; anything else says why on the entry and in analytics; a player who leaves
-- at once, or a server that closes, loses nothing; and what was typed is never stored, counted or logged unfiltered.
function plays.feedback()
	local Rules = shared("FeedbackRules")
	local methods, Players = UIShim.world.internals.methods, game:GetService("Players")
	local TYPED, CLEAN = "zebra stripes please", "##### stripes please"
	local answers, asked = {}, 0 -- what the filter says to each try; its last answer stands for every later one
	local function answer()
		asked += 1
		return answers[math.min(asked, #answers)]
	end
	function methods.FilterStringAsync(_, _text, userId)
		if Players:GetPlayerByUserId(userId) == nil then -- as Roblox does
			error("the player is not in this server")
		end
		task.wait(0.2)
		local said = answer()
		if said == "error" then
			error(`the filter could not take: {TYPED}`)
		end
		return {
			GetNonChatStringForBroadcastAsync = function()
				task.wait(0.1)
				if said == "late error" then
					error(`the filter could not take: {TYPED}`)
				elseif said == "empty, then fine" then -- the same result read again
					said = CLEAN
					return ""
				end
				return said
			end,
		}
	end
	local warned = {}
	local warnings = UIShim.warnings
	local store = Server.store(if game:GetService("RunService"):IsStudio() then Rules.STUDIO_STORE else Rules.STORE)
	local function entries()
		local out = {}
		for _, list in store do
			for _, entry in list do
				table.insert(out, entry)
			end
		end
		return out
	end
	local function clear()
		for key in store do
			store[key] = nil
		end
		table.clear(Server.telemetry)
	end
	local function hasTyped(value)
		if type(value) == "table" then
			for key, item in value do
				if hasTyped(key) or hasTyped(item) then
					return true
				end
			end
			return false
		end
		return type(value) == "string" and string.find(value, "zebra", 1, true) ~= nil
	end

	-- one send: what the filter says, what is typed, and what must be left of it
	local id = 800
	local function send(case)
		id += 1
		clear()
		answers, asked = case.filter, 0
		local bot = join(`P{id}`, id)
		local before = #bot.notices
		Server.send(bot.player, Rules.REMOTE, "idea", case.typed)
		if case.leave then
			task.wait(case.leave)
			bot:leave()
		end
		if case.close then
			Server.close("FeedbackService")
		else
			for _ = 1, 100 do
				for _, line in warnings do
					table.insert(warned, line)
				end
				task.wait(0.1)
			end
		end
		local kept = entries()
		local entry = kept[1]
		count("feedbacks sent")
		if #kept ~= 1 then
			fail(
				if case.leave then "a feedback of a player who left is gone" else "not one entry for one send",
				case.name,
				`{#kept} entries`
			)
			return
		end
		if entry.choice ~= "idea" or entry.note ~= case.note then
			fail("the entry is wrong", case.name, entry.choice, entry.note)
		end
		if case.typed and entry.note == nil and entry.noteLost == nil then
			fail("a typed text left no trace", case.name)
		elseif entry.noteLost ~= case.lost then
			fail("the entry gives a wrong reason", case.name, entry.noteLost, `not {case.lost}`)
		end
		if isOn(Rules.SENDER_FLAG) and (entry.name ~= bot.name or entry.userId ~= id) then
			fail("the entry has the wrong sender", case.name)
		end
		if asked ~= case.asked then
			fail("the filter was asked a wrong number of times", case.name, asked, `not {case.asked}`)
		end
		if hasTyped(kept) or hasTyped(Server.telemetry) then
			fail("unfiltered text was stored or counted", case.name)
		end
		if not case.leave then
			local field = nil
			for _, event in Server.telemetry do
				if event.name == "feedback" then
					field = event.fields and event.fields[Enum.AnalyticsCustomFieldKeys.CustomField02.Name]
				end
			end
			local want = if case.note then "note" else case.lost or "no_note"
			if field ~= want then
				fail("analytics counts it wrong", case.name, field, `not {want}`)
			end
			if #bot.notices ~= before + 1 or bot.notices[#bot.notices] ~= Rules.THANKS then
				fail("not one thank you", case.name, #bot.notices - before)
			end
			bot:leave()
		end
	end
	for _, case in
		{
			-- the five of the issue
			{ name = "fine", typed = TYPED, filter = { CLEAN }, note = CLEAN, asked = 1 },
			{ name = "empty", typed = TYPED, filter = { "" }, lost = "empty", asked = 3 },
			{ name = "all hashes", typed = TYPED, filter = { "##### #######" }, lost = "hidden", asked = 1 },
			{ name = "an error", typed = TYPED, filter = { "error" }, lost = "error", asked = 3 },
			{ name = "nothing typed", filter = { CLEAN }, asked = 0 },
			-- a later try
			{ name = "fine at the third try", typed = TYPED, filter = { "", "error", CLEAN }, note = CLEAN, asked = 3 },
			{ name = "an error in the answer", typed = TYPED, filter = { "late error", CLEAN }, note = CLEAN, asked = 2 },
			-- the player leaves while the filter is asked, or between two tries; then the server closes
			{ name = "left at once", typed = TYPED, filter = { CLEAN }, note = CLEAN, asked = 1, leave = 0.1 },
			{ name = "left between tries", typed = TYPED, filter = { "empty, then fine" }, note = CLEAN, asked = 1, leave = 1 },
			{ name = "left after an error", typed = TYPED, filter = { "error" }, lost = "error", asked = 1, leave = 1 },
			{ name = "closed", typed = TYPED, filter = { "empty, then fine" }, note = CLEAN, asked = 1, leave = 1, close = true },
		}
	do
		send(case)
	end
	if #warned == 0 then
		fail("a lost text is not in the log")
	elseif hasTyped(warned) then
		fail("unfiltered text was logged")
	end
	atLeast("feedbacks sent", 11)
end

-- owner (issue 4714, switch ownerSpectateTime): the game's owner spectates players and is told how long each has played.
-- The numbers must match this play's own clock, a save still loading is answered once it is in, and nobody but the
-- owner ever gets an answer, whatever they send.
function plays.owner()
	local Rules = shared("OwnerModeRules")
	saved(801, {})
	saved(802, { playSeconds = 5000 })
	saved(804, { playSeconds = 90 })
	local answers = {} -- { to, id, total, visit }
	local function hear(bot)
		bot.onEvent = function(event, x)
			if event == Rules.TIME_REMOTE then
				table.insert(answers, { to = bot.name, id = x[1], total = x[2], visit = x[3] })
			end
		end
		return bot
	end
	local function near(got, want)
		return type(got) == "number" and math.abs(got - want) <= 2 -- whole seconds at both ends, and the way there
	end
	-- The one answer since the last look, for `id`, with `total` and `visit` seconds.
	local function expect(when, id, total, visit)
		local got = answers[1]
		if #answers ~= 1 then
			fail("not one answer", when, #answers)
		elseif got.to ~= "Owner" or got.id ~= id then
			fail("the answer is about or for someone else", when, got.to, got.id)
		elseif not near(got.total, total) or not near(got.visit, visit) then
			fail("a wrong play time", when, `{got.total} and {got.visit}, not {total} and {visit}`)
		end
		table.clear(answers)
		count("answers")
	end
	local function silent(when)
		if #answers > 0 then
			fail("an answer nobody may have", when, answers[1].to, answers[1].id)
		end
		table.clear(answers)
		count("refusals")
	end
	local owner = hear(join("Owner", 801))
	local annAt = os.clock()
	local ann = hear(join("Ann", 802))
	local newAt = os.clock()
	local new = hear(join("New", 803))
	owner:up(Rules.SPECTATE_REMOTE, 802)
	expect("a returning player", 802, 5000 + os.clock() - annAt, os.clock() - annAt)
	task.wait(90)
	silent("nothing is sent while the owner only watches")
	owner:up(Rules.SPECTATE_REMOTE, 803)
	expect("a new player", 803, os.clock() - newAt, os.clock() - newAt)
	for _, raw in { 801, 999, 1.5, "802", {} } do
		owner:up(Rules.SPECTATE_REMOTE, raw)
		task.wait(1)
	end
	silent("a target that is no other player here")
	for _, bot in { ann, new } do
		for _, id in { 801, 802, 803 } do
			bot:up(Rules.SPECTATE_REMOTE, id)
			task.wait(0.5)
		end
		bot:up(Rules.MODE_REMOTE, "on")
	end
	task.wait(5)
	silent("a normal player asks")
	if ann:attr(Rules.OWNER_ATTRIBUTE) ~= nil or owner:attr(Rules.OWNER_ATTRIBUTE) ~= true then
		fail("the wrong player is the owner")
	end
	-- a player picked the moment they join: no answer until their save is in, then one
	local lateAt = os.clock()
	local late = Server.join("Late", 804)
	Server.send(owner.player, Rules.SPECTATE_REMOTE, 804)
	task.wait(12)
	if services.DataService.get(late) == nil then
		fail("the save never loaded", "Late")
	end
	local got = answers[1]
	if #answers ~= 1 or got.id ~= 804 or not near(got.total - got.visit, 90) then
		fail("a player picked while joining", #answers, got and got.total, got and got.visit)
	elseif got.visit > os.clock() - lateAt then
		fail("a visit longer than the player is here", got.visit)
	end
	table.clear(answers)
	-- the watched player leaves, then the owner stops: no error, no answer
	Server.leave(late)
	task.wait(5)
	owner:up(Rules.SPECTATE_REMOTE, 804)
	owner:up(Rules.SPECTATE_REMOTE, nil)
	task.wait(3)
	silent("after the watched player left")
	-- off: spectating works, no time is sent; on again while watching: it comes
	RS:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. Rules.TIME_FLAG, false)
	owner:up(Rules.SPECTATE_REMOTE, 802)
	task.wait(3)
	silent("the switch is off")
	RS:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. Rules.TIME_FLAG, true)
	task.wait(0.5)
	expect("the switch goes on", 802, 5000 + os.clock() - annAt, os.clock() - annAt)
	owner:leave()
	ann:leave()
	new:leave()
	atLeast("answers", 3)
	atLeast("refusals", 5)
end

------------------------------------------------------------------------------------------------------------------
-- ownerwash (issue 4754): the owner spectates a player who washes. Only the watched player's device is told to send its
-- wash, only what it sends then is passed on, checked, and only to the owner who watches that player. Everything else
-- anybody sends is dropped, and every end of the watching is told.

function plays.ownerwash()
	local Rules = shared("OwnerModeRules")
	local Wash = shared("WashWatchRules")
	local SpaLayout = shared("SpaLayout")
	for id = 811, 814 do
		saved(id, {})
	end
	local told, got = {}, {} -- "Name true" for each word to a device; { to, id, wash } for each wash passed on
	local function hear(bot)
		bot.onEvent = function(event, x)
			if event == Wash.WATCHED_REMOTE then
				table.insert(told, `{bot.name} {x[1]}`)
			elseif event == Wash.WASH_REMOTE then
				table.insert(got, { to = bot.name, id = x[1], wash = x[2] })
			end
		end
		return bot
	end
	local function wants(when, words)
		table.sort(told)
		local was = table.concat(told, ", ")
		if was ~= words then
			fail("the wrong devices were told", when, `"{was}"`, `not "{words}"`)
		end
		table.clear(told)
		count("words")
	end
	local function none(when)
		if #got > 0 then
			fail("a wash nobody may have", when, got[1].to, got[1].id)
		end
		table.clear(got)
		count("refusals")
	end
	local function wash(bot, change)
		local tub = SpaLayout.tubSpot(bot.player)
		local packed = Wash.pack({
			id = 1,
			cat = "CleanACat_Cat_Smudge_Dirty_Sit",
			dirt = 2,
			at = tub.Position + Vector3.new(0, 2, 0),
			look = tub.LookVector,
			scale = 1,
			spot = tub.Position,
			facing = tub.LookVector,
			eye = tub.Position + tub.LookVector * 9 + Vector3.new(0, 4, 0),
			view = -tub.LookVector,
			stage = "dirty",
			plan = {},
			bar = "scrub",
			fill = 0.5,
			tool = "CleanACat_Tool_Sponge",
			aim = Vector2.new(0.1, 0),
			down = true,
			beat = nil,
			beatIn = 0,
		})
		for index, value in change or {} do
			packed[index] = value
		end
		return packed
	end
	local function passed(when, bot, stage)
		local last = got[1]
		if #got ~= 1 then
			fail("not one wash passed on", when, #got)
		elseif last.to ~= "Owner" or last.id ~= bot.player.UserId then
			fail("the wash is of or for someone else", when, last.to, last.id)
		elseif stage and (type(last.wash) ~= "table" or last.wash[10] ~= stage) then
			fail("not the wash that was sent", when)
		elseif not stage and last.wash ~= false then
			fail("the end of the wash was not passed on", when)
		end
		table.clear(got)
		count("washes")
	end
	local owner = hear(join("Owner", 801))
	local ann, bo = hear(join("Ann", 811)), hear(join("Bo", 812))
	ann:up(Wash.REPORT_REMOTE, wash(ann))
	bo:up(Wash.REPORT_REMOTE, false)
	owner:up(Wash.REPORT_REMOTE, wash(owner))
	none("nobody watches")
	wants("nobody watches", "")
	-- a normal player asks to watch
	bo:up(Rules.SPECTATE_REMOTE, 811)
	wants("a normal player asks", "")
	ann:up(Wash.REPORT_REMOTE, wash(ann))
	none("a normal player asked")

	owner:up(Rules.SPECTATE_REMOTE, 811)
	wants("the owner watches", "Ann true")
	ann:up(Wash.REPORT_REMOTE, wash(ann))
	passed("the first wash", ann, "dirty")
	ann:up(Wash.REPORT_REMOTE, wash(ann, { [10] = "bath" }))
	passed("the next step", ann, "bath")
	ann:up(Wash.REPORT_REMOTE, false)
	passed("the end", ann, nil)
	bo:up(Wash.REPORT_REMOTE, wash(bo))
	owner:up(Wash.REPORT_REMOTE, wash(owner))
	none("a player nobody watches sends one")
	local far = SpaLayout.tubSpot(ann.player).Position + Vector3.new(500, 0, 0)
	for _, raw in
		{
			true,
			"wash",
			{},
			wash(ann, { [2] = "CleanACat_Pass_Vip" }),
			wash(ann, { [4] = far }),
			wash(ann, { [8] = Vector3.new(0 / 0, 0, 0) }),
			wash(ann, { [10] = "<b>won</b>" }),
			wash(ann, { [19] = 1e9 }),
			wash(ann, { [20] = "more" }),
		}
	do
		ann:up(Wash.REPORT_REMOTE, raw)
		none("a wash no real device sends")
	end
	-- far more than a device ever sends: what is over the limit is dropped
	task.wait(3)
	for _ = 1, 200 do
		Server.send(ann.player, Wash.REPORT_REMOTE, wash(ann))
	end
	task.wait(0.5)
	if #got == 0 or #got > Wash.BURST + 1 then
		fail("a flood of washes was not held back", #got)
	end
	table.clear(got)
	task.wait(3)

	-- Next, the switch off and on, and Exit
	owner:up(Rules.SPECTATE_REMOTE, 812)
	wants("on Next", "Ann false, Bo true")
	ann:up(Wash.REPORT_REMOTE, wash(ann))
	none("the last player's late wash")
	bo:up(Wash.REPORT_REMOTE, wash(bo))
	passed("the next player's wash", bo, "dirty")
	owner:up(Rules.SPECTATE_REMOTE, 812)
	wants("the same player again", "")
	RS:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. Wash.FLAG, false)
	task.wait(0.3)
	wants("the switch goes off", "Bo false")
	bo:up(Wash.REPORT_REMOTE, wash(bo))
	none("the switch is off")
	RS:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. Wash.FLAG, true)
	task.wait(0.3)
	wants("the switch goes on", "Bo true")
	owner:up(Rules.SPECTATE_REMOTE, nil)
	wants("on Exit", "Bo false")
	bo:up(Wash.REPORT_REMOTE, wash(bo))
	none("after Exit")

	-- the watched player leaves, then the owner does while watching
	owner:up(Rules.SPECTATE_REMOTE, 812)
	wants("watching again", "Bo true")
	bo:leave()
	task.wait(1)
	wants("the watched player left", "")
	owner:up(Rules.SPECTATE_REMOTE, 811)
	wants("on to the next player", "Ann true")
	owner:leave()
	task.wait(1)
	wants("the owner left", "Ann false")
	ann:up(Wash.REPORT_REMOTE, wash(ann))
	none("the owner left")
	ann:leave()
	atLeast("washes", 4)
	atLeast("refusals", 14)
	atLeast("words", 11)
end

------------------------------------------------------------------------------------------------------------------

log("loading the server")
if play == "supporters" then
	Server.boards()
end
services = Server.boot()
log("the server runs")
task.wait(1)
plays[play]()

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
