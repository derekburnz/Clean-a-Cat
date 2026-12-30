--!nocheck
-- CalmTips (issue 5341, switch calmTips; Derek, 2026-12-30: "Stop showing these yellow highlights everywhere during
-- all the minigames" and "Only show the tips on how to play the minigame if they don't make progress after 5
-- seconds"). It fails (a script error, which the gate counts) when, with the switch on:
--   * CalmTipsMarks: anything yellow shows in the world as each wash step's marks are put up on a real cat: the dot on
--     a spot, the claws, the bow on the table, the spot on his head with the bow on the table and in the hand, the
--     photo camera. Each is first put up with the switch off and must be seen, so a mark that never shows proves nothing
--   * CalmTipsFinger: in any step, on a new player's first wash or later, with a finger down or not, the show-how finger
--     comes before 5 seconds with no progress, does not come soon after, or stays once the bar moves; or the "hold to
--     clean" hand shows
--   * CalmFinger (issue 5362, switch calmFinger): the finger is not the white arrow, or the dry step's has another
--     tool beside it than the dryer, or the perfume's than the bottle
local h = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local BowDrag = h.UIShim.require(CLIENT .. "Spa.BowDrag")
local BowGuide = h.UIShim.require(CLIENT .. "Spa.BowGuide")
local BowTable = h.UIShim.require(CLIENT .. "Spa.BowTable")
local ClawGlow = h.UIShim.require(CLIENT .. "Effects.ClawGlow")
local Icons = h.UIShim.require(CLIENT .. "UI.HUD.Icons")
local PhotoTap = h.UIShim.require(CLIENT .. "Spa.PhotoTap")
local PressHint = h.UIShim.require(CLIENT .. "UI.HUD.PressHint")
local SideSpots = h.UIShim.require(CLIENT .. "Spa.SideSpots")
local WashView = h.UIShim.require(CLIENT .. "Spa.WashView")

local CAT = "CleanACat_Cat_Muffin_Dirty_Sit"
local MARK_FLAGS = {
	"bowTable", "bowTableSeen", "bowShow", "bowPoint", "bowGuide", "tapArrow", "washView", "photoTap",
	"clawGlow", "clawPick", "clawParts",
}
local TIP_FLAGS = {
	"everyTip", "washShowHow", "stepHint", "hintOnCat", "showHand", "fingerHint", "pawSmall", "pressHand", "kidWords",
	"photoTap", "photoOneArrow", "popsWait",
}

local function fail(what)
	error("calmTips: " .. what, 0)
end

local function yellow(c)
	return c.R > 0.85 and c.G > 0.7 and c.G < 0.95 and c.B < 0.55
end

-- Is this piece's gui or part drawn: every gui above it on, nothing hidden.
local function drawn(piece)
	local up = piece
	while up and up ~= workspace do
		if (up:IsA("LayerCollector") or up:IsA("Highlight")) and not up.Enabled then
			return false
		elseif up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

-- What is yellow in the world now. The arrow is a picture, so it counts by its box.
local function marks()
	local out = {}
	for _, piece in workspace:GetDescendants() do
		local found = false
		if piece:IsA("Highlight") then
			found = (piece.OutlineTransparency < 1 and yellow(piece.OutlineColor))
				or (piece.FillTransparency < 1 and yellow(piece.FillColor))
		elseif piece:IsA("Frame") then
			found = piece.Name == "IconBox" or (piece.BackgroundTransparency < 1 and yellow(piece.BackgroundColor3))
		elseif piece:IsA("UIStroke") then
			found = piece.Transparency < 1 and yellow(piece.Color)
		elseif piece:IsA("BoxHandleAdornment") then
			found = piece.Transparency < 1 and yellow(piece.Color3)
		elseif piece:IsA("BasePart") and piece.Name == "ClawNext" then
			found = piece.Transparency < 1 -- the yellow next claw (Effects/ClawGlow); it pales at its pulse's peak
		end
		if found and drawn(piece) then
			table.insert(out, piece:GetFullName())
		end
	end
	return out
end

local function block(name, parent)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.new(1, 1, 1)
	part.CanQuery = true
	part.Parent = parent
	return part
end

-- Each step's marks: put(folder, cat) puts them up as the game does, gone(cat) takes them away.
local MARKS = {
	{
		"the dot on a spot",
		function(folder)
			SideSpots.mark(folder, Vector3.new(0, 2, 0))
		end,
		function()
			SideSpots.mark(nil, nil)
		end,
	},
	{
		"the claws",
		function(_, cat)
			for _, claw in cat:GetDescendants() do
				if claw:IsA("BasePart") and string.find(claw:GetFullName(), "Claw") then
					claw.Transparency = 0 -- ScrubController shows them as the step starts
				end
			end
			ClawGlow.show(cat)
		end,
		function()
			ClawGlow.stop()
		end,
	},
	{
		"the bow on the table",
		function(folder)
			local button = block("BowButton", folder)
			local look = Instance.new("Model")
			look.Name = BowDrag.LOOK_NAME
			look.PrimaryPart = block("Bow", look)
			look.Parent = button
			local held = BowTable.hold(button, 1, 1, CFrame.new(), function(part, at)
				part.CFrame = at
				look:PivotTo(at)
			end)
			if not held then
				fail("the bow did not sit on the table")
			end
		end,
		function()
			BowTable.release()
		end,
	},
	{
		"the spot on his head",
		function(_, cat)
			BowGuide.show(cat, "BowSky", 1)
			if BowGuide.spot(cat) == nil then
				fail("no spot for the bow on his head")
			end
		end,
		function(cat)
			BowGuide.hide(cat)
		end,
	},
	{
		"the photo camera",
		function(folder)
			local model = Instance.new("Model")
			block("Body", model)
			model.Parent = folder
			PhotoTap.show(block("Camera", folder), model)
		end,
		function()
			PhotoTap.hide()
		end,
	},
}

local function marksScene()
	h.hud(true)
	for _, flag in MARK_FLAGS do
		h.flag(flag, true)
	end
	local realView, realHeld = WashView.active, BowDrag.active
	local inHand = false
	WashView.active = function()
		return true -- the scene has no wash camera: the player is at the tub
	end
	BowDrag.active = function()
		return inHand
	end
	local folder = Instance.new("Folder")
	folder.Name = "CalmTipsScene"
	folder.Parent = workspace
	local cat = ReplicatedStorage.Assets:FindFirstChild(CAT):Clone()
	cat.Parent = folder
	local ok, why = pcall(function()
		for _, mark in MARKS do
			for _, calm in { false, true } do
				ReplicatedStorage:SetAttribute("LiveFlag_calmTips", calm) -- h.flag never turns one off in dev's switch state
				if #marks() > 0 then
					fail(`something yellow before {mark[1]}: {marks()[1]}`)
				end
				mark[2](folder, cat)
				for _, held in { false, true } do
					inHand = held
					for _ = 1, 10 do
						h.UIShim.advance(0.1)
						local seen = marks()
						if calm and #seen > 0 then
							fail(`{mark[1]}{if held then ", bow in the hand" else ""}: yellow at {seen[1]}`)
						elseif not calm and #seen == 0 and not (held and mark[1] == "the bow on the table") then
							fail(`{mark[1]}: not seen with the switch off, so the check proves nothing`)
						end
					end
				end
				inHand = false
				mark[3](cat)
				h.UIShim.advance(0.1)
			end
		end
	end)
	h.flag("calmTips", true)
	WashView.active, BowDrag.active = realView, realHeld
	for _, mark in MARKS do
		mark[3](cat)
	end
	folder:Destroy()
	if not ok then
		error(why, 0)
	end
end

local function finger()
	local layer = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("ShowHow")
	local holder = if layer then layer:FindFirstChild("Finger") else nil
	return holder ~= nil and holder.Visible
end

local STEPS = {
	{ "scrub", "dirty", "scrub" },
	{ "brush", "clean", "brush" },
	{ "foam", "bath", "lather" },
	{ "rinse", "bath", "rinse" },
	{ "claws", "claws", "claws" },
	{ "dry", "fluffed", "dry" },
	{ "perfume", "perfume", "perfume" },
	{ "bow", "fluffed", nil },
	{ "photo", "styled", nil },
}

local function fingerScene()
	h.hud(true)
	for _, flag in TIP_FLAGS do
		h.flag(flag, true)
	end
	h.flag("perfumeBeat", false) -- the old hold: the circles need a cat being washed
	h.flag("calmTips", true)
	h.UIShim.setProjecting(true)
	local at = Vector3.new(0, 3, 0)
	local camera = workspace.CurrentCamera
	camera.FieldOfView = 50
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 4, -10), at)
	h.UI.setHintSpot(function()
		return at, CFrame.new(at), Vector3.new(2, 3, 2)
	end)
	local clawAt, bow = nil, false
	h.UI.setClawSource(function()
		if clawAt == nil then
			return nil, 0
		end
		return at, os.clock() - clawAt
	end)
	h.UI.setBowSource(function()
		if bow then
			return at + Vector3.new(1, 0, 0), at
		end
		return nil, nil
	end)
	h.UI.setWashPlan({ "bath", "claws", "perfume" })
	local STEP = 0.05
	-- watches until the finger shows; fails when it is not `WAIT` after this moment, to a fade's length
	local function comes(label)
		local t = 0
		while not finger() and t < 7 do
			h.UIShim.advance(STEP)
			t += STEP
			if PressHint.showing() then
				fail(`{label}: the "hold to clean" hand after {t} s`)
			end
		end
		if t < 4.8 or t > 5.4 then
			fail(`{label}: the finger came after {if t >= 7 then "no" else t} s, not 5`)
		end
	end
	for round = 1, 2 do -- never played, then played
		for _, step in STEPS do
			local label = `{step[1]}, round {round}`
			clawAt = if step[1] == "claws" then os.clock() else nil
			bow = step[1] == "bow"
			h.UI.setWashStage(step[2])
			h.UI.setWashMeter(if step[3] then 0 else nil, step[3])
			h.UI.setRestPoint(Vector2.new(200, 200)) -- the pointer rests on him
			comes(label)
			if step[3] and step[1] ~= "claws" then
				-- the bar moves: the finger goes, and waits 5 seconds again, a finger rubbing in vain or not
				h.UI.setToolPoint(Vector2.new(200, 200), Vector2.new(200, 200), nil)
				h.UI.setWashMeter(0.3, step[3])
				h.UIShim.advance(STEP)
				if finger() then
					fail(`{label}: the finger stayed as the bar moved`)
				end
				comes(`{label}, a finger down`)
				h.UI.setToolPoint(nil, nil, nil)
				h.UI.setWashMeter(0.6, step[3])
				h.UIShim.advance(STEP)
				h.UI.setToolPoint(Vector2.new(200, 200), Vector2.new(200, 200), nil)
				h.UI.setToolPoint(nil, nil, nil)
				comes(`{label}, after the bar moved`)
			end
			h.UI.setWashMeter(nil, nil)
			h.UI.setWashStage(nil)
			h.UIShim.advance(STEP)
		end
	end
