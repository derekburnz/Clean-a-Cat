--!strict
-- fussyCalm: the fussy cat moment is short and soft (issue 3337). Derek on dev, 2026-12-16: "the cat has this heart
-- bobbing and its shaking its head constantly looks buggy fix that", "and tail shaking constantly". The fussy cat
-- (switch fussyCat) squirmed every 0.9 s with the full shake-off and its heart bobbed until a tap on the cat, and a
-- wash is all drags, so it ran for the whole wash. With this switch: three soft squirms 1.5 s apart, the heart still
-- but for one small pulse with each, then the heart fades and the cat sits calm by itself (FussyRules,
-- client/Controllers/FussyCatController, Effects/CatPose's shakeShare). A tap still calms it sooner.
return { default = "off" }
