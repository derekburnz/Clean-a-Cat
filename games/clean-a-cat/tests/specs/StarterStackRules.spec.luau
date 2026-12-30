--!strict
local function noPrice(_key: string): unknown
	return nil
end

return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local CoinBoostViewRules = require(Shared.CoinBoostViewRules)
	local PreloadRules = require(Shared.PreloadRules)
	local StarterStackRules = require(Shared.StarterStackRules)
	local StarterViewRules = require(Shared.StarterViewRules)

	local function only(...: string): (string) -> boolean
		local on = { ... }
		return function(flag: string): boolean
			return table.find(on, flag) ~= nil
		end
	end
	local function icons(isOn: (string) -> boolean): string
		local names: { string } = {}
		for _, piece in StarterStackRules.pile(isOn) do
			table.insert(names, piece.icon)
		end
		return table.concat(names, " ")
	end
	local function light(part: number): number
		return if part <= 0.04045 then part / 12.92 else ((part + 0.055) / 1.055) ^ 2.4
	end
	local function luminance(colour: Color3): number
		return 0.2126 * light(colour.R) + 0.7152 * light(colour.G) + 0.0722 * light(colour.B)
	end

	describe("StarterStackRules", function()
		it("piles up every thing the pack holds, once, whatever its switches", function()
			for _, isOn in
				{
					only(),
					only("starterPet"),
					only("starterBuilder"),
					only("starterTriple", "starterPet"),
					only("starterBuilder", "starterTriple", "starterPet"),
				}
			do
				local seen: { [string]: boolean } = {}
				local count = 0
				for _, piece in StarterStackRules.pile(isOn) do
					expect(seen[piece.icon]).to.equal(nil)
					seen[piece.icon] = true
					count += 1
				end
				local want = if isOn("starterPet") then 1 else 0
				for _, item in StarterViewRules.items(noPrice, isOn) do
					expect(seen[item.icon]).to.equal(true)
					want += 1
				end
				expect(count).to.equal(want)
			end
		end)

		it("lays the pack's own pet in front, and the pet slot there with no pet", function()
			local names = string.split(icons(only("starterPet", "starterTriple")), " ")
			expect(names[#names]).to.equal(StarterViewRules.PET_ICON)
			names = string.split(icons(only("starterTriple")), " ")
			expect(names[#names]).to.equal("ShopPetSlot2")
		end)

		it("keeps every thing in the pile's square but for a small overhang", function()
			for _, piece in StarterStackRules.pile(only("starterPet")) do
				expect(piece.x - piece.side / 2 > -0.1).to.equal(true)
				expect(piece.x + piece.side / 2 < 1.1).to.equal(true)
				expect(piece.y - piece.side / 2 > -0.1).to.equal(true)
				expect(piece.y + piece.side / 2 < 1.1).to.equal(true)
			end
		end)

		it("shows the 20 minutes and no other note", function()
			local on = only("starterTwenty")
			expect(StarterStackRules.time("19:35", on)).to.equal("19:35")
			expect(StarterStackRules.time("0:00", on)).to.equal("0:00")
			expect(StarterStackRules.time("19:35", only())).to.equal(nil)
			expect(StarterStackRules.time("1d 20h", on)).to.equal(nil)
			expect(StarterStackRules.time(StarterViewRules.NO_CLOCK, on)).to.equal(nil)
			expect(StarterStackRules.time(nil, on)).to.equal(nil)
		end)

		it("gives the launch coin offer its spot back", function()
			expect(StarterStackRules.on(only("starterStack"), false)).to.equal(true)
			expect(StarterStackRules.on(only("starterStack"), true)).to.equal(false)
			expect(StarterStackRules.on(only(), false)).to.equal(false)
		end)

		it("keeps every colour of the rainbow readable on the ink edge", function()
			local ink = luminance(Color3.fromHex("662E37")) -- Kit.INK
			for step = 0, StarterStackRules.STEPS - 1 do
				for _, colour in StarterStackRules.sweep(step) do
					local ratio = (luminance(colour) + 0.05) / (ink + 0.05)
					expect(ratio >= StarterStackRules.LEAST).to.equal(true)
				end
			end
		end)

		it("is at least a quarter smaller each way with offerSmall, on every screen", function()
			for _, short in { true, false } do
				local was = StarterStackRules.sizes(only("starterStack"), short)
				local now = StarterStackRules.sizes(only("starterStack", "offerSmall"), short)
				expect(now.pile + now.side <= 0.75 * (was.pile + was.side)).to.equal(true)
				expect(now.pile + now.foot <= 0.75 * (was.pile + was.foot)).to.equal(true)
			end
		end)

		it("gives the pack's name room without a wider piece (starterTitle, issue 5364)", function()
			for _, short in { true, false } do
				local was = StarterStackRules.sizes(only("starterStack", "offerSmall"), short)
				local now = StarterStackRules.sizes(
					only("starterStack", "offerSmall", "starterTitle"),
					short
				)
				expect(was.title).to.equal(nil)
				expect(now.title ~= nil and now.head ~= nil).to.equal(true)
				expect(now.pile + now.side <= was.pile + was.side).to.equal(true)
			end
		end)

		it("comes round to where it began with no jump", function()
			local first, again =
				StarterStackRules.sweep(0), StarterStackRules.sweep(StarterStackRules.STEPS)
			for index, colour in first do
				expect(colour).to.equal(again[index])
			end
		end)

		it("colours the 2x money's words and no other button's", function()
			local on = only("starterStack", "coinBoostButton")
			local window = CoinBoostViewRules.WINDOW
			expect(CoinBoostViewRules.rainbow(on, window, "5")).to.equal(true)
			expect(CoinBoostViewRules.rainbow(on, window, "")).to.equal(false)
			expect(CoinBoostViewRules.rainbow(on, "Shop", "Shop")).to.equal(false)
			expect(CoinBoostViewRules.rainbow(only("coinBoostButton"), window, "5")).to.equal(false)
		end)

		it("has its pictures in before the HUD shows", function()
			for _, piece in
				StarterStackRules.pile(
					only(
						"starterPet",
						"starterTriple",
						"starterBuilder",
						"builderGone",
						"buildInstant"
					)
				)
			do
				expect(table.find(PreloadRules.HUD_FIRST, piece.icon) ~= nil).to.equal(true)
			end
		end)
	end)
end
