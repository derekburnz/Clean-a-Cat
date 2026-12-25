--!strict
-- JoinHold (issue 4535, switch readyFirst): a joining player's events wait for their client.
return function()
	local JoinHold = require(game:GetService("ServerScriptService").Server.Util.JoinHold)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)

	-- A hold whose sends land in `sent`; `pass(most)` runs its timers, the first `most` of them or all.
	local function made(): (any, { { any } }, (most: number?) -> ())
		local sent: { { any } } = {}
		local timers: { () -> () } = {}
		local hold = JoinHold.new(function(key: string, name: string, ...: any)
			table.insert(sent, { key, name, ... })
		end, function(_seconds: number, fn: () -> ())
			table.insert(timers, fn)
		end)
		return hold,
			sent,
			function(most: number?)
				for index, fn in timers do
					if index <= (most or math.huge) then
						fn()
					end
				end
			end
	end

	describe("JoinHold (readyFirst, issue 4535)", function()
		it("ships behind a switch that starts off, with its remote listed", function()
			expect(LiveFlags.OFF_BY_DEFAULT[JoinHold.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, JoinHold.REMOTE)).to.be.ok()
		end)

		it("keeps every send until the client is ready, then sends them in order", function()
			local hold, sent = made()
			expect(hold:take("Ann", true, "Builds", 1)).to.equal(true)
			expect(hold:take("Ann", true, "Pets", nil, 2)).to.equal(true)
			expect(#sent).to.equal(0)
			hold:free("Ann")
			expect(#sent).to.equal(2)
			expect(sent[1][2]).to.equal("Builds")
			expect(sent[1][3]).to.equal(1)
			expect(sent[2][2]).to.equal("Pets")
			expect(sent[2][3]).to.equal(nil)
			expect(sent[2][4]).to.equal(2)
			expect(hold:take("Ann", true, "Builds", 3)).to.equal(false)
			hold:free("Ann") -- a second word from the client sends nothing again
			expect(#sent).to.equal(2)
		end)

		it("sends each table as it was when it was sent", function()
			local hold, sent = made()
			local builds = { station = { item = "Dryer" } }
			hold:take("Ann", true, "Builds", builds)
			builds.station.item = "SecondTub"
			hold:free("Ann")
			expect(sent[1][3].station.item).to.equal("Dryer")
		end)

		it("keeps nothing for a client that was ready first, or with the switch off", function()
			local hold = made()
			hold:free("Ann")
			expect(hold:take("Ann", true, "Builds")).to.equal(false)
			expect(hold:take("Bea", false, "Builds")).to.equal(false)
			expect(hold:waiting("Bea")).to.equal(false)
		end)

		it("keeps the order when the switch goes off while a player waits", function()
			local hold, sent = made()
			hold:take("Ann", true, "Builds", 1)
			expect(hold:take("Ann", false, "Builds", 2)).to.equal(true)
			hold:free("Ann")
			expect(sent[1][3]).to.equal(1)
			expect(sent[2][3]).to.equal(2)
		end)

		it("sends all of it after the time limit when the client never says a word", function()
			local hold, sent, pass = made()
			hold:take("Ann", true, "Builds", 1)
			pass()
			expect(#sent).to.equal(1)
			expect(hold:take("Ann", true, "Builds", 2)).to.equal(false)
		end)

		it("forgets a player who left, so an old timer never frees their next visit", function()
			local hold, sent, pass = made()
			hold:take("Ann", true, "Builds", 1)
			hold:forget("Ann")
			hold:take("Ann", true, "Builds", 2)
			pass(1) -- the first visit's timer
			expect(#sent).to.equal(0)
			hold:free("Ann")
			expect(#sent).to.equal(1)
			expect(sent[1][3]).to.equal(2)
		end)
	end)
end
