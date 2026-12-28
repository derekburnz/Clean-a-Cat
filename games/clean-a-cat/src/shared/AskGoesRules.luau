--!strict
-- AskGoesRules (switch askGoes, issue 4875): an ask in Suds's bubble that the player leaves alone goes by itself. Found
-- in Studio on 2026-12-28: "Find us again!" stayed up until its X was tapped, and the idle hand and the arrow over the
-- expedition stand wait while any of his cards is up, so a player who ignored it got neither for the whole visit. His
-- other cards already go after 20 seconds (ASK_UP_SECONDS in BubbleController and GiftCardController); the favourite,
-- notification and like asks did not.
--
-- Only seconds the player can see the card count: a wash hides it, and a recap card covers it (an opened window takes
-- the card away, as before). It goes as "closed", never as a no. Pure, so tests/specs/AskGoesRules.spec.luau covers it; UI/AskGoes keeps the clock.
local AskGoesRules = {}

AskGoesRules.FLAG = "askGoes"
AskGoesRules.SECONDS = 20 -- on screen, then the card goes; the same as Suds's other cards
AskGoesRules.EVERY = 0.25 -- seconds between looks

-- The seconds the card has been seen, `dt` after `seen`: they stand still while it is out of sight or covered.
function AskGoesRules.count(seen: number, dt: number, inSight: boolean, covered: boolean): number
	return if inSight and not covered then seen + dt else seen
end

function AskGoesRules.over(seen: number): boolean
	return seen >= AskGoesRules.SECONDS
end

return table.freeze(AskGoesRules)
