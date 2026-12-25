local W, Pat, Look, CatPass = S("PassWearRules"), S("PatternLookRules"), S("RoofLookRules"), S("CatPassRules")
boot()
local isOn = LiveFlags.isOn
local s0 = rich({ coins = 100000 })
-- a mid game spa: tier 2 with things left to build, so looks are worn while the spa grows
if mode.grow then s0.stations = { SecondTub = true, Counter1 = true, WaitSeats1 = true, SpaTier2 = true, CatHotel = true, BubbleWallpaper = true } end
local items = {}
for _, id in { "Mint", "Peach", "Lilac" } do items["theme:" .. id] = true end
for _, id in { "BowTie", "SailorHat", "Crown", "FlowerCrown", "Scarf", "TopHat" } do items["outfit:" .. id] = true end
s0.catPass = { season = 1, points = 500, items = items, wear = {} }
s0.bellsItems = {} for _, e in S("ChristmasRules").ITEMS do table.insert(s0.bellsItems, e.id) end
s0.adventOpened = { 24 }
s0.packs = { "StylishPack", "RoyalPack", "AdventurePack", "DreamyPack" }
all.DataService.stored[101] = s0
local problems, stat = {}, {}
local function prob(k, ...) problems[k] = (problems[k] or 0) + 1 if problems[k] <= 4 then local t = {} for _, v in { ... } do table.insert(t, tostring(v)) end say("PROBLEM", k, table.concat(t, " | ")) end end
local function count(k) stat[k] = (stat[k] or 0) + 1 end
local a, st
local function enter(first) a = join("Ann", 101, { first = first }) a.onEvent = function(n, x) if n == W.STATE_REMOTE then st = x end end for _ = 1, 60 do if a:save() then break end task.wait(0.2) end task.wait(3) end
enter(true)
local plot = plotOf(a:slot())
local function worn() local o = {} for k, v in (st or { wear = {} }).wear do o[k] = v end for k, v in (st or {}).more or {} do o[k] = v end return o end
local function txt(t) local l = {} for k, v in t do table.insert(l, k .. "=" .. v) end table.sort(l) return table.concat(l, " ") end
local THEMES = W.SLOT_KEYS.theme
local function standing() local o, n = {}, 0 for _, c in plot:GetChildren() do if c.Name == W.THEME_MODEL then n += 1 local k = c:GetAttribute("PassThemeSlot") if o[k] then prob("two looks stand in one slot", k) end o[k] = c:GetAttribute("PassThemeId") end end return o end
local function check(what)
	local w, up = worn(), standing()
	for _, k in THEMES do if w[k] ~= up[k] and w[k] ~= "none" then prob("worn and standing differ", what, k, w[k], up[k]) end end
	for k in up do if not table.find(THEMES, k) then prob("strange look stands", what, k) end end
	if a:attr("PetOutfit") ~= w.outfit then prob("outfit attribute", what, a:attr("PetOutfit"), w.outfit) end
	if a:attr("PetNeck") ~= w.outfitNeck then prob("neck attribute", what, a:attr("PetNeck"), w.outfitNeck) end
	if a:attr("PetFace") ~= w.face or a:attr("PetBack") ~= w.back then prob("face or back", what) end
