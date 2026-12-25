--!nocheck
-- TagOneSize (issue 4586, switch tagOneSize): the face bubble and heart bar over three waiting cats, as seen from three
-- places: right at the counter, a few steps off and from the tubs. Billboards are not drawn by the gate, so the real
-- RarityTag and CounterCard are laid out on a screen, a row for each place, as the camera would show them (places 4.2 studs apart, the
-- game's 70 degree view). Fails when any bubble or bar has another size than the rest, or touches its neighbour.
local h = ...

local Workspace = game:GetService("Workspace")

local UI = "StarterPlayer.StarterPlayerScripts.Client.UI."
local RarityTag = h.UIShim.require(UI .. "RarityTag")
local CounterCard = h.UIShim.require(UI .. "CounterCard")
local RarityMarkRules = h.UIShim.require("ReplicatedStorage.Shared.RarityMarkRules")
local CounterCardRules = h.UIShim.require("ReplicatedStorage.Shared.CounterCardRules")

local PLACES = 4.2 -- studs between two cats on the counter
local FROM = { 10, 15, 22 } -- studs from the camera
local CATS = { { "Tabby", "Common", 2 }, { "Tuxedo", "Uncommon", 3 }, { "Calico", "Rare", 1 } }

local function draw()
	h.hud(false)
	local view = Workspace.CurrentCamera.ViewportSize
	local gui = Instance.new("ScreenGui")
	gui.Name = "TagOneSize"
	gui.IgnoreGuiInset = true
	gui.Parent = game:GetService("Players").LocalPlayer.PlayerGui
	h.UI.tagOneSize = gui
	local scale = RarityMarkRules.oneScale(view.Y)
	local bar = CounterCardRules.oneBar(scale)
	local part = Instance.new("Part")
	local tagSize, barSize = nil, nil
	for row, away in FROM do
		local apart = PLACES * view.Y / (2 * math.tan(math.rad(35)) * away)
		local last = nil
		for i, cat in CATS do
			local at = view.X * 0.5 + (i - 2) * apart
			local tag = RarityTag.new(part, gui, cat[1], cat[2], cat[3], true, true)
			local tagGui = gui:FindFirstChild("RarityTag")
			local card = CounterCard.new(part, gui, nil, true)
			local cardGui = gui:FindFirstChild("CounterCard")
			card.fixed(bar)
			card.set(1 - 0.25 * i, nil)
			tag.scale(scale)
			tag.place(nil, true, bar.Y)
			local ts, bs = tagGui.Size, cardGui.Size
			if ts.X.Scale ~= 0 or bs.X.Scale ~= 0 then
				error("tagOneSize: a size in studs, so it changes with distance")
			end
			tagSize, barSize = tagSize or ts, barSize or bs
			if ts ~= tagSize or bs ~= barSize then
				error(`tagOneSize: cat {i} from {away} studs has another size`)
			end
			local half = math.max(ts.X.Offset, bs.X.Offset) / 2
			if last and at - half < last then
				error(`tagOneSize: cat {i} from {away} studs touches its neighbour`)
			end
			last = at + half
			-- where the billboards put them: the bar centred on its point, the tag SizeOffset of its heights over it
			local y = view.Y * (0.24 + 0.24 * row)
			local _, lift = RarityMarkRules.offset(nil, true, true, scale, bar.Y)
			for _, one in { { tagGui, ts, lift }, { cardGui, bs, 0 } } do
				local holder = Instance.new("Frame")
				holder.Name = `{one[1].Name}At{away}`
				holder.BackgroundTransparency = 1
				holder.AnchorPoint = Vector2.new(0.5, 0.5)
				holder.Size = one[2]
				holder.Position = UDim2.fromOffset(at, y - one[3] * one[2].Y.Offset)
				for _, child in one[1]:GetChildren() do
					child.Parent = holder
				end
				holder.Parent = gui
				one[1].Parent = nil
			end
		end
	end
end

return {
	scenes = { { "TagOneSize", draw } },
	close = function()
		local gui = h.UI.tagOneSize
		if gui then
			h.UI.tagOneSize = nil
			gui:Destroy()
		end
	end,
}
