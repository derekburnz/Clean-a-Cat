--!nocheck
-- shop: every build of the game bought in turn, every Decor Crate piece and hours of Market stock. A build must cost
-- its price once and change something the player can see or use; nothing bought may pay back more than it cost.
local Play = {
	issue = 4457,
	about = "every build, Decor Crate piece and Market offer: the price is right and the buy changes something",
	seconds = 35,
	selftest = {
		{
			off = { "roomsGone", "crateWalls" },
			want = { "a build that changes nothing", "a Decor Crate's piece never showed" },
		},
	},
}

function Play.run()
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
		for _, slot in if stocked then TownStallRules.stockSlots(isOn) else TownStallRules.SLOTS do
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
	-- (issue 5216) a new spa's Market: a decor card shows the "you have it" tick (open false) only for a piece the
	-- player has, never for one that waits for another build; every other decor card can be bought
	bot:leave()
	task.wait(3)
	saved(104, { coins = 50000000, stations = {} })
	bot = join("Dee", 104)
	bot:near(at.WorldPosition)
	local stock = nil
	bot.onEvent = function(event, x)
		if event == TownStallRules.STOCK then
			stock = x[1]
		end
	end
	for _ = 1, options.restocks do
		skip(TownStallRules.nextAtFor(
			TownStallRules.windowFor(os.time(), TownStallRules.stockOn(isOn)),
			TownStallRules.stockOn(isOn)
		) - os.time() + 1)
		for _, item in if stock then stock.items else {} do
			if TownStallRules.kindOf(item) ~= TownStallRules.DECOR then
				continue
			end
			local save = bot:save()
			local has = save.stations[item.id] or (save.readyBuilds or {})[item.id]
			if not item.open and not has then
				fail("the Market ticks decor the player does not have", item.id)
			elseif item.open and not item.bought then
				task.wait(1.1)
				bot:up("BuyStallItem", item.slot, stock.window)
				if not bot:save().stations[item.id] then
					fail("the Market showed decor it would not sell", item.id)
				end
				count("newDecor")
			end
		end
	end
	atLeast("newDecor", 3)
	atLeast("built", 20)
	atLeast("decor", 3)
	atLeast("kits", 3)
end

return Play
