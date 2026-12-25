--!nocheck
-- TripTeach (issue 4202, switch tripTeach): the first expedition's lesson. The yellow guide arrow beside each button
-- the lesson points at, as TripTeachController places it: the Garden Patrol card on a fresh board, Auto fill on the
-- crew page with nobody picked, Send once a crew is picked, and Collect on a back crew's card. Each scene fails when
-- the board does not hand out that button or shows another page than the lesson expects.
local h = ...

-- (arrowGate, issue 4607) an arrow is shown with its two answers; here the task is always there to do
local TO_DO = {
	can = function()
		return true
	end,
	done = function()
		return false
	end,
}

local UIShim = h.UIShim
local GuideArrow = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GuideArrow")

local function shown(piece, root)
	local up = piece
	while up and up ~= root do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function cross(a, b)
	local a2, b2 = a.AbsolutePosition + a.AbsoluteSize, b.AbsolutePosition + b.AbsoluteSize
	return math.min(a2.X, b2.X) - math.max(a.AbsolutePosition.X, b.AbsolutePosition.X) > 0.5
		and math.min(a2.Y, b2.Y) - math.max(a.AbsolutePosition.Y, b.AbsolutePosition.Y) > 0.5
end

local function pets()
	return {
		{ id = 1, kind = "Clover", star = 1 },
		{ id = 2, kind = "Ghost", star = 1 },
		{ id = 3, kind = "Ooze", star = 1, slot = "player" },
	}
end

local function open(crews)
	h.flag("catHotel", true)
	h.flag("expansionDoor", true)
	h.flag("hotelExpeditions", true)
	h.flag("expeditionBoard", true)
	h.flag("expeditionDesk", true)
	h.flag("arrowClear", true)
	h.flag("tripTeach", true)
	h.UI.setExpeditions({ open = true, wins = {}, crews = crews or {}, now = os.time() }, 0, pets())
	h.UI.open("Expeditions")
	-- a result card another file's scene left on the board (every scene shares one client): Done, as a player would
	for _ = 1, 4 do
		if h.UI.expeditionLook() ~= "result" then
			break
		end
		local done = h.UI.windowFrame("Expeditions"):FindFirstChild("Done", true)
		if done == nil then
			error("TripTeach scene: a result card with no Done")
		end
		UIShim.fire(UIShim.eventOf(done, "Activated"))
	end
end

local function tap(name)
	local target = h.UI.windowFrame("Expeditions"):FindFirstChild(name, true)
	if target == nil then
		error("TripTeach scene: no " .. name)
	end
	UIShim.fire(UIShim.eventOf(target, "Activated"))
end

-- The arrow beside the lesson's button for `step`, with the board on `page` and its crew sendable or not.
local function point(step, page, canStart)
	local onPage, sendable = h.UI.expeditionLook()
	if onPage ~= page or sendable ~= canStart then
		error(`TripTeach scene: the board shows {onPage} (can send: {sendable}), not {page}`)
	end
	local button = h.UI.expeditionPiece(step)
	if button == nil then
		error("TripTeach scene: no button for " .. step)
	end
	GuideArrow.point(button, nil, TO_DO)
	-- the arrow shows, and lies on no other button and no words of the window, its own button's too
	UIShim.advance(0.6)
	local gui = game:GetService("Players").LocalPlayer.PlayerGui
	local arrow = gui:FindFirstChild("CleanACat_GuideArrow"):FindFirstChild("Arrow")
	if not arrow.Visible then
		error(`TripTeach scene: no arrow beside the {step} button`)
	end
	local window = h.UI.windowFrame("Expeditions")
	local view = workspace.CurrentCamera.ViewportSize
	for _, piece in window:GetDescendants() do
		local words = piece:IsA("TextLabel") and piece.Text ~= ""
		local size = piece:IsA("GuiObject") and piece.AbsoluteSize
		if
			(words or piece:IsA("GuiButton"))
			and piece ~= button
			and shown(piece, window)
			and not (size.X > view.X * 0.4 and size.Y > view.Y * 0.4)
			and not button:IsDescendantOf(piece)
			and cross(arrow, piece)
		then
			error(`TripTeach scene: the {step} arrow lies on {piece:GetFullName()}`)
		end
	end
end

return {
	scenes = {
		{
			"TripTeachEasy",
			function()
				open()
				point("easy", "board", false)
			end,
		},
		{
			"TripTeachFill",
			function()
				open()
				tap("Tripeasy")
				point("fill", "crew", false)
			end,
		},
		{
			"TripTeachSend",
			function()
				open()
				tap("Tripeasy")
				tap("Best")
				point("send", "crew", true)
			end,
		},
		{
			"TripTeachCollect",
			function()
				local t = os.time()
				open({ ["1"] = { key = "easy", pets = { 1 }, startAt = t - 700, endsAt = t - 100 } })
				point("collect", "board", false)
			end,
		},
	},
	close = function()
		GuideArrow.point(nil)
	end,
}