end

-- (calmFinger) The dry comes in the perfume's stage, as the wash sends it: the stage first, then the meter's step.
local function whiteScene()
	h.hud(true)
	for _, flag in TIP_FLAGS do
		h.flag(flag, true)
	end
	h.flag("handPicture", false)
	h.flag("perfumeBeat", false)
	h.flag("calmTips", true)
	h.flag("calmFinger", true)
	h.UIShim.setProjecting(true)
	local at = Vector3.new(0, 3, 0)
	workspace.CurrentCamera.FieldOfView = 50
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 4, -10), at)
	h.UI.setHintSpot(function()
		return at, CFrame.new(at), Vector3.new(2, 3, 2)
	end)
	h.UI.setWashPlan({ "bath", "claws", "perfume" })
	-- is icon `name`'s picture the one drawn in `box`
	local function draws(box, name)
		for _, piece in box:GetDescendants() do
			if piece:IsA("ImageLabel") and piece.Image == Icons.IMAGES[name] then
				return true
			end
		end
		return false
	end
	local function shows(label, tool)
		h.UIShim.advance(5.5)
		if not finger() then
			fail(`{label}: no finger`)
		end
		local holder = game:GetService("Players").LocalPlayer.PlayerGui.ShowHow.Finger
		if not draws(holder.Hand, "PointerWhite") then
			fail(`{label}: the finger is not the white arrow`)
		end
		if not holder.Tool.Visible or not draws(holder.Tool, tool) then
			fail(`{label}: the finger has not {tool} beside it`)
		end
	end
	h.UI.setWashStage("perfume")
	h.UI.setWashMeter(0, "dry")
	shows("dry", "ShopToolDryerL2")
	h.UI.setWashMeter(0, "perfume")
	shows("perfume", "Perfume")
	h.UI.setWashMeter(0, "dry") -- the picture the gate takes
	shows("dry again", "ShopToolDryerL2")
	-- at a claw the arrow leans in from the lower right, off the clippers under the claw
	h.UI.setWashMeter(nil, nil)
	h.UI.setClawSource(function()
		return at, 10
	end)
	h.UI.setWashStage("claws")
	h.UIShim.advance(5.5)
	local hand = game:GetService("Players").LocalPlayer.PlayerGui.ShowHow.Finger.Hand
	if not finger() or hand.Rotation ~= 45 or hand.Position.X.Offset < hand.Size.X.Offset * 0.3 then
		fail(`claws: the finger does not lean off the clippers (turn {hand.Rotation})`)
	end
end

return {
	scenes = {
		{ "CalmTipsMarks", marksScene },
		{ "CalmTipsFinger", fingerScene },
		{ "CalmFinger", whiteScene },
	},
	close = function()
		h.UIShim.setProjecting(false)
		for _, set in { h.UI.setHintSpot, h.UI.setBowSource } do
			set(function()
				return nil
			end)
		end
		h.UI.setClawSource(function()
			return nil, 0
		end)
		h.UI.setRestPoint(nil)
		h.UI.setWashMeter(nil, nil)
		h.UI.setWashStage(nil)
		workspace.CurrentCamera.CFrame = CFrame.new(0, 10, 0)
		workspace.CurrentCamera.FieldOfView = 70
	end,
}
