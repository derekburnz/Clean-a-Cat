--!strict
-- SettledRules: the server's mark that a player's first session has settled (the Player attribute ATTRIBUTE), for
-- HUD pieces that must never show in the tutorial: the launch coin offer (switch coinOffer, issue 1807) and the
-- invite chip (switch inviteChip, issue 1776). Settled is CalmRules' own rule, the one the Starter Pack waits for:
-- the tutorial's time is up and the first cat is washed, or the cap of play has passed. The mark is kept only while
-- one of FLAGS is on. Pure; tests/specs/CoinOfferRules.spec.luau covers it.
local CalmRules = require(script.Parent:WaitForChild("CalmRules"))

local SettledRules = {}

SettledRules.ATTRIBUTE = "FirstSessionSettled" -- Player attribute: true once settled, nil before or while not wanted
SettledRules.FLAGS = table.freeze({ "coinOffer", "inviteChip" }) :: { string }

-- Whether any switch that reads the mark is on.
function SettledRules.wanted(isOn: (flag: string) -> boolean): boolean
	for _, flag in SettledRules.FLAGS do
		if isOn(flag) then
			return true
		end
	end
	return false
end

function SettledRules.settled(played: number, firstWash: boolean): boolean
	return CalmRules.settled(played, firstWash)
end

-- (switch firstCalm, issue 2005; Sync-Agent's launch path run, 2026-12-07: "Before the first wash, a new player
-- already sees the Next goal card with a big Go button, an event pill, a red badge on More, plus Shop, Build and
-- Settings. That is too much for the first minute, and little kids play.") Until the first cat is washed the HUD
-- shows only what the step needs: the server marks the player (WASHED_ATTRIBUTE) and the client holds back the side
-- buttons but Settings, the goal card and the event lines while the mark is not true. A save that never washes a
-- cat still gets everything after CalmRules.CAP of play, so nothing is held for ever.
SettledRules.CALM_FLAG = "firstCalm"
SettledRules.WASHED_ATTRIBUTE = "FirstCatWashed" -- Player attribute: true once washed (or the cap passed), else false
SettledRules.CALM_KEEPS = table.freeze({ Settings = true }) :: { [string]: boolean } -- side buttons that stay

-- Whether the first cat counts as washed: the kitten is done (`sudsDone`), the spa has a star, or `played` seconds
-- of play passed the cap.
function SettledRules.washed(sudsDone: boolean, stars: number, played: number): boolean
	if sudsDone or (stars == stars and stars > 0) then
		return true
	end
	return played == played and played >= CalmRules.CAP
end

-- Whether the HUD is held back now: the switch is on and the server's mark `washed` is not true yet. Before the
-- save has loaded the mark is nil, and the HUD is held then too, so a new player never sees it flash by.
function SettledRules.calm(isOn: (flag: string) -> boolean, washed: unknown): boolean
	return isOn(SettledRules.CALM_FLAG) and washed ~= true
end

-- Whether side button `window` shows while the HUD is held back.
function SettledRules.calmKeeps(window: string): boolean
	return SettledRules.CALM_KEEPS[window] == true
end

return table.freeze(SettledRules)
