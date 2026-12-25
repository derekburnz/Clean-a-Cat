-- what a slot row shows against what the server really gives, for each pet, star and slot
local CrateRules, PerkRules, View, CatRules = S("CrateRules"), S("PerkRules"), S("CrateViewRules"), S("CatRules")
boot()
local P = all.PetService
if mode.second then local o = all.PassService.owns all.PassService.owns = function(p, k) if k == "SecondPetSlot" then return true end return o(p, k) end end
local sv = rich({}) sv.indexClaims = {} sv.achievements = nil sv.bellsItems = {}
all.DataService.stored[101] = sv
local a = join("Ann", 101, { first = true })
a:open() task.wait(3)
local s = a:save()
local names = {}
for _, r in CatRules.RARITIES do
	for _, set in { CrateRules.PETS, CrateRules.TYPE_PETS.garden, CrateRules.TYPE_PETS.good, CrateRules.TYPE_PETS.snow, CrateRules.TYPE_PETS.normal } do
		for _, p in (set or {})[r] or {} do if not table.find(names, p) then table.insert(names, p) end end
	end
end
for p in CrateRules.GIFT_PETS do if not table.find(names, p) then table.insert(names, p) end end
for p in CrateRules.TYPE_ONLY_PETS do if not table.find(names, p) then table.insert(names, p) end end
local function real(slot)
	local pk = P.perks(a.p)
	local o = { rarer = pk.rarer, patience = pk.patience, speed = pk.speed, helperSpeed = pk.helperSpeed, bells = P.bellsShare(a.p) }
	if slot == "player" then o.tips = P.playerBoost(a.p) else o.tips = P.workerBoost(a.p, "Jo") o.speed = P.workerSpeed(a.p, "Jo") end
	return o
end
local function pc(x) return math.floor(x * 1000 + 0.5) / 10 end
local WORD = { Coins = "tips", WinterBell = "bells", Sparkle = "rarer", Heart = "patience", ShopGoldenSponge = "speed", Helper = "helperSpeed" }
local bad = 0
for _, slot in { "player", "Jo1" } do
	s.pets = {} P.show(a.p) local base = real(slot)
	for _, name in names do for star = 1, 3 do
		local two = mode.second and { id = 2, kind = name, star = star, slot = if slot == "player" then "player2" else "Jo2" } or nil
		s.pets = { { id = 1, kind = name, star = star, slot = slot }, two } P.show(a.p)
		local r = real(slot)
		local shown = {}
		for _, b in View.slotBits(slot, s.pets[1], s.pets[2], LiveFlags.isOn) do shown[WORD[b.icon] or b.icon] = tonumber(string.match(b.text, "%+([%d%.]+)%%")) end
		local line = {}
		for _, k in { "tips", "bells", "rarer", "patience", "speed", "helperSpeed" } do
			local got, say2 = pc((r[k] or 0) - (base[k] or 0)), shown[k] or 0
			if math.abs(got - say2) > 0.11 then table.insert(line, `{k} shown {say2} given {got}`) end
		end
		if #line > 0 then bad += 1 print("DIFF", slot, name, CrateRules.rarityOf(name), star, table.concat(line, ", "), "| lines:", table.concat(PerkRules.lines(name, star), "; ")) end
	end end
end
say("DONE pets", #names, "bad", bad)
