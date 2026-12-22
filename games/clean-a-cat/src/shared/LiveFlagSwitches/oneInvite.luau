--!strict
-- oneInvite (issue 3872, Derek 2026-12-22: "don't know why their is a 2nd friend symbol beside money we don't need
-- that"): while Invite has its place in the top row (inviteTop), the friends picture beside the coins never shows. With
-- inviteTop alone it only stepped back when the HUD drew again, so one drawn before the row's button stood stayed up.
-- Read by UI/HUD/init through UI/HUD/InviteTop. Client only. Never on live without Derek's word.
return { default = "off" }
