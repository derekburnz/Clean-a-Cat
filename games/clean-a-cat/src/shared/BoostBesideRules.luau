--!strict
-- BoostBesideRules (switch boostBeside, issue 4298; Derek 2026-12-24: "honestly move this pass on screen to be next to
-- the money up here"): where the coin boost button (HUD/SideButtons "CoinBoost", the x2 coins and its price) stands
-- when it leaves the left quick menu and the phone's offer tiles for the coin pill at the top right.
--
--   * it stands left of the pill, its top level with the pill's, with GAP px between the two drawn edges, so a tap
--     aimed at the money does not land on an offer;
--   * the pill's width changes with every coin counted up, so the button keeps its place while the gap stays between
--     GAP_MIN and GAP_MAX and only then steps back to GAP: an offer that shivers after each wash would nag;
--   * the Winter Bells "+N" pop (bellBeside) steps left of the button, or under it where the quick menu's one line
--     leaves no room (a Galaxy A06).
-- Pure, so tests/specs/BoostBesideRules.spec.luau covers it; HUD/BoostSpot and HUD/BellPill use it. All px are real.
local BoostBesideRules = {}

BoostBesideRules.FLAG = "boostBeside"
BoostBesideRules.WINDOW = "CoinBoost" -- CoinBoostViewRules.WINDOW, the one button that moves
BoostBesideRules.SIZE = 72 -- design px, the picture's side on a tall screen: with its price it ends above the goal card
BoostBesideRules.GAP = 10
BoostBesideRules.GAP_MIN = 8
BoostBesideRules.GAP_MAX = 26
BoostBesideRules.POP_CLEAR = 6 -- between the bells pop and what it stands beside or under

-- Whether quick menu button `window` stands beside the coin pill.
function BoostBesideRules.moves(on: boolean, window: string): boolean
	return on and window == BoostBesideRules.WINDOW
end

-- How far left of the pill's right edge (which never moves) the button's drawn right edge stands. `width` is the pill's
-- drawn width now and `held` the last answer, or nil to place it afresh.
function BoostBesideRules.inset(width: number, held: number?): number
	if held then
		local gap = held - width
		if gap >= BoostBesideRules.GAP_MIN and gap <= BoostBesideRules.GAP_MAX then
			return held
		end
	end
	return width + BoostBesideRules.GAP
end

-- Whether the bells pop, `wide` px across and ending at `right`, would come over the quick menu, whose right edge is
-- `menuRight` (nil: no menu showing).
function BoostBesideRules.popDrops(right: number, wide: number, menuRight: number?): boolean
	return menuRight ~= nil and right - wide < menuRight + BoostBesideRules.POP_CLEAR
end

return table.freeze(BoostBesideRules)
