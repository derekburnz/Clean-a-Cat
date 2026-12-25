--!nocheck
--[[
	seatcheck: the owners waiting on the seats never sit in each other (switch seatApart, issue 4636), run in the fake
	game. Called with (UIShim) from seatcheck.mjs; returns { run = function, report = function }.

	Derek on dev, 2026-12-25: "Certain customers in the waiting area are sitting inside each other", "specifically on
	the bench upgrade area". This drives the game's own Spa/OwnerPickup in the walk-in spa with the real seat models and
	customer models, and measures how far apart the drawn bodies of the settled owners are, for
	  - a cat taken while the last owner still sits there and their clean cat walks back to them (every seat build),
	  - a cat taken while helpers bring cats back and every seat is held (every seat build),
	  - a seat upgrade under seated owners (chairs to bench, bench to covered bench), and a new owner after it.
	It also checks that nobody is lost: every owner whose cat is still being washed is there, on a seat when one is free.
]]

local UIShim = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CarryRules = UIShim.require("ReplicatedStorage.Shared.CarryRules")
local CatalogueRules = UIShim.require("ReplicatedStorage.Shared.CatalogueRules")
local SpaLayout = UIShim.require("ReplicatedStorage.Shared.SpaLayout")
local WaitAreaRules = UIShim.require("ReplicatedStorage.Shared.WaitAreaRules")
local WaitCarrierRules = UIShim.require("ReplicatedStorage.Shared.WaitCarrierRules")
local WaitWindowRules = UIShim.require("ReplicatedStorage.Shared.WaitWindowRules")

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local LOOKS = { "Bea", "Mo", "Pearl", "Rex", "Sunny", "Theo", "Vivi", "Juno", "Kit", "Pip", "Rae" }
local BODY = 2.3 -- studs: the widest customer (Pearl's hat, Mo's arms), so nearer than this two of them touch
local STILL = 0.02 -- studs between two samples: an owner who moved less stands or sits
local SEATS = { 2, 3, 4 } -- by build
local WALK_IN = 7 -- seconds: longer than the walk from the counter to the furthest seat

local failures = {}
local checks = 0

local function ok(condition, text)
	checks += 1
	if not condition then
		table.insert(failures, text)
	end
end

local OwnerPickup, FlatFigures
local assets, plot, customers, catalogue, player
local taken = 0

