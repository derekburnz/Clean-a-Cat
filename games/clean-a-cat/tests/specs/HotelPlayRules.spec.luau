--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HotelPlayRules = require(Shared:WaitForChild("HotelPlayRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	describe("HotelPlayRules", function()
		it("ships behind a switch that starts off, only on the walk-in plots", function()
			expect(table.find(LiveFlags.KEYS, HotelRules.PLAY_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HotelRules.PLAY_FLAG]).to.equal(true)
			local playOn = function(flag: string): boolean
				return flag == HotelRules.PLAY_FLAG
			end
			local allOff = function(_flag: string): boolean
				return false
			end
			expect(HotelRules.playHere(playOn, true)).to.equal(true)
			expect(HotelRules.playHere(playOn, false)).to.equal(false)
			expect(HotelRules.playHere(allOff, true)).to.equal(false)
			local function all(_name: string): boolean
				return true
			end
			local function onlyWing(name: string): boolean
				return name == HotelRules.WING_AREA_ASSET
			end
			expect(HotelRules.areaAsset(true, all, true, true)).to.equal(HotelRules.PLAY_AREA_ASSET)
			-- a server whose Assets lack the playroom keeps the wing
			expect(HotelRules.areaAsset(true, onlyWing, true, true)).to.equal(
				HotelRules.WING_AREA_ASSET
			)
			expect(HotelRules.areaAsset(true, all, true, false)).to.equal(
				HotelRules.WING_AREA_ASSET
			)
		end)

		it("reads the room's kinds", function()
			local kinds = HotelPlayRules.kinds("bed,tree,,toy")
			expect(#kinds).to.equal(4)
			expect(kinds[1]).to.equal("bed")
			expect(kinds[3]).to.equal("spot")
			expect(#HotelPlayRules.kinds(nil)).to.equal(0)
			expect(#HotelPlayRules.kinds(5)).to.equal(0)
		end)

		it("never puts two cats on one spot, and a cat always moves to a new spot", function()
			local claims: HotelPlayRules.Claims = {}
			local count = 6
			local random = Random.new(7)
			for round = 1, 200 do
				local key = tostring(round % 4 + 1)
				local own = HotelPlayRules.spotOf(claims, key)
				local spot = HotelPlayRules.claim(claims, count, key, random:NextNumber())
				expect(spot).to.be.ok()
				expect(spot).never.to.equal(own)
				local seen: { [string]: number } = {}
				for _, holder in claims do
					seen[holder] = (seen[holder] or 0) + 1
					expect(seen[holder]).to.equal(1)
				end
			end
			-- four cats on six spots: every cat holds one
			for k = 1, 4 do
				expect(HotelPlayRules.spotOf(claims, tostring(k))).to.be.ok()
			end
		end)

		it("keeps a cat where it is when no other spot is free", function()
			local claims: HotelPlayRules.Claims = { [1] = "1", [2] = "2" }
			expect(HotelPlayRules.claim(claims, 2, "1", 0.5)).to.equal(nil)
			expect(claims[1]).to.equal("1")
			expect(claims[2]).to.equal("2")
			-- with no spots at all nobody gets one
			expect(HotelPlayRules.claim({}, 0, "1", 0.2)).to.equal(nil)
		end)

		it("picks over the whole free list, the last spot included", function()
			local claims: HotelPlayRules.Claims = {}
			expect(HotelPlayRules.claim(claims, 5, "1", 0)).to.equal(1)
			expect(HotelPlayRules.claim(claims, 5, "2", 0.9999)).to.equal(5)
			expect(HotelPlayRules.claim(claims, 5, "3", 1)).to.equal(4)
		end)

		it("lets go of the spots of cats that left and of spots the room does not have", function()
			local claims: HotelPlayRules.Claims = { [1] = "1", [2] = "2", [9] = "3" }
			local gone = HotelPlayRules.prune(claims, 8, { ["1"] = true, ["3"] = true })
			expect(gone).to.equal(2)
			expect(claims[1]).to.equal("1")
			expect(claims[2]).to.equal(nil)
			expect(claims[9]).to.equal(nil)
		end)

		it("stays a while and walks at a steady pace", function()
			expect(HotelPlayRules.dwell("bed", 0)).to.equal(HotelPlayRules.DWELL.bed[1])
			expect(HotelPlayRules.dwell("bed", 1)).to.equal(HotelPlayRules.DWELL.bed[2])
			expect(HotelPlayRules.dwell("nope", 0)).to.equal(HotelPlayRules.DEFAULT_DWELL[1])
			expect(HotelPlayRules.moveTime(0)).to.equal(HotelPlayRules.MIN_MOVE)
			expect(HotelPlayRules.moveTime(14)).to.equal(2)
			expect(HotelPlayRules.moveTime(500)).to.equal(HotelPlayRules.MAX_MOVE)
			expect(HotelPlayRules.hop(3) > HotelPlayRules.hop(0)).to.equal(true)
		end)

		it("lines finished stays up on the check-out rug in room order", function()
			local places = HotelPlayRules.outPlaces({ 4, 1, 3 }, HotelPlayRules.OUT_SPOTS)
			expect(places[1]).to.equal(1)
			expect(places[3]).to.equal(2)
			expect(places[4]).to.equal(3)
			local tight = HotelPlayRules.outPlaces({ 1, 2, 3 }, 2)
			expect(tight[3]).to.equal(2)
		end)
	end)
end
