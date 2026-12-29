--!nocheck
-- ShampooOn (issue 5159, switch shampooOn): the real Foam up coat laid on a real cat. Fails when the foam is not mint
-- with Bubble Shampoo ready, when it is not white without it or with the switch off, when the last foam that slides off
-- has another colour than the coat, or when the hand or the step's picture does not show the tub.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local FoamCoat = h.UIShim.require(CLIENT .. "Effects.FoamCoat")
local FoamDrop = h.UIShim.require(CLIENT .. "Effects.FoamDrop")
local ToolOnCat = h.UIShim.require(CLIENT .. "Spa.ToolOnCat")
local Rules = h.UIShim.require(SHARED .. "ShampooOnRules")
local SupplyRules = h.UIShim.require(SHARED .. "SupplyRules")
local player = game:GetService("Players").LocalPlayer
local assets = game:GetService("ReplicatedStorage"):WaitForChild("Assets")

local function no()
	return false
end

-- Whether every clump in the Workspace's `name` folder is mint (greener than blue and red) or none is.
local function mint(name, what)
	local holder = workspace:FindFirstChild(name)
	local green, all = 0, 0
	for _, part in if holder then holder:GetChildren() else {} do
		if part:IsA("BasePart") and part.Name ~= "CleanACat_Fx_LatherBubble" then
			all += 1
			green += if part.Color.G - part.Color.R > 0.15 then 1 else 0
		end
	end
	assert(all > 0, `shampooOn: no foam ({what})`)
	assert(green == 0 or green == all, `shampooOn: {green} of {all} clumps are mint ({what})`)
	return green == all
end

local function foam(ready, on, want, what)
	h.flag("shampooOn", on)
	player:SetAttribute(SupplyRules.READY_ATTRIBUTE, ready)
	local cat = assets:FindFirstChild("CleanACat_Cat_Muffin_Dirty_Sit"):Clone()
	cat:PivotTo(CFrame.new(0, 20, 0))
	cat.Parent = workspace
	FoamCoat.start(cat)
	h.UIShim.advance(0.5)
	FoamCoat.full(cat)
	h.UIShim.advance(2)
	assert(mint("CleanACat_Fx_FoamCoat", what) == want, `shampooOn: the coat's colour, {what}`)
	FoamDrop.drop(cat)
	assert(mint("CleanACat_FoamDrop", what) == want, `shampooOn: the last foam's colour, {what}`)
	h.UIShim.advance(2)
	local tool = ToolOnCat.modelFor("clean", "smell", no)
	assert((tool == Rules.TOOL) == want, `shampooOn: {tool} in the hand, {what}`)
	FoamCoat.clear(cat, true)
	cat:Destroy()
end

return {
	scenes = {
		{
			"ShampooOnFoam",
			function()
				for _, name in
					{
						"spaSupplies",
						"supplyStack",
						"foamCoat",
						"foamWrap",
						"foamTidy",
						"foamSplit",
					}
				do
					h.flag(name, true)
				end
				local before = player:GetAttribute(SupplyRules.READY_ATTRIBUTE)
				local both = `{SupplyRules.SHAMPOO},{SupplyRules.SOAP}`
				foam(both, true, true, "shampoo on")
				foam(SupplyRules.SOAP, true, false, "only soap on")
				-- (dev's switch state pins it on: --devstate)
				if
					game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_shampooOn") == nil
				then
					foam(both, false, false, "switch off")
				end
				player:SetAttribute(SupplyRules.READY_ATTRIBUTE, both)
				h.flag("shampooOn", true)
				-- drawn: the wash's step list with the tub's picture
				h.hud(true)
				for _, name in { "washChecklist", "kidWords", "oneList", "washMeter" } do
					h.flag(name, true)
				end
				h.UI.setWashPlan({ "bath" })
				h.UI.setWashStage("bath")
				h.UI.setWashMeter(0.4, "lather")
				h.UIShim.advance(0.5)
				player:SetAttribute(SupplyRules.READY_ATTRIBUTE, before)
			end,
		},
	},
}
