--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnerHeadRules = require(Shared:WaitForChild("OwnerHeadRules"))
local SettledRules = require(Shared:WaitForChild("SettledRules"))

return function()
	describe("OwnerHeadRules", function()
		it("is a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[OwnerHeadRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, OwnerHeadRules.FLAG) ~= nil).to.equal(true)
		end)

		it("floats at least MIN_LIFT up, clear of the roof, and never past MAX_LIFT", function()
			expect(OwnerHeadRules.lift(nil)).to.equal(OwnerHeadRules.MIN_LIFT)
			expect(OwnerHeadRules.lift(10)).to.equal(OwnerHeadRules.MIN_LIFT)
			expect(OwnerHeadRules.lift(40)).to.equal(40 + OwnerHeadRules.CLEAR)
			expect(OwnerHeadRules.lift(500)).to.equal(OwnerHeadRules.MAX_LIFT)
			expect(OwnerHeadRules.lift(0 / 0)).to.equal(OwnerHeadRules.MIN_LIFT)
		end)

		it("rings your own spa in gold and the others in navy", function()
			local own = OwnerHeadRules.look(true)
			local other = OwnerHeadRules.look(false)
			expect(own.ring).to.equal(OwnerHeadRules.GOLD)
			expect(own.name).to.equal(OwnerHeadRules.GOLD)
			expect(other.ring).to.equal(OwnerHeadRules.INK)
			expect(other.name).to.equal(OwnerHeadRules.WHITE)
			expect(own.ringWidth > other.ringWidth).to.equal(true)
		end)

		it("shows the display name, falls back to the user name and cuts long names", function()
			expect(OwnerHeadRules.label("Mo", "mo123")).to.equal("Mo")
			expect(OwnerHeadRules.label("", "mo123")).to.equal("mo123")
			local long = OwnerHeadRules.label("ABCDEFGHIJKLMNOPQRST", "x")
			expect(long).to.equal("ABCDEFGHIJKLM...")
			local accents = OwnerHeadRules.label("ééééééééééééééééé", "x")
			expect(utf8.len(accents)).to.equal(OwnerHeadRules.MAX_NAME + 2)
		end)

		it("gives a headshot only for a real user id", function()
			expect(OwnerHeadRules.picture(1234)).to.equal(
				"rbxthumb://type=AvatarHeadShot&id=1234&w=150&h=150"
			)
			expect(OwnerHeadRules.picture(0)).to.equal(nil)
			expect(OwnerHeadRules.picture(-1)).to.equal(nil)
			expect(OwnerHeadRules.picture(1.5)).to.equal(nil)
		end)

		it("shows a head only with the switch on, the plots placed and an owner", function()
			expect(OwnerHeadRules.shows(true, true, true)).to.equal(true)
			expect(OwnerHeadRules.shows(false, true, true)).to.equal(false)
			expect(OwnerHeadRules.shows(true, false, true)).to.equal(false)
			expect(OwnerHeadRules.shows(true, true, false)).to.equal(false)
		end)

		it("holds other players' heads back until the first goal shows (headsWait)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[OwnerHeadRules.WAIT_FLAG]).to.equal(true)
			local function calm(washed: unknown): boolean
				return SettledRules.calm(function(flag: string)
					return flag == SettledRules.CALM_FLAG
				end, washed)
			end
			-- the save not loaded yet, the tutorial, then the first cat washed
			expect(OwnerHeadRules.waits(true, false, calm(nil))).to.equal(true)
			expect(OwnerHeadRules.waits(true, false, calm(false))).to.equal(true)
			expect(OwnerHeadRules.waits(true, false, calm(true))).to.equal(false)
			-- the player's own head never waits, and the switch off changes nothing
			expect(OwnerHeadRules.waits(true, true, calm(false))).to.equal(false)
			expect(OwnerHeadRules.waits(false, false, calm(false))).to.equal(false)
		end)
	end)
end
