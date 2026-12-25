--!strict
-- TestKit itself (issue 4457): with `strict` a test that checks nothing, a FOCUS left in and an empty spec file fail.
return function()
	local TestKit = require(script.Parent.Parent:WaitForChild("TestKit")) :: any

	local function run(body: (env: any) -> (), strict: boolean): any
		local function quiet(_line: string) end
		return TestKit.runSpecs(
			{ { name = "Inner", body = body } },
			{ strict = strict, print = quiet }
		)
	end
	local function emptyLoop(env: any)
		env.it("looks at every pet of an empty list", function()
			for _, pet in {} :: { number } do
				env.expect(pet).to.equal(1)
			end
		end)
	end

	describe("TestKit strict", function()
		it("fails a test that checked nothing, and only when strict", function()
			expect(run(emptyLoop, true).failed).to.equal(1)
			expect(run(emptyLoop, false).passed).to.equal(1)
		end)

		it("passes a test with a check, also a negated one", function()
			local summary = run(function(env: any)
				env.it("checks", function()
					env.expect(1).to.equal(1)
				end)
				env.it("checks a never", function()
					env.expect(1).never.to.equal(2)
				end)
			end, true)
			expect(summary.passed).to.equal(2)
			expect(summary.failed).to.equal(0)
		end)

		it("does not take expect without a check for one", function()
			local summary = run(function(env: any)
				env.it("forgets the check", function()
					local _ = env.expect(1).to
				end)
			end, true)
			expect(summary.failed).to.equal(1)
		end)

		it("fails a FOCUS left in, which turns the other tests off", function()
			local function focused(env: any)
				env.it("is turned off", function()
					env.expect(1).to.equal(2)
				end)
				env.itFOCUS("is the only one run", function()
					env.expect(1).to.equal(1)
				end)
			end
			expect(run(focused, false).failed).to.equal(0)
			expect(run(focused, true).failed).to.equal(1)
		end)

		it("fails a spec file with no test in it", function()
			expect(run(function() end, true).failed).to.equal(1)
			expect(run(function() end, false).failed).to.equal(0)
		end)
	end)
end
