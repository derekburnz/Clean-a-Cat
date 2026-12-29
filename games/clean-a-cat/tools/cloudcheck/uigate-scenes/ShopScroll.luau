--!nocheck
-- ShopScroll (issue 5176, switch shopScroll): the Shop's first scroll is smooth. Fails when a card changes size while the
-- page moves under a still mouse, when the card under it does not grow once the page rests, when a finger on a price
-- button shrinks the whole card, or when the page draws a picture nothing keeps ready (PreloadRules.pageList).
local h = ...

local CatPassRules = h.UIShim.require("ReplicatedStorage.Shared.CatPassRules")
local PreloadRules = h.UIShim.require("ReplicatedStorage.Shared.PreloadRules")
local Icons = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.Icons")
local FLAGS = {
	"shopLook",
	"shopRevamp",
	"allPasses",
	"looksPacks",
	"accessoryPacks",
	"packPreview",
	"codes",
	"passSales",
	"passPitch",
	"catPassPaid",
	"shopPage",
	"shopScroll",
}

local function fail(why: string)
	error(`ShopScroll: {why}`, 0)
end

local function page(): any
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if
			piece.Name == "Cards"
			and piece:IsA("ScrollingFrame")
			and piece:FindFirstChild("Codes")
		then
			return piece
		end
	end
	return fail("the page is not there")
end

local function scaleOf(card): number
	local held = card:FindFirstChild("ShopMotionScale")
	return if held then held.Scale else 1
end

local function ready(list)
	local kept: { [string]: boolean } = {}
	for _, id in PreloadRules.pageList(Icons.IMAGES, CatPassRules.SEASONS[1].startsAt) do
		kept[id] = true
	end
	for _, names in { PreloadRules.SHOP_ICONS, PreloadRules.WARM_ICONS } do
		for _, name in names do
			kept[Icons.IMAGES[name] or ""] = true
		end
	end
	local late: { string } = {}
	for _, one in list:GetChildren() do
		if one:IsA("Frame") and one.Name ~= "Codes" then
			for _, piece in one:GetDescendants() do
				if piece:IsA("ImageLabel") and piece.Image ~= "" and not kept[piece.Image] then
					table.insert(late, `{piece:GetFullName()} {piece.Image}`)
				end
			end
		end
	end
	if #late > 0 then
		fail(`not kept ready: {table.concat(late, ", ")}`)
	end
end

return {
	scenes = {
		{
			"ShopScroll",
			function()
				h.storeTabsState(true)
				for _, key in FLAGS do
					h.flag(key, true)
				end
				h.UI.setCatPass({
					season = CatPassRules.SEASONS[1].number,
					daysLeft = 12,
					points = 640,
					level = 6,
					inLevel = 40,
					free = {},
					paid = {},
					owned = false,
					paidOn = true,
				}, 299, true)
				h.UI.open("Shop")
				h.UIShim.advance(0.5)
				local list = page()
				ready(list)
				local card = list.Boosts:FindFirstChild("DoubleCoins", true)
				local fire = function(piece, event: string, ...)
					h.UIShim.fire(h.UIShim.eventOf(piece, event), ...)
				end
				h.UIShim.setLastInput(Enum.UserInputType.MouseMovement)
				for step = 1, 12 do
					list.CanvasPosition = Vector2.new(0, step * 6)
					if step == 2 then
						fire(card, "MouseEnter")
					end
					h.UIShim.advance(1 / 30)
					if scaleOf(card) ~= 1 then
						fail("a card grows while the page moves")
					end
				end
				h.UIShim.advance(0.4)
				if scaleOf(card) <= 1 then
					fail("the card under the mouse does not grow once the page rests")
				end
				fire(card, "MouseLeave")
				h.UIShim.advance(0.4)
				h.UIShim.setLastInput(Enum.UserInputType.Touch)
				local buy = card:FindFirstChild("Buy", true)
				local touch = {
					UserInputType = Enum.UserInputType.Touch,
					KeyCode = Enum.KeyCode.Unknown,
				}
				fire(buy, "InputBegan", touch)
				h.UIShim.advance(0.2)
				if scaleOf(card) ~= 1 then
					fail("a finger on the price shrinks the whole card")
				end
				if scaleOf(buy:FindFirstAncestor("Button")) >= 1 then
					fail("the price button does not answer a finger")
				end
				fire(buy, "InputEnded", touch)
				h.UIShim.advance(0.2)
				h.UIShim.setLastInput(nil)
			end,
		},
	},
}
