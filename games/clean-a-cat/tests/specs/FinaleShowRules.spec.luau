--!strict
-- FinaleShowRules and the show's timings in Effects/QuestFinale (issue 5136, switch finaleShow): the dream spa of the
-- final scene goes up in waves, all of it before the cut inside, and the whole scene is shorter than the old one.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("FinaleShowRules"))
	local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
	local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))
	local WorkerRules = require(Shared:WaitForChild("WorkerRules"))
	local QuestFinale = require(
		game:GetService("StarterPlayer")
			:WaitForChild("StarterPlayerScripts")
			:WaitForChild("Client")
			:WaitForChild("Effects")
			:WaitForChild("QuestFinale") :: ModuleScript
	) :: any

	describe("FinaleShowRules", function()
		it("brings Level 2's pieces, then Level 3's, then the sign", function()
			expect(Rules.waveOf(nil)).to.equal(nil)
			expect(Rules.waveOf(1)).to.equal(nil)
			expect(Rules.waveOf(2)).to.equal(1)
			expect(Rules.waveOf(SpaTierRules.MAX)).to.equal(2)
			expect(Rules.SIGN_WAVE).to.equal(Rules.WAVES)
		end)
		it("has every wave down before the cut", function()
			for wave = 1, Rules.WAVES do
				expect(Rules.fall(wave, 0)).to.equal(nil)
				expect(Rules.fall(wave, Rules.STREET - 0.2)).to.equal(1)
			end
			expect(Rules.fall(2, Rules.FIRST + 0.01)).to.equal(nil)
		end)
		it("hops between the floor and one", function()
			for index = 1, 10 do
				for t = 0, 4, 0.05 do
					local up = Rules.hop(index, t)
					expect(up >= 0 and up <= 1).to.equal(true)
				end
			end
		end)
		it("names real looks and a cat for every helper", function()
			for _, id in Rules.LOOKS do
				expect(PassWearRules.asset(PassWearRules.THEME, id) ~= nil).to.equal(true)
			end
			expect(#Rules.STAND_CATS).to.equal(#WorkerRules.IDS)
			expect(Rules.HELPERS).to.equal(#WorkerRules.IDS)
		end)
	end)

	describe("Effects/QuestFinale.at with the show", function()
		local total = Rules.STREET + Rules.ROOM
		it("is shorter than the scene it replaces", function()
			expect(total < QuestFinale.total(false)).to.equal(true)
			expect(QuestFinale.at(total - 0.01, false, false, true).done).to.equal(false)
			expect(QuestFinale.at(total, false, false, true).done).to.equal(true)
		end)
		it("has the words with the cut inside, and time left once Skip works", function()
			expect(QuestFinale.at(0, false, false, true).shot).to.equal("front")
			local cut = QuestFinale.at(Rules.STREET, false, false, true)
			expect(cut.shot).to.equal("room")
			expect(cut.words).to.equal(0)
			expect(QuestFinale.SKIP_AFTER >= 3 and QuestFinale.SKIP_AFTER < total).to.equal(true)
		end)
		it("is one still picture of the inside for Reduced Motion", function()
			local a, b = QuestFinale.at(0, false, true, true), QuestFinale.at(3, false, true, true)
			expect(a.shot).to.equal("room")
			expect(a.along).to.equal(b.along)
			expect(a.words).to.equal(0)
			expect(QuestFinale.at(QuestFinale.STILL, false, true, true).done).to.equal(true)
		end)
	end)
end
