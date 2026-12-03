--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local MetRules = require(game:GetService("ReplicatedStorage").Shared.MetRules)
	local SaveSchema = require(game:GetService("ReplicatedStorage").Shared.SaveSchema)

	describe("MetRules (firstPointer, issue 1583)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, MetRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[MetRules.FLAG]).to.equal(true)
		end)

		it("starts a new save with no step met, and gives an old save the empty set", function()
			local fresh: any = SaveSchema.template(0)
			expect(MetRules.text(fresh.met)).to.equal("")
			local old: any = SaveSchema.template(0)
			old.met = nil
			local save: any = SaveSchema.migrate(old, 0)
			expect(MetRules.count(save.met)).to.equal(0)
		end)

		it("takes only a short id of letters that starts lower case", function()
			expect(MetRules.clean("scrub")).to.equal("scrub")
			expect(MetRules.clean("takeCat")).to.equal("takeCat")
			for _, bad: any in
				{
					"",
					"a",
					"Scrub",
					"scrub1",
					"scr ub",
					"scrub,bow",
					string.rep("a", 25),
					5,
					{},
					true,
				}
			do
				expect(MetRules.clean(bad)).to.equal(nil)
			end
			expect(MetRules.clean(nil)).to.equal(nil)
		end)

		it("marks a step once and says when the set changed", function()
			local met: { [string]: boolean } = {}
			expect(MetRules.add(met, "scrub")).to.equal(true)
			expect(MetRules.add(met, "scrub")).to.equal(false)
			expect(MetRules.add(met, "Bad id")).to.equal(false)
			expect(MetRules.add(met, "bow")).to.equal(true)
			expect(MetRules.text(met)).to.equal("bow,scrub")
			expect(MetRules.count(met)).to.equal(2)
		end)

		it("keeps no more than MAX steps in one save", function()
			local met: { [string]: boolean } = {}
			local letters = "abcdefghijklmnopqrstuvwxyz"
			local added = 0
			for first = 1, 3 do
				for second = 1, 26 do
					local id = "s"
						.. string.sub(letters, first, first)
						.. string.sub(letters, second, second)
					if MetRules.add(met, id) then
						added += 1
					end
				end
			end
			expect(added).to.equal(MetRules.MAX)
			expect(MetRules.count(met)).to.equal(MetRules.MAX)
		end)

		it("reads a step back from the attribute's text, whole ids only", function()
			expect(MetRules.has("bow,scrub", "scrub")).to.equal(true)
			expect(MetRules.has("bow,scrub", "bow")).to.equal(true)
			expect(MetRules.has("bow,scrub", "scr")).to.equal(false)
			expect(MetRules.has("bowTie", "bow")).to.equal(false)
			expect(MetRules.has("", "bow")).to.equal(false)
			expect(MetRules.has(nil, "bow")).to.equal(false)
		end)

		it("leaves out what is not a met step when the save holds strangers", function()
			local met: any = { scrub = true, bow = false, ["Bad id"] = true, [7] = true }
			expect(MetRules.text(met)).to.equal("scrub")
			expect(MetRules.text(nil)).to.equal("")
		end)
	end)
end
