--!nocheck
-- HireSpot (issues 4708 and 4709, switch hireSpot): at the first "Hire Jo" quest the screen dims slightly round the
-- Helpers button and the guide's yellow arrow is on it. The real GuideController puts the arrow there. Each scene
-- fails (a script error, which the gate counts) on a miss.
--   HireSpot       the button and its caption lie in the light whole (the ring's line may lie on the edge of its picture),
--                  the dim covers the rest of the screen, takes no touch, and the arrow shows, on the screen and off the
--                  button. No edge of the dim, the ring or its pulse crosses another button's caption (issue 4982)
--   HireSpotQuiet  no light with a cat in the arms, a window open, too few coins, Hints off, a later quest, switch off
--   HireSpotWashed the real ScrubController washes a cat to its photo: no light during the wash or while the cat leaves,
--                  and light after it, though the tub still says "done" (it did not come in Studio, Dec 27)
--   HireSpotWindow (issue 4741, switch giftsNoFlash) another window opened while the light dims the screen: its dark sheet
--                  fades on from the light's dark, not from nothing (seen in Studio: bright for three frames, then dark)
--   HireSpotAgain  (switch hireAgain, issue 5187) with a cat in the arms no arrow on Helpers; Helpers closed without a
--                  hire: no light until one more wash is over, then the light and the arrow are back
--   HireSpotGone   opening Helpers ends it in the same frame; it stays gone once the window closes, the arrow does not
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local Comfort = h.UIShim.require(CLIENT .. "UI.Comfort")
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Hints = h.UIShim.require(CLIENT .. "UI.Hints")
local HireSpot = h.UIShim.require(CLIENT .. "UI.HireSpot")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local Spot = h.UIShim.require(CLIENT .. "Controllers.HireSpotController")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local GuideViewRules = h.UIShim.require(SHARED .. "GuideViewRules")
local HelperViewRules = h.UIShim.require(SHARED .. "HelperViewRules")
local CarryRules = h.UIShim.require(SHARED .. "CarryRules")
local MenuRules = h.UIShim.require(SHARED .. "MenuRules")
local Wallet = h.UIShim.require(SHARED .. "Wallet")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local Remotes = h.UIShim.require(SHARED .. "Remotes")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local HIRE = GuideRules.VARIETY_BASE + 2

-- outside dev's switch state: what the arrow and the HUD need, as live has them
local CHAIN = {
	"hudQuick",
	"hudPolish",
	"goalCardPanel",
	"questTracker",
	"guideQuest",
	"guideGo",
	"guideClaim",
	"goalPics",
	"gettingStarted",
	"goalTapAll",
	"hudDeclutter",
	"goalPath",
	"goalVariety",
	"hintsToggle",
	"helpersWindow",
	"workers",
	"menuOnly",
	"goArrow",
	"goAfford",
	"hireLead",
	"joPrice",
	"arrowClear",
	"arrowHold",
	"arrowGate",
}

local JO = "WorkerLevel_Jo"
local joWas = nil

local function look()
	Guide.check()
	Spot.check()
	h.UIShim.advance(1)
	Guide.check()
	Spot.check()
	h.UIShim.advance(0.6)
end

local function open(at)
	h.allButtons(true)
	for _, name in CHAIN do
		h.flag(name, true)
	end
	h.flag("hireSpot", true)
	h.hud(true)
	h.UI.closeAll()
	h.UI.hideBubble()
	Hints.set(true)
	h.UI.setCoins(320)
	player:SetAttribute(Wallet.ATTRIBUTE, 320)
	player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.DOOR)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
	if joWas == nil then
		joWas = player:GetAttribute(JO)
	end
	player:SetAttribute(JO, nil) -- the gate's player has hired Jo
	player:SetAttribute(MenuRules.OPEN_ATTRIBUTE, true) -- the server's word that Jo can be paid for: the button shows
	h.UI.setHelpers(
		HelperViewRules.rows(function()
			return nil
		end, {}, LiveFlags.isOn),
		true,
		true
	)
	-- another quest first, so the light starts afresh
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, at + 1)
	Guide.check()
	Spot.check()
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, at)
	h.UI.setGuide(GuideViewRules.line(at, 0, false, false))
	h.UIShim.advance(1)
	look()
end

local function layer()
	return player.PlayerGui:FindFirstChild("CleanACat_HireSpot")
end

local function none(what)
	local gui = layer()
	if HireSpot.isShown() or (gui and gui.Enabled) then
		error(`hireSpot: {what}: the light shows`, 0)
	end
