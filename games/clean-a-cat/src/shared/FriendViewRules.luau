--!strict
-- FriendViewRules: the HUD's friend chip (issue 520, switch friendBonus), from the Player attribute FriendsHere that
-- VisitService keeps (friends in this server; nil while the switch is off). Nothing shows with none. The bonus is
-- VisitRules' own share (10% a friend, at most 30%), so the chip says what the recap pays. Pure, so
-- tests/specs/FriendViewRules.spec.luau covers it.
local VisitRules = require(script.Parent:WaitForChild("VisitRules"))

local FriendViewRules = {}

-- "1 friend · +10%", "3 friends · +30%"; nil with none, or with a value that is not a whole count.
function FriendViewRules.chipText(raw: unknown): string?
	if type(raw) ~= "number" or raw ~= raw or raw < 1 or raw == math.huge then
		return nil
	end
	local friends = math.floor(raw)
	local percent = math.floor(VisitRules.friendShare(friends) * 100 + 0.5)
	local who = if friends == 1 then "1 friend" else `{friends} friends`
	return `{who} · +{percent}%`
end

-- (switch inviteChip, issue 1776, Derek 2026-12-04: "make the inviting friends button and bonus's good and obvious so
-- more people join friends") With no friend here the chip stays, reading "Invite · +10%" beside a picture of two
-- helpers, and a tap on the chip opens Roblox's own invite window (InviteController; hidden for an account that
-- cannot send invites). With friends here it reads as before and still opens the invite window. It never opens by
-- itself, never nags and names nobody.
FriendViewRules.INVITE_FLAG = "inviteChip"

-- The chip's words with inviteChip on and invites allowed: the friends' line, or the invite line with none here.
-- Nil while friendBonus is off (`raw` is not a number), so the chip never promises a bonus that is not paid.
function FriendViewRules.inviteText(raw: unknown): string?
	if type(raw) ~= "number" or raw ~= raw or raw == math.huge then
		return nil
	end
	local here = FriendViewRules.chipText(raw)
	if here then
		return here
	end
	local percent = math.floor(VisitRules.friendShare(1) * 100 + 0.5)
	return `Invite · +{percent}%`
end

return table.freeze(FriendViewRules)
