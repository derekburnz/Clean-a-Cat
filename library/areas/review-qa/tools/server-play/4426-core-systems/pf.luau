local CrateRules, PerkRules, View, Exp, FuseAll, Hotel, Best = S("CrateRules"), S("PerkRules"), S("CrateViewRules"), S("ExpeditionRules"), S("FuseAllRules"), S("HotelRules"), S("EquipBestRules")
local ExpansionRules = S("ExpansionRules")
boot()
local P = all.PetService
if mode.second then local o = all.PassService.owns all.PassService.owns = function(p, k) if k == "SecondPetSlot" then return true end return o(p, k) end end
local save = rich({ coins = 100000 })
for k in save.crates do save.crates[k] = mode.crates or 60 end
all.DataService.stored[101] = save
local a = join("Ann", 101, { first = true })
local problems, stat = {}, {}
local function prob(k, ...) problems[k] = (problems[k] or 0) + 1 if problems[k] <= (mode.show or 3) then local t = {} for _, v in { ... } do table.insert(t, tostring(v)) end say("PROBLEM", k, table.concat(t, " | ")) end end
local function count(k) stat[k] = (stat[k] or 0) + 1 end
local pets, opened, fusedEv = {}, {}, {}
local notes = {}
a.onEvent = function(n, ...)
	local x = table.pack(...)
	if n == "Pets" then pets = x[1]
	elseif n == "CrateOpened" then table.insert(opened, { x[1], x[2] })
	elseif n == "PetFused" then table.insert(fusedEv, x[1])
	elseif n == "Notice" then table.insert(notes, x[2])
	elseif n == Exp.PAID_EVENT then count(x[3] and "won" or "missed") end
end
a:open() task.wait(3)
local rnd = Random.new(mode.seed or 1)
local function R() return rnd:NextNumber() end
local function pick(t) if #t == 0 then return nil end return t[math.clamp(math.floor(R() * #t) + 1, 1, #t)] end
local function value(s) local v = {} for _, p in s.pets do v[p.kind] = (v[p.kind] or 0) + 3 ^ (p.star - 1) end return v end
local function same(x, y) for k, n in x do if y[k] ~= n then return false, k end end for k, n in y do if x[k] ~= n then return false, k end end return true end
local function near(x, y) return math.abs(x - y) < 1e-9 end
local second = mode.second == true
local function away() return Exp.away(Exp.clean(a:save().expeditions)) end
local function slotSet() local o = {} for _, p in a:save().pets do if p.slot then o[p.slot] = p end end return o end
local function check(what)
	local s = a:save()
	local ids, slots = {}, {}
	local okSlots = CrateRules.slots(s, second)
	local out = away()
	local n = 0
	for _, p in s.pets do
		n += 1
		if ids[p.id] then prob("same id twice", what) end ids[p.id] = true
		if p.id >= s.nextPetId then prob("id past next", what) end
		if p.slot then
			if slots[p.slot] then prob("two pets one slot", what, p.slot) end slots[p.slot] = p
			if not table.find(okSlots, p.slot) then prob("bad slot", what, p.slot) end
			if out[p.id] then prob("away pet in a slot", what, p.slot) end
		end
	end
	for id in out do if not ids[id] then prob("away pet gone", what, id) end end
	for _, slot in CrateRules.slots(s, true) do
		local p = slots[slot]
		local want = p and (p.kind .. ":" .. p.star) or nil
		if a:attr(CrateRules.PET_ATTRIBUTE_PREFIX .. slot) ~= want then prob("slot attribute", what, slot, a:attr(CrateRules.PET_ATTRIBUTE_PREFIX .. slot), want) end
	end
	for _, k in CrateRules.KINDS do if a:attr(CrateRules.CRATE_ATTRIBUTE_PREFIX .. k) ~= (s.crates[k] or 0) then prob("crate attribute", what, k) end end
	-- the list sent equals the save
	if #pets ~= n then prob("list sent", what, #pets, n) end
	-- buffs: worked out here on their own
	local tips = 0
	for _, slot in { "player", "player2" } do local p = slots[slot] if p then tips += CrateRules.boost(p.kind, p.star) end end
	if not near(P.playerBoost(a.p), tips) then prob("player tips", what, P.playerBoost(a.p), tips) end
	for id in s.workers do
		local t = 0
		for _, slot in { id .. "1", id .. "2" } do local p = slots[slot] if p then t += CrateRules.boost(p.kind, p.star) end end
		if not near(P.workerBoost(a.p, id), math.min(t, CrateRules.petCap())) then prob("helper pay", what, id, P.workerBoost(a.p, id), t) end
	end
