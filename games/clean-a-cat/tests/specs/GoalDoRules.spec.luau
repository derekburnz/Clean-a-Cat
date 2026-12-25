--!strict
-- GoalDoRules (switch arrowGate, issue 4607): no goal arrow at a window with nothing to do in it.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("GoalDoRules"))
	local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
	local CrateRules = require(Shared:WaitForChild("CrateRules"))
	local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))

	type Set = {
		get: { [string]: unknown }?,
		row: Rules.Row?,
		pets: { CrateRules.Pet }?,
		away: { [number]: boolean }?,
		reward: boolean?,
		now: number?,
	}
	local function facts(set: Set): Rules.Facts
		return {
			get = function(name: string): unknown
				return if set.get then set.get[name] else nil
			end,
			row = function(_kind: string, _id: string): Rules.Row?
				return set.row
			end,
			pets = function(): { CrateRules.Pet }
				return set.pets or {}
			end,
			away = function(): { [number]: boolean }
				return set.away or {}
			end,
			indexReward = function(): boolean
				return set.reward == true
			end,
			serverNow = function(): number
				return set.now or 0
			end,
		}
	end
	local function pets(count: number): { CrateRules.Pet }
		local kind = "Clover"
		assert(CrateRules.rarityOf(kind) ~= nil, "no such pet kind")
		local out: { CrateRules.Pet } = {}
		for id = 1, count do
			table.insert(out, { id = id, kind = kind, star = 1 })
		end
		return out
	end

	describe("GoalDoRules.can", function()
		it(
			"a build: only a row that is for sale with a free builder, or ready for its tap",
			function()
				local function row(state: string, busy: boolean?): boolean
					return Rules.can("hotel", facts({ row = { state = state, busy = busy } }))
				end
				expect(row("buy")).to.equal(true)
				expect(row("ready")).to.equal(true)
				expect(row("buy", true)).to.equal(false)
				expect(row("locked")).to.equal(false)
				expect(row("running")).to.equal(false)
				expect(row("done")).to.equal(false)
			end
		)
		it("a row not known yet or at its top level", function()
			expect(Rules.can("sponge2", facts({}))).to.equal(true)
			expect(Rules.can("sponge2", facts({ row = { state = "buy", maxed = true } }))).to.equal(
				false
			)
		end)
		it("a helper: Hire while not hired, Level up once hired", function()
			local hired = facts({ get = { WorkerLevel_Jo = 1 } })
			expect(Rules.can("hireJo", facts({}))).to.equal(true)
			expect(Rules.can("hireJo", hired)).to.equal(false)
			expect(Rules.can("joLevel2", facts({}))).to.equal(false)
			expect(Rules.can("joLevel2", hired)).to.equal(true)
		end)
		it("a play gift: only once its time has come and it is not taken", function()
			local first = PlayGiftRules.steps()[1].at
			local function at(seconds: number, got: number): boolean
				return Rules.can(
					"playGift",
					facts({
						get = {
							[PlayGiftRules.START_ATTRIBUTE] = 1000,
							[PlayGiftRules.GOT_ATTRIBUTE] = got,
						},
						now = 1000 + seconds,
					})
				)
			end
			expect(Rules.can("playGift", facts({}))).to.equal(false)
			expect(at(first - 1, 0)).to.equal(false)
			expect(at(first, 0)).to.equal(true)
			expect(at(first, 1)).to.equal(false)
		end)
		it("a check in and an Index reward: only while one waits", function()
			expect(Rules.can("checkin", facts({}))).to.equal(false)
			expect(Rules.can("checkin", facts({ get = { [CheckinRules.READY_ATTRIBUTE] = 2 } }))).to.equal(
				true
			)
			expect(Rules.can("indexClaim", facts({}))).to.equal(false)
			expect(Rules.can("indexClaim", facts({ reward = true }))).to.equal(true)
		end)
		it("a pet for Jo: needs Jo and a pet at home", function()
			local jo: { [string]: unknown } = { WorkerLevel_Jo = 1 }
			expect(Rules.can("petJo", facts({ get = jo }))).to.equal(false)
			expect(Rules.can("petJo", facts({ pets = pets(1) }))).to.equal(false)
			expect(Rules.can("petJo", facts({ get = jo, pets = pets(1) }))).to.equal(true)
			expect(Rules.can("petJo", facts({ get = jo, pets = pets(1), away = { [1] = true } }))).to.equal(
				false
			)
		end)
		it("a fuse: needs three alike at home", function()
			expect(Rules.can("fuse1", facts({ pets = pets(2) }))).to.equal(false)
			expect(Rules.can("fuse1", facts({ pets = pets(3) }))).to.equal(true)
			expect(Rules.can("fuse1", facts({ pets = pets(3), away = { [2] = true } }))).to.equal(
				false
			)
		end)
		it("a crate: only with one held", function()
			local held: { [string]: unknown } =
				{ [CrateRules.CRATE_ATTRIBUTE_PREFIX .. CrateRules.KINDS[1]] = 1 }
			expect(Rules.can("crate1", facts({}))).to.equal(false)
			expect(Rules.can("crate1", facts({ get = held }))).to.equal(true)
			expect(Rules.can("crates3", facts({ get = held }))).to.equal(true)
		end)
		it("every other goal, and none", function()
			expect(Rules.can("wash2", facts({}))).to.equal(true)
			expect(Rules.can(nil, facts({}))).to.equal(true)
		end)
	end)
end
