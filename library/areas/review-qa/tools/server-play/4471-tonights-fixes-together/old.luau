-- an old save: each field a save has today taken away, one at a time, then all at once but the first ones
boot() task.wait(3)
local DS = all.DataService
local HS = game:GetService("HttpService")
local keys = {} for k in SAVE do table.insert(keys, k) end table.sort(keys)
local first = { coins = true, stars = true, stations = true, createdAt = true, playSeconds = true, visits = true }
local function copy(t) if type(t) ~= "table" then return t end local o = {} for k, v in t do o[k] = copy(v) end return o end
local n, bad = 0, 0
local function try(name, save)
	n += 1
	local id = 300 + n
	net.put(id, save)
	local a = join("O" .. n, id)
	local t = os.clock()
	while not a:save() and os.clock() - t < 30 do task.wait(0.1) end
	local s = a:save()
	if s == nil then bad += 1 say("PROBLEM no load without", name) a:leave(true) return end
	if (save.coins and s.coins < save.coins) then bad += 1 say("PROBLEM coins", name, save.coins, s.coins) end
	if save.pets and #s.pets < #save.pets then bad += 1 say("PROBLEM pets", name) end
	for k in save.stations or {} do if not s.stations[k] then bad += 1 say("PROBLEM station", name, k) end end
	local c = s.coins
	if not a:wash(6) and not a:wash(6) then bad += 1 say("PROBLEM no wash", name, a:carry()) elseif a:save().coins <= c then say("no pay", name) end
	local at = a:save().coins
	a:leave(true) task.wait(4)
	local st = net.stored(id)
	if st == nil or st.coins ~= at then bad += 1 say("PROBLEM stored", name, st and st.coins, at) end
end
for _, k in keys do if #keys < (mode.max or 999) then local s = copy(SAVE) s[k] = nil try(k, s) end end
local s = {} for k in first do s[k] = copy(SAVE[k]) end try("ALL BUT FIRST", s)
s = { coins = 500, stations = {} } try("ONLY COINS", s)
say("RESULT", n, "saves", bad, "problems", #keys, "fields")
