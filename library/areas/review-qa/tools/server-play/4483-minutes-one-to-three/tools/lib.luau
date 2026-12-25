--!nocheck
local UIShim = ...
local RS, WS, Players = game:GetService("ReplicatedStorage"), game:GetService("Workspace"), game:GetService("Players")
local player = UIShim.player
local S = function(n) return UIShim.require("ReplicatedStorage.Shared." .. n) end
local LiveFlags = S("LiveFlags") RS:SetAttribute(LiveFlags.READ_ATTRIBUTE, true)
UIShim.setProjecting(true)
pcall(function() rawset(game:GetService("ContentProvider"), "RequestQueueSize", 0) end) pcall(function() game:GetService("ContentProvider").RequestQueueSize = 0 end)
local mode = {} for w in string.gmatch(ARGS, "%S+") do local k, v = string.match(w, "^(%w+)=(.+)$") if k then mode[k] = tonumber(v) or v else mode[w] = true end end
local T0 = 0
local function say(...) print(string.format("%6.1f", os.clock() - T0), ...) end
local ch = Instance.new("Model") ch.Name = "Tester"
local root = Instance.new("Part") root.Name = "HumanoidRootPart" root.Size = Vector3.new(2, 2, 1) root.Anchored = true root.CFrame = CFrame.new(0, 3, 0) root.Transparency = 1 root.Parent = ch
local hum = Instance.new("Humanoid") hum.HipHeight = 2 hum.MoveDirection = Vector3.zero hum.Health = 100 hum.WalkSpeed = 16 hum.Parent = ch
ch.PrimaryPart = root ch.Parent = WS player.Character = ch
player.AccountAge = 100 player.CameraMaxZoomDistance = 32 player.CameraMinZoomDistance = 0.5
local all, ctl = {}, {}
local function boot(folder, path, into, skip)
	for _, m in folder:GetChildren() do if m:IsA("ModuleScript") and not skip[m.Name] then local ok, r = pcall(UIShim.require, path .. m.Name) if ok then into[m.Name] = r else print("REQ", m.Name, r) end end end
	for n, s in into do if s.Init then local ok, e = pcall(s.Init, into) if not ok then print("INIT", n, e) end end end
	for n, s in into do if s.Start then task.spawn(function() local ok, e = pcall(s.Start) if not ok then print("START", n, e) end end) end end
end
boot(game:GetService("ServerScriptService").Server.Services, "ServerScriptService.Server.Services.", all, { LiveFlagService = true })
local Data = all.DataService
do local sp = string.split rawset(string, "split", function(s, d) if s == "" then return { "" } end return sp(s, d) end) end
task.wait(1)
local C = "StarterPlayer.StarterPlayerScripts.Client."
local skip = {} for k in string.gmatch(mode.skip or "OutdoorWalkController,AudioController,AdventBoardController,StreetDressController", "[^,]+") do skip[k] = true end
-- walking: Humanoid:MoveTo and the thumb
local goal, onGoal = nil, nil
UIShim.moveTo = function(h, at) goal = at end
local stick = nil
local camYaw = nil
local cam = WS.CurrentCamera
local walked = 0
game:GetService("RunService").RenderStepped:Connect(function(dt)
	dt = os.clock() - (_G.lastR or os.clock()) _G.lastR = os.clock()
	local to = goal or stick
	if to then
		local p = root.Position
		local flat = Vector3.new(to.X - p.X, 0, to.Z - p.Z)
		local step = hum.WalkSpeed * dt
		if flat.Magnitude <= math.max(step, 0.3) then
			hum.MoveDirection = Vector3.zero
			if goal then goal = nil UIShim.fire(UIShim.eventOf(hum, "MoveToFinished"), true) else stick = nil end
		else
			local d = flat.Unit hum.MoveDirection = d walked += step
			local np = p + d * step
			root.CFrame = CFrame.lookAt(np, np + d)
		end
	end
	if cam.CameraType == Enum.CameraType.Custom then
		-- the classic camera: 12.5 studs behind, keeps its own turn; the player turns it slowly toward the walk
		local look = cam.CFrame.LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		if to and hum.MoveDirection.Magnitude > 0 and mode.follow then
			local d = hum.MoveDirection local want = math.atan2(-d.X, -d.Z)
			local diff = (want - yaw + math.pi) % (2 * math.pi) - math.pi
			yaw += math.clamp(diff, -dt * 1.5, dt * 1.5)
		end
		local head = root.Position + Vector3.new(0, 1.5, 0)
		cam.CFrame = CFrame.new(head) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(-15), 0, 0) * CFrame.new(0, 0, 12.5)
		cam.Focus = CFrame.new(head)
	end
