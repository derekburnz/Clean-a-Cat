boot()
local CatRules, FiveStarRules = S("CatRules"), S("FiveStarRules")
all.DataService.stored[101] = rich()
local a = join("Ann", 101, { first = true })
a:open()
task.wait(20)
local function line() return a.lastQ and table.concat(a.lastQ, ",") or "?" end
a.onEvent = function(n, ...) if n == "CustomerQueue" then a.lastQ = (...) elseif n == "CatGaveUp" then say("gaveup", ...) end end
say("tut", a:attr("TutorialDone"), "coins", a:save().coins)
-- plain wash 12 s
local function rep(tag)
  local r = a.paid and a.paid.recap or nil
  if not r then say(tag, "no recap") return end
  say(tag, "coins", a.paid.coins, "score", r.score, "earned", r.earned, "kind", r.name or r.kind)
end
a.cat = nil
local keep
local old = a.recv
a.recv = function(self, n, ...) old(self, n, ...) if n == "PhotoPaid" then keep = self.paid end end
a:wash(12) a.paid = keep rep("plain")
a:up("RequestCat") task.wait(3)
say("line", line(), a:carry(), a:attr("CarryCatKind"))
a:take(1) a:place()
local id = a.cat.id
say("in tub", a.cat.kind, id)

-- slow, then gives up when the counter is short of a customer
local n0 = os.clock()
while os.clock() - n0 < 240 do
  task.wait(1)
  if os.clock() - n0 > 45 and a.lastQ and #a.lastQ < (a:attr("BenchSize") or 6) then break end
end
say("tub for", os.clock() - n0, "line", line(), "bench", a:attr("BenchSize"))
a:up("RequestGiveUp", id) task.wait(3)
say("after give up", a:carry(), "line", line())
if a:carry() == "door" then
  local ok = a:take(2)
  say("took place 2", ok, a:carry(), a:attr("CarryKind"))
  a:place()
  say("in tub", a.cat and a.cat.kind, a.cat and a.cat.id)
  a:wash(12) a.paid = keep rep("after give up, other cat")
end
