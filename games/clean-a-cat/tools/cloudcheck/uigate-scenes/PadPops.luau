--!nocheck
-- PadPops (issue 4378, switch padPops). On a gamepad:
--   PadPopsInfo: the Shop's "i" card takes the selection, B closes the card and leaves the Shop open, and the selection
--     goes back to the "i" that opened it (before, it stayed under the dim and B closed the Shop).
--   PadPopsList: the open song list takes the selection on its picked song, every song can be reached, and B closes the
--     list alone.
-- Each fails with the switch off.
local h = ...

local GuiService = game:GetService("GuiService")

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function module(name)
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI." .. name)
end

local function on(keys)
	for _, key in { "padPops", "gamepadNav", "padKeep", "padWindow" } do
		h.flag(key, true)
	end
	for _, key in keys do
		h.flag(key, true)
	end
	gamepad(true)
end

local function said()
	local at = GuiService.SelectedObject
	return if at then at:GetFullName() else "nothing"
end

local function press(name)
	if not module("PadPop").back() then
		error(`{name}: B is not the card's, it would close the whole window`)
	end
	h.UIShim.advance(0.3)
end

return {
	scenes = {
		{
			"PadPopsInfo",
			function()
				h.hud(true)
				on({ "passes", "shopInfo", "storeTabs", "shopLook", "passInfo", "tapOutBack" })
				local ShopViewRules = h.UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
				local prices =
					{ DoubleCoins = 199, SecondBuilder = 299, GoldenSponge = 99, Lou = 249 }
				h.UI.setShop(ShopViewRules.cards(function(key)
					return prices[key]
				end, function()
					return false
				end))
				h.UI.open("Shop")
				h.UIShim.advance(0.4)
				module("ShopWindow").showInfo("DoubleCoins")
				h.UIShim.advance(0.5)
				local window = h.UI.windowFrame("Shop")
				local card = window:FindFirstChild("InfoCard", true)
				local at = GuiService.SelectedObject
				if card == nil or at == nil or not at:IsDescendantOf(card) then
					error(`PadPopsInfo: the info card is up and the selection is on {said()}`)
				end
				press("PadPopsInfo")
				at = GuiService.SelectedObject
				if not window.Visible or window:FindFirstChild("InfoCard", true) then
					error("PadPopsInfo: B did not close the info card alone")
				elseif at == nil or at:GetAttribute("InfoOf") ~= "DoubleCoins" then
					error(`PadPopsInfo: after B the selection is on {said()}`)
				end
				module("ShopWindow").showInfo("DoubleCoins")
				h.UIShim.advance(0.3)
			end,
		},
		{
			"PadPopsList",
			function()
				h.UI.closeAll()
				on({ "settingsDropdowns", "musicPlayer", "settingsCard" })
				local settings = module("Settings")
				h.UI.showSettings({
					music = 1,
					sounds = 1,
					lessShake = false,
					lessSparkle = false,
					hudSize = "normal",
					rareShouts = true,
				})
				local tracks = {}
				for index, name in
					{
						"Warm Bubbles",
						"Fluff and Fold",
						"Jingle Bells",
						"Deck the Halls",
						"Silent Night",
						"Soft Suds",
						"Rain",
					}
				do
					tracks[index] = { id = `song{index}`, name = name, kind = "spa" }
				end
				settings.setMusic({ track = "song2", shuffle = false, tracks = tracks })
				h.UI.open("Settings")
				h.UIShim.advance(0.4)
				settings.showSongList(true)
				h.UIShim.advance(0.5)
				local window = h.UI.windowFrame("Settings")
				local list = window:FindFirstChild("SongsDropList", true)
				local at = GuiService.SelectedObject
				if at == nil or not at:IsDescendantOf(list) then
					error(`PadPopsList: the song list is open and the selection is on {said()}`)
				end
				for _, slot in list:GetChildren() do
					local option = slot:FindFirstChild("Option")
					if option and not option.Visible then
						error(`PadPopsList: {slot.Name} is hidden, so the stick cannot reach it`)
					end
				end
				press("PadPopsList")
				at = GuiService.SelectedObject
				if not window.Visible or list.Visible then
					error("PadPopsList: B did not close the list alone")
				elseif at == nil or at.Name ~= "SongsDrop" then
					error(`PadPopsList: after B the selection is on {said()}`)
				end
				settings.showSongList(true)
				h.UIShim.advance(0.3)
			end,
		},
	},
	close = function()
		module("Settings").showSongList(false)
		module("Settings").setMusic(nil)
		h.UI.closeAll()
		gamepad(false)
		GuiService.SelectedObject = nil
	end,
}
