--!strict
-- crewNoLine: (issue 5190) a pet back from an expedition leaves the Cat Hotel's room, so finished crews no longer
-- stand in a line at the wall until the player collects them. Read by CrewPlayRules and HotelService. Needs crewPlay.
-- Looks only: runs, pay and saves are unchanged.
return { default = "off" }
