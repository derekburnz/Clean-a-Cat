--!strict
-- AwayRules: the coins a player's spa earned while they were away, shown once on join (switch awayCoins, issue 1568).
--
-- Derek, 2026-12-03: "Also shows the money earned offline (we should do that)".
-- The number is the server's and adds nothing new to the economy: it is what the window cats paid (WindowRules.tips) as
-- the save loaded (the tip jar's part went with the jar, issue 2311). WindowService reports it to AwayService, which
-- puts the sum on the Player attribute ATTRIBUTE. The HUD shows "+1,240 while away" by the coin pill once, for SHOW_SECONDS or until the first tap. The
-- client never works the number out, and the server never reads the attribute back.
-- Pure, so tests/specs/AwayRules.spec.luau covers it.

local Wallet = require(script.Parent:WaitForChild("Wallet"))

local AwayRules = {}

AwayRules.FLAG = "awayCoins"
AwayRules.ATTRIBUTE = "AwayCoins" -- Player attribute: whole coins earned while away this visit; nil when none
AwayRules.SHOW_SECONDS = 10 -- how long the HUD line stays
AwayRules.FADE_SECONDS = 0.6
-- (switch awaySeen, issue 4448) The line's time and its "until the first tap" start once the player can see the game:
-- before it, both ran behind our own loading screen, and the tap on the screen's Skip ended the line unseen.
AwayRules.SEEN_FLAG = "awaySeen"
AwayRules.HOLD_MAX = 240 -- seconds it waits at most, past AdHold.MAX_WAIT_SECONDS and the loading screen's own limit

-- One part of the away total as a whole number of coins: 0 for anything that is not a positive finite number.
function AwayRules.part(coins: unknown): number
	if type(coins) ~= "number" or coins ~= coins or coins <= 0 or coins == math.huge then
		return 0
	end
	return math.floor(coins)
end

-- The total after `coins` more came in on top of `have` (the attribute's value now): nil while nothing was earned.
function AwayRules.add(have: unknown, coins: unknown): number?
	local total = AwayRules.part(have) + AwayRules.part(coins)
	return if total > 0 then total else nil
end

-- The HUD line for attribute value `coins`, or nil when there is nothing to show.
function AwayRules.text(coins: unknown): string?
	local total = AwayRules.part(coins)
	return if total > 0 then `+{Wallet.format(total)} while away` else nil
end

-- (awaySeen) Whether the line's time still waits, `waited` seconds in: the loading screen (`screen`) or Roblox's
-- pre-roll ad (`ad`) covers the game.
function AwayRules.holds(on: boolean, screen: boolean, ad: boolean, waited: number): boolean
	return on and (screen or ad) and waited < AwayRules.HOLD_MAX
end

return table.freeze(AwayRules)
