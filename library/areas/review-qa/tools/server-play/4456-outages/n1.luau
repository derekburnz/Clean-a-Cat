-- the real client joining while saves are down: what is on the screen, and does it all come alive after
_G.WITHCLIENT = true
UIShim.headless = false
math.randomseed(1)
boot() task.wait(2)
local r = rich({ coins = 1000 }) if not mode.new then net.put(101, r) end
net.isDown = true
bootClient({ CustomerWalkController = true, OutdoorWalkController = true, AudioController = true, AdventBoardController = true, StreetDressController = true })
local a = join("Ann", 101, { first = true })
local gui = a.p:FindFirstChildOfClass("PlayerGui")
local function vis(o) while o and o ~= gui do if o:IsA("GuiObject") and not o.Visible then return false end if o:IsA("ScreenGui") and not o.Enabled then return false end o = o.Parent end return true end
local function words() local t = {} for _, d in gui:GetDescendants() do if (d:IsA("TextLabel") or d:IsA("TextButton")) and #d.Text > 0 and d.TextTransparency < 1 and vis(d) then table.insert(t, d.Text) end end return table.concat(t, " | ") end
for _, at in { 5, 20, 32, 40, 60 } do while os.clock() - T0 < at + 3 do task.wait(0.5) end say("screen", words():sub(1, 700)) say("guis", (function() local n = {} for _, c in gui:GetChildren() do if c:IsA("ScreenGui") and c.Enabled then table.insert(n, c.Name) end end return #n .. " loading=" .. tostring(gui:FindFirstChild("LoadingScreenBack", true) ~= nil) end)()) end
net.isDown = false
task.wait(30)
say("after", a:save() ~= nil, words():sub(1, 900))
