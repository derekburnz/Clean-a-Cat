--!strict
-- VisitorController: special visitors on this device (switch specialVisitors, issue 510). The server owns them
-- (SpaService, SpecialRules) and draws each as a customer figure with the attribute Special in the owner's door line.
-- This only turns a visitor's figure in the player's own line into Moments.VisitorArrived for the motion and sound
-- lanes: `again` false on the first figure of a visit, true on a redrawn one.
-- (switch popupHold, issue 2064) The arrival's glow, star and chime never play over a wash: they wait until the wash
-- and its calm moment are over (AskController.washHeld), and play then if the visitor is still in the line.
-- (switch starOnly, issue 3281) No pop up for an arrival: the star says it. While the save has not washed a visitor's
-- cat (the Player's SpecialRules.FIRST_ATTRIBUTE, the server's), each figure gets SpecialRules.MARK_ATTRIBUTE, which
-- puts the small red "!" on its star; it comes off the moment the server says the first cat is washed.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Moments = require(Shared:WaitForChild("Moments"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SpaRarerRules = require(Shared:WaitForChild("SpaRarerRules"))
local SpecialRules = require(Shared:WaitForChild("SpecialRules"))
local WalkRules = require(Shared:WaitForChild("WalkRules"))

local VisitorController = {}

-- The cat of the visitor whose arrival played, while their figure stays in the line.
local visiting: string? = nil
local asks: any = nil -- AskController
local HOLD_STEP = 0.25 -- seconds between looks while the arrival waits for a wash to end
local figures: { [Model]: boolean } = {}

-- (starOnly) Puts the red mark's attribute on every visitor figure of this visit, or takes it off.
local function markAll()
	local on = SpecialRules.firstMark(
		LiveFlags.isOn,
		Players.LocalPlayer:GetAttribute(SpecialRules.FIRST_ATTRIBUTE)
	)
	for figure in figures do
		figure:SetAttribute(SpecialRules.MARK_ATTRIBUTE, if on then true else nil)
	end
end

local function isOwn(figure: Instance): boolean
	local slot = SpaLayout.slotOf()
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	return plot ~= nil and figure:IsDescendantOf(plot)
end

-- (switch spaRarer, issue 5218) The Legendary that comes after Spa Level 2 wears the visitor's star, glow and chime.
local function isLegend(figure: Instance): boolean
	return SpaRarerRules.isCat(
		LiveFlags.isOn(SpaRarerRules.FLAG),
		Players.LocalPlayer:GetAttribute(SpaRarerRules.ATTRIBUTE),
		figure:GetAttribute("CatKind")
	)
end

local function onFigure(instance: Instance)
	if
		not instance:IsA("Model")
		or not (
			isLegend(instance)
			or (
				instance:GetAttribute(SpecialRules.FIGURE_ATTRIBUTE) == true
				and LiveFlags.isOn(SpecialRules.FLAG)
			)
		)
	then
		return
	end
	-- the tag may come before the figure is parented into the plot
	task.defer(function()
		if instance.Parent == nil or not isOwn(instance) then
			return
		end
		local figure = instance :: Model
		local kind = figure:GetAttribute("CatKind")
		local again = visiting ~= nil and visiting == kind
		visiting = if type(kind) == "string" then kind else nil
		if figure:GetAttribute(SpecialRules.FIGURE_ATTRIBUTE) == true then
			figures[figure] = true -- the red first time mark is a special visitor's alone
		end
		markAll()
		figure.Destroying:Connect(function()
			figures[figure] = nil
			-- a redraw makes the new figure before the old one goes; the visit is over once none is left a moment
			task.delay(1, function()
				if next(figures) == nil then
					visiting = nil
				end
			end)
		end)
		if asks and asks.washHeld() then
			repeat
				task.wait(HOLD_STEP)
			until figure.Parent == nil or not asks.washHeld()
			if figure.Parent == nil then
				return
			end
		end
		Moments.VisitorArrived:Fire(figure, again)
	end)
end

function VisitorController.Init(controllers: { [string]: any })
	asks = controllers.AskController
end

function VisitorController.Start()
	Players.LocalPlayer:GetAttributeChangedSignal(SpecialRules.FIRST_ATTRIBUTE):Connect(markAll)
	CollectionService:GetInstanceAddedSignal(WalkRules.TAG):Connect(onFigure)
	for _, figure in CollectionService:GetTagged(WalkRules.TAG) do
		onFigure(figure)
	end
end

return VisitorController
