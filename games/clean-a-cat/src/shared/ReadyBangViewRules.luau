--!strict
-- ReadyBangViewRules: the one red "!" every town stand wears (issue 2339; cat-cafe-stations.md section 3, Cat Cafe's
-- UI/Components/ReadyBang). It hangs over the stand's sign on the model's BangAnchor attachment (Model-Agent puts one
-- on every stand), on this player's device only, and only while this player has a real reward waiting there: the
-- advent board while today's door is unopened, the Event Booth while its gift or a present waits. It goes the moment
-- the reward is claimed. Pure, so tests/specs/ReadyBangViewRules.spec.luau covers it; UI/ReadyBang draws it.
--   look(on, still)   where it hangs and how it moves: with walkUpStands on, OVER studs over the anchor and a bob of
--                     BOB_STUDS every BOB_SECONDS, still with Reduced Motion; off, the advent board's first plain "!"
--                     (OLD_OVER studs, no bob) as it shipped
--   look(on, still, titled)  (stationLayout, issue 2567) `titled`: the stand wears its floating name, so the "!"
--                     hangs TITLED_OVER studs over the anchor, above the name
--   shows(waiting, tutorialDone)   only for a real unclaimed reward, and never in the first session's tutorial
local ReadyBangViewRules = {}

ReadyBangViewRules.ANCHOR = "BangAnchor"
ReadyBangViewRules.NAME = "ReadyBang" -- the BillboardGui's name under the anchor
ReadyBangViewRules.OVER = 2 -- studs over the anchor (Cat Cafe: 2 studs over the sign)
ReadyBangViewRules.TITLED_OVER = 5 -- over the floating name (StationTitleViewRules: 1 over the anchor, 2.4 tall)
ReadyBangViewRules.OLD_OVER = 1 -- the advent board's plain "!" before walkUpStands
ReadyBangViewRules.FALLBACK_OVER = 2 -- studs over the model's top when it has no BangAnchor
ReadyBangViewRules.BOB_STUDS = 1
ReadyBangViewRules.BOB_SECONDS = 2 -- one full bob, up and back down
ReadyBangViewRules.STUDS = 3 -- the badge's size
ReadyBangViewRules.MAX_DISTANCE = 200

export type Look = { over: number, bob: number }

function ReadyBangViewRules.look(on: boolean, still: boolean, titled: boolean?): Look
	if not on then
		return { over = ReadyBangViewRules.OLD_OVER, bob = 0 }
	end
	return {
		over = if titled then ReadyBangViewRules.TITLED_OVER else ReadyBangViewRules.OVER,
		bob = if still then 0 else ReadyBangViewRules.BOB_STUDS,
	}
end

function ReadyBangViewRules.shows(waiting: boolean, tutorialDone: boolean): boolean
	return waiting and tutorialDone
end

return table.freeze(ReadyBangViewRules)
