--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MenuRules = require(Shared:WaitForChild("MenuRules"))

local function only(...: string): (flag: string) -> boolean
	local on: { [string]: boolean } = {}
	for _, flag in { ... } do
		on[flag] = true
	end
	return function(flag: string): boolean
		return on[flag] == true
	end
end

return function()
	describe("MenuRules", function()
		it("is off by default and each part needs what takes over", function()
			expect(LiveFlags.OFF_BY_DEFAULT[MenuRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, MenuRules.FLAG) ~= nil).to.equal(true)
			local none = only()
			expect(MenuRules.helpers(none)).to.equal(false)
			expect(MenuRules.build(none)).to.equal(false)
			expect(MenuRules.queue(none)).to.equal(false)
			local switchOnly = only("menuOnly")
			expect(MenuRules.helpers(switchOnly)).to.equal(false)
			expect(MenuRules.build(switchOnly)).to.equal(false)
			expect(MenuRules.queue(switchOnly)).to.equal(false)
			local all = only("menuOnly", "helpersWindow", "buildWindow", "counterLine")
			expect(MenuRules.helpers(all)).to.equal(true)
			expect(MenuRules.build(all)).to.equal(true)
			expect(MenuRules.queue(all)).to.equal(true)
			-- (issue 5356) Take at the counter takes over from the Wash next prompts, with no window left to pick in
			expect(MenuRules.queue(only("menuOnly", "counterLine"))).to.equal(true)
			expect(MenuRules.queue(only("counterLine"))).to.equal(false)
			local windowsOnly = only("helpersWindow", "buildWindow", "counterLine")
			expect(MenuRules.helpers(windowsOnly)).to.equal(false)
		end)

		it(
			"opens the Helpers button once the first hire is affordable, under menuOnly only",
			function()
				local helpers = only("menuOnly", "helpersWindow")
				expect(MenuRules.helpersOpen(helpers, 300, 300)).to.equal(true)
				expect(MenuRules.helpersOpen(helpers, 299, 300)).to.equal(false)
				expect(MenuRules.helpersOpen(helpers, 5000, nil)).to.equal(false) -- everyone hired: the levels open it
				expect(MenuRules.helpersOpen(only("helpersWindow"), 5000, 300)).to.equal(false)
			end
		)

		it("sends a guide card to its window only when that part is on", function()
			local helpers = only("menuOnly", "helpersWindow")
			expect(MenuRules.windowFor("hireJo", helpers)).to.equal("Helpers")
			expect(MenuRules.windowFor("build", helpers)).to.equal(nil)
			local build = only("menuOnly", "buildWindow")
			expect(MenuRules.windowFor("build", build)).to.equal("Build")
			expect(MenuRules.windowFor("newSoap", build)).to.equal("Build")
			expect(MenuRules.windowFor("hireJo", build)).to.equal(nil)
			-- the cards about the tub, the line and the crate keep their trail
			local all = only("menuOnly", "helpersWindow", "buildWindow", "counterLine")
			expect(MenuRules.windowFor("firstCustomer", all)).to.equal(nil)
			expect(MenuRules.windowFor("special", all)).to.equal(nil)
			expect(MenuRules.windowFor("crate", all)).to.equal(nil)
			expect(MenuRules.windowFor("hireJo", only("helpersWindow"))).to.equal(nil)
		end)
	end)
	describe("MenuRules.rowFor", function()
		local function on(list: { string }): (string) -> boolean
			return function(name: string): boolean
				return table.find(list, name) ~= nil
			end
		end
		it("gives the Build window's row for a card with showLit on", function()
			local kind, id =
				MenuRules.rowFor("newSoap", on({ "showLit", "menuOnly", "buildWindow" }))
			expect(kind).to.equal("tool")
			expect(id).to.equal("BubbleSoap")
		end)
		it("gives nothing with the switch off, with no Build window or for another card", function()
			expect((MenuRules.rowFor("newSoap", on({ "menuOnly", "buildWindow" })))).to.equal(nil)
			expect((MenuRules.rowFor("newSoap", on({ "showLit", "menuOnly" })))).to.equal(nil)
			expect((MenuRules.rowFor("hireJo", on({ "showLit", "menuOnly", "helpersWindow" })))).to.equal(
				nil
			)
		end)
	end)
	describe("MenuRules.rowFor (litShown, issue 1845)", function()
		local function on(list: { string }): (string) -> boolean
			return function(name: string): boolean
				return table.find(list, name) ~= nil
			end
		end
		local LIT = { "showLit", "menuOnly", "buildWindow" }
		local function with(...: string): (string) -> boolean
			local list = table.clone(LIT)
			for _, name in { ... } do
				table.insert(list, name)
			end
			return on(list)
		end

		it("is off by default", function()
			expect(MenuRules.SHOWN_FLAG).to.equal("litShown")
			expect(LiveFlags.OFF_BY_DEFAULT[MenuRules.SHOWN_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, MenuRules.SHOWN_FLAG) ~= nil).to.equal(true)
		end)

		it("picks the first build the way the switches make it", function()
			expect(MenuRules.firstBuild(on({}))).to.equal("BrushTable")
			expect(MenuRules.firstBuild(on({ "tubBuilds" }))).to.equal("BrushTable")
			expect(MenuRules.firstBuild(on({ "tubBuilds", "dirtLevels" }))).to.equal("SecondTub")
		end)

		it("lights the Second Tub for Let's build while the tubs are in", function()
			local isOn = with("litShown", "tubBuilds", "dirtLevels")
			local kind, id = MenuRules.rowFor("build", isOn)
			expect(kind).to.equal("build")
			expect(id).to.equal("SecondTub")
			-- the row is one the Build window has
			expect(BuildRules.shown(id :: string, isOn)).to.equal(true)
		end)

		it("keeps the Brush Table for Let's build before the tubs", function()
			local kind, id = MenuRules.rowFor("build", with("litShown"))
			expect(kind).to.equal("build")
			expect(id).to.equal("BrushTable")
			-- the tubs alone do not take the old stations out
			expect(select(2, MenuRules.rowFor("build", with("litShown", "tubBuilds")))).to.equal(
				"BrushTable"
			)
		end)

		it(
			"gives no row for a build the switches have taken out, so the window just opens",
			function()
				local tubs = with("litShown", "tubBuilds", "dirtLevels")
				expect(MenuRules.windowFor("wetCat", tubs)).to.equal("Build")
				expect((MenuRules.rowFor("wetCat", tubs))).to.equal(nil)
				-- before the tubs the Dryer is a row and is lit
				local kind, id = MenuRules.rowFor("wetCat", with("litShown"))
				expect(kind).to.equal("build")
				expect(id).to.equal("Dryer")
				-- the VIP Room out of the game (noVipRoom)
				expect((MenuRules.rowFor("longBuild", with("litShown", "noVipRoom")))).to.equal(nil)
				expect(select(2, MenuRules.rowFor("longBuild", with("litShown")))).to.equal(
					"VipRoom"
				)
			end
		)

		it("leaves the other cards as they were", function()
			local tubs = with("litShown", "tubBuilds", "dirtLevels")
			local kind, id = MenuRules.rowFor("newSoap", tubs)
			expect(kind).to.equal("tool")
			expect(id).to.equal("BubbleSoap")
			expect(select(2, MenuRules.rowFor("longBuildTub", tubs))).to.equal("ThirdTub")
			expect((MenuRules.rowFor("build", on({ "litShown", "tubBuilds", "dirtLevels" })))).to.equal(
				nil
			)
		end)

		it("changes nothing with the switch off", function()
			local tubs = with("tubBuilds", "dirtLevels")
			expect(select(2, MenuRules.rowFor("build", tubs))).to.equal("BrushTable")
			expect(select(2, MenuRules.rowFor("wetCat", tubs))).to.equal("Dryer")
		end)
	end)
end