end

local function lit(what)
	local gui = layer()
	if not HireSpot.isShown() or gui == nil or not gui.Enabled then
		error(`hireSpot: {what}: no light on Helpers`, 0)
	end
	return gui
end

local function box(piece)
	return piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
end

-- Whether the box lies whole inside the ring, round corners and all (its line is drawn outside its box).
local function inRing(ring, w1, w2)
	local r1, r2 = box(ring)
	local round = ring:FindFirstChildOfClass("UICorner").CornerRadius.Offset
	for _, x in { w1.X, w2.X } do
		for _, y in { w1.Y, w2.Y } do
			local out = Vector2.new(
				math.max(r1.X + round - x, x - (r2.X - round), 0),
				math.max(r1.Y + round - y, y - (r2.Y - round), 0)
			)
			if out.Magnitude > round + 0.5 then
				return false
			end
		end
	end
	return true
end

local function meets(a1, a2, b1, b2)
	return math.min(a2.X, b2.X) - math.max(a1.X, b1.X) > 1
		and math.min(a2.Y, b2.Y) - math.max(a1.Y, b1.Y) > 1
end

-- Another button's caption on the HUD, its ink counted in, that the line of `frame` (drawn outside its box) or the edge of
-- the light in it crosses: its words, or nil.
local function crossed(frame, lit)
	local line = frame:FindFirstChildOfClass("UIStroke").Thickness
	local r1, r2 = box(frame)
	r1, r2 = r1 - Vector2.one * line, r2 + Vector2.one * line
	for _, piece in lit:FindFirstAncestorOfClass("ScreenGui"):GetDescendants() do
		if
			piece:IsA("TextLabel")
			and piece.Text ~= ""
			and piece.BackgroundTransparency >= 1
			and piece.AbsoluteSize.X > 0
			and not piece:IsDescendantOf(lit)
		then
			local shown, at = true, piece
			while at:IsA("GuiObject") do
				shown = shown and at.Visible
				at = at.Parent
			end
			local ink = piece:FindFirstChildOfClass("UIStroke")
			local rim = Vector2.one * (if ink then ink.Thickness * Comfort.scaleOf(piece) else 0)
			local w1, w2 = box(piece)
			if shown and meets(r1, r2, w1 - rim, w2 + rim) then
				return piece.Text
			end
		end
	end
	return nil
end

-- Every remote, as the server's NetService makes them.
local function remotes()
	local folder = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = ReplicatedStorage
	end
	for _, list in { Remotes.ClientToServer, Remotes.ServerToClient } do
		for _, name in list do
			if folder:FindFirstChild(name) == nil then
				local remote = Instance.new("RemoteEvent")
				remote.Name = name
				remote.Parent = folder
			end
		end
	end
end

local WASH_WIDTH = 844 -- the wash takes the gate a while and its answer is the same at every size: one phone
local catId = 4708

-- Washes Suds to his photo with the real controller, as the Studio runs do (its test step finishes each drag), and
-- calls at(moment) on the way: "dirty" in the tub, "styled" with the photo to take, "leaving", "done" once he is gone.
local function wash(Scrub, at)
	remotes()
	h.flag("scrubPrototype", true)
	h.UIShim.advance(0.2)
	if Scrub.stage() == nil then -- no scene before this one started it
		task.spawn(Scrub.Start)
		h.UIShim.advance(0.2)
	end
	catId += 1
	h.UIShim.fire(
		Remotes.event("CatReady").OnClientEvent,
		catId,
		"Suds",
		{ "smell" },
		{},
		nil,
		5,
		1,
		false
	)
	h.UIShim.advance(0.2)
	if Scrub.stage() ~= "dirty" then
		error(`washCat: no cat to wash (stage {Scrub.stage()})`, 0)
	end
	at("dirty")
	for turn = 1, 40 do
		if Scrub.stage() == "styled" then
			break
		end
		workspace:SetAttribute("CleanACat_TestStep", turn)
		h.UIShim.advance(0.5)
	end
	if Scrub.stage() ~= "styled" then
		error(`washCat: the wash stopped at {Scrub.stage()}`, 0)
	end
	at("styled")
	h.UIShim.fire(Remotes.event("PhotoPaid").OnClientEvent, catId, 25, 325, nil)
	if not Scrub.leaving() then
		error("washCat: the washed cat is not on its way out", 0)
	end
	at("leaving")
	for _ = 1, 40 do
		if not Scrub.leaving() then
			break
		end
		h.UIShim.advance(0.25)
	end
	if Scrub.stage() ~= "done" or Scrub.leaving() then
		error(`washCat: after the wash the tub says {Scrub.stage()}, not done`, 0)
	end
	h.UI.closeAll()
	at("done")
