--!nocheck
-- TextSizeTurn (issue 4673, switch bigTextTrue): the player picks another text size in Roblox's menu while a window is
-- open. The words a window holds at their usual size kept the TextSize worked out for the size before: 1 px tall after
-- Largest, twice too large the other way, until the window was opened again. Each window is opened at Medium, turned to
-- Largest, opened again there (its words must be as they were after the turn) and turned back (as at first).
local h = ...

-- Every word of the window: its TextSize and the most its constraint lets it draw, by its place and text.
local function sizes(layer)
	local out = {}
	for _, word in layer:GetDescendants() do
		if (word:IsA("TextLabel") or word:IsA("TextButton")) and word.Text ~= "" then
			local limit = word:FindFirstChildOfClass("UITextSizeConstraint")
			local key = `{word.Parent.Name}/{word.Name} "{word.Text}"`
			out[key] = { word.TextSize, if limit then limit.MaxTextSize else 100 }
		end
	end
	return out
end

local function differ(now, want)
	local bad = {}
	for key, a in now do
		local b = want[key]
		if b and (math.abs(a[1] - b[1]) > 0.5 or math.abs(a[2] - b[2]) > 0.5) then
			table.insert(bad, `{key} is {a[1]} (most {a[2]}), not {b[1]} ({b[2]})`)
		end
	end
	return bad
end

local function crates()
	local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
	return CrateShelfRules.cards({
		counts = { normal = 3, garden = 1, star = 1 },
		owned = { Clover = true },
		luck = { normal = 4, garden = 1, good = 10 },
		canBuy = false,
		types = true,
		kinds = true,
		isOn = function()
			return true
		end,
	})
end

local function turn(name)
	local storage = game:GetService("ReplicatedStorage")
	for _, key in { "textSizeFit", "bigTextTrue" } do
		h.flag(key, true)
	end
	-- UI/TextRoom follows the setting by itself (BigTextTrue has its scenes) and measures every word of every window:
	-- held off, a turn takes a second here and not half a minute
	storage:SetAttribute("LiveFlag_bigTextMenus", false)
	h.UIShim.setTextSize("Medium")
	h.UI.open(name)
	h.UIShim.advance(0.6)
	local layer = h.UI.windowFrame(if h.UI.isOpen(name) then name else "IndexTabs")
	local medium = sizes(layer)
	h.UIShim.setTextSize("Largest")
	h.UIShim.advance(0.3)
	local turned = sizes(layer)
	h.UI.close(layer.Name)
	h.UI.open(name)
	h.UIShim.advance(0.6)
	local bad = differ(turned, sizes(layer))
	h.UIShim.setTextSize("Medium")
	h.UIShim.advance(0.3)
	for _, line in differ(sizes(layer), medium) do
		table.insert(bad, "back at Medium: " .. line)
	end
	h.UIShim.setTextSize(nil)
	storage:SetAttribute("LiveFlag_bigTextMenus", storage:GetAttribute("UIGatePin_bigTextMenus") == true)
	h.UIShim.advance(0.3)
	if next(medium) == nil then
		error(`TextSizeTurn: no words in {name}`, 0)
	elseif #bad > 0 then
		error(`TextSizeTurn: {name}, {#bad} word(s): ` .. table.concat(bad, "; ", 1, math.min(#bad, 4)), 0)
	end
end

return {
	scenes = {
		{
			"TextSizeTurnShop",
			function()
				h.storeTabsState(true)
				turn("Shop")
			end,
		},
		{
			"TextSizeTurnIndex",
			function()
				h.flag("catIndexWindow", true)
				h.UI.setIndex(h.indexEntries(), { LilacCloud = true }, 2)
				turn("CatIndex")
			end,
		},
		{
			"TextSizeTurnCheckin",
			function()
				h.flag("checkinCard", true)
				h.UI.setCheckin(3, 2, true)
				turn("Checkin")
			end,
		},
		{
			-- its words are drawn from init.luau's hook
			"TextSizeTurnPets",
			function()
				h.flag("petsWindow", true)
				h.UI.setPets({
					{ id = 1, kind = "Clover", star = 1, slot = "player" },
					{ id = 2, kind = "Clover", star = 1 },
					{ id = 3, kind = "Clover", star = 1 },
					{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
					{ id = 5, kind = "Blaze", star = 3 },
				}, { Jo = true })
				turn("Pets")
			end,
		},
		{
			-- a window that keeps its drawing until its key changes
			"TextSizeTurnCrates",
			function()
				for _, key in { "pets", "crateWindow", "crateMenu", "crateShelf", "crateTypes", "crateKinds" } do
					h.flag(key, true)
				end
				h.UI.setCrateShelf(crates(), false)
				turn("CrateShelf")
			end,
		},
	},
	close = function()
		h.UIShim.setTextSize(nil)
	end,
}
