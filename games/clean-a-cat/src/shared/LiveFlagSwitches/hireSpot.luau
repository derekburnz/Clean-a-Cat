--!strict
-- hireSpot: at the first "Hire Jo" quest the screen dims slightly round the HUD's Helpers button, which stays bright
-- in a pulsing gold ring with the guide's yellow arrow on it, until the player opens Helpers (HireSpotRules,
-- UI/HireSpot, HireSpotController; issues 4708 and 4709). It takes no touch and opens nothing.
return { default = "off" }
