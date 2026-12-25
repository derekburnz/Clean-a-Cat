--!strict
-- FreePetViewRules (issue 3599, switch freePetCard): the free pet card's two gift cards at each step: Join, then Claim
-- on gift 1 with its pets and chances and the coins chip; gift 2 locked with why, then counting down, then Claim; a
-- green "Yours!" on each once taken.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local FreePetViewRules = require(Shared:WaitForChild("FreePetViewRules"))
local FreeRewardRules = require(Shared:WaitForChild("FreeRewardRules"))
local GiftViewRules = require(Shared:WaitForChild("GiftViewRules"))
local GroupCratesRules = require(Shared:WaitForChild("GroupCratesRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

-- every switch on but freePetSolo: the two cards side by side; one crate a join (groupCrates has its own spec)
local function all(key: string): boolean
	return key ~= FreePetViewRules.SOLO_FLAG and key ~= GroupCratesRules.FLAG
end

local function solo(key: string): boolean
	return key ~= GroupCratesRules.FLAG
end

local function state(
	stage: number?,
	group: boolean,
	claimed: boolean,
	paid: boolean,
	played: number,
	playClaimed: boolean
): GiftViewRules.State
	return {
		lit = true,
		favourite = false,
		group = group,
		claimed = claimed,
		verify = "",
		coinsPaid = paid,
		stage = stage,
		free = {
			likeAsked = false,
			likeIn = 0,
			likeClaimed = paid,
			played = played,
			playClaimed = playClaimed,
		},
	}
end

return function()
	describe("FreePetViewRules", function()
		it("ships off and needs everything the card reads", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FreePetViewRules.FLAG]).to.equal(true)
			expect(FreePetViewRules.on(all)).to.equal(true)
			for _, key in FreePetViewRules.NEEDS do
				expect(FreePetViewRules.on(function(flag: string): boolean
					return flag ~= key
				end)).to.equal(false)
			end
			expect(FreePetViewRules.on(function(flag: string): boolean
				return flag ~= FreePetViewRules.FLAG
			end)).to.equal(false)
		end)

		it(
			"offers gift 1 with Join, its pets and chances and the coins, and locks gift 2",
			function()
				local gifts = FreePetViewRules.gifts(state(1, false, false, false, 600, false), all)
				expect(#gifts).to.equal(2)
				local one, two = gifts[1], gifts[2]
				expect(one.number).to.equal(1)
				expect(one.name).to.equal("Gift Crate") -- (trueWords) `all` has every switch on
				expect(one.icon).to.equal(CrateRules.icon(CrateRules.GIFT_KIND, all))
				expect(one.coins).to.equal(FreeRewardRules.LIKE_COINS)
				expect(one.action and one.action.text).to.equal("Join")
				expect(one.action and one.action.key).to.equal("claim")
				expect(one.line).to.equal(FreePetViewRules.JOIN_NOTE)
				-- odds always shown: every pet the gift crate can give, the chances adding to 100
				local pets = one.pets or {}
				expect(#pets).to.equal(#CrateRules.odds(CrateRules.GIFT_KIND))
				local sum = 0
				for _, odds in pets do
					sum += odds.percent
				end
				expect(sum).to.equal(100)
				-- gift 2 says why it waits, with the gift crate's picture, and has no button
				expect(two.number).to.equal(2)
				expect(two.locked).to.equal(true)
				expect(two.action).to.equal(nil)
				expect(two.pill).to.equal(FreePetViewRules.AFTER)
				expect(two.pillIcon).to.equal(one.icon)
				expect(two.name).to.equal(CrateRules.goodName(all))
				expect(two.bar and two.bar.text).to.equal("10 / 30 min")
			end
		)

		it("turns Join into Claim once joined, and answers each check", function()
			local joined = FreePetViewRules.gifts(state(1, true, false, false, 0, false), all)[1]
			expect(joined.action and joined.action.text).to.equal("Claim")
			expect(joined.action and joined.action.style).to.equal("claim")
			expect(joined.line).to.equal(FreePetViewRules.GIFT_LINE)
			local notYet = state(1, true, false, false, 0, false)
			notYet.verify = "notYet"
			local gift = FreePetViewRules.gifts(notYet, all)[1]
			expect(gift.action and gift.action.text).to.equal("Join")
			expect(gift.line).to.equal(FreePetViewRules.NOT_YET_NOTE)
			local waiting = state(1, false, false, false, 0, false)
			waiting.verify = "wait"
			expect(FreePetViewRules.gifts(waiting, all)[1].line).to.equal(
				FreePetViewRules.WAIT_NOTE
			)
		end)

		it("offers only the coins to a save that took the gift before the group check", function()
			local gift = FreePetViewRules.gifts(state(1, false, true, false, 0, false), all)[1]
			expect(gift.done).to.equal(false)
			expect(gift.icon).to.equal("Coins")
			expect(gift.pets).to.equal(nil)
			expect(gift.coins).to.equal(nil)
			expect(gift.action and gift.action.text).to.equal("Join")
		end)

		it("counts gift 2 down after gift 1, then offers its Claim", function()
			local gifts = FreePetViewRules.gifts(
				state(2, true, true, true, FreeRewardRules.PLAY_SECONDS - 61, false),
				all
			)
			expect(gifts[1].done).to.equal(true)
			expect(gifts[1].pill).to.equal(FreePetViewRules.YOURS)
			expect(gifts[1].coins).to.equal(nil)
			expect(gifts[2].locked).to.equal(false)
			expect(gifts[2].action).to.equal(nil)
			expect(gifts[2].pill).to.equal("2 min to go")
			expect(gifts[2].pillIcon).to.equal("Clock")
			local ready = FreePetViewRules.gifts(
				state(2, true, true, true, FreeRewardRules.PLAY_SECONDS + 5, false),
				all
			)[2]
			expect(ready.action and ready.action.key).to.equal("playClaim")
			expect(ready.action and ready.action.text).to.equal("Claim")
			expect(ready.bar and ready.bar.fill).to.equal(1)
			expect(ready.bar and ready.bar.text).to.equal("30 / 30 min")
		end)

		it("shows both as yours once taken, with thanks under them", function()
			local gifts = FreePetViewRules.gifts(state(3, true, true, true, 4000, true), all)
			for _, gift in gifts do
				expect(gift.done).to.equal(true)
				expect(gift.action).to.equal(nil)
				expect(gift.pill).to.equal(FreePetViewRules.YOURS)
			end
			expect(FreePetViewRules.footer(gifts)).to.equal(FreePetViewRules.THANKS)
			local early = FreePetViewRules.gifts(state(1, false, false, false, 0, false), all)
			expect(FreePetViewRules.footer(early)).to.equal(GiftViewRules.LIKE_ASK)
		end)

		it(
			"(freePetSolo) shows only the group gift crate until it is taken, then the next gift",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[FreePetViewRules.SOLO_FLAG]).to.equal(true)
				local join = FreePetViewRules.gifts(state(1, false, false, false, 600, false), solo)
				expect(#join).to.equal(1)
				expect(join[1].key).to.equal("group")
				local joinAction = join[1].action
				expect(joinAction and joinAction.text).to.equal("Join")
				expect(join[1].pets).to.be.ok()
				-- no like ask beside the Join
				expect(FreePetViewRules.footer(join, true)).to.equal("")
				local joined =
					FreePetViewRules.gifts(state(1, true, false, false, 1900, false), solo)
				expect(#joined).to.equal(1)
				local claimAction = joined[1].action
				expect(claimAction and claimAction.text).to.equal("Claim")
				-- the coins-only save still has its group step first
				local coins = FreePetViewRules.gifts(state(1, false, true, false, 0, false), solo)
				expect(#coins).to.equal(1)
				expect(coins[1].key).to.equal("group")
				-- gift 1 taken: the playtime crate alone, never locked
				local play = FreePetViewRules.gifts(state(2, true, true, true, 1260, false), solo)
				expect(#play).to.equal(1)
				expect(play[1].key).to.equal("play")
				expect(play[1].locked).to.equal(false)
				-- all taken: the last gift as yours, with thanks
				local done = FreePetViewRules.gifts(state(3, true, true, true, 4000, true), solo)
				expect(#done).to.equal(1)
				expect(done[1].key).to.equal("play")
				expect(done[1].done).to.equal(true)
				expect(FreePetViewRules.footer(done, true)).to.equal(FreePetViewRules.THANKS)
				-- no playtime gift in the state: the group gift alone, done or not
				local noFree = state(3, true, true, true, 0, true)
				noFree.free = nil
				local only = FreePetViewRules.gifts(noFree, solo)
				expect(#only).to.equal(1)
				expect(only[1].key).to.equal("group")
			end
		)

		it("reads a missing stage as the first, and a NaN playtime as none", function()
			local gifts = FreePetViewRules.gifts(state(nil, false, false, false, 0 / 0, false), all)
			expect(gifts[2].locked).to.equal(true)
			local bar = gifts[2].bar
			expect(bar).to.be.ok()
			if bar then
				expect(bar.fill).to.equal(0)
			end
			local noFree = state(1, false, false, false, 0, false)
			noFree.free = nil
			expect(#FreePetViewRules.gifts(noFree, all)).to.equal(1)
		end)
	end)
end
