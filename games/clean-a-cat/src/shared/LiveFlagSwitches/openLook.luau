--!strict
-- openLook: (issue 4483, minutes one to three on live 118) after the kitten's wash the camera glides back to the
-- player facing the counter and the door, so the first customer and their cat are in the picture. Before, it faced the
-- back wall with them behind it.
-- Rules: OpenLookRules; OpeningController asks, Spa/WashView glides there. Needs washGlide (on). Client only. First
-- session change.
return { default = "off" }
