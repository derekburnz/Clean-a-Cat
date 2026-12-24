--!nocheck
-- EquipNow (issue 4186, switch equipNow): the Equip now button on a new look's pop up. The prize pop up with a new
-- hat while another hat is on (the button over "Tap to close"), the same pop up for a hat that went on by itself (no
-- button), and the Snow Globe's last screens (one new item, and a x5 summary) with the button right of OK. Each scene
-- tells UI/EquipNow two wear states as CosmeticsController does, so the looks are new the way they are in play.
-- close takes the pop ups down and forgets the looks; the switches go back by themselves.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local closers = {}

local function playerGui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function equipNow()
	return h.UIShim.require(CLIENT .. "UI.EquipNow")
end

-- the wear state the server would send: `outfits` and `themes` owned, `wear` on
local function state(outfits, themes, wear)
	local PassWearRules = h.UIShim.require("ReplicatedStorage.Shared.PassWearRules")
	return PassWearRules.cleanState({ owned = { outfit = outfits, theme = themes }, wear = wear })
end

local function start()
	h.hud(true)
	for _, name in
		{ "passWear", "cosmeticsMenu", "christmasEvent", "rewardPop", "rewardBurst", "equipNow" }
	do
		h.flag(name, true)
	end
	equipNow().seen(nil)
end

local function pop(name, text, icon)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.RewardBurstRules")
	local RewardPop = h.UIShim.require(CLIENT .. "UI.RewardPop")
	local layer = Instance.new("ScreenGui")
	layer.Name = "EquipNowGateRoot"
	layer.Parent = playerGui()
	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = layer
	local close = RewardPop.show(root, Rules.popFor(text, nil), { kind = "icon", name = icon })
	table.insert(closers, function()
		close()
		layer:Destroy()
	end)
	h.UIShim.advance(1.15) -- past the burst's settle
	local gui = playerGui():FindFirstChild("RewardPopLayer")
	local back = gui and gui:FindFirstChild("RewardPop")
	if back == nil then
		error(`{name}: the prize pop up is not showing`)
	end
	return back
end

local function item(id, rarity, new, shards)
	return { id = id, icon = "Bells" .. id, say = id, rarity = rarity, new = new, shards = shards }
end

local function globe(items, moment)
	h.flag("eventGacha", true)
	h.flag("globeOpen", true)
	local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
	local GlobeOpen = h.UIShim.require(CLIENT .. "UI.GlobeOpen")
	GlobeOpen.pose(GachaViewRules.results(items), moment)
	return playerGui():FindFirstChild("CleanACat_GlobeOpen")
end

return {
	scenes = {
		{
			"EquipNowPop",
			function()
				start()
				equipNow().seen(state({ "SantaHat" }, {}, { outfit = "SantaHat" }))
				equipNow().seen(state({ "SantaHat", "ElfHat" }, {}, { outfit = "SantaHat" }))
				local back = pop("EquipNowPop", "Elf hat is yours!", "BellsElfHat")
				local button = back:FindFirstChild("EquipNow", true)
				if button == nil then
					error("EquipNowPop: a new hat that is not on shows no Equip now button")
				end
				if button.AbsoluteSize.Y < 44 then
					error(
						`EquipNowPop: the Equip now button is {button.AbsoluteSize.Y} px tall, under 44`
					)
				end
			end,
		},
		{
			"EquipNowPopWorn",
			function()
				start()
				equipNow().seen(state({}, {}, {}))
				equipNow().seen(state({ "ElfHat" }, {}, { outfit = "ElfHat" })) -- it went on by itself
				local back = pop("EquipNowPopWorn", "Elf hat is yours!", "BellsElfHat")
				if back:FindFirstChild("EquipNow", true) then
					error("EquipNowPopWorn: a hat that is on already shows an Equip now button")
				end
			end,
		},
		{
			"EquipNowGlobeItem",
			function()
				start()
				equipNow().seen(state({ "SantaHat" }, {}, { outfit = "SantaHat" }))
				equipNow().seen(state({ "SantaHat", "ElfHat" }, {}, { outfit = "SantaHat" }))
				local screen = globe({ item("ElfHat", "Epic", true, 0) }, "item")
				if screen == nil or screen:FindFirstChild("EquipNow", true) == nil then
					error("EquipNowGlobeItem: a single roll's new hat shows no Equip now button")
				end
			end,
		},
		{
			"EquipNowGlobeFive",
			function()
				start()
				local before = state(
					{ "SantaHat" },
					{ "Wreath" },
					{ outfit = "SantaHat", theme = "Wreath" }
				)
				equipNow().seen(before)
				equipNow().seen(
					state(
						{ "SantaHat", "ElfHat", "KnitScarf" },
						{ "Wreath" },
						{ outfit = "SantaHat", theme = "Wreath" }
					)
				)
				local screen = globe({
					item("Wreath", "Rare", false, 10),
					item("SantaHat", "Rare", false, 10),
					item("ElfHat", "Epic", true, 0),
					item("StringLights", "Rare", false, 10),
					item("KnitScarf", "Rare", true, 0),
				}, "summary")
				if screen == nil or screen:FindFirstChild("EquipNow", true) == nil then
					error(
						"EquipNowGlobeFive: the summary of a roll with new looks shows no Equip now button"
					)
				end
			end,
		},
	},
	close = function()
		for _, done in closers do
			done()
		end
		table.clear(closers)
		h.UIShim.require(CLIENT .. "UI.GlobeOpen").clear()
		equipNow().seen(nil)
	end,
}
