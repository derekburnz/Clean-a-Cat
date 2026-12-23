--!strict
-- arrowClear: the yellow arrows keep off paid buttons, other buttons and words, and one shows at a time (issue 3884,
-- Studio bug run 2026-12-22 findings 8 and 25): the edge arrow (OpenArrowController), the guide's arrow
-- (UI/GuideArrow), the task finger at the Take button (UI/HUD/ShowHow) and the one over the cat (Effects/PickupPointer).
-- Rules: ArrowClearRules. First session change: live on Derek's word.
return { default = "off" }
