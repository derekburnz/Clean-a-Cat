--!strict
return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local GroupAskRules = require(Shared.GroupAskRules)
	local GuideRules = require(Shared.GuideRules)
	local LiveFlags = require(Shared.LiveFlags)
	local Remotes = require(Shared.Remotes)
	local RecapRules = require(Shared.RecapRules)

	local function state(over: { [string]: any }): any
		local s: { [string]: any } =
			{ played = 0, place = 0, claimed = false, declined = false, waiting = false }
		for key, value in over do
			s[key] = value
		end
		return s :: any
	end
	local function without(...: string): (string) -> boolean
		local off = { ... }
		return function(flag: string): boolean
			return table.find(off, flag) == nil
		end
	end

	describe("GroupAskRules", function()
		it(
			"lets the Starter Pack's 20 minutes start only once the offer is answered (4746)",
			function()
				local ready = GroupAskRules.packReady
				-- not answered: never, however long they play
				expect(ready(true, state({ played = 9999, place = 9 }), true)).to.equal(false)
				-- answered by hand: at once, also before the first session has settled
				for _, answer in { "claimed", "declined", "waiting" } do
					expect(ready(true, state({ place = 2, [answer] = true }), false)).to.equal(true)
					expect(ready(true, state({ played = 165, [answer] = true }), false)).to.equal(
						true
					)
					-- a gift taken in the first minutes does not bring the pack into the tutorial
					expect(ready(true, state({ played = 164, place = 1, [answer] = true }), true)).to.equal(
						false
					)
				end
				-- a member is never asked: as soon as the first session has settled
				expect(ready(true, state({ played = 165, member = true }), true)).to.equal(true)
				expect(ready(true, state({ played = 165, member = true }), false)).to.equal(false)
				-- no group offer in the game: nothing to wait for
				expect(ready(false, state({ played = 165 }), true)).to.equal(true)
				expect(ready(false, state({ played = 165 }), false)).to.equal(false)
				-- while the pack's minutes run the spot is the pack's
				expect(GroupAskRules.due(state({ played = 9999, packRuns = true }))).to.equal(false)
				expect(GroupAskRules.due(state({ played = 9999, packRuns = false }))).to.equal(true)
			end
		)

		it(
			"gives the join its own 10 minutes with groupGift, and leaves Lucky Hour at 15",
			function()
				local CheckinRules = require(Shared.CheckinRules)
				expect(LiveFlags.OFF_BY_DEFAULT[GroupAskRules.GIFT_FLAG]).to.equal(true)
				expect(GroupAskRules.gifts(without())).to.equal(true)
				expect(GroupAskRules.gifts(without("groupGift"))).to.equal(false)
				expect(GroupAskRules.gifts(without("groupAsk"))).to.equal(false)
				expect(GroupAskRules.boostSeconds(without())).to.equal(600)
				expect(GroupAskRules.boostSeconds(without("groupGift"))).to.equal(900)
				expect(CheckinRules.LUCKY_SECONDS).to.equal(900)
			end
		)

		it("gives the spot to the pack when the offer was passed over (5143)", function()
			local far = { played = 165, passed = true }
			expect(GroupAskRules.due(state(far))).to.equal(false)
			expect(GroupAskRules.packReady(true, state(far), true)).to.equal(true)
			expect(GroupAskRules.packReady(true, state(far), false)).to.equal(false)
			expect(GroupAskRules.packReady(true, state({ played = 100, passed = true }), true)).to.equal(
				false
			)
			-- only for a pack still to come, with every switch it needs
			expect(GroupAskRules.passes(without(), false)).to.equal(true)
			expect(GroupAskRules.passes(without(), true)).to.equal(false)
			for _, flag in { "packAfterGift", "starterPack", "starterTwenty", "groupAsk" } do
				expect(GroupAskRules.passes(without(flag), false)).to.equal(false)
			end
		end)

		it("keeps a way in to the gift from the moment the pack has the spot (5143)", function()
			expect(GroupAskRules.lights(without(), true)).to.equal(true)
			expect(GroupAskRules.lights(without(), false)).to.equal(false)
			expect(GroupAskRules.lights(without("packAfterGift"), true)).to.equal(false)
		end)

		it("counts only the seconds on screen, and tells at two minutes, then again", function()
			local count, tell = 0, false
			for _ = 1, 119 do
				count, tell = GroupAskRules.ignored(count, true, 1)
				expect(tell).to.equal(false)
			end
			count, tell = GroupAskRules.ignored(count, false, 60)
			expect(count).to.equal(119)
			expect(tell).to.equal(false)
			count, tell = GroupAskRules.ignored(count, true, 1)
			expect(tell).to.equal(true)
			expect(count).to.equal(110)
		end)

		it("never asks a member the server found", function()
			expect(GroupAskRules.due(state({ played = 9999, member = true }))).to.equal(false)
			expect(GroupAskRules.due(state({ played = 9999, member = false }))).to.equal(true)
		end)

		it("ships behind a switch that starts off, with its remote listed", function()
			expect(LiveFlags.OFF_BY_DEFAULT[GroupAskRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, GroupAskRules.REMOTE)).to.be.ok()
		end)

		it("needs the gift and its verified join; the boost also needs the card's clock", function()
			expect(GroupAskRules.on(without())).to.equal(true)
			for _, flag in { "groupAsk", "giftStand", "pets", "groupVerify", "joinPromptCheck" } do
				expect(GroupAskRules.on(without(flag))).to.equal(false)
				expect(GroupAskRules.boosts(without(flag))).to.equal(false)
			end
			expect(GroupAskRules.boosts(without())).to.equal(true)
			expect(GroupAskRules.boosts(without("checkinCard"))).to.equal(false)
			expect(GroupAskRules.boosts(without("checkinPlus", "checkinBest"))).to.equal(false)
		end)

		it(
			"is due from the tutorial's end or the first goal's claim, until a join or a no",
			function()
				expect(GroupAskRules.due(state({ played = 164, place = 1 }))).to.equal(false)
				expect(GroupAskRules.due(state({ played = 165 }))).to.equal(true)
				expect(GroupAskRules.due(state({ place = 2 }))).to.equal(true)
				for _, stop in { "claimed", "declined", "waiting" } do
					expect(GroupAskRules.due(state({ played = 9999, place = 9, [stop] = true }))).to.equal(
						false
					)
				end
			end
		)

		it("reads the guide's place in any of its lists", function()
			expect(GroupAskRules.place(nil)).to.equal(0)
			expect(GroupAskRules.place(GuideRules.PATH_BASE + 1)).to.equal(1)
			expect(GroupAskRules.place(GuideRules.PATH_BASE + 2)).to.equal(2)
			expect(GroupAskRules.place(GuideRules.VARIETY_BASE + 1)).to.equal(1)
		end)

		it("names every switch its words read", function()
			for _, flag in
				{
					"groupCrates",
					"giftCrate",
					"checkinCard",
					"checkinPlus",
					"checkinBest",
					"groupGift",
				}
			do
				expect(table.find(GroupAskRules.WORD_FLAGS, flag)).to.be.ok()
			end
		end)

		it("takes five reports and nothing else", function()
			for _, good in { "shown", "open", "join", "no", "ignored" } do
				expect(GroupAskRules.cleanReport(good)).to.equal(good)
			end
			for _, bad in { "joined", true, 1, {} } :: { any } do
				expect(GroupAskRules.cleanReport(bad)).to.equal(nil)
			end
		end)

		it(
			"tells the server what the prompt said, and nothing after a tile's closed prompt",
			function()
				expect(GroupAskRules.afterPrompt("Joined", true)).to.equal("joined")
				expect(GroupAskRules.afterPrompt("AlreadyMember", false)).to.equal("joined")
				expect(GroupAskRules.afterPrompt("None", true)).to.equal(nil)
				expect(GroupAskRules.afterPrompt("None", false)).to.equal(true)
				expect(GroupAskRules.afterPrompt("JoinRequestPending", true)).to.equal(true)
				expect(GroupAskRules.afterPrompt(nil, true)).to.equal(true)
			end
		)

		it("looks past the minute Roblox's answer can be old, in order", function()
			local last = 0
			for _, at in GroupAskRules.LOOKS do
				expect(at > last).to.equal(true)
				last = at
			end
			expect(last > 60).to.equal(true)
		end)

		it("says everything a join paid in one line", function()
			expect(GroupAskRules.paidText("a gift crate", 150, true)).to.equal(
				"Thanks for joining! You got a gift crate, 150 coins and 2x wash coins for 15 minutes"
			)
			expect(GroupAskRules.paidText("3 gift crates", 150, true, 600)).to.equal(
				"Thanks for joining! You got 3 gift crates, 150 coins and 2x wash coins for 10 minutes"
			)
			expect(GroupAskRules.paidText("a gift crate", 0, false)).to.equal(
				"Thanks for joining! You got a gift crate"
			)
			expect(GroupAskRules.paidText(nil, 0, false)).to.equal("Thanks for joining us!")
		end)

		it("names the boost's recap row as the tile does", function()
			local recap: any = { coins = 40, tip = 0, bonus = 0, total = 80 }
			recap.lucky = 40
			local function says(line: string?): boolean
				for _, row in RecapRules.rows(recap, line) do
					if row.key == "lucky" then
						return row.say == (line or "Lucky Hour")
					end
				end
				return false
			end
			expect(says(nil)).to.equal(true)
			expect(says(GroupAskRules.BOOST_LINE)).to.equal(true)
		end)
	end)
end
