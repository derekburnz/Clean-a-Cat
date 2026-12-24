--!strict
-- tripleWait (issue 4301): the Shop shows no 3x Coins card until 2x Coins is owned; the other cards fill the row, and
-- 3x shows the moment 2x is bought. Needs coinLadder and coinSideBySide, whose greyed "Needs 2x" card it takes away.
-- Read by shared/Passes.shown. Go-live line: docs/growth/go-live/tripleWait.md.
return { default = "off" }
