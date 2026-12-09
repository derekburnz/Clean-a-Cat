--!strict
-- washStage: the wash minigame is a stage of its own: helpers, customers, carried cats and other players are hidden
-- wherever they stand, every frame and the moment their fade changes, and helpers' water, tools and puffs go off, so
-- nothing from the spa moves through the wash (WashScreenController, WashScreenRules, Spa/WashQuiet, issue 2619);
-- client only; off by default
return { default = "off" }
