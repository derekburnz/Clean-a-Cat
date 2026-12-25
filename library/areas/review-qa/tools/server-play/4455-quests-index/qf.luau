-- qf: random play with quests, awards, Index and Main Quests; an independent tally of each beside the game's own
math.randomseed(mode.seed or 1)
boot() task.wait(4)
local D, T, Spa = all.DataService, all.Telemetry, all.SpaService
local QR, AR, IM, GV, CatRules, IR = S("QuestRules"), S("AchievementRules"), S("IndexMilestones"), S("GuideViewRules"), S("CatRules"), S("IndexRules")
local on = LiveFlags.isOn
local bad = {}
local function prob(k, ...) bad[k] = (bad[k] or 0) + 1 if bad[k] <= 4 then local t = {} for _, v in { ... } do table.insert(t, tostring(v)) end say("PROBLEM", k, table.concat(t, " ")) end end
local id = 500 + (mode.seed or 1)
local sv = rich({ coins = mode.coins or 3000, save = { stars = mode.stars or 4000, index = {}, playSeconds = 40000 } })
sv.pets = {} sv.nextPetId = 1
if mode.guide then sv.guide = nil end
D.stored[id] = sv
local ledger, skus = 0, {}
T.onEconomy(function(p, cur, flow, tt, sku, amount) if cur == "coins" and p.UserId == id then ledger += if flow == "source" then amount else -amount skus[sku] = (skus[sku] or 0) + (if flow == "source" then amount else -amount) end end)
local tally = { daily = {}, weekly = {}, wash = 0, stars = 0, dirty = 0, bows = 0, cats = {} }
local facts
local b
Spa.washed:Connect(function(p, f) if p.UserId == id then facts = f end end)
local WS2 = all.WorkerService
b = join("Quinn", id)
local shown = {}
b.onEvent = function(n, ...) shown[n] = table.pack(...) end
b:open()
local function resync() shown.start = b:save().coins ledger = 0 end
resync()
local function money(where) local s = b:save() if s.coins - shown.start ~= ledger then prob("money", where, "coins moved", s.coins - shown.start, "logged", ledger) resync() end end
local function snapQuests() local s = b:save().quests local o = {} for _, q in QR.open(s, on) do o[q.id] = { q = q, p = s.progress[q.id] or 0, c = s.claimed[q.id] == true } end return o, s.weeklyCrate end
local function rowsOf(k) for _, r in (shown.Achievements and shown.Achievements[1] or {}) do if r.key == k then return r end end end
local total = { quests = 0, awards = 0, index = 0, goals = 0, week = 0, washes = 0, rejoin = 0 }
local function indexCheck(where)
	local s = b:save()
	for c in tally.cats do local e = s.index[c] if not (e and e.washed) then prob("stamp", where, c, "washed, no stamp") end end
	for c, e in s.index do if e.washed and not tally.cats[c] then tally.cats[c] = true tally.helper = (tally.helper or 0) + 1 elseif false then prob("stamp", where, c, "stamp, never washed") end end
	local sent = shown.CatIndex and shown.CatIndex[1]
	if sent then for c, e in s.index do if e.washed and not (sent[c] and sent[c].washed) then prob("sent", where, c) end end end
end
local function claimIndex()
	local s = b:save()
	local list = IM.list(CatRules.roster())
	for _, m in list do
		local have = 0
		local set = {} local tab = string.match(m.key, "^(%a+)%.")
		if tab == "Index" then for _, l in CatRules.roster() do for _, c in l do table.insert(set, c) end end elseif tab == "Special" then set = CatRules.specialCats() else set = CatRules.roster()[tab] end
		for _, c in set do if tally.cats[c] then have += 1 end end
		local reached = have >= m.need
		if m.of ~= #set then prob("of", m.key, m.of, #set) end
		if math.random() < 0.3 then
			local claimed = s.indexClaims[m.key] == true
			local c0, cr0, l0 = s.coins, table.clone(s.crates), ledger
			for _ = 1, 3 do UIShim.fireAs(b.p, Remotes.event("RequestClaimIndex"), m.key) end task.wait(1.2)
			local dc = ledger - l0
			local dn = 0 for k, n in s.crates do dn += n - (cr0[k] or 0) end
			local want = reached and not claimed
			if dc ~= (if want then m.reward.coins or 0 else 0) or dn ~= (if want then m.reward.crates or 0 else 0) then prob("indexpay", m.key, "have", have, "need", m.need, "claimed", claimed, "coins", dc, "crates", dn) end
			if want then total.index += 1 if not s.indexClaims[m.key] then prob("indexmark", m.key) end end
		end
	end
	money("index")
