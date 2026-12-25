-- the facts of a wash belong to the cat and to the moment it goes into the tub (bug 4426-1)
boot()
local s = rich({ coins = 50000 }) s.tools = {} s.workers = {} s.asks[S("SpecialRules").FIRST_DONE] = true
all.DataService.stored[101] = s
local a = join("Ann", 101, { first = true })
a:open() task.wait(8)
local SR = S("SupplyRules")
local function clear() a.cat = nil a.paid = nil end
local function strokes() return a.cat and a.cat.strokes end
say("at", a:carry(), a:attr("CarryKind"))
a:wash(12) say("hand brush strokes: washed one, paid", a.paid and a.paid.coins)
clear() a:up("RequestCat") task.wait(3) say("next at", a:carry())
a:up("RequestBuyTool", "BubbleSoap") task.wait(1) a:up("RequestBuyTool", "ProBrush") task.wait(1)
say("owns", a:save().tools.ProBrush)
a:take(1) a:place() say("STROKES first wash after buying the Pro Brush", strokes())
a:wash(12) clear() a:up("RequestCat") task.wait(3) a:take(1) a:place() say("STROKES second", strokes())
-- 70 s in the tub, give up, another cat, quick wash
task.wait(110)
for i = 1, 40 do a:up("RequestGiveUp", a.cat.id) if a:carry() == "door" then break end task.wait(1) end
say("gave up", a:carry(), a:attr("CarryKind")) local was = a:attr("CarryKind") clear()
a:up("RequestReadySupply", SR.SOAP, false) a:up("RequestBuySupply", SR.SOAP) task.wait(1) a:up("RequestReadySupply", SR.SOAP, true)
local place = 2
a:take(place) say("took", a:attr("CarryKind"), "after", was) a:place()
say("SOAP ready", a:attr("SupplyReady"), "quick hands", a:attr(SR.SPEED_ATTRIBUTE))
a:wash(12) local e = a.paid and a.paid.recap say("STARS of the other cat after 12 s", e and e.earned, "grade", e and e.grade, "coins", a.paid and a.paid.coins)
for k, v in e or {} do if type(v) ~= "table" then print("    ", k, v) end end
say("DONE")
