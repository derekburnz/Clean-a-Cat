--!nocheck
-- FirstEpic (issue 4732, switch firstEpic): a new player's first customer cat is an Epic. The game's own controllers
-- with the attributes the server sets. Each scene fails (a script error) on a miss.
--   FirstEpicSteps  the wash's plan has no perfume for that cat, and has it for the same cat at any other time
--   FirstEpicTake   nothing while the cat is in its crate; then one glow, one chime and soft sparkles over its head until
--                   it is taken, none after; the big arrow, and the finger up close, say it is an Epic, and "Take the
--                   cat" for any other
local h = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local FirstTakeRules = h.UIShim.require(SHARED .. "FirstTakeRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local Remotes = h.UIShim.require(SHARED .. "Remotes")
local Rules = h.UIShim.require(SHARED .. "FirstEpicRules")
local ShowHowRules = h.UIShim.require(SHARED .. "ShowHowRules")
local player = game:GetService("Players").LocalPlayer

local function fail(what)
	error("firstEpic: " .. what, 0)
end

local made = {} -- the remotes this file made: taken away again, so no later scene runs on them

local function remotes()
	local folder = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = ReplicatedStorage
		table.insert(made, folder)
	end
	for _, list in { Remotes.ClientToServer, Remotes.ServerToClient } do
		for _, name in list do
			if folder:FindFirstChild(name) == nil then
				local remote = Instance.new("RemoteEvent")
				remote.Name = name
				remote.Parent = folder
				table.insert(made, remote)
			end
		end
	end
end

local scrubStarted = false
local catId = 900
local function planOf(mark)
	local ScrubController = h.UIShim.require(CLIENT .. "Controllers.ScrubController")
	if not scrubStarted then
		scrubStarted = true
		remotes()
		task.spawn(ScrubController.Start)
	end
	local plan = nil
	local heard = ScrubController.planChanged:Connect(function(now)
		plan = now
	end)
	player:SetAttribute(Rules.ATTRIBUTE, mark)
	catId += 1
	local needs = { "mud", "tangles" }
	h.UIShim.fire(
		Remotes.event("CatReady").OnClientEvent,
		catId,
		Rules.KIND,
		needs,
		{},
		nil,
		5,
		1,
		false
	)
	h.UIShim.advance(0.4)
	heard:Disconnect()
	player:SetAttribute(Rules.ATTRIBUTE, nil)
	if plan == nil then
		fail("no wash plan for the cat")
	end
	return table.find(plan, "perfume") ~= nil
end

local cat, model, feet = nil, nil, nil
local bursts, chimes, glows = 0, 0, 0
local low = nil -- a sparkle that started inside him, studs over the take point
local ready = false

-- `fn` in the place of one of the game's own functions until the scene closes: left there, it judged the sparkles of
-- every wash in the files after this one, and no later scene had a sound (issue 4946)
local heard = {}
local function listen(of, name, fn)
	table.insert(heard, { of = of, name = name, was = rawget(of, name) })
	rawset(of, name, fn)
end

local function start()
	-- set straight: at the dev sizes h.flag keeps a pinned switch on
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_takeNoWords", false) -- these words are what it measures
	h.UIShim.setProjecting(true)
	h.hud(true)
	for _, name in
		{
			"washShowHow",
			"stepHint",
			"firstPointer",
			"hintOnCat",
			"showHand",
			"pawSmall",
			"hintClear",
			"arrowClear",
			FirstTakeRules.FLAG,
		}
	do
		h.flag(name, true)
	end
	h.flag("doorLead", false)
	h.flag(Rules.FLAG, true)
	h.UI.setWashStage(nil)
	local cam = workspace.CurrentCamera
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 9, 12), Vector3.new(0, 4, -8))
	local body = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = CFrame.new(0, 3, 4)
	root.Parent = body
	body.Parent = workspace
	feet = { model = body, was = player.Character }
	player.Character = body
	model = Instance.new("Model")
	local fur = Instance.new("Part")
	fur.Parent = model
	model.PrimaryPart = fur
	model.Parent = workspace
	bursts, chimes, glows = 0, 0, 0
	cat, low = nil, nil
	local carry = {
		takePoint = function()
			return if player:GetAttribute("CarryCat") == "door" then cat else nil
		end,
		takeCat = function()
			return model
		end,
	}
	local arrow = h.UIShim.require(CLIENT .. "Controllers.FirstTakeController")
	local epic = h.UIShim.require(CLIENT .. "Controllers.FirstEpicController")
	arrow.Init({ CarryController = carry })
	epic.Init({ CarryController = carry })
	listen(h.UIShim.require(CLIENT .. "Effects"), "burst", function(name, at)
		bursts += 1
		if name ~= "epicSparkle" then
			fail(`the sparkle is {name}: too small to see from the tub`)
		end
		-- his body goes 1.9 studs over the take point: lower, the sparkle is inside him (issue 4834)
		if cat and at.Y - cat.Y < 2 then
			low = at.Y - cat.Y
		end
	end)
	listen(h.UIShim.require(CLIENT .. "Audio"), "play", function(cue)
		chimes += if cue == "visitorChime" then 1 else 0
	end)
	listen(h.UIShim.require(CLIENT .. "Effects.VisitorArrival"), "glow", function()
		glows += 1
	end)
	if not ready then
		ready = true
		arrow.Start()
		epic.Start()
	end
	player:SetAttribute("MetSteps", "")
