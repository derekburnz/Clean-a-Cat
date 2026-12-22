--!strict
-- HudStagedRules: the HUD's buttons arrive one at a time in a new player's first session (switch hudStaged, issue
-- 3838). The first minute pass on a Galaxy A06 (docs/playtests/2026-12-first-minute-android.md, finding 3) saw six
-- side buttons, the 2x money and Starter offers among them, three top icons and the goal card all appear in the same
-- second as "Open the spa!", while the kid was being asked to find the first customer's cat.
--
-- Only in the session where firstCalm held the HUD back and let it go (the kitten washed): a returning player gets
-- the whole HUD at once as before. From then on:
--   * the buttons stay hidden until Suds's naming card closes (or START_CAP seconds, so nothing waits for ever), then
--     arrive one at a time, STEP seconds apart, in the quick menu's own order, each with its arrive motion;
--   * the offers (2x money, the Starter Pack, its ad on a tablet) wait until the first customer's recap card closes:
--     no shop or ask in the first minutes.
-- Nothing opens by itself and nothing is sent to the server. Pure, so tests/specs/HudStagedRules.spec.luau covers it.
--
-- (switch joinFast, issue 3997; Derek 2026-12-22: "ui menus take like 20 seconds to start popping up on load") The
-- first-wash mark is not set until the save loads, so firstCalm holds every player's HUD for a moment and lets it go
-- when the mark arrives. A returning player's mark arrives true, which looked the same as the kitten being washed:
-- every join waited START_CAP for a naming card that never comes, then got one button every STEP. With the switch on
-- the reveal starts only when the mark was seen not washed (false) earlier in this session (byPlay).
local HudStagedRules = {}

HudStagedRules.FLAG = "hudStaged"
HudStagedRules.FAST_FLAG = "joinFast"
HudStagedRules.STEP = 1.2 -- seconds between two buttons arriving
HudStagedRules.START_CAP = 20 -- seconds after the HUD is let go that the reveal starts at the latest
HudStagedRules.OFFERS = table.freeze({ CoinBoost = true, Starter = true }) :: { [string]: boolean }

export type Stage = {
	live: boolean, -- staging this session
	started: boolean, -- the reveal began
	revealed: { [string]: boolean }, -- buttons already arrived
	allIn: boolean, -- every button there was has arrived: one that comes later shows at once
	offersReady: boolean, -- the first customer's card closed
}

function HudStagedRules.new(): Stage
	return { live = false, started = false, revealed = {}, allIn = false, offersReady = false }
end

-- Whether staging starts now: the switch on and firstCalm let the HUD go in this session (`wasCalm` true, `calm`
-- false).
function HudStagedRules.begins(on: boolean, wasCalm: boolean, calm: boolean): boolean
	return on and wasCalm and not calm
end

-- (joinFast) Whether the HUD was let go by play in this session and not by a save that loaded already washed:
-- `unwashedSeen` is whether the first-wash mark read false at any time since the client started. With the switch
-- off (`fast` false) every let go counts, as before.
function HudStagedRules.byPlay(fast: boolean, unwashedSeen: boolean): boolean
	return not fast or unwashedSeen
end

function HudStagedRules.isOffer(window: string): boolean
	return HudStagedRules.OFFERS[window] == true
end

-- Whether button `window` is held back now.
function HudStagedRules.held(stage: Stage, window: string): boolean
	if not stage.live then
		return false
	end
	if HudStagedRules.isOffer(window) then
		return not stage.offersReady
	end
	return not stage.allIn and stage.revealed[window] ~= true
end

-- The next button to arrive from `order` (the buttons that would show, in the quick menu's order), or nil when all
-- of them are in.
function HudStagedRules.nextUp(stage: Stage, order: { string }): string?
	for _, window in order do
		if not HudStagedRules.isOffer(window) and stage.revealed[window] ~= true then
			return window
		end
	end
	return nil
end

-- Whether staging is over: every button in and the offers ready.
function HudStagedRules.done(stage: Stage, order: { string }): boolean
	return stage.started
		and stage.offersReady
		and (stage.allIn or HudStagedRules.nextUp(stage, order) == nil)
end

return table.freeze(HudStagedRules)