end

-- h.washCat(controller, at): the wash above for a scene of `controller`, which gets the real ScrubController (also used
-- by StuckAfterWash.luau). False with nothing washed at a size it does not run at.
function h.washCat(controller, at)
	h.flag("washView", false)
	if workspace.CurrentCamera.ViewportSize.X ~= WASH_WIDTH or LiveFlags.isOn("washView") then
		return false -- another size; or dev's switch state, whose wash camera the gate has no stand-in for
	end
	local Scrub = h.UIShim.require(CLIENT .. "Controllers.ScrubController")
	controller.Init({ ScrubController = Scrub })
	-- in a thread of its own, so a wait that never ends fails the scene and does not leave it unread
	local ok, why = false, "washCat: the wash stopped part way, waiting for something"
	local studio = h.UIShim.classMethods.IsStudio
	local real = studio.fn
	studio.fn = function()
		return true -- the test step listens in Studio only
	end
	task.spawn(function()
		ok, why = pcall(wash, Scrub, at)
	end)
	studio.fn = real
	controller.Init({})
	h.flag("scrubPrototype", false)
	h.UIShim.advance(0.2)
	if not ok then
		error(why, 0)
	end
	return true
end

return {
	scenes = {
		{
			"HireSpot",
			function()
				open(HIRE)
				local gui = lit("Jo can be hired")
				local button = h.UI.sideButton("Helpers")
				local b1, b2 = box(button)
				local line = Vector2.one * gui.Ring:FindFirstChildOfClass("UIStroke").Thickness
				local area = 0
				for _ = 1, 5 do -- the pulse at five sizes
					for _, frame in { gui.Ring, gui.Pulse } do
						local words = frame.Visible and crossed(frame, button)
						if words then
							error(`hireSpot: the {frame.Name} cuts the caption "{words}"`, 0)
						end
					end
					h.UIShim.advance(0.25)
				end
				for index = 1, 4 do
					local dim = gui:FindFirstChild(`Dim{index}`)
					local d1, d2 = box(dim)
					if dim.Active then
						error("hireSpot: the dim takes the touch", 0)
					end
					if meets(b1 + line, b2 - line, d1, d2) then
						error("hireSpot: the dim lies on the Helpers button", 0)
					end
					for _, piece in button:GetDescendants() do
						if piece:IsA("TextLabel") and piece.Text ~= "" and piece.Visible then
							local w1, w2 = box(piece)
							if piece.AbsoluteSize.X > 0 and meets(w1, w2, d1, d2) then
								error("hireSpot: the dim lies on the button's words", 0)
							end
							if piece.AbsoluteSize.X > 0 and not inRing(gui.Ring, w1, w2) then
								error("hireSpot: the ring lies on the button's words", 0)
							end
						end
					end
					area += dim.AbsoluteSize.X * dim.AbsoluteSize.Y
				end
				local size = gui.AbsoluteSize
				if area < size.X * size.Y * 0.8 then
					error("hireSpot: the dim does not cover the screen", 0)
				end
				local top = player.PlayerGui:FindFirstChild("CleanACat_GuideArrow")
				local arrow = top and top:FindFirstChild("Arrow")
				if
					GuideArrow.pointed() ~= button
					or not (top and top.Enabled and arrow and arrow.Visible)
				then
					error("hireSpot: no yellow arrow by the lit button", 0)
				end
				local a1, a2 = box(arrow)
				if meets(a1, a2, b1, b2) then
					error("hireSpot: the arrow lies on the button", 0)
				end
			end,
		},
		{
			"HireSpotQuiet",
			function()
				open(HIRE)
				lit("before")
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				none("a cat in the arms, same frame")
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.DOOR)
				look()
				lit("the cat put down")
				h.UI.open("Shop")
				h.UIShim.advance(0.1)
				none("a window open")
				look()
				none("a window open for a while")
				h.UI.closeAll()
				look()
				lit("the Shop closed")
				h.UI.setCoins(20)
				player:SetAttribute(Wallet.ATTRIBUTE, 20)
				look()
				none("too few coins")
				open(HIRE)
				Hints.set(false)
				look()
				none("Hints off")
				open(HIRE + 1)
				none("a later quest")
				open(HIRE)
				h.flag("hireSpot", false)
				look()
				-- a size in dev's switch state may pin the switch
				if not LiveFlags.isOn("hireSpot") then
					none("the switch off")
				end
			end,
		},
		{
			"HireSpotWashed",
			function()
				open(HIRE)
				lit("before")
				h.washCat(Spot, function(moment)
					if moment == "leaving" then
						Spot.check()
						none("the washed cat on its way out")
						return
					end
					look()
					if moment == "done" then
						lit("after a finished wash")
					else
						none(`a cat in the tub ({moment})`)
					end
				end)
			end,
		},
		{
			"HireSpotWindow",
			function()
				open(HIRE)
				h.flag("giftsNoFlash", true)
				local light = lit("before"):FindFirstChild("Dim1").BackgroundTransparency
				-- the most see-through the sheet of `name` is made as it opens (the gate's tweens end as they start)
				local function clearest(name)
					local sheet = h.UI.windowFrame(name):FindFirstChild("Backdrop")
					local most = 0
					local watch = sheet
						:GetPropertyChangedSignal("BackgroundTransparency")
						:Connect(function()
							most = math.max(most, sheet.BackgroundTransparency)
						end)
					h.UI.open(name)
					watch:Disconnect()
					return most, sheet.BackgroundTransparency
				end
				local function dark(what, most, rest)
					if math.abs(most - light) > 0.01 or rest > light then
						error(
							`giftsNoFlash: {what}: the sheet starts at {most} and rests at {rest}, the light's dim is {light}`,
							0
						)
					end
				end
				dark("the light goes as the window opens", clearest("Settings"))
				none("Settings open")
				h.UI.closeAll()
				look()
				lit("Settings closed")
				HireSpot.hide()
				dark("the light went just before", clearest("Quests"))
				h.UI.closeAll()
				look()
				lit("Quests closed")
				HireSpot.hide()
				h.UIShim.advance(0.5)
				local most = clearest("Shop")
				if most < 1 then
					error(
						`giftsNoFlash: with no light the sheet starts at {most}, not from nothing`,
						0
					)
				end
			end,
		},
		{
			"HireSpotAgain",
			function()
				h.flag("hireAgain", true)
				open(HIRE)
				local button = h.UI.sideButton("Helpers")
				lit("before")
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				look()
				if GuideArrow.pointed() ~= nil then
					error("hireAgain: a cat in the arms: the arrow stays on Helpers", 0)
				end
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.DOOR)
				look()
				if GuideArrow.pointed() ~= button then
					error("hireAgain: the cat put down: no arrow on Helpers", 0)
				end
				h.UI.open("Helpers")
				h.UIShim.advance(0.1)
				h.UI.closeAll()
				look()
				none("Helpers closed without a hire, no wash yet")
				local washed = h.washCat(Spot, function(moment)
					if moment == "leaving" then
						Spot.check()
						none("the washed cat on its way out")
						return
					end
					look()
					if moment == "done" then
						lit("one more wash after Helpers was closed")
					else
						none(`a cat in the tub ({moment})`)
					end
				end)
				if not washed then -- the sizes that wash no cat: a made-up tub
					local stage = "dirty"
					Spot.Init({
						ScrubController = {
							stage = function()
								return stage
							end,
							leaving = function()
								return false
							end,
						},
					})
					look()
					none("a cat in the tub")
					stage = "done"
					look()
					Spot.Init({})
					lit("one more wash after Helpers was closed")
				end
				h.flag("hireAgain", false)
			end,
		},
		{
			"HireSpotGone",
			function()
				open(HIRE)
				lit("before")
				h.UI.open("Helpers")
				h.UIShim.advance(0.1)
				none("Helpers open")
				h.UI.closeAll()
				look()
				none("Helpers was opened")
				if GuideArrow.pointed() ~= h.UI.sideButton("Helpers") then
					error("hireSpot: the plain arrow went with the light", 0)
				end
			end,
		},
	},
	close = function()
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		player:SetAttribute(CarryRules.ATTRIBUTE, nil)
		if joWas ~= nil then
			player:SetAttribute(JO, joWas)
			joWas = nil
			player:SetAttribute(MenuRules.OPEN_ATTRIBUTE, nil)
		end
		Spot.check()
		Guide.check()
		HireSpot.hide()
		GuideArrow.point(nil)
		Hints.set(true)
		h.UI.setGuide(nil)
		h.UI.closeAll()
	end,
}
