--!strict
-- boardTidy (issue 3306, Derek 2026-12-16 of his own row at the top of Top Collectors: the blue highlight "shows a
-- little bit of overlap into the tab menus" and the numbers "have a little color peaking through side"): a row of
-- the clean leaderboards (UI/BoardScreen cleanRow, the three town boards and Top Supporters) draws nothing outside
-- its own pill. The own row's sky ring sits inside the pill, and the rank badge and the face are a dark round with
-- the coloured round inside, in the middle of the pill's end. Off: the rings and rims are outlines outside the
-- pieces, as before. Needs boardLook (and townBoards) on to show at all.
return { default = "off" }
