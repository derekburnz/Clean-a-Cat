local ExpansionRules, HotelRules, WearRules, Dec = S("ExpansionRules"), S("HotelRules"), S("PassWearRules"), S("DecorCrateRules")
boot()
local isOn = LiveFlags.isOn
local s0 = rich({ coins = 100000 })
s0.stations.HotelRoom3, s0.stations.HotelRoom4, s0.stations.BubbleWallpaper = nil, nil, nil
s0.catPass = nil
s0.decorCrates = 5
if mode.oldstay then s0.hotel = { stays = { ["1"] = { kind = "Tabby", rarity = "Common", hours = 1, minutes = 60, endsAt = os.time() + 40 } } } end
all.DataService.stored[101] = s0
local a = join("Ann", 101, { first = true })
local hot, paid = nil, {}
a.onEvent = function(n, x, ...) if n == "Hotel" then hot = x elseif n == "HotelPaid" then paid = { x, ... } say("INFO HotelPaid", x, ...) end end
a:open() task.wait(3)
local function view() return hot and `open={hot.open} rooms={hot.rooms} guest={hot.guest and hot.guest.kind}` end
local plot = plotOf(a:slot())
local function hotel() return plot:FindFirstChild("Hotel", true) end
say("INFO wear", all.PassWearService and "ok", "wall look standing before", S("LiveFlags").isOn("wallLooks"))
say("INFO hotel", hotel() and hotel():GetFullName(), view())
local before = sig(hotel())
for _, id in { "HotelRoom3", "HotelRoom4" } do
	local c0 = a:save().coins
	a:up("RequestBuild", id) task.wait(1)
	say("INFO", id, "paid", c0 - a:save().coins, "seconds", (a:save().builds.room or { endsAt = 0 }).endsAt - os.time())
	UIShim.setDate(os.time() + 4000) task.wait(2.5)
	a:up("RequestCollectBuild", id) task.wait(3)
	say("INFO built", a:save().stations[id], view())
end
local after = sig(hotel())
show("INFO hotel looks different by", sigdiff(before, after), 30)
a:near(SpaLayout.spot(ExpansionRules.SPOT, a.p).Position)
for room = 1, 4 do for _, args in { { room, 60 }, { room, 1 }, { room, 60, 1 } } do task.wait(1) a:up(HotelRules.BOOK_REMOTE, table.unpack(args)) end end
local n = 0 for _ in (a:save().hotel or { stays = {} }).stays do n += 1 end
say("INFO stays booked", n, "notices", a.notices[#a.notices])
if mode.oldstay then UIShim.setDate(os.time() + 100) task.wait(6) local c = a:save().coins a:up(HotelRules.COLLECT_REMOTE, 1) task.wait(1) say("INFO old stay collected", a:save().coins - c) end
-- the decor crate gives the wallpaper: is it on the walls?
local function walls() local out = {} for _, c in plot:GetDescendants() do if c:IsA("Model") and (string.find(c.Name, "allpaper") or string.find(c.Name, "Theme")) then table.insert(out, c:GetFullName()) end end table.sort(out) return table.concat(out, " ") end
a:save().stations.PottedPlants, a:save().stations.RugSet = true, true
say("INFO walls before", walls(), S("SaveSchema") and "")
local tries = 0
while not a:save().stations.BubbleWallpaper and tries < 5 do tries += 1 task.wait(1) a:up(Dec.REMOTE) end
task.wait(4)
say("INFO wallpaper from crate", a:save().stations.BubbleWallpaper, a.notices[#a.notices])
say("INFO worn after crate", a:save().catPass and a:save().catPass.wear and game:GetService("HttpService") and (function() local t = {} for k, v in a:save().catPass.wear do table.insert(t, k .. "=" .. tostring(v)) end return table.concat(t, ",") end)())
say("INFO walls after", walls())
-- the same by building it
a:save().stations.BubbleWallpaper = nil
if a:save().catPass then a:save().catPass.wear = nil end
task.wait(1) a:up("RequestBuild", "BubbleWallpaper") UIShim.setDate(os.time() + 4000) task.wait(2.5) a:up("RequestCollectBuild", "BubbleWallpaper") task.wait(4)
say("INFO built it", a:save().stations.BubbleWallpaper, a.notices[#a.notices])
say("INFO worn after build", (function() local t = {} for k, v in (a:save().catPass or { wear = {} }).wear or {} do table.insert(t, k .. "=" .. tostring(v)) end return table.concat(t, ",") end)())
say("INFO walls after", walls())
