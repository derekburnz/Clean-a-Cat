--!nocheck
-- pets: crates opened, pets placed, fused, sent away and equipped at random. No pet twice, none lost, none in two
-- places, the crate's counter right, and every helper's pay the sum of the pets beside it.
local Play = {
	issue = 4457,
	about = "crates, places, fusing, Equip Best and trips: no pet twice, lost or in two places",
	seconds = 31,
	shadows = true,
}

function Play.run()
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
	saved(101, {
		stations = everyBuild(),
		expansionUnlocked = true,
		crates = crates,
		workers = workers,
		coins = 100000,
	})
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

return Play
