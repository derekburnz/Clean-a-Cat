--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local WashToolRules = require(game:GetService("ReplicatedStorage").Shared.WashToolRules)

	local function flags(list: { string }): (string) -> boolean
		return function(key: string): boolean
			return table.find(list, key) ~= nil
		end
	end
	local none = flags({})
	local everything = function(_: string): boolean
		return true
	end

	describe("WashToolRules", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, WashToolRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[WashToolRules.FLAG]).to.equal(true)
		end)

		it("shows each step its own tool", function()
			local tool = function(stage: string?, step: string?): string?
				return WashToolRules.stepTool(stage, step, none, none, everything)
			end
			expect(tool("dirty", nil)).to.equal("CleanACat_Tool_Sponge")
			expect(tool("clean", nil)).to.equal("CleanACat_Tool_Brush")
			expect(tool("clean", "smell")).to.equal("CleanACat_Tool_SpongeBubble")
			expect(tool("clean", "rinse")).to.equal("CleanACat_Tool_Shower")
			expect(tool("clean", "claws")).to.be.ok()
			expect(tool("styled", "perfume")).to.equal("CleanACat_Tool_Perfume")
			expect(tool("fluffed", nil)).to.equal(nil) -- the bow step has no tool
		end)

		it("foams up with the soap bar once it is in the game", function()
			local split = flags({ "foamSplit" })
			expect(WashToolRules.stepTool("clean", "smell", none, split, everything)).to.equal(
				WashToolRules.SOAP_BAR
			)
			local missing = function(name: string): boolean
				return name ~= WashToolRules.SOAP_BAR and name ~= WashToolRules.PERFUME
			end
			expect(WashToolRules.stepTool("clean", "smell", none, split, missing)).to.equal(
				"CleanACat_Tool_SpongeBubble"
			)
			expect(WashToolRules.stepTool("styled", "perfume", none, none, missing)).to.equal(nil)
		end)

		it("shows an owned upgrade's own tool", function()
			local owns = function(_: string): boolean
				return true
			end
			expect(WashToolRules.stepTool("dirty", nil, owns, none, everything)).to.equal(
				"CleanACat_Tool_SpongeBubble"
			)
			expect(WashToolRules.stepTool("clean", nil, owns, none, everything)).to.equal(
				"CleanACat_Tool_BrushFluffy"
			)
		end)

		it("follows a mouse always, a finger while down, a gamepad never", function()
			local on = flags({ WashToolRules.FLAG })
			expect(WashToolRules.follows("mouse", false, on)).to.equal(true)
			expect(WashToolRules.follows("touch", true, on)).to.equal(true)
			expect(WashToolRules.follows("touch", false, on)).to.equal(false)
			expect(WashToolRules.follows("pad", true, on)).to.equal(false)
			expect(WashToolRules.follows("mouse", false, none)).to.equal(false)
		end)

		it("hides only the mouse cursor, only while the tool shows", function()
			local on = flags({ WashToolRules.FLAG })
			expect(WashToolRules.hidesCursor("mouse", true, on)).to.equal(true)
			expect(WashToolRules.hidesCursor("mouse", false, on)).to.equal(false)
			expect(WashToolRules.hidesCursor("touch", true, on)).to.equal(false)
			expect(WashToolRules.hidesCursor("mouse", true, none)).to.equal(false)
		end)

		it("floats the tool at the cat's depth under the pointer", function()
			local look = Vector3.new(0, 0, -1)
			local centre = Vector3.new(0, 0, -10)
			local at = WashToolRules.depth(Vector3.zero, Vector3.new(0.2, 0, -1), centre, look)
			expect(at).to.be.ok()
			expect((at :: Vector3).Z).to.be.near(-10, 1e-4)
			expect((at :: Vector3).X).to.be.near(2, 1e-4)
			-- a ray that runs away from the cat's sheet never meets it
			expect(WashToolRules.depth(Vector3.zero, Vector3.new(0, 0, 1), centre, look)).to.equal(
				nil
			)
		end)

		it("tilts the floating tool toward the cat and back at the camera", function()
			local look = Vector3.new(0, 0, -1)
			local centre = Vector3.new(0, 0, -10)
			local up = WashToolRules.tilt(Vector3.new(3, 0, -10), centre, look)
			expect(up.Magnitude).to.be.near(1, 1e-4)
			expect(up.Z > 0).to.equal(true) -- its top faces the camera
			expect(up.X > 0).to.equal(true) -- its working face leans in toward him
			local straight = WashToolRules.tilt(centre, centre, look)
			expect(straight.Z).to.be.near(1, 1e-4)
		end)
	end)

	describe("WashToolRules tool levels (toolLevels, issue 2927)", function()
		local function owning(list: { string }): (string) -> boolean
			return function(id: string): boolean
				return table.find(list, id) ~= nil
			end
		end
		local levels = flags({ "toolLevels" })
		local all = owning({
			"BubbleSoap",
			"SpongeL3",
			"ProBrush",
			"BrushL3",
			"ShowerL2",
			"ShowerL3",
			"ClipperL2",
			"ClipperL3",
		})

		it("shows each level's model", function()
			expect(WashToolRules.stepTool("dirty", nil, all, levels, everything)).to.equal(
				"CleanACat_Tool_SpongeSparkle"
			)
			expect(WashToolRules.stepTool("clean", nil, all, levels, everything)).to.equal(
				"CleanACat_Tool_BrushGolden"
			)
			expect(WashToolRules.stepTool("clean", "rinse", all, levels, everything)).to.equal(
				"CleanACat_Tool_ShowerGolden"
			)
			expect(WashToolRules.stepTool("clean", "claws", all, levels, everything)).to.equal(
				"CleanACat_Tool_ClipperGolden"
			)
			local two = owning({ "ShowerL2", "ClipperL2" })
			expect(WashToolRules.stepTool("clean", "rinse", two, levels, everything)).to.equal(
				"CleanACat_Tool_ShowerRain"
			)
			expect(WashToolRules.stepTool("clean", "claws", two, levels, everything)).to.equal(
				"CleanACat_Tool_ClipperLoop"
			)
		end)

		it("keeps today's models with the switch off", function()
			expect(WashToolRules.stepTool("clean", "rinse", all, none, everything)).to.equal(
				WashToolRules.SHOWER
			)
			expect(WashToolRules.stepTool("dirty", nil, all, none, everything)).to.equal(
				"CleanACat_Tool_SpongeBubble"
			)
		end)

		it("shows the blow dryer of the player's level (dryerLevels, issue 4729)", function()
			local on = flags({ "toolLevels", "dryerLevels" })
			local plain = "CleanACat_Tool_Dryer"
			local both = owning({ "DryerL2", "DryerL3" })
			expect(WashToolRules.dryer(owning({}), on, everything)).to.equal(plain)
			expect(WashToolRules.dryer(owning({ "DryerL2" }), on, everything)).to.equal(
				"CleanACat_Tool_DryerTurbo"
			)
			expect(WashToolRules.dryer(both, on, everything)).to.equal("CleanACat_Tool_DryerGolden")
			expect(WashToolRules.dryer(both, levels, everything)).to.equal(plain)
			expect(WashToolRules.dryer(both, on, function(name: string): boolean
				return name == plain
			end)).to.equal(plain)
		end)

		it("falls back a level while a model is not in the game", function()
			local noGold = function(name: string): boolean
				return name ~= "CleanACat_Tool_ShowerGolden"
					and name ~= "CleanACat_Tool_SpongeSparkle"
			end
			expect(WashToolRules.stepTool("clean", "rinse", all, levels, noGold)).to.equal(
				"CleanACat_Tool_ShowerRain"
			)
			expect(WashToolRules.stepTool("dirty", nil, all, levels, noGold)).to.equal(
				"CleanACat_Tool_SpongeBubble"
			)
		end)
	end)
end
