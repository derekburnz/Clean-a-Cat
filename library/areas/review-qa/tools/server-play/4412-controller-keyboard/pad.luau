-- padcrawl: appended to ui-shim. Real enough gamepad: ContextActionService bindings, SelectedObject, stick moves
do
	local binds, seq = {}, 0
	local function bindAt(name, fn, priority, keys)
		seq += 1
		binds[name] = { fn = fn, p = priority, n = seq, keys = keys, name = name }
	end
	CLASS_METHODS.BindAction.fn = function(_, name, fn, _touch, ...) bindAt(name, fn, 2000, { ... }) end
	CLASS_METHODS.BindActionAtPriority.fn = function(_, name, fn, _touch, p, ...) bindAt(name, fn, p, { ... }) end
	CLASS_METHODS.UnbindAction.fn = function(_, name) binds[name] = nil end
	local GS, UIS = World.service("GuiService"), World.service("UserInputService")
	state[UIS].props.PreferredInput = state[UIS].props.PreferredInput
	local function pathOf(o)
		local names = {}
		while o ~= nil and o ~= playerGui do table.insert(names, 1, state[o].Name) o = state[o].Parent end
		return table.concat(names, "/")
	end
	UIShim.pathOf = pathOf
	local function attached(o)
		while o ~= nil do if o == playerGui then return true end o = state[o].Parent end
		return false
	end
	local function showing(o)
		if not attached(o) then return false end
		local at = o
		while at ~= playerGui do
			local c = classOf(at)
			if isA(c, "GuiObject") and rawProp(at, "Visible") == false then return false end
			if c == "ScreenGui" and rawProp(at, "Enabled") == false then return false end
			if c == "CanvasGroup" and (rawProp(at, "GroupTransparency") or 0) > 0.98 then return false end
			at = state[at].Parent
		end
		return cache[o] ~= nil
	end
	UIShim.showing = showing
	local function group(o)
		local at = state[o].Parent
		while at ~= nil and at ~= playerGui do
			if state[at].props.SelectionGroup == true then return at end
			at = state[at].Parent
		end
		return nil
	end
	local function under(o, top)
		while o ~= nil do if o == top then return true end o = state[o].Parent end
		return false
	end
	local function all()
		local out = {}
		local function walk(n)
			for _, c in childrenOf(n) do
				local k = classOf(c)
				if k == "BillboardGui" or k == "SurfaceGui" then continue end
				if isA(k, "GuiObject") then
					if rawProp(c, "Visible") == false then continue end
					if (isA(k, "GuiButton") or k == "TextBox") and cache[c] ~= nil and showing(c) then table.insert(out, c) end
				elseif k == "ScreenGui" and rawProp(c, "Enabled") == false then continue end
				walk(c)
			end
		end
		walk(playerGui)
		return out
	end
	local function usable(o)
		return rawProp(o, "Active") ~= false and rawProp(o, "Interactable") ~= false
	end
	local function name(o)
		if o == nil then return "none" end
		local words = {}
		local function w(n)
			if #words >= 3 then return end
			if isTextObject(n) and state[n].Name ~= "TextInkPlug" and state[n].Name ~= "TextInkFace" then
				local t = plainText(n)
				if t ~= "" and rawProp(n, "Visible") ~= false then table.insert(words, t) end
			end
			for _, k in childrenOf(n) do if isA(classOf(k), "GuiObject") then w(k) end end
		end
		w(o)
		return pathOf(o) .. " [" .. string.gsub(string.sub(table.concat(words, " | "), 1, 60), "\n", " ") .. "]"
	end
	UIShim.nameOf = name
	-- what is drawn over the middle of o and takes presses
	local function coverOf(o)
		local b = cache[o]
		if b == nil then return nil end
		local cx, cy = b.x + b.w / 2, b.y + b.h / 2
		local order, seenO, found = {}, false, nil
		local guis = {}
		for i, g in childrenOf(playerGui) do
			if classOf(g) == "ScreenGui" and rawProp(g, "Enabled") ~= false then table.insert(guis, { g, rawProp(g, "DisplayOrder") or 0, i }) end
		end
		table.sort(guis, function(a, c) if a[2] ~= c[2] then return a[2] < c[2] end return a[3] < c[3] end)
		local function walk(n)
			local kids = guiChildren(n)
			local at = {}
			for i, k in kids do at[k] = i end
			table.sort(kids, function(a, c)
				local za, zc = rawProp(a, "ZIndex") or 1, rawProp(c, "ZIndex") or 1
				if za ~= zc then return za < zc end
				return at[a] < at[c]
			end)
			for _, k in kids do
				if rawProp(k, "Visible") == false then continue end
				if k == o then seenO = true; walk(k) continue end
				local kb = cache[k]
				if seenO and kb and not under(k, o) and not under(o, k) then
					local cl = isA(classOf(k), "GuiButton") or rawProp(k, "Active") == true
					local inside = cx >= kb.x and cx <= kb.x + kb.w and cy >= kb.y and cy <= kb.y + kb.h
					if inside and kb.clip then inside = cx >= kb.clip[1] and cx <= kb.clip[3] and cy >= kb.clip[2] and cy <= kb.clip[4] end
					if cl and inside and kb.w * kb.h > 4 then found = k end
				end
				walk(k)
			end
		end
		for _, g in guis do walk(g[1]) end
		return found
	end
	UIShim.coverOf = coverOf
	local DIRS = { Up = { 0, -1 }, Down = { 0, 1 }, Left = { -1, 0 }, Right = { 1, 0 } }
	local function step(o, dir, list)
		local own = state[o].props["NextSelection" .. dir]
		if own ~= nil then return if showing(own) and rawProp(own, "Selectable") ~= false then own else (if own == o then o else nil) end
		local g = group(o)
		local b = cache[o]
		local d = DIRS[dir]
		local cx, cy = b.x + b.w / 2, b.y + b.h / 2
		local best, bestS = nil, math.huge
		for _, c in list do
			if c == o or not showing(c) or rawProp(c, "Selectable") == false or not usable(c) then continue end
			if g ~= nil and not under(c, g) then continue end
			local k = cache[c]
			local kx, ky = k.x + k.w / 2, k.y + k.h / 2
			local along = (kx - cx) * d[1] + (ky - cy) * d[2]
			if along <= 1 then continue end
			-- gap across: 0 when the two boxes share a row (or column)
			local across, gapAlong
			if d[1] ~= 0 then
				across = math.max(0, math.max(k.y, b.y) - math.min(k.y + k.h, b.y + b.h))
				gapAlong = math.max(0, if d[1] > 0 then k.x - (b.x + b.w) else b.x - (k.x + k.w))
			else
				across = math.max(0, math.max(k.x, b.x) - math.min(k.x + k.w, b.x + b.w))
				gapAlong = math.max(0, if d[2] > 0 then k.y - (b.y + b.h) else b.y - (k.y + k.h))
			end
			local s = gapAlong + across * 2 + (if d[1] ~= 0 then math.abs(ky - cy) else math.abs(kx - cx)) * 0.1
			if s < bestS then best, bestS = c, s end
		end
		return best
	end
	-- Roblox scrolls a selected button into view
	local function reveal(o)
		local at = state[o].Parent
		while at ~= nil and at ~= playerGui do
			if classOf(at) == "ScrollingFrame" and rawProp(at, "ScrollingEnabled") ~= false then
				local b, s = cache[o], cache[at]
				local cp = rawProp(at, "CanvasPosition")
				local k = s.k or 1
				local dx, dy = 0, 0
				if b.y < s.y then dy = b.y - s.y elseif b.y + b.h > s.y + s.h then dy = b.y + b.h - s.y - s.h end
				if b.x < s.x then dx = b.x - s.x elseif b.x + b.w > s.x + s.w then dx = b.x + b.w - s.x - s.w end
				if math.abs(dx) + math.abs(dy) > 0.5 then
					local dirn = enumName(rawProp(at, "ScrollingDirection"))
					if dirn == "X" then dy = 0 elseif dirn == "Y" then dx = 0 end
					at.CanvasPosition = Vector2.new(math.max(0, cp.X + dx), math.max(0, cp.Y + dy))
				end
			end
			at = state[at].Parent
		end
	end
	function UIShim.padOn()
		UIS.PreferredInput = Enum.PreferredInput.Gamepad
		UIS.GamepadEnabled = true
		GS.SelectedObject = nil
		UIShim.setLastInput(Enum.UserInputType.Gamepad1)
	end
	function UIShim.padSelect(o) GS.SelectedObject = o reveal(o) UIShim.advance(0.05) end
	function UIShim.padMove(dir)
		local o = GS.SelectedObject
		if o == nil then return nil end
		local n = step(o, dir, all())
		if n then UIShim.padSelect(n) end
		return n
	end
	function UIShim.press(key)
		local input = { KeyCode = Enum.KeyCode[key], UserInputType = if string.sub(key, 1, 6) == "Button" or string.sub(key, 1, 4) == "DPad" then Enum.UserInputType.Gamepad1 else Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin, Position = V.Vector3.new(0, 0, 0), Delta = V.Vector3.new(0, 0, 0) }
		local list = {}
		for _, b in binds do
			for _, k in b.keys do if k == input.KeyCode then table.insert(list, b) break end end
		end
		table.sort(list, function(a, b) if a.p ~= b.p then return a.p > b.p end return a.n > b.n end)
		local sunk, by = false, {}
		for _, b in list do
			local r = b.fn(b.name, Enum.UserInputState.Begin, input)
			table.insert(by, b.name)
			if r ~= Enum.ContextActionResult.Pass then sunk = true break end
		end
		local sel = GS.SelectedObject
		if not sunk and key == "ButtonA" and sel ~= nil and showing(sel) and usable(sel) then
			fire(eventOf(sel, "Activated"), input, 1)
			sunk = true
			table.insert(by, "Activated")
		end
		fire(eventOf(UIS, "InputBegan"), input, sunk)
		UIShim.advance(0.1)
		input.UserInputState = Enum.UserInputState.End
		fire(eventOf(UIS, "InputEnded"), input, sunk)
		return table.concat(by, ",")
	end
	function UIShim.selected() return GS.SelectedObject end
	function UIShim.crawl(limit)
		local out = {}
		local function say(k, v) table.insert(out, k .. "\t" .. v) end
		local start = GS.SelectedObject
		if start ~= nil and not showing(start) then say("DEAD", name(start)) start = nil end
		if start == nil then
			say("START", "none")
		else
			say("START", name(start))
			local c = coverOf(start)
			if c then say("COVERED", name(start) .. " BY " .. name(c)) end
		end
		local reached = {}
		if start ~= nil then
			local queue = { start }
			reached[start] = true
			local i = 0
			while i < #queue and i < (limit or 400) do
				i += 1
				local o = queue[i]
				if not showing(o) then continue end
				UIShim.padSelect(o)
				if GS.SelectedObject ~= o then say("MOVED", name(o) .. " -> " .. name(GS.SelectedObject)) end
				if not showing(o) then continue end
				local list = all()
				for dir in DIRS do
					local n = step(o, dir, list)
					if n ~= nil and not reached[n] then reached[n] = true table.insert(queue, n) end
				end
			end
			if start ~= nil and showing(start) then UIShim.padSelect(start) end
		end
		local g = if start then group(start) else nil
		say("GROUP", if g then pathOf(g) else "none")
		local paths = {}
		for r in reached do if state[r] and not state[r].destroyed then paths[pathOf(r)] = true end end
		local n = 0
		for _, o in all() do
			if reached[o] or paths[pathOf(o)] then n += 1 continue end
			local b = cache[o]
			if not usable(o) then continue end
			if b.x > profile.width or b.y > profile.height or b.x + b.w < 0 or b.y + b.h < 0 then continue end
			local c = coverOf(o)
			if c ~= nil then continue end
			say(if g ~= nil and not under(o, g) then "OUT" else "UNREACHED", name(o) .. " sel=" .. tostring(rawProp(o, "Selectable")) .. string.format(" %d,%d %dx%d", b.x, b.y, b.w, b.h))
		end
		say("REACHED", tostring(n))
		return table.concat(out, "\n")
	end
	function UIShim.shownTops()
		local tops = {}
		for _, gui in childrenOf(playerGui) do
			if classOf(gui) == "ScreenGui" and rawProp(gui, "Enabled") ~= false then
				for _, c in guiChildren(gui) do
					if state[c].Name == "Root" then
						for _, d in guiChildren(c) do if rawProp(d, "Visible") ~= false and cache[d] then table.insert(tops, state[gui].Name .. "/" .. state[d].Name) end end
					elseif rawProp(c, "Visible") ~= false then table.insert(tops, state[gui].Name .. "/" .. state[c].Name) end
				end
			end
		end
		table.sort(tops)
		return tops
	end
	function UIShim.backs()
		local out = {}
		local before = UIShim.shownTops()
		for i = 1, 4 do
			local sel = GS.SelectedObject
			local by = UIShim.press("ButtonB")
			UIShim.advance(0.6)
			local now = UIShim.shownTops()
			local had, gone, new = {}, {}, {}
			for _, t in now do had[t] = true end
			for _, t in before do if not had[t] then table.insert(gone, t) else had[t] = nil end end
			for t in had do table.insert(new, t) end
			local after = GS.SelectedObject
			table.insert(out, "B" .. i .. "\tby=" .. by .. " gone=" .. table.concat(gone, ",") .. " new=" .. table.concat(new, ",") .. " sel=" .. (if after ~= nil and not showing(after) then "DEAD " else "") .. (if after then pathOf(after) else "none"))
			before = now
			if by == "" then break end
		end
		return table.concat(out, "\n")
	end
end

return UIShim
