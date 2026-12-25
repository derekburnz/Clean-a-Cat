--!strict
-- FreePetSignRules (issue 4054, switch freePetSign): the free pet sign swaps in over the free pet stand at Spot_Gift;
-- its board shows the pet popping out now with its rarity and chance, the group ask in plain words and what the free
-- pet card's button says at each step; the big words hang over it only while a gift is left.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local FreePetShowRules = require(Shared:WaitForChild("FreePetShowRules"))
local FreePetSignRules = require(Shared:WaitForChild("FreePetSignRules"))
local FreePetViewRules = require(Shared:WaitForChild("FreePetViewRules"))
local FreeRewardRules = require(Shared:WaitForChild("FreeRewardRules"))
local GiftViewRules = require(Shared:WaitForChild("GiftViewRules"))
local GroupCratesRules = require(Shared:WaitForChild("GroupCratesRules"))
local GroupStandRules = require(Shared:WaitForChild("GroupStandRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local StationTitleViewRules = require(Shared:WaitForChild("StationTitleViewRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

-- one crate a join (groupCrates has its own spec)
local function all(key: string): boolean
	return key ~= GroupCratesRules.FLAG
end

local function state(
	stage: number,
	group: boolean,
	claimed: boolean,
	played: number,
	playClaimed: boolean,
	verify: string?
): GiftViewRules.State
	return {
		lit = true,
		favourite = false,
		group = group,
		claimed = claimed,
		verify = verify or "",
		coinsPaid = claimed,
		stage = stage,
		free = {
			likeAsked = false,
			likeIn = 0,
			likeClaimed = claimed,
			played = played,
			playClaimed = playClaimed,
		},
	}
end

local function board(now: GiftViewRules.State, showing: string?): FreePetSignRules.View
	local view = FreePetSignRules.view(FreePetViewRules.gifts(now, all), showing)
	assert(view, "no board")
	return view
end

return function()
	describe("FreePetSignRules", function()
		it(
			"ships behind freePetSign, off by default, as the swap over the free pet stand's",
			function()
				expect(table.find(LiveFlags.KEYS, FreePetSignRules.FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[FreePetSignRules.FLAG]).to.equal(true)
				local gift: TownPropRules.Prop? = nil
				for _, prop in TownPropRules.PROPS do
					if prop.station == FreePetSignRules.STATION then
						gift = prop
					end
				end
				expect(gift).to.be.ok()
				if gift then
					local function stand(key: string): boolean
						return key == "groupStand"
							or key == "giftStand"
							or key == FreePetShowRules.FLAG
					end
					local function withSign(key: string): boolean
						return stand(key) or key == FreePetSignRules.FLAG
					end
					-- the sign alone, with the free pet stand off, changes nothing
					local function signOnly(key: string): boolean
						return key == "groupStand"
							or key == "giftStand"
							or key == FreePetSignRules.FLAG
					end
					expect(TownPropRules.assetOf(gift, stand)).to.equal(FreePetShowRules.ASSET)
					expect(TownPropRules.assetOf(gift, withSign)).to.equal(FreePetSignRules.ASSET)
					expect(TownPropRules.assetOf(gift, signOnly)).to.equal(
						"CleanACat_Prop_GroupStand"
					)
					local flags = TownPropRules.swapFlags(gift)
					expect(#flags).to.equal(2)
					expect(flags[1]).to.equal(FreePetShowRules.FLAG)
					expect(flags[2]).to.equal(FreePetSignRules.FLAG)
				end
				expect(FreePetShowRules.SIGN_ASSET).to.equal(FreePetSignRules.ASSET)
				expect(FreePetSignRules.stands(FreePetSignRules.ASSET)).to.equal(true)
				expect(FreePetSignRules.stands(FreePetShowRules.ASSET)).to.equal(false)
				expect(FreePetSignRules.stands(nil)).to.equal(false)
			end
		)

		it("steps back off the road as the stand before it, with its own barrier", function()
			local asset = FreePetSignRules.ASSET
			local body = TownPropRules.bodyOf(asset) :: TownPropRules.Body
			expect(body.bump).to.equal(false)
			expect(TownPropRules.stepsBack("Gift", asset)).to.equal(true)
			local ring, offset = TownPropRules.frontRing("Gift", asset, true)
			expect(ring).to.equal(TownPropRules.BACK_RINGS.Gift)
			local spot = TownPropRules.BACK_SPOTS.Gift
			-- the ring's inner rim stays off the tan road
			local rim = spot.radius - (offset :: number) - 2 * (ring :: number)
			expect(rim >= TownPropRules.ROAD_EDGE).to.equal(true)
			-- its open lid's back corners (3.24 behind the pivot, 3.5 to each side) stay on the paving
			local back = math.sqrt((spot.radius + 3.24) ^ 2 + 3.5 ^ 2)
			expect(back <= TownPropRules.BACK_LIMIT).to.equal(true)
			-- and the step's own back corners
			local half = body.size / 2
			local corner = math.sqrt((spot.radius + half.Z) ^ 2 + half.X ^ 2)
			expect(corner <= TownPropRules.BACK_LIMIT).to.equal(true)
		end)

		it("hangs the big words only on the sign, only while a gift is left", function()
			local asset = FreePetSignRules.ASSET
			expect(FreePetSignRules.loud("Gift", asset, true)).to.equal(true)
			expect(FreePetSignRules.loud("Gift", asset, false)).to.equal(false)
			expect(FreePetSignRules.loud("Gift", FreePetShowRules.ASSET, true)).to.equal(false)
			expect(FreePetSignRules.loud("Codes", asset, true)).to.equal(false)
			expect(FreePetSignRules.loud("Gift", nil, true)).to.equal(false)
			-- the words are bigger than the name's pill and stay under the soft "!" over the stand
			local loud = StationTitleViewRules.width(FreePetSignRules.HEADLINE, true)
			expect(StationTitleViewRules.tall(true) > StationTitleViewRules.tall(false)).to.equal(
				true
			)
			expect(loud > StationTitleViewRules.width("Free Pet")).to.equal(true)
		end)

		it(
			"(freePetWait) says what the stand still holds, never a free pet once it is taken",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[FreePetSignRules.WAIT_FLAG]).to.equal(true)
				local asset = FreePetSignRules.ASSET
				local goal = FreeRewardRules.PLAY_SECONDS
				local function stand(stage: number?, played: number, playClaimed: boolean)
					return {
						lit = true,
						claimed = stage == nil or stage >= 2,
						stage = stage,
						played = played,
						playClaimed = playClaimed,
					}
				end
				-- the pet is still to take: the stand keeps "FREE PET!"
				local pet = stand(1, 600, false)
				expect(FreePetSignRules.state(pet)).to.equal("pet")
				expect((FreePetSignRules.name("Gift", asset, pet, true))).to.equal(nil)
				-- only the 30 minute crate, counting down: a calm name with the minutes, no mark
				local waiting = stand(2, goal - 11 * 60 - 30, false)
				expect(FreePetSignRules.state(waiting)).to.equal("wait")
				local words, big = FreePetSignRules.name("Gift", asset, waiting, true)
				expect(words).to.equal("Crate in 12 min")
				expect(big).to.equal(false)
				expect(GroupStandRules.ready(waiting)).to.equal(false)
				expect(FreePetSignRules.waitName(goal - 1)).to.equal("Crate in 1 min")
				expect(FreePetSignRules.waitName(0 / 0)).to.equal(`Crate in {goal // 60} min`)
				-- the crate is ready: big words on the sign, and the stand's red "!"
				local ready = stand(2, goal, false)
				expect(FreePetSignRules.state(ready)).to.equal("ready")
				words, big = FreePetSignRules.name("Gift", asset, ready, true)
				expect(words).to.equal(FreePetSignRules.READY_HEADLINE)
				expect(big).to.equal(true)
				expect(GroupStandRules.ready(ready)).to.equal(true)
				-- the same words, not loud, on a stand that is not the sign or with freePetSign off
				words, big = FreePetSignRules.name("Gift", FreePetShowRules.ASSET, ready, true)
				expect(words).to.equal(FreePetSignRules.READY_HEADLINE)
				expect(big).to.equal(false)
				words, big = FreePetSignRules.name("Gift", asset, ready, false)
				expect(big).to.equal(false)
				-- nothing left: a plain name, no mark
				for _, done in { stand(2, goal, true), stand(3, goal, true), stand(nil, 0, false) } do
					expect(FreePetSignRules.state(done)).to.equal("done")
					words, big = FreePetSignRules.name("Gift", asset, done, true)
					expect(words).to.equal(FreePetSignRules.DONE_NAME)
					expect(big).to.equal(false)
					expect(GroupStandRules.ready(done)).to.equal(false)
				end
				-- no state after the pet says "pet", and no other station is touched
				for _, text in
					{
						FreePetSignRules.READY_HEADLINE,
						FreePetSignRules.DONE_NAME,
						FreePetSignRules.waitName(0),
					}
				do
					expect(string.find(string.lower(text), "pet", 1, true)).to.equal(nil)
				end
				expect((FreePetSignRules.name("Codes", asset, ready, true))).to.equal(nil)
				-- the ready words fit over the sign as the pet's do: one loud line
				expect(
					StationTitleViewRules.width(FreePetSignRules.READY_HEADLINE, true)
						>= StationTitleViewRules.width(FreePetSignRules.HEADLINE, true)
				).to.equal(true)
			end
		)

		it("asks for the group join in plain words, with the card's own button", function()
			local view = board(state(1, false, false, 0, false), nil)
			expect(view.title).to.equal(FreePetSignRules.JOIN_TITLE)
			expect(view.line).to.equal(FreePetSignRules.JOIN_LINE)
			expect(view.button.text).to.equal("Join")
			expect(view.button.style).to.equal("join")
			expect(view.button.icon).to.equal(FreePetSignRules.GROUP_ICON) -- who to join
			expect(view.bar).to.equal(nil)
			-- joined: the same button the card shows, green
			local joined = board(state(1, true, false, 0, false), nil)
			expect(joined.title).to.equal(FreePetSignRules.CLAIM_TITLE)
			expect(joined.line).to.equal(FreePetSignRules.CLAIM_LINE)
			expect(joined.button.text).to.equal("Claim")
			expect(joined.button.style).to.equal("claim")
			expect(joined.button.icon).to.equal(CrateRules.icon(CrateRules.GIFT_KIND, all)) -- what is taken
			-- the server's answer to the last press shows, as on the card
			local notYet = board(state(1, true, false, 0, false, "notYet"), nil)
			expect(notYet.line).to.equal(FreePetViewRules.NOT_YET_NOTE)
			expect(notYet.button.text).to.equal("Join")
			local wait = board(state(1, true, false, 0, false, "wait"), nil)
			expect(wait.line).to.equal(FreePetViewRules.WAIT_NOTE)
		end)

		it("shows the pet popping out now with its rarity and its chance", function()
			local odds = CrateRules.odds(CrateRules.GIFT_KIND)
			expect(#odds > 1).to.equal(true)
			local now = state(1, false, false, 0, false)
			for _, entry in odds do
				local tile = board(now, entry.pet).tile
				expect(tile.pet).to.equal(entry.pet)
				expect(tile.name).to.equal(entry.pet)
				expect(tile.rarity).to.equal(entry.rarity)
				expect(tile.chance).to.equal(`{entry.percent}%`)
				expect(tile.done).to.equal(false)
			end
			-- no show running, or a pet the crate does not hold: the crate's first pet
			expect(board(now, nil).tile.pet).to.equal(odds[1].pet)
			expect(board(now, "Nobody").tile.pet).to.equal(odds[1].pet)
			-- each pet is its own look, so the board is drawn again as they take turns
			local a = FreePetSignRules.key(board(now, odds[1].pet))
			local b = FreePetSignRules.key(board(now, odds[2].pet))
			expect(a ~= b).to.equal(true)
			expect(a).to.equal(FreePetSignRules.key(board(now, odds[1].pet)))
			expect(FreePetSignRules.key(nil)).to.equal("")
		end)

		it("moves on to the playtime crate, then says it is all theirs", function()
			local goal = FreeRewardRules.PLAY_SECONDS
			local waiting = board(state(2, true, true, 12 * 60, false), "Nebula")
			expect(waiting.tile.pet).to.equal(nil)
			expect(waiting.tile.name).to.equal(CrateRules.goodName(all))
			expect(waiting.title).to.equal(FreePetViewRules.PLAY_LINE)
			expect(waiting.button.icon).to.equal("Clock")
			expect(waiting.bar).to.be.ok()
			expect(waiting.button.style).to.equal("wait")
			expect(waiting.button.text).to.equal(`{(goal - 12 * 60) // 60} min to go`)
			local ready = board(state(2, true, true, goal, false), nil)
			expect(ready.button.style).to.equal("claim")
			expect(ready.button.text).to.equal("Claim")
			expect(ready.button.icon).to.equal(ready.tile.icon)
			local done = board(state(3, true, true, goal, true), nil)
			expect(done.title).to.equal(FreePetSignRules.DONE_TITLE)
			expect(done.button.style).to.equal("done")
			expect(done.button.text).to.equal(FreePetViewRules.YOURS)
			expect(done.button.icon).to.equal(FreePetSignRules.DONE_ICON)
			expect(done.tile.done).to.equal(true)
			expect(FreePetSignRules.view({}, nil)).to.equal(nil)
		end)

		it("opens the card on a tap only from near the stand", function()
			expect(FreePetSignRules.reach(10)).to.equal(true)
			expect(FreePetSignRules.reach(FreePetSignRules.TAP_REACH)).to.equal(true)
			expect(FreePetSignRules.reach(FreePetSignRules.TAP_REACH + 1)).to.equal(false)
			expect(FreePetSignRules.reach(0 / 0)).to.equal(false)
		end)
	end)
end
