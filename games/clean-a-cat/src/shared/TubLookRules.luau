--!strict
-- TubLookRules: what the tubs are made of (switch tubLook, issues 1864 and 1993; Design-Agent's Tub look line in
-- spa-lines.md; Derek 2026-12-07: the spa starts plain and gets its looks from upgrades). Pure and shared.
--
-- The tubs start as tin. Each step of the Tub look line (BuildRules TubLook1 to 4) is a better material: wood,
-- porcelain, marble, gold. The best step built is the look of every tub in the spa at once. Each look is one of
-- Model-Agent's tub models, all the same size with the same child Models and CatSeat, so one stands in for another:
-- porcelain is the tub the game always had (CleanACat_Station_Tub), the others are CleanACat_Station_Tub_<Look>.
-- What a look pays is CatalogueRules' `pay` perk; this module is only the look.
--
-- The server keeps the look on the player (ATTRIBUTE, TubLookService) so the player's own client can build its
-- wash tub to match; the station tubs are drawn by the server (StationService) from the save.
local TubLookRules = {}

TubLookRules.FLAG = "tubLook"
TubLookRules.ATTRIBUTE = "TubLook" -- on the Player: the look's name, or nil while the switch is off
TubLookRules.MODEL_ATTRIBUTE = "TubAsset" -- on the wash tub the client built: the asset it was made from
TubLookRules.BASE_ASSET = "CleanACat_Station_Tub"
TubLookRules.PLAIN = "Porcelain" -- the look of BASE_ASSET itself: what every tub is with the switch off
TubLookRules.LOOK_WAIT = 2 -- seconds the wash tub waits for ATTRIBUTE after joining before it builds the start look

-- The line's builds, first step first, and the look each one gives.
TubLookRules.IDS = table.freeze({ "TubLook1", "TubLook2", "TubLook3", "TubLook4" })
TubLookRules.START = "Tin"
TubLookRules.LOOKS = table.freeze({ "Wood", "Porcelain", "Marble", "Gold" })

-- The look of a spa with `built` (a save's stations): the best step built, or tin with none. A later step counts
-- even with an earlier one missing, so a save is never shown worse than what it paid for.
function TubLookRules.look(built: { [string]: boolean }): string
	for step = #TubLookRules.IDS, 1, -1 do
		if built[TubLookRules.IDS[step]] == true then
			return TubLookRules.LOOKS[step]
		end
	end
	return TubLookRules.START
end

-- Whether `look` is one of the five.
function TubLookRules.known(look: unknown): boolean
	return look == TubLookRules.START or table.find(TubLookRules.LOOKS, look :: any) ~= nil
end

-- The tub model for `look`. The plain tub for porcelain, for anything that is not a look (the switch off, an
-- attribute not set yet) and for a look whose model is not in the game (`has` says which are), so a tub always
-- stands.
function TubLookRules.asset(look: unknown, has: (name: string) -> boolean): string
	if type(look) ~= "string" or look == TubLookRules.PLAIN or not TubLookRules.known(look) then
		return TubLookRules.BASE_ASSET
	end
	local name = `{TubLookRules.BASE_ASSET}_{look}`
	return if has(name) then name else TubLookRules.BASE_ASSET
end

-- Whether the wash tub in the room is swapped for `want` now (issue 2069): when the model it was built from is
-- not the wanted one and no cat sits in it. With a cat in it the swap waits until the cat leaves, so a tub never
-- changes under a cat.
function TubLookRules.swapNow(current: string?, want: string, catInTub: boolean): boolean
	return current ~= nil and current ~= want and not catInTub
end

return TubLookRules
