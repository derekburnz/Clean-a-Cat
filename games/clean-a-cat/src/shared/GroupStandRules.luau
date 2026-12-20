--!strict
-- GroupStandRules: the group reward stand on Bubble Square (switch groupStand, issue 2341; cat-cafe-stations.md
-- section 4, Derek 2026-12-08: "the group reward stand for the cat on top of it ... make this one even better ... put
-- a red exclamation mark on it like they do, and have it auto open"). Model-Agent's CleanACat_Prop_GroupStand (issue
-- 2340) stands at the town's Spot_Gift (TownPropRules, TownMapService). It pays nothing new: it is a way in to the gift
-- the group join already pays (GiftRules, GiftService, giftGroupOnly), so its card is the Gift card and its claim is
-- RequestGiftClaim, where the server asks Roblox about the group again.
--   on(isOn)                   whether the stand works: groupStand, giftStand and pets on
--   opens(claimed, always)     whether its walk-up ring opens the card: only before the gift is claimed (always with
--                              freePetOpen)
--   waiting(lit, claimed)      the red "!": the gift is lit for this player (GiftRules.LIGHT_AT) and not claimed
--   isCat(name)                whether a piece of the model is the pet on top (`_Cat_` in its Model's name)
--   near(dx, dz)               whether a player that far from the stand's spot sees their claim's hop
--   hop(alpha)                 the hop at 0..1 of HOP_SECONDS: how far along (0..1), how high (studs) and how faded
-- (freePetOpen, issue 3592, Derek 2026-12-19: "free pet circle doesn't work") With the switch on, the ring opens the
-- card whatever the claim, as Cat Cafe's Bellhop stand did ("Already home with you"): once claimed it opened nothing,
-- the Free cat tab left Rewards with it, and the stand's next gift (giftFlow's playtime crate) had no way in at all.
--   read(get)                  this player's stand from their Player attributes (`get(name)`): lit, claimed, stage,
--                              played, playClaimed
--   left(view)                 whether the stand still holds a gift for them: the group gift, or the playtime crate
--   ready(view)                its red "!": a gift that can be claimed now (the lit group gift, or the playtime crate
--                              once its 30 minutes are played)
-- Pure, so tests/specs/GroupStandRules.spec.luau covers it; WalkUpController (the ring, the "!"), UI (the Free cat
-- tab) and GroupStandController (the hop) use it.
local FreeRewardRules = require(script.Parent:WaitForChild("FreeRewardRules"))
local GiftFlowRules = require(script.Parent:WaitForChild("GiftFlowRules"))
local GiftRules = require(script.Parent:WaitForChild("GiftRules"))

local GroupStandRules = {}

GroupStandRules.FLAG = "groupStand"
GroupStandRules.NEEDS = table.freeze({ "giftStand", "pets" }) :: { string } -- GiftRules.FLAG, CrateRules.FLAG
GroupStandRules.STATION = "Gift" -- the town's Spot_Gift, freed by issue 2318
GroupStandRules.ASSET = "CleanACat_Prop_GroupStand"
GroupStandRules.CAT_PIECE = "_Cat_" -- the pet's child Models: _Cat_Body, _Cat_Head (with its eyes, ears, bow), ...
GroupStandRules.CLAIM_RANGE = 20 -- studs from the stand's spot within which a claim hops (Cat Cafe's Bellhop)
GroupStandRules.HOP_SECONDS = 0.9 -- the leap from the plinth to the player
GroupStandRules.HOP_HEIGHT = 5 -- studs over the straight line at the leap's top
GroupStandRules.BOUNCE = 0.2 -- share of the hop spent bouncing on the plinth before the leap
GroupStandRules.FADE = 0.25 -- share of the hop at its end spent fading out by the player
GroupStandRules.BACK_AFTER = 1.2 -- seconds after the hop before the pet fades back onto the plinth
GroupStandRules.BACK_SECONDS = 0.5 -- the fade back

