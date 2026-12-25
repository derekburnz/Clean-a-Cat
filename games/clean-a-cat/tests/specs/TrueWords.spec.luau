--!strict
-- (switch trueWords, issue 4398) One name for one thing: the lines that named a place that is gone, a menu by an old
-- name or a crate two ways. Each is read from its own module, so a reworded source line fails here.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BubbleRules = require(Shared:WaitForChild("BubbleRules")) :: any
	local BuildRules = require(Shared:WaitForChild("BuildRules")) :: any
	local CheckinRules = require(Shared:WaitForChild("CheckinRules")) :: any
	local CrateShelfRules = require(Shared:WaitForChild("CrateShelfRules")) :: any
	local CrateViewRules = require(Shared:WaitForChild("CrateViewRules")) :: any
	local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules")) :: any
	local GiftViewRules = require(Shared:WaitForChild("GiftViewRules")) :: any
	local IndexTabRules = require(Shared:WaitForChild("IndexTabRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any
	local TrueWordsRules = require(Shared:WaitForChild("TrueWordsRules")) :: any

	local function on(_flag: string): boolean
		return true
	end
	local function off(_flag: string): boolean
		return false
	end
	local function all(flag: string): boolean
		return flag ~= TrueWordsRules.FLAG
	end

	-- Runs `fn` with `flags` on in LiveFlags, for the lines whose module asks it itself.
	local function with(flags: { [string]: boolean }, fn: () -> ())
		local real = LiveFlags.isOn
		LiveFlags.isOn = function(flag: string): boolean
			return flags[flag] == true
		end
		local ok, err = pcall(fn)
		LiveFlags.isOn = real
		if not ok then
			error(err, 0)
		end
	end

	describe("TrueWordsRules (issue 4398)", function()
		it("is off by default and then leaves every line as it was", function()
			expect(LiveFlags.isOn(TrueWordsRules.FLAG)).to.equal(false)
			for line in TrueWordsRules.LINES do
				expect(TrueWordsRules.now(line)).to.equal(line)
			end
			expect(TrueWordsRules.now("Star crate + 2000 coins", off)).to.equal(
				"Star crate + 2000 coins"
			)
			expect(TrueWordsRules.notice("Spa Tier 2 is ready!")).to.equal("Spa Tier 2 is ready!")
		end)

		it("says where a crate comes from by the name on the button", function()
			expect(CrateShelfRules.fromText("normal", all)).to.equal("Check in and gifts")
			expect(CrateShelfRules.fromText("normal", on)).to.equal("Daily and gifts")
			expect(string.match(CrateShelfRules.fromText("good", on), "^Daily days? %d") ~= nil).to.equal(
				true
			)
			for kind in CrateShelfRules.FROM do
				local text = CrateShelfRules.fromText(kind, on)
				expect(string.find(text, "Check in", 1, true)).to.equal(nil)
			end
		end)

		it("sends a player for Starcoat to the stand in town", function()
			local source = IndexTabRules.PET_SOURCES.Starcoat
			expect(TrueWordsRules.now(source, on)).to.equal("The Free Pet stand in town")
		end)

		it("writes every crate with capitals", function()
			with({ trueWords = true }, function()
				expect(CrateViewRules.title("gift")).to.equal("Gift Crate")
				expect(CrateViewRules.title("star")).to.equal("Star Crate")
				expect(TrueWordsRules.now(GiftViewRules.CRATE)).to.equal("Gift Crate")
				expect(TrueWordsRules.now(ExpeditionRules.REWARD_WORDS.goodCrate)).to.equal(
					"A Royal Crate"
				)
			end)
			expect(CrateViewRules.title("gift")).to.equal("Gift crate")
			expect(CrateViewRules.title("star")).to.equal("Star crate")
			local star = { crate = "star", coins = 1000, scaled = true, text = "Star crate" }
			expect(CheckinRules.textFor(star, 1, on)).to.equal("Star Crate + 1000 coins")
			expect(CheckinRules.textFor(star, 1, off)).to.equal("Star crate + 1000 coins")
			-- a plain "crate" and words that only hold one stay
			expect(TrueWordsRules.now("A crate is yours!", on)).to.equal("A crate is yours!")
		end)

		it("sends nobody to a Build board on the first upgrade card", function()
			local facts = { build = true }
			local before = BubbleRules.pick(facts, {}, all)
			local after = BubbleRules.pick(facts, {}, on)
			expect(before.line).to.equal("Head to the Build board.")
			expect(after.line).to.equal("Pick one in the Build menu.")
			expect(after.title).to.equal(before.title)
			expect(after.showMe).to.equal(before.showMe)
			expect(BubbleRules.get("build").id).to.equal("build")
		end)

		it("says Spa Level in the build notices, as the menus do", function()
			local ready = `{BuildRules.ITEMS.SpaTier2.name} is ready!`
			expect(ready).to.equal("Spa Tier 2 is ready!")
			with({ trueWords = true, plainWords = true }, function()
				expect(TrueWordsRules.notice(ready)).to.equal("Spa Level 2 is ready!")
				expect(TrueWordsRules.notice("Reach Spa Tier 3 first")).to.equal(
					"Reach Spa Level 3 first"
				)
			end)
		end)
	end)
end
