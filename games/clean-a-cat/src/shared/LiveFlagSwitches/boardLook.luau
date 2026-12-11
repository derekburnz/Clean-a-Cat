--!strict
-- boardLook (issue 2883, Derek 2026-12-11: "make leaderboards highlight your name if on it like catch a cat cafe
-- does", "make the leader board look clean like this"): the town leaderboards (UI/BoardScreen, drawn by
-- LeaderboardController) take the Catch a Cat Cafe look: a dark board, rounded row pills, gold, silver and bronze rank
-- circles for 1 to 3, a round avatar face on every row, the player's own row ringed in sky blue, and a "You: #N" bar at
-- the foot. Off: the cream board as before. Needs townBoards on to show at all.
return { default = "off" }
