--!strict
-- titleStay: (issue 4171; Derek 2026-12-23: "titles from middle stations disappearing sometimes", "whenevr ui goes
-- infront of the station titles they disappear") the town stands' floating names no longer hide when a HUD piece or
-- the top bar is in front of them (signClear, issue 3894): Roblox draws the HUD over a world name by itself, so the
-- name stays and is only covered. The names keep their windows' words (signClear) and still step away while a menu
-- is open (teleportSpa). Read by shared/StationTitleViewRules (stepsAway) and Controllers/StationTitleController.
-- Client only. Off: a name over a HUD piece hides until it is clear, as before.
return { default = "off" }