end

local function door(kind, mark)
	player:SetAttribute("CarryCat", nil)
	h.UIShim.advance(0.6)
	player:SetAttribute(Rules.ATTRIBUTE, mark)
	player:SetAttribute("CarryKind", kind)
	player:SetAttribute("CarryCat", "door")
	h.UIShim.advance(1)
end

local function words()
	local layer = player.PlayerGui:FindFirstChild("CleanACat_FirstTake")
	local pill = layer and layer:FindFirstChild("Words")
	return if pill and pill.Visible then pill.Say.Text else nil
end

local function fingerWords()
	local layer = player.PlayerGui:FindFirstChild("ShowHow")
	if layer == nil or not layer.Finger.Visible then
		return nil
	end
	for _, piece in layer:GetDescendants() do
		if piece.Name == "Say" and piece.Parent.Visible then
			return piece.Text
		end
	end
	return nil
end

local function finish()
	for index = #heard, 1, -1 do -- the newest first, so the game's own is what stays
		rawset(heard[index].of, heard[index].name, heard[index].was)
	end
	table.clear(heard)
	for _, name in { "CarryCat", "CarryKind", "MetSteps", Rules.ATTRIBUTE } do
		player:SetAttribute(name, nil)
	end
	h.flag(Rules.FLAG, false)
	h.flag(FirstTakeRules.FLAG, false)
	h.UIShim.advance(0.5)
	if feet then
		player.Character = feet.was
		feet.model:Destroy()
		model:Destroy()
		feet = nil
	end
	h.UIShim.setProjecting(false)
	for _, each in made do
		each:Destroy()
	end
	table.clear(made)
end

return {
	scenes = {
		{
			"FirstEpicSteps",
			function()
				h.flag("washView", false)
				if LiveFlags.isOn("washView") then
					return -- dev's switch state, whose wash camera the gate has no stand-in for (as in BrushHold)
				end
				for _, name in
					{ "scrubPrototype", "dirtLevels", "dirtSteps", "rareSteps", Rules.FLAG }
				do
					h.flag(name, true)
				end
				local first, later = planOf(Rules.KIND), planOf(nil)
				h.flag("scrubPrototype", false)
				h.flag(Rules.FLAG, false)
				h.UIShim.advance(0.4)
				if first then
					fail("the first cat's wash has the perfume")
				end
				if not later then
					fail("the same cat later has no perfume: the scene does not measure it")
				end
			end,
		},
		{
			"FirstEpicTake",
			function()
				start()
				door("Muffin", nil)
				cat = Vector3.new(0, 3.4, -16)
				h.UIShim.advance(4)
				if words() ~= ShowHowRules.TASK_SAY[FirstTakeRules.TASK] then
					fail(`the arrow at a common cat says {words()}`)
				end
				if bursts + chimes + glows > 0 then
					fail("a common first cat glows")
				end
				cat = nil -- in its crate
				door(Rules.KIND, Rules.KIND)
				if bursts + chimes + glows > 0 then
					fail("it glows in its crate")
				end
				cat = Vector3.new(0, 3.4, -16)
				h.UIShim.advance(1.5)
				if glows ~= 1 or chimes ~= 1 or bursts < 1 then
					fail(`{glows} glows, {chimes} chimes and {bursts} sparkles as it sits`)
				end
				if words() ~= Rules.SAY then
					fail(`the arrow at the Epic says {words()}`)
				end
				local was = bursts
				h.UIShim.advance(6)
				if glows ~= 1 or chimes ~= 1 or bursts - was ~= 2 then
					fail(`{glows} glows, {chimes} chimes, {bursts - was} sparkles in 6 seconds`)
				end
				if low then
					fail(`a sparkle starts {low} studs over his feet: inside him`)
				end
				local root = feet.model.HumanoidRootPart
				local tub = root.CFrame
				h.UI.setTask("takeCat", function()
					return cat
				end)
				root.CFrame = CFrame.new(cat.X, 3, cat.Z + 4)
				h.UIShim.advance(1.5)
				local close = fingerWords()
				if words() ~= nil or close ~= Rules.SAY then
					fail(`up close the finger says {close}, the big arrow {words()}`)
				end
				root.CFrame = tub
				h.UI.setTask(nil, nil)
				h.UIShim.advance(0.5)
				player:SetAttribute("CarryCat", "arms")
				h.UIShim.advance(0.5)
				was = bursts
				h.UIShim.advance(6)
				if bursts ~= was then
					fail("it sparkles after it was taken")
				end
				h.flag(Rules.FLAG, false)
				if not LiveFlags.isOn(Rules.FLAG) then -- dev's switch state holds it on
					door(Rules.KIND, Rules.KIND)
					h.UIShim.advance(4)
					if bursts ~= was or words() == Rules.SAY then
						fail("it shows with the switch off")
					end
				end
				h.flag(Rules.FLAG, true)
				door(Rules.KIND, Rules.KIND) -- up again for the picture
			end,
		},
	},
	close = finish,
}