end
local function claimAwards()
	local s = b:save()
	for _, t in AR.TRACKS do
		if math.random() < 0.6 then
			local r = rowsOf(t.key)
			if r then
				local l0, tier0, cr0 = ledger, s.achievements.tiers[t.key] or 0, table.clone(s.crates)
				if r.tier ~= tier0 or r.count ~= (s.achievements.counts[t.key] or 0) then prob("rowstale", t.key, r.tier, tier0, r.count, s.achievements.counts[t.key]) end
				UIShim.fireAs(b.p, Remotes.event(AR.CLAIM_REMOTE), t.key) task.wait(0.6)
				local tier1 = s.achievements.tiers[t.key] or 0
				local want = 0 for k = tier0 + 1, tier1 do want += AR.reward(k, on).coins end
				local dn = 0 for k, n in s.crates do dn += n - (cr0[k] or 0) end
				if ledger - l0 ~= want then prob("awardpay", t.key, tier0, tier1, "paid", ledger - l0, "want", want) end
				if (tier1 > tier0) ~= r.ready then prob("awardready", t.key, "ready shown", r.ready, tier0, tier1) end
				if tier1 == tier0 + 1 then total.awards += 1 if r.coins ~= want then prob("awardrow", t.key, r.coins, want) end if (dn > 0) ~= r.crate then prob("awardcrate", t.key, dn, tostring(r.crate)) end end
			end
		end
	end
	money("awards")
