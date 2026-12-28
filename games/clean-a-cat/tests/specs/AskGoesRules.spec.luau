--!strict
return function()
	local AskGoesRules = require(game:GetService("ReplicatedStorage").Shared.AskGoesRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	-- The seconds until the card goes, with `look(at)` = in sight, covered at each look; nil when it never does.
	local function goesAt(look: (at: number) -> (boolean, boolean)): number?
		local seen, at = 0, 0
		while at < 600 do
			at += AskGoesRules.EVERY
			local inSight, covered = look(at)
			seen = AskGoesRules.count(seen, AskGoesRules.EVERY, inSight, covered)
			if AskGoesRules.over(seen) then
				return at
			end
		end
		return nil
	end

	describe("AskGoesRules", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, AskGoesRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[AskGoesRules.FLAG]).to.equal(true)
		end)

		it("goes after 20 seconds in sight", function()
			expect(goesAt(function()
				return true, false
			end)).to.equal(20)
		end)

		it("does not count seconds out of sight or covered", function()
			expect(goesAt(function(at)
				return at <= 10 or at > 70, false -- a minute's wash in the middle
			end)).to.equal(80)
			expect(goesAt(function(at)
				return true, at > 5 and at <= 35
			end)).to.equal(50)
			expect(goesAt(function()
				return false, false
			end)).to.equal(nil)
			expect(goesAt(function()
				return true, true
			end)).to.equal(nil)
		end)
	end)
end
