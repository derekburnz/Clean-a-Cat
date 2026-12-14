--!strict
-- IndexWindowController: feeds the Cat Index window (UI/CatIndex, switch catIndexWindow, #238) from IndexController's
-- stamps and the star tier the server mirrors onto the player. New! marks the cats washed for the first time since
-- the window last closed, for this session only (the first index the server sends at join marks nothing).
-- (switch indexMilestones, issue 1505) It also shows the Index milestones, and a tap on a reached one's Claim pill
-- asks the server (RequestClaimIndex), which checks the milestone and pays it; this side never decides one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local IndexMilestones = require(Shared:WaitForChild("IndexMilestones"))
local IndexRules = require(Shared:WaitForChild("IndexRules"))
local IndexViewRules = require(Shared:WaitForChild("IndexViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local CatIndex = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("CatIndex"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local IndexWindowController = {}

local index: any = nil
local last: { [string]: IndexRules.Entry }? = nil
local newCats: { [string]: boolean } = {}

local function tier(): number
	return CatRules.cleanTier(Players.LocalPlayer:GetAttribute(CatRules.TIER_ATTRIBUTE))
end

local function show()
	local entries: { [string]: IndexRules.Entry } = if index then index.entries else {}
	-- (switch doorSign) the built Spa Sign's share, set by the server's CatalogueService
	local rarer = CatRules.cleanRarer(Players.LocalPlayer:GetAttribute(CatRules.RARER_ATTRIBUTE))
	UI.setIndex(entries, newCats, tier(), rarer)
	-- (hiddenMarks, issue 3094) the cats whose hidden mark was found, for the detail's Mark stamp
	CatIndex.setMarks(if index then index.marks else {})
	if LiveFlags.isOn(IndexMilestones.FLAG) then
		local claims: { [string]: boolean } = if index then index.claims else {}
		local crate = CrateRules.goodName(LiveFlags.isOn)
		UI.setIndexMilestones(
			IndexMilestones.rows(entries, claims, CatRules.roster(), crate),
			IndexMilestones.bonusLines(claims)
		)
	else
		UI.setIndexMilestones({}, {})
	end
end

function IndexWindowController.Init(controllers: { [string]: any })
	index = controllers.IndexController
end

function IndexWindowController.Start()
	if index then
		index.changed:Connect(function()
			local now: { [string]: IndexRules.Entry } = index.entries
			local before = last
			if before ~= nil then
				for _, cat in IndexViewRules.newlyWashed(before, now) do
					newCats[cat] = true
				end
			end
			last = table.clone(now)
			show()
		end)
	end
	UI.onIndexClosed(function()
		newCats = {}
		show()
	end)
	UI.onIndexClaim(function(key: string)
		if LiveFlags.isOn(IndexMilestones.FLAG) then
			Remotes.event(IndexMilestones.REMOTE):FireServer(key)
		end
	end)
	-- (claimAll, issue 2549) the banner's Claim all: the server pays every step reached and not claimed
	CatIndex.onClaimAll(function()
		if LiveFlags.isOn(IndexMilestones.FLAG) and LiveFlags.isOn(ClaimAllRules.FLAG) then
			Remotes.event(ClaimAllRules.REMOTE):FireServer("index")
		end
	end)
	-- (indexSpecial, issue 1743) its two switches change the steps and what they pay
	for _, flag in
		{ IndexMilestones.FLAG, IndexMilestones.SPECIAL_FLAG, IndexMilestones.VISITORS_FLAG }
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(show)
	end
	Players.LocalPlayer:GetAttributeChangedSignal(CatRules.TIER_ATTRIBUTE):Connect(show)
	Players.LocalPlayer:GetAttributeChangedSignal(CatRules.RARER_ATTRIBUTE):Connect(show)
	show()
end

return IndexWindowController
