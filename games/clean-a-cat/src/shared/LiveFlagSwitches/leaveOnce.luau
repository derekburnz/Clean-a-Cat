--!strict
-- leaveOnce: (issue 3706, live bug hunt 2026-12-20: on Roblox's leave menu the big "Day 1 reward" card and the top
-- banner said the same thing, and the banner read "Ready now!: Royal Crate") one message on the leave screen: the big
-- cards beside the menu where they fit, else the banner alone, never both; the banner names the gift first ("Royal
-- Crate, ready now!") (LeaveSellRules.layout and reward, UI/LeaveSell); client only; off by default
return { default = "off" }
