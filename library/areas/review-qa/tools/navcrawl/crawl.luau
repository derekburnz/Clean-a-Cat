local h, UIShim = ...
local UI = h.UI
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local W, H = workspace.CurrentCamera.ViewportSize.X, workspace.CurrentCamera.ViewportSize.Y
do
	local starter: any = game:GetService("StarterGui")
	if starter.GetCoreGuiEnabled == nil then
		starter.GetCoreGuiEnabled = function() return true end
		starter.SetCoreGuiEnabled = function() end
	end
end
-- a mid-game player with everything offered
h.allButtons(true)
h.UI.setCoins(3783)
player:SetAttribute("TutorialDone", true)
pcall(function() h.UI.setInvite(true) end)
UIShim.advance(1)

local lines = {}
local function out(s) table.insert(lines, s) end

local function shown(obj)
	local node = obj
	while node and node ~= gui do
		if node:IsA("GuiObject") and not node.Visible then return false end
		if node:IsA("LayerCollector") and node.Enabled == false then return false end
		node = node.Parent
	end
	return node == gui
end
local names = UI.windowNames()
local frames = {}
for _, n in names do frames[n] = UI.windowFrame(n) end
local function windowOf(obj)
	local node = obj
	while node do
		for n, f in frames do if f == node then return n end end
		node = node.Parent
	end
	return nil
end
local function openSet()
	local t = {}
	for _, n in names do if frames[n] and frames[n].Visible then table.insert(t, n) end end
	return table.concat(t, "+")
end
local function label(b)
	local t = ""
	if b:IsA("TextButton") and b.Text ~= "" then t = b.Text end
	if t == "" then
		for _, d in b:GetDescendants() do
			if d:IsA("TextLabel") and d.Text ~= "" and d.Visible then t = d.Text break end
		end
	end
	return (b.Name .. (if t ~= "" then " '" .. string.sub(string.gsub(t, "\n", " "), 1, 30) .. "'" else ""))
end
local function rect(b)
	local p, s = b.AbsolutePosition, b.AbsoluteSize
	return string.format("%d,%d %dx%d", p.X, p.Y, s.X, s.Y), p, s
end
local function buttonsIn(root, onlyOutsideWindows)
	local list = {}
	for _, d in root:GetDescendants() do
		if d:IsA("GuiButton") and shown(d) then
			local w = windowOf(d)
			if onlyOutsideWindows and w == nil then table.insert(list, d)
			elseif not onlyOutsideWindows then table.insert(list, d) end
		end
	end
	return list
end
local function hasHandlers(sig)
	if type(sig) ~= "table" or sig.handlers == nil then return false end
	for _, c in sig.handlers do if c.Connected then return true end end
	return false
end
local function press(b)
	if hasHandlers(b.Activated) then UIShim.fire(b.Activated)
	elseif hasHandlers(b.MouseButton1Click) then UIShim.fire(b.MouseButton1Click)
	elseif hasHandlers(b.MouseButton1Down) then UIShim.fire(b.MouseButton1Down)
	else return false end
	UIShim.advance(0.8)
	return true
end
local function path(b)
	local p = {}
	local node = b
	while node and node ~= gui do table.insert(p, 1, node.Name) node = node.Parent end
	return table.concat(p, "/")
end

out(string.format("SCREEN %dx%d windows=%d", W, H, #names))
-- 1. HUD buttons (outside windows) and what each opens
UI.closeAll() UIShim.advance(0.6)
local hudButtons = buttonsIn(gui, true)
out("== HUD buttons: " .. #hudButtons)
local entries = {}
for i, b in hudButtons do
	UI.closeAll() UIShim.advance(0.6)
	-- re-find by path since rebuilds can happen
	local r = rect(b)
	local ok = press(b)
	local opened = openSet()
	out(string.format("HUD %s [%s] -> %s", path(b) .. " " .. label(b), r, if ok then (opened ~= "" and opened or "(no window)") else "(no handler)"))
	for n in string.gmatch(opened, "[^+]+") do
		entries[n] = entries[n] or {}
		table.insert(entries[n], "HUD:" .. label(b))
	end
end
-- 2. Each window: close button, buttons inside and where they go
out("== Windows")
for _, n in names do
	UI.closeAll() UIShim.advance(0.6)
	local okOpen = pcall(UI.open, n)
	UIShim.advance(1)
	local f = frames[n]
	if not okOpen or not f.Visible then
		out("WIN " .. n .. ": did not open")
		continue
	end
	local r = rect(f)
	local btns = buttonsIn(f, false)
	local closes = {}
	for _, b in btns do
		local t = if b:IsA("TextButton") then b.Text else ""
		if string.find(string.lower(b.Name), "close") or t == "X" or t == "×" or string.find(string.lower(b.Name), "back") then
			table.insert(closes, b)
		end
	end
	out(string.format("WIN %s [%s] buttons=%d closes=%d", n, r, #btns, #closes))
	for _, c in closes do
		local cr, p, s = rect(c)
		local off = p.X < 0 or p.Y < 0 or p.X + s.X > W or p.Y + s.Y > H
		local top = p.Y < 58 - 22
		out(string.format("   close %s [%s]%s%s size<44:%s", label(c), cr, off and " OFFSCREEN" or "", top and " UNDER-TOPBAR" or "", tostring(math.min(s.X, s.Y) < 44)))
	end
	-- each button: does it navigate?
	local seen = {}
	for i = 1, #btns do
		UI.closeAll() UIShim.advance(0.4)
		pcall(UI.open, n) UIShim.advance(0.8)
		local cur = buttonsIn(f, false)
		local b = cur[i]
		if b == nil then break end
		local key = path(b)
		if seen[key] then continue end
		seen[key] = true
		local before = openSet()
		local ok = press(b)
		local after = openSet()
		if after ~= before then
			out(string.format("   btn %s -> %s", label(b), after ~= "" and after or "(closed)"))
			for m in string.gmatch(after, "[^+]+") do
				if m ~= n then
					entries[m] = entries[m] or {}
					table.insert(entries[m], n .. ":" .. label(b))
				end
			end
		end
	end
end
out("== Entry points per window")
for _, n in names do
	local e = entries[n]
	out(string.format("ENTRY %s (%d): %s", n, e and #e or 0, e and table.concat(e, " ; ") or "NONE"))
end
return table.concat(lines, "\n")
