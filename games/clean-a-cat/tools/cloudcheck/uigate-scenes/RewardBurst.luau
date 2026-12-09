--!nocheck
-- RewardBurst (issue 2568, switch rewardBurst): the lively reward pop settled, on a coin claim, a crate and a Claim all
-- summary. Each scene shows the pop as UI's notice queue does (RewardPop.show with the claim's words, picture and
-- sound), runs it past RewardBurstRules.SETTLED, then checks the burst left nothing behind and the card and item rest
-- at full size. It calls RewardPop.show itself so the pop stays up for the picture (the queue closes it at 2.2 s,
-- before the gate's settle and watch end); close takes it down and turns the switch off.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local closers = {}

local function playerGui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function settled(name)
	h.UIShim.advance(1.15) -- past SETTLED (1.1)
	local gui = playerGui():FindFirstChild("RewardPopLayer")
	local back = gui and gui:FindFirstChild("RewardPop")
	if back == nil then
		error(`{name}: the reward pop is not showing`)
	end
	for _, d in back:GetDescendants() do
		if d.Name == "BurstSparkle" or d.Name == "BurstConfetti" then
			error(`{name}: a sparkle or confetti bit is left after the burst settled`)
		end
	end
	local stack = back:FindFirstChild("Stack")
	local grow = stack and stack:FindFirstChildOfClass("UIScale")
	if grow == nil or math.abs(grow.Scale - 1) > 1e-3 then
		error(`{name}: the card does not rest at full size`)
	end
	local picture = stack:FindFirstChild("Picture", true)
	local pop = picture and picture:FindFirstChildOfClass("UIScale")
	if pop == nil or math.abs(pop.Scale - 1) > 1e-3 then
		error(`{name}: the item does not rest at full size`)
	end
end

local function scene(name, text, icon)
	return {
		name,
		function()
			h.hud(true)
			h.flag("rewardBurst", true)
			h.UI.setCoins(1240)
			local Rules = h.UIShim.require("ReplicatedStorage.Shared.RewardBurstRules")
			local RewardPop = h.UIShim.require(CLIENT .. "UI.RewardPop")
			local layer = Instance.new("ScreenGui")
			layer.Name = "RewardBurstGateRoot"
			layer.Parent = playerGui()
			local root = Instance.new("Frame")
			root.Size = UDim2.fromScale(1, 1)
			root.BackgroundTransparency = 1
			root.Parent = layer
			local close = RewardPop.show(
				root,
				Rules.popFor(text, nil),
				{ kind = "icon", name = icon },
				nil,
				nil,
				Rules.soundOf(text)
			)
			table.insert(closers, function()
				close()
				layer:Destroy()
			end)
			settled(name)
		end,
	}
end

return {
	scenes = {
		scene("RewardBurstCoins", "Play gift: +50 coins!", "Coins"),
		scene("RewardBurstCrate", "A crate is yours! It's waiting on your spa floor", "Crate"),
		scene(
			"RewardBurstClaimAll",
			"Claimed 4 rewards! +300 coins, 2 Bubble Shampoo and a crate",
			"Gift"
		),
	},
	close = function()
		for _, done in closers do
			done()
		end
		table.clear(closers)
		h.flag("rewardBurst", false)
	end,
}
