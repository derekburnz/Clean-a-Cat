--!nocheck
-- BoothKeep (switch boothKeep, issue 3897; Derek 2026-12-22: "little bit of lag on winter bells first menu open"):
-- the Winter Bells window is built while shut and the event runs, and kept. The scene fails (a script error) when the
-- shut window holds no cards, when opening it builds any piece again, when a bell gain builds more than the bells
-- count, when a taken gift builds another card, or when what is kept differs from a window drawn fresh.
local h = ...

local CARDS = { "Top", "DailyGiftRow", "SnowGlobeRow", "SnowCrateRow" }

local function booth()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.EventBoothWindow")
end

local function set(bells, gift)
	local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")
	local pill = BellViewRules.pill(true, true, bells, 120, gift, false)
	h.UI.setBells(pill, {
		bells = pill.text,
		gift = gift,
		rows = BellViewRules.rows({}, bells),
		presents = {},
		snow = BellViewRules.snow(true, true, 2, bells, "Crate", "12%"),
	})
end

local function pieces()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local holder
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Booth" and piece:FindFirstChild("Shop") then
			holder = piece
			break
		end
	end
	local out = {}
	if holder then
		for _, name in CARDS do
			out[name] = holder:FindFirstChild(name, true)
		end
	end
	return out
end

-- every piece of a card as "Class:Name:words" lines, sorted
local function look(card)
	local lines = {}
	for _, piece in card:GetDescendants() do
		local text = if piece:IsA("TextLabel") or piece:IsA("TextButton") then piece.Text else ""
		table.insert(lines, `{piece.ClassName}:{piece.Name}:{text}`)
	end
	table.sort(lines)
	return table.concat(lines, "\n")
end

local function same(before, after, changed, when)
	for _, name in CARDS do
		if after[name] == nil then
			error(`BoothKeep: {when}: no {name}`)
		end
		local kept = before[name] == after[name]
		if changed[name] and kept then
			error(`BoothKeep: {when}: {name} was not drawn again`)
		elseif not changed[name] and not kept then
			error(`BoothKeep: {when}: {name} was built again`)
		end
	end
end

return {
	scenes = {
		{
			"BoothKeep",
			function()
				h.flag("christmasEvent", true)
				h.flag("snowCrate", true)
				h.flag("eventGacha", true)
				h.flag("eventClear", true)
				h.flag("boothKeep", true)
				h.allButtons(true)
				h.UI.setWashStage(nil)
				h.UI.close("EventBooth")
				booth().setGacha(true)
				set(1240, true)
				h.UIShim.advance(0.5)
				local shut = pieces()
				same(
					{},
					shut,
					{ Top = true, DailyGiftRow = true, SnowGlobeRow = true, SnowCrateRow = true },
					"shut"
				)

				h.UI.open("EventBooth")
				same(shut, pieces(), {}, "on the open's own step")
				h.UIShim.advance(1)
				same(shut, pieces(), {}, "a second after the open")

				set(1250, true)
				h.UIShim.advance(0.5)
				local gained = pieces()
				same(shut, gained, { Top = true }, "after a bell gain")

				set(1250, false)
				h.UIShim.advance(0.5)
				local taken = pieces()
				same(gained, taken, { DailyGiftRow = true }, "after the gift")

				h.UI.close("EventBooth")
				h.UIShim.advance(0.5)
				h.UI.open("EventBooth")
				h.UIShim.advance(1)
				local again = pieces()
				same(taken, again, {}, "on a second open")

				-- the same window drawn fresh (dev's switch state pins the switch on: then both are kept)
				local kept = {}
				for _, name in CARDS do
					kept[name] = look(again[name])
				end
				h.flag("boothKeep", false)
				booth().refresh()
				h.UIShim.advance(0.5)
				for name, card in pieces() do
					if look(card) ~= kept[name] then
						error(`BoothKeep: {name} differs from one drawn fresh`)
					end
				end
				h.flag("boothKeep", true)
				booth().refresh()
				h.UIShim.advance(0.5)
			end,
		},
	},
	close = function()
		h.UI.close("EventBooth")
		booth().setGacha(false)
		h.flag("boothKeep", false)
		h.flag("eventClear", false)
		h.flag("eventGacha", false)
		h.flag("snowCrate", false)
		h.flag("christmasEvent", false)
	end,
}
