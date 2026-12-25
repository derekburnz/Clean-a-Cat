--!strict
-- bigTextTrue: (issue 4512) the sizes of Roblox's bigger text settings as measured: it adds 4, 10 or 14 screen px to every
-- word, where the game reckoned 1.15, 1.3 or 1.5 times. The words on the HUD's menu pictures and offers, and on a phone
-- the goal card's and a Shop card's tag, keep their normal size, so the pictures stay clear. Nothing changes at the
-- normal text size. Needs textSizeFit and bigTextMenus. Client only.
return { default = "off" }
