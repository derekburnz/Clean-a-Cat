--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local HelperTabRules = require(Shared:WaitForChild("HelperTabRules"))

	local function switches(names: { string }): (flag: string) -> boolean
		local on: { [string]: boolean } = {}
		for _, name in names do
			on[name] = true
		end
		return function(flag: string): boolean
			return on[flag] == true
		end
	end
	local BASE = {
		"helperTabs",
		"builds",
		"tubBuilds",
		"dirtLevels",
		"buildCatalogue",
		"buildLines",
		"tubLook",
		"buildWindow",
	}
	local function with(extra: { string }): (flag: string) -> boolean
		local names = table.clone(BASE)
		for _, name in extra do
			table.insert(names, name)
		end
		return switches(names)
	end

	-- What the tab shows for a save, drawn the same way the Build window's controller draws its rows.
	local function view(
		isOn: (flag: string) -> boolean,
		built: { [string]: boolean },
		coins: number,
		builds: { [string]: BuildRules.Build }?,
		builders: number?
	): HelperTabRules.View
		local running = builds or {}
		local rows = BuildViewRules.markShort(
			BuildViewRules.builds(running, built, 1000, isOn, builders or 2, {}),
			coins
		)
		return HelperTabRules.view(rows, built, running, {}, 1000, isOn)
	end

	local function states(v: HelperTabRules.View): string
		local out: { string } = {}
		for _, card in v.cards do
			table.insert(out, card.state)
		end
		return table.concat(out, ",")
	end

	local THIRD = { SecondTub = true, ThirdTub = true }

	describe("HelperTabRules.shows", function()
		it("needs the switch and the Tub look line in the game", function()
			expect(HelperTabRules.shows(with({}))).to.equal(true)
			expect(HelperTabRules.shows(switches({ "buildCatalogue", "tubLook" }))).to.equal(false)
			local noLook = table.clone(BASE)
			table.remove(noLook, table.find(noLook, "tubLook"))
			expect(HelperTabRules.shows(switches(noLook))).to.equal(false)
		end)
	end)

	describe("HelperTabRules.inHelpers and inBuild", function()
		it("puts Your tub in the Helpers window, or in the Build window with tubInBuild", function()
			expect(HelperTabRules.inHelpers(with({}))).to.equal(true)
			expect(HelperTabRules.inBuild(with({}))).to.equal(false)
			expect(HelperTabRules.inHelpers(with({ "tubInBuild" }))).to.equal(false)
			expect(HelperTabRules.inBuild(with({ "tubInBuild" }))).to.equal(true)
		end)

		it("shows it nowhere without helperTabs", function()
			local noTabs = table.clone(BASE)
			table.remove(noTabs, table.find(noTabs, "helperTabs"))
			table.insert(noTabs, "tubInBuild")
			expect(HelperTabRules.inBuild(switches(noTabs))).to.equal(false)
			expect(HelperTabRules.inHelpers(switches(noTabs))).to.equal(false)
		end)
	end)

	describe("HelperTabRules.pick", function()
		it("opens on Helpers and keeps Your tub only while the strip shows", function()
			expect(HelperTabRules.opening()).to.equal("Helpers")
			expect(HelperTabRules.pick("Your tub", true)).to.equal("Your tub")
			expect(HelperTabRules.pick("Your tub", false)).to.equal("Helpers")
			expect(HelperTabRules.pick(nil, true)).to.equal("Helpers")
		end)
	end)

	describe("HelperTabRules.view", function()
		it("shows tin owned and the line locked behind the Third Tub with spaTiers off", function()
			local v = view(with({}), { SecondTub = true }, 100000)
			expect(#v.cards).to.equal(5)
			expect(v.cards[1].name).to.equal("Tin")
			expect(v.cards[1].icon).to.equal(HelperTabRules.TIN_ICON)
			expect(states(v)).to.equal("now,lockedBuild,later,later,later")
			expect(v.cards[2].lockIcon).to.equal("ShopBuildThirdTub")
			expect(v.button.state).to.equal("locked")
			expect(v.button.lockIcon).to.equal("ShopBuildThirdTub")
			expect(v.dot).to.equal(false)
			expect(v.look).to.equal("Tin")
			expect(v.pay).to.equal(0)
			expect(v.tabIcon).to.equal(HelperTabRules.TIN_ICON)
		end)

		it("reads every price and bonus from the build rules", function()
			local v = view(with({}), THIRD, 0)
			for step, id in HelperTabRules.IDS do
				local card = v.cards[step + 1]
				expect(card.id).to.equal(id)
				expect(card.price).to.equal(BuildRules.ITEMS[id].price)
			end
			expect(v.cards[2].pay).to.be.near(0.1, 1e-9)
			expect(v.cards[5].pay).to.be.near(0.3, 1e-9)
			expect(v.cards[5].price).to.equal(40000)
		end)

		it(
			"makes the button green with the coins and a free builder, and gives the tab its dot",
			function()
				local v = view(with({}), THIRD, 1000)
				expect(states(v)).to.equal("now,next,later,later,later")
				expect(v.button.state).to.equal("go")
				expect(v.button.id).to.equal("TubLook1")
				expect(v.button.price).to.equal(800)
				expect(v.dot).to.equal(true)
			end
		)

		it("greys the button when the player is short, with no dot", function()
			local v = view(with({}), THIRD, 799)
			expect(v.button.state).to.equal("short")
			expect(v.button.price).to.equal(800)
			expect(v.dot).to.equal(false)
		end)

		it("ticks the built steps, rings the best one and pays only the best", function()
			local built = table.clone(THIRD)
			built.TubLook1, built.TubLook2 = true, true
			local v = view(with({}), built, 100000)
			expect(states(v)).to.equal("built,built,now,next,later")
			expect(v.look).to.equal("Porcelain")
			expect(v.pay).to.be.near(0.15, 1e-9)
			expect(v.tabIcon).to.equal("ShopBuildTubLook2")
			expect(v.button.id).to.equal("TubLook3")
			local words, digits = HelperTabRules.lookLine(v)
			expect(words).to.equal("Porcelain tubs:")
			expect(digits).to.equal("+15% for every cat you wash")
		end)

		it("shows the step being built with its time left and a bar for a button", function()
			local built = table.clone(THIRD)
			built.TubLook1 = true
			local v =
				view(with({}), built, 100000, { station = { item = "TubLook2", endsAt = 1120 } })
			expect(v.cards[3].state).to.equal("running")
			expect(v.cards[3].left).to.equal(120)
			expect(v.button.state).to.equal("running")
			expect(v.button.left).to.equal(120)
			expect(HelperTabRules.thenLine(v.button)).to.equal(nil)
		end)

		it("shows the builder busy on another build with one builder", function()
			local v = view(
				with({ "busyRows" }),
				THIRD,
				100000,
				{ room = { item = "FrontGarden", endsAt = 2000 } },
				1
			)
			expect(v.button.state).to.equal("busy")
			expect(v.dot).to.equal(false)
			local old =
				view(with({}), THIRD, 100000, { room = { item = "FrontGarden", endsAt = 2000 } }, 1)
			expect(old.button.state).to.equal("busy")
		end)

		it("locks Marble and Gold behind spa tier 3 with spaTiers on", function()
			local v = view(with({ "spaTiers" }), {}, 100000)
			-- at tier 1 every step waits for a tier
			expect(v.cards[2].state).to.equal("lockedTier")
			expect(v.cards[2].lockTier).to.equal(2)
			expect(v.cards[5].lockTier).to.equal(3)
			expect(v.button.state).to.equal("locked")
			expect(v.button.lockTier).to.equal(2)
		end)

		it("ends with a big tick once Gold is built", function()
			local built = table.clone(THIRD)
			for _, id in HelperTabRules.IDS do
				built[id] = true
			end
			local v = view(with({}), built, 0)
			expect(states(v)).to.equal("built,built,built,built,now")
			expect(v.button.state).to.equal("done")
			expect(v.look).to.equal("Gold")
			expect(HelperTabRules.thenLine(v.button)).to.equal(nil)
		end)
	end)

	describe("HelperTabRules.digits", function()
		it("splits the thousands", function()
			expect(HelperTabRules.digits(800)).to.equal("800")
			expect(HelperTabRules.digits(4000)).to.equal("4,000")
			expect(HelperTabRules.digits(40000)).to.equal("40,000")
			expect(HelperTabRules.digits(1234567)).to.equal("1,234,567")
		end)
	end)

	describe("HelperTabRules lines", function()
		it("says tin alone and the next step's bonus and time", function()
			local v = view(with({}), THIRD, 1000)
			local words, digits = HelperTabRules.lookLine(v)
			expect(words).to.equal("Tin tubs")
			expect(digits).to.equal(nil)
			expect(HelperTabRules.thenLine(v.button)).to.equal("+10%. Takes 45s to build.")
		end)
	end)
end
