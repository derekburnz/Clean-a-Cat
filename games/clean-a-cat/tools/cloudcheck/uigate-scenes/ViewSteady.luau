--!nocheck
-- ViewSteady (issue 4011, switch viewSteady; Derek 2026-12-22: "sometimes camera slightly moved to side when
-- clicked"): the real Spa/WashView through a wash, with a stand-in for the camera's handle (Effects/WashCamera.enter)
-- that writes down every time the camera is sent somewhere. It fails (a script error, which the gate counts) when the
-- camera is sent anywhere it should have stayed:
--   * a cat's wide shot is kept for his whole wash, with foam on him and turned a quarter
--   * the same claw close-up asked for again a hair off does not start the ease over
--   * the way back from the claw close-up rests exactly on the wide shot the step before left
--   * the end of a wash (no cat on the spot) keeps the last cat's shot, and the next way in goes there
--   * a next cat framed like the last one does not move the camera; a bigger one does
-- and, with the switch off, when the old moves are gone (the switch is the rollback).
-- The cats are plain boxes of typical sizes, as in WashHints: this guards WashView's rules, Studio stays the judge of
-- the real cats. Nothing is drawn; the scene shows no window.
local h = ...

local SPA = "StarterPlayer.StarterPlayerScripts.Client.Spa."
local EFFECTS = "StarterPlayer.StarterPlayerScripts.Client.Effects."
local WashView = h.UIShim.require(SPA .. "WashView")
local WashCamera = h.UIShim.require(EFFECTS .. "WashCamera")
local SteadyView = h.UIShim.require(EFFECTS .. "SteadyView")
local SpaLayout = h.UIShim.require("ReplicatedStorage.Shared.SpaLayout")
local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")

local REASON = "viewSteadyScene"
local SEAT_HEIGHT = 1.5 -- ScrubController's: the tub's floor over its spot

-- Every time the camera was sent somewhere: how, and the shot
local moves = {}

local function fakeEnter(shot)
	table.insert(moves, { how = "enter", shot = shot })
	return {
		exit = function(done)
			if done then
				done()
			end
		end,
		destroy = function() end,
		moveTo = function(to)
			table.insert(moves, { how = "moveTo", shot = to })
		end,
		steer = function(to)
			table.insert(moves, { how = "steer", shot = to })
			return true
		end,
	}
end

local function fail(what)
	error("viewSteady: " .. what, 0)
end

local function apart(a, b)
	return (a.Position - b.Position).Magnitude
end

-- The camera must have been sent `count` more times since `before`; returns the last move.
local function sent(before, count, when)
	local now = #moves - before
	if now ~= count then
		local last = moves[#moves]
		fail(
			`the camera was sent {now} time(s) {when}, not {count}`
				.. (if now > 0 and last then ` (last: {last.how})` else "")
		)
	end
	return moves[#moves]
end

local function same(a, b, what)
	if a == nil or b == nil or apart(a, b) > 1e-4 or a.LookVector:Dot(b.LookVector) < 1 - 1e-7 then
		fail(
			`{what}: the shots are {if a and b then apart(a, b) else "?"} studs apart, not one shot`
		)
	end
end

-- A cat as a box `size` (width, height, depth) sitting in the tub, facing its front.
local function cat(folder, size)
	local tub = SpaLayout.tubSpot()
	local model = Instance.new("Model")
	model.Name = "PH_ViewSteadyCat"
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = size
	body.CFrame = tub * CFrame.new(0, SEAT_HEIGHT + size.Y / 2, 0)
	body.Parent = model
	model.PrimaryPart = body
	model.Parent = folder
	return model
end

local function up(seconds)
	for _ = 1, 40 do
		if WashView.active() then
			return
		end
		h.UIShim.advance(seconds or 0.1)
	end
	fail("the wash view never came up")
end

local function down()
	WashView.set(REASON, false)
	for _ = 1, 60 do
		if not WashView.active() then
			return
		end
		h.UIShim.advance(0.1)
	end
	fail("the wash view never went down")
end

local function flags(steady)
	h.flag("washView", true)
	h.flag("washScreen", true)
	h.flag("calmCamera", true)
	h.flag("toolTableRight", true)
	h.flag("viewSteady", steady)
end

-- Runs `body` with the stand-in camera, and always leaves the view down and the real camera back.
local function staged(body)
	return function()
		local real = WashCamera.enter
		WashCamera.enter = fakeEnter
		table.clear(moves)
		local folder = Instance.new("Folder")
		folder.Name = "ViewSteadyScene"
		folder.Parent = workspace
		local ok, why = pcall(body, folder)
		pcall(function()
			WashView.closeUp(nil)
			WashView.frame(nil)
			down()
		end)
		WashCamera.enter = real
		folder:Destroy()
		if not ok then
			error(why, 0)
		end
	end
end

local function steady(folder)
	flags(true)
	WashView.frame(nil)
	WashView.set(REASON, true)
	up()
	local empty = moves[#moves]
	if empty == nil or empty.how ~= "enter" then
		fail("the way in never took the camera")
	end

	-- the first cat of a session sits down: the camera goes to his own shot, once
	local before = #moves
	local first = cat(folder, Vector3.new(2.1, 3.0, 2.3))
	WashView.frame(nil, first)
	local wide = sent(before, 1, "when the first cat sat down").shot
	if apart(wide, empty.shot) < 1 then
		fail(
			"the usual cat's shot is under a stud from the empty tub's: the scene's cat is not framed"
		)
	end
	same(WashView.shot(), wide, "the shot the view reports and the one the camera went to")

	-- foam on him and a quarter turn: his shot is kept, asked for or framed again
	before = #moves
	local foam = Instance.new("Part")
	foam.Name = "Foam"
	foam.Size = Vector3.new(2.6, 0.8, 2.8)
	foam.CFrame = first.PrimaryPart.CFrame * CFrame.new(0.4, 1.9, 0)
	foam.Parent = first
	first:PivotTo(first:GetPivot() * CFrame.Angles(0, math.rad(90), 0))
	same(WashView.shot(), wide, "his wide shot with foam on him and turned a quarter")
	WashView.frame(nil, first)
	sent(before, 0, "when the same cat was framed again mid wash")

	-- the claw close-up: one move in, none for the same shot a hair off, one for a shot that did move
	local paws = first:GetPivot().Position + Vector3.new(0, -1.2, 0)
	local eye = paws + (wide.Position - paws).Unit * 3 + Vector3.new(0, 1, 0)
	WashView.closeUp(paws, CFrame.lookAt(eye, paws))
	sent(before, 1, "for the claw close-up")
	local hair = Vector3.new(0.03, 0.01, -0.02)
	WashView.closeUp(paws + hair, CFrame.lookAt(eye + hair, paws + hair))
	sent(before, 1, "after the same close-up was taken again a hair off")
	local aside = Vector3.new(0.5, 0, 0)
	WashView.closeUp(paws + aside, CFrame.lookAt(eye + aside, paws + aside))
	sent(before, 2, "after the claws really moved half a stud")

	-- the way back rests on the wide shot the step before left
	WashView.closeUp(nil)
	same(
		sent(before, 3, "for the way back from the claws").shot,
		wide,
		"the way back from the claws"
	)

	-- the wash ends: nobody on the spot, and the camera is not sent to the empty tub's shot
	before = #moves
	first:Destroy()
	WashView.frame(nil)
	sent(before, 0, "when the wash ended")
	same(WashView.shot(), wide, "the empty spot's shot after a wash")

	-- the next cat is framed like the last one (a hair taller): nothing moves
	local second = cat(folder, Vector3.new(2.1, 3.02, 2.3))
	WashView.frame(nil, second)
	sent(before, 0, "when a cat like the last one sat down")
	same(WashView.shot(), wide, "the shot of a cat like the last one")

	-- a much bigger cat does get his own shot, once
	second:Destroy()
	local big = cat(folder, Vector3.new(2.9, 4.2, 3.2))
	WashView.frame(nil, big)
	local bigShot = sent(before, 1, "when a much bigger cat sat down").shot
	if SteadyView.same(wide.Position, wide.LookVector, bigShot.Position, bigShot.LookVector) then
		fail("a much bigger cat was framed as the usual one")
	end

	-- out and in again with no cat on the spot: the way in goes to the last cat's shot
	big:Destroy()
	WashView.frame(nil)
	down()
	before = #moves
	WashView.set(REASON, true)
	up()
	local again = sent(before, 1, "on the next way in")
	same(again.shot, bigShot, "the next way in")
end

-- The switch is the rollback: off, the moves are the old ones. In dev's switch state (uigate.mjs --devstate) a
-- switch dev has on stays on whatever a scene asks, so there is no off to check there.
local function off(folder)
	flags(false)
	if LiveFlags.isOn(SteadyView.FLAG) then
		return
	end
	WashView.frame(nil)
	WashView.set(REASON, true)
	up()
	local empty = moves[#moves].shot
	local before = #moves
	local first = cat(folder, Vector3.new(2.1, 3.0, 2.3))
	WashView.frame(nil, first)
	local wide = sent(before, 1, "with the switch off, when the cat sat down").shot
	WashView.frame(nil, first)
	sent(before, 2, "with the switch off, when the same cat was framed again")
	first:Destroy()
	WashView.frame(nil)
	local back = sent(before, 3, "with the switch off, when the wash ended").shot
	same(back, empty, "with the switch off, the empty tub's shot")
	if apart(back, wide) < 1 then
		fail("with the switch off the empty tub's shot is the cat's")
	end
end

return {
	scenes = {
		{ "ViewSteadyWash", staged(steady) },
		{ "ViewSteadyOff", staged(off) },
	},
}
