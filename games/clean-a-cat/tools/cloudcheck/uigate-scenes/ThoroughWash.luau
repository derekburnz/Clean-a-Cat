--!nocheck
-- ThoroughWash (issue 5160, switch washThorough; Derek 2026-12-29: "make sure that one is done properly so that it
-- actually is finishable and we don't run into bugs like cat still needing some progress but not turned to the side
-- that needs it"): the real ScrubController washes real cat models, with a finger sent to UserInputService. It fails (a
-- script error, which the gate counts) when, with the switch on:
--   * a wash is not over in time for a hand that sweeps, goes for the marked spot, stays on one spot, only taps, or fumbles
--     (random places, lifts and rests) on a cat that is knocked to a wrong angle in the middle of it
--   * foam is missing from a side of the cat as the rinse starts, or the cat rests turned away from the side in hand
--   * with the starter tools, a wash by a hand that stays on one spot is not at least 1.4 times a sweeping one's
--   * scrub, foam and rinse together do not take 1.3 to 2 times as long as with the switch off, or better tools are
--     no quicker than the starter ones
--   * (foamFirst, issue 5331) Foam up in a save's first visit is not at least 15% shorter than from the second on,
--     or the scrub or the rinse changes with it
--   * (foamPoint, issue 5390) a player who stops in Foam up or the rinse does not get the show-how finger on a spot of
--     the side still to do, or it leaves that spot, or rubbing just where it points does not get the step done
--   * (spotsFoam, issue 5391) a spot of any side is at a place where a full coat of foam has no clump, or the spot in
--     hand has foam on it before its turn in Foam up or none left in the rinse, also while the ones beside it are done
--   * (sprayClears, issue 5404) a place that is done in the rinse is still under foam while others of its side are not
-- Nothing is drawn; the scenes show no window. One size: a wash is the same work at each.
local h = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local ScrubController = UIShim.require(CLIENT .. "Controllers.ScrubController")
local WashView = UIShim.require(CLIENT .. "Spa.WashView")
local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")

local FRAME = 1 / 20
local SPEED = 6 -- studs a second the pointer moves over the cat: a steady player's
-- the wash's switches as dev and live have them (washView is off: the gate has no stand-in for its camera)
local FLAGS = {
	"washPace", "starterSlow", "scrubFeel", "scrubGrit", "scrubFair", "scrubSpot", "scrubReach", "scrubWear",
	"scrubTurn", "mudTurnNow", "mudSight", "turnWait", "turnClean", "turnSure", "faceFront",
	"washMeter", "meterFresh", "washTrim", "washFinal", "barsNeverStick", "brushParts", "washSides", "brushTurn",
	"foamSplit", "foamStep", "latherFoam", "foamTurn",
	"rinseSlow", "rinseLocal", "foamTidy", "rinseNow", "rinseSnap", "shakeQuick",
	"toolsBoard", "toolLevels", "brushHold", "firstLoud", "dirtLevels",
}

local function fail(what)
	error("thoroughWash: " .. what, 0)
end

local function advance(frames)
	UIShim.advance(FRAME * (frames or 1), FRAME)
end

local function catModel()
	local folder = workspace:FindFirstChild("PH_SpaPrototype")
	for _, child in if folder then folder:GetChildren() else {} do
		if child:IsA("Model") and string.find(child.Name, "_Cat_") then
			return child
		end
	end
	return nil
end

local hand = { at = Vector3.zero }
do
	local press = {
		UserInputType = Enum.UserInputType.Touch,
		KeyCode = Enum.KeyCode.Unknown,
		Position = Vector3.zero,
	}
	function hand.move(x, y)
		hand.at = Vector3.new(x, y, 0)
		press.Position = hand.at
		UIShim.fire(UIS.InputChanged, press, false)
	end
	function hand.down(x, y)
		hand.at = Vector3.new(x, y, 0)
		press.Position = hand.at
		-- in the close-up, which the gate has not, a press beside the cat counts too (scrubReach)
		local active = WashView.active
		WashView.active = function()
			return true
		end
		UIShim.fire(UIS.InputBegan, press, false)
		WashView.active = active
	end
	function hand.up()
		UIShim.fire(UIS.InputEnded, press, false)
	end
