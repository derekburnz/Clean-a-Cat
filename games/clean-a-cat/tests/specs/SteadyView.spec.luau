--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local SteadyView = require(Client:WaitForChild("Effects"):WaitForChild("SteadyView")) :: any
	local StepsFinishRules = require(Shared:WaitForChild("StepsFinishRules"))
	local WashFinalRules = require(Shared:WaitForChild("WashFinalRules"))
	local WashWaitRules = require(Shared:WaitForChild("WashWaitRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

	local TURN_SECONDS = 0.5 -- ScrubController's TURN_TWEEN
	local FRAME = 1 / 60

	-- The way a camera looks after turning `degrees` about the up axis from looking along -Z.
	local function lookAt(degrees: number): Vector3
		local turn = math.rad(degrees)
		return Vector3.new(math.sin(turn), 0, -math.cos(turn))
	end

	-- A claw step that opens `opensAt` seconds after the shake that ends the step before, on a cat whose turns run
	-- over `turns` (each { from, to } in seconds from that shake). Asks as ScrubController does: once when the step
	-- opens, then once a frame from the follow while the wait runs. Returns the seconds from the shake at which the
	-- close-up is taken, and how many times it was taken while he still turned.
	local function clawStep(opensAt: number, turns: { { number } }): (number, number)
		local wait = SteadyView.newWait()
		local cat = {}
		local function turning(at: number): boolean
			for _, turn in turns do
				if at >= turn[1] and at < turn[2] then
					return true
				end
			end
			return false
		end
		local midTurn = 0
		local at = opensAt
		if not SteadyView.look(wait, cat, turning(at), false, at) then
			return at, if turning(at) then 1 else 0
		end
		for _ = 1, 600 do
			at += FRAME
			if not SteadyView.look(wait, cat, turning(at), true, at) then
				if turning(at) then
					midTurn += 1
				end
				return at, midTurn
			end
		end
		return math.huge, midTurn
	end

	describe("viewSteady (issue 4011)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, SteadyView.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SteadyView.FLAG]).to.equal(true)
		end)
	end)

	describe("viewSteady same view", function()
		local at = Vector3.new(4, 6, 9)

		it("takes a shot asked for again as the same view", function()
			expect(SteadyView.same(at, lookAt(0), at, lookAt(0))).to.equal(true)
		end)

		it("takes a shot a hair off as the same view", function()
			local near = at + Vector3.new(0.05, 0.02, -0.04)
			expect(SteadyView.same(at, lookAt(0), near, lookAt(0.2))).to.equal(true)
		end)

		it("moves for a shot past the same distance the claw close-up follows at", function()
			expect(SteadyView.MOVE).to.be.near(StepsFinishRules.REFRAME, 1e-6)
			local far = at + Vector3.new(SteadyView.MOVE + 0.01, 0, 0)
			expect(SteadyView.same(at, lookAt(0), far, lookAt(0))).to.equal(false)
			local close = at + Vector3.new(SteadyView.MOVE - 0.01, 0, 0)
			expect(SteadyView.same(at, lookAt(0), close, lookAt(0))).to.equal(true)
		end)

		it("moves for a shot that looks another way", function()
			local over, under = SteadyView.TURN + 0.1, SteadyView.TURN - 0.1
			expect(SteadyView.same(at, lookAt(0), at, lookAt(over))).to.equal(false)
			expect(SteadyView.same(at, lookAt(0), at, lookAt(under))).to.equal(true)
			expect(SteadyView.same(at, lookAt(0), at, lookAt(180))).to.equal(false)
		end)

		it("moves from the empty tub's shot to a cat's own (1.5 studs back and more)", function()
			local back = at + Vector3.new(0, 0, 1.5)
			expect(SteadyView.same(at, lookAt(0), back, lookAt(0))).to.equal(false)
		end)

		it("does not care which way the looks' lengths run", function()
			expect(SteadyView.same(at, lookAt(0) * 3, at, lookAt(0) * 0.2)).to.equal(true)
		end)

		it("never takes a bad number as the same view", function()
			local nan = Vector3.new(0 / 0, 0, 0)
			expect(SteadyView.same(nan, lookAt(0), at, lookAt(0))).to.equal(false)
			expect(SteadyView.same(at, lookAt(0), nan, lookAt(0))).to.equal(false)
			expect(SteadyView.same(at, nan, at, lookAt(0))).to.equal(false)
			expect(SteadyView.same(at, lookAt(0), at, nan)).to.equal(false)
			expect(SteadyView.same(at, Vector3.zero, at, lookAt(0))).to.equal(false)
			expect(SteadyView.same(at, lookAt(0), at, Vector3.zero)).to.equal(false)
		end)
	end)

	describe("viewSteady claw close-up wait", function()
		it("waits while he turns and for a few looks after", function()
			expect(SteadyView.waits(true, 0, 0)).to.equal(true)
			expect(SteadyView.waits(true, 99, 0.4)).to.equal(true)
			expect(SteadyView.waits(false, 0, 0.4)).to.equal(true)
			expect(SteadyView.waits(false, SteadyView.QUIET - 1, 0.4)).to.equal(true)
			expect(SteadyView.waits(false, SteadyView.QUIET, 0.4)).to.equal(false)
		end)

		it("never waits past its limit, also on a bad clock", function()
			expect(SteadyView.waits(true, 0, SteadyView.WAIT_MOST)).to.equal(false)
			expect(SteadyView.waits(true, 0, SteadyView.WAIT_MOST + 5)).to.equal(false)
			expect(SteadyView.waits(true, 0, 0 / 0)).to.equal(false)
		end)

		it("frames a cat who stands at once, as before", function()
			local at, midTurn = clawStep(WashWaitRules.SHAKE_LOCK, {})
			expect(at).to.be.near(WashWaitRules.SHAKE_LOCK, 1e-6)
			expect(midTurn).to.equal(0)
		end)

		it("takes the shot after the turn back, not a third of the way through it", function()
			-- the shake turns him back over TURN_SECONDS; with shakeQuick the claws open SHAKE_LOCK into it
			expect(WashWaitRules.SHAKE_LOCK < TURN_SECONDS).to.equal(true)
			local at, midTurn = clawStep(WashWaitRules.SHAKE_LOCK, { { 0, TURN_SECONDS } })
			expect(midTurn).to.equal(0)
			expect(at >= TURN_SECONDS).to.equal(true)
			-- and soon after: a few frames, well inside the time taps are forgiven for
			expect(at <= TURN_SECONDS + (SteadyView.QUIET + 1) * FRAME).to.equal(true)
			expect(at - WashWaitRules.SHAKE_LOCK < WashFinalRules.SETTLE).to.equal(true)
		end)

		it("waits out a turn that waited for another (one frame apart)", function()
			-- a side turn still ran when the shake asked for the turn back: the second starts a frame after the first
			local first = 0.4
			local second = first + FRAME
			local at, midTurn = clawStep(
				WashWaitRules.SHAKE_LOCK,
				{ { -0.1, first }, { second, second + TURN_SECONDS } }
			)
			expect(midTurn).to.equal(0)
			expect(at >= second + TURN_SECONDS).to.equal(true)
			expect(at <= second + TURN_SECONDS + (SteadyView.QUIET + 1) * FRAME).to.equal(true)
		end)

		it("takes the shot anyway when a turn never ends", function()
			local at = clawStep(WashWaitRules.SHAKE_LOCK, { { 0, 100 } })
			expect(at >= WashWaitRules.SHAKE_LOCK + SteadyView.WAIT_MOST - FRAME).to.equal(true)
			expect(at <= WashWaitRules.SHAKE_LOCK + SteadyView.WAIT_MOST + 2 * FRAME).to.equal(true)
			-- two turns back to back fit inside the limit
			expect(SteadyView.WAIT_MOST > 2 * TURN_SECONDS + 0.25).to.equal(true)
		end)

		it("counts only the follow's looks, not a clipped paw's ask", function()
			local wait = SteadyView.newWait()
			local cat = {}
			expect(SteadyView.look(wait, cat, true, false, 0)).to.equal(true)
			for index = 1, 10 do
				-- the step's own asks (a paw clipped) while he stands: not counted
				expect(SteadyView.look(wait, cat, false, false, index * FRAME)).to.equal(true)
			end
			expect(wait.quiet).to.equal(0)
			for index = 1, SteadyView.QUIET - 1 do
				local at = 0.2 + index * FRAME
				expect(SteadyView.look(wait, cat, false, true, at)).to.equal(true)
			end
			expect(SteadyView.look(wait, cat, false, true, 0.3)).to.equal(false)
			expect(wait.waiting).to.equal(false)
		end)

		it("starts over when he turns again mid wait", function()
			local wait = SteadyView.newWait()
			local cat = {}
			expect(SteadyView.look(wait, cat, true, false, 0)).to.equal(true)
			expect(SteadyView.look(wait, cat, false, true, 0.1)).to.equal(true)
			expect(SteadyView.look(wait, cat, false, true, 0.12)).to.equal(true)
			expect(wait.quiet).to.equal(2)
			expect(SteadyView.look(wait, cat, true, true, 0.14)).to.equal(true)
			expect(wait.quiet).to.equal(0)
		end)

		it("drops a wait left over from another cat", function()
			local wait = SteadyView.newWait()
			local first, second = {}, {}
			expect(SteadyView.look(wait, first, true, false, 0)).to.equal(true)
			-- the visit ended mid wait; the next cat's claw step opens much later while he turns
			expect(SteadyView.look(wait, second, true, false, 60)).to.equal(true)
			expect(wait.since).to.equal(60)
			-- and one who stands is framed at once
			local third = {}
			expect(SteadyView.look(wait, third, false, false, 120)).to.equal(false)
		end)

		it("starts afresh on the same cat when its step was dropped mid wait", function()
			local wait = SteadyView.newWait()
			local cat = {}
			expect(SteadyView.look(wait, cat, true, false, 0)).to.equal(true)
			expect(SteadyView.look(wait, cat, true, true, FRAME)).to.equal(true)
			-- nothing asked for 30 s (the step was put back later): he turns again as it opens, and it waits again
			expect(SteadyView.look(wait, cat, true, false, 30)).to.equal(true)
			expect(wait.since).to.equal(30)
			expect(SteadyView.look(wait, cat, true, true, 30 + FRAME)).to.equal(true)
			-- a wait asked about every frame is never taken as left behind
			expect(FRAME * 4 < SteadyView.STALE).to.equal(true)
		end)
	end)
end