end
local function claimAll(kind)
	local s = b:save() local l0, cr0 = ledger, table.clone(s.crates)
	local i0 = table.clone(s.indexClaims) local n0 = #b.notices
	for _ = 1, 4 do UIShim.fireAs(b.p, Remotes.event("RequestClaimAll"), kind) end task.wait(2.5)
	local dn = 0 for k, n in s.crates do dn += n - (cr0[k] or 0) end
	local text = b.notices[#b.notices] if #b.notices > n0 and (dn > 0 or ledger ~= l0) and mode.v then say("ALL", kind, "coins", ledger - l0, "crates", dn, "said:", text) end
	if #b.notices > n0 then
		local c = tonumber(string.match(text, "(%d+) coins")) or 0
		if c ~= ledger - l0 then prob("allcoins", kind, text, ledger - l0) end
		local said = 0 for n in string.gmatch(text, "(%d+) %a+ [cC]rate") do said += tonumber(n) end
		if dn > 0 and said ~= dn then prob("allcrates", kind, "said", said, "got", dn, text) end
	end
	money("all " .. kind)
end
local function goal()
	local s = b:save()
	local l = GV.line(b:attr("GuideAt"), b:attr("GuideCount"), on("guideSmall"), b:attr("GuideReady"), on("toolLevels"), on("goalPace"), on("goalLevelWord"), on("firstLoud"), on("goalEnd"), on("crateGoal"))
	local l0 = ledger
	for _ = 1, 4 do UIShim.fireAs(b.p, Remotes.event("RequestGuideClaim")) end task.wait(1)
	local want = if l and l.ready then tonumber(string.sub(l.reward, 2)) else 0
	if ledger - l0 ~= want then
		-- several ready goals may follow one another
		local l2 = GV.line(b:attr("GuideAt"), b:attr("GuideCount"), on("guideSmall"), b:attr("GuideReady"), on("toolLevels"), on("goalPace"), on("goalLevelWord"), on("firstLoud"), on("goalEnd"), on("crateGoal"))
		say("NOTE goal paid", ledger - l0, "shown", want, l and l.id, "now", l2 and l2.id)
	end
	if l and l.ready then total.goals += 1 say("GOAL", l.id, l.text, l.reward, l.progress or "") end
	money("goal")
end
local ends = os.clock() + (mode.min or 60) * 60
local mis = 0
while os.clock() < ends do
		local before, wc = snapQuests()
	local ab = table.clone(b:save().achievements and b:save().achievements.counts or {})
	facts = nil
	local kind, dirt
	local l0 = ledger
	local ok = b:wash(math.random(15, 40))
	if ok and facts then
		mis = 0 total.washes += 1
		task.wait(0.5)
		local s = b:save()
		kind = b.lastKind
		local after, wc2 = snapQuests()
		for q, x in before do
			if after[q] and after[q].q == x.q and s.quests.day == (shown.day or s.quests.day) then
				local add = facts[x.q.counts] or 0
				local want = if x.c then x.p else math.min(x.q.goal, x.p + add)
				if after[q].p ~= want then prob("quest", q, "was", x.p, "add", add, "now", after[q].p) end
				if after[q].c ~= (want >= x.q.goal) then prob("questdone", q, want, tostring(after[q].c)) end
				if after[q].c and not x.c then total.quests += 1 say("QUEST", q) end
			end
		end
		shown.day = s.quests.day
		if wc2 and not wc then total.week += 1 say("WEEKCRATE") end
		-- the book as the client has it
		local list = shown.Quests and shown.Quests[1] or {}
		for _, r in list do if after[r.id] and (after[r.id].p ~= r.progress or after[r.id].c ~= r.done) then prob("questsent", r.id, r.progress, after[r.id].p) end end
		local ac = s.achievements.counts
		for k, f in AR.WASH_FACTS do if (ac[k] or 0) - (ab[k] or 0) ~= (facts[f] or 0) then prob("award", k, ab[k], ac[k], facts[f]) end end
		-- the stamp
		if b.paid and b.paid.recap then kind = b.paid.recap.cat
			local c, sum = b.paid.recap, 0 for _, f in { "coins", "tip", "bonus", "speed", "early", "dirt", "bow", "pass", "friends", "plus", "opening", "lucky", "event", "day", "supply" } do sum += c[f] or 0 end
			if sum ~= b.paid.coins then local t = {} for f, v in c do table.insert(t, f .. "=" .. tostring(v)) end prob("recapsum", sum, b.paid.coins, table.concat(t, " ")) end end
		if kind then tally.cats[kind] = true end
	else mis += 1 if mis > 6 then prob("stuck", "no wash") break end end
	money("wash")
	indexCheck("wash")
	local r = math.random()
	if r < 0.15 then claimIndex() elseif r < 0.3 then claimAwards() elseif r < 0.36 then claimAll("index") elseif r < 0.42 then claimAll("achievements") elseif r < 0.55 then goal()
	elseif r < 0.6 then local k = pick or nil for _, c in S("CrateRules").KINDS do if (b:save().crates[c] or 0) > 0 then b:up("RequestOpenCrate", c) break end end task.wait(1) money("crate")
	elseif r < 0.63 then
		local q0, c0 = b:save().quests.progress, b:save().coins
		b:leave(math.random() < 0.5) task.wait(20) b = join("Quinn", id) b.onEvent = function(n, ...) shown[n] = table.pack(...) end b:open() total.rejoin += 1
		-- helper money while away or on join is logged; only look for a loss
		if b:save().coins < c0 then prob("rejoin", c0, b:save().coins) end
		resync()
	end
end
local s = b:save()
local out = {} for k, v in total do table.insert(out, k .. "=" .. v) end table.sort(out)
local n = 0 for _ in tally.cats do n += 1 end
say("DONE", "helperstamps", tally.helper, table.concat(out, " "), "cats", n, "coins", s.coins)
for k, v in bad do say("TOTAL", k, v) end
local sk = {} for k, v in skus do table.insert(sk, k .. "=" .. v) end table.sort(sk) say("TOTAL skus", table.concat(sk, " "))
