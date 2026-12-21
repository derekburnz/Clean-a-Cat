--!strict
-- looksSwap (issue 3723): a Looks tab or chip tap redraws only the tab row, the status line and the tiles, once (it drew
-- the whole window twice), and a reopen of Looks with nothing changed (a Pets tab tap back to Looks) keeps its drawing
-- (it built about 500 pieces two or three times over). Client only, read by UI/CosmeticsWindow.
return { default = "off" }
