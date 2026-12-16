--!strict
-- inviteTop: issue 3290 (Derek 2026-12-16: "move invite friends into the top bar and change the symbol to just be a
-- simple 2 person outline like most roblox games use"). With inviteChip, friendBonus, hudQuick and topIconRow on,
-- Invite friends is a small dark circle of its own in the top bar round icon row (HUD/SideButtons "Invite",
-- HUD/InviteTop), first in the row so the gear keeps the corner, with a two person outline drawn in code (HUD/Icons).
-- While that button stands, the chip beside the coins (HUD/init) shows neither the invite nor the friends picture: one
-- way in. The tap opens Roblox own invite window through InviteController, as before; nothing opens by itself. Client
-- only. Off: nothing changes.
return { default = "off" }
