-- switches read late: same rich save, (a) switches known, (b) every switch off until `late` seconds after the join. Prints what differs.
math.randomseed(1)
local late = mode.late or 0
local flagNames = {}
for k, v in RS:GetAttributes() do if string.sub(k, 1, 9) == "LiveFlag_" and v == true then table.insert(flagNames, k) end end
say("flags", #flagNames)
local function setAll(on) for _, k in flagNames do RS:SetAttribute(k, if on then true else nil) end RS:SetAttribute(LiveFlags.READ_ATTRIBUTE, on) end
if late > 0 then setAll(false) end
boot()
if late == 0 then task.wait(3) end
local r = rich({ coins = 1000, save = { visits = 9 } })
r.bench = nil
for k in r.crates do r.crates[k] = 3 end
r.lastSeen = os.time() - 7200 r.visits = 9
for _, k in S("Passes").KEYS do r.passes[k] = true end
net.put(101, r)
local a = join("Ann", 101)
if late > 0 then task.wait(late) setAll(true) end
task.wait(40)
local sv = a:save()
local function flat(v, p, out) if type(v) == "table" then local any = false for k, x in v do any = true flat(x, p .. "." .. tostring(k), out) end if not any then out[p] = "{}" end else out[p] = tostring(v) end return out end
local f = flat(sv, "save", {})
for k, v in a.p:GetAttributes() do f["attr." .. k] = tostring(v) end
for n, c in a.seen do f["sent." .. n] = tostring(c) end
local keys = {} for k in f do table.insert(keys, k) end table.sort(keys)
for _, k in keys do print("KV", k .. " = " .. f[k]) end
for i, n in a.notices do print("NOTICE", n) end
