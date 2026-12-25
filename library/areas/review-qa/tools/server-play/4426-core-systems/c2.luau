_G.WITHCLIENT = true
UIShim.headless = true
boot()
local save = rich({ coins = 100000 })
for k in save.crates do save.crates[k] = 20 end
all.DataService.stored[101] = save
local want = { CrateController = true, CrateWindowController = true, CrateShelfController = true, UIController = true, PetsController = true, WorkerController = true }
local skip = {}
for _, m in game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers:GetChildren() do if not want[m.Name] then skip[m.Name] = true end end
bootClient(skip)
local LAG = mode.lag or 0.2
local NS = all.NetService
local fire0 = NS.fire
NS.fire = function(p, n, ...) local t = table.pack(...) if n == "CrateOpened" or n == "Notice" or n == "Pets" then task.delay(LAG, function() fire0(p, n, table.unpack(t, 1, t.n)) end) else fire0(p, n, ...) end end
local a = join("Ann", 101, { first = true })
a:open() task.wait(3)
save = a:save()
if mode.nopets then save.pets = {} all.PetService.show(a.p) end
local UI = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI")
local PetRoll = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PetRoll")
local gui = a.p:FindFirstChildOfClass("PlayerGui")
local plays, titles = 0, {}
local p0 = PetRoll.play
local function rolls() local n = 0 for _, c in gui:GetChildren() do if c.Name == "CleanACat_PetRoll" then n += 1 end end return n end
local function vis(o) while o and o ~= gui do if o:IsA("GuiObject") and not o.Visible then return false end if o:IsA("ScreenGui") and not o.Enabled then return false end o = o.Parent end return true end
local function button(card) for _, d in gui:GetDescendants() do if d.Name == card then local b = d:FindFirstChild("Open", true) if b then return b end end end end
local function tapB(b) UIShim.fire(UIShim.eventOf(b, "Activated")) end
local seenPop = {}
local function pop() -- the text of the pet card or popup that shows
	for _, d in gui:GetDescendants() do if d:IsA("TextLabel") and vis(d) and string.find(d:GetFullName(), "Pop") and #d.Text > 1 then local k = d.Text if not seenPop[k] then seenPop[k] = true say("  pop", k, d:GetFullName():gsub("Players.Ann.PlayerGui.", "")) end end end
end
local function skipTap() for _, c in gui:GetChildren() do if c.Name == "CleanACat_PetRoll" then local s = c:FindFirstChild("Skip", true) if s then tapB(s) return true end end end end
local maxRolls = 0
local function watch(sec, f) local e = os.clock() + sec while os.clock() < e do task.wait(0.1) maxRolls = math.max(maxRolls, rolls()) pop() if f then f() end end end
ctl.CrateShelfController.show() task.wait(1)
local n0 = #save.pets
say("ONE TAP") tapB(button("Card_normal")) watch(12)
say("pets", #save.pets - n0, "most rolls at once", maxRolls, "last", save.pets[#save.pets].kind) UI.closePop() watch(2)
n0 = #save.pets maxRolls = 0 seenPop = {}
say("DOUBLE TAP") tapB(button("Card_normal")) task.wait(mode.gap or 0.15) if not PetRoll.isPlaying() then tapB(button("Card_normal")) say("second tap reached the button") end watch(12)
say("DOUBLE pets", #save.pets - n0, "most rolls at once", maxRolls, save.pets[#save.pets - 1].kind, save.pets[#save.pets].kind) UI.closePop() watch(3) UI.closePop() watch(3)
n0 = #save.pets seenPop = {}
say("QUICK: tap, skip, close, tap")
local taps = 0
for i = 1, 6 do
	seenPop = {}
	local b = #save.pets
	tapB(button("Card_garden")) taps += 1
	local t = os.clock()
	while not PetRoll.isPlaying() and os.clock() - t < 3 do task.wait(0.05) end
	if not PetRoll.isPlaying() then say("QUICK no roll after a tap", i, #save.pets - b) end
	task.wait(0.2) skipTap()
	while PetRoll.isPlaying() and os.clock() - t < 6 do task.wait(0.05) end
	task.wait(0.4) pop() UI.closePop() task.wait(0.1)
	say("  round", i, string.format("%.2f s", os.clock() - t), save.pets[#save.pets].kind)
end
say("DONE quick pets", #save.pets - n0, "taps", taps)
