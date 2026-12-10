--!strict
return function()
	local CameraLookRules = require(game:GetService("ReplicatedStorage").Shared.CameraLookRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("CameraLookRules (cameraLook, issue 2793)", function()
		it("sits behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CameraLookRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CameraLookRules.FLAG]).to.equal(true)
		end)

		it("lists Auto first, then the three locks, each with a word and a picture", function()
			expect(CameraLookRules.TIMES[1]).to.equal("auto")
			expect(#CameraLookRules.TIMES).to.equal(4)
			for _, time in CameraLookRules.TIMES do
				expect(CameraLookRules.WORDS[time]).to.be.a("string")
				expect(CameraLookRules.ICONS[time]).to.be.a("string")
			end
		end)

		it("turns unknown times into auto, and auto into no lock", function()
			expect(CameraLookRules.time("night")).to.equal("night")
			expect(CameraLookRules.time("noon")).to.equal("auto")
			expect(CameraLookRules.time(nil)).to.equal("auto")
			expect(CameraLookRules.time(3)).to.equal("auto")
			expect(CameraLookRules.lock("auto")).to.equal(nil)
			expect(CameraLookRules.lock("dusk")).to.equal("dusk")
		end)

		it(
			"maps the slider from wide (left) to close (right), clamped, with bad input at the default",
			function()
				expect(CameraLookRules.fov(0)).to.equal(CameraLookRules.FOV_MAX)
				expect(CameraLookRules.fov(1)).to.equal(CameraLookRules.FOV_MIN)
				expect(CameraLookRules.fov(-2)).to.equal(CameraLookRules.FOV_MAX)
				expect(CameraLookRules.fov(5)).to.equal(CameraLookRules.FOV_MIN)
				expect(CameraLookRules.fov(0 / 0)).to.equal(CameraLookRules.FOV_DEFAULT)
				expect(CameraLookRules.fov("wide")).to.equal(CameraLookRules.FOV_DEFAULT)
			end
		)

		it("starts the slider where the default view is", function()
			local start = CameraLookRules.level(CameraLookRules.FOV_DEFAULT)
			expect(CameraLookRules.fov(start)).to.equal(CameraLookRules.FOV_DEFAULT)
			expect(CameraLookRules.level(10)).to.equal(1)
			expect(CameraLookRules.level(200)).to.equal(0)
		end)
	end)
end
