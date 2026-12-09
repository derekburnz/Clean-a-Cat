--!strict
-- perfumeAim: (issue 2599, Derek 2026-12-09: "make the perfume minigame hold the can further back and angle it
-- properly / make it bigger hitbox for progress no need to be directly on cat") the perfume can stands upright 2.2
-- studs out toward the camera and right, nozzle aimed at the spot (Spa/ToolOnCat.perfumeFrame), and a press near the
-- cat (LaterStepRules.PERFUME_NEAR of his size from his middle) sprays too (Controllers/ScrubController). Client only;
-- with rareSteps.
return { default = "off" }
