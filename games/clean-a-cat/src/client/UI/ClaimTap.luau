--!strict
-- ClaimTap: when the player last tapped a Claim or Claim all button (issue 2568, switch rewardBurst), so the notice the
-- server sends back shows as the lively reward pop (RewardBurstRules.isClaim). Every claim button in the game is named
-- "Claim" or "ClaimAll" (check-in, Play gifts, achievements, Cat Index, CatPass, quests, the hotel); where the name sits
-- on a pill inside a pressable card (CatPass), the card is the button watched. It only listens: a tap still goes to
-- the button's own handler, and the server alone decides whether anything was claimed.
--
--   ClaimTap.start(playerGui)   once; watches every Claim button that appears
--   ClaimTap.ago() -> number    seconds since the last tap on one (math.huge when none)
local ClaimTap = {}

local NAMES: { [string]: boolean } = { Claim = true, ClaimAll = true }

local tappedAt = -math.huge
local watched: { [GuiButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local started = false

local function watch(object: Instance)
	if not NAMES[object.Name] then
		return
	end
	local button: GuiButton? = if object:IsA("GuiButton")
		then object :: GuiButton
		else object:FindFirstAncestorWhichIsA("GuiButton") :: GuiButton?
	if button == nil or watched[button] then
		return
	end
	watched[button] = true
	button.Activated:Connect(function()
		tappedAt = os.clock()
	end)
end

function ClaimTap.start(playerGui: Instance)
	if started then
		return
	end
	started = true
	for _, object in playerGui:GetDescendants() do
		watch(object)
	end
	playerGui.DescendantAdded:Connect(watch)
end

function ClaimTap.ago(): number
	if tappedAt == -math.huge then
		return math.huge
	end
	return os.clock() - tappedAt
end

return ClaimTap
