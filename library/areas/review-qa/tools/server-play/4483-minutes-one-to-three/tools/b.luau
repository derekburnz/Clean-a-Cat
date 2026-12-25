-- the whole start, played by real client taps. sc, fo, ri, br: seconds of rubbing a step takes a child
local STEP = { scrub = mode.sc or 5, dirty = mode.sc or 5, clean = mode.br or 3 }
local THINK = mode.think or 1.5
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
local nextStep = os.clock() + 4
local tried = {}
while os.clock() - T0 < (mode.till or 230) do
	task.wait(0.5)
	do local hold, fing = false, false eachShown(function(g) if g.Name == 'Arrow' then hold = true end if g.Name == 'Say' then fing = g.Text end end) local tp = ctl.CarryController.takePoint() local k = tostring(hold) .. ' say ' .. tostring(fing) .. ' take ' .. tostring(tp) if k ~= _G.gk then _G.gk = k say('GUIDE arrow', k) end end
	local list = {} eachShown(function(b) if b:IsA("GuiButton") then local w = words(b) table.insert(list, b.Name .. "=" .. string.gsub(w, "%s+", " ")) end end)
	table.sort(list) local key = table.concat(list, "; ") if key ~= _G.lastButtons then _G.lastButtons = key say("  B", string.sub(key, 1, 700)) end
	local pl = {} for _, p in prompts() do if (p.Parent and p.Parent:IsA("BasePart") or p.Parent and p.Parent:IsA("Attachment")) then local at = if p.Parent:IsA("Attachment") then p.Parent.WorldPosition else p.Parent.Position table.insert(pl, string.format("%s@%.0f", p.ActionText, (at - root.Position).Magnitude)) end end
	table.sort(pl) key = string.sub(table.concat(pl, "; "), 1, 500) if #pl ~= _G.np then _G.np = #pl say("  P", key) end
	local go = button("Open the spa") or button("Next cat") or button("Claim!") or button("^Claim$") or button("Collect")
	if go then
		local id = go:GetFullName()
		look("btn") task.wait(THINK) say("TAP", go.Name, words(go)) tap(go) if go.Name == "GoalButton" then task.wait(1) if player:GetAttribute("GuideReady") then say("  claim by the remote") UIShim.fire(UIShim.eventOf(Remotes.event("RequestGuideClaim"), "OnServerEvent"), player) for i = 1, 5 do task.wait(1.2) shot("claimed" .. i) end end end tried[id] = (tried[id] or 0) + 1 task.wait(1)
	elseif washing() then
		if os.clock() > nextStep then
			local st = "" for _, k in { "Scrub", "Foam", "Lather", "Rinse", "Brush", "Clip", "Bow", "Photo", "Dry" } do st = st end
			nextStep = os.clock() + (mode.step or 6)
			look("wash")
			WS:SetAttribute("CleanACat_TestStep", os.clock()) say("STEP") 
			local b = button("Photo") or button("Shutter") if b then say("TAP photo", b.Name) tap(b) end
		end
	elseif player:GetAttribute("CarryCat") and player:GetAttribute("CarryCat") ~= "door" then
		look("carry") say("to tub", walkTo(SL.tubSpot().Position, 4)) nextStep = os.clock() + 8
	else
		local p = findPrompt("Pick up") or findPrompt("Take")
		if p then
			local at = if p.Parent:IsA("Attachment") then p.Parent.WorldPosition else p.Parent.Position
			if ctl.CarryController.takePoint() == nil then look("wait") continue end look("cat") task.wait(mode.find or 3) say("to cat", walkTo(at, 5)) press(p) task.wait(0.5)
		else look("idle") end
	end
end