end
local rnd = Random.new(mode.seed or 1)
local function R() return rnd:NextNumber() end
local function pick(t) return t[math.clamp(math.floor(R() * #t) + 1, 1, #t)] end
if mode.list then for k, l in st.owned do say("INFO", k, table.concat(l, ",")) end end
check("join")
local bare
for loop = 1, mode.n or 200 do
	local r = R()
	local before = worn()
	local what = `{loop} {string.format("%.2f", r)}`
	task.wait(0.6)
	if r < 0.5 then
		local kind = pick({ "theme", "theme", "theme", "outfit", "face", "back" })
		local id = pick(st.owned[kind])
		if id then
			a:up(W.REMOTE, kind, id) task.wait(0.3)
			local now, slot = worn(), W.slotOf(kind, id, isOn(W.SLOT_FLAG))
			count("on")
			if now[slot] ~= id then prob("did not go on", what, id, now[slot]) end
			for k, v in before do if k ~= slot and now[k] ~= v and k ~= "themeRoof" then prob("another slot changed", what, id, k, v, now[k]) end end
			if before.themeRoof ~= now.themeRoof and slot ~= "themeRoof" then count(before.themeRoof == nil and "roof came with it" or "roof changed") if before.themeRoof then prob("hanging look changed", what, id, before.themeRoof, now.themeRoof) end end
		end
	elseif r < 0.75 then
		local list = {} for k, v in before do if v ~= "none" then table.insert(list, k) end end
		if #list > 0 then
			table.sort(list)
			local slot = pick(list)
			local kind = "theme" for kk, keys in W.SLOT_KEYS do if table.find(keys, slot) then kind = kk end end
			a:up(W.REMOTE, kind, W.offAsk(kind, before[slot])) task.wait(0.3) count("off")
			local now = worn()
			if now[slot] ~= nil and now[slot] ~= "none" then prob("did not come off", what, slot, before[slot], now[slot]) end
			for k, v in before do if k ~= slot and now[k] ~= v then prob("taking off changed another", what, slot, k, v, now[k]) end end
		end
	elseif r < 0.80 then
		local l = pick(Pat.LOOKS)
		local has = table.find(st.owned.theme, l.id) ~= nil
		local c = a:save().coins
		task.wait(1) a:up(Pat.REMOTE, l.id) task.wait(0.3)
		if has then if a:save().coins ~= c then prob("paid twice for a look", l.id) end
		elseif c >= l.price then count("bought") if a:save().coins ~= c - l.price then prob("look price", l.id, c - a:save().coins) end if worn().theme ~= l.id then prob("bought look not on", l.id, worn().theme) end end
	elseif r < 0.90 then
		-- build on
		local list = {} local s = a:save() for _, x in S("BuildRules").offered(isOn) do if not s.stations[x] and S("BuildRules").canStart({ coins = 1e12, stations = s.stations, builds = {} }, x, isOn, 2) then table.insert(list, x) end end
		if #list > 0 then s.coins += 50000 local id = pick(list) task.wait(1) a:up("RequestBuild", id) UIShim.setDate(os.time() + 90000) task.wait(2.2) a:up("RequestCollectBuild", id) task.wait(2.5) count(s.stations[id] and "built" or "not built")
			if txt(worn()) ~= txt(before) then prob("a build changed the looks", what, id, txt(before), txt(worn())) end end
	else
		task.wait(3)
		local s1 = sig(plot)
		local w1 = txt(worn())
		a:leave(R() < 0.5) task.wait(3)
		if next(standing()) then prob("looks stay after leaving", what, txt(standing())) end
		local e = sig(plot) if bare == nil then bare = e else local d = sigdiff(bare, e) if #d > 0 then prob("empty plot not clean", what, #d, d[1], d[2]) bare = e end end
		UIShim.setDate(os.time() + math.floor(R() * 20000))
		enter(false) task.wait(3)
		if a:slot() ~= 1 then prob("slot", a:slot()) end
		if txt(worn()) ~= w1 then prob("looks lost by leaving", what, w1, txt(worn())) end
		local d = sigdiff(s1, sig(plot))
		local real = {} for _, l in d do if not (string.find(l, "/Pet") or string.find(l, "Garden") or string.find(l, "Guest") or string.find(l, "Queue") or string.find(l, "Cat")) then table.insert(real, l) end end
		if #real > 0 then prob("plot differs after coming back", what, #real, real[1], real[2], real[3]) end
		count("rejoin")
	end
	check(what)
end
local out = {} for k, v in stat do table.insert(out, k .. "=" .. v) end table.sort(out) say("DONE", table.concat(out, " "))
for k, v in problems do say("TOTAL", k, v) end
