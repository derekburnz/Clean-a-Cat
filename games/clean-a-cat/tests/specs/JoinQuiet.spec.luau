--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local JoinQuiet = require(Shared:WaitForChild("JoinQuiet"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MetRules = require(Shared:WaitForChild("MetRules"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))

local ENDS = SpaRules.TUTORIAL_ENDS_AT

local function only(...: string): (string) -> boolean
	local on: { [string]: boolean } = {}
	for _, key in { ... } do
		on[key] = true
	end
	return function(key: string): boolean
		return on[key] == true
	end
end

return function()
	describe("JoinQuiet", function()
		it("is off by default (issue 1871: it touches the first session)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[JoinQuiet.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, JoinQuiet.FLAG) ~= nil).to.equal(true)
		end)

		it("calls a save old only past the tutorial with a finished wash", function()
			expect(JoinQuiet.old(ENDS, 1, ENDS)).to.equal(true)
			expect(JoinQuiet.old(ENDS * 40, 300, ENDS)).to.equal(true)
			expect(JoinQuiet.old(ENDS - 1, 5, ENDS)).to.equal(false) -- still in its first session
			expect(JoinQuiet.old(ENDS * 2, 0, ENDS)).to.equal(false) -- sat through it and washed nothing
			expect(JoinQuiet.old(0, 0, ENDS)).to.equal(false) -- a new save
			expect(JoinQuiet.old(nil, 5, ENDS)).to.equal(false)
			expect(JoinQuiet.old(ENDS, "5", ENDS)).to.equal(false)
			expect(JoinQuiet.old(0 / 0, 5, ENDS)).to.equal(false)
		end)

		it("gives an old save the tasks of a finished wash, as ids the save keeps", function()
			local known: { [string]: boolean } = {}
			for _, id in ShowHowRules.STEP_ID do
				known[id] = true
			end
			for id in ShowHowRules.TASK_SAY do
				known[id] = true
			end
			for _, id in JoinQuiet.MET do
				expect(known[id]).to.equal(true)
				expect(MetRules.clean(id)).to.equal(id)
			end
			-- never a step some washes do not have
			expect(table.find(JoinQuiet.MET, "lather")).to.equal(nil)
			expect(table.find(JoinQuiet.MET, "claws")).to.equal(nil)
			expect(table.find(JoinQuiet.MET, "tip")).to.equal(nil)

			local met: { [string]: boolean } = { claws = true }
			expect(JoinQuiet.fillMet(met)).to.equal(true)
			expect(met.takeCat).to.equal(true)
			expect(met.claws).to.equal(true)
			expect(MetRules.count(met)).to.equal(#JoinQuiet.MET + 1)
			expect(JoinQuiet.fillMet(met)).to.equal(false) -- nothing more the second time
		end)

		it("marks the first session's cards as shown, and no other", function()
			for _, id in JoinQuiet.FIRST_ONLY do
				expect(table.find(BubbleRules.IDS, id) ~= nil).to.equal(true)
			end
			local seen: { [string]: boolean } = { newSoap = true }
			expect(JoinQuiet.fillSeen(seen)).to.equal(true)
			expect(seen.openSpa).to.equal(true)
			expect(seen.firstCustomer).to.equal(true)
			expect(seen.crate).to.equal(nil)
			expect(seen.hireJo).to.equal(nil)
			expect(JoinQuiet.fillSeen(seen)).to.equal(false)
			-- with them shown, the first customer's card is never picked again
			local picked = BubbleRules.pick({ firstCustomer = true, openSpa = true }, seen, nil)
			expect(picked).to.equal(nil)
		end)

		it(
			"opens the Pets window for the crate's card only where no crate stands in the spa",
			function()
				expect(JoinQuiet.CRATE_MENU_FLAG).to.equal(CrateViewRules.MENU_FLAG)
				local both = only(JoinQuiet.FLAG, JoinQuiet.CRATE_MENU_FLAG)
				expect(JoinQuiet.window("crate", both)).to.equal("Pets")
				expect(JoinQuiet.window("special", both)).to.equal(nil)
				expect(JoinQuiet.window("crate", only(JoinQuiet.FLAG))).to.equal(nil)
				expect(JoinQuiet.window("crate", only(JoinQuiet.CRATE_MENU_FLAG))).to.equal(nil)
			end
		)

		it("(noOldCrateArrow, issue 2492) is a new switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[JoinQuiet.ARROW_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, JoinQuiet.ARROW_FLAG) ~= nil).to.equal(true)
			expect(JoinQuiet.CRATE_CORNER_FLAG).to.equal("crateCorner")
		end)

		it("(noOldCrateArrow) leads a crate pointer only to where the crate stands now", function()
			-- off: as before, the old spot whatever else is on
			expect(JoinQuiet.crateSpot(only(JoinQuiet.CRATE_MENU_FLAG))).to.equal("Crate")
			-- on: nothing with crateMenu, the side wall with crateCorner, else the old spot
			local arrow = JoinQuiet.ARROW_FLAG
			expect(JoinQuiet.crateSpot(only(arrow, JoinQuiet.CRATE_MENU_FLAG))).to.equal(nil)
			expect(
				JoinQuiet.crateSpot(
					only(arrow, JoinQuiet.CRATE_MENU_FLAG, JoinQuiet.CRATE_CORNER_FLAG)
				)
			).to.equal(nil)
			expect(JoinQuiet.crateSpot(only(arrow, JoinQuiet.CRATE_CORNER_FLAG))).to.equal(
				"SpotCrateCorner"
			)
			expect(JoinQuiet.crateSpot(only(arrow))).to.equal("Crate")
		end)

		it(
			"(noOldCrateArrow) sends the crate's card and a crate goal's Go to the Pets window",
			function()
				local arrow = only(JoinQuiet.ARROW_FLAG, JoinQuiet.CRATE_MENU_FLAG)
				expect(JoinQuiet.window("crate", arrow)).to.equal("Pets")
				expect(JoinQuiet.goWindow("Crate", "crate", arrow)).to.equal("Pets")
				expect(JoinQuiet.goWindow("Build", "builder", arrow)).to.equal("Build")
				expect(JoinQuiet.goWindow(nil, "line", arrow)).to.equal(nil)
				-- off, or no crateMenu: the step's own window
				expect(JoinQuiet.goWindow("Crate", "crate", only(JoinQuiet.CRATE_MENU_FLAG))).to.equal(
					"Crate"
				)
				expect(JoinQuiet.goWindow("Crate", "crate", only(JoinQuiet.ARROW_FLAG))).to.equal(
					"Crate"
				)
			end
		)
	end)
end
