--!strict
-- askGoes (issue 4875): Suds's favourite, notification and like asks go by themselves after 20 seconds on screen, so
-- the idle hand and the expedition arrow, which wait while a card of his is up, can come. Read by UI/AskGoes
-- (AskGoesRules). Off: an ask stays until the player closes it.
return { default = "off" }
