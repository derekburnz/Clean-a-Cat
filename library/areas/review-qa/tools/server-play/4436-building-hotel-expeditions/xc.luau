_G.WITHCLIENT = true
UIShim.headless = true
boot()
local Exp, ER = S("ExpeditionRules"), S("ExpansionRules")
local s = rich({ coins = 100000 })
s.pets, s.nextPetId = {}, 1
local CR = S("CrateRules")
for _, kind in CR.KINDS do for _, o in CR.odds(kind) do table.insert(s.pets, { id = s.nextPetId, kind = o.pet, star = 1 }) s.nextPetId += 1 end end
s.expeditions = { wins = { easy = 3, medium = 3, hard = 3 }, crews = {} }
all.DataService.stored[101] = s
local want = { ExpeditionController = true, UIController = true, WalletController = true }
local skip = {} for _, m in game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers:GetChildren() do if not want[m.Name] then skip[m.Name] = true end end
bootClient(skip)
local a = join("Ann", 101, { first = true })
a:open() task.wait(3)
a:near(SpaLayout.spot(ER.SPOT, a.p).Position) task.wait(1)
local UI = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI")
local gui = a.p:FindFirstChildOfClass("PlayerGui")
local function vis(o) while o and o ~= gui do if o:IsA("GuiObject") and not o.Visible then return false end if o:IsA("ScreenGui") and not o.Enabled then return false end o = o.Parent end return true end
local function win() local n = 0 for _, d in gui:GetDescendants() do if d.Name == "Expeditions" and d:IsA("GuiObject") and vis(d) then return d end end end
local function words() local t, seen = {}, {} local w = win() if w then for _, d in w:GetDescendants() do if (d:IsA("TextLabel") or d:IsA("TextButton")) and vis(d) and #d.Text > 0 and not string.find(d.Name, "TextInk") then table.insert(t, d.Text) end end end return table.concat(t, " ~ ") end
local function find(name, nth) local n = 0 local w = win() for _, d in w:GetDescendants() do if d.Name == name and d:IsA("GuiButton") and vis(d) then n += 1 if n == (nth or 1) then return d end end end end
local function tap(b) if b then UIShim.fire(UIShim.eventOf(b, "Activated")) return true end return false end
local function crews() local t = {} for k, c in Exp.clean(a:save().expeditions).crews do table.insert(t, k .. "=" .. c.key .. ":" .. #c.pets) end table.sort(t) return table.concat(t, " ") end
UI.open("Expeditions") task.wait(1.5)
say("INFO board:", words():sub(1, 500))
local names = {} for _, d in win():GetDescendants() do if d:IsA("GuiButton") and vis(d) then table.insert(names, d.Name) end end say("INFO buttons", table.concat(names, ","))
_G.x = { a = a, UI = UI, win = win, words = words, find = find, tap = tap, crews = crews }
local pick = nil for _, n in { "Go", "Choose", "Send", "Pick" } do if find(n) then pick = n break end end
local function trip(nth)
	if not tap(find(nth)) then say("INFO no card button", nth) return end
	task.wait(0.5) tap(find("Best")) task.wait(0.3)
	local st = find("Start") say("INFO crew page:", words():sub(1, 260), "| can start", st and st:GetAttribute("CanStart")) local sum = 0
	local c0 = crews() tap(st) tap(st) task.wait(1.5) say("INFO sent with a double tap:", c0, "->", crews(), "| board:", words():sub(1, 160))
end
trip("Tripeasy") trip("Triphard")
UIShim.setDate(os.time() + 28801) task.wait(2.5)
for i = 1, 2 do
	local c0, co = crews(), a:save().coins
	local b = find("Collect") say("INFO collect there", b ~= nil) tap(b) tap(b) task.wait(1.6)
	say("INFO collected with a double tap:", c0, "->", crews(), "coins", a:save().coins - co, "| result:", words():sub(1, 260))
	if i == 1 then local g = find("SendAgain") say("INFO again there", g ~= nil) tap(g) tap(g) task.wait(1.6) say("INFO sent again:", crews()) else tap(find("Done")) task.wait(0.5) say("INFO after Done:", words():sub(1, 160)) end
end
UI.closeAll = nil
say("DONE")
