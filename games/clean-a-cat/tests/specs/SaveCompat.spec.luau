--!strict
-- SaveCompat (issue 1447): what the build on LIVE does with a save that main wrote.
--
-- A publish reaches new servers only, so servers of the live build keep running beside newer ones, and a player can
-- leave a new server and join an old one. The old server loads the save with ITS SaveSchema.migrate and writes it
-- back at leave. fixtures/LiveSaveSchema.luau is that reader, copied from the live build (tools/live-save-fixture.sh,
-- run again after every promotion). These tests fail when a change to src/shared/SaveSchema.luau would make that
-- old reader change or drop anything, which is the moment to raise VERSION or to choose another shape.
--
-- What this does not see: what the old server's SERVICES do with values they do not know (a new cat, a new build
-- item). That walk-through is on issue 1447, and issue 1469 is the fix.
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local SaveSchema = require(ReplicatedStorage.Shared.SaveSchema)
	local Live = require((ReplicatedStorage :: any).Tests.specs.fixtures.LiveSaveSchema)

	type Table = { [any]: any }

	local function copy(value: any): any
		if type(value) ~= "table" then
			return value
		end
		local out: Table = {}
		for key, item in value :: Table do
			out[key] = copy(item)
		end
		return out
	end

	local function same(a: any, b: any): boolean
		if type(a) ~= "table" or type(b) ~= "table" then
			return a == b
		end
		for key, item in a :: Table do
			if not same(item, (b :: Table)[key]) then
				return false
			end
		end
		for key in b :: Table do
			if (a :: Table)[key] == nil then
				return false
			end
		end
		return true
	end

	-- A save as main writes it: main's template, with something in every list and map, a field in every record that
	-- no build knows yet, and a top-level field no build knows yet. What the entries are does not matter to migrate;
	-- that they are still there afterwards does.
	local function written(schema: any): Table
		local save = schema.template(1000) :: Table
		for key, value in save do
			if type(value) == "table" then
				(value :: Table).probe = { key = key, n = 1 }
			end
		end
		save.coins = 1234
		save.stars = 56
		save.bow = "Ribbon"
		table.insert(save.pets, { id = 1, kind = "Starcoat", star = 2, slot = "player" })
		save.nextPetId = 2
		save.fieldFromTheFuture = { 1, 2, 3 }
		return save
	end

	-- The top-level keys whose value differs between two saves, as one string for a readable failure.
	local function changed(before: Table, after: Table): string
		local names: { string } = {}
		for key, value in before do
			if not same(value, after[key]) then
				table.insert(names, tostring(key))
			end
		end
		for key in after do
			if before[key] == nil then
				table.insert(names, "+" .. tostring(key))
			end
		end
		table.sort(names)
		return table.concat(names, ", ")
	end

	describe("a save written by main, loaded by the build on live", function()
		it("comes back unchanged, or is refused because main's VERSION is higher", function()
			local save = written(SaveSchema)
			local before = copy(save)
			local loaded, reason = Live.migrate(save, 2000)
			if SaveSchema.VERSION > Live.VERSION then
				-- the old server kicks with "This server is out of date" and never writes the save
				expect(loaded).to.equal(nil)
				expect(reason).to.be.a("string")
			else
				expect(loaded).to.be.ok()
				-- an empty string means nothing was changed, dropped or added
				expect(changed(before, loaded :: any)).to.equal("")
			end
		end)

		it("survives the trip there and back: main, live, main", function()
			if SaveSchema.VERSION > Live.VERSION then
				expect(Live.VERSION).to.be.a("number")
				return -- the old server refuses the save, so there is no trip
			end
			local first = SaveSchema.migrate(written(SaveSchema), 1000) :: any
			local before = copy(first)
			local onLive = Live.migrate(first, 2000) :: any
			local back = SaveSchema.migrate(onLive, 3000) :: any
			expect(changed(before, back)).to.equal("")
		end)

		it("keeps every field of main's template at the kind the live build expects", function()
			-- the live build's migrate replaces a field whose kind is not its template's kind with its own starting
			-- value: changing a field's kind in main would make every old server reset it
			if SaveSchema.VERSION > Live.VERSION then
				expect(Live.VERSION).to.be.a("number")
				return
			end
			local wrong: { string } = {}
			local function compare(live: Table, main: Table, path: string)
				for key, value in live do
					local now = main[key]
					local name = path .. tostring(key)
					if now ~= nil and type(now) ~= type(value) then
						table.insert(wrong, name)
					elseif type(value) == "table" and type(now) == "table" then
						compare(value, now, name .. ".")
					end
				end
			end
			compare(Live.template(0) :: any, SaveSchema.template(0) :: any, "")
			table.sort(wrong)
			expect(table.concat(wrong, ", ")).to.equal("")
		end)
	end)

	describe("a save written by the build on live, loaded by main", function()
		it("keeps everything it held and gains main's new fields", function()
			local save = written(Live)
			local before = copy(save)
			local loaded = SaveSchema.migrate(save, 2000) :: any
			expect(loaded).to.be.ok()
			for key, value in before do
				if key ~= "version" then
					expect(same(value, loaded[key]) or type(value) == "table").to.equal(true)
				end
			end
			-- lists and maps keep their entries (main may add fields inside a record, never take one away)
			expect(same(loaded.pets[1], before.pets[1])).to.equal(true)
			expect(same(loaded.stations.probe, before.stations.probe)).to.equal(true)
			expect(same(loaded.fieldFromTheFuture, before.fieldFromTheFuture)).to.equal(true)
			for key in SaveSchema.template(0) :: any do
				expect(loaded[key] ~= nil).to.equal(true)
			end
			expect(loaded.version).to.equal(SaveSchema.VERSION)
		end)
	end)

	describe("the fixture", function()
		it("is a save reader with a version no newer than main's", function()
			expect(Live.VERSION).to.be.a("number")
			expect(Live.VERSION <= SaveSchema.VERSION).to.equal(true)
			expect(Live.migrate).to.be.a("function")
			expect(Live.template).to.be.a("function")
		end)
	end)
end
