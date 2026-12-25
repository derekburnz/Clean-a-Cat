-- the whole start, played by real client taps. sc, fo, ri, br: seconds of rubbing a step takes a child
local STEP = { scrub = mode.sc or 5, dirty = mode.sc or 5, clean = mode.br or 3 }
local THINK = 0.3
local ls = player.PlayerGui:FindFirstChild("LoadingScreenFront") if ls then ls:Destroy() end
for _, g in player.PlayerGui:GetChildren() do if string.find(g.Name, "Loading") then g:Destroy() end end
T0 = os.clock()
Data.e2eLoad(player, nil)
local watch = {}
task.spawn(function() while true do task.wait(0.3)
	local now = shownWords()
	for w, p in now do if not string.find(p, "TownBoard") and not string.find(p, "TownSupp") and not string.find(p, "FreePetSignBoard") and not watch[w] then say("  +", w, "|", (string.gsub(string.gsub(p, "Players.Tester.PlayerGui.", ""), "Root.", ""))) end end
	for w, p in watch do if not now[w] then say("  -", w) end end
	watch = now end end)
for _, a in { "GuideAt", "GuideCount", "GuideReady", "CarryCat", "SudsBox", "Suds", "Coins" } do player:GetAttributeChangedSignal(a):Connect(function() say("  @", a, player:GetAttribute(a)) end) end
Remotes = S("Remotes")
for _, r in { "Notice", "CatReady", "CatStage", "PhotoPaid" } do Remotes.event(r).OnClientEvent:Connect(function(a, b, c, d) say("  <", r, a, b, c, d) end) end
until_(function() return cam.CameraType == Enum.CameraType.Custom end, 9) shot("box") task.wait(THINK)
local p = findPrompt("Open") say("walk to box", p and walkTo(p.Parent.Position, 5)) press(p)
p = until_(function() return findPrompt("Pick up") end, 8) shot("kitten") task.wait(THINK * 0.7) if p then press(p) end
until_(function() return Workspace:FindFirstChild("CleanACat_OpeningTub") end, 8) shot("carry") task.wait(THINK)
local SL = S("SpaLayout")
say("tub at", SL.tubSpot().Position, "me", root.Position)
-- in by the front door, then the tub
local door = SL.spot("SpotDoorWay").Position say("door", door)
local w1 = walkTo(door) local w2 = walkTo(SL.tubSpot().Position, 4) say("walked", w1, w2)

local function washing() return cam.CameraType == Enum.CameraType.Scriptable and (player:GetAttribute("CarryCat") == nil or player:GetAttribute("CarryCat") == "door") end
local lastShot, lastKey = -9, ""
local function look(tag) if os.clock() - lastShot > 3 or tag ~= lastKey then lastShot = os.clock() lastKey = tag shot(tag) end end

until_(function() return player:GetAttribute("CarryCat") == nil and cam.CameraType == Enum.CameraType.Scriptable end, 9) task.wait(3.5)
for _ = 1, 5 do WS:SetAttribute("CleanACat_TestStep", os.clock()) task.wait(1.5) if button("Open the spa") then break end end
tap((until_(function() return button("Open the spa") end, 5)))
local T1 = os.clock() say("OPENED")

local crate = UIShim.require(C .. "Effects.CounterCrate")
for i = 1, 26 do
	task.wait(0.5)
	local cat = nil for _, d in WS:GetDescendants() do if d:IsA("Model") and d:GetAttribute("CounterReadyAt") then cat = d end end
	local tp = ctl.CarryController.takePoint()
	local sp = tp and cam:WorldToViewportPoint(tp)
	local ar = player.PlayerGui:FindFirstChild("Arrow", true)
	local hold for _, d in player.PlayerGui:GetDescendants() do if d.Name == "Arrow" and string.find(d:GetFullName(), "OpenArrow") then hold = d end end
	local fg = cat and cat.Parent local wt = fg and fg:GetAttribute("WalkTo") local off = wt and (Vector3.new(wt.X,0,wt.Z) - Vector3.new(fg:GetPivot().X,0,fg:GetPivot().Z)).Magnitude or -1
	if i == 1 or i == 4 or i == 8 or i == 12 or i == 18 then shot("gap" .. i) end
	say(string.format("+%.1f off %.2f y %.2f/%.2f", os.clock() - T1, off, fg and fg:GetPivot().Y or 0, wt and wt.Y or 0), fg and fg.Name, "file", fg and fg:GetAttribute("WalkFile"), "speed", fg and fg:GetAttribute("WalkSpeed"), cat and string.format("ready %.1f", cat:GetAttribute("CounterReadyAt") - WS:GetServerTimeNow()), "out", cat and cat:GetAttribute(crate.OUT_ATTRIBUTE), "take", tp, sp and string.format("%.0f,%.0f", sp.X, sp.Y), "arrow", hold and hold.Visible, "win", UI.anyWindowOpen())
end