local function level(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- The owners on the floor now: those waiting or being handed their cat, by where their body is drawn.
local function owners()
	local out = {}
	local folder = Workspace:FindFirstChild(OwnerPickup.FOLDER_NAME)
	for _, model in (if folder then folder:GetChildren() else {}) do
		if FlatFigures.has(model) then
			out[model] = level(model.PrimaryPart.Position)
		end
	end
	return out
end

local function count()
	local n = 0
	for _ in owners() do
		n += 1
	end
	return n
end

-- Runs `seconds` and returns how near two owners who both stood still came to each other.
local function watch(seconds)
	local nearest, names = math.huge, ""
	local last = owners()
	for _ = 1, math.ceil(seconds / 0.1) do
		task.wait(0.1)
		local now = owners()
		local still = {}
		for model, at in now do
			if last[model] and (at - last[model]).Magnitude < STILL then
				table.insert(still, model)
			end
		end
		for i = 1, #still do
			for j = i + 1, #still do
				local apart = (now[still[i]] - now[still[j]]).Magnitude
				if apart < nearest then
					nearest, names = apart, `{still[i].Name} and {still[j].Name}`
				end
			end
		end
		last = now
	end
	return nearest, names
end

local function apart(label, seconds)
	local nearest, names = watch(seconds)
	ok(nearest >= BODY, `{label}: {names} stood or sat {string.format("%.2f", nearest)} studs apart, a customer is {BODY} wide`)
end

local function seatModel(tier)
	local spot = SpaLayout.slotFrame(1)
	local at = WaitWindowRules.frame(spot, WaitWindowRules.SPOTS[WaitWindowRules.SEATS_SPOT])
	local model = assets:FindFirstChild(CatalogueRules.PLACES[`WaitSeats{tier}`].model):Clone()
	model.Name = `WaitSeats{tier}_{WaitWindowRules.SEATS_SPOT}`
	model:PivotTo(at)
	return model
end

-- The seat build of `tier` stands, as CatalogueService swaps it: the new one in, then the old one out.
local function build(tier)
	local old = catalogue:GetChildren()
	seatModel(tier).Parent = catalogue
	for _, child in old do
		child:Destroy()
	end
end

-- The player (or helper `helper`) takes the cat of a new customer at the counter.
local function take(helper)
	taken += 1
	local look = LOOKS[(taken - 1) % #LOOKS + 1]
	local figure = assets:FindFirstChild(`CleanACat_NPC_Townsfolk_{look}`):Clone()
	figure.Name = `{look}{taken}`
	figure:SetAttribute("LinePlace", 1)
	figure:PivotTo(SpaLayout.spot("SpotCounter1", player))
	figure.Parent = customers
	if helper then
		OwnerPickup.helperTake(helper, 1)
	else
		OwnerPickup.expect(1)
	end
	task.wait(0.1)
	figure:Destroy() -- the server took them out of the line
	task.wait(0.1)
end

local function washed(kind)
	local cat = assets:FindFirstChild(`CleanACat_Cat_{kind}`):Clone()
	cat:PivotTo(SpaLayout.spot("SpotTub", player))
	cat.Parent = Workspace
	local met = OwnerPickup.meet(cat, kind)
	task.delay(10, function()
		cat:Destroy() -- the next cat is in the tub
	end)
	return met
end

local function empty(label)
	for _ = 1, 8 do
		washed("Muffin")
	end
	for helper = 1, 3 do
		OwnerPickup.helperBack(`h{helper}`, 0)
		OwnerPickup.helperBack(`h{helper}`, 0)
	end
	task.wait(20)
	ok(count() == 0, `{label}: {count()} owners stayed after every cat was handed back`)
	ok(OwnerPickup.waitingCount() == 0, `{label}: {OwnerPickup.waitingCount()} owners still count as waiting`)
end

-- How many waiting owners sit: at a seat, their carrier on the floor.
local function seated()
	local n = 0
	for model in owners() do
		if model:GetAttribute(WaitAreaRules.SEAT_ATTRIBUTE) ~= nil then
			n += 1
		end
	end
	return n
end

local function run()
	assets = ReplicatedStorage:WaitForChild("Assets")
	ReplicatedStorage:SetAttribute(SpaLayout.BIG_ATTRIBUTE, true)
	ReplicatedStorage:SetAttribute(SpaLayout.INSIDE_ATTRIBUTE, true)
	ReplicatedStorage:SetAttribute(SpaLayout.PLACED_ATTRIBUTE, true)
	local plots = Instance.new("Folder")
	plots.Name = SpaLayout.PLOTS_FOLDER
	plots.Parent = Workspace
	plot = Instance.new("Model")
	plot.Name = "Plot1"
	plot.Parent = plots
	customers = Instance.new("Folder")
	customers.Name = "Customers"
	customers.Parent = plot
	catalogue = Instance.new("Folder")
	catalogue.Name = CatalogueRules.FOLDER
	catalogue.Parent = plot
	player = UIShim.player
	player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 1)
	player:SetAttribute(CarryRules.ATTRIBUTE, nil)
	-- the server's remotes are there: OwnerPickup tells the server which place a helper's customer took
	local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")
	if ReplicatedStorage:FindFirstChild(Remotes.FolderName) == nil then
		local remotes = Instance.new("Folder")
		remotes.Name = Remotes.FolderName
		remotes.Parent = ReplicatedStorage
	end
	OwnerPickup = UIShim.require(CLIENT .. "Spa.OwnerPickup")
	FlatFigures = UIShim.require(CLIENT .. "Spa.FlatFigures")
	UIShim.require(CLIENT .. "Effects.OwnerSit").start(function()
		return true
	end)
	UIShim.require(CLIENT .. "Controllers.CustomerWalkController").Start()
	ok(OwnerPickup.waitsLeft(), "setup: the waiting area is not there")

	for tier = 1, 3 do
		local name = `WaitSeats{tier}`
		build(tier)
		-- the owner's clean cat walks back to them while the next cat is taken
		take()
		task.wait(WALK_IN)
		ok(seated() == 1, `{name}: the first owner is not on a seat`)
		ok(washed("Muffin"), `{name}: nobody met the clean cat`)
		take()
		apart(`{name}, a cat taken while the last one walks back`, 14)
		ok(count() == 1 and seated() == 1, `{name}: {count()} owners, {seated()} seated, for the one cat being washed`)
		empty(name)

		-- every seat held: the helpers bring cats back while new ones are taken
		for helper = 1, tier do
			take(`h{helper}`)
			task.wait(1)
		end
		take()
		task.wait(WALK_IN)
		ok(count() == tier + 1 and seated() == SEATS[tier], `{name}: {count()} owners, {seated()} seated, with every helper and the player washing`)
		OwnerPickup.helperBack("h1", 5)
		take("h1")
		washed("Muffin")
		take()
		apart(`{name}, cats taken with every seat held`, 20)
		ok(count() == tier + 1, `{name}: {count()} owners for {tier + 1} cats being washed`)
		ok(seated() == SEATS[tier], `{name}: {seated()} owners on {SEATS[tier]} seats with {tier + 1} waiting`)
		empty(name)
	end

	-- the seats are upgraded under the owners
	for tier = 1, 2 do
		local name = `WaitSeats{tier} to WaitSeats{tier + 1}`
		build(tier)
		for helper = 1, tier do
			take(`h{helper}`)
			task.wait(1)
		end
		task.wait(WALK_IN)
		build(tier + 1)
		take()
		apart(name, 14)
		ok(count() == tier + 1, `{name}: {count()} owners for {tier + 1} cats being washed`)
		-- each on a seat of the new build, with one carrier on the floor in front of it
		local seats = 0
		for _, child in catalogue:GetDescendants() do
			if child:IsA("Attachment") and WaitAreaRules.seatIndex(child.Name) then
				for _, at in owners() do
					if (level(child.WorldPosition) - at).Magnitude < 0.6 then
						seats += 1
					end
				end
			end
		end
		ok(seats == tier + 1, `{name}: {seats} of {tier + 1} owners sit on the new seats`)
		local carriers = 0
		for _, item in Workspace:FindFirstChild(OwnerPickup.FOLDER_NAME):GetChildren() do
			if item.Name == WaitCarrierRules.NAME then
				carriers += 1
			end
		end
		ok(carriers == tier + 1, `{name}: {carriers} carriers on the floor for {tier + 1} owners`)
		empty(name)
	end
end

return {
	run = run,
	report = function()
		return checks, table.concat(failures, "\n")
	end,
}
