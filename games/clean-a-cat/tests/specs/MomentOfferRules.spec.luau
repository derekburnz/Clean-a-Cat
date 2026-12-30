--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventTallyRules = require(Shared:WaitForChild("EventTallyRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MomentOfferRules = require(Shared:WaitForChild("MomentOfferRules"))
local ShopTrackRules = require(Shared:WaitForChild("ShopTrackRules"))

local function set(...: string): (key: string) -> boolean
	local has: { [string]: boolean } = {}
	for _, key in { ... } do
		has[key] = true
	end
	return function(key: string): boolean
		return has[key] == true
	end
end

local ON = set("momentOffer", "passes", "coinLadder", "quadCoins")
local PRICES: { [string]: number } = { DoubleCoins = 5, TripleCoins = 20, QuadCoins = 40, Lou = 30 }
local function price(key: string): unknown
	return PRICES[key]
end

-- What SpaService pays for a wash worth `base`, written out here on its own: the coin passes on the wash's pay, Roblox
-- Plus beside them, then Lucky Hour and the event each on that sum.
type Pay = { times: number, sponge: boolean, plus: number, lucky: boolean, event: number? }
local function paid(base: number, pay: Pay, big: boolean): any
	local share = if big
		then pay.times - 1 + (if pay.sponge then 2 else 0)
		else pay.times * (if pay.sponge then 1.2 else 1) - 1
	local pass = math.floor(base * share + 0.5)
	local sum = base + pass + pay.plus
	return {
		cat = "Mochi",
		rarity = "Common",
		stars = 1,
		isNew = false,
		full = true,
		mascot = false,
		coins = base - 7,
		tip = 4,
		bonus = 3,
		pass = pass,
		plus = pay.plus,
		lucky = if pay.lucky then sum else 0,
		event = if pay.event then math.floor(sum * (pay.event - 1) + 0.5) else 0,
	}
end
local function total(recap: any): number
	return recap.coins
		+ recap.tip
		+ recap.bonus
		+ recap.pass
		+ recap.plus
		+ recap.lucky
		+ recap.event
end

return function()
	describe("MomentOfferRules", function()
		it("is a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[MomentOfferRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, MomentOfferRules.FLAG) ~= nil).to.equal(true)
			expect(MomentOfferRules.offer(price, set(), set("passes"), false)).to.equal(nil)
			expect(MomentOfferRules.offer(price, set(), set("momentOffer"), false)).to.equal(nil)
		end)

		it("offers the next coin pass not owned, and nothing once every one is", function()
			local function key(...: string): string?
				local offer = MomentOfferRules.offer(price, set(...), ON, false)
				return offer and offer.key
			end
			expect(key()).to.equal("DoubleCoins")
			expect(key("DoubleCoins")).to.equal("TripleCoins")
			expect(key("DoubleCoins", "TripleCoins")).to.equal("QuadCoins")
			expect(key("DoubleCoins", "TripleCoins", "QuadCoins")).to.equal(nil)
			local offer = MomentOfferRules.offer(price, set(), ON, false)
			expect(offer and offer.price).to.equal(5)
			expect(offer and offer.name).to.equal("2x Coins")
		end)

		it("offers nothing without a price, and rests once a prompt was closed", function()
			local function none(_key: string): unknown
				return nil
			end
			expect(MomentOfferRules.offer(none, set(), ON, false)).to.equal(nil)
			expect(MomentOfferRules.offer(price, set(), ON, true)).to.equal(nil)
		end)

		it("shows from the second paid wash, on at most one recap in three", function()
			local shown: { number } = {}
			local last: number? = nil
			for wash = 1, 12 do
				if MomentOfferRules.recapDue(wash, last) then
					last = wash
					table.insert(shown, wash)
				end
			end
			expect(shown).to.deepEqual({ 2, 5, 8, 11 })
		end)

		it("says exactly what the server would have paid more", function()
			local rungs: { { any } } = {
				{ "DoubleCoins", 1, 2, {} },
				{ "TripleCoins", 2, 3, { "DoubleCoins" } },
				{ "QuadCoins", 3, 4, { "DoubleCoins", "TripleCoins" } },
			}
			local looked = 0
			for _, rung in rungs do
				for _, sponge in { false, true } do
					for _, big in { false, true } do
						for _, lucky in { false, true } do
							for _, event in { 0, 1.5, 2 } do
								for _, plus in { 0, 9 } do
									for _, base in { 11, 33, 40, 257 } do
										local value: number? = if event > 0 then event else nil
										local function wash(times: number): any
											return paid(base, {
												times = times,
												sponge = sponge,
												plus = plus,
												lucky = lucky,
												event = value,
											}, big)
										end
										local owned = table.clone(rung[4])
										if sponge then
											table.insert(owned, "GoldenSponge")
										end
										local isOn = if big
											then set("momentOffer", "spongeBig")
											else set("momentOffer")
										local now = wash(rung[2])
										expect(
											MomentOfferRules.extra(
												now,
												rung[1],
												set(table.unpack(owned)),
												isOn,
												value
											)
										).to.equal(total(wash(rung[3])) - total(now))
										looked += 1
									end
								end
							end
						end
					end
				end
			end
			expect(looked).to.equal(576)
		end)

		it("shows no number it cannot stand behind", function()
			local function extra(recap: any, owned: { string }?, event: number?): number?
				return MomentOfferRules.extra(
					recap,
					"DoubleCoins",
					set(table.unpack(owned or {})),
					ON,
					event
				)
			end
			local plain: Pay = { times = 1, sponge = false, plus = 0, lucky = false }
			expect(extra(paid(40, plain, false))).to.equal(40)
			local suds = paid(40, plain, false)
			suds.mascot = true
			expect(extra(suds)).to.equal(nil)
			local first = paid(40, plain, false)
			first.opening = 200
			expect(extra(first)).to.equal(nil)
			-- the sponge came after the pay, or the event ended or changed since
			expect(extra(paid(40, plain, false), { "GoldenSponge" })).to.equal(nil)
			local event =
				paid(40, { times = 1, sponge = false, plus = 0, lucky = false, event = 2 }, false)
			expect(extra(event, nil, 2)).to.equal(80)
			expect(extra(event, nil, nil)).to.equal(nil)
			expect(extra(event, nil, 1.5)).to.equal(nil)
		end)

		it("counts a row seen only for our own coin passes and places", function()
			local shown = MomentOfferRules.shown
			expect(shown("offer", "DoubleCoins", "recap")).to.deepEqual({ "DoubleCoins", "recap" })
			expect(shown("offer", "Lou", "recap")).to.equal(nil)
			expect(shown("offer", "DoubleCoins", "nowhere")).to.equal(nil)
			expect(shown("offer", { "DoubleCoins" }, 5)).to.equal(nil)
			expect(shown("tap", "DoubleCoins", "recap")).to.equal(nil)
			-- the Shop's own reports share the remote, so the word must not be one of theirs
			expect(table.find(ShopTrackRules.WHATS, MomentOfferRules.SHOWN)).to.equal(nil)
			expect(EventTallyRules.EVENTS.offer_shown).to.be.ok()
		end)

		it("says it in calm words, with the place names the server knows", function()
			local offer = MomentOfferRules.offer(price, set(), ON, false) :: MomentOfferRules.Offer
			expect({ MomentOfferRules.words(offer) }).to.deepEqual({ "2x Coins", "on every wash" })
			offer.extra = 40
			expect({ MomentOfferRules.words(offer) }).to.deepEqual({ "+40 more", "with 2x Coins" })
			expect(MomentOfferRules.says(offer)).to.equal("+40 more with 2x Coins, 5 Robux")
			expect(MomentOfferRules.PLACES).to.deepEqual({
				"recap",
				"short_build",
				"short_supplies",
			})
			for _, place in MomentOfferRules.PLACES do
				expect((ShopTrackRules.PLACES :: any)[place]).to.equal(nil)
			end
		end)
	end)
end
