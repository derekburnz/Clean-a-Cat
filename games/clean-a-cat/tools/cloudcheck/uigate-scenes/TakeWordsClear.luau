--!nocheck
-- TakeWordsClear (issue 5019, switch takeWordsClear): the words by the big first arrow, "Take the Epic cat", with the
-- cat at many spots of the screen, as the camera of a new player at the tub may have it. Drawn by the game's own
-- FirstTakeController; the idle card by UI/StuckPointer. Each scene fails (a script error) on a miss.
--   TakeWordsCoin  they never lie on the coin pill, its picture included
--   TakeWordsCard  they never lie on the idle card while it is up, and are not simply gone
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local StuckPointer = h.UIShim.require(CLIENT .. "UI.StuckPointer")
local EpicRules = h.UIShim.require(SHARED .. "FirstEpicRules")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local GuideViewRules = h.UIShim.require(SHARED .. "GuideViewRules")
local Rules = h.UIShim.require(SHARED .. "FirstTakeRules")
local player = game:GetService("Players").LocalPlayer

local EDGE = 3 -- px: the words' own outline
local TO_DO = {
	can = function()
		return true
	end,
	done = function()
		return false
	end,
}

local cat, feet, started = nil, nil, false

local function start()
	-- set straight: at the dev sizes h.flag keeps a pinned switch on
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_takeNoWords", false) -- these words are what it measures
	h.UIShim.setProjecting(true)
	h.hud(true)
	h.UI.closeAll()
	for _, name in
		{
			"hudQuick",
			"firstPointer",
			"arrowClear",
			"stuckPointer",
			"stuckClear",
			Rules.FLAG,
			Rules.UNDER_FLAG,
			Rules.WORDS_FLAG,
			EpicRules.FLAG,
		}
	do
		h.flag(name, true)
	end
	h.flag("doorLead", false)
	h.UI.setWashStage(nil)
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 1, 0, false, 3))
	StuckPointer.build(player:WaitForChild("PlayerGui"), function() end)
	StuckPointer.hide()
	local cam = workspace.CurrentCamera
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 9, 12), Vector3.new(0, 4, -8))
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = CFrame.new(0, 3, 24)
	root.Parent = model
	model.Parent = workspace
	feet = { model = model, was = player.Character }
	player.Character = model
	cat = Vector3.new(0, 3.4, -16)
	if not started then
		started = true
		local controller = h.UIShim.require(CLIENT .. "Controllers.FirstTakeController")
		controller.Init({ CarryController = {
			takePoint = function()
				return cat
			end,
		} })
		controller.Start()
	end
	player:SetAttribute(EpicRules.ATTRIBUTE, EpicRules.KIND)
	player:SetAttribute("CarryKind", EpicRules.KIND)
	player:SetAttribute("MetSteps", "")
	player:SetAttribute("CarryCat", "door")
	h.UIShim.advance(1)
end

local function pieces()
	local layer = player.PlayerGui:FindFirstChild("CleanACat_FirstTake")
	return layer:FindFirstChild("Arrow"), layer:FindFirstChild("Words")
end

local function cross(a, b)
	local a1, a2 =
		a.AbsolutePosition - Vector2.one * EDGE,
		a.AbsolutePosition + a.AbsoluteSize + Vector2.one * EDGE
	local b1, b2 = b.AbsolutePosition, b.AbsolutePosition + b.AbsoluteSize
	return math.min(a2.X, b2.X) > math.max(a1.X, b1.X)
		and math.min(a2.Y, b2.Y) > math.max(a1.Y, b1.Y)
end

-- Walks the cat over `spots`: at how many the arrow shows, the words with it, on two lines, and lie on `thing`
local function sweep(thing, spots)
	local seen = { arrow = 0, words = 0, two = 0, on = 0, spot = nil }
	for _, spot in spots do
		cat = spot
		h.UIShim.advance(0.15)
		local arrow, words = pieces()
		seen.arrow += if arrow.Visible then 1 else 0
		if words.Visible then
			seen.words += 1
			local two = string.find(words.Say.Text, "\n", 1, true) ~= nil
			seen.two += if two then 1 else 0
			if cross(words, thing) then
				seen.on += 1
			elseif seen.spot == nil or two then
				seen.spot = cat
			end
		end
	end
	return seen
end

local function everywhere()
	local out = {}
	for x = -21, 21, 6 do
		for y = -8, 12, 4 do
			table.insert(out, Vector3.new(x, y, -16))
		end
	end
	return out
end

-- Spots with the arrow's tip a little under `icon`'s height and left of it, where the words right of the arrow reach it
local function leftOf(icon)
	local cam = workspace.CurrentCamera
	local inset = game:GetService("GuiService"):GetGuiInset().Y
	local middle = icon.AbsolutePosition + icon.AbsoluteSize / 2
	local out = {}
	for off = 80, 320, 60 do
		for _, under in { 10, 25, 40, 55 } do
			local best, near = nil, math.huge
			for x = 0, 34, 0.5 do
				for y = 0, 24, 0.5 do
					local at = cam:WorldToViewportPoint(Vector3.new(x, y + Rules.UP, -16))
					local miss = math.abs(at.X - middle.X + off)
						+ math.abs(at.Y - inset - middle.Y - under)
					if miss < near then
						best, near = Vector3.new(x, y, -16), miss
					end
				end
			end
			table.insert(out, best)
		end
	end
	return out
end

-- `mayHide`: with dev's switches the paid offers stand beside the coins, where the arrow itself does not go. `share`: of the arrow's spots, the least that must have the words too
local function judge(seen, what, share, mayHide)
	local said = `{seen.on} of {seen.words} spots; arrow at {seen.arrow}, two lines at {seen.two}`
	if seen.on > 0 then
		error(`takeWordsClear: the words lie on {what} at {said}`, 0)
	end
	if seen.arrow == 0 and mayHide then
		return
	end
	if seen.words == 0 or seen.words < seen.arrow * share then
		error(`takeWordsClear: the words are away beside {what}: {said}`, 0)
	end
	cat = seen.spot -- for the picture
	h.UIShim.advance(0.6)
end

return {
	scenes = {
		{
			"TakeWordsCoin",
			function()
				start()
				local icon = player.PlayerGui.HUD:FindFirstChild("CoinIcon", true)
				judge(sweep(icon, leftOf(icon)), "the coin picture", 0.5, true)
			end,
		},
		{
			"TakeWordsCard",
			function()
				start()
				StuckPointer.show(nil, { text = "Wash 2 cats", picture = "Helpers" }, TO_DO)
				h.UIShim.advance(0.6)
				local card = player.PlayerGui.StuckPointer:FindFirstChild("Card")
				judge(sweep(card, everywhere()), "the idle card", 0.25) -- a phone has less room beside it
			end,
		},
	},
	close = function()
		if feet == nil then
			return
		end
		StuckPointer.hide()
		for _, name in { "CarryCat", "CarryKind", "MetSteps", EpicRules.ATTRIBUTE } do
			player:SetAttribute(name, nil)
		end
		h.UIShim.advance(0.2)
		player.Character = feet.was
		feet.model:Destroy()
		feet = nil
		h.UI.setGuide(nil)
		h.UIShim.setProjecting(false)
	end,
}