function GroupStandRules.on(isOn: (string) -> boolean): boolean
	if not isOn(GroupStandRules.FLAG) then
		return false
	end
	for _, key in GroupStandRules.NEEDS do
		if not isOn(key) then
			return false
		end
	end
	return true
end

-- `always` (freePetOpen on): the ring opens the card after the claim too.
function GroupStandRules.opens(claimed: boolean, always: boolean?): boolean
	return always == true or not claimed
end

function GroupStandRules.waiting(lit: boolean, claimed: boolean): boolean
	return lit and not claimed
end

GroupStandRules.OPEN_FLAG = "freePetOpen"
-- the Player attributes `ready` reads besides the gift's own lit and claimed
GroupStandRules.MORE_ATTRIBUTES = table.freeze({
	GiftFlowRules.STAGE_ATTRIBUTE,
	FreeRewardRules.PLAY_SECONDS_ATTRIBUTE,
	FreeRewardRules.PLAY_CLAIMED_ATTRIBUTE,
}) :: { string }

export type View = {
	lit: boolean, -- GiftRules.LIT_ATTRIBUTE: 7:00 of play
	claimed: boolean, -- GiftRules.CLAIMED_ATTRIBUTE: the group gift is theirs
	stage: number?, -- GiftFlowRules.STAGE_ATTRIBUTE: 1, 2 or 3 with giftFlow on, else nil
	played: number, -- FreeRewardRules.PLAY_SECONDS_ATTRIBUTE: seconds of play in total
	playClaimed: boolean, -- FreeRewardRules.PLAY_CLAIMED_ATTRIBUTE: the playtime crate is theirs
}

function GroupStandRules.read(get: (name: string) -> unknown): View
	local stage = get(GiftFlowRules.STAGE_ATTRIBUTE)
	local played = get(FreeRewardRules.PLAY_SECONDS_ATTRIBUTE)
	return {
		lit = get(GiftRules.LIT_ATTRIBUTE) == true,
		claimed = get(GiftRules.CLAIMED_ATTRIBUTE) == true,
		stage = if type(stage) == "number" and stage == stage then stage else nil,
		played = if type(played) == "number" and played == played then played else 0,
		playClaimed = get(FreeRewardRules.PLAY_CLAIMED_ATTRIBUTE) == true,
	}
end

-- With giftFlow (a stage) the stand holds a gift at stages 1 and 2 (3 is "gone"); without it, until the claim.
function GroupStandRules.left(view: View): boolean
	local stage = view.stage
	if stage ~= nil then
		return stage == 1 or stage == 2
	end
	return not view.claimed
end

function GroupStandRules.ready(view: View): boolean
	if not view.lit then
		return false
	end
	if not view.claimed then
		return true
	end
	return view.stage == 2 and not view.playClaimed and view.played >= FreeRewardRules.PLAY_SECONDS
end

function GroupStandRules.isCat(name: string): boolean
	return string.find(name, GroupStandRules.CAT_PIECE, 1, true) ~= nil
end

function GroupStandRules.near(dx: number, dz: number): boolean
	local distance = math.sqrt(dx * dx + dz * dz)
	return distance == distance and distance <= GroupStandRules.CLAIM_RANGE
end

export type Hop = { along: number, up: number, fade: number }

-- At `alpha` (0..1) of the hop: a small bounce in place first, then an arc to the player, fading out at its end.
function GroupStandRules.hop(alpha: number): Hop
	local a = math.clamp(if alpha == alpha then alpha else 1, 0, 1)
	local bounce = GroupStandRules.BOUNCE
	if a < bounce then
		local b = a / bounce
		return { along = 0, up = 4 * 0.6 * b * (1 - b), fade = 0 }
	end
	local t = (a - bounce) / (1 - bounce)
	local fadeFrom = 1 - GroupStandRules.FADE
	return {
		along = t,
		up = 4 * GroupStandRules.HOP_HEIGHT * t * (1 - t),
		fade = if a <= fadeFrom then 0 else (a - fadeFrom) / GroupStandRules.FADE,
	}
end

return table.freeze(GroupStandRules)
