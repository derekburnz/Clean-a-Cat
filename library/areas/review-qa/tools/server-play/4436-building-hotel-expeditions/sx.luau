-- stays left over from before expeditions; builds that end mid wash; looks and crates given while builds run
local HR, ER, Dec = S("HotelRules"), S("ExpansionRules"), S("DecorCrateRules")
boot()
local kind = mode.kind

kind = kind or "Orange"
say("INFO kind", kind, S("CatRules").rarityOf(kind))
local s = rich({ coins = 1000 }) s.workers = {}
s.hotel = { stays = {
	["1"] = { kind = kind, rarity = "Common", hours = 1, endsAt = os.time() + 30 },
	["2"] = { kind = "Blaze", rarity = "Legendary", hours = 1, minutes = 60, endsAt = os.time() + 30, pet = 1, star = 1 },
	["4"] = { kind = kind, rarity = "Common", hours = 8, minutes = 480, endsAt = os.time() + 90000 } } }
s.pets[1].kind = "Blaze" s.stations.Garden = nil
s.builds = { room = { item = "Garden", endsAt = os.time() + 40 } }
s.decorCrates = 3
s.stations.RugSet, s.stations.FishTank = nil, nil
all.DataService.stored[7] = s
local a = join("Ann", 7, { first = true })
local fin = {}
a.onEvent = function(n, ...) if n == "HotelPaid" then say("INFO HotelPaid", ...) elseif n == "BuildFinished" then table.insert(fin, (...)) end end
a:open() task.wait(2)
a:near(SpaLayout.spot(ER.SPOT, a.p).Position)
-- the pet in bed can not be sent on a trip
for k, v in a:save().hotel.stays do say("INFO stay", k, v.kind, v.pet, v.minutes, v.endsAt - os.time()) end
a:up("StartExpedition", "easy", { 1 }) say("INFO sleeping pet sent?", next(S("ExpeditionRules").clean(a:save().expeditions).crews) ~= nil, a.notices[#a.notices])
UIShim.setDate(os.time() + 100) task.wait(6)
local c = a:save().coins
a:up(HR.COLLECT_REMOTE) task.wait(1.5)
local left = {} for k in a:save().hotel.stays do table.insert(left, k) end
say("INFO old stays paid", a:save().coins - c, "left", table.concat(left, ","))
task.wait(1) a:up("StartExpedition", "easy", { 1 }) say("INFO pet home and sent", next(S("ExpeditionRules").clean(a:save().expeditions).crews) ~= nil)
-- the build that ended meanwhile waits for its tap, through a wash
say("INFO garden waits", (a:save().readyBuilds or {}).Garden ~= nil)
a:up("RequestCat") task.wait(1)
say("INFO wash with a tap in the middle", a:wash(12, function(x) if x == "scrubbed" then a:up("RequestCollectBuild", "Garden") end return false end), "built", a:save().stations.Garden, "paid", a.paid and a.paid.coins)
-- a crate while one of its pieces is being built, and one waits
task.wait(1) a:up("RequestBuild", "FishTank") task.wait(1)
say("INFO tank runs", a:save().builds.station and a:save().builds.station.item)
for i = 1, 3 do task.wait(1.2) local c0 = a:save().coins a:up(Dec.REMOTE) say("INFO crate", i, a.notices[#a.notices], "coins", a:save().coins - c0, "left", a:save().decorCrates, "rug", a:save().stations.RugSet, "tank", a:save().stations.FishTank) end
UIShim.setDate(os.time() + 90000) task.wait(3) a:up("RequestCollectBuild", "FishTank") task.wait(2)
say("INFO tank", a:save().stations.FishTank)
a:near(SpaLayout.spot(ER.SPOT, a.p).Position) c = a:save().coins a:up(HR.COLLECT_REMOTE, 4) task.wait(1.5) say("INFO room 4 stay paid", a:save().coins - c)
say("DONE", table.concat(fin, ","))
