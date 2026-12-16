--!strict
-- playBoard: (issue 3319, Derek 2026-12-16: "missing leaderboard for playtime maybe swap washers to be playtime
-- instead") the town leaderboard that shows Top Washers shows Top Players instead: minutes played, counted by the
-- server alone, all time (the save's play time) and this week, as times with a clock (LeaderboardRules Playtime,
-- shownOn; LeaderboardService; LeaderboardController). Washers keeps counting behind it. Off: Top Washers as before
-- and no Playtime store is read or written. Needs townBoards on. Server and client.
return { default = "off" }
