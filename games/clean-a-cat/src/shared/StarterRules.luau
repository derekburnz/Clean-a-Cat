--!strict
-- StarterRules: the starter pack (issue 519; tuning starterPack; Growth-Agent's starter pack check). One developer
-- product that gives three passes together: the Golden Sponge, the Second pet slot and 2x Coins, fixed and never
-- random, no coins and no crate. It is offered for 72 hours of real time from the player's first join (a save from
-- before the switch went on starts its 72 hours at its first join after), kept on the server, and never restarts or
-- extends: at zero it is gone for that player for good, and the three passes stay in the shop at their own prices. It
-- is offered only to a player who owns none of the three, and only from the end of the tutorial (SpaRules
-- TUTORIAL_ENDS_AT). The window opens only when the player taps the button.
-- Pure, so tests/specs/StarterRules.spec.luau covers it; StarterService runs it. Behind the LiveFlags switch
-- starterPack (with passes on too, since the pack gives passes).

local BuilderGoneRules = require(script.Parent:WaitForChild("BuilderGoneRules"))

local StarterRules = {}

StarterRules.FLAG = "starterPack"
StarterRules.PRODUCT = "StarterPack" -- the Products key
StarterRules.CONTENTS =
	table.freeze({ "GoldenSponge", "SecondPetSlot", "DoubleCoins" }) :: { string }

-- (switch starterBuilder, issue 1097, Derek 2026-11-27: "remove the golden sponge from starter pack it seems lame
-- replace with something else") The pack gives the Second Builder in place of the Golden Sponge, still 199 Robux; the
-- Golden Sponge stays in the shop on its own. CONTENTS above is the pack with the switch off.
StarterRules.BUILDER_FLAG = "starterBuilder"
StarterRules.BUILDER_CONTENTS =
	table.freeze({ "SecondPetSlot", "DoubleCoins", "SecondBuilder" }) :: { string }

-- (switch starterTriple, issue 2360, docs/growth/monetization-deep-dive.md section 4 pick 4) With 2x Coins now 10
-- Robux on its own (issue 2357) it made the pack look weak, so the pack gives 3x Coins in its place, still 199 Robux,
-- once per player. 3x Coins works on its own (Passes: TripleCoins pays triple in place of double), so a pack buyer
-- without 2x Coins is not short of anything. A player who owns 3x Coins already is not offered the pack, as with any
-- part (offered).
StarterRules.TRIPLE_FLAG = "starterTriple"
StarterRules.TRIPLE_CONTENTS =
	table.freeze({ "GoldenSponge", "SecondPetSlot", "TripleCoins" }) :: { string }
StarterRules.TRIPLE_BUILDER_CONTENTS =
	table.freeze({ "SecondPetSlot", "TripleCoins", "SecondBuilder" }) :: { string }

-- (switch builderGone, issue 4735) The Second Builder is gone, so the pack that had it gives the Extra Worker (Lou) in
-- its place: the same 299 regular and 99 sale price, so what the pack is worth stays true.
StarterRules.HELPER_CONTENTS =
	table.freeze({ "SecondPetSlot", "DoubleCoins", BuilderGoneRules.HELPER }) :: { string }
StarterRules.TRIPLE_HELPER_CONTENTS =
	table.freeze({ "SecondPetSlot", "TripleCoins", BuilderGoneRules.HELPER }) :: { string }

-- The pack's three passes now: with starterBuilder the Second Builder in place of the Golden Sponge (the Extra Worker
-- with builderGone), with starterTriple 3x Coins in place of 2x Coins. `isOn` is LiveFlags.isOn.
function StarterRules.contents(isOn: ((key: string) -> boolean)?): { string }
	local builder = isOn ~= nil and isOn(StarterRules.BUILDER_FLAG)
	local triple = isOn ~= nil and isOn(StarterRules.TRIPLE_FLAG)
	if builder and BuilderGoneRules.on(isOn) then
		return if triple then StarterRules.TRIPLE_HELPER_CONTENTS else StarterRules.HELPER_CONTENTS
	end
	if triple then
		return if builder
			then StarterRules.TRIPLE_BUILDER_CONTENTS
			else StarterRules.TRIPLE_CONTENTS
	end
	return if builder then StarterRules.BUILDER_CONTENTS else StarterRules.CONTENTS
end

