--!strict
-- With buildInstant on (issue 4734) nothing on screen speaks of a build that takes time: no pill or bar, no finish tap,
-- no "2 builders" offer, no ask or update that promises a wait. And Spa Level 3's list names only builds that are in the
-- game (issue 4872: the Brush Table's line could never be ticked).
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BoardRules = require(Shared:WaitForChild("BoardRules"))
	local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local BuildSideRules = require(Shared:WaitForChild("BuildSideRules"))
	local BuildTrackRules = require(Shared:WaitForChild("BuildTrackRules"))
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local LoadingTipRules = require(Shared:WaitForChild("LoadingTipRules"))
	local NotifyAskRules = require(Shared:WaitForChild("NotifyAskRules"))
	local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))
	local TierBarRules = require(Shared:WaitForChild("TierBarRules"))

	type IsOn = (string) -> boolean
	local GAME = {
		"builds",
		"tubBuilds",
		"dirtLevels",
		"noVipRoom",
		"buildCatalogue",
		"tierSlots",
		"waitSeats",
		"catHotel",
		"expansionDoor",
		"buildPieces",
		BuildViewRules.STEP_FLAG,
		BuildViewRules.BUSY_FLAG,
		BuildViewRules.BUSY_ROWS_FLAG,
		BuildLineRules.FLAG,
		BuildLineRules.EARLY_FLAG,
		SpaTierRules.FLAG,
	}
	local function with(more: { string }): IsOn
		local on: { [string]: boolean } = {}
		for _, name in GAME do
			on[name] = true
		end
		for _, name in more do
			on[name] = true
		end
		return function(name: string): boolean
			return on[name] == true
		end
	end
	local TIMED = with({})
	local NOW = with({ BuildRules.ALL_NOW_FLAG })

	local function find(list: { BuildViewRules.Row }, id: string): BuildViewRules.Row
		for _, row in list do
			if row.id == id then
				return row
			end
		end
		error(`no row {id}`)
	end

	describe("buildInstant: no wait on screen (issue 4734)", function()
		local running = { station = { item = "Counter1", endsAt = 1090 } }

		it("draws no pill for a build a save still has running or waiting", function()
			expect(#BuildTrackRules.pills(running, 1000, TIMED, { "SecondTub" })).to.equal(2)
			expect(#BuildTrackRules.pills(running, 1000, NOW, { "SecondTub" })).to.equal(0)
		end)

		it("shows a row for sale, locked or built, and no builder offer", function()
			local old = BuildViewRules.builds(running, {}, 1000, TIMED, 1, { SecondTub = true })
			expect(find(old, "Counter1").state).to.equal("running")
			expect(BuildViewRules.busyOffer(old, 1, TIMED)).to.equal(true)
			local rows = BuildViewRules.builds(running, {}, 1000, NOW, 1, { SecondTub = true })
			expect(#rows > 0).to.equal(true)
			for _, row in rows do
				expect(row.state == "buy" or row.state == "locked" or row.state == "done").to.equal(
					true
				)
				expect(row.busy).to.equal(nil)
				for _, word in { "Ready in", "Tap to finish", "Wait for", "Building" } do
					expect(string.find(row.say, word, 1, true)).to.equal(nil)
				end
			end
			expect(find(rows, "Counter1").state).to.equal("done")
			expect(find(rows, "SecondTub").state).to.equal("done")
			expect(BuildViewRules.busyOffer(rows, 1, NOW)).to.equal(false)
			expect(BuildViewRules.busyOffer(old, 1, NOW)).to.equal(false)
		end)

		it("offers no message about a finished build, and keeps the event one", function()
			local function ask(more: { string }): boolean
				return NotifyAskRules.offered(true, with(more), true, true)
			end
			local all = BuildRules.ALL_NOW_FLAG
			expect(ask({})).to.equal(true)
			expect(ask({ all })).to.equal(false)
			expect(ask({ NotifyAskRules.FLAG3, NotifyAskRules.TRUE_FLAG })).to.equal(true)
			expect(ask({ NotifyAskRules.FLAG3, NotifyAskRules.TRUE_FLAG, all })).to.equal(false)
			local events = { NotifyAskRules.EVENT_FLAG, "eventNotify", "eventDing", "dayEvents" }
			expect(ask(events)).to.equal(true)
			table.insert(events, all)
			expect(ask(events)).to.equal(true)
		end)

		it("takes the updates about shorter waits off What's new and the loading screen", function()
			local update = {
				icon = "Hotel",
				name = "Skip hotel wait",
				date = "2026-12-16",
				untilFlag = BuildRules.ALL_NOW_FLAG,
			}
			local function known(): boolean
				return true
			end
			expect(#BoardRules.withUpdates(nil, { update }, TIMED).news).to.equal(1)
			expect(#BoardRules.withUpdates(nil, { update }, NOW).news).to.equal(0)
			expect(LoadingTipRules.items({ update }, TIMED, known)[1].new).to.equal(true)
			expect(LoadingTipRules.items({ update }, NOW, known)[1].new).to.equal(false)
		end)

		it("names a real switch in every update that has one to end it", function()
			local count = 0
			for _, file in (Shared:FindFirstChild("BoardUpdates") :: Instance):GetChildren() do
				local update: any = (require :: any)(file)
				if update.untilFlag ~= nil then
					count += 1
					expect(table.find(LiveFlags.KEYS, update.untilFlag) ~= nil).to.equal(true)
				end
			end
			expect(count >= 4).to.equal(true)
		end)
	end)

	describe("Spa Level 3's list (issue 4872)", function()
		local LEVEL2 = { SecondTub = true, Counter1 = true, WaitSeats1 = true, SpaTier2 = true }

		local function names(row: BuildViewRules.Row): string
			local out: { string } = {}
			for _, piece in BuildSideRules.pieces(row) do
				table.insert(out, piece.name or "?")
			end
			return table.concat(out, ",")
		end

		it("holds three builds and no Brush Table", function()
			local up = find(BuildViewRules.builds({}, LEVEL2, 0, NOW), "SpaTier3")
			expect(names(up)).to.equal("Third Tub,Painted Counter,Waiting Bench")
			local done, total = TierBarRules.progress(up, true)
			expect(done).to.equal(0)
			expect(total).to.equal(3)
		end)

		it("counts three of three once they stand", function()
			local built = table.clone(LEVEL2) :: { [string]: boolean }
			built.ThirdTub, built.Counter2, built.WaitSeats2 = true, true, true
			local up = find(BuildViewRules.builds({}, built, 0, NOW), "SpaTier3")
			expect(up.state).to.equal("buy")
			expect(#BuildSideRules.pieces(up)).to.equal(3)
			local done, total = TierBarRules.progress(up, true)
			expect(done).to.equal(3)
			expect(total).to.equal(3)
		end)

		it("asks for the same builds as the server does", function()
			for _, isOn in { TIMED, NOW } do
				local up = find(BuildViewRules.builds({}, LEVEL2, 0, isOn), "SpaTier3")
				local item = BuildRules.item("SpaTier3", isOn) :: BuildRules.Item
				expect(table.concat(up.needs or {}, ",")).to.equal(
					table.concat(item.needs or {}, ",")
				)
			end
		end)
	end)
end
