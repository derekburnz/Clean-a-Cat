--!nocheck
-- GiftJoined (issue 2737): the free cat board once the player has joined the group, before Verify was tapped, with the
-- playtime gift ready too. The join row is ticked, the one big button says Claim and no "Join the group" line shows;
-- the row's own Claim keeps inside its row on a small phone.
local h = ...

return {
	scenes = {
		{
			"GiftJoined",
			function()
				h.flag("giftStand", true)
				h.flag("pets", true)
				h.flag("freeRewards", true)
				h.flag("groupVerify", true)
				h.UI.setGift({
					lit = true,
					favourite = false,
					group = true,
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
				h.UI.open("Gift")
			end,
		},
	},
}
