--!nocheck
-- DecorRoll (issue 4508, switch decorRoll; Derek 2026-12-25: "no animation for decor crate opening (like the rest of
-- crates)"). CrateShelfController.decorOpened is what the server's DecorCrateOpened calls. Each scene fails on a miss.
--   DecorRollSpin  the roll shows over the Crates window, its cards decor pictures, titled "Opening Decor Crate"
--   DecorRollLand  it lands on the piece the server gave
--   DecorRollPrize the roll is gone and one prize pop up names the piece
--   DecorRollCoins with every piece built it lands on the coins
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local Shelf = h.UIShim.require(CLIENT .. "Controllers.CrateShelfController")
local DecorCrateRules = h.UIShim.require("ReplicatedStorage.Shared.DecorCrateRules")
local player = game:GetService("Players").LocalPlayer
local POOL = "PottedPlants,BubbleWallpaper,FishTank,Chandelier"

local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"decorCrates",
	"decorRoll",
	"petRoll",
	"crateFlow",
	"rollBurst",
	"rewardPop",
	"toastCards",
}

local function check(ok, what)
	if not ok then
		error(`decorRoll: {what}`, 0)
	end
end

local function gui(name)
	return player:FindFirstChildOfClass("PlayerGui"):FindFirstChild(name)
end

local function says(text)
	for _, piece in player:FindFirstChildOfClass("PlayerGui"):GetDescendants() do
		if piece:IsA("TextLabel") and string.find(piece.Text, text, 1, true) then
			return true
		end
	end
	return false
end

local function ready(pool)
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	h.hud(true)
	h.UI.closeAll()
	h.UI.closePop()
	local old = gui("CleanACat_PetRoll")
	if old then
		h.UIShim.advance(5)
		h.UI.closePop()
	end
	player:SetAttribute(DecorCrateRules.ATTRIBUTE, 2)
	player:SetAttribute(DecorCrateRules.POOL_ATTRIBUTE, pool)
	Shelf.show()
	h.UIShim.advance(1)
end

local function title()
	local roll = gui("CleanACat_PetRoll")
	check(roll, "no roll plays")
	return roll:FindFirstChild("Title", true).Text
end

-- Runs the clock until the roll lands. Never a fixed time: the roll's clock moves at most 1/30 s a frame and the gate's
-- frames differ from run to run, so the landing comes about 4 to 5 s in (Review-QA on PR 4513).
local function land()
	for _ = 1, 160 do
		if string.sub(title(), 1, 7) == "You got" then
			return
		end
		h.UIShim.advance(0.05)
	end
	error("decorRoll: the roll never landed", 0)
end

return {
	scenes = {
		{
			"DecorRollSpin",
			function()
				ready(POOL)
				-- the gate's picture comes 2.5 s after this code ends: mid roll
				task.delay(1.1, function()
					Shelf.decorOpened("FishTank", POOL)
				end)
				task.delay(2.4, function()
					check(title() == "Opening Decor Crate", `the title is "{title()}"`)
					local card = gui("CleanACat_PetRoll"):FindFirstChild("Card3", true)
					check(card.Pic:FindFirstChild("Icon"), "a card has no decor picture")
				end)
			end,
		},
		{
			"DecorRollLand",
			function()
				ready(POOL)
				Shelf.decorOpened("FishTank", POOL)
				land()
				check(title() == "You got Fish Tank!", `it landed on "{title()}"`)
			end,
		},
		{
			"DecorRollPrize",
			function()
				ready(POOL)
				Shelf.decorOpened("FishTank", POOL)
				land()
				-- the roll holds and fades about 1 s after the landing, so the pop up is up for the picture
				task.delay(2, function()
					check(gui("CleanACat_PetRoll") == nil, "the roll stays up")
					check(says("Fish Tank is yours!"), "no prize pop up")
				end)
			end,
		},
		{
			"DecorRollCoins",
			function()
				ready("")
				Shelf.decorOpened(DecorCrateRules.COINS, "")
				land()
				check(title() == "You got 1250 coins!", `it landed on "{title()}"`)
			end,
		},
	},
	close = function()
		h.UIShim.advance(6)
		h.UI.closePop()
		h.UI.closeAll()
		player:SetAttribute(DecorCrateRules.ATTRIBUTE, nil)
		player:SetAttribute(DecorCrateRules.POOL_ATTRIBUTE, nil)
	end,
}