end

local function frame(cat)
	local box, size = cat:GetBoundingBox()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	local from = cat:GetPivot().LookVector * (size.Magnitude * 1.3 + 2) + Vector3.new(0, 1, 0)
	camera.CFrame = CFrame.lookAt(box.Position + from, box.Position)
end

-- his box on the screen, and the pixels one stud takes there
local function rect(cat)
	local box, size = cat:GetBoundingBox()
	local camera = workspace.CurrentCamera
	local wide = math.max(size.X, size.Z) / 2
	local right, up = camera.CFrame.RightVector * wide, camera.CFrame.UpVector * size.Y / 2
	local a = camera:WorldToScreenPoint(box.Position - right + up)
	local b = camera:WorldToScreenPoint(box.Position + right - up)
	return a.X, a.Y, b.X, b.Y, (b.X - a.X) / (2 * wide)
end

-- Hands. Each call is one frame's move.
-- sweep: rows over the whole cat, up and down again, as a careful player with no idea where the work is.
local function sweep(start)
	local along, way, row, down = 0.5, 1, start or 0.1, 1
	return function()
		local x1, y1, x2, y2, stud = rect(catModel())
		along += way * SPEED * FRAME * stud / (x2 - x1)
		if along > 0.9 or along < 0.1 then
			along = math.clamp(along, 0.1, 0.9)
			way = -way
			row += 0.22 * down
			if row > 0.9 or row < 0.1 then
				down = -down
				row = math.clamp(row, 0.1, 0.9)
			end
		end
		hand.move(x1 + (x2 - x1) * along, y1 + (y2 - y1) * row)
	end
end

-- jiggle: a quarter stud side to side on the middle of the cat, for ever.
local function jiggle()
	local t = 0
	return function()
		local x1, y1, x2, y2, stud = rect(catModel())
		t += FRAME
		local side = math.abs((t * SPEED / 0.5) % 2 - 1) - 0.5
		hand.move((x1 + x2) / 2 + side * 0.5 * stud, y1 + (y2 - y1) * 0.55)
	end
end

-- aim: goes for the spot the game's own hint points at, as a player who sees the bare fur does.
local function aim()
	local blind, t = sweep(), 0
	return function()
		local _, step = ScrubController.meter()
		local spot = ScrubController.hintSpot()
		if step == "scrub" or spot == nil then
			return blind()
		end
		local _, _, _, _, stud = rect(catModel())
		local to = workspace.CurrentCamera:WorldToScreenPoint(spot)
		t += 1
		local way = Vector3.new(to.X + (if t % 8 < 4 then 0.3 else -0.3) * stud, to.Y, 0) - hand.at
		local go = SPEED * FRAME * stud
		if way.Magnitude > go then
			way = way.Unit * go
		end
		hand.move(hand.at.X + way.X, hand.at.Y + way.Y)
	end
end

local catId = 5160
local function wash(kind, dirt, makeHand, most, each)
	catId += 1
	hand.up()
	UIShim.fire(Remotes.event("CatReady").OnClientEvent, catId, kind, { "smell" }, {}, nil, 5, dirt, true, true)
	advance(4)
	local cat = catModel()
	if cat == nil then
		fail(`no cat model for {kind} in the tub`)
	end
	frame(cat)
	local x1, y1, x2, y2 = rect(cat)
	hand.down((x1 + x2) / 2, (y1 + y2) / 2)
	local go = makeHand()
	local took = { scrub = 0, lather = 0, rinse = 0 }
	local spent = 0
	while true do
		local _, step = ScrubController.meter()
		local stage = ScrubController.stage()
		if stage == "clean" then
			break
		end
		if step and took[step] then
			took[step] += FRAME
		end
		spent += FRAME
		if spent > most then
			fail(`{kind} dirt {dirt}: still at {step} {ScrubController.meter()} after {most} s ({stage})`)
		end
		if each then
			each(cat, step, spent)
		end
		go()
		advance()
	end
	hand.up()
	return took
