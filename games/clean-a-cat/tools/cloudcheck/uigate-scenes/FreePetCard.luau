--!nocheck
-- FreePetCard (issue 3599, switch freePetCard): the free pet card as two big gift cards, at each step: Join on gift 1
-- with the playtime gift locked, Claim once joined, the playtime gift counting down after gift 1, its Claim, and both
-- taken. Every switch the card needs is on, as dev has them.
local h = ...

local function open(stage, group, claimed, paid, played, playClaimed)
	for _, key in
		{
			"giftStand",
			"pets",
			"freeRewards",
			"groupVerify",
			"giftCrate",
			"joinPromptCheck",
			"giftFlow",
			"cratePics",
			"windowFit",
			"freePetCard",
		}
	do
		h.flag(key, true)
	end
	h.UI.setGift({
		lit = true,
		favourite = false,
		group = group,
		claimed = claimed,
		stage = stage,
		free = {
			likeAsked = false,
			likeIn = 0,
			likeClaimed = paid,
			played = played,
			playClaimed = playClaimed,
		},
		verify = "",
		coinsPaid = paid,
	})
	h.UI.open("Gift")
end

return {
	scenes = {
		{
			"FreePetJoin",
			function()
				open(1, false, false, false, 600, false)
			end,
		},
		{
			"FreePetJoined",
			function()
				open(1, true, false, false, 1900, false)
			end,
		},
		{
			"FreePetPlayWait",
			function()
				open(2, true, true, true, 1260, false)
			end,
		},
		{
			"FreePetPlayReady",
			function()
				open(2, true, true, true, 1900, false)
			end,
		},
		{
			"FreePetAllTaken",
			function()
				open(3, true, true, true, 4000, true)
			end,
		},
	},
}
