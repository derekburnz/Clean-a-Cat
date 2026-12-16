--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local CalmCardRules = require(Shared:WaitForChild("CalmCardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapPickRules = require(Shared:WaitForChild("RecapPickRules"))
local RecapPickWideRules = require(Shared:WaitForChild("RecapPickWideRules"))

local function flags(names: { string }): (name: string) -> boolean
	local on: { [string]: boolean } = {}
	for _, name in names do
		on[name] = true
	end
	return function(name: string): boolean
		return on[name] == true
	end
end

local function allOff(_name: string): boolean
	return false
end

return function()
	describe("RecapPickWideRules", function()
		it("is a new switch, off by default (issue 3212, a first session change)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[RecapPickWideRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, RecapPickWideRules.FLAG) ~= nil).to.equal(true)
			expect(table.find(LiveFlags.KEYS, RecapPickWideRules.CALM_FLAG) ~= nil).to.equal(true)
		end)

		it(
			"puts faces in the card only with its switch, recapPick and all it needs, and recapCalm",
			function()
				local names =
					{ RecapPickWideRules.FLAG, RecapPickWideRules.CALM_FLAG, RecapPickRules.FLAG }
				for _, name in RecapPickRules.NEEDS do
					table.insert(names, name)
				end
				expect(RecapPickWideRules.on(flags(names))).to.equal(true)
				for index = 1, #names do
					local without = table.clone(names)
					table.remove(without, index)
					expect(RecapPickWideRules.on(flags(without))).to.equal(false)
				end
				expect(RecapPickWideRules.on(allOff)).to.equal(false)
			end
		)

		it("draws a face a real tap size, never taller than Next cat", function()
			expect(RecapPickWideRules.face(60)).to.equal(60)
			expect(RecapPickWideRules.face(64)).to.equal(60)
			expect(RecapPickWideRules.face(50)).to.equal(50)
			expect(RecapPickWideRules.face(60) * 0.75 >= RecapPickRules.TAP).to.equal(true)
			-- two faces stand 8 real px or more apart at the least scale
			expect(RecapPickWideRules.GAP * 0.75 >= 8).to.equal(true)
		end)

		it("fits as many faces as the foot holds left of Next cat", function()
			-- a Galaxy A06's wide card: foot 574, total 139, Next cat 184, gap 12 (design px)
			expect(RecapPickWideRules.fit(3, 574, 139, 184, 12, 60, 0.75)).to.equal(3)
			expect(RecapPickWideRules.fit(5, 574, 139, 184, 12, 60, 0.75)).to.equal(3) -- three at most
			expect(RecapPickWideRules.fit(1, 574, 139, 184, 12, 60, 0.75)).to.equal(1)
			-- a long total takes the room of a face, then of two, then of all
			expect(RecapPickWideRules.fit(3, 574, 220, 184, 12, 60, 0.75)).to.equal(2)
			expect(RecapPickWideRules.fit(3, 574, 290, 184, 12, 60, 0.75)).to.equal(1)
			expect(RecapPickWideRules.fit(3, 574, 310, 184, 12, 60, 0.75)).to.equal(0)
			expect(RecapPickWideRules.fit(0, 574, 139, 184, 12, 60, 0.75)).to.equal(0)
			-- never a face under the tap size
			expect(RecapPickWideRules.fit(3, 574, 139, 184, 12, 50, 0.75)).to.equal(0)
		end)

		it("lays the row out left to right, front most first", function()
			expect(RecapPickWideRules.row(1, 60)).to.equal(60)
			expect(RecapPickWideRules.row(3, 60)).to.equal(180 + 2 * RecapPickWideRules.GAP)
			expect(RecapPickWideRules.faceAt(1, 60)).to.equal(0)
			expect(RecapPickWideRules.faceAt(3, 60)).to.equal(2 * (60 + RecapPickWideRules.GAP))
		end)

		it(
			"goes inside only a wide card, and only when that shows more faces than the pill",
			function()
				expect(RecapPickWideRules.inside(true, 0, 3)).to.equal(true)
				expect(RecapPickWideRules.inside(true, 1, 2)).to.equal(true)
				expect(RecapPickWideRules.inside(true, 2, 2)).to.equal(false)
				expect(RecapPickWideRules.inside(true, 0, 0)).to.equal(false)
				expect(RecapPickWideRules.inside(false, 0, 3)).to.equal(false)
			end
		)

		it("holds a calm guide card until the visit's first finished wash", function()
			local on = flags({ RecapPickWideRules.FLAG, CalmCardRules.FLAG })
			for _, id in { "build", "longBuild", "longBuildTub", "crate", "special", "hireJo" } do
				expect(RecapPickWideRules.waitsForWash(id, 0, on)).to.equal(true)
				expect(RecapPickWideRules.waitsForWash(id, 1, on)).to.equal(false)
				expect(RecapPickWideRules.waitsForWash(id, 7, on)).to.equal(false)
			end
			-- never the opening's own cards, and nothing without calmCards or the switch
			expect(RecapPickWideRules.waitsForWash("firstCustomer", 0, on)).to.equal(false)
			expect(RecapPickWideRules.waitsForWash("openSpa", 0, on)).to.equal(false)
			expect(RecapPickWideRules.waitsForWash(nil, 0, on)).to.equal(false)
			expect(RecapPickWideRules.waitsForWash("build", 0, flags({ CalmCardRules.FLAG }))).to.equal(
				false
			)
			expect(RecapPickWideRules.waitsForWash("build", 0, flags({ RecapPickWideRules.FLAG }))).to.equal(
				false
			)
			expect(RecapPickWideRules.waitsForWash("build", 0, nil)).to.equal(false)
		end)

		it("shows the tub guide as the naming card closes, once, in the opening's order", function()
			local context =
				flags({ RecapPickWideRules.FLAG, BubbleRules.FLAG, BubbleRules.CONTEXT_FLAG })
			expect(RecapPickWideRules.tubGuideNow({}, context)).to.equal(true)
			expect(RecapPickWideRules.tubGuideNow({ firstCustomer = true }, context)).to.equal(
				false
			)
			expect(RecapPickWideRules.tubGuideNow(nil, context)).to.equal(false) -- the save has not loaded
			expect(RecapPickWideRules.tubGuideNow({}, nil)).to.equal(false)
			expect(
				RecapPickWideRules.tubGuideNow(
					{},
					flags({ BubbleRules.FLAG, BubbleRules.CONTEXT_FLAG })
				)
			).to.equal(false)
			expect(
				RecapPickWideRules.tubGuideNow(
					{},
					flags({ RecapPickWideRules.FLAG, BubbleRules.CONTEXT_FLAG })
				)
			).to.equal(false)
			-- without contextAsks "Let's open the spa!" still comes first: the guide waits its turn until that showed
			local plain = flags({ RecapPickWideRules.FLAG, BubbleRules.FLAG })
			expect(RecapPickWideRules.tubGuideNow({}, plain)).to.equal(false)
			expect(RecapPickWideRules.tubGuideNow({ openSpa = true }, plain)).to.equal(true)
		end)

		it("shows the same card the first customer brings", function()
			local context = flags({ BubbleRules.CONTEXT_FLAG })
			local guide = RecapPickWideRules.tubGuide(context)
			expect(guide ~= nil).to.equal(true)
			if guide then
				expect(guide.id).to.equal("firstCustomer")
				expect(guide.title).to.equal(BubbleRules.WORDS.firstCustomer[1])
			end
			local old = RecapPickWideRules.tubGuide(allOff)
			expect(old ~= nil and old.id == "firstCustomer").to.equal(true)
			expect(BubbleRules.OPENING[RecapPickWideRules.TUB_GUIDE]).to.equal(true)
		end)

		it(
			"keeps the tub guide up until the cat has been at the door a while, never for ever",
			function()
				expect(RecapPickWideRules.tubGuideOver(0.5, nil)).to.equal(false)
				expect(RecapPickWideRules.tubGuideOver(10, nil)).to.equal(false)
				expect(RecapPickWideRules.tubGuideOver(10, 2)).to.equal(false)
				expect(RecapPickWideRules.tubGuideOver(10, RecapPickWideRules.GUIDE_AFTER_DOOR)).to.equal(
					true
				)
				expect(RecapPickWideRules.tubGuideOver(RecapPickWideRules.GUIDE_MAX, nil)).to.equal(
					true
				)
			end
		)
	end)
end
