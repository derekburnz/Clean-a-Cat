--!strict
-- HelperMudController: a cat a helper is washing gets cleaner step by step as the helper's bar fills (switch
-- helperMud, issue 1763, Derek 2026-12-04: "add a feature that shows the cat getting more and more clean with the
-- helper cleaning it"). The rule is DirtRules.helperLevel.
--
-- WorkerService seats a helper's dirty cat (WorkerCat_<id>, in the plots) with its mud and tangle pieces down to the
-- cat's dirt level (DirtRules.ATTRIBUTE on the cat and on each piece) and fills WorkerProgress, 0 to 1. Here each
-- piece above the level the bar has reached fades out on this device (LocalTransparencyModifier, over FADE seconds,
-- at once with Reduced Motion). At 1 the server swaps in the clean cat, as before. It only ever hides: a piece it
-- faded is never shown again, so the wash screen's own hide (WashScreenController) is never undone. Client only and
-- cosmetic: nothing is fired and nothing is saved. On any plot, so a visitor sees the same.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
-- (switch helperPuff) Motion-FX's puff as each step takes mud off
local HelperPuff = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("HelperPuff"))

local HelperMudController = {}

local CAT_PREFIX = "WorkerCat_" -- WorkerService.seatCat's name for a helper's cat
local FADE = 0.4 -- seconds a piece takes to fade out

type Cat = {
	dirt: number, -- the level it came in at
	gone: { [Model]: boolean }, -- the pieces faded out here
	watch: { RBXScriptConnection },
}

local cats: { [Model]: Cat } = {}

local function fadeOut(piece: Model)
	local still = Comfort.reducedMotion()
	for _, item in piece:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") or item:IsA("Texture") then
			local look = item :: any
			if look.LocalTransparencyModifier >= 1 then
				continue -- already hidden (the wash screen, or another fade)
			end
			if still then
				look.LocalTransparencyModifier = 1
			else
				TweenService:Create(
					item,
					TweenInfo.new(FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ LocalTransparencyModifier = 1 }
				):Play()
			end
		end
	end
end

local function apply(model: Model)
	local cat = cats[model]
	if cat == nil or not LiveFlags.isOn(DirtRules.HELPER_FLAG) then
		return
	end
	local level =
		DirtRules.helperLevel(cat.dirt, model:GetAttribute(WorkerRules.PROGRESS_ATTRIBUTE))
	local faded: { Model } = {}
	for _, item in model:GetDescendants() do
		if not item:IsA("Model") then
			continue
		end
		local piece = item :: Model
		if
			not cat.gone[piece]
			and not DirtRules.keeps(piece:GetAttribute(DirtRules.ATTRIBUTE), level)
		then
			cat.gone[piece] = true
			fadeOut(piece)
			table.insert(faded, piece)
		end
	end
	HelperPuff.play(faded, level == 0)
end

local function forget(model: Model)
	local cat = cats[model]
	cats[model] = nil
	if cat then
		for _, connection in cat.watch do
			connection:Disconnect()
		end
	end
end

local function track(item: Instance)
	if not item:IsA("Model") or string.sub(item.Name, 1, #CAT_PREFIX) ~= CAT_PREFIX then
		return
	end
	local model = item :: Model
	if cats[model] then
		return
	end
	local dirt = DirtRules.levelOf(model:GetAttribute(DirtRules.ATTRIBUTE))
	-- a clean cat on the stand (WorkerProgress 1 from the start) has no mud to take off
	if dirt == nil or model:GetAttribute(WorkerRules.PROGRESS_ATTRIBUTE) == 1 then
		return
	end
	local cat: Cat = { dirt = dirt, gone = {}, watch = {} }
	cats[model] = cat
	table.insert(
		cat.watch,
		model:GetAttributeChangedSignal(WorkerRules.PROGRESS_ATTRIBUTE):Connect(function()
			apply(model)
		end)
	)
	table.insert(
		cat.watch,
		model.Destroying:Connect(function()
			forget(model)
		end)
	)
	table.insert(
		cat.watch,
		model.AncestryChanged:Connect(function()
			if not model:IsDescendantOf(Workspace) then
				forget(model)
			end
		end)
	)
	apply(model)
end

function HelperMudController.Init(_controllers: { [string]: any }) end

local function watchPlots()
	local plots = Workspace:WaitForChild(SpaLayout.PLOTS_FOLDER, 30)
	if plots == nil then
		return
	end
	for _, item in plots:GetDescendants() do
		track(item)
	end
	plots.DescendantAdded:Connect(function(item: Instance)
		-- the server sets the cat's attributes before parenting it; its pieces come with it
		task.defer(function()
			if item.Parent then
				track(item)
			end
		end)
	end)
	-- switch turned on while cats are mid wash: catch them up
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. DirtRules.HELPER_FLAG)
		:Connect(function()
			for model in cats do
				apply(model)
			end
		end)
end

function HelperMudController.Start()
	task.spawn(watchPlots) -- the plots folder can come after the client starts: never hold up the other controllers
end

return HelperMudController
