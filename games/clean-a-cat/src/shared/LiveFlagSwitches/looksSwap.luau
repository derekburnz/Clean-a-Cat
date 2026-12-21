--!strict
-- looksSwap (issue 3723): a Looks tab tap draws the window once, not twice: every tab's grid asks for the fullest
-- tab's height, so the card holds the same on every tab and no fill change redraws it a frame later. Client only,
-- read by UI/CosmeticsWindow.
return { default = "off" }
