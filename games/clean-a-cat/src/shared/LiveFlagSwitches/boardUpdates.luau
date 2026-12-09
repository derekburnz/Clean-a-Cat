--!strict
-- boardUpdates: (issue 2605) the town Thank You board shows the game's recent updates from the files in
-- src/shared/BoardUpdates/ (one per update, each shown only while its own switch is on) beside the Board_v1 DataStore
-- entry, and draws on the town's TownBoard as well as the old street board, with up to eight updates on its screen
-- while no ideas show (BoardRules, BoardService, BoardController); needs streetBoard; server and client; off by
-- default.
return { default = "off" }
