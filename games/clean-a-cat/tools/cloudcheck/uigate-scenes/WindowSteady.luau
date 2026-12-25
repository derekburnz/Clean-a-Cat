--!nocheck
-- WindowSteady (issues 3280 and 3322, switches windowSteady and tabFade; Derek's phone test on dev 2026-12-16: "the ui
-- is resizing/stretching a bit inside the group rewards/like menu", "the advent calendar menu was resizing when
-- claiming stuff", "settings menu also resizing on certain toggles clicked", "on switching between tabs in menus like
-- looks/pets screen feels like it flashes a little").
--   WindowSteadyPop*: a window placed while it still pops in (Motion.popIn, 85 % to full size) keeps one scale, one
--   place and one height for every list from the first frame to the settled one.
--   WindowSteadyPopPetsTimes: the same for 24 opens of Pets on a short phone, each at another moment, all ending at
--   one height (issue 3868).
--   WindowSteadyRedraw*: a window that draws itself again while open (a toggle, a claim) has every list back at the
--   height it had before, in the same frame.
--   TabFade*: a tab tap does not pop the window in again, and the new tab's body fades in and the covers go.
-- Each fails with a script error; a window this size or switch state does not have is left out.
local h = ...

local ON = {
	"springUi",
	"windowFit",
	"windowCentre",
	"windowBig",
	"windowRoom",
	"tabRowStill",
	"tabRowWide",
	"tabRowFirst",
	"tabFrame",
	"tabFrameFirst",
	"windowSteady",
	"tabFade",
}

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

-- the open window `name`'s layer, or nil
local function layerOf(name)
	for _, piece in gui():GetDescendants() do
		if
			piece.Name == name
			and piece:IsA("GuiObject")
			and piece.Visible
			and piece:FindFirstChild("Holder")
			and piece:FindFirstChild("Card", true)
		then
			return piece
		end
	end
	return nil
end

-- what placement decided for the open window `name`, in design numbers (none of them changes with the pop): its
-- scale, the card's place, least height and width, and every list's height in its body; with how far each may differ
-- between two frames. The card's place follows what it holds, and words drawn smaller under the pop round to whole
-- screen px, so it may move by under a screen px (Gift: 253.6 to 254.3 design px tall), and the group frame's least
-- height is a whole number floored from such a height (tabFrame), so it may differ by 1 (Settings 413 then 414 once
-- the tabs settle, after earlier scenes left their heights). The lists may not move at all (issue 3868: Pets at
-- 705 x 338 moved by 1 to 3).
local function placed(name)
	local layer = layerOf(name)
	if layer == nil then
		return nil
	end
	local holder = layer:FindFirstChild("Holder")
	local card = holder and holder:FindFirstChild("Card")
	local scale = holder and holder:FindFirstChild("WindowScale")
	if card == nil or scale == nil then
		return nil
	end
	local parts = {
		{ "scale", scale.Scale, 0.001 },
		{ "at", card.Position.Y.Offset, 4 }, -- words held at Roblox's largest text settle one frame in, 3 px
		{ "min", card.Size.Y.Offset, 1 },
		{ "w", card.Size.X.Offset, 0.5 },
	}
	local body = card:FindFirstChild("Body", true)
	if body then
		local lists = {}
		for _, item in body:GetDescendants() do
			if item:IsA("ScrollingFrame") and item.Visible and item.Size.Y.Scale == 0 then
				table.insert(lists, { item.Name, item.Size.Y.Offset, 0.5 })
			end
		end
		table.sort(lists, function(a, b)
			return a[1] < b[1]
		end)
		for _, one in lists do
			table.insert(parts, one)
		end
	end
	return parts
end

local function words(parts)
	local out = {}
	for _, p in parts do
		table.insert(out, string.format("%s %.3g", p[1], p[2]))
	end
	return table.concat(out, ", ")
end

-- true when `a` and `b` name the same numbers and each is within its slack
local function same(a, b)
	if #a ~= #b then
		return false
	end
	for i, p in a do
		if p[1] ~= b[i][1] or math.abs(p[2] - b[i][2]) > p[3] then
			return false
		end
	end
	return true
end

-- opens `name` (after `before`, if given, run inside the scene) and fails when what placement decided changes while
-- the window pops in
local function pop(name, before)
	for _, flag in ON do
		h.flag(flag, true)
	end
	h.UI.closeAll()
	h.UIShim.advance(1.5)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	if before then
		before()
	end
	h.UI.open(name)
	local seen = {}
	for _, step in { 0.02, 0.03, 0.05, 0.1, 0.2, 1 } do
		h.UIShim.advance(step)
		local now = placed(name)
		if now == nil then
			return -- this size or state has no such window
		end
		table.insert(seen, now)
	end
	for i = 1, #seen - 1 do
		if not same(seen[i], seen[#seen]) then
			local all = {}
			for _, one in seen do
				table.insert(all, words(one))
			end
			error(`windowSteady: {name} moved while it popped in: {table.concat(all, " | ")}`)
		end
	end
end

-- with `name` open and settled, `redraw()` draws it again; its lists must be back at their height in that frame
local function redraw(name, again, before)
	for _, flag in ON do
		h.flag(flag, true)
	end
	h.UI.closeAll()
	h.UIShim.advance(1.5)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	if before then
		before()
	end
	h.UI.open(name)
	h.UIShim.advance(0.5)
	-- one redraw first: a window built before this scene turned the switches on (windowBig's width) draws with them
	-- only on its next redraw, so the settled state is the one after a redraw
	again()
	h.UIShim.advance(1.5)
	local settled = placed(name)
	if settled == nil then
		return
	end
	again()
	h.UIShim.advance(0.02)
	local first = placed(name)
	h.UIShim.advance(1)
	local last = placed(name)
	if not same(first, settled) or not same(last, settled) then
		error(`windowSteady: {name} changed on a redraw: {words(settled)} | {words(first)} | {words(last)}`)
	end
end

local function settingsCard()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Settings")
end

local function gift()
	h.flag("giftStand", true)
	h.flag("pets", true)
	h.flag("freeRewards", true)
	h.flag("groupVerify", true)
	h.UI.setGift({
		lit = true,
		favourite = false,
		group = false,
		claimed = false,
		free = {
			likeAsked = false,
			likeIn = 0,
			likeClaimed = false,
			played = 1900,
			playClaimed = false,
		},
		verify = "",
		coinsPaid = false,
	})
end

-- the tab tap from `from` to `to`: the new window is not popped in again, and the body fade's covers come and go
local function fade(from, to)
	for _, flag in ON do
		h.flag(flag, true)
	end
	-- only a tab tap: `from` and `to` in one tab group at this size and switch state (Pets and Looks are a group only
	-- with the switches that build that group on)
	local groupOf = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").groupOf
	if groupOf == nil or groupOf(from) == nil or groupOf(from) ~= groupOf(to) then
		return
	end
	h.UI.closeAll()
	h.UIShim.advance(1.5)
	h.UI.open(from)
	h.UIShim.advance(1)
	if layerOf(from) == nil then
		return
	end
	h.UI.open(to)
	local layer = layerOf(to)
	if layer == nil then
		return
	end
	local motion = layer:FindFirstChild("MotionScale")
	if motion and math.abs(motion.Scale - 1) > 0.001 then
		error(`tabFade: {to} popped in again on a tab tap from {from} (scale {motion.Scale})`)
	end
	local card = layer:FindFirstChild("Card", true)
	local covers = 0
	for _, child in card:GetChildren() do
		if child.Name == "TabFade" then
			covers += 1
		end
	end
	if covers ~= 2 then
		error(`tabFade: {to} has {covers} fade covers on a tab tap, not 2`)
	end
	h.UIShim.advance(1)
	if card:FindFirstChild("TabFade") then
		error(`tabFade: {to} kept a fade cover after the fade`)
	end
end

return {
	scenes = {
		{
			"WindowSteadyPopGift",
			function()
				h.hud(true)
				pop("Gift", gift)
			end,
		},
		{
			"WindowSteadyPopSettings",
			function()
				h.hud(true)
				pop("Settings")
			end,
		},
		{
			"WindowSteadyPopPets",
			function()
				h.hud(true)
				pop("Pets")
			end,
		},
		{
			"WindowSteadyPopPetsTimes",
			function()
				h.hud(true)
				if workspace.CurrentCamera.ViewportSize.Y > 380 then
					return -- the list is trimmed to the room only on a short phone; each open costs seconds in dev state
				end
				-- which steps of the pop a frame lands on hangs on the moment the window opens (issue 3868): 24 moments
				local bad = {}
				for k = 0, 23 do
					h.UIShim.advance(k * 0.0071)
					local ok, err = pcall(pop, "Pets")
					if not ok then
						table.insert(bad, `{k}: {err}`)
					end
				end
				if #bad > 0 then
					error(`{#bad} of 24 opens: {bad[1]}`)
				end
			end,
		},
		{
			"WindowSteadyRedrawSettings",
			function()
				h.hud(true)
				redraw("Settings", function()
					settingsCard().setCanReset(false) -- the same rows: a redraw that changes nothing
				end)
			end,
		},
		{
			"WindowSteadyRedrawGift",
			function()
				h.hud(true)
				redraw("Gift", gift, gift)
			end,
		},
		{
			"TabFadeSettings",
			function()
				h.hud(true)
				fade("Settings", "Profile")
			end,
		},
		{
			"TabFadePets",
			function()
				h.hud(true)
				fade("Pets", "Cosmetics")
			end,
		},
	},
}
