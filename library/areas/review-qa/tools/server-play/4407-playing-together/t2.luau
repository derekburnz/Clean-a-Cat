boot()
task.wait(3)
local D = all.DataService
local base = {}
for i = 1, 6 do base[i] = sig(plotOf(i)) end
local wsBase = sig(WS)
D.stored[201] = rich()
local a = join("Rich", 201, { first = true })
task.wait(4)
say("save", a:save() and a:save().coins, "slot", a:slot(), "workers", (function() local n = {} for k, v in a:save().workers do table.insert(n, k .. tostring(v.level)) end return table.concat(n, ",") end)())
-- wear a look
local PW = S("PassWearRules")
for id, item in PW.ITEMS do end
for _, id in S("PatternLookRules").IDS do a:up("RequestPatternLook", id) task.wait(1) break end
for i = 1, mode.w or 3 do a:wash(8) end
task.wait(20)
show("while there", sigdiff(base[1], sig(plotOf(1))), 6)
a:leave(mode.after)
task.wait(8)
show("plot 1 after leave", sigdiff(base[1], sig(plotOf(1))), 40)
local ws = sig(WS)
local d = {}
for _, l in sigdiff(wsBase, ws) do if not string.find(l, "TownGift") and not string.find(l, "/SpaPlots/Plot") then table.insert(d, l) end end
show("workspace after leave", d, 40)
local b = join("Next", 202)
b:open()
local c = join("Fresh", 203)
c:open()
task.wait(6)
say("slots", b:slot(), c:slot())
-- compare fresh players in slot 1 and 2 relative to pivots
