--!strict
return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local CrateRules = require(Shared.CrateRules)
	local FreePetSignRules = require(Shared.FreePetSignRules)
	local FreePetViewRules = require(Shared.FreePetViewRules)
	local GiftRules = require(Shared.GiftRules)
	local GroupCratesRules = require(Shared.GroupCratesRules)
	local LiveFlags = require(Shared.LiveFlags)

	local KIND = CrateRules.GIFT_KIND
	local function on(_flag: string): boolean
		return true
	end
	local function off(flag: string): boolean
		return flag ~= GroupCratesRules.FLAG
	end
	local function save(claimed: boolean, crates: number): any
		return { crates = { [KIND] = crates }, giftClaimed = claimed, asks = {} }
	end
	local function card(group: boolean, claimed: boolean, stage: number): any
		return {
			lit = true,
			favourite = false,
			group = group,
			claimed = claimed,
			verify = "",
			coinsPaid = claimed,
			stage = stage,
			free = {
				likeAsked = false,
				likeIn = 0,
				likeClaimed = claimed,
				played = 0,
				playClaimed = false,
			},
		}
	end

	describe("GroupCratesRules", function()
		it("ships behind a switch that starts off and needs the gift crate", function()
			expect(LiveFlags.OFF_BY_DEFAULT[GroupCratesRules.FLAG]).to.equal(true)
			expect(GroupCratesRules.count(on)).to.equal(3)
			expect(GroupCratesRules.count(off)).to.equal(1)
			expect(GroupCratesRules.count(function(flag: string): boolean
				return flag ~= CrateRules.GIFT_FLAG
			end)).to.equal(1)
		end)

		it("gives a new join three crates once, and no top up after", function()
			local s = save(false, 0)
			local count = GroupCratesRules.count(on)
			expect(GiftRules.giveCrate(s, KIND, count)).to.equal(true)
			GroupCratesRules.mark(s, count)
			expect(GiftRules.giveCrate(s, KIND, count)).to.equal(false)
			expect(GroupCratesRules.topUp(s, on)).to.equal(0)
			expect(s.crates[KIND]).to.equal(3)
		end)

		it("tops up an earlier join by two, once, opened or not", function()
			for _, held in { 0, 1 } do
				local s = save(true, held)
				expect(GroupCratesRules.topUp(s, off)).to.equal(0)
				expect(GroupCratesRules.topUp(s, on)).to.equal(2)
				expect(GroupCratesRules.topUp(s, on)).to.equal(0)
				expect(s.crates[KIND]).to.equal(held + 2)
			end
		end)

		it("gives nothing extra to a save with no join, and marks no single crate", function()
			local s = save(false, 0)
			expect(GroupCratesRules.topUp(s, on)).to.equal(0)
			GroupCratesRules.mark(s, 1)
			expect(next(s.asks)).to.equal(nil)
		end)

		it("shows three crates, their chances and the 2x coins on the card", function()
			local gift = FreePetViewRules.gifts(card(false, false, 1), on)[1]
			expect(gift.times).to.equal(3)
			expect(gift.boost).to.equal(10) -- (groupGift, issue 4748) the join's own time, 15 with it off
			expect(string.sub(gift.name, 1, 2)).to.equal("3 ")
			expect(#(gift.pets :: any) > 0).to.equal(true)
			local old = FreePetViewRules.gifts(card(false, false, 1), off)[1]
			expect(old.times).to.equal(nil)
			expect(old.boost).to.equal(nil)
		end)

		it("asks for a like in kind words beside the Join, tied to nothing", function()
			local gifts = FreePetViewRules.gifts(card(false, false, 1), on)
			expect(FreePetViewRules.footer(gifts, true, true)).to.equal(GroupCratesRules.LIKE_ASK)
			expect(FreePetViewRules.footer(gifts, true)).to.equal("")
			for _, word in { "gift", "crate", "coin", "free", "get", "need" } do
				expect(string.find(string.lower(GroupCratesRules.LIKE_ASK), word, 1, true)).to.equal(
					nil
				)
			end
		end)

		it("says three on the town's sign", function()
			expect(FreePetSignRules.headline(on)).to.equal("3 FREE PETS!")
			expect(FreePetSignRules.headline(off)).to.equal(FreePetSignRules.HEADLINE)
			local join =
				FreePetSignRules.view(FreePetViewRules.gifts(card(false, false, 1), on)) :: any
			expect(join.line).to.equal("Get 3 free pets")
			local claim =
				FreePetSignRules.view(FreePetViewRules.gifts(card(true, false, 1), on)) :: any
			expect(claim.line).to.equal("Take your 3 free pets")
		end)

		it("words the notices", function()
			expect(GroupCratesRules.words(3)).to.equal("3 gift crates")
			expect(GroupCratesRules.words(1)).to.equal("a gift crate")
			expect(GroupCratesRules.topUpText(2)).to.equal(
				"2 more gift crates for being in our group!"
			)
		end)
	end)
end
