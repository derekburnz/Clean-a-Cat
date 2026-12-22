--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildTabRules = require(Shared:WaitForChild("BuildTabRules"))
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))

	local function row(
		kind: string,
		id: string,
		state: string,
		short: boolean?,
		group: string?
	): BuildViewRules.Row
		return {
			kind = kind,
			id = id,
			name = id,
			say = "",
			state = state,
			icon = "",
			short = short,
			group = group,
		}
	end

	describe("BuildTabRules.tabOf", function()
		it("puts builds in Build, decor in Decor and tools and bows in Upgrades", function()
			expect(BuildTabRules.tabOf(row("build", "Tub2", "buy"))).to.equal("Build")
			expect(BuildTabRules.tabOf(row("build", "Plants", "buy", nil, "decor"))).to.equal(
				"Decor"
			)
			expect(BuildTabRules.tabOf(row("build", "Chandelier", "buy"))).to.equal("Decor")
			expect(BuildTabRules.tabOf(row("tool", "Brush", "buy"))).to.equal("Upgrades")
			expect(BuildTabRules.tabOf(row("bow", "Silk", "buy"))).to.equal("Upgrades")
		end)
	end)

	describe("BuildTabRules.tabOf with Your tub (tubInBuild)", function()
		it("puts the Tub look rows in Your tub only when asked", function()
			expect(BuildTabRules.tabOf(row("build", "TubLook2", "buy"), true)).to.equal("Tub")
			expect(BuildTabRules.tabOf(row("build", "TubLook2", "buy"))).to.equal("Build")
			expect(BuildTabRules.tabOf(row("build", "Tub2", "buy"), true)).to.equal("Build")
		end)

		it("lists Your tub after Build, with its dot", function()
			local tabs = BuildTabRules.tabs({
				row("build", "Tub2", "built"),
				row("build", "TubLook1", "buy"),
			}, { row("tool", "Brush", "buy", true) }, true)
			expect(#tabs).to.equal(3)
			expect(tabs[1].name).to.equal("Build")
			expect(tabs[2].name).to.equal("Tub")
			expect(tabs[2].dot).to.equal(true)
			expect(#tabs[1].rows).to.equal(1)
		end)
	end)

	describe("BuildTabRules.tabs", function()
		it("shows only tabs with rows, in order, with a dot for an affordable Buy", function()
			local tabs = BuildTabRules.tabs(
				{ row("build", "Tub2", "buy", true), row("build", "Counter", "done") },
				{ row("tool", "Brush", "buy"), row("bow", "Silk", "locked") }
			)
			expect(#tabs).to.equal(2)
			expect(tabs[1].name).to.equal("Build")
			expect(#tabs[1].rows).to.equal(2)
			expect(tabs[1].dot).to.equal(false) -- the only Buy is one the player cannot afford yet
			expect(tabs[2].name).to.equal("Upgrades")
			expect(tabs[2].dot).to.equal(true)
		end)

		it("adds Decor between Build and Upgrades when a row is decor", function()
			local tabs = BuildTabRules.tabs(
				{ row("build", "Tub2", "done"), row("build", "Plants", "buy", nil, "decor") },
				{ row("tool", "Brush", "done") }
			)
			expect(#tabs).to.equal(3)
			expect(tabs[2].name).to.equal("Decor")
			expect(tabs[2].dot).to.equal(true)
		end)

		it("puts decor in Build, in list order, when merged (decorInBuild)", function()
			local tabs = BuildTabRules.tabs({
				row("build", "Tub2", "buy", true),
				row("build", "BubbleWallpaper", "buy", nil, "decor"),
				row("build", "Counter", "done"),
				row("build", "TubLook1", "buy"),
			}, { row("tool", "Brush", "done") }, true, true)
			expect(#tabs).to.equal(3)
			expect(tabs[1].name).to.equal("Build")
			expect(#tabs[1].rows).to.equal(3)
			expect(tabs[1].rows[2].id).to.equal("BubbleWallpaper")
			expect(tabs[1].dot).to.equal(true) -- the decor row's affordable Buy
			expect(tabs[2].name).to.equal("Tub")
			local picked = BuildTabRules.pick(tabs, "Decor")
			expect(picked and picked.name).to.equal("Build")
		end)
	end)

	describe("BuildTabRules.pick", function()
		it("keeps the wanted tab, else falls back to the first", function()
			local tabs = BuildTabRules.tabs(
				{ row("build", "Tub2", "buy") },
				{ row("tool", "Brush", "buy") }
			)
			local picked = BuildTabRules.pick(tabs, "Upgrades")
			expect(picked and picked.name).to.equal("Upgrades")
			local fallback = BuildTabRules.pick(tabs, "Decor")
			expect(fallback and fallback.name).to.equal("Build")
			expect(BuildTabRules.pick({}, "Build")).to.equal(nil)
		end)
	end)
	describe("BuildTabRules.label", function()
		it("reads Buildings for Build with the pictures on, and the name otherwise", function()
			expect(BuildTabRules.label("Build", true)).to.equal("Buildings")
			expect(BuildTabRules.label("Build", false)).to.equal("Build")
			expect(BuildTabRules.label("Decor", true)).to.equal("Decor")
		end)
		it("has a picture for every tab", function()
			for _, name in BuildTabRules.ORDER do
				expect(BuildTabRules.PICTURES[name]).to.be.ok()
			end
		end)
	end)
end
