--!strict
-- IndexWindowController: feeds the Cat Index window (UI/CatIndex, switch catIndexWindow, #238) from IndexController's
-- stamps and the star tier the server mirrors onto the player. New! marks the cats washed for the first time since
-- the window last closed, for this session only (the first index the server sends at join marks nothing).
-- (switch indexMilestones, issue 1505) It also shows the Index milestones, and a tap on a reached one's Claim pill
-- asks the server (RequestClaimIndex), which checks the milestone and pays it; this side never decides one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BedCatRules = require(Shared:WaitForChild("BedCatRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local DayRules = require(Shared:WaitForChild("DayRules"))
local IndexMilestones = require(Shared:WaitForChild("IndexMilestones"))
local IndexRules = require(Shared:WaitForChild("IndexRules"))
local IndexTabRules = require(Shared:WaitForChild("IndexTabRules"))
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

-- (switch washGlideAll, issue 3167) Sync's round 3 timing run saw a 230 to 254 ms hitch at the photo in 4 of 5 washes;
-- the one without was the only cat already in the Index. A new stamp sends the whole Index (CatIndex), and drawing it
-- rebuilds every card of the Cat Index and the tabbed Index several times over (set, marks, milestones), with the
-- window shut, in the photo's frame. With the switch on, a change while neither window shows only marks the Index
-- stale; it is drawn when one of them opens. The side button's mark (MoreArrowController) still updates at once.
local GLIDE_ALL = "washGlideAll"
local INDEX_WINDOWS = { "CatIndex", "IndexTabs" }
local stale = false
local watching = false

local function show()
	stale = false
	local entries: { [string]: IndexRules.Entry } = if index then index.entries else {}
	-- (switch doorSign) the built Spa Sign's share, set by the server's CatalogueService
	local rarer = CatRules.cleanRarer(Players.LocalPlayer:GetAttribute(CatRules.RARER_ATTRIBUTE))
	-- (indexOdds, issue 4464) Lucky Day or a live event's rare rush, as the server rolls it and the queue shows it
	local rush: number? = nil
	if LiveFlags.isOn(IndexTabRules.ODDS_FLAG) then
		rush = DayRules.rush(
			ReplicatedStorage:GetAttribute(DayRules.ATTRIBUTE),
			ReplicatedStorage:GetAttribute(CatRules.RUSH_ATTRIBUTE)
		)
	end
	UI.setIndex(entries, newCats, tier(), rarer, rush)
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

-- Draws now, or (washGlideAll) marks the Index stale while neither of its windows shows.
local function showWhenSeen()
	if not LiveFlags.isOn(GLIDE_ALL) then
		show()
		return
	end
	local frames: { Frame } = {}
	for _, name in INDEX_WINDOWS do
		local frame = UI.windowFrame(name)
		if frame then
			if frame.Visible then
				show()
				return
			end
			table.insert(frames, frame)
		end
	end
	if #frames == 0 then
		show() -- the windows are not built yet: nothing to wait for
		return
	end
	stale = true
	if watching then
		return
	end
	watching = true
	for _, frame in frames do
		frame:GetPropertyChangedSignal("Visible"):Connect(function()
			if frame.Visible and stale then
				show()
			end
		end)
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
			showWhenSeen()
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
	local function claimAll()
		if LiveFlags.isOn(IndexMilestones.FLAG) and LiveFlags.isOn(ClaimAllRules.FLAG) then
			Remotes.event(ClaimAllRules.REMOTE):FireServer("index")
		end
	end
	CatIndex.onClaimAll(claimAll)
	-- (claimAllMiddle, issue 3512) the tabbed Index's Claim all under the tabs
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("IndexTabs")).onClaimAll(claimAll)
	-- (bedCat, issue 5185) a washed cat put on the spa's bed, or Suds brought back: the server decides
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("BedCatRow")).onPut(
		function(cat: string)
			Remotes.event(BedCatRules.REMOTE):FireServer(cat)
		end
	)
	-- (indexSpecial, issue 1743) its two switches change the steps and what they pay
	for _, flag in
		{
			IndexMilestones.FLAG,
			IndexMilestones.SPECIAL_FLAG,
			IndexMilestones.VISITORS_FLAG,
			IndexMilestones.EARLY_FLAG, -- (indexEarly) the first easy steps
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(show)
	end
	-- (indexOdds) the chances change as a day event or a rare rush starts and ends
	for _, name in { DayRules.ATTRIBUTE, CatRules.RUSH_ATTRIBUTE } do
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(function()
			if LiveFlags.isOn(IndexTabRules.ODDS_FLAG) then
				showWhenSeen()
			end
		end)
	end
	Players.LocalPlayer:GetAttributeChangedSignal(CatRules.TIER_ATTRIBUTE):Connect(show)
	Players.LocalPlayer:GetAttributeChangedSignal(CatRules.RARER_ATTRIBUTE):Connect(show)
	show()
end

return IndexWindowController