end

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

local function own(tools)
	for _, id in { "BubbleSoap", "SpongeL3", "ShowerL2", "ShowerL3" } do
		Players.LocalPlayer:SetAttribute("Tool_" .. id, if table.find(tools, id) then true else nil)
	end
end

local started = false
local function staged(body)
	return function()
		if workspace.CurrentCamera.ViewportSize.X ~= 844 then
			return
		end
		h.flag("washView", false)
		if LiveFlags.isOn("washView") then
			return -- dev's switch state, whose wash camera the gate has no stand-in for
		end
		for _, flag in FLAGS do
			h.flag(flag, true)
		end
		for _, flag in { "foamFirst", "spotsFoam", "foamCoat", "foamWrap", "sprayClears" } do
			h.flag(flag, false) -- each on in its own scenes only
		end
		UIShim.setProjecting(true)
		local realFrame = workspace.CurrentCamera.CFrame
		if not started then
			started = true
			remotes()
			task.spawn(ScrubController.Start)
		end
		h.flag("scrubPrototype", true)
		advance(4)
		local ok, why = false, "the scene stopped part way, waiting for something"
		math.randomseed(5160) -- the puffs lie at random: the same wash whatever scenes ran before
		task.spawn(function()
			ok, why = pcall(body)
		end)
		own({})
		hand.up()
		h.flag("scrubPrototype", false)
		advance(4)
		workspace.CurrentCamera.CFrame = realFrame
		UIShim.setProjecting(false)
		if not ok then
			error(why, 0)
		end
	end
end

-- A child's hand: a random place on or near him, a few wiggles there, now and then a lift or a rest.
local function fumble(seed)
	return function()
		local rng = Random.new(seed)
		local left, x, y, rest = 0, 0.5, 0.5, 0
		local held = true
		return function()
			local x1, y1, x2, y2 = rect(catModel())
			left -= 1
			if left <= 0 then
				left = rng:NextInteger(4, 16)
				x, y = rng:NextNumber(0, 1), rng:NextNumber(0, 1)
				local roll = rng:NextNumber()
				rest = if roll < 0.15 then left else 0
				if roll > 0.85 and held then
					hand.up()
					held = false
				elseif not held then
					hand.down(x1 + (x2 - x1) * 0.5, y1 + (y2 - y1) * 0.5)
					held = true
				end
			end
			if held and rest <= 0 then
				local wide = (x2 - x1) * 0.12
				hand.move(
					x1 + (x2 - x1) * x + rng:NextNumber(-1, 1) * wide,
					y1 + (y2 - y1) * y + rng:NextNumber(-1, 1) * wide
				)
			end
		end
	end
end

