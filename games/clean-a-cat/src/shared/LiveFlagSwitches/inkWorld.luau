--!strict
-- inkWorld (issue 2991, Derek 2026-12-12: letter holes like the top of A show the world through on a lot of the
-- game's text): UI/TextInk follows the words in the world too (every BillboardGui and SurfaceGui under Workspace:
-- signs, boards, rarity tags, bubbles), so they get the 0.2 outline (textInk) and filled holes (inkPlugs), and words
-- drawn with Roblox's old thin TextStroke get a UIStroke of the same colour instead. Off: all as before.
return { default = "off" }
