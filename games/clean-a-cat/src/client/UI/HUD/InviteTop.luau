--!strict
-- InviteTop: the invite as a round icon in the top bar's row (switch inviteTop, issue 3290; Derek 2026-12-16: "move
-- invite friends into the top bar and change the symbol to just be a simple 2 person outline like most roblox games
-- use"). The button is HUD/SideButtons' "Invite" (a two person outline, HUD/Icons); this offers it under the invite
-- chip's own rules (InviteController's answer through UI.setInvite), gives it its hint and passes its tap on. While
-- it stands, HUD/init's chip beside the coins shows neither the invite nor the friends, so there is one way in.
-- Nothing opens by itself and nothing here fires a remote.
--   InviteTop.set(on)          whether the player may invite now (FriendViewRules.invites)
--   InviteTop.setFriends(raw)  friends in the server, for the hint
--   InviteTop.onTap(fn)        fn() on the button's tap
--   InviteTop.stands()         whether the row button shows now
--   InviteTop.only()           (oneInvite) whether the row is the invite's one place, button showing or not
--   InviteTop.onChanged(fn)    fn() when a switch that moves the button flips
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FriendViewRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FriendViewRules"))

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local SideButtons = require(script.Parent:WaitForChild("SideButtons"))

local InviteTop = {}

local WINDOW = FriendViewRules.TOP_WINDOW
local may = false
local friends: unknown = nil

local function hint()
	SideButtons.setLook(WINDOW, FriendViewRules.TOP_ICON, "", FriendViewRules.topSays(friends))
end

function InviteTop.set(on: boolean)
	may = on
	hint()
	SideButtons.setOffered(WINDOW, on)
end

function InviteTop.setFriends(raw: unknown)
	friends = raw
	hint()
end

function InviteTop.onTap(fn: () -> ())
	SideButtons.onTap(WINDOW, function()
		if may then
			fn()
		end
	end)
end

function InviteTop.stands(): boolean
	return may and SideButtons.stands(WINDOW)
end

-- (switch oneInvite, issue 3872; Derek 2026-12-22: "don't know why their is a 2nd friend symbol beside money we don't
-- need that") whether the invite's one place is the top row, its button showing yet or not: the friends picture
-- beside the coins then never shows.
function InviteTop.only(): boolean
	return LiveFlags.isOn(FriendViewRules.ONE_FLAG) and SideButtons.placedTop(WINDOW)
end

function InviteTop.onChanged(fn: () -> ())
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FriendViewRules.ONE_FLAG)
		:Connect(fn)
	SideButtons.onChanged(function()
		hint() -- the hint again, in case it was set before the buttons were made
		fn()
	end)
end

return InviteTop
