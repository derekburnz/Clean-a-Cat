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

-- Switch inviteChip (issue 1776, Derek 2026-12-04: "make the inviting friends button and bonus's good and obvious so
-- more people join friends"). The chip is a button with a friends picture: with no friend in the server it reads
-- "Invite a friend · +10%" (what one friend gives, VisitRules' own share), with friends it reads as before, and a tap
-- opens Roblox's own invite window. Shown only to a player Roblox says can send invites and whose first session has
-- settled (SettledRules). Inviting is never needed for anything: no nag, no counts of who is "waiting", and the
-- window is Roblox's, so the game never sees or shows a friend's name.
FriendViewRules.INVITE_FLAG = "inviteChip"
FriendViewRules.INVITE_ICON = "Friends" -- an Icons name
FriendViewRules.INVITE_REMOTE = "ReportInvite"
FriendViewRules.INVITE_RESULTS = table.freeze({ "shown", "opened" }) :: { string }

-- Friends in the server from the attribute, 0 for none; nil while the friend bonus is off or the value is bad.
function FriendViewRules.count(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw < 0 or raw == math.huge then
		return nil
	end
	return math.floor(raw)
end

-- Whether the chip is the invite button: the switch on, the friend bonus on (a count is known), Roblox lets this
-- player send invites (`canInvite`) and the first session has settled.
function FriendViewRules.invites(
	raw: unknown,
	canInvite: boolean,
	settled: boolean,
	isOn: (flag: string) -> boolean
): boolean
	return isOn(FriendViewRules.INVITE_FLAG)
		and canInvite
		and settled
		and FriendViewRules.count(raw) ~= nil
end

-- The invite chip's words: the friends and their bonus as chipText gives them, or with none the ask and what one
-- friend gives.
function FriendViewRules.inviteText(raw: unknown): string?
	local friends = FriendViewRules.count(raw)
	if friends == nil then
		return nil
	end
	if friends >= 1 then
		return FriendViewRules.chipText(friends)
	end
	local percent = math.floor(VisitRules.friendShare(1) * 100 + 0.5)
	return `Invite a friend · +{percent}%`
end

-- (switch hudPolish, issue 2310) The chip's short words beside its friends picture: the bonus alone, "+20%" with two
-- friends here, or with none (while it is the invite button) what one friend gives, "+10%". nil when the long words
-- would be nil too.
function FriendViewRules.shortText(raw: unknown, inviting: boolean): string?
	local friends = FriendViewRules.count(raw)
	if friends == nil or (friends < 1 and not inviting) then
		return nil
	end
	local percent = math.floor(VisitRules.friendShare(math.max(friends, 1)) * 100 + 0.5)
	return `+{percent}%`
end

-- Switch inviteTop (issue 3290, Derek 2026-12-16: "move invite friends into the top bar and change the symbol to
-- just be a simple 2 person outline like most roblox games use"). With inviteChip, hudQuick and topIconRow on, the
-- invite is a small dark circle of its own in the top bar's round icon row (HUD/SideButtons TOP_WINDOW, HUD/InviteTop)
-- with a two person outline drawn in code (HUD/Icons TOP_ICON), and while that button stands the chip beside the
-- coins shows neither the invite nor the friends: one way in. Shown under the same rules as the invite chip.
FriendViewRules.TOP_FLAG = "inviteTop"
FriendViewRules.ONE_FLAG = "oneInvite" -- (issue 3872) and then the chip beside the coins never shows at all
FriendViewRules.TOP_WINDOW = "Invite" -- the button's name in HUD/SideButtons
FriendViewRules.TOP_ICON = "Invite" -- an Icons name

-- The top row button's hint (it has no words): the ask and what one friend gives, or the friends here and their
-- bonus after the ask.
function FriendViewRules.topSays(raw: unknown): string
	local friends = FriendViewRules.count(raw)
	if friends ~= nil and friends >= 1 then
		return `Invite friends · {FriendViewRules.chipText(friends) or ""}`
	end
	return FriendViewRules.inviteText(raw) or "Invite friends"
end

-- Whether a friend has just joined: the count went up from a known count.
function FriendViewRules.joined(before: unknown, now: unknown): boolean
	local was, is = FriendViewRules.count(before), FriendViewRules.count(now)
	return was ~= nil and is ~= nil and is > was
end

return table.freeze(FriendViewRules)
