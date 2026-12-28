--!strict
-- QuestFinaleRules and the timings of Effects/QuestFinale (issue 4761, switch questFinale): the Main Quest's final scene
-- comes once a save, only when the tenth quest was paid, and waits for a calm moment at the player's own spa.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("QuestFinaleRules"))
	local CrateRules = require(Shared:WaitForChild("CrateRules"))
	local GuideRules = require(Shared:WaitForChild("GuideRules"))
	local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

	local function flags(off: string?): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= off
		end
	end
	local LAST = GuideRules.TEN_BASE + #GuideRules.TEN
	local LAST_ID = GuideRules.TEN[#GuideRules.TEN].id

	describe("QuestFinaleRules.starts", function()
		it("comes with the tenth quest's pay and with no other", function()
			expect(Rules.starts(nil, LAST_ID, LAST, flags())).to.equal(true)
			for i = 1, #GuideRules.TEN - 1 do
				local id = GuideRules.TEN[i].id
				expect(Rules.starts(nil, id, GuideRules.TEN_BASE + i, flags())).to.equal(false)
			end
		end)
		it("does not come from a step of the same name on an older list", function()
			for _, base in { 0, GuideRules.VARIETY_BASE } do
				expect(Rules.starts(nil, LAST_ID, base + 1, flags())).to.equal(false)
			end
		end)
		it("comes once a save", function()
			expect(Rules.starts(Rules.DUE, LAST_ID, LAST, flags())).to.equal(false)
			expect(Rules.starts(Rules.SEEN, LAST_ID, LAST, flags())).to.equal(false)
		end)
		it("needs its own switch and the ten quests", function()
			for _, off in { Rules.FLAG, GuideRules.TEN_FLAG } do
				expect(Rules.on(flags(off))).to.equal(false)
				expect(Rules.starts(nil, LAST_ID, LAST, flags(off))).to.equal(false)
				expect(Rules.due(Rules.DUE, flags(off))).to.equal(false)
			end
		end)
	end)

	describe("QuestFinaleRules.due", function()
		it("is due until it was seen, never for a save without the mark", function()
			expect(Rules.due(Rules.DUE, flags())).to.equal(true)
			expect(Rules.due(Rules.SEEN, flags())).to.equal(false)
			expect(Rules.due(nil, flags())).to.equal(false)
		end)
		it("keeps its mark through a save and a load", function()
			local save = SaveSchema.migrate(nil, 100) :: any
			expect(save.questFinale).to.equal(nil)
			for _, mark in { Rules.DUE, Rules.SEEN } do
				save.questFinale = mark
				expect((SaveSchema.migrate(save, 200) :: any).questFinale).to.equal(mark)
			end
		end)
	end)

	describe("QuestFinaleRules.track and ready", function()
		local function look(busy: string?): any
			local out: { [string]: boolean } = {}
			for _, key in { "loading", "menu", "quest", "washing", "carrying", "scene", "away" } do
				out[key] = key == busy
			end
			return out
		end
		it("waits while anything else goes on", function()
			for _, busy in
				{ "loading", "menu", "quest", "washing", "carrying", "scene", "away" }
			do
				expect(Rules.track(10, look(busy), 20)).to.equal(nil)
			end
		end)
		it("counts from the first free look and starts over after a busy one", function()
			local since = Rules.track(nil, look(), 10)
			expect(since).to.equal(10)
			expect(Rules.track(since, look(), 10.5)).to.equal(10)
			expect(Rules.ready(since, 10 + Rules.HOLD - 0.1)).to.equal(false)
			expect(Rules.ready(since, 10 + Rules.HOLD)).to.equal(true)
			expect(Rules.ready(Rules.track(since, look("menu"), 30), 40)).to.equal(false)
		end)
	end)

	describe("the crate", function()
		it("is one Royal Crate, said by the name the crate has now", function()
			expect(CrateRules.nameOf(Rules.CRATE, true, true)).to.equal("Royal Crate")
			expect(Rules.prize()).to.equal(`+1 {CrateRules.nameOf(Rules.CRATE)}`)
		end)
	end)

	describe("Effects/QuestFinale.at", function()
		local QuestFinale = require(
			game:GetService("StarterPlayer")
				:WaitForChild("StarterPlayerScripts")
				:WaitForChild("Client")
				:WaitForChild("Effects")
				:WaitForChild("QuestFinale") :: ModuleScript
		) :: any
		it("is the street, then the room with the words, about six seconds", function()
			local total = QuestFinale.total(false)
			expect(total >= 5.5 and total <= 6.5).to.equal(true)
			local first = QuestFinale.at(0, true, false)
			expect(first.shot).to.equal("front")
			expect(first.along).to.equal(0)
			expect(first.words < 0).to.equal(true)
			local cut = QuestFinale.at(QuestFinale.FRONT, true, false)
			expect(cut.shot).to.equal("room")
			expect(cut.words).to.equal(0)
			expect(QuestFinale.at(total - 0.01, true, false).done).to.equal(false)
			expect(QuestFinale.at(total, true, false).done).to.equal(true)
		end)
		it("stays on one shot with no clear room", function()
			expect(QuestFinale.at(5, false, false).shot).to.equal("front")
			expect(QuestFinale.at(5, false, false).words > 0).to.equal(true)
		end)
		it("stands still with the words at once for Reduced Motion", function()
			local a, b = QuestFinale.at(0, true, true), QuestFinale.at(4, true, true)
			expect(a.along).to.equal(b.along)
			expect(a.shot).to.equal(b.shot)
			expect(a.words).to.equal(0)
			expect(QuestFinale.at(QuestFinale.STILL, true, true).done).to.equal(true)
		end)
		it("closes in as it swings and never leaves its spread", function()
			local swing = {
				focus = Vector3.zero,
				toward = Vector3.new(0, 0, 1),
				dist = 20,
				turn = 0,
				spread = 10,
				closer = 0.1,
				step = { out = 1, up = 0.3 },
				size = Vector3.one,
			}
			local a, b = QuestFinale.eyeOf(swing, 0), QuestFinale.eyeOf(swing, 1)
			expect(b.Magnitude < a.Magnitude).to.equal(true)
			expect(a.X * b.X < 0).to.equal(true)
		end)
	end)
end
