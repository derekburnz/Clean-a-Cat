--!nocheck
-- BubbleVeil (issue 4179, switch bubbleVeil; Derek 2026-12-23: "fix the animation quick screen when starting cat wash
-- minigame not just the plain blue screen for a second"): the cover over the way into and out of the wash view as
-- soap bubbles. Fails (a script error, which the gate counts) when
--   * the cover is short of the screen at any edge, or a pixel of the screen is under no bubble while it holds
--   * the swap under it runs before the cover is full, more than once, or never
--   * anything of it is left once it has fallen, or it falls later than the plain veil would
--   * Reduced Motion moves a bubble
--   * WashGlide.veil does not hand over with the switch on, or does with it off
local h = ...

local EFFECTS = "StarterPlayer.StarterPlayerScripts.Client.Effects."
local BubbleVeil = h.UIShim.require(EFFECTS .. "BubbleVeil")
local WashGlide = h.UIShim.require(EFFECTS .. "WashGlide")
local Comfort = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Comfort")
local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")

local function fail(what)
	error("bubbleVeil: " .. what, 0)
end

local function playerGui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function cover()
	return playerGui():FindFirstChild(BubbleVeil.GUI)
end

local function bubblesOf(gui)
	local found = {}
	for _, child in gui:GetChildren() do
		if child.Name == "Bubble" then
			table.insert(found, child)
		end
	end
	return found
end

-- the veil's fill reaches every edge, the notch strips too (as NotchCovers)
local function mustFill(piece)
	if piece == nil then
		fail("no fill to measure")
	end
	local width, height, inset = h.UIShim.screen()
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	local top = at.Y + inset
	local short = math.max(at.X, top, width - (at.X + size.X), height - (top + size.Y))
	if short > 0.5 then
		fail(`the fill stops {math.floor(short + 0.5)} px short of the screen edge`)
	end
end

-- every point of a grid over the screen is inside a drawn bubble
local function mustCover(gui)
	local width, height, inset = h.UIShim.screen()
	local bubbles = bubblesOf(gui)
	if #bubbles ~= BubbleVeil.COLUMNS * BubbleVeil.ROWS then
		fail(`{#bubbles} bubbles drawn`)
	end
	for ix = 0, 24 do
		for iy = 0, 16 do
			local x, y = ix / 24 * width, iy / 16 * height
			local under = false
			for _, bubble in bubbles do
				local at, size = bubble.AbsolutePosition, bubble.AbsoluteSize
				local dx = x - (at.X + size.X / 2)
				local dy = y - (at.Y + inset + size.Y / 2)
				local reach = size.X / 2 + 1
				if dx * dx + dy * dy <= reach * reach then
					under = true
					break
				end
			end
			if not under then
				fail(
					`no bubble over the point {math.floor(x)}, {math.floor(y)} while the cover holds`
				)
			end
		end
	end
end

-- Plays one veil that is full at `at` and held `hold` seconds by the room; checks it along the way.
local function playThrough(at, hold, still)
	local calls = 0
	local isReady = false
	BubbleVeil.play(at, function()
		return isReady
	end, function()
		calls += 1
	end, WashGlide.MAX_WAIT, WashGlide.VEIL_OUT)
	h.UIShim.advance(at / 2)
	local gui = cover()
	if gui == nil then
		fail("no cover on the screen half way up")
	end
	if calls ~= 0 then
		fail("the swap ran before the cover was full")
	end
	local before = {}
	for index, bubble in bubblesOf(gui) do
		before[index] = bubble.AbsoluteSize.X
	end
	h.UIShim.advance(at / 2 + hold / 2)
	if calls ~= 0 then
		fail("the swap ran while the room was not ready")
	end
	mustFill(gui:FindFirstChild("Veil"))
	mustCover(gui)
	if gui.Veil.BackgroundTransparency > 0.01 then
		fail("the fill behind the bubbles is see-through while the cover holds")
	end
	if still then
		for index, bubble in bubblesOf(gui) do
			if math.abs(bubble.AbsoluteSize.X - before[index]) > 0.5 then
				fail("a bubble changed size under Reduced Motion")
			end
		end
	end
	isReady = true
	h.UIShim.advance(hold / 2 + 0.05)
	if calls ~= 1 then
		fail(`the swap ran {calls} times once the room was ready`)
	end
	h.UIShim.advance(WashGlide.VEIL_OUT + 0.05)
	if cover() ~= nil then
		fail("the cover is still there after the plain veil's fall")
	end
	if calls ~= 1 then
		fail(`the swap ran {calls} times in all`)
	end
end

return {
	scenes = {
		{
			"BubbleVeilCovers",
			function()
				h.hud(true)
				playThrough(WashGlide.SECONDS, 0.2, false)
				-- the shortest veil the wash asks for (a cut under the veil)
				playThrough(WashGlide.VEIL_IN, 0.1, false)
				-- a room that is never ready: the swap still runs, MAX_WAIT late at most
				local calls = 0
				BubbleVeil.play(WashGlide.VEIL_IN, function()
					return false
				end, function()
					calls += 1
				end, WashGlide.MAX_WAIT, WashGlide.VEIL_OUT)
				h.UIShim.advance(WashGlide.VEIL_IN + WashGlide.MAX_WAIT + WashGlide.VEIL_OUT + 0.15)
				if calls ~= 1 or cover() ~= nil then
					fail("a room that is never ready held the cover up")
				end
			end,
		},
		{
			"BubbleVeilStill",
			function()
				h.hud(true)
				Comfort.setChoices(true, true)
				local ok, problem = pcall(playThrough, WashGlide.VEIL_IN, 0.2, true)
				Comfort.setChoices(false, false)
				if not ok then
					error(problem, 0)
				end
			end,
		},
		{
			"BubbleVeilSwitch",
			function()
				h.hud(true)
				h.flag(BubbleVeil.FLAG, true)
				local calls = 0
				WashGlide.veil(WashGlide.VEIL_IN, function()
					return true
				end, function()
					calls += 1
				end)
				h.UIShim.advance(WashGlide.VEIL_IN / 2)
				if cover() == nil or playerGui():FindFirstChild("CleanACat_Fx_WashGlide") then
					fail("WashGlide.veil did not hand over to the bubbles with the switch on")
				end
				h.UIShim.advance(WashGlide.VEIL_IN + WashGlide.VEIL_OUT + 0.15)
				if calls ~= 1 or cover() ~= nil then
					fail("the handed over veil did not finish")
				end
				h.flag(BubbleVeil.FLAG, false)
				if LiveFlags.isOn(BubbleVeil.FLAG) then
					return -- a dev size pins the switches dev has on: the off state cannot be shown there
				end
				WashGlide.veil(WashGlide.VEIL_IN, function()
					return true
				end, function() end)
				h.UIShim.advance(WashGlide.VEIL_IN / 2)
				if
					cover() ~= nil
					or playerGui():FindFirstChild("CleanACat_Fx_WashGlide") == nil
				then
					fail("the plain veil is gone with the switch off")
				end
				h.UIShim.advance(WashGlide.VEIL_IN + WashGlide.VEIL_OUT + 0.15)
			end,
		},
	},
}
