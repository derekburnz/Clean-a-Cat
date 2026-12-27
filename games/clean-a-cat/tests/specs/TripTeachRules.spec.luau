--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpeditionViewRules = require(Shared:WaitForChild("ExpeditionViewRules"))
local TripTeachRules = require(Shared:WaitForChild("TripTeachRules"))

local NOW = 10_000

local function pet(id: number, slot: string?): CrateRules.Pet
	return { id = id, kind = "Clover", star = 1, slot = slot } -- a Common pet
end

local function view(
	crews: { [string]: any }?,
	wins: { [string]: number }?
): ExpeditionViewRules.View
	return ExpeditionViewRules.clean({
		open = true,
		wins = wins or {},
		crews = crews or {},
		now = NOW,
	})
end

local function crew(endsAt: number): any
	return { key = "easy", pets = { 1 }, startAt = endsAt - 600, endsAt = endsAt }
end

-- A save with the hotel open, a spare pet, the window shut and the player free; `change` sets what a case differs in.
local function facts(change: { [string]: any }?): TripTeachRules.Facts
	local out: any = {
		on = true,
		hints = true,
		seen = {},
		view = view(),
		pets = { pet(1), pet(2) },
		now = NOW,
		window = false,
		page = nil,
		canStart = false,
		stand = true,
		free = true,
	}
	for key, value in change or {} do
		out[key] = value
	end
	return out
end

return function()
	describe("TripTeachRules", function()
		it("needs its switch, the board's, the check-in's and the expeditions'", function()
			local function all(but: string?): (flag: string) -> boolean
				return function(flag: string): boolean
					return flag ~= but
				end
			end
			expect(TripTeachRules.on(all())).to.equal(true)
			for _, flag in
				{ "tripOnce", "expeditionBoard", "expeditionDesk", "hotelExpeditions", "catHotel" }
			do
				expect(TripTeachRules.on(all(flag))).to.equal(false)
			end
		end)

		it("keeps its mark in the save's list", function()
			expect(table.find(BubbleRules.MARKS, TripTeachRules.MARK)).to.be.ok()
			expect(table.find(BubbleRules.IDS, TripTeachRules.MARK)).to.be.ok()
			expect(table.find(BubbleRules.MARKS, TripTeachRules.STAND_MARK)).to.be.ok()
		end)

		it("points at the check-in only while its arrow is due and the player is free", function()
			expect(TripTeachRules.step(facts())).to.equal("stand")
			expect(TripTeachRules.step(facts({ free = false }))).to.equal("none")
			expect(TripTeachRules.step(facts({ stand = false }))).to.equal("none")
		end)

		it(
			"shows nothing with the switch or Hints off, before the save loads or the hotel opens",
			function()
				expect(TripTeachRules.step(facts({ on = false }))).to.equal("none")
				expect(TripTeachRules.step(facts({ hints = false }))).to.equal("none")
				local unloaded = facts()
				unloaded.seen = nil
				expect(TripTeachRules.step(unloaded)).to.equal("none")
				local shut =
					facts({ view = ExpeditionViewRules.clean({ open = false, now = NOW }) })
				expect(TripTeachRules.step(shut)).to.equal("none")
			end
		)

		it("is over for good with the mark or an earlier win", function()
			expect(TripTeachRules.step(facts({ seen = { [TripTeachRules.MARK] = true } }))).to.equal(
				"none"
			)
			expect(TripTeachRules.step(facts({ view = view(nil, { easy = 1 }) }))).to.equal("none")
			expect(TripTeachRules.taught(view(), {})).to.equal(false)
			expect(TripTeachRules.taught(view(nil, { easy = 0 }), {})).to.equal(false)
		end)

		it("shows nothing when no pet can go", function()
			expect(TripTeachRules.step(facts({ pets = {} }))).to.equal("none")
			expect(TripTeachRules.step(facts({ pets = { pet(1, "player") } }))).to.equal("none")
		end)

		it("points at one button per page of the window", function()
			expect(TripTeachRules.step(facts({ window = true, page = "board" }))).to.equal("easy")
			expect(TripTeachRules.step(facts({ window = true, page = "crew" }))).to.equal("fill")
			expect(TripTeachRules.step(facts({ window = true, page = "crew", canStart = true }))).to.equal(
				"send"
			)
			expect(TripTeachRules.step(facts({ window = true, page = "result" }))).to.equal("none")
			-- the old window, with no board page: nothing to point at
			expect(TripTeachRules.step(facts({ window = true }))).to.equal("none")
		end)

		it("waits while the crew is out", function()
			local out = view({ ["1"] = crew(NOW + 300) })
			expect(TripTeachRules.step(facts({ view = out }))).to.equal("none")
			expect(TripTeachRules.step(facts({ view = out, window = true, page = "board" }))).to.equal(
				"none"
			)
		end)

		it("points at Collect once the crew is back, and at nothing outside the window", function()
			local back = view({ ["1"] = crew(NOW - 1) })
			expect(TripTeachRules.step(facts({ view = back }))).to.equal("none")
			expect(TripTeachRules.step(facts({ view = back, free = false }))).to.equal("none")
			expect(TripTeachRules.step(facts({ view = back, window = true, page = "board" }))).to.equal(
				"collect"
			)
			expect(TripTeachRules.step(facts({ view = back, window = true, page = "crew" }))).to.equal(
				"none"
			)
			-- with no pet left at home too
			expect(
				TripTeachRules.step(
					facts({ view = back, pets = {}, window = true, page = "board" })
				)
			).to.equal("collect")
		end)

		-- the states a server sends, one after the other, with this client's switches on or not
		local function unlock(states: { { open: boolean, on: boolean } }): TripTeachRules.Unlock
			local at: TripTeachRules.Unlock = "unknown"
			for _, state in states do
				at = TripTeachRules.unlock(at, state.open, state.on)
			end
			return at
		end
		local SHUT, OPEN = { open = false, on = true }, { open = true, on = true }

		it("knows a hotel opened in this session from one that was there at the join", function()
			expect(unlock({})).to.equal("unknown")
			expect(unlock({ SHUT })).to.equal("shut")
			expect(unlock({ SHUT, SHUT, OPEN })).to.equal("now")
			expect(unlock({ SHUT, OPEN, OPEN })).to.equal("now")
			-- a rejoin (Derek 2026-12-27: "issue on rejoin where it always points to expedition room")
			expect(unlock({ OPEN })).to.equal("old")
			expect(unlock({ OPEN, SHUT, OPEN })).to.equal("old")
			-- a rejoin on a new server: "not open" until it has read its switches is no unlock
			expect(unlock({ { open = false, on = false }, OPEN })).to.equal("old")
		end)

		it("shows the arrow over the check-in once, never on a rejoin", function()
			local due = TripTeachRules.standDue
			expect(due("now", {}, false, false, 0)).to.equal(true)
			for _, was in { "unknown", "shut", "old" } :: { TripTeachRules.Unlock } do
				expect(due(was, {}, false, false, 0)).to.equal(false)
			end
			expect(due("now", nil, false, false, 0)).to.equal(false)
			-- shown before (the save's mark), but the one that began in this session goes on
			local marked = { [TripTeachRules.STAND_MARK] = true }
			expect(due("now", marked, false, false, 0)).to.equal(false)
			expect(due("now", marked, true, false, 5)).to.equal(true)
			-- over once the window opened or its time is up
			expect(due("now", marked, true, true, 5)).to.equal(false)
			expect(due("now", marked, true, false, TripTeachRules.STAND_SECONDS)).to.equal(false)
		end)
	end)
end
