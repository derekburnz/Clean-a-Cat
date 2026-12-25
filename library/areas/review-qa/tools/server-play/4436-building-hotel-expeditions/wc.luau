_G.WITHCLIENT = true
UIShim.headless = true
boot()
local BR = S("BuildRules")
local s = rich({ coins = 100000 }) s.workers = {} s.stations = { SecondTub = true, SpaTier2 = false } s.stations.SpaTier2 = nil s.expansionUnlocked = false
all.DataService.stored[101] = s
local want = { BuildWindowController = true, UIController = true, WalletController = true }
local skip = {} for _, m in game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers:GetChildren() do if not want[m.Name] then skip[m.Name] = true end end
bootClient(skip)
local a = join("Ann", 101, { first = true })
a:open() task.wait(3)
local UI = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI")
local gui = a.p:FindFirstChildOfClass("PlayerGui")
local function vis(o) while o and o ~= gui do if o:IsA("GuiObject") and not o.Visible then return false end if o:IsA("ScreenGui") and not o.Enabled then return false end o = o.Parent end return true end
local function row(id) for _, d in gui:GetDescendants() do if d.Name == "build_" .. id then return d end end end
local function words(o) local t = {} if o then for _, d in o:GetDescendants() do if (d:IsA("TextLabel") or d:IsA("TextButton")) and vis(d) and #d.Text > 0 then table.insert(t, d.Text) end end end return table.concat(t, " ~ ") end
local function buttons(o) local t = {} for _, d in o:GetDescendants() do if d:IsA("GuiButton") and vis(d) then table.insert(t, d) end end return t end
local function pills() return {} end
UI.open("Build") task.wait(1.5)
local c = a:save().coins
local function tapAll(o) if o then for _, b in buttons(o) do UIShim.fire(UIShim.eventOf(b, "Activated")) end end end
say("INFO Counter1:", words(row("Counter1")), "| Cat Hotel:", words(row("CatHotel")), "| rooms:", words(row("HotelRoom3")))
tapAll(row("Counter1")) task.wait(0.1) tapAll(row("Counter1")) task.wait(1.2)
say("INFO tapped twice: spent", c - a:save().coins, "runs", a:save().builds.station and a:save().builds.station.item)
tapAll(row("WaitSeats1")) task.wait(1) say("INFO second build with one builder: spent", c - a:save().coins)
UI.open("Build") task.wait(11)
say("INFO ready in the save", (a:save().readyBuilds or {}).Counter1 ~= nil, "window still open", UI.isOpen("Build"))
local function strip() for _, d in gui:GetDescendants() do if d.Name == "Pinned" and vis(d) then return d end end end
local function pillTap(what) local n = 0 for _, d in (strip() or gui):GetDescendants() do if d:IsA("GuiButton") and vis(d) and string.find(words(d), what, 1, true) then n += 1 UIShim.fire(UIShim.eventOf(d, "Activated")) end end return n end
say("INFO strip", words(strip()):sub(1, 60), "taps", pillTap("Wood Counter"), pillTap("Wood Counter")) task.wait(2.5)
say("INFO finished from the strip", a:save().stations.Counter1, "spent", c - a:save().coins, "next row", words(row("Counter2")), "strip", strip() and words(strip()):sub(1, 80))
all.PassService.owns = function(p, k) return k == "SecondBuilder" end a.p:SetAttribute(S("Passes").ATTRIBUTE_PREFIX .. "SecondBuilder", true) task.wait(0.5)
UI.open("Build") task.wait(0.5)
tapAll(row("PottedPlants")) task.wait(1.3) tapAll(row("WaitSeats1")) task.wait(1.3)
local n = {} for k, b in a:save().builds do table.insert(n, k .. "=" .. b.item) end table.sort(n) say("INFO two run:", table.concat(n, " "), "rows:", words(row("PottedPlants")):sub(1, 40), "|", words(row("WaitSeats1")):sub(1, 40))
task.wait(12) n = {} for k in a:save().readyBuilds or {} do table.insert(n, k) end say("INFO ready", table.concat(n, " "), "rows:", words(row("PottedPlants")):sub(1, 40), "|", words(row("WaitSeats1")):sub(1, 40))
pillTap("Waiting") task.wait(1.2) say("INFO seats", a:save().stations.WaitSeats1, "plants", a:save().stations.PottedPlants) pillTap("Potted") task.wait(2)
say("INFO seats", a:save().stations.WaitSeats1, "plants", a:save().stations.PottedPlants, "level row:", words(row("SpaTier2")))
say("DONE")