end
local kinds = CrateRules.KINDS
local got = {}
local dry = {}
local ends = os.clock() + (mode.min or 20) * 60
check("join")
for _ = 1, mode.n or 400 do
	local s = a:save()
	local r = R() count("loops")
	local before, bs = value(s), slotSet()
	if r < 0.35 then
		local k = pick(kinds)
		local had, n0, no, nn = s.crates[k] or 0, #s.pets, #opened, #notes
		local left0 = a:attr(CrateRules.LUCK_ATTRIBUTE_PREFIX .. k)
		a:up("RequestOpenCrate", k)
		if #opened > no then
			count("open")
			local e = opened[#opened]
			local last = s.pets[#s.pets]
			if e[1] ~= k or (s.crates[k] or 0) ~= had - 1 or #s.pets ~= n0 + 1 then prob("open count", k, had, s.crates[k]) end
			if last.id ~= e[2].id or last.kind ~= e[2].kind or last.star ~= e[2].star then prob("shown pet is not the one given", e[2].kind, last.kind) end
			local listed = false
			for _, o in CrateRules.odds(k) do if o.pet == last.kind and o.percent > 0 then listed = true end end
			if not listed then prob("pet not on the crate's list", k, last.kind) end
			local rar = CrateRules.rarityOf(last.kind)
			got[k] = got[k] or {} got[k][last.kind] = (got[k][last.kind] or 0) + 1
			if left0 == 1 and rar ~= "Epic" and rar ~= "Legendary" then prob("sure crate gave less", k, rar) end
			if left0 then
				local want = if rar == "Epic" or rar == "Legendary" then CrateRules.LUCK_COUNT else left0 - 1
				if a:attr(CrateRules.LUCK_ATTRIBUTE_PREFIX .. k) ~= want then prob("luck count", k, left0, a:attr(CrateRules.LUCK_ATTRIBUTE_PREFIX .. k), want) end
			end
			local note = notes[nn + 1]
			if not (note and string.find(note, last.kind, 1, true)) then prob("notice", note, last.kind) end
			if note and string.find(note, "+0%", 1, true) then prob("notice says 0", note) end
			if mode.v and note then say(note) end
		elseif had > 0 and R() < 1 then count("open dropped") if (s.crates[k] or 0) ~= had or #s.pets ~= n0 then prob("dropped open changed the save", k) end
		elseif had == 0 and #s.pets ~= n0 then prob("opened none", k) end
		if R() < 0.3 then for i = 1, 6 do a:up("RequestOpenCrate", k) end if (s.crates[k] or 0) < 0 then prob("negative crates", k) end if #s.pets ~= n0 + (had - (s.crates[k] or 0)) then prob("many fast", k, had, s.crates[k], n0, #s.pets) end end
	elseif r < 0.55 and #s.pets > 0 then
		local p = pick(s.pets)
		local slot = pick(CrateRules.slots(s, true)) if R() < 0.2 then slot = nil end
		local isAway = away()[p.id]
		local old = p.slot
		a:up("RequestPlacePet", p.id, slot)
		local okSlot = slot == nil or table.find(CrateRules.slots(s, second), slot) ~= nil
		if isAway or not okSlot then if p.slot ~= old then prob("placed when it may not", isAway, slot) end
		elseif p.slot ~= slot then count("place dropped") else count("place") end
	elseif r < 0.65 then
		-- Equip Best as the window sends it
		local pen, out = {}, away()
		for _, p in s.pets do if not out[p.id] then table.insert(pen, p) end end
		local moves = Best.plan(pen, CrateRules.slots(s, second))
		local send = {} for _, m in moves do table.insert(send, { id = m.id, slot = m.slot }) end
		task.wait(1)
		a:up("RequestEquipBest", send)
		if #moves <= 8 and not Best.done(pen, CrateRules.slots(s, second)) then prob("best not done", #moves) end
		if #moves > 8 then prob("more than 8 moves", #moves) end
		count("best")
	elseif r < 0.8 then
		local plan = FuseAll.plan(s.pets, away())
		if plan.fuses > 0 and R() < 0.4 then
			task.wait(1)
			local n = #s.pets
			a:up("RequestFuseAll", plan.sig)
			if #plan.sig > FuseAll.MAX_SIG then prob("sig too long", #plan.sig, #plan.steps)
			elseif #s.pets ~= n - 2 * #plan.steps then prob("fuse all count", n, #s.pets, #plan.steps) else count("fuseall") end
		elseif plan.fuses > 0 then
			local ids = pick(plan.steps)
			local okAll = true
			local n = #s.pets
			task.wait(1)
			a:up("RequestFusePets", ids[1], ids[2], ids[3])
			if #s.pets == n - 2 then count("fuse") else count("fuse no") end
		end
		-- slots keep a pet when a spare pet is there
		local now, spare = slotSet(), 0
		local out = away()
		for _, p in s.pets do if p.slot == nil and not out[p.id] then spare += 1 end end
		if spare > 0 then for slot in bs do if not now[slot] and table.find(CrateRules.slots(s, second), slot) then prob("slot left empty by a fuse", slot, spare) end end end
	elseif r < 0.9 then
		a:near(SpaLayout.spot(ExpansionRules.SPOT, a.p).Position)
		local st = Exp.clean(s.expeditions)
		local spare = Exp.spare(s.pets, st, nil)
		local e = pick(Exp.LIST)
		local crew = {}
		for i = 1, math.floor(R() * 4) + 1 do local p = pick(spare) if p then table.insert(crew, p.id) end end
		if R() < 0.2 and #s.pets > 0 then table.insert(crew, pick(s.pets).id) end
		a:up("StartExpedition", e.key, crew)
		local n = 0 for _ in Exp.clean(s.expeditions).crews do n += 1 end
		local m = 0 for _ in st.crews do m += 1 end
		if n > m then count("trip") end
	else
		a:near(SpaLayout.spot(ExpansionRules.SPOT, a.p).Position)
		local c0, w = s.coins, value(s)
		for i = 1, 2 do a:up("CollectExpedition", i) end
		if s.coins < c0 then prob("coins fell") end
	end
	if not same(before, value(s)) and r >= 0.35 then local _, k = same(before, value(s)) prob("pets changed in value", r, k, before[k], value(s)[k]) end
	check(string.format("%.2f", r))
	task.wait(if R() < 0.02 then R() * 400 else R() * 2)
end
-- rolled against shown
if mode.odds then
	for k, list in got do
		local n = 0 for _, c in list do n += c end
		local t = {} for _, o in CrateRules.odds(k) do table.insert(t, string.format("%s %.1f/%.1f", o.pet, 100 * (list[o.pet] or 0) / n, o.percent)) end
		say("ODDS", k, n, table.concat(t, " "))
	end
end
local s = a:save()
local out = {} for k, v in stat do table.insert(out, k .. "=" .. v) end table.sort(out)
say("DONE", table.concat(out, " "), "pets", #s.pets, "next", s.nextPetId)
for k, v in problems do say("TOTAL", k, v) end
