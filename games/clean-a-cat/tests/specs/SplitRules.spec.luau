--!strict
return function()
	local SplitRules = require(game:GetService("ReplicatedStorage").Shared.SplitRules)

	local function switches(on: { string }): (key: string) -> boolean
		return function(key: string): boolean
			return table.find(on, key) ~= nil
		end
	end

	describe("SplitRules (issue 1398)", function()
		it("puts a user id in A for a last digit 0 to 4 and B for 5 to 9", function()
			expect(SplitRules.group(1230)).to.equal("A")
			expect(SplitRules.group(1234)).to.equal("A")
			expect(SplitRules.group(1235)).to.equal("B")
			expect(SplitRules.group(1239)).to.equal("B")
			expect(SplitRules.group(-7)).to.equal("B") -- Studio test players have negative ids
		end)

		it("holds out a tens digit 0 only for the first week", function()
			local week = SplitRules.HOLDOUT_SECONDS
			expect(SplitRules.inHoldout(1203, 1000, 1000)).to.equal(true)
			expect(SplitRules.inHoldout(1203, 1000, 1000 + week - 1)).to.equal(true)
			expect(SplitRules.inHoldout(1203, 1000, 1000 + week)).to.equal(false)
			expect(SplitRules.inHoldout(1213, 1000, 1000)).to.equal(false)
		end)

		it("runs nothing while the master switch is off", function()
			expect(#SplitRules.running(switches({ "splitStarterLook", "splitShowHow" }))).to.equal(
				0
			)
		end)

		it("runs at most one split per step, the first listed", function()
			local running = SplitRules.running(
				switches({ "splitTests", "splitStarterLook", "splitStarterClock", "splitShowHow" })
			)
			expect(#running).to.equal(2)
			expect(running[1].name).to.equal("starter_look")
			expect(running[2].name).to.equal("show_how")
			local alone = SplitRules.running(switches({ "splitTests", "splitStarterClock" }))
			expect(#alone).to.equal(1)
			expect(alone[1].name).to.equal("starter_clock")
		end)

		it("turns a split feature on only for its group", function()
			local isOn = switches({ "splitTests", "splitShowHow" })
			expect(SplitRules.answer("washShowHow", true, "B", false, isOn)).to.equal(true)
			expect(SplitRules.answer("washShowHow", true, "A", false, isOn)).to.equal(false)
			-- a switch no running split names keeps the store's answer
			expect(SplitRules.answer("starterStrip", true, "A", false, isOn)).to.equal(true)
		end)

		it("never turns on a switch the store has off", function()
			local isOn = switches({ "splitTests", "splitShowHow" })
			expect(SplitRules.answer("washShowHow", false, "B", false, isOn)).to.equal(false)
			expect(SplitRules.answer("washShowHow", false, "A", true, isOn)).to.equal(false)
		end)

		it("changes nothing while the master switch is off", function()
			local isOn = switches({ "splitShowHow", "holdout" })
			expect(SplitRules.answer("washShowHow", true, "A", true, isOn)).to.equal(true)
		end)

		it("ignores a later split on a step that is taken", function()
			local isOn = switches({ "splitTests", "splitStarterLook", "splitStarterClock" })
			expect(SplitRules.answer("starterNoClock", true, "A", false, isOn)).to.equal(true)
			expect(SplitRules.answer("starterStrip", true, "A", false, isOn)).to.equal(false)
		end)

		it("tags a player with their group, H when held out, nil while off", function()
			expect(SplitRules.tag("A", false, switches({}))).to.equal(nil)
			expect(SplitRules.tag(nil, false, switches({ "splitTests" }))).to.equal(nil)
			expect(SplitRules.tag("B", false, switches({ "splitTests" }))).to.equal("B")
			expect(SplitRules.tag("B", true, switches({ "splitTests" }))).to.equal("B")
			expect(SplitRules.tag("B", true, switches({ "splitTests", "holdout" }))).to.equal("H")
		end)

		it("splits only real, off-by-default switches", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			for _, test in SplitRules.TESTS do
				expect(table.find(LiveFlags.KEYS, test.flag) ~= nil).to.equal(true)
				expect(LiveFlags.OFF_BY_DEFAULT[test.switch]).to.equal(true)
				expect(test.onIn == "A" or test.onIn == "B").to.equal(true)
			end
			expect(LiveFlags.OFF_BY_DEFAULT[SplitRules.FLAG]).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[SplitRules.HOLDOUT_FLAG]).to.equal(true)
		end)

		-- Derek, 2026-12-03: "turn off all A/B or split testing not needed for now". tools/opencloud/flags.sh never
		-- turns a switch named split<Name> (or holdout) on by itself in dev, so every split's switch must carry the
		-- name, and no other switch may.
		it(
			"names every split's own switch split<Name>, so the dev publish leaves it off",
			function()
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				local own: { [string]: boolean } =
					{ [SplitRules.FLAG] = true, [SplitRules.HOLDOUT_FLAG] = true }
				expect(string.match(SplitRules.FLAG, "^split%u") ~= nil).to.equal(true)
				expect(SplitRules.HOLDOUT_FLAG).to.equal("holdout")
				for _, test in SplitRules.TESTS do
					expect(string.match(test.switch, "^split%u") ~= nil).to.equal(true)
					expect(string.match(test.flag, "^split%u")).to.equal(nil) -- the feature itself is not a split switch
					own[test.switch] = true
				end
				for _, key in LiveFlags.KEYS do
					if string.match(key, "^split%u") or key == "holdout" then
						expect(own[key]).to.equal(true)
					end
				end
			end
		)
	end)
end
