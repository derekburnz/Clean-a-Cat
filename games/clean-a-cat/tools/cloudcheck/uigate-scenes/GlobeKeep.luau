--!nocheck
-- GlobeKeep (switch globeKeep, issue 4287): the Snow Globe window keeps its drawing between opens. The scene fails (a
-- script error) when a second open or a look at the odds builds any piece again, when a change builds more than the
-- card it shows on, when a tap on a kept card does nothing, when a page does not come up at its top, or when what is
-- kept differs in words, place or size from a window drawn fresh.
local h = ...

local CARDS = { "Top", "Roll_1", "Roll_5", "Roll_10", "ShardsRow", "SureRow" }

local function globe()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GachaWindow")
end

local function set(bells, shards, sureIn)
	local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
	h.UI.setGacha(true, {
		bells = tostring(bells),
		sure = GachaViewRules.sureText(sureIn),
		shards = tostring(shards),
		rolls = GachaViewRules.rolls(bells),
		featured = GachaViewRules.featured({ "LitTree" }, shards),
		results = {},
	})
	h.UIShim.advance(0.3)
end

local function holder()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if
			piece.Name == "Globe"
			and piece.Parent
			and piece:FindFirstChildWhichIsA("ScrollingFrame", true)
		then
			return piece
		end
	end
	error("GlobeKeep: no Snow Globe drawing")
end

local function pieces()
	local from, out = holder(), {}
	for _, name in CARDS do
		out[name] = from:FindFirstChild(name, true)
	end
	return out
end

local function same(before, after, changed, when)
	for _, name in CARDS do
		if after[name] == nil then
			error(`GlobeKeep: {when}: no {name}`)
		end
		local kept = before[name] == after[name]
		if changed[name] and kept then
			error(`GlobeKeep: {when}: {name} was not drawn again`)
		elseif not changed[name] and not kept then
			error(`GlobeKeep: {when}: {name} was built again`)
		end
	end
end

-- every shown piece under `from` with its words, place and size, sorted
local function look(from)
	local lines = {}
	local function walk(parent)
		for _, piece in parent:GetChildren() do
			if piece:IsA("GuiObject") and piece.Visible then
				if piece.Name ~= "RollsPage" and piece.Name ~= "OddsPage" then
					local text = if piece:IsA("TextLabel") then piece.Text else ""
					local at, size = piece.AbsolutePosition, piece.AbsoluteSize
					table.insert(
						lines,
						string.format(
							"%s:%s:%s:%.1f,%.1f:%.1f,%.1f",
							piece.ClassName,
							piece.Name,
							text,
							at.X,
							at.Y,
							size.X,
							size.Y
						)
					)
				end
				walk(piece)
			end
		end
	end
	walk(from)
	table.sort(lines)
	return lines
end

local function alike(kept, fresh, page)
	if #kept ~= #fresh then
		error(`GlobeKeep: {page}: {#kept} pieces kept, {#fresh} drawn fresh`)
	end
	for index, line in kept do
		if line ~= fresh[index] then
			error(`GlobeKeep: {page}: kept "{line}", fresh "{fresh[index]}"`)
		end
	end
end

local function lists()
	local out = {}
	for _, piece in holder():GetDescendants() do
		if piece:IsA("ScrollingFrame") then
			table.insert(out, piece)
		end
	end
	return out
end

local function reopen()
	h.UI.close("SnowGlobe")
	h.UIShim.advance(0.5)
	h.UI.open("SnowGlobe")
	h.UIShim.advance(1)
end

return {
	scenes = {
		{
			"GlobeKeep",
			function()
				h.flag("christmasEvent", true)
				h.flag("eventGacha", true)
				h.flag("eventClear", true)
				h.flag("globeTidy", true)
				h.flag("globeKeep", true)
				-- as on dev: without it the chances step down to fit Roblox's largest text, in no set order
				h.flag("bigTextRows", true)
				h.allButtons(true)
				h.UI.setWashStage(nil)
				set(1240, 45, 7)
				h.UI.open("SnowGlobe")
				h.UIShim.advance(1)
				local first = pieces()

				for _, list in lists() do
					list.CanvasPosition = Vector2.new(0, 40)
				end
				reopen()
				same(first, pieces(), {}, "on a second open")
				for _, list in lists() do
					if list.CanvasPosition.Y ~= 0 then
						error("GlobeKeep: a second open came up scrolled down")
					end
				end

				globe().showOdds(true)
				h.UIShim.advance(0.3)
				local odds = look(holder())
				globe().showOdds(false)
				h.UIShim.advance(0.3)
				same(first, pieces(), {}, "after a look at the odds")

				set(1250, 45, 7)
				local gained = pieces()
				same(first, gained, { Top = true }, "after a bell gain")
				set(1250, 45, 6)
				local rolled = pieces()
				same(gained, rolled, { SureRow = true }, "after the pity moved")
				set(1250, 145, 6)
				local richer = pieces()
				same(rolled, richer, { ShardsRow = true }, "after a shard gain")

				-- a first tap on a shard price shows the tick, and the tick goes when the window is shut
				globe().arm("shardWreath")
				globe().arm("roll5")
				h.UIShim.advance(0.3)
				if pieces().Roll_5:FindFirstChild("Sure") == nil then
					error("GlobeKeep: a tapped price shows no tick")
				end
				reopen()
				if pieces().Roll_5:FindFirstChild("Sure") then
					error("GlobeKeep: a tick was kept over a close")
				end

				-- the same pages drawn fresh (dev's switch state pins the switch on: then both are kept)
				local kept = look(holder())
				h.flag("globeKeep", false)
				globe().refresh()
				h.UIShim.advance(0.5)
				alike(kept, look(holder()), "the rolls")
				globe().showOdds(true)
				h.UIShim.advance(0.5)
				alike(odds, look(holder()), "the odds")
				globe().showOdds(false)
				h.flag("globeKeep", true)
				globe().refresh()
				h.UIShim.advance(0.5)
			end,
		},
	},
	close = function()
		globe().showOdds(false)
		h.UI.close("SnowGlobe")
		h.flag("bigTextRows", false)
		h.flag("globeKeep", false)
		h.flag("globeTidy", false)
		h.flag("eventClear", false)
		h.flag("eventGacha", false)
		h.flag("christmasEvent", false)
	end,
}
