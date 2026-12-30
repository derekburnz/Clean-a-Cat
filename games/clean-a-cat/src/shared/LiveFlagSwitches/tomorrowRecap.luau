--!strict
-- tomorrowRecap (issue 5316, with checkinCard and recapMiddle): in a player's first visit, from the end of the tutorial
-- (2:45), the first customer's result card shows tomorrow's daily gift big in the place of its coin rows ("TOMORROW, FREE
-- EPIC PET!" with dailyRich and dayTwoSure). Once; the Tomorrow card (tomorrowSoon) then does not come. The total, Claim!,
-- "Hire Jo!" and the waiting cats stay where they are. Read by TomorrowController and ReturnGiftRules.
return { default = "off" }
