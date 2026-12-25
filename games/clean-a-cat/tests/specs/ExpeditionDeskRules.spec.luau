--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpeditionDeskRules = require(Shared:WaitForChild("ExpeditionDeskRules"))
local ExpeditionViewRules = require(Shared:WaitForChild("ExpeditionViewRules"))

local function pet(id: number, kind: string, slot: string?): CrateRules.Pet
	return { id = id, kind = kind, star = 1, slot = slot }
end

return function()
	local kind = "Clover" -- a Common pet

	describe("ExpeditionDeskRules", function()
		it("needs both switches", function()
			expect(ExpeditionDeskRules.on(function(flag: string): boolean
				return flag ~= ExpeditionDeskRules.FLAG
			end)).to.equal(false)
		end)

		it("opens on the ring only with its own switch and the desk's", function()
			local function only(...: string): (flag: string) -> boolean
				local set = {}
				for _, flag in { ... } do
					set[flag] = true
				end
				return function(flag: string): boolean
					return set[flag] == true
				end
			end
			expect(ExpeditionDeskRules.ringOn(function(): boolean
				return true
			end)).to.equal(true)
			expect(
				ExpeditionDeskRules.ringOn(
					only("hotelExpeditions", "catHotel", "expansionDoor", "expeditionDesk")
				)
			).to.equal(false)
			expect(
				ExpeditionDeskRules.ringOn(
					only("hotelExpeditions", "catHotel", "expansionDoor", "expeditionRing")
				)
			).to.equal(false)
			expect(
				ExpeditionDeskRules.ringOn(
					only(
						"hotelExpeditions",
						"catHotel",
						"expansionDoor",
						"expeditionDesk",
						"expeditionRing"
					)
				)
			).to.equal(true)
			expect(ExpeditionDeskRules.RING_RADIUS > 0).to.equal(true)
		end)

		it("stands the adventurer only with its own switch and the desk's", function()
			local function all(but: string?): (flag: string) -> boolean
				return function(flag: string): boolean
					return flag ~= but
				end
			end
			expect(ExpeditionDeskRules.guideOn(all())).to.equal(true)
			expect(ExpeditionDeskRules.guideOn(all(ExpeditionDeskRules.GUIDE_FLAG))).to.equal(false)
			expect(ExpeditionDeskRules.guideOn(all(ExpeditionDeskRules.FLAG))).to.equal(false)
		end)

		it("shows no mark while the expeditions are closed", function()
			local view = ExpeditionViewRules.clean({ open = false, wins = {}, crews = {}, now = 0 })
			expect(ExpeditionDeskRules.markShown(view, { pet(1, kind) }, 100)).to.equal(false)
		end)

		it("shows the mark for a free slot only when a pet can go", function()
			local view = ExpeditionViewRules.clean({ open = true, wins = {}, crews = {}, now = 0 })
			expect(ExpeditionDeskRules.markShown(view, {}, 100)).to.equal(false)
			expect(ExpeditionDeskRules.markShown(view, { pet(1, kind, "player") }, 100)).to.equal(
				false
			)
			expect(ExpeditionDeskRules.markShown(view, { pet(1, kind) }, 100)).to.equal(true)
		end)

		it("shows the mark when a crew is back, even with both slots busy", function()
			local crews = {
				["1"] = { key = "easy", pets = { 1 }, startAt = 0, endsAt = 50 },
				["2"] = { key = "easy", pets = { 2 }, startAt = 0, endsAt = 500 },
			}
			local view =
				ExpeditionViewRules.clean({ open = true, wins = {}, crews = crews, now = 0 })
			local pets = { pet(1, kind), pet(2, kind), pet(3, kind) }
			expect(ExpeditionDeskRules.markShown(view, pets, 100)).to.equal(true)
			expect(ExpeditionDeskRules.markShown(view, pets, 40)).to.equal(false)
		end)
	end)
end
