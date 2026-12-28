--!strict
-- PassPanelRules (switch passPanel, issue 4751): what the panel at the CatPass window's left shows, from the season's
-- own paid track, so it never promises a thing the pass does not give.
--   look(state, sells)   what to show: the best prize and the price's words before the buy, the next prize after it;
--                        nil when there is nothing to sell or own (the paid track is off, or its price is not known)
--   width(window)        how wide the panel stands in a window `window` design px wide
-- Pure, so tests/specs/PassPanelRules.spec.luau covers it.
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local PassPitchRules = require(script.Parent:WaitForChild("PassPitchRules"))

local PassPanelRules = {}

PassPanelRules.FLAG = "passPanel"

PassPanelRules.SHARE = 0.25 -- of the window's width
PassPanelRules.LEAST = 212 -- design px: the crown and "199 Robux" side by side on the button
PassPanelRules.MOST = 300

export type Look = {
	owned: boolean,
	title: string,
	card: PassPitchRules.Card, -- the prize in the picture
	name: string, -- its name
	level: string, -- "Level 30"
	line: string, -- one plain line, on a screen with room for it
}

function PassPanelRules.width(window: number): number
	return math.clamp(
		math.floor(window * PassPanelRules.SHARE),
		PassPanelRules.LEAST,
		PassPanelRules.MOST
	)
end

-- An owner's next prize to look at: the lowest one on a level not reached yet; nil past the last. A level's own prize
-- goes before its event one, which has a last day.
function PassPanelRules.next(cards: { PassPitchRules.Card }, level: number): PassPitchRules.Card?
	local found: PassPitchRules.Card? = nil
	for _, card in cards do
		if card.level > level then
			local sooner = found == nil or card.level < found.level
			local own = found ~= nil
				and card.level == found.level
				and found.by ~= nil
				and card.by == nil
			if sooner or own then
				found = card
			end
		end
	end
	return found
end

function PassPanelRules.look(state: CatPassRules.State, sells: boolean): Look?
	local season = CatPassRules.season(state.season)
	if season == nil or not (state.owned or sells) then
		return nil
	end
	local cards = PassPitchRules.cards(CatPassRules.rewards(season, CatPassRules.PAID))
	if #cards == 0 then
		return nil
	end
	local best = PassPitchRules.star(cards, "pet")
	if not state.owned then
		return {
			owned = false,
			title = "Paid prizes",
			card = best,
			name = best.words,
			level = `Level {best.level}`,
			line = PassPitchRules.promise(state),
		}
	end
	local coming = PassPanelRules.next(cards, state.level)
	local card = coming or best
	return {
		owned = true,
		title = if coming then "Next prize" else "All unlocked",
		card = card,
		name = card.words,
		level = `Level {card.level}`,
		line = "A bonus prize on every level",
	}
end

return table.freeze(PassPanelRules)