end)
boot(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers, C .. "Controllers.", ctl, skip)
local UI = UIShim.require(C .. "UI")
local function n(x) return string.format("%.3f", x) end
local function worldJson()
	local out = {}
	local c = cam.CFrame
	local function cf(f) local x, y, z, a, b, cc, d, e, g, h, i, j = f:GetComponents() return "[" .. table.concat({ n(x), n(y), n(z), n(a), n(b), n(cc), n(d), n(e), n(g), n(h), n(i), n(j) }, ",") .. "]" end
	for _, p in WS:GetDescendants() do
		if p:IsA("BasePart") and (p.Transparency or 0) < 0.97 and (p.Position - c.Position).Magnitude < 160 + p.Size.Magnitude and (p.LocalTransparencyModifier or 0) < 0.97 then
			local shape = "box"
			if p.ClassName == "WedgePart" then shape = "wedge" elseif p.Shape then local s = p.Shape.Name shape = if s == "Ball" then "ball" elseif s == "Cylinder" then "cyl" else "box" end
			local size = p.Size
			local m = p:FindFirstChildOfClass("SpecialMesh")
			if m and m.MeshType and m.MeshType.Name == "Sphere" then shape = "ell" if m.Scale then size = Vector3.new(size.X * m.Scale.X, size.Y * m.Scale.Y, size.Z * m.Scale.Z) end end
			local col = p.Color
			table.insert(out, '{"c":' .. cf(p.CFrame) .. ',"s":[' .. n(size.X) .. "," .. n(size.Y) .. "," .. n(size.Z) .. '],"k":[' .. n(col.R) .. "," .. n(col.G) .. "," .. n(col.B) .. '],"a":' .. n(1 - (p.Transparency or 0)) .. ',"h":"' .. shape .. '","n":"' .. p.Name .. '"}')
		end
	end
	local bills = {}
	local function walk(r) for _, b in r:GetDescendants() do if b:IsA("BillboardGui") and b.Enabled ~= false then
		local a = b.Adornee or b.Parent local pos = nil
		if a and a:IsA("Attachment") then pos = a.WorldPosition elseif a and a:IsA("BasePart") then pos = a.Position elseif a and a:IsA("Model") then pos = a:GetPivot().Position end
		if pos then local off = b.StudsOffsetWorldSpace or Vector3.zero local so = b.StudsOffset or Vector3.zero pos += off + Vector3.new(0, so.Y, 0)
			local v, on = cam:WorldToViewportPoint(pos) local words = {} for _, t in b:GetDescendants() do if t:IsA("TextLabel") and t.Visible ~= false and (t.TextTransparency or 0) < 0.9 and t.Text ~= "" and t.Name ~= "TextInkPlug" then table.insert(words, t.Text) end end
			if on and (b.MaxDistance == nil or b.MaxDistance == 0 or b.MaxDistance >= v.Z) then table.insert(bills, string.format('{"x":%.0f,"y":%.0f,"d":%.0f,"n":%q,"t":%q}', v.X, v.Y, v.Z, b.Name, (string.gsub(table.concat(words, "|"), "[%c\"\\]", " ")))) end end end end end
	walk(WS) walk(player.PlayerGui)
	return '{"cam":' .. cf(cam.CFrame) .. ',"fov":' .. n(cam.FieldOfView) .. ',"me":' .. cf(root.CFrame) .. ',"hidden":' .. tostring((root.LocalTransparencyModifier or 0) > 0.9 or cam.CameraType ~= Enum.CameraType.Custom) .. ',"bills":[' .. table.concat(bills, ",") .. '],"parts":[' .. table.concat(out, ",\n") .. "]}"