-- tap: never rubs, three taps a second here and there over his body (tapRub, issue 5169).
local function tapping()
	local t = 0
	return function()
		t += 1
		if t % 7 ~= 0 then
			return
		end
		local x1, y1, x2, y2 = rect(catModel())
		local n = t // 7
		hand.up()
		hand.down(x1 + (x2 - x1) * (0.3 + 0.1 * (n % 5)), y1 + (y2 - y1) * (0.25 + 0.1 * (n // 5 % 6)))
	end
end

-- Watches a wash with the switch on: the foam on every side as the rinse starts, and which way he rests. `knock`: he is
-- turned by hand once in each step, as a bug elsewhere would.
local function watcher(kind, knock)
	local seen, still, last = {}, 0, nil
	return function(cat, step)
		local look = cat:GetPivot().LookVector
		if step ~= "lather" and step ~= "rinse" then
			return
		end
		local camera = workspace.CurrentCamera
		local way = camera.CFrame.Position - cat:GetPivot().Position
		if knock and not seen[step] and select(1, ScrubController.meter()) > 0.3 then
			seen[step] = true
			cat:PivotTo(cat:GetPivot() * CFrame.Angles(0, 1.1, 0))
			return
		end
		still = if last and look:Dot(last) > 0.9999 then still + 1 else 0
		last = look
		local toward = math.atan2(look.X, look.Z) - math.atan2(way.X, way.Z)
		local off = math.abs((toward + math.pi / 4) % (math.pi / 2) - math.pi / 4)
		if still * FRAME > 0.5 and off > math.rad(5) then
			fail(`{kind}: he rests {math.floor(math.deg(off))} degrees off the side in hand in the {step}`)
		end
		if step == "rinse" and not seen.sides then
			seen.sides = {}
			local pivot = cat:GetPivot()
			for _, child in cat:GetChildren() do
				if string.find(child.Name, "^PH_Suds") then
					local at = pivot:PointToObjectSpace(child:GetPivot().Position)
					local side = if math.abs(at.X) > math.abs(at.Z)
						then (if at.X > 0 then "right" else "left")
						else (if at.Z > 0 then "back" else "front")
					seen.sides[side] = true
				end
			end
			for _, side in { "front", "back", "left", "right" } do
				if not seen.sides[side] then
					fail(`{kind}: no foam on his {side} as the rinse starts`)
				end
			end
		end
	end
end

local function total(took)
	return took.scrub + took.lather + took.rinse
end

local function washMean(tools)
	own(tools)
	-- one wash's steps move by a second or so with where the hand happens to be as he turns: a mean of four
	-- the same cats and the same foam each time, whatever scenes ran before: his box, which the hand
	-- follows, grows with the foam puffs, and those lie at random
	catId = 7000
	math.randomseed(5160)
	local sum = { scrub = 0, lather = 0, rinse = 0 }
	for _, start in { 0.1, 0.3 } do
		for _, cat in { { "Biscuit", 3 }, { "Butterscotch", 2 } } do
			local took = wash(cat[1], cat[2], function()
				return sweep(start)
			end, 60)
			for step in sum do
				sum[step] += took[step] / 4
			end
		end
	end
	return sum
end

local function say(took)
	return string.format("scrub %.1f, foam %.1f, rinse %.1f", took.scrub, took.lather, took.rinse)
end

-- (spotsFoam) Real cats, each turned to all four sides, under the real coat of foam: how far is each spot from foam?
local function spotsScene()
	h.flag("foamCoat", true)
	h.flag("foamWrap", true)
	h.flag("spotsFoam", true)
	local FoamCoat = UIShim.require(CLIENT .. "Effects.FoamCoat")
	local SideSpots = UIShim.require(CLIENT .. "Spa.SideSpots")
	local misses = {}
	for _, kind in { "Cosmo", "Butterscotch", "Clockwork", "Biscuit" } do
		local cat = ReplicatedStorage.Assets:FindFirstChild(`CleanACat_Cat_{kind}_Dirty_Sit`):Clone()
		cat:PivotTo(CFrame.new(0, 20, 0))
		cat.Parent = workspace
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { cat }
		frame(cat)
		local eye = workspace.CurrentCamera.CFrame.Position
		local home = cat:GetPivot()
		local found = {}
		for side = 1, 4 do
			cat:PivotTo(home * CFrame.Angles(0, (side - 1) * math.pi / 2, 0))
			for _, spot in SideSpots.find(cat, params, eye, home.Position.Y - 100, side) do
				table.insert(found, { side = side, at = spot.at })
			end
		end
		cat:PivotTo(home)
		FoamCoat.start(cat)
		advance(20)
		FoamCoat.full(cat)
		advance(20)
		local clumps = {}
		FoamCoat.each(cat, function(_, part, at, size)
			table.insert(clumps, { at = home:PointToObjectSpace(part.CFrame:PointToWorldSpace(at)), r = size / 2 })
		end)
		for _, spot in found do
			local gap = math.huge
			for _, clump in clumps do
				gap = math.min(gap, (clump.at - spot.at).Magnitude - clump.r)
			end
			if gap > 0.15 then
				table.insert(misses, `{kind} side {spot.side}: {math.floor(gap * 100) / 100}`)
			end
		end
		if #clumps == 0 then
			table.insert(misses, `{kind}: no foam at all`)
		end
		FoamCoat.clear(cat, true)
		cat:Destroy()
	end
	if #misses > 0 then
		fail(`{#misses} spots lie where no foam shows, studs to the nearest: ({table.concat(misses, "; ")})`)
	end
end

-- (spotsFoam) Spot by spot on real cats under the real coat, in the order they lie, each side in turn: until a spot is done
-- it has no foam on it in Foam up and has some in the rinse, also while the spots beside it are done.
-- `spray`: with sprayClears, and each place that is done has lost its foam while others of its side still wear theirs.
local function ownFoamScene(spray)
	h.flag("sprayClears", spray == true)
	for _, flag in { "foamCoat", "foamWrap", "spotsFoam" } do
		h.flag(flag, true)
	end
	local FoamCoat = UIShim.require(CLIENT .. "Effects.FoamCoat")
	local SideSpots = UIShim.require(CLIENT .. "Spa.SideSpots")
	local wrong, looked = {}, 0
	local done, foamy = 0, {}
	-- the share of a small circle on the fur round `spot` that foam hides from the camera
	local function cover(cat, spot)
		local pivot = cat:GetPivot()
		local flat = CFrame.lookAlong(pivot:PointToWorldSpace(spot.at), pivot:VectorToWorldSpace(spot.out))
		local under = 0
		for turn = 0, 15 do
			local at = (flat * CFrame.Angles(0, 0, turn * math.pi / 8) * CFrame.new(if turn % 2 == 0 then 0.2 else 0.1, 0, 0)).Position
			local on = false
			FoamCoat.each(cat, function(_, part, place, size)
				local from = part.CFrame:PointToWorldSpace(place) - at
				local toEye = (workspace.CurrentCamera.CFrame.Position - at).Unit
				local along = math.max(from:Dot(toEye), 0)
				on = on or (from - toEye * along).Magnitude < size / 2
			end)
			under += if on then 1 / 16 else 0
		end
		return under
	end
	for _, kind in { "Cosmo", "Butterscotch", "Clockwork", "Stardust" } do
		local cat = ReplicatedStorage.Assets:FindFirstChild(`CleanACat_Cat_{kind}_Dirty_Sit`):Clone()
		cat:PivotTo(CFrame.new(0, 20, 0))
		cat.Parent = workspace
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { cat }
		frame(cat)
		local eye = workspace.CurrentCamera.CFrame.Position
		local home = cat:GetPivot()
		local sides = {}
		FoamCoat.follow(cat, sides)
		FoamCoat.start(cat)
		advance(20)
		for _, step in { "Foam up", "rinse" } do
			for side = 1, 4 do
				cat:PivotTo(home * CFrame.Angles(0, (side - 1) * math.pi / 2, 0))
				sides[side] = sides[side] or SideSpots.find(cat, params, eye, home.Position.Y - 100, side)
				for index, spot in sides[side] do
					for other = index + 1, #sides[side] do
						if spray and (sides[side][other].at - spot.at).Magnitude < 0.5 then
							table.insert(wrong, `{kind} {side}: places {index} and {other} are nearer than a clump is wide`)
						end
					end
					for later = index, #sides[side] do
						local at = cat:GetPivot():PointToWorldSpace(sides[side][later].at)
						local gap = math.huge
						FoamCoat.each(cat, function(_, part, place, size)
							gap = math.min(gap, (part.CFrame:PointToWorldSpace(place) - at).Magnitude - size / 2)
						end)
						looked += 1
						if (step == "rinse" and gap > 0.1) or (step == "Foam up" and gap < 0.1) then
							table.insert(wrong, `{kind} {step} {side}.{later} after {index - 1}: {math.floor(gap * 100) / 100}`)
						end
					end
					local at = cat:GetPivot():PointToWorldSpace(spot.at)
					FoamCoat.spot(cat, side, index, step == "Foam up", at)
					advance(16)
					if step == "rinse" and spray ~= nil and index < #sides[side] then
						done += 1
						local under = cover(cat, spot)
						if under >= 0.5 then
							table.insert(foamy, `{kind} {side}.{index} {math.floor(under * 100)}%`)
						end
					end
				end
			end
		end
		FoamCoat.each(cat, function()
			table.insert(wrong, `{kind}: a clump left after the rinse`)
		end)
		FoamCoat.clear(cat, true)
		FoamCoat.follow(cat, nil)
		cat:Destroy()
	end
	if #foamy > done * 0.1 then
		fail(`{#foamy} of {done} places are done in the rinse and still under foam: ({table.concat(foamy, "; ")})`)
	end
	if #wrong > 0 then
		fail(`{#wrong} of {looked} places had foam before their turn or none before it was over: ({table.concat(wrong, "; ")})`)
	end
end

-- (spotsFoam) A real wash under the real coat: each spot still to do is bare in Foam up and wears foam in the rinse, on
-- every side, and no side is over in a blink.
local function sidesScene(kind)
	return staged(function()
		for _, flag in { "washThorough", "foamPoint", "foamCoat", "foamWrap", "spotsFoam" } do
			h.flag(flag, true)
		end
		own({})
		local FoamCoat = UIShim.require(CLIENT .. "Effects.FoamCoat")
		-- the gate has no EffectsController, which hands the coat its moments
		local Moments = UIShim.require("ReplicatedStorage.Shared.Moments")
		local links = {
			Moments.BathStart:Connect(FoamCoat.start),
			Moments.BathFoamy:Connect(FoamCoat.full),
			Moments.SudsPopped:Connect(FoamCoat.popped),
			Moments.BathDone:Connect(FoamCoat.clear),
		}
		local last, wait, looked, wrong, began = nil, 0, { lather = 0, rinse = 0 }, {}, {}
		wash(kind, 1, aim, 60, function(cat, step)
			if step ~= "lather" and step ~= "rinse" then
				return
			end
			local fill = ScrubController.meter()
			began[step] = began[step] or os.clock()
			if fill < 0.25 then
				began[step .. " side 1"] = os.clock() - began[step]
			end
			local spot, _, box = ScrubController.hintSpot()
			if box == nil or box.X > 2 then
				spot = nil -- the side's spots are not known yet: that is his whole box
			end
			local at = if spot then cat:GetPivot():PointToObjectSpace(spot) else nil
			local look = cat:GetPivot().LookVector
			if at == nil or began.look == nil or look:Dot(began.look) < 0.9999 then
				began.look, last = look, nil -- he turns: the next side's spots are not known yet
				return
			end
			if last and (at - last).Magnitude < 0.05 and wait == 0 then
				return
			end
			if last == nil or (at - last).Magnitude >= 0.05 then
				last, wait = at, 4 -- the clumps of the spot before pop or wash off meanwhile
				return
			end
			wait -= 1
			if wait > 0 then
				return
			end
			local gap = math.huge
			FoamCoat.each(cat, function(_, part, place, size)
				gap = math.min(gap, (part.CFrame:PointToWorldSpace(place) - spot).Magnitude - size / 2)
			end)
			looked[step] += 1
			if (step == "rinse" and gap > 0.15) or (step == "lather" and gap < 0) then
				table.insert(wrong, `{step} at {math.floor(fill * 100)}%: {math.floor(gap * 100) / 100}`)
			end
		end)
		for _, link in links do
			link:Disconnect()
		end
		local all = `{looked.lather} and {looked.rinse} looked at; side 1 {began["lather side 1"]} and {began["rinse side 1"]} s`
		if #wrong > 0 then
			fail(`{kind}: {#wrong} spots in hand with foam in Foam up or none in the rinse, studs to it: ({table.concat(wrong, "; ")}) {all}`)
		end
		if looked.lather < 1 or looked.rinse < 4 then
			fail(`{kind}: too few spots to prove it ({all})`)
		end
	end)
end

-- (foamPoint) The tip's switches as dev and live have them.
local POINT_FLAGS = {
	"everyTip", "washShowHow", "stepHint", "hintOnCat", "hintAim", "showHand", "fingerHint", "pawSmall", "pressHand",
	"kidWords", "calmTips", "calmFinger",
}

-- Where the show-how finger's tip is on the screen, or nil while it is away.
local function tip()
	local layer = Players.LocalPlayer.PlayerGui:FindFirstChild("ShowHow")
	local holder = if layer then layer:FindFirstChild("Finger") else nil
	if holder == nil or not holder.Visible then
		return nil
	end
	return Vector2.new(holder.AbsolutePosition.X, holder.AbsolutePosition.Y)
end

-- A player who works on his upper middle, lifts the hand, and from then on works only where the finger points.
local function pointed(kind)
	local rubbed, looks, spots = {}, {}, {}
	local t = 0
	h.UI.setHintSpot(ScrubController.hintSpot)
	wash(kind, 1, function()
		local blind, target, aimed, held = sweep(), nil, nil, 0
		return function()
			local fill, step = ScrubController.meter()
			h.UI.setWashStage(ScrubController.stage())
			h.UI.setWashMeter(if step then fill else nil, step)
			if step ~= "lather" and step ~= "rinse" then
				return blind()
			end
			t += 1
			local x1, y1, x2, y2, stud = rect(catModel())
			local wiggle = (if t % 8 < 4 then 0.25 else -0.25) * stud
			if (rubbed[step] or 0) < 30 then
				if rubbed[step] == nil then
					hand.down((x1 + x2) / 2, y1 + (y2 - y1) * 0.3)
				end
				rubbed[step] = (rubbed[step] or 0) + 1
				hand.move((x1 + x2) / 2 + wiggle, y1 + (y2 - y1) * 0.3)
				return
			end
			if target then
				-- small circles there, as the finger shows, until that spot is done and the hint has another
				held += 1
				if held > 200 then
					fail(`{kind}: 10 s of rubbing where the finger points do not get that spot done in the {step}`)
				end
				local now = ScrubController.hintSpot()
				if (now - aimed).Magnitude < 0.05 then
					local turn = t * 0.8
					hand.move(target.X + math.cos(turn) * 0.4 * stud, target.Y + math.sin(turn) * 0.4 * stud)
					return
				end
				target = nil
				hand.up()
				return -- the finger learns of the bar a frame later
			end
			hand.up()
			local at = tip()
			if at == nil then
				looks = {}
				return
			end
			-- a whole loop of its motion, all of it on the one spot
			table.insert(looks, at)
			local spot = ScrubController.hintSpot()
			local on = workspace.CurrentCamera:WorldToScreenPoint(spot)
			local off = (at - Vector2.new(on.X, on.Y)).Magnitude / stud
			if off > 0.8 then
				fail(`{kind}: in the {step} the finger is {math.floor(off * 100) / 100} studs off the bare spot`)
			end
			if #looks >= 24 then
				local sum = Vector2.zero
				for _, look in looks do
					sum += look
				end
				target, aimed, held = sum / #looks, spot, 0
				looks = {}
				spots[step] = (spots[step] or 0) + 1
				hand.down(target.X, target.Y)
			end
		end
	end, 400) -- the tip's 5 s wait at up to 32 spots is most of it
	for _, step in { "lather", "rinse" } do
		if (spots[step] or 0) < 4 then
			fail(`{kind}: the finger came {spots[step] or 0} times in the {step}, too few to prove it`)
		end
	end
end

-- A scene a cat, so the two can run side by side.
local function pointScene(kind)
	return staged(function()
		h.hud(true)
		h.flag("washThorough", true)
		h.flag("foamPoint", true)
		for _, flag in POINT_FLAGS do
			h.flag(flag, true)
		end
		own({})
		local ok, why = pcall(pointed, kind)
		h.UI.setHintSpot(function()
			return nil
		end)
		h.UI.setWashMeter(nil, nil)
		h.UI.setWashStage(nil)
		if not ok then
			error(why, 0)
		end
	end)
end

return {
	scenes = {
		{
			"ThoroughFinish",
			staged(function()
				h.flag("washThorough", true)
				h.flag("spotsFoam", true)
				h.flag("sprayClears", true)
				own({})
				for index, kind in { "Cosmo", "Butterscotch", "Clockwork", "Acorn" } do
					h.flag("foamCoat", index == 1) -- the coat's layout is slow in the gate, so on one cat only
					h.flag("foamWrap", index == 1)
					wash(kind, 4, aim, 40, watcher(kind, false))
					wash(kind, index, fumble(index), 90, watcher(kind, true))
				end
			end),
		},
		{
			"ThoroughTaps",
			staged(function()
				h.flag("washThorough", true)
				h.flag("tapRub", true)
				own({})
				for index, kind in { "Cosmo", "Butterscotch", "Clockwork" } do
					wash(kind, index, tapping, 60, watcher(kind, false))
				end
			end),
		},
		{
			"ThoroughLonger",
			staged(function()
				local function mean(on, tools)
					h.flag("washThorough", on)
					return washMean(tools)
				end
				local before = mean(false, {})
				local starter = mean(true, {})
				local best = mean(true, { "BubbleSoap", "SpongeL3", "ShowerL2", "ShowerL3" })
				local times = total(starter) / total(before)
				local all = `before: {say(before)}; starter: {say(starter)}; best tools: {say(best)}`
				if times < 1.3 or times > 2 then
					fail(`{times} times as long as before, not 1.3 to 2 ({all})`)
				end
				for _, step in { "scrub", "lather", "rinse" } do
					-- each step by itself too: in Studio Foam up was hardly longer, though the three together were
					if starter[step] < before[step] * 1.2 then
						fail(`the {step} is not longer ({all})`)
					end
					if best[step] >= starter[step] then
						fail(`the {step} is no quicker with the best tools ({all})`)
					end
				end
				-- the best tools reach most of a side at once, which is what they are for
				own({})
				local one = wash("Biscuit", 3, jiggle, 120)
				if
					total(one) < total(starter) * 1.4
					or one.lather < starter.lather * 1.2
					or one.rinse < starter.rinse * 1.2
				then
					fail(`a hand on one spot took {say(one)}, sweeping {say(starter)}`)
				end
			end),
		},
		{
			"ThoroughFirst",
			staged(function()
				h.flag("washThorough", true)
				local me = Players.LocalPlayer
				local real = me:GetAttribute("Visits")
				local function mean(on, visits)
					h.flag("foamFirst", on)
					me:SetAttribute("Visits", visits)
					return washMean({})
				end
				local ok, why = pcall(function()
					local now = mean(false, 1)
					local first = mean(true, 1)
					local second = mean(true, 2)
					local all = `off: {say(now)}; first visit: {say(first)}; second: {say(second)}`
					if first.lather > second.lather * 0.85 then
						fail(`Foam up is no shorter in the first visit ({all})`)
					end
					if math.abs(second.lather - now.lather) > now.lather * 0.1 then
						fail(`Foam up changed from the second visit on ({all})`)
					end
					for _, step in { "scrub", "rinse" } do
						if math.abs(first[step] - now[step]) > now[step] * 0.15 then
							fail(`the {step} changed too ({all})`)
						end
					end
				end)
				me:SetAttribute("Visits", real)
				if not ok then
					error(why, 0)
				end
			end),
		},
		{ "ThoroughSpots", staged(spotsScene) },
		{ "ThoroughOwnFoam", staged(ownFoamScene) },
		{
			"ThoroughSpray",
			staged(function()
				ownFoamScene(true)
			end),
		},
		{ "ThoroughSides", sidesScene("Cosmo") },
		{ "ThoroughSidesWide", sidesScene("Butterscotch") },
		{ "ThoroughPoint", pointScene("Cosmo") },
		{ "ThoroughPointWide", pointScene("Butterscotch") },
	},
}
