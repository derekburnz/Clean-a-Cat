--!strict
-- markPop: the "Hidden mark!" words pop on the screen over the cat (issue 3390). Derek on dev, 2026-12-16: "random
-- text showing up behind the tub that I can see slip in". The words were a world label on the cat where the mud was,
-- not drawn on top, so the tub's rim and the foam hid most of it. With this switch the world label keeps no words and
-- the words pop once in the look of the wash's other words, after the step's own done word (HiddenMarkRules,
-- client/Controllers/HiddenMarkController, Effects/WashPops). Needs hiddenMarks.
return { default = "off" }
