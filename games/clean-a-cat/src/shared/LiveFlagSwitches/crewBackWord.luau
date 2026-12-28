--!strict
-- crewBackWord (issue 4870, from issue 4721: Derek 2026-12-27, "expedition win progress resets on each rejoin"): a win
-- counts only when the crew is collected, so a crew that is back and not collected left the next expedition at "0/3
-- wins" on every join. On, the Expeditions board says so: the back crew's card reads "Back! Tap Collect" ("Collect
-- your win!" for a crew that cannot miss) and the locked expedition after it "Collect Easy" in place of "Win Easy".
-- Words only, in the places of the old ones; client only (ExpeditionBoardRules, UI/ExpeditionBoard). Needs
-- expeditionBoard. Off: "Back!" and "Win Easy", as before.
return { default = "off" }
