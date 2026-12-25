local Exp, CR, ER, HR = S("ExpeditionRules"), S("CrateRules"), S("ExpansionRules"), S("HotelRules")
boot()
local s0 = rich({ coins = 100000 })
s0.pets, s0.nextPetId = {}, 1
local kinds = {}
for _, k in CR.PETS or {} do end
local byR = {}
for _, kind in CR.KINDS do for _, o in CR.odds(kind) do local r = CR.rarityOf(o.pet) byR[r] = byR[r] or {} if not table.find(byR[r], o.pet) then table.insert(byR[r], o.pet) end end end
for r, list in byR do table.sort(list) end
local function addPet(k, star, slot) table.insert(s0.pets, { id = s0.nextPetId, kind = k, star = star or 1, slot = slot }) s0.nextPetId += 1 return s0.nextPetId - 1 end
for _, r in Exp.RARITIES do for i = 1, 8 do local l = byR[r] if l then addPet(l[(i - 1) % #l + 1]) end end end
s0.expeditions = { wins = { easy = mode.wins or 3, medium = mode.wins or 3, hard = mode.wins or 3 }, crews = {} }
if mode.oldstay then s0.hotel = { stays = { ["1"] = { kind = S("CatRules").KINDS and next(S("CatRules").KINDS) or "Orange", rarity = "Common", hours = 1, endsAt = os.time() + 40 } } } end
all.DataService.stored[101] = s0
local a, state, paid = nil, nil, {}
local problems, stat = {}, {}
local function prob(k, ...) problems[k] = (problems[k] or 0) + 1 if problems[k] <= 4 then local t = {} for _, v in { ... } do table.insert(t, tostring(v)) end say("PROBLEM", k, table.concat(t, " | ")) end end
local function count(k, n) stat[k] = (stat[k] or 0) + (n or 1) end
local function enter(first)
	a = join("Ann", 101, { first = first })
	a.onEvent = function(n, ...) if n == Exp.STATE_EVENT then state = ... elseif n == Exp.PAID_EVENT then table.insert(paid, { ... }) end end
	for _ = 1, 60 do if a:save() then break end task.wait(0.2) end task.wait(1.5)
	a:near(SpaLayout.spot(ER.SPOT, a.p).Position)
end
enter(true) task.wait(2)
local rnd = Random.new(mode.seed or 1)
local function R() return rnd:NextNumber() end
local shown = {} -- [key][chance] = {n, won}
local rew = {}
for loop = 1, mode.n or 200 do
	local s = a:save()
	local st = Exp.clean(s.expeditions)
	local run = 0 for _ in st.crews do run += 1 end
	if run < 2 then
		local e = if mode.key then Exp.get(mode.key) else Exp.LIST[math.floor(R() * 4) + 1]
		local spare = Exp.spare(s.pets, st, nil)
		local crew, ids, seen = {}, {}, {}
		for i = 1, math.floor(R() * 4) + 1 do local p = spare[math.floor(R() * #spare) + 1] if p and not seen[p.id] then seen[p.id] = true table.insert(crew, p) table.insert(ids, p.id) end end
		local ch = Exp.chance(e, crew)
		task.wait(1)
		local before = run
		a:up(Exp.START_REMOTE, e.key, ids)
		local now = Exp.clean(s.expeditions) run = 0 for _ in now.crews do run += 1 end
		local ok = Exp.unlocked(st, e.key) and Exp.meetsRequirement(e, crew)
		if ok ~= (run > before) then prob("start", e.key, ok, run, before) end
		if run > before then count("start") if state.crews == nil then prob("no state") end
			local slot for k, c in now.crews do if st.crews[k] == nil then slot = k end end
			if now.crews[slot].endsAt - now.crews[slot].startAt ~= e.minutes * 60 then prob("time", e.key) end
			-- too early
			if R() < 0.1 then task.wait(1) local n = #paid a:up(Exp.COLLECT_REMOTE, tonumber(slot)) if #paid > n then prob("paid early") end end
		end
	else
		if R() < 0.15 then a:leave(R() < 0.5) task.wait(1) UIShim.setDate(os.time() + (R() < 0.3 and 40 * 86400 or 30000)) enter(false) count("rejoin") s = a:save()
		else UIShim.setDate(os.time() + 28801) end
		task.wait(0.2)
		for slot = 1, 2 do
			local c = Exp.clean(s.expeditions).crews[tostring(slot)]
			if c == nil then prob("crew lost", slot) continue end
			local e = Exp.get(c.key)
			local crew = {} for _, p in s.pets do if table.find(c.pets, p.id) then table.insert(crew, p) end end
			local ch = Exp.chance(e, crew)
			local c0, n0, w0 = s.coins, #paid, (s.expeditions.wins[e.key] or 0)
			local crates0 = table.clone(s.crates)
			task.wait(1) a:up(Exp.COLLECT_REMOTE, slot) a:up(Exp.COLLECT_REMOTE, slot)
			if #paid ~= n0 + 1 then prob("paid times", #paid - n0) continue end
			local x = paid[#paid]
			local won = x[3]
			local want = Exp.pay(e, won)
			shown[ch] = shown[ch] or { 0, 0 } shown[ch][1] += 1 if won then shown[ch][2] += 1 end
			count("collect")
			if x[4] ~= want then prob("coins shown", x[4], want) end
			if s.coins - c0 ~= want then count("extra coins with " .. tostring(x[5])) if x[5] ~= "supply" then prob("coins paid", s.coins - c0, want, x[5]) end end
			if (s.expeditions.wins[e.key] or 0) ~= w0 + (won and 1 or 0) then prob("wins", e.key) end
			if won then rew[e.key] = rew[e.key] or { n = 0 } rew[e.key].n += 1 rew[e.key][x[5]] = (rew[e.key][x[5]] or 0) + 1 end
			if x[5] == "crate" and s.crates.normal ~= crates0.normal + 1 then prob("crate not given") end
			if x[5] == "goodCrate" and s.crates[CR.ROYAL_KIND] ~= crates0[CR.ROYAL_KIND] + 1 then prob("royal not given") end
			if mode.v then say(e.key, ch, won, x[4], x[5], x[6]) end
		end
	end
end
local exp, got, var = 0, 0, 0
for ch, v in shown do exp += v[1] * ch / 100 got += v[2] var += v[1] * ch / 100 * (1 - ch / 100) if (ch == 100 and v[2] ~= v[1]) or (ch == 0 and v[2] > 0) then prob("sure not sure", ch, v[1], v[2]) end end
say("INFO chances: wins", got, "expected", string.format("%.1f +- %.1f", exp, math.sqrt(var)))
for k, r in rew do local t = {} for _, x in Exp.REWARD_ORDER do table.insert(t, `{x} {r[x] or 0}/{string.format("%.1f", r.n * (Exp.get(k).odds[x] or 0) / 100)}`) end say("INFO", k, r.n, table.concat(t, " ")) end
local out = {} for k, v in stat do table.insert(out, k .. "=" .. v) end table.sort(out) say("DONE", table.concat(out, " "))
for k, v in problems do say("TOTAL", k, v) end