-- (switch starterTwenty, issue 4746, Derek 2026-12-27: "have a timer lets make ours 20 minutes ... only start the 15 min
-- after the group join is either X'd or finished") The offer is 20 minutes of real time, once a save. The clock starts
-- when the Join group offer is answered (GroupAskRules.packReady) and until then the pack is nowhere: not on the
-- screen, not in the Shop. The end is saved, so it counts on through a rejoin and on another device, and at zero the
-- pack is gone for good. It is written to starterEndsAt too, so a server from before the switch, or the switch turned
-- off again, keeps the same end and never stamps a second offer. A save with some of its 72 hours left gets the 20
-- minutes in their place; one whose 72 hours ran out gets nothing.
StarterRules.TWENTY_FLAG = "starterTwenty"
StarterRules.TWENTY_SECONDS = 20 * 60
StarterRules.TWENTY_KEY = "starterTwenty" -- save.asks: the 20 minutes were started
StarterRules.TWENTY_FIELD = "twenty" -- the analytics field of a pack event on this clock

type Clock = { starterEndsAt: number, asks: { [string]: boolean } }

function StarterRules.twentyStarted(save: Clock): boolean
	return save.asks[StarterRules.TWENTY_KEY] == true
end

-- Whether the 20 minutes run now.
function StarterRules.twentyRuns(save: Clock, now: number): boolean
	return StarterRules.twentyStarted(save) and now < save.starterEndsAt
end

-- Starts the 20 minutes at `now`. False, and nothing changes, when they were started before or the offer is over.
function StarterRules.startTwenty(save: Clock, now: number): boolean
	if
		StarterRules.twentyStarted(save) or (save.starterEndsAt > 0 and now >= save.starterEndsAt)
	then
		return false
	end
	save.asks[StarterRules.TWENTY_KEY] = true
	save.starterEndsAt = now + StarterRules.TWENTY_SECONDS
	return true
end

-- Whole minutes since the 20 minutes started, for pack_bought.
function StarterRules.minutesIn(endsAt: number, now: number): number
	return math.max(0, math.floor((now - (endsAt - StarterRules.TWENTY_SECONDS)) / 60))
end

-- What the grant's notice lists, by pass key.
StarterRules.NAMES = table.freeze({
	GoldenSponge = "the Golden Sponge",
	SecondPetSlot = "a second pet slot",
	DoubleCoins = "2x Coins",
	TripleCoins = "3x Coins",
	SecondBuilder = "a second builder",
	Lou = "an Extra Worker", -- (builderGone)
}) :: { [string]: string }

-- "a, b and c" from `keys` (a pack's contents), with `first` ahead when given.
function StarterRules.listText(keys: { string }, first: string?): string
	local words: { string } = {}
	if first then
		table.insert(words, first)
	end
	for _, key in keys do
		table.insert(words, StarterRules.NAMES[key] or key)
	end
	if #words == 1 then
		return words[1]
	end
	return table.concat(words, ", ", 1, #words - 1) .. " and " .. words[#words]
end
StarterRules.SHOW_FROM = 2 * 60 + 45 -- seconds of play: the end of the tutorial (SpaRules.TUTORIAL_ENDS_AT)

-- (switch starterPet, issue 1090, Derek 2026-11-27: "make it like a golden flashing pet ... or something crazy") The
-- pack also gives PET, a starter-only golden pet: never rolled from a crate (CrateRules.GIFT_PETS), boosting like any
-- PET_RARITY pet, so no stronger than the best crate pet. It has no shop price, so the pack's struck total stays the
-- sum of the three passes. Given once per save (save.starterPet): with the pack's grant, and on join to a save that
-- bought the pack before the switch (all three passes in save.passes; the live game has sold no pack yet).
StarterRules.PET_FLAG = "starterPet"
StarterRules.PET = "Midas" -- Model-Agent's CleanACat_Pet_Midas (gold coat, crown and wings; model attribute Starter)
StarterRules.PET_RARITY = "Epic"

type Pet = { id: number, kind: string, star: number, slot: string? }

local function holdsAll(passes: { [string]: boolean }, keys: { string }): boolean
	for _, key in keys do
		if passes[key] ~= true then
			return false
		end
	end
	return true
end

-- Whether `passes` (save.passes) hold all three passes of the pack in any of its forms (CONTENTS, BUILDER_CONTENTS
-- and the starterTriple two, and with builderGone the Extra Worker's two): the pack was bought (or all three were).
function StarterRules.boughtBefore(
	passes: { [string]: boolean },
	isOn: ((key: string) -> boolean)?
): boolean
	if
		BuilderGoneRules.on(isOn)
		and (
			holdsAll(passes, StarterRules.HELPER_CONTENTS)
			or holdsAll(passes, StarterRules.TRIPLE_HELPER_CONTENTS)
		)
	then
		return true
	end
	return holdsAll(passes, StarterRules.CONTENTS)
		or holdsAll(passes, StarterRules.BUILDER_CONTENTS)
		or holdsAll(passes, StarterRules.TRIPLE_CONTENTS)
		or holdsAll(passes, StarterRules.TRIPLE_BUILDER_CONTENTS)
end

-- Gives the starter pet into `save` once: into the player's slot when it is empty. Nil when it was given already.
function StarterRules.givePet(
	save: { pets: { Pet }, nextPetId: number, starterPet: boolean },
	playerSlot: string
): Pet?
	if save.starterPet then
		return nil
	end
	save.starterPet = true
	local pet: Pet = { id = save.nextPetId, kind = StarterRules.PET, star = 1, slot = nil }
	save.nextPetId += 1
	local taken = false
	for _, other in save.pets do
		if other.slot == playerSlot then
			taken = true
		end
	end
	if not taken then
		pet.slot = playerSlot
	end
	table.insert(save.pets, pet)
	return pet
end

-- Player attributes for Design's button and window and Motion-FX's attention bob.
StarterRules.ENDS_ATTRIBUTE = "StarterEndsAt" -- os.time() the offer ends, set only while it is offered
StarterRules.OPENED_ATTRIBUTE = "StarterOpened" -- true once the player opened the window
StarterRules.VISITS_ATTRIBUTE = "Visits" -- joins of this save, the first included

-- Whether the pack is offered: before its end, after the tutorial, and the player owning none of the three
-- (`contents`, StarterRules.contents; CONTENTS when nil).
function StarterRules.offered(
	endsAt: number,
	now: number,
	played: number,
	owns: (key: string) -> boolean,
	contents: { string }?
): boolean
	if endsAt <= 0 or now >= endsAt or played < StarterRules.SHOW_FROM then
		return false
	end
	for _, key in contents or StarterRules.CONTENTS do
		if owns(key) then
			return false
		end
	end
	return true
end

-- (switch starterAfterReset, issue 2780, Derek 2026-12-10: "show starter cat pack again and restart timer after resetting
-- save") "Reset my game" starts a new save, so the offer's clock (starterEndsAt) is 0 again and the next join stamps a
-- fresh 72 hours. The passes are kept through a reset (ResetRules.KEPT), so a player who owns the pack, or any part
-- of it, keeps all of it (and Midas comes back, catchUp) and is never sold it twice: the buy is refused whenever a part
-- is owned. The fresh save carries RESET_ASK in save.asks. Only on the dev game or in Studio (`preview`), a reset save
-- that owns the pack still shows the button and window with its new timer so the offer can be checked after a reset;
-- Get pack there answers OWNED_TEXT and opens no prompt.
StarterRules.RESET_FLAG = "starterAfterReset"
StarterRules.RESET_ASK = "starterReset" -- save.asks key: this save came from "Reset my game"
StarterRules.OWNED_TEXT = "You have this pack already."

-- Whether ownership is set aside for showing the offer: the switch on, a reset save, and the dev game or Studio. Never
-- on live, and never for the buy (StarterService checks ownership again before any prompt).
function StarterRules.preview(flagOn: boolean, resetSave: boolean, devOrStudio: boolean): boolean
	return flagOn and resetSave and devOrStudio
end

-- Whether any of `contents` is owned: the pack can't be bought then.
function StarterRules.ownsAny(owns: (key: string) -> boolean, contents: { string }): boolean
	for _, key in contents do
		if owns(key) then
			return true
		end
	end
	return false
end

-- Hours from the offer's start (its end less 72 hours) to `now`, for pack_bought.
function StarterRules.hoursIn(endsAt: number, now: number, length: number): number
	return math.max(0, math.floor((now - (endsAt - length)) / 3600))
end

return table.freeze(StarterRules)