end
local shots = 0
local lastWords = ""
-- every GuiObject that shows, hidden branches skipped
local function eachShown(f)
	local function go(g) for _, c in g:GetChildren() do
		if c:IsA("ScreenGui") then if c.Enabled ~= false then go(c) end
		elseif c:IsA("GuiObject") then if c.Visible ~= false then f(c) go(c) end
		elseif c:IsA("Folder") then go(c) end end end
	go(player.PlayerGui)
end
local function shownWords()
	local o = {}
	eachShown(function(d) if (d.ClassName == "TextLabel" or d.ClassName == "TextButton") and d.Text ~= "" and d.Name ~= "TextInkPlug" and d.Name ~= "TextInkFace" and (d.TextTransparency or 0) < 0.9 then local a, s = d.AbsolutePosition, d.AbsoluteSize if a.X + s.X > 0 and a.X < 1400 and a.Y + s.Y > -60 and a.Y < 700 then o[d.Text] = d:GetFullName() end end end)
	return o
end
local function shot(name) shots += 1 local id = string.format("%02d-%03d-%s", shots, math.floor((os.clock() - T0) * 1), name) SAVEFILE(id, UIShim.snapshot(), worldJson()) say("SHOT", id) end
local function walkTo(at, short) local p = root.Position local flat = Vector3.new(at.X - p.X, 0, at.Z - p.Z) local d = flat.Magnitude local dist = math.max(0, d - (short or 0)) stick = p + (if d > 0 then flat.Unit else Vector3.zero) * dist local t = os.clock() while stick and os.clock() - t < 12 do task.wait(0.05) end return dist end
local function press(prompt) UIShim.fire(UIShim.eventOf(prompt, "Triggered"), player) UIShim.fire(UIShim.eventOf(game:GetService("ProximityPromptService"), "PromptTriggered"), prompt, player) end
local function prompts() local o = {} for _, d in WS:GetDescendants() do if d:IsA("ProximityPrompt") and d.Enabled ~= false then table.insert(o, d) end end return o end
local function findPrompt(words) for _, p in prompts() do if string.find(tostring(p.ActionText), words) then return p end end end
local function visible(g) local up = g while up and up ~= player.PlayerGui do if up:IsA("GuiObject") and not up.Visible then return false end if up:IsA("ScreenGui") and not up.Enabled then return false end up = up.Parent end return true end
local function words(b) local o = { b:IsA("TextButton") and b.Text or "" } for _, d in b:GetDescendants() do if (d:IsA("TextLabel")) and d.Name ~= "TextInkPlug" and d.Name ~= "TextInkFace" and d.Text ~= "" then table.insert(o, d.Text) end end return table.concat(o, " ") end
local function button(pat) local r eachShown(function(b) if not r and b:IsA("GuiButton") and (string.find(b.Name, pat) or string.find(words(b), pat)) then r = b end end) return r end
local function tap(b) for _, e in { "MouseButton1Down", "InputBegan", "MouseButton1Up", "MouseButton1Click", "Activated" } do UIShim.fire(UIShim.eventOf(b, e), { UserInputType = Enum.UserInputType.Touch, Position = Vector3.new(b.AbsolutePosition.X + 5, b.AbsolutePosition.Y + 5, 0), UserInputState = Enum.UserInputState.Begin, KeyCode = Enum.KeyCode.Unknown }) end end
local function until_(f, secs) local t = os.clock() while os.clock() - t < secs do local r = f() if r then return r, os.clock() - t end task.wait(0.05) end return nil, secs end
